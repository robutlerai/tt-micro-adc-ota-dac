## How it works

**Every analog block that draws current is power-gated, except the two DAC resistor ladders: they stay on the supply but carry no current when the tile is off (MODE 0 holds their codes at 0).**

![Supply current of the whole tile through switch-off, post-layout simulation of the extracted tile at the typical, slow and fast corners: linear scale on the left, log scale on the right, falling from about 0.5 mA (MODE 3, analog biased, no measurement running) to a leakage floor of about 3 nA; bold: the current averaged over the preceding 20 ns, faint: the raw current](power-off-current.png)

Bold: the supply current averaged over the preceding 20 ns (one period of a 50 MHz tile clock); faint: the raw current. The raw spikes are the MODE 0 write itself (the data pins change 10 ns before the clock edge, then the clock rises and falls); once the switches open, the current never rises above its on level. Before the edge the tile is in MODE 3 with the analog part biased and no measurement running. A running frequency count (MODE 2, ring running) draws about 2.1 times the MODE 3 current. The off values in the table (3.1 / 4.4 / 3.1 nA) come from 10 us idle runs; the switch-off trace reaches the same few-nA floor within about 10 us.

| Corner | Off (MODE 0) | On (MODE 3, analog biased, no measurement running) | Wake: from the clock edge that writes MODE 3 to the switched rail within 10 mV of its final value | Turn-on current peak |
| --- | --- | --- | --- | --- |
| Typical, 25 C, 3.3 V | 3.1 nA | 507 uA | 31 ns | 1.78 mA |
| Slow, 125 C, 3.0 V | 4.4 nA | 505 uA | 30 ns | 0.91 mA |
| Fast, -40 C, 3.6 V | 3.1 nA | 574 uA | 23 ns | 3.10 mA |

Post-layout simulation of the extracted tile. A running measurement draws more than MODE 3: MODE 1 (a shot every two cycles of a 10 MHz clock) 549 / 482 / 685 uA, MODE 2 (frequency count, ring running) 1073 / 840 / 1385 uA (typical / slow / fast).

The extracted netlist leaves out the junction between the n-wells and the substrate. Estimated from the drawn area of the always-on wells, it adds about 0.12 / 0.97 / 1.37 nA (typical / slow / fast), which puts the off current at about 3.2 / 5.4 / 4.5 nA.

A DAC (digital to analog converter), an OTA (operational transconductance amplifier, here a two-stage amplifier
wired as a unity-gain buffer) and a clocked comparator on one micro tile, together with the instrument that measures
them. A micro tile has no analog pin, so every analog quantity leaves the chip as a count on the eight outputs.

The chain: **DAC-A** (6 bits, an R-2R resistor ladder on the 3.3 V supply, one code = 51 mV) drives the **OTA**. A
**comparator** looks at the OTA output against **DAC-B** (8 bits, one code = 13 mV), the threshold. The comparator
is clocked by an on-chip **ring oscillator** that is started by the same edge that steps DAC-A: a counter lets `K`
periods of the 5-stage ring pass (0 to 17) and a **delay line** adds `TAP` steps of about 0.6 ns (0 to 3), so the sampling instant
is set in steps far finer than the tile's clock. One such sample is a "shot". The host repeats the shot and the chip
counts how many times the comparator answered "above" (a trip). Sweeping the instant and the threshold rebuilds the
OTA's step response: this is equivalent-time sampling, the principle of a sampling oscilloscope.

### Power gating at a glance

The analog part sits behind on-chip PMOS power switches and is switched off whenever the tile is idle (MODE 0, and from
reset). Every figure below is a post-layout simulation of the extracted tile (the layout with its wiring capacitance; the n-well to
substrate junction is not in it, see the junction row), at the corner named in the column, except the junction row and the last row.

