; ============================================================================
; Procedure: InstallKeyboard / RestoreKeyboard / KeyboardISR
; ============================================================================
InstallKeyboard:
    push    ax
    push    bx
    push    dx
    push    es

    mov     ax, 3509h
    int     21h
    mov     [old_int9_off], bx
    mov     [old_int9_seg], es

    mov     ax, 2509h
    mov     dx, KeyboardISR
    int     21h

    pop     es
    pop     dx
    pop     bx
    pop     ax
    ret

RestoreKeyboard:
    push    ax
    push    dx
    push    ds

    mov     dx, [old_int9_off]
    mov     ds, [old_int9_seg]
    mov     ax, 2509h
    int     21h

    pop     ds
    pop     dx
    pop     ax
    ret

KeyboardISR:
    push    ax
    push    bx
    push    ds

    push    cs
    pop     ds

    in      al, 60h
    cmp     al, 0E0h                    ; Ignore extended scan code prefix
    jne     ._jskip_2
    jmp     .ack
._jskip_2:

    mov     bl, al
    and     bx, 007Fh
    test    al, 80h
    jnz     .released

    mov     byte [key_state + bx], 1
    mov     byte [key_defer + bx], 0
    jmp     .ack

.released:
    ; If the game never saw this key down (a very quick tap), keep it "down"
    ; until the next PollKeys so the press is not lost.
    cmp     byte [key_seen + bx], 0
    jne     .release_now
    mov     byte [key_defer + bx], 1
    jmp     .ack
.release_now:
    mov     byte [key_state + bx], 0

.ack:
    mov     al, 20h
    out     20h, al

    pop     ds
    pop     bx
    pop     ax
    iret

; ----------------------------------------------------------------------------
; Procedure: PollKeys   (call once per frame, before the state handler)
;   1. Finish releases that were deferred because the game had not seen them.
;   2. Mark every key currently down as "seen".
;   3. Compute esc_edge (one-frame pulse on a fresh ESC press).
; ----------------------------------------------------------------------------
PollKeys:
    push    ax
    push    cx
    push    si
    cli
    xor     si, si
    mov     cx, 128
.loop:
    cmp     byte [key_defer + si], 0
    je      .no_defer
    mov     byte [key_state + si], 0
    mov     byte [key_defer + si], 0
.no_defer:
    mov     al, [key_state + si]
    mov     [key_seen + si], al
    inc     si
    loop    .loop
    sti

    mov     byte [esc_edge], 0
    cmp     byte [key_state + KEY_ESC], 1
    jne     .esc_up
    cmp     byte [lock_esc], 1
    je      .done
    mov     byte [lock_esc], 1
    mov     byte [esc_edge], 1
    jmp     .done
.esc_up:
    mov     byte [lock_esc], 0
.done:
    pop     si
    pop     cx
    pop     ax
    ret
