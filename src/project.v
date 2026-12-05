/*
 * Copyright (c) 2026 Robutler
 * SPDX-License-Identifier: Apache-2.0
 *
 * tt_um_robutler_adc_ota_dac: a DAC, an OTA (operational transconductance amplifier) and a comparator on one micro
 * tile, with the instrument that measures them built in.
 *
 * WHY THE TILE IS BUILT AROUND A SAMPLER. A micro tile has no analog pin: clk, rst_n, eight inputs and eight outputs
 * are all there is. So every analog quantity leaves the chip as a count. One clocked comparator looks at the OTA
 * output against a second DAC (the threshold), at an instant set on chip: a ring oscillator is started by the same
 * edge that steps the first DAC, a counter lets K of its periods pass, and a delay line adds a fraction of a period.
 * Repeating the shot and counting how often the comparator says "above" gives the probability of a trip at that
 * instant and threshold. Sweeping the instant and the threshold from the host rebuilds the step response of the OTA
 * (equivalent-time sampling), far faster than any pin of the tile could carry it.
 *
 * WHAT IS DIGITAL AND WHAT IS NOT. This file is the standard-cell part: the configuration port, the shot sequencer
 * and the shared counter. The analog part (two R-2R DACs, the OTA, the comparator, the bias, the startable ring with
 * its period counter and the delay line) is the module adc_ota_dac_analog: a custom layout on the
 * tile, and a behavioural model fitted to circuit simulation in analog_model.v for this testbench and the digital
 * twin.
 *
 * Pins (micro tile: clk, rst_n, ui_in, uo_out only)
 *   ui_in[7:4]  register address, ui_in[3:0] data. The addressed register follows the data while clk is high (a
 *               latch per bit), so the host changes ui_in only while clk is low. Addresses 12 to 15 write nothing:
 *               they are the SHOT cycles, and in them the pins carry two fields directly, with no latch:
 *               ui_in[5:4] = TAP[1:0] (the delay-line tap, 0 to 3) and ui_in[3:0] = B[3:0]. The host holds ui_in still for a whole run of shots
 *               anyway, so these six bits need no storage on the chip.
 *     0  A[3:0]                 DAC-A code, low part (the stimulus, 6 bits)
 *     1  {STEP[1:0], A[5:4]}    STEP: the bit of A that a shot flips. 0 none (static), 1 bit 0, 2 bit 1, 3 bit 3
 *     3  B[7:4]                 DAC-B code, high part (the threshold, 8 bits; the low part comes from the pins)
 *     4  KC[3:0]                the period counter's start code, low part. The counter is loaded with KC and counts
 *                               down; the sample is taken on ring edge 18 - KC, so KC = 17 - K gives K whole ring
 *                               periods after the earliest sample (K = 0 to 17). KC above 17 is not used.
 *     5  {PATH[1:0], -, KC[4]}   PATH 0 buffer: comparator sees OTA(DAC-A) against DAC-B
 *                                    1 bypass: comparator sees DAC-A against DAC-B (the instrument's own response)
 *                                    2 open loop: OTA inputs are DAC-A and DAC-B, comparator sees OTA against DAC-A
 *     7  {-, TRIM[2:0]}         ring current trim
 *     8  {RD, CLR, MODE[1:0]}   MODE 0 powered down, 1 shots, 2 frequency count, 3 on and waiting. CLR clears the counter (one cycle).
 *                               Move between MODE 1 and MODE 2 through MODE 3: a direct write may clear the DAC codes.
 *                               RD selects what uo_out shows.
 *   uo_out      RD = 0: {trip, fire, 6'h2D}   trip: the comparator's answer to the last shot
 *               RD = 1: the counter
 *
 * A shot (MODE 1) takes two shot cycles. In the first, `fire` rises: DAC-A flips the STEP bit, the ring starts, and
 * the comparator samples K periods plus TAP delay-line steps later. In the second, `fire` falls: the answer is
 * captured into `trip`, and a trip clocks the counter. So after 2 N NOP cycles the counter holds how many of N shots
 * tripped. The clk period must be longer than the longest delay asked for plus the settling of the stage.
 *
 * Frequency count (MODE 2): the ring runs free and its divide-by-16 output clocks the counter for as many clk
 * periods as the host issues shot cycles. The counter wraps at 64; the host unwraps it with windows of growing length.
 *
 * POWER-DOWN (MODE 0). The analog part sits on a switched supply rail, VSW, behind three PMOS power switches placed beside
 * the blocks. In MODE 0 (and from reset) the signal `pd` (decoded from rst_n and the MODE flip-flops) turns the switches
 * off through an always-on gate driver, so the bias reference, the OTA, the comparator, the ring, the period counter and
 * the delay line have no supply; an always-on isolation cell holds the two nets that cross back into this block, `cmp`
 * and `div16`, low while the rail is off; and the DAC-A code and both halves of the DAC-B code are held at 0, so neither
 * R-2R ladder (they stay on the always-on supply) carries current. What is left is leakage: 3.1 / 4.4 / 3.1 nA at the
 * typical / slow 125 C / fast -40 C corners, post-layout simulation of the extracted tile (docs/info.md). MODE 3 is
 * "on, nothing running": the host reads the counter in it, so the configuration and the bias stay up between runs of
 * shots. Leaving MODE 0 releases `pd` at that clk edge; the switched rail is up within about 31 ns, the bias needs about
 * 0.1 us and the OTA output about 1 us to settle, and the DAC-A and DAC-B-high latches come out of MODE 0 at 0, so the
 * host powers up, waits, and then writes the configuration (host/tile.py does this).
 */

