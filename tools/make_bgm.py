#!/usr/bin/env python3
"""Composes and renders the background music: the map's (audio/sunrise.wav) and one for each kind of puzzle
(audio/music/<name>.wav). Every one is a variation on the title theme's hook, played by the theme's band.

    python3 tools/make_bgm.py                  # everything, a few at a time
    python3 tools/make_bgm.py sunrise boss     # just these
    python3 tools/make_bgm.py --medley         # build/music_medley.m4a: a stretch of each, blended as the game does

then `godot --headless --import`.

WHY (Steven, 2026-11-24, after three passes of softening the old tracks): "theme is great but level/map music is
still too lo-fi for what we're doing. you might need to really rethink our approach here and make something that
carries the fun of the game, stays catchy, avoids being too repetitive, and can have lots of variations with an
iconic catchy motif."

THE MOTIF
The title theme's first bar (tools/make_theme.py A1): up the chord and back down, F A C C, A C A F, in a lilt of
2 1 1 4 | 2 1 1 4 sixteenths. Written here as steps up and down the chord (MOTIF), so it sits on any chord: it is
always the same shape, so it's always recognisable. Every track states it, and changes it (OPS): turned upside
down, backwards, syncopated, in even 8ths, stretched over two bars, chopped into a call and an answer, dotted in
threes against the four, leaping. Between statements each track has its own lines, made fresh from its own seed
(answer()), so no two tracks share more than the motif and the band.

THE BAND (the second one, 2026-11-24: Steven picked from a sampler of six palettes, "1,2, maybe a hint of 5")
The handheld: a soft pulse-wave lead (filtered: it hums, it doesn't buzz) and a bubbly triangle arpeggio. The
mallets: vibes, and a marimba going round the chord in 8ths, each piece in its own order. A hint of the jazz
combo: a walking upright bass in the middle sections, electric piano chords, a muted trumpet answering. (The
first band, the title theme's electro swing one, gave every piece its own groove and big breakdowns, and the
blend from the map into a job lost its flow: "it feels less flow state-like".)

THE FORM
120 BPM, F major (the boss in D minor), 48 bars. ONE groove under everything, map and jobs alike, so a blend
never changes the feel: a soft kick on every beat, a 16th shaker leaning on the off-beats, brushes on two and
four (busier puzzles add a deeper kick and 8th hats). Six eight-bar sections that swell and settle but never
drop out: A (the motif on the lead), A2 (bubbles, a harmony, the trumpet's answers), B (other chords, the motif
traded with the second voice, the bass walking), C (the motif slowed on the second voice, the marimba resting),
A3 (everything, the tune doubled on vibes), OUT (the motif turned round, back to the top). Each section ends on
the catch every piece shares (tools/lofi.py: a tom fill, knock knock, ding... dong).

THE COAT
The same as the title theme's (tools/lofi.py), which Steven liked: warm, the sizzle off the top, a touch of tape.

All of it composed as code: I can't hear it. Levels, timing and chord fit are checked numerically; how it
sounds is Steven's call.
"""
import math, os, random, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_theme as mt
import make_tracks as T          # (its instruments, chord helpers, mixer and master; it sets 104 BPM on import...)
import lofi

BPM, BARS = 120, 48
mt.setup(bpm=BPM, bars=BARS, sr=24000, swing=0.16)       # (...so this comes after it)

midi, hz, at = mt.midi, mt.hz, T.at
pcs, parse = T.pcs, T.parse
OUT = T.OUT
SUNRISE = os.path.join(mt.ROOT, "audio", "sunrise.wav")

# The brass section and the house kick, which the puzzle tracks' kit didn't have.
T.INST["brass"] = lambda f, d, x: mt.brass(f, d * 0.92, fall=5.0 if x == "fall" else 0.0)
T.G["brass"] = 0.2
# The handheld's voices: a soft quarter-ish pulse wave, filtered so it hums rather than buzzes (Steven's lesson
# on the first title theme: bare pulse waves above ~700 Hz read as piercing), and a round triangle-ish blip.
T.INST["pulse"] = lambda f, d, x: mt.horn(f, d * 0.88, "square", fc_hi=1900.0, fc_lo=1500.0, att=0.008, rel=0.08, vib=0.004, sus=0.75)
T.INST["tri"] = lambda f, d, x: mt.boop(f, 0.22)
T.G.update({"pulse": 0.11, "tri": 0.25})

# ------------------------------------------------------------------ the motif and what's done to it

# (step up or down the chord from where it starts, or None for a rest; length in 16ths)
MOTIF = [(0, 2), (1, 1), (2, 1), (2, 4), (1, 2), (2, 1), (1, 1), (0, 4)]

