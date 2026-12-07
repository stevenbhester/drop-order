class_name Solver
extends RefCounted
## DFS over every route the player could build, using the real rules in Sim.
## A "solution" is a route that ends the moment the level is won (driving further after
## winning is not counted as a new solution). Segments don't matter here: any route can be
## split into segments wherever the player likes.
##
## On levels that allow revisits the route space is infinite, so each tile may be used at
## most REVISIT_CAP times there; the count is a difficulty signal, not gospel.
## No-revisit levels prune branches where something still needed can no longer be reached.
##
## `nodes` (partial routes explored) is a rough measure of how many tempting wrong
## routes a level has: the generator uses it to prefer deceptive levels.
##
## Parking lockers: stopped beside one, using it (Sim.use_locker) is a move of its own, at most once per stop
## (twice would just undo it). Routes handed back write that move as the same tile twice in a row ("steps");
## the search itself keeps `route` to real tiles and notes where the locker was used in `_acts`.

const REVISIT_CAP := 2

var _blocked := {}      # tiles a search must keep off (solve_from's avoid)
var L: LevelData
var count := 0
var shortest: Array = []
var limit := 20000
var max_len := 0
var capped := false
var nodes := 0
var node_limit := 4000000
var _visits := {}
var _axes := {}          # bridge -> which ways it's been crossed (1 sideways, 2 up and down, 3 both: used up)
var _acts: Array = []    # route indices (the stop) where the locker was used, in order
## When set, every winning route found is kept here (up to `limit`).
var keep_all := false
var routes: Array = []


static func solve(level: LevelData, max_solutions := 20000, max_nodes := 4000000) -> Dictionary:
	var s := Solver.new()
	s.L = level
	s.limit = max_solutions
	s.node_limit = max_nodes
	s.max_len = level.road_count() * (1 if level.no_revisit else REVISIT_CAP) + level.bridges.size() + 2 + 4 * level.lockers.size() + level.armor + 2 * level.rings.size()
	var t0 := Time.get_ticks_usec()
	s._visits = {level.start: 1}
	s._dfs([level.start], Sim.new_state(level))
	return {
		"count": s.count,
		"shortest": s.shortest,
		"capped": s.capped,
		"nodes": s.nodes,
		"ms": (Time.get_ticks_usec() - t0) / 1000.0,
	}


## Every winning route (up to `cap`), shortest first.
static func solve_all(level: LevelData, cap := 400, max_nodes := 2000000) -> Array:
	var s := Solver.new()
	s.L = level
	s.limit = cap
	s.node_limit = max_nodes
	s.keep_all = true
	s.max_len = level.road_count() * (1 if level.no_revisit else REVISIT_CAP) + level.bridges.size() + 2 + 4 * level.lockers.size() + level.armor + 2 * level.rings.size()
	s._visits = {level.start: 1}
	s._dfs([level.start], Sim.new_state(level))
	s.routes.sort_custom(func(a, b): return a.size() < b.size())
	return s.routes


## A winning route that drives over the level's present: either a winning route through it, or one that
## carries on past the last delivery to reach it ("the extra mile"). [] if the present can't be had.
static func gift_route(level: LevelData) -> Array:
	if level.gift_item == "":
		return []
	var routes := solve_all(level, 300)
	for r in routes:
		if r.has(level.gift):
			return r
	if level.return_depot:
		return []
	for r in routes:
		var tiles := Sim.tiles_of(r)
		var ext := _reach(level, tiles.duplicate(), Sim.run_steps(level, r), level.gift, 6)
		if not ext.is_empty():
			return r + ext.slice(tiles.size())
	return []


static func _reach(L: LevelData, route: Array, st: Dictionary, goal: Vector2i, depth: int) -> Array:
	if route.back() == goal:
		return route.duplicate()
	if depth <= 0:
		return []
	for d in LevelData.DIRS:
		var n: Vector2i = route.back() + d
		if not Sim.can_extend(L, route, n, st):
			continue
		route.append(n)
		var st2 := Sim.copy_state(st)
		Sim.arrive(L, st2, n, route)
		var got := _reach(L, route, st2, goal, depth - 1)
		route.pop_back()
		if not got.is_empty():
			return got
	return []


