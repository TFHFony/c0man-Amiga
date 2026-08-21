; ============================================================
; C0MAN (Amiga) -- highscore.asm
; 10-entry high-score table (3-char name + BCD score), sorted
; descending - table logic is a mechanical port of the MSX version.
;
; The name-ENTRY UI now types directly, same as the MSX version: press
; A-Z to fill the next of the 3 slots (shown as "_" until filled),
; backspace deletes the last letter, enter or space confirms once at
; least one letter is typed. Only uppercase exists (no lowercase font
; was authored - see charset.asm), matching the MSX version, which was
; uppercase-only too since raw keyboard-matrix position doesn't carry
; shift state either. -------------------------------------------------
; ============================================================

HISCORE_PROMPT: dc.b "NEW HIGH SCORE - ENTER NAME:",0
                even

; ---- CMP3_GT: a0=ptr1(3 bytes,+0=low..+2=high), a1=ptr2(same layout)
; -> d2=1 if val(a0) > val(a1), else 0. Leaves a0/a1 unchanged. --------
CMP3_GT:
        move.b  2(a0),d2
        cmp.b   2(a1),d2
        bhi     .yes
        blo     .no
        move.b  1(a0),d2
        cmp.b   1(a1),d2
        bhi     .yes
        blo     .no
        move.b  0(a0),d2
        cmp.b   0(a1),d2
        bhi     .yes
        blo     .no
.no:
        moveq   #0,d2
        rts
.yes:
        moveq   #1,d2
        rts

; ---- HISCORE_INIT: fill the table with placeholder "---" 000000 -----
HISCORE_INIT:
        movem.l d5/a2,-(sp)
        lea     HISCORE_TBL.l,a2
        moveq   #0,d5
.loop:
        move.b  #'-',0(a2)
        move.b  #'-',1(a2)
        move.b  #'-',2(a2)
        clr.b   3(a2)
        clr.b   4(a2)
        clr.b   5(a2)
        adda.w  #HISCORE_STRIDE,a2
        addq.b  #1,d5
        cmp.b   #HISCORE_ENTRIES,d5
        bne     .loop
        movem.l (sp)+,d5/a2
        rts

; ---- HISCORE_QUALIFIES: -> d2=1 if SCORE_BCD beats the lowest entry --
HISCORE_QUALIFIES:
        movem.l a0-a1,-(sp)
        lea     SCORE_BCD.l,a0
        lea     (HISCORE_TBL+((HISCORE_ENTRIES-1)*HISCORE_STRIDE)+3).l,a1
        bsr     CMP3_GT
        movem.l (sp)+,a0-a1
        rts

