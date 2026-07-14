# BOM — Prototype Node · DevKitC/WROOM-1U · analog mic (ES8388 codec, remote-boom harness)

Alternate to the [prototype BOM](../devkitc-digital/bom.md). Same ESP32-S3 track, same mesh, same firmware
audio policy — **only the mic front-end and the speaker/mic harness change.**

> **Status: fallback, not the default (2026-07-14).** The digital column is the pick — it is
> validated, EMI-immune, and its cable-length weakness does not bite at the ~15–20 cm
> cheek-to-mouth run. This track stays specified because **one test can flip it**: whether the
> omni MEMS survives wind at road speed, where a noise-cancelling electret would win. See
> [`../README.md`](../README.md) → column decision. Do not build this on preference; build it if
> that test fails and a directional capsule does not rescue the digital path.

## Why this variant exists

> **Corrected 2026-07-14.** This section previously claimed I2S is "clocked at MHz" and cannot
> run down a boom, so the digital mic "must sit on the module." **Both claims were wrong.** At
> 16 kHz / 16-bit stereo the BCLK is **512 kHz**, not MHz, and the digital variant now runs a
> **remote mic at ~15–20 cm** (left-cheek module → left mouth corner) — see
> [`../harness.md`](../harness.md). The case for this variant is real but **narrower** than
> what was written here.

The prototype uses an **INMP441 — a digital I2S MEMS mic.** I2S is a clocked multi-wire bus
(BCLK/WS/DATA + power + a GND return per clock ≈ 8 conductors). It runs fine at helmet
cheek-to-mouth distance with twisted pairs and series termination, but it does not scale: the
cable is fat, it needs per-clock returns, and every extra centimetre spends margin next to a
class-D switcher and a 2.4 GHz radio.

An **analog electret** carries a mic-level signal on 2–3 shielded conductors that tolerates a
long, thin, flexible cable. This variant moves mic capture into an **I2S audio codec** (analog
mic-bias + PGA + ADC on-chip), so the mic and both speakers become analog runs on a **single
keyed COTS-style connector** (thin boom mic + two speaker pods — the arrangement commodity moto
intercoms ship; observed in an unpublished internal teardown of a Kinseda unit, recorded here as
provenance, not as a citable source) — while the
S3 still sees one I2S stream and the `esp-sr` AEC path is unchanged (AEC operates on the I2S
mic + I2S reference regardless of whether the mic is digital or analog upstream).

**What this variant actually buys** (now that "digital can't go remote" is off the table):

- **One connector for the whole harness** — mic + both speakers on 4 poles, vs. the digital
  board's two connectors (J3 speakers + J4 8-pin mic).
- **A thin, flexible boom cable** — 2–3 shielded conductors vs. 8.
- **Runs beyond ~30 cm** — matters if the module moves off the cheek, or for the car scope
  where cable lengths stop being helmet-bounded.

**The cost:** a codec IC + I2C control + analog routing, and the electret run **must be
shielded** (high-Z analog beside a switcher and a radio) — a burden the digital board simply
does not have. **This is a genuine trade, not a strict upgrade.** If a ~20 cm cheek-to-mouth
run and two connectors are acceptable, the [digital path](../devkitc-digital/bom.md) is
simpler and less RF-risky. **Already decided — digital** (2026-07-14); this track builds only if
the wind test flips it.

## What changes vs. the prototype BOM

| Prototype (devkitc-digital/bom.md) | This variant |
|---|---|
| INMP441 (I2S digital mic, **remote ≤ 30 cm**, 8-cond twisted, own connector) | analog electret/MEMS mic **on a thin shielded boom cable** — runs past the digital track's ~30 cm limit; **its own limit is unmeasured** (a high-Z electret line has real cable-capacitance/noise limits — do not read this as "any length") |
| — | **ES8388** I2S codec (mic bias + PGA + ADC **and** DAC) |
| MAX98357A drives speakers directly from S3 I2S | codec DAC line-out → **PAM8403** class-D → speakers |
| mic + amp share I2S0 (mic=DIN, amp=DOUT) | S3 ↔ codec over **one I2S + I2C**; codec fans out to analog mic/spk |
| speakers hardwired to amp terminals | mic + 2 speakers on **one 4-pole TRRS** connector |

