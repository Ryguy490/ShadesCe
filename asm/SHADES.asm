include 'include/ez80.inc'
include 'include/tiformat.inc'
include 'include/ti84pceg.inc'
format ti executable 'SHADES'

; Shades CE standalone native port
; This first build validates the native executable format and OS handoff.
; CI uses the current fasmg-ez80 bootstrap, not the older bundled binary.
; The CI bootstrap creates its local bin/ output directory before self-building.
; Gameplay modules are being ported from the tokenized BASIC original.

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
    db "Standalone ASM port - build test",0
prompt:
    db "CLEAR exits. ENTER refreshes.",0
waiting:
    db "Native executable loaded.",0

include 'graphics.asm'
