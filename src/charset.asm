; ============================================================
; C0MAN (Amiga) -- charset.asm
; 8x8 glyph bitmaps, one 8-byte entry per tile code (see T_xxx in
; equ.asm), indexed directly (PUT_TILE does tile*8 to find the entry -
; no separate "load into VRAM" step needed like the MSX version, we
; just read these bytes straight into the bitplane).
;
; Pac-Man/ghost/pill/dot/wall-dot/wall-cap frames (codes 0-13) are
; ported byte-for-byte from the MSX src/charset.asm - same shapes.
;
; The box-drawing wall glyphs (16-26) don't exist on Amiga (the MSX
; version got those for free from the BIOS's built-in font at codes
; 16-27) so they're newly authored here, mechanically, using the same
; col3/row3 anchor the reused MSX wall-cap glyphs already use (a
; vertical line = column 3 set on every row, i.e. bit pattern
; %00010000; a horizontal line = row 3 set across all columns, i.e.
; %11111111) so everything connects edge-to-edge.
; ============================================================

CHARSET_DATA:
; --- 0: T_PAC_CLOSED ---
        dc.b    %00000000
        dc.b    %01110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01110000
        dc.b    %00000000

; --- 1: T_PAC_OPEN_R ---
        dc.b    %00000000
        dc.b    %00110000
        dc.b    %01001000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %01001000
        dc.b    %00110000
        dc.b    %00000000

; --- 2: T_PAC_OPEN_L ---
        dc.b    %00000000
        dc.b    %00110000
        dc.b    %01001000
        dc.b    %00000100
        dc.b    %00000100
        dc.b    %01001000
        dc.b    %00110000
        dc.b    %00000000

; --- 3: T_PAC_OPEN_U ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %01001000
        dc.b    %10000100
        dc.b    %10000100
        dc.b    %01001000
        dc.b    %00110000
        dc.b    %00000000

; --- 4: T_PAC_OPEN_D ---
        dc.b    %00000000
        dc.b    %00110000
        dc.b    %01001000
        dc.b    %10000100
        dc.b    %10000100
        dc.b    %01001000
        dc.b    %00000000
        dc.b    %00000000

; --- 5: T_GHOST_BODY ---
        dc.b    %01111000
        dc.b    %11111100
        dc.b    %10110100
        dc.b    %11111100
        dc.b    %11111100
        dc.b    %11111100
        dc.b    %11111100
        dc.b    %10110100

; --- 6: T_GHOST_SCARED ---
        dc.b    %01111000
        dc.b    %10000100
        dc.b    %11001100
        dc.b    %10000100
        dc.b    %10000100
        dc.b    %10000100
        dc.b    %10000100
        dc.b    %10110100

; --- 7: T_GHOST_EYES ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %01001000
        dc.b    %01001000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000

; --- 8: T_PILL ---
        dc.b    %00000000
        dc.b    %01111000
        dc.b    %11111100
        dc.b    %11111100
        dc.b    %11111100
        dc.b    %11111100
        dc.b    %01111000
        dc.b    %00000000

; --- 9: T_WALL_DOT ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %01111000
        dc.b    %01001000
        dc.b    %01001000
        dc.b    %01111000
        dc.b    %00000000
        dc.b    %00000000

; --- 10: T_WALL_CAP_R (stub=right only) ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00010000
        dc.b    %00011100
        dc.b    %00010000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000

; --- 11: T_WALL_CAP_L (stub=left only) ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00010000
        dc.b    %11110000
        dc.b    %00010000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000

; --- 12: T_WALL_CAP_D (stub=down only) ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %01110000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000

; --- 13: T_WALL_CAP_U (stub=up only) ---
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %01110000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000

; --- 14: T_DOT ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00110000
        dc.b    %00110000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000

; --- 15: T_SPACE (blank) ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000

; --- 16: T_WALL_V (vertical, full height, col3) ---
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000

; --- 17: T_WALL_H (horizontal, full width, row3) ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %11111111
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000

; --- 18: T_WALL_TL (top-left corner: down+right) ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00011111
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000

; --- 19: T_WALL_TR (top-right corner: down+left) ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %11110000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000

; --- 20: T_WALL_BL (bottom-left corner: up+right) ---
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00011111
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000

