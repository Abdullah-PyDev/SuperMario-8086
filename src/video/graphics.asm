; =========================================================================
; graphics.asm - VGA Mode 13h primitives, buffer blit, tiles, sprites, text
; Included from mario.asm. No code outside procedures, no ORG in this file.
; =========================================================================

; -------------------------------------------------------------------------
; Procedure : set_palette
; Purpose   : Program VGA DAC colours 0..PAL_TOTAL_COLORS-1 from palette_data.
; Inputs    : None (reads palette_data)
; Outputs   : Programs VGA DAC registers (ports 03C8h/03C9h)
; Registers : All preserved
; -------------------------------------------------------------------------
set_palette:
    push ax
    push cx
    push dx
    push si

    mov dx, 03C8h
    xor al, al
    out dx, al
    inc dx
    mov si, palette_data
    mov cx, PAL_TOTAL_COLORS * 3
.out_loop:
    lodsb
    shr al, 1
    shr al, 1
    out dx, al
    loop .out_loop

    pop si
    pop dx
    pop cx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : load_font
; Purpose   : Query BIOS INT 10h AH=11h AL=30h for the 8x8 ROM font pointer.
; Inputs    : None
; Outputs   : Stores font_seg and font_off
; Registers : All preserved
; -------------------------------------------------------------------------
load_font:
    push ax
    push bx
    push bp
    push es

    mov ax, 1130h
    mov bh, 03h
    int 10h
    mov [font_seg], es
    mov [font_off], bp

    pop es
    pop bp
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : blit_buffer
; Purpose   : Wait for VGA vertical retrace and copy the 64,000-byte
;             off-screen frame buffer to segment 0A000h using REP MOVSW.
; Inputs    : None
; Outputs   : Copies buffer_seg -> VGA 0A000h:0000h
; Registers : All preserved
; -------------------------------------------------------------------------
blit_buffer:
    push ax
    push cx
    push dx
    push si
    push di
    push ds
    push es

    mov dx, 03DAh
.wait_end:
    in al, dx
    test al, 08h
    jnz .wait_end
.wait_start:
    in al, dx
    test al, 08h
    jz .wait_start

    mov ax, [buffer_seg]
    mov ds, ax
    mov ax, 0A000h
    mov es, ax
    xor si, si
    xor di, di
    mov cx, 32000
    rep movsw

    pop es
    pop ds
    pop di
    pop si
    pop dx
    pop cx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : PutPixel
; Purpose   : Draw a single clipped pixel into the off-screen buffer,
;             computing offset as y * 320 + x using shifts (y*256 + y*64).
; Inputs    : [bp+8] = x (word), [bp+6] = y (word), [bp+4] = colour (byte)
; Outputs   : Writes 1 byte to buffer_seg if within 320x200
; Registers : All preserved
; -------------------------------------------------------------------------
PutPixel:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push di
    push es

    mov bx, [bp+8]
    cmp bx, 0
    jl .done
    cmp bx, SCREEN_W
    jge .done

    mov ax, [bp+6]
    cmp ax, 0
    jl .done
    cmp ax, SCREEN_H
    jge .done

    mov di, ax
    mov cl, 8
    shl di, cl                  ; y * 256
    mov cl, 6
    shl ax, cl                  ; y * 64
    add di, ax
    add di, bx                  ; y * 320 + x

    mov ax, [buffer_seg]
    mov es, ax
    mov al, [bp+4]
    mov [es:di], al

.done:
    pop es
    pop di
    pop cx
    pop bx
    pop ax
    pop bp
    ret 6

