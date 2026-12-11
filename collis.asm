; =========================================================================
; collis.asm - Tile lookup, rectangle overlap, Mario collision & block hits
; Included from mario.asm. No code outside procedures, no ORG in this file.
; =========================================================================

%ifndef COLLISION_ASM
%define COLLISION_ASM

; -------------------------------------------------------------------------
; Procedure : GetTile
; Purpose   : Return the working-map tile code at world pixel (px, py).
; Inputs    : [bp+6] = px (signed word), [bp+4] = py (signed word)
; Outputs   : AX = tile ID (AL = tile code, AH = 0; 0 if out of bounds)
; Registers : AX modified (return); all other registers preserved
; -------------------------------------------------------------------------
GetTile:
    push bp
    mov bp, sp
    push bx
    push cx
    push dx

    mov ax, [bp+6]              ; px
    mov dx, [bp+4]              ; py
    cmp ax, 0
    jl .empty
    cmp ax, WORLD_W
    jge .empty
    cmp dx, 0
    jl .empty
    cmp dx, MAP_ROWS * TILE_SIZE
    jge .empty

    mov cl, 4
    mov bx, ax
    shr bx, cl                  ; col = px / 16
    mov ax, dx
    shr ax, cl                  ; row = py / 16
    mov cl, MAP_COLS
    mul cl
    add bx, ax
    xor ax, ax
    mov al, [work_level_map + bx]
    jmp .done
.empty:
    xor ax, ax
.done:
    pop dx
    pop cx
    pop bx
    pop bp
    ret 4

; -------------------------------------------------------------------------
; Procedure : is_tile_solid
; Purpose   : Test whether a tile ID blocks movement.
; Inputs    : [bp+4] = tile_id (word, low byte)
; Outputs   : CF = 1 if solid, CF = 0 if passable
; Registers : All general registers preserved
; -------------------------------------------------------------------------
is_tile_solid:
    push bp
    mov bp, sp
    push ax

    mov ax, [bp+4]
    cmp al, T_EMPTY
    je .not_solid
    cmp al, T_COIN
    je .not_solid
    cmp al, T_POLE
    je .not_solid
    cmp al, T_POLE_TOP
    je .not_solid
    stc
    jmp .done
.not_solid:
    clc
.done:
    pop ax
    pop bp
    ret 2

; -------------------------------------------------------------------------
; Procedure : rects_overlap
; Purpose   : Half-open rectangle overlap test between two axis-aligned
;             bounding boxes.
; Inputs    : [bp+18]=x1, [bp+16]=y1, [bp+14]=w1, [bp+12]=h1,
;             [bp+10]=x2, [bp+8]=y2,  [bp+6]=w2,  [bp+4]=h2
; Outputs   : CF = 1 if rectangles overlap, CF = 0 otherwise
; Registers : All general registers preserved
; -------------------------------------------------------------------------
rects_overlap:
    push bp
    mov bp, sp
    push ax

    mov ax, [bp+18]             ; x1 + w1 > x2
    add ax, [bp+14]
    cmp ax, [bp+10]
    jle .no

    mov ax, [bp+10]             ; x2 + w2 > x1
    add ax, [bp+6]
    cmp ax, [bp+18]
    jle .no

    mov ax, [bp+16]             ; y1 + h1 > y2
    add ax, [bp+12]
    cmp ax, [bp+8]
    jle .no

    mov ax, [bp+8]              ; y2 + h2 > y1
    add ax, [bp+4]
    cmp ax, [bp+16]
    jle .no

    stc
    jmp .done
.no:
    clc
.done:
    pop ax
    pop bp
    ret 16

; -------------------------------------------------------------------------
; Procedure : get_mario_height
; Purpose   : Return Mario's current hitbox/sprite height (16 Small, 32 Super).
; Inputs    : None (reads power_state)
; Outputs   : AX = 16 or 32
; Registers : AX modified (return); all other registers preserved
; -------------------------------------------------------------------------
get_mario_height:
    mov ax, 16
    cmp byte [power_state], 1
    jne .done
    mov ax, 32
.done:
    ret

; -------------------------------------------------------------------------
; Procedure : resolve_player_x_collision
; Purpose   : Resolve horizontal tile collisions after Mario moves on X.
; Inputs    : None (reads/updates player_x, player_vx)
; Outputs   : Snaps player_x out of solid walls and zeroes player_vx
; Registers : All preserved
; -------------------------------------------------------------------------
resolve_player_x_collision:
    cmp word [player_vx], 0
    jne .start
    ret
.start:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp

    call get_mario_height
    mov bx, ax                  ; BX = height (16 or 32)
    mov si, [player_y]
    add si, 2                   ; top sample Y
    mov di, [player_y]
    add di, bx
    sub di, 3                   ; bottom sample Y
    mov bp, [player_y]
    shr bx, 1
    add bp, bx                  ; middle sample Y

    cmp word [player_vx], 0
    jl .check_left

    mov cx, [player_x]
    add cx, 13                  ; right hitbox edge

    push cx
    push si
    call GetTile
    push ax
    call is_tile_solid
    jc .hit_right

    push cx
    push bp
    call GetTile
    push ax
    call is_tile_solid
    jc .hit_right

    push cx
    push di
    call GetTile
    push ax
    call is_tile_solid
    jnc .done

.hit_right:
    and cx, 0FFF0h
    sub cx, 14
    mov [player_x], cx
    mov byte [player_x_frac], 0
    mov word [player_vx], 0
    jmp .done

