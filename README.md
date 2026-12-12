# Connect Four for Apple-1 Pico

A text-mode Connect Four game written in 6502 assembly for the Apple-1 PIA keyboard and display. It uses only standard NMOS 6502 instructions. The default load and run address is `$1000`, clear of WozMon's `$0200` input buffer.

## Build

Requires cc65 (`ca65` and `ld65`) and Python 3.

```sh
make
```

The default `ORIGIN` is `0x1000`. This creates `build/connect4.bin` and `build/connect4.wozmon`. The latter is an ASCII WozMon input file that deposits the program and runs it at the configured origin. In the emulator, enter its contents (or load/paste the file if the emulator supports typing a file).

Choose another origin with `make ORIGIN=0x1200`. The output stays in `build/`; the binary and loader are regenerated when the origin changes. Keep the image within available RAM and clear of emulator I/O and ROM regions; `$1000` is the recommended default for this game.

At startup, choose `1` for one player against the computer or `2` for two human players. For a computer game, select Easy, Normal, or Hard. The computer searches 2, 3, or 4 plies ahead, respectively, using minimax; it checks for wins and losses through that search and prefers central columns to break ties. Hard can take longer to choose a move.

On a turn, press `1` through `7` to drop a piece into that column. `Q` exits to WozMon. The display redraws after each move; four in a row ends the game and returns to WozMon after showing `GAME OVER` once.

The Apple-1 display is uppercase-only. Rows are rendered from top to bottom; `.` is empty, `X` and `O` are the players.
