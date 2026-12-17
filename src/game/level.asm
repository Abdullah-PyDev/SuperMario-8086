; level.asm - Level reset, clock, mushroom, effects, flag slide, map data
; Included from mario.asm. No code outside procedures, no ORG in this file.


; Procedure : init_new_game
; Purpose   : Reset score, coins, lives, bonuses, and initialize the level.
; Inputs    : None
; Outputs   : Sets score=0, coins=0, lives=3, and calls reset_level_for_life
; Registers : All preserved

init_new_game:
    mov word [score_lo], 0
    mov word [score_hi], 0
    mov byte [coins], 0
    mov byte [lives], 3
    mov byte [current_level], 0
    mov byte [carry_power], 0
    mov byte [power_state], 0
    mov word [flag_bonus], 0
    mov word [time_bonus], 0
    mov word [win_time_left], 0
    mov word [win_pre_lo], 0
    mov word [win_pre_hi], 0
    call stop_sound
    call reset_level_for_life
    ret


; Procedure : reset_level_for_life
; Purpose   : Restore working map and enemy table from original copies and
;             reset Mario, camera, clock, mushroom and particles.
; Inputs    : None
; Outputs   : Reinitializes per-life level state
; Registers : All preserved

reset_level_for_life:
    push ax
    push cx
    push si
    push di
    push es

    push ds
    pop es
    xor si, si
    mov al, [current_level]
    or al, al
    jz .first_map
    mov si, level2_map - orig_level_map
.first_map:
    add si, orig_level_map
    mov di, work_level_map
    mov cx, (MAP_COLS * MAP_ROWS) / 2
    rep movsw

    mov word [player_x], MARIO_START_X
    mov byte [player_x_frac], 0
    mov word [player_y], MARIO_START_Y
    mov word [prev_player_y], MARIO_START_Y
    mov byte [player_y_frac], 0
    mov word [player_vx], 0
    mov word [player_vy], 0
    mov byte [grounded], 0
    mov byte [jump_active], 0
    mov byte [facing_dir], 1
    mov byte [power_state], 0
    mov byte [invuln_timer], 0
    mov byte [stomp_combo], 0
    mov byte [mario_anim], 0
    mov byte [anim_tick], 0
    mov byte [land_timer], 0

    mov word [camera_x], 0
    mov word [game_seconds], 300
    mov byte [sec_tick_cnt], 0
    mov word [flag_y], 36
    mov byte [mush_active], 0
    mov byte [popup_coin_timer], 0
    call stop_sound

    mov di, particles
    xor ax, ax
    mov cx, (MAX_PARTICLES * PARTICLE_SZ) / 2
    rep stosw

    mov si, orig_enemies
    cmp byte [current_level], 0
    je .first_enemies
    mov si, level2_enemies
.first_enemies:
    mov di, enemies
    mov cx, (MAX_ENEMIES * ENEMY_STRUCT_SZ) / 2
    rep movsw

    call clear_edge_keys

    pop es
    pop di
    pop si
    pop cx
    pop ax
    ret


; Procedure : update_flagslide_state
; Purpose   : Animate Mario and flag sliding down pole, walking to castle,
;             then compute time bonus and enter ST_WIN.
; Inputs    : None
; Outputs   : Updates player_x/y, flag_y, time_bonus, score, game_state
; Registers : All preserved

update_flagslide_state:
    push ax
    push bx
    push dx

    cmp byte [flag_phase], 0
    jne .phase_walk

    mov bx, 128
    cmp byte [power_state], 1
    jne .chk_mario_slide
    mov bx, 112

.chk_mario_slide:
    xor al, al
    cmp [player_y], bx
    jge .mario_at_base
    add word [player_y], 3
    cmp [player_y], bx
    jl .chk_flag_slide
    mov [player_y], bx
.mario_at_base:
    or al, 1

