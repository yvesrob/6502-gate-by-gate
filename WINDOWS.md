# On Windows

I work on a Mac, and every circuit in this repository was built and loaded on my Mac. I have not run the chapters on Windows myself yet. What follows comes from the documentation of the tools and from viewers who did it on Windows: one of them built the whole computer of volume 1 there, so it can be done. If something here is wrong or missing, please open an issue.

Two things are different on Windows: the USB driver, and `make`, which the Windows version of the tools doesn't have.

## The tools

Download the Windows archive of the OSS CAD Suite: https://github.com/YosysHQ/oss-cad-suite-build/releases/latest

Unpack it into a folder whose path has no spaces, for example `C:\oss-cad-suite`. Then run `start.bat`, inside that folder: it opens a CMD window where the tools are ready, under the same names as on the Mac. In a CMD window you already have open, `call C:\oss-cad-suite\environment.bat` does the same. There is also `environment.ps1` for PowerShell, but a viewer on Windows 11 could not get it to work and went back to CMD.

The authors of the suite give one more piece of advice: for the best experience on Windows, run the Linux version of the suite inside WSL, the Linux that Windows can run. Everything then works as on Linux, `make` included. The board has to be passed from Windows to WSL first, and Microsoft explains how: https://learn.microsoft.com/en-us/windows/wsl/connect-usb

## The USB driver

openFPGALoader sends the circuit to the board over USB, and with the driver Windows installs by default it may not be able to. The usual fix is Zadig, a free program: https://zadig.akeo.ie

Plug in the board and start Zadig. If the board doesn't show up in the list, choose Options > List All Devices. Pick the board's debugger interface, the one used to load the circuit, and replace its driver with WinUSB. Leave its serial interface as it is: from chapter 19 on, our computer talks to yours through it.

## Without make

Each Makefile says exactly which commands to run, so you can type them yourself. Here are the four steps of chapter 1 for the circuit with one gate, typed inside the folder `01-box-of-gates`:

```
yosys -q -p "read_verilog gate.v; synth_gowin -top top -json gate.json"
nextpnr-himbaechel --json gate.json --write gate_pnr.json --device GW2AR-LV18QN88C8/I7 --vopt family=GW2A-18C --vopt cst=gate.cst --freq 27
gowin_pack -d GW2A-18C -o gate.fs gate_pnr.json
openFPGALoader -b tangnano20k gate.fs
```

For the six gates or the blinking LED, write `gates` or `blink` instead of `gate`, everywhere. To write the circuit into the board's permanent memory, as `make keep-gate` does, add `-f` to the last line: `openFPGALoader -b tangnano20k -f gate.fs`.

If `gowin_pack` stops with "failed to create process", run it through Python, with the same options. The same viewer on Windows 11 found this one:

```
python3 -m apycula.gowin_pack -d GW2A-18C -o gate.fs gate_pnr.json
```

You can put the four lines in a small batch file, so you don't have to type them again.

From chapter 3 on, the Makefiles do more: they run the test benches in the simulator, and from chapter 7 they assemble programs with cc65. Some of their lines are Unix commands (`mkdir -p`, `cp`, `rm`, `sed`, and `curl` in chapters 16 and 23), and typing all of it by hand gets long. That is where WSL helps the most.

## cc65, from chapter 7

cc65 exists for Windows too. Its page, https://cc65.github.io/getting-started.html, tells you to download the archive it calls the current snapshot, unpack it into a folder whose path has no spaces, and add its `bin` folder to the `Path` of Windows.

The snapshots are stricter than the 2.19 release I use on my Mac: without help, they stop on one jump in `modes.s`, the program of chapter 11. The Makefiles from chapter 11 on already pass `--relax-checks` to ca65 for that file, and chapter 11 of the book explains why.

## The serial tools, from chapter 19

`send.py` and `term.py`, the two tools that talk to our computer over the USB-C cable, use the Python module `termios`, which exists only on Unix systems like macOS and Linux. On Windows they don't work as they are. The module pyserial could replace the part that opens the port, reads and writes, about twenty lines of each tool, but I have not done it. Inside WSL, once the board is passed through, they should work as on Linux. I have not tried that either.
