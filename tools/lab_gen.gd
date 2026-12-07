extends SceneTree
## SUPERSEDED (19 Nov 2026): the level engine (tools/engine/) now knows the tipper, weigh bridge and two-tone,
## and makes jobs 101-169 with them. The plough this tool also covered is gone (tire armor took its place),
## so its "plough" mode finds nothing. Kept for the record of how the Test track's first jobs were made.
##
## Finds candidate jobs for the prototype mechanics (the Test track): a random little town, a random drive
## through it, houses along the drive, and the load worked out backwards from the drive (as the level engine
## does), then the game's own solver says how many ways there are to win and whether the mechanic matters.
##   godot --headless --path . --script res://tools/lab_gen.gd -- <tipper|weigh|twotone|plough> W H houses colours tries seed [out.json [pickups]]
## Prints the best few with their numbers; with an out path, writes them as level objects too.

const COLS := ["r", "b", "g", "y"]
var mech := "tipper"
var W := 5
var H := 5
var NH := 4
var NC := 3
var NP := 0      # pickups (their parcels count among the houses' orders)
var best: Array = []


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	mech = a[0]
	W = int(a[1])
	H = int(a[2])
	NH = int(a[3])
	NC = int(a[4])
	var tries := int(a[5])
	seed(int(a[6]))
	if a.size() > 8:
		NP = int(a[8])
	var made := 0
	for k in tries:
		var c := _candidate()
		if c.is_empty():
			continue
		made += 1
		best.append(c)
		best.sort_custom(func(x, y): return x["score"] > y["score"])
		if best.size() > 6:
			best.resize(6)
	print("%s %dx%d: %d of %d tries made a job" % [mech, W, H, made, tries])
	var out := []
	for c in best:
		print("-- plans %d · routes %d · nodes %d · without: %s · answer %d tiles" % [c["plans"], c["count"], c["nodes"], c["without"], c["len"]])
		for row in c["dict"]["map"]:
			print("     ", row)
		print("     stack ", c["dict"]["stack"])
		out.append(c["dict"])
	if a.size() > 7:
		var f := FileAccess.open(a[7], FileAccess.WRITE)
		f.store_string(JSON.stringify(out, "  "))
	quit()


func _town() -> Array:
	var g := []
	for y in H:
		var row := []
		for x in W:
			row.append("#" if (x % 2 == 0 or y % 2 == 0) else ".")
		g.append(row)
	for y in H:
		for x in W:
			if (x % 2 == 1) != (y % 2 == 1) and randf() < 0.22:
				g[y][x] = "."
	return g


func _rows(g: Array) -> Array:
	var rows := []
	for row in g:
		var s := ""
		for t in row:
			s += "%-3s" % t
		rows.append(s.strip_edges(false, true))
	return rows


func _roads(g: Array, junction: int) -> Array:
	# junction: 1 only crossings (both even), 0 only stretches between, -1 any
	var out := []
	for y in H:
		for x in W:
			if g[y][x] != "#":
				continue
			var j := x % 2 == 0 and y % 2 == 0
			if junction < 0 or (junction == 1) == j:
				out.append(Vector2i(x, y))
	return out