.chk_flag_slide:
    cmp word [flag_y], 128
    jge .flag_at_base
    add word [flag_y], 3
    cmp word [flag_y], 128
    jl .chk_both
    mov word [flag_y], 128
.flag_at_base:
    or al, 2

.chk_both:
    cmp al, 3
    jne .done
    mov byte [flag_phase], 1
    mov byte [facing_dir], 1
    mov byte [grounded], 1
    jmp .done

.phase_walk:
    cmp byte [flag_phase], 1
    jne .done

    mov bx, 144
    cmp byte [power_state], 1
    jne .set_walk_y
    mov bx, 128
.set_walk_y:
    mov [player_y], bx

    cmp word [player_x], 928
    jge .at_castle
    add word [player_x], 2
    inc byte [anim_tick]
    test byte [anim_tick], 3
    jnz .done
    xor byte [mario_anim], 1
    jmp .done

.at_castle:
    mov ax, [score_lo]
    mov [win_pre_lo], ax
    mov ax, [score_hi]
    mov [win_pre_hi], ax
    mov ax, [game_seconds]
    mov [win_time_left], ax
    mov bx, 50
    mul bx
    mov [time_bonus], ax
    push ax
    call AddScore
    mov byte [game_state], ST_WIN
    call clear_edge_keys

.done:
    pop dx
    pop bx
    pop ax
    ret


; Procedure : update_level_timer
; Purpose   : Count FPS_HZ frames per real second; kill Mario if clock = 0.
; Inputs    : None
; Outputs   : Decrements game_seconds or calls start_player_death
; Registers : All preserved

update_level_timer:
    push ax
    inc byte [sec_tick_cnt]
    cmp byte [sec_tick_cnt], FPS_HZ
    jb .done
    mov byte [sec_tick_cnt], 0
    cmp word [game_seconds], 0
    je .time_up
    dec word [game_seconds]
    cmp word [game_seconds], 0
    jne .done
.time_up:
    xor ax, ax
    push ax
    call start_player_death
.done:
    pop ax
    ret


; Procedure : update_mushroom
; Purpose   : Move active mushroom (rise, walk, wall turn, gravity, pit/left
;             despawn) and handle Mario pickup (+1000, Small -> Super).
; Inputs    : None
; Outputs   : Updates mush_* vars, power_state, player_y, score
; Registers : All preserved

update_mushroom:
    cmp byte [mush_active], 0
    jne .active
    ret
.active:
    push ax
    push dx

    cmp byte [mush_rise], 0
    je .move_mush
    dec byte [mush_rise]
    dec word [mush_y]
    jmp near .check_mario_pickup

.move_mush:
    mov ax, [mush_vx]
    add [mush_x_frac], al
    mov al, ah
    cbw
    adc [mush_x], ax

    cmp word [mush_x], 2
    jg .chk_mush_right
    mov word [mush_x], 2
    mov word [mush_vx], MUSH_SPEED
    jmp .mush_grav
.chk_mush_right:
    cmp word [mush_x], WORLD_W - 18
    jl .mush_wall
    mov word [mush_x], WORLD_W - 18
    mov word [mush_vx], -MUSH_SPEED
    jmp .mush_grav

.mush_wall:
    mov ax, [mush_x]
    add ax, 14
    cmp word [mush_vx], 0
    jg .test_mwall
    mov ax, [mush_x]
    add ax, 1
.test_mwall:
    mov dx, [mush_y]
    add dx, 8
    push ax
    push dx
    call GetTile
    push ax
    call is_tile_solid
    jnc .mush_grav
    neg word [mush_vx]

.mush_grav:
    add word [mush_vy], GRAV_NORMAL
    cmp word [mush_vy], MAX_VY_FALL
    jle .mush_y_step
    mov word [mush_vy], MAX_VY_FALL