Everything else — S3 board, antenna, WROOM consumer link, PTT, LED, mesh firmware — is
identical to `devkitc-digital/bom.md`.

## Delta parts (per node)

| # | Item | Key spec | Qty | ~USD | Note |
|---|---|---|---|---|---|
| A1 | **ES8388** audio codec module | I2S + I2C, stereo ADC/DAC, mic bias + PGA, MCLK slave | 1 | 3 | as used on ESP32-LyraT; `esp-sr` AEC reference designs use this class of codec |
| A2 | **Analog electret mic** (or analog MEMS) on boom | 2-wire electret w/ bias, or 3-wire analog MEMS | 1 | 1 | the part that can live on a long thin cable |
| A3 | **Output stage** — pick by SPL test | **A:** none (ES8388 HP-out direct) · **B:** single-ended HP amp (TPA6132A2 / PAM8908) · **C:** BTL class-D (PAM8403) | 1 | 0–1 | **A/B/C table:** [`../production/board-analog.md`](../production/board-analog.md) → Output stage A2. This choice sets the **speaker net** (C has no shared GND), and through it the connector |
| A4 | **Harness connector** | **4-pole 3.5 mm TRRS** (L/R/mic/**shared GND**) for output A/B · **6-pole** for BTL output C | 1 pair | 1 | TRRS needs a **ground-referenced** output; a BTL amp (C) has no shared ground → needs 6 poles |
| A5 | Speaker | **16–32 Ω** (output A/B, headphone-class) · 4–8 Ω (output C, BTL) | 2 | 4 | 2/node, one per ear — **true stereo**, unlike the prototype's mono-parallel pair. Note: **higher impedance than the 8 Ω digital-amp prototype** |

**Remove:** INMP441 (#3) and MAX98357A (#4) from `devkitc-digital/bom.md`. **Delta ≈ +$4–5/node** over the
prototype, plus the codec's analog design work.

> **Output stage and harness are coupled — table in
> [`../production/board-analog.md`](../production/board-analog.md) → Output stage A2.** A 4-pole
> TRRS shares one ground across both speakers + mic, so it needs a **ground-referenced
> (single-ended)** output (ES8388 headphone driver, or a single-ended headphone amp). A louder
> **BTL** class-D (PAM8403) has **no shared ground**: L and R each need their own pair, so the
> **speaker net changes, not just the connector** — a BTL stage must never be plugged into a
> shared-GND harness. Decide by an **in-helmet SPL test at road speed**, not by default.

## Trade-offs (state these before choosing)

- **Gain:** a boom mic on a thin shielded cable, on **one** harness connector instead of two;
  proper mic bias/PGA and a better ADC than the S3's internal one; native **stereo** speaker
  out (each ear independent) instead of the prototype's mono-parallel pair. **Not a gain:
  "swappable mic modules"** — the digital board's J4 is a connector too, so its mic is equally
  swappable, just on a fatter cable and a second plug ([`../README.md`](../README.md) → column
  decision).
- **Cost:** a codec IC + I2C control code (ES8388 register init) + analog layout (mic bias
  routing, ground/shield discipline against RF). More parts, more that can hum.
- **Unchanged:** mesh, Opus, `esp-sr` AEC/AGC/NS, WROOM consumer link, the two-SoC split.
- **Wiring:** [`devkitc-analog/wiring.md`](wiring.md) — S3↔ES8388 I2S+MCLK+I2C map and the
  MICBIAS/electret front-end (nets only; the output-stage table lives in
  [`../production/board-analog.md`](../production/board-analog.md), the connector in
  [`../harness.md`](../harness.md)).

## Open items

- Analog vs. digital mic is a **BOM-level decision**, not a wire swap — and it is **decided:
  digital** (2026-07-14). This track builds only if the wind test flips it; see the status block
  at the top of this file.
- TRRS is fine for a 4-pole analog harness; do **not** attempt to carry I2S over it.
- Mic bias voltage and PGA gain must be set for the chosen electret — no default; measure the
  capsule and set explicitly.
