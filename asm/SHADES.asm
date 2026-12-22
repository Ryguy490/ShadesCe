include 'include/ez80.inc'
include 'include/tiformat.inc'
include 'include/ti84pceg.inc'
format ti executable 'SHADES'

; Standalone SHADES CE native eZ80 port.
; This smoke test uses the OS's normal 16bpp RGB565 framebuffer.
; Gameplay modules will replace the temporary text screen as the port grows.

start:
    call ti.RunIndicOff
    call ti.ClrScrn
    call ti.HomeUp
    ld hl, banner
    call ti.PutS
    call ti.NewLine
    ld hl, status
    call ti.PutS
    call ti.NewLine
    ld hl, prompt
    call ti.PutS

    ; Draw a small RGB565 test tile using the native framebuffer routine.
    ld hl, 12
    ld (fr16_x),hl
    ld hl, 92
    ld (fr16_y),hl
    ld hl, 96
    ld (fr16_w),hl
    ld hl, 36
    ld (fr16_h),hl
    ld hl, 0F800h
    ld (fr16_color),hl
    call FillRect16

key_loop:
    call ti.GetCSC
    or a
    jr z, key_loop
    cp a, ti.skClear
    jr z, exit_program
    cp a, ti.skEnter
    jr nz, key_loop
    call ti.ClrScrn
    ld hl, waiting
    call ti.PutS
    call ti.NewLine
    ld hl, prompt
    call ti.PutS
    jr key_loop

exit_program:
    call ti.ClrScrn
    ei
    ret

banner:
    db "SHADES CE",0
status:
    db "Standalone ASM - native 16bpp test",0
prompt:
    db "CLEAR exits. ENTER refreshes.",0
waiting:
    db "Native executable loaded.",0

include 'graphics.asm'
include 'game.asm'
