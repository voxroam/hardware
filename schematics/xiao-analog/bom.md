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
| [`../xiao-digital/bom.md`](../xiao-digital/bom.md) | board choice, pin budget, onboard LiPo charging, the WROOM consumer link |
| [`../devkitc-analog/bom.md`](../devkitc-analog/bom.md) | ES8388 codec, electret boom, output stage, harness connector (poles gated) |

## Why it is blocked

- **Pin budget.** The XIAO exposes 11 header pins and the digital variant already uses all of
  them (`../xiao-digital/wiring.md`). ES8388 adds an I2C control bus (SDA/SCL) on top of I2S —
  **this may not fit.** That must be worked out before this BOM means anything.
- **Front-end decision is open** (digital vs. analog) — see [`../README.md`](../README.md).

Do not populate this file with assumed parts. Resolve the pin budget first.
