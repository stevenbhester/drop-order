#!/usr/bin/env python3
"""The coat every piece of background music wears (tools/make_tracks.py and tools/make_sunrise.py), and the
catch they all share.

WHY (Steven, 2026-11-23): "I think the music is a little too annoying. I like the music we have for Lightbox &
Robggle a lot more. Can we try to go back through and make this music a little more pleasant and in the
background? Think of like the Bojack Horseman theme influence, lo-fi beats to study to, something that gets stuck
in the back of your head. Ideally we'd keep some type of thematic beat or snare or catch or like catchy THING in
the music that's a throughput of all our music. So there's a shared theme across our music though it remains
distinct."

Measured against Lightbox's music (lightbox/music.m4a, the one he likes: 104 BPM in F, as these are) the old
tracks had more sub-bass, a good deal more 2 to 8 kHz sizzle, less warmth in the low mids, and played a few dB
louder. So:

THE COAT (coat()): the tone pulled to Lightbox's measured energy per octave (LIGHTBOX), the top rolled off
(TOP), a slow tape warble with a little flutter (wow()), a bed of soft hiss and vinyl crackle (dust()), and
everything a few dB quieter (RMS) so it sits behind the puzzle.

THE CATCH (catch_notes()): at the end of every eight bars, in every track, somebody's at the door: two knocks
on the off-beats, a doorbell "ding" on beat four and its "dong" on the next downbeat. The doorbell is A down to
F, the title street's blue and red houses (tools/make_theme.py COLOUR_NOTE), so it's the game's own two notes;
where F would rub against the chord it moves to the nearest falling third that fits. Same notes, same knock,
same place in the phrase, in every track: that's the thread through all of them.
"""
import math, random

# Energy per octave (63 Hz .. 8 kHz, in dB), measured 2026-11-23 with make_tracks.octaves(): Lightbox's music and
# Robggle's round music (robggle/web/robggle/audio/round.m4a).
LIGHTBOX = [-8.0, -8.0, -6.0, -6.0, -9.0, -14.0, -20.0, -30.0]
ROBGGLE = [-9.0, -8.0, -7.0, -7.0, -8.0, -12.0, -18.0, -25.0]
# The first pass matched Lightbox, and Steven found it "a little TOO laid back. the game has a lot of fun energy
# so somehow can we strike the balance between this and the old music and make fun energetic music that still
# works in the background? compare more to robggle than to lightbox maybe". So the target is Robggle's (brighter
# than Lightbox, still warmer than the old tracks), the top opens up, the tape and the dust go lighter, and the
# level sits half-way back.
# Then, on that: "a little more fun and chaotic". So half-way from Robggle's tone to the old tracks' (OLD: decoy
# and nobrakes as they were), the top open to 9 kHz, the tape and dust lighter again, the level a touch up, and a
# drum fill tumbling into every catch (catch_fill()).
OLD = [-7.5, -6.0, -7.5, -8.0, -9.0, -11.0, -16.0, -23.5]
TARGET = [(a + b) / 2.0 for a, b in zip(ROBGGLE, OLD)]
TOP = 9000.0            # Hz: the top rolled off above this (5200, then 7500)
RMS = -17.4             # dB: about 1 dB under the old tracks (-19.5, then -18)
WOW_CENTS = 2.5         # the tape's slow drift, about half a cycle a second (7, then 4)
FLUTTER_CENTS = 0.7     # and its fast shimmer, about six a second (1.6, then 1)
HISS_DB = -62.0         # the hiss's level, rms dBFS (-54, then -58)
CRACKLE_PER_S = 1.8     # vinyl clicks a second, each very quiet (4, then 2.5)

TAU = 2.0 * math.pi
BANDS = [63.0, 125.0, 250.0, 500.0, 1000.0, 2000.0, 4000.0, 8000.0]


def octaves(x, sr, spans):
    """Each octave's share of the energy, in dB, over the stretches `spans` (in samples). (The same measure as
    tools/make_tracks.py's, which LIGHTBOX was taken with.)"""
    e = []
    for f0 in BANDS:
        w = TAU * f0 / sr
        al = math.sin(w) / (2.0 * 1.414)
        a0 = 1.0 + al
        b0, a1, a2 = al / a0, -2.0 * math.cos(w) / a0, (1.0 - al) / a0
        tot = 0.0
        for lo, hi in spans:
            x1 = x2 = y1 = y2 = 0.0
            for v in x[lo:hi]:
                y = b0 * (v - x2) - a1 * y1 - a2 * y2
                x2, x1, y2, y1 = x1, v, y1, y
                tot += y * y
        e.append(tot)
    s = sum(e) + 1e-20
    return [10.0 * math.log10(v / s + 1e-12) for v in e]


