; =========================================================================
; player.asm - Mario movement, physics, coin pickup, flagpole & death entry
; Included from mario.asm. No code outside procedures, no ORG in this file.
; =========================================================================

; -------------------------------------------------------------------------
; Procedure : update_player
; Purpose   : Update Mario's horizontal/vertical physics, jump cut-off,
;             tile collisions, coin overlap, pit check, flagpole & anim.
; Inputs    : None (reads key_left/right/shift/space and edge_space)
; Outputs   : Updates player_x/y/vx/vy, mario_anim, or transitions state
; Registers : All preserved
; -------------------------------------------------------------------------
update_player:
    push ax
    push bx
    push cx
    push dx

    mov ax, [player_y]
    mov [prev_player_y], ax

    cmp byte [invuln_timer], 0
    je .chk_land_timer
    dec byte [invuln_timer]
.chk_land_timer:
    cmp byte [land_timer], 0
    je .horiz_input
    dec byte [land_timer]

.horiz_input:
    mov bx, MAX_VX_WALK
    mov dx, ACCEL_WALK
    cmp byte [key_state + SC_LSHIFT], 1
    jne .chk_air_accel
    mov bx, MAX_VX_RUN
    mov dx, ACCEL_RUN
.chk_air_accel:
    cmp byte [grounded], 1
    je .dir_buttons
    mov dx, ACCEL_AIR

.dir_buttons:
    mov al, [key_state + SC_LEFT]
    cmp al, [key_state + SC_RIGHT]
    je .apply_friction

    cmp byte [key_state + SC_RIGHT], 1
    je .move_right

    mov byte [facing_dir], -1
    cmp word [player_vx], 0
    jle .accel_left
    cmp byte [grounded], 1
    jne .accel_left
    sub word [player_vx], SKID_DECEL
    jmp .clamp_vx
.accel_left:
    sub [player_vx], dx
    jmp .clamp_vx

.move_right:
    mov byte [facing_dir], 1
    cmp word [player_vx], 0
    jge .accel_right
    cmp byte [grounded], 1
    jne .accel_right
    add word [player_vx], SKID_DECEL
    jmp .clamp_vx
.accel_right:
    add [player_vx], dx
    jmp .clamp_vx

.apply_friction:
    mov dx, FRICTION_GND
    cmp byte [grounded], 1
    je .do_fric
    mov dx, DRAG_AIR
.do_fric:
    mov ax, [player_vx]
    or ax, ax
    jz .clamp_vx
    js .fric_neg
    sub ax, dx
    jns .store_fric
    xor ax, ax
    jmp .store_fric
.fric_neg:
    add ax, dx
    js .store_fric
    xor ax, ax
.store_fric:
    mov [player_vx], ax

.clamp_vx:
    mov ax, [player_vx]
    cmp ax, bx
    jle .chk_neg_max
    mov [player_vx], bx
    jmp .apply_x
.chk_neg_max:
    neg bx
    cmp ax, bx
    jge .apply_x
    mov [player_vx], bx

.apply_x:
    mov ax, [player_vx]
    add [player_x_frac], al
    mov al, ah
    cbw
    adc [player_x], ax

    mov ax, [camera_x]
    cmp word [player_x], ax
    jge .chk_world_right
    mov [player_x], ax
    mov byte [player_x_frac], 0
    mov word [player_vx], 0

.chk_world_right:
    cmp word [player_x], WORLD_W - 16
    jle .resolve_x
    mov word [player_x], WORLD_W - 16
    mov byte [player_x_frac], 0
    mov word [player_vx], 0

.resolve_x:
    call resolve_player_x_collision

    ; Jump initiation (ground only)
    cmp byte [key_edge + SC_SPACE], 1
    jne .gravity_step
    mov byte [key_edge + SC_SPACE], 0
    cmp byte [grounded], 1
    jne .gravity_step

    mov byte [grounded], 0
    mov byte [jump_active], 1       ; this rise is a player-initiated jump
    mov word [player_vy], JUMP_VEL_START
    mov ax, SFX_JUMP
    push ax
    call play_sound

.gravity_step:
    ; Variable jump height: cut upward velocity when Space is released
    cmp word [player_vy], 0
    jl .rising
    mov byte [jump_active], 0       ; apex passed: stomp bounces are not jumps
    jmp .add_grav
.rising:
    cmp byte [jump_active], 1       ; cut-off applies to player jumps only
    jne .add_grav
    cmp byte [key_state + SC_SPACE], 1
    je .add_grav
    cmp word [player_vy], JUMP_CUTOFF
    jge .add_grav
    mov word [player_vy], JUMP_CUTOFF

.add_grav:
    add word [player_vy], GRAV_NORMAL
    cmp word [player_vy], MAX_VY_FALL
    jle .apply_y
    mov word [player_vy], MAX_VY_FALL

.apply_y:
    mov ax, [player_vy]
    add [player_y_frac], al
    mov al, ah
    cbw
    adc [player_y], ax

    cmp word [player_y], HUD_H
    jge .resolve_y
    mov word [player_y], HUD_H
    mov byte [player_y_frac], 0
    cmp word [player_vy], 0
    jge .resolve_y
    mov word [player_vy], 0

