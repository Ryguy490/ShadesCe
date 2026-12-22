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
    add hl,bc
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

; Draw an unfilled rectangle using four one-pixel FillRect16 passes.
; Uses the same fr16_* parameter block. The original parameters are restored.
DrawRect16:
    ld bc,(fr16_w)
    ld a,b
    or c
    ret z
    ld bc,(fr16_h)
    ld a,b
    or c
    ret z

    ld hl,(fr16_x)
    ld (dr16_x),hl
    ld hl,(fr16_y)
    ld (dr16_y),hl
    ld hl,(fr16_w)
    ld (dr16_w),hl
    ld hl,(fr16_h)
    ld (dr16_h),hl

    ; Top edge.
    ld hl,1
    ld (fr16_h),hl
    call FillRect16

    ; Bottom edge.
    ld hl,(dr16_y)
    ld de,(dr16_h)
    add hl,de
    dec hl
    ld (fr16_y),hl
    ld hl,(dr16_h)
    ld (fr16_h),hl
    ld hl,1
    ld (fr16_h),hl
    call FillRect16

    ; Left edge.
    ld hl,(dr16_x)
    ld (fr16_x),hl
    ld hl,(dr16_y)
    ld (fr16_y),hl
    ld hl,1
    ld (fr16_w),hl
    ld hl,(dr16_h)
    ld (fr16_h),hl
    call FillRect16

    ; Right edge.
    ld hl,(dr16_x)
    ld de,(dr16_w)
    add hl,de
    dec hl
    ld (fr16_x),hl
    ld hl,1
    ld (fr16_w),hl
    ld hl,(dr16_h)
    ld (fr16_h),hl
    call FillRect16

    ; Restore caller's rectangle parameters.
    ld hl,(dr16_x)
    ld (fr16_x),hl
    ld hl,(dr16_y)
    ld (fr16_y),hl
    ld hl,(dr16_w)
    ld (fr16_w),hl
    ld hl,(dr16_h)
    ld (fr16_h),hl
    ret

; Horizontal and vertical line helpers share the rectangle parameter block.
; HLine16 uses fr16_x, fr16_y, fr16_w, fr16_color.
HLine16:
    ld hl,(fr16_h)
    ld (line16_saved),hl
    ld hl,1
    ld (fr16_h),hl
    call FillRect16
    ld hl,(line16_saved)
    ld (fr16_h),hl
    ret

; VLine16 uses fr16_x, fr16_y, fr16_h, fr16_color.
VLine16:
    ld hl,(fr16_w)
    ld (line16_saved),hl
    ld hl,1
    ld (fr16_w),hl
    call FillRect16
    ld hl,(line16_saved)
    ld (fr16_w),hl
    ret

dr16_x:       dd 0
dr16_y:       dd 0
dr16_w:       dd 0
dr16_h:       dd 0
line16_saved: dd 0
