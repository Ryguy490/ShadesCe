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
    ld (game_rows_cleared),a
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
    call GameResolveRows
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

    ; Equal shades: darken the lower tile, capped at shade 8.
    ; The prototype palette supports eight levels; do not let cascades index
    ; beyond it when two already-maximal tiles merge.
    ld a,(hl)
    cp 8
    jr nc,.shade_capped
    inc (hl)
.shade_capped:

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
game_rows_cleared: db 0


; Resolve all complete horizontal rows. A row clears only when all four
; columns contain the same nonzero shade at that row index. After a clear,
; cells above the removed row shift down one position in each column, then
; all columns are merged bottom-up. The scan restarts so chain clears resolve.
GameResolveRows:
    xor a
    ld (game_scan_row),a
.scan_rows:
    ld a,(game_scan_row)
    cp BOARD_ROWS
    ret nc

    ld a,0
    call GameGetCellAtRow
    jr c,.next_row
    ld (game_match_shade),a

    ld a,1
    call GameGetCellAtRow
    jr c,.next_row
    ld b,a
    ld a,(game_match_shade)
    cp b
    jr nz,.next_row

    ld a,2
    call GameGetCellAtRow
    jr c,.next_row
    ld b,a
    ld a,(game_match_shade)
    cp b
    jr nz,.next_row

    ld a,3
    call GameGetCellAtRow
    jr c,.next_row
    ld b,a
    ld a,(game_match_shade)
    cp b
    jr nz,.next_row

    ; Four matching tiles: count the clear, settle every column, and rescan.
    ld a,(game_rows_cleared)
    inc a
    ld (game_rows_cleared),a
    ld a,(game_scan_row)
    call GameRemoveRow
    call GameResolveAllColumns
    xor a
    ld (game_scan_row),a
    jr .scan_rows

.next_row:
    ld a,(game_scan_row)
    inc a
    ld (game_scan_row),a
    jr .scan_rows

; Input A = column. Output A = tile at game_scan_row; carry if absent.
GameGetCellAtRow:
    ld (game_col),a
    ld hl,game_heights
    ld de,0
    ld a,(game_col)
    ld e,a
    add hl,de
    ld a,(hl)
    ld b,a
    ld a,(game_scan_row)
    cp b
    jr nc,.cell_missing

    ld a,(game_col)
    call GameColumnBase
    ld a,(game_scan_row)
    ld de,0
    ld e,a
    add hl,de
    ld a,(hl)
    or a
    jr z,.cell_missing
    ret

.cell_missing:
    xor a
    scf
    ret

; Remove the row identified by game_scan_row from every column that reaches it.
; Cells above the removed row shift down, and each affected column height drops.
GameRemoveRow:
    ld (game_scan_row),a
    xor a
    ld (game_col),a
.remove_column:
    ld a,(game_col)
    ld hl,game_heights
    ld de,0
    ld e,a
    add hl,de
    ld a,(hl)
    ld (game_height),a
    ld b,a
    ld a,(game_scan_row)
    cp b
    jr nc,.next_column

    ; Destination is the removed cell; source begins one cell above it.
    ld a,(game_col)
    call GameColumnBase
    ld a,(game_scan_row)
    ld de,0
    ld e,a
    add hl,de
    push hl
    pop de
    inc hl
    push hl
    push de

    ; Copy count = column height - removed row - 1.
    ld a,(game_height)
    ld hl,0
    ld l,a
    ld a,(game_scan_row)
    ld de,0
    ld e,a
    or a
    sbc hl,de
    dec hl
    ld a,h
    or l
    jr z,.no_row_shift
    push hl
    pop bc
    pop de
    pop hl
    ldir
    jr .row_shifted

.no_row_shift:
    pop de
    pop hl

.row_shifted:
    ld hl,game_heights
    ld a,(game_col)
    ld de,0
    ld e,a
    add hl,de
    dec (hl)

.next_column:
    ld a,(game_col)
    inc a
    ld (game_col),a
    cp BOARD_COLS
    jr c,.remove_column
    ret

; Resolve vertical merges in all four columns.
GameResolveAllColumns:
    xor a
    ld (game_col),a
.resolve_all_loop:
    ld a,(game_col)
    call GameResolveColumn
    ld a,(game_col)
    inc a
    ld (game_col),a
    cp BOARD_COLS
    jr c,.resolve_all_loop
    ret

game_scan_row:    db 0
game_match_shade: db 0


; Check the caller-selected game-over height threshold.
; Input: game_over_limit (nonzero). Carry set if any column reaches it.
GameCheckOver:
    ld hl,game_heights
    ld b,BOARD_COLS
.check_height:
    ld a,(hl)
    ld c,a
    ld a,(game_over_limit)
    cp c
    jr c,.game_over
    jr z,.game_over
    inc hl
    djnz .check_height
    or a
    ret
.game_over:
    scf
    ret

game_over_limit: db 0


; Current falling-tile state helpers.
; GameSpawnCurrent input: A = number of available tile shades (1..8).
; The spawn column defaults to the second column; the caller may move it.
; GameRandomShade returns a value in the configured range 1..shade_count.
GameSpawnCurrent:
    ld (game_shade_count),a
    call GameRandomShade
    ld (current_shade),a
    ld a,1
    ld (current_col),a
    ret

GameRandomShade:
    ; 8-bit maximal-length LFSR; reject values outside the configured range.
    ld a,(game_rng)
    rrca
    jr nc,.rng_no_xor
    xor 0B8h
.rng_no_xor:
    ld (game_rng),a
    and 07h
    ld b,a
    ld a,(game_shade_count)
    cp b
    jr c,GameRandomShade
    jr z,GameRandomShade
    ld a,b
    inc a
    ret

GameMoveCurrentLeft:
    ld a,(current_col)
    or a
    ret z
    dec a
    ld (current_col),a
    ret

GameMoveCurrentRight:
    ld a,(current_col)
    cp BOARD_COLS-1
    ret nc
    inc a
    ld (current_col),a
    ret

; Place the current tile at the bottom of its selected column.
; Carry set if the column cannot accept the tile. On success, spawn the next.
GameDropCurrent:
    ld a,(current_shade)
    ld b,a
    ld a,(current_col)
    call BoardPlaceTile
    ret c
    ld a,(game_shade_count)
    call GameSpawnCurrent
    or a
    ret

current_col:       db 1
current_shade:     db 1
game_rng:          db 0A5h
game_shade_count:  db 6