| Quantity | Typical, 25 C, 3.3 V | Slow, 125 C, 3.0 V | Fast, -40 C, 3.6 V | Source |
| --- | --- | --- | --- | --- |
| Supply current, analog part off (MODE 0 after reset, settled) | 3.1 nA | 4.4 nA | 3.1 nA | post-layout simulation, average of the last 3 us of 10 us |
| Supply current, `rst_n` held low, every pin at 0 | 3.1 nA | 4.3 nA | 3.0 nA | post-layout simulation, as above |
| N-well to substrate junction leakage, not in the extracted netlist (add it to the two rows above) | 0.12 nA | 0.97 nA | 1.37 nA | estimate from the drawn area of the always-on n-wells with the foundry diode model, not simulated on the tile |
| Supply current, analog part on (MODE 3, analog biased, no measurement running) | 507 uA | 505 uA | 574 uA | post-layout simulation, average over 1 us |
| Supply current, MODE 1 shots (a shot every two cycles of a 10 MHz clock) | 549 uA | 482 uA | 685 uA | post-layout simulation, average from 3.7 to 5.8 us of the run (shots from 3.6 us) |
| Supply current, MODE 2 frequency count (ring running) | 1073 uA | 840 uA | 1385 uA | post-layout simulation, average from 3.6 to 5.8 us of the run (MODE 2 written at 2.6 us) |
| Wake: from the clock edge that writes MODE 3 to the switched rail within 10 mV of its final value | 31 ns | 30 ns | 23 ns | post-layout simulation |
| Turn-on current: peak / average over the first 200 ns | 1.78 / 0.55 mA | 0.91 / 0.49 mA | 3.10 / 0.64 mA | post-layout simulation |
| Switch-off: switched rail 100 ns / 20 us after the switch gate rises (MODE 0 written) | 0.82 / 0.49 V | 0.97 / 0.43 V | 0.73 / 0.49 V | post-layout simulation |
| Off-state leakage of the power switches (93.3 um of PMOS at full drain voltage) | 37 pA | 97 pA | 60 pA | transistor-level simulation of the switch device, not post-layout |

The idle current is about 160,000 times below the current with the analog part on. After switch-off the switched rail
drops below 1 V within 100 ns and then drifts down slowly (plot below); with no supply on the rail, none of the
blocks on it can run, and the supply current falls to the leakage level shown in the first rows.

![Power gating: the digital control drives the enable of the power switch on the supply rail; the switch feeds the switched rail of the OTA, comparator, bias, ring oscillator, delay line, counters, divider and path select; the DAC resistor ladders, DAC switches, enable buffer, switch gate driver and output isolation stay on the always-on supply and draw leakage only when off; on 507 uA (MODE 3, analog biased, no measurement running) against off 3.1 nA, about 160,000x lower](power-gating.png)

The diagram is drawn from the extracted netlist of the layout and from `src/project.v` (vector copy:
`docs/power-gating.svg`). The control is `pd = ~(rst_n & (MODE != 0))` in `src/project.v`, where `MODE[1:0]` is register 8
(`ui_in[7:4]` = 8, data on `ui_in[1:0]`). Two nets cross from the switched domain into the always-on digital block,
the comparator output `cmp` and the ring's divided output `div16`; an always-on isolation cell (two NMOS pull-downs
gated by `pd`) holds both low while the rail is off. No other net crosses in that direction.

- On the switched rail VSW: OTA, comparator, bias, ring oscillator, delay lines, counters, divider and path select.
- On the always-on supply VPWR: the two DAC resistor ladders, DAC switches, enable buffer, switch gate driver, output isolation.
- Only the ladders can draw current while the tile is off, and MODE 0 holds both codes at 0.

Three signal paths are selectable: OTA as a buffer (the normal one), OTA bypassed (the comparator sees DAC-A
directly), and OTA in open loop (its two inputs on the two DACs). The ring can also run free, and its frequency
divided by 16 is counted against the tile's clock.

The digital part (configuration latches, shot sequencer, one shared 6-bit counter) is `src/project.v`. The analog
part is a custom layout on gf180mcuD (3.3 V devices, Metal1 to Metal3; every device is drawn by REDA's device
generator, source tree 107e824e6dfed3c315059f56f344859f2a8ea957). Each analog block takes its supply from the tile's
Metal3 power rows by its own strap, so the ring oscillator's current shares no wire with the OTA, the comparator or the DACs.
Every analog block except the two DAC ladders, their switch cells, the enable buffer, the switch gate driver and the
isolation cell sits on a switched supply rail: three PMOS power switches placed beside the blocks connect it to the power
rows while the analog part is on, and cut it off in MODE 0. The five stages of the period counter are released one after the
other, the top stage first, by a local chain of delay cells, and the ring starts after the first stage is free, so every start
code lands on its own ring edge. In simulation the analog part is `src/analog_model.v`, a
behavioural model whose constants are read from transistor-level simulation at three corners.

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
| 7 | `TRIM[2:0]` | ring current trim: write 7. Lower codes are not characterised yet (the host refuses them) |
| 8 | `RD`, `CLR`, `MODE[1:0]` | MODE 0 power-down, 1 shots, 2 frequency count, 3 on with nothing running; CLR clears the counter; RD selects the output |

