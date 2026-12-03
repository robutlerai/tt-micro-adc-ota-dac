# SPDX-License-Identifier: Apache-2.0
"""analyse.py: from the tile's counts to the numbers of docs/info.md. Pure Python; no chip access here."""


def lsb_b(vdd, fs=0.9842):
    """One DAC-B code in volts (8 bits on the supply; the ladder's full scale is fs x VDD x 255/256)."""
    return vdd * fs / 256.0


def tap_step(resp, period_s):
    """The delay-line step, from the response itself: over the part of a large step where the output slews, the
    level is a plane in (k, tap); the ratio of its two slopes is tap step / ring period."""
    lo = resp['before'] + 0.2 * (resp['after'] - resp['before'])
    hi = resp['before'] + 0.8 * (resp['after'] - resp['before'])
    pts = [(k, tp, v) for (k, tp, v, _) in resp['points'] if min(lo, hi) <= v <= max(lo, hi)]
    if len(pts) < 6 or len(set(p[1] for p in pts)) < 2 or len(set(p[0] for p in pts)) < 2:
        return None
    n = float(len(pts))
    mk = sum(p[0] for p in pts) / n
    mt = sum(p[1] for p in pts) / n
    mv = sum(p[2] for p in pts) / n
    skk = sum((p[0] - mk) ** 2 for p in pts)
    stt = sum((p[1] - mt) ** 2 for p in pts)
    skt = sum((p[0] - mk) * (p[1] - mt) for p in pts)
    skv = sum((p[0] - mk) * (p[2] - mv) for p in pts)
    stv = sum((p[1] - mt) * (p[2] - mv) for p in pts)
    det = skk * stt - skt * skt
    if det == 0:
        return None
    ck = (skv * stt - stv * skt) / det
    ct = (stv * skk - skv * skt) / det
    return period_s * ct / ck if ck else None


def time_axis(resp, period_s, tap_s):
    """[(t seconds, level)] sorted by time; t counts from the first sample (k = 0, tap = 0)."""
    return sorted((k * period_s + tp * tap_s, v) for (k, tp, v, _) in resp['points'])


def _cross(tv, level, rising):
    for (t0, v0), (t1, v1) in zip(tv, tv[1:]):
        if (v0 < level <= v1) if rising else (v0 > level >= v1):
            return t0 + (t1 - t0) * (level - v0) / (v1 - v0) if v1 != v0 else t0
    return None


# The earliest sample the chip can take: one ring edge, the counter's ripple, the delay line at tap 0 and the comparator,
# after the edge that steps DAC-A. From circuit simulation (typical, slow, fast corner); a board run replaces it with its own.
EARLIEST_SAMPLE_S = {'tt': 1.70e-9, 'ss': 2.73e-9, 'ff': 1.17e-9}


def metrics(resp, period_s, tap_s, vdd, settle_codes=4.0, t_first_s=EARLIEST_SAMPLE_S['tt']):
    """Rise time 10 to 90 %, slew rate, settling to `settle_codes` DAC-B codes (4 = one DAC-A code), overshoot.
    Times count from the first sample. The step itself starts `t_first_s` before it, where the output still sits at
    the level before the step: that point is added to the trace, so a crossing that falls before the first sample is
    read on the line from it (pass t_first_s=None to use the samples alone)."""
    tv = time_axis(resp, period_s, tap_s)
    v0, v1 = resp['before'], resp['after']
    if t_first_s is not None:
        tv = [(-t_first_s, v0)] + tv
    rising = v1 > v0
    d = v1 - v0
    t10 = _cross(tv, v0 + 0.1 * d, rising)
    t90 = _cross(tv, v0 + 0.9 * d, rising)
    t20 = _cross(tv, v0 + 0.2 * d, rising)
    t80 = _cross(tv, v0 + 0.8 * d, rising)
    t50 = _cross(tv, v0 + 0.5 * d, rising)
    lsb = lsb_b(vdd)
    tr = (t90 - t10) if (t10 is not None and t90 is not None) else None
    slew = (0.6 * abs(d) * lsb / (t80 - t20)) if (t20 is not None and t80 is not None and t80 > t20) else None
    last_out = None
    for t, v in tv:
        if abs(v - v1) > settle_codes:
            last_out = t
    after = [t for t, v in tv if last_out is None or t > last_out]
    settle = after[0] if after and last_out is not None else (tv[0][0] if last_out is None else None)
    peak = max(v for _, v in tv) if rising else min(v for _, v in tv)
    over = max(0.0, (peak - v1) / d if rising else (v1 - peak) / -d) * 100.0
    return {'step_V': d * lsb, 'rise_10_90_s': tr, 'slew_V_per_s': slew, 't50_s': t50, 'settle_s': settle,
            'overshoot_pct': over, 'bandwidth_Hz': (0.35 / tr) if tr else None, 'n_points': len(tv)}


