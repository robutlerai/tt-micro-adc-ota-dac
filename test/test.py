# SPDX-FileCopyrightText: © 2026 Robutler
# SPDX-License-Identifier: Apache-2.0
"""The tile's tests: the host scripts of host/ (the ones that will drive the chip) run against the tile's Verilog
with the behavioural analog model, and each measurement must come back with the value the model was given.
TWIN_OUT (a folder) makes the same runs save their raw results, which is how the twin figures of docs/info.md are made.
"""
import json
import os
import sys

import cocotb
import cocotb.triggers

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "host"))
import analyse  # noqa: E402
import measure  # noqa: E402
from tile import ID, PATH_BUFFER, PATH_BYPASS, Tile  # noqa: E402
from transport_twin import TwinIO  # noqa: E402

OUT = os.environ.get("TWIN_OUT", "")
FULL = os.environ.get("TWIN_FULL", "") == "1"
VDD = float(os.environ.get("TWIN_VDD", "3.3"))


def save(name, obj):
    if OUT:
        os.makedirs(OUT, exist_ok=True)
        with open(os.path.join(OUT, name + ".json"), "w") as f:
            json.dump(obj, f)


async def start(dut, period_ns=100):
    tile = Tile(TwinIO(dut, period_ns))
    tile.b_step = int(os.environ.get("TWIN_BSTEP", "1"))     # 4 for a tile built with the 6-bit DAC-B
    await tile.reset()
    return tile


@cocotb.test()
async def test_port(dut):
    """Reset state, the identity bits, and the shot sequencer's two-cycle rhythm."""
    t = await start(dut)
    assert await t.ident() == ID
    await t.setup(a=40, step=0, b=0, k=4, tap=0, path=PATH_BYPASS, trim=7)
    assert await t.shots(20) == 20, "DAC-A at code 40 is above DAC-B at code 0 on every shot"
    await t.setup(b=255)
    assert await t.shots(20) == 0
    assert await t.ident() == ID


def _net(dut, *names):
    """A net of the tile by its RTL name, or None in the gate-level run where the digital part is flattened."""
    for n in names:
        h = dut
        try:
            for p in n.split("."):
                h = getattr(h, p)
            return h
        except AttributeError:
            continue
    return None


@cocotb.test()
async def test_power_down(dut):
    """MODE 0 and reset power the analog part down: pd high, both DAC codes at 0, the ring stopped. Leaving MODE 0
    powers it up and the configuration can be written again; a shot before the settling time makes no decision."""
    t = await start(dut)
    pd = _net(dut, "user_project.pd", "user_project.u_dig.pd")
    da = _net(dut, "user_project.dac_a")
    db = _net(dut, "user_project.dac_b")
    en = _net(dut, "user_project.en")
    if pd is not None:
        assert int(pd.value) == 1, "reset leaves the analog part powered down"
        assert int(da.value) == 0 and int(db.value) == 0 and int(en.value) == 0
    await t.setup(a=40, step=0, b=200, k=4, tap=0, path=PATH_BYPASS, trim=7)
    if pd is not None:
        assert int(pd.value) == 0
        assert int(da.value) == 40 and (int(db.value) >> 4) == 200 >> 4
    assert await t.shots(10) == 0, "DAC-A at code 40 is below DAC-B at code 200"
    await t.power_down()
    await t.io.nops(2, 0x90)
    if pd is not None:
        assert int(pd.value) == 1
        assert int(da.value) == 0 and int(db.value) == 0 and int(en.value) == 0, "DAC codes held at 0 while powered down"
    # the host powers up again by itself and writes the DAC codes again
    await t.setup(a=40, b=0)
    assert await t.shots(10) == 10
    if pd is not None:
        # rst_n low turns the analog part off at once, with no clock edge (an unselected design sees rst_n, clk and ui_in at 0)
        dut.rst_n.value = 0
        await cocotb.triggers.Timer(5, "ns")
        assert int(pd.value) == 1 and int(da.value) == 0 and int(db.value) == 0 and int(en.value) == 0, "rst_n low powers down"
        dut.rst_n.value = 1
        await cocotb.triggers.Timer(5, "ns")
        assert int(pd.value) == 1, "the analog part stays off after reset until a MODE is written"
    await t.power_down()