.resolve_y:
    call resolve_player_y_collision
    call collect_overlapping_coins

    cmp word [player_y], PIT_DEATH_Y
    jl .chk_flagpole
    mov ax, 1
    push ax
    call start_player_death
    jmp .done

.chk_flagpole:
    mov ax, [player_x]
    add ax, 12
    cmp ax, FLAGPOLE_X
    jl .update_anim

    ; Flag pole tier depends on map row of Mario's feet
    call get_mario_height
    add ax, [player_y]
    dec ax
    mov cl, 4
    shr ax, cl
    cmp ax, 3
    jbe .tier1
    cmp ax, 4
    je .tier2
    cmp ax, 5
    je .tier3
    cmp ax, 7
    jbe .tier4
    mov ax, 100
    jmp .award_flag
.tier1:
    mov ax, 5000
    jmp .award_flag
.tier2:
    mov ax, 2000
    jmp .award_flag
.tier3:
    mov ax, 800
    jmp .award_flag
.tier4:
    mov ax, 400
.award_flag:
    mov [flag_bonus], ax
    push ax
    call AddScore
    mov ax, SFX_FLAG
    push ax
    call play_sound

    mov word [player_x], FLAGPOLE_X - 8
    mov byte [player_x_frac], 0
    mov word [player_vx], 0
    mov word [player_vy], 0
    mov byte [flag_phase], 0
    mov byte [game_state], ST_FLAGSLIDE
    jmp .done

.update_anim:
    cmp byte [grounded], 0
    je .in_air_anim

    cmp byte [land_timer], 0
    je .ground_anim
    mov byte [mario_anim], 4
    jmp .done

.ground_anim:
    mov ax, [player_vx]
    or ax, ax
    jnz .moving_anim
    mov byte [mario_anim], 0
    mov byte [anim_tick], 0
    jmp .done

.moving_anim:
    jns .abs_ok
    neg ax
.abs_ok:
    inc byte [anim_tick]
    mov cl, 4
    cmp ax, 0120h
    jb .walk_cadence
    mov cl, 2
.walk_cadence:
    cmp [anim_tick], cl
    jb .done
    mov byte [anim_tick], 0
    inc byte [mario_anim]
    cmp byte [mario_anim], 3
    jbe .done
    mov byte [mario_anim], 1
    jmp .done

.in_air_anim:
    cmp word [player_vy], 0
    jl .jump_up_anim
    mov byte [mario_anim], 5
    jmp .done
.jump_up_anim:
    mov byte [mario_anim], 4

.done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : collect_overlapping_coins
; Purpose   : Collect any T_COIN tiles overlapping Mario's hitbox, award
;             +1 coin and +200 points, and clear the tile to T_EMPTY.
; Inputs    : None
; Outputs   : Modifies work_level_map, coins, score
; Registers : All preserved
; -------------------------------------------------------------------------
collect_overlapping_coins:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp

    call get_mario_height
    mov bx, ax

    mov si, [player_x]
    add si, 2
    mov di, [player_x]
    add di, 13
    mov cl, 4
    shr si, cl
    shr di, cl

    mov ax, [player_y]
    mov dx, [player_y]
    add dx, bx
    dec dx
    shr ax, cl
    shr dx, cl

.row_loop:
    cmp ax, dx
    jg .done
    cmp ax, 0
    jl .next_row
    cmp ax, MAP_ROWS
    jge .done

    mov bx, si
.col_loop:
    cmp bx, di
    jg .next_row
    cmp bx, 0
    jl .next_col
    cmp bx, MAP_COLS
    jge .next_row

    push ax
    push dx
    mov dl, MAP_COLS
    mul dl
    add ax, bx
    mov bp, ax
    cmp byte [work_level_map + bp], T_COIN
    jne .no_coin
    mov byte [work_level_map + bp], T_EMPTY
    call award_coin
    mov ax, 200
    push ax
    call AddScore
.no_coin:
    pop dx
    pop ax

.next_col:
    inc bx
    jmp .col_loop
.next_row:
    inc ax
    jmp .row_loop

.done:
    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; -------------------------------------------------------------------------
; Procedure : start_player_death
; Purpose   : Enter ST_DYING state; skips upward hop when is_pit != 0.
; Inputs    : [bp+4] = is_pit (0 = normal death with hop, 1 = pit death)
; Outputs   : Sets game_state = ST_DYING and initializes death velocity/timer
; Registers : All preserved
; -------------------------------------------------------------------------
start_player_death:
    push bp
    mov bp, sp
    push ax

    mov byte [game_state], ST_DYING
    mov byte [power_state], 0
    mov byte [invuln_timer], 0
    mov word [player_vx], 0
    mov byte [death_timer], DEATH_FRAMES
    mov ax, SFX_DIE
    push ax
    call play_sound

    mov ax, [bp+4]
    or ax, ax
    jnz .pit_entry
    mov word [player_vy], DEATH_HOP_VEL
    mov byte [death_is_pit], 0
    jmp .done
.pit_entry:
    mov word [player_vy], 0
    mov byte [death_is_pit], 1
.done:
    pop ax
    pop bp
    ret 2