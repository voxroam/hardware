# Production — status

## PAPER ONLY

**Nothing in this directory has been built, fabricated, or procured.** No part has been
ordered. No board exists. No production circuit has ever been powered on.

Every number here is **calculated, datasheet-derived, or copied from the prototype's 5 V bench
rig** — none of it is measured on production hardware, because there is no production hardware.
Read these files as a design argument to be checked, not as a validated spec.

The four files are here because they own facts nothing else does — the board-side layer
(connector ref + pin assignment + footprint, see [`../harness.md`](../harness.md) → *Layering*)
and the two open hardware gates below. That is their whole claim to existence right now.

## What would have to happen first

Production is gated on the prototype, not on more paper. In order:

| Gate | Owner | State |
|---|---|---|
| 2-node voice link validated | [`firmware/mesh-node/README.md`](https://github.com/voxroam/firmware/blob/main/mesh-node/README.md) | link up; **AEC does not cancel real echo** |
| Node average draw measured | [`bom.md`](bom.md) → *Capacity is measurement-gated* | **never run on battery** — draw unmeasured, so cell capacity cannot be honestly fixed |
| In-helmet SPL at road speed | [`board-analog.md`](board-analog.md) A3 | untested — decides the output stage, and with it the bulk cap / boost |

Until the draw measurement exists, the battery subsystem is arithmetic over an unknown.

## Known-optimistic numbers

- **Output level.** Anything tuned against the prototype's 5 V bench inlet is optimistic here.
  Production runs the amp **straight off the cell (~3.7 V nominal)** — roughly half the power,
  falling as the cell sags. See [`../harness.md`](../harness.md) → *devkitc power inlet*.
- **Amp power.** The MAX98357A 3.2 W figure is the datasheet number **at VIN = 5 V**, which this
  board does not provide.

## Deliverable state

These are **schematic-level designs — nets and layout constraints, not copper.** Turning them
into something orderable means: KiCad capture per board, ERC, layout with the 2.4 GHz antenna
keepout and controlled-impedance traces, DRC, and a human review. None of that has been done,
and none of it should start before the gates above close.
