; ============================================================
; C0MAN (Amiga) -- ghosts.asm
; 4 ghosts: simple AI (random turn at junctions with a bias
; toward/away from the player), pen release, frightened/eaten
; states, collision with the player. Mechanical port of the MSX
; version - a2 is the "current ghost record" pointer throughout
; (like Z80's IX), d0.b=row, d1.b=col, d2.b=direction/tile/scratch.
;
; One deliberate calling-convention change from the MSX source:
; GCD_INLIST returns its yes/no answer in d2 (1/0) instead of via
; the Z flag - chaining Z-flag state through a bsr/rts pair is
; fragile in 68k (anything after the call, including register
; restores, can disturb it before the caller gets to test it), so
; an explicit register return is safer here. Everything else follows
; the original op-by-op (see the maze.asm neighbour-offset bug for
; why that discipline matters).
; ============================================================

PEN_DOOR_ROW EQU 9
PEN_DOOR_COL EQU 19

DIR_LIST:        dc.b DIR_RIGHT,DIR_LEFT,DIR_UP,DIR_DOWN
OPPOSITE_TBL:    dc.b 0,DIR_LEFT,DIR_RIGHT,DIR_DOWN,DIR_UP     ; indexed by DIR_xxx
GHOST_GLYPH_TBL: dc.b T_GHOST_BODY,T_GHOST_BODY,T_GHOST_SCARED,T_GHOST_EYES ; indexed by GHST_xxx
PEN_DELAY_TBL:   dc.b 30,90,150,210
                 even
COMBO_SCORE_TBL: dc.w $0010,$0025,$0050,$0100

; ---- GHOST_INIT: place all 4 ghosts in the pen, staggered release --
GHOST_INIT:
        movem.l d0-d5/a0-a2,-(sp)
        lea     GHOST_BASE.l,a2
        moveq   #0,d5                   ; ghost index
.loop:
        move.b  d5,d2
        and.b   #1,d2
        beq     .col19
        move.b  #20,0(a2)
        bra     .rowpart
.col19:
        move.b  #19,0(a2)
.rowpart:
        move.b  d5,d2
        cmp.b   #2,d2
        blt     .row10
        move.b  #11,1(a2)
        bra     .restfields
.row10:
        move.b  #10,1(a2)
.restfields:
        move.b  #DIR_UP,2(a2)
        move.b  #GHST_PEN,3(a2)
        clr.b   4(a2)
        move.b  GHOST_SPEED,5(a2)
        lea     PEN_DELAY_TBL.l,a0
        moveq   #0,d2
        move.b  d5,d2
        move.b  0(a0,d2.w),6(a2)
        clr.b   7(a2)
        adda.w  #GHOST_STRIDE,a2
        addq.b  #1,d5
        cmp.b   #NUM_GHOSTS,d5
        bne     .loop

        move.w  #0,FRIGHT_TIMER
        clr.b   EAT_COMBO
        movem.l (sp)+,d0-d5/a0-a2
        rts

; ---- GU_DRAW: (a2=ghost record) paint the current glyph -------------
GU_DRAW:
        movem.l d0-d2/a0,-(sp)
        moveq   #0,d2
        move.b  3(a2),d2
        lea     GHOST_GLYPH_TBL.l,a0
        move.b  0(a0,d2.w),d2
        moveq   #0,d0
        move.b  1(a2),d0
        moveq   #0,d1
        move.b  0(a2),d1
        bsr     PUT_TILE
        movem.l (sp)+,d0-d2/a0
        rts

; ---- GU_ERASE: (a2=ghost record) restore the maze tile it was on ----
GU_ERASE:
        movem.l d0-d2,-(sp)
        moveq   #0,d0
        move.b  1(a2),d0
        moveq   #0,d1
        move.b  0(a2),d1
        bsr     MAZE_PTR
        move.b  (a1),d2
        bsr     PUT_TILE
        movem.l (sp)+,d0-d2
        rts

; ---- GHOST_ERASE_ALL: restore the maze tile under each ghost's CURRENT
; position. Call this BEFORE GHOST_INIT/repositioning, otherwise the
; old glyphs are left behind on screen (e.g. after the player dies). --
GHOST_ERASE_ALL:
        movem.l d5/a2,-(sp)
        lea     GHOST_BASE.l,a2
        moveq   #0,d5
.loop:
        bsr     GU_ERASE
        adda.w  #GHOST_STRIDE,a2
        addq.b  #1,d5
        cmp.b   #NUM_GHOSTS,d5
        bne     .loop
        movem.l (sp)+,d5/a2
        rts

; ---- GHOST_DRAW_ALL: draw all 4 ghosts (used once when a level starts)
GHOST_DRAW_ALL:
        movem.l d5/a2,-(sp)
        lea     GHOST_BASE.l,a2
        moveq   #0,d5
.loop:
        bsr     GU_DRAW
        adda.w  #GHOST_STRIDE,a2
        addq.b  #1,d5
        cmp.b   #NUM_GHOSTS,d5
        bne     .loop
        movem.l (sp)+,d5/a2
        rts

; ---- TRIGGER_FRIGHTEN: called when the player eats a power pill -----
TRIGGER_FRIGHTEN:
        movem.l d0-d5/a2,-(sp)
        move.w  #FRIGHT_FRAMES,FRIGHT_TIMER
        clr.b   EAT_COMBO
        lea     GHOST_BASE.l,a2
        moveq   #0,d5
.loop:
        move.b  3(a2),d2
        cmp.b   #GHST_EATEN,d2
        beq     .skip
        cmp.b   #GHST_PEN,d2
        beq     .skip
        move.b  #GHST_FRIGHT,3(a2)
        bsr     GU_DRAW
.skip:
        adda.w  #GHOST_STRIDE,a2
        addq.b  #1,d5
        cmp.b   #NUM_GHOSTS,d5
        bne     .loop
        movem.l (sp)+,d0-d5/a2
        rts

; ---- FRIGHT_TICK: call once per frame during GS_PLAYING -------------
FRIGHT_TICK:
        move.w  FRIGHT_TIMER,d2
        tst.w   d2
        beq     .ret
        subq.w  #1,d2
        move.w  d2,FRIGHT_TIMER
        tst.w   d2
        bne     .ret

        movem.l d0-d5/a2,-(sp)
        lea     GHOST_BASE.l,a2
        moveq   #0,d5
.loop:
        move.b  3(a2),d2
        cmp.b   #GHST_FRIGHT,d2
        bne     .skip
        move.b  #GHST_CHASE,3(a2)
        bsr     GU_DRAW
.skip:
        adda.w  #GHOST_STRIDE,a2
        addq.b  #1,d5
        cmp.b   #NUM_GHOSTS,d5
        bne     .loop
        movem.l (sp)+,d0-d5/a2
.ret:
        rts

; ---- GHOST_UPDATE_ALL: call once per frame during GS_PLAYING --------
GHOST_UPDATE_ALL:
        movem.l d0-d5/a2,-(sp)
        lea     GHOST_BASE.l,a2
        moveq   #0,d5
.loop:
        bsr     GHOST_UPDATE_ONE
        adda.w  #GHOST_STRIDE,a2
        addq.b  #1,d5
        cmp.b   #NUM_GHOSTS,d5
        bne     .loop
        movem.l (sp)+,d0-d5/a2
        rts

GHOST_UPDATE_ONE:
        move.b  3(a2),d2
        cmp.b   #GHST_PEN,d2
        beq     GU_PEN
        cmp.b   #GHST_EATEN,d2
        beq     GU_EATEN
        bsr     GU_MOVE_STEP
        bra     GU_CHECK_COLLISION

GU_PEN:
        move.b  6(a2),d2
        tst.b   d2
        beq     GU_RELEASE
        subq.b  #1,d2
        move.b  d2,6(a2)
        bra     GU_DRAW
GU_RELEASE:
        bsr     GU_ERASE                 ; wipe the old pen-interior glyph
        move.b  #GHST_CHASE,3(a2)
        move.b  #PEN_DOOR_ROW,1(a2)
        move.b  #PEN_DOOR_COL,0(a2)
        move.b  #DIR_UP,2(a2)
        move.b  GHOST_SPEED,d2
        move.b  d2,5(a2)
        bra     GU_DRAW

GU_EATEN:
        move.b  #3,5(a2)                 ; eyes move fast, regardless of level
        bsr     GU_MOVE_STEP
        move.b  1(a2),d2
        cmp.b   #PEN_DOOR_ROW,d2
        bne     .done
        move.b  0(a2),d2
        cmp.b   #PEN_DOOR_COL,d2
        beq     .backhome
        cmp.b   #PEN_DOOR_COL+1,d2
        bne     .done
.backhome:
        move.b  #GHST_PEN,3(a2)
        move.b  #60,6(a2)
.done:
        rts

; ---- GU_MOVE_STEP: timer-gated single cell-step for CHASE/FRIGHT/EATEN
GU_MOVE_STEP:
        move.b  4(a2),d2
        tst.b   d2
        beq     .step
        subq.b  #1,d2
        move.b  d2,4(a2)
        rts
.step:
        move.b  5(a2),d2
        move.b  d2,4(a2)

        move.b  3(a2),d2
        cmp.b   #GHST_FRIGHT,d2
        beq     .flee
        cmp.b   #GHST_EATEN,d2
        beq     .topen
        move.b  PAC_ROW,GC_TARGET_ROW
        move.b  PAC_COL,GC_TARGET_COL
        move.b  #1,GC_MODE
        bra     .choose
.flee:
        move.b  PAC_ROW,GC_TARGET_ROW
        move.b  PAC_COL,GC_TARGET_COL
        clr.b   GC_MODE
        bra     .choose
.topen:
        move.b  #PEN_DOOR_ROW,GC_TARGET_ROW
        move.b  #PEN_DOOR_COL,GC_TARGET_COL
        move.b  #1,GC_MODE
.choose:
        bsr     GHOST_CHOOSE_DIR         ; -> d2 = chosen dir (0 if none)
        tst.b   d2
        beq     .ret

        move.b  d2,GC_CHOSEN
        bsr     GU_ERASE
        move.b  GC_CHOSEN,d2
        move.b  d2,2(a2)
        moveq   #0,d0
        move.b  1(a2),d0
        moveq   #0,d1
        move.b  0(a2),d1
        bsr     COMPUTE_TARGET
        move.b  d0,1(a2)
        move.b  d1,0(a2)
        bra     GU_DRAW
.ret:
        rts

; ---- GU_CHECK_COLLISION: (a2=ghost) same-cell test vs the player -----
GU_CHECK_COLLISION:
        move.b  1(a2),d2
        cmp.b   PAC_ROW,d2
        bne     .ret
        move.b  0(a2),d2
        cmp.b   PAC_COL,d2
        bne     .ret

        move.b  3(a2),d2
        cmp.b   #GHST_FRIGHT,d2
        beq     GCC_EAT
        cmp.b   #GHST_EATEN,d2
        beq     .ret
        bra     LOSE_LIFE
.ret:
        rts

GCC_EAT:
        movem.l d0-d4/a0,-(sp)
        move.b  #SND_GHOST,d2
        bsr     SOUND_PLAY               ; a2 (ghost record) untouched by this
        moveq   #0,d3
        move.b  EAT_COMBO,d3
        cmp.b   #3,d3
        blt     .ok
        moveq   #3,d3
.ok:
        lea     COMBO_SCORE_TBL.l,a0
        lsl.w   #1,d3                    ; *2 (word-sized table entries)
        move.w  0(a0,d3.w),d0
        bsr     ADD_SCORE_BCD
        moveq   #0,d3
        move.b  EAT_COMBO,d3
        cmp.b   #3,d3
        beq     .noinc
        addq.b  #1,d3
        move.b  d3,EAT_COMBO
.noinc:
        move.b  #GHST_EATEN,3(a2)
        movem.l (sp)+,d0-d4/a0
        bra     GU_DRAW

; ============================================================
; GHOST_CHOOSE_DIR: (a2=ghost record, GC_TARGET_ROW/COL, GC_MODE set)
; -> d2 = chosen direction (0 if truly no valid move exists)
; ============================================================
GHOST_CHOOSE_DIR:
        movem.l d0-d1/d3-d5/a0,-(sp)
        moveq   #0,d3
        move.b  2(a2),d3
        lea     OPPOSITE_TBL.l,a0
        move.b  0(a0,d3.w),d2
        move.b  d2,GC_REVERSE

        moveq   #0,d0
        move.b  1(a2),d0                 ; ghost row
        moveq   #0,d1
        move.b  GC_TARGET_ROW,d1
        bsr     GCD_PREFDIR_V            ; -> d2
        move.b  d2,GC_PREF_V

        moveq   #0,d0
        move.b  0(a2),d0                 ; ghost col
        moveq   #0,d1
        move.b  GC_TARGET_COL,d1
        bsr     GCD_PREFDIR_H            ; -> d2
        move.b  d2,GC_PREF_H

        moveq   #1,d2
        bsr     GCD_SCAN
        tst.b   GC_CANDCOUNT
        bne     .have
        moveq   #0,d2
        bsr     GCD_SCAN
.have:
        tst.b   GC_CANDCOUNT
        beq     .none

        bsr     RANDOM
        and.b   #$0F,d2
        cmp.b   #11,d2
        bge     .randpick

        move.b  GC_PREF_V,d2
        tst.b   d2
        beq     .tryh
        bsr     GCD_INLIST               ; d2 in: dir; d2 out: 1/0
        tst.b   d2
        beq     .tryh
        move.b  GC_PREF_V,d2
        bra     .ret
.tryh:
        move.b  GC_PREF_H,d2
        tst.b   d2
        beq     .randpick
        bsr     GCD_INLIST
        tst.b   d2
        beq     .randpick
        move.b  GC_PREF_H,d2
        bra     .ret
.randpick:
        bsr     RANDOM
        move.b  d2,d4
        moveq   #0,d3
        move.b  GC_CANDCOUNT,d3
        move.b  d4,d2
        bsr     MOD8                     ; d2=value, d3=divisor -> d2=d2 mod d3
        lea     GC_CANDS.l,a0
        moveq   #0,d4
        move.b  d2,d4
        move.b  0(a0,d4.w),d2
        bra     .ret
.none:
        moveq   #0,d2
.ret:
        movem.l (sp)+,d0-d1/d3-d5/a0
        rts

; input d0=ghost coord, d1=target coord, GC_MODE -> d2=DIR_UP/DIR_DOWN/0
GCD_PREFDIR_V:
        tst.b   GC_MODE
        beq     .flee
        cmp.b   d1,d0
        beq     .none
        blt     .down
        move.b  #DIR_UP,d2
        rts
.down:
        move.b  #DIR_DOWN,d2
        rts
.flee:
        cmp.b   d1,d0
        beq     .none
        blt     .up2
        move.b  #DIR_DOWN,d2
        rts
.up2:
        move.b  #DIR_UP,d2
        rts
.none:
        moveq   #0,d2
        rts

; input d0=ghost coord, d1=target coord, GC_MODE -> d2=DIR_LEFT/DIR_RIGHT/0
GCD_PREFDIR_H:
        tst.b   GC_MODE
        beq     .flee
        cmp.b   d1,d0
        beq     .none
        blt     .right
        move.b  #DIR_LEFT,d2
        rts
.right:
        move.b  #DIR_RIGHT,d2
        rts
.flee:
        cmp.b   d1,d0
        beq     .none
        blt     .left2
        move.b  #DIR_RIGHT,d2
        rts
.left2:
        move.b  #DIR_LEFT,d2
        rts
.none:
        moveq   #0,d2
        rts

; input d2=direction -> d2=1 if present in GC_CANDS[0..count-1], else 0
; (returns via d2, not the Z flag - see the file header note)
GCD_INLIST:
        movem.l d3-d4/a0,-(sp)
        move.b  d2,d4
        moveq   #0,d3
        move.b  GC_CANDCOUNT,d3
        tst.b   d3
        beq     .notfound
        lea     GC_CANDS.l,a0
.loop:
        move.b  (a0)+,d2
        cmp.b   d4,d2
        beq     .found
        subq.b  #1,d3
        bne     .loop
.notfound:
        moveq   #0,d2
        bra     .end
.found:
        moveq   #1,d2
.end:
        movem.l (sp)+,d3-d4/a0
        rts

; input d2 = 1(exclude GC_REVERSE) or 0(allow all) -> fills GC_CANDS/GC_CANDCOUNT
GCD_SCAN:
        move.b  d2,GC_EXCLFLAG
        clr.b   GC_CANDCOUNT
        movem.l d5/a0,-(sp)
        lea     DIR_LIST.l,a0
        moveq   #0,d5
.loop:
        move.b  (a0)+,d2
        bsr     GCD_TRY
        addq.b  #1,d5
        cmp.b   #4,d5
        bne     .loop
        movem.l (sp)+,d5/a0
        rts

; ---- MOD8: d2=value, d3=divisor(1..4) -> d2 = value mod divisor -------
MOD8:
        tst.b   d2
        beq     .ret
.loop:
        cmp.b   d3,d2
        blt     .ret
        sub.b   d3,d2
        bra     .loop
.ret:
        rts

; input d2=candidate direction (a2=ghost record still valid)
GCD_TRY:
        movem.l d0-d1/d3-d4/a0,-(sp)
        move.b  d2,d4                    ; d4 = candidate dir (survives the
                                          ; exclusion check below)
        tst.b   GC_EXCLFLAG
        beq     .noexcl
        cmp.b   GC_REVERSE,d4
        bne     .noexcl
        bra     .ret                     ; excluded - candidate == reverse dir
.noexcl:
        moveq   #0,d0
        move.b  1(a2),d0                 ; ghost row
        moveq   #0,d1
        move.b  0(a2),d1                 ; ghost col
        move.b  d4,d2
        bsr     COMPUTE_TARGET           ; d0,d1 -> target cell
        bsr     CELL_WALKABLE            ; Z flag set if walkable
        bne     .ret                     ; not walkable - don't add

        moveq   #0,d3
        move.b  GC_CANDCOUNT,d3
        lea     GC_CANDS.l,a0
        move.b  d4,0(a0,d3.w)
        addq.b  #1,d3
        move.b  d3,GC_CANDCOUNT
.ret:
        movem.l (sp)+,d0-d1/d3-d4/a0
        rts
