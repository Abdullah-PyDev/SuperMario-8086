; ============================================================================
; TILE LOOKUP & COLLISION HELPERS
; ============================================================================
GetTile:
    push    bp
    mov     bp, sp
    push    dx

    mov     cx, [bp+4]                  ; world_y
    cmp     cx, HUD_HEIGHT
    jge     ._jskip_32
    jmp     .empty
._jskip_32:
    shr     cx, 4
    cmp     cx, LEVEL_ROWS
    jl      ._jskip_33
    jmp     .empty
._jskip_33:

    mov     bx, [bp+6]                  ; world_x
    cmp     bx, 0
    jge     ._jskip_34
    jmp     .empty
._jskip_34:
    shr     bx, 4
    cmp     bx, LEVEL_COLS
    jge     .empty

    mov     ax, cx
    mov     dx, LEVEL_COLS
    mul     dx
    add     ax, bx
    push    bx
    mov     bx, ax
    mov     al, [level_map + bx]
    pop     bx
    jmp     .done

.empty:
    xor     al, al
    xor     bx, bx
    xor     cx, cx

.done:
    pop     dx
    pop     bp
    ret     4

IsTileSolid:
    cmp     al, TILE_EMPTY
    je      .not_solid
    cmp     al, TILE_COIN
    je      .not_solid
    cmp     al, TILE_FLAGPOLE
    je      .not_solid
    cmp     al, TILE_FLAGTOP
    je      .not_solid
    cmp     al, TILE_CASTLE
    je      .not_solid
    stc
    ret
.not_solid:
    clc
    ret

GetMarioHeight:
    mov     ax, SMALL_MARIO_H
    cmp     byte [mario_hp], 2
    jne     .done
    mov     ax, SUPER_MARIO_H
.done:
    ret