; ---- HISCORE_INSERT: insert SCORE_BCD/NAME_BUF into the sorted table.
; Two phases: (1) find the insertion index by comparing against every
; entry from the top down - including entry[0], so any qualifying
; score is only forced into rank #1 if it actually beats the current
; best; (2) shift entries at/below that index down one slot (from the
; bottom up, so nothing is overwritten before it's copied) and write
; the new entry into the vacated slot. PRECONDITION: caller already
; verified HISCORE_QUALIFIES=1, so phase 1 is guaranteed to stop at or
; before the last entry.
HISCORE_INSERT:
        movem.l d0-d5/a0-a2,-(sp)
        lea     HISCORE_TBL.l,a2
        clr.b   HINS_IDX
.find:
        lea     3(a2),a1                 ; a1 -> entry[idx].score
        lea     SCORE_BCD.l,a0
        bsr     CMP3_GT                  ; d2=1 if SCORE_BCD > entry[idx]
        tst.b   d2
        bne     .finddone

        move.b  HINS_IDX,d2
        addq.b  #1,d2
        move.b  d2,HINS_IDX
        adda.w  #HISCORE_STRIDE,a2
        bra     .find
.finddone:

        move.b  #HISCORE_ENTRIES-2,d3    ; i, shifting from the bottom up
.shiftloop:
        tst.b   d3
        blt     .shiftdone                ; i underflowed past 0 - done
        move.b  HINS_IDX,d2
        cmp.b   d2,d3
        blt     .shiftdone                ; i < idx - done

        moveq   #0,d4
        move.b  d3,d4
        mulu.w  #HISCORE_STRIDE,d4
        lea     HISCORE_TBL.l,a0
        adda.w  d4,a0                     ; a0 = &entry[i] (src)
        lea     HISCORE_STRIDE(a0),a1     ; a1 = &entry[i+1] (dst)
        moveq   #HISCORE_STRIDE-1,d5
.copyloop:
        move.b  (a0)+,(a1)+
        dbra    d5,.copyloop

        subq.b  #1,d3
        bra     .shiftloop
.shiftdone:
        moveq   #0,d4
        move.b  HINS_IDX,d4
        mulu.w  #HISCORE_STRIDE,d4
        lea     HISCORE_TBL.l,a2
        adda.w  d4,a2

        move.b  NAME_BUF+0,0(a2)
        move.b  NAME_BUF+1,1(a2)
        move.b  NAME_BUF+2,2(a2)
        move.b  SCORE_BCD+0,3(a2)
        move.b  SCORE_BCD+1,4(a2)
        move.b  SCORE_BCD+2,5(a2)

        movem.l (sp)+,d0-d5/a0-a2
        rts

; ---- HISCORE_DRAW_LIST: renders all 10 entries starting at row 8 ----
HISCORE_DRAW_LIST:
        movem.l d0-d5/a0-a2,-(sp)
        clr.b   HDL_IDX
        lea     HISCORE_TBL.l,a2
.loop:
        move.b  HDL_IDX,d2
        cmp.b   #HISCORE_ENTRIES,d2
        beq     .ret

        cmp.b   #9,d2
        beq     .rank10
        move.b  #' ',TXT_BUF+0
        move.b  HDL_IDX,d2
        add.b   #'1',d2
        move.b  d2,TXT_BUF+1
        bra     .rankdone
.rank10:
        move.b  #'1',TXT_BUF+0
        move.b  #'0',TXT_BUF+1
.rankdone:
        move.b  #'.',TXT_BUF+2
        move.b  #' ',TXT_BUF+3
        move.b  0(a2),TXT_BUF+4
        move.b  1(a2),TXT_BUF+5
        move.b  2(a2),TXT_BUF+6
        move.b  #' ',TXT_BUF+7

        lea     3(a2),a1
        lea     (TXT_BUF+8).l,a0
        bsr     BCD3_TO_ASCII
        clr.b   TXT_BUF+14

        lea     TXT_BUF.l,a0
        move.b  HDL_IDX,d0
        add.b   #8,d0
        moveq   #10,d1
        bsr     PRINT_AT

        adda.w  #HISCORE_STRIDE,a2
        move.b  HDL_IDX,d2
        addq.b  #1,d2
        move.b  d2,HDL_IDX
        bra     .loop
.ret:
        movem.l (sp)+,d0-d5/a0-a2
        rts

; ============================================================
; Name entry mini state machine (active during GS_HISCORE) - cursor-key
; version, see the file header note.
; ============================================================

; ---- HISCORE_ENTRY_INIT: call once when entering GS_HISCORE ---------
HISCORE_ENTRY_INIT:
        bsr     FLUSH_KEYBOARD           ; discard any input backlog
                                          ; from gameplay before letter
                                          ; keys take on a new meaning
        bsr     CLEAR_SCREEN
        clr.b   NAME_LEN
        move.b  #' ',NAME_BUF+0          ; pad any slot left unfilled
        move.b  #' ',NAME_BUF+1          ; at confirm time with a space
        move.b  #' ',NAME_BUF+2          ; rather than leftover memory

        movem.l d0-d1/a0,-(sp)
        move.b  #MSG_ROW-1,d0
        moveq   #6,d1
        lea     HISCORE_PROMPT.l,a0
        bsr     PRINT_AT
        movem.l (sp)+,d0-d1/a0
        bra     HISCORE_DRAW_NAME

; ---- HISCORE_DRAW_NAME: redraw the name - typed letters, "_" for the
; not-yet-filled slots. ------------------------------------------------
HISCORE_DRAW_NAME:
        movem.l d0-d4/a0,-(sp)
        move.b  #MSG_ROW,d0
        moveq   #18,d1
        lea     NAME_BUF.l,a0
        moveq   #0,d4
.nloop:
        cmp.b   NAME_LEN,d4
        bge     .blank
        move.b  0(a0,d4.w),d2
        sub.b   #'A',d2                 ; NAME_BUF holds plain ASCII
        add.b   #FONT_UPPER_BASE,d2     ; letters - PUT_TILE needs a
        bra     .put                     ; tile code, not ASCII (same
                                          ; translation PRINT_AT does
                                          ; internally)
.blank:
        move.b  #T_PUNCT_UNDER,d2
.put:
        bsr     PUT_TILE
        addq.b  #1,d1
        addq.b  #1,d4
        cmp.b   #3,d4
        bne     .nloop
        movem.l (sp)+,d0-d4/a0
        rts

; ---- HISCORE_ENTRY_UPDATE: call once per frame during GS_HISCORE.
; Direct typing, same as the MSX version: A-Z fills the next slot,
; backspace deletes the last one, enter/space confirms (once at least
; one letter is typed). READ_TYPED_LETTER is already edge-triggered
; (only non-zero on the exact frame a key went down), so no separate
; debouncing is needed here. --------------------------------------------
HISCORE_ENTRY_UPDATE:
        bsr     READ_TYPED_LETTER        ; -> d2
        tst.b   d2
        beq     .done
        cmp.b   #13,d2
        beq     .enter
        cmp.b   #8,d2
        beq     .back
        ; add the typed letter if there's room
        moveq   #0,d3
        move.b  NAME_LEN,d3
        cmp.b   #3,d3
        bge     .done                    ; already full - ignore
        lea     NAME_BUF.l,a0
        move.b  d2,0(a0,d3.w)
        addq.b  #1,d3
        move.b  d3,NAME_LEN
        bra     HISCORE_DRAW_NAME
.back:
        tst.b   NAME_LEN
        beq     .done
        subq.b  #1,NAME_LEN
        bra     HISCORE_DRAW_NAME
.enter:
        tst.b   NAME_LEN
        beq     .done                    ; require at least 1 letter
        bsr     HISCORE_INSERT
        move.b  #GS_TITLE,GAME_STATE
        bra     TITLE_INIT
.done:
        rts
