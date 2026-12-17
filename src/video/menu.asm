; =========================================================================
; menu.asm - Game state handlers and UI screens (Title, Playing, Paused,
;            Dying, Life-Lost, Win, Game Over)
; Included from mario.asm. No code outside procedures, no ORG in this file.
; =========================================================================

; -------------------------------------------------------------------------
; Procedure : state_do_title / state_do_playing / state_do_paused /
;             state_do_dying / state_do_lifelost / state_do_flagslide /
;             state_do_win / state_do_gameover
; Purpose   : Jump-table entry wrappers calling update + render for each state.
; Inputs    : None
; Outputs   : Executes one frame for the active game_state
; Registers : All preserved
; -------------------------------------------------------------------------
state_do_title:
    call update_title_state
    call render_title_screen
    ret

state_do_playing:
    call update_playing_state
    call render_play_frame
    ret

state_do_paused:
    call update_paused_state
    call render_paused_screen
    ret

state_do_dying:
    call update_dying_state
    call render_play_frame
    ret

state_do_lifelost:
    call update_lifelost_state
    call render_lifelost_screen
    ret

state_do_flagslide:
    call update_flagslide_state
    call render_play_frame
    ret

state_do_win:
    call update_win_state
    call render_win_screen
    ret

state_do_gameover:
    call update_gameover_state
    call render_gameover_screen
    ret

; -------------------------------------------------------------------------
; Procedure : update_playing_state
; Purpose   : Handle Pause/Esc/debug keys and execute PLAYING frame order
;             (Mario -> mushroom -> enemies -> effects -> camera -> clock).
; Inputs    : None
; Outputs   : Updates gameplay entities or changes game_state
; Registers : All preserved
; -------------------------------------------------------------------------
update_playing_state:
    cmp byte [key_edge + SC_P], 1
    jne .chk_esc
    mov byte [pause_cursor], 0
    mov byte [game_state], ST_PAUSED
    call stop_sound
    call clear_edge_keys
    ret

.chk_esc:
    cmp byte [key_edge + SC_ESC], 1
    jne .chk_debug_clock
    mov byte [game_state], ST_TITLE
    mov byte [menu_cursor], 0
    call stop_sound
    call clear_edge_keys
    ret

.chk_debug_clock:
    cmp byte [key_edge + SC_F2], 1
    jne .chk_debug_coins
    mov byte [key_edge + SC_F2], 0
    mov word [game_seconds], 5
    mov byte [sec_tick_cnt], 0

.chk_debug_coins:
    cmp byte [key_edge + SC_F3], 1
    jne .run_systems
    mov byte [key_edge + SC_F3], 0
    mov byte [coins], 99

.run_systems:
    call update_player
    cmp byte [game_state], ST_PLAYING
    jne .abort_frame

    call update_mushroom
    call update_enemies
    cmp byte [game_state], ST_PLAYING
    jne .abort_frame

    call update_effects
    call update_camera
    call update_level_timer
.abort_frame:
    ret

; -------------------------------------------------------------------------
; Procedure : update_dying_state
; Purpose   : Run Mario death animation (~1.5 s, 48-px hop unless pit death)
;             and transition to ST_LIFELOST or ST_GAMEOVER.
; Inputs    : None
; Outputs   : Updates player_y/vy, death_timer, lives, game_state
; Registers : All preserved
; -------------------------------------------------------------------------
update_dying_state:
    push ax

    cmp byte [death_timer], 0
    je .fall
    dec byte [death_timer]
.fall:
    add word [player_vy], GRAV_NORMAL
    cmp word [player_vy], MAX_VY_FALL
    jle .apply_y
    mov word [player_vy], MAX_VY_FALL
.apply_y:
    mov ax, [player_vy]
    add [player_y_frac], al
    mov al, ah
    cbw
    adc [player_y], ax

    cmp word [player_y], 208
    jl .done
    cmp byte [death_timer], 0
    jne .done

    cmp byte [lives], 0
    je .to_gameover
    dec byte [lives]
    cmp byte [lives], 0
    je .to_gameover

    mov byte [game_state], ST_LIFELOST
    mov byte [state_timer], LIFELOST_FRAMES
    jmp .done