; --- 21: T_WALL_BR (bottom-right corner: up+left) ---
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %11110000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000

; --- 22: T_WALL_TEE_R (opening right: up+down+right) ---
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00011111
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000

; --- 23: T_WALL_TEE_L (opening left: up+down+left) ---
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %11110000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000

; --- 24: T_WALL_TEE_D (opening down: down+left+right) ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %11111111
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000

; --- 25: T_WALL_TEE_U (opening up: up+left+right) ---
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %11111111
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000

; --- 26: T_WALL_CROSS (four-way) ---
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %11111111
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000

; --- 27: T_WALL_BLOCK (heavier ghost-pen wall - hatched, distinct from
;     the plain solid block) ---
        dc.b    %11111111
        dc.b    %00000000
        dc.b    %11111111
        dc.b    %00000000
        dc.b    %11111111
        dc.b    %00000000
        dc.b    %11111111
        dc.b    %00000000

; --- 28: T_SOLID_BLOCK (fully filled) ---
        dc.b    %11111111
        dc.b    %11111111
        dc.b    %11111111
        dc.b    %11111111
        dc.b    %11111111
        dc.b    %11111111
        dc.b    %11111111
        dc.b    %11111111

; --- 29: T_WALL_HOLLOW (blank, same as space) ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000

; --- 30-33: decorative "FONY" logo letters embedded in the maze data
;     (see maze.asm MZ_LETTER) - simple blocky 5-wide glyphs, since
;     the MSX version got these free from its BIOS font and Amiga
;     doesn't have one. T_LETTER_O doubles as the secret cheat tile. ---
; --- 30: T_LETTER_F ---
        dc.b    %11111000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %11110000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %00000000

; --- 31: T_LETTER_O ---
        dc.b    %01110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01110000
        dc.b    %00000000

; --- 32: T_LETTER_N ---
        dc.b    %10001000
        dc.b    %11001000
        dc.b    %10101000
        dc.b    %10101000
        dc.b    %10011000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %00000000

; --- 33: T_LETTER_Y ---
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01010000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00000000

; ============================================================
; 34-69: alphanumeric font (digits '0'-'9' then uppercase 'A'-'Z'),
; simple blocky 5-wide glyphs, mechanically designed to the same
; col3/row3-ish visual weight as the rest of this charset. Used by
; PRINT_AT (screen.asm) via ASCII-to-tile offset arithmetic.
; ============================================================

; --- 34: '0' ---
        dc.b    %01110000
        dc.b    %10001000
        dc.b    %10011000
        dc.b    %10101000
        dc.b    %11001000
        dc.b    %10001000
        dc.b    %01110000
        dc.b    %00000000

; --- 35: '1' ---
        dc.b    %00100000
        dc.b    %01100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %01110000
        dc.b    %00000000

; --- 36: '2' ---
        dc.b    %01110000
        dc.b    %10001000
        dc.b    %00001000
        dc.b    %00110000
        dc.b    %01000000
        dc.b    %10000000
        dc.b    %11111000
        dc.b    %00000000

; --- 37: '3' ---
        dc.b    %01110000
        dc.b    %10001000
        dc.b    %00001000
        dc.b    %00110000
        dc.b    %00001000
        dc.b    %10001000
        dc.b    %01110000
        dc.b    %00000000

; --- 38: '4' ---
        dc.b    %00010000
        dc.b    %00110000
        dc.b    %01010000
        dc.b    %10010000
        dc.b    %11111000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00000000

; --- 39: '5' ---
        dc.b    %11111000
        dc.b    %10000000
        dc.b    %11110000
        dc.b    %00001000
        dc.b    %00001000
        dc.b    %10001000
        dc.b    %01110000
        dc.b    %00000000

; --- 40: '6' ---
        dc.b    %00110000
        dc.b    %01000000
        dc.b    %10000000
        dc.b    %11110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01110000
        dc.b    %00000000

; --- 41: '7' ---
        dc.b    %11111000
        dc.b    %00001000
        dc.b    %00010000
        dc.b    %00100000
        dc.b    %01000000
        dc.b    %01000000
        dc.b    %01000000
        dc.b    %00000000

; --- 42: '8' ---
        dc.b    %01110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01110000
        dc.b    %00000000

