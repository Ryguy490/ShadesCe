include 'include/ez80.inc'
include 'include/tiformat.inc'
include 'include/ti84pceg.inc'
format ti executable 'SHADES'

; Standalone native eZ80 SHADES CE prototype. No CelticCE runtime required.

start:
    jp PrototypeStart

include 'graphics.asm'
include 'game.asm'
include 'prototype.asm'