.to_gameover:
    mov byte [game_state], ST_GAMEOVER
    call clear_edge_keys

.done:
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : update_lifelost_state
; Purpose   : Count down 2-second Life-Lost timer, then reset level and resume.
; Inputs    : None
; Outputs   : Decrements state_timer or resets level into ST_PLAYING
; Registers : All preserved
; -------------------------------------------------------------------------
update_lifelost_state:
    cmp byte [state_timer], 0
    je .respawn
    dec byte [state_timer]
    ret
.respawn:
    call reset_level_for_life
    cmp byte [carry_power], 1
    jne .play
    mov byte [carry_power], 0
    mov byte [power_state], 1
    mov word [player_y], MARIO_START_Y - 16
    mov word [prev_player_y], MARIO_START_Y - 16
.play:
    mov byte [game_state], ST_PLAYING
    ret

; -------------------------------------------------------------------------
; Procedure : update_title_state
; Purpose   : Handle Title menu navigation, Controls modal, Colour Test
;             toggle (F1), Start Game, and Exit to DOS.
; Inputs    : None
; Outputs   : Updates menu_cursor, views, game_state, or quit_flag
; Registers : All preserved
; -------------------------------------------------------------------------
update_title_state:
    push ax

    cmp byte [coltest_view], 1
    jne .chk_controls
    cmp byte [key_edge + SC_ENTER], 1
    je .close_coltest
    cmp byte [key_edge + SC_ESC], 1
    je .close_coltest
    cmp byte [key_edge + SC_F1], 1
    je .close_coltest
    jmp .done
.close_coltest:
    mov byte [coltest_view], 0
    call clear_edge_keys
    jmp .done

.chk_controls:
    cmp byte [controls_view], 1
    jne .main_menu
    cmp byte [key_edge + SC_ENTER], 1
    je .close_controls
    cmp byte [key_edge + SC_ESC], 1
    je .close_controls
    jmp .done
.close_controls:
    mov byte [controls_view], 0
    call clear_edge_keys
    jmp .done

.main_menu:
    cmp byte [key_edge + SC_F1], 1
    jne .chk_up
    mov byte [coltest_view], 1
    call clear_edge_keys
    jmp .done

.chk_up:
    cmp byte [key_edge + SC_UP], 1
    jne .chk_down
    mov byte [key_edge + SC_UP], 0
    mov ax, SFX_MENU
    push ax
    call play_sound
    cmp byte [menu_cursor], 0
    je .wrap_bottom
    dec byte [menu_cursor]
    jmp .chk_down
.wrap_bottom:
    mov byte [menu_cursor], 2

.chk_down:
    cmp byte [key_edge + SC_DOWN], 1
    jne .chk_enter
    mov byte [key_edge + SC_DOWN], 0
    mov ax, SFX_MENU
    push ax
    call play_sound
    inc byte [menu_cursor]
    cmp byte [menu_cursor], 3
    jb .chk_enter
    mov byte [menu_cursor], 0

.chk_enter:
    cmp byte [key_edge + SC_ENTER], 1
    jne .chk_esc
    mov byte [key_edge + SC_ENTER], 0
    mov al, [menu_cursor]
    cmp al, 0
    je .start_new
    cmp al, 1
    je .open_controls
    mov byte [quit_flag], 1
    jmp .done
.start_new:
    call init_new_game
    mov byte [game_state], ST_PLAYING
    jmp .done
.open_controls:
    mov byte [controls_view], 1
    jmp .done

.chk_esc:
    cmp byte [key_edge + SC_ESC], 1
    jne .done
    mov byte [key_edge + SC_ESC], 0
    mov byte [quit_flag], 1

.done:
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : update_paused_state
; Purpose   : Handle Pause screen keys (P to resume, Esc to title, Up/Down/
;             Enter for menu options).
; Inputs    : None
; Outputs   : Transitions to ST_PLAYING or ST_TITLE
; Registers : All preserved
; -------------------------------------------------------------------------
update_paused_state:
    push ax

    cmp byte [key_edge + SC_P], 1
    jne .chk_esc
    mov byte [game_state], ST_PLAYING
    call clear_edge_keys
    jmp .done

