class_name WorldLawn
extends Node2D
## The streak-fire world on a daily's board: little things from the props that are out (a s'mores camp, a
## first-aid tent, a singed gnome...) on some of the empty lawn tiles, where the zone's own scenery would
## stand. The more kinds are out, the more tiles they take between them, and the fewer each one gets, so a
## world of one thing is that thing everywhere and a world of ten is one or two of each. Never on a road,
## a building, a pickup or a hazard: only ground the level leaves empty. It changes nothing about the puzzle.
## (The pictures are FireScene.draw_tile_prop's; they move, so this redraws a dozen times a second.)

const REDRAW_EVERY := 1.0 / 12.0

var L: LevelData
var tile := 100.0
## Empty tile -> [prop id, seed].
var spots := {}
var _t := 0.0
var _acc := 0.0


## How many of `empties` empty tiles a world with `kinds` things out takes.
static func share(kinds: int, empties: int) -> int:
	if kinds <= 0 or empties <= 0:
		return 0
	return clampi(int(round(empties * minf(0.85, 0.28 + 0.07 * kinds))), mini(kinds, empties), empties)


## Which tiles get what, for `world` on `level`: the same every time for the same level and world.
static func plan(level: LevelData, world: Dictionary) -> Dictionary:
	var out := {}
	var w := FireWorld.clean(world)
	var kinds: Array = []
	for id in FireWorld.prop_order():
		if (w["on"] as Array).has(id):
			kinds.append(id)
	if kinds.is_empty():
		return out
	var empties: Array = []
	for y in level.height:
		for x in level.width:
			var p := Vector2i(x, y)
			if level.cell(p) == LevelData.Cell.BLOCK:
				empties.append(p)
	# (Shuffled by the level's own number, so a retry doesn't move anything.)
	empties.sort_custom(func(a, b): return hash([level.number, a.x, a.y, 7]) < hash([level.number, b.x, b.y, 7]))
	var n := share(kinds.size(), empties.size())
	# (Which kind leads the round goes by the level too: with few tiles, it isn't always the cheapest thing.)
	var lead := posmod(hash([level.number, 11]), kinds.size())
	for i in n:
		out[empties[i]] = [kinds[(i + lead) % kinds.size()], posmod(hash([level.number, i, 3]), 97)]
	return out


func setup(level: LevelData, tile_size: float, world: Dictionary) -> void:
	L = level
	tile = tile_size
	spots = plan(level, world)


func owns(p: Vector2i) -> bool:
	return spots.has(p)


func _process(delta: float) -> void:
	_t += delta
	_acc += delta
	if _acc >= REDRAW_EVERY:
		_acc = 0.0
		queue_redraw()


func _draw() -> void:
	for p in spots:
		var s: Array = spots[p]
		FireScene.draw_tile_prop(self, str(s[0]), (Vector2(p) + Vector2(0.5, 0.5)) * tile, tile, _t, int(s[1]))
