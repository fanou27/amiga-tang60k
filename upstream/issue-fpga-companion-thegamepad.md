# Brouillon d'issue pour MiSTle-Dev/FPGA-Companion (en anglais)

> À compléter avant envoi : quel octet change quand on appuie sur haut/bas
> (`sudo xxd -c 8 /dev/hidrawN` en appuyant sur haut, bas, gauche).

**Title:** THEGamepad (1c59:0026, version 0x0110): up/down not working

**Body:**

Hi! With FPGA-Companion v1.4.38 on the Tang Console 60K onboard BL616 (NanoMig), the Retro Games **THEGamepad** (VID 1c59, PID 0026, bcdDevice 0x0110, the THEA1200 pad) works for left/right and buttons, but **up/down do nothing**. Another USB gamepad works fine.

HID report descriptor (from `/sys/bus/hid/devices/0003:1C59:0026.*/report_descriptor`):

```
05010904a101a10275089505150026ff00350046ff000930093109310931093181027504950181017501950c2501450105091901290881020600ff750195082501450109018102c0a1027508950746ff0026ff0009029102c0c0
```

It declares **5 bytes with usages X, Y, Y, Y, Y** (logical 0..255). Linux maps all Y fields to ABS_Y (last one wins), so evtest shows correct up/down on ABS_Y. `hidparser.c` keeps the first Y occurrence, which seems to stay at 127; the D-pad vertical is apparently on a later Y byte.

The controller DB already handles the 0x0021 firmware of this pad with a D-pad on axis 4 (`dpad_axis_*`), but the 0x0110 entry has no such mapping.

Raw bytes when pressing up / down / left: *(to be added)*

Possible fixes: add the D-pad axis mapping to the 0x0110 DB entry, or let duplicate axis usages fall back to the last one that actually moves.