; -------------------------------------------------------------------------
; Procedure : FillRect
; Purpose   : Fill a solid rectangle in the off-screen frame buffer using
;             y * 320 + x shift calculation.
; Inputs    : [bp+12]=x, [bp+10]=y, [bp+8]=w, [bp+6]=h, [bp+4]=colour
; Outputs   : Fills rectangle in buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
FillRect:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push di
    push es

    mov cx, [bp+8]              ; width
    cmp cx, 0
    jle .done
    mov dx, [bp+6]              ; height
    cmp dx, 0
    jle .done

    mov ax, [buffer_seg]
    mov es, ax

    mov ax, [bp+10]             ; y
    mov di, ax
    push cx
    mov cl, 8
    shl di, cl                  ; y * 256
    mov cl, 6
    shl ax, cl                  ; y * 64
    pop cx
    add di, ax
    add di, [bp+12]             ; + x

    mov al, [bp+4]              ; colour
    mov bx, 320
    sub bx, cx

.rloop:
    push cx
    rep stosb
    add di, bx
    pop cx
    dec dx
    jnz .rloop

.done:
    pop es
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 10

; -------------------------------------------------------------------------
; Procedure : DrawSprite
; Purpose   : Blit a 16x16 or 16x32 sprite into the off-screen buffer with
;             clipping, horizontal mirroring, transparency (0), and optional
;             half-transparent checkerboard mode.
; Inputs    : [bp+10]=x, [bp+8]=y, [bp+6]=address,
;             [bp+4]=flags (bit0: mirror X, bit1: 32px tall, bit2: half-trans)
; Outputs   : Draws sprite pixels into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
DrawSprite:
    push bp
    mov bp, sp
    sub sp, 4                   ; [bp-2]=height, [bp-4]=row_idx
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es

    mov ax, [buffer_seg]
    mov es, ax

    mov word [bp-2], 16
    test byte [bp+4], 02h
    jz .h_ok
    mov word [bp-2], 32
.h_ok:
    mov word [bp-4], 0

.row_loop:
    mov ax, [bp-4]
    cmp ax, [bp-2]
    jae .done

    mov dx, [bp+8]
    add dx, ax
    cmp dx, HUD_H
    jl .next_row
    cmp dx, PLAY_BOTTOM_Y
    jge .done

    ; di = dx * 320 using shifts (dx*256 + dx*64)
    push ax
    mov ax, dx
    mov di, ax
    mov cl, 8
    shl di, cl
    mov cl, 6
    shl ax, cl
    add di, ax
    pop ax

    mov bx, ax
    mov cl, 4
    shl bx, cl
    add bx, [bp+6]

    xor cx, cx
.col_loop:
    cmp cx, 16
    jae .next_row

    mov ax, [bp+10]
    add ax, cx
    cmp ax, 0
    jl .next_col
    cmp ax, SCREEN_W
    jge .next_row

    test byte [bp+4], 04h
    jz .chk_flip
    mov si, [bp-4]
    add si, cx
    test si, 1
    jnz .next_col

.chk_flip:
    push di
    add di, ax

    mov si, cx
    test byte [bp+4], 01h
    jz .read_px
    mov si, 15
    sub si, cx
.read_px:
    mov al, [bx + si]
    or al, al
    jz .skip_px
    mov [es:di], al
.skip_px:
    pop di
.next_col:
    inc cx
    jmp .col_loop

.next_row:
    inc word [bp-4]
    jmp .row_loop

.done:
    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    mov sp, bp
    pop bp
    ret 8

; -------------------------------------------------------------------------
; Procedure : DrawTile
; Purpose   : Draw one 16x16 map tile at (screen_x, screen_y) via DrawSprite.
; Inputs    : [bp+8]=screen_x, [bp+6]=screen_y, [bp+4]=tile_id (word)
; Outputs   : Tile pixels written to buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
DrawTile:
    push bp
    mov bp, sp
    push ax
    push si

    mov al, [bp+4]
    cmp al, T_GROUND_TOP
    je .t_gtop
    cmp al, T_GROUND_DEEP
    je .t_gdeep
    cmp al, T_BRICK
    je .t_brick
    cmp al, T_QBLOCK_COIN
    je .t_qblock
    cmp al, T_QBLOCK_MUSH
    je .t_qblock
    cmp al, T_USED
    je .t_used
    cmp al, T_PIPE_TL
    je .t_ptl
    cmp al, T_PIPE_TR
    je .t_ptr
    cmp al, T_PIPE_BL
    je .t_pbl
    cmp al, T_PIPE_BR
    je .t_pbr
    cmp al, T_STONE
    je .t_stone
    cmp al, T_POLE_TOP
    je .t_ptop
    cmp al, T_POLE
    je .t_pole
    cmp al, T_COIN
    je .t_coin
    jmp .done

