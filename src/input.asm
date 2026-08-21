; ============================================================
; C0MAN (Amiga) -- input.asm
; Real Amiga keyboard input (cursor keys + space) - replaces the
; original joystick-only design. Switched after joystick input turned
; out to be impossible to get a reliable test signal on (even the
; user directly at a real keyboard/joystick saw no response - not an
; automation artifact), so the extra complexity of proper keyboard
; reading is worth it here.
;
; Protocol verified against the Amiga Hardware Reference Manual's
; Keyboard Interface appendix AND a real working example (github
; Sakura-IT/Amiga-programming-examples) - cross-checked, not guessed,
; by hand-tracing the RKM's own "'B' key pressed" worked example
; ($35 -> transmitted as 01101010 -> SDR -> NOT.B -> LSR.B #1 -> $35
; again, Carry=0) byte-for-byte before trusting it. See equ.asm's
; CIAASDR/CIAAICR/CIAACRA block for the register addresses/bits.
; ============================================================

; ---- INIT_KEYBOARD: call once at boot -------------------------------
INIT_KEYBOARD:
        move.b  #(1<<CIA_ICR_SETCLR)|(1<<CIA_ICR_SP),CIAAICR
        clr.b   KEY_UP_HELD
        clr.b   KEY_DOWN_HELD
        clr.b   KEY_LEFT_HELD
        clr.b   KEY_RIGHT_HELD
        clr.b   KEY_SPACE_HELD
        rts

; ---- POLL_KEYBOARD: call once per frame. Drains EVERY pending byte
; this frame (up to a safety cap), not just one - a held key can
; auto-repeat faster than our frame rate, and if we only ever consumed
; one byte/frame, a burst of repeats would queue up and "leak" out
; across several *later* frames, potentially still draining after the
; game has already moved to a different screen (confirmed live: a
; single space press was still being seen as fresh input immediately
; after the high-score screen handed off to the title screen). Updates
; the KEY_*_HELD flags. -------------------------------------------------
POLL_KEYBOARD:
        movem.l d2-d5,-(sp)
        clr.b   NEW_KEY_DOWN_CODE     ; "no fresh key-down yet this
                                       ; frame" - READ_TYPED_LETTER
        moveq   #8,d5                ; safety cap per frame - real
                                      ; bursts are nowhere near this,
                                      ; just guards against a stuck/
                                      ; runaway ICR flag
.next:
        move.b  CIAAICR,d3
        btst    #CIA_ICR_SP,d3
        beq     .done                ; no more pending bytes this frame

        move.b  CIAASDR,d2
        not.b   d2
        lsr.b   #1,d2                ; d2 = 7-bit keycode (0-127);
                                      ; Carry = 0 if key DOWN, 1 if UP
        bcc     .isdown
        moveq   #0,d4                ; released
        bra     .dispatch
.isdown:
        moveq   #1,d4                ; pressed
        move.b  d2,NEW_KEY_DOWN_CODE  ; record for READ_TYPED_LETTER,
                                       ; regardless of which key this is
.dispatch:
        cmp.b   #KEY_UP,d2
        bne     .tryd
        move.b  d4,KEY_UP_HELD
        bra     .handshake
.tryd:
        cmp.b   #KEY_DOWN,d2
        bne     .tryl
        move.b  d4,KEY_DOWN_HELD
        bra     .handshake
.tryl:
        cmp.b   #KEY_LEFT,d2
        bne     .tryr
        move.b  d4,KEY_LEFT_HELD
        bra     .handshake
.tryr:
        cmp.b   #KEY_RIGHT,d2
        bne     .trysp
        move.b  d4,KEY_RIGHT_HELD
        bra     .handshake
.trysp:
        cmp.b   #KEY_SPACE,d2
        bne     .handshake
        move.b  d4,KEY_SPACE_HELD

.handshake:
        ; the keyboard won't send another byte until we pulse SP
        ; (KDAT) low for >=85us - done by switching CIAA's serial port
        ; to output mode (drives the line low with nothing loaded),
        ; waiting a few scanlines, then back to input mode.
        or.b    #(1<<CIA_SPMODE),CIAACRA
        moveq   #2,d3                 ; ~3 scanline transitions is
