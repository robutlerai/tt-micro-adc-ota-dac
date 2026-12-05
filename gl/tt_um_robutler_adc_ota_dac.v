// Gate-level netlist of tt_um_robutler_adc_ota_dac: the standard-cell block adc_dig as placed and routed (95 cells of
// gf180mcu_fd_sc_mcu7t5v0), and the analog part adc_ota_dac_analog, which is a custom layout on the tile.
`default_nettype none

module tt_um_robutler_adc_ota_dac (
    inout  wire       VPWR,
    inout  wire       VGND,
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire       clk,
    input  wire       rst_n
);
  wire [5:0] dac_a;
  wire [4:0] k;
  wire [3:0] b_hi, b_lo;
  wire [2:0] trim;
  wire [1:0] path;
  wire       en, enb, pd, cmp, div16;
  wire [7:0] dac_b = {b_hi, b_lo};
  adc_dig u_dig (
      .VDD(VPWR), .VSS(VGND),
      .ui_in(ui_in), .uo_out(uo_out), .clk(clk), .rst_n(rst_n),
      .dac_a(dac_a), .b_hi(b_hi), .b_lo(b_lo), .k(k), .trim(trim), .path(path),
      .en(en), .enb(enb), .pd(pd), .cmp(cmp), .div16(div16)
  );
  adc_ota_dac_analog u_ana (
      .dac_a(dac_a), .dac_b(dac_b), .k(k), .tap(ui_in[5:4]), .trim(trim), .path(path),
      .en(en), .enb(enb), .pd(pd), .cmp(cmp), .div16(div16)
  );
endmodule

`default_nettype wire
module adc_dig(VDD, VSS, ui_in, uo_out, clk, rst_n, dac_a, b_hi, b_lo, k, trim, path, en, enb, pd, cmp, div16);
  inout VDD;
  inout VSS;
  input [7:0] ui_in;
  wire [7:0] ui_in;
  output [7:0] uo_out;
  wire [7:0] uo_out;
  input clk;
  wire clk;
  input rst_n;
  wire rst_n;
  output [5:0] dac_a;
  wire [5:0] dac_a;
  output [3:0] b_hi;
  wire [3:0] b_hi;
  output [3:0] b_lo;
  wire [3:0] b_lo;
  output [4:0] k;
  wire [4:0] k;
  output [2:0] trim;
  wire [2:0] trim;
  output [1:0] path;
  wire [1:0] path;
  output en;
  wire en;
  output enb;
  wire enb;
  output pd;
  wire pd;
  input cmp;
  wire cmp;
  input div16;
  wire div16;
  wire _000_;
  wire _001_;
  wire _002_;
  wire _003_;
  wire _004_;
  wire _005_;
  wire _006_;
  wire _007_;
  wire _008_;
  wire _009_;
  wire _010_;
  wire _011_;
  wire _012_;
  wire _013_;
  wire _014_;
  wire _015_;
  wire _016_;
  wire _017_;
  wire _018_;
  wire _019_;
  wire _020_;
  wire _021_;
  wire _022_;
  wire _023_;
  wire _024_;
  wire _025_;
  wire _026_;
  wire _027_;
  wire _028_;
  wire _029_;
  wire _030_;
  wire _031_;
  wire _032_;
  wire _033_;
  wire _034_;
  wire _035_;
  wire _036_;
  wire _037_;
  wire _038_;
  wire _039_;
  wire [3:0] a_hi;
  wire [3:0] a_lo;
  wire clr_q;
  wire [5:0] cnt;
  wire cnt_ck;
  wire cnt_rst_n;
  wire fire;
  wire [1:0] mode;
  wire on;
  wire rd;
  wire trip;
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _040_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(cnt[4]),
    .ZN(_005_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _041_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(cnt[2]),
    .ZN(_003_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _042_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(cnt[0]),
    .ZN(_001_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _043_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(cnt[1]),
    .ZN(_002_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _044_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(cnt[3]),
    .ZN(_004_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _045_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(fire),
    .ZN(_029_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _046_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(cnt[5]),
    .ZN(_006_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _047_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(mode[1]),
    .ZN(_030_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _048_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(ui_in[2]),
    .ZN(_031_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _049_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(ui_in[6]),
    .ZN(_032_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _050_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(trip),
    .ZN(_033_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _051_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(rst_n),
    .ZN(_034_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _052_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(fire),
    .A2(a_hi[3]),
    .ZN(_035_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _053_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(a_hi[2]),
    .A2(_035_),
    .ZN(_036_)
  );
  gf180mcu_fd_sc_mcu7t5v0__xor2_1 _054_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(a_lo[1]),
    .A2(_036_),
    .Z(dac_a[1])
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _055_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(_029_),
    .A2(rd),
    .ZN(uo_out[6])
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _056_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(a_hi[2]),
    .A2(fire),
    .ZN(_037_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _057_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(a_hi[3]),
    .A2(_037_),
    .ZN(_038_)
  );
  gf180mcu_fd_sc_mcu7t5v0__xor2_1 _058_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(a_lo[0]),
    .A2(_038_),
    .Z(dac_a[0])
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _059_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(rd),
    .A2(_006_),
    .ZN(uo_out[5])
  );
  // pd = ~(rst_n & (mode != 0)): the analog part is off while rst_n is low whatever the flops hold (lane GATE, coordinator 12-04;
  // hand-mapped onto the placed netlist: oai21_1 has or2_1s footprint, so the blocks placement is unchanged)
  gf180mcu_fd_sc_mcu7t5v0__oai21_1 _060_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(mode[0]),
    .A2(mode[1]),
    .B(rst_n),
    .ZN(pd)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _061_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(pd),
    .ZN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _062_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(_031_),
    .A2(pd),
    .ZN(b_lo[2])
  );
  gf180mcu_fd_sc_mcu7t5v0__and2_1 _063_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[1]),
    .A2(on),
    .Z(b_lo[1])
  );
  gf180mcu_fd_sc_mcu7t5v0__and2_1 _064_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(cnt[4]),
    .A2(rd),
    .Z(uo_out[4])
  );
  gf180mcu_fd_sc_mcu7t5v0__and2_1 _065_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[0]),
    .A2(on),
    .Z(b_lo[0])
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _066_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(_003_),
    .A2(rd),
    .ZN(uo_out[2])
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _067_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(_001_),
    .A2(rd),
    .ZN(uo_out[0])
  );
  gf180mcu_fd_sc_mcu7t5v0__and2_1 _068_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(cnt[1]),
    .A2(rd),
    .Z(uo_out[1])
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _069_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(_004_),
    .A2(rd),
    .ZN(uo_out[3])
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _070_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(mode[0]),
    .A2(_030_),
    .ZN(_039_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _071_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[7]),
    .A2(ui_in[6]),
    .ZN(_018_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor3_1 _072_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(fire),
    .A2(_039_),
    .A3(_018_),
    .ZN(_007_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _073_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(rd),
    .A2(_033_),
    .ZN(uo_out[7])
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _074_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(_034_),
    .A2(clr_q),
    .ZN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _075_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(mode[0]),
    .A2(_030_),
    .ZN(_019_)
  );
  gf180mcu_fd_sc_mcu7t5v0__mux2_1 _076_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I0(trip),
    .I1(div16),
    .S(_019_),
    .Z(cnt_ck)
  );
  gf180mcu_fd_sc_mcu7t5v0__oai21_1 _077_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(mode[0]),
    .A2(_030_),
    .B(_029_),
    .ZN(en)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _078_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I(en),
    .ZN(enb)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand3_1 _079_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(a_hi[2]),
    .A2(fire),
    .A3(a_hi[3]),
    .ZN(_020_)
  );
  gf180mcu_fd_sc_mcu7t5v0__xnor2_1 _080_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(a_lo[3]),
    .A2(_020_),
    .ZN(dac_a[3])
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _081_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[5]),
    .A2(ui_in[4]),
    .ZN(_021_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand3_1 _082_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[7]),
    .A2(_032_),
    .A3(_021_),
    .ZN(_022_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _083_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(_031_),
    .A2(_022_),
    .ZN(_000_)
  );
  gf180mcu_fd_sc_mcu7t5v0__and2_1 _084_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[3]),
    .A2(on),
    .Z(b_lo[3])
  );
  gf180mcu_fd_sc_mcu7t5v0__or2_1 _085_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[7]),
    .A2(_032_),
    .Z(_023_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _086_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[4]),
    .A2(clk),
    .ZN(_024_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand3_1 _087_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[5]),
    .A2(ui_in[4]),
    .A3(clk),
    .ZN(_025_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _088_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(_023_),
    .A2(_025_),
    .ZN(_008_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor3_1 _089_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[5]),
    .A2(_023_),
    .A3(_024_),
    .ZN(_009_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _090_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(clk),
    .A2(_021_),
    .ZN(_026_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _091_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(_023_),
    .A2(_026_),
    .ZN(_010_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor3_1 _092_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[7]),
    .A2(ui_in[6]),
    .A3(_025_),
    .ZN(_011_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor4_1 _093_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[7]),
    .A2(ui_in[6]),
    .A3(ui_in[5]),
    .A4(_024_),
    .ZN(_012_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor3_1 _094_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(ui_in[7]),
    .A2(ui_in[6]),
    .A3(_026_),
    .ZN(_013_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _095_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(trip),
    .A2(_018_),
    .ZN(_027_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand4_1 _096_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(fire),
    .A2(ui_in[7]),
    .A3(ui_in[6]),
    .A4(cmp),
    .ZN(_028_)
  );
  gf180mcu_fd_sc_mcu7t5v0__aoi21_1 _097_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .A1(_027_),
    .A2(_028_),
    .B(_039_),
    .ZN(_014_)
  );
  gf180mcu_fd_sc_mcu7t5v0__mux2_1 _098_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I0(ui_in[3]),
    .I1(rd),
    .S(_022_),
    .Z(_015_)
  );
  gf180mcu_fd_sc_mcu7t5v0__mux2_1 _099_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I0(ui_in[1]),
    .I1(mode[1]),
    .S(_022_),
    .Z(_016_)
  );
  gf180mcu_fd_sc_mcu7t5v0__mux2_1 _100_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .I0(ui_in[0]),
    .I1(mode[0]),
    .S(_022_),
    .Z(_017_)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffrnq_1 _101_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .CLK(clk),
    .D(_015_),
    .Q(rd),
    .RN(rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffrnq_1 _102_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .CLK(clk),
    .D(_017_),
    .Q(mode[0]),
    .RN(rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffrnq_1 _103_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .CLK(clk),
    .D(_016_),
    .Q(mode[1]),
    .RN(rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffrnq_1 _104_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .CLK(clk),
    .D(_014_),
    .Q(trip),
    .RN(rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _105_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[0]),
    .E(_013_),
    .Q(a_lo[0]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _106_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[1]),
    .E(_013_),
    .Q(a_lo[1]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _107_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[2]),
    .E(_013_),
    .Q(dac_a[2]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _108_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[3]),
    .E(_013_),
    .Q(a_lo[3]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _109_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[0]),
    .E(_012_),
    .Q(dac_a[4]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _110_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[1]),
    .E(_012_),
    .Q(dac_a[5]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _111_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[2]),
    .E(_012_),
    .Q(a_hi[2]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _112_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[3]),
    .E(_012_),
    .Q(a_hi[3]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _113_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[0]),
    .E(_011_),
    .Q(b_hi[0]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _114_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[1]),
    .E(_011_),
    .Q(b_hi[1]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _115_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[2]),
    .E(_011_),
    .Q(b_hi[2]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _116_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[3]),
    .E(_011_),
    .Q(b_hi[3]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _117_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[0]),
    .E(_010_),
    .Q(k[0])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _118_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[1]),
    .E(_010_),
    .Q(k[1])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _119_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[2]),
    .E(_010_),
    .Q(k[2])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _120_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[3]),
    .E(_010_),
    .Q(k[3])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _121_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[0]),
    .E(_009_),
    .Q(k[4])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _122_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[2]),
    .E(_009_),
    .Q(path[0])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _123_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[3]),
    .E(_009_),
    .Q(path[1])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _124_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[0]),
    .E(_008_),
    .Q(trim[0])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _125_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[1]),
    .E(_008_),
    .Q(trim[1])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _126_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .D(ui_in[2]),
    .E(_008_),
    .Q(trim[2])
  );
  gf180mcu_fd_sc_mcu7t5v0__dffnrnq_1 _127_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .CLKN(cnt[4]),
    .D(_006_),
    .Q(cnt[5]),
    .RN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffnrnq_1 _128_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .CLKN(cnt[3]),
    .D(_005_),
    .Q(cnt[4]),
    .RN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffnrnq_1 _129_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .CLKN(cnt[2]),
    .D(_004_),
    .Q(cnt[3]),
    .RN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffnrnq_1 _130_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .CLKN(cnt[1]),
    .D(_003_),
    .Q(cnt[2]),
    .RN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffnrnq_1 _131_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .CLKN(cnt[0]),
    .D(_002_),
    .Q(cnt[1]),
    .RN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffrnq_1 _132_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .CLK(cnt_ck),
    .D(_001_),
    .Q(cnt[0]),
    .RN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffrnq_1 _133_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .CLK(clk),
    .D(_007_),
    .Q(fire),
    .RN(on)   // lane GATE 12-04: fire is reset by on (= rst_n AND MODE != 0), so the ring enable fire | freq is low while the analog part is off
  );
  gf180mcu_fd_sc_mcu7t5v0__dffsnq_1 _134_ (
    .VDD(VDD), .VSS(VSS), .VNW(VDD), .VPW(VSS),
    .CLK(clk),
    .D(_000_),
    .Q(clr_q),
    .SETN(rst_n)
  );
  assign a_hi[1:0] = dac_a[5:4];
  assign a_lo[2] = dac_a[2];
endmodule