.t_gtop:
    mov si, spr_ground_top
    jmp .blit
.t_gdeep:
    mov si, spr_ground_deep
    jmp .blit
.t_brick:
    mov si, spr_brick
    jmp .blit
.t_qblock:
    mov ax, [global_frame]
    shr ax, 1
    shr ax, 1
    and ax, 3
    cmp al, 1
    je .qb1
    cmp al, 2
    je .qb2
    mov si, spr_qblock_0
    jmp .blit
.qb1:
    mov si, spr_qblock_1
    jmp .blit
.qb2:
    mov si, spr_qblock_2
    jmp .blit
.t_used:
    mov si, spr_used_block
    jmp .blit
.t_ptl:
    mov si, spr_pipe_tl
    jmp .blit
.t_ptr:
    mov si, spr_pipe_tr
    jmp .blit
.t_pbl:
    mov si, spr_pipe_bl
    jmp .blit
.t_pbr:
    mov si, spr_pipe_br
    jmp .blit
.t_stone:
    mov si, spr_stone
    jmp .blit
.t_ptop:
    mov si, spr_pole_top
    jmp .blit
.t_pole:
    mov si, spr_pole
    jmp .blit
.t_coin:
    mov ax, [global_frame]
    shr ax, 1
    shr ax, 1
    and ax, 3
    cmp al, 1
    je .cn1
    cmp al, 2
    je .cn2
    cmp al, 3
    je .cn1
    mov si, spr_coin_0
    jmp .blit
.cn1:
    mov si, spr_coin_1
    jmp .blit
.cn2:
    mov si, spr_coin_2
.blit:
    push word [bp+8]
    push word [bp+6]
    push si
    xor ax, ax
    push ax
    call DrawSprite

.done:
    pop si
    pop ax
    pop bp
    ret 6

; -------------------------------------------------------------------------
; Procedure : DrawMap
; Purpose   : Draw the visible tile columns (camera_x/16 .. +21) of
;             work_level_map into the off-screen buffer.
; Inputs    : None
; Outputs   : Draws visible map rows 1..MAP_ROWS-1
; Registers : All preserved
; -------------------------------------------------------------------------
DrawMap:
    push ax
    push bx
    push cx
    push dx
    push si

    mov ax, [camera_x]
    mov cl, 4
    shr ax, cl
    mov [vis_col_start], ax
    add ax, 21
    cmp ax, MAP_COLS
    jle .cols_ok
    mov ax, MAP_COLS
.cols_ok:
    mov [vis_col_end], ax

    mov word [cur_row], 1
.tile_row_loop:
    mov ax, [cur_row]
    cmp ax, MAP_ROWS
    jge .done

    mov bx, [vis_col_start]
    mov [cur_col], bx
.tile_col_loop:
    mov bx, [cur_col]
    cmp bx, [vis_col_end]
    jge .next_tile_row

    mov ax, [cur_row]
    mov cl, MAP_COLS
    mul cl
    add ax, bx
    mov si, ax
    xor ax, ax
    mov al, [work_level_map + si]
    cmp al, T_EMPTY
    je .next_tile_col

    mov dx, bx
    mov cl, 4
    shl dx, cl
    sub dx, [camera_x]
    push dx

    mov dx, [cur_row]
    shl dx, cl
    push dx
    push ax
    call DrawTile

.next_tile_col:
    inc word [cur_col]
    jmp .tile_col_loop
.next_tile_row:
    inc word [cur_row]
    jmp .tile_row_loop