`default_nettype none

// The tile: the standard-cell part and the analog part, wired together. Nothing else lives at this level, so the
// standard-cell part can be placed and routed as one block and the analog part laid out as another.
module tt_um_robutler_adc_ota_dac (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire       clk,
    input  wire       rst_n
);
  wire [5:0] dac_a;
  wire [4:0] k;
  wire [3:0] b_hi;
  wire [2:0] trim;
  // the six bits the chip does not store: the threshold's low part and the tap's low part come from the pins
  wire [3:0] b_lo;                   // DAC-B's low part: the pins, held at 0 by the digital part while powered down
  wire [7:0] dac_b = {b_hi, b_lo};
  wire [1:0] tap   = ui_in[5:4];
  wire [1:0] path;
  wire       en, enb, cmp, div16, pd;

  adc_dig u_dig (
      .ui_in(ui_in), .uo_out(uo_out), .clk(clk), .rst_n(rst_n),
      .dac_a(dac_a), .b_hi(b_hi), .b_lo(b_lo), .k(k), .trim(trim), .path(path),
      .en(en), .enb(enb), .pd(pd), .cmp(cmp), .div16(div16)
  );

  adc_ota_dac_analog u_ana (
      .dac_a(dac_a), .dac_b(dac_b), .k(k), .tap(tap), .trim(trim), .path(path),
      .en(en), .enb(enb), .pd(pd), .cmp(cmp), .div16(div16)
  );
endmodule

// The standard-cell part: configuration port, shot sequencer, shared counter.
module adc_dig (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire       clk,
    input  wire       rst_n,
    output wire [5:0] dac_a,
    output reg  [3:0] b_hi,
    output wire [3:0] b_lo,    // DAC-B's low part: ui_in[3:0], held at 0 while powered down
    output wire [4:0] k,
    output wire [2:0] trim,
    output wire [1:0] path,
    output wire       en,      // the ring runs and the period counter counts while en is high; it loads while en is low
    output wire       enb,     // its complement: the counter's load input
    output wire       pd,      // power-down of the analog part: 1 in MODE 0 and from reset
    input  wire       cmp,     // from the comparator's latch: 1 when its + input was above its - input at the sample
    input  wire       div16    // the ring divided by 16
);

  wire [3:0] addr = ui_in[7:4];
  wire [3:0] d    = ui_in[3:0];

  // ---- configuration latches: transparent while clk is high and the address matches. Latches, not flip-flops,
  // because 23 bits of configuration as enabled flip-flops would cost about twice the cell area, and the tile is
  // short of exactly that. The DAC codes (A, STEP and B's high part) are held at 0 while `pd` is high, so neither
  // ladder carries current while the tile is powered down; a cleared latch costs 4.4 um2 more than a plain one, an
  // AND on its output 17.6 (the standard-cell block has about 300 um2 free). The others have no reset: they reach
  // only transistor gates in the analog part, which draw nothing.
  reg [3:0] a_lo, a_hi, k_lo;
  reg [2:0] k_hi, trimr;   // k_hi = {PATH[1:0], KC[4]}
  reg       on;            // the analog part is powered: MODE 1, 2 or 3 (decoded below)
  /* verilator lint_off LATCH */
  always @* if (!on) a_lo = 4'd0; else if (clk && addr == 4'd0) a_lo = d;
  always @* if (!on) a_hi = 4'd0; else if (clk && addr == 4'd1) a_hi = d;
  always @* if (!on) b_hi = 4'd0; else if (clk && addr == 4'd3) b_hi = d;
  always @* if (clk && addr == 4'd4) k_lo = d;
  always @* if (clk && addr == 4'd5) k_hi = {d[3:2], d[0]};
  always @* if (clk && addr == 4'd7) trimr = d[2:0];
  /* verilator lint_on LATCH */

  wire [5:0] code_a = {a_hi[1:0], a_lo};
  wire [1:0] step   = a_hi[3:2];
  assign     k      = {k_hi[0], k_lo};
  assign     path   = k_hi[2:1];
  assign     trim   = trimr;

  // ---- control register (flip-flops with reset: the mode must be idle from power-up)
  reg [1:0] mode;
  reg       rd, clr_q;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      mode  <= 2'd0;
      rd    <= 1'b0;
      clr_q <= 1'b1;
    end else begin
      clr_q <= 1'b0;
      if (addr == 4'd8) begin
        mode  <= d[1:0];
        clr_q <= d[2];
        rd    <= d[3];
      end
    end
  end
  wire shots = (mode == 2'd1);
  wire freq  = (mode == 2'd2);

  // ---- power-down: MODE 0 (reset puts MODE at 0). `on` is decoded from the two MODE flip-flops with no flip-flop of
  // its own: the standard-cell block has no room for one (97 % of its sites are used). Both bits change together only on
  // a direct write between MODE 1 and MODE 2, which could pass through 0 for a moment and clear the DAC codes, so the
  // host always moves between them through MODE 3 (host/tile.py reads the counter in MODE 3). `on` is active high so
  // the twelve cleared latches take it straight on their active-low reset, with one inverter for pd.
  // The analog part is on only while rst_n is high AND a MODE other than 0 is set: Tiny Tapeout ties an unselected design's clk, rst_n and
  // ui_in to 0, so the AND holds the analog part off (bias cut, DAC codes 0, ring stopped) whatever the flops hold, with no clock and no reset edge.
  always @* on = rst_n & (mode != 2'd0);
  assign pd   = ~on;
  assign b_lo = on ? d : 4'd0;

  // ---- shot sequencer
  reg  trip, fire;
  // `fire` is reset by `on`, not by rst_n: the ring's enable (fire | freq) is then low whenever the analog part is off
  // (rst_n low or MODE 0), whatever a flip-flop holds after power-up with rst_n high and no clock. freq is MODE 2, which
  // implies `on` while rst_n is high, and the MODE flip-flops are reset by rst_n. Same cell, its reset pin moved (lane GATE,
  // coordinator 12-04: the ring and delay-line enable is forced off by rst_n AND in_use on the always-on side).
  always @(posedge clk or negedge on) begin
    if (!on) fire <= 1'b0;
    else if (shots && addr[3:2] == 2'b11) fire <= ~fire;
    else fire <= 1'b0;             // a write between the two cycles of a shot drops the shot
  end
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) trip <= 1'b0;
    else if (shots && addr[3:2] == 2'b11) trip <= fire ? cmp : 1'b0;   // cleared as a shot starts, so every trip is one rising edge for the counter
    else if (!shots) trip <= 1'b0;
  end

  wire [5:0] flip   = (step == 2'd1) ? 6'h01 : (step == 2'd2) ? 6'h02 : (step == 2'd3) ? 6'h08 : 6'h00;
  assign     dac_a  = fire ? (code_a ^ flip) : code_a;
  // The ring's enable is made here, in standard cells: a shot (fire) or the frequency count starts the ring, and the
  // period counter loads its start code while the ring is stopped.
  assign     en     = fire | freq;
  assign     enb    = ~en;

  // ---- the shared counter: a ripple counter, because its clock is either a trip (clk domain) or the ring's
  // divide-by-16 (not related to clk at all, 80 to 170 MHz). Read only while its clock is stopped.
  wire       cnt_ck    = freq ? div16 : trip;
  wire       cnt_rst_n = rst_n & ~clr_q;
  reg  [5:0] cnt;
  always @(posedge cnt_ck or negedge cnt_rst_n)
    if (!cnt_rst_n) cnt[0] <= 1'b0;
    else cnt[0] <= ~cnt[0];
  genvar i;
  generate
    for (i = 1; i < 6; i = i + 1) begin : g_cnt
      wire ck_i = ~cnt[i-1];
      always @(posedge ck_i or negedge cnt_rst_n)
        if (!cnt_rst_n) cnt[i] <= 1'b0;
        else cnt[i] <= ~cnt[i];
    end
  endgenerate

  assign uo_out = rd ? {2'b00, cnt} : {trip, fire, 6'h2D};

endmodule
