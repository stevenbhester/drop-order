#!/usr/bin/env python3
"""RETIRED 2026-11-24: tools/make_bgm.py writes audio/music/<name>.wav now (Steven asked for music built on the title theme's
hook). This is kept for its instruments and helpers; running it would overwrite the new music.

Composes and renders the background music for each kind of puzzle: audio/music/<name>.wav, one seamless
loop each (scripts/music.gd plays them; scripts/main.gd picks which).

    python3 tools/make_tracks.py                 # all of them, a few at a time, with checks
    python3 tools/make_tracks.py melter knot     # just these
    python3 tools/make_tracks.py --medley        # build/music_medley.m4a: a stretch of each, blended as the game does

then `godot --headless --import`.

ONE GRID
Every track is 104 BPM, 4/4, 32 bars, in F major (the Baron's is its relative, D minor), with the same swing as
tools/make_sunrise.py's (which is 104 too). That is what lets the game start one track at the bar and beat the
last one had reached and fade between them: nothing drifts, and no two keys rub. Don't change the tempo, the
swing or the bar count of one without the rest.

WHAT EACH IS ABOUT
The brief for each is design/music_prompts.md's line for it (written as prompts for a music generator; kept as
the briefs). Each ties to its puzzle by one idea: twodoor is a call and response, twin a duet in thirds that
then mirrors itself, decoy's phrases set off one way and swerve, longcon's bass figure never changes while a
layer arrives every four bars, melter's arpeggio is five steps long so it slips against the bar, knot is three
against four, restock keeps stopping and refilling, sorter rolls triplets over the four, park states its tune,
sets it down and comes back for it, and so on.

They are background music: mono (a phone's speaker is, and it halves the file), soft, the lead never far above
the band, and measured against audio/sunrise.wav for level and for energy per octave (see check()).
"""
import array, json, math, os, struct, subprocess, sys, wave

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_theme as mt
import lofi

mt.setup(bpm=104, bars=32, sr=24000, swing=0.14)
TAU = mt.TAU
midi, hz = mt.midi, mt.hz
mt.SEMI.update({"Db": 1, "Ab": 8, "Eb": 3})
OUT = os.path.join(mt.ROOT, "audio", "music")
ORDER = ["intro", "practice", "breather", "twodoor", "twin", "decoy", "longcon", "melter", "gauntlet", "knot",
         "restock", "sorter", "park", "hoard", "boss", "daily", "speedrun", "fog", "melt", "fuel", "nobrakes", "mega"]


# ------------------------------------------------------------------ harmony

QUAL = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11),
        "maj9": (0, 4, 7, 11, 14), "m9": (0, 3, 7, 10, 14), "6": (0, 4, 7, 9), "69": (0, 4, 7, 9, 14),
        "add9": (0, 4, 7, 14), "sus": (0, 5, 7, 10), "m6": (0, 3, 7, 9), "dim": (0, 3, 6),
        "maj7#11": (0, 4, 7, 11, 18)}


def parse(ch):
    root = ch[:2] if len(ch) > 1 and ch[1] in "b#" else ch[:1]
    return mt.SEMI[root], QUAL[ch[len(root):]]


def pcs(ch):
    r, q = parse(ch)
    return [(r + x) % 12 for x in q]


def place(pc, lo):
    """The note of pitch class `pc` in the octave from `lo` up."""
    return lo + (pc - lo) % 12


def voicing(ch, lo=57, n=4):
    """A close voicing in one fixed octave (so chord to chord the voices barely move), without the root when
    the chord has four notes or more: the bass has that."""
    r, q = parse(ch)
    q = [x for x in q if x <= 14]                       # (a #11 is for the top line, not the middle of a chord)
    tones = q[1:] if len(q) >= 4 else q
    return sorted(place((r + x) % 12, lo) for x in tones)[:n]


def arp_notes(ch, lo=62):
    """Four notes of the chord, low to high, for a picked figure."""
    r, q = parse(ch)
    notes = sorted(set(place((r + x) % 12, lo) for x in q if x <= 14))
    while len(notes) < 4:
        notes.append(notes[len(notes) - 3] + 12)
    return notes[:4] if len(notes) == 4 else [notes[0], notes[1], notes[-2], notes[-1]]


def pad_notes(ch):
    r, q = parse(ch)
    root = place(r, 46)
    return [root, root + q[2], place((r + q[1]) % 12, 60)]


def bass_root(ch):
    return place(parse(ch)[0], 31)


# ------------------------------------------------------------------ more instruments
# (make_theme.py has the band; these are the ones only the puzzle tracks need. All soft at the front.)

def flute(f, dur, vib=0.004):
    """Whistled, near enough: a sine with a little second harmonic, a breath at the front, slow vibrato."""
    SR = mt.SR
    n = int((dur + 0.07) * SR)
    out = [0.0] * n
    ph = 0.0
    rnd = mt.RNG.uniform
    for i in range(n):
        t = i / SR
        ph += f * (1.0 + vib * math.sin(TAU * 5.0 * t) * min(1.0, t / 0.3)) / SR
        x = TAU * ph
        e = min(1.0, t / 0.05) * (0.8 + 0.2 * math.exp(-t / 0.25))
        if t > dur:
            e *= max(0.0, 1.0 - (t - dur) / 0.07)
        out[i] = (math.sin(x) + 0.2 * math.sin(2.0 * x) + 0.05 * math.sin(3.0 * x) + 0.05 * rnd(-1.0, 1.0) * math.exp(-t / 0.06)) * e
    return out


def vibes(f, ring=1.3):
    SR = mt.SR
    n = int(ring * SR)
    out = [0.0] * n
    fade = int(0.05 * SR)
    for i in range(n):
        t = i / SR
        x = TAU * f * t
        y = math.sin(x) + 0.22 * math.sin(4.0 * x) * math.exp(-t / 0.09) + 0.05 * math.sin(10.0 * x) * math.exp(-t / 0.02)
        e = (1.0 - math.exp(-t / 0.002)) * math.exp(-t / 0.42) * (1.0 + 0.14 * math.sin(TAU * 4.6 * t))
        out[i] = y * e * (min(1.0, (n - i) / fade))
    return out


def marimba(f):
    SR = mt.SR
    n = int(0.5 * SR)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        x = TAU * f * t
        out[i] = (math.sin(x) + 0.3 * math.sin(4.0 * x) * math.exp(-t / 0.03) + 0.08 * math.sin(9.2 * x) * math.exp(-t / 0.012)) \
            * (1.0 - math.exp(-t / 0.0015)) * math.exp(-t / 0.11)
    return out


def bell(f):
    """A little shop bell (or a far-off glint): a few partials that don't quite line up."""
    SR = mt.SR
    n = int(0.9 * SR)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        x = TAU * f * t
        out[i] = (math.sin(x) * math.exp(-t / 0.22) + 0.5 * math.sin(2.76 * x) * math.exp(-t / 0.12) + 0.25 * math.sin(5.4 * x) * math.exp(-t / 0.05)) \
            * (1.0 - math.exp(-t / 0.001))
    return out


def steel(f, dur, droop=0.0):
    """A steel pan, more or less. `droop` lets the note sag that many semitones as it rings: melting."""
    SR = mt.SR
    n = int(max(dur + 0.25, 0.5) * SR)
    out = [0.0] * n
    ph = 0.0
    fade = int(0.05 * SR)
    for i in range(n):
        t = i / SR
        ff = f * (1.0 + 0.012 * math.exp(-t / 0.02))
        if droop and t > 0.12:
            ff *= 2.0 ** (-droop * min(1.0, (t - 0.12) / 0.6) ** 1.5 / 12.0)
        ph += ff / SR
        x = TAU * ph
        y = math.sin(x) + 0.5 * math.sin(2.0 * x) * math.exp(-t / 0.25) + 0.22 * math.sin(3.0 * x) * math.exp(-t / 0.1)
        out[i] = y * (1.0 - math.exp(-t / 0.002)) * math.exp(-t / 0.33) * min(1.0, (n - i) / fade)
    return out


def organ(f, dur):
    """A soft organ: three drawbars and a slow wobble."""
    SR = mt.SR
    n = int((dur + 0.06) * SR)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        x = TAU * f * t
        e = min(1.0, t / 0.012)
        if t > dur:
            e *= max(0.0, 1.0 - (t - dur) / 0.06)
        out[i] = (math.sin(x) + 0.55 * math.sin(2.0 * x) + 0.3 * math.sin(3.0 * x) + 0.12 * math.sin(4.0 * x)) * e * (1.0 + 0.1 * math.sin(TAU * 5.6 * t))
    return out


def slide(f_from, f, dur):
    """A slide guitar: it arrives at each note from the last one, and wavers once it's there."""
    SR = mt.SR
    n = int((dur + 0.25) * SR)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SR
        ff = (f + (f_from - f) * math.exp(-t / 0.07)) * (1.0 + 0.005 * math.sin(TAU * 4.7 * t) * min(1.0, t / 0.4))
        ph += ff / SR
        x = TAU * ph
        e = min(1.0, t / 0.03) * (0.45 + 0.55 * math.exp(-t / 1.1))
        if t > dur:
            e *= max(0.0, 1.0 - (t - dur) / 0.25)
        out[i] = (math.sin(x) + 0.45 * math.sin(2.0 * x) + 0.25 * math.sin(3.0 * x) + 0.1 * math.sin(4.0 * x) + 0.05 * math.sin(5.0 * x)) * e
    return out


def wobbly(f, dur, ph0=0.0):
    """An electric piano on a tired tape: two of it, a few cents apart, the pitch drifting slowly."""
    SR = mt.SR
    n = int((dur + 0.3) * SR)
    out = [0.0] * n
    p1 = p2 = 0.0
    for i in range(n):
        t = i / SR
        w = 1.0 + 0.0045 * math.sin(TAU * 0.55 * t + ph0)
        p1 += f * w * 0.9975 / SR
        p2 += f * w * 1.0025 / SR
        a, b = TAU * p1, TAU * p2
        e = min(1.0, t / 0.006) * (0.25 + 0.75 * math.exp(-t / 1.0))
        if t > dur:
            e *= max(0.0, 1.0 - (t - dur) / 0.3)
        bend = 0.7 * math.exp(-t / 0.25)
        out[i] = 0.5 * (math.sin(a + bend * math.sin(a)) + math.sin(b + bend * math.sin(b))) * e
    return out


def sax_note(f, dur):
    return mt.horn(f, dur, "saw", fc_hi=2600.0, fc_lo=1500.0, fdec=0.12, att=0.035, rel=0.09, vib=0.007 if dur > 0.5 else 0.0, scoop=-0.8, sus=0.85)


def low_brass(f, dur):
    return mt.horn(f, dur, "saw", fc_hi=1700.0, fc_lo=850.0, fdec=0.12, att=0.03, rel=0.08, scoop=-0.4, sus=0.85)


def bassoon(f, dur):
    return mt.horn(f, dur, "square", fc_hi=min(2400.0, f * 12.0), fc_lo=min(1400.0, f * 7.0), fdec=0.1, att=0.015, rel=0.04, sus=0.85)


