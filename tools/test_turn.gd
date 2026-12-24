extends SceneTree
## Headless check of the quarter turn sideways play gives tall boards (LevelData.turned): for every level,
## daily, side road and speedrun course, the turned level is the same puzzle.
##   godot --headless --path . --script res://tools/test_turn.gd
## For each: local() and canon() undo each other on every tile; the as-written answer, carried onto the
## turned board, is a legal drive that wins and leaves the same load, deliveries, pickups and lockers; an
## answer found on the turned board, carried back, wins as written; and both boards have the same number of
## answers. Exits with code 1 if anything differs.


func _same(a: Dictionary, b: Dictionary) -> bool:
	return a.get("stack") == b.get("stack") and a.get("fills") == b.get("fills") and a.get("picked") == b.get("picked") \
		and a.get("held") == b.get("held") and int(a.get("armor", 0)) == int(b.get("armor", 0))


func _init() -> void:
	var levels := Levels.load_all() + Daily.puzzles() + SideRoads.all_levels() + Speedrun.all_levels()
	var bad := 0
	var tall := 0
	var counted := 0
	for L in levels:
		var T: LevelData = L.turned()
		var errs := []
		if T.width != L.height or T.height != L.width:
			errs.append("size")
		for y in L.height:
			for x in L.width:
				var p := Vector2i(x, y)
				if T.canon(T.local(p)) != p or L.cell(p) != T.cell(T.local(p)):
					errs.append("tile %s" % p)
		for i in L.houses.size():
			if T.houses[i].pos != T.local(L.houses[i].pos) or T.houses[i].color != L.houses[i].color:
				errs.append("house %d" % i)
		for i in L.shops.size():
			if T.shops[i].pos != T.local(L.shops[i].pos):
				errs.append("shop %d" % i)
		for p in L.oneway:
			# (An arrow still points at the same neighbour.)
			if T.local(p) + T.oneway.get(T.local(p), Vector2i.ZERO) != T.local(p + L.oneway[p]):
				errs.append("one-way %s" % p)
		if L.has_exit() and T.local(L.exit) + T.exit_dir() != T.local(L.exit + L.exit_dir()):
			errs.append("exit")
		var r := Solver.solve(L)
		var rt := Solver.solve(T)
		if not bool(r["capped"]) and not bool(rt["capped"]):
			counted += 1
			if int(r["count"]) != int(rt["count"]):
				errs.append("answers: %d as written, %d turned" % [r["count"], rt["count"]])
		var sol: Array = r["shortest"]
		if not sol.is_empty():
			var there := sol.map(func(p: Vector2i) -> Vector2i: return T.local(p))
			var a := Sim.run_checked(L, sol)
			var b := Sim.run_checked(T, there)
			if b.is_empty() or not Sim.is_won(T, b, Sim.tiles_of(there)) or not _same(a, b):
				errs.append("the written answer doesn't carry over")
		var solt: Array = rt["shortest"]
		if not solt.is_empty():
			var back := solt.map(func(p: Vector2i) -> Vector2i: return T.canon(p))
			var c := Sim.run_checked(L, back)
			if c.is_empty() or not Sim.is_won(L, c, Sim.tiles_of(back)):
				errs.append("the turned answer doesn't carry back")
		if (sol.size() != solt.size()) and not bool(r["capped"]) and not bool(rt["capped"]):
			errs.append("shortest: %d as written, %d turned" % [sol.size(), solt.size()])
		if L.height > L.width:
			tall += 1
		if not errs.is_empty():
			bad += 1
			print("FAIL %d “%s”: %s" % [L.number, L.title, ", ".join(errs.slice(0, 6))])
	print("turn test: %d levels (%d taller than wide, %d with every answer counted), %d differ" % [levels.size(), tall, counted, bad])
	print("turn test: all ok" if bad == 0 else "turn test: FAILED")
	quit(1 if bad > 0 else 0)
