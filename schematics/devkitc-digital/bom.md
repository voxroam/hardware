# BOM — Prototype Node · DevKitC/WROOM-1U · digital mic (INMP441) — reference build

One **node** = one helmet. A working intercom needs **≥ 2 nodes**. Quantities below are
**per node**; double for a pair.

Build is staged so you can validate the intercom link before adding the consumer
(phone/music) link on the same board:

- **Stage A — intercom core:** ESP32-S3 + mic + amp + speaker. Mesh voice in/out. Build and
  test this first.
- **Stage B — consumer link:** add ESP32-WROOM-32 (Bluetooth A2DP/HFP) + the audio bridge
  and priority line. Buy the parts now; assemble after Stage A works.

**Power (updated 2026-07-16).** The node has a **5 V inlet (J1, JST-VH 2-pin)** — items #14–17.
USB still works at the desk, but the inlet is what lets the node leave it, and what makes the
current measurable (a bench PSU's ammeter, rather than a cut USB cable). **A 1S cell cannot feed
it directly** — the devkit's 5 V pin sits in LDO dropout at 3.7 V and browns out — so portable
means cell **+ boost**. See [`../harness.md`](../harness.md) → *devkitc power inlet*.

Charging, protection and a fuel gauge are **not** here: pull the cell and charge it externally
(tool-free, commodity cell — the same repairability pick production makes). The full charge /
PCM / gauge subsystem is in the [production BOM](../production/bom.md), which is a different
topology on purpose: bare modules at 3.3 V and the amp straight off the cell.

**Related BOMs** (this is the reference prototype — DevKitC board, digital mic):
- [`xiao-digital/bom.md`](../xiao-digital/bom.md) — same digital front-end on the compact **Seeed
  XIAO ESP32-S3** instead of the DevKitC. Replaces the S3 only (the classic-ESP32 consumer link
  still applies — a **QT Py ESP32 Pico** on that row, not the WROOM DevKit); smaller board +
  onboard LiPo charging, but the pin budget goes full. Board swap, same firmware.
- [`devkitc-analog/bom.md`](../devkitc-analog/bom.md) — analog-mic variant (codec + electret).
  Same firmware; changes only the mic front-end. It does **not** uniquely enable a remote mic —
  the INMP441 here is remote too, on a ≤ 30 cm I2S run. What analog buys is one harness connector
  instead of two, a thin shielded 2–3-conductor boom cable instead of 8, and runs beyond ~30 cm.
  **The column is decided: digital (this file) is the default**; analog is the documented
  fallback, built only if the omni MEMS loses to wind at road speed — see
  [`../README.md`](../README.md) → column decision.
- [`production/bom.md`](../production/bom.md) — custom-PCB node with bare modules + 1S battery,
  charger, protection (PCM) and fuel gauge. Build after the prototype validates the link.

## Parts (per node)

| # | Item | Key spec | Stage | Qty | ~USD | Example source |
|---|---|---|---|---|---|---|
| 1 | **ESP32-S3-DevKitC-1 (N16R8, U.FL/IPEX, soldered)** | 16 MB flash / 8 MB PSRAM, USB-C, **WROOM-1U** module (external-antenna, **no PCB antenna**), headers pre-soldered | A | 1 | 11 | AliExpress / generic |
| 2 | **2.4 GHz U.FL/IPEX antenna** | mandatory for the WROOM-1U — it has no PCB antenna. **Check the band: 2.4 GHz, not 5.8 GHz** — both are sold on the same U.FL connector and look identical | A | 1 | 1.5 | generic |
| 3 | **INMP441** I2S MEMS mic module | I2S digital, 1.8–3.3 V, omni | A | 1 | 3 | AliExpress / Amazon |
| 4 | **MAX98357A** I2S amp module | I2S class-D, 3.2 W @4Ω/5V | A | 1 | 3 | Adafruit #3006 / generic |
| 5 | **Speaker** (8 Ω 3 W, ~40 mm) | **1/node for bench**; **2/node wired parallel (= 4 Ω)** for both ears in production | A | 1 (2 prod) | 2 | generic; helmet driver for final fit |
| 6 | Tactile push button (PTT) | 6 mm through-hole | A | 1 | 0.2 | generic |
| 7 | Perfboard / protoboard | ~5×7 cm, 2.54 mm pitch | A | 1 | 1.5 | generic |
| 8 | Jumper wires | M-M + M-F, 2.54 mm Dupont | A | 1 set | 2 | generic |
| 9 | USB-C cable (data) | for S3 power + flashing | A | 1 | 2 | generic |
| 10 | **ESP32-WROOM-32 DevKit** | 38-pin, CP2102, USB-C, 4 MB flash, **BT Classic** | B | 1 | 8 | AliExpress / generic |
| 11 | USB-C cable (data) | for WROOM power + flashing | B | 1 | 1.5 | generic |
| 12 | **Bulk cap — amp VIN/GND** | **470 µF (≥220 µF min), 16 V, LOW-ESR** (≤ ~100 mΩ @ 100 kHz). **Low-ESR is the spec that matters — not the µF**: a general-purpose electrolytic of the same value has several times the ESR and will not do this job. Ask for a **"low-ESR" / "low-impedance" series** (Panasonic FR/FM, Nichicon HE/HZ/PW, Rubycon ZLH/ZLJ) or a **polymer** type. 16 V, *not* 6.3 V: derate ≥2× on a 5 V rail. Fit **across the MAX98357A module's VIN/GND, leads ≤ 10 mm.** Polarised: stripe = GND. | A | 1 | 0.3 | generic — **specify the series, not just the µF**. A higher voltage rating (25–35 V) is harmless if that is what you have, just physically larger |
| 13 | **Bench 5 V supply** (see note) | **≥2 A** USB charger + a **short, thick** USB-C cable — *not* a hub, not a laptop port, not the flaky powerbank. This is what a cap cannot substitute for. A **bench PSU** is better still: its ammeter *is* the draw measurement. | A | 1 | 5 | generic |
| 14 | **Power inlet — J1** | **JST-VH 2-pin (3.96 mm)** socket + pigtail, **20 AWG silicone**. Carries **5 V**, not cell voltage. Keyed — that keying is the only thing between you and a reversed feed into an unprotected 5 V pin. | A | 1 | 0.5 | generic |
| 15 | **5 V boost module** (portable only) | 1S → **5 V, ≥2 A OUTPUT**. **Read the rating carefully — many modules quote INPUT current**; an "MT3608 2 A" is ~1.2 A out at 5 V and is *not* enough. | A | 1 | 2 | generic |
| 16 | **18650 cell — protected** (portable only) | **high-capacity, not high-drain**: 3400–3500 mAh (Samsung 35E / LG MJ1 / Molicel M35A). Any of these does **8–10 A continuous** against a node wanting ~1–1.5 A peak — **the C-rating is a non-issue; capacity buys runtime**. Buy **protected** (built-in PCB) unless you add a PCM. | A | 1 | 5 | reputable seller — 18650 counterfeits are endemic |
| 17 | **18650 holder** (portable only) | tool-free swap with a commodity cell — same repairability pick as [production](../production/bom.md) P2. Charge by pulling the cell; no on-board charger on the devkit. | A | 1 | 0.5 | generic |

**Stage A subtotal ≈ $32/node · Stage B adds ≈ $10/node · full node ≈ $42 · pair ≈ $84.**
Portable extras (#15–17: boost + cell + holder) add ≈ **$7.50/node**. The 5 V supply (#13) is
one-per-bench, not per node.
Prices are indicative (module-grade parts vary widely; local marketplaces are often cheaper
than Mouser/DigiKey, which carry the authentic ESP32 boards).

## Notes that affect what you order

### The bulk cap (#12) and the supply (#13) fix DIFFERENT things — do not conflate them

Recorded because the project spent two days calling the cap the fix for quiet output, and the
arithmetic does not support it:

| Timescale | Who fixes it |
|---|---|
| **~300 kHz class-D switching bursts** | **the cap.** `C ≈ 1 A × 3.3 µs / 0.05 V ≈ 66 µF` — 220–470 µF covers it comfortably. Real, and worth fitting. |
| **Audio-rate envelope (ms) and sustained loud passages** | **the supply.** Holding 1 A for a 10 ms bass note inside 0.1 V of droop needs `C = I·t/ΔV ≈ 100,000 µF`. **No practical cap does this.** |

The measured 2026-07-14 symptom was *"dense audio sagged the 5 V rail and clipped"* — **dense =
sustained**, i.e. the supply cannot deliver the **average** current (a MAX98357A wants ~1 A peak
at 3.2 W/4 Ω; a laptop port plus a thin cable often will not). **A capacitor cannot create
energy.** So: fit the cap because switching ripple is real and it keeps that noise out of the
mic/AEC — but expect **#13, not #12**, to be what lets `OMI_LIM_CEIL` come up.

**Settle it by measurement, not by shopping:** meter the 5 V rail at the amp while playing dense
audio. Sags only on peaks ⇒ cap. Sags and stays down ⇒ supply. Both ⇒ both. Until that is
measured, treat "the cap will fix the volume" as an assumption, not a plan.

- **Two different ESP32 chips on purpose.** The ESP32-S3 has **no Bluetooth Classic** (BLE
  only), so it cannot be an A2DP/HFP sink. The classic **ESP32-WROOM-32** handles the
  phone/music link. This split is intentional (see `devkitc-digital/wiring.md`), not redundancy.
- **Get module boards with headers** (INMP441/MAX98357A come as small breakouts). If they
  ship with loose header strips, solder them, or buy pre-soldered.
- **MAX98357A powered at 5 V** for full output — the S3 DevKitC exposes a 5 V (VBUS) pin
  when USB-powered. Its logic inputs are driven at 3.3 V from the S3 (fine). **Measured
  (2026-07-14):** clean loudness is capped by the **5 V rail's sustained power**, not the amp —
  the bench USB 5 V sags under dense audio, so the firmware limiter is set to a ~−23.5 dBFS
  ceiling (clean to full phone volume on normal content, ~95 % on the loudest). Louder needs a
  **stiffer 5 V source (#13)** — *not* the bulk cap (#12), per the conflation note above — or
  **GAIN tied to 3/6 dB** (not floating 9 dB) with more digital level — see the measured-output
  note in `devkitc-digital/wiring.md`.
- **Speaker: 8 Ω, both ears in parallel.** One 8 Ω speaker per node for bench debugging
  (fewer variables while bringing up the audio path + AEC). Production drives **both ears from
  the single mono MAX98357A** by wiring **two 8 Ω speakers in parallel = 4 Ω** — the amp's
  minimum rated load and its loudest output. **Do not** parallel a third or go below 4 Ω. Each
  speaker then sees ~1.6 W (3.2 W split two ways), so the 3 W rating leaves headroom. A 32 Ω
  helmet driver is the right final form factor but too quiet when paralleled on this amp
  (16 Ω) — using 32 Ω for both ears means revisiting the amp topology.
- **Antenna is mandatory on this board.** The chosen S3 variant is the **WROOM-1U (U.FL/IPEX)**
  module, which has **no PCB antenna** — the U.FL connector is the only RF path. Without a
  2.4 GHz antenna attached, ESP-NOW range is centimeters. **Check the band before buying: 2.4 GHz,
  not 5.8 GHz.** Both bands are sold with the same U.FL connector, in the same shapes, at the same
  price — a 5.8 GHz part will fit perfectly and radiate almost nothing here. Upside of the
  external antenna: real range testing from day one, no board swap needed.
- **No level shifters, no pull-up resistors needed** — everything is 3.3 V logic and uses
  the ESP32 internal pull-ups.
- **Mesh strategy is firmware-only — it does not affect this BOM.** The minimal bring-up
  broadcast link and the full self-healing TDMA mesh are both code on the S3's built-in radio
  (ESP-NOW); neither adds a component, wire, or GPIO. Progressing from bring-up scaffolding to
  the full mesh is a re-flash, not a re-wire or re-purchase. The N16R8 already has the
  flash/PSRAM headroom for the full mesh + audio + AEC, and the U.FL antenna already supports
  range testing — no board swap ever needed.

See `devkitc-digital/bom.csv` for an import-friendly list and `devkitc-digital/wiring.md` for the pin-by-pin connections.
