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
MODE_IDLE, MODE_SHOTS, MODE_FREQ, MODE_ON = 0, 1, 2, 3   # MODE_IDLE powers the analog part down
SETTLE_S = 2e-6                   # after power-up: bias about 0.1 us, OTA output up to about 0.8 us (REDA), with margin
CLR, RD = 4, 8
PATH_BUFFER, PATH_BYPASS, PATH_OPEN = 0, 1, 2
STEP_BIT = {0: 0, 1: 1, 2: 2, 3: 8}      # STEP code -> the value of the DAC-A bit a shot flips
ID = 0x2D


class Tile:
    def __init__(self, io):
        self.io = io
        self.reg = {}                     # what the latches hold, so a setting is written once
        self.on = False                   # the analog part is powered (MODE 1, 2 or 3)

    async def reset(self):
        await self.io.reset()
        self.reg = {}
        self.on = False                   # reset powers the analog part down

    async def write(self, addr, data):
        await self.io.cycle(((addr & 15) << 4) | (data & 15))
        if addr == CTRL:
            on = (data & 3) != MODE_IDLE
            if not on:
                # MODE 0 powers the analog part down and holds the DAC-A and DAC-B-high latches at 0
                self.reg = {k: v for k, v in self.reg.items() if k not in (A_LO, A_HI, B_HI)}
            self.on = on
        else:
            self.reg[addr] = data & 15

    async def power_up(self):
        """Leave MODE 0 (power-down) for MODE 3 (on, nothing running) and wait for the bias and the OTA to settle.
        The DAC codes come out of power-down at 0; setup() writes them again."""
        if not self.on:
            await self.write(CTRL, MODE_ON)
            n = int(SETTLE_S * self.io.clk_hz) + 2
            await self.io.nops(n, 0x90)    # address 9 writes nothing
            self.reg = {k: v for k, v in self.reg.items() if k not in (A_LO, A_HI, B_HI)}

    async def power_down(self):
        """MODE 0: the analog part draws leakage only (REDA, extracted tile, settled transient: 3 to 5 nA at every corner). The configuration of K, PATH
        and TRIM is kept; the DAC codes are not."""
        await self.write(CTRL, MODE_IDLE)

    async def _set(self, addr, data):
        if self.reg.get(addr) != (data & 15):
            await self.write(addr, data)

    async def setup(self, a=None, step=None, b=None, k=None, path=None, tap=None, trim=None):
        """Write the fields given; the others keep their value."""
        s = self.__dict__.setdefault('f', dict(a=0, step=0, b=0, k=0, path=0, tap=0, trim=7))
        # Only TRIM 7 is characterised. The trigger comes one counter ripple (about 2.3 ns, typical) after the counted edge
        # before the last; at trim 7 one more ring edge falls inside that ripple, at the slower trims (trim 0 at every corner,
        # trim 3 at the fast corner) none does, so their earliest sample sits at another offset that is not characterised yet.
        if trim is not None and int(trim) != 7:
            raise ValueError('TRIM %d is not characterised on this tile; write 7' % int(trim))
        for name, v in (('a', a), ('step', step), ('b', b), ('k', k), ('path', path), ('tap', tap), ('trim', trim)):
            if v is not None:
                s[name] = int(v)
        await self.power_up()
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
        if not self.on:
            await self.setup()            # powers up, waits, and writes the DAC codes again
        total = 0
        while n > 0:
            m = min(n, 63)
            await self.write(CTRL, CLR | MODE_SHOTS)
            await self.io.nops(2 * m, self.shot_ui())
            await self.write(CTRL, RD | MODE_ON)       # read with the analog part still on
            total += (await self.io.read()) & 63
            n -= m
        return total

    async def count_ring(self, cycles):
        """The ring's divide-by-16 counted for `cycles` clk periods, modulo 64."""
        if not self.on:
            await self.setup()
        await self.write(CTRL, CLR | MODE_FREQ)
        await self.io.nops(cycles, self.shot_ui())
        await self.write(CTRL, RD | MODE_ON)
        return await self.io.read()
