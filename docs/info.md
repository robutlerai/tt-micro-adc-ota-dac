## How it works

A DAC (digital to analog converter), an OTA (operational transconductance amplifier, here a two-stage amplifier
wired as a unity-gain buffer) and a clocked comparator on one micro tile, together with the instrument that measures
them. A micro tile has no analog pin, so every analog quantity leaves the chip as a count on the eight outputs.

The chain: **DAC-A** (6 bits, an R-2R resistor ladder on the 3.3 V supply, one code = 51 mV) drives the **OTA**. A
**comparator** looks at the OTA output against **DAC-B** (8 bits, one code = 13 mV), the threshold. The comparator
is clocked by an on-chip **ring oscillator** that is started by the same edge that steps DAC-A: a counter lets `K`
periods of the 5-stage ring pass (0 to 17) and a **delay line** adds `TAP` steps of about 0.3 ns (0 to 3), so the sampling instant
is set in steps far finer than the tile's clock. One such sample is a "shot". The host repeats the shot and the chip
counts how many times the comparator answered "above" (a trip). Sweeping the instant and the threshold rebuilds the
OTA's step response: this is equivalent-time sampling, the principle of a sampling oscilloscope.

Three signal paths are selectable: OTA as a buffer (the normal one), OTA bypassed (the comparator sees DAC-A
directly), and OTA in open loop (its two inputs on the two DACs). The ring can also run free, and its frequency
divided by 16 is counted against the tile's clock.

The digital part (configuration latches, shot sequencer, one shared 6-bit counter) is `src/project.v`. The analog
part is a custom layout on gf180mcuD (3.3 V devices, Metal1 to Metal3; every device is drawn by REDA's device
generator, source tree 107e824e6dfed3c315059f56f344859f2a8ea957). In simulation it is `src/analog_model.v`, a
behavioural model whose constants are read from transistor-level simulation of each block at three corners.

### Register port

`ui_in[7:4]` is a register address and `ui_in[3:0]` the data. The addressed register follows the data while `clk` is
high, so `ui_in` changes only while `clk` is low. Addresses 12 to 15 write nothing: they are the shot cycles, and in
them two fields come straight from the pins with no storage on the chip: `ui_in[5:4]` = `TAP[1:0]` and
`ui_in[3:0]` = `B[3:0]`. The host holds `ui_in` still for a whole run of shots.

| Address | Bits | Meaning |
|---|---|---|
| 0 | `A[3:0]` | DAC-A code, low part |
| 1 | `STEP[1:0]`, `A[5:4]` | STEP: the DAC-A bit a shot flips. 0 none, 1 bit 0 (51 mV), 2 bit 1 (0.10 V), 3 bit 3 (0.41 V) |
| 3 | `B[7:4]` | DAC-B code, high part (the low part is on the pins during shots) |
| 4 | `KC[3:0]` | start code of the period counter, low part. The counter counts down and the sample is taken on ring edge 18 - KC, so KC = 17 - K gives K whole periods after the earliest sample |
| 5 | `PATH[1:0]`, -, `KC[4]` | PATH 0 buffer, 1 OTA bypassed, 2 open loop |
| 7 | `TRIM[2:0]` | ring current trim (7 fastest) |
| 8 | `RD`, `CLR`, `MODE[1:0]` | MODE 0 idle, 1 shots, 2 frequency count; CLR clears the counter; RD selects the output |

`uo_out` shows `{trip, fire, 0x2D}` with RD = 0 and the counter with RD = 1. A shot takes two clock cycles at
a shot address (`ui_in[7:6]` = 11): the first raises `fire` (step, ring start, sample), the second captures the comparator's answer in `trip`
and a trip advances the counter.

## How to test

The host scripts are in `host/`. They are plain Python and run unchanged on two transports: the digital twin
(`host/transport_twin.py`, the tile's own Verilog with the behavioural analog model under cocotb, which is how
`test/test.py` runs them) and the Tiny Tapeout demo board (`host/transport_board.py`, MicroPython).

```
cd test && make            # runs every measurement below on the twin and checks the results
```

Quick check by hand: after reset write address 8 = 0 and read `uo_out[5:0]` = `0x2D`.

## How we measure

Every number below is produced by the same script on the twin today and on silicon later. SPICE is transistor-level
simulation of the block (gf180mcuD models, schematic level, no layout parasitics). TWIN is the host script's result on
the digital twin. Three corners are quoted as typical 25 C 3.3 V / slow 125 C 3.0 V / fast -40 C 3.6 V. The silicon
column is empty until chips return.