`uo_out` shows `{trip, fire, 0x2D}` with RD = 0 and the counter with RD = 1. A shot takes two clock cycles at
a shot address (`ui_in[7:6]` = 11): the first raises `fire` (step, ring start, sample), the second captures the comparator's answer in `trip`
and a trip advances the counter.

### Power-down

The analog part is off after reset and in MODE 0: the power switches open the switched rail, so the bias reference, the
OTA, the comparator and the ring have no supply; the comparator's output and the ring's divided output are held low, so
the always-on digital part sees defined levels, and the DAC-A code and the DAC-B code are held at 0, so neither resistor ladder carries current. The tile then
draws leakage only: 3.1 / 4.4 / 3.1 nA (typical 25 C / slow 125 C / fast -40 C), the average over the last 3 us of a
10 us REDA transient of the extracted tile with reset applied and then released with MODE 0, and 3.1 / 4.3 / 3.0 nA with
`rst_n` held low and every pin at 0. No node switches in either case.

When the analog part turns on, it wakes in 31 / 30 / 23 ns (typical / slow / fast), from the clock edge that writes
MODE 3 to the switched rail within 10 mV of its final value, and the turn-on current peaks at 1.78 / 0.91 / 3.10 mA (0.55 / 0.49 / 0.64 mA
averaged over the first 200 ns), from the same run as the plot below. The switch gate is driven through a slow, always-on gate driver, which keeps that peak
low.

![The switched rail on wake (left) and after switch-off (right, log time), post-layout simulation of the extracted tile at the typical, slow and fast corners](power-switch-transient.png)

Switch-off (right panel): once MODE 0 opens the switches, nothing drives the switched rail. It floats, and only
leakage discharges it. The blocks on it pull it below 1 V within 100 ns (0.82 / 0.97 / 0.73 V, typical / slow / fast);
below that their transistors are off and the rail drifts down slowly (0.49 / 0.43 / 0.49 V 20 us after the edge) toward
the level where the off switches' leakage into the rail balances the blocks' leakage out of it. The idle runs from reset
show the rail at that same level (0.52 / 0.47 / 0.52 V after 10 us) with a supply current of 3.1 / 4.4 / 3.1 nA: that is
the settled off current in the tables.

![Layout of the tile, drawn from its GDS: the three power switch cells in orange, the switched supply rail wiring in magenta, the switch gate driver and the isolation cell in blue, all other layout muted](layout-power-switches.png)

The layout picture is drawn from the tile's GDS by REDA's layout picture writer; the switched rail is the rail wiring of
the analog part as the supply analysis lists it.

Leaving MODE 0 (writing MODE 1, 2 or 3) turns the analog part on at that clock edge. The bias needs about 0.1 us and the
OTA output up to about 0.8 us to settle, so the host writes MODE 3, waits 2 us and then writes the configuration: the
DAC-A code and the high half of the DAC-B code come out of MODE 0 at 0 and are written again (`host/tile.py`
`power_up`). KC, PATH and TRIM are kept through MODE 0. A shot within 1 us of power-up is not a valid answer.

## How to test

The host scripts are in `host/`. They are plain Python and run unchanged on two transports: the digital twin
(`host/transport_twin.py`, the tile's own Verilog with the behavioural analog model under cocotb, which is how
`test/test.py` runs them) and the Tiny Tapeout demo board (`host/transport_board.py`, MicroPython).

```
cd test && make            # runs every measurement below on the twin and checks the results
```

Quick check by hand: after reset write address 8 = 0 and read `uo_out[5:0]` = `0x2D`.

## How we measure