.chk_esc:
    cmp byte [key_edge + SC_ESC], 1
    jne .chk_up
    mov byte [game_state], ST_TITLE
    mov byte [menu_cursor], 0
    call stop_sound
    call clear_edge_keys
    jmp .done

.chk_up:
    cmp byte [key_edge + SC_UP], 1
    jne .chk_down
    mov byte [key_edge + SC_UP], 0
    mov ax, SFX_MENU
    push ax
    call play_sound
    cmp byte [pause_cursor], 0
    je .p_wrap_bot
    dec byte [pause_cursor]
    jmp .chk_down
.p_wrap_bot:
    mov byte [pause_cursor], 2

.chk_down:
    cmp byte [key_edge + SC_DOWN], 1
    jne .chk_enter
    mov byte [key_edge + SC_DOWN], 0
    mov ax, SFX_MENU
    push ax
    call play_sound
    inc byte [pause_cursor]
    cmp byte [pause_cursor], 3
    jb .chk_enter
    mov byte [pause_cursor], 0

.chk_enter:
    cmp byte [key_edge + SC_ENTER], 1
    jne .done
    mov al, [pause_cursor]
    cmp al, 0
    je .resume
    cmp al, 1
    je .restart
    mov byte [game_state], ST_TITLE
    mov byte [menu_cursor], 0
    call clear_edge_keys
    jmp .done
.resume:
    mov byte [game_state], ST_PLAYING
    call clear_edge_keys
    jmp .done
.restart:
    call reset_level_for_life
    mov byte [game_state], ST_PLAYING

.done:
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : update_win_state
; Purpose   : Enter advances to the next level (title after the last one);
;             Esc returns to the title.
; Inputs    : None
; Outputs   : Sets game_state = ST_TITLE
; Registers : All preserved
; -------------------------------------------------------------------------
update_win_state:
    cmp byte [key_edge + SC_ESC], 1
    je .to_menu
    cmp byte [key_edge + SC_ENTER], 1
    je .continue
    ret
.continue:
    cmp byte [current_level], LEVEL_COUNT - 1
    jae .to_menu
    inc byte [current_level]
    push ax
    mov al, [power_state]
    mov [carry_power], al
    pop ax
    mov word [game_seconds], 300
    mov byte [state_timer], LIFELOST_FRAMES
    mov byte [game_state], ST_LIFELOST    ; reuse the "WORLD x-x" intro card
    call stop_sound
    call clear_edge_keys
    ret
.to_menu:
    mov byte [game_state], ST_TITLE
    mov byte [menu_cursor], 0
    call stop_sound
    call clear_edge_keys
    ret

; -------------------------------------------------------------------------
; Procedure : update_gameover_state
; Purpose   : Return to Title screen when Enter or Esc is pressed.
; Inputs    : None
; Outputs   : Sets game_state = ST_TITLE
; Registers : All preserved
; -------------------------------------------------------------------------
update_gameover_state:
    cmp byte [key_edge + SC_ENTER], 1
    je .to_title
    cmp byte [key_edge + SC_ESC], 1
    je .to_title
    ret
.to_title:
    mov byte [game_state], ST_TITLE
    mov byte [menu_cursor], 0
    call stop_sound
    call clear_edge_keys
    ret

; -------------------------------------------------------------------------
; Procedure : render_title_screen
; Purpose   : Draw the Title screen (scenic background, sprites, title
;             banner, menu options, team details, or Controls/Colour Test).
; Inputs    : None
; Outputs   : Displays Title screen in VGA Mode 13h
; Registers : All preserved
; -------------------------------------------------------------------------
render_title_screen:
    cmp byte [coltest_view], 1
    jne .draw_title
    call render_colour_test
    ret

.draw_title:
    push ax
    push bx
    push cx
    push dx
    push di
    push es

    mov ax, [buffer_seg]
    mov es, ax
    xor di, di
    mov ax, 2020h
    mov cx, (160 * 320) / 2
    rep stosw

    mov word [cur_col], 0
