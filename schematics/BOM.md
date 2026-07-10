# BOM — Prototype Node (ESP32-S3 track, dev boards, USB bench power)

One **node** = one helmet. A working intercom needs **≥ 2 nodes**. Quantities below are
**per node**; double for a pair.

Build is staged so you can validate the intercom link before adding the consumer
(phone/music) link on the same board:

- **Stage A — intercom core:** ESP32-S3 + mic + amp + speaker. Mesh voice in/out. Build and
  test this first.
- **Stage B — consumer link:** add ESP32-WROOM-32E (Bluetooth A2DP/HFP) + the audio bridge
  and priority line. Buy the parts now; assemble after Stage A works.

No battery/charging parts here — both boards run from USB on the bench (per the chosen
power path). Battery subsystem is a later BOM.

## Parts (per node)

| # | Item | Key spec | Stage | Qty | ~USD | Example source |
|---|---|---|---|---|---|---|
| 1 | **ESP32-S3-DevKitC-1** | N16R8 (16 MB flash / 8 MB PSRAM), USB-C | A | 1 | 10 | Espressif / AliExpress / Mouser |
| 2 | **INMP441** I2S MEMS mic module | I2S digital, 1.8–3.3 V, omni | A | 1 | 3 | AliExpress / Amazon |
| 3 | **MAX98357A** I2S amp module | I2S class-D, 3.2 W @4Ω/5V | A | 1 | 3 | Adafruit #3006 / generic |
| 4 | **Speaker** | 8 Ω 2 W, ~40 mm (or 32 Ω helmet speaker) | A | 1 | 2 | generic; helmet speaker for final |
| 5 | Tactile push button (PTT) | 6 mm through-hole | A | 1 | 0.2 | generic |
| 6 | Perfboard / protoboard | ~5×7 cm, 2.54 mm pitch | A | 1 | 1.5 | generic |
| 7 | Jumper wires | M-M + M-F, 2.54 mm Dupont | A | 1 set | 2 | generic |
| 8 | USB-C cable (data) | for S3 power + flashing | A | 1 | 2 | generic |
| 9 | **ESP32-WROOM-32 DevKit** | 38-pin, CP2102, USB-C, 4 MB flash, **BT Classic** | B | 1 | 8 | AliExpress / generic |
| 10 | USB-C cable (data) | for WROOM power + flashing | B | 1 | 1.5 | generic |

**Stage A subtotal ≈ $24/node · Stage B adds ≈ $10/node · full node ≈ $34 · pair ≈ $68.**
Prices are indicative (module-grade parts vary widely; local marketplaces are often cheaper
than Mouser/DigiKey, which carry the authentic ESP32 boards).

## Notes that affect what you order

- **Two different ESP32 chips on purpose.** The ESP32-S3 has **no Bluetooth Classic** (BLE
  only), so it cannot be an A2DP/HFP sink. The classic **ESP32-WROOM-32** handles the
  phone/music link. This split is intentional (see `wiring.md`), not redundancy.
- **Get module boards with headers** (INMP441/MAX98357A come as small breakouts). If they
  ship with loose header strips, solder them, or buy pre-soldered.
- **MAX98357A powered at 5 V** for full output — the S3 DevKitC exposes a 5 V (VBUS) pin
  when USB-powered. Its logic inputs are driven at 3.3 V from the S3 (fine).
- **Speaker impedance:** 8 Ω gives loudest bench output. Final helmet speakers are commonly
  32 Ω — the MAX98357A drives those too, at lower power (adequate close to the ear).
- **Antenna:** DevKitC PCB-antenna variants are fine for bench and short range. If you later
  want range testing, buy the **U.FL/IPEX** module variant + an external 2.4 GHz antenna.
- **No level shifters, no pull-up resistors needed** — everything is 3.3 V logic and uses
  the ESP32 internal pull-ups.
- **Mesh strategy is firmware-only — it does not affect this BOM.** The minimal bring-up
  broadcast link and the full self-healing TDMA mesh are both code on the S3's built-in radio
  (ESP-NOW); neither adds a component, wire, or GPIO. Progressing from bring-up scaffolding to
  the full mesh is a re-flash, not a re-wire or re-purchase. The N16R8 already has the
  flash/PSRAM headroom for the full mesh + audio + AEC. (Only exception: if you later
  prioritize range testing, the U.FL antenna variant above is a board swap, not a rewiring.)

See `bom.csv` for an import-friendly list and `wiring.md` for the pin-by-pin connections.
