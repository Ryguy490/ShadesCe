# Shades CE standalone assembly port

## Objective

Rebuild the uploaded `SHADESCE.8xp` as a standalone TI-84 Plus CE eZ80 assembly program that Cesium can launch, with no CelticCE Flash App or CelticCE OS hooks installed.

## Original artifact inspected

- File: `SHADESCE.8xp`
- TI variable name: `SHADESCE`
- TI-83 Plus family file signature: `**TI83F*`
- Variable type: `0x05` (TI-BASIC program)
- Tokenized program body: 4,835 bytes
- This is a compiled/tokenized BASIC program, not assembly source or a ready-to-run native assembly binary.
- The current uploaded version corresponds to the v1.3 release described by the author on Cemetech (January 2025).

## Reverse-engineering progress

A first-pass token-level listing has now been generated from the 4,835-byte program body using the TI-84 Plus CE token catalog. The listing is sufficient to identify the major program structure and CelticCE calls, but it is not yet a fully validated source reconstruction. In particular, some token encodings and formatting still need cross-checking before treating the listing as an authoritative source file.

### Confirmed program structure

1. **Runtime dependency guard:** the program checks for the CelticCE service and displays the message `Get Celtic CE to run this: bit.ly/CelticCE` before returning if the required service is unavailable.
2. **Initialization:** configures graph-screen state, initializes the `SHADE` settings list and `L₆` palette data, then draws the title/menu.
3. **Main menu:** Start, Options, Quit.
4. **Options:** background color, tile theme, and difficulty (Easy / Normal / Hard). The selected settings are stored in `ʟSHADE`.
5. **Gameplay:** uses a 4-column board represented through list data, a falling tile, left/right movement, fast drop, a landing/ghost indicator, score, and per-difficulty high scores.
6. **Pause menu:** Resume, Restart, Menu.
7. **Game over:** displays the score and a new-high-score message when applicable.
8. **Exit/cleanup:** deletes temporary lists, clears the graph display, archives `ʟSHADE`, restores graph data, deletes its temporary graph database, and calls CelticCE screen-reset functionality.

### CelticCE calls identified

The first-pass listing identifies these call IDs and their documented services:

| Call | Count | CelticCE service | Porting requirement |
|---|---:|---|---|
| `det(0,...)` | 1 | ReadLine (Celtic 2 CSE) | Determine exact dependency-check semantics; replace with a native availability/service check or remove the guard in the standalone build. |
| `det(15,...)` | 46 | FillRect (Doors CE 9) | Arguments are color low byte, color high byte, x, y, width, height. Implement filled-rectangle drawing with equivalent RGB565 colors and clipping. |
| `det(58,...)` | 1 | ShiftScreen | Arguments are direction, amount, x, y, width, height. The observed call shifts down (direction 1) by one tile-height within the board region during row-clear animation. |
| `det(60,...)` | 4 | DrawRect | Arguments are color low byte, color high byte, x, y, width, height. Implement rectangle outlines for option/theme indicators and tile animations. |
| `det(68,...)` | 1 | HorizLine | Implement horizontal line drawing. |
| `det(69,...)` | 1 | VertLine | Implement vertical line drawing. |
| `det(82,...)` | 1 | ResetScreen | Replace with native screen-state restoration/cleanup. |

The call counts are from a first-pass token scan and should be rechecked against the final validated disassembly before implementation sign-off.

## Gameplay and data observations

- The game is intentionally drawn in the graph-screen area, rather than using the entire calculator display.
- The board state is stored in `L₁`; per-column merge/height bookkeeping uses `L₃`.
- `L₆` contains the palette/theme color values.
- `ʟSHADE` stores persistent preferences and high scores.
- The program includes the v1.3 settings: multiple background colors, grayscale/blue/red tile themes, and three difficulty settings.
- Row clears shift the board and then perform merge/condense logic; this is a key gameplay rule that must be preserved.
- Pause, restart, and return-to-menu are implemented in the original flow.

