RenderTitle:
    mov     al, COL_SKY
    call    ClearBuffer

    xor     bx, bx
.top_bricks:
    cmp     bx, SCREEN_W
    jge     .side_bricks
    mov     al, TILE_BRICK
    xor     dx, dx
    call    DrawTile
    add     bx, 16
    jmp     .top_bricks

.side_bricks:
    mov     dx, 16
.side_loop:
    cmp     dx, 176
    jge     .ground_strip
    mov     al, TILE_BRICK
    xor     bx, bx
    call    DrawTile
    mov     bx, 304
    call    DrawTile
    add     dx, 16
    jmp     .side_loop

.ground_strip:
    push    0
    push    176
    push    SCREEN_W
    push    24
    push    COL_BROWN
    call    FillRect
    push    0
    push    176
    push    SCREEN_W
    push    5
    push    COL_GROUND_TOP
    call    FillRect

    mov     si, str_big_title
    mov     bx, 74
    mov     dx, 32
    mov     cl, COL_BLACK
    call    DrawBigString

    mov     si, str_big_title
    mov     bx, 72
    mov     dx, 30
    mov     cl, COL_MARIO_RED
    call    DrawBigString

    mov     si, str_subtitle
    mov     bx, 117
    mov     dx, 55
    mov     cl, COL_BLACK
    call    DrawString

    mov     si, str_subtitle
    mov     bx, 116
    mov     dx, 54
    mov     cl, COL_WHITE
    call    DrawString

    push    96
    push    76
    push    128
    push    52
    push    COL_BLACK
    call    FillRect
    push    96
    push    76
    push    128
    push    52
    push    COL_WHITE
    call    DrawRectBorder

    mov     cl, COL_WHITE
    cmp     byte [menu_choice], 0
    jne     .draw_start_txt
    mov     al, '>'
    mov     bx, 110
    mov     dx, 88
    mov     cl, COL_GOLD
    call    DrawChar
.draw_start_txt:
    mov     si, str_menu_start
    mov     bx, 124
    mov     dx, 88
    call    DrawString

    mov     cl, COL_WHITE
    cmp     byte [menu_choice], 1
    jne     .draw_exit_txt
    mov     al, '>'
    mov     bx, 110
    mov     dx, 108
    mov     cl, COL_GOLD
    call    DrawChar
.draw_exit_txt:
    mov     si, str_menu_exit
    mov     bx, 124
    mov     dx, 108
    call    DrawString

    push    40
    push    160
    push    16
    push    spr_mario_stand
    push    00h
    call    DrawSprite

    push    264
    push    160
    push    16
    push    spr_goomba
    push    00h
    call    DrawSprite

    mov     si, str_controls
    mov     bx, 28
    mov     dx, 186
    mov     cl, COL_WHITE
    call    DrawString
    ret

RenderPaused:
    call    RenderPlaying

    push    70
    push    72
    push    180
    push    56
    push    COL_BLACK
    call    FillRect
    push    70
    push    72
    push    180
    push    56
    push    COL_WHITE
    call    DrawRectBorder

    mov     si, str_paused
    mov     bx, 116
    mov     dx, 82
    mov     cl, COL_GOLD
    call    DrawString

    mov     si, str_resume
    mov     bx, 92
    mov     dx, 100
    mov     cl, COL_WHITE
    call    DrawString

    mov     si, str_esc_title
    mov     bx, 84
    mov     dx, 114
    mov     cl, COL_LIGHT_GRAY
    call    DrawString
    ret

RenderLifeLost:
    mov     al, COL_BLACK
    call    ClearBuffer

    mov     si, str_world_intro
    mov     bx, 120
    mov     dx, 56
    mov     cl, COL_WHITE
    call    DrawString

    push    124
    push    88
    push    16
    push    spr_mario_stand
    push    00h
    call    DrawSprite

    mov     al, 'X'
    mov     bx, 152
    mov     dx, 92
    mov     cl, COL_WHITE
    call    DrawChar

    xor     ah, ah
    mov     al, [mario_lives]
    call    WordToDecStr
    mov     si, num_buf + 5
    mov     bx, 168
    mov     dx, 92
    mov     cl, COL_WHITE
    call    DrawString

    mov     si, str_lives_left
    mov     bx, 120
    mov     dx, 132
    mov     cl, COL_GOLD
    call    DrawString
    ret

