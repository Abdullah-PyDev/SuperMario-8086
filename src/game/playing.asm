; ============================================================================
; Procedure: DoStatePlaying
; ============================================================================
DoStatePlaying:
    ; ESC -> Return to Title
    cmp     byte [esc_edge], 1
    jne     .chk_pause
    mov     byte [game_state], STATE_TITLE
    ret

.chk_pause:
    cmp     byte [key_state + KEY_P], 1
    jne     .rel_pause
    cmp     byte [lock_p], 1
    je      .chk_debug
    mov     byte [lock_p], 1
    mov     byte [game_state], STATE_PAUSED
    ret
.rel_pause:
    mov     byte [lock_p], 0

.chk_debug:
    cmp     byte [key_state + KEY_F1], 1
    jne     .chk_f2
    mov     word [game_time], 5
.chk_f2:
    cmp     byte [key_state + KEY_F2], 1
    jne     .chk_f3
    mov     byte [mario_coins], 99
.chk_f3:
    cmp     byte [key_state + KEY_F3], 1
    je      ._jskip_41
    jmp     .rel_f3
._jskip_41:
    cmp     byte [lock_debug], 1
    jne     ._jskip_42
    jmp     .update_mario
._jskip_42:
    mov     byte [lock_debug], 1
    cmp     byte [mario_hp], 1
    jne     .shrink_dbg
    sub     word [mario_y], GROW_DELTA_H
    mov     byte [mario_hp], 2
    mov     byte [mario_form], 1
    jmp     .update_mario
.shrink_dbg:
    add     word [mario_y], GROW_DELTA_H
    mov     byte [mario_hp], 1
    mov     byte [mario_form], 0
    jmp     .update_mario
.rel_f3:
    mov     byte [lock_debug], 0

.update_mario:
    call    UpdateMarioPhysics
    cmp     byte [game_state], STATE_PLAYING
    je      ._jskip_alive1
    ret
._jskip_alive1:

    call    UpdateMushroom
    call    UpdateEnemies
    cmp     byte [game_state], STATE_PLAYING
    je      ._jskip_alive2
    ret
._jskip_alive2:

    call    CheckMapCoins

    ; Decrement pop-up coin animation timer
    cmp     byte [pop_coin_timer], 0
    je      .upd_invuln
    dec     byte [pop_coin_timer]
    test    byte [anim_tick], 1         ; rise 1px every other frame
    jnz     .upd_invuln
    dec     word [pop_coin_y]

.upd_invuln:
    cmp     byte [mario_invuln], 0
    je      .upd_stomp_grace
    dec     byte [mario_invuln]

.upd_stomp_grace:
    cmp     byte [stomp_grace], 0
    je      .upd_clock
    dec     byte [stomp_grace]

.upd_clock:
    ; Real-time 1-second clock: tick_delta = INT 1Ch ticks since last frame
    ; (computed in the main loop, so pausing never banks time)
    mov     ax, [tick_delta]
    mov     bx, 100
    mul     bx
    add     word [sec_accum], ax
    cmp     word [sec_accum], 1821
    jl      .chk_pit_flag
    sub     word [sec_accum], 1821
    cmp     word [game_time], 0
    je      .chk_pit_flag
    dec     word [game_time]
    jnz     .chk_pit_flag
    ; Time reached 0 -> Mario dies
    mov     byte [pit_death_flag], 0
    call    TriggerDeath
    ret

.chk_pit_flag:
    ; Pit death check (feet below bottom of playable screen y >= 192)
    cmp     word [mario_y], 192
    jl      .chk_flagpole
    mov     byte [pit_death_flag], 1
    call    TriggerDeath
    ret

.chk_flagpole:
    ; Flagpole collision at column 110 (world_x = 1760)
    mov     ax, [mario_x]
    add     ax, 13
    cmp     ax, 110 * TILE_SIZE + 4
    jl      .upd_cam
    call    TriggerWinSequence
    ret

.upd_cam:
    call    UpdateCamera
    call    RenderPlaying
    ret
