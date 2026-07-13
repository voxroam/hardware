# BOM — Prototype Node · Seeed XIAO ESP32-S3 · digital mic (INMP441)

Compact-board alternative to [`BOM-devkitc-digital.md`](BOM-devkitc-digital.md). **Same digital
front-end, same firmware, same two-SoC architecture** — only the ESP32-S3 board changes: the
Seeed **XIAO ESP32-S3** replaces the ESP32-S3-DevKitC (WROOM-1U).

## What this variant is (and is not)

- **It replaces the S3 role only.** The XIAO ESP32-S3 is BLE-only (no Bluetooth Classic), same
  as the DevKitC's WROOM-1U — so it **cannot** be the phone's A2DP/HFP sink. (Its "Bluetooth 5.0"
  is 5.0 **LE**; A2DP/HFP are Classic BR/EDR profiles the S3's radio doesn't implement, and it
  can't do LE Audio either — no isochronous-channel support. The version number is not the
  capability.) The
  **classic-ESP32 consumer link (Stage B) is still required** — here a compact **QT Py ESP32
  Pico**; this does *not* collapse the two boards into one. No XIAO board has BT Classic
  (C3/C6/S3 are all BLE-only), so there is no single-XIAO path either.
- **Still two radios on purpose.** Even a single *classic* ESP32 running A2DP (BT) + ESP-NOW
  (WiFi) time-shares one 2.4 GHz radio — coexistence stalls that are poison for a real-time mesh.
  Two chips = two radios = no contention. The split is architectural, not just a BT-Classic gap.
