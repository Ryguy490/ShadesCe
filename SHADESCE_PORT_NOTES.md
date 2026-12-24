# SHADES CE — Native Assembly Port

## Project target

Recreate SHADES CE as a standalone native eZ80 assembly program for the TI-84 Plus CE. The output is a standard executable `.8xp` that can be launched from Cesium.

## Current prototype

The first interactive prototype is implemented in `asm/`:

- `asm/SHADES.asm`: executable entry point.
- `asm/prototype.asm`: timed falling-tile loop, keypad handling, rendering, pause, and exit.
- `asm/game.asm`: four-column board storage, tile placement, same-shade merges, row clears, settling, chain resolution, random shade selection, and game-over checks.
- `asm/graphics.asm`: native RGB565 rectangle and line drawing primitives.
- `asm/include/`: eZ80 assembler macros, TI executable format, and TI-84 Plus CE OS equates.
- `.github/workflows/build-shadesce.yml`: reproducible assembly build and artifact upload.

### Prototype controls

| Key | Action |
|---|---|
| Left / Right | Move the falling tile |
| 2ND | Hard drop |
| Mode | Pause / resume |
| Clear | Exit |

### Current gameplay

- Timed falling tile.
- Four-column playfield with a provisional sixteen-row storage capacity.
- Six-color provisional tile palette.
- Landed tiles resolve vertical same-shade merges.
- Complete matching rows clear; tiles settle and chain reactions resolve.
- A full column ends the current run.

## Latest build

GitHub Actions run [#54](https://github.com/Ryguy490/ShadesCe/actions/runs/50964460411) successfully assembled and packaged the prototype. Artifact: `SHADES-standalone-asm` (1,304 bytes; artifact ID `17508565386`).

This validates assembly and TI-84 Plus CE program packaging. It does not yet validate runtime behavior: the build has not been launched in CEmu or on physical calculator hardware.

## Known gaps

The following are not yet complete:

- Exact original board dimensions, tile geometry, palette values, gravity timing, and difficulty thresholds.
- Original title/menu/options and pause/game-over screens.
- Scoring and persistent high scores.
- Difficulty selection and settings persistence.
- Landing/ghost guide and original animation behavior.
- Runtime validation in CEmu and on calculator hardware.
- Final screen-state cleanup and broader compatibility checks.

The original supplied program was a tokenized TI-BASIC artifact, not an assembly source project. The current native implementation is an independent reconstruction. Do not treat the present prototype as a finished or visually faithful release.
