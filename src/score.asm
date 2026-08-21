; ============================================================
; C0MAN (Amiga) -- score.asm
; Score/lives/level state and HUD rendering. Mechanical port of the
; MSX version - SCORE_BCD is still 3 bytes packed BCD (6 digits);
; the Z80's per-byte ADD+DAA chain becomes 68k's ABCD (packed-BCD
; add with extend, decimal-adjusts internally) chained the same way.
; ============================================================

HUD_LABEL_SCORE: dc.b "SCORE",0
HUD_LABEL_HIGH:  dc.b "HIGH",0
HUD_LABEL_LV:    dc.b "LV",0
                 even

; ---- HUD_INIT: draw the static HUD labels (call once at boot) -------
HUD_INIT:
        movem.l d0-d1/a0,-(sp)
        moveq   #HUD_ROW,d0
        moveq   #0,d1
        lea     HUD_LABEL_SCORE.l,a0
        bsr     PRINT_AT
        moveq   #HUD_ROW,d0
        moveq   #14,d1
        lea     HUD_LABEL_HIGH.l,a0
        bsr     PRINT_AT
        moveq   #HUD_ROW,d0
        moveq   #28,d1
        lea     HUD_LABEL_LV.l,a0
        bsr     PRINT_AT
        movem.l (sp)+,d0-d1/a0
        rts

; ---- RESET_GAME_STATS: score=0, 3 lives, level 1, base speeds -------
RESET_GAME_STATS:
        clr.b   SCORE_BCD
        clr.b   SCORE_BCD+1
        clr.b   SCORE_BCD+2
        move.b  #3,LIVES
        move.b  #1,LEVEL
        move.b  #10,PAC_MOVESPD         ; frames/cell-step - higher is
        move.b  #12,GHOST_SPEED         ; slower (was 8/10; user found
                                          ; level 1 too fast)
        rts

; ---- NEXT_LEVEL: level+1, speeds up every level, forever - no cap.
; Down to the old floor (PAC_MOVESPD 4/GHOST_SPEED 5) it steps by 1
; every level same as before; below that it steps by 1 every OTHER
; level instead, down to an absolute minimum of 1 frame/cell-step. ----
NEXT_LEVEL:
        move.b  LEVEL,d2
        addq.b  #1,d2
        move.b  d2,LEVEL
        bsr     DRAW_LEVEL

        move.b  PAC_MOVESPD,d2
        cmp.b   #1,d2
        beq     .pacdone                 ; already at the hard floor
        cmp.b   #4,d2
        bge     .pacdec                  ; still >=4 - step every level
        move.b  LEVEL,d2
        and.b   #1,d2
        beq     .pacdone                 ; below 4 - only odd levels step
.pacdec:
        move.b  PAC_MOVESPD,d2
        subq.b  #1,d2
        move.b  d2,PAC_MOVESPD
.pacdone:

        move.b  GHOST_SPEED,d2
        cmp.b   #1,d2
        beq     .ghdone
        cmp.b   #5,d2
        bge     .ghdec
        move.b  LEVEL,d2
        and.b   #1,d2
        beq     .ghdone
.ghdec:
        move.b  GHOST_SPEED,d2
        subq.b  #1,d2
        move.b  d2,GHOST_SPEED
.ghdone:
        rts

; ---- LOSE_LIFE: -1 life, plays the life-lost/game-over bleep. Full
; GS_DYING/GS_GAMEOVER game-state transitions are wired up in Phase 8's
; main.asm - this already tracks lives/HUD/sound correctly on its own.
;
; GHOST_UPDATE_ALL runs all 4 ghosts every GS_PLAYING frame with no
; re-check in between, so if two ghosts land on the player's cell in
; the same frame this gets called twice before GAME_STATE's first
; change is seen by anything else. Without this guard, the second call
; DEC's an already-zero LIVES past 0 (byte underflow to 255) and its
; GS_DYING write clobbers the GS_GAMEOVER the first call just set -
; the game silently un-ends and "255 lives" reads as infinite. Bailing
; out here whenever we're not still GS_PLAYING makes only the first
; hit per life-cycle count. ------------------------------------------
LOSE_LIFE:
        cmp.b   #GS_PLAYING,GAME_STATE
        bne     .already
        move.b  LIVES,d2
        subq.b  #1,d2
        move.b  d2,LIVES
        movem.l d2,-(sp)                 ; DRAW_LIVES clobbers d2 - keep
        bsr     DRAW_LIVES               ; the decremented value safe
        movem.l (sp)+,d2
        tst.b   d2
        bne     .continue
        move.b  #SND_GAMEOVER,d2
        bsr     SOUND_PLAY
        move.b  #GS_GAMEOVER,GAME_STATE
        rts
.continue:
        move.b  #SND_LIFE,d2
        bsr     SOUND_PLAY
        move.b  #GS_DYING,GAME_STATE
        rts
.already:
        rts

