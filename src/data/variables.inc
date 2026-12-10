; ============================================================================
; VARIABLES & GAME DATA
; ============================================================================
; --- System & Hardware Vectors ---
old_int9_off    dw 0
old_int9_seg    dw 0
old_int1c_off   dw 0
old_int1c_seg   dw 0
buffer_seg      dw 0                    ; Off-screen 64 KB frame buffer segment
tick_counter    dw 0                    ; Incremented by INT 1Ch ISR
last_tick       dw 0
tick_delta      dw 0                    ; 18.2 Hz ticks since previous frame (usually 0 or 1)
sec_accum       dw 0                    ; Fractional accumulator for 1s clock
anim_tick       db 0

; --- State Machine ---
game_state      db STATE_TITLE
menu_choice     db 0                    ; 0 = START GAME, 1 = EXIT
state_timer     dw 0
win_phase       db 0
pit_death_flag  db 0

state_jump_table:
    dw DoStateTitle
    dw DoStatePlaying
    dw DoStatePaused
    dw DoStateDying
    dw DoStateLifeLost
    dw DoStateWinSeq
    dw DoStateComplete
    dw DoStateGameOver
    dw DoStateExit

; --- Keyboard State & Edge Locks ---
key_state       times 128 db 0
key_seen        times 128 db 0          ; 1 = game has observed this key as down
key_defer       times 128 db 0          ; 1 = released before game saw it; clear next poll
esc_edge        db 0                    ; 1 for exactly one frame when ESC is newly pressed
lock_esc        db 0
lock_enter      db 0
lock_up         db 0
lock_down       db 0
lock_p          db 0
lock_jump       db 0
lock_debug      db 0

; --- Hero State ---
mario_x         dw 32                   ; Whole world X (pixels)
mario_y         dw 144                  ; Whole world Y (top-left of sprite)
mario_x_frac    db 0                    ; 8.8 fractional X byte
mario_y_frac    db 0                    ; 8.8 fractional Y byte
mario_vx        dw 0                    ; Signed 8.8 fixed-point horizontal vel
mario_vy        dw 0                    ; Signed 8.8 fixed-point vertical vel
mario_on_ground db 1
mario_facing    db 1                    ; 1 = right, 0 = left
mario_form      db 0                    ; 0 = Small (16x16), 1 = Super (16x24)
mario_hp        db 1                    ; 1 = Small, 2 = Super
mario_invuln    db 0                    ; Damage invulnerability frames (blinks)
stomp_grace     db 0                    ; Silent post-stomp grace frames (no blink)
stomp_chain     db 0                    ; Consecutive stomps in single jump
camera_x        dw 0                    ; Horizontal camera scroll offset

; --- Score, Coins, Lives & Clock ---
score_lo        dw 0                    ; 32-bit score low word
score_hi        dw 0                    ; 32-bit score high word
time_bonus      dw 0                    ; Time left * 50 on level complete
final_score_lo  dw 0
final_score_hi  dw 0
mario_coins     db 0
mario_lives     db 3
game_time       dw 300                  ; Starts at 300 seconds

; --- Mushroom Power-Up & Pop-Up Coin ---
mush_active     db 0
mush_dir        db 1
mush_x          dw 0
mush_y          dw 0
mush_vy         dw 0

pop_coin_timer  db 0
pop_coin_x      dw 0
pop_coin_y      dw 0

; --- PC Speaker Non-Blocking Sound ---
sound_ticks     db 0

; --- Stomp Chain Table ---
stomp_points:
    dw 100, 200, 400, 500, 800, 1000, 2000, 4000, 5000, 8000

; --- UI Text Strings ---
str_big_title   db 'SUPER MARIO', 0
str_subtitle    db 'E N G I N E', 0
str_menu_start  db 'START GAME', 0
str_menu_exit   db 'EXIT', 0
str_controls    db 'ARROWS:MOVE  SHIFT:RUN  SPACE:JUMP', 0
str_hud_score   db 'SCORE', 0
str_hud_coins   db 'COINS', 0
str_hud_world   db 'WORLD', 0
str_hud_time    db 'TIME', 0
str_hud_lives   db 'LIVES', 0
str_hud_health  db 'HEALTH', 0
str_world_val   db '1-1', 0
str_paused      db 'P A U S E D', 0
str_resume      db 'PRESS P TO RESUME', 0
str_esc_title   db 'PRESS ESC FOR TITLE', 0
str_world_intro db 'WORLD  1-1', 0
str_lives_left  db 'LIVES LEFT', 0
str_gameover    db 'GAME OVER', 0
str_final_lbl   db 'FINAL SCORE:', 0
str_coins_lbl   db 'COINS:', 0
str_time_lbl    db 'TIME:', 0
str_win_title   db 'LEVEL COMPLETE!', 0
str_score_col   db 'SCORE', 0
str_coins_col   db 'COINS', 0
str_tleft_col   db 'TIME LEFT', 0
str_tbon_col    db 'TIME BONUS', 0
str_fscore_col  db 'FINAL SCORE', 0
str_press_ent   db 'PRESS ENTER TO CONTINUE', 0
str_ent_title   db 'PRESS ENTER FOR THE TITLE', 0
num_buf         db '000000', 0
