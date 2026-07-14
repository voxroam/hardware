# Wiring — Prototype Node · DevKitC/WROOM-1U · analog mic (ES8388 codec)

Counterpart to [`devkitc-digital/wiring.md`](../devkitc-digital/wiring.md) for the [analog-mic BOM](bom.md). **Only
the Stage A audio front-end changes.** Stage B (WROOM Bluetooth bridge on I2S1, priority line,
common ground) is **identical to `devkitc-digital/wiring.md`** — the WROOM still streams into I2S1; nothing
below touches it.

## What's different

The prototype puts a digital I2S mic (INMP441) and a digital I2S amp (MAX98357A) directly on
I2S0. This variant puts an **ES8388 codec** on I2S0 instead. The codec does the analog work —
mic bias + PGA + ADC, and DAC → analog speaker out — so the **mic and speakers leave the board
as analog signals** on one connector. The S3 still sees a single full-duplex I2S stream, so
Opus + `esp-sr` AEC are unchanged.

The AEC **reference** is the playback the S3 itself generates (the DSDIN samples), same as the
prototype — it is a software reference, **not a wire.** Do not route a physical loopback.

---

## Stage A — audio front-end (S3 ↔ ES8388)

### Digital: I2S0 (S3 master) + I2C control

The S3 is I2S **master** and provides **MCLK** (ES8388 needs it — 256 × fs). Control is I2C.

| S3 pin | Net | ES8388 pin | Note |
|---|---|---|---|
| GPIO13 | I2S0 **MCLK** | MCLK | **new** — 256 × 16 kHz = 4.096 MHz |
| GPIO42 | I2S0 BCLK | SCLK | reused from prototype |
| GPIO41 | I2S0 WS (LRCK) | LRCK | reused |
| GPIO14 | I2S0 DATA-OUT | DSDIN (DAC in) | reused (was amp DIN) |
| GPIO21 | I2S0 DATA-IN | ASDOUT (ADC out) | reused (was mic SD) |
| GPIO9 | I2C SCL | CCLK | **new** — 4.7 kΩ pull-up to 3V3 |
| GPIO8 | I2C SDA | CDATA | **new** — 4.7 kΩ pull-up to 3V3 |
| GPIO11 | Amp shutdown (active-low mute) | → output-amp SHDN | reused (was MAX98357A SD_MODE); pop suppression + idle power |

**ES8388 config pins / power:**

| Signal | Connect | Note |
|---|---|---|
| ES8388 CE (I2C addr select) | **GND** | → 7-bit I2C address **0x10** |
| AVDD / DVDD / PVDD / HPVDD | 3V3 | per-rail decoupling (0.1 µF + 10 µF) each |
| DGND / AGND | GND | keep analog/digital grounds joined at one star point |
| MCLK source | S3 GPIO13 | codec is a clock **slave** |

> **I2C bus is shared.** The MAX17048 fuel gauge in the [production BOM](../production/bom.md)
> lives on this same GPIO8/9 bus (different address) — no extra pins when this variant goes to
> production.

### Analog input: electret mic

