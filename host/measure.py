# SPDX-License-Identifier: Apache-2.0
"""measure.py: the tile's measurements, written once for the twin and for silicon.

Each function takes a Tile (tile.py) and returns plain numbers and lists; analyse.py turns them into the figures of
docs/info.md. Nothing here knows which transport is behind the Tile.

HOW A VOLTAGE IS READ. The chip has no ADC in the usual sense: one comparator says whether its + input was above
DAC-B at the sampling instant. `threshold` finds the DAC-B code at which that answer changes, by bisection with a few
shots per code and then N shots at the two codes of the bracket. A level that sits between two codes is known to half
a code (6.4 mV at 3.3 V). A level within the comparator's noise of a code trips part of the time, and the fraction
places it inside that code: that is what the shot counter is for.
"""
from tile import PATH_BUFFER, PATH_BYPASS, PATH_OPEN, STEP_BIT

USABLE_A = range(24, 64)     # DAC-A codes inside the input range of the OTA and of the comparator (above about 1.2 V)


def _z(p):
    """Inverse of the normal distribution function (Acklam's approximation, enough for a fraction of counts)."""
    if p <= 0.0:
        return -3.0
    if p >= 1.0:
        return 3.0
    a = (-39.69683028665376, 220.9460984245205, -275.9285104469687, 138.3577518672690, -30.66479806614716, 2.506628277459239)
    b = (-54.47609879822406, 161.5858368580409, -155.6989798598866, 66.80131188771972, -13.28068155288572)
    c = (-7.784894002430293e-3, -0.3223964580411365, -2.400758277161838, -2.549732539343734, 4.374664141464968, 2.938163982698783)
    d = (7.784695709041462e-3, 0.3224671290700398, 2.445134137142996, 3.754408661907416)
    if p < 0.02425:
        q = (-2.0 * _ln(p)) ** 0.5
        return (((((c[0]*q+c[1])*q+c[2])*q+c[3])*q+c[4])*q+c[5]) / ((((d[0]*q+d[1])*q+d[2])*q+d[3])*q+1.0)
    if p > 1 - 0.02425:
        return -_z(1.0 - p)
    q = p - 0.5
    r = q * q
    return (((((a[0]*r+a[1])*r+a[2])*r+a[3])*r+a[4])*r+a[5])*q / (((((b[0]*r+b[1])*r+b[2])*r+b[3])*r+b[4])*r+1.0)


def _ln(x):
    import math
    return math.log(x)


async def ring_hz(t, trim, windows=(2, 16, 128, 1024)):
    """The ring's frequency. The 6-bit counter wraps, so each longer window is unwrapped with the shorter one's
    answer. Returns 0.0 for a setting at which the ring does not oscillate."""
    await t.setup(trim=trim)
    est = None
    for w in windows:
        c = await t.count_ring(w)
        if est is None:
            total = c
        else:
            want = est * w
            total = c + 64 * round((want - c) / 64.0)
        if total <= 0:
            return 0.0
        est = total / float(w)
    return 16.0 * est * t.io.clk_hz


async def probability(t, b, n):
    await t.setup(b=b)
    return (await t.shots(n)) / float(n)


async def threshold(t, n=32, hint=None, n_search=3, sigma_codes=0.05):
    """The level at the comparator's + input, in DAC-B codes (a float), and how it was resolved:
    'noise' (a code tripped part of the time: resolved inside the code) or 'bracket' (between two codes: +/- 0.5)."""
    st = getattr(t, 'b_step', 1)           # 1 for the 8-bit DAC-B, 4 for the 6-bit one (its two low bits do nothing)
    if st != 1:
        return await _threshold_coarse(t, st, n, hint, n_search, sigma_codes)

    async def above(b):
        return (await probability(t, b, n_search)) >= 0.5
    lo, hi = -1, 256                       # above(lo) true, above(hi) false, by convention at the ends
    if hint is not None:
        b = max(0, min(255, int(hint)))
        if await above(b):
            lo, stepw = b, 1
            while lo + stepw < 256 and await above(lo + stepw):
                lo += stepw
                stepw *= 2
            hi = min(256, lo + stepw)
        else:
            hi, stepw = b, 1
            while hi - stepw >= 0 and not await above(hi - stepw):
                hi -= stepw
                stepw *= 2
            lo = max(-1, hi - stepw)
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if await above(mid):
            lo = mid
        else:
            hi = mid
    if lo < 0:
        return 0.0, 'below'
    if hi > 255:
        return 255.0, 'above'
    p_lo = await probability(t, lo, n)
    p_hi = await probability(t, hi, n)
    if 0.0 < p_hi < 1.0:
        return hi + sigma_codes * _z(p_hi), 'noise'
    if 0.0 < p_lo < 1.0:
        return lo + sigma_codes * _z(p_lo), 'noise'
    return lo + 0.5, 'bracket'