.check_left:
    mov cx, [player_x]
    add cx, 2                   ; left hitbox edge

    push cx
    push si
    call GetTile
    push ax
    call is_tile_solid
    jc .hit_left

    push cx
    push bp
    call GetTile
    push ax
    call is_tile_solid
    jc .hit_left

    push cx
    push di
    call GetTile
    push ax
    call is_tile_solid
    jnc .done

.hit_left:
    and cx, 0FFF0h
    add cx, 14
    mov [player_x], cx
    mov byte [player_x_frac], 0
    mov word [player_vx], 0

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
; Procedure : resolve_player_y_collision
; Purpose   : Resolve vertical tile collisions (landing on floor or hitting
;             blocks from below).
; Inputs    : None (reads/updates player_y, player_vy, grounded, stomp_combo)
; Outputs   : Snaps player_y, updates grounded/land_timer, triggers blocks
; Registers : All preserved
; -------------------------------------------------------------------------
resolve_player_y_collision:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp

    mov bl, [grounded]
    mov [was_grounded], bl
    mov byte [grounded], 0

    call get_mario_height
    mov bx, ax
    mov si, [player_x]
    add si, 3                   ; left foot/head sample X
    mov di, [player_x]
    add di, 12                  ; right foot/head sample X

    cmp word [player_vy], 0
    jl .check_ceiling

    mov cx, [player_y]
    add cx, bx                  ; feet Y

    push si
    push cx
    call GetTile
    push ax
    call is_tile_solid
    jc .landed

    push di
    push cx
    call GetTile
    push ax
    call is_tile_solid
    jc .landed
    jmp near .done

.landed:
    and cx, 0FFF0h
    sub cx, bx
    mov [player_y], cx
    mov byte [player_y_frac], 0
    mov word [player_vy], 0
    mov byte [grounded], 1
    mov byte [stomp_combo], 0
    cmp byte [was_grounded], 0
    jne .done
    mov byte [land_timer], 3
    jmp .done

.check_ceiling:
    mov cx, [player_y]          ; head Y
    mov bp, [player_x]
    add bp, 8                   ; horizontal center of head

    push bp
    push cx
    call GetTile
    push ax
    call is_tile_solid
    jc .bonk_center

    push si
    push cx
    call GetTile
    push ax
    call is_tile_solid
    jc .bonk_left

    push di
    push cx
    call GetTile
    push ax
    call is_tile_solid
    jc .bonk_right
    jmp near .done
.bonk_right:
    mov bp, di
    jmp .bonk_center

.bonk_left:
    mov bp, si

.bonk_center:
    mov ax, cx
    and ax, 0FFF0h
    add ax, 16
    mov [player_y], ax
    mov byte [player_y_frac], 0
    mov word [player_vy], 0

    mov cl, 4
    shr bp, cl                  ; hit column
    shr ax, cl
    dec ax                      ; hit row
    push bp
    push ax
    call trigger_block_hit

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
; Procedure : trigger_block_hit
; Purpose   : Handle head collision with a block at map (col, row): release
;             coin/mushroom from "?" blocks or break bricks as Super Mario.
; Inputs    : [bp+6] = col (word), [bp+4] = row (word)
; Outputs   : Modifies work_level_map, score, coins, mushroom or particles
; Registers : All preserved
; -------------------------------------------------------------------------
trigger_block_hit:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx

    mov ax, [bp+4]              ; row
    mov dx, [bp+6]              ; col
    cmp ax, 0
    jl .oob
    cmp ax, MAP_ROWS
    jge .oob
    cmp dx, 0
    jl .oob
    cmp dx, MAP_COLS
    jl .inside
.oob:
    jmp near .done
.inside:

    mov cl, MAP_COLS
    mul cl
    add ax, dx
    mov bx, ax
    mov al, [work_level_map + bx]

    cmp al, T_QBLOCK_COIN
    je .q_coin
    cmp al, T_QBLOCK_MUSH
    je .q_mush
    cmp al, T_BRICK
    je .brick
    cmp al, T_USED
    je .used_bump
    jmp near .done

.used_bump:
    mov ax, SFX_BUMP
    push ax
    call play_sound
    jmp .done

.q_coin:
    mov byte [work_level_map + bx], T_USED
    call award_coin
    mov ax, 200
    push ax
    call AddScore

    mov ax, [bp+6]
    mov cl, 4
    shl ax, cl
    mov [popup_coin_x], ax
    mov ax, [bp+4]
    shl ax, cl
    sub ax, 14
    mov [popup_coin_y], ax
    mov byte [popup_coin_timer], 12
    jmp .done

.q_mush:
    mov byte [work_level_map + bx], T_USED
    mov ax, [bp+6]
    mov cl, 4
    shl ax, cl
    mov [mush_x], ax
    mov byte [mush_x_frac], 0
    mov ax, [bp+4]
    shl ax, cl
    mov [mush_y], ax
    mov byte [mush_y_frac], 0
    mov word [mush_vx], MUSH_SPEED
    mov word [mush_vy], 0
    mov byte [mush_rise], 16
    mov byte [mush_active], 1
    mov ax, SFX_BUMP
    push ax
    call play_sound
    jmp .done

.brick:
    cmp byte [power_state], 1
    je .break_brick
    mov ax, SFX_BUMP
    push ax
    call play_sound
    jmp .done
.break_brick:
    mov byte [work_level_map + bx], T_EMPTY
    mov ax, 50
    push ax
    call AddScore
    push word [bp+6]
    push word [bp+4]
    call spawn_brick_debris
    mov ax, SFX_BREAK
    push ax
    call play_sound

.done:
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 4

%endif
