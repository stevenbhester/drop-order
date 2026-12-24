#!/usr/bin/env python3
"""Fills levels/daily.json with the level engine: the 83 dailies, in the order they come round.

A daily is played with no hints and six tries, by anyone past job 10, so it earns its keep by being
clever, not by piling on rules: each has at most ONE kind of hazard (most have none, or one-way streets),
and only kinds met by the middle of the main road (no ice, lockers, roadworks or warehouses). How hard is
its spice: 1 mild, 2 medium, 3 spicy, each a band of the plan view (design/level_engine.md), with a ceiling
on failed drives so six tries is fair.

  python3 tools/engine/dailies.py gen [--seed N] [--time X] [numbers...]   candidates -> build/engine/daily_NNN.<seed>.txt
  python3 tools/engine/dailies.py write [--dry] [numbers...]               the best of them -> levels/daily.json
  (numbers given: only those take a new puzzle; the rest stay exactly as they are)
A slot with no candidate that passes keeps the puzzle it has, and is listed.
"""
import glob, json, os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lv
PATH = os.path.join(ROOT, "levels", "daily.json")
NAMES = {"r": "red", "b": "blue", "g": "green", "y": "yellow", "p": "purple", "o": "orange"}

# (title, hint, spice, mechanic, flavour). Mechanics: "" none, xN bigger orders, 1w one-ways, br a bridge,
# pick pickups, R back to the depot, gate, hub.
DAILIES = [
    ("Pancake Stack", "Breakfast in order: the top one goes first.", 1, "", "decoy"),
    ("Lost Mittens", "One-way streets, two cold hands.", 1, "1w", "twodoor"),
    ("Snow Day", "The roads are clear. Is your plan?", 2, "", "longcon"),
    ("Two Doors Down", "Small map. Big ideas. Watch what you pass.", 2, "", "twodoor"),
    ("Sock Drawer", "The spinner swaps your top two. Pair them up.", 3, "hub", "sorter"),
    ("Library Run", "Return the books, then park back at the depot.", 2, "R", "longcon"),
    ("Night Market", "Pick up at the stalls. It lands on top.", 3, "pick", "restock"),
    ("Switchbacks", "The first turn decides the last one.", 3, "", "longcon"),
    ("Pothole Patrol", "Mind the holes you leave behind.", 1, "", "twodoor"),
    ("Bakery Dash", "Pick up the buns on the way. They land on top.", 2, "pick", "restock"),
    ("Rubber Ducks", "Somebody ordered a lot of ducks.", 3, "xN", "decoy"),
    ("Red Tape", "A coloured gate opens for its colour on top.", 3, "gate", "knot"),
    ("Rainy Tuesday", "Short trip. Mind the puddles.", 1, "", "longcon"),
    ("Birthday Rush", "Some houses want two. Party logistics!", 3, "xN", "twodoor"),
    ("Llama Drama", "Arrows know best. Usually.", 2, "1w", "decoy"),
    ("The Big Map", "Lots of packages. Take your time.", 3, "", "gauntlet"),
    ("Lunchbox Shuffle", "Packed in the wrong order. Naturally.", 2, "", "knot"),
    ("Kite Festival", "Over the bridge and round again. Strings attached.", 2, "br", "twodoor"),
    ("Hot Cocoa Run", "Warm cup, cold one-way streets.", 2, "1w", "longcon"),
    ("Cul-de-Sac", "Not every street goes somewhere.", 2, "", "decoy"),
    ("Moving Day", "Everything out, then back to the depot.", 2, "R", "twodoor"),
    ("Garden Gnomes", "They're watching. Deliver anyway.", 1, "", "decoy"),
    ("Science Fair", "Coloured gates. Bring the right project.", 3, "gate", "twodoor"),
    ("Sort It Out", "One spinner. Use it at the right moment.", 3, "hub", "sorter"),
    ("Fridge Raid", "Grab it on the way. It lands on top.", 3, "pick", "restock"),
    ("Laundry Day", "Fold it right the first time.", 1, "", "twodoor"),
    ("Pet Parade", "Over the bridge. Wave at the dogs.", 3, "br", "knot"),
    ("The Scenic Route", "The long way round is the only way round.", 3, "", "longcon"),
    ("Cheese Wheel", "A whole wheel for one house.", 2, "xN", "longcon"),
    ("Owl Post", "Night delivery. Follow the arrows.", 2, "1w", "twodoor"),
    ("Garage Sale", "Sell the lot, then back to the depot.", 2, "R", "decoy"),
    ("Short Cut", "There isn't one.", 2, "", "knot"),
    ("Postcard Season", "Round trip. Back by teatime.", 1, "R", "twodoor"),
    ("Bubble Wrap", "Big orders. Pop, pop, pop.", 3, "xN", "knot"),
    ("Tooth Fairy", "Pick up the coins. Leave no trace.", 2, "pick", "restock"),
    ("Toll Booth", "Pay in the right colour.", 3, "gate", "decoy"),
    ("Thunderstorm", "One-way streets in a storm. Hold on.", 3, "1w", "gauntlet"),
    ("Ring Road", "Round and round. Once.", 3, "", "knot"),
    # --- 39 to 69, added 2026-12-06. The first 26 days' scores (server, /lm/daily/stats): most days every
    # player won on the first try in under a minute, and the plain and one-way days fastest of all (median 5 to
    # 20 s). The days that made the regulars work were big orders (Birthday Rush: median 195 s, two players on
    # their sixth try), gates (Science Fair), a bridge (Kite Festival) and pickups (Fridge Raid). So these lean
    # on those, usually two kinds at once ("a+b"), and their spice is the band itself: 4, or 5 (a notch past
    # anything before; the game shows it as 4 chillies). The first 38 are left exactly as they are, so the
    # archive's old days keep their puzzles.
    ("Pinata Party", "Big orders behind coloured gates. Swing carefully.", 5, "xN+gate", "knot"),
    ("Ferry Crossing", "One bridge, and cargo waiting on the far side.", 4, "br+pick", "restock"),
    ("Double Booked", "Everyone ordered twice. Nobody said when.", 5, "xN", "twodoor"),
    ("Customs Check", "Pick it up, then get it past the gate.", 5, "gate+pick", "decoy"),
    ("Merry-Go-Round", "Spin the top two. Some houses want seconds.", 5, "hub+xN", "sorter"),
    ("Milk Round", "Collect, deliver, and home to the depot.", 4, "R+pick", "restock"),
    ("Drawbridge", "A bridge and a gate. Only one of them is patient.", 5, "br+gate", "knot"),
    ("Bulk Order", "Pickups on top of big orders. Mind the pile.", 5, "xN+pick", "restock"),
    ("Shuffleboard", "Two spinners. Count your swaps.", 4, "hub", "sorter"),
    ("Paper Round", "Big orders, then back to the depot.", 4, "R+xN", "longcon"),
    ("Lock and Key", "Every gate wants its colour on top.", 5, "gate", "knot"),
    ("Flyover", "Over the bridge with a heavy load.", 5, "br+xN", "twodoor"),
    ("Spin Cycle", "A spinner, and pickups that land on top.", 5, "hub+pick", "sorter"),
    ("Wrong Turn", "One-way streets into coloured gates.", 4, "1w+gate", "decoy"),
    ("Potluck", "Everybody brought too much.", 4, "xN", "knot"),
    ("Border Run", "Through the gates and home again.", 5, "gate+R", "longcon"),
    ("Stock Take", "The pickups decide the order. You decide when.", 5, "pick", "restock"),
    ("Twin Bridges", "Two ways over. One of them is right.", 4, "br2", "twodoor"),
    ("Rush Hour", "Big orders down one-way streets.", 4, "xN+1w", "gauntlet"),
    ("Back Alley", "One-way streets, and a pickup you can't skip.", 4, "1w+pick", "restock"),
    ("Velvet Rope", "Big orders, coloured gates. You're not on the list.", 5, "gate+xN", "decoy"),
    ("Cat's Cradle", "No tricks on the road. All of them in the order.", 5, "", "knot"),
    ("Home by Dark", "Over the bridge, and back to the depot.", 4, "R+br", "longcon"),
    ("Jumble Sale", "A spinner and a gate. Sort it, then show it.", 5, "hub+gate", "sorter"),
    ("Leftovers", "Seconds for everyone, and more waiting at the pickup.", 5, "pick+xN", "knot"),
    ("Swing Bridge", "A bridge and a spinner. Cross with the right one on top.", 5, "br+hub", "sorter"),
    ("Flat Pack", "Lots of boxes. Some assembly required.", 5, "xN", "gauntlet"),
    ("Lost and Found", "Pick it all up, hand it all out, park at the depot.", 5, "pick+R", "restock"),
    ("Passport Control", "Two gates. Have the right colour ready.", 4, "gate", "decoy"),
    ("Stampede", "Big orders on both sides of the bridge.", 5, "xN+br", "gauntlet"),
    ("The Long Weekend", "Nothing on the road but road. Good luck.", 5, "", "gauntlet"),
    # --- 70 to 83, added 2026-12-21: the dailies now run to 31 January 2027. The same recipe as 39 to 69 (Steven:
    # "Your dailies lately have been great so keep it up"): mostly two kinds at once at band 4 or 5, one plain
    # day, no pair twice running, and three pairings not used before (hub+R, 1w+br, 1w+hub). All made under
    # the gate rule (lv.gate_clashes: no pickup of another colour on a gate's tile). 1 to 69 are left exactly
    # as they are.
    ("Lazy Susan", "Give it a spin, hand it round, park back at the depot.", 5, "hub+R", "sorter"),
    ("Coat Check", "Collect at the pickups. The gates only care what's on top.", 5, "gate+pick", "restock"),
    ("Cloverleaf", "A one-way ramp and a bridge. Merge with care.", 4, "1w+br", "twodoor"),
    ("Second Helpings", "Big appetites, and more coming aboard on the way.", 5, "xN+pick", "knot"),
    ("Curfew", "Past the gates and back to the depot. No dawdling.", 4, "gate+R", "longcon"),
    ("Tumble Dry", "Each spinner swaps your top two. Some houses want a full load.", 5, "hub+xN", "sorter"),
    ("Island Hopping", "One bridge, one pickup. Mind which comes first.", 4, "br+pick", "restock"),
    ("Double Scoop", "Some houses want seconds. Don't let it melt.", 5, "xN", "twodoor"),
    ("Gatehouse", "A bridge and two gates. Arrive with the right colour on top.", 5, "gate+br", "decoy"),
    ("Window Shopping", "Pickups on the way. Whatever you grab lands on top.", 5, "pick", "restock"),
    ("Shoelaces", "No gadgets on the road. Just knots.", 5, "", "knot"),
    ("Stage Door", "Big orders, coloured gates. Deliveries round the back.", 5, "gate+xN", "gauntlet"),
    ("Dizzy Spell", "Two spinners and a one-way street. Keep your bearings.", 4, "1w+hub", "decoy"),
    ("Wide Load", "Big orders and one bridge. You cross it once each way.", 5, "xN+br", "gauntlet"),
]
OLD = 38                          # the dailies before these: slot() still gives them the bands they were made with
GIFTS = {}                        # (no presents on dailies while toppers are shelved)

