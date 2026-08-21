; ============================================================
; C0MAN (Amiga) -- pacman.asm
; Player movement, animation, dot/pill collision. Mechanical port
; of the MSX version - register convention: d0.b=row, d1.b=col,
; d2.b=direction/tile/scratch, d3/d4=extra scratch.
; ============================================================

; ---- glyph table indexed by direction (DIR_NONE..DIR_DOWN) ----------
PAC_GLYPH_TBL:
        dc.b    T_PAC_CLOSED    ; DIR_NONE   (0) - draw closed when idle
        dc.b    T_PAC_OPEN_R    ; DIR_RIGHT  (1)
        dc.b    T_PAC_OPEN_L    ; DIR_LEFT   (2)
        dc.b    T_PAC_OPEN_U    ; DIR_UP     (3)
        dc.b    T_PAC_OPEN_D    ; DIR_DOWN   (4)
        even

; ---- PAC_RESET: put the player back at its maze start position and
; clear direction/animation/movement-timer state. Does NOT erase the
; player's old on-screen glyph - callers that reposition after the
; player has already moved (e.g. respawn after death) must call
; PAC_ERASE first, while PAC_COL/PAC_ROW still hold the old cell. -----
PAC_RESET:
        move.b  PAC_START_COL,PAC_COL
        move.b  PAC_START_ROW,PAC_ROW
        move.b  #DIR_NONE,PAC_DIR
        move.b  #DIR_NONE,PAC_NEXTDIR
        clr.b   PAC_ANIM
        clr.b   PAC_MOVETMR
        rts

; ---- PAC_GET_GLYPH: -> d2 = tile code for the player's current
; direction/animation state --------------------------------------------
PAC_GET_GLYPH:
        tst.b   PAC_ANIM
        bne     .open
        move.b  #T_PAC_CLOSED,d2
        rts
.open:
        movem.l d3/a2,-(sp)
        moveq   #0,d3
        move.b  PAC_DIR,d3
        lea     PAC_GLYPH_TBL.l,a2
        move.b  0(a2,d3.w),d2
        movem.l (sp)+,d3/a2
        rts

; ---- PAC_DRAW: paint the pac-man glyph at its current cell. Safe to
; call every frame regardless of whether the player actually moved. ---
PAC_DRAW:
        moveq   #0,d0
        move.b  PAC_ROW,d0
        moveq   #0,d1
        move.b  PAC_COL,d1
        bsr     PAC_GET_GLYPH
        bra     PUT_TILE

; ---- PAC_ERASE: restore the maze's true tile under the player's
; (old) cell - call this right BEFORE updating PAC_COL/PAC_ROW --------
PAC_ERASE:
        moveq   #0,d0
        move.b  PAC_ROW,d0
        moveq   #0,d1
        move.b  PAC_COL,d1
        bsr     MAZE_PTR
        move.b  (a1),d2
        bra     PUT_TILE

; ---- COMPUTE_TARGET: d2=direction, d0/d1=row,col (in/out) -> d0,d1
; become the target cell, with tunnel wraparound applied to d1 on
; col 0/39/40. ----------------------------------------------------------
COMPUTE_TARGET:
        cmp.b   #DIR_RIGHT,d2
        bne     .l1
        addq.b  #1,d1
        cmp.b   #SCR_COLS,d1
        bne     .setc
        moveq   #0,d1
.setc:
        rts
.l1:
        cmp.b   #DIR_LEFT,d2
        bne     .l2
        tst.b   d1
        bne     .decok
        move.b  #SCR_COLS,d1
.decok:
        subq.b  #1,d1
        rts
.l2:
        cmp.b   #DIR_UP,d2
        bne     .l3
        subq.b  #1,d0
        rts
.l3:
        cmp.b   #DIR_DOWN,d2
        bne     .done
        addq.b  #1,d0
.done:
        rts