INST = {
    "nylon": lambda f, d, x: mt.pluck(f, 1.1, 0.9965, 0.55),
    "pizz": lambda f, d, x: mt.pluck(f, 0.3, 0.986, 0.45),
    "mute_gtr": lambda f, d, x: mt.pluck(f, 0.2, 0.975, 0.7),
    "banjo": lambda f, d, x: mt.pluck(f, 0.45, 0.992, 0.85),
    "kalimba": lambda f, d, x: mt.boop(f, 0.18),
    "marimba": lambda f, d, x: marimba(f),
    "vibes": lambda f, d, x: vibes(f),
    "bell": lambda f, d, x: bell(f),
    "steel": lambda f, d, x: steel(f, d, x or 0.0),
    "rhodes": lambda f, d, x: mt.rhodes(f, d),
    "wobbly": lambda f, d, x: wobbly(f, d, x or 0.0),
    "flute": lambda f, d, x: flute(f, d * 0.93),
    "clarinet": lambda f, d, x: mt.clarinet(f, d * 0.92, 0.006 if d > 0.5 else 0.0),
    "muted": lambda f, d, x: mt.muted(f, d * (0.6 if x == "short" else 0.9), 0.006 if d > 0.5 else 0.0),
    "sax": lambda f, d, x: sax_note(f, d * 0.95),
    "lowbrass": lambda f, d, x: low_brass(f, d * 0.93),
    "bassoon": lambda f, d, x: bassoon(f, d * (0.55 if x == "short" else 0.9)),
    "organ": lambda f, d, x: organ(f, d * 0.92),
    "chick": lambda f, d, x: mt.chick(f),
    "upright": lambda f, d, x: mt.bass_note(f, d * 0.9),
}
# A note's level by instrument (tools/make_sunrise.py's, where it has the instrument; the rest set beside them).
# (2026-11-23, the lo-fi pass, tools/lofi.py: the bright and the novelty voices brought down, so the
# warm ones carry each track: banjo, steel, bell, the wobbly lead, organ, guitar chops, kalimba, marimba,
# muted trumpet and flute.)
# (Then, on "a little TOO laid back", half-way back to the old levels.)
# (And on "a little more fun and chaotic", nearly all the way back: the coat keeps them from going shrill.)
G = {"nylon": 0.8, "pizz": 0.75, "mute_gtr": 0.6, "banjo": 0.46, "kalimba": 0.21, "marimba": 0.19, "vibes": 0.16,
     "bell": 0.042, "steel": 0.15, "rhodes": 0.085, "wobbly": 0.095, "flute": 0.115, "clarinet": 0.11, "muted": 0.21,
     "sax": 0.24, "lowbrass": 0.24, "bassoon": 0.15, "organ": 0.038, "chick": 0.12, "upright": 0.34, "glide": 0.3,
     "slide": 0.085}
# Each part, under the rest (the lo-fi pass): the tune and its harmony a step back into the band, the bright
# drums (hats, shakers, brushes' tail, snaps, claps) well back. Drum sounds not listed play as written.
PART_TRIM = {"lead": 0.93, "harmony": 0.9}
KIT_TRIM = {"HH": 0.88, "SH": 0.9, "SG": 0.9, "BT": 0.9, "BR": 0.95, "SN": 0.95, "C": 0.92}

_kit = {}


def kit():
    """The drums: all soft. Made once (they use the shared noise source)."""
    if not _kit:
        SR = mt.SR
        _kit.update({
            "K": mt.soft_kick(), "SN": mt.snap(), "SH": mt.shaker(), "SG": mt.shaker(0.5), "C": mt.clap(),
            "BR": mt.noise_band(int(0.16 * SR), 1800.0, 6500.0, lambda t: min(1.0, t / 0.035) * math.exp(-t / 0.05)),
            "BT": mt.noise_band(int(0.05 * SR), 2500.0, 7000.0, lambda t: math.exp(-t / 0.012)),
            "HH": mt.noise_band(int(0.04 * SR), 5500.0, 10500.0, lambda t: math.exp(-t / 0.009)),
            "RIM": mt.tok(880.0), "TICK": [v * math.exp(-(i / SR) / 0.008) for i, v in enumerate(mt.tok(1650.0))],
            "TOCK": [v * math.exp(-(i / SR) / 0.008) for i, v in enumerate(mt.tok(1240.0))],
            "T1": mt.tom(147.0), "T2": mt.tom(110.0), "T3": mt.tom(82.0),
        })
        n = int(0.22 * SR)
        click = mt.noise_band(n, 700.0, 3000.0, lambda t: math.exp(-t / 0.004))
        _kit["CLANK"] = [click[i] + 0.35 * (math.sin(TAU * 523.0 * i / SR) + 0.6 * math.sin(TAU * 1187.0 * i / SR) + 0.4 * math.sin(TAU * 1733.0 * i / SR))
                         * math.exp(-(i / SR) / 0.05) for i in range(n)]
    return _kit


# ------------------------------------------------------------------ a song

def at(bar, step):
    """Seconds to `step` (16ths; may be a fraction) of `bar`. Whole odd 16ths swing, as in the other tunes."""
    late = mt.SWING if (step == int(step) and int(step) % 2) else 0.0
    return (bar * 16 + step + late) * mt.STEP


def bars_of(text):
    out = []
    for line in text.strip().splitlines():
        bar = [(t.split(":")[0], int(t.split(":")[1])) for t in line.split()]
        assert sum(n for _, n in bar) == 16, "a bar of %d sixteenths: %s" % (sum(n for _, n in bar), line)
        out.append(bar)
    return out


def mixin(dst, src, s, g):
    n, N = len(src), len(dst)
    if s + n <= N:
        dst[s:s + n] = array.array("d", [a + v * g for a, v in zip(dst[s:s + n], src)])
    else:
        k = N - s
        dst[s:] = array.array("d", [a + v * g for a, v in zip(dst[s:], src[:k])])
        dst[:n - k] = array.array("d", [a + v * g for a, v in zip(dst[:n - k], src[k:])])


FIG = {
    "hold": [(0, "R", 6), (10, "8", 2)],
    "long": [(0, "R", 12)],
    "two": [(0, "R", 6), (8, "5", 6)],
    "walk": [(0, "R", 4), (4, "3", 4), (8, "5", 4), (12, "L", 4)],
    "332": [(0, "R", 5), (6, "R", 2), (8, "5", 4), (12, "8", 3)],
    "pulse": [(s, "R" if s % 8 else "R", 2) for s in range(0, 16, 2)],
}


# Every bass part, against the levels written in the tracks (which had the bass at half of everything played;
# in sunrise it's a fifth).
BASS_TRIM = 0.72


