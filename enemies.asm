;enemies
update_enemies:
    push ax
    push bx
    push cx
    push dx
    push si

    mov si, enemies
    xor cx, cx
.enemy_loop:
    cmp cx, MAX_ENEMIES
    jb .in_range
    jmp near .done
.in_range:
    cmp byte [si + 0], EN_NONE
    jne .check_vis
    jmp near .next_enemy
.check_vis:
    mov ax, [camera_x]
    sub ax, 32
    cmp [si + 2], ax
    jge .check_vis_r
    mov byte [si + 0], EN_NONE
    mov byte [si + 1], ES_DEAD
    jmp near .next_enemy
.check_vis_r:
    mov ax, [camera_x]
    add ax, 336
    cmp [si + 2], ax
    jle .check_flat
    jmp near .next_enemy

.check_flat:
    cmp byte [si + 1], ES_FLAT
    jne .active_enemy
    cmp byte [si + 12], 0
    je .remove_enemy
    dec byte [si + 12]
    jmp near .next_enemy
.remove_enemy:
    mov byte [si + 0], EN_NONE
    mov byte [si + 1], ES_DEAD
    jmp near .next_enemy

.active_enemy:
    cmp byte [si + 12], 0
    je .move_horiz
    dec byte [si + 12]

.move_horiz:
    mov ax, [si + 8]
    add [si + 4], al
    mov al, ah
    cbw
    adc [si + 2], ax

    cmp word [si + 2], 2
    jg .chk_eright
    mov word [si + 2], 2
    neg word [si + 8]
    mov byte [si + 14], 1
    jmp .check_ewall
.chk_eright:
    cmp word [si + 2], WORLD_W - 18
    jl .check_ewall
    mov word [si + 2], WORLD_W - 18
    neg word [si + 8]
    mov byte [si + 14], -1

.check_ewall:
    cmp word [si + 8], 0
    je .enemy_grav
    mov ax, [si + 2]
    add ax, 14
    cmp word [si + 8], 0
    jg .ewall_sample
    mov ax, [si + 2]
    add ax, 1
.ewall_sample:
    mov dx, [si + 5]
    add dx, 8
    push ax
    push dx
    call GetTile
    push ax
    call is_tile_solid
    jnc .enemy_grav
    neg word [si + 8]
    neg byte [si + 14]

.enemy_grav:
    add word [si + 10], GRAV_NORMAL
    cmp word [si + 10], MAX_VY_FALL
    jle .ey_step
    mov word [si + 10], MAX_VY_FALL
.ey_step:
    mov ax, [si + 10]
    add [si + 7], al
    mov al, ah
    cbw
    adc [si + 5], ax

    mov dx, [si + 5]
    add dx, 16
    mov ax, [si + 2]
    add ax, 4
    push ax
    push dx
    call GetTile
    push ax
    call is_tile_solid
    jc .eland

    mov ax, [si + 2]
    add ax, 11
    push ax
    push dx
    call GetTile
    push ax
    call is_tile_solid
    jnc .epit

.eland:
    mov ax, [si + 5]
    add ax, 16
    and ax, 0FFF0h
    sub ax, 16
    mov [si + 5], ax
    mov byte [si + 7], 0
    mov word [si + 10], 0

    ; Walking Koopas turn around at platform edges
    cmp byte [si + 0], EN_KOOPA
    jne .epit
    cmp byte [si + 1], ES_WALK
    jne .epit
    mov ax, [si + 2]
    add ax, 15
    cmp word [si + 8], 0
    jg .koopa_edge_chk
    mov ax, [si + 2]
.koopa_edge_chk:
    mov dx, [si + 5]
    add dx, 16
    push ax
    push dx
    call GetTile
    push ax
    call is_tile_solid
    jc .epit
    neg word [si + 8]
    neg byte [si + 14]

.epit:
    cmp word [si + 5], PIT_DEATH_Y
    jl .eanim
    mov byte [si + 0], EN_NONE
    mov byte [si + 1], ES_DEAD
    jmp .next_enemy

