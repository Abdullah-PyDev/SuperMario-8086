# Super Mario Engine (DOS 16-bit NASM)

**Course:** EL2003 - Computer Organization and Assembly Language  
**Team:** Abdullah Shafiq, Nawal Ali  
**Target:** DOSBox (0.74-3+) / 8086 Real Mode, VGA Mode 13h (320x200, 256 colors)

## Build & Run
```bat
build.bat
```
Or with GNU Make:
```sh
make            # builds build/mario.com
make run        # launches DOSBox with dosbox.conf (cycles=max)
```

Requires NASM and DOSBox 0.74-3+. If running with your own DOSBox config, set `cycles=max` so the full 320x200 frame buffer redraw stays smooth.

## Controls
- **Move:** Arrow Keys or `A` / `D`
- **Run:** Hold `Left Shift`
- **Jump:** `Space` (or `W` / `Up`)
- **Pause:** `P`
- **Menu / Exit:** `Enter`, `Esc`
- **Debug keys (in-game):** `F1` (time = 5s), `F2` (coins = 99), `F3` (toggle Super Mario)

## Project Layout
```text
src/
  main.asm          org 100h + ordered %includes (entry assembly target)
  const.inc         equates: keys, palette, tiles, physics, enemy IDs, T2F()
  entry.asm         startup memory check, main loop, clean DOS exit
  data/
    vars.inc        mutable game state, state jump table, UI strings
    enemies.inc     enemy record table and World 1-1 spawn list
    lvldata.inc     original and working tilemap buffers (12x120)
    sprites.inc     16x16 and 16x24 sprite bitmaps
    font.inc        8x8 bitmap font
  system/
    keyboard.asm    INT 09h ISR + PollKeys (tap latch, ESC edge)
    timer.asm       INT 1Ch real-time tick counter
    sound.asm       non-blocking PC speaker tones
  game/
    lvlbuild.asm    World 1-1 tilemap builder
    session.asm     level and new-game reset
    score.asm       32-bit score and coin counters
    tilemap.asm     GetTile and IsTileSolid helpers
    states.asm      title, pause, dying, life-lost, win, game-over states
    playing.asm     per-frame gameplay update
    physics.asm     8.8 fixed-point Mario movement and tile collision
    items.asm       brick/question blocks, coins, and mushroom power-up
    enemies.asm     Goomba, Koopa Troopa, and sliding shell AI
    player.asm      hurt, death, and flagpole win triggers
    camera.asm      horizontal camera scrolling
  gfx/
    video.asm       VGA vertical retrace sync and 64 KB buffer flip
    prims.asm       PutPixel, FillRect, DrawSprite with clipping & mirroring
    text.asm        zero-flicker bitmap font and number rendering
  render/
    tiles.asm       background scenery and tilemap rendering
    hud.asm         top HUD bar (score, coins, world, time, lives, health)
    playing.asm     playfield entities and pop-up coin rendering
    screens.asm     title, pause, life-lost, level-complete, and game-over screens
```

## Architecture & Implementation Notes
- **Double Buffering:** Uses a 64 KB off-screen segment directly above `CS` (verified against `PSP:0002` at startup) and blits to `0A000h` on VGA vertical retrace (port `3DAh`) for flicker-free rendering.
- **Timing:** Logic and rendering run synchronized to the VGA Mode 13h vertical retrace (~70 Hz), while `INT 1Ch` (18.2 Hz) drives the real-time 1-second HUD clock (frozen while paused) and sound durations.
- **Fixed-Point Physics:** Mario movement, gravity, friction, and death-hop arcs use 8.8 fixed-point arithmetic with 1-px-below-feet ground probing for responsive jumping.