.done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : render_play_frame
; Purpose   : Render world scene, HUD, and blit buffer to VGA memory.
; Inputs    : None
; Outputs   : Full gameplay frame displayed on screen
; Registers : All preserved
; -------------------------------------------------------------------------
render_play_frame:
    call render_world_scene
    call draw_hud
    call blit_buffer
    ret

; -------------------------------------------------------------------------
; Procedure : render_world_scene
; Purpose   : Clear buffer with REP STOSW, draw scenery, map tiles, castle,
;             flag, pop-up coin, mushroom, debris particles, enemies, Mario.
; Inputs    : None
; Outputs   : Draws complete playfield into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
render_world_scene:
    push ax
    push bx
    push cx
    push si
    push di
    push es

    mov ax, [buffer_seg]
    mov es, ax

    ; Fill sky (Y = 16..191) using REP STOSW
    mov di, 16 * 320
    mov ax, 2020h
    mov cx, (176 * 320) / 2
    rep stosw

    ; Bottom 8 pixels pure black (Y = 192..199)
    mov di, 192 * 320
    mov ax, 1F1Fh
    mov cx, (8 * 320) / 2
    rep stosw

    call draw_background_scenery
    call DrawMap
    call draw_end_castle

    ; Flag on flagpole
    mov ax, FLAGPOLE_X - 12
    sub ax, [camera_x]
    push ax
    push word [flag_y]
    mov ax, spr_flag
    push ax
    xor ax, ax
    push ax
    call DrawSprite

    ; Pop-up coin above hit "?" block
    cmp byte [popup_coin_timer], 0
    je .draw_mush
    mov ax, [popup_coin_x]
    sub ax, [camera_x]
    push ax
    push word [popup_coin_y]
    mov ax, spr_coin_0
    push ax
    xor ax, ax
    push ax
    call DrawSprite

.draw_mush:
    cmp byte [mush_active], 0
    je .draw_particles
    mov ax, [mush_x]
    sub ax, [camera_x]
    push ax
    push word [mush_y]
    mov ax, spr_mushroom
    push ax
    xor ax, ax
    push ax
    call DrawSprite

.draw_particles:
    mov si, particles
    mov cx, MAX_PARTICLES
.part_loop:
    cmp byte [si + 0], 0
    je .part_next
    mov ax, [si + 2]
    sub ax, [camera_x]
    cmp ax, 0
    jl .part_next
    cmp ax, 315
    jg .part_next
    mov bx, [si + 4]
    cmp bx, HUD_H
    jl .part_next
    cmp bx, PLAY_BOTTOM_Y - 4
    jg .part_next
    push ax
    push bx
    mov ax, 4
    push ax
    push ax
    mov ax, 22
    push ax
    call FillRect
.part_next:
    add si, PARTICLE_SZ
    loop .part_loop

    call draw_all_enemies
    call draw_mario_sprite

    pop es
    pop di
    pop si
    pop cx
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : draw_background_scenery
; Purpose   : Draw parallax clouds and background hills/bushes.
; Inputs    : None
; Outputs   : Draws scenery into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
draw_background_scenery:
    push ax
    push bx
    push cx
    push si

    mov si, cloud_positions
    mov cx, 6
.cloud_loop:
    lodsw
    mov bx, [camera_x]
    shr bx, 1
    sub ax, bx
    mov bx, ax
    lodsw
    push bx
    push ax
    call draw_cloud_cluster
    loop .cloud_loop

    mov si, hill_positions
    mov cx, 4
.hill_loop:
    lodsw
    sub ax, [camera_x]
    push ax
    call draw_scenic_hill
    loop .hill_loop

    mov si, bush_positions
    mov cx, 5
