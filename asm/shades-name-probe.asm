include 'include/ez80.inc'
include 'include/tiformat.inc'
include 'include/ti84pceg.inc'
format ti archived executable protected program 'SHADES'

shades_name_probe:
    call ti.ClrLCDFull
    call ti.HomeUp
    ld hl,shades_probe_message
    call ti.PutS
    ret

shades_probe_message: db "SHADES NAME OK",0
