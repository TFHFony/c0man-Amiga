; ============================================================
; C0MAN (Amiga) -- intro.asm
; Boot animation (F O N Y scrolls up from the bottom to the middle
; of the screen) and the title/welcome screen. Mechanical port of
; the MSX version, except credits are rendered in uppercase only
; (no lowercase font authored - see highscore.asm's header note on
; scope; lowercase adds real effort with no gameplay value).
; ============================================================

INTRO_TARGET_ROW EQU 11

PRESS_SPACE_TEXT: dc.b "PRESS SPACE TO START",0
HISCORE_HDR_TEXT: dc.b "HIGH SCORES",0

CREDIT_LINE1: dc.b "THE FILE-HUNTER",0
CREDIT_LINE2: dc.b "&",0
CREDIT_LINE3: dc.b "CLAUDE",0
CREDIT_LINE4: dc.b "PRESENT:",0
                even

; ---- INTRO_INIT: call once when entering GS_INTRO --------------------
INTRO_INIT:
        bsr     CLEAR_SCREEN
        move.b  #23,INTRO_ROW
        clr.b   INTRO_TIMER
        clr.b   INTRO_PHASE
        rts

; ---- INTRO_UPDATE: call once per frame during GS_INTRO ----------------
; Phases: 0=FONY scrolling up, 1=FONY held on screen (2s), 2=credits
; screen held (2s), then on to GS_TITLE.
INTRO_UPDATE:
        move.b  INTRO_PHASE,d2
        cmp.b   #1,d2
        beq     .holdfony
        cmp.b   #2,d2
        beq     .holdcredits

        move.b  INTRO_TIMER,d2
        addq.b  #1,d2
        move.b  d2,INTRO_TIMER
        cmp.b   #3,d2
        bne     .ret
        clr.b   INTRO_TIMER

        bsr     INTRO_ERASE_ROW
        move.b  INTRO_ROW,d2
        cmp.b   #INTRO_TARGET_ROW,d2
        beq     .reached
        subq.b  #1,d2
        move.b  d2,INTRO_ROW
        bra     INTRO_DRAW_ROW
.reached:
        bsr     INTRO_DRAW_ROW
        move.b  #1,INTRO_PHASE
        clr.b   INTRO_TIMER
.ret:
        rts
.holdfony:
        move.b  INTRO_TIMER,d2
        addq.b  #1,d2
        move.b  d2,INTRO_TIMER
        cmp.b   #120,d2                  ; 2 seconds @ 50/60Hz
        blt     .ret
        bsr     INTRO_SHOW_CREDITS
        move.b  #2,INTRO_PHASE
        clr.b   INTRO_TIMER
        rts
.holdcredits:
        move.b  INTRO_TIMER,d2
        addq.b  #1,d2
        move.b  d2,INTRO_TIMER
        cmp.b   #120,d2
        blt     .ret
        move.b  #GS_TITLE,GAME_STATE
        bra     TITLE_INIT

; ---- INTRO_SHOW_CREDITS: clear the screen and print the 4 credit
; lines, each individually (roughly) centered horizontally -----------
INTRO_SHOW_CREDITS:
        movem.l d0-d1/a0,-(sp)
        bsr     CLEAR_SCREEN
        moveq   #9,d0
        moveq   #12,d1
        lea     CREDIT_LINE1.l,a0
        bsr     PRINT_AT
        moveq   #10,d0
        moveq   #19,d1
        lea     CREDIT_LINE2.l,a0
        bsr     PRINT_AT
        moveq   #11,d0
        moveq   #17,d1
        lea     CREDIT_LINE3.l,a0
        bsr     PRINT_AT
        moveq   #13,d0
        moveq   #16,d1
        lea     CREDIT_LINE4.l,a0
        bsr     PRINT_AT
        movem.l (sp)+,d0-d1/a0
        rts

