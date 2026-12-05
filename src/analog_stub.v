/*
 * Copyright (c) 2026 Robutler
 * SPDX-License-Identifier: Apache-2.0
 *
 * adc_ota_dac_analog, as the digital flow sees it: the place of the analog part with its outputs held low.
 *
 * The analog part is a custom layout, not standard cells. Hardening the tile's digital part on its own (to check its
 * area and timing) needs a module of this name that the flow can read; this is it. Simulation uses analog_model.v
 * instead (test/Makefile), never both.
 */
`default_nettype none

module adc_ota_dac_analog (
    input  wire [5:0] dac_a,
    input  wire [7:0] dac_b,
    input  wire [4:0] k,
    input  wire [1:0] tap,
    input  wire [2:0] trim,
    input  wire [1:0] path,
    input  wire       en,
    input  wire       enb,
    input  wire       pd,
    output wire       cmp,
    output wire       div16
);
  wire _unused = &{dac_a, dac_b, k, tap, trim, path, en, enb, pd, 1'b0};
  assign cmp   = 1'b0;
  assign div16 = 1'b0;
endmodule
