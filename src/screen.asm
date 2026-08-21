; ============================================================
; C0MAN (Amiga) -- screen.asm
; Bitplane display takeover, VBlank sync, and the tile blit
; primitives (vdp.asm equivalent). Every tile cell is exactly one
; byte at each of its 8 scanlines in a 320x256 1-bitplane low-res
; screen (320/8 = 40 bytes/row = SCR_COLS) - no bit-shifting needed,
; see the plan's "why the port is tractable" note.
; ============================================================

; ---- COPPERLIST: the only job of this tiny copper program is to
; reload BPL1PT every single vertical blank. Unlike the MSX VDP,
; Agnus does NOT automatically reset the bitplane fetch pointer to
; our screen buffer at the start of each frame - it's just an
; incrementing fetch pointer, and without something rewriting it
; every frame it keeps advancing and "scans" through unrelated chip
; RAM frame after frame (empirically confirmed: that's exactly what
; a static display without this copper list looked like). This is
; the standard, hardware-guaranteed way every real Amiga game does
; it - far more robust than trying to reload it from CPU code once
; per frame, since the copper fires at the exact right time every
; frame regardless of what the CPU is doing. ---------------------------
COPPERLIST:
        dc.w    BPL1PTH-CUSTOM,(SCREEN_BUF>>16)&$FFFF
        dc.w    BPL1PTL-CUSTOM,SCREEN_BUF&$FFFF
        dc.w    $FFFF,$FFFE             ; COP_END - wait forever (until
                                         ; the automatic frame restart)

; ---- TAKE_OVER_DISPLAY: call once at boot. Disables the OS's own
; DMA/interrupts (matches how commercial Amiga floppy games take
; full ownership of the hardware instead of coexisting with Exec's
; own copper list) and sets up our static 320x256 1-bitplane screen.
; Register values are the standard textbook lores-320x256-PAL set. ---
TAKE_OVER_DISPLAY:
        move.w  #$7FFF,DMACON           ; all DMA channels off
        move.w  #$7FFF,INTENA           ; all interrupts off (we poll
                                         ; VHPOSR for vblank ourselves,
                                         ; mirroring the MSX JIFFY-poll)

        move.w  #$1200,BPLCON0          ; 1 bitplane, lores, color on
        move.w  #$0000,BPLCON1
        move.w  #$0000,BPL1MOD
        move.w  #$0000,BPL2MOD
        move.w  #$0038,DDFSTRT
        move.w  #$00D0,DDFSTOP
        move.w  #$2C81,DIWSTRT           ; V start line 44
        move.w  #$ECC1,DIWSTOP           ; V stop line 44+192=236 ($EC) -
                                          ; exactly SCR_ROWS*CELL_H lines,
                                          ; matches SCREEN_BUF's real size
                                          ; (no BPL1MOD padding needed)

        lea     COPPERLIST.l,a0
        move.l  a0,COP1LCH
        move.w  #0,COPJMP1              ; force the copper to (re)start
                                         ; from COP1LC right now

        move.w  #$0000,COLOR00          ; background = black
        move.w  #$00F0,COLOR01          ; foreground = green (matches
                                         ; the MSX COLOR 2,1,1 look)

        move.w  #$8380,DMACON           ; DMAEN + COPEN + BPLEN
        rts

; ---- WAIT_VBLANK: busy-poll VHPOSR for a fresh line-0 edge (leave
; whatever vblank we might already be in, then wait for the next one
; to start) - same "poll until it changes" idea as the MSX
; WAIT_VBLANK/JIFFY routine, just watching real hardware position
; instead of a BIOS RAM counter. BPL1PT reload happens via
; COPPERLIST, not here - see its comment. ------------------------------
WAIT_VBLANK:
        movem.l d0,-(sp)
.leave0:
        move.w  VHPOSR,d0
        lsr.w   #8,d0                   ; d0 = current line (0-255ish)
        beq.s   .leave0                 ; loop WHILE at line 0
.reach0:
        move.w  VHPOSR,d0
        lsr.w   #8,d0
        bne.s   .reach0                 ; loop WHILE not at line 0

        movem.l (sp)+,d0
        rts

