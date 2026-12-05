/*
 * Copyright (c) 2026 Robutler
 * SPDX-License-Identifier: Apache-2.0
 *
 * adc_ota_dac_analog: BEHAVIOURAL MODEL of the analog part of the tile, for simulation only. On the chip this module
 * is a custom layout; nothing here is synthesised.
 *
 * WHY IT EXISTS. The tile's measurements are made by the host through eight pins, and the host scripts in host/ must
 * be right before silicon comes back. This model answers the digital part the way the transistors are predicted to:
 * every constant in analog_params.vh is read from circuit simulation of the block it stands for, at three corners
 * (typical, slow, fast), and the random offsets come from mismatch Monte Carlo. The host scripts run against this
 * model unchanged; what they report is the "twin" column of docs/info.md.
 *
 * WHAT IS MODELLED
 *   DAC-A (6 bits) and DAC-B (8 bits): R-2R ladders on the supply, each bit's weight fitted to the simulated ladder,
 *     random bit-weight errors from a seed, and a single time constant at the output.
 *   OTA: an integrator limited by the slew rate (gain-bandwidth product), a second pole (phase margin), an input
 *     offset, and an output that cannot leave its range. In open loop the integrator leaks to the DC gain.
 *   Comparator: a decision at one instant, with an input offset and Gaussian noise, and no decision when its inputs
 *     are below its input range.
 *   Ring (5 stages): started by `en`; the sample is taken t0 + (17 - k) periods + TAP delay-line steps after it, with a
 *     little jitter (k is the start code of the period counter, which counts down).
 *     While `en` stays high it runs on and `div16` is its frequency divided by 16.
 * WHAT IS NOT: supply and substrate coupling, the recovery of the OTA from a railed output, and the kickback of the
 * comparator's clock edge into its two inputs (on the chip the host takes that out with a baseline capture, see
 * host/measure.py). The timing constants (ring period, tap step, earliest sample) and the OTA's step are fitted to
 * circuit simulation of the extracted layout.
 *
 * +define+DACB6 builds the tile with a 6-bit DAC-B (threshold step 51 mV): codes are still written as 8 bits and
 * the two low bits are ignored, so the host steps the code by 4.
 * Select a corner with +define+CORNER_SS or +define+CORNER_FF (default typical). Override the random terms with
 * +define+COMP_OFF_UV=<n>, OTA_OFF_UV, NOISE_UV, DAC_SEED, and SEED (the noise seed).
 */
`default_nettype none
`timescale 1ns / 1ps

module adc_ota_dac_analog (
    input  wire [5:0] dac_a,
    input  wire [7:0] dac_b,
    input  wire [4:0] k,
    input  wire [1:0] tap,
    input  wire [2:0] trim,
    input  wire [1:0] path,
    input  wire       en,     // ring enable: a shot, or the free-running frequency count
    input  wire       enb,    // its complement (the period counter's load)
    input  wire       pd,     // power-down: bias, OTA, comparator and ring current off
    output reg        cmp,
    output reg        div16
);
`include "analog_params.vh"

`ifndef COMP_OFF_UV
  `define COMP_OFF_UV 0
`endif
`ifndef OTA_OFF_UV
  `define OTA_OFF_UV 0
`endif
`ifndef NOISE_UV
  `define NOISE_UV P_NOISE_UV
`endif
`ifndef DAC_SEED
  `define DAC_SEED 0
`endif
`ifndef SEED
  `define SEED 1
`endif

  localparam integer NWF = 4500;      // waveform samples kept after a step
  localparam real    DT  = 0.02;      // ns between them (20 ps: 90 ns in all)
  localparam real    TWO_PI = 6.283185307179586;

  integer seed, dseed, n;
  real wa[0:5], wb[0:7];              // bit weights of the two ladders, in units of the full scale
  real off_c, off_o, sig_n;
  real wf_out[0:NWF-1], wf_a[0:NWF-1];
  reg  [5:0] key_a0, key_a1; reg [7:0] key_b; reg [1:0] key_p; reg key_ok;
  reg  [5:0] a_prev;                  // DAC-A code before the step in flight

  // ---- the ladders
  function real va(input [5:0] c);
    integer j; real s;
    begin s = 0.0; for (j = 0; j < 6; j = j + 1) if (c[j]) s = s + wa[j]; va = P_VDD * s; end
  endfunction
  function real vb(input [7:0] c);
    integer j; real s;
    begin
      s = 0.0;
