include 'include/ez80.inc'
include 'include/tiformat.inc'
include 'include/ti84pceg.inc'
format ti archived executable protected program 'HELLO'

hello_start:
    call ti.ClrLCDFull
    call ti.HomeUp
    ld hl,hello_message
    call ti.PutS
    ret

hello_message: db "HELLO WORKS",0
