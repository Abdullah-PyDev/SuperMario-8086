AddScore:
    push    bp
    mov     bp, sp
    push    ax

    mov     ax, [bp+4]
    add     [score_lo], ax
    adc     word [score_hi], 0

    ; Clamp to 999,999 = 000Fh:423Fh
    cmp     word [score_hi], 000Fh
    jb      .done
    ja      .clamp
    cmp     word [score_lo], 423Fh
    jbe     .done
.clamp:
    mov     word [score_hi], 000Fh
    mov     word [score_lo], 423Fh

.done:
    pop     ax
    pop     bp
    ret     2

AwardCoin:
    inc     byte [mario_coins]
    cmp     byte [mario_coins], 100
    jl      .done
    mov     byte [mario_coins], 0
    cmp     byte [mario_lives], 99
    jge     .done
    inc     byte [mario_lives]
    push    ax
    push    bx
    mov     ax, 950
    mov     bl, 4
    call    PlayTone
    pop     bx
    pop     ax
.done:
    ret