Every number below is produced by the same script on the twin today and on silicon later. The tile was designed, laid
out, checked (design rules, layout against schematic, parasitic extraction) and simulated in REDA. The REDA (post-layout)
column is transistor-level simulation in REDA with the gf180mcuD models. The post-layout rows (ring, period counter, trigger, delay line,
sample instant, the OTA's large step, the supply) are simulated on the WHOLE tile, driven through its eight pins as the host
drives it, on the layout REDA extracted with the resistance of the supply and ground wiring; the other rows are simulated
per block at schematic level and say so. Two forms of the extraction are used and each table says which: "supply-R" keeps the
extracted resistance of the supply and ground wiring and takes every signal net with its extracted capacitance; "full RC" keeps the
resistance of every wire and is run at KC 17, 9 and 0 at the three corners as a check on the first. TWIN is the host script's result on the digital twin. Three corners are quoted as
typical 25 C 3.3 V / slow 125 C 3.0 V / fast -40 C 3.6 V. The silicon column is empty until chips return.

### 1. Ring frequency (the speed monitor)

| Quantity | The host writes | The host reads | Script | How the result is rebuilt | REDA (post-layout) | TWIN | Silicon |
|---|---|---|---|---|---|---|---|
| Frequency (trim 7) | TRIM; address 8 = CLR + MODE 2; then N cycles at a shot address; address 8 = RD | the counter (6 bits) | `host/measure.py` `ring_hz` | count x 16 x clk rate / N; the counter wraps at 64, so windows of 2, 16, 128 and 1024 cycles are read in turn and each is unwrapped with the one before. Resolution 1 count in 1024 cycles | 740 / 523 / 891 MHz | 740 / 523 / 891 MHz | |

Extraction for the REDA (post-layout) cells of this table: supply-R (the ring period read in the shots of measurement 3).

Measurable range: 16 x clk rate / 1024 (0.16 MHz at a 10 MHz clock) up to the divider's limit (3.5 GHz at every corner in simulation).
The ring has 5 stages and runs at trim 7. Lower trim codes are not characterised yet: their earliest sample sits at a
different offset, so the host accepts trim 7 only. A ring that does not
oscillate reads 0.

Operating guidance: the ring runs only during shots (at most half of the time, one clock cycle in two) and during a
frequency count (at most 1024 clock cycles per reading, 0.1 ms at a 10 MHz clock). Its supply wiring is sized for that
use: at the shot duty its average current is inside the foundry's electromigration limit for 10 years at 105 C, and a
ring left running continuously would be above it (about 1.6 times at the typical corner). Leave the tile in MODE 0
between measurements (which also powers the analog part down); `ring_hz` does.

### 2. DAC linearity (DAC-A against DAC-B)

| Quantity | The host writes | The host reads | Script | How the result is rebuilt | REDA (post-layout) | TWIN | Silicon |
|---|---|---|---|---|---|---|---|
| DAC-A level per code, in DAC-B codes | PATH 1 (bypass), STEP 0, A; for each trial B: shots | the counter after n shots | `host/measure.py` `dac_transfer`, `threshold` | the DAC-B code at which the trips change from all to none, by bisection; a code that trips part of the time places the level inside that code | 4.00 codes per DAC-A code by design | 3.989 codes per code | |
| INL (integral non-linearity), worst code | same | same | `host/analyse.py` `inl_dnl` | end-point line through the first and last code | schematic: DAC-A alone 0.20 / 0.35 / 0.15 LSB; DAC-B alone 0.27 / 0.47 / 0.30 of its own LSB | 0.23 LSB; 0.36 LSB with 0.5 % random bit-weight errors added | |
| DNL (differential non-linearity), worst code | same | same | same | same | schematic: DAC-A alone 0.34 / 0.59 / 0.24 LSB; DAC-B alone 0.26 / 0.28 / 0.36 of its own LSB | 0.25 LSB; 0.50 LSB with the random errors | |

The REDA cells of this table are schematic-level simulations of each ladder (the ladders are DC circuits: wire resistance in series with 10 kohm unit resistors does not move a level by a hundredth of an LSB).

What this measures is the DIFFERENCE between the two ladders: a bend common to both cancels. DAC-B is monotonic at the
three corners in simulation. Resolution: half a
DAC-B code (0.125 DAC-A LSB) per level. Range: DAC-A codes 24 to 63 (below about 1.2 V the comparator's input pair has
no headroom). The resistor mismatch (0.5 % per bit) is an assumption: the foundry models carry no mismatch for this
resistor.

### 3. OTA step response, large step (slew rate, bandwidth, settling, overshoot)

| Quantity | The host writes | The host reads | Script | How the result is rebuilt | REDA (post-layout) | TWIN | Silicon |
|---|---|---|---|---|---|---|---|
| Output against time | PATH 0, A = 36, STEP 3 (0.41 V); for each K and TAP: bisection on B with n shots per trial | the counter after n shots | `host/measure.py` `step_response` | each (K, TAP) gives one level, the DAC-B code where the trips change; time = K x ring period (from measurement 1) + TAP x tap step | figure below | figure below | |
| Tap step | same data | same | `host/analyse.py` `tap_step`, `fit_step` | while the output slews, the level is a plane in (K, TAP): the ratio of its two slopes times the ring period. Where the first sample comes after the slewing part, the tap step is one of the values fitted to the whole trace | 594 / 982 / 387 ps | 570 / 841 / 384 ps | |
| Slew rate | same | same | `host/analyse.py` `metrics` | from the first sample to 80 % of the step (20 % to 80 % where the first sample is below 20 %) | 48 / 49 / 47 V/us | 45 / not resolved / 53 V/us | |
| Closed-loop bandwidth (-3 dB) | same | same | `host/analyse.py` `fit_step` | slew rate, unity-gain frequency, second pole, the time of the first sample and the two end levels (each inside its own code) fitted to every sample of the trace; the bandwidth is that of the fitted two-pole loop | 77 / 61 / 108 MHz (AC simulation, OTA as a buffer in place) | 82 / not resolved / 99 MHz | |
| Settling to one DAC-A code (51 mV) | same | same | `host/analyse.py` `metrics` | last sample outside the band, counted from the first sample | 32.0 / 29.8 / 35.2 ns from the step | 2.5 / 0.0 / 4.1 ns from the first sample | |
| Overshoot | same | same | same | peak above the settled level | 8.8 / 12.4 / 7.0 % | 0.0 / 0.0 / 3.1 % (floor: half a DAC-B code is 1.6 % of this step) | |

Extraction for the REDA (post-layout) cells of this table: supply-R for the tap step, slew rate, settling and overshoot (shots at KC 0 to 17); the closed-loop bandwidth is the AC simulation of the OTA in place on the full RC extraction (wire resistance and capacitance); the period counter's table further down is supply-R at every KC and full RC at KC 17, 9 and 0.

![Step response, simulated and twin](step-response.png)

What the step capture resolves, per corner:

| Corner | Earliest sample after the step | Output at the earliest sample, share of the step | Slew rate | Tap step | Bandwidth | Settling, overshoot |
|---|---|---|---|---|---|---|
| typical | 7.0 ns | 62 % | yes | from the fit | yes | yes |
| slow | 11.3 ns | 97 % | no (the output has left the slewing part) | not read: the design ratio to the ring period is used | no (the edge is over before the earliest sample) | only that the output has settled by the earliest sample |
| fast | 4.7 ns | 41 % | yes | from the slope | yes | yes |

The time axis does not rest on the corner model. The ring period is measured on the chip by the frequency counter
(measurement 1), and the tap step is measured on the chip against the OTA's own edge (the slope while the output slews,
or one of the fitted values), so a chip between corners is read with its own two numbers.

