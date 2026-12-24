; Playable first-pass SHADES CE prototype.
; Controls: LEFT/RIGHT move, 2ND hard-drops, MODE pauses,
; CLEAR exits. Board geometry and timing are provisional pending recovery
; of the original v1.3 screen constants.
;
; The board is four columns by sixteen stored rows. A falling tile descends
; toward the top of the selected stack; landing invokes the native merge and
; full-row-clear engine in game.asm.

TILE_X := 128
TILE_Y := 36
TILE_W := 14
TILE_H := 10
TILE_STEP_X := 16
TILE_STEP_Y := 12
GRAVITY_TICKS := 30

PrototypeStart:
    call BoardReset
    ld a,6
    call GameSpawnCurrent
    xor a
    ld (current_row),a
    ld a,0
    ld (prototype_paused),a
    ld (prototype_over),a
    ld (prototype_tick),a
    call PrototypeRender

PrototypeLoop:
    call ti.GetCSC
    or a
    jr z,.tick
    cp ti.skClear
    jp z,PrototypeExit
    cp ti.skMode
    jr nz,.not_mode
    ld a,(prototype_paused)
    xor 1
    ld (prototype_paused),a
    call PrototypeRender
    jr .tick
.not_mode:
    ld b,a
    ld a,(prototype_paused)
    or a
    jr nz,.tick
    ld a,b
    cp ti.skLeft
    jr nz,.not_left
    call GameMoveCurrentLeft
    call PrototypeRender
    jr .tick
.not_left:
    cp ti.skRight
    jr nz,.not_right
    call GameMoveCurrentRight
    call PrototypeRender
    jr .tick
.not_right:
    cp ti.sk2nd
    jr z,.hard_drop
    jr .not_drop
.hard_drop:
    ld a,(prototype_over)
    or a
    jr nz,.tick
    call PrototypeHardDrop
    call PrototypeRender
    jr .tick
.not_drop:

.tick:
    call ti.Delay10ms
    ld a,(prototype_over)
    or a
    jr nz,PrototypeLoop
    ld a,(prototype_paused)
    or a
    jr nz,PrototypeLoop
    ld a,(prototype_tick)
    inc a
    cp GRAVITY_TICKS
    jr c,.save_tick
    xor a
    ld (prototype_tick),a
    call PrototypeGravity
    call PrototypeRender
    jp PrototypeLoop
.save_tick:
    ld (prototype_tick),a
    jp PrototypeLoop

; Advance one screen row, or settle when the tile reaches the top of the stack.
PrototypeGravity:
    ld a,(current_col)
    ld hl,game_heights
    ld de,0
    ld e,a
    add hl,de
    ld a,(hl)
    cp BOARD_ROWS
    jr c,.column_has_room
    ld a,1
    ld (prototype_over),a
    ret
.column_has_room:
    ld b,a
    ld a,BOARD_ROWS-1
    sub b
    ld b,a                  ; B = landing screen row
    ld a,(current_row)
    cp b
    jr nc,.land
    inc a
    ld (current_row),a
    ret
.land:
    jp PrototypeLandCurrent

PrototypeHardDrop:
    ld a,(current_col)
    ld hl,game_heights
    ld de,0
    ld e,a
    add hl,de
    ld a,(hl)
    ld b,a
    ld a,BOARD_ROWS-1
    sub b
    ld (current_row),a
    jp PrototypeLandCurrent

PrototypeLandCurrent:
    ld a,(current_shade)
    ld b,a
    ld a,(current_col)
    call BoardPlaceTile
    jr nc,.placed
    ld a,1
    ld (prototype_over),a
    ret
.placed:
    ld a,(game_shade_count)
    call GameSpawnCurrent
    xor a
    ld (current_row),a
    ret

; Full redraw. Board data is stored bottom-up; screen rows are top-down.
PrototypeRender:
    call ti.ClrLCDFull
    call ti.HomeUp
    ld hl,prototype_title
    call ti.PutS
    call ti.NewLine
    ld hl,prototype_controls
    call ti.PutS
    call ti.NewLine
    ld hl,prototype_controls2
    call ti.PutS
    call ti.NewLine
    ld hl,prototype_controls3
    call ti.PutS

    ; Outer playfield border.
    ld hl,126
    ld (fr16_x),hl
    ld hl,34
    ld (fr16_y),hl
    ld hl,68
    ld (fr16_w),hl
    ld hl,196
    ld (fr16_h),hl
    ld hl,04208h
    ld (fr16_color),hl
    call DrawRect16

    xor a
    ld (render_col),a
