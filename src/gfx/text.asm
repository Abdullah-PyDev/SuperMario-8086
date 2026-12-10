; ============================================================================
; TEXT & NUMBER RENDERING (8x8 Bitmap Font in Frame Buffer, Zero Flicker)
; ============================================================================
DrawChar:
    push    ax
    push    bx
    push    cx
    push    dx
    push    si
    push    di
    push    es

    cmp     al, 32
    jge     ._jskip_23
    jmp     .done
._jskip_23:
    cmp     al, 90
    jle     ._jskip_24
    jmp     .done
._jskip_24:

    sub     al, 32
    xor     ah, ah
    shl     ax, 3
    mov     si, font_8x8
    add     si, ax

    mov     es, [buffer_seg]
    mov     ch, 8

.row_loop:
    cmp     dx, 0
    jge     ._jskip_25
    jmp     .next_row
._jskip_25:
    cmp     dx, SCREEN_H
    jl      ._jskip_26
    jmp     .done
._jskip_26:

    mov     ax, dx
    shl     ax, 6
    mov     di, ax
    shl     ax, 2
    add     di, ax

    mov     ah, [si]
    push    bx
    push    dx
    mov     dl, 8

.bit_loop:
    test    ah, 80h
    jz      .skip_px
    cmp     bx, 0
    jl      .skip_px
    cmp     bx, SCREEN_W
    jge     .skip_px
    mov     [es:di + bx], cl
.skip_px:
    shl     ah, 1
    inc     bx
    dec     dl
    jnz     .bit_loop

    pop     dx
    pop     bx

.next_row:
    inc     si
    inc     dx
    dec     ch
    jz      ._jskip_27
    jmp     .row_loop
._jskip_27:

.done:
    pop     es
    pop     di
    pop     si
    pop     dx
    pop     cx
    pop     bx
    pop     ax
    ret

DrawString:
    push    ax
    push    bx
    push    si

    cld
.loop:
    lodsb
    cmp     al, 0
    je      .done
    call    DrawChar
    add     bx, 8
    jmp     .loop

.done:
    pop     si
    pop     bx
    pop     ax
    ret

DrawBigString:
    push    ax
    push    bx
    push    cx
    push    dx
    push    si
    push    di

    cld
.char_loop:
    lodsb
    cmp     al, 0
    jne     ._jskip_28
    jmp     .done
._jskip_28:
    cmp     al, 32
    jne     ._jskip_29
    jmp     .advance_char
._jskip_29:

    sub     al, 32
    xor     ah, ah
    shl     ax, 3
    mov     di, font_8x8
    add     di, ax

    push    dx
    mov     ch, 8
.r_loop:
    mov     ah, [di]
    push    bx
    push    cx
    mov     cl, 8
.c_loop:
    test    ah, 80h
    jz      .no_dot
    pop     cx
    push    cx
    push    bx
    push    dx
    push    2
    push    2
    xor     ch, ch
    push    cx
    call    FillRect
.no_dot:
    shl     ah, 1
    add     bx, 2
    dec     cl
    jz      ._jskip_30
    jmp     .c_loop
._jskip_30:
    pop     cx
    pop     bx

    inc     di
    add     dx, 2
    dec     ch
    jz      ._jskip_31
    jmp     .r_loop
._jskip_31:
    pop     dx

.advance_char:
    add     bx, 16
    jmp     .char_loop

.done:
    pop     di
    pop     si
    pop     dx
    pop     cx
    pop     bx
    pop     ax
    ret

WordToDecStr:
    push    ax
    push    bx
    push    cx
    push    dx
    push    di

    mov     cx, 6
    mov     bx, 10
.push_loop:
    xor     dx, dx
    div     bx
    add     dl, '0'
    push    dx
    loop    .push_loop

    mov     di, num_buf
    mov     cx, 6
.pop_loop:
    pop     dx
    mov     [di], dl
    inc     di
    loop    .pop_loop

    pop     di
    pop     dx
    pop     cx
    pop     bx
    pop     ax
    ret

DWordToDecStr:
    push    ax
    push    bx
    push    cx
    push    dx
    push    si
    push    di

    mov     si, dx                      ; High word
    mov     di, ax                      ; Low word
    mov     cx, 6
    mov     bx, 10

.div32_loop:
    mov     ax, si
    xor     dx, dx
    div     bx
    mov     si, ax

    mov     ax, di
    div     bx
    mov     di, ax

    add     dl, '0'
    push    dx
    loop    .div32_loop

    mov     di, num_buf
    mov     cx, 6
.pop32_loop:
    pop     dx
    mov     [di], dl
    inc     di
    loop    .pop32_loop

    pop     di
    pop     si
    pop     dx
    pop     cx
    pop     bx
    pop     ax
    ret
