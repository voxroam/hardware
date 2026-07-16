# PCB — Analog-mic node board

> **PAPER ONLY — nothing built, fabricated, or procured.** See [`README.md`](README.md) → *Status*.

Production board, **analog audio front-end**: ES8388 codec + analog electret on a boom +
speakers on one swappable harness connector (COTS-style). Buys **one connector instead of two**
(mic + both speakers share it), a **thin shielded 2–3-conductor** boom cable instead of the
digital board's 8, and runs **beyond ~30 cm**; costs a codec IC, an I2C-controlled analog
section, and real analog-layout discipline near the radios.

**Common platform** (compute, power/charge/BEC, RF, USB, stackup) — see
[`platform.md`](platform.md). This file is the **audio-section delta + external connector + layout
notes** only. Schematic-level, not Gerbers (see the `platform.md` scope note).

Front-end logic + register/init detail:
[`devkitc-analog/wiring.md`](../devkitc-analog/wiring.md). Parts:
[`devkitc-analog/bom.md`](../devkitc-analog/bom.md).

---

## Audio section

| Ref | Part | Notes |
|---|---|---|
| U8 | **ES8388** codec | I2S + I2C, mic bias/PGA/ADC + DAC. CE → GND (I2C addr **0x10**) |
| MK1 | **Electret mic** (analog) | on the **boom**, via the external connector |
| A2 | **Output stage** (SPL-gated) | A: none (U8 HP-out) · B: SE HP amp (TPA6132A2) · C: BTL PAM8403 |

### Net list — digital (U1 = ESP32-S3 I2S0 master + I2C)

| Net | U1 pin | U8 (ES8388) |
|---|---|---|
| I2S0_MCLK | GPIO13 | MCLK (256 × 16 kHz = 4.096 MHz) |
| I2S0_BCLK | GPIO42 | SCLK |
| I2S0_WS | GPIO41 | LRCK |
| I2S0_DOUT | GPIO14 | DSDIN (DAC in) |
| I2S0_DIN | GPIO21 | ASDOUT (ADC out) |
| I2C_SCL | GPIO9 | CCLK |
| I2C_SDA | GPIO8 | CDATA |
| AMP_EN | GPIO11 | → A2 shutdown/mute |

I2C is **shared with the fuel gauge** ([`platform.md`](platform.md)) — one bus, 4.7 kΩ pull-ups, distinct addresses.
`I2C_SDA/SCL` also reach U6. AEC reference is the software playback buffer — **no loopback**.

### Net list — analog (U8 front + back end)

| Net | U8 pin | To |
|---|---|---|
| MICBIAS | MICBIAS | → MK1 electret **+** via 2.2 kΩ (bias set per capsule — no default) |
| MIC_IN | LINPUT1 | ← MK1 signal, AC-coupled 1 µF (mono → **left**) |
| L_OUT / R_OUT | LOUT1/ROUT1 (opt A) **or** LOUT2/ROUT2 (opt B/C) | → A2 → harness |
| power | AVDD/DVDD/PVDD/HPVDD | +3V3, per-rail 0.1 µF + 10 µF; AGND/DGND star |

### Output stage A2 — picks the speaker net (SPL-gated)

**This is the one copy of the A/B/C table.** Parts list: [`../devkitc-analog/bom.md`](../devkitc-analog/bom.md)
A3. Connector part/poles are owned by [`../harness.md`](../harness.md).

| Option | Stage | Speakers | Speaker net | Note |
|---|---|---|---|---|
| **A** | U8 HP-out direct | 16–32 Ω | 2 wires + **shared GND** return | ground-referenced, quietest |
| **B** | line → SE HP amp (TPA6132A2) | 16–32 Ω | 2 wires + **shared GND** return | louder, shares GND, +1 IC |
| **C** | line → BTL PAM8403 | 4–8 Ω | **4 wires — SPK L± and R±, no shared GND** | loudest |

**A→B is an amp swap; A/B→C changes the net, not just the connector.** A BTL stage drives each
speaker between two anti-phase pins, so L and R each need their **own dedicated pair** and there is
no ground to share with the mic return. Anything downstream that assumes a common speaker
ground — the harness, the sleeve-grounded TRRS, a shared-GND wiring diagram — is invalid under C
and must be rebuilt, not re-terminated. **Never plug a BTL stage into a shared-GND harness:** the
sleeve shorts one output pin of each channel to the mic return.

Decide by in-helmet SPL test at road speed (same gate as the digital board's boost).

## External connector — mic + speakers on one harness

| Option | Connector (J3) | Pinout |
|---|---|---|
| A / B | **4-pole 3.5 mm TRRS** | Tip = SPK-L+ · Ring1 = SPK-R+ · Ring2 = MIC · Sleeve = **shared GND** |
| C | 6-pole locking | SPK-L± · SPK-R± · MIC · GND (BTL speakers have no shared ground) |

The shared sleeve ground is the whole reason 4 poles suffice — mic and speakers **must not** be
on independent grounds in options A/B.

## Layout notes (delta over `platform.md`) — the analog risk

This board's real difference from the digital track is **analog integrity next to two radios**:

- **Analog star ground** for U8 AGND / MICBIAS / mic return; single tie to the digital ground.
- **Guard the mic-bias and analog-out traces** — keep them away from the antennas, the U5 buck
  switch node, and the I2S/MCLK digital nets. MCLK (4.096 MHz) is the most likely aggressor.
- **Shield the boom cable** and its entry; the mic runs analog off-board through an RF field.
- If range/audio testing shows hum or RF ingress into the mic, this is the section to fix — the
  digital board doesn't have it.

## Board-unique BOM delta

Add to the common platform: U8 (ES8388), MK1 (electret), A2 (output stage per option), J3
(TRRS or 6-pole). **Remove** INMP441 + MAX98357A (digital board only). I2C now has **two**
consumers (U6 gauge + U8 codec) on the shared bus.

## Assembly / bring-up order

1. Populate + bring up the common platform (power, BEC → 3V3, both ESP32, LED, I2C).
2. Bring up U8 over I2C — **confirm it ACKs at 0x10**. If not, stop (Fault LED), do not run
   audio on a default.
3. Wire MICBIAS + electret to LINPUT1; wire the chosen A2 output to J3. Loopback mic → speaker
   to confirm the analog path + AEC.
4. Second board identical → confirm 2-node mesh voice.
5. Confirm the WROOM bridge mixes phone audio through the ES8388 DAC with priority ducking.