.render_column:
    ld a,(render_col)
    call GameColumnBase
    ld (render_base),hl
    xor a
    ld (render_row),a
.render_cell:
    ld a,(render_row)
    ld e,a
    ld d,0
    ld hl,(render_base)
    add hl,de
    ld a,(hl)
    or a
    jr z,.next_cell
    ld (render_shade),a
    ; Board storage is bottom-up; invert its row for screen coordinates.
    ld a,BOARD_ROWS-1
    ld b,a
    ld a,(render_row)
    ld c,a
    ld a,b
    sub c
    ld (render_row),a
    call PrototypeCellPosition
    ld a,BOARD_ROWS-1
    ld b,a
    ld a,(render_row)
    ld c,a
    ld a,b
    sub c
    ld (render_row),a
    ld a,(render_shade)
    call PrototypeShadeColor
    ld (fr16_color),hl
    call PrototypeDrawTile
.next_cell:
    ld a,(render_row)
    inc a
    ld (render_row),a
    cp BOARD_ROWS
    jr c,.render_cell
    ld a,(render_col)
    inc a
    ld (render_col),a
    cp BOARD_COLS
    jr c,.render_column

    ; Current falling tile.
    ld a,(prototype_over)
    or a
    jr nz,.render_overlay
    ld a,(current_col)
    ld (render_col),a
    ld a,(current_row)
    ld (render_row),a
    call PrototypeCellPosition
    ld a,(current_shade)
    call PrototypeShadeColor
    ld (fr16_color),hl
    call PrototypeDrawTile

.render_overlay:
    ld a,(prototype_over)
    or a
    jr z,.paused_overlay
    call ti.NewLine
    ld hl,prototype_game_over
    call ti.PutS
    call ti.NewLine
    ld hl,prototype_clear_exit
    call ti.PutS
    ret
.paused_overlay:
    ld a,(prototype_paused)
    or a
    ret z
    call ti.NewLine
    ld hl,prototype_paused_text
    call ti.PutS
    call ti.NewLine
    ld hl,prototype_resume_text
    call ti.PutS
    ret

; Compute tile top-left from render_col and top-down render_row.
PrototypeCellPosition:
    ld a,(render_col)
    ld hl,0
    ld de,TILE_STEP_X
    ld b,a
    or a
    jr z,.x_ready
.x_loop:
    add hl,de
    djnz .x_loop
.x_ready:
    ld de,TILE_X
    add hl,de
    ld (fr16_x),hl

    ld a,(render_row)
    ld hl,0
    ld de,TILE_STEP_Y
    ld b,a
    or a
    jr z,.y_ready
.y_loop:
    add hl,de
    djnz .y_loop
.y_ready:
    ld de,TILE_Y
    add hl,de
    ld (fr16_y),hl
    ret

; A = shade 1..8, returns RGB565 color in HL.
PrototypeShadeColor:
    dec a
    add a,a
    ld e,a
    ld d,0
    ld hl,prototype_palette
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
    ret

PrototypeDrawTile:
    ; Preserve the shade fill color, then add a dark outline so light tiles
    ; remain visible against the white calculator background.
    ld hl,(fr16_color)
    ld (tile_color),hl
    ld hl,TILE_W
    ld (fr16_w),hl
    ld hl,TILE_H
    ld (fr16_h),hl
    call FillRect16
    ld hl,04208h
    ld (fr16_color),hl
    ld hl,TILE_W
    ld (fr16_w),hl
    ld hl,TILE_H
    ld (fr16_h),hl
    call DrawRect16
    ld hl,(tile_color)
    ld (fr16_color),hl
    ret

PrototypeExit:
    call ti.ClrLCDFull
    call ti.DrawStatusBar
    ei
    ret

prototype_title:        db "SHADES CE",0
prototype_controls:    db "L/R MOVE",0
prototype_controls2:   db "2ND DROP",0
prototype_controls3:   db "MODE PAUSE",0
prototype_game_over:   db "GAME OVER",0
prototype_clear_exit:  db "CLEAR EXIT",0
prototype_paused_text: db "PAUSED",0
prototype_resume_text: db "MODE RESUME",0
prototype_palette:    dw 0FFFFh,0FFE0h,007FFh,007E0h,0F81Fh,0F800h,0780Fh,04208h
current_row:          db 0
prototype_paused:     db 0
prototype_over:       db 0
prototype_tick:       db 0
render_col:           db 0
render_row:           db 0
render_shade:         db 0
render_base:          dd 0
tile_color:           dd 0
