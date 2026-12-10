; ============================================================================
; ENTRY POINT
; ============================================================================
start:
    cld
    push    cs
    pop     ds
    push    cs
    pop     es

    ; The 64 KB back buffer lives in the next 64 KB paragraph block above CS.
    ; Make sure DOS actually gave us that much memory (PSP:0002 = top of block).
    mov     ax, cs
    add     ax, 2000h
    jc      .no_mem
    cmp     ax, [ds:0002h]
    ja      .no_mem

    mov     ax, cs
    add     ax, 1000h
    mov     [buffer_seg], ax
    jmp     .mem_ok

.no_mem:
    mov     dx, str_no_mem
    mov     ah, 09h
    int     21h
    mov     ax, 4C01h
    int     21h

.mem_ok:
    ; Build original level map and copy to working map
    call    BuildOriginalMap
    call    ResetMap

    ; Install hardware interrupt handlers (INT 09h Keyboard & INT 1Ch Timer)
    call    InstallKeyboard
    call    InstallTimer

    ; Switch to VGA Mode 13h (320x200, 256 colors)
    mov     ax, 0013h
    int     10h

    mov     byte [game_state], STATE_TITLE
    mov     ax, [tick_counter]
    mov     [last_tick], ax

; ============================================================================
; MAIN GAME LOOP
;   One logic+render step per VGA vertical retrace (~70 Hz). The finished frame
;   is flipped to VRAM right at retrace start, so motion is evenly spaced.
;   The slow 18.2 Hz BIOS tick is only used for real-time things (sound
;   durations and the 1-second HUD clock).
; ============================================================================
main_loop:
    inc     byte [anim_tick]            ; Frame counter (animations / sub-pixel pacing)

    ; Real-time 18.2 Hz pulse for sound durations
    mov     ax, [tick_counter]
    mov     bx, ax
    sub     ax, [last_tick]
    mov     [tick_delta], ax            ; 18.2 Hz ticks elapsed since last frame
    mov     [last_tick], bx
    jz      .no_pulse
    call    UpdateSound
.no_pulse:

    call    PollKeys                    ; Latch taps, compute ESC edge

    ; Dispatch current game state via Jump Table
    xor     bh, bh
    mov     bl, [game_state]
    cmp     bl, STATE_EXIT
    jbe     .valid_state
    mov     bl, STATE_EXIT
.valid_state:
    shl     bx, 1
    call    word [state_jump_table + bx]

    ; Check if EXIT state was entered
    cmp     byte [game_state], STATE_EXIT
    jne     ._jskip_1
    jmp     DoStateExit
._jskip_1:

    ; Synchronize with vertical retrace and blit off-screen buffer to VRAM
    call    WaitVSync
    call    FlipBuffer
    jmp     main_loop

; ============================================================================
; Procedure: DoStateExit
; ============================================================================
DoStateExit:
    in      al, 61h
    and     al, 0FCh
    out     61h, al

    call    RestoreTimer
    call    RestoreKeyboard

    mov     ax, 0003h
    int     10h

    mov     ax, 4C00h
    int     21h

str_no_mem  db 'Not enough free memory (needs ~140 KB).', 13, 10, '$'
