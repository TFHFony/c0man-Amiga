; ============================================================
; C0MAN (Amiga) -- equ.asm
; Custom chip / CIA hardware registers, exec.library LVOs,
; IOStdReq field offsets, RAM layout.
;
; All the low-level offsets below are verified against the Amiga RKM
; and a working reference bootblock -- see project memory
; "amiga-bootblock-facts" before changing any of these.
; ============================================================

; ---- custom chips ($DFF000 base) ----
CUSTOM      EQU     $DFF000
DMACONR     EQU     $DFF002         ; DMA control (read)
VPOSR       EQU     $DFF004         ; vertical position (read)
VHPOSR      EQU     $DFF006         ; vert/horiz position (read)
; JOY0DAT/JOY1DAT (unused): controls switched from joystick to real
; Amiga keyboard input (see input.asm) after joystick input proved
; impossible to get a reliable live test signal on, even from the
; user directly at the keyboard/joystick - left defined here only in
; case a joystick option gets added back later.
JOY0DAT     EQU     $DFF00A         ; joystick port 1 (read)
JOY1DAT     EQU     $DFF00C         ; joystick port 2 (read)
DSKPTH      EQU     $DFF020
DSKPTL      EQU     $DFF022
DSKLEN      EQU     $DFF024
INTENAR     EQU     $DFF01C         ; interrupt enable (read)
INTREQR     EQU     $DFF01E         ; interrupt request (read)
DDFSTRT     EQU     $DFF092
DDFSTOP     EQU     $DFF094
DMACON      EQU     $DFF096         ; DMA control (write, bit15=set/clr)
INTENA      EQU     $DFF09A         ; interrupt enable (write)
INTREQ      EQU     $DFF09C         ; interrupt request (write)
BPL1PTH     EQU     $DFF0E0
BPL1PTL     EQU     $DFF0E2
COP1LCH     EQU     $DFF080
COP1LCL     EQU     $DFF082
COPJMP1     EQU     $DFF088
BPLCON0     EQU     $DFF100
BPLCON1     EQU     $DFF102
BPL1MOD     EQU     $DFF108
BPL2MOD     EQU     $DFF10A
COLOR00     EQU     $DFF180
COLOR01     EQU     $DFF182
DIWSTRT     EQU     $DFF08E
DIWSTOP     EQU     $DFF090

; Paula audio channel 0 (used for our one-shot bleeps)
AUD0LCH     EQU     $DFF0A0
AUD0LCL     EQU     $DFF0A2
AUD0LEN     EQU     $DFF0A4
AUD0PER     EQU     $DFF0A6
AUD0VOL     EQU     $DFF0A8

; DMACON/INTENA/INTREQ bit numbers we use
DMAB_SETCLR EQU     15
DMAB_BPLEN  EQU     8               ; bitplane DMA enable
DMAB_DMAEN  EQU     9               ; master DMA enable
DMAB_COPEN  EQU     7               ; copper DMA enable
DMAB_AUD0   EQU     0               ; audio channel 0 DMA enable

; ---- CIA-A keyboard interface ($BFE001 base, odd addresses only;
; registers are spaced $100 apart since CIAA sits on the low byte of
; the 16-bit bus) - replaced joystick input entirely (see input.asm
; header note for why). Verified against the RKM's keyboard appendix
; and a real working example (github Sakura-IT/Amiga-programming-
; examples), not guessed - see project memory "amiga-bootblock-facts".
CIAAPRA     EQU     $BFE001
CIAASDR     EQU     $BFEC01         ; serial data register: raw keycode
                                     ; byte after 8 clocks in from the
                                     ; keyboard (needs NOT+shift, see
                                     ; input.asm POLL_KEYBOARD)
CIAAICR     EQU     $BFED01         ; interrupt control/status - bit3
                                     ; (SP) set when a new byte has
                                     ; arrived; reading this register
                                     ; clears the flags (read-to-clear)
CIAACRA     EQU     $BFEE01         ; control reg A - bit6 (SPMODE) 0=
                                     ; serial port is an input (normal),
                                     ; 1=output (used to pulse the
                                     ; handshake line low)
CIA_SPMODE  EQU     6
CIA_ICR_SP  EQU     3
CIA_ICR_SETCLR EQU  7               ; write bit7=1 to SET the bits below
                                     ; it instead of clearing them

