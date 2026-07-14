# PCB — KiCad projects + fabrication outputs

**Empty by design.** Nothing here until the protoboard design is validated (2-node voice link
+ AEC on real hardware). Committing a board before that would freeze unmeasured assumptions.

The board-level *designs* that will become these KiCad projects live with the production
variant, not here:

- [`../schematics/production/platform.md`](../schematics/production/platform.md) — shared
  common-platform spec (compute, power/BEC, RF, stackup)
- [`../schematics/production/board-digital.md`](../schematics/production/board-digital.md) —
  digital front-end board
- [`../schematics/production/board-analog.md`](../schematics/production/board-analog.md) —
  analog front-end board
- [`../schematics/production/bom.md`](../schematics/production/bom.md) — parts + the
  measurement gates that must close first

When this directory fills, it holds: KiCad project, schematic, layout, gerbers, drill,
pick-and-place. Licensed CERN-OHL-S v2 (see [`../LICENSE`](../LICENSE)).
