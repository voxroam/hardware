# Wiring — Prototype Node · Seeed XIAO ESP32-S3 · digital mic

Pin-by-pin for one node on the **Seeed XIAO ESP32-S3** board. Same design as
[`wiring-devkitc-digital.md`](wiring-devkitc-digital.md) — mic + amp share one full-duplex I2S
port; the consumer board (QT Py ESP32 Pico) streams the phone link into a second I2S port — **only the GPIO numbers change**
(the XIAO exposes different, and fewer, pins).

> **The XIAO replaces the ESP32-S3 only.** It is BLE-only (no BT Classic), so a
> **classic-ESP32 consumer link (Stage B) is still required** — here a compact **QT Py ESP32
> Pico**. This is not a one-board design.

## Pin budget — read first

The XIAO exposes 11 header pins; only **D2/GPIO3** has a real caveat (JTAG strapping). Stage A
(audio) + Stage B (consumer-link bridge + priority) use **all remaining 10 pins**. There is **no pin
left** for an external RGB status LED or for an I2C hardware-AEC codec. If you need either, run
this board **intercom-core-only** (Stage A, drop Stage B) or move to a custom PCB / the DevKitC.

Verified header map (Seeed canonical — do **not** trust espboards.dev, which mislabels flash
pins): D0=GPIO1, D1=GPIO2, D2=GPIO3 ⚠, D3=GPIO4, D4=GPIO5, D5=GPIO6, D6=GPIO43, D7=GPIO44,
D8=GPIO7, D9=GPIO8, D10=GPIO9. Flash/PSRAM are on internal pins, so all 11 header pins are usable.

## Stage A — intercom core

### I2S0 (XIAO, master, full-duplex, 16 kHz) — mic + speaker

Shared BCLK + WS drive both the mic (data in) and amp (data out) on **one** I2S peripheral. This
sample-aligns mic and speaker, which is what `esp-sr` AEC wants.

| XIAO pin | GPIO | Net | INMP441 | MAX98357A |
|---|---|---|---|---|
| D8 | 7 | I2S0 BCLK | SCK | BCLK |
| D9 | 8 | I2S0 WS (LRCLK) | WS | LRC |
| D10 | 9 | I2S0 DATA-IN (from mic) | SD | — |
| D7 | 44 | I2S0 DATA-OUT (to amp) | — | DIN |
| D6 | 43 | Amp enable / channel | — | SD_MODE |

**Module power / config pins:**

| Signal | Connect to | Note |
|---|---|---|
| INMP441 VDD | XIAO **3V3** | 3.3 V logic |
| INMP441 GND | GND | |
| INMP441 L/R | **GND** | selects Left slot; mic data lands in the left channel |
| MAX98357A VIN | XIAO **5V** pad | 5 V (present when USB-powered) for full output |
| MAX98357A GND | GND | |
| MAX98357A GAIN | leave floating | = 9 dB default |
| MAX98357A SD_MODE | XIAO **D6/GPIO43** | high → amp ON + Left channel; low → shutdown |
| Speaker + / − | MAX98357A terminals | 8 Ω bench; 2× parallel (= 4 Ω) both ears in production |

### PTT button

| XIAO pin | GPIO | Net | To |
|---|---|---|---|
| D0 | 1 | PTT (input, internal pull-up, active-low) | button → GND |

PTT semantics — dev-primary talk gate, production-optional, long-press → provisioning — are
identical to the DevKitC build; see [`wiring-devkitc-digital.md`](wiring-devkitc-digital.md).

### Status LED — single-color only

The XIAO's **onboard user LED is single-color on GPIO21 (active-low)** — it cannot show the
DevKitC's color-coded membership table. Use it for a coarse heartbeat / fault blink on the bench.
The full state table (Unconfigured / Provisioning / Searching / Joined / Group-full / Fault,
distinguished by color + pattern) needs an **external RGB / WS2812** — for which **no pin is free**
once Stage B is wired. Per the no-silent-default rule, the safety-relevant membership transitions
(joined, lost link, group full) must be delivered as **audio cues** in production regardless — the
rider cannot see any in-shell LED at speed.

### Power (bench)

USB-C into the XIAO powers and flashes it (native USB). The 5V pad feeds the amp; 3V3 feeds the
mic. Onboard LiPo charge is unused on the bench.

## Stage B — consumer link (add after Stage A works)

QT Py ESP32 Pico (I2S master out) → XIAO I2S1 (slave in), same role as the DevKitC build's WROOM.
This is where the XIAO's pins run out — every pin below is committed.

| QT Py pad | GPIO | Net | → XIAO pin | GPIO |
|---|---|---|---|---|
| A0 | 26 | I2S BCLK | D1 | 2 |
| A1 | 25 | I2S WS (LRCLK) | D3 | 4 |
| A2 | 27 | I2S DATA (DOUT) | D4 | 5 |
| MO | 13 | Priority (output, **active-LOW**) | D5 | 6 |

