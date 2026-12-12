; =========================================================================
; sound.asm - Non-blocking PC speaker sound effects (PIT Ch.2 + Port 61h)
; Included from mario.asm. No code outside procedures, no ORG in this file.
; =========================================================================

; -------------------------------------------------------------------------
; Procedure : init_sound
; Purpose   : Save initial PPI port 61h speaker bits, silence the speaker,
;             and reset sound sequencer state.
; Inputs    : None
; Outputs   : Sets old_port61 and clears sfx_* variables
; Registers : All preserved
; -------------------------------------------------------------------------
init_sound:
    push ax

    in al, 61h
    and al, 03h
    mov [old_port61], al
    call stop_sound

    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : shutdown_sound
; Purpose   : Silence PC speaker and restore original port 61h bits on exit.
; Inputs    : None
; Outputs   : Restores port 61h bits 0..1 and clears sfx_active
; Registers : All preserved
; -------------------------------------------------------------------------
shutdown_sound:
    push ax

    call stop_sound
    in al, 61h
    and al, 0FCh
    or al, [old_port61]
    out 61h, al

    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : stop_sound
; Purpose   : Immediately disable PC speaker output and clear active SFX.
; Inputs    : None
; Outputs   : Clears port 61h bits 0..1 and sfx_active/sfx_prio/sfx_wait
; Registers : All preserved
; -------------------------------------------------------------------------
stop_sound:
    push ax

    in al, 61h
    and al, 0FCh
    out 61h, al

    mov byte [sfx_active], 0
    mov byte [sfx_prio], 0
    mov byte [sfx_wait], 0
    mov word [sfx_ptr], 0

    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : set_speaker_divisor
; Purpose   : Program PIT Channel 2 with a frequency divisor and gate the
;             PC speaker on (divisor = 0 silences without clearing sfx).
; Inputs    : [bp+4] = PIT divisor (word; 0 = rest/silence)
; Outputs   : Updates PIT channel 2 and port 61h
; Registers : All preserved
; -------------------------------------------------------------------------
set_speaker_divisor:
    push bp
    mov bp, sp
    push ax

    mov ax, [bp+4]
    or ax, ax
    jz .mute_rest

    push ax
    mov al, 0B6h
    out 43h, al
    pop ax
    out 42h, al
    mov al, ah
    out 42h, al

    in al, 61h
    or al, 03h
    out 61h, al
    jmp .done

.mute_rest:
    in al, 61h
    and al, 0FCh
    out 61h, al

.done:
    pop ax
    pop bp
    ret 2

; -------------------------------------------------------------------------
; Procedure : play_sound
; Purpose   : Trigger a sound effect by ID if its priority is >= the
;             currently playing effect.
; Inputs    : [bp+4] = sfx_id (word, 1..SFX_COUNT)
; Outputs   : Initializes sfx_active, sfx_prio, sfx_ptr, sfx_wait
; Registers : All preserved
; -------------------------------------------------------------------------
play_sound:
    push bp
    mov bp, sp
    push ax
    push bx
    push si

    mov bx, [bp+4]
    cmp bx, 1
    jb .done
    cmp bx, SFX_COUNT
    ja .done

    mov al, [sfx_prio_table + bx]
    cmp byte [sfx_active], 0
    je .start_sfx
    cmp al, [sfx_prio]
    jb .done

.start_sfx:
    mov [sfx_active], bl
    mov [sfx_prio], al
    shl bx, 1
    mov si, [sfx_seq_table + bx]
    mov [sfx_ptr], si
    mov byte [sfx_wait], 0

.done:
    pop si
    pop bx
    pop ax
    pop bp
    ret 2

; -------------------------------------------------------------------------
; Procedure : update_sound
; Purpose   : Advance the active PC speaker sound sequence by one 30 Hz
;             frame without blocking or delay loops.
; Inputs    : None
; Outputs   : Updates PIT/speaker and sfx_* sequencer state
; Registers : All preserved
; -------------------------------------------------------------------------
update_sound:
    cmp byte [sfx_active], 0
    jne .active
    ret

.active:
    push ax
    push si

    cmp byte [sfx_wait], 0
    je .next_step
    dec byte [sfx_wait]
    jnz .done

.next_step:
    mov si, [sfx_ptr]
    mov ax, [si]
    cmp ax, 0FFFFh
    je .end_seq

    push ax
    call set_speaker_divisor

    mov al, [si + 2]
    mov [sfx_wait], al
    add word [sfx_ptr], 4
    jmp .done

.end_seq:
    call stop_sound

.done:
    pop si
    pop ax
    ret

; =========================================================================
; SOUND EFFECT PRIORITY & SEQUENCE TABLES (divisor, frames; 0FFFFh = end)
; =========================================================================
sfx_prio_table:
    db 0                        ; 0: SFX_NONE
    db 2                        ; 1: SFX_JUMP
    db 2                        ; 2: SFX_COIN
    db 2                        ; 3: SFX_STOMP
    db 2                        ; 4: SFX_KICK
    db 2                        ; 5: SFX_BREAK
    db 3                        ; 6: SFX_MUSHROOM
    db 3                        ; 7: SFX_HURT
    db 4                        ; 8: SFX_DIE
    db 4                        ; 9: SFX_FLAG
    db 4                        ; 10: SFX_1UP
    db 1                        ; 11: SFX_MENU
    db 1                        ; 12: SFX_BUMP

sfx_seq_table:
    dw 0
    dw sfx_seq_jump
    dw sfx_seq_coin
    dw sfx_seq_stomp
    dw sfx_seq_kick
    dw sfx_seq_break
    dw sfx_seq_mushroom
    dw sfx_seq_hurt
    dw sfx_seq_die
    dw sfx_seq_flag
    dw sfx_seq_1up
    dw sfx_seq_menu
    dw sfx_seq_bump

sfx_seq_jump:
    dw 3616,1, 2712,1, 2032,1, 1522,1, 0FFFFh

sfx_seq_coin:
    dw 1208,2, 905,5, 0FFFFh

sfx_seq_stomp:
    dw 3044,1, 4058,1, 6088,1, 0FFFFh

sfx_seq_kick:
    dw 2712,1, 1808,1, 3616,1, 0FFFFh

sfx_seq_break:
    dw 5424,1, 8116,1, 10847,1, 7231,1, 12175,1, 0FFFFh

sfx_seq_mushroom:
    dw 2280,2, 1810,2, 1522,2, 1140,2, 905,3, 0FFFFh

sfx_seq_hurt:
    dw 2280,2, 3044,2, 4560,2, 6088,3, 0FFFFh

sfx_seq_die:
    dw 2416,2, 0,1, 2416,2, 2280,2, 2032,2, 1810,3
    dw 2032,2, 2280,2, 2712,3, 3044,3, 3616,5, 0FFFFh

sfx_seq_flag:
    dw 2280,3, 1810,3, 1522,3, 1140,4, 1522,2, 1140,8, 0FFFFh

sfx_seq_1up:
    dw 1810,2, 1522,2, 905,2, 1140,2, 1016,2, 761,4, 0FFFFh

sfx_seq_menu:
    dw 1356,1, 0FFFFh

sfx_seq_bump:
    dw 8523,2, 0FFFFh
