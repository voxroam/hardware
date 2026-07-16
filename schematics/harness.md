# Harness — cable class, gauge, connectors

The **cable, and the socket it terminates in**. This file is authoritative for connector
*selection* (part, pitch, poles), cable class, gauge, twist/shield scheme, and the cross-plug
distinctness rule.

## Who owns what — do not restate across layers

Each fact lives in exactly one layer. The mic contradiction that produced the 2026-07-14
correction (a board doc claiming "mic on-board" while the cable map drew a 30 cm remote run)
came from two files owning one fact. Keep the split:

| Layer | Owner | Fact |
|---|---|---|
| **Net** | `<variant>/wiring.svg` + `wiring.md` | pin → pin. **Connector-agnostic** — a net diagram does not change when a wire moves onto a connector |
| **Cable + socket** | **this file** | class, gauge, twist/shield, connector part, distinctness |
| **Board side** | `production/board-*.md`, `production/platform.md` | connector **ref** (J2/J3/J4) + **pin assignment** + footprint/keepout |
| **Spatial** | [`../enclosure/assembly-cable-map.svg`](../enclosure/assembly-cable-map.svg) | lengths, placement, EMI routing — **authoritative for lengths** |

Evidence the split works: when the digital mic moved from on-board to remote,
`devkitc-digital/wiring.svg` needed **zero** edits (it is a pure net), while the board doc that
owned the physical claim needed four.

## Gauge here is a mechanical choice, not an electrical one

At the documented run lengths (≤ 35 cm) and node currents (< 2 A), voltage drop is 1–2 orders
below anything that matters:

| Line | Worst case | Drop | Verdict |
|---|---|---|---|
| Speaker | 24 AWG, 35 cm, 0.9 A | round trip = 0.7 m of conductor → ~**0.06 Ω** series vs a 4 Ω load ≈ **0.13 dB** | inaudible |
| Cell | 20 AWG, ~10 cm, 2 A | **~5 mV** | irrelevant |

So gauge is set by **flex-fatigue, crimp fit and EMI practice**, not by current — and one gauge
per line covers the whole open decision space (24 AWG is right whether the output stage lands on
ES8388 HP-out at tens of mA or PAM8403 BTL at ~1 A).

