# Super Mario Engine (8086 assembly, VGA Mode 13h)

**Team:** ADD GROUP NUMBER, MEMBER NAMES AND ROLL NUMBERS HERE
(also edit `str_team_info` in `data.asm` so they show on the title screen).

## Build and run
    build.bat                (or: nasm -f bin mario.asm -o MARIO.COM -w+all)
    DOSBox 0.74-3: mount the folder, then run MARIO.COM
The main file is `mario.asm`; it `%include`s every module. It assembles with no warnings.

## Modules
| File | Purpose |
|---|---|
| mario.asm | Entry, memory setup, main loop, state jump table, exit |
| data.asm | Constants, strings, variables, working map, enemy/particle tables |
| timer.asm | PIT 30 Hz install/restore, IRQ0, frame wait |
| keyboard.asm | INT 09h handler, 128-byte key-state and press-edge tables |
| graphics.asm | Palette, PutPixel, FillRect, DrawSprite, DrawTile, map, text, frame-buffer blit |
| sprites.asm | Palette data and all pixel art |
| camera.asm | One-way scrolling camera |
| hud.asm | AddScore (ADD/ADC, cap 999,999), HUD, digit printing via stack |
| player.asm | Mario physics, jump cut-off, coins, flag pole, death entry |
| collis.asm | GetTile, rectangle overlap, tile collision, block hits |
| enemies.asm | Goomba/Koopa AI, shells, stomp chain, damage |
| level.asm | Level reset, flag slide, clock, mushroom, effects, map and enemy data |
| sound.asm | Non-blocking PC speaker SFX (PIT channel 2 + port 61h, 30 Hz sequencer) |
| menu.asm | Title, pause, win, game-over screens and state handlers |

## Controls
Left/Right move, Left Shift run, Space jump (hold for higher), P pause, Esc back/title.
Title menu: Up/Down/Enter. **Debug keys:** F1 on title = colour test, F2 in play = clock to 5 s, F3 in play = coins to 99.

## Design notes
- **Memory:** `.COM` program; the block is shrunk to 64 KB and a second 64 KB block is allocated from DOS for the off-screen frame buffer.
- **Frame rate:** PIT channel 0 at 30 Hz; the clock drops one unit per 30 frames.
- **Movement:** 8.8 fixed point. **Procedures** take parameters on the stack (BP frame, `ret n`) and preserve registers they do not return.
- **States:** Title, Playing, Paused, Dying, Life Lost, Flag Slide, Win, Game Over, dispatched through `state_jump_table`.

## Bonus features
- **Sound effects:** Non-blocking PC speaker sound effects via PIT channel 2 and port `61h`, driven frame-by-frame at 30 Hz (`sound.asm`: jump, coin, block bump, brick break, stomp, shell kick, mushroom power-up, hurt, death, flagpole fanfare, 1-UP, and menu navigation), with clean port `61h` restore on exit.
- **Walking animation:** Multi-frame walk/run animations for Small Mario, Super Mario, Goomba, Koopa, spinning shell, coins, and "?" blocks.
- **"Hurry" clock blink:** HUD timer blinks red when remaining time drops below 100 seconds.

## Deviations / limitations
Controls menu, pause-menu options, parallax clouds, brick debris, and coin pop-up go beyond the manual. The stone at the flag pole base blocks ground walking, so the pole is reached by jumping (score depends on the row of Mario's feet).
