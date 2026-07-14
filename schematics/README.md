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

**Cross-cutting:** [`harness.md`](harness.md) specifies the wire *between* the connectors —
cable class, gauge, and connector distinctness — with an invariant core plus per-variant
deltas. Lengths and EMI routing live in
[`../enclosure/assembly-cable-map.svg`](../enclosure/assembly-cable-map.svg).

## The grid

**Axes:** stage/board (how it's built) × audio front-end (how mic/speaker attach).

| stage ↓ / front-end → | **digital** — INMP441 I2S mic + MAX98357A | **analog** — ES8388 codec + electret boom + TRRS |
|---|---|---|
| **devkitc** — ESP32-S3-DevKitC (WROOM-1U), reference prototype | [`devkitc-digital/`](devkitc-digital/) — complete | [`devkitc-analog/`](devkitc-analog/) — no `bom.csv` |
| **xiao** — Seeed XIAO ESP32-S3, compact prototype | [`xiao-digital/`](xiao-digital/) — complete | [`xiao-analog/`](xiao-analog/) — **stub, unspecified** |
| **production** — custom PCB + 1S battery | [`production/board-digital.md`](production/board-digital.md) | [`production/board-analog.md`](production/board-analog.md) |

Production shares one [`production/bom.md`](production/bom.md) (power/compute) +
[`production/platform.md`](production/platform.md) across both front-ends; only the board file
differs.

## Known gaps

Marked here rather than silently absent — per the project's no-silent-default rule.

| Gap | Status |
|---|---|
| `xiao-analog/` | **Not specified.** Stub only. Derive from `xiao-digital/` (board/pin map) + `devkitc-analog/` (ES8388 front-end). Blocked on the front-end decision below. |
| `devkitc-analog/bom.csv`, `xiao-analog/bom.csv` | **Stub.** The analog variants have no ordering CSV; the digital ones do. |
| `xiao-analog/wiring.svg` | **Absent.** No diagram until the variant is specified. |
| ~~Harness wire gauge (AWG)~~ | **Closed** — see [`harness.md`](harness.md). Gauge is mechanically driven at these lengths/currents; no measurement gated it. |

## Open decisions that pick a cell

These gate which column/row actually gets built — see [`../README.md`](../README.md) and
[`production/bom.md`](production/bom.md):

- **Digital vs. analog front-end** — picks the column. Not decided.
- **DevKitC vs. XIAO** — picks the prototype row; production supersedes both.
- **Node draw measurement** — gates cell capacity, which gates the enclosure, which gates
  the production row. Blocking.
