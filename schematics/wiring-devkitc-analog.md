# Wiring — Prototype Node · DevKitC/WROOM-1U · analog mic (ES8388 codec)

Counterpart to [`wiring-devkitc-digital.md`](wiring-devkitc-digital.md) for the [analog-mic BOM](BOM-devkitc-analog.md). **Only
the Stage A audio front-end changes.** Stage B (WROOM Bluetooth bridge on I2S1, priority line,
common ground) is **identical to `wiring-devkitc-digital.md`** — the WROOM still streams into I2S1; nothing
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

> **I2C bus is shared.** The MAX17048 fuel gauge in the [production BOM](BOM-production.md)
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

### Analog output: the connector decision (read before choosing a speaker amp)

**The crux:** a single **4-pole TRRS** (the tidy COTS harness) shares one **ground return**
across L, R and mic — like a phone headset (Tip = L, Ring1 = R, Ring2 = mic, Sleeve = GND).
That only works with a **ground-referenced (single-ended)** speaker output. A **BTL** class-D
amp (e.g. PAM8403) drives each speaker between **two** anti-phase pins with **no shared
ground** → 4 speaker wires, incompatible with a shared-sleeve TRRS.

So you pick the harness by picking the output stage:

| Option | Output stage | Speakers | Connector | Trade |
|---|---|---|---|---|
| **A — TRRS, simplest** | ES8388 **LOUT1/ROUT1** headphone driver, direct | **16–32 Ω** helmet drivers | **4-pole TRRS** ✔ | ground-referenced, shares GND; **lowest SPL** — verify loud enough in-helmet at speed |
| **B — TRRS, louder** | ES8388 **LOUT2/ROUT2** line-out → **single-ended** headphone amp (TPA6132A2 / PAM8908) | 16–32 Ω | **4-pole TRRS** ✔ | still shares GND; more SPL than A; one more IC |
| **C — loudest, not TRRS** | line-out → **BTL** class-D (PAM8403) | 4–8 Ω | **6-pole** (4 spk + mic + GND) ✗ TRRS | most SPL; **loses the neat 3.5 mm harness** |

Options A/B keep the COTS-style TRRS; C is louder but a bigger non-standard connector. **This
is decided by an in-helmet SPL test at road speed, not by default** — the same open item as the
production amp/boost question in `BOM-production.md` (P8).

### TRRS pinout (Options A/B)

| Contact | Signal |
|---|---|
| Tip | Left speaker + |
| Ring 1 | Right speaker + |
| Ring 2 | Mic signal |
| Sleeve | Shared GND (speaker return + mic return) |

Mic and speakers **must not** be on independent grounds here — the shared sleeve is the whole
reason a 4-pole plug suffices.

### PTT, LED, bench power

Unchanged from [`wiring-devkitc-digital.md`](wiring-devkitc-digital.md): PTT on GPIO6, onboard RGB LED on GPIO48, USB-C bench
power (3V3 to codec, VBUS only if an output amp needs 5 V).

---

## Stage B — consumer link

**No change.** WROOM → S3 I2S1 bridge (GPIO2/4/5), priority line (WROOM GPIO22 → S3 GPIO10),
and the mandatory common ground are exactly as in [`wiring-devkitc-digital.md`](wiring-devkitc-digital.md) → Stage B. The
S3 mixes the WROOM stream with intercom and plays it through the ES8388 DAC instead of the
MAX98357A — routing only, no wiring difference on the WROOM side.

---

## S3 pin map — delta vs. `wiring-devkitc-digital.md`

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

```mermaid
graph LR
  subgraph S3["ESP32-S3 DevKitC (WROOM-1U) — mesh + audio"]
    direction TB
    I2S0["I2S0 MCLK/BCLK/WS/DOUT/DIN<br/>13 · 42 · 41 · 14 · 21"]
    I2C["I2C SCL/SDA · 9 / 8"]
    AMPEN["GPIO11 amp mute"]
    I2S1["I2S1 in (from WROOM)"]
  end
  CODEC["ES8388 codec<br/>mic bias + PGA + ADC/DAC"]
  MIC["electret mic (boom)"]
  OUT["output amp (SE, Opt A/B)"]
  SPK["2× speaker 16–32Ω"]
  TRRS(["4-pole TRRS harness"])

  I2S0 --> CODEC
  I2C --> CODEC
  MIC -- "analog + MICBIAS" --> CODEC
  CODEC -- "L/R line/HP out" --> OUT
  AMPEN --> OUT
  OUT --> TRRS
  MIC -. "on same TRRS" .- TRRS
  TRRS --> SPK
  I2S1 -. "WROOM bridge (unchanged)" .-> S3
```

## Assembly order

1. Wire S3 ↔ ES8388: I2S0 (incl. **MCLK**) + I2C + amp-mute. Power the codec rails.
2. Bring up the codec over I2C; confirm it ACKs at 0x10. **If not, stop** — do not run audio.
3. Wire MICBIAS + electret into LINPUT1; wire the chosen output stage (A/B/C) to the harness.
4. Loopback (mic → speaker) to confirm the analog path + AEC.
5. Second node identical; confirm 2-node mesh voice.
6. Stage B (WROOM) exactly as `wiring-devkitc-digital.md`.

## Open items

- **Output stage A vs. B vs. C** — decided by in-helmet SPL test (mirrors `BOM-production.md`
  P8). Picks the connector (TRRS vs. 6-pole) and speaker impedance.
- **Mic bias + PGA gain** — set per the chosen electret capsule; measured, not defaulted.
- **RF/analog layout** — keep the analog mic/bias runs and the harness away from the antenna
  and radio; shield the boom cable. This is the main new layout risk the digital-mic path
  didn't have.