RenderGameOver:
    mov     al, COL_BLACK
    call    ClearBuffer

    push    28
    push    24
    push    264
    push    152
    push    COL_MARIO_RED
    call    DrawRectBorder
    push    30
    push    26
    push    260
    push    148
    push    COL_MARIO_RED
    call    DrawRectBorder

    mov     si, str_gameover
    mov     bx, 88
    mov     dx, 46
    mov     cl, COL_MARIO_RED
    call    DrawBigString

    mov     si, str_final_lbl
    mov     bx, 84
    mov     dx, 86
    mov     cl, COL_WHITE
    call    DrawString

    mov     ax, [score_lo]
    mov     dx, [score_hi]
    call    DWordToDecStr
    mov     si, num_buf
    mov     bx, 188
    mov     dx, 86
    mov     cl, COL_GOLD
    call    DrawString

    mov     si, str_coins_lbl
    mov     bx, 84
    mov     dx, 108
    mov     cl, COL_GOLD
    call    DrawString

    xor     ah, ah
    mov     al, [mario_coins]
    call    WordToDecStr
    mov     si, num_buf + 4
    mov     bx, 136
    mov     dx, 108
    call    DrawString

    mov     si, str_time_lbl
    mov     bx, 172
    mov     dx, 108
    call    DrawString

    mov     ax, [game_time]
    call    WordToDecStr
    mov     si, num_buf + 3
    mov     bx, 216
    mov     dx, 108
    call    DrawString

    test    byte [anim_tick], 20h
    jz      .done
    mov     si, str_ent_title
    mov     bx, 60
    mov     dx, 144
    mov     cl, COL_GROUND_TOP
    call    DrawString
.done:
    ret

RenderComplete:
    mov     al, COL_NAVY
    call    ClearBuffer

    push    24
    push    18
    push    272
    push    164
    push    COL_GOLD
    call    DrawRectBorder
    push    26
    push    20
    push    268
    push    160
    push    COL_GOLD
    call    DrawRectBorder

    mov     si, str_win_title
    mov     bx, 100
    mov     dx, 32
    mov     cl, COL_GOLD
    call    DrawString

    mov     si, str_score_col
    mov     bx, 56
    mov     dx, 58
    mov     cl, COL_WHITE
    call    DrawString

    mov     ax, [score_lo]
    mov     dx, [score_hi]
    call    DWordToDecStr
    mov     si, num_buf
    mov     bx, 168
    mov     dx, 58
    call    DrawString

    mov     si, str_coins_col
    mov     bx, 56
    mov     dx, 76
    call    DrawString

    mov     al, 'X'
    mov     bx, 168
    mov     dx, 76
    call    DrawChar
    xor     ah, ah
    mov     al, [mario_coins]
    call    WordToDecStr
    mov     si, num_buf + 4
    mov     bx, 184
    mov     dx, 76
    call    DrawString

    mov     si, str_tleft_col
    mov     bx, 56
    mov     dx, 94
    call    DrawString

    mov     ax, [game_time]
    call    WordToDecStr
    mov     si, num_buf + 3
    mov     bx, 168
    mov     dx, 94
    call    DrawString

    mov     si, str_tbon_col
    mov     bx, 56
    mov     dx, 112
    call    DrawString

    mov     al, '+'
    mov     bx, 168
    mov     dx, 112
    call    DrawChar
    mov     ax, [time_bonus]
    call    WordToDecStr
    mov     si, num_buf + 1
    mov     bx, 184
    mov     dx, 112
    call    DrawString

    mov     si, str_fscore_col
    mov     bx, 56
    mov     dx, 132
    mov     cl, COL_WHITE
    call    DrawString

    mov     ax, [final_score_lo]
    mov     dx, [final_score_hi]
    call    DWordToDecStr
    mov     si, num_buf
    mov     bx, 168
    mov     dx, 132
    mov     cl, COL_GOLD
    call    DrawString

    test    byte [anim_tick], 20h
    jz      .done
    mov     si, str_press_ent
    mov     bx, 68
    mov     dx, 158
    mov     cl, COL_GROUND_TOP
    call    DrawString
.done:
    ret