## The shortest way to finish from where the player is now: the tiles from the van's tile onwards, or [] if
## there's no way to win from here. Used for hints.
static func solve_from(level: LevelData, route: Array, state: Dictionary, max_nodes := 400000, avoid: Array = []) -> Array:
	# Steer round some tiles if it can be done (the hints keep off the road to the level's present, so a
	# hint doesn't hand out the optional reward); if it can't, the plain answer.
	if not avoid.is_empty():
		var round_it := _solve_from(level, route, state, max_nodes, avoid)
		if not round_it.is_empty():
			return round_it
	return _solve_from(level, route, state, max_nodes, [])


## Can the job still be finished from here (the Radio)? 1 yes, 0 no, -1 couldn't tell in `max_nodes` (then
## it's treated as a yes: the Radio never cries "dead end" when it doesn't know).
static func can_finish(level: LevelData, route: Array, state: Dictionary, max_nodes := 600000) -> int:
	if Sim.is_won(level, state, route):
		return 1
	var s := Solver.new()
	s.L = level
	s.limit = 1
	s.node_limit = max_nodes
	s.max_len = level.road_count() * (1 if level.no_revisit else REVISIT_CAP) + level.bridges.size() + 2 + 4 * level.lockers.size() + level.armor + 2 * level.rings.size()
	var from: Array = route.duplicate()
	if level.no_revisit:
		for t in from:
			s._visits[t] = s._visits.get(t, 0) + 1
		s._note_bridges(from)
	else:
		from = [route.back()]
		s._visits = {route.back(): 1}
	if s._hopeless(from, state):
		return 0
	s._dfs(from, Sim.copy_state(state))
	if not s.shortest.is_empty():
		return 1
	return -1 if s.capped else 0


static func _solve_from(level: LevelData, route: Array, state: Dictionary, max_nodes: int, avoid: Array) -> Array:
	var s := Solver.new()
	for t in avoid:
		s._blocked[t] = true
	s.L = level
	s.limit = 400
	s.node_limit = max_nodes
	s.max_len = level.road_count() * (1 if level.no_revisit else REVISIT_CAP) + level.bridges.size() + 2 + 4 * level.lockers.size() + level.armor + 2 * level.rings.size()
	var from: Array = route.duplicate()
	if level.no_revisit:
		for t in from:
			s._visits[t] = s._visits.get(t, 0) + 1
		s._note_bridges(from)
	else:
		# Earlier driving doesn't restrict anything on these levels: search afresh from the van.
		from = [route.back()]
		s._visits = {route.back(): 1}
	if s._hopeless(from, state):
		return []
	s._dfs(from, Sim.copy_state(state))
	if s.shortest.is_empty():
		return []
	return s.shortest.slice(from.size() - 1)


func _dfs(route: Array, state: Dictionary, acted := false) -> void:
	if count >= limit or nodes >= node_limit:
		capped = true
		return
	nodes += 1
	var last: Vector2i = route.back()
	for d in LevelData.DIRS:
		var nxt: Vector2i = last + d
		if not Sim.can_extend(L, route, nxt, state) or _blocked.has(nxt):
			continue
		var v: int = _visits.get(nxt, 0)
		if not L.no_revisit and v >= REVISIT_CAP:
			continue
		var st := Sim.copy_state(state)
		Sim.arrive(L, st, nxt, route)
		route.append(nxt)
		_visits[nxt] = v + 1
		var ax: int = _axes.get(nxt, 0)
		if L.bridges.has(nxt):
			_axes[nxt] = ax | (1 if d.x != 0 else 2)
		if Sim.is_won(L, st, route):
			_found(route)
		elif route.size() + _acts.size() < max_len and not _hopeless(route, st, true):
			_dfs(route, st)
		route.pop_back()
		_visits[nxt] = v
		if L.bridges.has(nxt):
			_axes[nxt] = ax
	# Stopped here: use the parking locker (once per stop).
	if not acted and route.size() >= 1 and Sim.locker_here(L, state, last) >= 0:
		var st := Sim.copy_state(state)
		Sim.use_locker(L, st, last, route.slice(0, route.size() - 1))
		_acts.append(route.size() - 1)
		if Sim.is_won(L, st, route):
			_found(route)
		elif route.size() + _acts.size() < max_len and not _hopeless(route, st, false):
			_dfs(route, st, true)
		_acts.pop_back()