; ---- DIR_IS_WALKABLE: d2=direction -> Z flag set if the cell adjacent
; to the player's CURRENT position in that direction is walkable.
; Uses PAC_ROW/PAC_COL as the base; does not modify player state. ------
DIR_IS_WALKABLE:
        movem.l d0-d2,-(sp)
        moveq   #0,d0
        move.b  PAC_ROW,d0
        moveq   #0,d1
        move.b  PAC_COL,d1
        bsr     COMPUTE_TARGET
        bsr     CELL_WALKABLE
        movem.l (sp)+,d0-d2
        rts

; ---- PAC_UPDATE: called once per frame while GS_PLAYING ---------------
PAC_UPDATE:
        bsr     READ_DIRECTION
        tst.b   d2
        beq     .nokey
        move.b  d2,PAC_NEXTDIR
.nokey:
        move.b  PAC_MOVETMR,d2
        tst.b   d2
        beq     .move
        subq.b  #1,d2
        move.b  d2,PAC_MOVETMR
        rts

.move:
        ; frightened - 25% faster: fewer frames-per-cell means faster
        ; movement, computed instead of table-driven so it stays correct
        ; no matter how low PAC_MOVESPD gets at high levels.
        move.w  FRIGHT_TIMER,d2
        tst.w   d2
        beq     .normalspd
        moveq   #0,d3
        move.b  PAC_MOVESPD,d3
        move.b  d3,d4
        lsr.b   #2,d4                   ; d4 = PAC_MOVESPD/4
        sub.b   d4,d3                   ; d3 = PAC_MOVESPD - PAC_MOVESPD/4
        tst.b   d3
        bne     .setspd
        moveq   #1,d3                   ; clamp: never 0 frames/cell
        bra     .setspd
.normalspd:
        moveq   #0,d3
        move.b  PAC_MOVESPD,d3
.setspd:
        move.b  d3,PAC_MOVETMR

        ; try to turn onto the queued direction if one is pending
        move.b  PAC_NEXTDIR,d2
        tst.b   d2
        beq     .tryfwd
        cmp.b   PAC_DIR,d2
        beq     .tryfwd                 ; already facing that way
        bsr     DIR_IS_WALKABLE
        bne     .tryfwd
        move.b  PAC_NEXTDIR,d2
        move.b  d2,PAC_DIR

.tryfwd:
        move.b  PAC_DIR,d2
        tst.b   d2
        beq     .ret                    ; DIR_NONE -> stand still
        bsr     DIR_IS_WALKABLE
        bne     .ret                    ; blocked - stay put

        bsr     PAC_ERASE                ; redraw the OLD cell's true tile

        moveq   #0,d0
        move.b  PAC_ROW,d0
        moveq   #0,d1
        move.b  PAC_COL,d1
        move.b  PAC_DIR,d2
        bsr     COMPUTE_TARGET           ; d0,d1 = new row,col
        move.b  d0,PAC_ROW
        move.b  d1,PAC_COL

        move.b  PAC_ANIM,d2
        eor.b   #1,d2
        move.b  d2,PAC_ANIM

        bsr     EAT_CELL                 ; d0,d1=new pos; d2=tile that was
                                          ; there; a1=ptr to that cell
                                          ; (CHEAT_TRIGGER relies on this)
        cmp.b   #T_DOT,d2
        beq     .ate_dot
        cmp.b   #T_PILL,d2
        beq     .ate_pill
        cmp.b   #T_LETTER_O,d2
        beq     .ate_cheat
.ret:
        rts
.ate_dot:
        move.b  #SND_DOT,d2
        bsr     SOUND_PLAY
        moveq   #1,d0
        bra     ADD_SCORE_BCD
.ate_pill:
        move.b  #SND_PILL,d2
        bsr     SOUND_PLAY
        moveq   #$10,d0
        bsr     ADD_SCORE_BCD
        bra     TRIGGER_FRIGHTEN
.ate_cheat:
        bsr     CHEAT_TRIGGER            ; must run first - relies on
                                          ; d0/d1/a1 still holding the
                                          ; eaten cell's row/col/pointer,
                                          ; which SOUND_PLAY doesn't clobber
        move.b  #SND_PILL,d2
        bra     SOUND_PLAY
