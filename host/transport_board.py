# SPDX-License-Identifier: Apache-2.0
"""transport_board.py: the Tiny Tapeout demo board as a transport for tile.py (MicroPython on the board's RP2040,
with the board's `ttboard` SDK). NOT YET RUN ON HARDWARE: the chip does not exist yet. The clock is stepped by hand,
one edge per call, so clk_hz is whatever rate this loop reaches; measure.ring_hz needs the real figure, so `cycle_s`
is measured over a few thousand cycles at start-up.

    from ttboard.demoboard import DemoBoard
    from transport_board import BoardIO
    from tile import Tile
    io = BoardIO(DemoBoard.get()); tile = Tile(io)
"""
import time


class BoardIO:
    def __init__(self, tt, project="tt_um_robutler_adc_ota_dac"):
        self.tt = tt
        tt.shuttle.load(project) if hasattr(tt.shuttle, "load") else getattr(tt.shuttle, project).enable()
        tt.clock_project_stop()
        self.clk_hz = self._measure()

    def _edge(self, ui):
        self.tt.clk(0)
        self.tt.ui_in.value = ui
        self.tt.clk(1)

    def _measure(self, n=2000):
        t0 = time.ticks_us()
        for _ in range(n):
            self._edge(0xF0)
        return n * 1.0e6 / time.ticks_diff(time.ticks_us(), t0)

    async def reset(self):
        self.tt.rst_n(0)
        for _ in range(4):
            self._edge(0xF0)
        self.tt.clk(0)
        self.tt.rst_n(1)

    async def cycle(self, ui):
        self._edge(ui)

    async def nops(self, n, ui=0xF0):
        for _ in range(n):
            self._edge(ui)

    async def read(self):
        self.tt.clk(0)
        return int(self.tt.uo_out.value)


def run(coro):
    """Drive a coroutine to its end without an event loop (every await in the board transport returns at once)."""
    try:
        coro.send(None)
    except StopIteration as e:
        return e.value
    raise RuntimeError("the coroutine waited on something the board transport does not provide")
