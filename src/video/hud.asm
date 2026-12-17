; =========================================================================
; hud.asm - Score, coins, lives, stomp combo and HUD rendering
; Included from mario.asm. No code outside procedures, no ORG in this file.
; =========================================================================

; -------------------------------------------------------------------------
; Procedure : AddScore
; Purpose   : Add points to the 32-bit score using ADD/ADC, clamped at
;             999,999 (000F423Fh).
; Inputs    : [bp+4] = points (word, unsigned)
; Outputs   : Updates score_lo and score_hi
; Registers : All preserved
; -------------------------------------------------------------------------
AddScore:
    push bp
    mov bp, sp
    push ax

    mov ax, [bp+4]
    add [score_lo], ax
    adc word [score_hi], 0

    cmp word [score_hi], 000Fh
    jb .done
    ja .cap
    cmp word [score_lo], 423Fh
    jbe .done
.cap:
    mov word [score_hi], 000Fh
    mov word [score_lo], 423Fh
.done:
    pop ax
    pop bp
    ret 2

; -------------------------------------------------------------------------
; Procedure : award_extra_life
; Purpose   : Grant 1 extra life if lives < 99.
; Inputs    : None
; Outputs   : Increments lives (max 99)
; Registers : All preserved
; -------------------------------------------------------------------------
award_extra_life:
    push ax
    cmp byte [lives], 99
    jae .done
    inc byte [lives]
    mov ax, SFX_1UP
    push ax
    call play_sound
.done:
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : award_coin
; Purpose   : Increment coin counter; at 100 coins reset to 0 and grant +1UP.
; Inputs    : None
; Outputs   : Updates coins and possibly lives
; Registers : All preserved
; -------------------------------------------------------------------------
award_coin:
    push ax
    inc byte [coins]
    cmp byte [coins], 100
    jb .coin_sfx
    sub byte [coins], 100
    call award_extra_life
    jmp .done
.coin_sfx:
    mov ax, SFX_COIN
    push ax
    call play_sound
.done:
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : award_stomp_combo
; Purpose   : Award stomp-chain points (100..8000) or +1UP at 11+ stomps,
;             then advance stomp_combo.
; Inputs    : None
; Outputs   : Updates score/lives and stomp_combo
; Registers : All preserved
; -------------------------------------------------------------------------
award_stomp_combo:
    push ax
    push bx

    xor bx, bx
    mov bl, [stomp_combo]
    cmp bl, 10
    jae .extra_life
    shl bx, 1
    mov ax, [stomp_table + bx]
    push ax
    call AddScore
    inc byte [stomp_combo]
    jmp .done
.extra_life:
    call award_extra_life
.done:
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : draw_hud
; Purpose   : Render the fixed 16-pixel top HUD strip (SCORE, COINS, WORLD,
;             TIME, LIVES, and two HEALTH hearts).
; Inputs    : None
; Outputs   : Draws HUD into off-screen frame buffer
; Registers : All preserved
; -------------------------------------------------------------------------
draw_hud:
    push ax
    push bx
    push cx
    push dx
    push si

    ; Dark navy HUD background (y = 0..14) and divider line (y = 15)
    xor ax, ax
    push ax
    push ax
    mov ax, 320
    push ax
    mov ax, 15
    push ax
    mov ax, 33
    push ax
    call FillRect

    xor ax, ax
    push ax
    mov ax, 15
    push ax
    mov ax, 320
    push ax
    mov ax, 1
    push ax
    mov ax, 18
    push ax
    call FillRect

    ; Column labels on text row 0
    xor ax, ax
    mov bx, 8
    push ax
    mov dx, 1
    push dx
    push bx
    mov dx, hud_lbl_score
    push dx
    call print_at_color

    push ax
    mov dx, 9
    push dx
    push bx
    mov dx, hud_lbl_coins
    push dx
    call print_at_color

    push ax
    mov dx, 16
    push dx
    push bx
    mov dx, hud_lbl_world
    push dx
    call print_at_color

    push ax
    mov dx, 23
    push dx
    push bx
    mov dx, hud_lbl_time
    push dx
    call print_at_color

    push ax
    mov dx, 29
    push dx
    push bx
    mov dx, hud_lbl_lives
    push dx
    call print_at_color

    ; 6-digit score on row 1
    mov ax, 1
    push ax
    push ax
    mov ax, 36
    push ax
    call draw_score_6digit

    ; Coin icon and 2-digit coin counter
    mov ax, 72
    push ax
    mov ax, 8
    push ax
    mov ax, spr_hud_coin
    push ax
    call blit_8x8_hud

    mov dx, 1
    push dx
    mov dx, 11
    push dx
    mov dx, 25
    push dx
    xor ax, ax
    mov al, [coins]
    push ax
    mov dx, 2
    push dx
    call draw_uint_padded

    ; World name 1-1
    mov ax, 1
    push ax
    mov ax, 17
    push ax
    mov ax, 8
    push ax
    mov ax, hud_val_world
    cmp byte [current_level], 0
    je .world_name
    mov ax, hud_val_world2
