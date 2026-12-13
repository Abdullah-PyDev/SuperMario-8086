; =========================================================================
; keyboard.asm - INT 09h IRQ1 with 128-byte key-state and press-edge tables
; Included from mario.asm. No code outside procedures, no ORG in this file.
; =========================================================================

; -------------------------------------------------------------------------
; Procedure : install_keyboard
; Purpose   : Save old INT 09h vector and install custom key_irq handler.
; Inputs    : None
; Outputs   : Sets old_int09_off/seg and kb_installed = 1
; Registers : All preserved
; -------------------------------------------------------------------------
install_keyboard:
    push ax
    push bx
    push dx
    push ds
    push es

    mov ax, 3509h
    int 21h
    mov [old_int09_off], bx
    mov [old_int09_seg], es

    cli
    push cs
    pop ds
    mov dx, key_irq
    mov ax, 2509h
    int 21h
    mov byte [kb_installed], 1
    sti

    pop es
    pop ds
    pop dx
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : restore_keyboard
; Purpose   : Restore the original BIOS INT 09h vector using LDS DX before
;             overwriting DS.
; Inputs    : None
; Outputs   : Clears kb_installed = 0
; Registers : All preserved
; -------------------------------------------------------------------------
restore_keyboard:
    cmp byte [kb_installed], 0
    je .done
    push ax
    push dx
    push ds

    cli
    lds dx, [old_int09_off]
    mov ax, 2509h
    int 21h
    sti

    pop ds
    pop dx
    pop ax
    mov byte [kb_installed], 0
.done:
    ret

; -------------------------------------------------------------------------
; Procedure : key_irq
; Purpose   : INT 09h handler; ignores 0E0h prefix, updates 128-byte
;             key_state and key_edge tables indexed by scan code, sends EOI.
; Inputs    : Port 60h scan code
; Outputs   : Updates key_state[code] and key_edge[code]
; Registers : All preserved (interrupt handler)
; -------------------------------------------------------------------------
key_irq:
    push ax
    push bx

    in al, 60h
    cmp al, 0E0h
    je .eoi

    mov ah, al
    and al, 7Fh
    xor bh, bh
    mov bl, al

    test ah, 80h
    jnz .released

    cmp byte [cs:key_state + bx], 1
    je .eoi
    mov byte [cs:key_state + bx], 1
    mov byte [cs:key_edge + bx], 1
    jmp .eoi

.released:
    mov byte [cs:key_state + bx], 0

.eoi:
    mov al, 20h
    out 20h, al
    pop bx
    pop ax
    iret

; -------------------------------------------------------------------------
; Procedure : clear_edge_keys
; Purpose   : Clear all 128 press-edge flags in key_edge using REP STOSW.
; Inputs    : None
; Outputs   : Zeroes key_edge[0..127]
; Registers : All preserved
; -------------------------------------------------------------------------
clear_edge_keys:
    push ax
    push cx
    push di
    push es

    push ds
    pop es
    mov di, key_edge
    xor ax, ax
    mov cx, 64
    rep stosw

    pop es
    pop di
    pop cx
    pop ax
    ret