| ES8388 | Connect | Note |
|---|---|---|
| MICBIAS | → electret **+** through bias resistor (2.2 kΩ typ) | bias voltage/gain **set explicitly per capsule — no default** |
| LINPUT1 | → electret signal (AC-coupled, 1 µF) | mono mic → **left** channel (matches the prototype's left-slot convention) |
| electret − | AGND | |

Enable MICBIAS, select LINPUT1, set PGA gain in the ES8388 register init. Capture the **left**
channel in firmware.

### Analog output: speaker net

**The output stage is SPL-gated and is not chosen here.** Options A/B/C, their speaker
impedances and the trade between them live in one place:
[`../production/board-analog.md`](../production/board-analog.md) → Output stage A2. Cable class,
connector part and pole count live in [`../harness.md`](../harness.md). This file is the net —
it stays connector-agnostic.

The one net-level fact that the choice determines:

| Output stage | Speaker net leaving the codec |
|---|---|
| **A** (ES8388 LOUT1/ROUT1 direct) · **B** (LOUT2/ROUT2 → single-ended amp) | L +, R +, and a **shared ground return** also used by the mic |
| **C** (LOUT2/ROUT2 → **BTL** class-D) | **L± and R± — four wires, no shared ground**, and no ground for the mic to share |

**A/B and C are different nets, not different plugs.** Under C the mic return cannot ride on a
speaker ground, so a shared-GND harness is electrically wrong — not merely re-terminated. Wire
the harness only once the stage is decided.

### PTT, LED, bench power

Unchanged from [`devkitc-digital/wiring.md`](../devkitc-digital/wiring.md): PTT on GPIO6, onboard RGB LED on GPIO48, USB-C bench
power (3V3 to codec, VBUS only if an output amp needs 5 V).

---

## Stage B — consumer link

**No change.** WROOM → S3 I2S1 bridge (GPIO2/4/5), priority line (WROOM GPIO22 → S3 GPIO10),
and the mandatory common ground are exactly as in [`devkitc-digital/wiring.md`](../devkitc-digital/wiring.md) → Stage B. The
S3 mixes the WROOM stream with intercom and plays it through the ES8388 DAC instead of the
MAX98357A — routing only, no wiring difference on the WROOM side.

---

## S3 pin map — delta vs. `devkitc-digital/wiring.md`

| GPIO | Function | Dir | Change |
|---|---|---|---|
| 13 | I2S0 MCLK → ES8388 | out | **added** |
| 9 | I2C SCL → ES8388 (+ fuel gauge in prod) | out | **added** |
| 8 | I2C SDA ↔ ES8388 | i/o | **added** |
| 42 / 41 / 14 / 21 | I2S0 BCLK / WS / DOUT / DIN → ES8388 | — | **repurposed** (codec, not INMP441+MAX98357A) |
| 11 | Output-amp shutdown/mute | out | **repurposed** (was MAX98357A SD_MODE) |
| 6 / 48 | PTT / status LED | — | unchanged |
| 2 / 4 / 5 / 10 | Stage B (WROOM bridge + priority) | — | unchanged |

GPIO8/9/13 are free on the N16R8 and avoid the S3 strapping (0/3/45/46), flash/PSRAM (26–37),
USB (19/20) and UART0 (43/44) pins.

---

## ES8388 register init (firmware, not wiring — pointer)

Codec must be brought up over I2C before audio flows: soft-reset, set slave mode + I2S 16-bit,
MCLK/fs = 256, enable MICBIAS + LINPUT1 + ADC PGA (left), enable DAC + the chosen output
(LOUT1/ROUT1 for Option A, LOUT2/ROUT2 for B/C), unmute. This is standard ESP32-LyraT ES8388
init — track the exact register sequence in firmware, not here. If the codec does not ACK at
0x10 on the I2C bus, **error out and signal it** (Fault LED) — do not proceed with a silent
default.

## Connection diagram

Only the Stage A audio front-end differs from the digital build; Stage B (WROOM) is unchanged.

![DevKitC analog (ES8388 codec) node — pin-to-pin wiring](wiring.svg)

## Assembly order

1. Wire S3 ↔ ES8388: I2S0 (incl. **MCLK**) + I2C + amp-mute. Power the codec rails.
2. Bring up the codec over I2C; confirm it ACKs at 0x10. **If not, stop** — do not run audio.
3. Wire MICBIAS + electret into LINPUT1; wire the chosen output stage (A/B/C) to the harness.
4. Loopback (mic → speaker) to confirm the analog path + AEC.
5. Second node identical; confirm 2-node mesh voice.
6. Stage B (WROOM) exactly as `devkitc-digital/wiring.md`.

## Open items

- **Output stage A vs. B vs. C** — decided by in-helmet SPL test (mirrors `production/bom.md`
  P8). Sets the speaker net (shared-GND vs. BTL), and through it the connector and speaker
  impedance. Table: [`../production/board-analog.md`](../production/board-analog.md) → A2.
- **Mic bias + PGA gain** — set per the chosen electret capsule; measured, not defaulted.
- **RF/analog layout** — keep the analog mic/bias runs and the harness away from the antenna
  and radio; shield the boom cable. This is the main new layout risk the digital-mic path
  didn't have.