.wline:                                ; safely over 85us (>=1 line
        move.b  VHPOSR,d4              ; at PAL's ~64us/line)
.wline2:
        cmp.b   VHPOSR,d4
        beq     .wline2
        dbra    d3,.wline
        and.b   #~(1<<CIA_SPMODE),CIAACRA

        subq.w  #1,d5
        bne     .next
.done:
        movem.l (sp)+,d2-d5
        rts

; ---- FLUSH_KEYBOARD: discards keyboard activity for a short window,
; then clears all held-key flags. Call at screen transitions where
; stale input must not leak into the new screen (e.g. into/out of the
; high-score name entry, which repurposes cursor keys and space for a
; completely different meaning than gameplay).
;
; Draining every CIA-pending byte once per frame (POLL_KEYBOARD) isn't
; enough by itself: the keyboard's own controller holds up to 10
; buffered keycodes (RKM) and only ever has ONE byte in flight at a
; time - it won't send the next buffered one until we've handshaken
; the previous one, so a backlog drains at one byte per handshake
; round-trip, spread across many frames, regardless of how eagerly we
; poll within any single frame. Confirmed live: a space press used to
; confirm a high-score name was still being read as a fresh press
; several frames later on the *next* screen. Blocking for a handful of
; frames while continuously discarding is simple and reliable, and
; the screens this is called from already pause for much longer than
; that anyway (DYING_TIMER/GAMEOVER's 60-90 frame pauses). -----------
FLUSH_KEYBOARD:
        movem.l d0,-(sp)
        moveq   #20,d0                  ; ~400ms @ 50Hz - generous
                                          ; headroom over a 10-key
                                          ; buffer's worst-case drain time
.loop:
        bsr     WAIT_VBLANK
        bsr     POLL_KEYBOARD
        subq.b  #1,d0
        bne     .loop
        clr.b   KEY_UP_HELD
        clr.b   KEY_DOWN_HELD
        clr.b   KEY_LEFT_HELD
        clr.b   KEY_RIGHT_HELD
        clr.b   KEY_SPACE_HELD
        clr.b   NEW_KEY_DOWN_CODE
        movem.l (sp)+,d0
        rts

; ---- READ_DIRECTION: -> d2 = DIR_xxx for the currently held cursor
; key (priority order R,L,U,D, matching the MSX version), or DIR_NONE
; if none held. Reads the flags POLL_KEYBOARD already updated this
; frame - does not touch hardware directly. ----------------------------
READ_DIRECTION:
        tst.b   KEY_RIGHT_HELD
        beq     .noright
        move.b  #DIR_RIGHT,d2
        rts
.noright:
        tst.b   KEY_LEFT_HELD
        beq     .noleft
        move.b  #DIR_LEFT,d2
        rts
.noleft:
        tst.b   KEY_UP_HELD
        beq     .noup
        move.b  #DIR_UP,d2
        rts
.noup:
        tst.b   KEY_DOWN_HELD
        beq     .none
        move.b  #DIR_DOWN,d2
        rts
.none:
        move.b  #DIR_NONE,d2
        rts

; ---- IS_FIRE_DOWN: d2=1/0 if space is currently held ------------------
IS_FIRE_DOWN:
        moveq   #0,d2
        move.b  KEY_SPACE_HELD,d2
        rts

; ---- RAWKEY_LETTER_TBL: raw keycode ($00-$3F) -> ASCII 'A'-'Z', or 0
; if that position isn't a letter. Amiga raw keycodes are assigned by
; physical QWERTY position, not alphabetical order, so this can't be
; computed with simple arithmetic like the digit/direction keys - it's
; a genuine lookup table. Cross-checked against two independent
; sources (the RKM's own worked "'B' key = $35" example, and
; libretro-uae's amiga_rawkeys.c keymap) before trusting it. ----------
RAWKEY_LETTER_TBL:
        dc.b    0,0,0,0,0,0,0,0         ; $00-$07
        dc.b    0,0,0,0,0,0,0,0         ; $08-$0F
        dc.b    'Q','W','E','R','T','Y','U','I'   ; $10-$17
        dc.b    'O','P',0,0,0,0,0,0     ; $18-$1F
        dc.b    'A','S','D','F','G','H','J','K'   ; $20-$27
        dc.b    'L',0,0,0,0,0,0,0       ; $28-$2F
        dc.b    0,'Z','X','C','V','B','N','M'     ; $30-$37
        dc.b    0,0,0,0,0,0,0,0         ; $38-$3F
        even

; ---- READ_TYPED_LETTER: -> d2 = 'A'-'Z' if a letter key was freshly
; pressed this frame, 8 if backspace, 13 if enter, 0 if nothing new.
; Reads NEW_KEY_DOWN_CODE (set by POLL_KEYBOARD, already inherently
; edge-triggered - it's only non-zero on the exact frame a key went
; down) rather than touching hardware directly. -----------------------
READ_TYPED_LETTER:
        movem.l a0,-(sp)
        moveq   #0,d2
        move.b  NEW_KEY_DOWN_CODE,d2
        beq     .none

        cmp.b   #KEY_BACKSPACE,d2
        bne     .tryenter
        moveq   #8,d2
        bra     .done
.tryenter:
        cmp.b   #KEY_ENTER,d2
        bne     .tryspace
        moveq   #13,d2
        bra     .done
.tryspace:
        cmp.b   #KEY_SPACE,d2           ; space also confirms, matching
        bne     .tryletter               ; the rest of the game's use
        moveq   #13,d2                   ; of space as "confirm"
        bra     .done
.tryletter:
        cmp.b   #$40,d2
        bge     .none                    ; out of the letter table's range
        lea     RAWKEY_LETTER_TBL.l,a0
        move.b  0(a0,d2.w),d2
        bra     .done
.none:
        moveq   #0,d2
.done:
        movem.l (sp)+,a0
        rts
