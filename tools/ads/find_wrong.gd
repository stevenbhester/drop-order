extends SceneTree
## For the pitch reel: on each job given, the route a player who just heads for the next delivery would drive,
## and how it ends (won, or stuck with packages left). Also, where a job has two answers, both.
##   godot --headless --path . --script res://tools/ads/find_wrong.gd -- 9 13 14 17

func _init() -> void:
	var levels: Array = JSON.parse_string(FileAccess.get_file_as_string("res://levels/levels.json"))["levels"]
	for a in OS.get_cmdline_user_args():
		var n := int(a)
		var L := LevelData.from_dict(levels[n - 1], n)
		var route: Array = [L.start]
		var st := Sim.new_state(L)
		while not Sim.is_won(L, st, route) and Sim.has_move(L, route, st) and route.size() < 60:
			var best := Vector2i(-99, -99)
			var bd := 9999
			for d in LevelData.DIRS:
				var t: Vector2i = route.back() + d
				if not Sim.can_extend(L, route, t, st):
					continue
				var dist := _dist(L, route, st, t)
				# straight on wins a tie
				if dist < bd or (dist == bd and route.size() >= 2 and t - route.back() == route.back() - route[route.size() - 2]):
					bd = dist
					best = t
			Sim.arrive(L, st, best, route)
			route.append(best)
		var won := Sim.is_won(L, st, route)
		print("%d %s: greedy %s after %d tiles, %d of %d delivered: %s" % [n, L.title, "WINS" if won else "STUCK", route.size() - 1,
			Sim.delivered_count(st), L.total_orders(), _letters(route)])
		var all := Solver.solve_all(L, 20)
		for r in all:
			print("     answer (%d tiles): %s" % [r.size() - 1, _letters(r)])
	quit()


## Tiles from `t` to the nearest road beside a house that wants the top package (over road not yet driven).
func _dist(L: LevelData, route: Array, st: Dictionary, t: Vector2i) -> int:
	var top := Sim.top_color(L, st)
	var goals := {}
	for h in L.houses.size():
		if st["fills"][h] < L.houses[h].order and (top == "" or LevelData.fits(top, L.houses[h].color)):
			for r in L.house_roads[h]:
				goals[r] = true
	if top == "":
		for k in L.shops.size():
			if st["picked"][k] < L.shops[k].count:
				for r in L.shop_roads[k]:
					goals[r] = true
	var seen := {t: 0}
	var q := [t]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		if goals.has(c):
			return seen[c]
		for d in LevelData.DIRS:
			var nx: Vector2i = c + d
			if L.is_road(nx) and not seen.has(nx) and not route.has(nx):
				seen[nx] = seen[c] + 1
				q.append(nx)
	return 999


func _letters(r: Array) -> String:
	var s := ""
	for i in range(1, r.size()):
		var d: Vector2i = r[i] - r[i - 1]
		s += "*" if d == Vector2i.ZERO else ("R" if d.x > 0 else ("L" if d.x < 0 else ("D" if d.y > 0 else "U")))
	return s