## Porting implications

This cannot safely be converted by changing the file extension or wrapping the existing program. A real port must reconstruct the program's control flow and replace CelticCE-dependent operations with native eZ80 code.

The graphics calls are a manageable, finite replacement surface: filled rectangles, outlines, horizontal/vertical lines, screen-region shifting, and screen reset. CelticCE documents these routines in top-left-origin pixel coordinates on the 320×240 display. The observed row-clear shift call uses direction 1 (down) and shifts a bounded board region by the tile height. The larger remaining task is to reproduce the BASIC game loop, list-based board/merge logic, menus, key handling, persistent settings/high scores, and visual timing in assembly.

The TI-84 Plus CE assembly packaging format is also confirmed: a standalone executable is an assembly program variable (commonly distributed as an `.8xp`) with the CE assembly token/header, not a BASIC program renamed to `.8xp`. The build must use a real eZ80 assembler and a matching CE equates/include set; the reference tutorial demonstrates the `tExtTok,tAsm84CeCmp` header and `userMem-2` origin.

## Required next work

1. Validate the token listing against a second TI-84 Plus CE token decoder, including the opening CelticCE guard and all string/data boundaries.
2. Extract the full settings/palette constants and document the exact board/list layout and merge/row-clear algorithm.
3. Define native routines for RGB565 drawing, rectangle fill/outline, horizontal/vertical lines, region shifting, key polling, and screen restoration.
4. Reimplement menu/options/gameplay/pause/game-over/save behavior in eZ80 assembly.
5. Establish a reproducible CEdev/assembler build and generate a correctly packaged TI-84 Plus CE assembly program.
6. Test the executable in an emulator and on hardware, then verify Cesium launch and clean exit.

## Safety and compatibility constraints

- Keep the original `SHADESCE.8xp` unchanged.
- Do not claim the port is complete until a compiled executable has been produced and tested.
- Do not require the CelticCE app or its hooks at runtime.
- Preserve the original user-visible behavior unless a change is explicitly approved.

## Current status

The original BASIC program has been partially disassembled and the CelticCE dependency surface has been identified. This is meaningful reverse-engineering progress, not a completed port. No standalone assembly source or executable has been built yet.


## Native assembly project started

A first native assembly project has now been added under `asm/`:

- `asm/SHADES.asm`: TI-84 Plus CE executable entry point and OS handoff smoke-test screen.
- `asm/graphics.asm`: first native 8bpp filled-rectangle routine (`FillRect8`), using the CE framebuffer at `ti.vRam`.
- `asm/include/`: eZ80 instruction macros, TI file-format macros, and CE OS equates.
- `.github/workflows/build-shadesce.yml`: CI workflow to build a `SHADES.8xp` artifact.

The first CI attempt exposed a toolchain-version mismatch: the bundled fasmg binary was older than the eZ80 macro files. The workflow has been changed to build a current fasmg from the upstream eZ80 assembler project before assembling. This corrected workflow is currently running; its result must be checked before calling the executable buildable.

**Important:** `SHADES.asm` is currently only a boot/OS-return smoke test, not the playable Shades game. `FillRect8` is the first graphics primitive and is not yet wired into the game UI. No playable standalone port is complete. The next implementation work is the remaining graphics primitives, keypad/game state machine, original tile merge/row-clear logic, settings and high-score persistence, followed by emulator/hardware testing.


### Build validation update

The CI bootstrap now successfully installs a current upstream fasmg binary. The subsequent assembly step still fails while parsing the upstream eZ80 macro include at `execute =assume? value` (line 58 of `ez80.alm`). This is a toolchain/macro compatibility failure, not a game-code diagnostic. No `SHADES.8xp` artifact was produced.

The next build task is to resolve the fasmg-eZ80 macro/tool version pairing (or switch the project to a compatible SPASM-NG/CE assembly build path) and obtain a clean assembly of the smoke-test executable before adding game logic.