`ifdef DACB6
      // the 6-bit DAC-B: the same ladder as DAC-A on the top six bits of the code; the two low bits do nothing
      for (j = 0; j < 6; j = j + 1) if (c[j+2]) s = s + wb[j];
`else
      for (j = 0; j < 8; j = j + 1) if (c[j]) s = s + wb[j];
`endif
      vb = P_VDD * s;
    end
  endfunction
  function real clampr(input real x, input real lo, input real hi);
    clampr = (x < lo) ? lo : (x > hi) ? hi : x;
  endfunction
  function real period_ps(input [2:0] t);
    period_ps = p_t5(t);
  endfunction

  initial begin
    seed = `SEED; dseed = `DAC_SEED; cmp = 1'b0; div16 = 1'b0; key_ok = 1'b0; a_prev = 6'd0;
    off_c = `COMP_OFF_UV * 1.0e-6; off_o = `OTA_OFF_UV * 1.0e-6; sig_n = `NOISE_UV * 1.0e-6;
    // each bit's weight is fitted to the simulated ladder at this corner (drivers and all), as a fraction of the supply;
    // random errors (resistor mismatch) are added on top of every bit from the seed
    for (n = 0; n < 6; n = n + 1) wa[n] = p_wa(n);
`ifdef DACB6
    for (n = 0; n < 6; n = n + 1) wb[n] = p_wa(n);
    wb[6] = 0.0; wb[7] = 0.0;
`else
    for (n = 0; n < 8; n = n + 1) wb[n] = p_wb(n);