OPS = {
    "state":  MOTIF,
    "invert": [(-c, n) for c, n in MOTIF],
    "retro":  [(0, 4), (1, 1), (2, 1), (1, 2), (2, 4), (2, 1), (1, 1), (0, 2)],
    "sync":   [(None, 1), (0, 2), (1, 1), (2, 4), (1, 2), (2, 1), (1, 1), (0, 4)],
    "even":   [(0, 2), (1, 2), (2, 2), (2, 2), (1, 2), (2, 2), (1, 2), (0, 2)],
    "frag":   [(0, 2), (1, 1), (2, 1), (2, 4), (None, 8)],                     # the call alone
    "echo":   [(None, 8), (1, 2), (2, 1), (1, 1), (0, 4)],                     # the answer alone
    "dotted": [(0, 3), (1, 3), (2, 3), (2, 3), (1, 4)],                        # three against four
    "leap":   [(0, 2), (2, 1), (4, 1), (4, 4), (2, 2), (4, 1), (2, 1), (0, 4)],
    "climb":  [(0, 2), (1, 1), (2, 1), (3, 4), (2, 2), (3, 1), (2, 1), (1, 4)],
    "stab":   [(0, 2), (None, 2), (2, 2), (None, 2), (1, 2), (2, 2), (None, 2), (0, 2)],
}
# Two bars: the motif slowed to half speed.
AUG = [(0, 4), (1, 2), (2, 2), (2, 8), (1, 4), (2, 2), (1, 2), (0, 8)]


def ladder(ch, lo=50, hi=92):
    """Every note of chord `ch` between lo and hi, low to high."""
    p = pcs(ch)
    return [m for m in range(lo, hi) if m % 12 in p]


def nearest(lst, m):
    return min(range(len(lst)), key=lambda i: (abs(lst[i] - m), lst[i]))


# ------------------------------------------------------------------ the tracks