func _candidate() -> Dictionary:
	var g := _town()
	var start: Vector2i = _roads(g, 1).pick_random()
	g[start.y][start.x] = "S"
	# Road that can't be reached from the start goes back to grass.
	var seen := {start: true}
	var todo := [start]
	while not todo.is_empty():
		var t: Vector2i = todo.pop_back()
		for dd in LevelData.DIRS:
			var q: Vector2i = t + dd
			if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H or seen.has(q) or g[q.y][q.x] == ".":
				continue
			seen[q] = true
			todo.append(q)
	for y in H:
		for x in W:
			if g[y][x] == "#" and not seen.has(Vector2i(x, y)):
				g[y][x] = "."
	var special := Vector2i(-1, -1)
	if mech == "tipper":
		var js := _roads(g, 1)
		if js.is_empty():
			return {}
		special = js.pick_random()
		g[special.y][special.x] = "%"
	elif mech == "plough":
		var rs := _roads(g, -1)
		if rs.is_empty():
			return {}
		special = rs.pick_random()
		g[special.y][special.x] = "*"
	var L := LevelData.from_dict({"map": _rows(g), "stack": [], "no_revisit": true}, 1)
	if not L.errors.is_empty():
		return {}
	# The drive.
	var route := [L.start]
	var st := Sim.new_state(L)
	var used_plough := false
	var want := int(L.road_count() * randf_range(0.55, 0.9))
	while route.size() < want:
		var opts := []
		for d in LevelData.DIRS:
			var n: Vector2i = route.back() + d
			if Sim.can_extend(L, route, n, st):
				opts.append(n)
		if opts.is_empty():
			break
		var nx: Vector2i = opts.pick_random()
		var res := Sim.arrive(L, st, nx, route)
		for ev in res["events"]:
			if ev["type"] == "plough_used":
				used_plough = true
				if route.size() >= 2 and nx == route[route.size() - 2]:
					return {}      # (backing out the way it came isn't a crossing worth a job)
		route.append(nx)
	if route.size() < int(L.road_count() * 0.5):
		return {}
	if mech == "tipper" and not route.has(special):
		return {}
	if mech == "plough" and not used_plough:
		return {}
	# Houses along it: each on a block beside the drive, served on one of the passes.
	var spots := {}      # block -> [route indices beside it]
	for i in range(1, route.size()):
		for d in LevelData.DIRS:
			var b: Vector2i = route[i] + d
			if b.x < 0 or b.y < 0 or b.x >= W or b.y >= H or g[b.y][b.x] != ".":
				continue
			if absi(b.x - start.x) + absi(b.y - start.y) == 1:
				continue
			if mech == "tipper" and absi(b.x - special.x) + absi(b.y - special.y) == 1:
				continue
			if not spots.has(b):
				spots[b] = []
			spots[b].append(i)
	var blocks := spots.keys()
	if blocks.size() < NH + NP:
		return {}
	blocks.shuffle()
	# Pickups: each hands over its parcel the first time the drive passes it.
	var shop_at := {}    # route index -> [block]
	var shops := []
	for k in NP:
		var sb: Vector2i = blocks.pop_back()
		shops.append(sb)
		var first: int = spots[sb].min()
		if not shop_at.has(first):
			shop_at[first] = []
		shop_at[first].append(sb)
	blocks.resize(NH)
	var serve := {}      # route index -> [block]
	var hcol := {}
	for b in blocks:
		var i: int = spots[b].pick_random()
		if not serve.has(i):
			serve[i] = []
		serve[i].append(b)
		hcol[b] = COLS[randi() % NC]
	# The load, worked out backwards: packages are numbered, and each takes the colour of the house it ends at.
	var syms := range(NH - NP)
	var next_sym := NH - NP
	var shop_sym := {}
	var pcol := {}
	var load_at := {}
	for i in range(1, route.size()):
		if L.flips.has(route[i]) and syms.size() >= 2:
			syms.reverse()
		load_at[i] = syms.size()
		for sb in shop_at.get(i, []):
			shop_sym[sb] = next_sym
			syms.append(next_sym)
			next_sym += 1
		for b in serve.get(i, []):
			if syms.is_empty():
				return {}
			pcol[syms.pop_back()] = hcol[b]
	if not syms.is_empty():
		return {}
	var stack := []
	for k in NH - NP:
		stack.append(LevelData.COLOR_CODES[pcol[k]])
	for sb in shops:
		g[sb.y][sb.x] = str(pcol[shop_sym[sb]]).to_upper()
	for b in blocks:
		g[b.y][b.x] = hcol[b]
	var without := ""
	if mech == "weigh":
		# A bridge on the drive, taking just what the answer has aboard there (after at least one delivery).
		var at := []
		for i in range(2, route.size() - 1):
			if load_at[i] < NH - NP and load_at[i] >= 1 and g[route[i].y][route[i].x] == "#":
				at.append(i)
		if at.is_empty():
			return {}
		var i: int = at.pick_random()
		special = route[i]
		g[special.y][special.x] = "m%d" % load_at[i]
	elif mech == "twotone":
		var k := randi() % (NH - NP)
		var other: String = COLS[(COLS.find(pcol[k]) + 1 + randi() % (NC - 1)) % NC]
		stack[k] = (pcol[k] + other) if randf() < 0.5 else (other + pcol[k])
		if randf() < 0.6:
			var b: Vector2i = blocks.pick_random()
			var o2: String = COLS[(COLS.find(hcol[b]) + 1 + randi() % (NC - 1)) % NC]
			g[b.y][b.x] = hcol[b] + o2
	var d := {"title": "", "no_revisit": true, "map": _rows(g), "stack": stack}
	var L2 := LevelData.from_dict(d, 1)
	if not L2.errors.is_empty():
		return {}
	var fin := Sim.run_checked(L2, route)
	if fin.is_empty() or not Sim.is_won(L2, fin, route):
		return {}
	var r := Solver.solve(L2, 400, 250000)
	if r["capped"] or r["count"] == 0:
		return {}
	var plans := _plans(L2)
	# Does the mechanic matter? The same job without it.
	var d0 := d.duplicate(true)
	var rows0 := []
	for row in d0["map"]:
		var toks: PackedStringArray = str(row).split(" ", false)
		for x in toks.size():
			if toks[x] == "%" or toks[x] == "*" or toks[x].begins_with("m"):
				toks[x] = "#"
		rows0.append(" ".join(toks))
	d0["map"] = rows0
	if mech == "twotone":
		without = "n/a"
	else:
		var L0 := LevelData.from_dict(d0, 1)
		var r0 := Solver.solve(L0, 400, 250000)
		without = "%d%s routes" % [r0["count"], "+" if r0["capped"] else ""]
		if mech == "tipper" or mech == "plough":
			if r0["count"] > 0:
				return {}
		elif mech == "weigh" and r0["count"] <= r["count"]:
			return {}
	var score := float(r["nodes"]) / (1.0 + maxf(0.0, plans - 2.0))
	return {"dict": d, "count": r["count"], "nodes": r["nodes"], "plans": plans, "without": without, "len": route.size() - 1, "score": score}


## How many different winning plans: routes that make the same stops (which house, from which tile, in
## which order) are one plan.
func _plans(L: LevelData) -> int:
	var seen := {}
	for r in Solver.solve_all(L, 400, 400000):
		var s := Sim.new_state(L)
		var tiles := [r[0]]
		var key := ""
		for i in range(1, r.size()):
			var res := Sim.arrive(L, s, r[i], tiles)
			tiles.append(r[i])
			for ev in res["events"]:
				if ev["type"] == "deliver":
					key += "%d@%s " % [ev["house"], r[i]]
				elif ev["type"] == "flip" or ev["type"] == "plough_used":
					key += "%s@%s " % [ev["type"], r[i]]
		seen[key] = true
	return seen.size()