- **Why pick it:** ~21×17.5 mm (vs the DevKitC's ~26×63 mm), **onboard 1S LiPo charging + BAT
  pads**, USB-C, U.FL — closer to a helmet-fit form factor with less external circuitry.
- **The cost:** the XIAO exposes **11 GPIO (~10 usable)**. Stage A audio **and** Stage B (the
  consumer-link I2S bridge + priority line) together consume **essentially every pin** — see
  [`wiring-xiao-digital.md`](wiring-xiao-digital.md). Consequences:
  - **No I2C left free** for the future hardware-AEC codec (the DevKitC keeps that pair spare).
  - **Onboard LED is single-color** (GPIO21, active-low) — not the DevKitC's RGB (GPIO48). The
    full color-coded state table needs an **external RGB/WS2812**, for which there is no spare
    pin once Stage B is wired. Bench with the single LED; plan the RGB for a custom PCB.
- **AEC headroom is fine:** esp-sr AFE (AEC+NS+AGC), 1-mic/1-speaker config ≈ **10–20% of one
  core, ~740 KB PSRAM** — Opus fits on the same core, mesh on the other. That 740 KB draw is why
  the **-S3R8 (8 MB PSRAM) part is mandatory**, not optional.

## Parts (per node)

| # | Item | Key spec | Stage | Qty | ~USD | Example source |
|---|---|---|---|---|---|---|
| 1 | **Seeed XIAO ESP32-S3** (not "Sense") | ESP32-**S3R8**: 8 MB PSRAM / 8 MB flash, USB-C, **U.FL external antenna**, onboard 1S LiPo charge + BAT pads | A | 1 | 7.5 | Seeed / authorized reseller |
| 2 | **2.4 GHz U.FL antenna** | ships with the XIAO (low-gain: FPC 1.16 dBi / rod 2.81 dBi). **2.4 GHz, not 5.8 GHz.** For real range use the helmet T-dipole, not the stock antenna | A | 1 | 0 (incl.) | included; T-dipole sourced separately |
| 3 | **INMP441** I2S MEMS mic module | I2S digital, 1.8–3.3 V, omni | A | 1 | 3 | AliExpress / Amazon |
| 4 | **MAX98357A** I2S amp module | I2S class-D, 3.2 W @4Ω/5V | A | 1 | 3 | Adafruit #3006 / generic |
| 5 | **Speaker** (8 Ω 3 W, ~40 mm) | **1/node for bench**; **2/node ∥ (= 4 Ω)** both ears in production | A | 1 (2 prod) | 2 | generic; helmet driver for final fit |
| 6 | Tactile push button (PTT) | 6 mm through-hole | A | 1 | 0.2 | generic |
| 7 | Perfboard / protoboard | ~5×7 cm, 2.54 mm pitch | A | 1 | 1.5 | generic |
| 8 | Jumper wires | M-M + M-F, 2.54 mm Dupont | A | 1 set | 2 | generic |
| 9 | USB-C cable (data) | XIAO power + flashing (native USB) | A | 1 | 2 | generic |
| 10 | **Adafruit QT Py ESP32 Pico** | ESP32-PICO (**BT Classic** + BLE), **XIAO footprint ~21.8×17.8 mm**, onboard antenna, 11 GPIO, I2S on any pin — the consumer link | B | 1 | 13 | Adafruit #5395 |
| 11 | USB-C cable (data) | for QT Py power + flashing | B | 1 | 1.5 | generic |

**Stage A subtotal ≈ $21/node · Stage B adds ≈ $15/node · full node ≈ $36 · pair ≈ $72.**
Similar total to the DevKitC build, but **both boards shrink to the XIAO footprint** — the QT Py
consumer board (~22×18 mm) replaces the ~28×52 mm WROOM DevKit. You pay ~$5 more for the QT Py to
save ~4× the board area; the value here is enclosure size, not cost. Prices indicative.

## XIAO vs. DevKitC (what actually differs)

| DevKitC (`BOM-devkitc-digital.md`) | This variant (XIAO) |
|---|---|
| ESP32-S3-DevKitC-1, WROOM-1U, ~26×63 mm | Seeed XIAO ESP32-S3, ~21×17.5 mm |
| Consumer link: ESP32-WROOM-32 **DevKit** (~28×52 mm) | Consumer link: **QT Py ESP32 Pico** (~22×18 mm, XIAO footprint) |
| No onboard battery circuit | **Onboard 1S LiPo charge + BAT pads** |
| Separate 2.4 GHz U.FL antenna to buy | U.FL antenna **included** (low-gain; use dipole for range) |
| ~10 free GPIO after both stages, **I2C spare** for future AEC codec | **all pins used** after both stages, **no I2C spare** |
| RGB status LED (GPIO48) → full state table | single-color LED (GPIO21) → external RGB needed for full table |
| Audio pins GPIO 42/41/21/14/11 | Audio pins D8/D9/D10/D7 + D6 (GPIO 7/8/9/44/43) |

Everything else — INMP441, MAX98357A, the consumer-link function, PTT, Opus/mesh/AEC firmware — is
identical. Same [production path](BOM-production.md) (which uses bare WROOM-1U modules, so it is
not affected by the prototype board choice).

## Notes that affect what you order

- **Buy the plain XIAO ESP32-S3, not the "Sense".** The Sense adds a camera + a low-quality PDM
  mic you won't use — the mic is the INMP441. Don't pay for the camera expansion.
- **Must be -S3R8 (8 MB PSRAM).** esp-sr AEC needs ~740 KB PSRAM; a no-PSRAM S3 will not run the
  audio front-end. All XIAO ESP32-S3 are R8 — verify anyway.
- **Flash/debug over the native USB-C** (no external UART bridge), which keeps D6/D7 (UART0) free
  for audio use.
- **Onboard LiPo charging is a bonus, unused on the bench.** Bench still runs from USB; the charge
  circuit matters for the eventual wearable and is one reason to prefer this board.
- **Stock antenna is low-gain, marketed-range.** Vendor "100 m+" is best-case line-of-sight; put
  the helmet 2.4 GHz T-dipole on the U.FL and bench link margin against the WROOM-1U before
  trusting any range number.
- **The QT Py consumer link needs no external antenna.** Its only link is to the rider's own phone
  (centimeters away) — the onboard antenna suffices; only the mesh S3 needs the U.FL dipole. And
  the QT Py's I2S pins (GPIO26/25/27) match the WROOM build, so the consumer-chip I2S firmware is
  unchanged — only the priority-line GPIO moves.

See `bom-xiao-digital.csv` for an import-friendly list and `wiring-xiao-digital.md` for the
pin-by-pin connections and the full-pin-budget caveat.