# A track: its grooves, chords, voices and character. Keys:
#   a, b      the A and B sections' chords (eight a bar; "X|Y" changes at the half)
#   groove    the drums and bass (GROOVES), per section if a list of six
#   lead      the A sections' voice; lead_b the B section's; ans the voice that answers
#   comp      the chords' voice and how ("chick" offbeat chops, "rhodes", "nylon", "pizz", "organ", "mute_gtr")
#   ops       the motif's treatment in A, A2, B, BRK, A3, OUT (two each: the phrase's first half, its second)
#   energy    0..3 per section
#   hi        where the tune sits (MIDI note it starts near)
#   seed      the answering lines' seed (by default the name)
#   trick     the flavour's own idea (see trick())
#   trim, top, room, dull   the master (as tools/make_tracks.py)
A_HOME = "F Dm Gm C F Dm Bb|C F"
SPEC = {
    "sunrise": dict(a="F Dm Bb C F Dm Bb|C F", b="Dm Am Bb F Gm C Bb|C C7", groove="swing",
                    lead="clarinet", lead_b="muted", ans="muted", comp="chick", hi=65,
                    ops=["state state", "state sync", "frag echo", "aug -", "state leap", "invert retro"],
                    energy=[1, 2, 2, 1, 3, 2], note="the map: the theme's own band, swinging"),
    "intro": dict(a="F F Bb Bb Dm Dm Bb C", b="Bb C Am Dm Gm C F F", groove="swing",
                  lead="vibes", lead_b="clarinet", ans="kalimba", comp="rhodes", hi=72,
                  ops=["frag frag", "state state", "state echo", "aug -", "state climb", "even state"],
                  energy=[0, 1, 1, 0, 2, 1], note="new things, gently: the call first, the whole motif later"),
    "practice": dict(a="F Dm Bb C F Dm Bb|C F", b="Gm C Am Dm Gm C F F", groove="two",
                     lead="clarinet", lead_b="vibes", ans="muted", comp="chick", hi=65,
                     ops=["state state", "state sync", "frag echo", "even -", "state leap", "retro state"],
                     energy=[1, 2, 2, 1, 2, 2], note="a jaunty two-step"),
    "breather": dict(a="Fmaj7 Dm7 Bbmaj7 C69 Fmaj7 Dm7 Bbmaj7 C69", b="Bbmaj7 Am7 Gm7 C69 Bbmaj7 Am7 Gm7 C", groove="half",
                     lead="flute", lead_b="vibes", ans="kalimba", comp="nylon", hi=72,
                     ops=["aug -", "state retro", "frag echo", "aug -", "state state", "aug -"],
                     energy=[0, 1, 1, 0, 1, 1], trim=-1.0, note="room to breathe: half time, the motif slowed"),
    "twodoor": dict(a="F C Dm Bb F C Bb|C F", b="Dm Am Bb F Dm Am Bb C", groove="two",
                    lead="clarinet", lead_b="muted", ans="muted", comp="chick", hi=65, trick="calls",
                    ops=["frag echo", "frag echo", "state state", "frag -", "frag echo", "frag echo"],
                    energy=[1, 2, 2, 1, 3, 2], note="two doors: every motif split between clarinet and trumpet"),
    "twin": dict(a="F Am Bb C F Am Bb|C F", b="Dm Bb C F Dm Bb Gm C", groove="swing",
                 lead="clarinet", lead_b="vibes", ans="vibes", comp="rhodes", hi=65, trick="thirds",
                 ops=["state state", "state invert", "state retro", "aug -", "state invert", "retro state"],
                 energy=[1, 2, 2, 1, 3, 2], note="two of everything: the tune in thirds, then mirrored"),
    "decoy": dict(a="F Dm Bb C F Dm Gm C", b="Am Dm Bb C Am Dm Gm C", groove="house",
                  lead="muted", lead_b="clarinet", ans="clarinet", comp="mute_gtr", hi=67, trick="swerve",
                  ops=["state invert", "sync invert", "frag echo", "even -", "state invert", "invert state"],
                  energy=[1, 2, 2, 1, 3, 2], note="it sets off one way and swerves: every second motif turns over"),
    "longcon": dict(a="Dm Bb F C Dm Bb F C", b="Gm Bb F C Gm Bb C C", groove="half",
                    lead="sax", lead_b="clarinet", ans="vibes", comp="rhodes", hi=62,
                    ops=["aug -", "aug -", "state state", "frag -", "aug -", "state retro"],
                    energy=[1, 1, 2, 1, 3, 2], note="the long con: the motif at half speed, a layer every eight bars"),
    "melter": dict(a="F C Dm Bb F C Bb C", b="Dm Bb F C Dm Bb Gm C", groove="house",
                   lead="kalimba", lead_b="marimba", ans="vibes", comp="pizz", hi=72, trick="arp",
                   ops=["even state", "even sync", "frag echo", "even -", "even leap", "state even"],
                   energy=[1, 2, 2, 1, 3, 2], note="melting: a five-step arpeggio slipping against the bar"),
    "gauntlet": dict(a="Dm Bb C F Dm Bb C C", b="Gm Dm Bb C Gm Dm Bb C", groove="house",
                     lead="clarinet", lead_b="muted", ans="muted", comp="chick", hi=65, trick="drive",
                     ops=["state sync", "state leap", "even even", "stab -", "leap sync", "state state"],
                     energy=[2, 3, 2, 2, 3, 3], note="no letup: house kick, driving 16ths, the brass in"),
    "knot": dict(a="F Bb Dm C F Bb Gm C", b="Bb F Gm Dm Bb F C C", groove="swing",
                 lead="marimba", lead_b="clarinet", ans="pizz", comp="nylon", hi=72,
                 ops=["dotted dotted", "dotted state", "frag echo", "dotted -", "dotted leap", "dotted dotted"],
                 energy=[1, 2, 2, 1, 2, 2], note="tangled: the motif dotted, three against four"),
    "restock": dict(a="F Bb C F F Bb C F", b="Dm Gm C F Dm Gm Bb C", groove="two",
                    lead="banjo", lead_b="clarinet", ans="pizz", comp="chick", hi=67, trick="stops",
                    ops=["stab state", "stab state", "frag echo", "stab -", "state stab", "stab stab"],
                    energy=[1, 2, 2, 1, 3, 2], note="stop and refill: the band drops out on the last beat of a bar"),
    "sorter": dict(a="F Dm Bb C F Dm Bb C", b="Gm Am Bb C Gm Am Bb C", groove="shuffle",
                   lead="vibes", lead_b="clarinet", ans="marimba", comp="rhodes", hi=70,
                   ops=["state climb", "state state", "frag echo", "even -", "climb state", "retro state"],
                   energy=[1, 2, 2, 1, 3, 2], note="sorting: rolling triplet shuffle under it"),
    "park": dict(a="Fmaj7 C7 Dm7 Bbmaj7 Fmaj7 C7 Gm7 C7", b="Bbmaj7 Am7 Gm7 C7 Bbmaj7 Am7 Gm7 C7", groove="swing",
                 lead="sax", lead_b="muted", ans="vibes", comp="rhodes", hi=63, trick="park",
                 ops=["state frag", "state state", "frag echo", "aug -", "state state", "frag state"],
                 energy=[1, 2, 2, 1, 3, 2], note="park it: the motif is set down half-way and picked up later"),
    "hoard": dict(a="F Bb C F Dm Bb C C", b="Dm Gm Bb C Dm Gm A7 A7", groove="march",
                  lead="lowbrass", lead_b="bassoon", ans="brass", comp="chick", hi=58, trick="big",
                  ops=["even state", "state leap", "stab stab", "even -", "leap state", "state even"],
                  energy=[2, 3, 2, 2, 3, 3], note="the big warehouse: a brass band"),
    "boss": dict(a="Dm Dm Gm A7 Dm Bb Gm A7", b="Bb Gm Dm A7 Bb Gm Bb|A7 Dm", groove="tango",
                 lead="muted", lead_b="bassoon", ans="clarinet", comp="pizz", hi=62, trick="sneer",
                 ops=["state sync", "invert state", "frag echo", "aug -", "state leap", "invert retro"],
                 energy=[1, 2, 2, 1, 3, 2], note="the Baron: D minor, a tango, a sneering muted trumpet"),
    "daily": dict(a="F Am Bb C F Am Gm C", b="Dm Bb F C Dm Bb Gm C", groove="two",
                  lead="clarinet", lead_b="vibes", ans="kalimba", comp="nylon", hi=65,
                  ops=["state state", "sync state", "frag echo", "aug -", "state climb", "retro state"],
                  energy=[1, 2, 2, 1, 2, 2], note="the daily: bright and tidy"),
    "speedrun": dict(a="Dm Bb F C Dm Bb F C", b="Gm Bb F C Gm Bb C C", groove="house",
                     lead="muted", lead_b="clarinet", ans="brass", comp="chick", hi=67, trick="drive",
                     ops=["even even", "sync even", "stab stab", "even -", "even leap", "even even"],
                     energy=[2, 3, 3, 2, 3, 3], note="against the clock: the motif in even 8ths, ticking 16ths"),
    "fog": dict(a="Dm7 Bbmaj7 Fmaj7 C69 Dm7 Bbmaj7 Gm7 C69", b="Bbmaj7 Fmaj7 Gm7 Dm7 Bbmaj7 Fmaj7 Gm7 C", groove="half",
                lead="flute", lead_b="vibes", ans="vibes", comp="rhodes", hi=70, top=2200.0, trim=-1.5, room=1.0,
                ops=["aug -", "frag echo", "frag echo", "aug -", "state state", "aug -"],
                energy=[0, 1, 1, 0, 2, 1], note="fog: everything heard through it"),
    "melt": dict(a="F Dm Bb C F Dm Gm C", b="Dm Am Bb F Gm Dm Bb C", groove="shuffle",
                 lead="wobbly", lead_b="steel", ans="steel", comp="rhodes", hi=67,
                 ops=["state sync", "state state", "frag echo", "aug -", "state leap", "retro state"],
                 energy=[1, 2, 2, 1, 3, 2], note="the heat: a wobbly lead and steel drums"),
    "fuel": dict(a="F Dm Bb C F Dm Bb C", b="Gm C F Dm Gm C Bb C", groove="two",
                 lead="clarinet", lead_b="muted", ans="vibes", comp="chick", hi=65, trick="sputter", trim=-1.5,
                 ops=["frag frag", "state frag", "frag echo", "frag -", "state state", "frag frag"],
                 energy=[1, 1, 2, 1, 2, 1], note="running on fumes: the band keeps sputtering out"),
    "nobrakes": dict(a="F C Dm Bb F C Bb C", b="Dm Bb F C Dm Bb C C", groove="gallop",
                     lead="banjo", lead_b="clarinet", ans="muted", comp="chick", hi=67, trick="drive",
                     ops=["even leap", "even sync", "even even", "stab -", "leap even", "even even"],
                     energy=[2, 3, 3, 2, 3, 3], note="no brakes: a galloping bass and runaway banjo"),
    "mega": dict(a="F C Dm Bb F C Bb C", b="Bb F Gm Dm Bb F Gm C", groove="swing",
                 lead="sax", lead_b="clarinet", ans="brass", comp="rhodes", hi=63, room=0.9,
                 ops=["aug -", "state state", "state echo", "aug -", "leap state", "aug -"],
                 energy=[1, 2, 2, 1, 3, 2], note="the big map: wide, the motif broad and slow, then the band"),
}
# The voices, now (2026-11-24, the second band): the pulse lead or the vibes carry the motif, the muted trumpet
# answers, and a piece's own flavour picks among them. `lift`: 0 the quiet ones, 1, 2 the busy ones. `order`:
# the marimba's path round the chord.
VOICES = {
    "sunrise":  dict(lead="pulse", lead_b="vibes", ans="muted", lift=1, order=(0, 2, 1, 3, 2, 1, 3, 2)),
    "intro":    dict(lead="vibes", lead_b="pulse", ans="muted", lift=0, order=(0, 1, 2, 3, 2, 1, 2, 3)),
    "practice": dict(lead="pulse", lead_b="vibes", ans="muted", lift=1, order=(0, 2, 3, 1, 0, 2, 3, 1)),
    "breather": dict(lead="vibes", lead_b="kalimba", ans="muted", lift=0, order=(0, 2, 1, 2, 0, 3, 1, 2)),
    "twodoor":  dict(lead="pulse", lead_b="vibes", ans="muted", lift=1, order=(0, 3, 1, 2, 0, 3, 1, 2)),
    "twin":     dict(lead="pulse", lead_b="vibes", ans="vibes", lift=1, order=(0, 2, 1, 3, 3, 1, 2, 0)),
    "decoy":    dict(lead="pulse", lead_b="vibes", ans="muted", lift=1, order=(0, 1, 2, 3, 3, 2, 1, 0)),
    "longcon":  dict(lead="vibes", lead_b="muted", ans="pulse", lift=1, order=(0, 2, 0, 3, 0, 1, 0, 2)),
    "melter":   dict(lead="pulse", lead_b="vibes", ans="muted", lift=1, order=(0, 1, 2, 3, 1, 2, 3, 0)),
    "gauntlet": dict(lead="pulse", lead_b="vibes", ans="muted", lift=2, order=(0, 2, 1, 3, 0, 2, 1, 3)),
    "knot":     dict(lead="vibes", lead_b="pulse", ans="muted", lift=1, order=(0, 2, 1, 0, 3, 1, 2, 3)),
    "restock":  dict(lead="pulse", lead_b="vibes", ans="muted", lift=1, order=(0, 2, 3, 2, 0, 2, 3, 2)),
    "sorter":   dict(lead="vibes", lead_b="pulse", ans="muted", lift=1, order=(0, 1, 2, 3, 0, 1, 2, 3)),
    "park":     dict(lead="pulse", lead_b="muted", ans="vibes", lift=1, order=(0, 2, 1, 3, 2, 3, 1, 2)),
    "hoard":    dict(lead="pulse", lead_b="muted", ans="muted", lift=2, order=(0, 3, 2, 1, 0, 3, 2, 1)),
    "boss":     dict(lead="muted", lead_b="pulse", ans="vibes", lift=1, order=(0, 1, 2, 1, 0, 1, 3, 1)),
    "daily":    dict(lead="vibes", lead_b="pulse", ans="muted", lift=1, order=(0, 2, 1, 3, 2, 1, 3, 2)),
    "speedrun": dict(lead="pulse", lead_b="vibes", ans="muted", lift=2, order=(0, 1, 2, 3, 2, 1, 0, 1)),
    "fog":      dict(lead="vibes", lead_b="kalimba", ans="muted", lift=0, order=(0, 2, 1, 3, 0, 2, 1, 3)),
    "melt":     dict(lead="pulse", lead_b="vibes", ans="muted", lift=1, order=(0, 3, 2, 1, 2, 3, 0, 1)),
    "fuel":     dict(lead="pulse", lead_b="vibes", ans="muted", lift=0, order=(0, 2, 1, 3, 2, 1, 3, 2)),
    "nobrakes": dict(lead="pulse", lead_b="vibes", ans="muted", lift=2, order=(0, 1, 2, 3, 3, 2, 1, 0)),
    "mega":     dict(lead="vibes", lead_b="pulse", ans="muted", lift=1, order=(0, 2, 3, 1, 2, 0, 3, 1)),
}
for _n, _v in VOICES.items():
    SPEC[_n].update(_v)
    SPEC[_n]["hi"] = 67 if _v["lead"] == "pulse" else (72 if _v["lead"] in ("vibes", "kalimba") else 64)
    SPEC[_n]["ops"] = [o.replace("aug -", "state state") if i != 3 else o for i, o in enumerate(SPEC[_n]["ops"])]

