; ============================================================================
; STATE HANDLERS
; ============================================================================
DoStateTitle:
    ; ESC -> EXIT
    cmp     byte [esc_edge], 1
    jne     .chk_up
    mov     byte [game_state], STATE_EXIT
    ret

.chk_up:
    mov     al, [key_state + KEY_UP]
    or      al, [key_state + KEY_W]
    cmp     al, 1
    jne     .rel_up
    cmp     byte [lock_up], 1
    je      .chk_down
    mov     byte [lock_up], 1
    mov     byte [menu_choice], 0
    mov     ax, 1800
    mov     bl, 1
    call    PlayTone
    jmp     .chk_down
.rel_up:
    mov     byte [lock_up], 0

.chk_down:
    mov     al, [key_state + KEY_DOWN]
    or      al, [key_state + KEY_S]
    cmp     al, 1
    jne     .rel_down
    cmp     byte [lock_down], 1
    je      .chk_enter
    mov     byte [lock_down], 1
    mov     byte [menu_choice], 1
    mov     ax, 1800
    mov     bl, 1
    call    PlayTone
    jmp     .chk_enter
.rel_down:
    mov     byte [lock_down], 0

.chk_enter:
    cmp     byte [key_state + KEY_ENTER], 1
    je      ._jskip_35
    jmp     .rel_enter
._jskip_35:
    cmp     byte [lock_enter], 1
    jne     ._jskip_36
    jmp     .render
._jskip_36:
    mov     byte [lock_enter], 1

    cmp     byte [menu_choice], 0
    je      .start_game
    mov     byte [game_state], STATE_EXIT
    ret

.start_game:
    call    StartNewGame
    mov     byte [game_state], STATE_PLAYING
    mov     ax, 1400
    mov     bl, 3
    call    PlayTone
    jmp     .render
.rel_enter:
    mov     byte [lock_enter], 0

.render:
    call    RenderTitle
    ret

DoStatePaused:
    cmp     byte [esc_edge], 1
    jne     .chk_p
    mov     byte [game_state], STATE_TITLE
    ret

.chk_p:
    cmp     byte [key_state + KEY_P], 1
    jne     .rel_p
    cmp     byte [lock_p], 1
    je      .render
    mov     byte [lock_p], 1
    mov     byte [game_state], STATE_PLAYING
    jmp     .render
.rel_p:
    mov     byte [lock_p], 0

.render:
    call    RenderPaused
    ret

DoStateDying:
    ; Ballistic death arc (velocity set by TriggerDeath): same fixed-point
    ; gravity as normal play, but no tile collision.
    mov     ax, [mario_vy]
    add     ax, GRAVITY_FP
    cmp     ax, MAX_FALL_FP
    jle     .dy_store
    mov     ax, MAX_FALL_FP
.dy_store:
    mov     [mario_vy], ax
    add     [mario_y_frac], al
    mov     al, ah
    cbw
    adc     [mario_y], ax
    cmp     word [mario_y], SCREEN_H + 16
    jl      .render

    ; Animation complete -> decrement lives
    dec     byte [mario_lives]
    cmp     byte [mario_lives], 0
    jg      .to_life_lost

    mov     byte [game_state], STATE_GAMEOVER
    mov     byte [lock_enter], 1
    call    RenderGameOver
    ret

.to_life_lost:
    mov     word [state_timer], T2F(36) ; ~2 seconds
    mov     byte [game_state], STATE_LIFE_LOST
    call    RenderLifeLost
    ret

.render:
    call    RenderPlaying
    ret

DoStateLifeLost:
    call    RenderLifeLost
    dec     word [state_timer]
    jnz     .done
    call    ResetLevel
    mov     byte [game_state], STATE_PLAYING
.done:
    ret

DoStateWinSeq:
    cmp     byte [win_phase], 0
    je      ._jskip_38
    jmp     .phase_walk
._jskip_38:

    ; Phase 0: Slide down pole to ground (y_feet = 160)
    call    GetMarioHeight
    mov     bx, 160
    sub     bx, ax
    inc     word [mario_y]              ; ~70 px/s slide down the pole
    cmp     word [mario_y], bx
    jge     ._jskip_39
    jmp     .render
._jskip_39:
    mov     [mario_y], bx
    mov     byte [win_phase], 1
    mov     word [state_timer], T2F(18)
    jmp     .render

.phase_walk:
    test    byte [anim_tick], 3         ; walk ~17 px/s toward the castle
    jnz     .walk_wait
    inc     word [mario_x]
.walk_wait:
    dec     word [state_timer]
    jz      ._jskip_40
    jmp     .render
._jskip_40:

    ; Compute time bonus = game_time * 50 and add to 32-bit score
    mov     ax, [game_time]
    mov     bx, 50
    mul     bx
    mov     [time_bonus], ax
    push    ax
    call    AddScore

    mov     ax, [score_lo]
    mov     [final_score_lo], ax
    mov     ax, [score_hi]
    mov     [final_score_hi], ax

    mov     byte [lock_enter], 1
    mov     byte [game_state], STATE_COMPLETE
    call    RenderComplete
    ret

.render:
    call    RenderPlaying
    ret

DoStateComplete:
    call    RenderComplete
    jmp     CheckEndScreenKeys

DoStateGameOver:
    call    RenderGameOver

CheckEndScreenKeys:
    cmp     byte [esc_edge], 1
    jne     .chk_ent
    mov     byte [game_state], STATE_TITLE
    mov     byte [lock_enter], 1
    ret

.chk_ent:
    cmp     byte [key_state + KEY_ENTER], 1
    jne     .rel_ent
    cmp     byte [lock_enter], 1
    je      .done
    mov     byte [lock_enter], 1
    mov     byte [game_state], STATE_TITLE
    ret
.rel_ent:
    mov     byte [lock_enter], 0
.done:
    ret
