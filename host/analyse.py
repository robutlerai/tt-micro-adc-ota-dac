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
# The delay line's tap step over the ring period at trim 7, from circuit simulation of the extracted layout (0.42 to 0.48 over the corners):
# used for the time axis only where a chip gives no reading of its own tap step.
TAP_OVER_PERIOD = 0.44
EARLIEST_SAMPLE_S = {'tt': 6.990e-9, 'ss': 11.332e-9, 'ff': 4.729e-9}


def metrics(resp, period_s, tap_s, vdd, settle_codes=4.0, t_first_s=EARLIEST_SAMPLE_S['tt'], fit=None):
    """Rise time 10 to 90 %, slew rate, settling to `settle_codes` DAC-B codes (4 = one DAC-A code), overshoot.
    Times count from the first sample. The step itself starts `t_first_s` before it, where the output still sits at
    the level before the step: that point is added to the trace, so a crossing that falls before the first sample is
    read on the line from it (pass t_first_s=None to use the samples alone).
    `fit` is fit_step()'s result for the same trace: the closed-loop bandwidth is then taken from it (the loop's
    unity-gain frequency and second pole fitted to the whole trace); without it the bandwidth is the tail's single
    time constant, which reads high on a two-pole loop."""
    tv = time_axis(resp, period_s, tap_s)
    v0, v1 = resp['before'], resp['after']
    if fit and fit.get('resolved') and fit.get('t_first_s') and fit['t_first_s'] > 0.0:
        t_first_s = fit['t_first_s']      # the chip's own value, read from the trace, in place of the simulated one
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
    # The 10 to 90 % rise is read only where the samples cover it: the first sample must still sit within 10 % of the step from
    # the level before it. Where the chip's earliest sample comes later than that, the crossing would be a guess on the line
    # from the step instant, so the rise is left out and the fit of the whole trace (fit_step) carries the bandwidth instead.
    first = tv[1][1] if t_first_s is not None else tv[0][1]
    covered = abs(first - v0) <= 0.1 * abs(d)
    tr = (t90 - t10) if (covered and t10 is not None and t90 is not None) else None
    # Slew rate: 20 to 80 % where the first sample is still below 20 %; otherwise from the first sample itself to 80 %.
    if abs(first - v0) <= 0.2 * abs(d):
        slew = (0.6 * abs(d) * lsb / (t80 - t20)) if (t20 is not None and t80 is not None and t80 > t20) else None
    else:
        t_s = tv[1][0] if t_first_s is not None else tv[0][0]
        slew = (abs(v0 + 0.8 * d - first) * lsb / (t80 - t_s)) if (t80 is not None and t80 > t_s and abs(first - v0) < 0.8 * abs(d)) else None
    last_out = None
    for t, v in tv:
        if abs(v - v1) > settle_codes:
            last_out = t
    after = [t for t, v in tv if last_out is None or t > last_out]
    settle = after[0] if after and last_out is not None else (tv[0][0] if last_out is None else None)
    peak = max(v for _, v in tv) if rising else min(v for _, v in tv)
    over = max(0.0, (peak - v1) / d if rising else (v1 - peak) / -d) * 100.0
    tail = tail_tau(resp, period_s, tap_s)
    out = {'step_V': d * lsb, 'rise_10_90_s': tr, 'rise_covered': covered, 'slew_V_per_s': slew, 't50_s': t50, 'settle_s': settle,
           'overshoot_pct': over, 'tail_tau_s': tail['tau_s'] if tail else None, 'tail_points': tail['n_points'] if tail else 0,
           'bandwidth_Hz': tail['bandwidth_Hz'] if tail else None, 'bandwidth_from': 'tail' if tail else None, 'n_points': len(tv)}
    if fit:
        out.update({'bandwidth_Hz': fit['bandwidth_Hz'], 'bandwidth_from': 'fit_step' if fit['bandwidth_Hz'] else None, 'gbw_Hz': fit['gbw_Hz'], 'p2_Hz': fit['p2_Hz'],
                    'fit_slew_V_per_s': fit['slew_V_per_s'], 'fit_t_first_s': fit['t_first_s'], 'fit_tap_s': fit['tap_s'], 'fit_rms_codes': fit['rms_codes']})
    return out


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


