#!/usr/bin/env python3
"""Runs 25 simulated players over every job and writes each job's PAR from them, for the tester estimates.

The server (heroku-musicgrid, lastmile/skill.js) measures testers against par: a job's usual time, hints and
tries. Par is what these bots do. They're 25 made-up players of random skill, the best of them pretty good but
not amazing, each with habits of its own (pace, whether a wrong turn means Undo or Retry, how soon it asks for
a hint). What happens to a bot on a job comes from the level engine's model of that job (`build/lm score`:
failed drives by skill, how much there is to hold, how long the answer is, how many stops it has), with dice
fixed per bot and job, so re-running changes nothing unless a job did.

  python3 tools/engine/par_sim.py [--calibrate ratings.json] [--out path]

TRIES is retries and undos as one number: a retry is 1, and an undo is the share of a retry it stands for
(with S stops on the way, S undos take you back to the start, which is what a retry does: an undo is 1/S).

--calibrate: a snapshot of the testers' records (GET /lm/ratings). The model is good at which jobs are hard
and poor at how many seconds that is, so the bots' times are scaled to the testers': overall (so the median
bot matches the median tester across the jobs testers have played), and job by job where enough testers have
won a job to say (the more of them, the more that job's own median counts). Without it the times are the
model's own.

Writes lastmile/job_par.json in the server repo (default ../heroku-musicgrid): par for jobs 1 to 100, and each
bot's own run of jobs 1 to 30 (the server stands the testers among them). The game never sees par.
"""
import hashlib, json, os, random, statistics, subprocess, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lv

BOTS = 25
FIELD_JOBS = 30          # how far the bots "played", as members of the field
BEST = 0.74              # the best bot's skill (1 would be someone who plans every job whole)


def bots():
    rng = random.Random(20261118)
    out = []
    for k in range(BOTS):
        # Skill spread over the range, the top of it fixed: pretty good, not amazing.
        skill = BEST if k == 0 else rng.uniform(0.06, BEST - 0.04)
        out.append({"name": "bot_%02d" % k, "skill": round(skill, 2), "pace": rng.choice([0.8, 0.9, 1.0, 1.0, 1.15, 1.35, 1.7]),
                    "undo": round(rng.uniform(0.15, 0.85), 2), "caves": round(rng.uniform(0.08, 0.7), 2), "patience": rng.choice([2, 3, 3, 4, 5, 7])})
    return out


def lerp3(v, s):
    """v = [new, regular, expert] at skill 0, 0.5, 1."""
    return v[0] + (v[1] - v[0]) * s * 2 if s < 0.5 else v[1] + (v[2] - v[1]) * (s - 0.5) * 2


