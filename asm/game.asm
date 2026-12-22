; Core board storage and vertical merge engine for SHADES CE.
;
; Model:
;   - Four independent columns.
;   - Each column is stored bottom-up in a fixed 16-cell slot.
;   - Zero means empty; nonzero values identify tile shades.
;   - Two adjacent equal shades merge into one tile one shade darker.
;   - Merging is resolved downward-first: after a merge, the tile above
;     shifts down and is checked against the newly darkened tile again.
;
; The fixed storage height is intentionally larger than the visible play
; height. The difficulty-specific game-over thresholds will be applied by
; the game loop once the original v1.3 layout constants are fully ported.
;
; API:
;   BoardReset:
;       Clears all board cells and column heights.
;   BoardPlaceTile:
;       A = column (0..3), B = shade (nonzero)
;       Carry set if the column is invalid/full; clear on success.
;       Automatically resolves vertical merges in that column.
;   GameResolveColumn:
;       A = column (0..3); resolves all adjacent same-shade merges.
;
; Clobbers registers A, B, DE, HL and flags.

BOARD_COLS := 4
BOARD_ROWS := 16

BoardReset:
    ld hl,game_board
    ld de,game_board+1
    ld bc,BOARD_COLS*BOARD_ROWS-1
    ld (hl),0
    ldir

    ld hl,game_heights
    ld b,BOARD_COLS
    xor a
.reset_heights:
    ld (hl),a
    inc hl
    djnz .reset_heights
    ret

BoardPlaceTile:
    ld (game_col),a
    ld a,b
    ld (game_shade),a
    ld a,(game_col)
    cp BOARD_COLS
    jr nc,.place_failed

    ld hl,game_heights
    ld de,0
    ld e,a
    add hl,de
    ld a,(hl)
    cp BOARD_ROWS
    jr nc,.place_failed

    ld (game_row),a
    inc (hl)

    ld a,(game_col)
    call GameColumnBase
    ld a,(game_row)
    ld de,0
    ld e,a
    add hl,de
    ld a,(game_shade)
    ld (hl),a

    ld a,(game_col)
    call GameResolveColumn
    or a
    ret

.place_failed:
    scf
    ret

; Return the start of a column in HL.
; Input: A = column number.
GameColumnBase:
    ld hl,game_board
    ld de,BOARD_ROWS
    ld b,a
    or a
    ret z
.column_offset:
    add hl,de
    djnz .column_offset
    ret

; Resolve equal adjacent tiles in one column, working from the bottom up.
; Each pair becomes one tile one shade darker. After removing the upper tile,
; the newly fallen tile at the same index is tested again against the tile
; beneath it, allowing multi-step cascades.
GameResolveColumn:
    ld (game_col),a
    call GameColumnBase
    ld (game_col_base),hl

    ld hl,game_heights
    ld a,(game_col)
    ld de,0
    ld e,a
    add hl,de
    ld a,(hl)
    cp 2
    ret c
    ld (game_height),a

    ld a,1
    ld (game_index),a

.resolve_loop:
    ; Compare cell[index] with cell[index-1].
    ld a,(game_index)
    ld de,0
    ld e,a
    ld hl,(game_col_base)
    add hl,de
    ld a,(hl)
    dec hl
    cp (hl)
    jr nz,.advance_index

    ; Equal shades: darken the lower tile.
    inc (hl)

    ; Shift all cells above the merged pair down by one.
    ; LDIR copies forward because destination is below source.
    ld a,(game_index)
    ld de,0
    ld e,a
    ld hl,(game_col_base)
    add hl,de
    push hl
    pop de
    inc hl
    push hl
    push de

    ; Remaining cells = old height - index - 1.
    ld a,(game_height)
    ld hl,0
    ld l,a
    ld a,(game_index)
    ld de,0
    ld e,a
    or a
    sbc hl,de
    dec hl
    ld a,h
    or l
    jr z,.no_cells_to_shift
    push hl
    pop bc
    pop de
    pop hl
    ldir
    jr .shift_complete

.no_cells_to_shift:
    pop de
    pop hl

.shift_complete:
    ; One tile was consumed; update the column height.
    ld hl,game_heights
    ld a,(game_col)
    ld de,0
    ld e,a
    add hl,de
    dec (hl)
    ld a,(hl)
    ld (game_height),a
    jr .check_index

.advance_index:
    ld a,(game_index)
    inc a
    ld (game_index),a

.check_index:
    ; Stop when index reaches the current height.
    ld a,(game_index)
    ld b,a
    ld a,(game_height)
    cp b
    jr nz,.resolve_loop
    ret

game_board:       rb BOARD_COLS*BOARD_ROWS
game_heights:     rb BOARD_COLS
game_col:         db 0
game_shade:       db 0
game_row:         db 0
game_height:      db 0
game_index:       db 0
game_col_base:    dd 0