.world_name:
    push ax
    call print_at_color

    ; 3-digit timer (blinks red below 100 s)
    mov ax, [game_seconds]
    cmp ax, 100
    jae .draw_time_normal
    test byte [global_frame], 08h
    jnz .skip_time_blink
    mov bx, 9
    jmp .draw_time_val
.draw_time_normal:
    mov bx, 8
.draw_time_val:
    mov dx, 1
    push dx
    mov dx, 23
    push dx
    push bx
    push ax
    mov dx, 3
    push dx
    call draw_uint_padded
.skip_time_blink:

    ; Lives counter
    mov ax, 1
    push ax
    mov ax, 29
    push ax
    mov ax, 8
    push ax
    mov ax, hud_val_x
    push ax
    call print_at_color

    mov dx, 1
    push dx
    mov dx, 30
    push dx
    mov dx, 12
    push dx
    xor ax, ax
    mov al, [lives]
    push ax
    mov dx, 2
    push dx
    call draw_uint_padded

    ; Health hearts (2 icons)
    mov si, spr_heart_full
    cmp byte [game_state], ST_DYING
    jne .draw_h1
    mov si, spr_heart_empty
.draw_h1:
    mov ax, 282
    push ax
    mov ax, 4
    push ax
    push si
    call blit_8x8_hud

    mov si, spr_heart_empty
    cmp byte [power_state], 1
    jne .draw_h2
    mov si, spr_heart_full
.draw_h2:
    mov ax, 294
    push ax
    mov ax, 4
    push ax
    push si
    call blit_8x8_hud

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : blit_8x8_hud
; Purpose   : Draw an 8x8 sprite (colour 0 transparent) into the buffer.
; Inputs    : [bp+8] = x, [bp+6] = y, [bp+4] = sprite address
; Outputs   : Pixels written to buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
blit_8x8_hud:
    push bp
    mov bp, sp
    push ax
    push cx
    push dx
    push si
    push di
    push es

    mov ax, [buffer_seg]
    mov es, ax

    ; Compute y * 320 + x using shifts (y*256 + y*64 + x)
    mov ax, [bp+6]
    mov di, ax
    mov cl, 8
    shl di, cl
    mov cl, 6
    shl ax, cl
    add di, ax
    add di, [bp+8]

    mov si, [bp+4]
    mov dx, 8
.rloop:
    mov cx, 8
.cloop:
    lodsb
    or al, al
    jz .skip
    mov [es:di], al
.skip:
    inc di
    loop .cloop
    add di, 312
    dec dx
    jnz .rloop

    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop ax
    pop bp
    ret 6

; -------------------------------------------------------------------------
; Procedure : draw_uint_padded
; Purpose   : Print an unsigned 16-bit integer zero-padded to width digits
;             by pushing remainders on the stack and popping in order.
; Inputs    : [bp+12]=row, [bp+10]=col, [bp+8]=color, [bp+6]=val, [bp+4]=width
; Outputs   : Renders digits into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
draw_uint_padded:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push di

    mov ax, [bp+6]
    mov cx, [bp+4]
    mov bx, 10
.div_loop:
    xor dx, dx
    div bx
    add dl, '0'
    push dx
    loop .div_loop

    mov cx, [bp+4]              ; width again (digits are on the stack)
    mov di, num_buf
.pop_loop:
    pop ax
    mov [di], al
    inc di
    loop .pop_loop
    mov byte [di], 0

    push word [bp+12]
    push word [bp+10]
    push word [bp+8]
    mov ax, num_buf
    push ax
    call print_at_color

    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 10

; -------------------------------------------------------------------------
; Procedure : draw_score_6digit
; Purpose   : Print the 32-bit score zero-padded to 6 digits by pushing
;             remainders onto the stack and popping them in order.
; Inputs    : [bp+8]=row, [bp+6]=col, [bp+4]=color
; Outputs   : Renders 6-digit score into buffer_seg
; Registers : All preserved
; -------------------------------------------------------------------------
draw_score_6digit:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov ax, [score_lo]
    mov dx, [score_hi]
    mov cx, 6
    mov bx, 10

.div32_loop:
    push cx
    mov cx, ax
    mov ax, dx
    xor dx, dx
    div bx
    xchg ax, cx
    div bx
    mov si, dx
    mov dx, cx
    pop cx
    add si, '0'
    push si
    loop .div32_loop

    mov cx, 6
    mov di, num_buf
.pop_loop:
    pop ax
    mov [di], al
    inc di
    loop .pop_loop
    mov byte [di], 0

    push word [bp+8]
    push word [bp+6]
    push word [bp+4]
    mov ax, num_buf
    push ax
    call print_at_color

    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 6