async def _threshold_coarse(t, st, n, hint, n_search, sigma_codes):
    """threshold() on a DAC-B whose code moves in steps of `st`: the same search over the codes that exist. The
    answer is still in 8-bit code units; a level between two thresholds is known to half a step only."""
    top = 256 // st

    async def above(i):
        return (await probability(t, i * st, n_search)) >= 0.5
    lo, hi = -1, top
    if hint is not None:
        i = max(0, min(top - 1, int(hint) // st))
        if await above(i):
            lo = i
            while lo + 1 < top and await above(lo + 1):
                lo += 1
            hi = lo + 1
        else:
            hi = i
            while hi - 1 >= 0 and not await above(hi - 1):
                hi -= 1
            lo = hi - 1
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if await above(mid):
            lo = mid
        else:
            hi = mid
    if lo < 0:
        return 0.0, 'below'
    if hi >= top:
        return 255.0, 'above'
    p_lo = await probability(t, lo * st, n)
    p_hi = await probability(t, hi * st, n)
    if 0.0 < p_hi < 1.0:
        return hi * st + sigma_codes * _z(p_hi), 'noise'
    if 0.0 < p_lo < 1.0:
        return lo * st + sigma_codes * _z(p_lo), 'noise'
    return (lo + 0.5) * st, 'bracket'


async def static_level(t, a, path, n=32, hint=None):
    """The settled level for DAC-A code a through the given path, in DAC-B codes."""
    await t.setup(a=a, step=0, path=path, k=8, tap=0)
    return await threshold(t, n=n, hint=hint if hint is not None else 4 * a)


async def dac_transfer(t, codes=USABLE_A, n=16):
    """DAC-A against DAC-B with the OTA bypassed: one level per DAC-A code, in DAC-B codes."""
    out = []
    for a in codes:
        v, how = await static_level(t, a, PATH_BYPASS, n=n)
        out.append((a, v, how))
    return out


async def ota_dc(t, codes=USABLE_A, n=16):
    """The OTA as a buffer: its output level for each DAC-A code, in DAC-B codes (compare with dac_transfer)."""
    out = []
    for a in codes:
        v, how = await static_level(t, a, PATH_BUFFER, n=n)
        out.append((a, v, how))
    return out


async def step_response(t, a, step, path=PATH_BUFFER, trim=7, k_max=17, taps=(0, 1, 2, 3), n=16, k_list=None, baseline=False):
    """Equivalent-time sampling of the stage's answer to DAC-A flipping one bit.

    Returns {'points': [(k, tap, level, how)], 'before': level, 'after': level, 'a': a, 'flip': bit value}.
    The time of a point is k ring periods + tap delay-line steps (analyse.time_axis); levels are DAC-B codes.
    The clk period must exceed the longest delay asked for; shots that sample after `fire` has fallen read nothing.

    baseline=True takes the instrument's own offset out. The comparator's clock edge disturbs its two inputs by tens of
    millivolts, and not equally (DAC-B's ladder is a higher impedance than the OTA's output), and the ring's start
    disturbs the first samples: in circuit simulation the level read for a CONSTANT input moves by up to a few DAC-B
    codes with K. So the same (K, TAP) grid is first read with no step (STEP 0) at the code before the step and at the
    code after it; each point of the step capture is then corrected by the offset read at its own (K, TAP),
    interpolated between the two levels. The raw points and the two baselines are returned as well.
    """
    flip = STEP_BIT[step]
    before, _ = await static_level(t, a, path, n=n)
    after, _ = await static_level(t, a ^ flip, path, n=n)
    grid = [(k, tap) for k in (k_list if k_list is not None else range(k_max + 1)) for tap in taps]
    base = {}
    if baseline:
        for code, ref in ((a, before), (a ^ flip, after)):
            await t.setup(a=code, step=0, path=path, trim=trim)
            hint = ref
            for k, tap in grid:
                await t.setup(k=k, tap=tap)
                v, _ = await threshold(t, n=n, hint=hint)
                base.setdefault((k, tap), []).append(ref - v)      # what must be added to a reading at this (K, TAP)
                hint = v
    await t.setup(a=a, step=step, path=path, trim=trim)
    pts, raw = [], []
    hint = before
    for k, tap in grid:
        await t.setup(k=k, tap=tap)
        v, how = await threshold(t, n=n, hint=hint)
        hint = v
        raw.append((k, tap, v, how))
        if baseline:
            c0, c1 = base[(k, tap)]
            w = 0.0 if after == before else min(1.0, max(0.0, (v - before) / (after - before)))
            v = v + c0 + (c1 - c0) * w
        pts.append((k, tap, v, how))
    out = {'points': pts, 'before': before, 'after': after, 'a': a, 'flip': flip, 'trim': trim, 'path': path}
    if baseline:
        out['raw_points'] = raw
        out['baseline'] = [(k, tap, c[0], c[1]) for (k, tap), c in sorted(base.items())]
    return out


async def open_loop(t, a, n=16, span=6):
    """OTA in open loop, its inputs on DAC-A and DAC-B, the comparator on its output against DAC-A.

    Sweeps DAC-B across DAC-A's level and returns [(b, trip probability)]. The code at which the output changes
    rail is the input offset in DAC-B codes; a change of rail within one code bounds the DC gain from below."""
    await t.setup(a=a, step=0, path=PATH_OPEN, k=8, tap=0)
    out = []
    for b in range(max(0, 4 * a - span), min(255, 4 * a + span) + 1):
        out.append((b, await probability(t, b, n)))
    return out
