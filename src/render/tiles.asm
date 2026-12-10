; ============================================================================
; TILE & SCREEN RENDERERS (All Drawing Goes to Off-Screen buffer_seg)
; ============================================================================
DrawTile:
    push    ax
    push    bx
    push    cx
    push    dx

    cmp     al, TILE_EMPTY
    jne     ._jskip_98
    jmp     .done
._jskip_98:
    cmp     al, TILE_GROUND
    jne     ._jskip_99
    jmp     .t_ground
._jskip_99:
    cmp     al, TILE_BRICK
    jne     ._jskip_100
    jmp     .t_brick
._jskip_100:
    cmp     al, TILE_QBLOCK_C
    jne     ._jskip_101
    jmp     .t_qblock
._jskip_101:
    cmp     al, TILE_QBLOCK_M
    jne     ._jskip_102
    jmp     .t_qblock
._jskip_102:
    cmp     al, TILE_USED
    jne     ._jskip_103
    jmp     .t_used
._jskip_103:
    cmp     al, TILE_PIPE_TL
    jne     ._jskip_104
    jmp     .t_pipe_top
._jskip_104:
    cmp     al, TILE_PIPE_TR
    jne     ._jskip_105
    jmp     .t_pipe_top
._jskip_105:
    cmp     al, TILE_PIPE_L
    jne     ._jskip_106
    jmp     .t_pipe_body
._jskip_106:
    cmp     al, TILE_PIPE_R
    jne     ._jskip_107
    jmp     .t_pipe_body
._jskip_107:
    cmp     al, TILE_STAIR
    jne     ._jskip_108
    jmp     .t_stair
._jskip_108:
    cmp     al, TILE_COIN
    jne     ._jskip_109
    jmp     .t_coin
._jskip_109:
    cmp     al, TILE_FLAGPOLE
    jne     ._jskip_110
    jmp     .t_pole
._jskip_110:
    cmp     al, TILE_FLAGTOP
    jne     ._jskip_111
    jmp     .t_flagtop
._jskip_111:
    cmp     al, TILE_CASTLE
    jne     ._jskip_112
    jmp     .t_castle
._jskip_112:
    jmp     .done

.t_ground:
    push    bx
    push    dx
    push    16
    push    16
    push    COL_BROWN
    call    FillRect
    push    bx
    push    dx
    push    16
    push    4
    push    COL_GROUND_TOP
    call    FillRect
    jmp     .done

.t_brick:
    push    bx
    push    dx
    push    16
    push    16
    push    COL_BRICK
    call    FillRect
    ; Horizontal mortar lines
    push    bx
    push    dx
    push    16
    push    1
    push    COL_BLACK
    call    FillRect
    mov     ax, dx
    add     ax, 8
    push    bx
    push    ax
    push    16
    push    1
    push    COL_BLACK
    call    FillRect
    ; Vertical mortar joints
    mov     ax, bx
    add     ax, 7
    push    ax
    push    dx
    push    1
    push    8
    push    COL_BLACK
    call    FillRect
    mov     ax, dx
    add     ax, 8
    push    bx
    push    ax
    push    1
    push    8
    push    COL_BLACK
    call    FillRect
    jmp     .done

.t_qblock:
    push    bx
    push    dx
    push    16
    push    16
    push    COL_QBLOCK
    call    FillRect
    push    bx
    push    dx
    push    16
    push    16
    push    COL_BROWN
    call    DrawRectBorder
    ; Crisp '?' glyph inside block
    mov     al, '?'
    mov     cl, COL_WHITE
    add     bx, 4
    add     dx, 4
    call    DrawChar
    jmp     .done

.t_used:
    push    bx
    push    dx
    push    16
    push    16
    push    COL_USED_BLK
    call    FillRect
    push    bx
    push    dx
    push    16
    push    16
    push    COL_BLACK
    call    DrawRectBorder
    jmp     .done

.t_pipe_top:
    push    bx
    push    dx
    push    16
    push    16
    push    COL_PIPE
    call    FillRect
    push    bx
    push    dx
    push    16
    push    3
    push    COL_PIPE_LIGHT
    call    FillRect
    push    bx
    push    dx
    push    16
    push    16
    push    COL_BLACK
    call    DrawRectBorder
    jmp     .done

.t_pipe_body:
    mov     ax, bx
    inc     ax
    push    ax
    push    dx
    push    14
    push    16
    push    COL_PIPE
    call    FillRect
    mov     ax, bx
    add     ax, 2
    push    ax
    push    dx
    push    3
    push    16
    push    COL_PIPE_LIGHT
    call    FillRect
    jmp     .done

.t_stair:
    push    bx
    push    dx
    push    16
    push    16
    push    COL_STAIR
    call    FillRect
    push    bx
    push    dx
    push    16
    push    16
    push    COL_BLACK
    call    DrawRectBorder
    jmp     .done

.t_coin:
    push    bx
    push    dx
    push    16
    push    spr_coin
    push    02h
    call    DrawSprite
    jmp     .done

.t_pole:
    mov     ax, bx
    add     ax, 7
    push    ax
    push    dx
    push    2
    push    16
    push    COL_FLAG_POLE
    call    FillRect
    jmp     .done

.t_flagtop:
    mov     ax, bx
    add     ax, 5
    push    ax
    push    dx
    push    6
    push    6
    push    COL_GOLD
    call    FillRect
    mov     ax, bx
    sub     ax, 6
    mov     cx, dx
    add     cx, 6
    push    ax
    push    cx
    push    12
    push    8
    push    COL_WHITE
    call    FillRect
    jmp     .done

.t_castle:
    push    bx
    push    dx
    push    16
    push    16
    push    COL_CASTLE
    call    FillRect
    push    bx
    push    dx
    push    16
    push    16
    push    COL_BLACK
    call    DrawRectBorder

.done:
    pop     dx
    pop     cx
    pop     bx
    pop     ax
    ret
