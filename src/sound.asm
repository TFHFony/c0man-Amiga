; ============================================================
; C0MAN (Amiga) -- sound.asm
; Minimal one-shot Paula bleeps (audio channel 0 only): dot, pill,
; ghost-eat, life-lost, game-over. Non-blocking - SOUND_UPDATE is
; called once per frame regardless of game state and silences the
; channel when the current bleep's duration runs out (same reasoning
; as the MSX version: otherwise e.g. the death jingle would drone on).
;
; Ports the MSX PSG version's *design* (5 short table-driven bleeps,
; same relative pitch/duration/volume shape) onto Paula's sample-based
; tone generation - Paula needs an actual waveform to loop instead of
; a dedicated tone register, so BLEEP_WAVE is a tiny one-cycle square
; wave and AUD0PER controls its repeat rate (lower period = higher
; pitch, same relationship as the MSX PSG's period register).
; ============================================================

BLEEP_WAVE:
        dc.b    $40,$40,$40,$40,$C0,$C0,$C0,$C0
        even
BLEEP_WAVE_LEN EQU (*-BLEEP_WAVE)/2      ; length in words, for AUD0LEN

; each entry: period(word), duration(word, frames), volume(word, 0-64)
SOUND_TBL:
        dc.w    480,4,32        ; SND_DOT
        dc.w    240,8,40        ; SND_PILL
        dc.w    120,10,48       ; SND_GHOST
        dc.w    1600,20,48      ; SND_LIFE
        dc.w    1920,40,48      ; SND_GAMEOVER

SOUND_INIT:
        move.l  #BLEEP_WAVE,AUD0LCH
        move.w  #BLEEP_WAVE_LEN,AUD0LEN
        clr.w   SND_TIMER
        rts

; ---- SOUND_PLAY: d2 = SND_xxx id -------------------------------------
SOUND_PLAY:
        movem.l d0/d3-d4/a0,-(sp)
        moveq   #0,d0
        move.b  d2,d0
        mulu.w  #6,d0                    ; 3 words (6 bytes) per entry
        lea     SOUND_TBL.l,a0
        adda.w  d0,a0

        move.w  (a0)+,d3                 ; period
        move.w  (a0)+,d4                 ; duration
        move.w  d4,SND_TIMER
        move.w  (a0)+,d4                 ; volume
        move.w  d4,SND_VOL

        move.w  d3,AUD0PER
        move.w  d4,AUD0VOL
        move.w  #$8001,DMACON            ; SET mode, enable AUD0 DMA
        movem.l (sp)+,d0/d3-d4/a0
        rts

; ---- SOUND_UPDATE: call once per frame -------------------------------
SOUND_UPDATE:
        move.w  SND_TIMER,d2
        tst.w   d2
        beq     .ret
        subq.w  #1,d2
        move.w  d2,SND_TIMER
        tst.w   d2
        bne     .ret
        move.w  #$0001,DMACON            ; CLEAR mode, silence AUD0
.ret:
        rts
