# Open Mesh Intercom — Hardware

Schematics, PCB, and 3D-printable helmet mounts for the [Open Mesh
Intercom](../firmware/README.md) — an open-source 2–8 node self-healing voice mesh
intercom.

Full system spec and protocol: see the **firmware** repo README.

## Status

Specification stage. No committed hardware yet. The SoC/radio platform is an open decision
(trade study in the firmware README) — ESP32-S3 is the recommended default, and the
firmware's bounded port layer keeps it swappable, so a board revision is not locked to one
SoC.

## Layout

```
schematics/   # BOMs, wiring tables, Mermaid connection diagrams (KiCad to follow)
  # Prototype variants named <board>-<mic-front-end>; each has a BOM + wiring + diagram:
  BOM-devkitc-digital.md            # reference: ESP32-S3-DevKitC (WROOM-1U) + INMP441 digital mic
  BOM-devkitc-analog.md             # DevKitC + ES8388 codec + electret boom mic
  BOM-xiao-digital.md               # compact Seeed XIAO ESP32-S3 + INMP441 digital mic
  BOM-production.md                 # custom PCB + 1S battery/charge/protection (post-validation)
  wiring-devkitc-digital.md         # pin-by-pin per variant
  wiring-devkitc-analog.md
  wiring-xiao-digital.md
  node-wiring-*.svg                 # matching pin-to-pin schematic per variant (renders on GitHub)
  bom-*.csv                         # import-friendly ordering lists per variant
pcb/          # board-level schematic designs (net-by-net + layout constraints)
  README.md         # shared common-platform spec (compute, power/BEC, RF, stackup)
  board-digital.md  # digital front-end board (INMP441 + MAX98357A)
  board-analog.md   # analog front-end board (ES8388 + electret)
  # KiCad project + gerbers: later, after protoboard validation
enclosure/    # 3D-printable helmet mounts (STL/STEP)
  assembly-cable-map.svg   # full-face helmet layout: module + mic/speaker/antenna runs, max cable lengths, TPU tips
  size-estimate.md         # rough module envelope (battery-dominated planning number, not a spec)
```

## First build

Prototype node: **ESP32-S3 dev boards + INMP441/MAX98357A modules on protoboard, USB bench
power.** See [`schematics/BOM-devkitc-digital.md`](schematics/BOM-devkitc-digital.md) to order and
[`schematics/wiring-devkitc-digital.md`](schematics/wiring-devkitc-digital.md) to assemble. One node per helmet; build ≥ 2
to test a link. A custom PCB with battery/charge/protection comes after the protoboard design
is validated — see [`schematics/BOM-production.md`](schematics/BOM-production.md). For the
COTS-style remote boom-mic harness, see the analog-mic variant
[`schematics/BOM-devkitc-analog.md`](schematics/BOM-devkitc-analog.md). For a compact board
(Seeed XIAO ESP32-S3, onboard LiPo charging) with the same digital front-end, see
[`schematics/BOM-xiao-digital.md`](schematics/BOM-xiao-digital.md) — it replaces the S3 only; the
WROOM consumer link still applies.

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