.bush_loop:
    lodsw
    sub ax, [camera_x]
    push ax
    call draw_scenic_bush
    loop .bush_loop

    pop si
    pop cx
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : draw_cloud_cluster
; Purpose   : Draw a 3-tile cloud cluster at screen (x, y).
; Inputs    : [bp+6]=x, [bp+4]=y
; Outputs   : Draws 3 cloud sprites into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
draw_cloud_cluster:
    push bp
    mov bp, sp
    push ax
    push bx
    push dx

    mov ax, [bp+6]
    xor dx, dx
    push ax
    push word [bp+4]
    mov bx, spr_cloud_l
    push bx
    push dx
    call DrawSprite

    add ax, 16
    push ax
    push word [bp+4]
    mov bx, spr_cloud_m
    push bx
    push dx
    call DrawSprite

    add ax, 16
    push ax
    push word [bp+4]
    mov bx, spr_cloud_r
    push bx
    push dx
    call DrawSprite

    pop dx
    pop bx
    pop ax
    pop bp
    ret 4

; -------------------------------------------------------------------------
; Procedure : draw_scenic_hill
; Purpose   : Draw a 2x2 background hill at screen x.
; Inputs    : [bp+4]=x
; Outputs   : Draws 4 hill sprites into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
draw_scenic_hill:
    push bp
    mov bp, sp
    push ax
    push bx
    push dx

    mov ax, [bp+4]
    xor dx, dx
    push ax
    mov bx, 128
    push bx
    mov bx, spr_hill_tl
    push bx
    push dx
    call DrawSprite

    add ax, 16
    push ax
    mov bx, 128
    push bx
    mov bx, spr_hill_tr
    push bx
    push dx
    call DrawSprite

    sub ax, 16
    push ax
    mov bx, 144
    push bx
    mov bx, spr_hill_bl
    push bx
    push dx
    call DrawSprite

    add ax, 16
    push ax
    mov bx, 144
    push bx
    mov bx, spr_hill_br
    push bx
    push dx
    call DrawSprite

    pop dx
    pop bx
    pop ax
    pop bp
    ret 2

; -------------------------------------------------------------------------
; Procedure : draw_scenic_bush
; Purpose   : Draw a 2-tile background bush at screen x.
; Inputs    : [bp+4]=x
; Outputs   : Draws 2 bush sprites into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
draw_scenic_bush:
    push bp
    mov bp, sp
    push ax
    push bx
    push dx

    mov ax, [bp+4]
    xor dx, dx
    push ax
    mov bx, 144
    push bx
    mov bx, spr_bush_l
    push bx
    push dx
    call DrawSprite

    add ax, 16
    push ax
    mov bx, 144
    push bx
    mov bx, spr_bush_r
    push bx
    push dx
    call DrawSprite

    pop dx
    pop bx
    pop ax
    pop bp
    ret 2

; -------------------------------------------------------------------------
; Procedure : draw_end_castle
; Purpose   : Draw the end-of-level castle at world x = 912.
; Inputs    : None
; Outputs   : Draws castle tiles into buffer_seg if visible
; Registers : All preserved
; -------------------------------------------------------------------------
draw_end_castle:
    push ax
    push bx
    push dx

    mov ax, 912
    sub ax, [camera_x]
    cmp ax, 320
    jge .exit_early
    cmp ax, -48
    jg .draw_castle_tiles
.exit_early:
    jmp near .done
.draw_castle_tiles:

    xor dx, dx
    ; Middle row (y = 128)
    push ax
    mov bx, 128
    push bx
    mov bx, spr_brick
    push bx
    push dx
    call DrawSprite

    add ax, 16
    push ax
    mov bx, 128
    push bx
    mov bx, spr_brick
    push bx
    push dx
    call DrawSprite

    add ax, 16
    push ax
    mov bx, 128
    push bx
    mov bx, spr_brick
    push bx
    push dx
    call DrawSprite

    ; Bottom row (y = 144)
    sub ax, 32
    push ax
    mov bx, 144
    push bx
    mov bx, spr_brick
    push bx
    push dx
    call DrawSprite

    add ax, 16
    push ax
    mov bx, 144
    push bx
    mov bx, spr_castle_door
    push bx
    push dx
    call DrawSprite

    add ax, 16
    push ax
    mov bx, 144
    push bx
    mov bx, spr_brick
    push bx
    push dx
    call DrawSprite

    ; Top battlements (y = 112)
    sub ax, 32
    push ax
    mov bx, 112
    push bx
    mov bx, spr_battlement
    push bx
    push dx
    call DrawSprite

    add ax, 16
    push ax
    mov bx, 112
    push bx
    mov bx, spr_battlement
    push bx
    push dx
    call DrawSprite

    add ax, 16
    push ax
    mov bx, 112
    push bx
    mov bx, spr_battlement
    push bx
    push dx
    call DrawSprite

