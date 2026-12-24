# Voxroam — Hardware

Schematics, PCB, and 3D-printable helmet mounts for
[Voxroam](https://github.com/voxroam/firmware) — an open-source 2–8 node
self-healing voice mesh intercom.

Full system spec and protocol: see the
[firmware repo README](https://github.com/voxroam/firmware#readme). (Absolute URL on purpose —
this is a separate repository, so a relative `../firmware/…` link resolves only in a local
side-by-side checkout and 404s on GitHub.)

## Status

**Looking for contributors.** Active development paused in 2026-07: the author currently
has little time for it, and the repositories are published so others can carry the work
forward. Open work and how to get involved are in the
[firmware README](https://github.com/voxroam/firmware#picking-this-up).

One variant has been built: `devkitc-digital`, two hand-wired bench units (ESP32-S3 DevKitC
plus a classic ESP32 for the phone link, I2S MEMS mic, MAX98357A amplifier). Every other
variant, the production board, and the PCB are paper: nothing procured, assembled, or
measured. The enclosure is a placeholder model. Current draw, SPL, and wind noise are
unmeasured. See [`schematics/README.md`](schematics/README.md) for the per-variant state.

## Layout

One folder per variant, on two axes — **stage/board × audio front-end**. The full grid, and
which cells are still gaps, is in [`schematics/README.md`](schematics/README.md).

```
schematics/   # BOMs, wiring tables, connection diagrams — one folder per variant
  README.md          # permutation matrix (stage x front-end) + gaps
  # Prototype variants named <board>-<mic-front-end>; the intended file set per folder is:
  #   bom.md . bom.csv . wiring.md . wiring.svg
  # Not every folder is complete — recorded gaps (stub CSVs, missing wiring.svg) are
  # listed in schematics/README.md → Known gaps.
  devkitc-digital/   # reference: ESP32-S3-DevKitC (WROOM-1U) + INMP441 digital mic
  devkitc-analog/    # DevKitC + ES8388 codec + electret boom mic
  xiao-digital/      # compact Seeed XIAO ESP32-S3 + INMP441 digital mic
  xiao-analog/       # stub — permutation not yet specified
  production/        # custom PCB + 1S battery/charge/protection (post-validation)
    bom.md           # battery/charge/protection + compute BOM
    platform.md      # shared common-platform spec (compute, power/BEC, RF, stackup)
    board-digital.md # digital front-end board (INMP441 + MAX98357A)
    board-analog.md  # analog front-end board (ES8388 + electret)
pcb/          # KiCad projects + gerbers — later, after protoboard validation
enclosure/    # 3D-printable helmet mounts (STL/STEP)
  clamshell-devkitc.scad   # parametric protoboard clamshell (OpenSCAD)
  assembly-cable-map.svg   # full-face helmet layout: module + mic/speaker/antenna runs, max cable lengths, TPU tips
  size-estimate.md         # rough module envelope (battery-dominated planning number, not a spec)
```

## First build

Prototype node: **ESP32-S3 dev boards + INMP441/MAX98357A modules on protoboard, USB bench
power.** See [`schematics/devkitc-digital/bom.md`](schematics/devkitc-digital/bom.md) to order and
[`schematics/devkitc-digital/wiring.md`](schematics/devkitc-digital/wiring.md) to assemble. One node per helmet; build ≥ 2
to test a link. A custom PCB with battery/charge/protection comes after the protoboard design
is validated — see [`schematics/production/bom.md`](schematics/production/bom.md). The
**digital mic front-end is the default pick** (validated, EMI-immune, and its cable-length
limit does not bite at the ~15–20 cm cheek-to-mouth run); the analog-mic variant
[`schematics/devkitc-analog/bom.md`](schematics/devkitc-analog/bom.md) is the documented
fallback, flipped only if the omni MEMS loses to wind at road speed — see
[`schematics/README.md`](schematics/README.md) → column decision. For a compact board
(Seeed XIAO ESP32-S3, onboard LiPo charging) with the same digital front-end, see
[`schematics/xiao-digital/bom.md`](schematics/xiao-digital/bom.md) — it replaces the S3 only; the
classic-ESP32 consumer link still applies (a **QT Py ESP32 Pico** on this row, not the WROOM
DevKit).

## Prototype building blocks (ESP32-S3 track)

- Mic: INMP441 (I2S MEMS)
- Amp: MAX98357A (I2S class-D)
- Consumer link: separate Bluetooth SoC (ESP32-WROOM) as A2DP/HFP sink
- Priority signalling: single active-LOW GPIO, consumer SoC → mesh SoC
- Battery: replaceable standard LiPo / 18650 (repairability is a project differentiator)
- Optional: dedicated audio-codec/AEC chip — the platform-agnostic path for echo
  cancellation (removes the least-portable firmware port)

## Regulatory note

A 2.4 GHz transmitter you build for yourself is one thing; assembled units or hardware you
**distribute** fall under FCC Part 15 (US) / RED CE (EU) and require testing/certification.
This project publishes designs, not certified radios — builders are responsible for
compliance in their jurisdiction.

## Licensing

- **Schematics, PCB** (`schematics/`, `pcb/`): CERN-OHL-S v2 — see [`LICENSE`](LICENSE)
- **3D-printable enclosures** (`enclosure/`): CC-BY-SA 4.0 — see
  [`LICENSE-enclosure.txt`](LICENSE-enclosure.txt)