ORDER = ["sunrise"] + T.ORDER
assert set(SPEC) == set(ORDER), set(SPEC) ^ set(ORDER)

# The tune's parts, and where they sit: this far under the drums, in energy, as the title theme's clarinet does
# (about 6 dB; a touch less, so the motif is always there to hear).
TUNE = ("lead", "harmony", "answer")
TUNE_UNDER_DRUMS = 5.0

# The section each eight bars is: its role, and which chords it takes.
ROLES = ["A", "A2", "B", "C", "A3", "OUT"]


def chords_of(sp):
    a, b = sp["a"].split(), sp["b"].split()
    assert len(a) == len(b) == 8, sp["note"]
    return a + a + b + b + a + a


# ------------------------------------------------------------------ playing it

class Piece(T.Song):
    def __init__(self, name):
        sp = SPEC[name]
        super().__init__(name, " ".join(chords_of(sp)), room=sp.get("room", 0.55), trim=sp.get("trim", 0.0),
                         top=sp.get("top", 9500.0))
        self.sp = sp
        self.rng = random.Random("last mile bgm " + name)
        self.last_note = None
        self.lg = 1.0            # the tune's level (build() sets it so the tune sits as the theme's does)

    def add(self, item, t, gain, part="", wet=0.0):
        if part in TUNE:
            gain *= self.lg
        super().add(item, t, gain, part, wet)

    # -- the tune

    def cells(self, inst, bar, cells, near, g, part="lead", wet=0.25, shift=0, harm=None, octave=None):
        """Plays a list of (step up/down the chord, 16ths) from `bar`, starting near note `near`. Returns the
        last note played."""
        step = 0
        last = None
        base_bar = bar
        for c, ln in cells:
            b, s = base_bar + step // 16, step % 16
            if c is not None:
                lad = ladder(self.chord(b, s))
                i = nearest(lad, near) + c
                m = lad[max(0, min(len(lad) - 1, i))] + shift
                self.note(inst, m, ln, b, s, g, part, wet)
                if harm:
                    low = mt.third_below(m)
                    if low is not None and low % 12 in pcs(self.chord(b, s)) + [x % 12 for x in (m - 3, m - 4)]:
                        self.note(harm[0], low, ln, b, s, harm[1], "harmony", wet)
                if octave:
                    self.note(octave[0], m + 12, ln, b, s, octave[1], "harmony", wet)
                last = m
            step += ln
        return last

    def answer(self, inst, bar, nbars, near, g, part="lead", end_long=True):
        """A line of its own between the motifs: stepwise through the scale, chord notes on the beats, ending on
        a chord note (held, if `end_long`)."""
        rhythms = [[2, 1, 1, 2, 2, 2, 2, 4], [2, 2, 2, 2, 4, 4], [3, 3, 2, 2, 2, 4], [2, 1, 1, 4, 2, 2, 4],
                   [1, 1, 2, 2, 2, 4, 4], [4, 2, 2, 2, 2, 4], [2, 2, 1, 1, 2, 4, 4]]
        scale = {5, 7, 9, 10, 0, 2, 4}
        m = near
        direction = self.rng.choice((-1, 1))
        for k in range(nbars):
            b = bar + k
            r = self.rng.choice(rhythms)
            if k == nbars - 1 and end_long:
                r = r[:len(r) // 2]
                r = r + [16 - sum(r)]
            step = 0
            for j, ln in enumerate(r):
                ch = self.chord(b, step)
                tones = pcs(ch)
                pool = sorted(scale | set(tones))
                if self.rng.random() < 0.3:
                    direction = -direction
                if m > near + 7:
                    direction = -1
                elif m < near - 7:
                    direction = 1
                # The next note in the scale that way (or a skip of two), on a chord note if it's on a beat.
                cand = [x for x in range(m - 5, m + 6) if x % 12 in pool and (x - m) * direction > 0]
                if not cand:
                    cand = [x for x in range(m - 5, m + 6) if x % 12 in pool and x != m]
                cand.sort(key=lambda x: abs(x - m))
                nxt = cand[min(len(cand) - 1, self.rng.choice((0, 0, 0, 1)))]
                if step % 4 == 0 or ln >= 4 or j == len(r) - 1:
                    lad = ladder(ch)
                    nxt = lad[nearest(lad, nxt)]
                if self.rng.random() < 0.12 and j not in (0, len(r) - 1):
                    step += ln                                   # (a breath)
                    continue
                self.note(inst, nxt, ln, b, step, g, part, 0.25)
                m = nxt
                step += ln
        return m

    def phrase(self, sec, bar, inst, ops, near, g, part="lead", harm=None, octave=None):
        """Eight bars of tune: motif, motif again on the next chord, an answering line, the motif changed, the
        same again, a run to the cadence, and the held note the catch plays over."""
        o1, o2 = ops.split()
        if o1 == "aug":
            self.cells(inst, bar, AUG, near, g, part, harm=harm, octave=octave)
        else:
            self.cells(inst, bar, OPS[o1], near, g, part, harm=harm, octave=octave)
            self.cells(inst, bar + 1, OPS[o1], near, g, part, harm=harm, octave=octave)
        m = self.answer(inst, bar + 2, 2, near, g, part)
        if o2 == "-":
            self.cells(inst, bar + 4, AUG, near + 2, g, part, harm=harm, octave=octave)
        else:
            self.cells(inst, bar + 4, OPS[o2], near, g, part, harm=harm, octave=octave)
            self.cells(inst, bar + 5, OPS[o2], near + (2 if self.sp.get("trick") != "swerve" else -2), g, part, harm=harm, octave=octave)
        m = self.answer(inst, bar + 6, 1, near + 3, g, part, end_long=False)
        lad = ladder(self.chord(bar + 7, 0))
        self.note(inst, lad[nearest(lad, near)], 8, bar + 7, 0, g, part, 0.3)

    # -- the band (Steven, 2026-11-24, from a sampler of six palettes: "1,2, maybe a hint of 5": the handheld
    # pulse-wave lead, the mallets' steady pulse, a hint of the jazz combo)

    def drums(self, bar, e):
        """One groove for every piece, map and jobs alike, so a blend from one to another never changes the
        feel under you: a soft kick on every beat, a 16th shaker leaning on the off-beats, brushes on two and
        four, a rim now and then. Busier puzzles (`e` 2) add a deeper kick on one and three and 8th hats;
        quieter ones (`e` 0) take the shaker down."""
        self.pat("K", [bar], (0, 4, 8, 12), 0.5)
        self.pat("SG", [bar], range(16), 0.22 if e == 0 else 0.3, acc={s: 1.7 for s in range(2, 16, 4)})
        self.pat("BR", [bar], (4, 12), 0.5, wet=0.1)
        if bar % 2 == 1:
            self.hit("RIM", bar, 14, 0.22, wet=0.1)
        if e >= 2:
            self.pat("HK", [bar], (0, 8), 0.32)
            self.pat("HH", [bar], range(0, 16, 2), 0.3, acc={2: 1.3, 6: 1.3, 10: 1.3, 14: 1.3})

    def bassline(self, sec, bar):
        """8ths on the root (the mallets' pulse) in the A sections; it walks (the jazz) in B and C."""
        if ROLES[sec] in ("B", "C"):
            self.bass([bar], "walk", "upright", g=0.58)
        else:
            self.bass([bar], [(s, "R" if s % 8 else "R", 2) if s % 4 != 2 else (s, "8" if s == 6 else "5", 2) for s in range(0, 16, 2)], "upright", g=0.42)

    def ostinato(self, bar, e, on=True, bubbles=True):
        """The mallets: marimba 8ths round the chord in this piece's own order; and the handheld's bubbly
        triangle arpeggio an octave up, a step behind."""
        order = self.sp.get("order", (0, 2, 1, 3, 2, 1, 3, 2))
        if on:
            self.arp([bar], "marimba", steps=tuple(range(0, 16, 2)), order=order, g=0.17, lo=60, echo=0, acc=(0, 4))
        if bubbles:
            self.arp([bar], "tri", steps=(1, 3, 5, 7, 9, 11, 13, 15), order=tuple(reversed(order)), g=0.08, lo=72, echo=0, acc=())

    def keys(self, bar, light=False):
        """The jazz hint: electric piano, a few soft chords a bar."""
        self.comp([bar], "rhodes", hits=((0, 3), (7, 2), (10, 4)) if not light else ((0, 12),), g=0.07)

    # -- the whole piece

    def play(self):
        """Six sections of eight bars, all on the same groove: A (the motif on the lead), A2 (bubbles and a
        harmony in), B (other chords, the motif traded with the muted trumpet), C (the motif slowed on the
        vibes, the marimba resting), A3 (everything, the tune doubled), OUT (the motif turned round). Nothing
        drops out under you: it swells and settles."""
        sp = self.sp
        trick = sp.get("trick")
        e = sp.get("lift", 1)
        for sec in range(6):
            role = ROLES[sec]
            b0 = 8 * sec
            for bar in range(b0, b0 + 8):
                self.drums(bar, e)
                self.bassline(sec, bar)
                self.ostinato(bar, e, on=role != "C", bubbles=role in ("A2", "B", "A3") or e >= 2)
                if role in ("B", "C", "A3") or e == 0:
                    self.keys(bar, light=role == "C")
                if role in ("A", "C", "OUT"):
                    self.pad([bar], 900.0, g=0.05)
            near = sp["hi"]
            lead = sp["lead"] if role not in ("B", "C") else sp["lead_b"]
            g = T.G[lead]
            ops = sp["ops"][sec]
            harm = (sp["lead_b"], T.G[sp["lead_b"]] * 0.45) if (role in ("A2", "A3") or trick == "thirds") and sp["lead_b"] != lead else None
            octave = ("vibes", T.G["vibes"] * 0.5) if role == "A3" and lead != "vibes" else None
            if role == "C":
                self.cells(sp["lead_b"], b0, AUG, near + 5, T.G[sp["lead_b"]], "lead")
                self.cells(sp["lead_b"], b0 + 4, AUG, near + 7, T.G[sp["lead_b"]], "lead")
            elif trick == "calls" or role == "B":
                other = sp["ans"] if lead != sp["ans"] else sp["lead"]
                for k in (0, 1, 4, 5):
                    self.cells(lead, b0 + k, OPS["frag"], near + (2 if k in (1, 5) else 0), g)
                    self.cells(other, b0 + k, OPS["echo"], near + (2 if k in (1, 5) else 0) + 5, T.G[other])
                self.answer(lead, b0 + 2, 2, near, g)
                self.answer(other, b0 + 6, 1, near + 5, T.G[other], end_long=False)
                lad = ladder(self.chord(b0 + 7, 0))
                self.note(lead, lad[nearest(lad, near)], 8, b0 + 7, 0, g, "lead", 0.3)
            else:
                self.phrase(sec, b0, lead, ops, near, g, harm=harm, octave=octave)
            # The muted trumpet's little answers over long notes (the jazz hint), from A2 on.
            if role in ("A2", "A3"):
                for k in (2, 6):
                    ch = self.chord(b0 + k, 8)
                    run = ladder(ch, near + 2, near + 20)[:4]
                    if len(run) == 4 and self.rng.random() < 0.75:
                        for j, m in enumerate(run if (b0 + k) % 2 == 0 else run[::-1]):
                            self.note(sp["ans"], m, 1, b0 + k, 12 + j, T.G[sp["ans"]] * 1.8, "answer", 0.3)
            if trick == "arp" and role != "C":
                # Five steps round the chord, every 16th, so it slips against the bar.
                for bar in range(b0, b0 + 8):
                    for st in range(16):
                        lad = ladder(self.chord(bar, st), 72, 90)
                        m = lad[((bar * 16 + st) % 5) % len(lad)]
                        self.note("tri", m, 1, bar, st, 0.06 if st % 4 else 0.08, "arp", 0.2)
        if trick == "sneer":
            for bar in (6, 22, 38):
                self.note("bassoon", 50, 2, bar, 12, 0.18, "answer", 0.2)
                self.note("bassoon", 49, 6, bar, 14, 0.18, "answer", 0.2)

    def apply_stops(self):
        """restock and fuel: the whole band cut out for a moment (the last beat of every other bar), so it
        stops and starts again."""
        trick = self.sp.get("trick")
        if trick not in ("stops", "sputter"):
            return
        N = mt.N
        for bar in range(BARS):
            if ROLES[bar // 8] == "C" or bar % 8 == 7:
                continue
            if trick == "stops" and bar % 4 == 3:
                a, b = at(bar, 12), at(bar, 16) - 0.02
            elif trick == "sputter" and bar % 4 == 3:
                a, b = at(bar, 10), at(bar, 16) - 0.02
            else:
                continue
            i0, i1 = int(a * mt.SR) % N, int(b * mt.SR) % N
            ramp = int(0.012 * mt.SR)
            for i in range(i0, i1):
                k = min(1.0, (i - i0) / ramp, (i1 - i) / ramp)
                self.buf[i] *= 1.0 - k
                self.send[i] *= 1.0 - k


def build(name):
    mt.RNG.seed("last mile bgm " + name)
    T._kit.clear()
    kit = T.kit()
    kit["HK"] = mt.kick()
    S = Piece(name)
    S.play()
    # Set the tune's level, then play it again at that level (the same seed: the same notes).
    tune = sum(S.energy.get(p, 0.0) for p in TUNE) + 1e-12
    drums = S.energy.get("drums", 1e-12)
    want = 10.0 ** ((10.0 * math.log10(drums) - TUNE_UNDER_DRUMS - 10.0 * math.log10(tune)) / 20.0)
    S = Piece(name)
    S.lg = max(0.5, min(2.5, want))
    S.play()
    S.apply_stops()
    S.catch()
    x, moves = T.master(S, None)
    path = SUNRISE if name == "sunrise" else os.path.join(OUT, name + ".wav")
    T.write_mono(path, x)
    bands = lofi.octaves(x, mt.SR, lofi.spans_of(mt.N, mt.SR))
    tot = sum(S.energy.values()) + 1e-12
    bar_n = mt.N // BARS
    lines = ["%-9s %.2fs  peak %.2f  loudness %.1f dB  tune x%.2f  seam %.4f -> %.4f   (%s)" % (
        name, mt.N / mt.SR, max(map(abs, x)), mt.rms_db(x[::3]), S.lg, x[-1], x[0], S.sp["note"])]
    lines.append("   by section: " + "  ".join("%.1f" % mt.rms_db(x[k * 8 * bar_n:(k + 1) * 8 * bar_n:3]) for k in range(6)) + " dB")
    lines.append("   parts: " + "  ".join("%s %.0f" % (p, 10.0 * math.log10(e / tot)) for p, e in sorted(S.energy.items(), key=lambda kv: -kv[1])))
    lines.append("   octaves vs target: " + " ".join("%+.0f" % (bands[k] - lofi.TARGET[k]) for k in range(8)))
    if S.odd:
        lines.append("   long notes outside their chord (%d): %s" % (len(S.odd), "; ".join(S.odd[:6])))
    return "\n".join(lines)


# ------------------------------------------------------------------ the medley (as tools/make_tracks.py's)

def medley():
    T.ORDER[:] = ORDER
    T.MEDLEY_EACH, T.MEDLEY_FROM = 8, 12
    src = {n: (SUNRISE if n == "sunrise" else os.path.join(OUT, n + ".wav")) for n in ORDER}
    real = T.read_mono
    T.read_mono = lambda p: real(src.get(os.path.basename(p)[:-4], p))
    T.medley()


if __name__ == "__main__":
    if "--medley" in sys.argv:
        medley()
        sys.exit(0)
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or ORDER
    for n in names:
        assert n in SPEC, "no track called " + n
    if len(names) == 1:
        print(build(names[0]))
    else:
        import multiprocessing
        with multiprocessing.get_context("fork").Pool(min(len(names), max(1, (os.cpu_count() or 4) - 2))) as pool:
            for report in pool.imap(build, names):
                print(report, flush=True)
    print("wrote %d piece(s)" % len(names))