**No measurement gates gauge.** The open measurements gate *other* parameters — see
[What is gated](#what-is-gated) at the bottom. Do not treat the numbers here as placeholders
waiting on a bench result; they are not.

## Material — every line

**Silicone insulation, high strand count.** No solid core, no PVC. Vehicle vibration + heat +
repeated helmet flex is a flex-fatigue environment; stranded silicone is the requirement, and
it applies to every line below without exception.

> **Pre-made pigtails are PVC ribbon.** Buying a pre-crimped JST pigtail (the usual way to dodge
> a crimp tool) gets you thin PVC hookup wire, parallel and untwisted — it satisfies neither this
> rule nor the twist rules below. Acceptable on an open bench rig; **not** spec for anything that
> goes in a helmet. To build to spec you crimp your own silicone wire.

## Grounds, twist and interleave — what they do, and how to terminate them

The tables below say "twisted" and "interleave GND", which are **two different fixes for two
different problems**, and neither works if the ground is terminated wrong. Written out because
getting this wrong is silent: the link still works, it just couples.

### Common ground is the reference, not a nicety

A signal is a voltage **relative to a reference**. If two boards do not share a ground, "3.3 V"
has no meaning at the receiver and the link does not work at all. That is why the ground is
marked mandatory, independent of any noise argument.

The subtlety: **the boards are usually already grounded to each other** — through the shared cell,
or on the bench through both USB cables and the laptop chassis. That path is a metre long. The
ground *in the cable* exists to give the return current a path **millimetres** from its signal
instead of a metre-long excursion. This is why the Stage-B bridge worked before ground returns
were added, and why adding them fixed the crosstalk rather than enabling the link.

### Every ground wire is the same net — the copies are for geometry

The multiple GND conductors in one cable are **not** separate returns for separate circuits. They
are parallel copies of a single net, placed for EMI. This is the fact that makes the rest obvious.

### Interleave ≠ twist

| | What it is | What it fixes |
|---|---|---|
| **Interleave** | alternate GND *pins* between signal *pins* in the connector, so no two signals sit adjacent | **signal-to-signal** coupling inside the bundle — the ground pin is a barrier, so a clock edge does not couple into its neighbour |
| **Twist** | wrap each signal around a ground wire along the *cable* | coupling **with the outside world** — the twist shrinks the signal/return loop area, so the pair radiates and picks up less |

Interleave is a **connector** property; twist is a **cable** property. The Stage-B crosstalk fix
was interleaved ground returns, not twisting.

### Terminate every ground at BOTH ends

A ground wire connected at **one** end is a shield and little else. To be a **return path** — the
entire point — it must land on ground at **both** boards, so the outbound current has an adjacent
path home. "Three grounds at one end, one at the other" throws the benefit away.

- **Land each ground on its own nearby GND pad** where pads allow (devkit headers have several).
  Shortest, most independent return per signal.
- **Joining them is acceptable** — but join **at the board**, not mid-cable. Merging three grounds
  into one blob 5 cm back and running a single wire in re-creates the long shared return you were
  paying three wires to avoid.
- **Any GND pad is electrically identical** (one pour, one net). Choose the one **physically
  closest** to the connector: the return follows the wire and then the copper, so a detour to a far
  pad partly undoes the work.

### Where the effort actually belongs

- **Inter-board (S3 ↔ WROOM):** short, inside the shell. **Interleave; do not bother twisting.**
  No power crosses it — each board is fed separately — so it carries only signal return current
  (mA). Gauge is irrelevant here; **geometry is everything**.
- **Mic (remote):** 15–20 cm passing inches from a 2.4 GHz antenna and a class-D switcher.
  **Twist, per pair, no exceptions** — see the front-end delta below.

## Invariant core — all variants

These do not change across any cell of the [variant matrix](README.md).

**Lengths are not listed in this file.** They are owned by
[`../enclosure/assembly-cable-map.svg`](../enclosure/assembly-cable-map.svg), which the table at
the top of this file names authoritative for them — restating them here is exactly the two-owners
pattern that produced the mic correction. Where a length is discussed below it is as *rationale*
for a cable-class choice, not as the spec.

| Line | Conductors | Cable | Gauge | Connector |
|---|---|---|---|---|
| **Antenna** | coax | **RG178** | n/a | U.FL → **SMA/RP-SMA bulkhead** |
| **Inter-board** (S3 ↔ WROOM: I2S bridge + PRIO) | **7** | interleaved, untwisted | **28–30 AWG** | **JST-GH 7-pin** locking, per board edge |
| **Prog / debug** | 6 | — | **28 AWG** | 6-pin 0.1″, FTDI-basic pinout |

- **Antenna:** strain-relieve the U.FL end — it is the fragile connector, and the cable map
  already routes the feed vertically up the rear shell, off the skull.
- **Inter-board:** interleave **GND between BCLK / WS / DATA**. This is not theory — it is the
  fix that resolved the Stage-B bridge crosstalk on the bench. Keep the run short.

  > **Pole count RESOLVED 2026-07-16: 7, was "6–8".** The range was unbuildable — it never said
  > what chose between them, and its "+ UART" reserved conductors for a control link that
  > `devkitc-digital/wiring.md` shows was never built. 7 = the 4 real signals (BCLK, WS, DATA,
  > PRIO) + 3 interleaved grounds: `GND · BCLK · GND · WS · GND · DATA · PRIO`. Both clocks are
  > flanked by ground; DATA takes ground on one side and PRIO on the other, which is harmless
  > because **PRIO is a static level, not a clock** — it does not switch, so it injects nothing.
  >
  > **7 is also the cross-plug guard.** The mic is **GH-8** at the same 1.25 mm pitch, so an 8-pin
  > inter-board cable would be **mate-compatible with the mic** — two identical sockets on one
  > node. The distinctness table below covers only *external* connectors on the reasoning that
  > this one is internal; that holds in a sealed shell but not on an open bench rig, which is the
  > unit that gets handed to a tester. A cross-plug would drive the classic's outputs onto the
  > mic's VDD / L-R pins. Same lesson as the cell-vs-speaker mis-mate: **make them physically
  > unable to mate**, do not rely on care.
- **Prog:** every variant keeps the WROOM consumer link, so every variant has this. Must remain
  reachable with the case open without prying the board sandwich apart.

## Front-end deltas

### Digital (INMP441 I2S mic + MAX98357A)

| Line | Conductors | Cable | Gauge | Connector |
|---|---|---|---|---|
| **Mic (I2S, remote)** | 8 | **4 twisted pairs**: BCLK/GND, WS/GND, SD/GND, VDD/GND | **28 AWG** | **JST-GH 8-pin** (1.25 mm, locking) |
| **Speaker** | 2 | twisted pair | **24 AWG** | **JST-PH 2-pin** (2.0 mm) |

**Geometry.** Module on the **left cheek, external clamp**; mic at the **left mouth corner,
off-axis** (off the breath axis — that is what defeats plosives; the foam windscreen and
staying out of the chin-vent airflow handle wind, not plosives). Straight-line is ~8–12 cm;
with the shell gland, strain relief and a service loop, the real run is **~15–20 cm** — about
half the ≤ 30 cm budget. The ≤ 50 cm "absolute, with care" case does not arise.

Mic run rules (from the cable map — honor all of them):

- **33 Ω series on BCLK/WS** at the module end.
- **Decouple VDD and strap L/R at the mic**, not at the module.
- A GND return **per clock** — that is why this is 8 conductors, not 6. L/R strapping at the
  mic frees a pin; per-clock returns spend them.
- **SD fails first** — watch for frame glitches when qualifying a cable.
- 16-bit slots → 512 kHz BCLK.

> **Why the mitigations survive the short run.** At ~15–20 cm, length is *not* the
> signal-integrity risk — 512 kHz over 20 cm has enormous margin. The pairs and series
> resistors are there because the run passes within inches of a **class-D switcher and a
> 2.4 GHz antenna**. They are justified by EMI proximity, not by distance, so do not drop them
> on the grounds that "the cable is short." The cable map's rule stands: never bundle mic I2S
> with speaker or antenna — cross at 90°.

### Analog (ES8388 codec + electret boom)

| Line | Conductors | Cable | Gauge | Connector |
|---|---|---|---|---|
| **Mic (electret, remote)** | 2–3 **+ shield** | **shielded** — mandatory | 28 AWG | on the harness connector below |
| **Speaker** | **2 per channel + shared GND** (output A/B) · **4 total, 2 dedicated per channel** (output C — no shared GND) | twisted pair | **24 AWG** | on the harness connector below |
| **Harness (mic + speakers, one connector)** | 4 or 6 pole | — | — | **4-pole TRRS** (output A/B) · **6-pole** (output C) |

- **Shielding is a cable-class requirement, not a gauge one.** The electret is a high-impedance
  analog source next to a class-D switcher and a 2.4 GHz radio. Ground the shield at the
  **board end only** — both ends makes a ground loop.
- **The output stage changes the speaker NET, not just the pole count.** A/B (ES8388 HP-out /
  single-ended amp) are ground-referenced: both speakers and the mic share one return, which is
  the whole reason 4 poles suffice. C (PAM8403 **BTL**) has **no shared ground** — each speaker
  is driven between two anti-phase pins, so L and R each need their **own pair** and the mic has
  no speaker ground to share. That is 6 poles *because the wiring is different*, not a wider
  plug on the same wires. **A C-option amp must never be plugged into an A/B shared-GND
  harness** — the sleeve would short one output pin per channel to the mic return. Build the
  harness only after the stage is decided; see [What is gated](#what-is-gated) and the A/B/C
  table in [`production/board-analog.md`](production/board-analog.md) → Output stage A2.

## Stage deltas

| Stage | Cell line |
|---|---|
| **devkitc** | 2 cond · **20 AWG** · **JST-VH 2-pin** (3.96 mm) · **carries 5 V, not cell voltage** — see below. |
| **xiao** | **Not ours.** The board charges its own cell at its onboard BAT pads. |
| **production** | 2 cond · **20 AWG** · **JST-VH 2-pin** (3.96 mm) · internal, inside the enclosure. ~1.5–2 A peak as the cell sags. |

### devkitc power inlet — 5 V, and why it is not the cell

Added 2026-07-16. The devkit row used to read *"None. Runs on USB bench power"*, which stopped
being true the moment the node had to leave the desk: a rider cannot be USB-tethered, and
measuring draw through a USB cable means cutting one.

**One inlet, `JST-VH 2-pin`, carrying 5 V.** Whatever supplies it lives on the far side of the
plug:

| Source | Why |
|---|---|
| **Bench PSU @ 5 V** | the ammeter *is* the draw measurement — no shunt, no hacked cable. And a stiff supply removes the confound: a laptop port's own limit cannot be told apart from a node that draws too much. |
| **18650 + 5 V boost (≥2 A out)** | the same inlet, for road tests. |

**The inlet is 5 V because a 1S cell CANNOT feed a devkit.** The 5 V pin feeds an onboard LDO
needing ≈4.4 V to make 3.3 V; a cell at 3.7 V nominal sits *in dropout*, the 3.3 V rail follows the
cell down, and the board browns out — the exact signature that has already cost this project a
module. So the cell needs a boost, and the boost's output is what the inlet carries.

**Production is a different topology, deliberately.** There, bare modules take 3.3 V and the amp
runs **straight off the cell** — no boost, no dropout. Consequence worth stating: the amp sees
~3.7 V there vs 5 V here, i.e. **roughly half the power**. Any output level tuned against this
5 V inlet is optimistic for production.

**Same connector as the production cell line, on purpose** — VH 2-pin, 20 AWG, keyed. Bench PSU
and battery pack swap without touching the node, and the keying is what stops a reversed feed:
**the devkit's 5 V pin bypasses the USB input protection**, so reverse polarity there is fatal,
not a fuse event.

> **The mux quirk applies to this line.** A devkit flips to USB power the moment a cable is
> plugged in, starving a 5 V-pin feed. While running from the inlet, use a **data-only** USB cable
> for serial — otherwise you are silently back on USB and measuring the wrong thing.

## Connector distinctness — cross-plug prevention

Every external connector differs in **both pitch and pin count**, so none can mate with another:

| Line | Connector | Pitch | Poles |
|---|---|---|---|
| Cell (production) | JST-VH | 3.96 mm | 2 |
| Speaker | JST-PH | 2.0 mm | 2 |
| Mic (digital) | JST-GH | 1.25 mm | 8 |
| Antenna | SMA / RP-SMA | screw | — |
| Charge | USB-C | — | — |
| *(internal)* Inter-board | JST-GH | 1.25 mm | **7** — see above: **not 8**, so it cannot mate with the mic |

> **Why the cell is VH — do not "simplify" it back to PH.** The design originally specified
> **JST-PH 2.0** for the cell (`platform.md` J2) *and* a 2-pin JST for the speaker
> (`board-digital.md` J3) — the same connector. They were mate-compatible: a 4.2 V cell could be
> plugged into the amp output, or the speaker across the cell terminals. Corrected 2026-07-14:
> **the cell (J2) moved to VH; the speaker (J3) stays PH and must** — moving *both* to VH would
> just recreate the mis-mate at a new pitch. **Distinct pitch is the guard — pole count is not**,
> because cell and speaker are both 2-pin and always will be.

## What is gated

Recorded explicitly rather than left as silent absence.

| Parameter | Gated on | Where |
|---|---|---|
| Cell **capacity** (not gauge) | node average draw — **now just a bench PSU on the devkit's J1 inlet; its ammeter is the measurement** (no shunt, no cut cable) | [`production/bom.md`](production/bom.md) |
| Output **stage** + harness **connector poles** (not gauge) | in-helmet SPL test at road speed | [`production/board-analog.md`](production/board-analog.md) A3 |
| **Nothing about gauge** | — | see the top of this file |

If the draw measurement returns a peak far above ~2 A, revisit the cell line only — it is the
one row where a surprise would move a number.
