# Schematics — variant permutation matrix

Every node design is one cell in a **stage/board × audio front-end** grid. One folder per
cell; each folder holds the same file set so any two variants diff cleanly.

## Files in a variant folder

| File | What |
|---|---|
| `bom.md` | parts list + rationale, ordering notes, per-variant deltas |
| `bom.csv` | import-friendly ordering list (same parts, no prose) |
| `wiring.md` | pin-by-pin table |
| `wiring.svg` | matching pin-to-pin diagram (renders on GitHub) |

`production/` differs — it is a custom PCB, not a protoboard wiring job, so instead of
`wiring.*` it carries `platform.md` (shared common-platform spec) + `board-digital.md` /
`board-analog.md` (net-by-net board designs).

## Layering — which file owns which fact

Four layers, each fact in exactly one. The table is owned by
[`harness.md`](harness.md) → **Who owns what** — read it there; it is not repeated here, for the
same reason it exists.

**Do not encode a connector part into `wiring.svg`.** A net diagram survives connector changes
untouched — `devkitc-digital/wiring.svg` needed zero edits when the mic went remote. A diagram
that names a part goes stale silently, because nobody diffs an SVG. The one exception is
*topology* that is electrically load-bearing: `devkitc-analog/wiring.svg` shows a shared-GND
harness because the shared ground is exactly why a BTL output stage does not fit — but it names
no pole count, since that is still SPL-gated.

## The grid

**Axes:** stage/board (how it's built) × audio front-end (how mic/speaker attach).

> **Exactly one cell has ever been powered on: `devkitc-digital`.** Everything else in this
> matrix is paper — no board procured, nothing assembled, nothing measured. A folder being
> *complete* means its **documentation** is complete; it does not mean the variant works. The
> **analog column has no working firmware either** — its `audio_es8388.c` backend is a TODO, so
> those cells cannot be built even with parts in hand.

| stage ↓ / front-end → | **digital** — INMP441 I2S mic + MAX98357A | **analog** — ES8388 codec + electret boom + TRRS |
|---|---|---|
| **devkitc** — ESP32-S3-DevKitC (WROOM-1U), reference prototype | [`devkitc-digital/`](devkitc-digital/) — **BUILT · the only tested cell** | [`devkitc-analog/`](devkitc-analog/) — **paper.** Docs partial (`bom.csv` stub); firmware `audio_es8388.c` is TODO |
| **xiao** — Seeed XIAO ESP32-S3, compact prototype | [`xiao-digital/`](xiao-digital/) — **paper.** Docs complete + pin map exists, but no XIAO or QT Py procured | [`xiao-analog/`](xiao-analog/) — **paper, stub, may be infeasible** |
| **production** — custom PCB + 1S battery | [`production/board-digital.md`](production/board-digital.md) — **paper** | [`production/board-analog.md`](production/board-analog.md) — **paper** |

### What "BUILT" covers, and what it doesn't

`devkitc-digital` is two bench units (ESP32-S3 DevKitC + classic ESP32-WROOM each). Even here,
built ≠ finished — the honest per-feature split (works / rough / broken) is owned by
[`firmware/mesh-node/README.md`](https://github.com/voxroam/firmware/blob/main/mesh-node/README.md).
Notably the **AEC runs but does not cancel real acoustic echo**, and the mesh is proven at **two**
nodes, not eight.

### Why the others are paper

- **`xiao-*`** — nothing blocks them technically; the XIAO pin map is written and `xiao-digital`
  shares 100 % of firmware logic with the reference. They are simply **not the priority**: the
  compact board buys enclosure volume, and volume is gated on the draw measurement that has not
  happened. `xiao-analog` additionally may not fit the pin budget at all.
- **`*-analog`** — the analog column is the **fallback, not the plan** (see below). Building it
  before the wind test would be building the branch you expect not to take.
- **`production/`** — gated on the prototype. See [`production/README.md`](production/README.md).

Production shares one [`production/bom.md`](production/bom.md) (power/compute) +
[`production/platform.md`](production/platform.md) across both front-ends; only the board file
differs.

## Known gaps

Marked here rather than silently absent — per the project's no-silent-default rule.

| Gap | Status |
|---|---|
| `xiao-analog/` | **Not specified, and lowest priority** — it is the analog column (now the fallback) *and* may be infeasible on the XIAO pin budget. Stub only. Do not spec it unless the wind test flips the column below. |
| `devkitc-analog/bom.csv`, `xiao-analog/bom.csv` | **Stub.** The analog variants have no ordering CSV; the digital ones do. |
| `xiao-analog/wiring.svg` | **Absent.** No diagram until the variant is specified. |
| ~~Harness wire gauge (AWG)~~ | **Closed** — see [`harness.md`](harness.md). Gauge is mechanically driven at these lengths/currents; no measurement gated it. |

## Column decision: **digital is the default**

The front-end column is decided **by default, not by proof** — build digital; keep analog as
the documented fallback. Only one test can overturn it, and it is named below.

**Why digital:**

- **The mic is the only real decision — the rest cascades.** An analog mic forces a codec for
  bias/PGA/ADC; once there is a codec there is its DAC, so the output becomes analog line-level
  into a separate amp. Hence the naming: `<board>-<mic-front-end>`. The **speaker is analog in
  every permutation** regardless (it is a voice coil) — that is not the axis. What differs is
  *where the D/A sits*: digital keeps I2S all the way into the MAX98357A (DAC inside the amp);
  analog converts early in the ES8388 and routes analog across the board.
- **EMI immunity next to a class-D switcher and a 2.4 GHz radio.** A digital mic is immune from
  the capsule; a high-Z analog mic line is not, and that is the most miserable class of bug in
  this build to diagnose.
- **Its one structural weakness does not bite here.** Digital's limit is cable length, and the
  run is ~15–20 cm (left-cheek module → left mouth corner). See [`harness.md`](harness.md).
- **Fewer parts, least RF risk, and it is the only built path** — two-node mesh voice works on
  it; the AEC runs but does not cancel real echo. The analog track is paper. Burden of proof sits on analog.
- The analog variant's "swappable COTS harness" edge is **weaker than it reads**: J4 is a
  connector too, so the digital mic is also swappable — just a fatter cable and a second plug.

**The named flip condition — wind noise at road speed.** INMP441 is **omnidirectional**.
Commercial moto intercoms overwhelmingly use **noise-cancelling (pressure-gradient)** electrets,
because at ~100 km/h a differential capsule rejects diffuse wind in a way an omni physically
cannot. Off-axis placement + foam windscreen + esp-sr NS may not close that gap.

This is **acoustic — settle it by test, not argument.** Fold it into the same in-helmet,
at-road-speed session that already gates the output stage (`production/board-analog.md` A3):

> **Does the omni MEMS survive wind at speed?**

If it fails, the remedy is **not** an automatic switch to the analog column — it is the
narrower question *"does a directional capsule fix it?"*. Only if that also fails does the
electret/codec track win on merit.

## Other open decisions that pick a cell

See [`../README.md`](../README.md) and [`production/bom.md`](production/bom.md):

- **DevKitC vs. XIAO** — picks the prototype row; production supersedes both. Note
  [`xiao-analog/`](xiao-analog/) may be **infeasible**, not merely unwritten (pin budget).
- **Node draw measurement** — gates cell capacity, which gates the enclosure, which gates
  the production row. Blocking.
