; ============================================================================
; ORIGINAL & WORKING LEVEL TILEMAPS (12 rows x 120 cols = 1440 bytes each)
; Row 0 = HUD; Rows 1..9 = Playfield; Rows 10..11 = Ground
; ============================================================================
level_map_orig:
    times (LEVEL_ROWS * LEVEL_COLS) db TILE_EMPTY

level_map:
    times (LEVEL_ROWS * LEVEL_COLS) db TILE_EMPTY