def spans_of(n, sr):
    return [(int(n * k), min(n, int(n * k) + 6 * sr)) for k in (0.16, 0.45, 0.8)]


def wow(chans, sr):
    """Tape warble: every channel read through the same slowly wobbling delay. The wobbles go round a whole
    number of times in the loop, so the seam stays seamless."""
    n = len(chans[0])
    dur = n / sr
    fw = max(1, round(0.48 * dur)) / dur
    fw2 = max(1, round(0.17 * dur)) / dur
    ff = max(1, round(5.7 * dur)) / dur
    aw = (2.0 ** (WOW_CENTS / 1200.0) - 1.0) / (TAU * fw) * sr          # samples of delay swing
    af = (2.0 ** (FLUTTER_CENTS / 1200.0) - 1.0) / (TAU * ff) * sr
    out = []
    for x in chans:
        y = [0.0] * n
        for i in range(n):
            t = i / sr
            d = 4.0 + aw * (1.0 + 0.7 * math.sin(TAU * fw * t) + 0.3 * math.sin(TAU * fw2 * t + 1.3)) + af * (1.0 + math.sin(TAU * ff * t))
            p = i - d
            k = math.floor(p)
            f = p - k
            y[i] = x[k % n] * (1.0 - f) + x[(k + 1) % n] * f
        out.append(y)
    return out


def dust(n, sr, seed):
    """Hiss and crackle, one loop long (it wraps, so the seam is clean)."""
    rng = random.Random(seed)
    out = [0.0] * n
    # Hiss: noise between about 700 Hz and 4 kHz.
    a, b = 1.0 - math.exp(-TAU * 4000.0 / sr), 1.0 - math.exp(-TAU * 700.0 / sr)
    l1 = l2 = 0.0
    hiss = [0.0] * n
    for i in range(-2000, n):
        v = rng.uniform(-1.0, 1.0)
        l1 += a * (v - l1)
        l2 += b * (l1 - l2)
        if i >= 0:
            hiss[i] = l1 - l2
    r = math.sqrt(sum(v * v for v in hiss[::5]) / len(hiss[::5])) + 1e-12
    g = 10.0 ** (HISS_DB / 20.0) / r
    for i in range(n):
        out[i] = hiss[i] * g
    # Crackle: tiny clicks at random, now and then a bigger pop.
    k = int(CRACKLE_PER_S * n / sr)
    for _ in range(k):
        s = rng.randrange(n)
        amp = rng.uniform(0.002, 0.008) * (3.0 if rng.random() < 0.06 else 1.0) * rng.choice((-1.0, 1.0))
        tau = rng.uniform(0.00012, 0.0004) * sr
        for j in range(int(tau * 6)):
            out[(s + j) % n] += amp * math.exp(-j / tau) * (1.0 if j % 2 == 0 else -0.6)
    return out


def tone_to(chans, sr, octaves, spans, peak_eq, bands, target=None, dull=0.0, rounds=2):
    """Pulls the energy per octave toward `target` (a few dB at a time, twice round). `dull`: how much duller
    than the target the top three octaves may stay without being lifted. Returns the moves made."""
    target = TARGET if target is None else target
    moves = []
    for _ in range(rounds):
        mono = [sum(c[i] for c in chans) / len(chans) for i in range(len(chans[0]))]
        have = octaves(mono, sr, spans)
        for k in range(len(bands)):
            d = target[k] - have[k]
            if k >= 5 and d > 0.0:
                d = max(0.0, d - dull)
            db = max(-7.0, min(5.0, 0.8 * d))
            if abs(db) >= 0.5:
                for c in chans:
                    peak_eq(c, bands[k], db, 1.0)
                moves.append("%d Hz %+.1f" % (bands[k], db))
    return moves


