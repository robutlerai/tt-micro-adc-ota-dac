## How it works

This micro tile is the digital controller of an on-chip loopback: a DAC drives an OTA (operational
transconductance amplifier), and a comparator against a second DAC digitises the OTA output. Digital codes go in and
come out; no analog pins are used.

**Status: controller shell on silicon today; the analog design below is being laid out with REDA and replaces it
before the shuttle closes.** Every number and figure in "The analog design" is SIMULATED (REDA SPICE on the
gf180mcuD models, 45 corners: tt, ss, ff, sf, fs at -40, 25 and 125 C and 3.0, 3.3 and 3.6 V). Offsets from device
mismatch are not included yet. The silicon column of "How we measure" is filled when chips arrive.

### On silicon today: the controller shell

Modes, selected by `ui_in[7:6]`:

| Mode | Output |
|---|---|
| 00 loopback | the code on `ui_in[5:0]`, registered (stand-in for DAC, OTA and ADC) |
| 01 ramp | an 8-bit counter (the DAC ramp self-test) |
| 10 pattern | an 8-bit LFSR, x^8 + x^6 + x^5 + x^4 + 1 (the ADC code self-test) |
| 11 id | `0xAD` |

### The analog design (SIMULATED)

DAC-A (6-bit R-2R, poly resistors) drives the OTA (two-stage, Miller-compensated, used as a buffer); a StrongARM
comparator compares the OTA output with DAC-B (a second 6-bit R-2R) as the threshold. A ring oscillator and a delay
line time the comparator's sampling after each DAC-A step, which is how the chip measures the OTA's step response.

| Block | Quantity | tt 25 C 3.3 V | Range over 45 corners |
|---|---|---|---|
| OTA | open-loop gain | 94.6 dB | 85.9 to 97.0 dB |
| OTA | unity-gain frequency | 56 MHz | 31.5 to 101 MHz |
| OTA | phase margin | 72 deg | 65.6 to 78.8 deg |
| OTA | slew rate | 51 V/us | 20 to 144 V/us |
| OTA | closed-loop bandwidth (buffer, 50 mV step) | 85 MHz | 40 to 177 MHz |
| OTA | settling to 1/2 LSB, 0.5 V step | 10.7 ns | 4.1 to 24.4 ns |
| DAC | LSB | 51.6 mV | 46.9 to 56.3 mV |
| DAC | INL / DNL, worst code | 0.10 / 0.17 LSB | up to 0.23 / 0.38 LSB; monotonic at every corner |
| Comparator | clock to output, 10 mV input | 448 ps | 309 to 716 ps |
| Oscillator | 3 stages, fastest trim | 2.0 GHz | 1.29 to 2.74 GHz |
| Delay line | step per tap | 108 ps | 75 to 169 ps |

### Measuring the OTA bandwidth on chip (equivalent-time sampling)

Each trigger, DAC-A steps between two codes; the comparator samples the OTA output a set time after the step against
the DAC-B threshold and returns one bit. The host sweeps the delay (whole oscillator periods plus delay-line taps)
and the threshold, and rebuilds the step response from the trip points: 10 to 90 % rise time and small-signal
bandwidth, slew rate, settling time and overshoot.

Measurable range: the delay steps by about 108 ps (75 to 169 ps over corners) and reaches about 30 ns after the
step, so rise times from about 0.5 ns to about 30 ns can be measured: a closed-loop bandwidth of about 10 MHz to
700 MHz. The OTA's simulated 85 MHz (40 to 177 MHz) sits inside that range. Slew rate, settling and overshoot use a
0.5 V step and need nothing more; the small-signal bandwidth uses steps below about 100 mV, where the OTA does not
slew, and counts how often the comparator trips at each point to resolve the threshold between DAC codes.

![SIMULATED step response and predicted sampler readout, tt 25 C 3.3 V](ota-step-ets-tt.png)

![SIMULATED step response and predicted sampler readout, ss 125 C 3.0 V](ota-step-ets-ss.png)

Each figure shows the simulated OTA step (left), the comparator readout the chip is predicted to return over delay
and threshold (middle), and the step the host rebuilds from it beside the simulated one (right). The silicon readout
goes on the same axes.

## How we measure

| Measurement | Host writes | Host reads | Reconstruction | SIMULATED (REDA SPICE) | Twin | Silicon |
|---|---|---|---|---|---|---|
| OTA step response | DAC-A step codes, delay (periods + taps), DAC-B threshold, per point | comparator bit, or its trip count over N triggers | trip time per threshold gives the step; 10-90 % rise, slew, settling, overshoot | rise 7.0 ns, slew 52 V/us, settling to 1 LSB 8.5 ns, overshoot 0.2 % (tt) | pending | pending |
| OTA closed-loop bandwidth | as above, step below 100 mV | trip counts | 0.35 / rise time | 85 MHz (40 to 177 MHz) | pending | pending |
| OTA open-loop gain | open-loop mode; input stepped by DAC codes around the trip point | comparator bit | output swing over input step; a lower bound above the readout's resolution | 94.6 dB | pending | pending |
| DAC INL / DNL | DAC-A code sweep; DAC-B searched per code | comparator bit | trip code against ideal code | 0.10 / 0.17 LSB (tt) | pending | pending |
| Oscillator frequency | stage count, trim; a window of N clocks | frequency counter | f = 16 x count x f_clk / N | 2.0 GHz (1.29 to 2.74 GHz) | pending | pending |
| Delay-line step | tap sweep against a fixed oscillator edge | comparator bit | tap where the trip moves by one period | 108 ps (75 to 169 ps) | pending | pending |

## How to test

Hold `rst_n` low for a few clocks, then release it. Set `ui_in[7:6]` = 00 and a 6-bit code on `ui_in[5:0]`:
`uo_out` shows the code one clock later. Mode 01 counts up by one each clock, mode 10 walks all 255 non-zero
LFSR states, mode 11 reads `0xAD`.

## External hardware

None.
