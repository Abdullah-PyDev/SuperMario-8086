; =========================================================================
; timer.asm - PIT timer (30 Hz) install/restore, timer IRQ, frame sync
; Included from mario.asm. No code outside procedures, no ORG in this file.
; =========================================================================

; -------------------------------------------------------------------------
; Procedure : install_timer
; Purpose   : Save old INT 08h vector, program PIT channel 0 to 30 Hz, and
;             install the custom timer_irq handler.
; Inputs    : None
; Outputs   : Sets old_int08_off/seg and timer_installed = 1
; Registers : All preserved
; -------------------------------------------------------------------------
install_timer:
    push ax
    push bx
    push dx
    push ds
    push es

    mov ax, 3508h
    int 21h
    mov [old_int08_off], bx
    mov [old_int08_seg], es

    cli
    mov al, 36h
    out 43h, al
    mov ax, PIT_DIVISOR
    out 40h, al
    mov al, ah
    out 40h, al

    push cs
    pop ds
    mov dx, timer_irq
    mov ax, 2508h
    int 21h
    mov byte [timer_installed], 1
    sti

    pop es
    pop ds
    pop dx
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : restore_timer
; Purpose   : Restore default 18.2 Hz PIT rate and original INT 08h vector.
; Inputs    : None
; Outputs   : Clears timer_installed = 0
; Registers : All preserved
; -------------------------------------------------------------------------
restore_timer:
    cmp byte [timer_installed], 0
    je .done
    push ax
    push dx
    push ds

    cli
    mov al, 36h
    out 43h, al
    xor al, al
    out 40h, al
    out 40h, al

    lds dx, [old_int08_off]
    mov ax, 2508h
    int 21h
    sti

    pop ds
    pop dx
    pop ax
    mov byte [timer_installed], 0
.done:
    ret

; -------------------------------------------------------------------------
; Procedure : timer_irq
; Purpose   : INT 08h hardware interrupt handler; increments pit_ticks and
;             chains to the BIOS timer handler at ~18.2 Hz.
; Inputs    : Hardware IRQ0
; Outputs   : Increments pit_ticks; updates pit_acc
; Registers : All preserved (interrupt handler)
; -------------------------------------------------------------------------
timer_irq:
    push ax
    inc word [cs:pit_ticks]
    add word [cs:pit_acc], PIT_DIVISOR
    jc .chain_bios
    mov al, 20h
    out 20h, al
    pop ax
    iret
.chain_bios:
    pop ax
    jmp far [cs:old_int08_off]

; -------------------------------------------------------------------------
; Procedure : wait_frame_tick
; Purpose   : Halt CPU until the next 30 Hz timer tick and advance frame count.
; Inputs    : None
; Outputs   : Increments global_frame
; Registers : All preserved
; -------------------------------------------------------------------------
wait_frame_tick:
    push ax
    mov ax, [pit_ticks]
.spin:
    hlt
    cmp ax, [pit_ticks]
    je .spin
    inc word [global_frame]
    pop ax
    ret
