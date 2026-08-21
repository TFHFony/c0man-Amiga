; ============================================================
; C0MAN (Amiga) -- bootblock.asm
; Real non-DOS bootblock: reads the game payload from the disk
; (raw byte offset, no filesystem) into a fixed chip RAM address
; using the IORequest handed to us by the ROM boot-strap, then
; hands control to it.
;
; Must stay position-independent (see amiga-bootblock-facts memory) -
; only PC-relative code refs to labels inside this file, absolute refs
; only to fixed hardware addresses. Every lea/jmp/jsr to a genuine fixed
; address must use an explicit ".l" suffix (vasm otherwise silently
; encodes lea/jmp/jsr as PC-relative - verified gotcha).
; ============================================================

        include "equ.asm"

PAYLOAD_LOAD_ADDR EQU $8000
PAYLOAD_LEN       EQU $4000      ; grows as the real game is ported in
                                  ; (full main.asm is ~8KB; doubled for
                                  ; headroom rather than tuning this
                                  ; exactly every time something is added)

BootStart:
        dc.b    'DOS',0
        dc.l    0               ; checksum - patched by build.ps1
        dc.l    0               ; unused (RKM: 3rd header longword, free)

; Entry point is byte offset 12 (RKM). Called with:
;   a1 = open trackdisk.device IORequest (already primed CMD_READ from
;        loading this very bootblock - only length/data/offset need
;        changing for our own read)
;   a6 = ExecBase
BootEntry:
        move.l  #PAYLOAD_LEN,IO_LENGTH(a1)
        move.l  #PAYLOAD_LOAD_ADDR,IO_DATA(a1)
        move.l  #PAYLOAD_OFFSET,IO_OFFSET(a1)
        jsr     _LVODoIO(a6)
        tst.l   d0
        bne     Panic

        ; RKM contract: return D0=0 / A0=start address, then RTS. The
        ; ROM strap module frees the boot sector memory, closes the
        ; IORequest, then itself jumps to A0 - simpler and safer than
        ; taking over manually here.
        moveq   #0,d0
        lea     PAYLOAD_LOAD_ADDR.l,a0
        rts

Panic:
        move.w  #$F00,COLOR00          ; red = disk read failed
.hang:
        bra.s   .hang

        dcb.b   BOOTBLOCK_BYTES-(*-BootStart),0