The QT Py's I2S pins (**GPIO26/25/27**) are identical to the WROOM build, so the consumer-chip I2S
firmware config is unchanged; only the priority line moves (WROOM GPIO22 → QT Py GPIO13 / MO pad).

**Common ground — mandatory.** Tie QT Py GND ↔ XIAO GND with a dedicated wire; the I2S bridge and
priority line need a solid shared reference. Do **not** rely on two USB hosts sharing ground.

## Full pin map (XIAO ESP32-S3)

| XIAO | GPIO | Function | Dir | Stage |
|---|---|---|---|---|
| D8 | 7 | I2S0 BCLK (mic+amp) | out | A |
| D9 | 8 | I2S0 WS (mic+amp) | out | A |
| D10 | 9 | I2S0 data-in (mic) | in | A |
| D7 | 44 | I2S0 data-out (amp) | out | A |
| D6 | 43 | Amp SD_MODE enable | out | A |
| D0 | 1 | PTT button | in (pull-up) | A |
| — | 21 | Onboard single-color LED | out | A |
| D1 | 2 | I2S1 BCLK (from QT Py) | in | B |
| D3 | 4 | I2S1 WS (from QT Py) | in | B |
| D4 | 5 | I2S1 data-in (from QT Py) | in | B |
| D5 | 6 | Priority in (from QT Py) | in (pull-up) | B |
| D2 | 3 | **unused** — JTAG strapping, the only spare pin | — | — |

D2/GPIO3 is the single spare (strapping-restricted). No I2C pair is free → no room for the
hardware-AEC codec on this board.

## Firmware constraints specific to this bring-up

- **Use the `i2s_std` driver API across the whole firmware.** The new `i2s_std` and legacy
  `driver/i2s.h` drivers **cannot coexist** in one build, and `esp-sr` expects `i2s_std`. Decide
  this before writing capture code.
- **INMP441 = 32-bit I2S slot, audio in the upper 24 bits** — read 32-bit and right-shift 8–14 to
  the target depth in the DMA read.
- **Full-duplex single-peripheral "bus-ownership" collisions are a known failure mode.** On the
  DevKitC the escape hatch is to move the speaker onto I2S1 — but on the XIAO I2S1 is taken by
  Stage B, so the split-bus fallback and the consumer-link bridge cannot both exist here. On this board,
  get shared-bus full-duplex working; keep the split-bus option for the DevKitC / custom PCB.

## Connection diagram

Stage A = intercom core, Stage B = consumer link. All 11 header pins used (D2/GPIO3 spare).

```mermaid
graph LR
  subgraph X["Seeed XIAO ESP32-S3 — mesh + audio + AEC (BLE only)"]
    direction TB
    Xi2s0["I2S0 full-duplex 16k<br/>BCLK D8/7 · WS D9/8<br/>DIN D10/9 · DOUT D7/44"]
    Xen["D6/43 amp SD_MODE"]
    Xptt["D0/1 PTT"]
    Xled["GPIO21 onboard LED (single-color)"]
    Xi2s1["I2S1 in (from QT Py)<br/>BCLK D1/2 · WS D3/4 · DIN D4/5"]
    Xprio["D5/6 prio-in"]
  end
  subgraph WR["QT Py ESP32 Pico — BT Classic (still required)"]
    direction TB
    WRi2s["I2S out<br/>BCLK 26 · WS 25 · DATA 27"]
    WRprio["GPIO13/MO prio-out (active-LOW)"]
  end
  MIC["INMP441 mic<br/>L/R -> GND"]
  AMP["MAX98357A amp<br/>VIN 5V"]
  SPK["Speaker 8Ω (2×∥=4Ω prod)"]
  BTN["PTT button -> GND"]
  PHONE(["Phone / GPS<br/>(Bluetooth)"])

  MIC -- "SCK/WS/SD" --> Xi2s0
  Xi2s0 -- "BCLK/WS/DIN" --> AMP
  Xen --> AMP
  AMP --> SPK
  BTN --> Xptt
  PHONE -. "A2DP/HFP" .-> WR
  WRi2s -- "BCLK/WS/DATA" --> Xi2s1
  WRprio -- "active-LOW" --> Xprio
  X -. "common GND" .- WR
```

## Assembly order

1. Stage A: wire mic + amp on I2S0 (D8/D9/D10/D7 + D6 enable), PTT (D0), speaker. Power by USB.
2. Audio loopback (mic → speaker) to confirm the I2S + AEC path.
3. Second node identical; confirm the 2-node mesh voice link.
4. Stage B: QT Py I2S bridge (D1/D3/D4) + priority (D5) + **common ground**. The board is now full.
5. Confirm phone audio bridges to the speaker and ducks on nav/call priority.
