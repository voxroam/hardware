# PCB — common platform spec (shared by both node boards)

> **PAPER ONLY — nothing built, fabricated, or procured.** See [`README.md`](README.md) → *Status*.

Schematic-level design shared by the two production boards. **This is schematic capture +
layout constraints, not final copper/Gerbers** — placement, routing, the 2.4 GHz antenna
keepout and controlled-impedance traces must be done in KiCad with DRC and a human review. Do
not fabricate from this without that step.

Two boards, one per audio front-end (separate tracks, **not** a dual-footprint module):

- [`board-digital.md`](board-digital.md) — INMP441 + MAX98357A, mic remote on a ≤ 30 cm I2S run (J4). Simplest.
- [`board-analog.md`](board-analog.md) — ES8388 codec + electret, remote boom harness.

Everything below is **identical on both boards.** The board files detail only their audio
section, external connector, and layout deltas.

Parts and rationale: [`bom.md`](bom.md).
Signal-level pin logic: [`devkitc-digital/wiring.md`](../devkitc-digital/wiring.md) and
[`devkitc-analog/wiring.md`](../devkitc-analog/wiring.md).

---

## Compute (both boards)

| Ref | Part | Notes |
|---|---|---|
| U1 | **ESP32-S3-WROOM-1U** (N16R8) | mesh + audio. Bare module — **no DevKitC conveniences** (see below) |
| U2 | **ESP32-WROOM-32E** | BT Classic consumer link |
| U3 | **USB-UART bridge** (CP2102N / CH340C) | flashes U2 over UART0 + auto-reset. U1 flashes over its **native USB** |

**Bare-module obligations the dev boards used to provide** — now on this PCB:

- **U1 EN reset:** 10 kΩ pull-up to 3V3 + 1 µF to GND; optional reset button to GND.
- **U1 boot:** GPIO0 10 kΩ pull-up + button to GND (BOOT). GPIO0 is strapping — no other use.
- **U2 EN + GPIO0:** same RC + boot; plus **auto-reset transistor pair** (bridge DTR/RTS →
  EN/GPIO0) so the USB-UART bridge can flash it without manual button dance.
- **Status RGB LED (D1):** the WROOM-1U has **no onboard LED** (that was a DevKitC part). Place
  an **SK6812 addressable RGB** on **U1 GPIO48**, VDD 3V3 — it drives the whole LED state table
  in `devkitc-digital/wiring.md`. Without it, the node has no visual state and the no-silent-default rule for
  membership state loses its bench indicator.
- **Decoupling:** per module, 100 nF + 10 µF at each 3V3 pin **and a 470 µF bulk** near the
  module supply — the ESP32 browns out on WiFi/BT TX current spikes without it (BOM P7).

### Inter-MCU nets (both boards)

| Net | From (U2 WROOM) | To (U1 S3) | Dir |
|---|---|---|---|
| I2S1 BCLK | GPIO26 | GPIO2 | U2→U1 |
| I2S1 WS | GPIO25 | GPIO4 | U2→U1 |
| I2S1 DATA | GPIO27 | GPIO5 | U2→U1 |
| PRIORITY (active-LOW) | GPIO22 | GPIO10 | U2→U1 |
| GND | ↔ | ↔ | common plane |

### Other U1 (S3) fixed pins

| GPIO | Function |
|---|---|
| 6 | PTT button → GND (internal pull-up) |
| 48 | SK6812 status LED data |
| 8 / 9 | I2C SDA / SCL — **fuel gauge** (both boards); **+ ES8388** on the analog board |

I2C needs **4.7 kΩ pull-ups** to 3V3 on SDA and SCL (present on both boards for the fuel gauge).

---

## Power subsystem (both boards) — decided architecture

USB-C → power-path charger → protected 1S cell → system rail → **BEC (buck) to 3V3**. Discrete
on-PCB (no standalone module — see production/bom.md decision).

