# PCB — Digital-mic node board

> **PAPER ONLY — nothing built, fabricated, or procured.** See [`README.md`](README.md) → *Status*.

Production board, **digital audio front-end**: INMP441 I2S mic + MAX98357A I2S amp. Simplest
track — no codec, no I2C audio, no analog routing. **The mic is remote**, on a ≤ 30 cm I2S run
(~15–20 cm actual: left-cheek module → left mouth corner, off-axis), so the external harness
carries **mic + speakers** — see [`../harness.md`](../harness.md).

**Common platform** (compute, power/charge/BEC, RF, USB, stackup) — see
[`platform.md`](platform.md). This file is the **audio-section delta + external connector + layout
notes** only. Schematic-level, not Gerbers (see the `platform.md` scope note).

Front-end logic: [`devkitc-digital/wiring.md`](../devkitc-digital/wiring.md) →
Stage A. Parts: [`devkitc-digital/bom.md`](../devkitc-digital/bom.md).

---

## Audio section

| Ref | Part | Notes |
|---|---|---|
| MK1 | **INMP441** I2S MEMS mic | VDD 3V3, L/R → GND (left slot). **Remote**, on J4 — decouple VDD and strap L/R **at the mic**, not here |
| A1 | **MAX98357A** I2S class-D amp | VIN = **system node (+VBAT)** direct, not 3V3; GAIN float (9 dB) |

### Net list (U1 = ESP32-S3, I2S0 full-duplex, master, 16 kHz)

| Net | U1 pin | MK1 (mic) | A1 (amp) |
|---|---|---|---|
| I2S0_BCLK | GPIO42 | SCK | BCLK |
| I2S0_WS | GPIO41 | WS | LRC |
| I2S0_DIN | GPIO21 | SD | — |
| I2S0_DOUT | GPIO14 | — | DIN |
| AMP_EN | GPIO11 | — | SD_MODE (>1.4 V = ON/Left; <0.16 V = shutdown) |
| +3V3 | — | VDD | — |
| +VBAT | — | — | VIN |
| GND | — | GND, L/R | GND |

`AMP_EN` on GPIO11 doubles as enable (pop suppression / idle power) **and** Left-slot select,
matching the mic's left-channel data. AEC reference is the software playback buffer — **no
loopback wire**.

### Amp power / boost

A1 `VIN` = system node (+VBAT, 2.5–5.5 V). If the in-helmet SPL test fails, populate **U7
(TPS61023 5 V boost)** from [`platform.md`](platform.md) and feed A1 `VIN` from +5V instead. Footprint present,
DNP by default.

**Measured (bench, 2026-07-14 — 2× 8 Ω = 4 Ω, GAIN float, VIN = 5 V over USB):** clean output was
capped by **sustained supply current**, not the amp — dense audio sagged the 5 V rail and clipped
before peak-clipping (firmware limiter holds ~−23.5 dBFS; clean to full phone volume on normal
content, ~95 % on the loudest). **That sag was the bench USB supply, and does not transfer here** —
a protected cell does 8–10 A continuous against a node wanting ~1–1.5 A, so sustained *current* is
not this board's limit. Its limit is **voltage**: A1 runs VBAT-direct at ~3.7 V, not 5 V, so U7 is
the loudness lever — gated on the SPL test, not on this bench number.

Provision a **local bulk cap on A1 `VIN`** (≥220 µF low-ESR + a 0.1 µF close to the pin) regardless:
its job is the ~300 kHz class-D switching transient, a local ripple problem worth solving on its own
terms. It is **not** a substitute for U7 and not a loudness lever — no practical cap holds a
sustained sag ([`../devkitc-digital/bom.md`](../devkitc-digital/bom.md) → *the cap and the supply fix
DIFFERENT things*). Sustained SPL is what to check in the helmet, not just peak.
Firmware knobs: `OMI_SPK_GAIN_Q15` / `OMI_LIM_CEIL` in `mesh-node/main/app_main.c`.

## External connectors — mic + speakers

**This table owns the board-side ref and pin assignment only.** Connector parts, cable class,
gauge and the cross-plug distinctness rule are owned by [`../harness.md`](../harness.md) — do
not restate them here, or the two will drift.

| Ref | Function | Pin assignment |
|---|---|---|
| J3 | speaker out | SPK+ / SPK− |
| J4 | mic (I2S, remote → MK1) | BCLK · GND · WS · GND · SD · GND · VDD · GND |

- **33 Ω series on BCLK/WS at the board end** of J4 — the board-side half of the mic run rules
  (the rest, including the pairing scheme, is in `../harness.md`). The run passes inches from
  A1's class-D switching output and the 2.4 GHz antenna; that proximity, not the ~20 cm length,
  is what they are for.
- **The cell connector must not mate with J3.** See [`platform.md`](platform.md) J2 and the
  distinctness table in [`../harness.md`](../harness.md).

- Bench: **one 8 Ω** speaker.
- Production: **two 8 Ω speakers in parallel = 4 Ω** (MAX98357A min load, loudest) driven mono
  — both ears same signal. **Do not** go below 4 Ω. The 3.2 W figure is the datasheet number
  **at VIN = 5 V**; this board runs A1 on **VBAT-direct (3.0–4.2 V)**, so available power is
  lower and falls as the cell sags — and the bench note above shows clean output is capped by
  **sustained supply current** below even the 5 V figure. Do not size the speakers from a
  per-driver power split; **in-helmet SPL at road speed is the open gate**, and it decides the
  bulk cap / U7 boost.
- A 32 Ω helmet driver pair (= 16 Ω) is too quiet on this amp — revisit the amp if 32 Ω is
  required (see devkitc-digital/bom.md speaker note).

## Layout notes (delta over `platform.md`)

- INMP441 is I2S digital — **no analog-shielding burden** (this is the whole advantage over the
  analog board, whose electret run must be shielded). Keep the I2S stubs from U1 to **J4** short,
  and put the 33 Ω series resistors at the J4 end.
- **J4 is a digital bus leaving the board next to a switcher and a radio.** Route it away from
  A1's output and the antenna feed; do not run it parallel to either. The harness continues
  that rule off-board (cross at 90°, never bundle).
- A1 is a class-D switcher: keep its output/speaker traces and the switching return away from
  the antennas; a small ferrite/LC on the speaker leads reduces radiated EMI if range testing
  shows amp noise coupling into the 2.4 GHz front-end.
- Otherwise this board is the [`platform.md`](platform.md) common platform + the two parts above
  — the least RF-risky of the two tracks.

## Board-unique BOM delta

Add to the common platform: MK1 (INMP441, **off-board on J4**), A1 (MAX98357A), **J3** (speaker
out) and **J4** (remote mic) — connector parts per [`../harness.md`](../harness.md), pin
assignment per the table above — plus 2× 33 Ω series (BCLK/WS). **Remove** any codec / I2C-audio /
TRRS parts — those are the analog board only. Fuel-gauge I2C (GPIO8/9) is the only I2C
consumer here.

## Assembly / bring-up order

1. Populate + bring up the common platform (power, BEC → 3V3, both ESP32 flash paths, LED).
2. Add MK1 + A1 on I2S0. Loopback mic → speaker in firmware to confirm the audio path + AEC.
3. Second board identical → confirm 2-node mesh voice.
4. Confirm the WROOM bridge (common platform) mixes phone audio to the speaker with priority
   ducking.
