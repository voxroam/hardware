# BOM — Prototype Node · DevKitC/WROOM-1U · analog mic (ES8388 codec, remote-boom harness)

Alternate to the [prototype BOM](BOM-devkitc-digital.md). Same ESP32-S3 track, same mesh, same firmware
audio policy — **only the mic front-end and the speaker/mic harness change.**

## Why this variant exists

The prototype uses an **INMP441 — a digital I2S MEMS mic.** I2S is a short board-level bus
(BCLK/WS/DATA + power, ~5 conductors, clocked at MHz); it does **not** run reliably down a
helmet-length boom cable next to a 2.4 GHz FHSS radio. So on the prototype the mic must sit
**on the module**, and you cannot build the tidy COTS-style harness (thin boom mic + two
speaker pods on one swappable connector — see the Kinseda teardown in
[`../../docs/reference/competitors.md`](../../docs/reference/competitors.md)).

Commodity intercoms get that harness because they use an **analog electret** on the boom —
analog mic-level signal tolerates a long thin cable. This variant does the same: it moves
mic capture into an **I2S audio codec** (analog mic-bias + PGA + ADC on-chip), so the mic
and both speakers become analog runs on a single keyed connector — while the S3 still sees
one I2S stream and the `esp-sr` AEC path is unchanged (AEC operates on the I2S mic + I2S
reference regardless of whether the mic is digital or analog upstream).

**This is a genuine trade, not a strict upgrade.** You add a codec IC + I2C control + analog
routing to gain a remoteable, swappable boom mic. If you don't need the boom on a long cable,
the [prototype INMP441 path](BOM-devkitc-digital.md) is simpler. Decide before laying out a PCB.

## What changes vs. the prototype BOM

| Prototype (BOM-devkitc-digital.md) | This variant |
|---|---|
| INMP441 (I2S digital mic, **on-module only**) | analog electret/MEMS mic **on a boom cable** |
| — | **ES8388** I2S codec (mic bias + PGA + ADC **and** DAC) |
| MAX98357A drives speakers directly from S3 I2S | codec DAC line-out → **PAM8403** class-D → speakers |
| mic + amp share I2S0 (mic=DIN, amp=DOUT) | S3 ↔ codec over **one I2S + I2C**; codec fans out to analog mic/spk |
| speakers hardwired to amp terminals | mic + 2 speakers on **one 4-pole TRRS** connector |

Everything else — S3 board, antenna, WROOM consumer link, PTT, LED, mesh firmware — is
identical to `BOM-devkitc-digital.md`.

## Delta parts (per node)

| # | Item | Key spec | Qty | ~USD | Note |
|---|---|---|---|---|---|
| A1 | **ES8388** audio codec module | I2S + I2C, stereo ADC/DAC, mic bias + PGA, MCLK slave | 1 | 3 | as used on ESP32-LyraT; `esp-sr` AEC reference designs use this class of codec |
| A2 | **Analog electret mic** (or analog MEMS) on boom | 2-wire electret w/ bias, or 3-wire analog MEMS | 1 | 1 | the part that can live on a long thin cable |
| A3 | **Output stage** — pick by SPL test | **A:** none (ES8388 HP-out direct) · **B:** single-ended HP amp (TPA6132A2 / PAM8908) · **C:** BTL class-D (PAM8403) | 1 | 0–1 | see the connector/output table in [`wiring-devkitc-analog.md`](wiring-devkitc-analog.md) — this choice sets the connector |
| A4 | **Harness connector** | **4-pole 3.5 mm TRRS** (L/R/mic/**shared GND**) for output A/B · **6-pole** for BTL output C | 1 pair | 1 | TRRS needs a **ground-referenced** output; a BTL amp (C) has no shared ground → needs 6 poles |
| A5 | Speaker | **16–32 Ω** (output A/B, headphone-class) · 4–8 Ω (output C, BTL) | 2 | 4 | 2/node, one per ear — **true stereo**, unlike the prototype's mono-parallel pair. Note: **higher impedance than the 8 Ω digital-amp prototype** |

**Remove:** INMP441 (#3) and MAX98357A (#4) from `BOM-devkitc-digital.md`. **Delta ≈ +$4–5/node** over the
prototype, plus the codec's analog design work.

> **Output/connector are coupled — see [`wiring-devkitc-analog.md`](wiring-devkitc-analog.md).** A
> 4-pole TRRS shares one ground across both speakers + mic, so it needs a **ground-referenced
> (single-ended)** output (ES8388 headphone driver, or a single-ended headphone amp). A louder
> **BTL** class-D (PAM8403) has no shared ground → 4 speaker wires → a 6-pole connector, losing
> the tidy TRRS. Decide by an **in-helmet SPL test at road speed**, not by default.

## Trade-offs (state these before choosing)

- **Gain:** remoteable boom mic on a thin cable; **swappable** mic modules (boom vs. inline);
  proper mic bias/PGA and a better ADC than the S3's internal one; native **stereo** speaker
  out (each ear independent) instead of the prototype's mono-parallel pair.
- **Cost:** a codec IC + I2C control code (ES8388 register init) + analog layout (mic bias
  routing, ground/shield discipline against RF). More parts, more that can hum.
- **Unchanged:** mesh, Opus, `esp-sr` AEC/AGC/NS, WROOM consumer link, the two-SoC split.
- **Wiring:** [`wiring-devkitc-analog.md`](wiring-devkitc-analog.md) — S3↔ES8388 I2S+MCLK+I2C map,
  MICBIAS/electret front-end, the output/connector decision table, and TRRS pinout.

## Open items

- Analog vs. digital mic is a **BOM-level decision**, not a wire swap — pick before PCB layout.
- TRRS is fine for a 4-pole analog harness; do **not** attempt to carry I2S over it.
- Mic bias voltage and PGA gain must be set for the chosen electret — no default; measure the
  capsule and set explicitly.
