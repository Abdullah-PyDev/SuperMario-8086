; ============================================================================
; Procedure: InstallTimer / RestoreTimer / TimerISR
; ============================================================================
InstallTimer:
    push    ax
    push    bx
    push    dx
    push    es

    mov     ax, 351Ch
    int     21h
    mov     [old_int1c_off], bx
    mov     [old_int1c_seg], es

    mov     ax, 251Ch
    mov     dx, TimerISR
    int     21h

    pop     es
    pop     dx
    pop     bx
    pop     ax
    ret

RestoreTimer:
    push    ax
    push    dx
    push    ds

    mov     dx, [old_int1c_off]
    mov     ds, [old_int1c_seg]
    mov     ax, 251Ch
    int     21h

    pop     ds
    pop     dx
    pop     ax
    ret

TimerISR:
    push    ds
    push    cs
    pop     ds
    inc     word [tick_counter]
    pop     ds
    jmp     far [cs:old_int1c_off]
