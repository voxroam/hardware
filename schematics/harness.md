# Harness — cable class, gauge, connectors

The **cable, and the socket it terminates in**. This file is authoritative for connector
*selection* (part, pitch, poles), cable class, gauge, twist/shield scheme, and the cross-plug
distinctness rule.

## Who owns what — do not restate across layers

Each fact lives in exactly one layer. The mic contradiction that produced the 2026-07-14
correction (a board doc claiming "mic on-board" while the cable map drew a 30 cm remote run)
came from two files owning one fact. Keep the split:

| Layer | Owner | Fact |
|---|---|---|
| **Net** | `<variant>/wiring.svg` + `wiring.md` | pin → pin. **Connector-agnostic** — a net diagram does not change when a wire moves onto a connector |
| **Cable + socket** | **this file** | class, gauge, twist/shield, connector part, distinctness |
| **Board side** | `production/board-*.md`, `production/platform.md` | connector **ref** (J2/J3/J4) + **pin assignment** + footprint/keepout |
| **Spatial** | [`../enclosure/assembly-cable-map.svg`](../enclosure/assembly-cable-map.svg) | lengths, placement, EMI routing — **authoritative for lengths** |

Evidence the split works: when the digital mic moved from on-board to remote,
`devkitc-digital/wiring.svg` needed **zero** edits (it is a pure net), while the board doc that
owned the physical claim needed four.

## Gauge here is a mechanical choice, not an electrical one

At the documented run lengths (≤ 35 cm) and node currents (< 2 A), voltage drop is 1–2 orders
below anything that matters:

| Line | Worst case | Drop | Verdict |
|---|---|---|---|
| Speaker | 24 AWG, 35 cm, 0.9 A | round trip = 0.7 m of conductor → ~**0.06 Ω** series vs a 4 Ω load ≈ **0.13 dB** | inaudible |
| Cell | 20 AWG, ~10 cm, 2 A | **~5 mV** | irrelevant |

So gauge is set by **flex-fatigue, crimp fit and EMI practice**, not by current — and one gauge
per line covers the whole open decision space (24 AWG is right whether the output stage lands on
ES8388 HP-out at tens of mA or PAM8403 BTL at ~1 A).