### 1. Ring frequency (the speed monitor)

| Quantity | The host writes | The host reads | Script | How the result is rebuilt | SPICE | TWIN | Silicon |
|---|---|---|---|---|---|---|---|
| Frequency, trim 7 (fastest) | TRIM; address 8 = CLR + MODE 2; then N cycles at a shot address; address 8 = RD | the counter (6 bits) | `host/measure.py` `ring_hz` | count x 16 x clk rate / N; the counter wraps at 64, so windows of 2, 16, 128 and 1024 cycles are read in turn and each is unwrapped with the one before. Resolution 1 count in 1024 cycles | 1190 / 811 / 1437 MHz | 1190 / 811 / 1437 MHz | |
| Frequency, trim 3 | same | same | same | same | 876 / 728 / 909 MHz | 876 / 728 / 909 MHz | |
| Frequency, trim 0 (slowest) | same | same | same | same | 300 / 374 / 233 MHz | 300 / 374 / 233 MHz | |

Measurable range: 16 x clk rate / 1024 (0.16 MHz at a 10 MHz clock) up to the divider's limit (3.5 GHz at every corner in SPICE).
The ring has 5 stages and oscillates at every trim code at the three corners in SPICE. A ring that does not
oscillate reads 0.

### 2. DAC linearity (DAC-A against DAC-B)

| Quantity | The host writes | The host reads | Script | How the result is rebuilt | SPICE | TWIN | Silicon |
|---|---|---|---|---|---|---|---|
| DAC-A level per code, in DAC-B codes | PATH 1 (bypass), STEP 0, A; for each trial B: shots | the counter after n shots | `host/measure.py` `dac_transfer`, `threshold` | the DAC-B code at which the trips change from all to none, by bisection; a code that trips part of the time places the level inside that code | 4.00 codes per DAC-A code by design | 4.000 codes per code | |
| INL (integral non-linearity), worst code | same | same | `host/analyse.py` `inl_dnl` | end-point line through the first and last code | DAC-A alone 0.20 / 0.35 / 0.15 LSB; DAC-B alone 0.27 / 0.47 / 0.30 of its own LSB | 0.25 LSB; 0.36 LSB with 0.5 % random bit-weight errors added | |
| DNL (differential non-linearity), worst code | same | same | same | same | DAC-A alone 0.34 / 0.59 / 0.24 LSB; DAC-B alone 0.26 / 0.28 / 0.36 of its own LSB | 0.25 LSB; 0.50 LSB with the random errors | |

What this measures is the DIFFERENCE between the two ladders: a bend common to both cancels. DAC-B is monotonic at the
three corners in SPICE. Resolution: half a
DAC-B code (0.125 DAC-A LSB) per level. Range: DAC-A codes 24 to 63 (below about 1.2 V the comparator's input pair has
no headroom). The resistor mismatch (0.5 % per bit) is an assumption: the foundry models carry no mismatch for this
resistor.

### 3. OTA step response, large step (slew rate, settling, overshoot)

| Quantity | The host writes | The host reads | Script | How the result is rebuilt | SPICE | TWIN | Silicon |
|---|---|---|---|---|---|---|---|
| Output against time | PATH 0, A = 36, STEP 3 (0.41 V); for each K and TAP: bisection on B with n shots per trial | the counter after n shots | `host/measure.py` `step_response` | each (K, TAP) gives one level, the DAC-B code where the trips change; time = K x ring period (from measurement 1) + TAP x tap step | figure below | figure below | |
| Tap step | same data | same | `host/analyse.py` `tap_step` | while the output slews, the level is a plane in (K, TAP); the ratio of its two slopes times the ring period | 286 / 467 / 191 ps | 290 / 495 / 183 ps | |
| Slew rate | same | same | `host/analyse.py` `metrics` | 20 % to 80 % of the step over the time between those crossings | 52 / 53 / 58 V/us | 48 / 45 / 55 V/us | |
| Rise time, 10 % to 90 % | same | same | same | interpolated crossings | 7.0 / 7.1 / 6.5 ns | 7.3 / 7.1 / 6.6 ns | |
| Settling to one DAC-A code (51 mV) | same | same | same | last sample outside the band, counted from the first sample | 8.5 / 8.5 / 8.0 ns from the step | 6.5 / 5.9 / 6.4 ns from the first sample | |
| Overshoot | same | same | same | peak above the settled level | 0.2 / 0.1 / 0.9 % | 0.0 / 0.0 / 0.0 % (floor: half a DAC-B code is 1.6 % of this step) | |