| Ref | Part | Key nets |
|---|---|---|
| J1 | **USB-C receptacle** | VBUS, GND, CC1/CC2 each via **5.1 kΩ** to GND (mandatory sink), D+/D− → **U1 native USB** (S3 flashing) |
| U4 | **BQ24074** power-path charger | VBUS in; **BAT** ↔ protected cell; **OUT** = system node (powers load while charging); ISET resistor → ~1–1.5 A; TS thermistor or defeat per datasheet |
| BT1/J2 | **1S cell** + connector | **JST-VH 3.96** (pouch) — footprint also lands 18650-holder pads. Form factor is enclosure-gated. **Not JST-PH** — the distinctness rationale is owned by [`../harness.md`](../harness.md) → Connector distinctness |
| U-PCM | **1S protection (DW01A + FS8205)** | at the **cell terminals**: B+/B− → P+/P− → U4 BAT/GND. 1S ⇒ protection, not balancing |
| U5 | **3.3 V buck — the BEC** (AP63203, ≥1.5 A) | in ← U4 OUT; out → **3V3 rail** (both ESP32 + fuel gauge + [analog: codec]). Buck, not LDO |
| U6 | **MAX17048 fuel gauge** | VBAT sense; I2C → U1 (GPIO8/9). Enables low-battery **audio cue**, not silent death |
| SW1 | **Power switch** | soft-latch (P-FET + button) or slide, gating U4 OUT → system enable |

**Rail rules (see also each board's amp power):**

- **3V3 rail (via U5/BEC):** both ESP32, fuel gauge, and — analog board only — the ES8388.
  **Never wire the raw cell to a module 3V3 pin** (4.2 V > 3.6 V max).
- **System node (VBAT, U4 OUT, ~3.0–4.2 V):** feeds the audio amp directly (amp is rated for
  it); optional 5 V boost (U7 TPS61023) added **only** if in-helmet SPL is too low (BOM P8).
- **USB-PD not used** — 1S needs only 5 V in; charge current is set by U4, not the charger.

---

## RF / antenna (both boards)

- **U1 (WROOM-1U):** U.FL/IPEX connector (J-RF) for the external 2.4 GHz antenna. Route the
  U.FL trace as ~50 Ω, short; keep the connector at a board edge for cable exit.
- **U2 (WROOM-32E):** **PCB antenna** — honor the module's keepout: no copper (any layer) under
  the antenna, module antenna end overhanging the board edge or over a ground cutout, per the
  Espressif module datasheet. Violating this kills the consumer-link range.

## Stackup & layout constraints (both boards)

- **4-layer:** L1 signal/parts · **L2 solid ground** · L3 power/ground · L4 signal. Keep a
  continuous ground reference under all RF, I2S, and the switching regulator.
- **U5 buck:** tight switching loop, input/output caps at the IC, ground return under the
  inductor; keep the switch node **away from both antennas and any analog audio**.
- **USB D+/D−:** ~90 Ω differential, short, over ground.
- **I2S nets** (BCLK/WS/DATA, + MCLK on the analog board — 4.096 MHz, the fastest): short,
  length-similar, ground-referenced.
- **Two antennas, two radios:** separate U1's 2.4 GHz mesh and U2's Bluetooth antenna regions;
  do not run one module's RF under the other.

## Net-name conventions

`+VBUS` `+VBAT` (system/OUT) `+3V3` `GND` · `I2S0_*` (U1↔front-end) `I2S1_*` (U2→U1) ·
`I2C_SDA`/`I2C_SCL` · `PRIORITY_N` · `PTT_N` · `LED_DATA` · front-end nets defined per board.

---

## What's still parameterized

**Two open measurement gates** — full list and ownership in [`../harness.md`](../harness.md) →
What is gated:

1. **Node average draw** (current shunt on a live 2-node link) → **cell capacity**, and through
   it the battery footprint (JST pouch vs. 18650 holder — J2 lands both) and the enclosure.
2. **In-helmet SPL at road speed** → the **output stage** and the harness **connector poles**;
   on this platform it also decides whether **U7 (5 V boost)** is populated or the amp stays
   VBAT-direct.

The **audio front-end is no longer gated** — digital is the default, analog the fallback
([`../README.md`](../README.md) → column decision, which owns the reasoning). Both board files
remain because the fallback stays specified, not because the column is open.

## Deliverable status

Owned by [`README.md`](README.md) → *Status* and *Deliverable state*. Short version: **paper
only — nothing built or procured**, and capture should not start before the prototype gates
close (2-node link + AEC, draw measurement, in-helmet SPL).