; --- 43: '9' ---
        dc.b    %01110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01111000
        dc.b    %00001000
        dc.b    %00010000
        dc.b    %01100000
        dc.b    %00000000

; --- 44: 'A' ---
        dc.b    %01110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %11111000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %00000000

; --- 45: 'B' ---
        dc.b    %11110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %11110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %11110000
        dc.b    %00000000

; --- 46: 'C' ---
        dc.b    %01111000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %01111000
        dc.b    %00000000

; --- 47: 'D' ---
        dc.b    %11100000
        dc.b    %10010000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10010000
        dc.b    %11100000
        dc.b    %00000000

; --- 48: 'E' ---
        dc.b    %11111000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %11110000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %11111000
        dc.b    %00000000

; --- 49: 'F' ---
        dc.b    %11111000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %11110000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %00000000

; --- 50: 'G' ---
        dc.b    %01111000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %10011000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01111000
        dc.b    %00000000

; --- 51: 'H' ---
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %11111000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %00000000

; --- 52: 'I' ---
        dc.b    %11111000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %11111000
        dc.b    %00000000

; --- 53: 'J' ---
        dc.b    %00111000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %00010000
        dc.b    %10010000
        dc.b    %01100000
        dc.b    %00000000

; --- 54: 'K' ---
        dc.b    %10001000
        dc.b    %10010000
        dc.b    %10100000
        dc.b    %11000000
        dc.b    %10100000
        dc.b    %10010000
        dc.b    %10001000
        dc.b    %00000000

; --- 55: 'L' ---
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %11111000
        dc.b    %00000000

; --- 56: 'M' ---
        dc.b    %10001000
        dc.b    %11011000
        dc.b    %10101000
        dc.b    %10101000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %00000000

; --- 57: 'N' ---
        dc.b    %10001000
        dc.b    %11001000
        dc.b    %10101000
        dc.b    %10101000
        dc.b    %10011000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %00000000

; --- 58: 'O' ---
        dc.b    %01110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01110000
        dc.b    %00000000

; --- 59: 'P' ---
        dc.b    %11110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %11110000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %00000000

; --- 60: 'Q' ---
        dc.b    %01110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10101000
        dc.b    %10010000
        dc.b    %01101000
        dc.b    %00000000

; --- 61: 'R' ---
        dc.b    %11110000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %11110000
        dc.b    %10100000
        dc.b    %10010000
        dc.b    %10001000
        dc.b    %00000000

; --- 62: 'S' ---
        dc.b    %01111000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %01110000
        dc.b    %00001000
        dc.b    %00001000
        dc.b    %11110000
        dc.b    %00000000

; --- 63: 'T' ---
        dc.b    %11111000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00000000

; --- 64: 'U' ---
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01110000
        dc.b    %00000000

; --- 65: 'V' ---
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01010000
        dc.b    %00100000
        dc.b    %00000000

; --- 66: 'W' ---
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %10101000
        dc.b    %10101000
        dc.b    %10101000
        dc.b    %01010000
        dc.b    %00000000

; --- 67: 'X' ---
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01010000
        dc.b    %00100000
        dc.b    %01010000
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %00000000

; --- 68: 'Y' ---
        dc.b    %10001000
        dc.b    %10001000
        dc.b    %01010000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00100000
        dc.b    %00000000

; --- 69: 'Z' ---
        dc.b    %11111000
        dc.b    %00010000
        dc.b    %00100000
        dc.b    %01000000
        dc.b    %10000000
        dc.b    %10000000
        dc.b    %11111000
        dc.b    %00000000

; --- 70: '-' ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %11111000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000

; --- 71: '&' ---
        dc.b    %01100000
        dc.b    %10010000
        dc.b    %10010000
        dc.b    %01100000
        dc.b    %10101000
        dc.b    %10010000
        dc.b    %01101000
        dc.b    %00000000

; --- 72: ':' ---
        dc.b    %00000000
        dc.b    %00110000
        dc.b    %00110000
        dc.b    %00000000
        dc.b    %00110000
        dc.b    %00110000
        dc.b    %00000000
        dc.b    %00000000

; --- 73: '_' (high-score name-entry blanks) ---
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %00000000
        dc.b    %11111000
        dc.b    %00000000