.gloop:
    cmp word [cur_col], 20
    jge .after_g
    mov ax, [cur_col]
    mov cl, 4
    shl ax, cl
    xor dx, dx
    push ax
    mov bx, 160
    push bx
    mov bx, spr_ground_top
    push bx
    push dx
    call DrawSprite

    push ax
    mov bx, 176
    push bx
    mov bx, spr_ground_deep
    push bx
    push dx
    call DrawSprite
    inc word [cur_col]
    jmp .gloop

.after_g:
    mov di, 192 * 320
    mov ax, 1F1Fh
    mov cx, (8 * 320) / 2
    rep stosw

    mov ax, 24
    push ax
    call draw_scenic_hill
    mov ax, 40
    push ax
    mov ax, 20
    push ax
    call draw_cloud_cluster
    mov ax, 220
    push ax
    mov ax, 28
    push ax
    call draw_cloud_cluster

    mov ax, 48
    push ax
    mov ax, 128
    push ax
    mov ax, spr_mario_b_stand
    push ax
    mov ax, 2
    push ax
    call DrawSprite

    mov ax, 244
    push ax
    mov ax, 144
    push ax
    mov ax, spr_goomba_0
    push ax
    xor ax, ax
    push ax
    call DrawSprite

    mov ax, 268
    push ax
    mov ax, 144
    push ax
    mov ax, spr_koopa_0
    push ax
    xor ax, ax
    push ax
    call DrawSprite

    cmp byte [controls_view], 1
    jne .draw_main_banner
    jmp near .draw_controls_modal

.draw_main_banner:
    mov ax, 44
    push ax
    mov ax, 18
    push ax
    mov ax, 232
    push ax
    mov ax, 44
    push ax
    call draw_framed_panel

    mov ax, 3
    push ax
    mov ax, 11
    push ax
    mov ax, 9
    push ax
    mov ax, str_title_main
    push ax
    call print_shadowed

    mov ax, 5
    push ax
    mov ax, 7
    push ax
    mov ax, 25
    push ax
    mov ax, str_title_sub
    push ax
    call print_shadowed

    mov ax, 84
    push ax
    mov ax, 74
    push ax
    mov ax, 152
    push ax
    mov ax, 68
    push ax
    call draw_framed_panel

    mov ax, 11
    push ax
    mov ax, 14
    push ax
    mov ax, 8
    push ax
    mov ax, str_menu_start
    push ax
    call print_at_color

    mov ax, 13
    push ax
    mov ax, 14
    push ax
    mov ax, 8
    push ax
    mov ax, str_menu_ctrl
    push ax
    call print_at_color

    mov ax, 15
    push ax
    mov ax, 14
    push ax
    mov ax, 8
    push ax
    mov ax, str_menu_exit
    push ax
    call print_at_color

    xor ax, ax
    mov al, [menu_cursor]
    shl ax, 1
    add ax, 11
    push ax
    mov ax, 12
    push ax
    mov ax, 25
    push ax
    mov ax, str_cursor_arrow
    push ax
    call print_at_color

    ; Team details banner at bottom of title screen (two lines)
    mov ax, 16
    push ax
    mov ax, 166
    push ax
    mov ax, 288
    push ax
    mov ax, 22
    push ax
    mov ax, 33
    push ax
    call FillRect

    mov ax, 21                  ; row 21 (y = 168)
    push ax
    mov ax, 7                   ; col 7 (centres 25 chars)
    push ax
    mov ax, 25
    push ax
    mov ax, str_team_1
    push ax
    call print_at_color

    mov ax, 22                  ; row 22 (y = 176)
    push ax
    mov ax, 11                  ; col 11 (centres 18 chars)
    push ax
    mov ax, 25
    push ax
    mov ax, str_team_2
    push ax
    call print_at_color

    call blit_buffer
    jmp .done

