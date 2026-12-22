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

    ; Build four columns with distinct bottom/top shades and a shared middle shade 3.
    ; The shared shade-3 row clears; each matching bottom/top pair
    ; then falls together and merges into a darker shade.
    call BoardReset
    ld a,0
    ld b,1
    call BoardPlaceTile
    jp c,board_test_failed
    ld a,0
    ld b,3
    call BoardPlaceTile
    jp c,board_test_failed
    ld a,0
    ld b,1
    call BoardPlaceTile
    jp c,board_test_failed
    ld a,1
    ld b,2
    call BoardPlaceTile
    jp c,board_test_failed
    ld a,1
    ld b,3
    call BoardPlaceTile
    jp c,board_test_failed
    ld a,1
    ld b,2
    call BoardPlaceTile
    jp c,board_test_failed
    ld a,2
    ld b,4
    call BoardPlaceTile
    jp c,board_test_failed
    ld a,2
    ld b,3
    call BoardPlaceTile
    jp c,board_test_failed
    ld a,2
    ld b,4
    call BoardPlaceTile
    jp c,board_test_failed
    ld a,3
    ld b,5
    call BoardPlaceTile
    jp c,board_test_failed
    ld a,3
    ld b,3
    call BoardPlaceTile
    jp c,board_test_failed
    ld a,3
    ld b,5
    call BoardPlaceTile
    jp c,board_test_failed
    ld a,(game_heights)
    cp 1
    jp nz,board_test_failed
    ld a,(game_heights+1)
    cp 1
    jp nz,board_test_failed
    ld a,(game_heights+2)
    cp 1
    jp nz,board_test_failed
    ld a,(game_heights+3)
    cp 1
    jp nz,board_test_failed
    ld a,(game_rows_cleared)
    cp 1
    jp nz,board_test_failed
    ld a,(game_board)
    cp 2
    jp nz,board_test_failed
    ld a,(game_board+16)
    cp 3
    jp nz,board_test_failed
    ld a,(game_board+32)
    cp 5
    jp nz,board_test_failed
    ld a,(game_board+48)
    cp 6
    jp nz,board_test_failed
    ld a,2
    ld (game_over_limit),a
    call GameCheckOver
    jp c,board_test_failed
    ld a,1
    ld (game_over_limit),a
    call GameCheckOver
    jp nc,board_test_failed

    ; Check current-tile movement limits and random shade range.
    ld a,0
    ld (current_col),a
    call GameMoveCurrentLeft
    ld a,(current_col)
    cp 0
    jp nz,board_test_failed
    ld a,3
    ld (current_col),a
    call GameMoveCurrentRight
    ld a,(current_col)
    cp 3
    jp nz,board_test_failed
    ld a,2
    ld (current_col),a
    call GameMoveCurrentLeft
    ld a,(current_col)
    cp 1
    jp nz,board_test_failed
    call GameMoveCurrentRight
    ld a,(current_col)
    cp 2
    jp nz,board_test_failed
    ld a,6
    call GameSpawnCurrent
    ld a,(current_shade)
    cp 1
    jp c,board_test_failed
    cp 7
    jp nc,board_test_failed

    ; Hard-drop a known tile and confirm the next tile is spawned.
    call BoardReset
    ld a,2
    ld (current_col),a
    ld a,4
    ld (current_shade),a
    call GameDropCurrent
    jp c,board_test_failed
    ld a,(game_heights+2)
    cp 1
    jp nz,board_test_failed
    ld a,(game_board+32)
    cp 4
    jp nz,board_test_failed
    ld a,(current_col)
    cp 1
    jp nz,board_test_failed
    ld a,(current_shade)
    cp 1
    jp c,board_test_failed
    cp 7
    jp nc,board_test_failed

    ld hl,board_ok
    jp board_test_message
board_test_failed:
    ld hl,board_failed
board_test_message:
    call ti.NewLine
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
    db "Standalone ASM - native 16bpp test",0
prompt:
    db "CLEAR exits. ENTER refreshes.",0
waiting:
    db "Native executable loaded.",0
board_ok:
    db "Board merge self-test: PASS",0
board_failed:
    db "Board merge self-test: FAIL",0

include 'graphics.asm'
include 'game.asm'