## A win: counted, and kept as steps (locker uses written in).
func _found(route: Array) -> void:
	count += 1
	var steps := _steps(route)
	if keep_all:
		routes.append(steps)
	if shortest.is_empty() or steps.size() < shortest.size():
		shortest = steps


## The route with each locker use written in as its tile again.
func _steps(route: Array) -> Array:
	if _acts.is_empty():
		return route.duplicate()
	var out := []
	var j := 0
	for i in route.size():
		out.append(route[i])
		while j < _acts.size() and _acts[j] == i:
			out.append(route[i])
			j += 1
	return out


## True if something still needed can't be reached any more: a house still waiting, a
## shop still holding a parcel, a locker keeping a package, or (return levels) the depot. Only valid without revisits.
## (`can_act`: the van may still use a parking locker at this stop; it hasn't yet.)
func _hopeless(route: Array, st: Dictionary, can_act := true) -> bool:
	if not L.no_revisit:
		return false
	if Sim.parked(L, route):
		return true
	var last: Vector2i = route.back()
	if L.has_exit() and last == L.exit:
		# On the exit too soon: it can't be come back to.
		return true
	# Each bash left in the tire armor lets one torn-up tile be crossed: `reach` is then every tile that can
	# be got to over at most that many of them (generous, so never a false alarm).
	var spare := int(st.get("armor", 0))
	var reach := {last: 0}
	var queue := [last]
	while not queue.is_empty():
		var t: Vector2i = queue.pop_back()
		for d in LevelData.DIRS:
			var n: Vector2i = t + d
			if not L.is_road(n):
				continue
			var cost: int = reach[t] + (1 if _used_up(n) else 0)
			if cost > spare or (reach.has(n) and reach[n] <= cost):
				continue
			reach[n] = cost
			queue.append(n)
	if spare > 0 or (can_act and Sim.locker_here(L, st, last) >= 0):
		# (The tile the van's on can be come back to as well. Or the van can use the locker it's stopped
		# beside, and whatever's beside this tile gets another go: park a fragile package and the pickup
		# here opens.)
		last = Vector2i(-99, -99)
	var fills: Array = st["fills"]
	for h in L.houses.size():
		if fills[h] < L.houses[h].order and not _touches(L.house_roads[h], reach, last):
			return true
	var picked: Array = st["picked"]
	for k in L.shops.size():
		if picked[k] < L.shops[k].count and not _touches(L.shop_roads[k], reach, last):
			return true
	var held: Array = st.get("held", [])
	for k in held.size():
		if held[k] != "" and not _touches(L.locker_roads[k], reach, last):
			return true
	if L.has_exit() and not reach.has(L.exit):
		return true
	if L.return_depot:
		var home := false
		for d in LevelData.DIRS:
			if reach.has(L.start + d):
				home = true
				break
		if not home:
			return true
	return false


func _touches(roads: Array, reach: Dictionary, last: Vector2i) -> bool:
	for rp in roads:
		if reach.has(rp) and rp != last:
			return true
	return false


func _used_up(t: Vector2i) -> bool:
	if L.rings.has(t):
		return false
	if L.rubble.has(t):
		return true
	if L.bridges.has(t):
		return int(_axes.get(t, 0)) == 3
	return int(_visits.get(t, 0)) >= 1


## The bridges a route already driven has crossed, and which way.
func _note_bridges(route: Array) -> void:
	for i in range(1, route.size()):
		if L.bridges.has(route[i]):
			_axes[route[i]] = int(_axes.get(route[i], 0)) | (1 if (route[i] - route[i - 1]).x != 0 else 2)


static func describe(L: LevelData, r: Dictionary) -> String:
	var n: int = r["count"]
	var s := "%d%s solution%s" % [n, "+" if r["capped"] else "", "" if n == 1 else "s"]
	if n > 0:
		s += " · shortest %d tiles" % (r["shortest"].size() - 1)
	s += " · %d nodes · %.0f ms" % [r.get("nodes", 0), r["ms"]]
	if not L.no_revisit:
		s += " · revisits on (≤%d/tile)" % REVISIT_CAP
	return s
