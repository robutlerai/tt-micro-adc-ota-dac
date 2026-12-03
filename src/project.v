/*
 * Copyright (c) 2026 Robutler
 * SPDX-License-Identifier: Apache-2.0
 *
 * tt_um_robutler_adc_ota_dac: the digital controller of an on-chip DAC -> OTA -> ADC loopback.
 *
 * This revision is the controller's digital shell only. The analog stages (DAC, OTA, ADC, bias and
 * reference) are being laid out and will replace the stand-in paths below in a later revision of the
 * same project. Each mode below is the digital path the analog design will use for bypass and self-test,
 * so the pin map does not change when the analog stages arrive.
 *
 * Pins (micro tile: clk, rst_n, ui_in, uo_out only):
 *   ui_in[7:6] mode
 *     00  loopback: uo_out = the code on ui_in[5:0], registered (stand-in for DAC -> OTA -> ADC)
 *     01  ramp:     uo_out = an 8-bit counter (the DAC ramp self-test)
 *     10  pattern:  uo_out = an 8-bit LFSR, x^8 + x^6 + x^5 + x^4 + 1 (the ADC code-transition self-test)
 *     11  id:       uo_out = 8'hAD
 *   ui_in[5:0] code (mode 00)
 */

`default_nettype none

module tt_um_robutler_adc_ota_dac (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire       clk,
    input  wire       rst_n
);

  wire [1:0] mode = ui_in[7:6];

  reg [7:0] ramp;
  reg [7:0] lfsr;
  reg [7:0] out_q;

  always @(posedge clk) begin
    if (!rst_n) begin
      ramp  <= 8'd0;
      lfsr  <= 8'h01;
      out_q <= 8'd0;
    end else begin
      ramp <= ramp + 8'd1;
      lfsr <= {lfsr[6:0], lfsr[7] ^ lfsr[5] ^ lfsr[4] ^ lfsr[3]};
      case (mode)
        2'b00:   out_q <= {2'b00, ui_in[5:0]};
        2'b01:   out_q <= ramp;
        2'b10:   out_q <= lfsr;
        default: out_q <= 8'hAD;
      endcase
    end
  end

  assign uo_out = out_q;

endmodule