@cocotb.test()
async def test_ring_frequency(dut):
    """The frequency count, unwrapped over growing windows, against the model's ring period."""
    t = await start(dut)
    got = {}
    got["7"] = await measure.ring_hz(t, 7)   # trim 7 only: the host refuses the others
    save("ring", got)
    f7 = got["7"]
    assert 0.4e9 < f7 < 1.8e9, f7
    # the same setting measured twice agrees to the counter's resolution over 1024 cycles
    again = await measure.ring_hz(t, 7)
    assert abs(again - f7) / f7 < 2.0e-3, (again, f7)


@cocotb.test()
async def test_dac_transfer(dut):
    """DAC-A against DAC-B with the OTA bypassed: four DAC-B codes per DAC-A code, monotonic, INL under 1 LSB."""
    t = await start(dut)
    tr = await measure.dac_transfer(t, codes=measure.USABLE_A if FULL else range(24, 64, 3))
    r = analyse.inl_dnl(tr)
    save("dac", {"transfer": tr, "inl_dnl": r})
    assert 3.8 < r["lsb_in_b_codes"] < 4.2, r["lsb_in_b_codes"]
    assert r["inl_max"] < 1.0 and all(b[1] > a[1] for a, b in zip(tr, tr[1:])), r["inl_max"]
    if FULL:
        save("ota_dc", {"levels": await measure.ota_dc(t)})


@cocotb.test()
async def test_step_response(dut):
    """Equivalent-time sampling of the OTA: a 0.41 V step (slew rate, closed-loop bandwidth, settling) and, in the full
    run, the DAC's own edge through the bypass and the open-loop sweep."""
    t = await start(dut)
    f = await measure.ring_hz(t, 7)
    period = 1.0 / f
    big = await measure.step_response(t, a=36, step=3, k_max=17, taps=range(4) if FULL else (0, 2), n=16 if FULL else 8, baseline=True)
    # The tap step: from the slewing part of the trace where the samples cover it (a plane in K and TAP); where the first
    # sample comes after the slewing part (a slow chip), it is one of the values fitted to the whole trace instead.
    tap_slope = analyse.tap_step(big, period)
    fit = analyse.fit_step(big, period, VDD, tap_s=tap_slope)
    tap = tap_slope if tap_slope is not None else fit["tap_s"]
    tap_from = "slope" if tap_slope is not None else "fit"
    if tap is None:
        # neither reading exists (the edge is over before the first sample): the time axis falls back on the design ratio of the
        # tap step to the ring period, and the result says so
        tap, tap_from = analyse.TAP_OVER_PERIOD * period, "design ratio"
    assert 100e-12 < tap < 1500e-12, tap
    m = analyse.metrics(big, period, tap, VDD, fit=fit)
    save("step_big", {"resp": big, "period_s": period, "tap_s": tap, "tap_from": tap_from, "metrics": m, "fit": fit})
    assert 0.35 < m["step_V"] < 0.47, m
    assert m["slew_V_per_s"] is None or 30e6 < m["slew_V_per_s"] < 120e6, m   # None where no sample lies in the slewing part
    assert m["rise_10_90_s"] is None or 3e-9 < m["rise_10_90_s"] < 12e-9, m   # None where the earliest sample is past 10 % of the step
    assert m["bandwidth_Hz"] is None or 30e6 < m["bandwidth_Hz"] < 200e6, m   # closed loop, from the fit of slew and two poles; None where the edge is over before the first sample
    assert m["overshoot_pct"] < 10.0, m
    if FULL:
        edge = await measure.step_response(t, a=36, step=3, path=PATH_BYPASS, k_max=5, n=16)
        save("step_bypass", {"resp": edge, "period_s": period, "tap_s": tap, "metrics": analyse.metrics(edge, period, tap, VDD)})
        ol = await measure.open_loop(t, a=40)
        save("open_loop", {"sweep": ol, "read": analyse.open_loop_read(ol, VDD)})


@cocotb.test()
async def test_trip_probability(dut):
    """A level within the comparator's noise of a threshold trips part of the time; one code away it never does."""
    t = await start(dut)
    await t.setup(a=40, step=0, path=PATH_BUFFER, k=8, tap=0, trim=7)
    v, how = await measure.threshold(t, n=64)
    lo = int(v)
    p = [await measure.probability(t, b, 128) for b in (lo - 1, lo, lo + 1, lo + 2)]
    save("trip", {"level": v, "how": how, "codes": [lo - 1, lo, lo + 1, lo + 2], "p": p})
    assert p[0] == 1.0 and p[3] == 0.0 and p[0] >= p[1] >= p[2] >= p[3], p