.draw_controls_modal:
    mov ax, 36
    push ax
    mov ax, 24
    push ax
    mov ax, 248
    push ax
    mov ax, 126
    push ax
    call draw_framed_panel

    mov ax, 4
    push ax
    mov ax, 14
    push ax
    mov ax, 25
    push ax
    mov ax, str_ctrl_hdr
    push ax
    call print_at_color

    mov ax, 6
    push ax
    mov ax, 7
    push ax
    mov ax, 8
    push ax
    mov ax, str_ctrl_1
    push ax
    call print_at_color

    mov ax, 8
    push ax
    mov ax, 7
    push ax
    mov ax, 8
    push ax
    mov ax, str_ctrl_2
    push ax
    call print_at_color

    mov ax, 10
    push ax
    mov ax, 7
    push ax
    mov ax, 8
    push ax
    mov ax, str_ctrl_3
    push ax
    call print_at_color

    mov ax, 12
    push ax
    mov ax, 7
    push ax
    mov ax, 8
    push ax
    mov ax, str_ctrl_4
    push ax
    call print_at_color

    mov ax, 14
    push ax
    mov ax, 7
    push ax
    mov ax, 8
    push ax
    mov ax, str_ctrl_5
    push ax
    call print_at_color

    mov ax, 17
    push ax
    mov ax, 10
    push ax
    mov ax, 12
    push ax
    mov ax, str_ctrl_back
    push ax
    call print_at_color

    call blit_buffer

.done:
    pop es
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : render_paused_screen
; Purpose   : Keep gameplay scene visible and overlay the PAUSED menu panel.
; Inputs    : None
; Outputs   : Displays Pause screen
; Registers : All preserved
; -------------------------------------------------------------------------
render_paused_screen:
    push ax

    call render_world_scene
    call draw_hud

    mov ax, 84
    push ax
    mov ax, 56
    push ax
    mov ax, 152
    push ax
    mov ax, 84
    push ax
    call draw_framed_panel

    mov ax, 8
    push ax
    mov ax, 17
    push ax
    mov ax, 25
    push ax
    mov ax, str_paused_hdr
    push ax
    call print_at_color

    mov ax, 11
    push ax
    mov ax, 14
    push ax
    mov ax, 8
    push ax
    mov ax, str_pause_res
    push ax
    call print_at_color

    mov ax, 13
    push ax
    mov ax, 14
    push ax
    mov ax, 8
    push ax
    mov ax, str_pause_rst
    push ax
    call print_at_color

    mov ax, 15
    push ax
    mov ax, 14
    push ax
    mov ax, 8
    push ax
    mov ax, str_pause_quit
    push ax
    call print_at_color

    xor ax, ax
    mov al, [pause_cursor]
    shl ax, 1
    add ax, 11
    push ax
    mov ax, 12
    push ax
    mov ax, 25
    push ax
    mov ax, str_cursor_arrow
    push ax
    call print_at_color

    call blit_buffer

    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : render_win_screen
