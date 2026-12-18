# Super Mario 8086: A Platformer in Pure Assembly
 
A complete side-scrolling platformer written in **16-bit 8086 assembly** for DOS. It draws in **VGA Mode 13h** (320x200, 256 colours), and it recreates the feel of World 1-1 and adds a second level, World 1-2: running, variable-height jumping, enemies, power-ups, a flagpole finish and a castle.
 
There are no libraries and no C runtime. The program talks to the hardware directly: it installs its own keyboard and timer interrupt handlers, programs the VGA palette, renders to an off-screen buffer and copies it to video memory once per frame. The result is a single `.COM` file.
 
> **Play it now:** [run the game in your browser](https://abdullah-pydev.github.io/SuperMario-8086/), with nothing to install.
>
> **Project status:** complete. The game is playable from the title screen to the win screen, assembles with no NASM warnings, and has a [test report](#testing) covering all 17 demo tests.
 
---
 
## Table of contents
 
- [What it does](#what-it-does)
- [Screenshots](#screenshots)
- [Play in your browser](#play-in-your-browser)
- [Controls](#controls)
- [Scoring](#scoring)
- [How the game runs](#how-the-game-runs)
- [Technical overview](#technical-overview)
- [Architecture](#architecture)
- [Project structure](#project-structure)
- [Building and running](#building-and-running)
- [Design decisions](#design-decisions)
- [Debug keys](#debug-keys)
- [Deviations from the manual](#deviations-from-the-manual)
- [Known limitations](#known-limitations)
- [Testing](#testing)
- [Team](#team)
 
---
 
## What it does
 
- **Has two levels.** World 1-1 is the classic opener. World 1-2 adds pits, pipes, stone stairs and Koopas on higher ledges. Pressing Enter on the Level Complete screen moves on to the next level.
- **Scrolls through 60 x 12 tile levels** (960 x 192 pixels) with a one-way camera that follows Mario.
- **Moves Mario with real momentum.** Walk, run, skid, and jump with variable height: hold Space for a higher jump.
- **Has two Mario sizes.** Small Mario (16x16) and Super Mario (16x32) have separate sprites and hitboxes.
- **Includes question blocks and bricks.** Hit a `?` block for a coin or a mushroom. Super Mario breaks bricks into debris.
- **Has two enemy types.** Goombas walk and can be stomped flat. Koopas retreat into a shell that can be kicked to knock out other enemies.
- **Rewards stomp chains.** Consecutive stomps without touching the ground score 100, 200, 400, 500, 800, 1000, 2000, 4000, 5000 and 8000, then give an extra life.
- **Ends with a flagpole.** The score depends on how high Mario grabs the pole. After the slide, Mario walks to the castle and the remaining time is converted to points.
- **Has a full set of screens:** title, controls, pause, life lost, win and game over.
- **Plays sound effects** through the PC speaker (see [Technical overview](#technical-overview)).
- **Shows a HUD** with score, coins, world, time and lives. The timer blinks when time is running out.
 
---
 
## Screenshots

| Title screen | Scrolling level |
|---|---|
| ![Title screen](tests/screenshots/Abdullah_tests/01_title.png) | ![Gameplay](tests/screenshots/Abdullah_tests/03_scroll.png) |
| **Breaking bricks** | **Kicking a shell** |
| ![Brick breaking](tests/screenshots/Abdullah_tests/06_brick_break.png) | ![Shell](tests/screenshots/Abdullah_tests/12_shell_kicked.png) |
| **Flagpole** | **Level complete** |
| ![Flagpole](tests/screenshots/Abdullah_tests/14_super_high_slide.png) | ![Level complete](tests/screenshots/Abdullah_tests/14_super_high_complete.png) |

<details>
<summary>More screenshots</summary>

| Controls | Pause |
|---|---|
| ![Controls](tests/screenshots/Abdullah_tests/01_controls.png) | ![Pause](tests/screenshots/Abdullah_tests/15_pause.png) |
| **Super form** | **Game over** |
| ![Super form](tests/screenshots/Abdullah_tests/05_super.png) | ![Game over](tests/screenshots/Abdullah_tests/16_game_over.png) |

</details>

### World 1-2

| Intro card | Opening section |
|---|---|
| ![World 1-2 intro](docs/screenshots/level2/01_world_1-2_intro.png) | ![Level 2 start](docs/screenshots/level2/02_level2_start.png) |
| **Mushroom power-up** | **Super Mario** |
| ![Mushroom](docs/screenshots/level2/03_mushroom.png) | ![Super Mario](docs/screenshots/level2/04_super_mario.png) |
| **Pits, pipes and Koopas** | **Flagpole** |
| ![Pits, pipes and Koopas](docs/screenshots/level2/05_pits_pipes_koopa.png) | ![Flag slide](docs/screenshots/level2/06_flag_slide.png) |

![Level 2 complete](docs/screenshots/level2/07_level_complete.png)

---

## Play in your browser

The `docs/` folder holds a web build that runs the unchanged `MARIO.COM` inside [js-dos](https://js-dos.com), a DOSBox port for the browser. It is served with GitHub Pages at <https://abdullah-pydev.github.io/SuperMario-8086/>.

Click the game once so it captures the keyboard, then use the [controls](#controls) below. To rebuild the web bundle after changing the game, rebuild `MARIO.COM`, zip it together with `.jsdos/dosbox.conf` into `docs/mario.jsdos`, and push.

---

## Controls

| Key | Action |
|---|---|
| **Left / Right** | Move |
| **Left Shift** | Run (higher speed and acceleration) |
| **Space** | Jump. Hold for a higher jump |
| **P** | Pause or resume |
| **Up / Down / Enter** | Navigate and select in menus |
| **Esc** | In play or paused: title menu. On the title menu: exit to DOS. Also closes sub-screens |

The pause menu offers **Resume Game**, **Restart Level** and **Title Menu**.

---

## Scoring

| Event | Points |
|---|---|
| Coin (floating or from a block) | 200 |
| Mushroom | 1,000 |
| Breaking a brick | 50 |
| Kicking an idle shell | 400 |
| Enemy hit by a sliding shell | 500 |
| Stomp chain without landing | 100, 200, 400, 500, 800, 1000, 2000, 4000, 5000, 8000, then 1-ups |
| Flagpole, by the tile row of Mario's feet (top to bottom) | 5000, 2000, 800, 400, 100 |
| Time bonus | 50 per second left |

Every 100 coins gives an extra life. The clock starts at 300 seconds, and a new game starts with 3 lives.

---

## How the game runs
 
The game is a **state machine**. One state handler runs per frame, and each state has an update routine and a render routine.
 
```mermaid
stateDiagram-v2
    [*] --> Title
    Title --> Playing: Start game
    Playing --> Paused: P
    Paused --> Playing: Resume
    Paused --> Playing: Restart level
    Paused --> Title: Title menu / Esc
    Playing --> Title: Esc
    Playing --> Dying: Hit by enemy / pit / time up
    Dying --> LifeLost: Lives remain
    Dying --> GameOver: No lives left
    LifeLost --> Playing: Respawn
    Playing --> FlagSlide: Touch flagpole
    FlagSlide --> Win: Reach castle, add time bonus
    Win --> LifeLost: Enter (next level)
    Win --> Title: Esc / Enter after last level
    GameOver --> Title: Enter / Esc
```
 
The handlers are dispatched through a jump table indexed by the state number.

While playing, each frame updates in this order: player, mushroom, enemies, effects, camera, clock.

### Frame loop
 
```mermaid
flowchart TD
    A([Start of frame]) --> B[Wait for timer tick]
    B --> C{Game state}
    C --> D[Update: input, physics, enemies, timer]
    D --> E[Render scene into off-screen buffer]
    E --> F[Wait for vertical retrace]
    F --> G[Copy buffer to VGA memory]
    G --> H[Advance sound effect]
    H --> A
```
 
---
 
## Technical overview
 
| Area | Approach |
|---|---|
| **Target** | 8086 real mode, DOS `.COM` program, assembled with NASM |
| **Display** | VGA Mode 13h, 320x200, 256 colours, custom 37-colour palette programmed through the DAC |
| **Rendering** | All drawing goes to an off-screen buffer. The buffer is copied to `A000h` once per frame, after waiting for vertical retrace, so there is no tearing |
| **Memory** | The program shrinks its own block to 64 KB, then asks DOS for a second 64 KB block used as the frame buffer |
| **Timing** | The PIT is reprogrammed so IRQ0 fires at 30 Hz. The original BIOS handler is chained so the system clock keeps working, and the PIT is restored on exit |
| **Input** | A custom INT 09h handler reads scancodes directly and keeps 128-byte key-state and press-edge tables. The old handler is restored on exit |
| **Physics** | 8.8 fixed-point numbers for position and velocity, with separate acceleration, friction, skid and gravity values. Releasing Space while rising cuts the upward speed, which gives variable jump height |
| **Collision** | Tile-based. Horizontal and vertical movement are resolved separately, with head bumps that trigger blocks |
| **Scoring** | 32-bit score using `ADD` / `ADC`, capped at 999,999 |
| **Text** | The BIOS 8x8 ROM font is read from its address and drawn pixel by pixel into the buffer |
| **Sprites** | 16x16 and 16x32 pixel art stored as byte arrays, with colour 0 as transparent, plus clipping and horizontal flipping |
| **Sound** | PC speaker driven by PIT channel 2 and port `61h`. It is non-blocking: a small sequencer advances once per frame, and the port is restored on exit |
 
---
 
## Architecture
 
```mermaid
flowchart TD
    MAIN["mario.asm<br/>entry, main loop, exit"]
    MAIN --> SYS["system/<br/>timer, keyboard, sound"]
    MAIN --> GAME["game/<br/>player, enemies, collis, level, camera"]
    MAIN --> VIEW["video/<br/>graphics, hud, menu"]
    DATA[("data/<br/>constants, variables, sprites")] -.-> MAIN
```
 
`src/mario.asm` is the only file with `ORG` and the entry point. Every other file is included into it, contains only procedures and data, and is assembled into one flat binary.
 
---
 
## Project structure

```
SuperMario-8086/
├── src/
│   ├── mario.asm          entry point, memory setup, main loop, state dispatch, exit
│   ├── system/
│   │   ├── timer.asm      PIT install/restore, IRQ0 handler, frame wait
│   │   ├── keyboard.asm   INT 09h handler, key-state and press-edge tables
│   │   └── sound.asm      PC speaker sound effects
│   ├── game/
│   │   ├── player.asm     movement physics, jump control, coins, flagpole, death
│   │   ├── enemies.asm    enemy AI, shells, stomp chain, damage
│   │   ├── collis.asm     tile lookup, collision, block hits
│   │   ├── level.asm      level reset, flag slide, clock, mushroom, World 1-1 map and enemy data
│   │   ├── level2.asm     World 1-2 map and enemy data
│   │   └── camera.asm     one-way scrolling camera
│   ├── video/
│   │   ├── graphics.asm   primitives, tile and sprite drawing, text, buffer blit
│   │   ├── hud.asm        score handling, HUD, number printing
│   │   └── menu.asm       title, controls, pause, win and game-over screens
│   └── data/
│       ├── data.asm       constants, strings, variables, working map and tables
│       └── sprites.asm    palette data and pixel art
├── docs/                  browser build (index.html, mario.jsdos) and level 2 screenshots
├── tests/                 test reports and screenshots
└── build.bat              one-step Windows build script
```

---

## Building and running
 
```bash
git clone https://github.com/Abdullah-PyDev/SuperMario-8086.git
```

**Requirements**
 
- [NASM](https://www.nasm.us/) on your `PATH`
- [DOSBox](https://www.dosbox.com/) (developed and tested with **DOSBox 0.74-3**)
 
**Build**
 
```bat
build.bat
```
 
or manually:
 
```bash
nasm -f bin -I src/ src/mario.asm -o MARIO.COM -w+all
```

The build produces `MARIO.COM` with no warnings.
 
**Run**
 
```text
mount c path\to\SuperMario-8086
c:
MARIO.COM
```
 
For a smooth experience, set `cycles=max` in DOSBox, or use a fixed value of around 10000 or more.
 
---
 
## Design decisions
 
| Topic | Decision |
|---|---|
| File format | `.COM` program, so there is one segment and no relocation |
| Frame rate | Fixed, driven by the PIT. All physics values are tuned for that rate |
| Number format | 8.8 fixed point, with a separate fraction byte for each position |
| World size | 60 x 12 tiles. The map is copied into a working buffer on every life so broken bricks and used blocks reset |
| Camera | One-way: it moves right only, and Mario cannot walk back past the left edge of the screen |
| Enemies | Fixed table of 8 slots. Enemies update only while near the screen |
| Hitboxes | Narrower than the sprite, so collisions feel fair |
| Interrupts | Both handlers are installed at start and always restored on exit |
| Sound | Non-blocking, so music or effects never stall the game loop |
| Score cap | 999,999, so it always fits the six-digit HUD |
 
---
 
## Debug keys

These make the demo tests quicker to show.

| Key | Where | Effect |
|---|---|---|
| **F1** | Title screen | Colour test (37 palette colours) |
| **F2** | In play | Set the clock to 5 seconds |
| **F3** | In play | Set coins to 99 |

---

## Deviations from the manual

These features were added or changed:

- A Controls screen on the title menu.
- Restart Level and Title Menu options on the pause screen.
- Brick debris, coin pop-up and parallax clouds.
- Walk animation and a blinking low-time warning.
- PC speaker sound effects.
- Debug keys F2 and F3.

---

## Known limitations

- **Two levels.** World 1-1 and World 1-2 are included. There is no World 1-3 or later.
- **Left Shift only.** Right Shift does not work as the run key.
- **Stone at the flagpole base.** A low grab needs a small jump.
- **Emulator tested.** The game is tuned for DOSBox. Real hardware may differ in timing and sound.

---

## Testing

Testing was done on 12 December 2026. All 17 demo tests passed in the [full test report](tests/report/Abdullah_test_report/Test_Report.docx) by Abdullah Shafiq, with these notes:

- **Scrolling:** the stop at the far end of the world was not verified, because the flag triggers first.
- **Death as Small:** the animation took 1.83 s, slightly over the 1.5 s target.
- **Flagpole:** the 5000 and 100 tiers were tested; 2000, 800 and 400 were not.

**Nawal Ali** also tested the game, covering tests 1 to 6 (title menu, movement and jumping, scrolling, coins, mushroom and bricks). See her [test report](tests/report/Nawal_test_report/Testing_Report.md) and [screenshots](tests/screenshots/Nawal_tests/).

---

## Team

| Name | Roll number | Main areas |
|---|---|---|
| Abdullah Shafiq | 25F0039 | Video primitives, frame buffer, tile renderer, sprites and palette, camera, scoring and HUD, UI screens, sound, fixes, testing |
| Nawal Ali | 25F0019 | Keyboard and timer interrupts, player physics and collision, enemies and damage rules, level map and reset, flag state, clock, testing |