; ============================================================
; C0MAN (Amiga) -- maze.asm
; Mechanical port of the MSX maze.asm: same ASCII maze source and
; auto-tiling algorithm (exposure masks -> stub masks -> wall-lut
; glyph lookup), same walkability/eat-cell helpers. Where the MSX
; version wrote once into a RAM mirror then bulk-copied to VRAM,
; this renders directly via PUT_TILE (no separate bulk-copy step
; makes sense on Amiga - "VRAM" here is just PUT_TILE calls).
;
; Register convention throughout: d0.b=row, d1.b=col, d2.b=char/tile/
; scratch, a0=MAZE_SRC pointer (like Z80's IX), a1=MAZE_STATE/EXP_BUF
; pointer (like HL). d3-d5/a2 are extra scratch, saved/restored by
; whichever routine uses them.
;
; NOTE: row/col here are SOURCE-RELATIVE (0..21 / 0..39) in the parse
; and exposure-mask passes (matching MAZE_SRC/EXP_BUF layout), but
; ABSOLUTE SCREEN row (MAZE_TOP-based, 0..23) wherever MAZE_STATE or
; PUT_TILE is addressed - exactly mirroring the MSX source's own dual
; convention, so check which one a given helper expects before reusing it.
; ============================================================

; ---- MAZE_SRC: 22 rows x 40 cols, plain ASCII -----------------------
; '#'=wall  '.'=dot  'o'=power pill  ' '=empty  'G'=ghost pen floor
; 'P'=pac-man start position
MAZE_SRC:
        dc.b    "########################################"
        dc.b    "#o.........XXXXX........XXXXX.........o#"
        dc.b    "#.##.FONY..XXXXX.######.XXXXX..FONY.##.#"
        dc.b    "#.##.......XXXXX.######.XXXXX.......##.#"
        dc.b    "#.##..####.XXXXX........XXXXX.####..##.#"
        dc.b    "#.##..#  #.......##..##.......#  #..##.#"
        dc.b    "#.....####.......##..##.......####.....#"
        dc.b    "#.##........##............##........##.#"
        dc.b    "#.##........##............##........##.#"
        dc.b    "#.##.######......##  ##......######.##.#"
        dc.b    "#.##.#    #......#GGGG#......#    #.##.#"
        dc.b    " ....#    #......#GGGG#......#    #.... "
        dc.b    "#....######......######......######....#"
        dc.b    "#..................P...................#"
        dc.b    "#.#######...##...######...##...#######.#"
        dc.b    "#.#######...##...######...##...#######.#"
        dc.b    "#.##................................##.#"
        dc.b    "#.##..####.XXXXX.##..##.XXXXX.####..##.#"
        dc.b    "#.##..#  #.XXXXX.##..##.XXXXX.#  #..##.#"
        dc.b    "#.##..####.XXXXX.######.XXXXX.####..##.#"
        dc.b    "#o.........XXXXX........XXXXX.........o#"
        dc.b    "########################################"

TUNNEL_ROW  EQU 11

; ---- wall outline lookup ---------------------------------------------
; index = the STUB mask (U<<3)|(D<<2)|(L<<1)|R
WALL_LUT:
        dc.b    T_WALL_HOLLOW   ; 0000 unused (handled before the lookup)
        dc.b    T_WALL_H        ; 0001 R
        dc.b    T_WALL_H        ; 0010 L
        dc.b    T_WALL_H        ; 0011 L+R    straight horizontal
        dc.b    T_WALL_V        ; 0100 D
        dc.b    T_WALL_TL       ; 0101 D+R    corner opening down-right
        dc.b    T_WALL_TR       ; 0110 D+L    corner opening down-left
        dc.b    T_WALL_TEE_D    ; 0111 D+L+R  tee pointing down
        dc.b    T_WALL_V        ; 1000 U
        dc.b    T_WALL_BL       ; 1001 U+R    corner opening up-right
        dc.b    T_WALL_BR       ; 1010 U+L    corner opening up-left
        dc.b    T_WALL_TEE_U    ; 1011 U+L+R  tee pointing up
        dc.b    T_WALL_V        ; 1100 U+D    straight vertical
        dc.b    T_WALL_TEE_R    ; 1101 U+D+R  tee pointing right
        dc.b    T_WALL_TEE_L    ; 1110 U+D+L  tee pointing left
        dc.b    T_WALL_CROSS    ; 1111 four-way cross
        even

; ---- MAZE_INIT: parse MAZE_SRC -> MAZE_STATE -> PUT_TILE render -----
MAZE_INIT:
        movem.l d0-d5/a0-a2,-(sp)
        move.w  #0,DOTS_LEFT
        bsr     MZ_PASS1_EXPOSED

        lea     MAZE_SRC.l,a0
        lea     (MAZE_STATE+(MAZE_TOP*SCR_COLS)).l,a1
        moveq   #0,d0                   ; row (source-relative 0..21)
MZ_ROWLOOP:
        moveq   #0,d1                   ; col
MZ_COLLOOP:
        move.b  (a0),d2
        cmp.b   #'#',d2
        beq     MZ_WALL_THIN
        cmp.b   #'X',d2
        beq     MZ_WALL_THIN            ; X is just another wall char now -
                                         ; thin-line auto-tiled the same as #
        cmp.b   #'.',d2
        beq     MZ_DOT
        cmp.b   #'o',d2
        beq     MZ_PILL
        cmp.b   #'P',d2
        beq     MZ_START
        cmp.b   #'F',d2
        beq     MZ_LETTER_F
        cmp.b   #'O',d2
        beq     MZ_LETTER_O
        cmp.b   #'N',d2
        beq     MZ_LETTER_N
        cmp.b   #'Y',d2
        beq     MZ_LETTER_Y
        move.b  #T_SPACE,d2
        bra     MZ_STORE
; the FONY logo letters - solid (blocking, not walkable except the O,
; which is the secret cheat tile), rendered as their own literal glyph
; rather than auto-tiled like '#'/'X' are.
MZ_LETTER_F:
        move.b  #T_LETTER_F,d2
        bra     MZ_STORE
MZ_LETTER_O:
        move.b  #T_LETTER_O,d2
        bra     MZ_STORE
MZ_LETTER_N:
        move.b  #T_LETTER_N,d2
        bra     MZ_STORE
MZ_LETTER_Y:
        move.b  #T_LETTER_Y,d2
        bra     MZ_STORE
MZ_DOT:
        addq.w  #1,DOTS_LEFT
        move.b  #T_DOT,d2
        bra     MZ_STORE
MZ_PILL:
        addq.w  #1,DOTS_LEFT
        move.b  #T_PILL,d2
        bra     MZ_STORE
MZ_START:
        move.b  d1,PAC_COL
        move.b  d1,PAC_START_COL
        move.b  d0,d3
        add.b   #MAZE_TOP,d3            ; store as absolute screen row
        move.b  d3,PAC_ROW
        move.b  d3,PAC_START_ROW
        move.b  #T_SPACE,d2
        bra     MZ_STORE

; ---- MZ_WALL_THIN: pick the outline glyph for a wall cell ------------
MZ_WALL_THIN:
        bsr     MZ_CALC_STUBS           ; -> d2 = glyph (a0/a1/d0/d1 preserved)
MZ_STORE:
        move.b  d2,(a1)+
        addq.l  #1,a0
        addq.b  #1,d1
        cmp.b   #SCR_COLS,d1
        bne     MZ_COLLOOP
        addq.b  #1,d0
        cmp.b   #MAZE_ROWS,d0
        bne     MZ_ROWLOOP

        bsr     MZ_RENDER_ALL
        movem.l (sp)+,d0-d5/a0-a2
        rts

; ---- MZ_RENDER_ALL: PUT_TILE every real maze cell from MAZE_STATE ----
MZ_RENDER_ALL:
        movem.l d0-d2,-(sp)
        move.b  #MAZE_TOP,d0
.rowloop:
        moveq   #0,d1
.colloop:
        bsr     MAZE_PTR                ; -> a1 (d0/d1 preserved)
        move.b  (a1),d2
        bsr     PUT_TILE
        addq.b  #1,d1
        cmp.b   #SCR_COLS,d1
        bne     .colloop
        addq.b  #1,d0
        cmp.b   #MAZE_TOP+MAZE_ROWS,d0
        bne     .rowloop
        movem.l (sp)+,d0-d2
        rts

; ---- IS_WALLCHAR: d2=source char -> Z if it's '#' or 'X' -------------
IS_WALLCHAR:
        cmp.b   #'#',d2
        beq     .yes
        cmp.b   #'X',d2
.yes:
        rts

; ---- IS_BORDER: d3=row,d4=col (source-relative) -> d2=1 if that cell
; sits on the outer border ring, else d2=0. Only used internally by
; MZ_NEIGHBOR_MASK (deliberately separate registers from d0/d1 so it
; never disturbs the caller's current-cell row/col). -------------------
IS_BORDER:
        tst.b   d3
        beq     .yes
        cmp.b   #MAZE_ROWS-1,d3
        beq     .yes
        tst.b   d4
        beq     .yes
        cmp.b   #SCR_COLS-1,d4
        beq     .yes
        moveq   #0,d2
        rts
.yes:
        moveq   #1,d2
        rts

; ---- MZ_SET_EXPOSED: d2 = bit to OR into MZ_MASK ----------------------
MZ_SET_EXPOSED:
        or.b    d2,MZ_MASK
        rts

; ---- MZ_PASS1_EXPOSED: fill EXP_BUF with one exposed-mask byte per
; maze cell. Non-wall cells are stored as "fully exposed" - they are
; never consulted as a wall neighbour. ---------------------------------
MZ_PASS1_EXPOSED:
        movem.l d0-d2/a0-a1,-(sp)
        lea     MAZE_SRC.l,a0
        lea     EXP_BUF.l,a1
        moveq   #0,d0                   ; row
.rowloop:
        moveq   #0,d1                   ; col
.colloop:
        move.b  (a0),d2
        bsr     IS_WALLCHAR
        beq     .wall
        move.b  #%00001111,d2           ; open cell
        bra     .store
.wall:
        bsr     MZ_NEIGHBOR_MASK        ; -> d2 = exposed mask (a0 preserved)
.store:
        move.b  d2,(a1)+
        addq.l  #1,a0
        addq.b  #1,d1
        cmp.b   #SCR_COLS,d1
        bne     .colloop
        addq.b  #1,d0
        cmp.b   #MAZE_ROWS,d0
        bne     .rowloop
        movem.l (sp)+,d0-d2/a0-a1
        rts

; ---- MZ_NEIGHBOR_MASK: d0=row,d1=col (source-relative), a0=ptr into
; MAZE_SRC at (row,col) -> d2 = (Up<<3)|(Down<<2)|(Left<<1)|Right where
; a set bit means that side is EXPOSED (a line must be drawn on that
; face). A side counts as exposed when the neighbour is open space,
; off-screen, or belongs to the other structure (border vs interior).
; Preserves d0/d1/a0. ---------------------------------------------------
MZ_NEIGHBOR_MASK:
        movem.l d3-d5,-(sp)
        clr.b   MZ_MASK
        move.b  d0,d3
        move.b  d1,d4
        bsr     IS_BORDER
        move.b  d2,MZ_CURBORDER

        ; ---- up ----
        tst.b   d0
        beq     .up_exp                 ; off-screen above
        move.b  -SCR_COLS(a0),d2
        bsr     IS_WALLCHAR
        bne     .up_exp                 ; open space above
        move.b  d0,d3
        subq.b  #1,d3
        move.b  d1,d4
        bsr     IS_BORDER
        cmp.b   MZ_CURBORDER,d2
        beq     .up_end                 ; same structure -> fused, no line
.up_exp:
        move.b  #SIDE_U,d2
        bsr     MZ_SET_EXPOSED
.up_end:

        ; ---- down ----
        cmp.b   #MAZE_ROWS-1,d0
        beq     .dn_exp
        move.b  SCR_COLS(a0),d2
        bsr     IS_WALLCHAR
        bne     .dn_exp
        move.b  d0,d3
        addq.b  #1,d3
        move.b  d1,d4
        bsr     IS_BORDER
        cmp.b   MZ_CURBORDER,d2
        beq     .dn_end
.dn_exp:
        move.b  #SIDE_D,d2
        bsr     MZ_SET_EXPOSED
.dn_end:

        ; ---- left ----
        tst.b   d1
        beq     .lf_exp
        move.b  -1(a0),d2
        bsr     IS_WALLCHAR
        bne     .lf_exp
        move.b  d0,d3
        move.b  d1,d4
        subq.b  #1,d4
        bsr     IS_BORDER
        cmp.b   MZ_CURBORDER,d2
        beq     .lf_end
.lf_exp:
        move.b  #SIDE_L,d2
        bsr     MZ_SET_EXPOSED
.lf_end:

        ; ---- right ----
        cmp.b   #SCR_COLS-1,d1
        beq     .rt_exp
        move.b  1(a0),d2
        bsr     IS_WALLCHAR
        bne     .rt_exp
        move.b  d0,d3
        move.b  d1,d4
        addq.b  #1,d4
        bsr     IS_BORDER
        cmp.b   MZ_CURBORDER,d2
        beq     .rt_end
.rt_exp:
        move.b  #SIDE_R,d2
        bsr     MZ_SET_EXPOSED
.rt_end:
        move.b  MZ_MASK,d2
        movem.l (sp)+,d3-d5
        rts

; ============================================================
; MZ_CALC_STUBS: pick the outline glyph for the wall cell the main loop
; is on. a0 = MAZE_SRC pointer, a1 = MAZE_STATE dest pointer, d0/d1 =
; row/col. Returns the glyph in d2; a0, a1, d0, d1 are preserved.
;
; A stub toward a neighbour is needed when the outline actually runs
; from this cell into that one:
;   * both cells expose the same face (the line runs straight along it)
;   * or an open diagonal is wedged between two same-structure walls,
;     which is where the outline turns a reflex corner - that turn
;     lives in THIS cell, so it gets stubs toward both of them.
; ============================================================
MZ_CALC_STUBS:
        movem.l d3-d5/a2,-(sp)
        clr.b   MZ_MASK
        lea     EXP_OFFSET(a1),a2       ; a2 -> EXP_BUF entry for this cell

        ; ---------------- left stub ----------------
        ; (checks the LEFT neighbour's exposure - offset -1, not -SCR_COLS -
        ; found via a real visual bug: mixed up with the up/down neighbour
        ; offset used by the up/down stub sections below, which broke the
        ; top/bottom border lines right above/below the maze's open blocks)
        move.b  (a2),d2
        and.b   #SIDE_L,d2
        bne     .l_end                  ; left is not a same-structure wall
        move.b  (a2),d2
        and.b   #SIDE_U,d2
        beq     .l_tryd
        move.b  -1(a2),d2
        and.b   #SIDE_U,d2
        bne     .l_set
.l_tryd:
        move.b  (a2),d2
        and.b   #SIDE_D,d2
        beq     .l_end
        move.b  -1(a2),d2
        and.b   #SIDE_D,d2
        beq     .l_end
.l_set:
        move.b  #SIDE_L,d2
        bsr     MZ_SET_EXPOSED
.l_end:

        ; ---------------- right stub ----------------
        move.b  (a2),d2
        and.b   #SIDE_R,d2
        bne     .r_end
        move.b  (a2),d2
        and.b   #SIDE_U,d2
        beq     .r_tryd
        move.b  1(a2),d2
        and.b   #SIDE_U,d2
        bne     .r_set
.r_tryd:
        move.b  (a2),d2
        and.b   #SIDE_D,d2
        beq     .r_end
        move.b  1(a2),d2
        and.b   #SIDE_D,d2
        beq     .r_end
.r_set:
        move.b  #SIDE_R,d2
        bsr     MZ_SET_EXPOSED
.r_end:

        ; ---------------- up stub ----------------
        move.b  (a2),d2
        and.b   #SIDE_U,d2
        bne     .u_end
        move.b  (a2),d2
        and.b   #SIDE_L,d2
        beq     .u_tryr
        move.b  -SCR_COLS(a2),d2
        and.b   #SIDE_L,d2
        bne     .u_set
.u_tryr:
        move.b  (a2),d2
        and.b   #SIDE_R,d2
        beq     .u_end
        move.b  -SCR_COLS(a2),d2
        and.b   #SIDE_R,d2
        beq     .u_end
.u_set:
        move.b  #SIDE_U,d2
        bsr     MZ_SET_EXPOSED
.u_end:

        ; ---------------- down stub ----------------
        move.b  (a2),d2
        and.b   #SIDE_D,d2
        bne     .d_end
        move.b  (a2),d2
        and.b   #SIDE_L,d2
        beq     .d_tryr
        move.b  SCR_COLS(a2),d2
        and.b   #SIDE_L,d2
        bne     .d_set
.d_tryr:
        move.b  (a2),d2
        and.b   #SIDE_R,d2
        beq     .d_end
        move.b  SCR_COLS(a2),d2
        and.b   #SIDE_R,d2
        beq     .d_end
.d_set:
        move.b  #SIDE_D,d2
        bsr     MZ_SET_EXPOSED
.d_end:

        ; ------------- reflex corners (open diagonals) -------------
        ; Only reached when both orthogonal neighbours are same-structure
        ; walls, which guarantees the diagonal is on-screen too.
        move.b  (a2),d2
        and.b   #SIDE_D|SIDE_R,d2
        bne     .dr_end
        move.b  (SCR_COLS+1)(a0),d2
        bsr     IS_WALLCHAR
        beq     .dr_end
        move.b  #SIDE_D|SIDE_R,d2
        bsr     MZ_SET_EXPOSED
.dr_end:
        move.b  (a2),d2
        and.b   #SIDE_D|SIDE_L,d2
        bne     .dl_end
        move.b  (SCR_COLS-1)(a0),d2
        bsr     IS_WALLCHAR
        beq     .dl_end
        move.b  #SIDE_D|SIDE_L,d2
        bsr     MZ_SET_EXPOSED
.dl_end:
        move.b  (a2),d2
        and.b   #SIDE_U|SIDE_R,d2
        bne     .ur_end
        move.b  (-SCR_COLS+1)(a0),d2
        bsr     IS_WALLCHAR
        beq     .ur_end
        move.b  #SIDE_U|SIDE_R,d2
        bsr     MZ_SET_EXPOSED
.ur_end:
        move.b  (a2),d2
        and.b   #SIDE_U|SIDE_L,d2
        bne     .ul_end
        move.b  (-SCR_COLS-1)(a0),d2
        bsr     IS_WALLCHAR
        beq     .ul_end
        move.b  #SIDE_U|SIDE_L,d2
        bsr     MZ_SET_EXPOSED
.ul_end:

        ; ---------------- resolve the glyph ----------------
        move.b  MZ_MASK,d2
        tst.b   d2
        bne     .lookup
        ; no stubs: either a lone wall cell, or fully enclosed -> hollow
        move.b  (a2),d2
        and.b   #%00001111,d2
        beq     .hollow
        move.b  #T_WALL_DOT,d2
        bra     .done
.hollow:
        move.b  #T_WALL_HOLLOW,d2
        bra     .done
.lookup:
        lea     WALL_LUT.l,a2
        moveq   #0,d3
        move.b  MZ_MASK,d3
        move.b  0(a2,d3.w),d2
.done:
        movem.l (sp)+,d3-d5/a2
        rts

; ---- CHECK_WALKABLE: d2=tile code -> Z flag set if walkable ----------
CHECK_WALKABLE:
        cmp.b   #T_SPACE,d2
        beq     .yes
        cmp.b   #T_DOT,d2
        beq     .yes
        cmp.b   #T_PILL,d2
        beq     .yes
        cmp.b   #T_LETTER_O,d2          ; the cheat letter is walkable/
.yes:                                    ; edible; F/N/Y stay solid
        rts

; ---- MAZE_PTR: d0=row,d1=col (absolute screen row) -> a1 = ptr into
; MAZE_STATE. Preserves d0/d1. -----------------------------------------
MAZE_PTR:
        movem.l d3,-(sp)
        lea     MAZE_STATE.l,a1
        moveq   #0,d3
        move.b  d0,d3
        mulu.w  #SCR_COLS,d3
        adda.w  d3,a1
        moveq   #0,d3
        move.b  d1,d3
        adda.w  d3,a1
        movem.l (sp)+,d3
        rts

; ---- CELL_WALKABLE: d0=row,d1=col -> Z flag set if that cell is
; walkable. (Tunnel-row wraparound is handled by the caller, same as
; the MSX version - see pacman.asm's COMPUTE_TARGET when it's ported.)
CELL_WALKABLE:
        bsr     MAZE_PTR
        move.b  (a1),d2
        bra     CHECK_WALKABLE

; ---- EAT_CELL: d0=row,d1=col -> d2 = tile that was there (T_DOT/T_PILL/
; T_SPACE); if it was a dot or pill, clears it in MAZE_STATE+screen and
; decrements DOTS_LEFT. a1 is left pointing at the eaten cell in
; MAZE_STATE (CHEAT_TRIGGER relies on this, matching the MSX version). -
EAT_CELL:
        bsr     MAZE_PTR
        move.b  (a1),d2
        cmp.b   #T_DOT,d2
        beq     .hit
        cmp.b   #T_PILL,d2
        beq     .hit
        rts                              ; nothing to eat
.hit:
        move.b  #T_SPACE,(a1)
        movem.l d0-d2,-(sp)
        move.b  #T_SPACE,d2
        bsr     PUT_TILE
        movem.l (sp)+,d0-d2
        subq.w  #1,DOTS_LEFT
        rts

; ---- CHEAT_TRIGGER: d0=row,d1=col of the just-eaten 'O', a1=ptr to
; that cell (as left by EAT_CELL) -> clears the dots on that half of
; the screen (left half if col<20, right half if col>=20, leaving
; exactly one dot behind on the right), decrements DOTS_LEFT to match,
; and awards half of the cleared dots' points. Also clears the 'O'
; cell itself so the trick can't be re-triggered by walking back over it.
CHEAT_TRIGGER:
        move.b  #T_SPACE,(a1)
        movem.l d0-d2,-(sp)
        move.b  #T_SPACE,d2
        bsr     PUT_TILE
        movem.l (sp)+,d0-d2

        cmp.b   #20,d1
        blt     CHEAT_CLEAR_LEFT
        bra     CHEAT_CLEAR_RIGHT

; ---- CHEAT_CLEAR_LEFT: clears every dot in columns 0..19 -------------
CHEAT_CLEAR_LEFT:
        movem.l d0-d4,-(sp)
        move.w  #0,CC_COUNT
        move.b  #MAZE_TOP,CC_ROW
.rowloop:
        moveq   #0,d4
        move.b  d4,CC_COL
.colloop:
        move.b  CC_ROW,d0
        move.b  CC_COL,d1
        bsr     MAZE_PTR
        move.b  (a1),d2
        cmp.b   #T_DOT,d2
        bne     .next
        move.b  #T_SPACE,(a1)
        move.b  #T_SPACE,d2
        bsr     PUT_TILE
        addq.w  #1,CC_COUNT
.next:
        move.b  CC_COL,d4
        addq.b  #1,d4
        move.b  d4,CC_COL
        cmp.b   #20,d4
        bne     .colloop
        move.b  CC_ROW,d3
        addq.b  #1,d3
        move.b  d3,CC_ROW
        cmp.b   #MAZE_TOP+MAZE_ROWS,d3
        bne     .rowloop
        movem.l (sp)+,d0-d4
        bra     CHEAT_AWARD

; ---- CHEAT_CLEAR_RIGHT: clears every dot in columns 20..39, except
; the first one found (which is left behind) -------------------------
CHEAT_CLEAR_RIGHT:
        movem.l d0-d4,-(sp)
        move.w  #0,CC_COUNT
        clr.b   CC_SKIPPED
        move.b  #MAZE_TOP,CC_ROW
.rowloop:
        move.b  #20,d4
        move.b  d4,CC_COL
.colloop:
        move.b  CC_ROW,d0
        move.b  CC_COL,d1
        bsr     MAZE_PTR
        move.b  (a1),d2
        cmp.b   #T_DOT,d2
        bne     .next
        tst.b   CC_SKIPPED
        bne     .clear
        move.b  #1,CC_SKIPPED
        bra     .next                    ; leave this one dot behind
.clear:
        move.b  #T_SPACE,(a1)
        move.b  #T_SPACE,d2
        bsr     PUT_TILE
        addq.w  #1,CC_COUNT
.next:
        move.b  CC_COL,d4
        addq.b  #1,d4
        move.b  d4,CC_COL
        cmp.b   #SCR_COLS,d4
        bne     .colloop
        move.b  CC_ROW,d3
        addq.b  #1,d3
        move.b  d3,CC_ROW
        cmp.b   #MAZE_TOP+MAZE_ROWS,d3
        bne     .rowloop
        movem.l (sp)+,d0-d4
        ; fall through to CHEAT_AWARD

; ---- CHEAT_AWARD: DOTS_LEFT -= CC_COUNT; score += CC_COUNT/2 ---------
; (ADD_SCORE_BCD is defined in score.asm, ported later - convention:
; d0.w = 2-digit packed BCD value to add to the score)
CHEAT_AWARD:
        move.w  DOTS_LEFT,d0
        sub.w   CC_COUNT,d0
        move.w  d0,DOTS_LEFT

        move.w  CC_COUNT,d0
        lsr.w   #1,d0                   ; d0 = CC_COUNT/2
        tst.w   d0
        beq     .none

        moveq   #0,d2
.tens:
        cmp.w   #10,d0
        blt     .done
        sub.w   #10,d0
        addq.b  #1,d2
        bra     .tens
.done:
        lsl.b   #4,d2
        or.b    d0,d2                   ; d2 = tens<<4 | units (packed BCD)
        moveq   #0,d0
        move.b  d2,d0
        bsr     ADD_SCORE_BCD
.none:
        rts
