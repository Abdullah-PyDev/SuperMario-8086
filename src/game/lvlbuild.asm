; ============================================================================
; LEVEL MAP INITIALIZATION & RESET
; ============================================================================
BuildOriginalMap:
    push    ax
    push    bx
    push    cx
    push    di
    push    es

    cld
    push    cs
    pop     es

    ; Clear map to TILE_EMPTY
    mov     di, level_map_orig
    mov     cx, LEVEL_ROWS * LEVEL_COLS
    xor     al, al
    rep     stosb

    ; Ground on rows 10 and 11 with 3 pits (cols 27..29, 55..57, 85..87)
    xor     bx, bx
.ground_loop:
    cmp     bx, LEVEL_COLS
    jl      ._jskip_3
    jmp     .place_structures
._jskip_3:

    cmp     bx, 27
    jge     ._jskip_4
    jmp     .set_ground
._jskip_4:
    cmp     bx, 29
    jg      ._jskip_5
    jmp     .next_col
._jskip_5:

    cmp     bx, 55
    jl      .set_ground
    cmp     bx, 57
    jle     .next_col

    cmp     bx, 85
    jl      .set_ground
    cmp     bx, 87
    jle     .next_col

.set_ground:
    mov     byte [level_map_orig + 10 * LEVEL_COLS + bx], TILE_GROUND
    mov     byte [level_map_orig + 11 * LEVEL_COLS + bx], TILE_GROUND

.next_col:
    inc     bx
    jmp     .ground_loop

.place_structures:
    ; --- Platform 1 (Row 7, Cols 10..14) with early Mushroom block at Col 11 ---
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 10], TILE_BRICK
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 11], TILE_QBLOCK_M
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 12], TILE_BRICK
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 13], TILE_QBLOCK_C
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 14], TILE_BRICK

    ; --- High Coin Block (Row 4, Col 12) ---
    mov     byte [level_map_orig + 4 * LEVEL_COLS + 12], TILE_QBLOCK_C

    ; --- Pipe 1: 2 tiles high (Cols 18..19, Rows 8..9) ---
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 18], TILE_PIPE_TL
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 19], TILE_PIPE_TR
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 18], TILE_PIPE_L
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 19], TILE_PIPE_R

    ; --- Free Coins Above Pit 1 (Row 6, Cols 27..29) ---
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 27], TILE_COIN
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 28], TILE_COIN
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 29], TILE_COIN

    ; --- Pipe 2: 3 tiles high (Cols 33..34, Rows 7..9) ---
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 33], TILE_PIPE_TL
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 34], TILE_PIPE_TR
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 33], TILE_PIPE_L
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 34], TILE_PIPE_R
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 33], TILE_PIPE_L
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 34], TILE_PIPE_R

    ; --- Brick Group 2 (Row 7, Cols 41..46) with Mushroom & Coin blocks ---
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 41], TILE_BRICK
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 42], TILE_BRICK
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 43], TILE_QBLOCK_C
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 44], TILE_BRICK
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 45], TILE_QBLOCK_M
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 46], TILE_BRICK

    ; --- High Free Coins Above Brick Group 2 (Row 4, Cols 42..45) ---
    mov     byte [level_map_orig + 4 * LEVEL_COLS + 42], TILE_COIN
    mov     byte [level_map_orig + 4 * LEVEL_COLS + 43], TILE_COIN
    mov     byte [level_map_orig + 4 * LEVEL_COLS + 44], TILE_COIN
    mov     byte [level_map_orig + 4 * LEVEL_COLS + 45], TILE_COIN

    ; --- Pipe 3: 2 tiles high (Cols 50..51, Rows 8..9) ---
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 50], TILE_PIPE_TL
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 51], TILE_PIPE_TR
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 50], TILE_PIPE_L
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 51], TILE_PIPE_R

    ; --- Free Coins Above Pit 2 (Row 6, Cols 55..57) ---
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 55], TILE_COIN
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 56], TILE_COIN
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 57], TILE_COIN

    ; --- High Brick Bridge (Row 7, Cols 61..67) ---
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 61], TILE_BRICK
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 62], TILE_BRICK
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 63], TILE_QBLOCK_C
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 64], TILE_BRICK
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 65], TILE_BRICK
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 66], TILE_QBLOCK_C
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 67], TILE_BRICK

    ; --- Mid-Level Staircase (Cols 74..77) ---
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 74], TILE_STAIR
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 75], TILE_STAIR
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 75], TILE_STAIR
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 76], TILE_STAIR
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 76], TILE_STAIR
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 76], TILE_STAIR
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 77], TILE_STAIR
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 77], TILE_STAIR
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 77], TILE_STAIR
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 77], TILE_STAIR

    ; --- Free Coins Above Pit 3 (Row 6, Cols 85..87) ---
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 85], TILE_COIN
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 86], TILE_COIN
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 87], TILE_COIN

    ; --- Brick Group 3 (Row 7, Cols 91..95) ---
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 91], TILE_BRICK
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 92], TILE_QBLOCK_C
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 93], TILE_BRICK
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 94], TILE_BRICK
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 95], TILE_BRICK

    ; --- Final 5-Step Ascending Staircase (Cols 101..105) ---
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 101], TILE_STAIR
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 102], TILE_STAIR
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 102], TILE_STAIR
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 103], TILE_STAIR
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 103], TILE_STAIR
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 103], TILE_STAIR
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 104], TILE_STAIR
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 104], TILE_STAIR
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 104], TILE_STAIR
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 104], TILE_STAIR
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 105], TILE_STAIR
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 105], TILE_STAIR
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 105], TILE_STAIR
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 105], TILE_STAIR
    mov     byte [level_map_orig + 5 * LEVEL_COLS + 105], TILE_STAIR

    ; --- Goal Flagpole (Col 110, Rows 2..8) + Base Block (Row 9) ---
    mov     byte [level_map_orig + 2 * LEVEL_COLS + 110], TILE_FLAGTOP
    mov     byte [level_map_orig + 3 * LEVEL_COLS + 110], TILE_FLAGPOLE
    mov     byte [level_map_orig + 4 * LEVEL_COLS + 110], TILE_FLAGPOLE
    mov     byte [level_map_orig + 5 * LEVEL_COLS + 110], TILE_FLAGPOLE
    mov     byte [level_map_orig + 6 * LEVEL_COLS + 110], TILE_FLAGPOLE
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 110], TILE_FLAGPOLE
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 110], TILE_FLAGPOLE
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 110], TILE_STAIR

    ; --- End Castle (Cols 114..116, Rows 7..9) ---
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 114], TILE_CASTLE
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 115], TILE_CASTLE
    mov     byte [level_map_orig + 7 * LEVEL_COLS + 116], TILE_CASTLE
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 114], TILE_CASTLE
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 115], TILE_CASTLE
    mov     byte [level_map_orig + 8 * LEVEL_COLS + 116], TILE_CASTLE
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 114], TILE_CASTLE
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 115], TILE_CASTLE
    mov     byte [level_map_orig + 9 * LEVEL_COLS + 116], TILE_CASTLE

    pop     es
    pop     di
    pop     cx
    pop     bx
    pop     ax
    ret