def inl_dnl(transfer):
    """End-point INL and DNL of DAC-A in its own LSB, from dac_transfer (levels in DAC-B codes)."""
    codes = [a for a, _, _ in transfer]
    v = [x for _, x, _ in transfer]
    lsb = (v[-1] - v[0]) / float(codes[-1] - codes[0])
    inl = [(v[i] - v[0]) / lsb - (codes[i] - codes[0]) for i in range(len(v))]
    dnl = [(v[i + 1] - v[i]) / lsb / (codes[i + 1] - codes[i]) - 1.0 for i in range(len(v) - 1)]
    return {'lsb_in_b_codes': lsb, 'inl_max': max(abs(x) for x in inl), 'dnl_max': max(abs(x) for x in dnl), 'inl': inl, 'dnl': dnl}


def open_loop_read(sweep, vdd, swing_v=2.0):
    """Offset code and the lower bound of the DC gain from an open_loop sweep."""
    hi = [b for b, p in sweep if p >= 0.5]
    lo = [b for b, p in sweep if p < 0.5]
    if not hi or not lo:
        return None
    edge = (max(hi) + min(lo)) / 2.0
    width = max(1, min(lo) - max(hi))
    import math
    return {'flip_code': edge, 'gain_lower_bound_dB': 20.0 * math.log10(swing_v / (width * lsb_b(vdd)))}


def fit_rise(resp, period_s, tap_s):
    """Rise time of a small step from the whole trace: a single time constant fitted by least squares.

    Why not the 10 % and 90 % crossings: a small step spans a few DAC-B codes, each level is known to half a code,
    and two crossings read from such levels are mostly quantisation. Fitting v = a + b exp(-(t - t0)/tau) to every
    point averages that out. For each trial (t0, tau) the best a and b are closed form; the search is a plain grid.
    Returns {'tau_s', 'rise_10_90_s' (2.197 tau), 'bandwidth_Hz' (0.35 / rise), 'rms_codes'} or None."""
    import math
    tv = time_axis(resp, period_s, tap_s)
    if len(tv) < 12:
        return None
    best = None
    taus = [0.2e-9 * (1.08 ** i) for i in range(60)]          # 0.2 ns to 19 ns
    t0s = [(-3.5 + 0.25 * i) * 1e-9 for i in range(27)]       # the step may precede the first sample
    n = float(len(tv))
    for tau in taus:
        for t0 in t0s:
            e = [math.exp(-max(t - t0, 0.0) / tau) for t, _ in tv]
            me = sum(e) / n
            mv = sum(v for _, v in tv) / n
            see = sum((x - me) ** 2 for x in e)
            if see < 1e-12:
                continue
            b = sum((x - me) * (v - mv) for x, (_, v) in zip(e, tv)) / see
            a = mv - b * me
            err = sum((a + b * x - v) ** 2 for x, (_, v) in zip(e, tv))
            if best is None or err < best[0]:
                best = (err, tau, t0)
    err, tau, t0 = best
    return {'tau_s': tau, 't0_s': t0, 'rise_10_90_s': 2.197 * tau, 'bandwidth_Hz': 0.35 / (2.197 * tau), 'rms_codes': (err / n) ** 0.5}
