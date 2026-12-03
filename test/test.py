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


@cocotb.test()
async def test_ring_frequency(dut):
    """The frequency count, unwrapped over growing windows, against the model's ring period."""
    t = await start(dut)
    got = {}
    for trim in (7, 3, 0) if not FULL else range(8):
        got[str(trim)] = await measure.ring_hz(t, trim)
    save("ring", got)
    f7 = got["7"]
    assert 0.6e9 < f7 < 1.8e9, f7
    assert got["0"] < got["3"] < f7, got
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
    """Equivalent-time sampling of the OTA: a 0.41 V step (slew limited) and, in the full run, a 0.10 V step and the
    DAC's own edge through the bypass."""
    t = await start(dut)
    f = await measure.ring_hz(t, 7)
    period = 1.0 / f
    big = await measure.step_response(t, a=36, step=3, k_max=17, taps=range(4) if FULL else (0, 2), n=16 if FULL else 8)
    tap = analyse.tap_step(big, period)
    assert tap is not None and 100e-12 < tap < 600e-12, tap
    m = analyse.metrics(big, period, tap, VDD)
    save("step_big", {"resp": big, "period_s": period, "tap_s": tap, "metrics": m})
    assert 0.35 < m["step_V"] < 0.47, m
    assert 30e6 < m["slew_V_per_s"] < 120e6, m
    assert 3e-9 < m["rise_10_90_s"] < 12e-9, m
    assert m["overshoot_pct"] < 10.0, m
    if FULL:
        small = await measure.step_response(t, a=32, step=2, k_max=17, n=32)
        tiny = await measure.step_response(t, a=32, step=1, k_max=17, n=32)
        save("step_tiny", {"resp": tiny, "period_s": period, "tap_s": tap, "metrics": analyse.metrics(tiny, period, tap, VDD)})
        save("step_small", {"resp": small, "period_s": period, "tap_s": tap, "metrics": analyse.metrics(small, period, tap, VDD)})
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


@cocotb.test(skip=os.environ.get("TWIN_SMALL", "") != "1")
async def small_steps(dut):
    """The small steps alone (run by hand: TWIN_SMALL=1), each saved with its metrics. No assertion."""
    t = await start(dut)
    period = 1.0 / await measure.ring_hz(t, 7)
    tap = float(os.environ.get("TWIN_TAP_PS", "285.6")) * 1e-12
    for name, a, step in (("s1", 32, 1), ("s2", 32, 2), ("s3", 36, 3)):
        r = await measure.step_response(t, a=a, step=step, k_max=17, n=32)
        save("small_" + name, {"resp": r, "period_s": period, "tap_s": tap, "metrics": analyse.metrics(r, period, tap, VDD)})