.done:
    pop dx
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : draw_all_enemies
; Purpose   : Draw all visible enemies (-16 < screen_x < 320).
; Inputs    : None
; Outputs   : Draws active enemies into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
draw_all_enemies:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov di, enemies
    mov cx, MAX_ENEMIES
.loop:
    cmp byte [di + 0], EN_NONE
    jne .active
    jmp near .next
.active:
    mov ax, [di + 2]
    sub ax, [camera_x]
    cmp ax, -16
    jg .chk_r
    jmp near .next
.chk_r:
    cmp ax, 320
    jl .pos_ok
    jmp near .next
.pos_ok:
    mov dx, ax                  ; dx = screen_x
    xor bx, bx                  ; bx = flags (mirror bit 0)
    cmp byte [di + 14], 0
    jle .dir_set
    mov bx, 1
.dir_set:
    cmp byte [di + 0], EN_GOOMBA
    jne .koopa

    cmp byte [di + 1], ES_FLAT
    je .g_flat
    test byte [di + 13], 04h
    jnz .g_walk2
    mov si, spr_goomba_0
    jmp .draw_e
.g_walk2:
    mov si, spr_goomba_1
    jmp .draw_e
.g_flat:
    mov si, spr_goomba_flat
    xor bx, bx
    jmp .draw_e

.koopa:
    mov al, [di + 1]
    cmp al, ES_SHELL_IDLE
    je .k_shell
    cmp al, ES_SHELL_MOVE
    je .k_shell_spin
    test byte [di + 13], 04h
    jnz .k_walk2
    mov si, spr_koopa_0
    jmp .draw_e
.k_walk2:
    mov si, spr_koopa_1
    jmp .draw_e
.k_shell_spin:
    test byte [di + 13], 02h
    jnz .k_shell_alt
.k_shell:
    mov si, spr_koopa_shell
    xor bx, bx
    jmp .draw_e
.k_shell_alt:
    mov si, spr_koopa_shell2
    xor bx, bx

.draw_e:
    push dx
    push word [di + 5]
    push si
    push bx
    call DrawSprite

.next:
    add di, ENEMY_STRUCT_SZ
    dec cx
    jz .done
    jmp near .loop
.done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : draw_mario_sprite
; Purpose   : Draw Mario (Small or Super, mirrored, blinking when invulnerable).
; Inputs    : None
; Outputs   : Draws Mario sprite into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
draw_mario_sprite:
    cmp byte [invuln_timer], 0
    je .visible
    test byte [invuln_timer], 02h
    jz .visible
    ret

.visible:
    push ax
    push bx
    push dx
    push si

    mov dx, [player_x]
    sub dx, [camera_x]          ; dx = screen_x

    xor bx, bx                  ; bx = flags
    cmp byte [facing_dir], 0
    jge .dir_ok
    or bx, 01h
.dir_ok:
    cmp byte [game_state], ST_DYING
    je .small_die

    cmp byte [power_state], 1
    je .super_mario

    mov al, [mario_anim]
    cmp al, 0
    je .sm_stand
    cmp al, 1
    je .sm_walk1
    cmp al, 2
    je .sm_walk2
    cmp al, 3
    je .sm_walk1
    mov si, spr_mario_s_jump
    jmp .blit_mario
.sm_stand:
    mov si, spr_mario_s_stand
    jmp .blit_mario
.sm_walk1:
    mov si, spr_mario_s_walk1
    jmp .blit_mario
.sm_walk2:
    mov si, spr_mario_s_walk2
    jmp .blit_mario
.small_die:
    mov si, spr_mario_s_die
    xor bx, bx
    jmp .blit_mario

