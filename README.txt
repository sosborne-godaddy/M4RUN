Back up saves and replace the existing launcher in its slot with RUN2.ROM. Keep the M4 ROM enabled. Reset to a fresh BASIC prompt. Use only one copy of each launcher. The V2 TEST banner identifies this preview.



Launch a CPR from BASIC in one command. M4 Run uploads the cartridge
and starts it. For games with M4SAVE v1 or v2 support it also prepares the
save file. You don't need M4 Navigator, CATRUN or a BASIC loader.

What you need
-------------
An Amstrad Plus with BASIC 1.1, an M4 WiFi board and working CTRUP and CTR
commands. The reference setup uses M4 ROM 2.0.8 in slot 6. Configure
the M4 for 16 ROM slots to allow a full 512 KiB cartridge. Only use
trusted CPR files that fit your board's cartridge capacity.

Installation
------------
1. Keep the M4 board ROM enabled. Install RUN2.ROM in a free
   expansion ROM slot, for example slot 4. Leave your other ROMs
   in place. Disable the old experimental M4CTR helper if present.
2. Reset the Plus and enter BASIC. Look for "M4 Run V2 TEST - |M4RUN".
3. Type |M4RUN to choose a cartridge, or give its filename directly.

Choosing a cartridge
--------------------
    |M4RUN

The list appears below the command in BASIC. It shows folders (marked
with >) and .CPR files in M4 directory order, including cartridges
without a SAV. Each page starts on its first cartridge if it has one,
or the first folder otherwise. Short names fit two columns. Longer
names use one.

    Arrows                 Move the highlight
    Return / Enter         Open a folder or launch a cartridge
    Copy / Space           Same as Return
    Del                    Parent folder
    N / P                  Next / previous page
    Tab or R               Refresh from the first page
    Esc or Q               Return to BASIC

Use Q to continue a BASIC command line after the picker. Esc can
interrupt BASIC. Ctrl+Tab remains available to other ROMs.

Browsing changes the M4's current directory. Use a standard BASIC
text window. Names longer than the line are clipped on screen only.
The picker skips names outside printable ASCII, cartridge names over
119 characters and folder names over 118 characters.

Launching by name
-----------------
If the M4 is already in /MYCPR, give just the filename.

    |M4RUN,"HEXAGON-GX.CPR"

From any directory, start the path with / to launch without a separate
|CD command. Use forward slashes and keep the entire path within 119
printable ASCII characters.

    |M4RUN,"/MYCPR/HEXAGON-GX.CPR"
    |M4RUN,"/Games/Midnight-Run-GX.cpr"
    |M4RUN,"/My Games/Long Cartridge Name.cpr"

Use the actual long filename rather than the short 8.3 alias so the
save name matches. Each launch replaces the M4's flashed cartridge.
Wait for the upload to finish. You do not need to type |CTR afterwards.

M4 Run registers only |M4RUN. You can keep M4 Navigator installed and
use |NAV as usual. The M4's own |CTRUP and |CTR commands still work.
Use |M4RUN or Navigator on each launch to enable M4 saves.

Game saves
----------
Both launch methods handle saves the same way. Ordinary cartridges
boot without creating a SAV. A game needs M4SAVE v1 or v2 support to save
through M4 Run. PicoGX-only games do not gain M4 support automatically.

For /Games/Hexagon-GX.cpr the first choice is /saves/Hexagon-GX.SAV
at the root of the card. If absent, an existing /Games/Hexagon-GX.SAV
is used in place. If neither exists, M4 Run creates the root saves
folder as needed and a new 16,384-byte file. No blank save is required.

Back up existing saves before testing. If both files exist, the root
save takes priority. Identically named cartridges share that save even
in different folders. For compatible games, copy the complete SAV file
between the M4 and PicoGX cards with the power off. Allow writes to
finish before switching off. The cards do not synchronise automatically.

If something goes wrong
-----------------------
* Missing command: check the installed ROMs, reset and enter BASIC.
* Not enough free BASIC RAM: M4 Run borrows 707 bytes while running
  and leaves a 256-byte safety margin above BASIC's arrays. It reserves
  no workspace at startup. Use a standard Plus BASIC memory layout.
  Save any work before resetting the computer.
* Cannot read CPR: check the folder, filename and cartridge image.
* Save error: check card access, file size and game compatibility.
  Keep a backup. M4 Run does not repair or replace an invalid save.
* Upload failed: check the image and available M4 cartridge space.
  Use |M4RUN again after correcting the problem. The previous image
  may still be flashed.

Tests on an Amstrad Plus with M4 firmware 2.0.8 confirmed that the
picker launched a game and loaded its existing save. Direct launch
worked with both Hexagon GX examples above. Additional tests ran in
the patched CPCSyntaxError emulator. No games or saves are included.
