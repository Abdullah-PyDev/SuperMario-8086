PutPixel:
    push    bp
    mov     bp, sp
    push    ax
    push    bx
    push    di
    push    es

    mov     bx, [bp+8]                  ; x
    cmp     bx, 0
    jge     ._jskip_6
    jmp     .done
._jskip_6:
    cmp     bx, SCREEN_W
    jl      ._jskip_7
    jmp     .done
._jskip_7:

    mov     ax, [bp+6]                  ; y
    cmp     ax, 0
    jge     ._jskip_8
    jmp     .done
._jskip_8:
    cmp     ax, SCREEN_H
    jl      ._jskip_9
    jmp     .done
._jskip_9:

    ; offset = y * 320 + x = (y << 8) + (y << 6) + x
    shl     ax, 6
    mov     di, ax
    shl     ax, 2
    add     di, ax
    add     di, bx

    mov     es, [buffer_seg]
    mov     al, [bp+4]
    mov     [es:di], al

.done:
    pop     es
    pop     di
    pop     bx
    pop     ax
    pop     bp
    ret     6

FillRect:
    push    bp
    mov     bp, sp
    push    ax
    push    bx
    push    cx
    push    dx
    push    si
    push    di
    push    es

    cld
    mov     si, [bp+12]                 ; x
    mov     bx, [bp+10]                 ; y
    mov     cx, [bp+8]                  ; w
    mov     dx, [bp+6]                  ; h

    cmp     cx, 0
    jg      ._jskip_10
    jmp     .done
._jskip_10:
    cmp     dx, 0
    jg      ._jskip_11
    jmp     .done
._jskip_11:

    ; Left clip
    cmp     si, 0
    jge     .chk_right
    add     cx, si
    xor     si, si
    cmp     cx, 0
    jg      ._jskip_12
    jmp     .done
._jskip_12:
.chk_right:
    cmp     si, SCREEN_W
    jl      ._jskip_13
    jmp     .done
._jskip_13:
    mov     ax, si
    add     ax, cx
    cmp     ax, SCREEN_W
    jle     .chk_top
    mov     cx, SCREEN_W
    sub     cx, si
    cmp     cx, 0
    jg      ._jskip_14
    jmp     .done
._jskip_14:

    ; Top clip
.chk_top:
    cmp     bx, 0
    jge     .chk_bottom
    add     dx, bx
    xor     bx, bx
    cmp     dx, 0
    jg      ._jskip_15
    jmp     .done
._jskip_15:
.chk_bottom:
    cmp     bx, SCREEN_H
    jl      ._jskip_16
    jmp     .done
._jskip_16:
    mov     ax, bx
    add     ax, dx
    cmp     ax, SCREEN_H
    jle     .draw_setup
    mov     dx, SCREEN_H
    sub     dx, bx
    cmp     dx, 0
    jg      ._jskip_17
    jmp     .done
._jskip_17:

.draw_setup:
    mov     es, [buffer_seg]
.row_loop:
    mov     ax, bx
    shl     ax, 6
    mov     di, ax
    shl     ax, 2
    add     di, ax
    add     di, si

    push    cx
    mov     al, [bp+4]
    rep     stosb
    pop     cx

    inc     bx
    dec     dx
    jz      ._jskip_18
    jmp     .row_loop
._jskip_18:

.done:
    pop     es
    pop     di
    pop     si
    pop     dx
    pop     cx
    pop     bx
    pop     ax
    pop     bp
    ret     10

DrawRectBorder:
    push    bp
    mov     bp, sp
    push    ax
    push    bx

    ; Top edge
    push    word [bp+12]
    push    word [bp+10]
    push    word [bp+8]
    push    1
    push    word [bp+4]
    call    FillRect

    ; Bottom edge
    mov     ax, [bp+10]
    add     ax, [bp+6]
    dec     ax
    push    word [bp+12]
    push    ax
    push    word [bp+8]
    push    1
    push    word [bp+4]
    call    FillRect

    ; Left edge
    push    word [bp+12]
    push    word [bp+10]
    push    1
    push    word [bp+6]
    push    word [bp+4]
    call    FillRect

    ; Right edge
    mov     ax, [bp+12]
    add     ax, [bp+8]
    dec     ax
    push    ax
    push    word [bp+10]
    push    1
    push    word [bp+6]
    push    word [bp+4]
    call    FillRect

    pop     bx
    pop     ax
    pop     bp
    ret     10

DrawSprite:
    push    bp
    mov     bp, sp
    push    ax
    push    bx
    push    cx
    push    dx
    push    si
    push    di
    push    es

    mov     es, [buffer_seg]
    mov     si, [bp+6]                  ; Sprite bitmap address
    xor     dx, dx                      ; DX = row index (0..height-1)

.row_loop:
    cmp     dx, [bp+8]
    jl      ._jskip_19
    jmp     .done
._jskip_19:

    mov     bx, [bp+10]
    add     bx, dx                      ; BX = screen_y
    xor     ax, ax
    test    word [bp+4], 02h
    jz      .chk_min_y
    mov     ax, HUD_HEIGHT
.chk_min_y:
    cmp     bx, ax
    jge     ._jskip_20
    jmp     .next_row
._jskip_20:
    cmp     bx, SCREEN_H
    jl      ._jskip_21
    jmp     .done
._jskip_21:

    ; DI = screen_y * 320
    mov     ax, bx
    shl     ax, 6
    mov     di, ax
    shl     ax, 2
    add     di, ax

    xor     cx, cx                      ; CX = col index (0..15)
.col_loop:
    cmp     cx, 16
    jl      ._jskip_22
    jmp     .next_row
._jskip_22:

    mov     bx, cx
    test    word [bp+4], 01h
    jz      .read_px
    mov     bx, 15
    sub     bx, cx
.read_px:
    mov     al, [si + bx]
    cmp     al, 0
    je      .next_col

    mov     bx, [bp+12]
    add     bx, cx                      ; BX = screen_x
    cmp     bx, 0
    jl      .next_col
    cmp     bx, SCREEN_W
    jge     .next_col

    mov     [es:di + bx], al

.next_col:
    inc     cx
    jmp     .col_loop

.next_row:
    add     si, 16
    inc     dx
    jmp     .row_loop

.done:
    pop     es
    pop     di
    pop     si
    pop     dx
    pop     cx
    pop     bx
    pop     ax
    pop     bp
    ret     10