.super_mario:
    or bx, 02h                  ; 16x32 height flag
    mov al, [mario_anim]
    cmp al, 0
    je .bg_stand
    cmp al, 1
    je .bg_walk1
    cmp al, 2
    je .bg_walk2
    cmp al, 3
    je .bg_walk1
    mov si, spr_mario_b_jump
    jmp .blit_mario
.bg_stand:
    mov si, spr_mario_b_stand
    jmp .blit_mario
.bg_walk1:
    mov si, spr_mario_b_walk1
    jmp .blit_mario
.bg_walk2:
    mov si, spr_mario_b_walk2

.blit_mario:
    push dx
    push word [player_y]
    push si
    push bx
    call DrawSprite

    pop si
    pop dx
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : print_at_color
; Purpose   : Render a NUL-terminated ASCII string using the BIOS 8x8 ROM
;             font into buffer_seg, computing y * 320 via shifts.
; Inputs    : [bp+10]=row, [bp+8]=col, [bp+6]=colour, [bp+4]=str_addr
; Outputs   : Renders glyphs into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
print_at_color:
    push bp
    mov bp, sp
    sub sp, 4                   ; [bp-2]=text_x, [bp-4]=text_y
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push ds
    push es

    mov ax, [bp+8]
    and ax, 00FFh
    mov cl, 3
    shl ax, cl
    mov [bp-2], ax              ; text_x = col * 8

    mov ax, [bp+10]
    and ax, 00FFh
    shl ax, cl
    mov [bp-4], ax              ; text_y = row * 8

    mov si, [bp+4]              ; string offset in CS/DS
    mov ax, [cs:buffer_seg]
    mov ds, ax
    mov ax, [cs:font_seg]
    mov es, ax

.char_loop:
    cmp word [bp-2], 312
    ja .done
    mov al, [cs:si]
    or al, al
    jz .done
    inc si

    xor ah, ah
    mov cl, 3
    shl ax, cl
    add ax, [cs:font_off]
    mov bx, ax                  ; bx = glyph offset in ES

    ; di = text_y * 320 + text_x using shifts
    mov ax, [bp-4]
    mov di, ax
    mov cl, 8
    shl di, cl
    mov cl, 6
    shl ax, cl
    add di, ax
    add di, [bp-2]

    mov ch, 8
.glyph_row:
    mov dl, [es:bx]
    inc bx
    mov ah, [bp+6]              ; colour
    push cx
    mov cx, 8
.glyph_px:
    shl dl, 1
    jnc .skip_px
    mov [ds:di], ah
.skip_px:
    inc di
    loop .glyph_px
    pop cx
    add di, 312
    dec ch
    jnz .glyph_row

    add word [bp-2], 8
    jmp .char_loop

.done:
    pop es
    pop ds
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    mov sp, bp
    pop bp
    ret 8

; -------------------------------------------------------------------------
; Procedure : print_shadowed
; Purpose   : Render a NUL-terminated string with a 1-cell black shadow.
; Inputs    : [bp+10]=row, [bp+8]=col, [bp+6]=colour, [bp+4]=str_addr
; Outputs   : Renders shadowed text into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
print_shadowed:
    push bp
    mov bp, sp
    push ax

    push word [bp+10]
    push word [bp+8]
    mov ax, 4
    push ax
    push word [bp+4]
    call print_at_color

    push word [bp+10]
    push word [bp+8]
    push word [bp+6]
    push word [bp+4]
    call print_at_color

    pop ax
    pop bp
    ret 8

; -------------------------------------------------------------------------
; Procedure : draw_framed_panel
; Purpose   : Draw a 3-layer bordered UI panel (black, gold, dark navy).
; Inputs    : [bp+10]=x, [bp+8]=y, [bp+6]=w, [bp+4]=h
; Outputs   : Draws framed panel into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
draw_framed_panel:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push si

    mov ax, [bp+10]
    mov bx, [bp+8]
    mov cx, [bp+6]
    mov dx, [bp+4]

    push ax
    push bx
    push cx
    push dx
    mov si, 4
    push si
    call FillRect

    inc ax
    inc bx
    sub cx, 2
    sub dx, 2
    push ax
    push bx
    push cx
    push dx
    mov si, 17
    push si
    call FillRect

    add ax, 2
    add bx, 2
    sub cx, 4
    sub dx, 4
    push ax
    push bx
    push cx
    push dx
    mov si, 33
    push si
    call FillRect

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 8

