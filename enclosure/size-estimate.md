# Module size estimate (rough envelope — not a spec)

First-order size of the helmet-clamp module, so it doesn't get recalculated from scratch. This
is an **estimate, battery-dominated, and gated on decisions not yet made** (cell choice, PCB
density, enclosure). Treat as a planning envelope, not a dimension to build to.

External parts — mic, speakers, antenna whip — live on the harness and **do not** count toward
module size. Inside the clamp: the PCB (2× ESP32 modules + power + audio) and the cell. For where
those harness parts sit in a full-face helmet and the max cable length each tolerates, see
[`assembly-cable-map.svg`](assembly-cable-map.svg).

## PCB electronics area

Double-sided assembly, both audio front-ends land in a similar area:

| Block | Parts | ~Area |
|---|---|---|
| Compute | 2× WROOM modules (each ~18 × 25.5 mm) + antenna keepouts | ~40 × 35 mm |
| Power | BQ24074, buck/BEC, PCM, MAX17048, USB-C, caps | ~20 × 30 mm |
| Audio | tiny (digital: INMP441 + MAX98357A) · ~20 mm sq (analog: ES8388 QFN) | ~15–20 mm sq |

**→ PCB ≈ 40–45 × 50–60 mm, ~8–10 mm tall with components.**

## Module envelope — battery sets it

Stacked PCB-over-cell, + ~2 mm enclosure walls + clip:

| Cell | Cell size (mm) | Est. module L × W × Thick (mm) | Driver |
|---|---|---|---|
| JS 805080 pouch (4000 mAh) | 80 × 50 × 8 | **~85 × 55 × 22** | battery length |
| pouch 2000 mAh (803860) | 60 × 38 × 8 | **~62 × 52 × 20** | PCB |
| 18650 (3400 mAh) | 65 × 18 Ø | **~70 × 45 × 24** | cylinder thickness |

**Headline: ~60–85 × 45–55 × 20–25 mm** (deck-of-cards footprint). Weight ~80–110 g
(cell ~45–65 g + PCB/enclosure ~30–40 g).

## Why bigger than a commercial clamp unit (~70 × 50 × 25 mm)

Similar footprint, but chunkier/longer because this design carries **two ESP32 radios** where a
commercial unit has one BT SoC, and needs a **larger battery** for the same runtime (the
power-efficiency gap — see [`../../../docs/reference/competitors.md`](../../docs/reference/competitors.md)).

## Levers to shrink it

- **Measure draw, then use the smallest cell that meets the runtime target** — the 805080's
  4000 mAh is likely overkill; a smaller pouch moves you to the ~62 × 52 × 20 mm end.
- **Dense 4-layer double-sided PCB** so the electronics fit under the battery footprint rather
  than beside it.

## Gated on (same open items as the rest of the hardware)

- **Draw measurement → cell capacity → cell size** — the dominant size variable
  ([`../schematics/production/bom.md`](../schematics/production/bom.md)).
- **Cell form factor** (pouch vs. 18650) — this doc and the enclosure decide it together.
- **PCB layout density** — not done; determines whether PCB fits under or beside the cell.
- **Digital vs. analog front-end** — minor size effect (audio block), but picks the board.