Instrument offset: the comparator's clock edge pulls both of its inputs down by tens of millivolts for a fraction of a
nanosecond, and not equally (DAC-B's ladder is a higher impedance than the OTA's output), and the ring's start disturbs
the first samples. In circuit simulation of the extracted layout the level read for a CONSTANT input is therefore off by
up to about 4 DAC-B codes at the earliest sample and moves by about 2.5 codes between K = 0 and K = 9 (typical corner).
`step_response(..., baseline=True)` takes it out: it reads the same (K, TAP) grid with no step at the code before the
step and at the code after it, and corrects each point of the capture by the offset read at its own (K, TAP). The twin's
model has no such offset; on silicon the two baselines are themselves a result (returned as `baseline`).

Bandwidth accuracy: the fit was run on the twin at the three corners and on 12 synthetic traces per corner whose levels
sit at different places inside a DAC-B code. Against the bandwidth of the model that made the trace it reads +6 / not resolved / -9 %
on the twin (typical / slow / fast) and between -29 % and +29 % over the synthetic set; where less than a fifth of
the step is left at the earliest sample the fit returns no bandwidth at all. The limit is the level
resolution (one DAC-B code, 13 mV, against a settling tail of about ten codes), not the time axis. The model's own
bandwidth is 77 / 61 / 109 MHz against 77 / 61 / 108 MHz in the AC simulation of the extracted layout. The 10 % to 90 % rise time
(6.0 / 6.5 / 7.2 ns in the simulation of the layout) is not read: at every corner the earliest sample comes after the 10 % point.