def play(b, m, key):
    rng = random.Random(int(hashlib.sha1(("%s|%s" % (b["name"], key)).encode()).hexdigest()[:12], 16))
    s = b["skill"]
    stops = max(2, int(m.get("pstops") or 0))
    # Wrong drives before the right one (as tools/engine/daily_sim.py has it): the model's mean for this skill,
    # less what a planner fails in their head instead.
    mean = max(0.0, lerp3(m["tries3"], s)) * (1.0 - 0.45 * s)
    p_first = min(0.97, max(lerp3(m["first3"], s), m["pfirst"] * s))
    restarts = undos = hints = calls = 0
    fails = 0
    if rng.random() > p_first:
        go_on = mean / (mean + 1.0)
        while fails < 40:
            fails += 1
            # Stuck long enough, it may ask: a hint settles a real choice, so what's left to get wrong shrinks.
            if fails >= b["patience"] and hints < 3 and rng.random() < b["caves"]:
                hints += 1
                go_on *= 0.45
            elif fails >= 2 and rng.random() < b["caves"] * 0.35:
                calls += 1
            if rng.random() < b["undo"]:
                undos += rng.randint(1, max(1, stops // 2))
            else:
                restarts += 1
            if rng.random() >= go_on:
                break
    tiles = m["len"]
    think = m["pnodes"] * 1.2 * (1.35 - 0.7 * s)
    secs = b["pace"] * (tiles * 0.4 + 4.0 + think + fails * (tiles * 0.22 + 3.0) + hints * 6.0 + calls * 3.0) * rng.uniform(0.85, 1.25)
    return {"secs": round(secs, 1), "hints": hints, "calls": calls, "undos": undos, "restarts": restarts, "stops": stops}


def tries(r):
    return r["restarts"] + r["undos"] / float(r["stops"])


def human_medians(path):
    """job -> (the testers' median time on it, how many of them), for jobs three or more have won."""
    rows = sorted(json.load(open(path))["ratings"], key=lambda r: str(r.get("receivedAt")))
    last = {}
    for r in rows:
        st = r.get("stats") or {}
        where = str(r.get("where") or "")
        if not where.startswith("Level ") or not where[6:].isdigit():
            continue
        won = st.get("record") != "play" or st.get("outcome") == "won"
        if won and st.get("seconds_active"):
            last[(str(r.get("device")), int(where[6:]))] = float(st["seconds_active"])
    by = {}
    for (_, n), secs in last.items():
        by.setdefault(n, []).append(secs)
    return {n: (statistics.median(v), len(v)) for n, v in by.items() if len(v) >= 3}


def main():
    args = sys.argv[1:]
    def opt(name, default):
        return args[args.index(name) + 1] if name in args else default
    out_path = opt("--out", os.path.join(ROOT, "..", "heroku-musicgrid", "lastmile", "job_par.json"))
    path = os.path.join(ROOT, "levels", "levels.json")
    lines = "".join(lv.to_line(i, d) + "\n" for i, d in lv.levels_of(path))
    rows = [json.loads(l) for l in subprocess.run([os.path.join(ROOT, "build", "lm"), "score"], input=lines, capture_output=True, text=True).stdout.splitlines()]
    levels = json.load(open(path))["levels"]
    assert len(rows) == len(levels), "lm scored %d of %d jobs" % (len(rows), len(levels))
    bs = bots()
    runs = []                       # runs[job index][bot index]
    for L, m in zip(levels, rows):
        key = "/".join(L["map"]) + "|" + ",".join(L["stack"])
        if not m.get("ok"):
            # (A tutorial job the model has nothing to say about: a walk-through.)
            m = dict(m, tries3=[0, 0, 0], first3=[1, 1, 1], pfirst=1.0, pnodes=2, len=max(4, len(L["stack"]) * 3), pstops=len(L["stack"]))
        runs.append([play(b, m, key) for b in bs])
    scale = 1.0
    human = {}
    if "--calibrate" in args:
        human = {n: v for n, v in human_medians(opt("--calibrate", "")).items() if n <= len(runs)}
        ratios = {n: human[n][0] / statistics.median(r["secs"] for r in runs[n - 1]) for n in human}
        scale = statistics.median(ratios.values()) if ratios else 1.0
        print("times scaled by %.2f overall, and by their own job's testers on %d jobs" % (scale, len(ratios)))
    for n, job in enumerate(runs, 1):
        k = 1.0
        if n in human:
            trust = human[n][1] / (human[n][1] + 3.0)
            k = (ratios[n] / scale) ** trust
        for r in job:
            r["secs"] = round(r["secs"] * scale * k, 1)
    par = {}
    for n, job in enumerate(runs, 1):
        par[str(n)] = {"secs": round(statistics.median(r["secs"] for r in job), 1), "hints": round(statistics.mean(r["hints"] for r in job), 2),
                       "tries": round(statistics.mean(tries(r) for r in job), 2), "stops": job[0]["stops"]}
    field = [{"skill": b["skill"], "runs": {str(n): runs[n - 1][k] for n in range(1, min(FIELD_JOBS, len(runs)) + 1)}} for k, b in enumerate(bs)]
    doc = {"made": "2026-11-18", "note": "Last Mile: each job's par (usual time, hints, and tries = retries + undos as shares of a retry) from 25 simulated players, and those players' own runs of jobs 1 to 30. Written by drop-order/tools/engine/par_sim.py; read by lastmile/skill.js. Never sent to the game.",
           "timeScale": round(scale, 3), "par": par, "bots": field}
    json.dump(doc, open(out_path, "w"), separators=(",", ":"))
    print("wrote %s: par for %d jobs, %d bots (skill %s)" % (os.path.relpath(out_path, ROOT), len(par), len(bs), " ".join("%.2f" % b["skill"] for b in sorted(bs, key=lambda b: -b["skill"])[:6]) + " ..."))
    for n in (1, 6, 11, 20, 28, 40, 61, 75, 90, 97, 100):
        if str(n) in par:
            p = par[str(n)]
            print("  job %3d %-22s par %5.0fs  %.2f hints  %.2f tries  (%d stops)" % (n, levels[n - 1]["title"][:22], p["secs"], p["hints"], p["tries"], p["stops"]))


if __name__ == "__main__":
    main()