`endif
    if (dseed != 0) begin
      for (n = 0; n < 6; n = n + 1) wa[n] = wa[n] * (1.0 + P_DAC_SIGMA * $dist_normal(dseed, 0, 1000) / 1000.0);
      for (n = 0; n < 8; n = n + 1) wb[n] = wb[n] * (1.0 + P_DAC_SIGMA * $dist_normal(dseed, 0, 1000) / 1000.0);
    end
  end

  // ---- the stage's answer to a step of DAC-A from a0 to a1, sampled every DT
  task waveform(input [5:0] a0, input [5:0] a1, input [7:0] b, input [1:0] p);
    integer i; real v0, v1, vin, x, y, e, dx, vth, w, p2w, lim, leak, vmid;
    begin
      v0 = va(a0); v1 = va(a1); vth = vb(b);
      w = TWO_PI * P_GBW_MHZ * 1.0e-3;          // rad per ns
      p2w = TWO_PI * P_P2_MHZ * 1.0e-3;
      lim = P_SLEW_V_US * 1.0e-3;               // V per ns
      vmid = 0.5 * P_VDD; leak = w / P_A0;
      if (p == 2'd2) begin x = clampr(vmid + P_A0 * (v0 - vth + off_o), P_OUT_LO, P_VDD - P_OUT_HI); end
      else           begin x = clampr(v0 + off_o, P_OUT_LO, P_VDD - P_OUT_HI); end
      y = x;
      for (i = 0; i < NWF; i = i + 1) begin
        vin = v1 + (v0 - v1) * $exp(-(i * DT) / (P_TAU_DAC_PS * 1.0e-3));
        wf_a[i] = vin; wf_out[i] = y;
        if (p == 2'd2) begin e = vin - vth + off_o; dx = clampr(w * e, -lim, lim) - leak * (x - vmid); end
        else           begin e = vin + off_o - y;   dx = clampr(w * e, -lim, lim); end
        x = clampr(x + dx * DT, P_OUT_LO, P_VDD - P_OUT_HI);
        y = y + p2w * (x - y) * DT;
      end
      key_a0 = a0; key_a1 = a1; key_b = b; key_p = p; key_ok = 1'b1;
    end
  endtask

  function real at(input real t_ns, input integer which);
    integer i; real f, u;
    begin
      u = t_ns / DT; if (u < 0.0) u = 0.0; if (u > NWF - 2) u = NWF - 2;
      i = $rtoi(u); f = u - i;
      at = which ? (wf_a[i] + f * (wf_a[i+1] - wf_a[i])) : (wf_out[i] + f * (wf_out[i+1] - wf_out[i]));
    end
  endfunction

  // ---- a shot: `fire` starts the ring; the comparator samples at t0 + K T + TAP tau
  real ts, vp, vn, tper; integer nper;
  // the analog part cannot tell a shot from the frequency count: en starts the ring either way, the counter trips the
  // comparator once, and the divide-by-16 output toggles for as long as en stays high
  wire fire = en; wire run = en & ~pd; wire _enb = enb;
  // Power-down: while pd is high the bias is off, so nothing is decided and the ring does not run. After pd falls the
  // bias needs about 0.1 us and the OTA output up to about 0.8 us to settle (REDA, pre-layout, every corner); a shot
  // inside P_SETTLE_NS of power-up makes no decision and is reported, so a host that does not wait fails its tests.
`ifndef P_SETTLE_NS
  `define P_SETTLE_NS 1000.0
`endif
  realtime t_up; integer early_shots;
  initial begin t_up = 0.0; early_shots = 0; end
  always @(negedge pd) t_up = $realtime;
  always @(posedge pd) cmp = 1'b0;
  always @(dac_a) if (!fire) a_prev = dac_a;
  always @(posedge fire) begin : shot
    tper = period_ps(trim);
    if (tper <= 0.0) disable shot;        // a ring that does not oscillate never samples
    if (pd !== 1'b0 || $realtime - t_up < `P_SETTLE_NS) begin
      early_shots = early_shots + 1; cmp = 1'b0;
      $display("adc_ota_dac_analog: shot at %0t with the analog part %s", $realtime, pd ? "powered down" : "not yet settled");
      disable shot;
    end
    // The period counter is loaded with k and counts down; its last stage trips on ring edge 18 - k (circuit
    // simulation of the five-stage chain). P_T0_PS is the sample instant at one edge (k = 17).
    nper = (k > 5'd17) ? 0 : (17 - k);
    ts = (P_T0_PS + nper * tper + tap * P_TAP_PS + P_JIT_PS * $sqrt(1.0 + nper) * $dist_normal(seed, 0, 1000) / 1000.0) * 1.0e-3;
    #(ts);
    if (!fire) disable shot;                      // the clk period was shorter than the delay asked for
    if (!key_ok || key_a0 !== a_prev || key_a1 !== dac_a || key_p !== path || (path == 2'd2 && key_b !== dac_b))
      waveform(a_prev, dac_a, dac_b, path);
    case (path)
      // the analog edge of DAC-A starts P_TDLY_PS after the digital edge (its driver and the wire into the ladder switch)
      2'd1:    begin vp = at(ts - P_TDLY_PS * 1.0e-3, 1); vn = vb(dac_b); end
      2'd2:    begin vp = at(ts - P_TDLY_PS * 1.0e-3, 0); vn = at(ts - P_TDLY_PS * 1.0e-3, 1); end
      default: begin vp = at(ts - P_TDLY_PS * 1.0e-3, 0); vn = vb(dac_b); end
    endcase
    if (vp >= P_VCM_MIN || vn >= P_VCM_MIN)
      cmp = (vp - vn + off_c + sig_n * $dist_normal(seed, 0, 1000) / 1000.0) > 0.0;
  end

  // ---- the ring running free: div16 toggles every 8 periods
  always begin
    wait (run === 1'b1);
    if (period_ps(trim) > 0.0) begin #(8.0 * period_ps(trim) * 1.0e-3); if (run === 1'b1) div16 = ~div16; end
    else begin #100.0; end
  end

endmodule
