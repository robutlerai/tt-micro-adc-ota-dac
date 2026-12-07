// Gate-level netlist of tt_um_robutler_adc_ota_dac, one module with every cell powered (VDD/VNW on VPWR, VSS/VPW on
// VGND): the standard-cell block as placed and routed (gf180mcu_fd_sc_mcu7t5v0), and u_ana, the analog part, a custom
// layout on the tile. u_ana is a black box here, named as the layout names it (GDS cell THi_ANA, same pin labels).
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
  // the standard-cell block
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
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(cnt[4]),
    .ZN(_005_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _041_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(cnt[2]),
    .ZN(_003_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _042_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(cnt[0]),
    .ZN(_001_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _043_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(cnt[1]),
    .ZN(_002_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _044_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(cnt[3]),
    .ZN(_004_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _045_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(fire),
    .ZN(_029_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _046_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(cnt[5]),
    .ZN(_006_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _047_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(mode[1]),
    .ZN(_030_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _048_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(ui_in[2]),
    .ZN(_031_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _049_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(ui_in[6]),
    .ZN(_032_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _050_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(trip),
    .ZN(_033_)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _051_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(rst_n),
    .ZN(_034_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _052_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(fire),
    .A2(a_hi[3]),
    .ZN(_035_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _053_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(a_hi[2]),
    .A2(_035_),
    .ZN(_036_)
  );
  gf180mcu_fd_sc_mcu7t5v0__xor2_1 _054_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(a_lo[1]),
    .A2(_036_),
    .Z(dac_a[1])
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _055_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(_029_),
    .A2(rd),
    .ZN(uo_out[6])
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _056_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(a_hi[2]),
    .A2(fire),
    .ZN(_037_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _057_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(a_hi[3]),
    .A2(_037_),
    .ZN(_038_)
  );
  gf180mcu_fd_sc_mcu7t5v0__xor2_1 _058_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(a_lo[0]),
    .A2(_038_),
    .Z(dac_a[0])
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _059_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(rd),
    .A2(_006_),
    .ZN(uo_out[5])
  );
  // pd = ~(rst_n & (mode != 0)): the analog part is off while rst_n is low whatever the flops hold (lane GATE, coordinator 12-04;
  // hand-mapped onto the placed netlist: oai21_1 has or2_1s footprint, so the blocks placement is unchanged)
  gf180mcu_fd_sc_mcu7t5v0__oai21_1 _060_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(mode[0]),
    .A2(mode[1]),
    .B(rst_n),
    .ZN(pd)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _061_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(pd),
    .ZN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _062_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(_031_),
    .A2(pd),
    .ZN(b_lo[2])
  );
  gf180mcu_fd_sc_mcu7t5v0__and2_1 _063_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[1]),
    .A2(on),
    .Z(b_lo[1])
  );
  gf180mcu_fd_sc_mcu7t5v0__and2_1 _064_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(cnt[4]),
    .A2(rd),
    .Z(uo_out[4])
  );
  gf180mcu_fd_sc_mcu7t5v0__and2_1 _065_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[0]),
    .A2(on),
    .Z(b_lo[0])
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _066_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(_003_),
    .A2(rd),
    .ZN(uo_out[2])
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _067_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(_001_),
    .A2(rd),
    .ZN(uo_out[0])
  );
  gf180mcu_fd_sc_mcu7t5v0__and2_1 _068_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(cnt[1]),
    .A2(rd),
    .Z(uo_out[1])
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _069_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(_004_),
    .A2(rd),
    .ZN(uo_out[3])
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _070_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(mode[0]),
    .A2(_030_),
    .ZN(_039_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _071_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[7]),
    .A2(ui_in[6]),
    .ZN(_018_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor3_1 _072_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(fire),
    .A2(_039_),
    .A3(_018_),
    .ZN(_007_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _073_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(rd),
    .A2(_033_),
    .ZN(uo_out[7])
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _074_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(_034_),
    .A2(clr_q),
    .ZN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _075_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(mode[0]),
    .A2(_030_),
    .ZN(_019_)
  );
  gf180mcu_fd_sc_mcu7t5v0__mux2_1 _076_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I0(trip),
    .I1(div16),
    .S(_019_),
    .Z(cnt_ck)
  );
  gf180mcu_fd_sc_mcu7t5v0__oai21_1 _077_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(mode[0]),
    .A2(_030_),
    .B(_029_),
    .ZN(en)
  );
  gf180mcu_fd_sc_mcu7t5v0__clkinv_1 _078_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I(en),
    .ZN(enb)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand3_1 _079_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(a_hi[2]),
    .A2(fire),
    .A3(a_hi[3]),
    .ZN(_020_)
  );
  gf180mcu_fd_sc_mcu7t5v0__xnor2_1 _080_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(a_lo[3]),
    .A2(_020_),
    .ZN(dac_a[3])
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _081_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[5]),
    .A2(ui_in[4]),
    .ZN(_021_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand3_1 _082_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[7]),
    .A2(_032_),
    .A3(_021_),
    .ZN(_022_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _083_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(_031_),
    .A2(_022_),
    .ZN(_000_)
  );
  gf180mcu_fd_sc_mcu7t5v0__and2_1 _084_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[3]),
    .A2(on),
    .Z(b_lo[3])
  );
  gf180mcu_fd_sc_mcu7t5v0__or2_1 _085_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[7]),
    .A2(_032_),
    .Z(_023_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _086_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[4]),
    .A2(clk),
    .ZN(_024_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand3_1 _087_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[5]),
    .A2(ui_in[4]),
    .A3(clk),
    .ZN(_025_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _088_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(_023_),
    .A2(_025_),
    .ZN(_008_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor3_1 _089_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[5]),
    .A2(_023_),
    .A3(_024_),
    .ZN(_009_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _090_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(clk),
    .A2(_021_),
    .ZN(_026_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor2_1 _091_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(_023_),
    .A2(_026_),
    .ZN(_010_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor3_1 _092_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[7]),
    .A2(ui_in[6]),
    .A3(_025_),
    .ZN(_011_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor4_1 _093_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[7]),
    .A2(ui_in[6]),
    .A3(ui_in[5]),
    .A4(_024_),
    .ZN(_012_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nor3_1 _094_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(ui_in[7]),
    .A2(ui_in[6]),
    .A3(_026_),
    .ZN(_013_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand2_1 _095_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(trip),
    .A2(_018_),
    .ZN(_027_)
  );
  gf180mcu_fd_sc_mcu7t5v0__nand4_1 _096_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(fire),
    .A2(ui_in[7]),
    .A3(ui_in[6]),
    .A4(cmp),
    .ZN(_028_)
  );
  gf180mcu_fd_sc_mcu7t5v0__aoi21_1 _097_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .A1(_027_),
    .A2(_028_),
    .B(_039_),
    .ZN(_014_)
  );
  gf180mcu_fd_sc_mcu7t5v0__mux2_1 _098_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I0(ui_in[3]),
    .I1(rd),
    .S(_022_),
    .Z(_015_)
  );
  gf180mcu_fd_sc_mcu7t5v0__mux2_1 _099_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I0(ui_in[1]),
    .I1(mode[1]),
    .S(_022_),
    .Z(_016_)
  );
  gf180mcu_fd_sc_mcu7t5v0__mux2_1 _100_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .I0(ui_in[0]),
    .I1(mode[0]),
    .S(_022_),
    .Z(_017_)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffrnq_1 _101_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .CLK(clk),
    .D(_015_),
    .Q(rd),
    .RN(rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffrnq_1 _102_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .CLK(clk),
    .D(_017_),
    .Q(mode[0]),
    .RN(rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffrnq_1 _103_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .CLK(clk),
    .D(_016_),
    .Q(mode[1]),
    .RN(rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffrnq_1 _104_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .CLK(clk),
    .D(_014_),
    .Q(trip),
    .RN(rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _105_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[0]),
    .E(_013_),
    .Q(a_lo[0]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _106_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[1]),
    .E(_013_),
    .Q(a_lo[1]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _107_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[2]),
    .E(_013_),
    .Q(dac_a[2]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _108_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[3]),
    .E(_013_),
    .Q(a_lo[3]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _109_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[0]),
    .E(_012_),
    .Q(dac_a[4]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _110_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[1]),
    .E(_012_),
    .Q(dac_a[5]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _111_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[2]),
    .E(_012_),
    .Q(a_hi[2]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _112_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[3]),
    .E(_012_),
    .Q(a_hi[3]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _113_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[0]),
    .E(_011_),
    .Q(b_hi[0]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _114_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[1]),
    .E(_011_),
    .Q(b_hi[1]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _115_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[2]),
    .E(_011_),
    .Q(b_hi[2]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latrnq_1 _116_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[3]),
    .E(_011_),
    .Q(b_hi[3]),
    .RN(on)
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _117_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[0]),
    .E(_010_),
    .Q(k[0])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _118_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[1]),
    .E(_010_),
    .Q(k[1])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _119_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[2]),
    .E(_010_),
    .Q(k[2])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _120_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[3]),
    .E(_010_),
    .Q(k[3])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _121_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[0]),
    .E(_009_),
    .Q(k[4])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _122_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[2]),
    .E(_009_),
    .Q(path[0])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _123_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[3]),
    .E(_009_),
    .Q(path[1])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _124_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[0]),
    .E(_008_),
    .Q(trim[0])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _125_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[1]),
    .E(_008_),
    .Q(trim[1])
  );
  gf180mcu_fd_sc_mcu7t5v0__latq_1 _126_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .D(ui_in[2]),
    .E(_008_),
    .Q(trim[2])
  );
  gf180mcu_fd_sc_mcu7t5v0__dffnrnq_1 _127_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .CLKN(cnt[4]),
    .D(_006_),
    .Q(cnt[5]),
    .RN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffnrnq_1 _128_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .CLKN(cnt[3]),
    .D(_005_),
    .Q(cnt[4]),
    .RN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffnrnq_1 _129_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .CLKN(cnt[2]),
    .D(_004_),
    .Q(cnt[3]),
    .RN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffnrnq_1 _130_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .CLKN(cnt[1]),
    .D(_003_),
    .Q(cnt[2]),
    .RN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffnrnq_1 _131_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .CLKN(cnt[0]),
    .D(_002_),
    .Q(cnt[1]),
    .RN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffrnq_1 _132_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .CLK(cnt_ck),
    .D(_001_),
    .Q(cnt[0]),
    .RN(cnt_rst_n)
  );
  gf180mcu_fd_sc_mcu7t5v0__dffrnq_1 _133_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .CLK(clk),
    .D(_007_),
    .Q(fire),
    .RN(on)   // lane GATE 12-04: fire is reset by on (= rst_n AND MODE != 0), so the ring enable fire | freq is low while the analog part is off
  );
  gf180mcu_fd_sc_mcu7t5v0__dffsnq_1 _134_ (
    .VDD(VPWR), .VSS(VGND), .VNW(VPWR), .VPW(VGND),
    .CLK(clk),
    .D(_000_),
    .Q(clr_q),
    .SETN(rst_n)
  );
  assign a_hi[1:0] = dac_a[5:4];
  assign a_lo[2] = dac_a[2];

  // the analog part: layout cell THi_ANA, a blackbox here (test/analog_gl_model.v maps it onto src/analog_model.v)
  THi_ANA u_ana (
      .VDD(VPWR),
      .VSS(VGND),
      .DA0(dac_a[0]),
      .DA1(dac_a[1]),
      .DA2(dac_a[2]),
      .DA3(dac_a[3]),
      .DA4(dac_a[4]),
      .DA5(dac_a[5]),
      .DB0(b_lo[0]),
      .DB1(b_lo[1]),
      .DB2(b_lo[2]),
      .DB3(b_lo[3]),
      .DB4(b_hi[0]),
      .DB5(b_hi[1]),
      .DB6(b_hi[2]),
      .DB7(b_hi[3]),
      .K0(k[0]),
      .K1(k[1]),
      .K2(k[2]),
      .K3(k[3]),
      .K4(k[4]),
      .TAP0(ui_in[4]),
      .TAP1(ui_in[5]),
      .TRIM0(trim[0]),
      .TRIM1(trim[1]),
      .TRIM2(trim[2]),
      .PATH0(path[0]),
      .PATH1(path[1]),
      .EN(en),
      .ENB(enb),
      .PD(pd),
      .CMP(cmp),
      .DIV16(div16)
  );
endmodule

`ifndef SIM
(* blackbox *)
module THi_ANA (VDD, VSS, DA0, DA1, DA2, DA3, DA4, DA5, DB0, DB1, DB2, DB3, DB4, DB5, DB6, DB7, K0, K1, K2, K3, K4, TAP0, TAP1, TRIM0, TRIM1, TRIM2, PATH0, PATH1, EN, ENB, PD, CMP, DIV16);
  inout VDD;
  inout VSS;
  input DA0;
  input DA1;
  input DA2;
  input DA3;
  input DA4;
  input DA5;
  input DB0;
  input DB1;
  input DB2;
  input DB3;
  input DB4;
  input DB5;
  input DB6;
  input DB7;
  input K0;
  input K1;
  input K2;
  input K3;
  input K4;
  input TAP0;
  input TAP1;
  input TRIM0;
  input TRIM1;
  input TRIM2;
  input PATH0;
  input PATH1;
  input EN;
  input ENB;
  input PD;
  output CMP;
  output DIV16;
endmodule
`endif

`default_nettype wire
