# PCB — Digital-mic node board

Production board, **digital audio front-end**: INMP441 I2S mic + MAX98357A I2S amp, both
on-board. Simplest track — no codec, no I2C audio, no analog routing. **Mic sits on the board**
(I2S can't run down a helmet boom), so the external harness carries **speakers only**.

**Common platform** (compute, power/charge/BEC, RF, USB, stackup) — see
[`README.md`](README.md). This file is the **audio-section delta + external connector + layout
notes** only. Schematic-level, not Gerbers (see README scope note).

Front-end logic: [`../schematics/wiring-devkitc-digital.md`](../schematics/wiring-devkitc-digital.md) →
Stage A. Parts: [`../schematics/BOM-devkitc-digital.md`](../schematics/BOM-devkitc-digital.md).

---

## Audio section

| Ref | Part | Notes |
|---|---|---|
| MK1 | **INMP441** I2S MEMS mic | VDD 3V3, L/R → GND (left slot). **On-board**, close to U1 |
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
(TPS61023 5 V boost)** from the README and feed A1 `VIN` from +5V instead. Footprint present,
DNP by default.

**Measured (bench, 2026-07-14 — 2× 8 Ω = 4 Ω, GAIN float, VIN = 5 V over USB):** clean output was
capped by **sustained supply current**, not the amp — dense audio sagged the 5 V rail and clipped
before peak-clipping (firmware limiter holds ~−23.5 dBFS; clean to full phone volume on normal
content, ~95 % on the loudest). Provision a **local bulk cap on A1 `VIN`** (≥220 µF low-ESR + a
0.1 µF close to the pin) so the class-D current transients don't sag VBAT/5V — this is the cheap
first lever before the U7 boost. Sustained SPL is what to check in the helmet, not just peak.
Firmware knobs: `OMI_SPK_GAIN_Q15` / `OMI_LIM_CEIL` in `mesh-node/main/app_main.c`.

## External connector — speakers only

Mic is on-board, so the harness is speaker-only (simpler than the analog board's).

| Ref | Connector | Pinout |
|---|---|---|
| J3 | 2-pin JST (or terminals) | SPK+ / SPK− |

- Bench: **one 8 Ω** speaker.
- Production: **two 8 Ω speakers in parallel = 4 Ω** (MAX98357A min load, loudest) driven mono
  — both ears same signal. **Do not** go below 4 Ω. Each speaker sees ~1.6 W of the 3.2 W.
- A 32 Ω helmet driver pair (= 16 Ω) is too quiet on this amp — revisit the amp if 32 Ω is
  required (see BOM-devkitc-digital.md speaker note).

## Layout notes (delta over README)

- INMP441 is I2S digital — no analog-shielding burden. Keep its I2S stubs short to U1.
- A1 is a class-D switcher: keep its output/speaker traces and the switching return away from
  the antennas; a small ferrite/LC on the speaker leads reduces radiated EMI if range testing
  shows amp noise coupling into the 2.4 GHz front-end.
- Otherwise this board is the README common platform + the two parts above — the least RF-risky
  of the two tracks.

## Board-unique BOM delta

Add to the common platform: MK1 (INMP441), A1 (MAX98357A), J3 (2-pin). **Remove** any codec /
I2C-audio / TRRS parts — those are the analog board only. Fuel-gauge I2C (GPIO8/9) is the only
I2C consumer here.

## Assembly / bring-up order

1. Populate + bring up the common platform (power, BEC → 3V3, both ESP32 flash paths, LED).
2. Add MK1 + A1 on I2S0. Loopback mic → speaker in firmware to confirm the audio path + AEC.
3. Second board identical → confirm 2-node mesh voice.
4. Confirm the WROOM bridge (common platform) mixes phone audio to the speaker with priority
   ducking.