.eanim:
    inc byte [si + 13]

    cmp byte [si + 1], ES_WALK
    jne .chk_shell_move
    push si
    push cx
    call check_enemy_vs_enemies
    jmp .mario_vs_enemy

.chk_shell_move:
    cmp byte [si + 1], ES_SHELL_MOVE
    jne .mario_vs_enemy
    push si
    push cx
    call check_shell_vs_enemies

.mario_vs_enemy:
    push si
    call check_mario_vs_enemy
    cmp byte [game_state], ST_PLAYING
    jne .done

.next_enemy:
    add si, ENEMY_STRUCT_SZ
    inc cx
    jmp near .enemy_loop

.done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret


; Procedure : check_enemy_vs_enemies
; Purpose   : Turn walking enemies away from each other on overlap.
; Inputs    : [bp+6] = enemy record ptr (si), [bp+4] = enemy index
; Outputs   : Reverses velocities/directions of overlapping walking enemies
; Registers : All preserved

check_enemy_vs_enemies:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov si, [bp+6]
    mov cx, [bp+4]
    mov di, enemies
    xor dx, dx
.loop:
    cmp dx, MAX_ENEMIES
    jae .done
    cmp dx, cx
    je .next
    cmp byte [di + 0], EN_NONE
    je .next
    cmp byte [di + 1], ES_WALK
    jne .next
    mov ax, [camera_x]
    add ax, 336
    cmp [di + 2], ax
    jg .next

    mov ax, 15
    push word [si + 2]
    push word [si + 5]
    push ax
    push ax
    push word [di + 2]
    push word [di + 5]
    push ax
    push ax
    call rects_overlap
    jnc .next

    mov ax, [si + 2]
    cmp ax, [di + 2]
    jg .si_right
    mov ax, -1
    push si
    push ax
    call set_enemy_walk_dir
    mov ax, 1
    push di
    push ax
    call set_enemy_walk_dir
    jmp .next
.si_right:
    mov ax, 1
    push si
    push ax
    call set_enemy_walk_dir
    mov ax, -1
    push di
    push ax
    call set_enemy_walk_dir

.next:
    add di, ENEMY_STRUCT_SZ
    inc dx
    jmp .loop
.done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 4


; Procedure : set_enemy_walk_dir
; Purpose   : Set an enemy's horizontal speed and facing direction.
; Inputs    : [bp+6] = enemy record ptr, [bp+4] = dir (-1 or +1)
; Outputs   : Updates enemy vx ([ptr+8]) and facing ([ptr+14])
; Registers : All preserved
set_enemy_walk_dir:
    push bp
    mov bp, sp
    push ax
    push si

    mov si, [bp+6]
    mov ax, GOOMBA_SPEED
    cmp byte [si + 0], EN_GOOMBA
    je .got_spd
    mov ax, KOOPA_SPEED
.got_spd:
    cmp word [bp+4], 0
    jge .pos_dir
    neg ax
    mov byte [si + 14], -1
    jmp .store
.pos_dir:
    mov byte [si + 14], 1
.store:
    mov [si + 8], ax

    pop si
    pop ax
    pop bp
    ret 4


; Procedure : check_shell_vs_enemies
; Purpose   : Sliding shell removes any overlapping non-flat enemy (+500).
; Inputs    : [bp+6] = shell record ptr, [bp+4] = shell index
; Outputs   : Removes hit enemies and awards +500 points each
; Registers : All preserved

check_shell_vs_enemies:
    push bp
    mov bp, sp
    push ax
    push cx
    push dx
    push si
    push di

    mov si, [bp+6]
    mov cx, [bp+4]
    mov di, enemies
    xor dx, dx
.loop:
    cmp dx, MAX_ENEMIES
    jae .done
    cmp dx, cx
    je .next
    cmp byte [di + 0], EN_NONE
    je .next
    cmp byte [di + 1], ES_FLAT
    je .next

    mov ax, 15
    push word [si + 2]
    push word [si + 5]
    push ax
    push ax
    push word [di + 2]
    push word [di + 5]
    push ax
    push ax
    call rects_overlap
    jnc .next

    mov byte [di + 0], EN_NONE
    mov byte [di + 1], ES_DEAD
    mov ax, 500
    push ax
    call AddScore

