# BOM — XIAO ESP32-S3 + analog front-end (ES8388 + electret boom)

> **STUB — this permutation is not specified.** It exists to mark the gap in the
> [variant matrix](../README.md), not to be built from.

## What this cell would be

The compact-board row × analog-front-end column: Seeed XIAO ESP32-S3 as the mesh SoC, with the
ES8388 codec + electret boom mic + a single shared-GND harness connector (poles output-stage
gated — see [`../harness.md`](../harness.md)) instead of INMP441/MAX98357A.

## How to derive it (do not guess — compose from the two specified neighbours)

| Take from | What |
|---|---|
| [`../xiao-digital/bom.md`](../xiao-digital/bom.md) | board choice, pin budget, onboard LiPo charging, the classic-ESP32 consumer link (**QT Py ESP32 Pico** on this row, not the WROOM DevKit) |
| [`../devkitc-analog/bom.md`](../devkitc-analog/bom.md) | ES8388 codec, electret boom, output stage, harness connector (poles gated) |

## Why it is blocked

- **Pin budget.** The XIAO exposes 11 header pins and the digital variant uses **10 of them**;
  the only spare is **D2/GPIO3**, which is strapping-restricted (`../xiao-digital/wiring.md`).
  ES8388 adds an I2C control bus (SDA/SCL) on top of I2S — two pins, against one restricted
  spare — so **this may not fit.** That must be worked out before this BOM means anything.
- **It is the fallback column.** The front-end decision is **made — digital** (2026-07-14); this
  cell is the analog column *and* the compact row, so it is the lowest-priority variant in the
  matrix. Spec it only if the wind test flips the column — see
  [`../README.md`](../README.md) → column decision.

Do not populate this file with assumed parts. Resolve the pin budget first.
