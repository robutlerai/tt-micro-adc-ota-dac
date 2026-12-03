![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg)

# DAC, OTA and comparator with an on-chip step sampler

A Tiny Tapeout GF 26e (GF180MCU) micro tile by Robutler. See [docs/info.md](docs/info.md).

The tile is a custom layout: `gds/` and `lef/` are the submission and `gl/` is its gate-level netlist. `src/` holds the
RTL of the digital part and the behavioural model of the analog part that the tests in `test/` and the host scripts in
`host/` run against.
