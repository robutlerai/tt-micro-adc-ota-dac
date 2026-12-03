# SPDX-FileCopyrightText: © 2026 Robutler
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


async def reset(dut):
    clock = Clock(dut.clk, 100, unit="ns")
    cocotb.start_soon(clock.start())
    dut.ui_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1


@cocotb.test()
async def test_loopback(dut):
    await reset(dut)
    for code in [0, 1, 0x15, 0x2A, 0x3F]:
        dut.ui_in.value = code  # mode 00
        await ClockCycles(dut.clk, 2)
        assert int(dut.uo_out.value) == code, f"loopback {code:#x}: {int(dut.uo_out.value):#x}"


@cocotb.test()
async def test_ramp(dut):
    await reset(dut)
    dut.ui_in.value = 0b01 << 6
    await ClockCycles(dut.clk, 3)
    vals = []
    for _ in range(10):
        await ClockCycles(dut.clk, 1)
        vals.append(int(dut.uo_out.value))
    assert all((b - a) % 256 == 1 for a, b in zip(vals, vals[1:])), f"ramp: {vals}"


@cocotb.test()
async def test_pattern_and_id(dut):
    await reset(dut)
    dut.ui_in.value = 0b10 << 6
    await ClockCycles(dut.clk, 3)
    seen = set()
    for _ in range(300):
        await ClockCycles(dut.clk, 1)
        seen.add(int(dut.uo_out.value))
    assert len(seen) == 255 and 0 not in seen, f"LFSR visited {len(seen)} states"

    dut.ui_in.value = 0b11 << 6
    await ClockCycles(dut.clk, 2)
    assert int(dut.uo_out.value) == 0xAD
