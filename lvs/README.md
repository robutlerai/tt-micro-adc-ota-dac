# LVS and netlists

The tile is a custom layout with two kinds of content: a standard-cell block (gf180mcu_fd_sc_mcu7t5v0) and the analog
part, a custom transistor-level cell. This folder holds what is needed to check the layout against the gate-level netlist.

## gl/tt_um_robutler_adc_ota_dac.v

One module, `tt_um_robutler_adc_ota_dac`, with no hierarchy below it except the analog cell:

- every standard cell is powered: `VDD` and `VNW` on `VPWR`, `VSS` and `VPW` on `VGND`;
- the analog part is one instance, `u_ana`, of a black box module that carries the GDS structure's own name and pin
  labels, declared at the end of the file with `(* blackbox *)` inside `` `ifndef SIM `` (the gate-level test supplies
  a model of the same name, `test/analog_gl_model.v`, which maps the pins onto `src/analog_model.v`).

| `THi_ANA` pin | Net in `gl/` | Function |
|---|---|---|
| `VDD`, `VSS` | `VPWR`, `VGND` | Supply |
| `DA0`-`DA5` | `dac_a[0..5]` | DAC A code |
| `DB0`-`DB3`, `DB4`-`DB7` | `b_lo[0..3]`, `b_hi[0..3]` | DAC B code |
| `K0`-`K4` | `k[0..4]` | Sampler delay code |
| `TAP0`, `TAP1` | `ui_in[4]`, `ui_in[5]` | Tap select, straight from the pins |
| `TRIM0`-`TRIM2` | `trim[0..2]` | Ring trim |
| `PATH0`, `PATH1` | `path[0..1]` | Signal path select |
| `EN`, `ENB`, `PD` | `en`, `enb`, `pd` | Ring enable and its complement, power-down |
| `CMP`, `DIV16` (outputs) | `cmp`, `div16` | Comparator decision, ring divided by 16 |

`THi_ANA` holds 444 transistors and 2 MOS capacitors (two R-2R DACs, the OTA, the comparator, the ring and the delay line).

## Files

| File | What it is |
|---|---|
| `run_lvs.sh` | Device-level LVS with the analog cell as a black box, and the TT precheck's Verilog read. Instructions in the file. |
| `blackbox_cells.txt` | The GDS cells that `run_lvs.sh` holds as abstract views. |
| `tt_um_robutler_adc_ota_dac.extracted.spice` | The whole tile extracted from `gds/` by magic (`ext2spice lvs`, hierarchy on): one `.subckt` per layout cell, including the full transistor netlist of `THi_ANA` and the standard-cell block. For a flat device-level view or simulation of the analog cell. |

## Result

`run_lvs.sh` in the LibreLane image (magic 8.3.623, netgen 1.5.316, gf180mcuD):

```
Number of devices: 1031 | 1031
Number of nets:     549 | 549
Final result: Circuits match uniquely.
yosys read_verilog -sv: OK
```

The standard-cell block is compared transistor by transistor. The black box is compared by cell name and by the net on
every pin. The analog cell's own transistors are checked against its schematic in our flow; its extracted netlist is in
`tt_um_robutler_adc_ota_dac.extracted.spice`.