# Per spice: the plan-view band (wrong plans worked through), the least to hold, how often the first plan
# may be right, the ceiling on failed drives, and the search.
# Answers: a daily may have several winning routes (rmax). Steven: part of the fun is finding *a* way, then
# seeing from the Straight shot badge whether it was the shortest. So the search leans (gen's `fuel`, the
# same pull the old fuel levels used) toward one shortest route that the likeliest winning line misses by
# two tiles or more. A single answer is still fine now and then. The difficulty bands below are about
# finding any answer, so more answers don't make a daily easier to finish.
SPICE = {
    # (2026-11-24, Steven: "Dailies remain too simple a lot of the time. Dailies should always be brain melters
    # to make them worth everyone's time". So every daily is now spice 3 or 4 (DAILIES), and those two bands
    # sit where the main road's late jobs do: 3 near jobs 62-90's melters, 4 past them. 1 and 2 are kept for the
    # record; nothing uses them.)
    # Mild used a first-plan-right chance of 40%: Pothole Patrol (plans 1.4, 1.3 drives) read as trivial.
    # Mild then became the low end of medium, and that Pothole Patrol (plans 2.7, hold 20, first plan right
    # 13%) was still "so easy" (2026-11-18). So Mild is where Medium was, and Medium moved up a notch to
    # stay apart from it. Spicy is unchanged.
    1: dict(pelo=2.6, pehi=3.6, pnmin=23, pfmax=0.13, ehi=5.0, hmin=4, hmax=6, ncol=3, colmin=3, pkmin=5, pkmax=6, rmax=8, fuel=1, len_min=13,
            cover_min=0.6, nodes_max=2000, qmax=8, mono=0.55, pickmin=2, secs=30, sizes=[(5, 7), (6, 6)]),
    2: dict(pelo=3.1, pehi=4.4, pnmin=27, pfmax=0.16, ehi=6.5, hmin=5, hmax=6, ncol=3, colmin=3, pkmin=5, pkmax=7, rmax=6, fuel=1, len_min=15,
            cover_min=0.65, nodes_max=2500, qmax=9, mono=0.5, d1max=2, pickmin=3, secs=45, sizes=[(6, 7), (5, 7)]),
    3: dict(pelo=6.0, pehi=9.0, pnmin=52, pfmax=0.04, ehi=10.0, hmin=5, hmax=7, ncol=3, colmin=3, pkmin=7, pkmax=9, rmax=4, fuel=1, len_min=17,
            cover_min=0.6, nodes_max=3500, qmax=10, mono=0.5, d1max=1, open_end=1, pickmin=3, melter=1, secs=120, sizes=[(6, 7), (6, 8), (7, 7)]),
    4: dict(pelo=8.0, pehi=12.0, pnmin=68, pfmax=0.03, ehi=11.5, hmin=5, hmax=7, ncol=3, colmin=3, pkmin=7, pkmax=10, rmax=3, fuel=1, len_min=18,
            cover_min=0.6, nodes_max=4000, qmax=10, mono=0.5, d1max=1, open_end=1, pickmin=3, melter=1, secs=160, sizes=[(6, 8), (7, 7), (7, 8)]),
    # (2026-12-06: the regulars beat most 3s and 4s first try in under a minute. 5 is a notch past 4, for the
    # dailies from 39 on: more wrong plans to work through, more to hold, a bigger town.)
    5: dict(pelo=10.5, pehi=15.5, pnmin=88, pfmax=0.02, ehi=13.0, hmin=6, hmax=8, ncol=4, colmin=3, pkmin=8, pkmax=11, rmax=3, fuel=1, len_min=20,
            cover_min=0.6, nodes_max=5000, qmax=11, mono=0.45, d1max=1, open_end=1, pickmin=3, melter=1, secs=220, sizes=[(7, 8), (7, 7), (8, 7)]),
}
MECH = {
    "": {},
    "xN": dict(maxorder=3, need="multi"),
    "1w": dict(amax=2, need="oneway"),
    "br": dict(bmax=1, need="bridge"),
    "pick": dict(smin=1, smax=2, need="pickup"),
    "R": dict(ret=1, need="return"),
    "gate": dict(gmax=2, need="gate"),
    "hub": dict(umax=2, need="hub"),
    "br2": dict(bmax=2, need="bridge"),
}