; -------------------------------------------------------------------------
; Procedure : render_lifelost_screen
; Purpose   : Render the 2-second Life-Lost screen showing WORLD 1-1 and
;             remaining lives.
; Inputs    : None
; Outputs   : Displays Life-Lost screen
; Registers : All preserved
; -------------------------------------------------------------------------
render_lifelost_screen:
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

    mov ax, 9
    push ax
    mov ax, 15
    push ax
    mov ax, 8
    push ax
    mov ax, str_world_11
    cmp byte [current_level], 0
    je .world_title
    mov ax, str_world_12
.world_title:
    push ax
    call print_at_color

    mov ax, 136
    push ax
    mov ax, 92
    push ax
    mov ax, spr_mario_s_stand
    push ax
    xor ax, ax
    push ax
    call DrawSprite

    mov ax, 12
    push ax
    mov ax, 20
    push ax
    mov ax, 8
    push ax
    mov ax, hud_val_x
    push ax
    call print_at_color

    mov dx, 12
    push dx
    mov dx, 22
    push dx
    push dx
    xor ax, ax
    mov al, [lives]
    push ax
    mov dx, 2
    push dx
    call draw_uint_padded

    call blit_buffer

    pop es
    pop di
    pop dx
    pop cx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : render_colour_test
; Purpose   : Module 2 colour test screen displaying all 37 palette colours
;             using FillRect and a PutPixel border.
; Inputs    : None
; Outputs   : Displays palette test screen in VGA Mode 13h
; Registers : All preserved
; -------------------------------------------------------------------------
render_colour_test:
    push ax
    push bx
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

    ; Outer border drawn with PutPixel
    xor cx, cx
.border_x:
    push cx
    mov ax, 4
    push ax
    mov ax, 8
    push ax
    call PutPixel
    push cx
    mov ax, 195
    push ax
    mov ax, 8
    push ax
    call PutPixel
    inc cx
    cmp cx, 320
    jb .border_x

    mov dx, 4
.border_y:
    mov ax, 4
    push ax
    push dx
    mov ax, 8
    push ax
    call PutPixel
    mov ax, 315
    push ax
    push dx
    mov ax, 8
    push ax
    call PutPixel
    inc dx
    cmp dx, 196
    jb .border_y

    mov ax, 2
    push ax
    mov ax, 8
    push ax
    mov ax, 25
    push ax
    mov ax, str_coltest_hdr
    push ax
    call print_at_color

    ; Draw 37 colour swatches (10 per row, 22x18 px each)
    xor cx, cx
.swatch_loop:
    cmp cx, PAL_TOTAL_COLORS
    jae .footer

    mov ax, cx
    mov bl, 10
    div bl                      ; AL = row, AH = col
    xor dx, dx
    mov dl, ah                  ; DX = col
    xor ah, ah                  ; AX = row

    mov bx, 28
    push ax                     ; save row
    mov ax, dx
    mul bx
    add ax, 22                  ; AX = x
    mov dx, ax
    pop ax                      ; AX = row

    push dx                     ; push x BEFORE the next mul wipes DX
    mul bx
    add ax, 36
    push ax                     ; y

    mov bx, 22
    push bx                     ; w
    mov bx, 18
    push bx                     ; h
    push cx                     ; colour = swatch index
    call FillRect

    inc cx
    jmp .swatch_loop
    
    .footer:
    mov ax, 22
    push ax
    mov ax, 9
    push ax
    mov ax, 12
    push ax
    mov ax, str_ctrl_back
    push ax
    call print_at_color

    call blit_buffer

    pop es
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret
