# The computer of chapter 23 on other boards and screens

The book is written for the Tang Nano 20K and an HDMI monitor. This folder runs the same computer, with the same processor, monitor and Microsoft BASIC, on:

| `make` | Board | Screen | RAM | Tried on the real board |
|---|---|---|---|---|
| `make 9k` | Tang Nano 9K | HDMI monitor | 24 KB, 23807 bytes free in BASIC | yes |
| `make 9k-lcd` | Tang Nano 9K | Sipeed's 7-inch LCD (800 x 480) | 24 KB | yes |
| `make 20k` | Tang Nano 20K | HDMI monitor | 32 KB, as in the book | chapter 23 is; this build adds the two keyboard layouts and has not been loaded yet |
| `make 20k-lcd` | Tang Nano 20K | Sipeed's 4.3-inch LCD (480 x 272) | 32 KB | yes |
| `make 20k-lcd7` | Tang Nano 20K | Sipeed's 7-inch LCD (800 x 480) | 32 KB | yes |

The video that shows the 9K with its 7-inch screen and over HDMI: https://youtu.be/3gpWtbCEMbU

The circuits marked yes were tried on the board before their files were gathered here. Gathered here, they now share the files of `common/`: the 9K with HDMI gained the two keyboard layouts, and the 20K with an LCD the `no_rw_check` line. Everything was built again from this folder and passes the test benches, but these new builds have not all been loaded on a board yet. If one of them misbehaves on your board, please open an issue.

## If you follow the book with a 9K

Follow the book as it is: the ideas and the code are the same. What changes is the board.

- **Every chapter**: the pins. Take them from `tang-nano-9k/board.cst` for the `.cst` file of the chapter: the clock is pin 52, the buttons 3 and 4, the LEDs 10, 11, 13, 14, 15 and 16, the HDMI socket 68 to 75, the serial link 17 and 18, the keyboard 25. On the 9K a button reads 0 when it is pressed, the opposite of the 20K: put a `~` in front of it, as `tang-nano-9k/board.v` does.
- **Every chapter**: the chip. In the Makefile, `DEVICE = GW1NR-LV9QN88PC6/I5`, `FAMILY = GW1N-9C`, and `tangnano9k` for openFPGALoader. From chapter 5, `pll.v` needs `.DEVICE ("GW1N-9C")`, the line that places its divider, and the HDMI pairs go through `ELVDS_OBUF` instead of `TLVDS_OBUF` (see `tang-nano-9k/pll.v` and `board.v`).
- **From chapter 17**: the memory. The 9K's chip has 26 blocks of memory, where the 20K's has 46. Once the picture joins the processor, take `computer.v`, `ram.v` and `picture_ram.v` from `common/` and give the computer 24 KB of RAM, as `tang-nano-9k/board.v` does.

The memory fits because of one line, `(* no_rw_check *)` in `common/picture_ram.v`: without it, Yosys builds each memory of the picture twice. With it, the picture takes 5 blocks, the ROM 8, the keyboard's queue 1, and 12 are left for the RAM: 24 KB instead of 32. BASIC says `23807 BYTES FREE` instead of `31999`.

So far the finished computer (chapter 23) is what has been tried on a 9K. The earlier chapters on a 9K have not been, one by one.

## How it is built

Nothing is written twice. `make 9k` copies chapter 23 into `build/9k/`, lays over it the files of `common/`, then those of `tang-nano-9k/`, and builds there. Chapter 23 itself is never changed.

| Folder | What it holds |
|---|---|
| `common/` | What every board here shares: `computer.v` and `ram.v` with the size of the RAM as a parameter; `picture_ram.v` with `no_rw_check`; `typing.s` with two keyboard layouts; `lcd.v` (4.3-inch) and `lcd7.v` (7-inch) |
| `tang-nano-9k/` | The 9K with HDMI: `board.v`, `board.cst`, and `pll.v` for its chip |
| `tang-nano-9k-lcd/` | The 9K with the 7-inch LCD: `board.v`, `board.cst` |
| `tang-nano-20k-lcd/` | The 20K with an LCD, 4.3-inch or 7-inch: `board.v`, `board.cst` |

Every change is marked in the files, with a comment that begins with "Tang Nano 9K" or "Not in the book".

```
source ~/oss-cad-suite/environment
make 9k            # build/9k.fs
make flash-9k      # send it to the board
make keep-9k       # or write it into its permanent memory
make term          # talk to the computer from your computer: D000R starts the BASIC
make test          # the fifteen test benches of chapter 23, with the files of common/
```

The first `make` fetches Microsoft's BASIC once, as chapter 23 does.

## Wiring

**The keyboard's module** (the KAmod USB HID Extender of chapter 21, or a small CH9350 module like the one in the video), board unplugged while you wire:

| | Tang Nano 20K | Tang Nano 9K |
|---|---|---|
| Module's TXD | pin 42 | pin 25 (hole 5 of the row J5) |
| Module's 5VOUT | 5V | 5V (hole 18 of the row J6) |
| Module's GND | GND | GND (hole 23 of the row J6) |

The rows start at hole 1 on the side of the USB-C socket. Check what is printed on your board before you plug in the 5 V.

**The serial link** to your computer goes through the USB-C cable, on both boards.

**The LCDs** plug into the board's 40-pin connector, with the flat cable Sipeed sells with them. On both boards the LCD shares its pins with the HDMI socket: unplug the HDMI cable while an LCD circuit runs. On the 20K, pin 42 is both the keyboard's wire and the lowest wire of the LCD's red; it stays the keyboard's, and the red has its four upper wires.

## The keyboard: two layouts

The book's computer knows one layout. `common/typing.s` knows two, and the keyboard chooses:

- **Ctrl + U**: US layout. The computer starts with it.
- **Ctrl + P**: Portuguese layout, with AltGr.

Neither key gives a character. The choice is kept at `$02FF`, which the reset (S1) leaves alone. To add a layout of your own, copy `layout-us.s` from chapter 22 or 23 and give it a key of its own in `typing.s`.

## The screens

- **4.3-inch, 480 x 272** (`lcd.v`): our picture, 320 x 200, is stretched to fill the whole panel. The panel has no half pixels, so some letters look a little uneven. `WIDTH` and `HEIGHT` in `tang-nano-20k-lcd/board.v` change that (400 x 250 keeps the shape of the HDMI picture).
- **7-inch, 800 x 480** (`lcd7.v`): each of our pixels is 2 x 2 pixels of the panel, 640 x 400 with the border, between two black bars, as on the HDMI screen. `WIDTH=800 HEIGHT=480` fills the panel.

The timings come from Sipeed's examples (`sipeed/TangNano-20K-example` and `sipeed/TangNano-9K-example`), at our own 25.2 MHz clock.