; ---- CLEAR_SCREEN: fill the whole bitplane with T_SPACE (blank) ----
CLEAR_SCREEN:
        movem.l d0-d1/a0,-(sp)
        lea     SCREEN_BUF.l,a0
        moveq   #0,d0
        move.w  #(BPL_BYTES_PER_ROW*SCR_ROWS*CELL_H/4)-1,d1
.loop:
        move.l  d0,(a0)+
        dbra    d1,.loop
        movem.l (sp)+,d0-d1/a0
        rts

; ---- PUT_TILE: d0.b=row(0-23), d1.b=col(0-39), d2.b=tile code ->
; blits the 8x8 glyph into the bitplane at that cell. -----------------
PUT_TILE:
        movem.l d3-d4/a0-a1,-(sp)

        lea     CHARSET_DATA.l,a0
        moveq   #0,d3
        move.b  d2,d3
        lsl.w   #3,d3                   ; tile*8
        adda.w  d3,a0

        lea     SCREEN_BUF.l,a1
        moveq   #0,d3
        move.b  d0,d3
        mulu.w  #(BPL_BYTES_PER_ROW*CELL_H),d3   ; row*8*40
        adda.w  d3,a1
        moveq   #0,d3
        move.b  d1,d3
        adda.w  d3,a1                   ; + col

        moveq   #7,d4
.loop:
        move.b  (a0)+,(a1)
        adda.w  #BPL_BYTES_PER_ROW,a1
        dbra    d4,.loop

        movem.l (sp)+,d3-d4/a0-a1
        rts

; ---- RANDOM: 8-bit Galois LFSR, returns pseudo-random byte in d2 -----
; taps = $B8 (maximal length, period 255); the all-zero state is a
; lock so it's kicked back to 1 if ever reached. Mechanical port of
; the MSX version's algorithm (same taps, same lock recovery).
RANDOM:
        move.b  RNG_SEED,d2
        tst.b   d2
        bne     .nz
        moveq   #1,d2
.nz:
        lsr.b   #1,d2
        bcc     .noxor
        eor.b   #$B8,d2
.noxor:
        move.b  d2,RNG_SEED
        rts

; ---- PRINT_AT: d0.b=row, d1.b=col, a0=ptr to 0-terminated ASCII
; string -> translates each byte (space/digit/uppercase - see
; FONT_DIGIT_BASE/FONT_UPPER_BASE in equ.asm) to our tile codes and
; PUT_TILEs it, advancing the column. Unsupported bytes (lowercase/
; punctuation not yet added - Phase 8) render as blank rather than
; garbage. Does not wrap at the end of a row, matching the MSX version.
PRINT_AT:
        movem.l d0-d2/a0,-(sp)
.loop:
        move.b  (a0)+,d2
        beq     .done
        cmp.b   #' ',d2
        beq     .isspace
        cmp.b   #'0',d2
        blt     .notdigit
        cmp.b   #'9',d2
        bgt     .notdigit
        sub.b   #'0',d2
        add.b   #FONT_DIGIT_BASE,d2
        bra     .put
.notdigit:
        cmp.b   #'A',d2
        blt     .notupper
        cmp.b   #'Z',d2
        bgt     .notupper
        sub.b   #'A',d2
        add.b   #FONT_UPPER_BASE,d2
        bra     .put
.notupper:
        cmp.b   #'-',d2
        bne     .notdash
        move.b  #T_PUNCT_DASH,d2
        bra     .put
.notdash:
        cmp.b   #'&',d2
        bne     .notamp
        move.b  #T_PUNCT_AMP,d2
        bra     .put
.notamp:
        cmp.b   #':',d2
        bne     .unknown
        move.b  #T_PUNCT_COLON,d2
        bra     .put
.isspace:
        move.b  #T_SPACE,d2
        bra     .put
.unknown:
        move.b  #T_SPACE,d2
.put:
        bsr     PUT_TILE
        addq.b  #1,d1
        bra     .loop
.done:
        movem.l (sp)+,d0-d2/a0
        rts