## Build validation: first native executable produced

The FASMG failure was caused by the project include setup omitting the required `commands.alm` CALM command definitions. The build now uses the matching prebuilt FASMG binary from CE-Programming/asm-docs, and `ez80.inc` includes `commands.alm` before `ez80.alm`.

The first assembly diagnostic then exposed invalid byte-register stores in `FillRect8`; those were corrected by moving the values through A.

GitHub Actions run **50961366411** completed successfully on 2026-12-22. It produced `SHADES.8xp` (374 bytes), which was inspected and identified as a TI-83+ family assembly program file. Artifact: `SHADES-standalone-asm`.

**Scope warning:** this is the first successfully assembled native executable / boot-screen smoke test. It is not yet a playable Shades port. The current program displays a standalone test screen and handles Enter/Clear; gameplay, menus, tile logic, options, persistence, and full graphics remain to be implemented and tested.


## Native graphics foundation update — 2026-12-22

The initial `FillRect8` routine was not suitable for the default TI-84 Plus CE OS display mode. The CE normally uses a 320×240, 16bpp framebuffer (two bytes per pixel), so the port now uses the native RGB565 framebuffer without switching the LCD into the graphx 8bpp palette mode.

Implemented in `asm/graphics.asm`:

- `FillRect16`: filled RGB565 rectangle.
- `DrawRect16`: one-pixel rectangle outline, built from four fills.
- `HLine16` and `VLine16`: one-pixel horizontal and vertical line helpers.

The parameter block stores 24-bit x/y/width/height values and a little-endian RGB565 color word. These routines do not clip coordinates; callers must keep drawing inside the 320×240 framebuffer.

