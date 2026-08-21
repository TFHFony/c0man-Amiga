; ============================================================
; C0MAN (Amiga) -- main.asm
; Entry point (jumped to by the bootblock's hand-off - see
; bootblock.asm / project memory "amiga-bootblock-facts"), boot
; init, and the VBlank-driven game-state dispatch loop. Mechanical
; port of the MSX version's main.asm, minus the MSX ROM header
; (replaced by our own boot mechanism).
; ============================================================

        include "equ.asm"

        org     $8000

PayloadStart:
        bsr     TAKE_OVER_DISPLAY
        bsr     SOUND_INIT
        bsr     HISCORE_INIT
        bsr     INIT_KEYBOARD

        move.b  #GS_INTRO,GAME_STATE
        bsr     INTRO_INIT

; ---- MAIN_LOOP: one iteration per VBlank -----------------------------
MAIN_LOOP:
        bsr     WAIT_VBLANK
        bsr     SOUND_UPDATE             ; every frame regardless of game
                                          ; state, so a bleep's duration
                                          ; timer always runs down
        bsr     POLL_KEYBOARD            ; likewise - must run every
                                          ; frame or the keyboard stops
                                          ; sending more keys (handshake)
        move.b  GAME_STATE,d2

        cmp.b   #GS_INTRO,d2
        bne     .ml1
        bsr     INTRO_UPDATE
        bra     MAIN_LOOP
.ml1:
        cmp.b   #GS_TITLE,d2
        bne     .ml2
        bsr     TITLE_UPDATE
        bra     MAIN_LOOP
.ml2:
        cmp.b   #GS_PLAYING,d2
        bne     .ml2b
        bsr     PLAYING_UPDATE
        bra     MAIN_LOOP
.ml2b:
        cmp.b   #GS_LEVELINTRO,d2
        bne     .ml3
        bsr     LEVELINTRO_UPDATE
        bra     MAIN_LOOP
.ml3:
        cmp.b   #GS_DYING,d2
        bne     .ml4
        bsr     DYING_UPDATE
        bra     MAIN_LOOP
.ml4:
        cmp.b   #GS_GAMEOVER,d2
        bne     .ml5
        bsr     GAMEOVER_UPDATE
        bra     MAIN_LOOP
.ml5:
        cmp.b   #GS_HISCORE,d2
        bne     MAIN_LOOP
        bsr     HISCORE_ENTRY_UPDATE
        bra     MAIN_LOOP

; ============================================================
; GS_PLAYING
; ============================================================
PLAYING_UPDATE:
        bsr     PAC_UPDATE
        bsr     PAC_DRAW
        bsr     FRIGHT_TICK
        bsr     GHOST_UPDATE_ALL

        move.b  GAME_STATE,d2
        cmp.b   #GS_PLAYING,d2
        bne     .ret                     ; a life was lost this frame

        move.w  DOTS_LEFT,d2
        tst.w   d2
        bne     .ret

        bsr     NEXT_LEVEL
        move.b  #GS_LEVELINTRO,GAME_STATE
        bra     LEVELINTRO_INIT
.ret:
        rts

; ---- LEVEL_START: fresh maze + reset actors + full HUD redraw --------
LEVEL_START:
        bsr     MAZE_INIT
        bsr     PAC_RESET
        bsr     GHOST_INIT
        bsr     HUD_INIT
        bsr     DRAW_SCORE
        bsr     DRAW_HIGHSCORE
        bsr     DRAW_LEVEL
        bsr     DRAW_LIVES
        bsr     GHOST_DRAW_ALL
        bra     PAC_DRAW

; ============================================================
; GS_LEVELINTRO - brief "LEVEL XX" screen shown between levels
; ============================================================
LEVELINTRO_TEXT: dc.b "LEVEL ",0
                 even

LEVELINTRO_INIT:
        movem.l d0-d3/a0,-(sp)
        bsr     CLEAR_SCREEN
        moveq   #11,d0
        moveq   #16,d1
        lea     LEVELINTRO_TEXT.l,a0
        bsr     PRINT_AT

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
        move.b  d3,TXT_BUF+0
        add.b   #'0',d2
        move.b  d2,TXT_BUF+1
        clr.b   TXT_BUF+2
        moveq   #11,d0
        moveq   #22,d1
        lea     TXT_BUF.l,a0
        bsr     PRINT_AT

        move.b  #90,DYING_TIMER
        movem.l (sp)+,d0-d3/a0
        rts

LEVELINTRO_UPDATE:
        move.b  DYING_TIMER,d2
        subq.b  #1,d2
        move.b  d2,DYING_TIMER
        bne     .ret

        move.b  #GS_PLAYING,GAME_STATE
        bra     LEVEL_START
.ret:
        rts

; ============================================================
; GS_DYING - brief pause after the player is caught, then respawn
; ============================================================
DYING_UPDATE:
        move.b  DYING_TIMER,d2
        tst.b   d2
        bne     .tick
        move.b  #60,DYING_TIMER
        rts
.tick:
        subq.b  #1,d2
        move.b  d2,DYING_TIMER
        bne     .ret

        bsr     PAC_ERASE                ; wipe actors from their old
        bsr     GHOST_ERASE_ALL          ; spots BEFORE repositioning
        bsr     PAC_RESET
        bsr     GHOST_INIT
        bsr     GHOST_DRAW_ALL
        bsr     PAC_DRAW
        move.b  #GS_PLAYING,GAME_STATE
.ret:
        rts

; ============================================================
; GS_GAMEOVER
; ============================================================
GAMEOVER_TEXT: dc.b "GAME OVER",0
               even

GAMEOVER_UPDATE:
        move.b  DYING_TIMER,d2
        tst.b   d2
        bne     .tick
        move.b  #90,DYING_TIMER
        movem.l d0-d1/a0,-(sp)
        moveq   #MSG_ROW,d0
        moveq   #15,d1
        lea     GAMEOVER_TEXT.l,a0
        bsr     PRINT_AT
        movem.l (sp)+,d0-d1/a0
        rts
.tick:
        subq.b  #1,d2
        move.b  d2,DYING_TIMER
        bne     .ret

        bsr     HISCORE_QUALIFIES        ; -> d2
        tst.b   d2
        beq     .notqualify
        move.b  #GS_HISCORE,GAME_STATE
        bra     HISCORE_ENTRY_INIT
.notqualify:
        move.b  #GS_TITLE,GAME_STATE
        bra     TITLE_INIT
.ret:
        rts

; ============================================================
; module includes
; ============================================================
        include "screen.asm"
        include "charset.asm"
        include "maze.asm"
        include "input.asm"
        include "pacman.asm"
        include "ghosts.asm"
        include "score.asm"
        include "highscore.asm"
        include "sound.asm"
        include "intro.asm"
