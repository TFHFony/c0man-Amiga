# C0MAN (Amiga)

A native Amiga port of [C0MAN](https://github.com/TFHFony/c0man), a
Pac-Man-style game originally written for unexpanded MSX1. Same maze,
same green-on-black look, same simple bleeps — just running on 68000
silicon instead of a Z80.

▶ **[Play it online](https://www.file-hunter.com/AMIGA/#c0man)** | **[Download](https://github.com/TFHFony/c0man-Amiga/blob/master/build/c0man-amiga.adf)**

The whole thing ships as a single **880KB floppy image that boots
itself**. There's no AmigaDOS on the disk at all — no filesystem, no
Workbench, no root block. It's a hand-written boot sector that talks
directly to `trackdisk.device` to load the rest of the game off raw
sectors, the same way most original Amiga floppy games booted. Drop
`c0man-amiga.adf` into any Amiga (or emulator) and it just runs.

## Screenshots

| Maze | Ghosts loose | Name entry |
|---|---|---|
| ![Maze](docs/screenshots/maze-fony.png) | ![Ghosts](docs/screenshots/maze-ghosts.png)

## The short version of how this happened

This is a straight sequel to the [MSX original](https://github.com/TFHFony/c0man):
same human/AI pair (Arnaud de Klerk & Claude), same "how far can we get
in a session or two" spirit. The MSX game's renderer already worked in
an 8x8 tile grid, 40 columns wide — and Amiga low-res is 320 pixels
wide, which is exactly 40 bytes per scanline in one bitplane. That
happy coincidence meant every tile maps to one byte per row with zero
bit-shifting, so the maze, HUD, and font code ported almost
mechanically. The ghost AI, scoring, and state machine are pure Z80
logic with no hardware dependency, so those translated close to
line-by-line into 68000 assembly too.

The actual new work was the hardware layer, and it fought back a
little:

- **The bootblock.** Getting the Kickstart ROM to even look at the
  disk means the first 1024 bytes have to be tagged `"DOS"`, checksum
  to exactly `0xFFFFFFFF` as 256 big-endian longwords, and be entered
  as fully position-independent code — none of which has anything to
  do with AmigaDOS actually being present. That check happens before
  any filesystem driver exists; it's just the ROM deciding whether a
  disk is worth executing. The rest of the floppy has no directory
  structure whatsoever, which is what makes this a genuine non-DOS
  disk despite the four bytes that say otherwise.
- **A vanishing bitplane pointer.** Unlike the MSX's VDP, Agnus does
  *not* re-fetch the bitplane base address on its own every frame — it
  needs a tiny Copper list to reload `BPL1PT` each vblank, or the
  display slowly scans off into unrelated memory. Very obvious once it
  started happening live in the emulator.
- **Joystick input turned out to be a dead end.** Port reads never
  produced anything, on the emulator or on a real joystick at a real
  keyboard. Rather than keep chasing it, the game was switched over to
  reading the actual Amiga keyboard — cursor keys plus space — straight
  off CIA-A's serial port, including the >=85us handshake pulse the
  keyboard controller expects between bytes. Turns out the keyboard
  controller also keeps its own internal 10-key buffer that drip-feeds
  one byte per handshake, independent of the CIA, which is why the
  first working version still leaked stray keystrokes across screen
  transitions until that buffer got explicitly flushed too.

Everything else — dot/pill eating, tunnel wraparound, frightened/eaten
ghost states, BCD scoring via the 68000's `ABCD` instruction, the FONY
intro, the high-score table with direct A-Z name typing — is a
faithful, same-behavior port of the MSX version.

## Running it

Grab [FS-UAE](https://fs-uae.net/) (or any other Amiga emulator) and
your own legally-obtained Kickstart ROM (1.3 was the primary target;
1.2 was spot-checked). Point floppy drive 0 at `build/c0man-amiga.adf`
and boot an emulated A500. On real hardware, write the `.adf` to a
blank 3.5" DD floppy with your imaging tool of choice and boot it on
any Amiga with a floppy drive — no hard drive, no Workbench, no
particular AmigaDOS version required.

## Building

Requires [vasm](http://sun.hasenbraten.de/vasm/) (`vasmm68k_mot`,
Motorola syntax). From the project root:

```powershell
powershell -File build.ps1
```

This assembles `src/bootblock.asm` and `src/main.asm`, patches the
Amiga bootblock checksum, and packs both into a raw 880KB non-DOS
floppy image at `build/c0man-amiga.adf`.

## Controls

Cursor keys to move, Space to start / confirm / fire.

## Credits

Same pairing as the MSX original: **Arnaud de Klerk** and **Claude**
(Anthropic). Ported, not redesigned — if something looks rough, it
probably looked exactly that rough on the MSX too.

https://www.arnauddeklerk.com
https://www.file-hunter.com