The boot smoke test now draws a red rectangle using `FillRect16`. GitHub Actions run [50963056455](https://github.com/Ryguy490/ShadesCe/actions/runs/50963056455) successfully assembled the updated executable and uploaded the `SHADES-standalone-asm` artifact. This confirms assembly/package generation only. It has not yet been launched in CEmu or on calculator hardware, and it is not a playable game.

## Confirmed gameplay behavior to preserve

The original author's v1.3 development thread confirms that a complete row clear can trigger repeated downward movement and same-shade merges. During resolution, tiles prioritize merging downward; after a merge, the next tile above falls and attempts to merge, and this repeats until the column settles. Row clears may therefore chain through multiple rows. The author also confirms that difficulty changes the height threshold at which the game ends, and that the v1.3 options include background color, grayscale/blue/red tile themes, and Easy/Normal/Hard.

Reference: https://www.cemetech.net/forum/viewtopic.php?p=262973 (posts dated 2023-12-02, 2023-12-11, and 2025-01-12).

## Current implementation status

- Native executable entry point: present.
- Native RGB565 rectangle/line primitives: assembled successfully.
- Complete game loop, menus, board state, row-clear/merge engine, scoring, difficulty handling, high-score persistence, and final screen cleanup: not yet ported.
- Emulator and physical calculator testing: not yet performed.


## Native board engine update — 2026-12-22

Added `asm/game.asm` with a first working board-state subsystem:

- Four column stacks stored bottom-up in a fixed 16-cell-per-column buffer.
- `BoardReset` clears board cells and column heights.
- `BoardPlaceTile` inserts a nonzero shade into a selected column and reports invalid/full columns with carry set.
- `GameResolveColumn` scans bottom-up, merges adjacent equal shades into one darker shade, shifts tiles above down, and repeats at the same index to support multi-step merges.
- `GameResolveRows` finds a horizontal row containing the same nonzero shade in all four columns, removes it, drops tiles above, resolves vertical merges in all columns, and rescans for chain clears.
- `GameRemoveRow` and `GameResolveAllColumns` provide the row-removal and settling passes.

The game entry-point smoke test now runs a board-engine scenario: it builds four columns with a shared middle row, clears that row, and checks that the resulting falling tiles merge into the expected darker values. The test result is printed as PASS or FAIL when the executable is launched.

GitHub Actions run [50963557407](https://github.com/Ryguy490/ShadesCe/actions/runs/50963557407) completed successfully and uploaded artifact `SHADES-standalone-asm` (artifact ID `17507875586`). This confirms that the expanded assembly source assembles and packages. The runtime self-test has not yet been executed in CEmu or on a calculator.

**Known provisional detail:** the 16-cell storage capacity is an implementation buffer, not yet the original game's confirmed visible row count or difficulty threshold. The game-over height limits, exact tile geometry, scoring rules, menus/options, falling-tile controls, animation timing, persistent settings/high scores, and complete screen restoration still need to be ported.


## Board logic follow-up — 2026-12-22

Added a row-clear counter (`game_rows_cleared`) and `GameCheckOver`, which checks all four column heights against a caller-selected `game_over_limit`. The startup self-test now also verifies that exactly one row was cleared and checks both sides of the height-threshold comparison.

GitHub Actions run [50963771432](https://github.com/Ryguy490/ShadesCe/actions/runs/50963771432) successfully assembled the expanded program and uploaded artifact `SHADES-standalone-asm` (artifact ID `17507821055`).

This is still a source-level and assembly-build milestone. The 16-row storage buffer and exact gameplay threshold values remain provisional until the original v1.3 program's dimensions and difficulty constants are fully recovered. The runtime self-test still needs to be run in CEmu or on hardware.


## Falling-tile state helpers — 2026-12-22

Added provisional current-tile helpers to `asm/game.asm`:

- `GameSpawnCurrent` initializes the current tile and selects a shade from a caller-configured range.
- `GameRandomShade` uses an 8-bit LFSR and rejection sampling to return a shade in the configured range.
- `GameMoveCurrentLeft` / `GameMoveCurrentRight` enforce the four-column bounds.
- `GameDropCurrent` places the current tile, resolves the board, and spawns the next tile if the placement succeeds.

The startup self-test now exercises movement boundaries, random shade bounds, hard-drop placement, next-tile spawning, row clearing, cascading merges, and game-over threshold checks.

GitHub Actions run [50963903768](https://github.com/Ryguy490/ShadesCe/actions/runs/50963903768) successfully assembled and packaged this expanded source. Artifact `SHADES-standalone-asm` is available as artifact ID `17506129737`.

The random shade count and spawn column are still provisional, and the helpers are not yet wired into a timed falling-tile game loop or renderer. The runtime self-test has not yet been executed on an emulator or calculator.

## First playable native prototype — 2026-12-22

A first interactive falling-tile prototype is now wired into the standalone executable entry point. It is a test build, not a faithful v1.3 visual recreation yet.

Implemented in `asm/prototype.asm`:

- Timed gravity with a visible falling tile.
- Four-column, sixteen-storage-row playfield renderer using the native RGB565 framebuffer.
- Left/right movement.
- Down or Enter hard drop.
- Mode pauses/resumes.
- Clear exits cleanly back to the OS.
- Tile colors use a provisional six-color palette.
- Landed tiles feed the existing merge, row-clear, and chain-settling engine.
- Full-column placement failure ends the prototype run.

The executable assembles successfully in GitHub Actions run [#51](https://github.com/Ryguy490/ShadesCe/actions/runs/50964460411). The `SHADES-standalone-asm` artifact is 1,304 bytes (artifact ID `17508565386`).

**Important testing caveat:** this confirms assembly and TI-84 Plus CE program packaging only. The prototype has not yet been launched in CEmu or on calculator hardware. The board dimensions, palette, gravity rate, spawn column, and controls are provisional where they have not been confirmed from the original v1.3 source. Scoring, menus/options, pause menu, high-score persistence, difficulty-specific thresholds, ghost/landing guide, and original animations remain future work. The game should be treated as an early test prototype.
