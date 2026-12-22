; Native 8bpp rectangle primitive for the Shades port.
; Inputs:
;   A  = palette index
;   DE = x coordinate
;   L  = y coordinate
;   BC = width
;   H  = height
; Clipping is the caller's responsibility.
; Uses ti.vRam (320x240, 8bpp). Not re-entrant.

FillRect8:
    ld (fr8_color),a
    ld a,b
    or c
    ret z
    ld a,h
    or a
    ret z
    ld (fr8_x),de
    ld a,l
    ld (fr8_y),a
    ld a,h
    ld (fr8_h),a
    ld (fr8_w),bc

    ld a,160
    ld h,a
    ld a,(fr8_y)
    ld l,a
    mlt hl
    add hl,hl
    ld de,(fr8_x)
    add hl,de
    ld de,ti.vRam
    add hl,de

.fr8_row:
    ld a,(fr8_color)
    ld (hl),a
    ld bc,(fr8_w)
    dec bc
    jr z,.fr8_single
    push hl
    pop de
    inc de
    ldir
    inc hl
    jr .fr8_advance
.fr8_single:
    inc hl
.fr8_advance:
    ld de,320
    add hl,de
    ld de,(fr8_w)
    or a
    sbc hl,de
    ld a,(fr8_h)
    dec a
    ld (fr8_h),a
    jr nz,.fr8_row
    ret

fr8_color: db 0
fr8_x:     dw 0
fr8_y:     db 0
fr8_h:     db 0
fr8_w:     dw 0
