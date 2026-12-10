; ============================================================================
; Procedure: PlayTone / UpdateSound
; ============================================================================
PlayTone:
    push    ax
    push    dx
    mov     dx, ax
    mov     al, 0B6h
    out     43h, al
    mov     al, dl
    out     42h, al
    mov     al, dh
    out     42h, al

    in      al, 61h
    or      al, 03h
    out     61h, al

    mov     [sound_ticks], bl
    pop     dx
    pop     ax
    ret

UpdateSound:
    cmp     byte [sound_ticks], 0
    je      .done
    dec     byte [sound_ticks]
    jnz     .done
    in      al, 61h
    and     al, 0FCh
    out     61h, al
.done:
    ret