; raw Amiga keyboard scancodes we care about (RKM Hardware Manual
; Appendix, "Type of Data Received" - a keydown sends this value, a
; keyup sends it with bit7 (handled separately, not part of these
; constants) set)
KEY_UP      EQU     $4C
KEY_DOWN    EQU     $4D
KEY_RIGHT   EQU     $4E
KEY_LEFT    EQU     $4F
KEY_SPACE   EQU     $40
KEY_BACKSPACE EQU   $41
KEY_ENTER   EQU     $44             ; used as an alt confirm on the
                                     ; name-entry screen (see input.asm
                                     ; READ_TYPED_LETTER) - A-Z keycodes
                                     ; are position-based, not alphabetic
                                     ; order, so they're a lookup table
                                     ; (RAWKEY_LETTER_TBL) rather than
                                     ; individual constants here; table
                                     ; cross-checked against two
                                     ; independent sources (the RKM's
                                     ; own worked 'B'=$35 example, and
                                     ; libretro-uae's amiga_rawkeys.c)

; ---- exec.library LVOs (jsr -N(a6), a6=ExecBase or an opened lib base) ----
_LVOOpenLibrary   EQU     -552
_LVOCloseLibrary  EQU     -414
_LVOOpenDevice    EQU     -444
_LVOCloseDevice   EQU     -450
_LVODoIO          EQU     -456
_LVOSendIO        EQU     -462
_LVOWaitIO        EQU     -474
_LVOAllocMem      EQU     -198
_LVOFreeMem       EQU     -210
_LVOForbid        EQU     -132
_LVOPermit        EQU     -138
_LVODisable       EQU     -120
_LVOEnable        EQU     -126
_LVOSuperState    EQU     -150
_LVOUserState     EQU     -156
_LVOAddIntServer  EQU     -168
_LVORemIntServer  EQU     -174

LIB_VERSION EQU     20              ; struct Library.lib_Version

; ---- IOStdReq field offsets (struct Message is 20 bytes, then IOStdReq) --
IO_DEVICE   EQU     20
IO_UNIT     EQU     24
IO_COMMAND  EQU     28
IO_FLAGS    EQU     30
IO_ERROR    EQU     31
IO_ACTUAL   EQU     32
IO_LENGTH   EQU     36
IO_DATA     EQU     40
IO_OFFSET   EQU     44

CMD_READ    EQU     2
CMD_WRITE   EQU     3
TD_MOTOR    EQU     9

; ---- our own disk layout ----
BOOTBLOCK_BYTES EQU 1024            ; 2 sectors, track 0
PAYLOAD_OFFSET  EQU 1024            ; byte offset of our payload on disk
SECTOR_SIZE     EQU 512

; ---- directions (mirrors the MSX DIR_xxx constants) ----
DIR_NONE    EQU     0
DIR_RIGHT   EQU     1
DIR_LEFT    EQU     2
DIR_UP      EQU     3
DIR_DOWN    EQU     4

; ---- screen layout (mirrors the MSX 40x24 tile grid) ----
SCR_COLS    EQU     40
SCR_ROWS    EQU     24
BPL_BYTES_PER_ROW EQU 40            ; 320px / 8 = 40 bytes, matches SCR_COLS
CELL_H      EQU     8               ; 8 scanlines per tile row -> 192px used of 256

; ---- fixed memory layout for the loaded payload ----
SCREEN_BUF  EQU     $20000          ; 40*192 = 7680 bytes, single bitplane,
                                     ; no double buffer (matches MSX's
                                     ; direct-to-VRAM redraw-changed-cells style)

MAZE_TOP    EQU     1               ; first maze row on screen (row 0 = HUD)
MAZE_ROWS   EQU     22              ; rows 1..22

MAZE_STATE  EQU     $22000          ; 40*24 = 960 bytes, 1 byte/cell tile
                                     ; code - the "logical" layer used for
                                     ; collision/eating, separate from the
                                     ; SCREEN_BUF bitmap (mirrors the MSX
                                     ; MAZE_STATE RAM mirror)
MAZE_SIZE   EQU     SCR_COLS*MAZE_ROWS
EXP_BUF     EQU     $22400          ; 22*40 = 880 bytes, one exposed-side
                                     ; mask byte per real maze cell (see
                                     ; maze.asm MZ_PASS1_EXPOSED)
EXP_OFFSET  EQU     EXP_BUF-(MAZE_STATE+(MAZE_TOP*SCR_COLS))

; ---- maze/gameplay RAM scratch ----
PAC_COL       EQU   $22800
PAC_ROW       EQU   $22801
PAC_START_COL EQU   $22802
PAC_START_ROW EQU   $22803
DOTS_LEFT     EQU   $22804          ; word
MZ_MASK       EQU   $22806
MZ_CURBORDER  EQU   $22807
CC_ROW        EQU   $22808
CC_COL        EQU   $22809
CC_COUNT      EQU   $2280A          ; word
CC_SKIPPED    EQU   $2280C

; ---- player ----
PAC_DIR       EQU   $2280D
PAC_NEXTDIR   EQU   $2280E
PAC_ANIM      EQU   $2280F
PAC_MOVETMR   EQU   $22810
PAC_MOVESPD   EQU   $22811
FRIGHT_TIMER  EQU   $22812          ; word - set/consumed by ghosts.asm,
                                     ; read by pacman.asm's speed-up check
GHOST_SPEED   EQU   $22814          ; frames-per-cell applied to ghosts on
                                     ; release/level start (score.asm, Phase 7,
                                     ; sets this; defaulted by test harnesses
                                     ; until then)
RNG_SEED      EQU   $22815          ; 8-bit LFSR seed (screen.asm RANDOM)

; ---- ghosts: 8 bytes each x 4 (mirrors the MSX GHOST_BASE layout) ----
; +0 col, +1 row, +2 dir, +3 state, +4 movetmr, +5 movespd, +6 pen-delay/
; fright timer (per-ghost), +7 unused
GHOST_BASE    EQU   $22820
GHOST_STRIDE  EQU   8
NUM_GHOSTS    EQU   4

GHST_PEN      EQU   0
GHST_CHASE    EQU   1
GHST_FRIGHT   EQU   2
GHST_EATEN    EQU   3

FRIGHT_FRAMES EQU   500              ; ~10 sec at 50Hz (PAL)

EAT_COMBO     EQU   $22850           ; ghost-eat streak index 0..3 (10/25/50/100)

; ---- ghost-AI scratch (GHOST_CHOOSE_DIR working set) ------------------
GC_TARGET_ROW EQU   $22851
GC_TARGET_COL EQU   $22852
GC_MODE       EQU   $22853           ; 1=minimize dist to target (chase/eaten),
                                     ; 0=maximize (fright)
GC_REVERSE    EQU   $22854           ; direction opposite of current
GC_EXCLFLAG   EQU   $22855
GC_CANDS      EQU   $22856           ; up to 4 valid directions found this scan
GC_CANDCOUNT  EQU   $2285A
GC_PREF_V     EQU   $2285B
GC_PREF_H     EQU   $2285C
GC_CHOSEN     EQU   $2285D
GC_CANDDIR_TMP EQU  $2285E

; ---- score / lives / level / HUD scratch ----
HUD_ROW       EQU   0
SCORE_BCD     EQU   $22860           ; 3 bytes packed BCD (6 digits)
LIVES         EQU   $22863
LEVEL         EQU   $22864
TXT_BUF       EQU   $22865           ; 16 bytes, shared scratch text buffer
                                     ; (largest user: HISCORE_DRAW_LIST's
                                     ; "10. NAME 123456",0 needs 15)

; ---- sound scratch (sound.asm) ----
SND_TIMER     EQU   $22876           ; word - frames remaining for the
                                     ; current bleep
SND_VOL       EQU   $22878           ; word

; ---- game state ----
MSG_ROW       EQU   23               ; bottom message/prompt row
GAME_STATE    EQU   $22880
DYING_TIMER   EQU   $22881           ; shared pause timer (DYING/GAMEOVER/
                                     ; LEVELINTRO are mutually exclusive
                                     ; in time)

GS_INTRO      EQU   0
GS_TITLE      EQU   1
GS_PLAYING    EQU  2
GS_DYING      EQU   3
GS_GAMEOVER   EQU   4
GS_HISCORE    EQU   5
GS_LEVELINTRO EQU   6

; ---- intro/title scratch ----
INTRO_ROW     EQU   $22882
INTRO_TIMER   EQU   $22883
INTRO_PHASE   EQU   $22884
TITLE_PREV_FIRE EQU $22885           ; edge-detection for TITLE_UPDATE

; ---- high-score table: 10 x (3 name + 3 BCD score) -------------------
HISCORE_TBL      EQU $22890         ; 60 bytes
HISCORE_ENTRIES  EQU 10
HISCORE_STRIDE   EQU 6
HINS_IDX      EQU   $228CC
HSHIFT_I      EQU   $228CD
HDL_IDX       EQU   $228CE

; ---- name entry: direct A-Z typing, same as the MSX version ----------
NAME_BUF      EQU   $228CF          ; 3 bytes, filled left to right
NAME_LEN      EQU   $228D2          ; how many of the 3 slots are filled

; ---- keyboard input state (input.asm) ----
KEY_UP_HELD    EQU  $228D5
KEY_DOWN_HELD  EQU  $228D6
KEY_LEFT_HELD  EQU  $228D7
KEY_RIGHT_HELD EQU  $228D8
KEY_SPACE_HELD EQU  $228D9
NEW_KEY_DOWN_CODE EQU $228DA        ; raw keycode of the most recent
                                     ; fresh key-DOWN this frame, or 0
                                     ; if none (READ_TYPED_LETTER) -
                                     ; separate from the KEY_*_HELD
                                     ; level-state flags above, which
                                     ; only cover the 5 gameplay keys

; ---- sound IDs (sound.asm, Phase 7, defines the real SOUND_PLAY) ----
SND_DOT       EQU   0
SND_PILL      EQU   1
SND_GHOST     EQU   2
SND_LIFE      EQU   3
SND_GAMEOVER  EQU   4

; side bits (shared by both exposure and stub masks)
SIDE_U      EQU     %00001000
SIDE_D      EQU     %00000100
SIDE_L      EQU     %00000010
SIDE_R      EQU     %00000001

; ---- tile codes (own compact 0-based scheme - Amiga has no "free" built-in
; font like the MSX BIOS's default charset, so every glyph incl. box-drawing
; lines and the space/blank tile is authored in charset.asm) ----
T_PAC_CLOSED  EQU 0
T_PAC_OPEN_R  EQU 1
T_PAC_OPEN_L  EQU 2
T_PAC_OPEN_U  EQU 3
T_PAC_OPEN_D  EQU 4
T_GHOST_BODY  EQU 5
T_GHOST_SCARED EQU 6
T_GHOST_EYES  EQU 7
T_PILL        EQU 8
T_WALL_DOT    EQU 9
T_WALL_CAP_R  EQU 10
T_WALL_CAP_L  EQU 11
T_WALL_CAP_D  EQU 12
T_WALL_CAP_U  EQU 13
T_DOT         EQU 14
T_SPACE       EQU 15
T_WALL_V      EQU 16
T_WALL_H      EQU 17
T_WALL_TL     EQU 18
T_WALL_TR     EQU 19
T_WALL_BL     EQU 20
T_WALL_BR     EQU 21
T_WALL_TEE_R  EQU 22
T_WALL_TEE_L  EQU 23
T_WALL_TEE_D  EQU 24
T_WALL_TEE_U  EQU 25
T_WALL_CROSS  EQU 26
T_WALL_BLOCK  EQU 27
T_SOLID_BLOCK EQU 28
T_WALL_HOLLOW EQU 29
T_LETTER_F    EQU 30           ; decorative "FONY" logo letters embedded
T_LETTER_O    EQU 31           ; in the maze itself (see maze.asm) - O is
T_LETTER_N    EQU 32           ; also the secret "cheat" tile: eating it
T_LETTER_Y    EQU 33           ; clears half the dots on one side

; ---- alphanumeric font (digits + uppercase), used by PRINT_AT for
; HUD/text rendering - Amiga has no free built-in font like the MSX
; BIOS did, so PRINT_AT translates ASCII bytes to these via simple
; offset arithmetic (see screen.asm). Lowercase + punctuation are
; added in Phase 8 when intro.asm/highscore.asm need them. ----
FONT_DIGIT_BASE EQU 34         ; '0'-'9' -> 34-43
FONT_UPPER_BASE EQU 44         ; 'A'-'Z' -> 44-69
T_PUNCT_DASH  EQU 70           ; '-' (intro.asm credits only need this
T_PUNCT_AMP   EQU 71           ; small set of punctuation on top of the
T_PUNCT_COLON EQU 72           ; digit/uppercase font - lowercase isn't
                                ; needed since credits are rendered in
                                ; uppercase, unlike the MSX version which
                                ; got mixed case free from its BIOS font)
T_PUNCT_UNDER EQU 73           ; '_' (high-score name-entry blanks)
NUM_TILES     EQU 74