def tail_tau(resp, period_s, tap_s, lo_codes=0.75, hi_codes=6.0):
    """Closed-loop time constant from the LARGE step's linear tail.

    A large step slews first; once the remaining error is below about (slew rate x time constant) the loop is linear and the
    error decays as exp(-t / tau). The samples whose distance to the final level lies between `lo_codes` and `hi_codes`
    DAC-B codes (6 codes is about 80 mV, 0.75 code is where the level's own half-code uncertainty takes over) are on that
    tail; a straight line through ln(error) against time gives tau, and the closed-loop bandwidth is 1 / (2 pi tau). The
    start of the edge is not needed, so the chip's earliest sample does not limit it.
    Returns {'tau_s', 'bandwidth_Hz', 'n_points', 'rms_ln'} or None when fewer than four samples lie on the tail."""
    import math
    tv = time_axis(resp, period_s, tap_s)
    v1 = resp['after']
    pts = [(t, math.log(abs(v - v1))) for t, v in tv if lo_codes <= abs(v - v1) <= hi_codes]
    # only the first run of the decay: later samples inside the band after the level has settled are noise, not tail
    if len(pts) < 4:
        return None
    n = float(len(pts))
    mt = sum(t for t, _ in pts) / n
    my = sum(y for _, y in pts) / n
    stt = sum((t - mt) ** 2 for t, _ in pts)
    if stt <= 0.0:
        return None
    slope = sum((t - mt) * (y - my) for t, y in pts) / stt
    if slope >= 0.0:
        return None
    tau = -1.0 / slope
    rms = (sum((my + slope * (t - mt) - y) ** 2 for t, y in pts) / n) ** 0.5
    return {'tau_s': tau, 'bandwidth_Hz': 1.0 / (2.0 * math.pi * tau), 'n_points': int(n), 'rms_ln': rms}


def closed_loop_bandwidth(gbw_hz, p2_hz):
    """-3 dB frequency of a unity-gain loop with unity-gain frequency `gbw_hz` and a second pole at `p2_hz`:
    H(f) = 1 / (1 + j f/gbw - f^2/(gbw p2))."""
    a = gbw_hz * p2_hz
    # (1 - x/a)^2 + x/gbw^2 = 2 with x = f^2
    qa, qb, qc = 1.0 / (a * a), 1.0 / (gbw_hz * gbw_hz) - 2.0 / a, -1.0
    x = (-qb + (qb * qb - 4.0 * qa * qc) ** 0.5) / (2.0 * qa)
    return x ** 0.5


def _loop_trace(d_codes, slew, w, p2, t_end, dt, tau_dac=0.6):
    """The stage's answer to a step of d_codes (DAC-B codes), every dt ns from the step: an integrator of unity-gain
    frequency w (rad/ns) limited to `slew` (codes/ns), followed by a pole p2 (rad/ns); the DAC's own edge has one
    time constant tau_dac (ns; 0.6 ns in circuit simulation of the extracted layout). The same three terms as the tile's behavioural model."""
    import math
    n = int(t_end / dt) + 3
    x = y = 0.0
    out = [0.0] * n
    k = math.exp(-dt / tau_dac)
    g = 1.0
    sgn = 1.0 if d_codes >= 0 else -1.0
    dm = abs(d_codes)
    for i in range(n):
        out[i] = sgn * y
        g *= k
        dx = w * (dm * (1.0 - g) - y)
        if dx > slew:
            dx = slew
        elif dx < -slew:
            dx = -slew
        x += dx * dt
        y += p2 * (x - y) * dt
    return out


