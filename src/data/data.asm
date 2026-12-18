; =========================================================================
; data.asm - constants, shared data tables and runtime variables
; Included from mario.asm. No code and no ORG in this file.
; =========================================================================

; -------------------------------------------------------------------------
; SYSTEM & DISPLAY CONSTANTS
; -------------------------------------------------------------------------
SCREEN_W        equ 320
SCREEN_H        equ 200
HUD_H           equ 16
PLAY_BOTTOM_Y   equ 192

LEVEL_COUNT     equ 2
MAP_COLS        equ 60
MAP_ROWS        equ 12
TILE_SIZE       equ 16
WORLD_W         equ MAP_COLS * TILE_SIZE      ; 960 pixels
MAX_CAMERA_X    equ WORLD_W - SCREEN_W        ; 640 pixels
MARIO_START_X   equ 32
MARIO_START_Y   equ 144
FLAGPOLE_COL    equ 55
FLAGPOLE_X      equ FLAGPOLE_COL * TILE_SIZE  ; 880 pixels

PIT_DEATH_Y     equ 192
MAX_ENEMIES     equ 8
ENEMY_STRUCT_SZ equ 16
MAX_PARTICLES   equ 8
PARTICLE_SZ     equ 8

; PIT Channel 0 divisor for 30.00 Hz (1193182 / 39773 = 30.00 Hz)
PIT_DIVISOR     equ 39773
FPS_HZ          equ 30
LEVEL2_SECONDS  equ 120         ; shorter clock for World 1-2
DEATH_FRAMES    equ 45
LIFELOST_FRAMES equ 60

; -------------------------------------------------------------------------
; KEYBOARD SCAN CODES (APPENDIX A.3)
; -------------------------------------------------------------------------
SC_ESC          equ 01h
SC_P            equ 19h
SC_ENTER        equ 1Ch
SC_LSHIFT       equ 2Ah
SC_SPACE        equ 39h
SC_F1           equ 3Bh
SC_F2           equ 3Ch
SC_F3           equ 3Dh
SC_UP           equ 48h
SC_LEFT         equ 4Bh
SC_RIGHT        equ 4Dh
SC_DOWN         equ 50h

; -------------------------------------------------------------------------
; TILE ID CONSTANTS
; -------------------------------------------------------------------------
T_EMPTY         equ 0
T_GROUND_TOP    equ 1
T_GROUND_DEEP   equ 2
T_BRICK         equ 3
T_QBLOCK_COIN   equ 4
T_QBLOCK_MUSH   equ 5
T_USED          equ 6
T_PIPE_TL       equ 7
T_PIPE_TR       equ 8
T_PIPE_BL       equ 9
T_PIPE_BR       equ 10
T_STONE         equ 11
T_POLE_TOP      equ 12
T_POLE          equ 13
T_COIN          equ 14

; -------------------------------------------------------------------------
; GAME STATES
; -------------------------------------------------------------------------
ST_TITLE        equ 0
ST_PLAYING      equ 1
ST_PAUSED       equ 2
ST_DYING        equ 3
ST_LIFELOST     equ 4
ST_FLAGSLIDE    equ 5
ST_WIN          equ 6
ST_GAMEOVER     equ 7

; -------------------------------------------------------------------------
; ENEMY TYPES & STATES
; -------------------------------------------------------------------------
EN_NONE         equ 0
EN_GOOMBA       equ 1
EN_KOOPA        equ 2

ES_DEAD         equ 0
ES_WALK         equ 1
ES_FLAT         equ 2
ES_SHELL_IDLE   equ 3
ES_SHELL_MOVE   equ 4

