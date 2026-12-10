RenderPlaying:
    push    ax
    push    bx
    push    cx
    push    dx
    push    si

    ; 1. Clear buffer with Sky Blue
    mov     al, COL_SKY
    call    ClearBuffer

    ; 2. Parallax Clouds (camera_x / 2) & Hills (camera_x / 4)
    mov     ax, [camera_x]
    shr     ax, 1
    and     ax, 007Fh
    mov     bx, 32
    sub     bx, ax
    mov     cx, 4
.cloud_loop:
    push    bx
    push    32
    push    32
    push    10
    push    COL_WHITE
    call    FillRect
    mov     ax, bx
    add     ax, 6
    push    ax
    push    27
    push    20
    push    6
    push    COL_WHITE
    call    FillRect
    add     bx, 128
    dec     cx
    jz      ._lskip_114
    jmp     .cloud_loop
._lskip_114:

    mov     ax, [camera_x]
    shr     ax, 2
    and     ax, 00FFh
    mov     bx, 16
    sub     bx, ax
    mov     cx, 3
.hill_loop:
    push    bx
    push    146
    push    36
    push    14
    push    COL_HILL
    call    FillRect
    mov     ax, bx
    add     ax, 6
    push    ax
    push    140
    push    24
    push    7
    push    COL_HILL
    call    FillRect
    add     bx, 256
    dec     cx
    jz      ._lskip_115
    jmp     .hill_loop
._lskip_115:

    ; 3. Visible Tilemap (Rows 1..11, 21 columns starting at camera_x / 16)
    mov     cx, [camera_x]
    shr     cx, 4
    mov     dx, cx
    add     dx, 21
    cmp     dx, LEVEL_COLS
    jle     .col_loop
    mov     dx, LEVEL_COLS
.col_loop:
    cmp     cx, dx
    jl      ._jskip_116
    jmp     .tiles_done
._jskip_116:

    mov     bx, 1                       ; Row 1..11 (Row 0 is HUD)
.row_loop:
    cmp     bx, LEVEL_ROWS
    jl      ._jskip_117
    jmp     .next_col
._jskip_117:

    push    dx
    mov     ax, bx
    mov     dx, LEVEL_COLS
    mul     dx
    add     ax, cx
    mov     si, ax
    mov     al, [level_map + si]
    pop     dx

    cmp     al, TILE_EMPTY
    jne     ._jskip_118
    jmp     .next_row
._jskip_118:

    push    bx
    push    dx
    mov     dx, bx
    shl     dx, 4                       ; screen_y = row * 16
    mov     bx, cx
    shl     bx, 4
    sub     bx, [camera_x]              ; screen_x = col * 16 - camera_x
    call    DrawTile
    pop     dx
    pop     bx

.next_row:
    inc     bx
    jmp     .row_loop
.next_col:
    inc     cx
    jmp     .col_loop
.tiles_done:

    ; 4. Pop-Up Coin Animation (from '?' block)
    cmp     byte [pop_coin_timer], 0
    je      .draw_mush
    mov     ax, [pop_coin_x]
    sub     ax, [camera_x]
    push    ax
    push    word [pop_coin_y]
    push    16
    push    spr_coin
    push    02h
    call    DrawSprite

.draw_mush:
    ; 5. Active Mushroom Power-Up
    cmp     byte [mush_active], 1
    jne     .draw_enemies
    mov     ax, [mush_x]
    sub     ax, [camera_x]
    push    ax
    push    word [mush_y]
    push    16
    push    spr_mushroom
    push    02h
    call    DrawSprite

.draw_enemies:
    ; 6. Active Enemies (Goomba, Flat Goomba, Koopa, Shell)
    mov     si, enemies
    mov     cx, MAX_ENEMIES
.en_loop:
    cmp     byte [si], ETYPE_NONE
    jne     ._jskip_119
    jmp     .next_en
._jskip_119:

    mov     ax, [si+4]
    sub     ax, [camera_x]
    cmp     ax, -16
    jge     ._jskip_120
    jmp     .next_en
._jskip_120:
    cmp     ax, SCREEN_W
    jl      ._jskip_121
    jmp     .next_en
._jskip_121:

    mov     bx, spr_goomba
    cmp     byte [si+1], ESTATE_FLAT
    jne     .chk_koopa_spr
    mov     bx, spr_goomba_flat
    jmp     .push_en_spr
.chk_koopa_spr:
    cmp     byte [si], ETYPE_KOOPA
    jne     .push_en_spr
    mov     bx, spr_koopa
    cmp     byte [si+1], ESTATE_SHELL
    je      .use_shell_spr
    cmp     byte [si+1], ESTATE_SLIDE
    jne     .push_en_spr
.use_shell_spr:
    mov     bx, spr_shell

.push_en_spr:
    xor     dx, dx
    mov     dl, [anim_tick]
    shr     dl, 5
    and     dl, 1
    or      dl, 02h

    push    ax
    push    word [si+6]
    push    16
    push    bx
    push    dx
    call    DrawSprite

.next_en:
    add     si, ENEMY_SIZE
    dec     cx
    jz      ._lskip_122
    jmp     .en_loop
._lskip_122:

    ; 7. Mario Sprite (blinks every 2 frames during 2s invulnerability)
    cmp     byte [mario_invuln], 0
    je      .draw_mario
    test    byte [anim_tick], 08h
    jz      ._jskip_123
    jmp     .draw_bars
._jskip_123:

.draw_mario:
    call    GetMarioHeight
    mov     cx, ax                      ; SMALL_MARIO_H (16) or SUPER_MARIO_H (24)
    mov     bx, spr_super_mario
    cmp     cx, SUPER_MARIO_H
    jne     ._jskip_124
    jmp     .mario_flags
._jskip_124:

    ; Small Mario pose selection (Stand / Run / Jump)
    mov     bx, spr_mario_jump
    cmp     byte [mario_on_ground], 0
    je      .mario_flags
    mov     bx, spr_mario_stand
    cmp     word [mario_vx], 0
    je      .mario_flags
    test    byte [anim_tick], 10h
    jz      .mario_flags
    mov     bx, spr_mario_run

.mario_flags:
    xor     dx, dx
    mov     dl, 1
    sub     dl, [mario_facing]
    or      dl, 02h                     ; Clip below HUD

    mov     ax, [mario_x]
    sub     ax, [camera_x]
    push    ax
    push    word [mario_y]
    push    cx
    push    bx
    push    dx
    call    DrawSprite

.draw_bars:
    ; 8. Bottom 8-pixel black margin (y = 192..199)
    push    0
    push    192
    push    SCREEN_W
    push    8
    push    COL_BLACK
    call    FillRect

    ; 9. Top 16-pixel HUD strip
    call    DrawHUD

    pop     si
    pop     dx
    pop     cx
    pop     bx
    pop     ax
    ret