# Every daily a brain melter (2026-11-24): what were mild become spicy, the rest the new top band.
RESPICE = {1: 3, 2: 4, 3: 4}


def slot(i):
    title, hint, spice, mech, flavor = DAILIES[i]
    if i < OLD:
        spice = RESPICE[spice] if i % 3 else 3      # (a third stay a notch under, so the week has a little shape)
    a = dict(SPICE[spice])
    sizes = a.pop("sizes")
    w, h = sizes[i % len(sizes)]
    need = []
    for m in mech.split("+"):                       # "a+b": both kinds, and both have to matter
        k = dict(MECH[m])
        if "need" in k:
            need.append(k.pop("need"))
        a.update(k)
    if need:
        a["need"] = ",".join(need)
    if "xN" in mech.split("+"):
        a["pkmax"] += 2
    a.update(w=w, h=h, who=0, elo=0.3, fmax=1.0, twmin=0, flavor=flavor)
    if i + 1 in GIFTS:
        a["gift"] = 1
    return {"n": i + 1, "title": title, "hint": hint, "spice": spice, "mech": mech, "args": a}


def opt(args, name, default):
    if name in args:
        k = args.index(name); v = args[k + 1]; del args[k:k + 2]
        return v
    return default


def gen(args):
    seed = int(opt(args, "--seed", 1)); scale = float(opt(args, "--time", 1.0)); keep = int(opt(args, "--keep", 12))
    want = [int(a) for a in args]
    todo = [slot(i) for i in range(len(DAILIES)) if not want or i + 1 in want]
    os.makedirs(os.path.join(ROOT, "build", "engine"), exist_ok=True)

    def run(s):
        a = dict(s["args"])
        secs = a.pop("secs") * scale
        cmd = [os.path.join(ROOT, "build", "lm"), "gen", "slot=%d" % (1000 + s["n"]), "seed=%d" % seed, "secs=%g" % secs, "keep=%d" % keep]
        cmd += ["%s=%s" % kv for kv in a.items()]
        r = subprocess.run(cmd, capture_output=True, text=True)
        open(os.path.join(ROOT, "build", "engine", "daily_%03d.%d.txt" % (s["n"], seed)), "w").write(r.stdout)
        return s["n"], r.stdout.count("CAND "), r.stderr.strip().splitlines()[-1] if r.stderr.strip() else ""

    t0 = time.time()
    todo.sort(key=lambda s: -s["args"]["secs"])
    with ThreadPoolExecutor(10) as ex:
        for n, k, note in ex.map(run, todo):
            print("daily %d: %d candidates  %s" % (n, k, note if k == 0 else ""))
    print("%d dailies in %.0fs" % (len(todo), time.time() - t0))