; Purpose   : Display Level Complete summary (SCORE, COINS, TIME LEFT x 50,
;             TIME BONUS, FINAL SCORE, and prompt).
; Inputs    : None
; Outputs   : Displays Level Complete screen
; Registers : All preserved
; -------------------------------------------------------------------------
render_win_screen:
    push ax
    push dx

    call render_world_scene
    call draw_hud

    mov ax, 36
    push ax
    mov ax, 32
    push ax
    mov ax, 248
    push ax
    mov ax, 136
    push ax
    call draw_framed_panel

    mov ax, 5
    push ax
    mov ax, 12
    push ax
    push ax
    mov ax, str_win_hdr
    push ax
    call print_at_color

    mov ax, 7
    push ax
    push ax
    mov ax, 8
    push ax
    mov ax, str_win_score
    push ax
    call print_at_color

    push word [score_lo]
    push word [score_hi]
    mov ax, [win_pre_lo]
    mov [score_lo], ax
    mov ax, [win_pre_hi]
    mov [score_hi], ax
    mov ax, 7
    push ax
    mov ax, 21
    push ax
    mov ax, 36
    push ax
    call draw_score_6digit
    pop word [score_hi]
    pop word [score_lo]

    mov ax, 9
    push ax
    mov ax, 7
    push ax
    mov ax, 8
    push ax
    mov ax, str_win_coins
    push ax
    call print_at_color
    mov ax, 9
    push ax
    mov ax, 21
    push ax
    mov ax, 8
    push ax
    mov ax, hud_val_x
    push ax
    call print_at_color
    mov dx, 9
    push dx
    mov dx, 23
    push dx
    mov dx, 25
    push dx
    xor ax, ax
    mov al, [coins]
    push ax
    mov dx, 2
    push dx
    call draw_uint_padded

    mov ax, 11
    push ax
    mov ax, 7
    push ax
    mov ax, 8
    push ax
    mov ax, str_win_time_left
    push ax
    call print_at_color
    mov ax, 11
    push ax
    mov ax, 21
    push ax
    mov ax, 25
    push ax
    push word [win_time_left]
    mov ax, 3
    push ax
    call draw_uint_padded
    mov ax, 11
    push ax
    mov ax, 25
    push ax
    mov ax, 8
    push ax
    mov ax, str_win_x50
    push ax
    call print_at_color

    mov ax, 13
    push ax
    mov ax, 7
    push ax
    mov ax, 8
    push ax
    mov ax, str_win_time
    push ax
    call print_at_color
    mov ax, 13
    push ax
    mov ax, 21
    push ax
    mov ax, 25
    push ax
    mov ax, str_win_plus
    push ax
    call print_at_color
    mov ax, 13
    push ax
    mov ax, 23
    push ax
    mov ax, 25
    push ax
    push word [time_bonus]
    mov ax, 5
    push ax
    call draw_uint_padded

    mov ax, 15
    push ax
    mov ax, 7
    push ax
    mov ax, 8
    push ax
    mov ax, str_final_score
    push ax
    call print_at_color
    mov ax, 15
    push ax
    mov ax, 21
    push ax
    mov ax, 36
    push ax
    call draw_score_6digit

    mov ax, 18
    push ax
    mov ax, 8
    push ax
    mov ax, 12
    push ax
    mov ax, str_press_enter
    push ax
    call print_at_color

    call blit_buffer

    pop dx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : render_gameover_screen
; Purpose   : Display Game Over screen with Final Score, Coins, Time, and
;             Enter-to-title prompt.
; Inputs    : None
; Outputs   : Displays Game Over screen
; Registers : All preserved
; -------------------------------------------------------------------------
render_gameover_screen:
    push ax
    push cx
    push dx
    push di
    push es

    mov ax, [buffer_seg]
    mov es, ax
    xor di, di
    mov ax, 1F1Fh
    mov cx, 32000
    rep stosw

    call draw_hud

    mov ax, 52
    push ax
    mov ax, 48
    push ax
    mov ax, 216
    push ax
    mov ax, 104
    push ax
    call draw_framed_panel

    mov ax, 7
    push ax
    mov ax, 15
    push ax
    mov ax, 9
    push ax
    mov ax, str_gameover_hdr
    push ax
    call print_at_color

    mov ax, 10
    push ax
    mov ax, 9
    push ax
    mov ax, 8
    push ax
    mov ax, str_final_score
    push ax
    call print_at_color
    mov ax, 10
    push ax
    mov ax, 23
    push ax
    mov ax, 36
    push ax
    call draw_score_6digit

    mov ax, 12
    push ax
    mov ax, 9
    push ax
    mov ax, 8
    push ax
    mov ax, str_go_coins
    push ax
    call print_at_color
    mov dx, 12
    push dx
    mov dx, 17
    push dx
    mov dx, 25
    push dx
    xor ax, ax
    mov al, [coins]
    push ax
    mov dx, 2
    push dx
    call draw_uint_padded

    mov ax, 12
    push ax
    mov ax, 21
    push ax
    mov ax, 8
    push ax
    mov ax, str_go_time
    push ax
    call print_at_color
    mov ax, 12
    push ax
    mov ax, 29
    push ax
    mov ax, 25
    push ax
    push word [game_seconds]
    mov ax, 3
    push ax
    call draw_uint_padded

    mov ax, 15
    push ax
    mov ax, 9
    push ax
    mov ax, 12
    push ax
    mov ax, str_retry_prompt
    push ax
    call print_at_color

    call blit_buffer

    pop es
    pop di
    pop dx
    pop cx
    pop ax
    ret
