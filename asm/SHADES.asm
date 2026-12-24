include 'include/ez80.inc'
include 'include/tiformat.inc'
include 'include/ti84pceg.inc'
format ti archived executable protected program 'SHADES'

; The prototype startup is the executable entrypoint. Keep it first in the
; image so the OS enters it directly without an intermediate absolute jump.
include 'prototype.asm'
include 'graphics.asm'
include 'game.asm'
