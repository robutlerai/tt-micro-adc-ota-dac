# SPDX-License-Identifier: Apache-2.0
"""transport_twin.py: the digital twin as a transport for tile.py. The device under test is the tile's own Verilog
(src/project.v) with the behavioural analog model (src/analog_model.v), simulated under cocotb. One clk cycle here is
one clk cycle of the chip, so a script's cycle count on the twin is its cycle count on silicon."""
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, RisingEdge, Timer


class TwinIO:
    def __init__(self, dut, period_ns=100):
        self.dut = dut
        self.period_ns = period_ns
        self.clk_hz = 1.0e9 / period_ns
        self.cycles = 0
        self._clock = None

    async def reset(self):
        if self._clock is None:
            self._clock = cocotb.start_soon(Clock(self.dut.clk, self.period_ns, unit="ns").start())
        self.dut.ui_in.value = 0xF0
        self.dut.rst_n.value = 0
        await ClockCycles(self.dut.clk, 3)
        await FallingEdge(self.dut.clk)
        self.dut.rst_n.value = 1

    async def cycle(self, ui):
        await FallingEdge(self.dut.clk)
        self.dut.ui_in.value = ui
        await RisingEdge(self.dut.clk)
        self.cycles += 1

    async def nops(self, n, ui=0xF0):
        if n <= 0:
            return
        await FallingEdge(self.dut.clk)
        self.dut.ui_in.value = ui
        await ClockCycles(self.dut.clk, n)
        self.cycles += n

    async def read(self):
        await FallingEdge(self.dut.clk)
        return int(self.dut.uo_out.value)
