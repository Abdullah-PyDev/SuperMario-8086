DrawHUD:
    push    ax
    push    bx
    push    cx
    push    dx
    push    si
    push    di
    push    es

    ; Solid black top HUD strip (y = 0..15)
    push    0
    push    0
    push    SCREEN_W
    push    HUD_HEIGHT
    push    COL_BLACK
    call    FillRect

    ; --- Row 1 (y = 1): Column Headers ---
    mov     si, str_hud_score
    mov     bx, 8
    mov     dx, 1
    mov     cl, COL_WHITE
    call    DrawString

    mov     si, str_hud_coins
    mov     bx, 68
    call    DrawString

    mov     si, str_hud_world
    mov     bx, 122
    call    DrawString

    mov     si, str_hud_time
    mov     bx, 174
    call    DrawString

    mov     si, str_hud_lives
    mov     bx, 218
    call    DrawString

    mov     si, str_hud_health
    mov     bx, 266
    call    DrawString

    ; --- Row 2 (y = 8): Live Values ---
    mov     ax, [score_lo]
    mov     dx, [score_hi]
    call    DWordToDecStr
    mov     si, num_buf
    mov     bx, 8
    mov     dx, 8
    mov     cl, COL_GOLD
    call    DrawString

    mov     al, 'X'
    mov     bx, 74
    mov     dx, 8
    mov     cl, COL_WHITE
    call    DrawChar
    xor     ah, ah
    mov     al, [mario_coins]
    call    WordToDecStr
    mov     si, num_buf + 4
    mov     bx, 82
    mov     cl, COL_GOLD
    call    DrawString

    mov     si, str_world_val
    mov     bx, 130
    mov     dx, 8
    mov     cl, COL_WHITE
    call    DrawString

    mov     ax, [game_time]
    call    WordToDecStr
    mov     cl, COL_WHITE
    cmp     word [game_time], 100
    jge     .draw_time
    test    byte [anim_tick], 10h
    jz      .draw_time
    mov     cl, COL_MARIO_RED
.draw_time:
    mov     si, num_buf + 3
    mov     bx, 178
    mov     dx, 8
    call    DrawString

    mov     al, 'X'
    mov     bx, 226
    mov     dx, 8
    mov     cl, COL_WHITE
    call    DrawChar
    xor     ah, ah
    mov     al, [mario_lives]
    call    WordToDecStr
    mov     si, num_buf + 4
    mov     bx, 234
    mov     cl, COL_GOLD
    call    DrawString

    mov     bx, 276
    mov     cl, COL_MARIO_RED
    call    DrawHeartIcon

    mov     bx, 288
    mov     cl, COL_DARK_GRAY
    cmp     byte [mario_hp], 2
    jne     .second_heart
    mov     cl, COL_MARIO_RED
.second_heart:
    call    DrawHeartIcon

    pop     es
    pop     di
    pop     si
    pop     dx
    pop     cx
    pop     bx
    pop     ax
    ret

DrawHeartIcon:
    push    ax
    push    bx
    push    cx
    push    dx
    push    si
    push    di
    push    es

    mov     es, [buffer_seg]
    mov     si, bmp_heart
    mov     dx, 8
    mov     ch, 8
.r_loop:
    mov     ax, dx
    shl     ax, 6
    mov     di, ax
    shl     ax, 2
    add     di, ax

    mov     ah, [si]
    push    bx
    mov     al, 8
.b_loop:
    test    ah, 80h
    jz      .skip
    mov     [es:di + bx], cl
.skip:
    shl     ah, 1
    inc     bx
    dec     al
    jnz     .b_loop
    pop     bx

    inc     si
    inc     dx
    dec     ch
    jz      ._jskip_113
    jmp     .r_loop
._jskip_113:

    pop     es
    pop     di
    pop     si
    pop     dx
    pop     cx
    pop     bx
    pop     ax
    ret