![Step response, simulated and twin](step-response.png)

Range: delays up to 17 ring periods + 3 taps at the fastest ring setting (15 / 22 / 12 ns); a longer tail is reached by slowing the ring with TRIM (period up to about 3.3 ns at TRIM 0, typical: about 56 ns, at a coarser spacing; the slowest settling in SPICE over 45 corners is 24.4 ns); amplitude in steps of one DAC-B code (13 mV), or finer where a
code trips part of the time. The four taps must span one ring period for the time axis to have no gap: the period is
0.84 / 1.23 / 0.70 ns and the four taps span 1.14 / 1.87 / 0.76 ns, so every period is covered at the three corners; the time resolution is one tap, 0.29 / 0.47 / 0.19 ns. The earliest sample the chip can take is 1.70 / 2.73 / 1.17 ns after the step (typical / slow / fast, from circuit simulation of the ring start, the five-stage counter, the delay line at tap 0): the first part of the edge is not seen, and the analysis reads a crossing before the first sample on the line from the level before the step. A run of shots is at most 63 long (the counter has 6 bits); the host takes longer runs in pieces.

### 4. OTA step response, small step (bandwidth)

| Quantity | The host writes | The host reads | Script | How the result is rebuilt | SPICE | TWIN | Silicon |
|---|---|---|---|---|---|---|---|
| Rise time, 10 % to 90 %, 0.10 V step | PATH 0, A = 32, STEP 2; K, TAP and B as in measurement 3, 32 shots per trial | the counter | `host/measure.py` `step_response` | `host/analyse.py` `fit_rise`: one time constant fitted to every point of the trace (a step of 4 or 8 codes is too coarse for two crossings); rise = 2.2 x time constant | 4.1 ns at typical (2.0 to 8.8 over 45 corners, 50 mV step) | 4.1 / 6.5 / 3.2 ns; 51 mV step (STEP 1): 4.8 / 5.2 / 3.5 ns | |
| Closed-loop bandwidth | same | same | `host/analyse.py` `metrics` | 0.35 / rise time | 85 MHz at typical (40 to 177 over 45 corners) | 85 / 54 / 108 MHz; 51 mV step: 73 / 68 / 100 MHz | |

![Small step and ring frequency](small-step-and-ring.png)

Range: rise times from about two tap steps (0.2 ns, bandwidth 1.7 GHz) to the delay span.

Where the difference between the SPICE and TWIN columns comes from (typical corner): the behavioural model's own
small-step rise time is 4.6 ns with the DAC's edge in front of the OTA, as on the chip, and 4.5 ns for the OTA alone,
against 4.1 ns in SPICE for the OTA alone. So the model accounts for 10 % and the DAC's edge for the rest of the
model's part. The host's reconstruction then reads 4 % (51 mV step) and -11 % (0.10 V step) above the model's
own value, because each level is known to half a code of a 4 or 8 code step; with the Monte Carlo offsets set the
51 mV step reads 5.6 ns. On silicon the reconstruction error is the part that remains.

### 5. OTA in open loop (offset, gain bound) and trip probability

| Quantity | The host writes | The host reads | Script | How the result is rebuilt | SPICE | TWIN | Silicon |
|---|---|---|---|---|---|---|---|
| Input offset of the OTA | PATH 2, A; B swept across 4 x A | trips per n shots at each B | `host/measure.py` `open_loop` | the DAC-B code at which the OTA output changes rail | sigma 2.9 mV (mismatch Monte Carlo, 200 runs) | flips between codes 159 and 160 for A = 40 (no offset set) | |
| DC gain, lower bound | same | same | `host/analyse.py` `open_loop_read` | output swing over the input step that flips it (one DAC-B code) | 94.6 dB (85.9 to 97.0) | above 44 / 45 / 43 dB | |
| Comparator offset | PATH 1, as measurement 2 | as measurement 2 | `host/measure.py` `dac_transfer` | a constant shift of every level | sigma 7.7 mV (mismatch Monte Carlo, 72 runs) | 0 in the nominal twin; a set offset shifts all levels | |
| Comparator noise | PATH 0, STEP 0; B at the level and one code either side, 128 shots | trips at each code | `host/measure.py` `probability` | a level within the noise of a code trips part of the time | not simulated (0.6 mV rms assumed) | trips 128, 128, 0, 0 of 128 shots across codes 158 to 161 | |

The DC gain itself (about 50,000) cannot be read with a 13 mV input step: one code moves the output from rail to
rail, which bounds the gain from below and no more.

## External hardware

None. The Tiny Tapeout demo board is the host.