def low_pass(chans, sr, fc, poles=2):
    a = 1.0 - math.exp(-TAU * fc / sr)
    for x in chans:
        n = len(x)
        ys = [0.0] * poles
        for i in range(n - 3000, n):                        # (run in: the loop has no start)
            v = x[i]
            for p in range(poles):
                ys[p] += a * (v - ys[p])
                v = ys[p]
        for i in range(n):
            v = x[i]
            for p in range(poles):
                ys[p] += a * (v - ys[p])
                v = ys[p]
            x[i] = v


def rms_db(x):
    s = x[::3]
    return 10.0 * math.log10(sum(v * v for v in s) / len(s) + 1e-12)


def coat(chans, sr, octaves, spans, peak_eq, bands, seed, top=TOP, dull=0.0, trim=0.0):
    """The whole coat, in place on a list of channels (one for mono, two for stereo). Returns a report."""
    moves = tone_to(chans, sr, octaves, spans, peak_eq, bands, dull=dull)
    low_pass(chans, sr, min(top, TOP), 2 if top >= TOP else 3)
    chans[:] = wow(chans, sr)
    mono = [sum(c[i] for c in chans) / len(chans) for i in range(0, len(chans[0]), 3)]
    g = 10.0 ** ((RMS + trim - 10.0 * math.log10(sum(v * v for v in mono) / len(mono) + 1e-12)) / 20.0)
    d = dust(len(chans[0]), sr, seed)
    for x in chans:
        for i in range(len(x)):
            x[i] = math.tanh(x[i] * g * 1.1) / 1.1 + d[i]
    return moves


# ------------------------------------------------------------------ the catch

# The fill into the catch: toms tumbling down the first half of the phrase's last bar (step, which tom, level),
# so every catch lands with a little crash of fun.
FILL = [(0, "T1", 0.5), (2, "T1", 0.38), (3, "T2", 0.42), (5, "T2", 0.36), (6, "T3", 0.5), (7, "T3", 0.4)]
KNOCK_STEPS = (9, 11)    # two knocks on the off 16ths before beat four
DING_STEP = 12           # beat four of the phrase's last bar
DING, DONG = 69, 65      # A4 down to F4: the title street's blue and red houses


def catch_pair(ding_pcs, dong_pcs):
    """The doorbell's two notes: A then F where they fit the chords under them, else the nearest falling third
    (major or minor) between E4 and D5 that does."""
    if DING % 12 in ding_pcs and DONG % 12 in dong_pcs:
        return DING, DONG
    best = None
    for hi in range(64, 75):
        for gap in (4, 3):
            lo = hi - gap
            if hi % 12 in ding_pcs and lo % 12 in dong_pcs:
                cost = abs(hi - DING) + abs(lo - DONG) + (0 if gap == 4 else 1)
                if best is None or cost < best[0]:
                    best = (cost, hi, lo)
    return (best[1], best[2]) if best else (DING, DONG)


def knock(sr, seed=1):
    """Knuckles on a front door: a low thud and the wood's short knock."""
    rng = random.Random(seed)
    n = int(0.12 * sr)
    out = [0.0] * n
    a, b = 1.0 - math.exp(-TAU * 2400.0 / sr), 1.0 - math.exp(-TAU * 500.0 / sr)
    l1 = l2 = 0.0
    ph = 0.0
    for i in range(n):
        t = i / sr
        ph += (165.0 + 60.0 * math.exp(-t / 0.006)) / sr
        thud = math.sin(TAU * ph) * math.exp(-t / 0.03)
        v = rng.uniform(-1.0, 1.0)
        l1 += a * (v - l1)
        l2 += b * (l1 - l2)
        wood = (l1 - l2) * math.exp(-t / 0.006) * 3.0
        out[i] = (0.75 * thud + wood) * min(1.0, t / 0.0008)
    return out


def chime(f, sr):
    """A doorbell tone: a soft struck bar, its octave, and a long ring."""
    n = int(1.6 * sr)
    out = [0.0] * n
    for i in range(n):
        t = i / sr
        a = (1.0 - math.exp(-t / 0.002)) * math.exp(-t / 0.55)
        out[i] = a * (math.sin(TAU * f * t) + 0.32 * math.sin(TAU * 2.0 * f * t) * math.exp(-t / 0.25)
                      + 0.08 * math.sin(TAU * 3.01 * f * t) * math.exp(-t / 0.08))
    return out
