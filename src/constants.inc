; ============================================================================
; CONSTANTS & CONFIGURATION
; ============================================================================
SCREEN_W        equ 320
SCREEN_H        equ 200
VRAM_SEG        equ 0A000h
HUD_HEIGHT      equ 16                  ; Top 16px (row 0) reserved for HUD

SMALL_MARIO_H   equ 16                  ; Small Mario height (16x16)
SUPER_MARIO_H   equ 24                  ; Super Mario height (16x24)
GROW_DELTA_H    equ (SUPER_MARIO_H - SMALL_MARIO_H) ; 8px height difference

; Game States (Jump Table Indexed)
STATE_TITLE     equ 0
STATE_PLAYING   equ 1
STATE_PAUSED    equ 2
STATE_DYING     equ 3
STATE_LIFE_LOST equ 4
STATE_WIN_SEQ   equ 5
STATE_COMPLETE  equ 6
STATE_GAMEOVER  equ 7
STATE_EXIT      equ 8

; Keyboard Scan Codes (Make codes; Break code = Make | 80h)
KEY_ESC         equ 01h
KEY_ENTER       equ 1Ch
KEY_LSHIFT      equ 2Ah
KEY_SPACE       equ 39h
KEY_P           equ 19h
KEY_UP          equ 48h
KEY_LEFT        equ 4Bh
KEY_RIGHT       equ 4Dh
KEY_DOWN        equ 50h
KEY_W           equ 11h
KEY_A           equ 1Eh
KEY_S           equ 1Fh
KEY_D           equ 20h
KEY_F1          equ 3Bh                 ; Debug: Set Time = 5s
KEY_F2          equ 3Ch                 ; Debug: Set Coins = 99
KEY_F3          equ 3Dh                 ; Debug: Toggle Super Mario

; VGA Mode 13h Default Palette Colors
COL_BLACK       equ 00h
COL_NAVY        equ 01h
COL_DARK_GREEN  equ 02h
COL_BROWN       equ 06h
COL_LIGHT_GRAY  equ 07h
COL_DARK_GRAY   equ 08h
COL_WHITE       equ 0Fh
COL_USED_BLK    equ 16h
COL_CASTLE      equ 18h
COL_FLAG_POLE   equ 1Ah
COL_MARIO_BLUE  equ 20h
COL_MARIO_RED   equ 28h
COL_BRICK       equ 28h
COL_GROUND_TOP  equ 2Ah
COL_PIPE        equ 2Ah
COL_GOLD        equ 2Ch
COL_QBLOCK      equ 2Ch
COL_HILL_DARK   equ 2Eh
COL_HILL        equ 2Fh
COL_PIPE_LIGHT  equ 30h
COL_SKY         equ 35h
COL_MARIO_SKIN  equ 42h
COL_STAIR       equ 43h
COL_PIPE_DARK   equ 78h

; Level & Tile Constants
TILE_SIZE       equ 16
LEVEL_COLS      equ 120                 ; 120 * 16 = 1920 pixels wide
LEVEL_ROWS      equ 12                  ; Rows 1..11 playable (y=16..191)
MAX_CAMERA_X    equ (LEVEL_COLS * TILE_SIZE) - SCREEN_W

TILE_EMPTY      equ 0
TILE_GROUND     equ 1
TILE_BRICK      equ 2
TILE_QBLOCK_C   equ 3                   ; '?' block containing coin
TILE_QBLOCK_M   equ 4                   ; '?' block containing mushroom
TILE_USED       equ 5                   ; Empty hit block
TILE_PIPE_TL    equ 6
TILE_PIPE_TR    equ 7
TILE_PIPE_L     equ 8
TILE_PIPE_R     equ 9
TILE_STAIR      equ 10
TILE_COIN       equ 11
TILE_FLAGPOLE   equ 12
TILE_FLAGTOP    equ 13
TILE_CASTLE     equ 14

; ----------------------------------------------------------------------------
; TIMING MODEL
; Logic and rendering step once per VGA vertical retrace (Mode 13h = ~70 Hz).
; T2F() converts 18.2 Hz BIOS tick counts into frame counts; the HUD clock
; uses the real 18.2 Hz INT 1Ch timer.
; ----------------------------------------------------------------------------
FRAME_RATE      equ 70
%define T2F(n)  (((n) * FRAME_RATE) / 18)       ; 18.2 Hz ticks -> frames

; 8.8 Fixed-Point Physics Constants (px/frame at ~70 Hz)
WALK_ACCEL      equ 0005h               ; ~0.020 px/frame^2
FRICTION        equ 0004h               ; ~0.016 px/frame^2
MAX_WALK_VX     equ 00A6h               ; 0.65 px/frame (~45 px/s)
MAX_RUN_VX      equ 010Ah               ; 1.04 px/frame (~73 px/s)
GRAVITY_FP      equ 000Bh               ; 0.043 px/frame^2
JUMP_VEL_FP     equ -0264h              ; -2.39 px/frame (clears 3-tile pipes)
JUMP_CUT_FP     equ -00E9h              ; variable jump cutoff
MAX_FALL_FP     equ 01F3h               ; 1.95 px/frame terminal velocity
STOMP_BOUNCE_FP equ -016Eh              ; bounce off enemy
STOMP_HIGH_FP   equ -0214h              ; bounce if jump held
DEATH_HOP_FP    equ -0233h              ; death-animation hop velocity

; Enemy Constants
MAX_ENEMIES     equ 10
ENEMY_SIZE      equ 8                   ; Bytes per enemy record
ETYPE_NONE      equ 0
ETYPE_GOOMBA    equ 1
ETYPE_KOOPA     equ 2

ESTATE_WAIT     equ 0
ESTATE_WALK     equ 1
ESTATE_FLAT     equ 2
ESTATE_SHELL    equ 3
ESTATE_SLIDE    equ 4
