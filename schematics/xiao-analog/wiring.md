# Wiring — XIAO ESP32-S3 + analog front-end

> **STUB — this permutation is not specified.** See [`bom.md`](bom.md) for why.

No pin map here, and none should be invented: the blocking question is whether the ES8388's
I2C control bus **fits at all** on the XIAO's 11 header pins, which
[`../xiao-digital/wiring.md`](../xiao-digital/wiring.md) already fills completely.

Resolve that first. If it does not fit, this cell of the matrix is not "todo" — it is
**infeasible on this board**, and the matrix should say so.

No `wiring.svg` exists for this variant.
