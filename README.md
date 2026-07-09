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
schematics/   # BOM, wiring tables, connection diagram (KiCad to follow)
  BOM.md            # per-node parts list, staged, with sources + prices
  bom.csv           # import-friendly ordering list
  wiring.md         # authoritative pin-by-pin connections
  node-wiring.svg   # connection diagram
pcb/          # KiCad PCB layout, gerbers (later — after protoboard validation)
enclosure/    # 3D-printable helmet mounts (STL/STEP)
```

## First build

Prototype node: **ESP32-S3 dev boards + INMP441/MAX98357A modules on protoboard, USB bench
power.** See [`schematics/BOM.md`](schematics/BOM.md) to order and
[`schematics/wiring.md`](schematics/wiring.md) to assemble. One node per helmet; build ≥ 2
to test a link. A custom PCB comes after the protoboard design is validated.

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
