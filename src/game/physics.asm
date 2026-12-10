; ============================================================================
; MARIO PHYSICS & TILE COLLISION
; ============================================================================
UpdateMarioPhysics:
    push    ax
    push    bx
    push    cx
    push    dx

    ; Determine max horizontal speed (Walk vs Left Shift Run)
    mov     dx, MAX_WALK_VX
    cmp     byte [key_state + KEY_LSHIFT], 1
    jne     .chk_horiz
    mov     dx, MAX_RUN_VX

.chk_horiz:
    mov     al, [key_state + KEY_LEFT]
    or      al, [key_state + KEY_A]
    mov     ah, [key_state + KEY_RIGHT]
    or      ah, [key_state + KEY_D]

    cmp     al, 1
    jne     ._jskip_43
    jmp     .accel_left
._jskip_43:
    cmp     ah, 1
    jne     ._jskip_44
    jmp     .accel_right
._jskip_44:

    ; No direction key -> apply friction toward 0
    mov     ax, [mario_vx]
    cmp     ax, 0
    jne     ._jskip_45
    jmp     .chk_jump
._jskip_45:
    jg      .fric_pos
    add     ax, FRICTION
    cmp     ax, 0
    jge     ._jskip_46
    jmp     .store_vx
._jskip_46:
    xor     ax, ax
    jmp     .store_vx
.fric_pos:
    sub     ax, FRICTION
    cmp     ax, 0
    jle     ._jskip_47
    jmp     .store_vx
._jskip_47:
    xor     ax, ax
    jmp     .store_vx

.accel_left:
    mov     byte [mario_facing], 0
    mov     ax, [mario_vx]
    sub     ax, WALK_ACCEL
    neg     dx
    cmp     ax, dx
    jge     .store_vx
    mov     ax, dx
    jmp     .store_vx

.accel_right:
    mov     byte [mario_facing], 1
    mov     ax, [mario_vx]
    add     ax, WALK_ACCEL
    cmp     ax, dx
    jle     .store_vx
    mov     ax, dx

.store_vx:
    mov     [mario_vx], ax

.chk_jump:
    mov     al, [key_state + KEY_SPACE]
    or      al, [key_state + KEY_W]
    or      al, [key_state + KEY_UP]
    jnz     ._jskip_48
    jmp     .jump_released
._jskip_48:

    cmp     byte [lock_jump], 1
    jne     ._jskip_49
    jmp     .apply_x
._jskip_49:
    cmp     byte [mario_on_ground], 1
    je      ._jskip_50
    jmp     .apply_x
._jskip_50:

    mov     byte [lock_jump], 1
    mov     word [mario_vy], JUMP_VEL_FP
    mov     byte [mario_on_ground], 0
    mov     ax, 2100
    mov     bl, 2
    call    PlayTone
    jmp     .apply_x

.jump_released:
    mov     byte [lock_jump], 0
    ; Variable jump height: cut upward velocity if jump released early
    cmp     word [mario_vy], JUMP_CUT_FP
    jge     .apply_x
    mov     word [mario_vy], JUMP_CUT_FP

.apply_x:
    ; Integrate 8.8 fixed-point X
    mov     ax, [mario_vx]
    add     [mario_x_frac], al
    mov     bl, ah
    mov     al, bl
    cbw
    adc     [mario_x], ax

    ; Clamp to camera left wall and level right edge
    mov     ax, [camera_x]
    cmp     [mario_x], ax
    jge     .chk_max_x
    mov     [mario_x], ax
    mov     word [mario_vx], 0
.chk_max_x:
    cmp     word [mario_x], (LEVEL_COLS - 2) * TILE_SIZE
    jle     .resolve_x
    mov     word [mario_x], (LEVEL_COLS - 2) * TILE_SIZE
    mov     word [mario_vx], 0

.resolve_x:
    call    ResolveHorizCollision

    ; Integrate 8.8 fixed-point Y with gravity
    mov     ax, [mario_vy]
    add     ax, GRAVITY_FP
    cmp     ax, MAX_FALL_FP
    jle     .store_vy
    mov     ax, MAX_FALL_FP
.store_vy:
    mov     [mario_vy], ax

    add     [mario_y_frac], al
    mov     bl, ah
    mov     al, bl
    cbw
    adc     [mario_y], ax

    cmp     word [mario_y], HUD_HEIGHT
    jge     .resolve_y
    mov     word [mario_y], HUD_HEIGHT
    mov     word [mario_vy], 0

.resolve_y:
    mov     byte [mario_on_ground], 0
    call    ResolveVertCollision

    pop     dx
    pop     cx
    pop     bx
    pop     ax
    ret

ResolveHorizCollision:
    push    ax
    push    bx
    push    cx
    push    dx

    call    GetMarioHeight
    mov     dx, ax                      ; DX = SMALL_MARIO_H or SUPER_MARIO_H

    mov     ax, [mario_vx]
    cmp     ax, 0
    jne     ._jskip_51
    jmp     .done
._jskip_51:
    jge     ._jskip_52
    jmp     .moving_left
._jskip_52:

.moving_right:
    mov     ax, [mario_x]
    add     ax, 13
    mov     bx, [mario_y]
    add     bx, 2
    push    ax
    push    bx
    call    GetTile
    call    IsTileSolid
    jnc     ._jskip_53
    jmp     .snap_left
._jskip_53:

    mov     ax, [mario_x]
    add     ax, 13
    mov     bx, [mario_y]
    add     bx, dx
    sub     bx, 3
    push    ax
    push    bx
    call    GetTile
    call    IsTileSolid
    jnc     ._jskip_54
    jmp     .snap_left