; letters are fixed at columns 17/19/21/23, only the row animates.
; PUT_TILE needs an actual tile code (not an ASCII byte, unlike
; PRINT_AT which translates), so each letter is FONT_UPPER_BASE +
; its offset from 'A'.
INTRO_DRAW_ROW:
        movem.l d0-d2,-(sp)
        move.b  INTRO_ROW,d0
        moveq   #17,d1
        move.b  #FONT_UPPER_BASE+('F'-'A'),d2
        bsr     PUT_TILE
        move.b  INTRO_ROW,d0
        moveq   #19,d1
        move.b  #FONT_UPPER_BASE+('O'-'A'),d2
        bsr     PUT_TILE
        move.b  INTRO_ROW,d0
        moveq   #21,d1
        move.b  #FONT_UPPER_BASE+('N'-'A'),d2
        bsr     PUT_TILE
        move.b  INTRO_ROW,d0
        moveq   #23,d1
        move.b  #FONT_UPPER_BASE+('Y'-'A'),d2
        bsr     PUT_TILE
        movem.l (sp)+,d0-d2
        rts

INTRO_ERASE_ROW:
        movem.l d0-d2,-(sp)
        move.b  INTRO_ROW,d0
        moveq   #17,d1
        move.b  #T_SPACE,d2
        bsr     PUT_TILE
        move.b  INTRO_ROW,d0
        moveq   #19,d1
        move.b  #T_SPACE,d2
        bsr     PUT_TILE
        move.b  INTRO_ROW,d0
        moveq   #21,d1
        move.b  #T_SPACE,d2
        bsr     PUT_TILE
        move.b  INTRO_ROW,d0
        moveq   #23,d1
        move.b  #T_SPACE,d2
        bsr     PUT_TILE
        movem.l (sp)+,d0-d2
        rts

; ============================================================
; Title / welcome screen
; ============================================================
TITLE_INIT:
        bsr     FLUSH_KEYBOARD           ; discard any input backlog
                                          ; from whichever screen we
                                          ; just came from (gameover or
                                          ; high-score entry both lead
                                          ; here) before space takes on
                                          ; its "start game" meaning
        movem.l d0-d2/a0,-(sp)
        bsr     CLEAR_SCREEN

        ; "0-MAN"-style title: two pac-man glyphs (open/closed, like a
        ; chomping "0") directly PUT_TILEd, then "MAN" via PRINT_AT -
        ; PRINT_AT can't be used for the icons since it only translates
        ; ASCII bytes, not raw tile codes.
        moveq   #3,d0
        moveq   #18,d1
        move.b  #T_PAC_OPEN_R,d2
        bsr     PUT_TILE
        moveq   #3,d0
        moveq   #19,d1
        move.b  #T_PAC_CLOSED,d2
        bsr     PUT_TILE
        moveq   #3,d0
        moveq   #20,d1
        lea     .man_text(pc),a0
        bsr     PRINT_AT

        moveq   #6,d0
        moveq   #14,d1
        lea     HISCORE_HDR_TEXT.l,a0
        bsr     PRINT_AT
        bsr     HISCORE_DRAW_LIST

        moveq   #20,d0
        moveq   #10,d1
        lea     PRESS_SPACE_TEXT.l,a0
        bsr     PRINT_AT
        clr.b   TITLE_PREV_FIRE          ; edge-detection for
                                          ; TITLE_UPDATE below - without
                                          ; this, a space press that's
                                          ; still physically held when
                                          ; the PREVIOUS screen (e.g.
                                          ; high-score entry) handed off
                                          ; here reads as an immediate
                                          ; fresh press and starts the
                                          ; game right away (confirmed
                                          ; live)
        movem.l (sp)+,d0-d2/a0
        rts
.man_text:
        dc.b    "MAN",0
        even

; ---- TITLE_UPDATE: call once per frame during GS_TITLE ----------------
TITLE_UPDATE:
        bsr     IS_FIRE_DOWN             ; -> d2
        cmp.b   TITLE_PREV_FIRE,d2
        beq     .ret
        move.b  d2,TITLE_PREV_FIRE
        tst.b   d2
        beq     .ret
        bsr     RESET_GAME_STATS
        bsr     LEVEL_START
        move.b  #GS_PLAYING,GAME_STATE
.ret:
        rts
