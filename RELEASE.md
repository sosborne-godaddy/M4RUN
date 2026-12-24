# M4RUN v1.0.1

Fixes an issue where M4RUN could report `Cannot create /saves file` even though the correct save already existed. M4RUN now opens the exact shared filename directly, then checks beside the cartridge if needed. Existing saves remain protected against accidental replacement.

Confirmed on a real Amstrad Plus. Both the picker and direct launch were also tested in CPCSyntaxError.

**Upgrade** by replacing M4RUN.ROM in its current slot and resetting the Plus. Leave your SAV files where they are. The BASIC banner still shows v1.0.

- **M4RUN.ROM** is the standalone 16 KiB ROM.
- **M4RUN-v1.0.1.zip** includes the ROM, instructions and assembly source.
- **SHA256SUMS.txt** contains both download checksums.
