# BOM — Production Node (custom PCB, battery, charge + protection)

> **PAPER ONLY — nothing built, fabricated, or procured. No part here has been ordered.**
> See [`README.md`](README.md) → *Status*.

Successor to the [prototype BOM](../devkitc-digital/bom.md). The prototype runs from **USB bench power on dev
boards**; production is a **custom PCB with bare modules and a battery subsystem.** This is a
substantial jump, not a re-solder: the dev boards gave you regulation, USB-serial, reset/boot
and decoupling for free — production designs all of that, plus charge, protection and power
switching.

Build this **only after** the prototype validates the 2-node voice link and AEC (per
`../../README.md` → "A custom PCB comes after the protoboard design is validated").

**Board-level schematic designs** (net-by-net + layout constraints, not yet Gerbers) live
alongside this file: a shared [common-platform spec](platform.md) plus two boards,
[digital](board-digital.md) and [analog](board-analog.md) front-end (separate
tracks, not a dual-footprint module). KiCad projects and Gerbers land in [`../../pcb/`](../../pcb/).

## ⚠ Capacity is measurement-gated — do not treat the number below as decided

The prototype has **never run on battery**, so the node's average current draw is
**unmeasured.** Capacity cannot be honestly fixed until that measurement exists. The design
rule, not a fabricated default:

```
cell_capacity_mAh = measured_avg_draw_mA × target_runtime_hours
```

**Measure first:** put a current shunt (or a USB power meter) inline on a live 2-node link —
mesh active, open-mic, phone A2DP streaming — and record average and peak draw. Only then
pick a cell.

> **The devkit now has an inlet that makes this nearly free (2026-07-16).** `J1` — a 5 V
> `JST-VH 2-pin` — feeds the whole prototype node
> ([`../devkitc-digital/wiring.md`](../devkitc-digital/wiring.md) → *Power inlet*). Run it from a
> **bench PSU at 5 V and read the ammeter**: no shunt, no cut cable, and a stiff supply removes
> the confound that a laptop port's own current limit is indistinguishable from a node drawing
> too much. Then convert: the inlet is **5 V**, the cell is **~3.7 V**, so
> `cell_mA ≈ inlet_mA × 5 / 3.7 / boost_efficiency` (~0.85–0.9).
>
> **Two things that keep this honest.** The devkit is *not* this topology — it boosts a cell to
> 5 V, whereas production runs modules at 3.3 V and the amp **straight off the cell**, so the
> amp sees ~half the power and draws proportionally less. And **runtime can simply be
> measured** once #15–17 are fitted: run the pack flat and time it. That is the same number,
> obtained without arithmetic.

**Estimate, pending that measurement.** The architectural reason our draw is much higher than a
single-SoC BT unit's: that unit runs **one** radio duty-cycled by a BT link; this design runs
**two** radios, one of them (ESP-NOW) continuously.

- **Provenance of the comparison figure — read before relying on it.** The ~55 mA below is an
  **unpublished internal bench measurement of one commodity single-BT-SoC intercom (Kinseda)**,
  taken during a teardown. It is **not** a vendor spec, not independently reproduced, and the
  supporting notes are not part of this repository — so it is **not citable or verifiable by a
  reader here.** Treat it as a rough order-of-magnitude input to an estimate that is itself
  measurement-gated, not as evidence.
- A commodity **single BT SoC** intercom drew **~55 mA** (measurement above) → 18 h intercom on
  1000 mAh.
- **This design is two SoCs** (S3 running ESP-NOW continuously + WROOM for A2DP) →
  estimated **~250–400 mA** average. That is the price of a real open mesh vs. a BT group.
- To reach a comparable multi-hour ride at ~300 mA: **~2500–3500 mAh** (one high-capacity
  18650) or a large flat pouch. **This is an estimate, not a spec** — the shunt measurement
  overrides it.

Do not print a runtime figure on any packaging until it is measured, not modelled.

## Power subsystem (the new part)

1S Li-ion (3.0–4.2 V). Both ESP32 modules run at 3.3 V; the amp can run off the cell directly.

| # | Item | Key spec | Qty | ~USD | Note |
|---|---|---|---|---|---|
| P1 | **1S Li-ion cell** | high-**capacity** (not high-drain). Two form factors — see below | 1 | 4–7 | **capacity per measurement above** |
| P2 | Cell connector | 18650 spring holder **or** **JST-VH 3.96** (pouch) | 1 | 0.5 | holder = tool-free commodity swap; JST = serviceable pouch. **VH, not PH** — PH 2-pin is the speaker connector (J3) and would mate with the amp output (4.2 V into SPK+/−). Distinct *pitch* is the guard; 2-pin-vs-2-pin is not. See [`../harness.md`](../harness.md) |

### Form factor — repairability vs. compact (enclosure breaks the tie)

Both are 1S; the choice is mechanical, decided by the helmet-mount design:

- **18650 in a holder — the repairability pick.** 3400–3500 mAh (LG MJ1 / Samsung 35E), one
  cell covers the estimate. Tool-free swap with a **commodity** cell (project differentiator —
  see [`../../README.md`](../../README.md) → Prototype building blocks). Cost: a fat 18 mm cylinder — bulky, higher snag/impact profile on a
  helmet.
- **Flat LiPo pouch — the compact pick.** 3–8 mm thin, contours to the shell, lower-profile on
  safety gear. Cost: not a commodity cell (tabbed) → **not** a shop-bought swap. **Mitigation:
  pouch on a JST-VH in a screwed, accessible battery compartment** — keeps it *field-
  replaceable*, just not with a standard cell. Smaller cylindricals (18350/14500/16340) are a
  **trap** — they halve capacity and force paralleling, erasing the size gain; don't use them.

**Concrete pouch candidate (unverified):** a `JS 805080`, 8 × 50 × 80 mm, **4000 mAh / 14.8 Wh
(rated)**, bare leads. 4000 mAh exceeds the ~2500–3500 mAh estimate, giving runtime margin — or
headroom to drop to a thinner cell once draw is measured. **Caveats, per the honesty rule:**
(1) ~460 Wh/L is optimistic for a cheap pouch — **discharge-test the real capacity, don't trust
the label**; (2) bare tabs = **no built-in protection → the PCM (P3) is mandatory**; (3)
unbranded vendor → quality/consistency unvetted for head-worn gear — qualify the source before
committing. Treat as an *example of the form factor*, not an endorsed part.
| P3 | **1S protection module (PCM)** | DW01A + FS8205 dual-MOSFET, **or** integrated BQ2970 | 1 | 0.5 | over-charge / over-discharge / over-current / short. **1S ⇒ protection, not cell-balancing** — a true multi-cell BMS is not applicable here. A cell with a built-in PCM covers this; a bare cell needs it added |
| P4 | **Charger IC w/ power-path** | TI **BQ24074** or Microchip **MCP73871** — load-share so the node runs while charging; charge current set by one resistor | 1 | 1.5 | budget option MCP73831 has **no** power-path (can't run while charging) — call that limitation out if used, don't hide it. **Or** an integrated USB-C charge+protection module — see the charging note below |
| P5 | **Fuel gauge** | MAX17048 (I2C, model-based state-of-charge) → S3 | 1 | 1.5 | **required for the no-silent-fallback rule:** the node must *signal* low battery (audio cue), not silently die. Coarse alternative: VBAT resistor divider → S3 ADC (percentage only, no true SoC) |
| P6 | **3.3 V buck** | AP63203 / TPS62840 / MP2161, **≥1.5 A** | 1 | 1 | buck, **not LDO** — at 4.2 V an LDO to 3.3 V wastes ~20% as heat with two radios always on. Must survive combined WiFi+BT **TX current transients** |
| P7 | Bulk decoupling | 470 µF + 100 nF per module | 2 sets | 0.5 | ESP32 browns out on TX bursts without local bulk |
| P8 | **5 V boost for amp** *(optional)* | TPS61023 / MT3608 | 0–1 | 0.5 | MAX98357A runs off VBAT (2.5–5.5 V) directly, but max SPL drops as the cell sags. Add boost **only if** an in-helmet SPL test at road speed shows VBAT-direct is too quiet — decide by test, not by default |
| P9 | USB-C receptacle + 2×5.1 kΩ CC | charge input + flashing | 1 | 0.5 | CC pulldowns mandatory for a compliant 5 V sink |
| P10 | Power switch | slide or soft-latch (P-FET + button) | 1 | 0.3 | true off, not just deep sleep |

### USB-C charging (phone-charger compatible) + the BMS decision

The node **already charges from any USB-C phone charger** via P9 (USB-C + CC resistors) →
P4 (charger). Notes:

- **No USB-PD needed.** A 1S cell tops at 4.2 V, so a plain **5 V** USB-C charger is more than
  enough. Do not design for PD voltage negotiation — the charge current is set by the charger
  IC (~1–1.5 A), *not* by the phone charger. **The resulting C-rate and charge time cannot be
  stated yet:** they divide by a capacity that is this file's headline open gate. The worked
  example sometimes quoted — 0.25–0.4 C, ~3–5 h — assumes the 4000 mAh `JS 805080` pouch, which
  is flagged below as an **unverified example of the form factor, not an endorsed part**, and
  whose label capacity is explicitly not to be trusted before a discharge test. Set ISET once
  the cell is chosen and its real capacity measured.
- **CC resistors are mandatory** — 2 × 5.1 kΩ (P9). A USB-C receptacle without them is not a
  compliant sink and many chargers will supply nothing.

**Decision: discrete charge+protection on our own PCB (P3 + P4 + P9).** A standalone
integrated "USB-C BMS" module is **not** used — the discrete route is documented and repairable
like the rest of the board (open-hardware positioning) and gets power-path/termination right,
whereas the cheap integrated boards usually don't. "1S" also means this stage is a **protection
module (PCM), not a balancing BMS** — one cell, nothing to balance.

> **If a pre-made module is ever used as a prototype shortcut**, it **must have a power-path /
> dedicated system output (OUT/SYS separate from BAT)**. Reject the common cheap
> **TP4056-USB-C "with protection" boards that wire LOAD in parallel with BAT** — that topology
> defeats charge termination (the charger never tapers to cutoff) and browns out the load on
> plug events. Confirm CC resistors are present and set a sane charge current for the cell.

### Cell-to-kit connection: **via BEC, not direct**

The 1S cell (3.0–4.2 V) does **not** connect straight to the ESP32 modules — their 3.3 V rail
max is ~3.6 V, so a 4.2 V full cell would damage them. It goes through the **3.3 V buck (P6) —
that buck *is* the BEC** in RC terms.

- **ESP32-S3 + WROOM + codec/mic + fuel gauge → 3.3 V buck (P6).** Regulated. Never wire the
  cell to a module's `3V3` pin.
- **Audio amp → VBAT direct (the one exception).** MAX98357A `VIN` is rated 2.5–5.5 V, so it
  taps the cell/system node directly with no BEC (see P8: add a 5 V boost only if the sagging
  cell makes it too quiet).
- **Prototype note:** on the dev-board prototype there is no cell — USB feeds the board's
  `5V`/`VIN` pin *through its onboard regulator*. Production removes that onboard regulator
  (bare modules) and provides P6 instead. Same principle: regulated in, never raw cell onto
  logic.

## Compute / RF (dev boards → bare modules)

| # | Item | Key spec | Qty | ~USD | Note |
|---|---|---|---|---|---|
| C1 | **ESP32-S3-WROOM-1U** module (bare) | N16R8, U.FL, no PCB antenna | 1 | 4 | you now own its reset/boot auto-program circuit + decoupling |
| C2 | 2.4 GHz U.FL antenna | 2.4 GHz, not 5.8 | 1 | 1.5 | as prototype |
| C3 | **ESP32-WROOM-32E** module (bare) | BT Classic, 4 MB | 1 | 2.5 | still two chips — S3 has no BT Classic (locked decision) |
| C4 | USB-UART bridge | CH340C / CP2102N | 1 | 0.7 | to flash the WROOM (S3 flashes over its native USB); or expose UART/pogo pads and skip |
| C5 | Reset/boot + decoupling passives | EN/BOOT RC, auto-reset transistors, 0.1 µF/10 µF per rail | 1 set | 1 | the dev boards provided this — now on your PCB |
| C6 | **Custom PCB** | 4-layer recommended (RF + power + ground pour) | 1 | 3–8 | JLCPCB-class; keep the RF module + antenna clearance per module datasheet keepout |

## Audio + harness

Carries over from whichever front-end you chose:
- **Digital-mic (the default front-end):** INMP441 + MAX98357A, mic **remote — ~15–20 cm typical, ≤ 30 cm max** — see [`devkitc-digital/bom.md`](../devkitc-digital/bom.md) and [`../harness.md`](../harness.md).
- **Analog-mic (remote boom, COTS-style harness) — the fallback, not a live choice:** ES8388
  codec + electret + TRRS — see [`devkitc-analog/bom.md`](../devkitc-analog/bom.md). The column
  is **decided (digital)**; this half of the BOM only changes if the wind test flips it. See
  Open decisions below.

## Enclosure / environmental (out of electronics scope, tracked here)

- **IP rating is a mechanical claim, not a BOM line.** COTS units claim IPX6; achieving it
  needs gaskets, a sealed/gasketed harness connector, and conformal coat on the PCB. Do **not**
  assert an IP rating we have not wet-tested — same honesty rule as range/runtime.
- Helmet clamp mount + speaker pockets: see [`../../enclosure/`](../../enclosure/).

## Regulatory (unchanged, restated because production = distributable hardware)

A prototype you build for yourself is one thing; **assembled/distributed units fall under FCC
Part 15 / RED CE** and require testing. A production PCB with a battery also brings **UN 38.3
transport testing** and lithium-shipping rules into scope. This project publishes designs, not
certified radios — builders/distributors own compliance. See `../../README.md` → Regulatory note.

## Open decisions before this BOM freezes

- **Measure node draw on the prototype** — gates cell capacity (top of this file). Blocking.
- **18650 vs. flat pouch** — commodity replaceability (holder) vs. compact helmet packaging
  (pouch on a JST in a serviceable compartment = field-replaceable middle path). Ties to the
  enclosure design; see the form-factor note under P1/P2.
- **Amp on VBAT-direct vs. 5 V boost** — decide by in-helmet SPL test at speed (P8).
- ~~Digital vs. analog mic front-end~~ — **decided 2026-07-14: digital is the default**, analog
  is the fallback; flips only if the omni MEMS loses to wind at road speed. Picks the
  audio/harness half of this BOM. See [`../README.md`](../README.md) → column decision.
- **RF platform** is still open (see [`../../README.md`](../../README.md) → Status; trade study
  in the firmware repo README); this BOM assumes the ESP32-S3 default. A platform change re-does
  C1–C4 and possibly the codec, not the power subsystem (P1–P10 are platform-agnostic 1S power).
