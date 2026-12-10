; ============================================================================
; SUPER MARIO ENGINE (DOS 16-BIT x86 NASM ASSEMBLY - .COM EXECUTABLE)
; Course:   EL2003 - Computer Organization and Assembly Language
; Target:   DOSBox (v0.74-3 or later) / 8086 Real Mode
; Build:    make           (or: nasm -f bin -i src/ src/main.asm -o build/mario.com)
; Rules:    Strict 16-bit registers only (NO EAX/EBX/ECX/EDX/ESI/EDI/EBP/ESP)
;           Single flat org 100h image; every module below is %included here.
;
; MODULE MAP (include order matters: data first, then code)
;   constants.inc            equates only (no bytes emitted)
;   data/*                   variables, enemy table, level buffers, sprites, font
;   entry.asm                start, main loop, exit
;   system/*                 keyboard, timer, sound (hardware layer)
;   game/*                   level build, session, scoring, physics, AI, states
;   gfx/*                    video buffer, primitives, text
;   render/*                 tiles, HUD, playfield and screens
; ============================================================================

org 100h

jmp     start

%include "constants.inc"

; ---- Data ------------------------------------------------------------------
%include "data/variables.inc"
%include "data/enemies.inc"
%include "data/level_data.inc"
%include "data/sprites.inc"
%include "data/font.inc"

; ---- Entry point & main loop -----------------------------------------------
%include "entry.asm"

; ---- System layer ----------------------------------------------------------
%include "system/keyboard.asm"
%include "system/timer.asm"
%include "system/sound.asm"

; ---- Game logic ------------------------------------------------------------
%include "game/level_build.asm"
%include "game/session.asm"

; ---- Graphics --------------------------------------------------------------
%include "gfx/video.asm"
%include "gfx/primitives.asm"
%include "gfx/text.asm"

; ---- Game logic (continued) ------------------------------------------------
%include "game/score.asm"
%include "game/tilemap.asm"
%include "game/states.asm"
%include "game/playing.asm"
%include "game/physics.asm"
%include "game/items.asm"
%include "game/enemies.asm"
%include "game/player.asm"
%include "game/camera.asm"

; ---- Rendering -------------------------------------------------------------
%include "render/tiles.asm"
%include "render/hud.asm"
%include "render/playing.asm"
%include "render/screens.asm"