._jskip_54:

    cmp     dx, SUPER_MARIO_H
    je      ._jskip_55
    jmp     .done
._jskip_55:
    mov     ax, [mario_x]
    add     ax, 13
    mov     bx, [mario_y]
    add     bx, 12
    push    ax
    push    bx
    call    GetTile
    call    IsTileSolid
    jc      ._jskip_56
    jmp     .done
._jskip_56:

.snap_left:
    shl     bx, 4
    sub     bx, 14
    mov     [mario_x], bx
    mov     word [mario_vx], 0
    jmp     .done

.moving_left:
    mov     ax, [mario_x]
    add     ax, 2
    mov     bx, [mario_y]
    add     bx, 2
    push    ax
    push    bx
    call    GetTile
    call    IsTileSolid
    jnc     ._jskip_57
    jmp     .snap_right
._jskip_57:

    mov     ax, [mario_x]
    add     ax, 2
    mov     bx, [mario_y]
    add     bx, dx
    sub     bx, 3
    push    ax
    push    bx
    call    GetTile
    call    IsTileSolid
    jnc     ._jskip_58
    jmp     .snap_right
._jskip_58:

    cmp     dx, SUPER_MARIO_H
    je      ._jskip_59
    jmp     .done
._jskip_59:
    mov     ax, [mario_x]
    add     ax, 2
    mov     bx, [mario_y]
    add     bx, 12
    push    ax
    push    bx
    call    GetTile
    call    IsTileSolid
    jnc     .done

.snap_right:
    inc     bx
    shl     bx, 4
    sub     bx, 2
    mov     [mario_x], bx
    mov     word [mario_vx], 0

.done:
    pop     dx
    pop     cx
    pop     bx
    pop     ax
    ret

ResolveVertCollision:
    push    ax
    push    bx
    push    cx
    push    dx

    call    GetMarioHeight
    mov     dx, ax                      ; DX = SMALL_MARIO_H or SUPER_MARIO_H

    cmp     word [mario_vy], 0
    jge     ._jskip_60
    jmp     .moving_up
._jskip_60:

.moving_down:
    mov     ax, [mario_x]
    add     ax, 3
    mov     bx, [mario_y]
    add     bx, dx                      ; probe 1px BELOW the feet (stable ground contact)
    push    ax
    push    bx
    call    GetTile
    call    IsTileSolid
    jnc     ._jskip_61
    jmp     .land
._jskip_61:

    mov     ax, [mario_x]
    add     ax, 12
    mov     bx, [mario_y]
    add     bx, dx                      ; probe 1px BELOW the feet
    push    ax
    push    bx
    call    GetTile
    call    IsTileSolid
    jc      ._jskip_62
    jmp     .done
._jskip_62:

.land:
    shl     cx, 4
    sub     cx, dx
    mov     [mario_y], cx
    mov     word [mario_vy], 0
    mov     byte [mario_on_ground], 1
    mov     byte [stomp_chain], 0
    jmp     .done

.moving_up:
    ; Head hit uses horizontal center of Mario's head
    mov     ax, [mario_x]
    add     ax, 8
    push    ax
    push    word [mario_y]
    call    GetTile
    call    IsTileSolid
    jc      ._jskip_63
    jmp     .done
._jskip_63:

    ; Compute level_map index = CX * 120 + BX
    push    ax
    push    bx
    push    cx
    mov     ax, cx
    mov     dx, LEVEL_COLS
    mul     dx
    add     ax, bx
    mov     di, ax
    pop     cx
    pop     bx
    pop     ax

    cmp     al, TILE_QBLOCK_C
    je      .hit_q_coin
    cmp     al, TILE_QBLOCK_M
    jne     ._jskip_64
    jmp     .hit_q_mush
._jskip_64:
    cmp     al, TILE_BRICK
    jne     ._jskip_65
    jmp     .hit_brick
._jskip_65:
    jmp     .head_stop

.hit_q_coin:
    mov     byte [level_map + di], TILE_USED
    call    AwardCoin
    push    200
    call    AddScore
    ; Spawn floating coin pop visual
    mov     ax, bx
    shl     ax, 4
    mov     [pop_coin_x], ax
    mov     ax, cx
    dec     ax
    shl     ax, 4
    mov     [pop_coin_y], ax
    mov     byte [pop_coin_timer], T2F(10)
    mov     ax, 1100
    mov     bl, 2
    call    PlayTone
    jmp     .head_stop

.hit_q_mush:
    mov     byte [level_map + di], TILE_USED
    mov     byte [mush_active], 1
    mov     byte [mush_dir], 1
    mov     ax, bx
    shl     ax, 4
    mov     [mush_x], ax
    mov     ax, cx
    dec     ax
    shl     ax, 4
    mov     [mush_y], ax
    mov     word [mush_vy], 0
    mov     ax, 1300
    mov     bl, 3
    call    PlayTone
    jmp     .head_stop

.hit_brick:
    cmp     byte [mario_hp], 2
    jne     .bump_small
    ; Super Mario breaks brick (+50 pts)
    mov     byte [level_map + di], TILE_EMPTY
    push    50
    call    AddScore
    mov     ax, 3200
    mov     bl, 2
    call    PlayTone
    jmp     .head_stop
.bump_small:
    mov     ax, 4200
    mov     bl, 1
    call    PlayTone

.head_stop:
    inc     cx
    shl     cx, 4
    mov     [mario_y], cx
    mov     word [mario_vy], 0

.done:
    pop     dx
    pop     cx
    pop     bx
    pop     ax
    ret
