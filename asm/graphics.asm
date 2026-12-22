; Native 16bpp RGB565 filled rectangle.
;
; Parameters are stored in the 24-bit project data slots below:
;   fr16_x, fr16_y = top-left pixel coordinate
;   fr16_w, fr16_h = rectangle width and height in pixels
;   fr16_color     = little-endian RGB565 color word
;
; The TI-84 Plus CE OS framebuffer is 320x240, 16bpp, at ti.vRam.
; This routine intentionally does not change LCD mode or clip coordinates.
; Caller must keep x/y/width/height inside the display bounds.
; Clobbers A, BC, DE, HL.

FillRect16:
    ld a,b
    or c
    ret z
    ld bc,(fr16_w)
    ld a,b
    or c
    ret z
    ld bc,(fr16_h)
    ld a,b
    or c
    ret z

    ; Start at vRam + (y * 640) + (x * 2).
    ld hl,ti.vRam
    ld bc,(fr16_y)
    ld de,640
.fr16_y_offset:
    ld a,b
    or c
    jr z,.fr16_x_offset
    add hl,de
    dec bc
    jr .fr16_y_offset

.fr16_x_offset:
    ld bc,(fr16_x)
    add bc,bc
    add hl,bc

.fr16_row:
    ld (fr16_rowptr),hl
    ld bc,(fr16_w)
    ld a,b
    or c
    jr z,.fr16_next_row
    ld a,(fr16_color)
    ld (fr16_low),a
    ld a,(fr16_color+1)
    ld (fr16_high),a
.fr16_pixel:
    ld a,(fr16_low)
    ld (hl),a
    inc hl
    ld a,(fr16_high)
    ld (hl),a
    inc hl
    dec bc
    ld a,b
    or c
    jr nz,.fr16_pixel

.fr16_next_row:
    ld bc,(fr16_h)
    dec bc
    ld (fr16_h),bc
    ld a,b
    or c
    ret z
    ld hl,(fr16_rowptr)
    ld de,640
    add hl,de
    jr .fr16_row

fr16_x:      dd 0
fr16_y:      dd 0
fr16_w:      dd 0
fr16_h:      dd 0
fr16_color:  dd 0
fr16_rowptr: dd 0
fr16_low:    db 0
fr16_high:   db 0
