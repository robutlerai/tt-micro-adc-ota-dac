/*
 * Copyright (c) 2026 Robutler
 * SPDX-License-Identifier: Apache-2.0
 *
 * THi_ANA: SIMULATION MODEL of the analog part as the gate-level netlist instantiates it (gl/tt_um_robutler_adc_ota_dac.v),
 * under the layout's own cell name and pin labels. It maps the scalar pins onto the behavioural model src/analog_model.v.
 * VDD and VSS are the block's supply pins (VPWR and VGND on the tile); the model does not use them.
 */
`default_nettype none
`timescale 1ns / 1ps

module THi_ANA (
    inout  wire VDD,
    inout  wire VSS,
    input  wire DA0, DA1, DA2, DA3, DA4, DA5,
    input  wire DB0, DB1, DB2, DB3, DB4, DB5, DB6, DB7,
    input  wire K0, K1, K2, K3, K4,
    input  wire TAP0, TAP1,
    input  wire TRIM0, TRIM1, TRIM2,
    input  wire PATH0, PATH1,
    input  wire EN, ENB, PD,
    output wire CMP,
    output wire DIV16
);
  adc_ota_dac_analog u_model (
      .dac_a({DA5, DA4, DA3, DA2, DA1, DA0}),
      .dac_b({DB7, DB6, DB5, DB4, DB3, DB2, DB1, DB0}),
      .k({K4, K3, K2, K1, K0}),
      .tap({TAP1, TAP0}),
      .trim({TRIM2, TRIM1, TRIM0}),
      .path({PATH1, PATH0}),
      .en(EN), .enb(ENB), .pd(PD),
      .cmp(CMP), .div16(DIV16)
  );
endmodule

`default_nettype wire
