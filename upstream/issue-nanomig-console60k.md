# Brouillon d'issue pour MiSTle-Dev/NanoMig (en anglais)

**Title:** Tang Console 60K: black screen caused by FLASH_READ_DELAY copied from console138k

**Body:**

Hi, and thanks for NanoMig!

I got the current main (commit `fce228c`, Dec 22 2026) running on a **Tang Console 60K** (GW5AT-LV60PG484, Tang SDRAM V1.3 module, onboard BL616 with FPGA-Companion v1.4.38). Before the fix: HDMI signal but a completely black screen, no OSD, Kickstart 3.1 correctly flashed at 0x400000.

**Cause:** in `src/scripts/build.tcl`, the `console60k` section contains

```tcl
# For unknown reason and like the mega138k the conmsole138k
# delivers the flash data one cycle later than all other boards. ...
lappend defines "FLASH_READ_DELAY 1"
lappend defines "FLASH_CLOCK_NO_SHIFT"
```

The comment refers to the console138k; it looks copied over. On the 60K, the extra delay shifts every Kickstart word read from flash.

**Fix:** removing only `FLASH_READ_DELAY 1` for `console60k` (keeping `FLASH_CLOCK_NO_SHIFT`). Timing is met on all clocks. Result: Kickstart 3.1 boot screen, OSD, SD/IDE, Workbench 3.1 from HDF, 68020 + AGA (SysInfo: 68EC020 41.6 MHz), games running (Turrican, OutRun).

```diff
-    lappend defines "FLASH_READ_DELAY 1"
+    # lappend defines "FLASH_READ_DELAY 1"
     lappend defines "FLASH_CLOCK_NO_SHIFT"
```

Side notes:
- No Console 60K bitstream has been published since v0.10-beta; with this change it could be added to the releases again.
- With NanoMig running from flash, `openFPGALoader -b tangconsole` hangs at "Erase SRAM". Loading another core into SRAM first (Gowin Programmer) works around it.

I can open a PR if you prefer.