; ---- ADD_SCORE_BCD: d0.w = packed BCD value to add (low byte = low
; digit pair, high byte = high digit pair - same layout as the MSX
; version's D:E) -> adds to SCORE_BCD and refreshes the SCORE/HIGH
; HUD fields. ------------------------------------------------------
ADD_SCORE_BCD:
        movem.l d1-d2,-(sp)
        andi    #0,ccr                   ; clear X so the first ABCD below
                                          ; adds with no incoming carry
        move.b  SCORE_BCD,d1
        move.b  d0,d2
        abcd    d2,d1
        move.b  d1,SCORE_BCD

        move.b  SCORE_BCD+1,d1
        move.b  d0,d2
        lsr.w   #8,d2
        abcd    d2,d1
        move.b  d1,SCORE_BCD+1

        move.b  SCORE_BCD+2,d1
        moveq   #0,d2
        abcd    d2,d1
        move.b  d1,SCORE_BCD+2

        movem.l (sp)+,d1-d2
        bsr     DRAW_SCORE
        bra     DRAW_HIGHSCORE

; ---- BCD_BYTE_TO_ASCII2: d2=BCD byte -> writes 2 ASCII digits to
; (a0),(a0+1) and advances a0 by 2 --------------------------------------
BCD_BYTE_TO_ASCII2:
        movem.l d2-d3,-(sp)
        move.b  d2,d3
        lsr.b   #4,d3
        add.b   #'0',d3
        move.b  d3,(a0)+
        and.b   #$0F,d2
        add.b   #'0',d2
        move.b  d2,(a0)+
        movem.l (sp)+,d2-d3
        rts

; ---- BCD3_TO_ASCII: a1=ptr to 3-byte BCD (little-endian pairs),
; a0=dest 6-byte ASCII buffer (most-significant digits first) ---------
BCD3_TO_ASCII:
        move.b  2(a1),d2                 ; highest pair
        bsr     BCD_BYTE_TO_ASCII2
        move.b  1(a1),d2
        bsr     BCD_BYTE_TO_ASCII2
        move.b  0(a1),d2
        bsr     BCD_BYTE_TO_ASCII2
        rts

; ---- DRAW_SCORE ------------------------------------------------------
DRAW_SCORE:
        movem.l d0-d2/a0-a1,-(sp)
        lea     SCORE_BCD.l,a1
        lea     TXT_BUF.l,a0
        bsr     BCD3_TO_ASCII
        clr.b   TXT_BUF+6
        moveq   #HUD_ROW,d0
        moveq   #6,d1
        lea     TXT_BUF.l,a0
        bsr     PRINT_AT
        movem.l (sp)+,d0-d2/a0-a1
        rts

; ---- IS_NEW_HIGH: -> d2=1 if SCORE_BCD > HISCORE_TBL[0].score --------
; (CMP3_GT lives in highscore.asm)
IS_NEW_HIGH:
        movem.l a0-a1,-(sp)
        lea     SCORE_BCD.l,a0
        lea     (HISCORE_TBL+3).l,a1
        bsr     CMP3_GT
        movem.l (sp)+,a0-a1
        rts

; ---- DRAW_HIGHSCORE: shows the higher of live score vs the high-score
; table's best entry. -------------------------------------------------
DRAW_HIGHSCORE:
        movem.l d0-d2/a0-a1,-(sp)
        bsr     IS_NEW_HIGH              ; -> d2
        lea     (HISCORE_TBL+3).l,a1
        tst.b   d2
        beq     .go
        lea     SCORE_BCD.l,a1
.go:
        lea     TXT_BUF.l,a0
        bsr     BCD3_TO_ASCII
        clr.b   TXT_BUF+6
        moveq   #HUD_ROW,d0
        moveq   #19,d1
        lea     TXT_BUF.l,a0
        bsr     PRINT_AT
        movem.l (sp)+,d0-d2/a0-a1
        rts

; ---- DRAW_LEVEL (LEVEL is a plain binary byte, 1..99) ----------------
DRAW_LEVEL:
        movem.l d0-d3/a0,-(sp)
        move.b  LEVEL,d2
        moveq   #0,d3
.tens:
        cmp.b   #10,d2
        blt     .done
        sub.b   #10,d2
        addq.b  #1,d3
        bra     .tens
.done:
        add.b   #'0',d3
        move.b  d3,TXT_BUF
        add.b   #'0',d2
        move.b  d2,TXT_BUF+1
        clr.b   TXT_BUF+2
        moveq   #HUD_ROW,d0
        moveq   #31,d1
        lea     TXT_BUF.l,a0
        bsr     PRINT_AT
        movem.l (sp)+,d0-d3/a0
        rts

; ---- DRAW_LIVES: up to 3 small pac-man icons at cols 35-37 -----------
DRAW_LIVES:
        movem.l d0-d3,-(sp)
        moveq   #0,d3                    ; index 0..2
.loop:
        cmp.b   #3,d3
        beq     .done
        moveq   #HUD_ROW,d0
        move.b  d3,d1
        add.b   #35,d1
        move.b  LIVES,d2
        cmp.b   d2,d3
        bge     .blank
        move.b  #T_PAC_CLOSED,d2
        bra     .put
.blank:
        move.b  #T_SPACE,d2
.put:
        bsr     PUT_TILE
        addq.b  #1,d3
        bra     .loop
.done:
        movem.l (sp)+,d0-d3
        rts