.next:
    add di, ENEMY_STRUCT_SZ
    inc dx
    jmp .loop
.done:
    pop di
    pop si
    pop dx
    pop cx
    pop ax
    pop bp
    ret 4


; Procedure : check_mario_vs_enemy
; Purpose   : Resolve overlap between Mario and one enemy: shell kick,
;             stomp (using prev_player_y), or Mario damage.
; Inputs    : [bp+4] = enemy record ptr
; Outputs   : Updates enemy state, score, player_vy, or damages Mario
; Registers : All preserved

check_mario_vs_enemy:
    push bp
    mov bp, sp
    push ax
    push bx
    push dx
    push si

    mov si, [bp+4]
    call get_mario_height
    mov bx, ax

    mov ax, [player_x]
    add ax, 2
    mov dx, [si + 2]
    inc dx
    push ax
    push word [player_y]
    mov ax, 12
    push ax
    push bx
    push dx
    mov dx, [si + 5]
    add dx, 2
    push dx
    mov ax, 14
    push ax
    push ax
    call rects_overlap
    jc .hit_ok
    jmp near .done

.hit_ok:
    cmp byte [si + 1], ES_SHELL_IDLE
    jne .not_idle_shell
    cmp byte [si + 12], 0
    je .kick_shell
    jmp near .done

.kick_shell:
    mov byte [si + 1], ES_SHELL_MOVE
    mov byte [si + 12], 8
    mov ax, SFX_KICK
    push ax
    call play_sound
    mov ax, 400
    push ax
    call AddScore

    mov ax, [player_x]
    cmp ax, [si + 2]
    jg .kick_left
    mov word [si + 8], SHELL_SPEED
    mov byte [si + 14], 1
    jmp .shell_bounce
.kick_left:
    mov word [si + 8], -SHELL_SPEED
    mov byte [si + 14], -1
.shell_bounce:
    cmp word [player_vy], 0
    jg .do_shell_bounce
    jmp near .done
.do_shell_bounce:
    mov word [player_vy], STOMP_BOUNCE
    jmp .done

.not_idle_shell:
    cmp word [player_vy], 0
    jle .side_hit

    ; Previous frame feet must be above enemy upper half
    mov ax, [prev_player_y]
    add ax, bx
    mov dx, [si + 5]
    add dx, 8
    cmp ax, dx
    jg .side_hit

    mov word [player_vy], STOMP_BOUNCE
    cmp byte [key_state + SC_SPACE], 1
    jne .stomp_score
    mov word [player_vy], STOMP_BOUNCE_HI

.stomp_score:
    mov ax, SFX_STOMP
    push ax
    call play_sound
    call award_stomp_combo

    cmp byte [si + 0], EN_GOOMBA
    jne .stomp_koopa
    mov byte [si + 1], ES_FLAT
    mov word [si + 8], 0
    mov byte [si + 12], FPS_HZ
    jmp .done

.stomp_koopa:
    mov byte [si + 1], ES_SHELL_IDLE
    mov word [si + 8], 0
    mov byte [si + 12], 8
    jmp .done

.side_hit:
    cmp byte [si + 1], ES_SHELL_MOVE
    jne .chk_invuln
    cmp byte [si + 12], 0
    jne .done

.chk_invuln:
    cmp byte [invuln_timer], 0
    jne .done
    call damage_mario

.done:
    pop si
    pop dx
    pop bx
    pop ax
    pop bp
    ret 2


; Procedure : damage_mario
; Purpose   : Shrink Super Mario to Small with 2 s invulnerability, or
;             trigger death if Mario is already Small.
; Inputs    : None
; Outputs   : Modifies power_state, player_y, invuln_timer, or enters ST_DYING
; Registers : All preserved

damage_mario:
    push ax
    cmp byte [power_state], 1
    jne .kill_small
    mov byte [power_state], 0
    add word [player_y], 16
    mov byte [invuln_timer], FPS_HZ * 2
    mov ax, SFX_HURT
    push ax
    call play_sound
    jmp .done
.kill_small:
    xor ax, ax
    push ax
    call start_player_death
.done:
    pop ax
    ret