.mush_y_step:
    mov ax, [mush_vy]
    add [mush_y_frac], al
    mov al, ah
    cbw
    adc [mush_y], ax

    mov dx, [mush_y]
    add dx, 16
    mov ax, [mush_x]
    add ax, 4
    push ax
    push dx
    call GetTile
    push ax
    call is_tile_solid
    jc .mush_land

    mov ax, [mush_x]
    add ax, 11
    push ax
    push dx
    call GetTile
    push ax
    call is_tile_solid
    jnc .mush_pit

.mush_land:
    mov ax, [mush_y]
    add ax, 16
    and ax, 0FFF0h
    sub ax, 16
    mov [mush_y], ax
    mov byte [mush_y_frac], 0
    mov word [mush_vy], 0

.mush_pit:
    cmp word [mush_y], PIT_DEATH_Y
    jge .kill_mush
    mov ax, [mush_x]
    add ax, 16
    cmp ax, [camera_x]
    jge .check_mario_pickup
.kill_mush:
    mov byte [mush_active], 0
    jmp .done

.check_mario_pickup:
    call get_mario_height
    mov dx, ax
    mov ax, [player_x]
    add ax, 2
    push ax
    push word [player_y]
    mov ax, 12
    push ax
    push dx
    push word [mush_x]
    push word [mush_y]
    mov ax, 15
    push ax
    mov ax, 16
    push ax
    call rects_overlap
    jnc .done

    mov byte [mush_active], 0
    mov ax, 1000
    push ax
    call AddScore
    mov ax, SFX_MUSHROOM
    push ax
    call play_sound
    cmp byte [power_state], 0
    jne .done
    mov byte [power_state], 1
    sub word [player_y], 16

.done:
    pop dx
    pop ax
    ret

; Procedure : spawn_brick_debris
; Purpose   : Spawn 4 brick debris particles when Super Mario breaks a brick.
; Inputs    : [bp+6] = col, [bp+4] = row
; Outputs   : Initializes particle entries in particles table
; Registers : All preserved

spawn_brick_debris:
    push bp
    mov bp, sp
    push ax
    push cx
    push dx
    push si

    mov cl, 4
    mov ax, [bp+6]
    shl ax, cl
    mov dx, [bp+4]
    shl dx, cl

    mov si, particles
    mov cx, 4
.loop:
    mov byte [si + 0], 18
    mov [si + 2], ax
    mov [si + 4], dx
    cmp cx, 4
    je .p0
    cmp cx, 3
    je .p1
    cmp cx, 2
    je .p2
    mov word [si + 6], 2
    jmp .next
.p0:
    mov word [si + 6], -2
    jmp .next
.p1:
    mov word [si + 6], -1
    jmp .next
.p2:
    mov word [si + 6], 1
.next:
    add si, PARTICLE_SZ
    loop .loop

    pop si
    pop dx
    pop cx
    pop ax
    pop bp
    ret 4


; Procedure : update_effects
; Purpose   : Animate pop-up coin and brick debris particles each frame.
; Inputs    : None
; Outputs   : Updates popup_coin_* and particles
; Registers : All preserved

update_effects:
    push ax
    push cx
    push si

    cmp byte [popup_coin_timer], 0
    je .upd_particles
    dec byte [popup_coin_timer]
    sub word [popup_coin_y], 2

.upd_particles:
    mov si, particles
    mov cx, MAX_PARTICLES
.ploop:
    cmp byte [si + 0], 0
    je .pnext
    dec byte [si + 0]
    mov ax, [si + 6]
    add [si + 2], ax
    mov al, [si + 0]
    cmp al, 12
    ja .rise
    add word [si + 4], 3
    jmp .pnext
.rise:
    sub word [si + 4], 3
.pnext:
    add si, PARTICLE_SZ
    loop .ploop

    pop si
    pop cx
    pop ax
    ret


; ORIGINAL 60 x 12 LEVEL MAP (960 x 192 PIXELS)