def passes(s, c):
    m, a = c["m"], s["args"]
    if not c["need_ok"]: return "mechanic idle"
    if not (1 <= m["routes"] <= a["rmax"]): return "routes %d" % m["routes"]
    if m["ptries"] < a["pelo"] * 0.85: return "too few plans (%.1f)" % m["ptries"]
    if m["ptries"] > a["pehi"] * 1.25: return "too many plans (%.1f)" % m["ptries"]
    if m["pnodes"] < a["pnmin"] * 0.8: return "too little to hold (%d)" % m["pnodes"]
    if m["pfirst"] > a["pfmax"] + 0.08: return "first plan right %.0f%%" % (m["pfirst"] * 100)
    if m["tries3"][0] > a["ehi"] * 1.3: return "a wall (%.1f drives)" % m["tries3"][0]
    if a.get("gift") and "gift" not in c: return "no spot for the present"
    if m["over"] or m["capped"]: return "too big to measure"
    # (The generator refuses these itself; this is for candidates left in build/engine/ from before it did.)
    if lv.gate_clashes(c["map"]): return "a gate with another colour's pickup on its tile"
    return ""


def town(c):
    return "/".join(" ".join("#" if t in "#S+@~^>v<" or t[0] in "=c" else "." for t in row.split(" ")) for row in c["map"].split("/"))


