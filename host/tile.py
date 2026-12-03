# SPDX-License-Identifier: Apache-2.0
"""tile.py: the register port of tt_um_robutler_adc_ota_dac, as the host drives it.

Everything the tile measures is read through eight pins, so this file is the instrument's front panel. It talks to
a TRANSPORT, an object with four coroutines:

    await io.reset()          hold rst_n low for a few clk cycles, release it
    await io.cycle(ui)        one clk cycle with ui_in = ui (changed while clk is low)
    await io.nops(n, ui)      n clk cycles with ui_in = ui held (a shot address, 12 to 15: nothing is written)
    await io.read()           uo_out, after the last cycle has settled

and one number, io.clk_hz. Two transports exist: the digital twin (transport_twin.py, the tile's Verilog with the
behavioural analog model, under cocotb) and the Tiny Tapeout demo board (transport_board.py). The measurement code
in measure.py is the same for both.

Plain Python with no imports, so it also runs on the demo board's MicroPython.
"""

A_LO, A_HI, B_LO, B_HI, K_LO, K_HI, TAPR, TRIMR, CTRL = range(9)
MODE_IDLE, MODE_SHOTS, MODE_FREQ = 0, 1, 2
CLR, RD = 4, 8
PATH_BUFFER, PATH_BYPASS, PATH_OPEN = 0, 1, 2
STEP_BIT = {0: 0, 1: 1, 2: 2, 3: 8}      # STEP code -> the value of the DAC-A bit a shot flips
ID = 0x2D


class Tile:
    def __init__(self, io):
        self.io = io
        self.reg = {}                     # what the latches hold, so a setting is written once

    async def reset(self):
        await self.io.reset()
        self.reg = {}

    async def write(self, addr, data):
        await self.io.cycle(((addr & 15) << 4) | (data & 15))
        if addr != CTRL:
            self.reg[addr] = data & 15

    async def _set(self, addr, data):
        if self.reg.get(addr) != (data & 15):
            await self.write(addr, data)

    async def setup(self, a=None, step=None, b=None, k=None, path=None, tap=None, trim=None):
        """Write the fields given; the others keep their value."""
        s = self.__dict__.setdefault('f', dict(a=0, step=0, b=0, k=0, path=0, tap=0, trim=7))
        for name, v in (('a', a), ('step', step), ('b', b), ('k', k), ('path', path), ('tap', tap), ('trim', trim)):
            if v is not None:
                s[name] = int(v)
        await self._set(A_LO, s['a'] & 15)
        await self._set(A_HI, (s['step'] << 2) | (s['a'] >> 4))
        await self._set(B_HI, s['b'] >> 4)
        # k is K, whole ring periods after the earliest sample (0 to 17). The chip's period counter counts DOWN from
        # its start code and samples on ring edge 18 - code, so the code written is 17 - K.
        kc = 17 - min(max(s['k'], 0), 17)
        await self._set(K_LO, kc & 15)
        await self._set(K_HI, (s['path'] << 2) | ((kc >> 4) & 1))
        await self._set(TRIMR, s['trim'])

    def shot_ui(self):
        """ui_in during shot cycles: address 11xx with TAP[1:0], and B[3:0] as data. These six bits are not latched on
        the chip: it reads them from the pins, so they are held for the whole run."""
        s = self.__dict__.get('f') or dict(tap=0, b=0)
        return 0xC0 | ((s['tap'] & 3) << 4) | (s['b'] & 15)

    async def ident(self):
        await self.write(CTRL, MODE_IDLE)
        return (await self.io.read()) & 0x3F

    async def shots(self, n):
        """n shots at the present setting; returns how many of them tripped. The chip's counter holds 63, so a longer
        run is taken as runs of at most 63 shots, each read and cleared."""
        total = 0
        while n > 0:
            m = min(n, 63)
            await self.write(CTRL, CLR | MODE_SHOTS)
            await self.io.nops(2 * m, self.shot_ui())
            await self.write(CTRL, RD | MODE_IDLE)
            total += (await self.io.read()) & 63
            n -= m
        return total

    async def count_ring(self, cycles):
        """The ring's divide-by-16 counted for `cycles` clk periods, modulo 64."""
        await self.write(CTRL, CLR | MODE_FREQ)
        await self.io.nops(cycles, self.shot_ui())
        await self.write(CTRL, RD | MODE_IDLE)
        return await self.io.read()