def fit_step(resp, period_s, vdd, tap_s=None, dt_ns=0.04, half_code=0.5):
    """Slew rate, unity-gain frequency and second pole of the loop, fitted to EVERY sample of a large step.

    A large step first slews and then settles as a two-pole loop. A straight line through the logarithm of the tail
    (tail_tau) reads the bandwidth high, because that tail is not one exponential. Here the whole trace is fitted with
    the model the tile's twin uses: v(t) = before + response(slew, gbw, p2) at t = t_first + k x period + tap x tap_step.

    `resp` and `period_s` may be lists: the same step taken at several ring trims. Each trim has its own period, so
    the traces sample the edge at different instants; they share every fitted value and together they place the edge
    several times finer than one trace does. That matters because a level is known to one DAC-B code only.

    Free parameters: slew, gbw, p2, t_first (the step precedes the first sample by it), the two end levels inside
    their own code, and, when `tap_s` is None, the delay-line step itself (needed where the first sample comes after
    the slewing part, so tap_step() has no slope to read). A level read as a bracket lies anywhere inside its code:
    only the misfit beyond `half_code` counts. The search is a simplex (Nelder-Mead) from a few starting points, in
    plain Python.

    Returns {'slew_V_per_s' (None where no sample lies in the slewing part), 'gbw_Hz', 'p2_Hz', 'bandwidth_Hz'
    (closed loop, -3 dB), 't_first_s', 'tap_s', 'rms_codes', 'n_points'} or None with fewer than 12 samples."""
    import math
    resps = resp if isinstance(resp, (list, tuple)) else [resp]
    pers = [p * 1e9 for p in (period_s if isinstance(period_s, (list, tuple)) else [period_s])]
    v0, v1 = resps[0]['before'], resps[0]['after']
    d = v1 - v0
    pts = [(k * per, tp, v) for r, per in zip(resps, pers) for (k, tp, v, _) in r['points']]
    if len(pts) < 12:
        return None
    tmax = max(p[0] for p in pts)
    per0 = pers[0]
    fit_tap = tap_s is None
    tap0 = per0 / 3.0 if fit_tap else tap_s * 1e9
    hw = half_code

    def cost(q):
        ls, lw, lp, tf, o0, o1 = q[:6]
        tap = q[6] if len(q) > 6 else tap0
        if not (-1.0 < tf < 25.0) or not (0.05 * per0 < tap < 0.8 * per0) or not (-3.0 < lw < 1.5) or not (-3.0 < lp < 3.0) or not (-1.0 < ls < 5.0):
            return 1e18
        if abs(o0) > hw + 0.1 or abs(o1) > hw + 0.1:
            return 1e18
        slew, w, p2 = math.exp(ls), math.exp(lw), math.exp(lp)
        if p2 * dt_ns > 0.5:
            return 1e18
        tr = _loop_trace(d + o1 - o0, slew, w, p2, tf + tmax + 3.0 * tap + 1.0, dt_ns)
        e = 0.0
        for tk, tp, v in pts:
            u = (tf + tk + tp * tap) / dt_ns
            if u < 0.0:
                m = 0.0
            else:
                i = int(u)
                f = u - i
                m = tr[i] + f * (tr[i + 1] - tr[i])
            r = v0 + o0 + m - v
            if hw > 0.0:
                a2 = abs(r) - hw
                e += (a2 * a2 if a2 > 0.0 else 0.0) + 0.01 * r * r
            else:
                e += r * r
        return e

    def simplex(q0, steps, iters=260):
        n = len(q0)
        S = [list(q0)] + [[q0[j] + (steps[j] if j == i else 0.0) for j in range(n)] for i in range(n)]
        F = [cost(q) for q in S]
        for _ in range(iters):
            o = sorted(range(n + 1), key=lambda i: F[i])
            S = [S[i] for i in o]
            F = [F[i] for i in o]
            c = [sum(S[i][j] for i in range(n)) / n for j in range(n)]
            r = [c[j] + (c[j] - S[n][j]) for j in range(n)]
            fr = cost(r)
            if fr < F[0]:
                e = [c[j] + 2.0 * (c[j] - S[n][j]) for j in range(n)]
                fe = cost(e)
                S[n], F[n] = (e, fe) if fe < fr else (r, fr)
            elif fr < F[n - 1]:
                S[n], F[n] = r, fr
            else:
                k2 = [c[j] + 0.5 * (S[n][j] - c[j]) for j in range(n)]
                fk = cost(k2)
                if fk < F[n]:
                    S[n], F[n] = k2, fk
                else:
                    S = [S[0]] + [[S[0][j] + 0.5 * (S[i][j] - S[0][j]) for j in range(n)] for i in range(1, n + 1)]
                    F = [F[0]] + [cost(q) for q in S[1:]]
        i = min(range(n + 1), key=lambda i: F[i])
        return F[i], S[i]

    lsb = lsb_b(vdd)
    best = None
    for s_v_us in (30.0, 60.0):
        for gbw_mhz in (30.0, 60.0, 110.0):
            for tf0 in (2.0, 6.0):
                q0 = [math.log(s_v_us * 1e-3 / lsb), math.log(2 * math.pi * gbw_mhz * 1e-3), math.log(2 * math.pi * 2.5 * gbw_mhz * 1e-3), tf0, 0.0, 0.0]
                st = [0.3, 0.3, 0.4, 1.0, 0.2, 0.2]
                if fit_tap:
                    q0.append(tap0)
                    st.append(0.15 * per0)
                f, q = simplex(q0, st)
                if best is None or f < best[0]:
                    best = (f, q)
    f, q = simplex(best[1], [0.05, 0.05, 0.1, 0.2, 0.05, 0.05] + ([0.03 * per0] if fit_tap else []))
    if f > best[0]:
        f, q = best
    slew, w, p2 = math.exp(q[0]), math.exp(q[1]), math.exp(q[2])
    tap = q[6] if fit_tap else tap0
    gbw = w / (2 * math.pi) * 1e9
    p2f = p2 / (2 * math.pi) * 1e9
    # What the trace can carry depends on where its first sample falls. The slew rate is read only where a sample lies in the slewing
    # part (the first sample below 80 % of the step). The loop's bandwidth and, when it is fitted, the tap step need a tail to fit:
    # `resolved` is False when less than 20 % of the step is left at the first sample (a slow chip, whose earliest sample comes after
    # the edge), and the bandwidth and the fitted tap step are then None rather than a number that means nothing.
    first = min(v for _, _, v in pts) if d > 0 else max(v for _, _, v in pts)
    seen = abs(first - v0) < 0.8 * abs(d)
    resolved = abs(v1 - first) >= 0.2 * abs(d)
    return {'resolved': resolved, 'left_at_first_sample': abs(v1 - first) / abs(d) if d else 0.0,
            'slew_V_per_s': slew * lsb * 1e9 if seen else None, 'slew_fit_V_per_s': slew * lsb * 1e9, 'gbw_Hz': gbw if resolved else None, 'p2_Hz': p2f if resolved else None,
            'bandwidth_Hz': closed_loop_bandwidth(gbw, p2f) if resolved else None,
            't_first_s': q[3] * 1e-9, 'tap_s': (tap * 1e-9) if (resolved or not fit_tap) else None, 'rms_codes': (f / len(pts)) ** 0.5, 'n_points': len(pts)}