class Song:
    def __init__(self, name, chords, room=0.5, trim=0.0, top=9500.0, dull=0.0):
        self.name = name
        self.ch = chords.split()
        assert len(self.ch) == mt.BARS, "%s: %d bars of chords" % (name, len(self.ch))
        self.buf = array.array("d", bytes(8 * mt.N))
        self.send = array.array("d", bytes(8 * mt.N))
        self.cache = {}
        self.energy = {}
        self.prev_bass = None
        self.prev_slide = None
        self.odd = []
        self.room, self.trim, self.top, self.dull = room, trim, top, dull

    def chord(self, bar, step=0):
        c = self.ch[bar % mt.BARS].split("|")
        return c[0] if len(c) == 1 or step < 8 else c[1]

    def split(self, bar):
        return "|" in self.ch[bar % mt.BARS]

    def get(self, key, make):
        if key not in self.cache:
            buf = make()
            self.cache[key] = (buf, sum(v * v for v in buf))
        return self.cache[key]

    def add(self, item, t, gain, part="", wet=0.0):
        buf, e = item
        if part == "bass":
            gain *= BASS_TRIM
        gain *= PART_TRIM.get(part, 1.0)
        s = int(round(t * mt.SR)) % mt.N
        mixin(self.buf, buf, s, gain)
        if wet:
            mixin(self.send, buf, s, gain * wet)
        self.energy[part] = self.energy.get(part, 0.0) + e * gain * gain

    def voice(self, inst, m, ln, extra=None):
        return self.get((inst, m, ln, extra), lambda: INST[inst](hz(m), ln * mt.STEP, extra))

    def note(self, inst, m, ln, bar, step, g=None, part="lead", wet=0.25, late=0.0, extra=None):
        self.add(self.voice(inst, m, ln, extra), at(bar, step) + late, G[inst] if g is None else g, part, wet)

    def hit(self, sound, bar, step, g, part="drums", wet=0.04):
        g *= KIT_TRIM.get(sound, 1.0)
        self.add(self.get(("kit", sound), lambda: kit()[sound]), at(bar, step), g, part, wet)

    def pat(self, sound, bars, steps, g, acc=None, part="drums", wet=0.04):
        for bar in bars:
            for s in steps:
                self.hit(sound, bar, s, g * (acc.get(s, 1.0) if acc else 1.0), part, wet)

    def pad(self, bars, fc=1100.0, g=0.09, wet=0.1):
        for bar in bars:
            for step, ln in (((0, 8), (8, 8)) if self.split(bar) else ((0, 16),)):
                for m in pad_notes(self.chord(bar, step)):
                    self.add(self.get(("pad", m, ln, fc), lambda: mt.pad(hz(m), ln * mt.STEP, fc)), at(bar, step) - 0.2, g, "pad", wet)

    def comp(self, bars, inst="rhodes", hits=((0, 9), (14, 2)), g=None, lo=57, n=4, roll=0.014, wet=0.15, part="keys", extra=None):
        g = G[inst] if g is None else g
        for bar in bars:
            hh = list(hits)
            if self.split(bar):
                hh = [(s, min(ln, 8 - s) if s < 8 else ln) for s, ln in hh]
                if not any(s == 8 for s, _ in hh):
                    hh.append((8, 6))
            for step, ln in hh:
                for j, m in enumerate(voicing(self.chord(bar, step), lo, n)):
                    self.add(self.voice(inst, m, ln, extra), at(bar, step) + roll * j, g * (0.6 if ln <= 2 else 1.0), part, wet)

    def arp(self, bars, inst="nylon", steps=(0, 3, 6, 8, 11, 14), order=(0, 1, 2, 3, 2, 1), g=None, lo=62, echo=0.36,
            acc=(0, 3), wet=0.2, part="arp", shift=0):
        g = G[inst] if g is None else g
        for bar in bars:
            for k, s in enumerate(steps):
                notes = arp_notes(self.chord(bar, s), lo)
                v = self.voice(inst, notes[order[k % len(order)]] + shift, 4)
                loud = g * (1.0 if k in acc else 0.8)
                self.add(v, at(bar, s), loud, part, wet)
                if echo:
                    self.add(v, at(bar, s) + 3 * mt.STEP, loud * echo, part, wet)

    def degree(self, bar, step, deg):
        ch = self.chord(bar, step)
        r = bass_root(ch)
        q = parse(ch)[1]
        if deg == "R":
            return r
        if deg == "3":
            return r + q[1]
        if deg == "5":
            return r + q[2]
        if deg == "8":
            return r + 12
        if deg == "L":
            nxt = bass_root(self.chord(bar + 1, 0))
            return r + 7 if nxt == r else mt.neighbour(nxt, -1 if nxt > r else 1)
        return r + int(deg)

    def bass(self, bars, fig="hold", inst="glide", g=None, until=16):
        g = G[inst] if g is None else g
        for bar in bars:
            f = FIG[fig] if isinstance(fig, str) else fig
            if self.split(bar):                         # (two chords in the bar: the second's root on three)
                if fig == "walk":
                    f = [(0, "R", 4), (4, "5", 4), (8, "R", 4), (12, "L", 4)]
                elif any(e[0] == 8 for e in f):
                    f = [(s, "R" if s == 8 else d, ln) for s, d, ln in f]
                else:
                    f = sorted([e for e in f if not 8 < e[0] < 13] + [(8, "R", 5)])
            for step, deg, ln in f:
                if step >= until:
                    continue
                m = self.degree(bar, step, deg)
                if inst == "glide":
                    p = m if self.prev_bass is None else self.prev_bass
                    item = self.get(("gb", p, m, ln), lambda: mt.glide_bass(hz(p), hz(m), ln * mt.STEP))
                else:
                    item = self.voice(inst, m, ln)
                self.add(item, at(bar, step), g * (0.65 if deg == "8" and inst == "glide" else 1.0), "bass")
                self.prev_bass = m

    def lead(self, start, text, inst, g=None, shift=0, wet=0.25, harm=None, harm_any=False, part="lead", late=0.0, extra=None, only=None):
        """A tune, a bar a line from bar `start`. `harm` = (instrument, level): the same a third below, where
        that's in the chord (or everywhere, `harm_any`). `only` picks which bars of it play."""
        for i, notes in enumerate(bars_of(text)):
            bar, step = start + i, 0
            for name, ln in notes:
                if name != "r" and (only is None or i in only):
                    m = midi(name) + shift
                    x = extra(ln) if callable(extra) else extra
                    self.note(inst, m, ln, bar, step, g, part, wet, late, x)
                    if ln >= 4 and m % 12 not in pcs(self.chord(bar, step)):
                        self.odd.append("%s bar %d step %d: %s over %s" % (inst, bar + 1, step, name, self.chord(bar, step)))
                    if harm:
                        low = mt.third_below(m)
                        if low is not None and (harm_any or low % 12 in pcs(self.chord(bar, step))):
                            self.note(harm[0], low, ln, bar, step, harm[1], "harmony", wet, late)
                step += ln

    def catch(self):
        """The catch every track shares (tools/lofi.py): at the end of each eight bars, two knocks at the door,
        then the doorbell, ding on beat four and dong on the next downbeat."""
        for k in range(mt.BARS // 8):
            bar = 8 * k + 7
            for st, tom, g in lofi.FILL:
                self.hit(tom, bar, st, g, "catch", 0.15)
            for j, st in enumerate(lofi.KNOCK_STEPS):
                self.add(self.get(("knock", j), lambda: lofi.knock(mt.SR, j + 1)), at(bar, st), 0.3 - 0.04 * j, "catch", 0.12)
            hi, lo = lofi.catch_pair(pcs(self.chord(bar, lofi.DING_STEP)), pcs(self.chord(bar + 1, 0)))
            for m, t in ((hi, at(bar, lofi.DING_STEP)), (lo, at(bar + 1, 0))):
                v = self.get(("chime", m), lambda: lofi.chime(hz(m), mt.SR))
                self.add(v, t, 0.15, "catch", 0.35)
                self.add(v, t + 6 * mt.STEP, 0.045, "catch", 0.5)          # (its echo, a dotted 8th... and one more)

    def slide_lead(self, start, text, g=None, shift=0, wet=0.3):
        g = G["slide"] if g is None else g
        for i, notes in enumerate(bars_of(text)):
            bar, step = start + i, 0
            for name, ln in notes:
                if name != "r":
                    m = midi(name) + shift
                    p = m - 2 if self.prev_slide is None else self.prev_slide
                    self.add(self.get(("slide", p, m, ln), lambda: slide(hz(p), hz(m), ln * mt.STEP * 0.95)), at(bar, step), g, "lead", wet)
                    self.prev_slide = m
                else:
                    self.prev_slide = None
                step += ln


def sec(k, a=0, b=8):
    return range(8 * k + a, 8 * k + b)


# ------------------------------------------------------------------ the tracks

def t_intro():
    """Teaches something new, gently: a kalimba tune of a few notes that's added to each time round."""
    A = "Fadd9 Fadd9 Bbmaj7 Bbmaj7 Dm7 Dm7 Bbmaj7 C69"
    B = "Bbmaj7 C69 Am7 Dm7 Gm7 C69 Fadd9 Fadd9"
    S = Song("intro", " ".join([A, A, B, A]), room=0.6, trim=-1.0)
    S.pad(range(32), 900.0)
    for bar in sec(0):
        S.note("nylon", bass_root(S.chord(bar)) + 24, 8, bar, 0, 0.6, "arp", 0.2)
    S.lead(0, """
A4:4 C5:4 r:8
r:16
A4:4 D5:4 r:8
r:16
A4:4 C5:4 r:8
r:16
D5:4 F5:4 r:8
E5:8 r:8
""", "kalimba")
    S.lead(8, """
A4:4 C5:4 F5:4 r:4
r:8 C5:4 A4:4
A4:4 D5:4 F5:4 r:4
r:8 D5:4 A4:4
A4:4 C5:4 F5:4 r:4
r:8 D5:4 C5:4
D5:4 F5:4 A5:4 r:4
G5:4 E5:4 D5:4 r:4
""", "kalimba")
    S.lead(16, """
r:4 D5:2 F5:2 A5:4 F5:4
r:4 E5:2 G5:2 A5:4 G5:4
r:4 C5:2 E5:2 G5:4 E5:4
r:4 D5:2 F5:2 A5:6 r:2
r:4 D5:2 F5:2 Bb5:4 G5:4
r:4 E5:2 G5:2 C6:4 A5:4
A5:4 F5:4 C5:4 A4:4
G4:8 r:8
""", "kalimba", g=0.19)
    S.lead(24, """
A4:2 C5:2 F5:4 A5:4 G5:2 F5:2
C5:4 r:4 C5:2 D5:2 A4:4
A4:2 D5:2 F5:4 A5:4 G5:2 F5:2
D5:4 r:4 D5:2 F5:2 A4:4
A4:2 C5:2 F5:4 A5:4 C6:2 A5:2
F5:4 r:4 D5:2 F5:2 C5:4
D5:2 F5:2 A5:4 C6:4 A5:2 F5:2
G5:4 E5:4 D5:2 C5:2 r:4
""", "kalimba", harm=("vibes", 0.06))
    S.comp(range(8, 32), hits=((0, 12),))
    S.arp(sec(2), steps=(0, 6, 8, 14), order=(0, 2, 1, 3), g=0.5, echo=0.3)
    S.arp(sec(3, 0, 6), steps=(2, 6, 10, 14), order=(0, 1, 2, 3), g=0.45, echo=0.3)
    S.bass(range(8, 32), "hold")
    S.pat("SN", range(8, 31), (8,), 0.42, wet=0.1)
    S.pat("K", range(16, 30), (0, 10), 0.42)
    S.pat("SG", range(24, 30), (2, 6, 10, 14), 0.3)
    return S


def t_practice():
    """Nothing new, a rep of what you know: a stroll. Walking bass, brushes, a whistled tune."""
    A = "F6 Dm7 Gm7 C7 F6 Dm7 Gm7 C7"
    B = "Bbmaj7 Bbmaj7 Am7 Dm7 Gm7 Gm7 C7 C7"
    S = Song("practice", " ".join([A, A, B, A]))
    tune = """
C5:4 A4:2 C5:2 D5:4 C5:4
A4:6 F4:2 A4:4 r:4
Bb4:4 G4:2 Bb4:2 D5:4 Bb4:4
G4:6 E4:2 G4:4 r:4
C5:4 A4:2 C5:2 F5:4 D5:4
C5:6 A4:2 D5:4 r:4
D5:2 Bb4:2 G4:4 A4:2 Bb4:2 D5:4
C5:8 r:8
"""
    S.lead(8, tune, "flute", g=0.105)
    S.lead(16, """
D5:6 F5:2 A5:4 F5:4
D5:8 r:4 F5:2 D5:2
E5:6 G5:2 E5:4 C5:4
D5:8 r:8
Bb4:4 D5:4 F5:4 D5:4
G5:6 F5:2 D5:4 Bb4:4
C5:4 E5:4 G5:4 E5:4
G5:4 E5:4 C5:4 r:4
""", "flute", g=0.11)
    S.lead(24, tune, "flute", g=0.105, harm=("clarinet", 0.05), only=range(7))
    S.lead(31, "E5:4 G5:4 C5:4 r:4", "flute", g=0.105)
    S.bass(range(32), "walk", "upright")
    S.comp(range(32), hits=((6, 2), (14, 2)), g=0.11)
    S.comp(sec(2), hits=((0, 6),), g=0.06)
    S.pat("BR", range(32), (4, 12), 0.5)
    S.pat("BT", range(32), (0, 2, 6, 8, 10, 14), 0.22, acc={0: 1.3, 8: 1.3})
    S.pat("BT", range(32), (3, 11), 0.12)
    S.pat("K", range(8, 32), (0, 8), 0.3)
    S.pad(sec(2), 1000.0, 0.06)
    # Guitar answers in the tune's gaps, the first time through and at the very top (before the tune comes in).
    for bar in list(sec(0)) + [9, 11, 25, 27]:
        notes = arp_notes(S.chord(bar), 60)
        for k, s in enumerate((10, 12, 14) if bar >= 8 else (2, 6, 10)):
            S.note("nylon", notes[(k + bar) % 4], 4, bar, s, 0.55, "arp", 0.2)
    return S


def t_breather():
    """Several ways through: a rest. Slow pads and a nylon guitar, half time, almost no drums."""
    A = "Fmaj7 Fmaj7 Bbmaj9 Bbmaj9 Dm9 Dm9 Bbmaj9 Bbmaj9"
    B = "Gm9 Gm9 Am7 Am7 Bbmaj9 Bbmaj9 Csus Csus"
    S = Song("breather", " ".join([A, A, B, A]), room=1.0, trim=-2.0)
    S.pad(range(32), 1000.0, 0.11, wet=0.3)
    # The guitar climbs the chord a note a beat over two bars, and each note comes back twice, further off.
    for bar in range(32):
        notes = arp_notes(S.chord(bar), 57)
        up = notes + [notes[0] + 12, notes[1] + 12, notes[2] + 12, notes[3] + 12]
        for k in range(4):
            v = S.voice("nylon", up[(bar % 2) * 4 + k] if bar % 4 < 2 else up[7 - (bar % 2) * 4 - k], 4)
            for d, g in ((0, 0.62), (3, 0.26), (6, 0.12)):
                S.add(v, at(bar, 4 * k) + d * mt.STEP, g, "arp", 0.4)
    tune = """
r:8 C5:8
A4:8 r:8
r:8 D5:8
C5:4 A4:12
r:8 E5:8
F5:8 D5:8
r:8 C5:8
A4:16
"""
    S.lead(8, tune, "kalimba", g=0.2, wet=0.5)
    S.lead(24, tune, "kalimba", g=0.2, wet=0.5, harm=("vibes", 0.07))
    S.lead(16, """
D5:16
Bb4:12 r:4
E5:16
C5:12 r:4
F5:16
D5:12 r:4
G5:8 F5:8
G5:12 r:4
""", "flute", g=0.085, wet=0.6)
    S.bass(range(8, 32), "long", g=0.26)
    S.pat("SG", list(sec(1)) + list(sec(3)), (8,), 0.3, wet=0.3)
    S.pat("K", sec(3, 0, 6), (0,), 0.34)
    return S


def t_twodoor():
    """A house you can reach from two roads: a guitar and an electric piano trade the same phrase, each
    answering it its own way (one ends going down, the other up)."""
    A = "Fmaj7 Fmaj7 Dm7 Dm7 Bbmaj7 Bbmaj7 C69 C69"
    B = "Gm7 C7 Am7 Dm7 Gm7 C7 Fmaj7 Fmaj7"
    S = Song("twodoor", " ".join([A, A, B, A]))
    call = """
A4:2 C5:2 D5:2 C5:4 A4:2 r:4
r:16
A4:2 C5:2 D5:2 C5:4 A4:2 r:4
r:16
D5:2 F5:2 G5:2 F5:4 D5:2 r:4
r:16
E5:2 G5:2 A5:2 G5:4 E5:2 r:4
r:16
"""
    answer = """
r:16
A4:2 C5:2 D5:2 F5:4 E5:2 r:4
r:16
A4:2 C5:2 D5:2 F5:4 A5:2 r:4
r:16
D5:2 F5:2 G5:2 A5:4 F5:2 r:4
r:16
E5:2 G5:2 A5:2 C6:4 r:6
"""
    gtr = dict(inst="nylon", g=0.95, wet=0.2)
    ep = dict(inst="rhodes", g=0.21, wet=0.2, part="answer")
    S.lead(0, call, **gtr)                              # one door: the guitar asks, nobody answers
    S.lead(8, call, **gtr)
    S.lead(8, answer, **ep)                             # the other
    S.lead(16, """
D5:2 Bb4:2 G4:4 r:8
E5:2 C5:2 G4:4 r:8
E5:2 C5:2 A4:4 r:8
F5:2 D5:2 A4:4 r:8
D5:2 Bb4:2 G4:4 r:8
E5:2 C5:2 G4:4 r:8
r:16
A4:2 C5:2 F5:4 r:8
""", **gtr)
    S.lead(16, """
r:8 G4:2 Bb4:2 D5:4
r:8 G4:2 C5:2 E5:4
r:8 A4:2 C5:2 E5:4
r:8 A4:2 D5:2 F5:4
r:8 G4:2 Bb4:2 F5:4
r:8 G4:2 Bb4:2 E5:4
C5:2 F5:2 A5:4 G5:2 F5:2 C5:4
r:8 C5:2 A4:2 F4:4
""", **ep)
    S.lead(24, call, **ep)                              # and they swap doors
    S.lead(24, answer, inst="nylon", g=0.95, wet=0.2, shift=-12)
    S.pad(range(32), 1100.0)
    S.comp(range(8, 32), hits=((0, 3),), g=0.06, lo=53)
    S.bass(range(4, 32), "two")
    S.pat("SN", range(8, 32), (4, 12), 0.36, wet=0.1)
    S.pat("K", range(8, 32), (0, 10), 0.46)
    S.pat("SG", range(4, 31), (2, 6, 10, 14), 0.28)
    S.pat("SH", sec(3), (14,), 0.3)
    return S


def t_twin():
    """Two different answers: a duet. A clarinet and a vibraphone a third apart; then they mirror each other,
    one climbing as the other comes down; then they swap."""
    A = "F Am7 Bbmaj7 C7 F Am7 Bbmaj7 C7"
    B = "Dm7 Dm7 Gm7 Gm7 Bbmaj7 Bbmaj7 C7 C7"
    S = Song("twin", " ".join([A, A, B, A]))
    tune = """
C5:4 D5:2 C5:2 A4:4 C5:4
E5:4 D5:2 C5:2 E5:6 r:2
F5:4 E5:2 D5:2 F5:4 D5:4
E5:6 D5:2 C5:4 r:4
C5:4 D5:2 C5:2 A4:4 C5:4
E5:4 G5:2 E5:2 C5:6 r:2
D5:4 F5:2 A5:2 G5:4 F5:4
E5:8 r:8
"""
    S.lead(0, tune, "clarinet", g=0.095)
    S.lead(8, tune, "clarinet", g=0.095, harm=("vibes", 0.13), harm_any=True)
    S.lead(16, """
D5:4 E5:4 F5:4 A5:4
A5:8 r:8
D5:4 F5:4 G5:4 Bb5:4
Bb5:8 r:8
D5:4 F5:4 A5:4 D6:4
C6:4 A5:4 F5:8
E5:4 G5:4 Bb5:4 C6:4
C6:8 r:8
""", "clarinet", shift=-12)
    S.lead(16, """
A5:4 G5:4 F5:4 D5:4
D5:8 r:8
Bb5:4 A5:4 G5:4 D5:4
D5:8 r:8
D6:4 A5:4 F5:4 D5:4
F5:4 A5:4 C6:8
C6:4 Bb5:4 G5:4 E5:4
E5:8 r:8
""", "vibes", shift=-12, part="harmony")
    S.lead(24, tune, "vibes", harm=("clarinet", 0.085), harm_any=True)
    S.comp(range(32), hits=((0, 9), (14, 2)))
    S.pad(range(8, 32), 1100.0, 0.07)
    S.bass(range(32), "hold")
    S.pat("SN", range(32), (8,), 0.42, wet=0.1)
    S.pat("K", range(8, 32), (0, 10), 0.46)
    S.pat("SG", list(sec(1)) + list(sec(3)), (2, 6, 10, 14), 0.3)
    S.arp(sec(2), steps=(2, 6, 10, 14), order=(0, 2, 1, 3), g=0.5, echo=0.0)
    return S


def t_decoy():
    """The obvious route is the wrong one: tiptoeing strings and a muted trumpet whose phrases set off one way
    and swerve at the end."""
    A = "F6 F6 Bb6 Bbm6 F6 Dm7 Gm7 C7"
    B = "Dm7 Dm7 Gm7 Gm7 Bb6 Bbm6 C7 C7"
    S = Song("decoy", " ".join([A, A, B, A]), room=0.4)
    tune = """
r:4 C5:1 r:1 D5:1 r:1 F5:1 r:1 G5:1 r:1 A5:2 r:2
r:4 C5:1 r:1 D5:1 r:1 F5:1 r:1 G5:1 r:1 D5:4
r:4 D5:1 r:1 F5:1 r:1 G5:1 r:1 Bb5:1 r:1 D6:2 r:2
r:4 Db5:1 r:1 F5:1 r:1 G5:1 r:1 Bb5:1 r:1 G5:4
r:4 C5:1 r:1 D5:1 r:1 F5:1 r:1 G5:1 r:1 A5:2 r:2
r:4 A5:1 r:1 G5:1 r:1 F5:1 r:1 D5:1 r:1 F5:4
r:2 G4:2 Bb4:2 D5:2 F5:2 D5:2 Bb4:2 G4:2
C5:2 r:2 E5:2 r:2 Bb4:6 r:2
"""
    S.lead(8, tune, "muted", shift=-12)
    S.lead(24, tune, "muted", shift=-12)
    S.lead(24, tune, "clarinet", g=0.05, shift=-24, part="harmony")
    S.lead(16, """
D5:2 F5:2 A5:2 F5:2 D5:2 F5:2 A5:2 r:2
D5:2 F5:2 A5:2 C6:2 A5:4 r:4
G4:2 Bb4:2 D5:2 Bb4:2 G4:2 Bb4:2 D5:2 r:2
G4:2 Bb4:2 D5:2 F5:2 D5:4 r:4
Bb4:2 D5:2 F5:2 D5:2 Bb4:2 D5:2 G5:2 r:2
Bb4:2 Db5:2 F5:2 Db5:2 Bb4:4 r:4
C5:2 E5:2 G5:2 E5:2 C5:2 E5:2 Bb5:2 r:2
r:8 C5:2 r:2 C5:2 r:2
""", "pizz", g=0.95, wet=0.15)
    S.lead(16, """
r:16
r:12 F5:2 D5:2
r:16
r:12 D5:2 Bb4:2
r:16
r:12 Db5:2 Bb4:2
r:16
r:16
""", "muted", shift=-12, part="answer", extra="short")
    # Tiptoes: low, high, low, high... and a held breath at the end of each bar.
    for bar in range(32):
        if 16 <= bar < 24:
            continue
        for k, s in enumerate((0, 2, 4, 8, 10, 12)):
            notes = voicing(S.chord(bar, s), 50, 4)
            S.note("pizz", notes[(0, 2, 1, 0, 3, 1)[k] % len(notes)], 2, bar, s, 0.6, "arp", 0.12)
    S.bass(range(32), [(0, "R", 3), (8, "5", 3)], "upright")
    S.bass([7, 15, 23, 31], [(12, "L", 2), (14, "L", 2)], "upright", g=0.3)
    S.pat("RIM", range(4, 32), (4, 12), 0.13)
    S.pat("SN", range(8, 32), (12,), 0.3, wet=0.1)
    S.pat("HH", range(8, 32), (2, 6, 10, 14), 0.2)
    S.pat("K", sec(3), (0, 8), 0.34)
    S.pat("SG", sec(2), (3, 7, 11, 15), 0.22)
    return S


def t_longcon():
    """An early choice pays off much later: one patient bass figure that never changes, and a layer arriving
    every four bars over it. Then it's all taken away again, down to the figure."""
    blocks = ["Fmaj7"] * 4 + ["Dm7"] * 4 + ["Bbmaj7"] * 4 + ["Gm7", "Gm7", "Csus", "Csus"]
    S = Song("longcon", " ".join(blocks * 2), room=0.45)
    fig = [[(0, "F2", 4), (6, "A2", 2), (8, "C3", 3), (11, "D3", 3), (14, "C3", 2)],
           [(0, "F2", 4), (6, "D3", 2), (8, "C3", 3), (11, "A2", 3), (14, "C2", 2)]]
    for bar in range(32):
        for s, name, ln in fig[bar % 2]:
            S.add(S.voice("upright", midi(name), ln), at(bar, s), 0.36, "bass")
    S.pat("RIM", range(32), (4, 12), 0.11)
    S.comp(range(4, 32), hits=((0, 12),), g=0.075)
    S.pat("HH", range(8, 28), (2, 6, 10, 14), 0.2)
    S.pat("K", range(8, 28), (0, 10), 0.46)
    for bar in range(12, 28):                           # a muted guitar, scratching at the chord
        for k, s in enumerate((2, 3, 6, 10, 11, 14)):
            notes = arp_notes(S.chord(bar, s), 57)
            S.note("mute_gtr", notes[(k + bar) % 4], 1, bar, s, 0.6 if k % 3 else 0.75, "arp", 0.12)
    S.lead(16, """
r:8 A4:8
C5:12 r:4
r:8 A4:4 C5:4
E5:12 r:4
r:8 A4:8
D5:12 r:4
r:8 F5:4 D5:4
C5:12 r:4
r:8 D5:8
F5:12 r:4
r:8 A5:4 F5:4
D5:8 C5:4 r:4
""", "muted", shift=-12, g=0.2)
    S.pad(range(20, 28), 1300.0, 0.08)
    S.pat("SN", range(20, 28), (4, 12), 0.34, wet=0.1)
    for bar in range(24, 28):
        for s, m in ((12, "F5"), (14, "A5")) if bar % 2 == 0 else ((12, "D5"), (14, "F5")):
            S.note("vibes", midi(m), 2, bar, s, 0.13, "answer")
    return S


def t_melter():
    """Looks impossible until it clicks: woozy. An electric piano on a tired tape, an arpeggio five steps long
    (so it slips against the bar and only lines up again every so often), and a glint of lydian on top."""
    A = "Fmaj7#11 Fmaj7#11 Dm9 Dm9 Fmaj7#11 Fmaj7#11 Am7 Am7"
    B = "Bbmaj9 Bbmaj9 Am7 Am7 Gm9 Gm9 C69 C69"
    S = Song("melter", " ".join([A, A, B, A]), room=0.8, trim=-0.5)
    for bar in range(32):
        for j, m in enumerate(voicing(S.chord(bar), 55, 4)):
            S.add(S.voice("wobbly", m, 15, (bar % 4) * 1.6), at(bar, 0) + 0.02 * j, 0.1, "keys", 0.25)
    for k in range(4):                                  # the five-step figure: it starts again every eight bars
        for g5 in range(8 * 16 // 5):
            for j, off in enumerate((0, 2, 3)):
                step = g5 * 5 + off
                bar, s = 8 * k + step // 16, step % 16
                notes = arp_notes(S.chord(bar, s), 62) + [arp_notes(S.chord(bar, s), 62)[0] + 12]
                S.note("kalimba", notes[(g5 * 2 + j * 2) % 5], 2, bar, s, 0.15 if j else 0.19, "arp", 0.35)
    tune = """
r:8 A4:4 B4:4
C5:12 r:4
r:8 E5:4 F5:4
A4:12 r:4
r:8 A4:4 B4:4
E5:12 r:4
r:8 G5:4 E5:4
C5:12 r:4
"""
    S.lead(8, tune, "vibes", wet=0.4)
    S.lead(24, tune, "vibes", wet=0.4)
    S.lead(16, """
D5:8 F5:8
A5:12 r:4
G5:8 E5:8
C5:12 r:4
Bb4:8 D5:8
F5:12 r:4
E5:8 G5:8
A5:8 r:8
""", "flute", g=0.095, wet=0.5)
    for bar in list(sec(1)) + list(sec(3)):             # the glint: B natural and friends, high and far away
        if S.chord(bar).startswith("Fmaj7#11"):
            for s, m in ((6, "B5"), (9, "E6")) if bar % 2 == 0 else ((11, "A5"),):
                S.note("bell", midi(m), 4, bar, s, 0.05, "glint", 0.6)
    S.bass(range(8, 32), "long", g=0.27)
    S.pat("K", range(8, 32), (0,), 0.44)
    S.pat("K", range(16, 32), (10,), 0.3)
    S.pat("SN", range(8, 32), (8,), 0.38, wet=0.2)
    S.pat("SG", range(16, 31), (4, 12), 0.26, wet=0.1)
    return S


def t_gauntlet():
    """A long run of tight choices, no letup: a plucked pulse on every 16th over a soft four-on-the-floor, and
    it never once stops."""
    A = "Dm7 Dm7 Bbmaj7 Bbmaj7 F F C C"
    B = "Gm7 Gm7 Dm7 Dm7 Bbmaj7 Bbmaj7 Csus Csus"
    S = Song("gauntlet", " ".join([A, A, B, A]), room=0.4)
    for bar in range(32):
        for s in range(16):
            notes = arp_notes(S.chord(bar, s), 57)
            m = notes[(0, 0, 2, 0, 0, 2, 0, 1, 0, 0, 2, 0, 0, 2, 3, 1)[s]]
            S.note("mute_gtr", m, 1, bar, s, 0.72 if s in (0, 3, 6, 8, 11, 14) else 0.46, "arp", 0.1)
    S.pad(range(32), 1000.0, 0.075)
    S.pat("K", range(4, 32), (0, 4, 8, 12), 0.44, acc={0: 1.12})
    S.pat("HH", range(8, 32), (2, 6, 10, 14), 0.24)
    S.pat("C", sec(3), (4, 12), 0.13, wet=0.1)
    S.pat("SN", sec(2), (12,), 0.34, wet=0.1)
    S.bass(range(8, 32), "pulse", g=0.22)
    tune = """
D4:6 F4:2 A4:8
A4:4 G4:4 F4:4 D4:4
D4:6 F4:2 Bb4:8
A4:4 F4:4 D4:8
C4:6 F4:2 A4:8
C5:4 A4:4 F4:8
E4:6 G4:2 C5:8
D5:4 C5:4 G4:4 E4:4
"""
    S.lead(8, tune, "sax")
    S.lead(16, """
G4:4 Bb4:4 D5:8
F5:6 D5:2 Bb4:8
F4:4 A4:4 D5:8
C5:6 A4:2 F4:8
F4:4 Bb4:4 D5:8
F5:6 D5:2 A4:8
G4:4 C5:4 F5:8
G5:12 r:4
""", "sax", g=0.22)
    S.lead(24, tune, "sax")
    S.lead(24, tune, "vibes", g=0.09, shift=12, part="harmony")
    return S


def t_knot():
    """Roads tangled over the whole map: a guitar in eights and a marimba in triplets, three against four,
    weaving. Then they swap strands."""
    A = "Fadd9 Fadd9 Dm7 Dm7 Bbmaj7 Bbmaj7 C69 C69"
    B = "Am7 Am7 Dm7 Dm7 Gm7 Gm7 Csus C"
    S = Song("knot", " ".join([A, A, B, A]), room=0.55, trim=-0.5)

    def fours(bar, inst, g, lo):
        for k in range(8):
            notes = arp_notes(S.chord(bar, 2 * k), lo)
            S.note(inst, notes[(0, 2, 1, 3, 2, 1, 3, 2)[k]], 2, bar, 2 * k, g * (1.0 if k % 4 == 0 else 0.8), "fours", 0.2)

    def threes(bar, inst, g, lo):
        for k in range(6):
            s = k * 16.0 / 6.0
            notes = arp_notes(S.chord(bar, int(s)), lo)
            S.note(inst, notes[(3, 1, 2, 3, 0, 2)[k]], 2, bar, s, g * (1.0 if k % 3 == 0 else 0.78), "threes", 0.25)

    for bar in range(32):
        swap = 16 <= bar < 24
        fours(bar, "marimba" if swap else "nylon", 0.19 if swap else 0.72, 60 if swap else 57)
        if bar >= 4:
            threes(bar, "nylon" if swap else "marimba", 0.6 if swap else 0.17, 62 if swap else 65)
    for bar in list(sec(1)) + list(sec(3)):             # a third strand, slow, over the top
        notes = arp_notes(S.chord(bar), 65)
        S.note("vibes", notes[3 if bar % 2 == 0 else 2], 8, bar, 0, 0.12, "lead", 0.4)
        S.note("vibes", notes[1 if bar % 4 < 2 else 2], 8, bar, 8, 0.1, "lead", 0.4)
    S.pad(range(8, 32), 950.0, 0.07)
    S.bass(range(8, 32), "long", g=0.27)
    S.pat("K", range(8, 32), (0,), 0.4)
    S.pat("SN", sec(3), (8,), 0.34, wet=0.15)
    S.pat("SG", sec(2), (4, 12), 0.26)
    return S


def t_restock():
    """Pickups keep topping the van up: bouncy, a marimba and a little shop bell. The groove keeps stopping
    short, the bell goes, and it fills straight back up."""
    A = "F6 Bb6 F6 C7 F6 Bb6 Gm7|C7 F6"
    B = "Bb6 Bb6 F6 F6 Gm7 Gm7 C7 C7"
    S = Song("restock", " ".join([A, A, B, A]), room=0.4)
    tune = """
F4:2 A4:1 C5:2 A4:1 C5:2 D5:2 C5:2 A4:2 r:2
Bb4:2 D5:1 F5:2 D5:1 F5:2 r:8
F4:2 A4:1 C5:2 A4:1 C5:2 F5:2 D5:2 C5:2 r:2
C5:2 E5:1 G5:2 E5:1 G5:2 r:8
A4:2 C5:1 F5:2 C5:1 F5:2 A5:2 F5:2 C5:2 r:2
Bb4:2 D5:1 G5:2 D5:1 G5:2 r:8
G4:2 Bb4:1 D5:2 Bb4:1 D5:2 C5:2 E5:2 G5:2 r:2
F5:2 r:1 C5:2 r:1 A4:2 F4:4 r:4
"""
    S.lead(0, tune, "marimba", only=(1, 3, 5, 7), g=0.16)
    S.lead(8, tune, "marimba")
    S.lead(24, tune, "marimba", harm=("kalimba", 0.1))
    S.lead(16, """
D5:3 F5:3 D5:2 Bb4:4 r:4
D5:3 F5:3 G5:2 F5:4 r:4
C5:3 F5:3 C5:2 A4:4 r:4
C5:3 F5:3 A5:2 F5:4 r:4
Bb4:3 D5:3 Bb4:2 G4:4 r:4
Bb4:3 D5:3 F5:2 D5:4 r:4
C5:3 E5:3 G5:2 E5:2 C5:2 r:4
Bb4:2 C5:2 E5:2 G5:2 r:8
""", "marimba")
    bounce = [(0, "R", 2), (3, "R", 1), (4, "8", 2), (8, "R", 2), (11, "5", 1), (12, "8", 2), (14, "L", 2)]
    for bar in range(32):
        k = bar % 8
        stop = (k in (1, 3, 5)) if not 16 <= bar < 24 else k == 7
        end = 8 if stop else 16
        S.bass([bar], bounce, "upright", until=end)
        for s in (2, 6, 10, 14):
            if s < end:
                for j, m in enumerate(voicing(S.chord(bar, s), 55, 3)):
                    S.note("chick", m, 2, bar, s, 0.12, "keys", 0.1)
        for s in (0, 6, 8):
            if s < end and bar >= 4:
                S.hit("K", bar, s, 0.44 if s != 6 else 0.3)
        for s in (4, 12):
            if s < end and bar >= 4:
                S.hit("SN", bar, s, 0.38, wet=0.1)
        for s in range(2, 16, 2):
            if s < end and bar >= 8:
                S.hit("SG", bar, s, 0.26 if s % 4 == 2 else 0.18)
        if stop:
            S.note("bell", midi("F6"), 4, bar, 12, 0.05, "bell", 0.5)
            S.note("bell", midi("C6"), 4, bar, 12, 0.03, "bell", 0.5)
            S.hit("T1", bar, 14, 0.22)
            S.hit("T2", bar, 15, 0.26)
    return S


def t_sorter():
    """A spinner swaps your top two: a carousel. An organ rolling triplets over the four, and a tune that goes
    round and comes back to where it started."""
    A = "F Dm7 Bbmaj7 C7 F Dm7 Bbmaj7 C7"
    B = "Bbmaj7 Am7 Gm7 C7 Bbmaj7 Am7 Gm7 C7"
    S = Song("sorter", " ".join([A, A, B, A]), room=0.6)

    def roll(bar, inst, g, lo):
        for k in range(12):                             # 8th-note triplets: up the chord and back, twice a bar
            notes = arp_notes(S.chord(bar, 0 if k < 6 else 8), lo)
            S.note(inst, notes[(0, 1, 2, 3, 2, 1)[k % 6]], 2, bar, k * 4.0 / 3.0, g * (1.0 if k % 3 == 0 else 0.7), "roll", 0.25)

    for bar in range(32):
        if 16 <= bar < 24:
            roll(bar, "vibes", 0.085, 60)
        else:
            roll(bar, "organ", 0.05, 57)
    tune = """
A4:4 C5:4 D5:4 C5:4
A4:4 C5:4 D5:4 F5:4
D5:4 F5:4 G5:4 F5:4
E5:4 D5:4 C5:4 Bb4:4
A4:4 C5:4 D5:4 C5:4
A4:4 D5:4 F5:4 A5:4
G5:4 F5:4 D5:4 F5:4
E5:4 C5:4 G4:4 Bb4:4
"""
    S.lead(8, tune, "vibes", wet=0.35)
    S.lead(24, tune, "vibes", wet=0.35, harm=("flute", 0.06), harm_any=True)
    S.lead(16, """
D5:8 F5:8
E5:8 C5:8
D5:8 Bb4:8
C5:8 E5:8
F5:8 A5:8
G5:8 E5:8
F5:8 D5:8
E5:8 G5:4 r:4
""", "organ", g=0.085, shift=-12)
    S.bass(range(4, 32), "two", g=0.24)
    S.pad(range(8, 32), 1000.0, 0.06)
    S.pat("K", range(8, 32), (0, 8), 0.4)
    S.pat("BR", range(8, 32), (4, 12), 0.42)
    for bar in list(sec(1)) + list(sec(3)):
        for k in (2, 5, 8, 11):
            S.hit("SG", bar, k * 4.0 / 3.0, 0.2)
    return S


def t_park():
    """Parking lockers: put it down, come back for it. The tune is stated, set aside for eight bars (the band
    just keeps the groove), and comes back. An upright bass, with stop-time: the band drops out and the bass
    walks on alone, then everyone picks up where they left off."""
    A = "Fmaj7 Fmaj7 Gm7 C7 Am7 Dm7 Gm7 C7"
    B = "Bbmaj7 Bbmaj7 Am7 Am7 Gm7 Gm7 C7 C7"
    S = Song("park", " ".join([A, A, B, A]))
    tune = """
A4:6 C5:2 E5:8
D5:4 C5:4 A4:8
Bb4:6 D5:2 F5:8
E5:4 D5:4 r:8
C5:6 E5:2 G5:8
F5:4 E5:4 D5:8
Bb4:4 D5:4 F5:4 A5:4
G5:8 r:8
"""
    S.lead(0, tune, "sax", shift=-12, g=0.19)
    S.lead(24, tune, "sax", shift=-12, g=0.19, harm=("clarinet", 0.05))
    S.lead(16, """
r:4 D5:4 F5:4 A5:4
G5:6 F5:2 D5:4 r:4
r:4 C5:4 E5:4 G5:4
E5:6 D5:2 C5:4 r:4
r:4 Bb4:4 D5:4 F5:4
D5:6 C5:2 Bb4:4 r:4
r:4 C5:4 E5:4 Bb5:4
G5:8 r:8
""", "vibes", wet=0.35)
    for bar in range(32):
        brk = bar % 8 in (3, 7) and not 16 <= bar < 24      # stop-time
        end = 8 if brk else 16
        if brk:
            S.bass([bar], [(0, "R", 4), (4, "3", 4)], "upright")
            nxt = bass_root(S.chord(bar + 1))
            run = []
            m = nxt
            for _ in range(4):
                m = mt.neighbour(m, -1)
                run.insert(0, m)
            for k, m in enumerate(run):
                S.add(S.voice("upright", m, 2), at(bar, 8 + 2 * k), 0.4, "bass")
        else:
            S.bass([bar], "walk", "upright")
        for s, ln in ((0, 5), (6, 2), (14, 2)):
            if s < end:
                for j, m in enumerate(voicing(S.chord(bar, s), 57, 4)):
                    S.note("rhodes", m, ln, bar, s, 0.085 if ln > 2 else 0.06, "keys", 0.15, late=0.012 * j)
        for s in (4, 12):
            if s < end:
                S.hit("BR", bar, s, 0.46)
        for s in (0, 2, 6, 8, 10, 14):
            if s < end:
                S.hit("BT", bar, s, 0.2)
        if bar >= 8 and not brk:
            S.hit("K", bar, 0, 0.32)
    # While the tune's set aside, a guitar keeps its seat warm with a little of nothing much.
    for bar in sec(1):
        if bar % 8 not in (3, 7):
            notes = arp_notes(S.chord(bar), 62)
            for k, s in enumerate((2, 8, 11)):
                S.note("nylon", notes[(k + bar) % 4], 4, bar, s, 0.6, "arp", 0.2)
    return S


def t_hoard():
    """The Baron's warehouse jobs: big, heavy and slow. Low brass, toms, a clank from somewhere in the racking,
    layers stacked high, and a tinkle on top that doesn't belong there at all."""
    A = "F F Bb Bb Dm Dm C C"
    B = "Bb Bb F F Gm Gm C C"
    S = Song("hoard", " ".join([A, A, B, A]), room=0.9, dull=3.0)
    tune = """
F3:8 A3:8
C4:12 r:4
D4:8 Bb3:8
F3:12 r:4
D3:8 F3:8
A3:12 r:4
G3:8 E3:8
C4:8 G3:4 r:4
"""
    S.lead(8, tune, "lowbrass", wet=0.3)
    S.lead(24, tune, "lowbrass", wet=0.3)
    S.lead(24, tune, "sax", g=0.11, shift=12, part="harmony", wet=0.3)
    S.lead(16, """
Bb3:4 D4:4 F4:4 D4:4
Bb3:8 r:8
A3:4 C4:4 F4:4 C4:4
A3:8 r:8
G3:4 Bb3:4 D4:4 Bb3:4
G3:8 r:8
C4:4 E4:4 G4:4 Bb4:4
C5:8 r:8
""", "bassoon", wet=0.3)
    for bar in range(32):
        r = bass_root(S.chord(bar))
        S.add(S.voice("lowbrass", r + 12, 6), at(bar, 0), 0.28, "bass", 0.1)           # oom
        S.add(S.voice("lowbrass", r + 19, 3), at(bar, 8), 0.2, "bass", 0.1)            # pah
        S.add(S.get(("gb", r, r, 10), lambda: mt.glide_bass(hz(r), hz(r), 10 * mt.STEP)), at(bar, 0), 0.26, "bass")
        S.hit("K", bar, 0, 0.56)
        S.hit("T3" if bar % 2 == 0 else "T2", bar, 8, 0.34, wet=0.2)
        if bar % 4 == 3:
            for k, s in enumerate((10, 12, 14)):
                S.hit(("T1", "T2", "T3")[k], bar, s, 0.26 + 0.04 * k, wet=0.2)
        if bar >= 4 and bar % 2 == 1:
            S.hit("CLANK", bar, 12, 0.11, wet=0.5)
    S.pad(range(8, 32), 800.0, 0.1, wet=0.3)
    S.comp(range(16, 32), "lowbrass", hits=((0, 14),), g=0.07, lo=50, n=3, roll=0.0, wet=0.3, part="section")
    for bar in sec(3):                                      # the tinkle
        notes = arp_notes(S.chord(bar), 77)
        for k, s in enumerate((6, 7, 14)):
            S.note("kalimba", notes[(k + bar) % 4], 2, bar, s, 0.07, "glint", 0.5)
    return S


def t_boss():
    """The Baron: a villain's theme, mock-pompous. D minor, a tango's bass under a march's drum, a bassoon with
    the tune and a muted trumpet sneering at the end of each line."""
    A = "Dm Dm Gm Gm A7 A7 Dm Dm"
    B = "Bb Bb F F Gm Gm A7 A7"
    S = Song("boss", " ".join([A, A, B, A]), room=0.5)
    tune = """
D4:6 E4:2 F4:4 A4:4
D5:8 A4:4 r:4
G4:6 A4:2 Bb4:4 D5:4
G5:8 D5:4 r:4
A4:4 C#5:4 E5:4 G5:4
F5:2 E5:2 C#5:4 A4:8
D5:4 A4:4 F4:4 D4:4
D4:8 r:8
"""
    sneer = """
r:16
r:12 A5:2 F5:2
r:16
r:12 D6:2 Bb5:2
r:16
r:16
r:16
r:8 A5:2 F5:2 D5:4
"""
    S.lead(0, tune, "bassoon", shift=-12, g=0.11)
    S.lead(8, tune, "bassoon", shift=-12, g=0.11)
    S.lead(8, sneer, "muted", shift=-12, part="answer", extra="short")
    S.lead(24, tune, "bassoon", shift=-12, g=0.11)
    S.lead(24, tune, "lowbrass", shift=-12, g=0.11, part="harmony")
    S.lead(24, sneer, "muted", shift=-12, part="answer", extra="short")
    S.lead(16, """
Bb3:8 D4:4 F4:4
F4:6 D4:2 Bb3:8
A3:8 C4:4 F4:4
F4:6 C4:2 A3:8
G3:8 Bb3:4 D4:4
G4:8 D4:8
A3:4 C#4:4 E4:4 G4:4
A4:8 r:8
""", "lowbrass", g=0.18)
    habanera = [(0, "R", 5), (6, "5", 2), (8, "8", 3), (12, "5", 3)]
    S.bass(range(32), habanera, "upright")
    for bar in range(32):
        for s in (6, 8, 12) if bar >= 8 else (8,):          # the chord, clipped, on the tango's off-beats
            for m in voicing(S.chord(bar, s), 53, 3):
                S.note("organ", m, 2, bar, s, 0.035, "keys", 0.15)
        S.hit("K", bar, 0, 0.46)
        S.hit("BT", bar, 4, 0.34)
        S.hit("BT", bar, 12, 0.34)
        if bar >= 8:
            for s in (10, 11):
                S.hit("BT", bar, s, 0.16)
        if bar % 4 == 3:                                    # a little drum roll into the next line
            for k, s in enumerate((12, 13, 14, 15)):
                S.hit("BT", bar, s, 0.18 + 0.05 * k)
    S.pat("RIM", sec(2), (4, 12), 0.1)
    S.pad(range(16, 32), 850.0, 0.07)
    return S


def t_daily():
    """One puzzle a day, no hints: the morning paper's, over coffee. Brushes, an upright walking, vibes."""
    A = "Fmaj7 Dm7 Gm7 C7 Am7 Dm7 Gm7 C7"
    B = "Bbmaj7 Bbmaj7 Am7 Dm7 Gm7 Gm7 C7 C7"
    S = Song("daily", " ".join([A, A, B, A]), room=0.4)
    tune = """
A4:2 C5:2 E5:2 C5:2 F5:4 E5:2 C5:2
D5:2 F5:2 A5:4 F5:2 D5:2 C5:4
Bb4:2 D5:2 F5:2 D5:2 G5:4 F5:2 D5:2
E5:2 G5:2 Bb5:4 G5:2 E5:2 C5:4
C5:2 E5:2 G5:2 E5:2 A5:4 G5:2 E5:2
F5:2 A5:2 D6:4 C6:2 A5:2 F5:4
G5:2 F5:2 D5:2 Bb4:2 D5:2 F5:2 G5:2 Bb5:2
A5:4 G5:4 E5:4 r:4
"""
    S.lead(8, tune, "vibes", shift=-12, g=0.15)
    S.lead(24, tune, "vibes", g=0.12)
    S.lead(24, tune, "rhodes", shift=-12, g=0.1, part="harmony", only=(0, 2, 4, 6))
    S.lead(16, """
D5:4 F5:2 A5:2 r:8
D5:2 F5:2 A5:2 C6:2 A5:4 r:4
C5:4 E5:2 G5:2 r:8
D5:2 F5:2 A5:2 F5:2 D5:4 r:4
Bb4:4 D5:2 F5:2 r:8
Bb4:2 D5:2 F5:2 A5:2 G5:4 r:4
C5:2 E5:2 G5:2 Bb5:2 G5:2 E5:2 C5:2 E5:2
G5:8 r:8
""", "vibes", shift=-12, g=0.15)
    S.bass(range(32), "walk", "upright")
    for bar in range(32):
        gap = 16 <= bar < 24 and bar % 2 == 0
        S.comp([bar], hits=((8, 2), (11, 4)) if gap else ((3, 3), (10, 2)), g=0.085)
        S.hit("BR", bar, 4, 0.48)
        S.hit("BR", bar, 12, 0.48)
        for s in range(0, 16, 2):
            S.hit("BT", bar, s, 0.22 if s % 4 == 0 else 0.15)
        S.hit("BT", bar, 7, 0.1)
        S.hit("BT", bar, 15, 0.12)
        if bar >= 8:
            S.hit("K", bar, 0, 0.3)
            S.hit("RIM", bar, 12, 0.07)
    for bar in sec(0):                                      # before the tune: the guitar reads the headlines
        notes = arp_notes(S.chord(bar), 62)
        for k, s in enumerate((0, 6, 12)):
            S.note("nylon", notes[(k * 2 + bar) % 4], 4, bar, s, 0.6, "arp", 0.2)
    return S


def t_speedrun():
    """Against the clock: double time. A kick on every beat and a snap between each, soft racing 16ths, a clock
    ticking over the top, and a bass that can't sit still."""
    A = "Dm7 Dm7 Gm7 Gm7 Dm7 Dm7 Bbmaj7 C7"
    B = "Gm7 C7 Am7 Dm7 Gm7 C7 Dm7 Dm7"
    S = Song("speedrun", " ".join([A, A, B, A]), room=0.3)
    riff = """
D5:1 F5:1 A5:2 D5:1 F5:1 A5:2 C6:2 A5:2 F5:2 D5:2
r:8 A5:2 F5:2 D5:2 C5:2
G4:1 Bb4:1 D5:2 G4:1 Bb4:1 D5:2 F5:2 D5:2 Bb4:2 G4:2
r:8 D5:2 Bb4:2 G4:2 F4:2
D5:1 F5:1 A5:2 D5:1 F5:1 A5:2 C6:2 A5:2 F5:2 D5:2
r:8 A5:2 C6:2 D6:4
Bb4:1 D5:1 F5:2 Bb4:1 D5:1 F5:2 A5:2 F5:2 D5:2 Bb4:2
C5:2 E5:2 G5:2 Bb5:2 C6:4 r:4
"""
    S.lead(8, riff, "marimba", shift=-12, g=0.21, wet=0.15)
    S.lead(24, riff, "marimba", shift=-12, g=0.21, wet=0.15)
    S.lead(24, riff, "pizz", g=0.4, wet=0.15, part="harmony")
    S.lead(16, """
r:2 D5:2 D5:2 F5:2 D5:4 Bb4:4
r:2 E5:2 E5:2 G5:2 E5:4 C5:4
r:2 E5:2 E5:2 G5:2 A5:4 G5:4
F5:4 D5:4 A4:8
r:2 D5:2 D5:2 F5:2 G5:4 F5:4
r:2 E5:2 E5:2 G5:2 Bb5:4 G5:4
A5:3 F5:3 D5:2 A5:3 F5:3 D5:2
D5:8 r:8
""", "muted", shift=-12, g=0.2)
    funk = [(0, "R", 2), (3, "R", 1), (6, "8", 2), (8, "R", 2), (10, "5", 1), (11, "10", 1), (12, "8", 2), (14, "L", 2)]
    S.bass(range(4, 32), funk, "upright", g=0.32)
    S.bass(range(0, 4), [(0, "R", 2), (8, "R", 2)], "upright", g=0.32)
    for bar in range(32):
        for s in range(16):
            S.hit("HH", bar, s, 0.19 if s % 4 == 2 else (0.13 if s % 2 == 0 else 0.085))
        for k in range(4):                                  # tick, tock
            S.hit("TICK" if k % 2 == 0 else "TOCK", bar, 4 * k, 0.09, wet=0.1)
        if bar >= 4:
            for s in (0, 4, 8, 12):
                S.hit("K", bar, s, 0.42)
            for s in (2, 6, 10, 14):
                S.hit("SN", bar, s, 0.26 if s in (2, 10) else 0.34, wet=0.08)
        for s in (4, 7, 10, 14) if bar >= 8 else ():
            for m in voicing(S.chord(bar, s), 57, 3):
                S.note("chick", m, 2, bar, s, 0.1, "keys", 0.1)
    S.pad(range(32), 1000.0, 0.06)
    return S


def t_fog():
    """Fog Bank: heard through fog. Everything dulled, slow, and a foghorn somewhere out past the last house."""
    A = "Fmaj7 Fmaj7 Dm7 Dm7 Bbmaj7 Bbmaj7 Gm7 Gm7"
    B = "Dm7 Dm7 Bbmaj7 Bbmaj7 Gm7 Gm7 Csus Csus"
    S = Song("fog", " ".join([A, A, B, A]), room=1.2, trim=-2.0, top=1500.0)
    S.pad(range(32), 600.0, 0.12, wet=0.4)
    S.comp(range(32), hits=((0, 14),), g=0.09, wet=0.4)
    S.arp(range(4, 32), steps=(0, 4, 8, 12), order=(0, 1, 2, 3), g=0.6, echo=0.4, acc=(), wet=0.5)
    S.bass(range(32), "long", g=0.26)
    S.pat("K", range(8, 32), (0,), 0.5)
    S.pat("SN", range(16, 32), (8,), 0.5, wet=0.4)
    for bar in range(0, 32, 4):                             # the foghorn: two bars long, low C, then lower
        for m, t, g in ((48, 0.0, 0.2), (36, 0.0, 0.14)):
            S.add(S.get(("horn", m), lambda: mt.pad(hz(m), 20 * mt.STEP, 420.0)), at(bar + 2, 4) + t, g, "foghorn", 0.6)
    tune = """
r:8 A4:8
C5:8 r:8
r:8 F4:8
A4:8 r:8
r:8 D5:8
A4:8 r:8
r:8 Bb4:8
G4:8 r:8
"""
    S.lead(8, tune, "kalimba", g=0.34, wet=0.6)
    S.lead(24, tune, "kalimba", g=0.34, wet=0.6)
    S.lead(16, """
D5:16
r:16
F5:16
r:16
D5:16
r:16
C5:8 F5:8
G5:12 r:4
""", "flute", g=0.16, wet=0.7)
    return S


def t_melt():
    """Before It Melts: summery and sagging. Steel pans whose long notes droop as they ring, and a slide guitar
    that only ever comes down."""
    A = "Fmaj7 Fmaj7 Bbmaj7 Bbmaj7 Fmaj7 Fmaj7 Gm7 C7"
    B = "Dm7 Dm7 Bbmaj7 Bbmaj7 Gm7 Gm7 C7 C7"
    S = Song("melt", " ".join([A, A, B, A]), room=0.6, dull=2.0)
    tune = """
C6:3 A5:3 F5:2 A5:4 r:4
C6:3 A5:3 G5:2 F5:6 r:2
D6:3 Bb5:3 F5:2 A5:4 r:4
D6:3 Bb5:3 A5:2 F5:6 r:2
C6:3 A5:3 F5:2 E5:4 r:4
A5:3 F5:3 E5:2 C5:6 r:2
Bb5:3 G5:3 F5:2 D5:4 r:4
G5:3 E5:3 D5:2 C5:6 r:2
"""
    sag = lambda ln: 0.7 if ln >= 4 else 0.0
    S.lead(8, tune, "steel", shift=-12, extra=sag)
    S.lead(24, tune, "steel", shift=-12, extra=sag)
    S.lead(24, tune, "steel", g=0.055, extra=sag, part="harmony")
    S.slide_lead(16, """
A4:8 F4:8
D4:12 r:4
D5:8 Bb4:8
F4:12 r:4
Bb4:8 G4:8
D4:12 r:4
G4:8 E4:8
C4:12 r:4
""")
    for bar in range(32):
        for j, m in enumerate(voicing(S.chord(bar), 55, 4)):
            S.add(S.voice("wobbly", m, 14, (bar % 4) * 1.6), at(bar, 0) + 0.02 * j, 0.075, "keys", 0.2)
        for s in (3, 6, 11, 14):                            # a calypso strum, lazily
            for j, m in enumerate(voicing(S.chord(bar, s), 57, 3)):
                S.note("chick", m, 2, bar, s, 0.11 if s in (6, 14) else 0.075, "keys", 0.1, late=0.01 * j)
    S.bass(range(32), "332", g=0.18)
    S.pat("K", range(4, 32), (0, 10), 0.44)
    S.pat("SN", range(8, 32), (12,), 0.34, wet=0.15)
    S.pat("SG", range(8, 32), (2, 4, 6, 10, 12, 14), 0.24, acc={4: 1.3, 12: 1.3})
    S.pat("RIM", list(sec(0)) + list(sec(2)), (6, 12), 0.1)
    return S


def t_fuel():
    """Small Tank: running on fumes. Very few notes, long gaps, a nervous little shaker, and every so often the
    engine catches."""
    A = "Fadd9 Fadd9 Fadd9 Fadd9 Dm7 Dm7 Dm7 Dm7"
    B = "Bbmaj7 Bbmaj7 Bbmaj7 Bbmaj7 Csus Csus Csus Csus"
    S = Song("fuel", " ".join([A, A, B, A]), room=0.9, trim=-3.5)
    tune = """
r:6 A4:10
r:16
r:2 C5:6 r:8
r:12 G4:4
r:6 A4:10
r:16
r:2 F5:6 r:8
r:10 D5:6
"""
    other = """
r:6 D5:10
r:16
r:2 F5:6 r:8
r:12 A4:4
r:6 G4:10
r:16
r:2 F5:6 r:8
r:8 C5:4 G4:4
"""
    for k, t in enumerate((tune, tune, other, tune)):
        S.lead(8 * k, t, "nylon", g=0.9, wet=0.5)
        if k:
            S.lead(8 * k, t, "kalimba", g=0.09, shift=12, wet=0.6, late=8 * mt.STEP, part="answer")
    S.pad(range(32), 800.0, 0.05, wet=0.3)
    for bar in range(0, 32, 2):
        S.comp([bar], hits=((0, 14),), g=0.065, wet=0.3)
        S.bass([bar], "long", g=0.24)
    rnd = mt.RNG.random
    for bar in range(32):                                   # the shaker: never quite even, and it keeps dropping out
        for s in range(16):
            if rnd() < (0.75 if s % 2 == 0 else 0.4) and not (bar % 4 == 3 and s >= 10):
                S.hit("SG", bar, s, 0.12 + 0.14 * rnd())
        if bar % 4 == 3:                                    # the engine catching
            S.hit("K", bar, 13, 0.3)
            S.hit("K", bar, 14, 0.4)
    return S


def t_nobrakes():
    """No Brakes: reckless and gleeful, and it never stops for breath. A galloping bass, a banjo that's got away
    from its owner, and somebody whistling as if this were all fine."""
    A = "F F Bb Bb F F C7 C7"
    B = "Dm Dm Bb Bb F F C7 C7"
    S = Song("nobrakes", " ".join([A, A, B, A]), room=0.35)
    for bar in range(32):
        for s in range(16):                                 # the banjo: a forward roll, every 16th, all the way
            notes = arp_notes(S.chord(bar, s), 60)
            S.note("banjo", notes[(0, 1, 3, 0, 1, 3, 0, 2)[s % 8]], 1, bar, s, 0.5 if s % 8 in (0, 3, 6) else 0.34, "arp", 0.1)
        for b in range(4):                                  # the gallop: dum, da-da
            r = S.degree(bar, 4 * b, "R")
            for s, m, g in ((0, r if b % 2 == 0 else r + 7, 0.34), (2, r + 12, 0.22), (3, r + 12, 0.22)):
                S.add(S.voice("upright", m, 2 if s == 0 else 1), at(bar, 4 * b + s), g, "bass")
        for s in (0, 4, 8, 12):
            S.hit("K", bar, s, 0.42)
        for s in (4, 12):
            S.hit("SN", bar, s, 0.36, wet=0.08)
        for s in range(16):
            S.hit("SG", bar, s, 0.22 if s % 4 == 2 else 0.12)
    tune = """
F5:2 A5:2 C6:4 A5:2 C6:2 F5:4
A5:2 G5:2 F5:2 D5:2 C5:4 F5:4
D5:2 F5:2 Bb5:4 F5:2 Bb5:2 D5:4
F5:2 G5:2 F5:2 D5:2 Bb4:4 D5:4
F5:2 A5:2 C6:4 A5:2 C6:2 F5:4
C6:2 A5:2 F5:2 A5:2 C6:4 A5:4
G5:2 E5:2 C5:2 E5:2 G5:2 Bb5:2 G5:2 E5:2
C5:2 D5:2 E5:2 G5:2 C6:4 Bb5:2 G5:2
"""
    S.lead(8, tune, "flute", shift=-12, g=0.13)
    S.lead(24, tune, "flute", shift=-12, g=0.13)
    S.lead(24, tune, "flute", g=0.05, part="harmony")
    S.lead(16, """
D5:3 F5:3 A5:2 D5:3 F5:3 A5:2
A5:4 F5:4 D5:4 F5:4
D5:3 F5:3 Bb5:2 D5:3 F5:3 Bb5:2
Bb5:4 F5:4 D5:4 F5:4
C5:3 F5:3 A5:2 C5:3 F5:3 A5:2
C6:4 A5:4 F5:4 A5:4
E5:3 G5:3 Bb5:2 E5:3 G5:3 Bb5:2
C6:4 Bb5:4 G5:4 E5:4
""", "muted", shift=-12, g=0.2)
    S.pad(range(32), 1000.0, 0.05)
    return S


def t_mega():
    """Twin Towns and The Big Map: a long road ahead. Slow chords, a slide guitar, a lot of sky."""
    A = "Fadd9 Fadd9 Csus Csus Dm7 Dm7 Bbmaj9 Bbmaj9"
    B = "Bbmaj9 Bbmaj9 Fadd9 Fadd9 Gm9 Gm9 Csus C"
    S = Song("mega", " ".join([A, A, B, A]), room=1.1, trim=-0.5)
    S.pad(range(32), 1300.0, 0.1, wet=0.3)
    S.arp(range(32), steps=(0, 2, 4, 6, 8, 10, 12, 14), order=(0, 1, 2, 3, 2, 3, 1, 2), g=0.55, lo=57, echo=0.25, acc=(0, 4), wet=0.35)
    tune = """
r:4 A4:12
C5:8 A4:8
r:4 G4:12
C5:8 D5:8
r:4 F5:12
D5:8 A4:8
r:4 D5:12
C5:8 A4:8
"""
    S.slide_lead(8, tune, wet=0.5)
    S.slide_lead(24, tune, wet=0.5)
    S.slide_lead(16, """
r:4 D5:12
F5:8 A5:8
r:4 A5:12
G5:8 F5:8
r:4 D5:12
Bb4:8 A4:8
r:4 G4:12
C5:8 E5:8
""", g=0.075, wet=0.5)
    S.lead(24, tune, "vibes", g=0.06, wet=0.5, part="harmony")
    S.bass(range(4, 32), "long", g=0.28)
    S.pat("K", range(8, 32), (0, 10), 0.44)
    S.pat("SN", range(8, 32), (8,), 0.4, wet=0.3)
    S.pat("SG", range(16, 32), (2, 6, 10, 14), 0.26, wet=0.1)
    return S


TRACKS = {"intro": t_intro, "practice": t_practice, "breather": t_breather, "twodoor": t_twodoor, "twin": t_twin,
          "decoy": t_decoy, "longcon": t_longcon, "melter": t_melter, "gauntlet": t_gauntlet, "knot": t_knot,
          "restock": t_restock, "sorter": t_sorter, "park": t_park, "hoard": t_hoard, "boss": t_boss,
          "daily": t_daily, "speedrun": t_speedrun, "fog": t_fog, "melt": t_melt, "fuel": t_fuel,
          "nobrakes": t_nobrakes, "mega": t_mega}
assert list(TRACKS) == ORDER


# ------------------------------------------------------------------ the mix

def reverb(x, damp=0.35, room=0.8):
    """A small room, for the send (Schroeder's: combs in parallel, then all-passes). The loop has no start, so
    it's run in from the last two seconds first."""
    n = len(x)
    warm = min(n, 2 * mt.SR)
    out = [0.0] * n
    for d in (607, 646, 695, 738, 774, 811):
        buf = [0.0] * d
        f = 0.0
        i = 0
        for src, keep in ((x[n - warm:], False), (x, True)):
            for j, v in enumerate(src):
                y = buf[i]
                f = y * (1.0 - damp) + f * damp
                buf[i] = v + f * room
                i += 1
                if i == d:
                    i = 0
                if keep:
                    out[j] += y
    for d in (302, 240, 185):
        buf = [0.0] * d
        i = 0
        for src, keep in ((out[n - warm:], False), (out, True)):
            res = [0.0] * len(src)
            for j, v in enumerate(src):
                y = buf[i]
                buf[i] = v + y * 0.5
                i += 1
                if i == d:
                    i = 0
                res[j] = y - v
            if keep:
                out = res
    return out


BANDS = [63.0, 125.0, 250.0, 500.0, 1000.0, 2000.0, 4000.0, 8000.0]


def octaves(x, sr, spans):
    """Each octave's share of the energy, in dB, over the stretches `spans` (in samples)."""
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
    """Three six-second stretches: early, middle and late."""
    return [(int(n * k), min(n, int(n * k) + 6 * sr)) for k in (0.16, 0.45, 0.8)]


def read_mono(path):
    w = wave.open(path, "rb")
    ch, sr, n = w.getnchannels(), w.getframerate(), w.getnframes()
    raw = struct.unpack("<%dh" % (n * ch), w.readframes(n))
    w.close()
    if ch == 2:
        return [(raw[2 * i] + raw[2 * i + 1]) / 65536.0 for i in range(n)], sr
    return [v / 32768.0 for v in raw], sr


def reference():
    """What the tracks are held to: audio/sunrise.wav's level and its energy per octave."""
    cache = os.path.join(mt.ROOT, "build", "music", "reference.json")
    src = os.path.join(mt.ROOT, "audio", "sunrise.wav")
    if os.path.exists(cache) and os.path.getmtime(cache) > os.path.getmtime(src):
        return json.load(open(cache))
    x, sr = read_mono(src)
    ref = {"rms": mt.rms_db(x[::3]), "bands": octaves(x, sr, spans_of(len(x), sr))}
    os.makedirs(os.path.dirname(cache), exist_ok=True)
    json.dump(ref, open(cache, "w"))
    return ref


EQ = [(60.0, 2.5, 0.9), (400.0, -2.5, 0.8), (3000.0, 1.5, 0.8)]      # (tools/make_sunrise.py's)
BELOW = 1.0           # dB under sunrise: these sit under a puzzle, and most are steadier than it is


def master(S, ref):
    """The room, then the coat every track wears (tools/lofi.py): tone pulled to Lightbox's, top rolled off,
    tape warble, hiss and crackle, and the level well under the puzzle."""
    N, SR = mt.N, mt.SR
    x = list(S.buf)
    if S.room:
        wet = reverb(list(S.send))
        dry_e = sum(v * v for v in S.send[::7]) + 1e-12
        wet_e = sum(v * v for v in wet[::7]) + 1e-12
        g = S.room * 0.55 * math.sqrt(dry_e / wet_e)
        for i in range(N):
            x[i] += wet[i] * g
    chans = [x]
    moves = lofi.coat(chans, SR, octaves, spans_of(N, SR), mt.peak_eq, BANDS, "last mile " + S.name, top=S.top, dull=S.dull, trim=S.trim)
    return chans[0], moves


def write_mono(path, x):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    w = wave.open(path, "wb")
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(mt.SR)
    w.writeframes(struct.pack("<%dh" % len(x), *[int(max(-1.0, min(1.0, v)) * 32767) for v in x]))
    w.close()


def build(name):
    mt.RNG.seed("last mile " + name)
    _kit.clear()
    ref = reference()
    S = TRACKS[name]()
    S.catch()
    x, cuts = master(S, ref)
    path = os.path.join(OUT, name + ".wav")
    write_mono(path, x)
    bands = octaves(x, mt.SR, spans_of(mt.N, mt.SR))
    tot = sum(S.energy.values()) + 1e-12
    bar_n = mt.N // mt.BARS
    lines = ["%-9s %.3fs  peak %.2f  loudness %.1f dB (aim %.1f)  seam %.4f -> %.4f  %d KB" % (
        name, mt.N / mt.SR, max(map(abs, x)), mt.rms_db(x[::3]), lofi.RMS + S.trim, x[-1], x[0], os.path.getsize(path) // 1024)]
    lines.append("   by section: " + "  ".join("%.1f" % mt.rms_db(x[k * 8 * bar_n:(k + 1) * 8 * bar_n:3]) for k in range(4)) + " dB")
    lines.append("   parts (share of what was played): " + "  ".join("%s %.0f" % (p, 10.0 * math.log10(e / tot)) for p, e in sorted(S.energy.items(), key=lambda kv: -kv[1])))
    lines.append("   octaves vs the target (between Robggle's and the old), 63 Hz to 8 kHz: " + " ".join("%+.0f" % (bands[k] - lofi.TARGET[k]) for k in range(8)) + ("   (eq: " + ", ".join(cuts) + ")" if cuts else ""))
    if S.odd:
        lines.append("   long notes outside their chord (%d): %s" % (len(S.odd), "; ".join(S.odd[:12])))
    return "\n".join(lines)


# ------------------------------------------------------------------ the medley

MEDLEY_EACH = 6           # bars from one track's entrance to the next's
MEDLEY_FROM = 10          # the bar of each track it comes in on (so you hear the end of its A and the top of its B)
BLEND = 2                 # bars the game's blend takes (scripts/music.gd: the same shape as here)


def medley():
    """A stretch of each track in ORDER, blended on the bar as scripts/music.gd does it: the new one fades in
    over a bar with its bass held back, they swap basses on the bar line, the old one fades out over the next."""
    SR = mt.SR
    bar = mt.N / mt.BARS
    total = int(round((MEDLEY_EACH * len(ORDER) + BLEND) * bar))
    out = [0.0] * total
    a = mt.lp_coef(320.0)
    for k, name in enumerate(ORDER):
        x, _ = read_mono(os.path.join(OUT, name + ".wav"))
        t0 = int(round(k * MEDLEY_EACH * bar))
        src0 = int(round(MEDLEY_FROM * bar))
        n = int(round((MEDLEY_EACH + BLEND) * bar))
        one = int(bar)
        beat = one // 4
        lp = 0.0
        for i in range(n):
            v = x[(src0 + i) % len(x)]
            lp += a * (v - lp)
            thin = v - lp                                   # (the track with its bass held back)
            if k and i < one:                               # coming in
                v = thin * math.sin(0.5 * math.pi * i / one)
            elif k and i < one + beat:                      # the swap, on the bar line
                u = (i - one) / beat
                v = thin * (1.0 - u) + v * u
            j = i - (n - one)
            if j >= 0:                                      # going out: its bass first, then the rest
                if k < len(ORDER) - 1:
                    u = min(1.0, j / beat)
                    v = v * (1.0 - u) + thin * u
                v *= math.cos(0.5 * math.pi * min(1.0, j / one))
            if t0 + i < total:
                out[t0 + i] += v
        print("%6.1fs  %s" % ((t0 + (one if k else 0)) / SR, name))
    peak = max(map(abs, out))
    out = [v * min(1.0, 0.95 / peak) for v in out]
    tmp = os.path.join(mt.ROOT, "build", "music", "medley.wav")
    write_mono(tmp, out)
    dst = os.path.join(mt.ROOT, "build", "music_medley.m4a")
    subprocess.check_call(["afconvert", "-f", "m4af", "-d", "aac", "-b", "64000", tmp, dst])
    print("wrote build/music_medley.m4a (%.0fs)" % (total / SR))


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--medley" in sys.argv:
        medley()
        sys.exit(0)
    names = args or ORDER
    for n in names:
        assert n in TRACKS, "no track called " + n
    reference()
    if len(names) == 1:
        print(build(names[0]))
    else:
        import multiprocessing
        with multiprocessing.get_context("fork").Pool(min(len(names), max(1, (os.cpu_count() or 4) - 2))) as pool:
            for report in pool.imap(build, names):
                print(report, flush=True)
    print("wrote %d track(s) to audio/music/" % len(names))
