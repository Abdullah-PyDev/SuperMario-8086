# Super Mario 8086: A Platformer in Pure Assembly
 
A complete side-scrolling platformer written in **16-bit 8086 assembly** for DOS. It draws in **VGA Mode 13h** (320x200, 256 colours), and it recreates the feel of World 1-1: running, variable-height jumping, enemies, power-ups, a flagpole finish and a castle.
 
There are no libraries and no C runtime. The program talks to the hardware directly: it installs its own keyboard and timer interrupt handlers, programs the VGA palette, renders to an off-screen buffer and copies it to video memory once per frame. The result is a single `.COM` file.
 
> **Project status:** the full game loop is playable from the title screen to the win screen. See [Roadmap](#roadmap) for what is left.
 
---
 
## Table of contents
 
- [What it does](#what-it-does)
- [Screenshots](#screenshots)
- [Controls](#controls)
- [How the game runs](#how-the-game-runs)
- [Technical overview](#technical-overview)
- [Architecture](#architecture)
- [Project structure](#project-structure)
- [Building and running](#building-and-running)
- [Design decisions](#design-decisions)
- [Debug keys](#debug-keys)
- [Known limitations](#known-limitations)
- [Roadmap](#roadmap)
- [Team](#team)
 
---
 
## What it does
 
- **Scrolls through a 60 x 12 tile level** (960 x 192 pixels) with a one-way camera that follows Mario.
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
 
> Add screenshots to `docs/screenshots/` and keep the file names below, or change the paths.
 
**Title screen.** Menu with Start, Controls and Exit.
 
![Title screen](docs/screenshots/01-title.png)
 
**Gameplay.** Scrolling level, HUD and enemies.
 
![Gameplay](docs/screenshots/02-gameplay.png)
 
<details>
<summary>More screenshots</summary>

![Super Mario](docs/screenshots/03-super-mario.png)

![Flagpole](docs/screenshots/04-flagpole.png)

![Win screen](docs/screenshots/05-win.png)
 
</details>
 
---
 
## Controls
 
| Key | Action |
|---|---|
| **Left / Right** | Move Mario |
| **Left Shift** | Run (higher speed and acceleration) |
| **Space** | Jump. Hold for a higher jump |
| **P** | Pause |
| **Esc** | Back, or return to the title menu |
| **Up / Down / Enter** | Navigate and select in menus |
 
---
 
## How the game runs
 
The game is a **state machine**. One state handler runs per frame, and each state has an update routine and a render routine.
 
```mermaid
stateDiagram-v2
    [*] --> Title
    Title --> Playing: Start game
    Playing --> Paused: P
    Paused --> Playing: Resume
    Paused --> Title: Quit
    Playing --> Dying: Hit by enemy / pit / time up
    Dying --> LifeLost: Lives remain
    Dying --> GameOver: No lives left
    LifeLost --> Playing: Respawn
    Playing --> FlagSlide: Touch flagpole
    FlagSlide --> Win: Time bonus tallied
    Win --> Title
    GameOver --> Playing: Retry
    GameOver --> Title
```
 
### Frame loop
 
```mermaid
flowchart TD
    A([Start of frame]) --> B[Wait for timer tick]
    B --> C{Game state}
    C --> D[Update: input, physics, enemies, timer]
    D --> E[Render scene into off-screen buffer]
    E --> F[Wait for vertical retrace]
    F --> G[Copy buffer to VGA memory]
    G --> A
```
 
---
 
## Technical overview
 
| Area | Approach |
|---|---|
| **Target** | 8086 real mode, DOS `.COM` program, assembled with NASM |
| **Display** | VGA Mode 13h, 320x200, 256 colours, custom 37-colour palette programmed through the DAC |
| **Rendering** | All drawing goes to an off-screen buffer. The buffer is copied to `A000h` once per frame, after waiting for vertical retrace, so there is no tearing |
| **Memory** | The program shrinks its own block, then asks DOS for a second 64 KB block used as the frame buffer |
| **Timing** | The PIT is reprogrammed so IRQ0 fires at the game's frame rate. The original BIOS handler is chained so the system clock keeps working, and the PIT is restored on exit |
| **Input** | A custom INT 09h handler reads scancodes directly and keeps held-key flags plus single-press "edge" flags. The old handler is restored on exit |
| **Physics** | 8.8 fixed-point numbers for position and velocity, with separate acceleration, friction, skid and gravity values. Gravity is lower while the jump key is held |
| **Collision** | Tile-based. Horizontal and vertical movement are resolved separately, with head bumps that trigger blocks |
| **Scoring** | 32-bit score using `ADD` / `ADC`, capped at 999,999 |
| **Text** | The BIOS 8x8 ROM font is read from its address and drawn pixel by pixel into the buffer |
| **Sprites** | 16x16 and 16x32 pixel art stored as byte arrays, with colour 0 as transparent, plus clipping and horizontal flipping |
| **Sound** | PC speaker driven by PIT channel 2 and port `61h`. It is non-blocking: a small sequencer advances once per frame, and the port is restored on exit |
 
---
 
## Architecture
 
```mermaid
flowchart LR
    MAIN["mario.asm<br/>entry + main loop"] --> TIMER["timer.asm"]
    MAIN --> KB["keyboard.asm"]
    MAIN --> GFX["graphics.asm"]
    MAIN --> PLAYER["player.asm"]
    MAIN --> ENEMIES["enemies.asm"]
    MAIN --> LEVEL["level.asm"]
    MAIN --> MENU["menu.asm"]
 
    PLAYER --> COLLIS["collis.asm"]
    ENEMIES --> COLLIS
    LEVEL --> COLLIS
    GFX --> SPRITES["sprites.asm"]
    GFX --> HUD["hud.asm"]
    MAIN --> CAMERA["camera.asm"]
    MAIN --> SOUND["sound.asm"]
    ALL[("data.asm<br/>constants + variables")] -.-> MAIN
```
 
`mario.asm` is the only file with `ORG` and the entry point. Every other file is included into it, contains only procedures and data, and is assembled into one flat binary.
 
---
 
## Project structure
 
```
SuperMario-8086/
├── mario.asm        entry point, memory setup, main loop, state dispatch, exit
├── data.asm         constants, strings, variables, working map, enemy and particle tables
├── timer.asm        PIT install/restore, IRQ0 handler, frame wait
├── keyboard.asm     INT 09h handler, key-state and press-edge flags
├── graphics.asm     primitives, tile and sprite drawing, text, scenery, buffer blit
├── sprites.asm      palette data and all pixel art
├── camera.asm       one-way scrolling camera
├── hud.asm          score handling, HUD, number printing
├── player.asm       Mario physics, jump control, coins, flagpole, death
├── collis.asm       tile lookup, collision, block hits
├── enemies.asm      Goomba and Koopa AI, shells, stomp chain, damage
├── level.asm        level reset, flag slide, clock, mushroom, map and enemy data
├── sound.asm        PC speaker sound effects
├── menu.asm         title, controls, pause, win and game-over screens
└── build.bat        one-step Windows build script
```
 
---
 
## Building and running
 
**Requirements**
 
- [NASM](https://www.nasm.us/) on your `PATH`
- [DOSBox](https://www.dosbox.com/) (developed and tested with **DOSBox 0.74-3**)
 
**Build**
 
```bat
build.bat
```
 
or manually:
 
```bash
nasm -f bin mario.asm -o MARIO.COM -w+all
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
 
| Key | Where | Effect |
|---|---|---|
| **F1** | Title screen | Colour test |
| **F2** | In play | Set the clock to 5 seconds |
| **F3** | In play | Set coins to 99 |
 
---
 
## Known limitations
 
- **Single level.** Only World 1-1 is included.
- **Stone at the flagpole base.** The stone blocks ground walking, so the pole must be reached by jumping. The score depends on the row of Mario's feet.
- **Extras beyond the original manual:** controls menu, pause menu options, parallax clouds, brick debris and coin pop-up.
- **Emulator tested.** The game is tuned for DOSBox. Real hardware may differ in timing and sound.
- **Left Shift only.** Right Shift does not work as the run key.
 
---
 
## Roadmap
 
- [x] VGA Mode 13h rendering with off-screen buffer
- [x] Custom palette and pixel art
- [x] Custom keyboard and timer interrupts
- [x] 8.8 fixed-point Mario physics and tile collision
- [x] Goombas, Koopas, shells and stomp chain
- [x] Mushroom power-up and brick breaking
- [x] Flagpole, castle and time bonus
- [x] Title, pause, win and game-over screens
- [x] PC speaker sound effects
- [ ] Add screenshots to `docs/screenshots/`
- [ ] More levels
- [ ] Background music
- [ ] Optional: save high score to a file
 
---
 
## Team
 
| Name | Roll number |
|---|---|
| Abdullah Shafiq | 25f-0039 |
| Nawal Ali | 25f-0019 |
 