; -------------------------------------------------------------------------
; 8.8 FIXED-POINT PHYSICS CONSTANTS (30 FPS, APPENDIX A.5)
; -------------------------------------------------------------------------
ACCEL_WALK      equ 0020h       ; 0.125 px/frame^2
ACCEL_RUN       equ 0030h       ; 0.1875 px/frame^2
ACCEL_AIR       equ 0020h       ; 0.125 px/frame^2
FRICTION_GND    equ 0010h       ; 0.0625 px/frame^2
SKID_DECEL      equ 0030h       ; 0.1875 px/frame^2
DRAG_AIR        equ 0004h       ; 0.0156 px/frame^2

MAX_VX_WALK     equ 0180h       ; 1.50 px/frame
MAX_VX_RUN      equ 0280h       ; 2.50 px/frame

JUMP_VEL_START  equ -0580h      ; -5.50 px/frame (FA80h, ~3.8 tiles)
JUMP_CUTOFF     equ -0200h      ; -2.00 px/frame (FE00h, cut-off on release)
GRAV_NORMAL     equ 0040h       ; 0.25 px/frame^2
MAX_VY_FALL     equ 0400h       ; +4.00 px/frame terminal fall
STOMP_BOUNCE    equ -0300h      ; -3.00 px/frame (FD00h)
STOMP_BOUNCE_HI equ -0480h      ; -4.50 px/frame when jump key held
DEATH_HOP_VEL   equ -04E0h      ; -4.875 px/frame (~48 px death hop)

GOOMBA_SPEED    equ 0080h       ; 0.50 px/frame
KOOPA_SPEED     equ 00C0h       ; 0.75 px/frame
SHELL_SPEED     equ 0300h       ; 3.00 px/frame
MUSH_SPEED      equ 0100h       ; 1.00 px/frame

; -------------------------------------------------------------------------
; PALETTE SIZE
; -------------------------------------------------------------------------
PAL_TOTAL_COLORS equ 37

; -------------------------------------------------------------------------
; SOUND EFFECT IDS
; -------------------------------------------------------------------------
SFX_NONE        equ 0
SFX_JUMP        equ 1
SFX_COIN        equ 2
SFX_STOMP       equ 3
SFX_KICK        equ 4
SFX_BREAK       equ 5
SFX_MUSHROOM    equ 6
SFX_HURT        equ 7
SFX_DIE         equ 8
SFX_FLAG        equ 9
SFX_1UP         equ 10
SFX_MENU        equ 11
SFX_BUMP        equ 12
SFX_COUNT       equ 12

; =========================================================================
; STRINGS & LOOKUP TABLES
; =========================================================================
str_alloc_err       db 'DOS memory allocation failed.$'

hud_lbl_score       db 'SCORE',0
hud_lbl_coins       db 'COINS',0
hud_lbl_world       db 'WORLD',0
hud_lbl_time        db 'TIME',0
hud_lbl_lives       db 'LIVES',0
hud_val_world       db '1-1',0
hud_val_world2      db '1-2',0
hud_val_x           db 'x',0

str_title_main      db 'SUPER MARIO ENGINE',0
str_title_sub       db 'VGA MODE 13h  8086 ASSEMBLY',0
str_menu_start      db 'START GAME',0
str_menu_ctrl       db 'CONTROLS',0
str_menu_exit       db 'EXIT TO DOS',0
str_cursor_arrow    db '>',0
str_team_1          db 'ABDULLAH SHAFIQ  25F0039',0
str_team_2          db 'NAWAL ALI  25F0019',0

str_ctrl_hdr        db 'GAME CONTROLS',0
str_ctrl_1          db 'LEFT / RIGHT : MOVE MARIO',0
str_ctrl_2          db 'LEFT SHIFT   : RUN FASTER',0
str_ctrl_3          db 'SPACE        : JUMP (HOLD HIGH)',0
str_ctrl_4          db 'P            : PAUSE GAME',0
str_ctrl_5          db 'ESC / F1     : BACK / COLOURS',0
str_ctrl_back       db 'PRESS ENTER TO RETURN',0
str_coltest_hdr     db 'PALETTE COLOUR TEST (37)',0