**No measurement gates gauge.** The open measurements gate *other* parameters — see
[What is gated](#what-is-gated) at the bottom. Do not treat the numbers here as placeholders
waiting on a bench result; they are not.

## Material — every line

**Silicone insulation, high strand count.** No solid core, no PVC. Vehicle vibration + heat +
repeated helmet flex is a flex-fatigue environment; stranded silicone is the requirement, and
it applies to every line below without exception.

## Invariant core — all variants

These do not change across any cell of the [variant matrix](README.md).

**Lengths are not listed in this file.** They are owned by
[`../enclosure/assembly-cable-map.svg`](../enclosure/assembly-cable-map.svg), which the table at
the top of this file names authoritative for them — restating them here is exactly the two-owners
pattern that produced the mic correction. Where a length is discussed below it is as *rationale*
for a cable-class choice, not as the spec.

| Line | Conductors | Cable | Gauge | Connector |
|---|---|---|---|---|
| **Antenna** | coax | **RG178** | n/a | U.FL → **SMA/RP-SMA bulkhead** |
| **Inter-board** (S3 ↔ WROOM: I2S bridge + UART) | 6–8 | twisted | **28–30 AWG** | **JST-GH** locking, per board edge |
| **Prog / debug** | 6 | — | **28 AWG** | 6-pin 0.1″, FTDI-basic pinout |

- **Antenna:** strain-relieve the U.FL end — it is the fragile connector, and the cable map
  already routes the feed vertically up the rear shell, off the skull.
- **Inter-board:** interleave **GND between BCLK / WS / DATA**. This is not theory — it is the
  fix that resolved the Stage-B bridge crosstalk on the bench. Keep the run short.
- **Prog:** every variant keeps the WROOM consumer link, so every variant has this. Must remain
  reachable with the case open without prying the board sandwich apart.

## Front-end deltas

### Digital (INMP441 I2S mic + MAX98357A)

| Line | Conductors | Cable | Gauge | Connector |
|---|---|---|---|---|
| **Mic (I2S, remote)** | 8 | **4 twisted pairs**: BCLK/GND, WS/GND, SD/GND, VDD/GND | **28 AWG** | **JST-GH 8-pin** (1.25 mm, locking) |
| **Speaker** | 2 | twisted pair | **24 AWG** | **JST-PH 2-pin** (2.0 mm) |

**Geometry.** Module on the **left cheek, external clamp**; mic at the **left mouth corner,
off-axis** (off the breath axis — that is what defeats plosives; the foam windscreen and
staying out of the chin-vent airflow handle wind, not plosives). Straight-line is ~8–12 cm;
with the shell gland, strain relief and a service loop, the real run is **~15–20 cm** — about
half the ≤ 30 cm budget. The ≤ 50 cm "absolute, with care" case does not arise.

Mic run rules (from the cable map — honor all of them):

- **33 Ω series on BCLK/WS** at the module end.
- **Decouple VDD and strap L/R at the mic**, not at the module.
- A GND return **per clock** — that is why this is 8 conductors, not 6. L/R strapping at the
  mic frees a pin; per-clock returns spend them.
- **SD fails first** — watch for frame glitches when qualifying a cable.
- 16-bit slots → 512 kHz BCLK.

> **Why the mitigations survive the short run.** At ~15–20 cm, length is *not* the
> signal-integrity risk — 512 kHz over 20 cm has enormous margin. The pairs and series
> resistors are there because the run passes within inches of a **class-D switcher and a
> 2.4 GHz antenna**. They are justified by EMI proximity, not by distance, so do not drop them
> on the grounds that "the cable is short." The cable map's rule stands: never bundle mic I2S
> with speaker or antenna — cross at 90°.

### Analog (ES8388 codec + electret boom)

| Line | Conductors | Cable | Gauge | Connector |
|---|---|---|---|---|
| **Mic (electret, remote)** | 2–3 **+ shield** | **shielded** — mandatory | 28 AWG | on the harness connector below |
| **Speaker** | **2 per channel + shared GND** (output A/B) · **4 total, 2 dedicated per channel** (output C — no shared GND) | twisted pair | **24 AWG** | on the harness connector below |
| **Harness (mic + speakers, one connector)** | 4 or 6 pole | — | — | **4-pole TRRS** (output A/B) · **6-pole** (output C) |

- **Shielding is a cable-class requirement, not a gauge one.** The electret is a high-impedance
  analog source next to a class-D switcher and a 2.4 GHz radio. Ground the shield at the
  **board end only** — both ends makes a ground loop.
- **The output stage changes the speaker NET, not just the pole count.** A/B (ES8388 HP-out /
  single-ended amp) are ground-referenced: both speakers and the mic share one return, which is
  the whole reason 4 poles suffice. C (PAM8403 **BTL**) has **no shared ground** — each speaker
  is driven between two anti-phase pins, so L and R each need their **own pair** and the mic has
  no speaker ground to share. That is 6 poles *because the wiring is different*, not a wider
  plug on the same wires. **A C-option amp must never be plugged into an A/B shared-GND
  harness** — the sleeve would short one output pin per channel to the mic return. Build the
  harness only after the stage is decided; see [What is gated](#what-is-gated) and the A/B/C
  table in [`production/board-analog.md`](production/board-analog.md) → Output stage A2.

## Stage deltas

| Stage | Cell line |
|---|---|
| **devkitc** | **None.** Runs on USB bench power — there is no cell, so no cell lead and no gauge. |
| **xiao** | **Not ours.** The board charges its own cell at its onboard BAT pads. |
| **production** | 2 cond · **20 AWG** · **JST-VH 2-pin** (3.96 mm) · internal, inside the enclosure. ~1.5–2 A peak as the cell sags. |

## Connector distinctness — cross-plug prevention

Every external connector differs in **both pitch and pin count**, so none can mate with another:

| Line | Connector | Pitch | Poles |
|---|---|---|---|
| Cell (production) | JST-VH | 3.96 mm | 2 |
| Speaker | JST-PH | 2.0 mm | 2 |
| Mic (digital) | JST-GH | 1.25 mm | 8 |
| Antenna | SMA / RP-SMA | screw | — |
| Charge | USB-C | — | — |

> **Why the cell is VH — do not "simplify" it back to PH.** The design originally specified
> **JST-PH 2.0** for the cell (`platform.md` J2) *and* a 2-pin JST for the speaker
> (`board-digital.md` J3) — the same connector. They were mate-compatible: a 4.2 V cell could be
> plugged into the amp output, or the speaker across the cell terminals. Corrected 2026-07-14:
> **the cell (J2) moved to VH; the speaker (J3) stays PH and must** — moving *both* to VH would
> just recreate the mis-mate at a new pitch. **Distinct pitch is the guard — pole count is not**,
> because cell and speaker are both 2-pin and always will be.

## What is gated

Recorded explicitly rather than left as silent absence.

| Parameter | Gated on | Where |
|---|---|---|
| Cell **capacity** (not gauge) | node average draw — current shunt on a live 2-node link | [`production/bom.md`](production/bom.md) |
| Output **stage** + harness **connector poles** (not gauge) | in-helmet SPL test at road speed | [`production/board-analog.md`](production/board-analog.md) A3 |
| **Nothing about gauge** | — | see the top of this file |

If the draw measurement returns a peak far above ~2 A, revisit the cell line only — it is the
one row where a surprise would move a number.
