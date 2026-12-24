#!/usr/bin/env python3
"""Level files <-> the one-line text the C engine (tools/engine/lm.c) reads.

  python3 tools/engine/lv.py levels/levels.json            # every level as a line on stdout
  python3 tools/engine/lv.py levels/side.json              # side roads (parts of mega routes are skipped)
  python3 tools/engine/lv.py --gates levels/*.json         # lists coloured gates with another colour's pickup on their tile

A line is tab-separated: id, width, height, return (0/1), the map (rows joined by '/', tokens by spaces),
the stack as colour letters (bottom first; a fragile package has a "!" after its letter), and the tire armor's bashes.
"""
import json, sys

CODE = {"red": "r", "blue": "b", "green": "g", "yellow": "y", "purple": "p", "orange": "o"}
NAME = {v: k for k, v in CODE.items()}

def pkg(c):
    """One package of a level's stack as the engine writes it: "red" or "r" -> r, "red!" or "r!" (fragile) -> r!."""
    frag = c.endswith("!")
    c = c.rstrip("!")
    return CODE.get(c, c) + ("!" if frag else "")

def to_line(ident, d):
    rows = [" ".join(str(r).split()) for r in d["map"]]
    w = len(rows[0].split())
    stack = "".join(pkg(str(c)) for c in d.get("stack", []))
    return "%s\t%d\t%d\t%d\t%s\t%s\t%d" % (ident, w, len(rows), 1 if d.get("return") else 0, "/".join(rows), stack or "-", int(d.get("armor", 0)))

def levels_of(path):
    data = json.load(open(path))
    if isinstance(data, dict) and "levels" in data:
        return [(str(i + 1), d) for i, d in enumerate(data["levels"])]
    if isinstance(data, dict) and "side" in data:
        return [(d["id"], d) for d in data["side"] if "map" in d]
    if isinstance(data, list):
        return [(str(i + 1), d) for i, d in enumerate(data)]
    return []

def gate_clashes(rows):
    """Coloured gates with a pickup of ANOTHER colour beside their tile: [(x, y, gate colour, shop x, shop y,
    shop colour)], x and y from 0 at the top left. A pickup loads on every road tile it touches
    (LevelData.adjacent_shops), so the van would go through on red and load yellow in the same move. Steven
    (21 Dec 2026): "misleading when planning". The generator never builds one (gen.c, gate_pickup_clash); this
    is the same rule for the pickers (dailies.py, assemble.py: candidates left from before it) and for listing
    what's already shipped. `rows`: a level's map, as a list of rows or one string joined by '/'."""
    if isinstance(rows, str):
        rows = rows.split("/")
    g = [str(r).split() for r in rows]
    out = []
    for y, row in enumerate(g):
        for x, t in enumerate(row):
            if not (len(t) == 2 and t[0] == "=" and t[1] in NAME):
                continue
            for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
                nx, ny = x + dx, y + dy
                if not (0 <= ny < len(g) and 0 <= nx < len(g[ny])):
                    continue
                s = g[ny][nx]            # a pickup: an uppercase colour, then nothing, a count, or "!" (fragile)
                if s[0].lower() in NAME and s[0].isupper() and (len(s) == 1 or s[1:].isdigit() or s[1:] == "!") and s[0].lower() != t[1]:
                    out.append((x, y, NAME[t[1]], nx, ny, NAME[s[0].lower()]))
    return out

def every_map(path):
    """Every map in a level file, parts of mega routes and speedrun courses included: (label, level)."""
    data = json.load(open(path))
    tops = data if isinstance(data, list) else [d for k in ("levels", "side", "courses") for d in (data.get(k) or [])] if isinstance(data, dict) else []
    out = []
    for i, d in enumerate(tops):
        if not isinstance(d, dict):
            continue
        label = str(d.get("id", i + 1))
        if "map" in d:
            out.append((label, d))
        for k, part in enumerate(d.get("parts") or []):
            if isinstance(part, dict) and "map" in part:
                out.append(("%s part %d" % (label, k + 1), part))
    return out

if __name__ == "__main__":
    if sys.argv[1:2] == ["--gates"]:          # python3 tools/engine/lv.py --gates levels/*.json
        for path in sys.argv[2:]:
            maps = every_map(path)
            for label, d in maps:
                for x, y, gc, sx, sy, sc in gate_clashes(d["map"]):
                    print("%s  %s  %s: %s gate at (%d,%d), %s pickup at (%d,%d)" % (path, label, d.get("title", ""), gc, x, y, sc, sx, sy))
            print("# %s: %d maps" % (path, len(maps)))
        sys.exit(0)
    for path in sys.argv[1:]:
        for ident, d in levels_of(path):
            print(to_line(ident, d))