str_paused_hdr      db 'PAUSED',0
str_pause_res       db 'RESUME GAME',0
str_pause_rst       db 'RESTART LEVEL',0
str_pause_quit      db 'TITLE MENU',0

str_world_11        db 'WORLD 1-1',0
str_world_12        db 'WORLD 1-2',0
str_win_hdr         db 'LEVEL COMPLETE!',0
str_win_score       db 'SCORE       :',0
str_win_coins       db 'COINS       :',0
str_win_time_left   db 'TIME LEFT   :',0
str_win_x50         db 'x 50',0
str_win_time        db 'TIME BONUS  :',0
str_win_plus        db '+',0
str_final_score     db 'FINAL SCORE :',0
str_press_enter     db 'PRESS ENTER TO CONTINUE',0

str_gameover_hdr    db 'GAME OVER',0
str_go_coins        db 'COINS :',0
str_go_time         db 'TIME  :',0
str_retry_prompt    db 'PRESS ENTER FOR TITLE',0

stomp_table         dw 100,200,400,500,800,1000,2000,4000,5000,8000

cloud_positions     dw 48,26,176,36,336,24,512,34,688,26,848,32
hill_positions      dw 16,224,480,736
bush_positions      dw 112,336,448,624,720

; =========================================================================
; RUNTIME VARIABLES & UNINITIALIZED BUFFERS
; =========================================================================
buffer_seg          dw 0
font_seg            dw 0
font_off            dw 0

old_int08_off       dw 0
old_int08_seg       dw 0
old_int09_off       dw 0
old_int09_seg       dw 0
timer_installed     db 0
kb_installed        db 0
pit_ticks           dw 0
pit_acc             dw 0
global_frame        dw 0
quit_flag           db 0
old_port61          db 0
sfx_active          db 0
sfx_prio            db 0
sfx_wait            db 0
sfx_ptr             dw 0

; 128-byte scan-code key-state and press-edge tables (Module 7)
key_state           times 128 db 0
key_edge            times 128 db 0

game_state          db ST_TITLE
current_level       db 0           ; 0 = World 1-1, 1 = World 1-2
carry_power         db 0           ; power state carried into the next level
menu_cursor         db 0
pause_cursor        db 0
controls_view       db 0
coltest_view        db 0
state_timer         db 0
death_timer         db 0
death_is_pit        db 0
jump_active         db 0           ; 1 while a player-initiated jump is rising
flag_phase          db 0
flag_y              dw 36
flag_bonus          dw 0
time_bonus          dw 0
win_time_left       dw 0
win_pre_lo          dw 0
win_pre_hi          dw 0

player_x            dw MARIO_START_X
player_x_frac       db 0
player_y            dw MARIO_START_Y
player_y_frac       db 0
prev_player_y       dw MARIO_START_Y
player_vx           dw 0
player_vy           dw 0
grounded            db 0
was_grounded        db 0
facing_dir          db 1
power_state         db 0
invuln_timer        db 0
stomp_combo         db 0
mario_anim          db 0
anim_tick           db 0
land_timer          db 0

score_lo            dw 0
score_hi            dw 0
coins               db 0
lives               db 3
camera_x            dw 0
game_seconds        dw 300
sec_tick_cnt        db 0

mush_active         db 0
mush_rise           db 0
mush_x              dw 0
mush_x_frac         db 0
mush_y              dw 0
mush_y_frac         db 0
mush_vx             dw 0
mush_vy             dw 0

popup_coin_timer    db 0
popup_coin_x        dw 0
popup_coin_y        dw 0

vis_col_start       dw 0
vis_col_end         dw 0
cur_row             dw 0
cur_col             dw 0
num_buf             times 8 db 0

work_level_map      times (MAP_COLS * MAP_ROWS) db 0
enemies             times (MAX_ENEMIES * ENEMY_STRUCT_SZ) db 0
particles           times (MAX_PARTICLES * PARTICLE_SZ) db 0