Range: delays up to 17 ring periods + 3 taps at the fastest ring setting (25 / 35 / 20 ns); the slowest settling in schematic simulation over 45 corners is 24.4 ns; amplitude in steps of one DAC-B code (13 mV), or finer where a
code trips part of the time. The four taps must span one ring period for the time axis to have no gap: the period is
1.35 / 1.91 / 1.12 ns and the four taps span 2.38 / 3.93 / 1.55 ns, so every period is covered at the three corners; the time resolution is one tap, 0.59 / 0.98 / 0.39 ns. The earliest sample the chip can take is 6.99 / 11.33 / 4.73 ns after the step (typical / slow / fast, from circuit simulation of the tile's own enable drivers, the staggered release of the period counter, the ring start, the five-stage counter, the delay line at tap 0, on the extracted layout). A run of shots is at most 63 long (the counter has 6 bits); the host takes longer runs in pieces.

The period counter, simulated on the extracted layout with the tile's own enable drivers: every start code KC from 0 to 17
samples on ring edge 18 - KC at the three corners, in two shots in a row (63 runs).

| KC | 17 | 16 | 15 | 14 | 13 | 12 | 11 | 10 | 9 | 8 | 7 | 6 | 5 | 4 | 3 | 2 | 1 | 0 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Ring edge of the sample | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 |

![Bandwidth fit and ring frequency](bandwidth-fit-and-ring.png)

### 4. OTA in open loop (offset, gain bound) and trip probability

| Quantity | The host writes | The host reads | Script | How the result is rebuilt | REDA (post-layout) | TWIN | Silicon |
|---|---|---|---|---|---|---|---|
| Input offset of the OTA | PATH 2, A; B swept across 4 x A | trips per n shots at each B | `host/measure.py` `open_loop` | the DAC-B code at which the OTA output changes rail | schematic: sigma 2.9 mV (mismatch Monte Carlo, 200 runs) | flips between codes 159 and 160 for A = 40 (no offset set) | |
| DC gain, lower bound | same | same | `host/analyse.py` `open_loop_read` | output swing over the input step that flips it (one DAC-B code) | schematic: 94.6 dB (85.9 to 97.0) | above 44 / 45 / 43 dB | |
| Comparator offset | PATH 1, as measurement 2 | as measurement 2 | `host/measure.py` `dac_transfer` | a constant shift of every level | schematic: sigma 7.7 mV (mismatch Monte Carlo, 72 runs) | 0 in the nominal twin; a set offset shifts all levels | |
| Comparator noise | PATH 0, STEP 0; B at the level and one code either side, 128 shots | trips at each code | `host/measure.py` `probability` | a level within the noise of a code trips part of the time | not simulated (0.6 mV rms assumed) | trips 128, 128, 0, 0 of 128 shots across codes 158 to 161 | |

The REDA cells of this table are schematic-level (mismatch Monte Carlo and DC gain of the blocks).

The DC gain itself (about 50,000) cannot be read with a 13 mV input step: one code moves the output from rail to
rail, which bounds the gain from below and no more.

## External hardware

None. The Tiny Tapeout demo board is the host.

## Layout

![Layout of the tile from the submitted GDS, blocks named](layout-blocks.png)

The tile as drawn, 151.2 x 66.64 um, rendered from the submitted GDS: n-well, active, poly and Metal1 to Metal3, with each block outlined and named (DAC: digital to analog converter; OTA: operational transconductance amplifier). The analog blocks fill the left two thirds and the standard-cell block the right third; the horizontal Metal3 bands are the power rows.
