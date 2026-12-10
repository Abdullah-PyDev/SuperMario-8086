; ============================================================================
; VIDEO BUFFER & STACK-PARAMETERIZED GRAPHICS PRIMITIVES
; ============================================================================
WaitVSync:
    push    ax
    push    dx
    mov     dx, 3DAh
.wait_end:
    in      al, dx
    test    al, 08h
    jnz     .wait_end
.wait_start:
    in      al, dx
    test    al, 08h
    jz      .wait_start
    pop     dx
    pop     ax
    ret

ClearBuffer:
    push    ax
    push    cx
    push    di
    push    es

    cld
    mov     es, [buffer_seg]
    xor     di, di
    mov     ah, al
    mov     cx, (SCREEN_W * SCREEN_H) / 2
    rep     stosw

    pop     es
    pop     di
    pop     cx
    pop     ax
    ret

FlipBuffer:
    push    cx
    push    si
    push    di
    push    ds
    push    es

    cld
    mov     ax, VRAM_SEG
    mov     es, ax
    mov     ds, [buffer_seg]
    xor     si, si
    xor     di, di
    mov     cx, (SCREEN_W * SCREEN_H) / 2
    rep     movsw

    pop     es
    pop     ds
    pop     di
    pop     si
    pop     cx
    ret