orig_level_map:
times 60 db T_EMPTY
times 60 db T_EMPTY
times 55 db T_EMPTY
db T_POLE_TOP,0,0,0,0
db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db T_COIN,T_COIN,T_COIN,T_COIN,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,T_POLE,0,0,0,0

db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db T_BRICK,T_BRICK,T_BRICK,0,0,0,0,0,0,0,0,0,0,0,0,0,T_COIN,0,0,0
db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,T_POLE,0,0,0,0

db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,T_COIN,T_COIN,T_COIN,T_COIN
db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,T_COIN,T_COIN,T_COIN,0,0
db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,T_POLE,0,0,0,0

db 0,0,0,0,0,0,T_QBLOCK_COIN,T_BRICK,T_BRICK,T_BRICK
db 0,0,0,0,T_QBLOCK_MUSH,0,0,0,0,0
db 0,0,0,0,0,0,0,0,T_QBLOCK_COIN,T_BRICK
db T_BRICK,T_BRICK,T_QBLOCK_MUSH,0,0,0,0,0,0,0
db 0,0,0,0,T_BRICK,T_BRICK,T_BRICK,T_QBLOCK_COIN,0,0
db 0,0,T_STONE,0,0,T_POLE,0,0,0,0

db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db 0,0,0,0,T_PIPE_TL,T_PIPE_TR,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db 0,0,0,0,0,0,0,0,0,0,0,T_STONE,T_STONE,0,0,T_POLE,0,0,0,0

db 0,0,0,0,0,0,0,0,0,0,T_PIPE_TL,T_PIPE_TR,0,0,0,0,0,0,0,0
db 0,0,0,0,T_PIPE_BL,T_PIPE_BR,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db 0,T_PIPE_TL,T_PIPE_TR,0,0,0,T_COIN,T_COIN,T_COIN,0,T_STONE,T_STONE,T_STONE,0,0,T_POLE,0,0,0,0

db 0,0,0,0,0,0,0,0,0,0,T_PIPE_BL,T_PIPE_BR,0,0,0,0,0,0,0,0
db 0,0,0,0,T_PIPE_BL,T_PIPE_BR,0,0,0,0,0,0,0,0,0,0,0,0,0,0
db 0,T_PIPE_BL,T_PIPE_BR,0,0,0,0,0,0,T_STONE,T_STONE,T_STONE,T_STONE,0,0,T_STONE,0,0,0,0

db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,0,0,1
db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,0,0,0,1,1
db 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1

db 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,0,0,2
db 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,0,0,0,2,2
db 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2


; INITIAL ENEMY PLACEMENTS (5 GOOMBAS + 2 KOOPAS = 7 ACTIVE ENEMIES)

orig_enemies:
    db EN_GOOMBA,ES_WALK
    dw 208
    db 0
    dw 144
    db 0
    dw -GOOMBA_SPEED,0
    db 0,0,-1,0

    db EN_GOOMBA,ES_WALK
    dw 336
    db 0
    dw 144
    db 0
    dw -GOOMBA_SPEED,0
    db 0,2,-1,0

    db EN_KOOPA,ES_WALK
    dw 432
    db 0
    dw 144
    db 0
    dw -KOOPA_SPEED,0
    db 0,0,-1,0

    db EN_GOOMBA,ES_WALK
    dw 512
    db 0
    dw 144
    db 0
    dw -GOOMBA_SPEED,0
    db 0,4,-1,0

    db EN_GOOMBA,ES_WALK
    dw 624
    db 0
    dw 144
    db 0
    dw -GOOMBA_SPEED,0
    db 0,1,-1,0

    db EN_KOOPA,ES_WALK
    dw 704
    db 0
    dw 144
    db 0
    dw -KOOPA_SPEED,0
    db 0,3,-1,0

    db EN_GOOMBA,ES_WALK
    dw 752
    db 0
    dw 144
    db 0
    dw -GOOMBA_SPEED,0
    db 0,0,-1,0

    times 16 db 0