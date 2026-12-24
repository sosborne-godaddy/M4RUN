# M4RUN v1.1.0-preview.1

M4SAVE v2 gives compatible cartridges access to all 16,384 bytes of a save. Existing v1 games keep their original interface. PicoGX-only games still need M4 integration.

Back up saves and replace the existing launcher in its slot with RUN2.ROM. Keep the M4 ROM enabled. Reset to a fresh BASIC prompt. Use only one copy of each launcher. The V2 TEST banner identifies this preview.

On a real Amstrad Plus with M4 WiFi, FULLTEST went from white in Navigator to cyan in M4RUN to green in Navigator, with a power cycle between launches. Each launcher verified all 16,384 bytes written by the other. The v1 counter also resumed in both directions in CPCSyntaxError.

Related downloads include [M4-Navigator](https://github.com/sosborne-godaddy/M4-Navigator/releases/tag/v1.3.0-preview.1) and [M4-Save-SDK](https://github.com/sosborne-godaddy/M4-Save-SDK/releases/tag/v2.0.0-preview.1).

[Download the preview ZIP](https://github.com/sosborne-godaddy/M4RUN/releases/download/v1.1.0-preview.1/M4RUN-v1.1.0-preview.1.zip)

**Launch Amstrad Plus cartridges straight from BASIC with a single command.**


Type `|M4RUN` to browse the CPR files on your M4 WiFi SD card. Pick a game with the arrow keys and press Return. M4 Run uploads the cartridge, prepares a save for compatible games and starts the game automatically.

Already know the filename? You can launch a game from anywhere on the card with one line.

```basic
|M4RUN,"/MYCPR/HEXAGON-GX.CPR"
```

M4 Run works on its own or alongside M4 Navigator. It adds just one command and leaves `|NAV`, `|CTRUP` and `|CTR` available as usual.

![The M4RUN cartridge picker beneath the BASIC prompt](screenshots/picker.png)

*Captured in CPCSyntaxError using a sample SD card.*

## What you need

- An Amstrad Plus with BASIC 1.1.
- An M4 WiFi board with working `|CTRUP` and `|CTR` commands.
- CPR files on your SD card. For full 512 KiB cartridges, configure the M4 for 16 ROM slots.

The ZIP includes **RUN2.ROM** and a text guide. No games or save files are included.

## Installation

1. Extract the ZIP and install `RUN2.ROM` in a free expansion ROM slot, such as slot 4. Keep the M4 board ROM enabled.
2. If you installed the experimental M4CTR helper, disable it.
3. Reset the Plus and enter BASIC. Look for `M4 Run V2 TEST - |M4RUN` in the startup banner.

## Launching a cartridge

**Browse the current folder**

```basic
|M4RUN
```

The picker appears directly below the command in BASIC. It shows folders marked with `>` and CPR files in directory order, including games without saves. Each page highlights its first cartridge if there is one. Browsing changes the M4's current directory.

**Launch by filename**

If you're already in `/MYCPR`, you only need the filename.

```basic
|M4RUN,"HEXAGON-GX.CPR"
```

**Launch from any folder**

Start the path with a forward slash to skip the separate `|CD` command. Long filenames and spaces are supported.

```basic
|M4RUN,"/Games/Midnight-Run-GX.cpr"
```

Use the full filename, including the extension, so M4 Run can find the matching save. Keep the path within 119 printable ASCII characters.

**Each launch replaces the cartridge flashed on the M4.** Wait for the upload to finish. The game starts automatically, so there's no need to type `|CTR` afterwards.

## Picker controls

- **Arrow keys** move the highlight.
- **Return, Enter, Copy or Space** open a folder or launch a cartridge.
- **Del** goes up to the parent folder.
- **N / P** move to the next or previous page.
- **Tab or R** refresh the folder from the first page.
- **Esc or Q** return to BASIC. Use **Q** to continue a BASIC command line, as Esc can interrupt it.

## Game saves and PicoGX compatibility

**Ordinary cartridges work without a save file.** M4 Run only creates saves for games with M4SAVE v1 or v2 support. A game that supports PicoGX alone needs an update from its developer to save on the M4.

**Save transfers have been confirmed in both directions on real M4 WiFi and PicoGX hardware.** For a game that supports both devices, the same 16 KiB `.SAV` file works without conversion.

1. Let the game finish saving and switch off before removing the card.
2. Back up the destination save. Copy the latest complete `.SAV` into the destination card's root `/saves/` folder. Match the cartridge filename, replacing `.CPR` with `.SAV`.
3. Launch the game and check your progress before discarding the backup. Copy the updated file back when you switch devices. The cards do not sync automatically.

For a cartridge called `/MYCPR/HEXAGON-GX.CPR`, M4 Run checks for saves in this order.

1. It looks for `/saves/HEXAGON-GX.SAV` at the root of the card.
2. If that file is missing, it looks for `/MYCPR/HEXAGON-GX.SAV` alongside the cartridge.
3. If neither exists, it creates a new 16,384-byte save in `/saves`, creating the folder if needed.

Cartridges with identical filenames share the same root save, even if they're in different folders. Launch through M4 Run or M4 Navigator each time to use M4 saves.

## Troubleshooting

- **BASIC doesn't recognise the command.** Check that the M4 board ROM and M4 Run are enabled in separate slots, then reset the Plus.
- **No CPRs listed.** Press Q and type `|LS` to check the current folder and filenames. The picker skips names outside printable ASCII, cartridge names over 119 characters and folder names over 118 characters.
- **Not enough free BASIC RAM.** M4 Run borrows 707 bytes while running and leaves a 256-byte margin above BASIC's arrays. It reserves no permanent workspace. Save your work before resetting to a standard BASIC memory layout.
- **Cannot read CPR or upload failed.** Check the path, image and available cartridge space. Retry with `|M4RUN` after correcting the problem. The previous image may still be flashed.
- **Save error.** Back up the SAV and check its size, game compatibility and SD card write access. M4 Run won't repair or replace an invalid save.

## Tested on real hardware

The shared save fix was confirmed on a real Plus. The v1.0 ROM was tested on an Amstrad Plus with M4 firmware 2.0.8. The picker launched a game and loaded its existing save. Hexagon GX also launched directly using both its filename and its full path.

## Build from source

Keep `m4run.asm`, `full.asm` and `picker.asm` together. Run RASM from this folder and compare the resulting 16 KiB ROM with the release copy.

```sh
rasm m4run.asm -ob rebuilt.rom
```