def fmt(d):
    parts = []
    for k in ["title", "hint", "spice", "return", "no_revisit"]:
        if k in d:
            parts.append('      %s: %s' % (json.dumps(k), json.dumps(d[k], ensure_ascii=False)))
    width = max(len(t) for row in d["map"] for t in row.split())
    rows = ['        "%s"' % " ".join(t.ljust(width) for t in row.split()).rstrip() for row in d["map"]]
    parts.append('      "map": [\n%s\n      ]' % ",\n".join(rows))
    if "gift" in d:
        parts.append('      "gift": {"at": [%d, %d], "item": %s}' % (d["gift"]["at"][0], d["gift"]["at"][1], json.dumps(d["gift"]["item"])))
    parts.append('      "stack": [%s]' % ", ".join(json.dumps(c) for c in d["stack"]))
    return "    {\n" + ",\n".join(parts) + "\n    }"


def write(args):
    dry = "--dry" in args
    only = {int(a) for a in args if a.isdigit()}      # numbers given: only those take a new puzzle
    cur = json.load(open(PATH))["levels"]
    cands = {}
    for f in glob.glob(os.path.join(ROOT, "build", "engine", "daily_*.txt")):
        for line in open(f):
            if line.startswith("CAND "):
                c = json.loads(line[5:])
                cands.setdefault(int(c["slot"]) - 1000, []).append(c)
    out, seen, missing = [], set(), []
    for i in range(len(DAILIES)):
        s = slot(i)
        old = cur[i] if i < len(cur) else None
        if only and s["n"] not in only and old:
            seen.add(town({"map": "/".join(" ".join(r.split()) for r in old["map"])}))
            out.append(old)
            continue
        pick, why = None, {}
        for want_flavor in (True, False):
            for c in sorted(cands.get(s["n"], []), key=lambda c: -c["fit"]):
                r = passes(s, c)
                if not r and town(c) in seen: r = "town already used"
                if not r and want_flavor and not c["flavor_ok"]: r = "flavour"
                if r:
                    if want_flavor: why[r] = why.get(r, 0) + 1
                    continue
                pick = c
                break
            if pick: break
        if pick is None:
            missing.append((s["n"], s["title"], s["spice"], s["mech"], len(cands.get(s["n"], [])), why))
            if old:
                out.append(old)
            continue
        seen.add(town(pick))
        d = {"title": s["title"], "hint": s["hint"], "spice": min(s["spice"], 4)}      # (the game knows 1 to 4)
        if pick["ret"]: d["return"] = True
        d["no_revisit"] = True
        d["map"] = pick["map"].split("/")
        if s["args"].get("gift") and old and old.get("gift"):
            d["gift"] = {"at": pick["gift"], "item": old["gift"]["item"]}
        d["stack"] = [NAMES[x] for x in pick["stack"] if x in NAMES]
        out.append(d)
        m = pick["m"]
        print("daily %2d %-18s spice %d %-4s plans %.1f hold %3d first %2.0f%% drives %.1f routes %d shortest %d%s likeliest %d %dx%d %d pkg" % (
            s["n"], s["title"], s["spice"], s["mech"], m["ptries"], m["pnodes"], 100 * m["pfirst"], m["tries3"][0], m["routes"],
            m["shortest"], "" if m["nshort"] == 1 else " (x%d)" % m["nshort"], m["len"], m["size"][0], m["size"][1], m["packages"]))
    for n, title, spice, mech, k, why in missing:
        print("KEPT daily %d %s (spice %d %s): %d candidates; %s" % (n, title, spice, mech, k, why))
    text = '{\n  "levels": [\n' + ",\n".join(fmt(d) for d in out) + "\n  ]\n}\n"
    json.loads(text)
    if not dry:
        open(PATH, "w").write(text)
        print("wrote levels/daily.json (%d new, %d kept)" % (len(out) - len(missing), len(missing)))


if __name__ == "__main__":
    a = sys.argv[1:]
    if a and a[0] == "gen": gen(a[1:])
    elif a and a[0] == "write": write(a[1:])
    else: print(__doc__)
