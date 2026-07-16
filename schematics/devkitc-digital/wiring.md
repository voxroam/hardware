# Wiring — Prototype Node · DevKitC/WROOM-1U · digital mic

Pin-by-pin connections for one node. Dev-board build, USB bench power. Two stages (A =
intercom core, B = consumer link). See `devkitc-digital/bom.md` for parts.

> **Why the I2S ports are split this way.** Mic **and** amp share **one full-duplex port
> (I2S0)** — not one port each. That frees **I2S1** to receive the audio bridge from the WROOM,
> which is the only path by which the phone's Bluetooth audio can reach the speaker at all. Give
> mic and amp a port each and there is nowhere left for that bridge: the consumer link can then
> signal *"duck now"* over a GPIO but can never actually deliver audio. The mapping below is the
> authoritative set.

> ## ⚠ Every number in this file is a **GPIO number**, never a header position
>
> `GPIO10` means the pad **silkscreened `10`** on the board. It is **not** the 10th pin, and it
> is **not** physical pin 10 of the header — devkit headers do not run in GPIO order, and the
> two numbering schemes disagree almost everywhere.
>
> This bit us on 2026-07-15: PRIO was landed on **physical pin 40** instead of **GPIO10**. The
> phone bridge went silent with no error anywhere — the classic streamed happily
> (`streaming=1`, 16 kHz), and the S3 reported `phone=idle`, because PRIO is **active-low with
> an internal pull-up**, so a wire on the wrong pad reads *exactly* like "not streaming".
>
> **Always read the silkscreen, never count pins.** Before power, buzz each line out
> board-pad → board-pad against this table. That check costs five minutes and is the only thing
> standing between a mis-landed wire and a dead board — the 2026-07-14 3V3 miswire that killed a
> module was the same class of error, and it was *not* survivable.

## Why two MCUs

- **ESP32-S3** — mesh (ESP-NOW) + all audio (mic capture, AEC/mix, speaker out). BLE only,
  no Bluetooth Classic.
- **ESP32-WROOM-32E** — Bluetooth **Classic** A2DP/HFP sink for phone / music / nav. It
  cannot run on the S3 (S3 has no BT Classic). It streams received audio to the S3 over
  I2S and raises a priority line so the S3 ducks intercom during nav/calls.

---

## Stage A — intercom core

### I2S0 (ESP32-S3, master, full-duplex, 16 kHz) — mic + speaker

Shared bit clock and word-select drive both the mic (data in) and the amp (data out).

| S3 pin | Net | INMP441 | MAX98357A |
|---|---|---|---|
| GPIO42 | I2S0 BCLK | SCK | BCLK |
| GPIO41 | I2S0 WS (LRCLK) | WS | LRC |
| GPIO21 | I2S0 DATA-IN (from mic) | SD | — |
| GPIO14 | I2S0 DATA-OUT (to amp) | — | DIN |
| GPIO11 | Amp enable / channel | — | SD_MODE |

**Module power / config pins:**

| Signal | Connect to | Note |
|---|---|---|
| INMP441 VDD | S3 **3V3** | 3.3 V logic |
| INMP441 GND | GND | |
| INMP441 L/R | **GND** | selects Left slot; mic data lands in the left channel |
| MAX98357A VIN | S3 **5V** (VBUS) | 5 V for full output power |
| MAX98357A GND | GND | |
| MAX98357A GAIN | leave floating | = 9 dB default |
| MAX98357A SD_MODE | S3 **GPIO11** | high (3.3 V) → amp ON + Left channel; low → shutdown |
| Speaker + / − | MAX98357A speaker terminals | 8 Ω; one for bench, two in **parallel** (= 4 Ω) for both ears in production — see `devkitc-digital/bom.md` |

> `SD_MODE` doubles as enable **and** channel select by voltage: >1.4 V = ON/Left,
> <0.16 V = shutdown. Driving it from GPIO11 gives firmware amp on/off (pop suppression,
> idle power) while selecting the Left slot — matching the mic's Left-slot data.

#### Measured output level (bench, 2026-07-14)

Conditions under test:

| Parameter | Value |
|---|---|
| Speaker load | 2× 8 Ω 3 W in parallel = 4 Ω |
| GAIN pin | floating = 9 dB |
| VIN | 5 V from S3 VBUS over USB |

Findings:

- **Clipping point.** The bridged phone source is hot (~−6 dBFS peak) and the amp adds 9 dB, so a
  flat digital drive clips the speaker above ~−18 dBFS.
- **Firmware tuning.** The output stage (`OMI_SPK_GAIN_Q15` drive → soft limiter `OMI_LIM_CEIL`,
  in `mesh-node/main/app_main.c`) is set to a ~−23.5 dBFS ceiling: clean to 100 % phone volume on
  normal/quiet content, ~95 % on the loudest.
