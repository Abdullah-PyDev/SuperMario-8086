; =========================================================================
; mario.asm - SUPER MARIO ENGINE (16-bit Real Mode x86, NASM + DOSBox)
; Build: nasm -f bin -I src/ src/mario.asm -o MARIO.COM
; Run:   DOSBox 0.74-3 -> MARIO.COM
; =========================================================================
BITS 16
CPU 8086
ORG 100h

jmp near start

%include "data/data.asm"
%include "system/timer.asm"
%include "system/keyboard.asm"
%include "video/graphics.asm"
%include "data/sprites.asm"
%include "game/camera.asm"
%include "video/hud.asm"
%include "game/player.asm"
%include "game/collis.asm"
%include "game/enemies.asm"
%include "game/level.asm"
%include "game/level2.asm"
%include "system/sound.asm"
%include "video/menu.asm"

; -------------------------------------------------------------------------
; State jump table indexed by game_state (0..7)
; -------------------------------------------------------------------------
state_jump_table:
    dw state_do_title           ; ST_TITLE     (0)
    dw state_do_playing         ; ST_PLAYING   (1)
    dw state_do_paused          ; ST_PAUSED    (2)
    dw state_do_dying           ; ST_DYING     (3)
    dw state_do_lifelost        ; ST_LIFELOST  (4)
    dw state_do_flagslide       ; ST_FLAGSLIDE (5)
    dw state_do_win             ; ST_WIN       (6)
    dw state_do_gameover        ; ST_GAMEOVER  (7)

; =========================================================================
; Procedure : start
; Purpose   : Program entry point; shrink .COM memory block, allocate 64 KB
;             frame buffer segment, install IRQ handlers, switch to VGA
;             Mode 13h, load palette/font, and enter main_loop.
; Inputs    : DOS .COM PSP/CS=DS=SS=ES
; Outputs   : Transfers control to main_loop or exits on allocation error
; Registers : Initializes segment registers and runtime state
; =========================================================================
start:
    cld
    cli
    push cs
    pop ds
    sti

    mov bx, 1000h
    mov ah, 4Ah
    int 21h
    jc alloc_fail

    mov bx, 1000h
    mov ah, 48h
    int 21h
    jc alloc_fail
    mov [buffer_seg], ax

    call install_keyboard
    call install_timer
    call init_sound

    mov ax, 0013h
    int 10h

    call set_palette
    call load_font
    call init_new_game
    mov byte [game_state], ST_TITLE
    mov byte [menu_cursor], 0
    mov byte [controls_view], 0
    mov byte [coltest_view], 0

; =========================================================================
; Main timer-driven game loop using indexed state jump table
; =========================================================================
main_loop:
    cmp byte [quit_flag], 1
    je exit_game

    call wait_frame_tick

    xor bh, bh
    mov bl, [game_state]
    cmp bl, ST_GAMEOVER
    ja main_loop
    shl bx, 1
    call [state_jump_table + bx]
    call update_sound
    jmp main_loop

alloc_fail:
    mov ax, 0003h
    int 10h
    mov dx, str_alloc_err
    mov ah, 09h
    int 21h
    mov ax, 4C01h
    int 21h

; =========================================================================
; Procedure : exit_game
; Purpose   : Restore timer/keyboard vectors and PIT rate, restore 80x25
;             text mode, free frame buffer segment, and return to DOS.
; Inputs    : None
; Outputs   : Terminates program with DOS exit code 0
; Registers : Does not return
; =========================================================================
exit_game:
    call shutdown_sound
    call restore_timer
    call restore_keyboard

    mov ax, 0003h
    int 10h

    mov ax, [buffer_seg]
    or ax, ax
    jz .dos_exit
    mov es, ax
    mov ah, 49h
    int 21h

.dos_exit:
    mov ax, 4C00h
    int 21h
