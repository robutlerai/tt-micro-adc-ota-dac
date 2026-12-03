## How it works

This micro tile is the digital controller of an on-chip loopback: a DAC drives an OTA (operational
transconductance amplifier), and an ADC (analog-to-digital converter) digitises the OTA output. Digital codes
go in and come out; no analog pins are used.

**Status: controller shell; the analog design is in progress.** This revision holds the controller's digital paths
only, with the same pin map the analog revision will keep. In progress: the DAC, the OTA, the ADC, on-chip bias, a
small configurable clock generator, and an on-chip equivalent-time sampler that measures the OTA's bandwidth, slew
rate, settling and overshoot from the outputs. Each measurement will be documented with what the host writes and
reads, the simulated prediction, the digital twin's prediction, and a column for the silicon result.

Modes, selected by `ui_in[7:6]`:

| Mode | Output |
|---|---|
| 00 loopback | the code on `ui_in[5:0]`, registered (stand-in for DAC, OTA and ADC) |
| 01 ramp | an 8-bit counter (the DAC ramp self-test) |
| 10 pattern | an 8-bit LFSR, x^8 + x^6 + x^5 + x^4 + 1 (the ADC code self-test) |
| 11 id | `0xAD` |

## How to test

Hold `rst_n` low for a few clocks, then release it. Set `ui_in[7:6]` = 00 and a 6-bit code on `ui_in[5:0]`:
`uo_out` shows the code one clock later. Mode 01 counts up by one each clock, mode 10 walks all 255 non-zero
LFSR states, mode 11 reads `0xAD`.

## External hardware

None.