- **The binding limit is the 5 V supply's SUSTAINED power, not the amp's peak.** Dense/compressed
  audio sags the USB 5 V rail before peak-clipping.
- **To go louder cleanly**, either:
  - a **stiffer 5 V supply** — a ≥2 A charger + a short thick cable, or a bench PSU (production:
    the battery/boost path). **Not the bulk cap:** the cap is for ~300 kHz switching ripple; no
    practical cap holds up a *sustained* sag. See [`bom.md`](bom.md) → *the cap and the supply fix
    DIFFERENT things*, and settle it by metering the rail before buying anything.
  - tie GAIN lower (3/6 dB) and raise the digital level to reclaim SNR.

  *Not* more firmware gain.
- **Phone volume** works via AVRCP (0..127).
- **This is bench distance — near the ear it is much louder.** Set the final level in the helmet
  ear-cup against real riding noise, not on the bench.

### PTT button

| S3 pin | Net | To |
|---|---|---|
| GPIO6 | PTT (input, internal pull-up, active-low) | button → GND |

> **PTT is dev-primary, production-optional.** In the prototype it's the deterministic mic
> gate for bringing up the capture → Opus encode → mesh → decode → speaker path. Production
> is **full-duplex open-mic** (the reason AEC/AGC/NS are mandatory), so PTT is not the primary
> way to talk — it demotes to an optional privacy / priority-override / VAD-fallback control.
> Whatever gate is used, the node's transmit state is explicit and signalled, never silently
> defaulted.
>
> **Long-press → provisioning.** A deliberate long-press enters the SoftAP captive-portal
> config mode used to set the binding phrase (see
> [`security.md`](https://github.com/voxroam/firmware/blob/main/security.md) → Provisioning, in
> the separate firmware repo).
> This is **manual-only** (no auto-timeout into config), takes the node off the voice mesh
> while active, and must show a **distinct LED state** (AP/config ≠ searching ≠ joined). The
> long-press gesture is clearly separated from any short-press/hold talk-gate use so it
> cannot be triggered accidentally at speed.

### Status LED

Onboard RGB LED on **GPIO48** (ESP32-S3-DevKitC-1). No wiring needed. It is the node's
external state indicator — every distinct node/membership state has a distinct signal, so no
state is silently defaulted.

| State | Meaning | Color | Pattern | Rider action |
|---|---|---|---|---|
| Unconfigured | no binding phrase in NVS | red | slow blink (0.5 Hz) | provision (long-press → portal) |
| Provisioning | SoftAP portal active, **off-mesh** | blue | breathing | join AP, set phrase |
| Searching | configured but not linked (initial acquire **or** lost sync) | amber | blink (2 Hz) | get in range; if it persists right after home setup, suspect a phrase **typo** |
| Joined | authenticated, seated in a slot, clock-synced | green | solid | none — linked |
| Group full | join refused — all slots (max 8) taken | magenta | fast blink (4 Hz) | a member must leave, or wait |
| Fault | init / codec / hardware error | red | solid | diagnose (bench) |

Distinguish states by **pattern as well as color** — color alone fails for color-blind users
and the red states must not be confused. Transmit/on-air (mic gated to the mesh) is a
separate axis; if shown, use a brief white flash overlaid on **Joined**, not a membership
color (optional, secondary).

> **The LED is a bench / setup / provisioning diagnostic — not a while-riding indicator.**
> GPIO48 is on the board, inside the enclosure; a moving rider cannot see it. The
> safety-relevant membership transitions — **joined**, **lost link** (Joined → Searching),
> and **group full** — must therefore also be delivered as **audio cues** (tone or TTS in the
> earpiece) in production, since that is the only channel a rider actually receives at speed.
> The audio-cue set is an open firmware item; the LED table above is authoritative for
> bench/setup.

### Power

Two ways in. **USB-C** into the S3 DevKitC powers and flashes it (5 V pin = VBUS feeds the amp,
3V3 feeds the mic) — fine at the desk. For anything that leaves the desk, or any current
measurement, use the **inlet** below instead.

---

## Power inlet — J1 (5 V) — bench PSU or battery

One inlet feeds the whole node. `../harness.md` → *devkitc power inlet* owns the cable and
connector and explains **why 5 V and not the cell**; this section owns the net.

| J1 (JST-VH 2-pin) | Net | → goes to |
|---|---|---|
| pin 1 | **+5 V** | S3 **5V** pin · WROOM **5V** pin · MAX98357A **VIN** |
| pin 2 | **GND** | S3 GND · WROOM GND · MAX98357A GND · (the common-ground net below) |

- **Bulk cap across the MAX98357A's VIN/GND, leads ≤ 10 mm** (BOM #12). At the amp — not at the
  inlet, not at the S3. Its job is the amp's ~300 kHz switching burst, which is a local problem;
  30 cm away it does nothing.
- **One 5 V net, one GND net.** Both boards and the amp sit on it. This also satisfies the
  Stage-B common-ground requirement below by construction.
- **Polarity is not recoverable.** The devkit's 5 V pin is downstream of the USB input
  protection, so a reversed feed kills the board rather than blowing a fuse. VH is keyed —
  that is the guard. **Buzz +5 V and GND at J1 before the first power-up.**

> **Do not feed J1 and USB at the same time and expect the inlet to win.** A devkit flips to USB
> power when a cable is plugged in and starves the 5 V-pin feed. Running on the inlet + serial ⇒
> **data-only USB cable**.

### Sources that plug into J1

| Source | Notes |
|---|---|
| **Bench PSU, 5 V, ≥2 A** | its ammeter is the draw measurement — no shunt, no cut cable. Start current-limited at ~2 A. |
| **18650 + 5 V boost (≥2 A output)** | for road tests. A 1S cell **cannot** feed J1 directly — it would sit in LDO dropout and brown out. |

---

## Stage B — consumer link (add after Stage A works)

### Digital audio bridge: WROOM (I2S master out) → S3 I2S1 (slave in)

The WROOM decodes Bluetooth audio and streams it to the S3, which resamples (44.1 kHz →
16 kHz), mixes it (ducked on priority) with intercom, and plays it through the amp.

| WROOM pin | Net | → S3 pin (I2S1 in) |
|---|---|---|
| GPIO26 | I2S BCLK | GPIO2 |
| GPIO25 | I2S WS (LRCLK) | GPIO4 |
| GPIO27 | I2S DATA (DOUT) | GPIO5 |

### Priority line

| WROOM pin | Net | → S3 pin |
|---|---|---|
| GPIO22 | Priority (output, **active-LOW**) | GPIO10 (input, internal pull-up) |

### Common ground — mandatory

| WROOM GND | ↔ | S3 GND |

Tie the two boards' grounds together with a dedicated wire. Do **not** rely on both USB
cables sharing the host PC ground — the I2S bridge and priority line need a solid common
reference. (`../harness.md` → *Grounds, twist and interleave* explains why a metre-long path
through the host is not a reference; the bridge crosstalk fix was local ground returns.)

**Already satisfied if the node runs from J1** — one GND net feeds both boards. The dedicated
wire is what you need when each board has its own USB.

### Power (WROOM)

USB-C into the WROOM DevKit powers and flashes it, independent of the S3's USB. **Or** it takes
+5 V from **J1** with the S3 — one inlet, one 5 V net, one GND net. Do not do both: see the mux
quirk under J1.

---

## Full pin map (ESP32-S3)

| GPIO | Function | Dir | Stage |
|---|---|---|---|
| 42 | I2S0 BCLK (mic+amp) | out | A |
| 41 | I2S0 WS (mic+amp) | out | A |
| 21 | I2S0 data-in (mic) | in | A |
| 14 | I2S0 data-out (amp) | out | A |
| 11 | Amp SD_MODE enable | out | A |
| 6 | PTT button | in (pull-up) | A |
| 48 | Onboard RGB status LED | out | A |
| 2 | I2S1 BCLK (from WROOM) | in | B |
| 4 | I2S1 WS (from WROOM) | in | B |
| 5 | I2S1 data-in (from WROOM) | in | B |
| 10 | Priority in (from WROOM) | in (pull-up) | B |

All chosen pins avoid the S3's strapping (0/3/45/46), flash/PSRAM (26–37), USB (19/20), and
UART0 (43/44) pins, and are valid on the N16R8 module.

## Full pin map (ESP32-WROOM-32E)

| GPIO | Function | Dir | Stage |
|---|---|---|---|
| 26 | I2S BCLK out | out | B |
| 25 | I2S WS out | out | B |
| 27 | I2S data out | out | B |
| 22 | Priority out (active-LOW) | out | B |

---

## Connection diagram

Stage A = intercom core, Stage B = consumer link.

![DevKitC digital node — pin-to-pin wiring](wiring.svg)

## Assembly order

1. Stage A: wire mic + amp on I2S0, amp enable, PTT, speaker. Power S3 by USB.
2. Bring up audio loopback (mic → speaker) in firmware to confirm I2S + AEC path.
3. Second node identical; confirm mesh voice link between two nodes.
4. Stage B: add WROOM, the I2S bridge, priority line, and **common ground**. Power WROOM by
   its own USB.
5. Confirm phone audio bridges to the speaker and ducks on nav/call priority.
