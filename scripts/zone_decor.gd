class_name ZoneDecor
extends Node2D
## The scenery on a job's empty ground, in the style of the zone it's in (RoadMap.REGIONS): maples and
## birdbaths in Maple Suburbs, cacti and sand in Cactus Canyon, skulls and cracked earth in Death Valley,
## tire stacks and oil in Wreckers' Row, rockets and craters on The Extra Mile... It only ever stands on
## empty tiles (LevelData.Cell.BLOCK), inside them, and under everything else on the board, so whatever road
## and building looks are worn, the zone still shows. Nothing here looks like a package, a house, a cone or an
## arrow (the game's own pieces).
##
## Placement is seeded by the job's number, so a job always looks the same. It's drawn once (this node never
## redraws); a few small living things (a gull, a flickering neon sign, a blinking mast light: MAX_LIFE at most)
## are their own little nodes, drawn once too, that only move, turn or fade.
##
## Board adds it as its first child and asks owns() before drawing its plain round trees.

const MAX_LIFE := 3
## How big the scenery stands (a prop's drawing is to the scale of a tile this many times its size).
const LIFE_SCALE := 1.5

## Zone (RoadMap.REGIONS order) -> theme.
const ZONE_THEMES := ["maple", "downtown", "sunflower", "cactus", "pine", "beach", "frost", "harbour", "neon",
	"orchard", "detour", "mesa", "summit", "longhaul", "deathvalley", "wreckers", "quarry", "wharf", "glassworks",
	"ringroad", "space"]

## Per theme: "ground" a colour for patches of ground (or none), "big" the main props, "small" the little
## ones beside them, "life" the living ones ({"kind", "base": a static prop under it, "off": where on it}).
const THEMES := {
	"maple": {"big": ["maple", "maple", "hedge", "birdbath"], "small": ["flowers", "leaves", "leaves"],
		"life": [{"kind": "butterfly"}]},
	"downtown": {"big": ["lamp", "bench", "hydrant", "bin"], "small": ["hydrant", "puddle", "planter"],
		"life": [{"kind": "pigeon"}]},
	"sunflower": {"ground": "c2a06a", "big": ["sunflower", "sunflower", "hay_roll"], "small": ["crops", "crops", "sunflower"],
		"life": [{"kind": "crow"}]},
	"cactus": {"ground": "efcf98", "big": ["saguaro", "saguaro", "rock"], "small": ["prickly", "rock", "pebbles"],
		"life": [{"kind": "tumbleweed"}]},
	"pine": {"big": ["pine", "pine", "boulder"], "small": ["log", "mushrooms", "pebbles"],
		"life": [{"kind": "songbird"}]},
	"beach": {"ground": "f3e2b2", "big": ["umbrella", "umbrella", "rock"], "small": ["starfish", "shell", "shell"],
		"life": [{"kind": "gull"}]},
	"frost": {"ground": "f2f7fc", "big": ["snowy_pine", "snowy_pine", "snowman", "ice_rock"], "small": ["ice_rock", "pebbles"],
		"life": [{"kind": "snow"}]},
	"harbour": {"big": ["pool", "anchor", "bollard"], "small": ["rope", "shell"],
		"life": [{"kind": "buoy", "base": "pool", "off": [0.0, -0.06]}, {"kind": "gull"}]},
	"neon": {"big": ["neon", "neon", "lamp_neon", "bin"], "small": ["puddle_neon", "puddle_neon"],
		"life": [{"kind": "neon_flicker"}]},
	"orchard": {"big": ["apple", "apple", "scarecrow", "hay_roll"], "small": ["pumpkin", "pumpkin", "leaves"],
		"life": [{"kind": "crow"}]},
	"detour": {"big": ["dirt_pile", "picnic", "bench", "lamp"], "small": ["bin", "puddle"],
		"life": [{"kind": "pigeon"}]},
	"mesa": {"ground": "dba478", "big": ["mesa_rock", "mesa_rock", "saguaro", "dead_tree"], "small": ["rock", "pebbles"],
		"life": [{"kind": "bolt", "base": "cloud_dark", "off": [0.0, 0.0]}, {"kind": "tumbleweed"}]},
	"summit": {"big": ["antenna", "dish", "cloud", "flagpole"], "small": ["cloud_small", "pebbles"],
		"life": [{"kind": "beacon", "base": "antenna", "off": [0.0, -0.36]}, {"kind": "flag", "base": "flagpole", "off": [0.0, -0.34]}]},
	"longhaul": {"big": ["haystack", "fence", "tuft"], "small": ["tuft", "tuft", "pebbles"],
		"life": [{"kind": "firefly"}]},
	"deathvalley": {"ground": "caa27a", "big": ["skull", "dead_tree", "dead_cactus", "bones"], "small": ["cracks", "pebbles", "bones"],
		"life": [{"kind": "vulture"}]},
	"wreckers": {"ground": "b7ab9b", "big": ["tires", "scrap", "scrap", "barrel"], "small": ["oil", "bolts", "oil"],
		"life": [{"kind": "smoke", "base": "scrap", "off": [0.0, -0.12]}]},
	"quarry": {"ground": "dcc69e", "big": ["gravel", "gravel", "boulder", "barrel_tipped"], "small": ["pebbles", "rock"],
		"life": [{"kind": "dust", "base": "gravel", "off": [0.0, -0.08]}]},
	"wharf": {"big": ["net", "pool", "barrel", "bollard"], "small": ["rope", "rope", "shell"],
		"life": [{"kind": "gull"}, {"kind": "buoy", "base": "pool", "off": [0.0, -0.06]}]},
	"glassworks": {"ground": "d6dde6", "big": ["kiln", "bottles", "vase", "bubble_roll"], "small": ["shards", "marbles", "shards"],
		"life": [{"kind": "kiln_glow", "base": "kiln", "off": [0.0, -0.07]}, {"kind": "glint", "base": "vase", "off": [0.03, -0.2]}]},
	"ringroad": {"big": ["flowerbed", "fountain", "lamp"], "small": ["flowers", "planter"],
		"life": [{"kind": "spray", "base": "fountain", "off": [0.0, -0.1]}]},
	"space": {"ground": "bcb8cc", "big": ["rocket", "crater", "dish", "telescope"], "small": ["crater_small", "pebbles"],
		"life": [{"kind": "satellite"}, {"kind": "star"}]},
}

var L: LevelData
var tile := 100.0
var theme := ""
## Empty tiles to leave alone (something else stands there: WorldLawn's). Set before setup().
var skip := {}
## Empty tile -> what's on it: {"patch": [Vector3 (x, y, r) in tile units], "props": [[kind, ground point, scale]]}.
var _spots := {}
var _mesh: ArrayMesh


## The theme for job number `n` ("" for none). Road jobs go by their zone; a detour by the zone of the job it
## turns off at; dailies and speedrun courses take one in turn from the zones.
static func theme_for(n: int) -> String:
	var zk := -1
	if n >= 1 and n < SideRoads.NUMBER_BASE:
		zk = Zones.of(n)
	elif n >= SideRoads.NUMBER_BASE and n < Speedrun.NUMBER_BASE:
		var i := n - SideRoads.NUMBER_BASE
		if i >= 20:
			i = (i - 20) / 6
		var all := SideRoads.defs()
		if i < all.size():
			zk = Zones.of(int(all[i].get("after", 1)))
	elif n >= Speedrun.NUMBER_BASE and n < Daily.NUMBER_BASE:
		zk = posmod((n - Speedrun.NUMBER_BASE) * 5 + 3, ZONE_THEMES.size())
	elif n >= Daily.NUMBER_BASE:
		zk = posmod((n - Daily.NUMBER_BASE) * 8 + 1, ZONE_THEMES.size())
	if zk < 0 or zk >= ZONE_THEMES.size():
		return ""
	return ZONE_THEMES[zk]


func setup(level: LevelData, tile_size: float) -> void:
	L = level
	tile = tile_size
	theme = theme_for(L.number)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--decor="):
			# Debug: dress the job as another zone ("--decor=space"), or none ("--decor=none").
			theme = a.trim_prefix("--decor=")
	if not THEMES.has(theme):
		theme = ""
		return
	var th: Dictionary = THEMES[theme]
	var big: Array = th["big"]
	var small: Array = th["small"]
	var empties: Array = []
	for y in L.height:
		for x in L.width:
			var p := Vector2i(x, y)
			if L.cell(p) == LevelData.Cell.BLOCK and not skip.has(p):
				empties.append(p)
	for p in empties:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([L.number, p.x, p.y, theme])
		var spot := {"patch": [], "props": []}
		if th.has("ground") and rng.randf() < 0.7:
			for k in rng.randi_range(3, 4):
				spot["patch"].append(Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1), rng.randf_range(0.24, 0.32)))
		var corner := Vector2(-1 if rng.randf() < 0.5 else 1, -1 if rng.randf() < 0.5 else 1)
		if rng.randf() < 0.72:
			var g := Vector2(rng.randf_range(-0.07, 0.07), rng.randf_range(0.15, 0.19))
			spot["props"].append([big[rng.randi() % big.size()], g, rng.randf_range(1.45, 1.6), rng.randf()])
			if rng.randf() < 0.5:
				var g2 := Vector2(-signf(g.x if g.x != 0.0 else 1.0) * rng.randf_range(0.22, 0.28), rng.randf_range(0.26, 0.32))
				spot["props"].append([small[rng.randi() % small.size()], g2, rng.randf_range(1.25, 1.45), rng.randf()])
		elif rng.randf() < 0.55:
			spot["props"].append([small[rng.randi() % small.size()], corner * Vector2(0.16, 0.1) + Vector2(0, 0.12), rng.randf_range(1.45, 1.6), rng.randf()])
		_spots[p] = spot
	# The living things: on a few empty tiles, picked by the job's seed, standing alone on them (with their
	# base prop, if they have one).
	var lifes: Array = th.get("life", [])
	if lifes.is_empty() or empties.is_empty():
		queue_redraw()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([L.number, theme, "life"])
	var order := empties.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = order[i]
		order[i] = order[j]
		order[j] = tmp
	var want := mini(MAX_LIFE, maxi(1, empties.size() / 6))
	for i in mini(want, order.size()):
		var p: Vector2i = order[i]
		var lf: Dictionary = lifes[i % lifes.size()]
		var g := Vector2(rng.randf_range(-0.06, 0.06), 0.14)
		var props: Array = []
		if lf.has("base"):
			props.append([lf["base"], g, LIFE_SCALE, rng.randf()])
		_spots[p]["props"] = props
		var n := Life.new()
		n.kind = lf["kind"]
		n.s = tile * LIFE_SCALE
		n.ph = rng.randf() * TAU
		var off: Array = lf.get("off", [0.0, -0.06 if lf["kind"] == "tumbleweed" else (0.0 if lf["kind"] in ["pigeon", "crow", "songbird"] else -0.12)])
		n.base = (Vector2(p) + Vector2(0.5, 0.5) + g) * tile + Vector2(off[0], off[1]) * tile * LIFE_SCALE
		n.position = n.base
		add_child(n)
	queue_redraw()


## Does the scenery dress tile `p`? (Then the board leaves out its plain trees there.)
func owns(p: Vector2i) -> bool:
	return theme != "" and _spots.has(p)


func _draw() -> void:
	if theme == "":
		return
	if _mesh == null:
		# Everything goes into one mesh, so the whole scenery is a single draw call.
		var b := Batch.new()
		var th: Dictionary = THEMES[theme]
		if th.has("ground"):
			# (At night the ground goes most of the way to the grass, or the patches read as holes.)
			var gc := m(Color(th["ground"]).lerp(Palette.GRASS, 0.55 if Palette.night else 0.18))
			for p in _spots:
				var c := (Vector2(p) + Vector2(0.5, 0.5)) * tile
				for q in _spots[p]["patch"]:
					oval(b, c + Vector2(q.x, q.y) * tile, q.z * tile * 1.05, q.z * tile * 0.92, gc, 16)
		for p in _spots:
			var c := (Vector2(p) + Vector2(0.5, 0.5)) * tile
			for pr in _spots[p]["props"]:
				draw_prop(b, pr[0], c + pr[1] * tile, tile * pr[2], pr[3])
		_mesh = b.mesh()
	if _mesh:
		draw_mesh(_mesh, null)


# ------------------------------------------------------------------------------------------------- drawing

static var _units := {}


## A colour toned down for scenery: a touch toward the grass, and darker at night.
static func m(c: Color) -> Color:
	var k := c.lerp(Palette.GRASS, 0.16)
	if Palette.night:
		k = k.darkened(0.3).lerp(Palette.GRASS, 0.12)
	k.a = c.a
	return k


static func h(hex: String) -> Color:
	return m(Color(hex))


static func _unit(n: int) -> PackedVector2Array:
	if not _units.has(n):
		var pts := PackedVector2Array()
		for i in n:
			pts.append(Vector2.from_angle(TAU * i / n))
		_units[n] = pts
	return _units[n]


static func oval(ci, c: Vector2, rx: float, ry: float, col: Color, n := 12) -> void:
	var pts := _unit(n).duplicate()
	for i in pts.size():
		pts[i] = c + Vector2(pts[i].x * rx, pts[i].y * ry)
	ci.draw_colored_polygon(pts, col)


static func disc(ci, c: Vector2, r: float, col: Color, n := 12) -> void:
	oval(ci, c, r, r, col, n)


static func shadow(ci, c: Vector2, w: float) -> void:
	oval(ci, c, w, w * 0.32, Color(0, 0, 0, 0.13 if not Palette.night else 0.22), 12)


static func poly(ci, c: Vector2, s: float, pts: Array, col: Color) -> void:
	var pv := PackedVector2Array()
	for q in pts:
		pv.append(c + q * s)
	ci.draw_colored_polygon(pv, col)


static func ln(ci, c: Vector2, s: float, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	ci.draw_line(c + a * s, c + b * s, col, w * s)


static func box(ci, c: Vector2, s: float, x: float, y: float, w: float, hh: float, col: Color) -> void:
	ci.draw_rect(Rect2(c + Vector2(x, y) * s, Vector2(w, hh) * s), col)


## Prop `kind` standing on ground point `c`, about `s` (a tile) to scale; `v` 0..1 picks a variant.
static func draw_prop(ci, kind: String, c: Vector2, s: float, v: float) -> void:
	var V := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * s
	match kind:
		# ---- greenery
		"maple", "apple":
			shadow(ci, c, s * 0.15)
			box(ci, c, s, -0.022, -0.14, 0.044, 0.14, h("7a5232"))
			var leaf: Color = h(["e8833a", "d9542f", "eda93a"][int(v * 3.0) % 3]) if kind == "maple" else h("5ea24f")
			disc(ci, V.call(-0.08, -0.17), s * 0.095, leaf.darkened(0.08))
			disc(ci, V.call(0.08, -0.18), s * 0.1, leaf.darkened(0.08))
			disc(ci, V.call(0.0, -0.23), s * 0.13, leaf)
			disc(ci, V.call(-0.045, -0.27), s * 0.05, leaf.lightened(0.18))
			if kind == "apple":
				for q in [Vector2(-0.07, -0.2), Vector2(0.05, -0.26), Vector2(0.09, -0.16), Vector2(-0.02, -0.15)]:
					disc(ci, c + q * s, s * 0.022, h("d83a34"), 8)
		"pine", "snowy_pine":
			shadow(ci, c, s * 0.13)
			box(ci, c, s, -0.02, -0.07, 0.04, 0.07, h("6e4a2e"))
			var g := h("3f7d4f")
			for k in 3:
				var y := -0.06 - k * 0.09
				var w := 0.15 - k * 0.035
				poly(ci, c, s, [Vector2(-w, y), Vector2(w, y), Vector2(0, y - 0.14)], g.lightened(k * 0.05))
				if kind == "snowy_pine":
					poly(ci, c, s, [Vector2(-w * 0.45, y - 0.08), Vector2(w * 0.45, y - 0.08), Vector2(0, y - 0.14)], h("f4f8fc"))
		"hedge":
			shadow(ci, c, s * 0.18)
			var g := h("4f8f45")
			oval(ci, V.call(0, -0.06), s * 0.17, s * 0.07, g)
			for x in [-0.1, 0.0, 0.1]:
				disc(ci, V.call(x, -0.1), s * 0.06, g.lightened(0.06))
			oval(ci, V.call(-0.05, -0.13), s * 0.05, s * 0.02, g.lightened(0.2))
		"flowers", "flowerbed":
			var big := kind == "flowerbed"
			if big:
				shadow(ci, c, s * 0.17)
				oval(ci, V.call(0, -0.04), s * 0.17, s * 0.1, h("8a6242"))
			else:
				oval(ci, c, s * 0.11, s * 0.045, h("5c9e4a"))
			var cols := ["ff8fab", "ffd166", "ffffff", "c792ea"]
			var n := 7 if big else 4
			for k in n:
				var a := TAU * k / n + v * 3.0
				var q: Vector2 = V.call(cos(a) * (0.12 if big else 0.07), (-0.04 if big else -0.02) + sin(a) * (0.06 if big else 0.025))
				disc(ci, q, s * 0.026, h(cols[(k + int(v * 4.0)) % cols.size()]), 8)
			if big:
				disc(ci, V.call(0, -0.05), s * 0.03, h("ffd166"), 8)
		"leaves":
			for k in 4:
				var q: Vector2 = V.call(-0.08 + k * 0.05, -0.01 + sin(k * 2.3 + v * 6.0) * 0.03)
				oval(ci, q, s * 0.022, s * 0.013, h(["e8833a", "d9542f", "eda93a"][k % 3]), 8)
		"tuft":
			var g := h("6fae55") if theme_dry(v) else h("5f9f4c")
			for k in 5:
				var a := -PI / 2 + (k - 2) * 0.32
				ln(ci, c, s, Vector2((k - 2) * 0.015, 0), Vector2((k - 2) * 0.015, 0) + Vector2.from_angle(a) * 0.09, g, 0.018)
		"mushrooms":
			for k in 2:
				var q: Vector2 = V.call(k * 0.06 - 0.03, -k * 0.01)
				box(ci, q, s, -0.008, -0.04, 0.016, 0.04, h("efe6d2"))
				poly(ci, q, s, [Vector2(-0.035, -0.035), Vector2(0.035, -0.035), Vector2(0.02, -0.06), Vector2(-0.02, -0.06)], h("d9544a"))
		"sunflower":
			var t := 0.26 + v * 0.06
			ln(ci, c, s, Vector2.ZERO, Vector2(0, -t), h("4f8f3a"), 0.022)
			oval(ci, V.call(0.04, -t * 0.45), s * 0.04, s * 0.018, h("5c9e4a"))
			oval(ci, V.call(-0.04, -t * 0.3), s * 0.04, s * 0.018, h("5c9e4a"))
			for k in 8:
				disc(ci, V.call(0, -t) + Vector2.from_angle(TAU * k / 8.0) * s * 0.055, s * 0.03, h("f2c230"), 8)
			disc(ci, V.call(0, -t), s * 0.04, h("7a5230"), 10)
		"crops":
			for r in 3:
				for k in 4:
					oval(ci, V.call(-0.11 + k * 0.075, -0.06 + r * 0.045), s * 0.025, s * 0.014, h("6aa84f"), 8)
		"pumpkin":
			shadow(ci, c, s * 0.08)
			var o := h("e8862f")
			oval(ci, V.call(-0.03, -0.045), s * 0.04, s * 0.045, o.darkened(0.08), 10)
			oval(ci, V.call(0.03, -0.045), s * 0.04, s * 0.045, o.darkened(0.08), 10)
			oval(ci, V.call(0, -0.045), s * 0.04, s * 0.048, o, 10)
			box(ci, c, s, -0.008, -0.105, 0.016, 0.02, h("5c7a3a"))
		"hay_roll":
			shadow(ci, c, s * 0.15)
			var y := h("e0b85a")
			box(ci, c, s, -0.11, -0.2, 0.12, 0.2, y.darkened(0.12))
			oval(ci, V.call(0.01, -0.1), s * 0.07, s * 0.1, y, 14)
			oval(ci, V.call(-0.11, -0.1), s * 0.07, s * 0.1, y.darkened(0.12), 14)
			ci.draw_arc(V.call(0.01, -0.1), s * 0.04, 0, TAU * 0.8, 10, y.darkened(0.25), s * 0.012)
		"haystack":
			shadow(ci, c, s * 0.16)
			var y := h("d9b25a")
			poly(ci, c, s, [Vector2(-0.16, 0), Vector2(0.16, 0), Vector2(0.09, -0.14), Vector2(0, -0.19), Vector2(-0.09, -0.14)], y)
			for k in 3:
				ln(ci, c, s, Vector2(-0.1 + k * 0.08, -0.02), Vector2(-0.07 + k * 0.06, -0.12), y.darkened(0.18), 0.01)
		"scarecrow":
			shadow(ci, c, s * 0.1)
			var wood := h("8a6242")
			ln(ci, c, s, Vector2.ZERO, Vector2(0, -0.32), wood, 0.022)
			ln(ci, c, s, Vector2(-0.13, -0.2), Vector2(0.13, -0.2), wood, 0.02)
			poly(ci, c, s, [Vector2(-0.07, -0.22), Vector2(0.07, -0.22), Vector2(0.06, -0.1), Vector2(-0.06, -0.1)], h("b44c3c"))
			disc(ci, V.call(0, -0.27), s * 0.045, h("e9cf8e"), 10)
			poly(ci, c, s, [Vector2(-0.075, -0.29), Vector2(0.075, -0.29), Vector2(0, -0.36)], h("7a5a3a"))
		"saguaro", "dead_cactus":
			shadow(ci, c, s * 0.1)
			var g := h("5f9e56") if kind == "saguaro" else h("9b8a6c")
			box(ci, c, s, -0.035, -0.28, 0.07, 0.28, g)
			disc(ci, V.call(0, -0.28), s * 0.035, g, 10)
			var arm := 1.0 if v < 0.5 else -1.0
			box(ci, c, s, arm * 0.035 - (0.06 if arm < 0 else 0.0), -0.15, 0.06, 0.035, g)
			box(ci, c, s, arm * 0.07 - 0.0175, -0.23, 0.035, 0.1, g)
			disc(ci, V.call(arm * 0.07, -0.23), s * 0.0175, g, 8)
			box(ci, c, s, -arm * 0.035 - (0.05 if -arm < 0 else 0.0), -0.1, 0.05, 0.03, g)
			box(ci, c, s, -arm * 0.065 - 0.015, -0.16, 0.03, 0.07, g)
			disc(ci, V.call(-arm * 0.065, -0.16), s * 0.015, g, 8)
			ln(ci, c, s, Vector2(0, -0.02), Vector2(0, -0.27), g.lightened(0.15), 0.008)
		"prickly":
			shadow(ci, c, s * 0.08)
			var g := h("6aa85a")
			oval(ci, V.call(0, -0.05), s * 0.045, s * 0.055, g, 10)
			oval(ci, V.call(0.04, -0.12), s * 0.035, s * 0.045, g.lightened(0.06), 10)
			disc(ci, V.call(0.04, -0.17), s * 0.014, h("f07aa0"), 8)
		"dead_tree":
			shadow(ci, c, s * 0.1)
			var b := h("6b5444")
			ln(ci, c, s, Vector2.ZERO, Vector2(0, -0.26), b, 0.03)
			ln(ci, c, s, Vector2(0, -0.14), Vector2(-0.1, -0.24), b, 0.02)
			ln(ci, c, s, Vector2(0, -0.19), Vector2(0.09, -0.3), b, 0.018)
			ln(ci, c, s, Vector2(-0.06, -0.2), Vector2(-0.07, -0.29), b, 0.012)
		# ---- rocks and ground
		"rock", "boulder", "ice_rock":
			var r := 0.08 if kind == "rock" else 0.12
			shadow(ci, c, s * r * 1.15)
			var col := h("9a948a") if kind != "ice_rock" else h("bfe0f2")
			if kind == "rock" and v > 0.5:
				col = h("b08a6a")
			poly(ci, c, s, [Vector2(-r, 0), Vector2(-r * 0.8, -r * 0.8), Vector2(-r * 0.1, -r * 1.2), Vector2(r * 0.75, -r * 0.9), Vector2(r, 0)], col)
			poly(ci, c, s, [Vector2(-r * 0.6, -r * 0.75), Vector2(-r * 0.1, -r * 1.1), Vector2(r * 0.2, -r * 0.8)], col.lightened(0.18))
		"pebbles":
			for k in 3:
				oval(ci, V.call(-0.05 + k * 0.05, -0.01 * k), s * 0.02, s * 0.014, h("8f8a80").lightened(k * 0.08), 8)
		"mesa_rock":
			shadow(ci, c, s * 0.17)
			var r1 := h("c56a45")
			poly(ci, c, s, [Vector2(-0.17, 0), Vector2(0.17, 0), Vector2(0.13, -0.09), Vector2(-0.13, -0.09)], r1.darkened(0.1))
			poly(ci, c, s, [Vector2(-0.13, -0.09), Vector2(0.13, -0.09), Vector2(0.1, -0.18), Vector2(-0.11, -0.18)], r1)
			poly(ci, c, s, [Vector2(-0.11, -0.18), Vector2(0.1, -0.18), Vector2(0.08, -0.21), Vector2(-0.09, -0.21)], r1.lightened(0.15))
		"cracks":
			var k := h("8a6a4c")
			ln(ci, c, s, Vector2(-0.12, -0.02), Vector2(-0.03, -0.05), k, 0.012)
			ln(ci, c, s, Vector2(-0.03, -0.05), Vector2(0.04, 0.0), k, 0.012)
			ln(ci, c, s, Vector2(0.04, 0.0), Vector2(0.12, -0.04), k, 0.012)
			ln(ci, c, s, Vector2(-0.03, -0.05), Vector2(-0.01, -0.1), k, 0.01)
		"gravel":
			shadow(ci, c, s * 0.18)
			var g := h("a8998a")
			poly(ci, c, s, [Vector2(-0.18, 0), Vector2(0.18, 0), Vector2(0.08, -0.12), Vector2(0, -0.15), Vector2(-0.09, -0.11)], g)
			for k in 5:
				disc(ci, V.call(-0.1 + k * 0.05, -0.03 - (k % 2) * 0.05), s * 0.014, g.darkened(0.2), 6)
		"crater", "crater_small":
			var r := 0.13 if kind == "crater" else 0.07
			oval(ci, V.call(0, -r * 0.3), s * r, s * r * 0.55, h("8f8ba0"), 14)
			oval(ci, V.call(0, -r * 0.25), s * r * 0.75, s * r * 0.38, h("6f6a82"), 14)
			ci.draw_arc(V.call(0, -r * 0.3), s * r, PI * 1.1, PI * 1.9, 8, h("d4d0e2"), s * 0.012)
		"dirt_pile":
			shadow(ci, c, s * 0.15)
			poly(ci, c, s, [Vector2(-0.15, 0), Vector2(0.15, 0), Vector2(0.06, -0.1), Vector2(-0.05, -0.11)], h("8f6a46"))
			ln(ci, c, s, Vector2(0.05, -0.08), Vector2(0.12, -0.27), h("8a6242"), 0.016)
			poly(ci, c, s, [Vector2(0.02, -0.1), Vector2(0.08, -0.1), Vector2(0.07, -0.04), Vector2(0.03, -0.04)], h("8c96a2"))
		# ---- town
		"lamp", "lamp_neon":
			shadow(ci, c, s * 0.06)
			var pole := h("3c4250")
			box(ci, c, s, -0.03, -0.03, 0.06, 0.03, pole)
			ln(ci, c, s, Vector2.ZERO, Vector2(0, -0.34), pole, 0.022)
			var light := Color("ffe08a") if kind == "lamp" else Color(["ff5fd2", "4fe3ff"][int(v * 2.0) % 2])
			if Palette.night or kind == "lamp_neon":
				disc(ci, V.call(0, -0.35), s * 0.09, Color(light, 0.22 if Palette.night else 0.14), 14)
			disc(ci, V.call(0, -0.35), s * 0.035, light if Palette.night or kind == "lamp_neon" else m(light), 10)
		"hydrant":
			shadow(ci, c, s * 0.06)
			var r := h("d9463b")
			box(ci, c, s, -0.035, -0.12, 0.07, 0.12, r)
			disc(ci, V.call(0, -0.12), s * 0.04, r.darkened(0.12), 10)
			box(ci, c, s, -0.055, -0.085, 0.11, 0.025, r.darkened(0.12))
		"bench":
			shadow(ci, c, s * 0.15)
			var w := h("9a6a42")
			box(ci, c, s, -0.15, -0.07, 0.3, 0.035, w)
			box(ci, c, s, -0.15, -0.15, 0.3, 0.03, w.darkened(0.1))
			for x in [-0.13, 0.11]:
				box(ci, c, s, x, -0.07, 0.02, 0.07, h("3c4250"))
		"bin":
			shadow(ci, c, s * 0.07)
			var g := h("6f7a86") if v < 0.5 else h("4f8a5a")
			poly(ci, c, s, [Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0.06, -0.13), Vector2(-0.06, -0.13)], g)
			box(ci, c, s, -0.07, -0.15, 0.14, 0.025, g.darkened(0.15))
		"planter":
			shadow(ci, c, s * 0.08)
			oval(ci, V.call(0, -0.11), s * 0.08, s * 0.06, h("4f8f45"))
			poly(ci, c, s, [Vector2(-0.06, 0), Vector2(0.06, 0), Vector2(0.075, -0.08), Vector2(-0.075, -0.08)], h("b86b4b"))
		"puddle", "puddle_neon":
			oval(ci, V.call(0, -0.02), s * 0.13, s * 0.05, h("9fb6c8") if kind == "puddle" else h("3b3f5a"), 14)
			var glint := h("e6f1fa") if kind == "puddle" else Color("ff5fd2", 0.7)
			ln(ci, c, s, Vector2(-0.06, -0.03), Vector2(0.02, -0.03), glint, 0.012)
		"picnic":
			shadow(ci, c, s * 0.17)
			var w := h("a8774a")
			box(ci, c, s, -0.16, -0.05, 0.32, 0.025, w.darkened(0.12))
			box(ci, c, s, -0.13, -0.13, 0.26, 0.05, w)
			for x in [-0.1, 0.08]:
				box(ci, c, s, x, -0.09, 0.02, 0.09, w.darkened(0.2))
		"neon":
			shadow(ci, c, s * 0.1)
			# A neon sculpture on a stalk (no sign board: nothing that reads as a road sign).
			ln(ci, c, s, Vector2(0, -0.14), Vector2(0, 0), h("3c4250"), 0.018)
			_neon_tube(ci, V.call(0, -0.22), s * 1.25, v)
		"gnome":
			shadow(ci, c, s * 0.06)
			poly(ci, c, s, [Vector2(-0.045, 0), Vector2(0.045, 0), Vector2(0.04, -0.08), Vector2(-0.04, -0.08)], h("3f6fb0"))
			disc(ci, V.call(0, -0.1), s * 0.03, h("f0c8a0"), 8)
			poly(ci, c, s, [Vector2(-0.04, -0.09), Vector2(0, -0.04), Vector2(0.04, -0.09)], h("f4f4f4"))
			poly(ci, c, s, [Vector2(-0.04, -0.115), Vector2(0.04, -0.115), Vector2(0.005, -0.21)], h("d9463b"))
		"birdbath", "fountain":
			var big := kind == "fountain"
			var r := 0.16 if big else 0.1
			shadow(ci, c, s * r)
			var stone := h("c8c2b8")
			box(ci, c, s, -0.025, -0.1, 0.05, 0.1, stone.darkened(0.1))
			oval(ci, V.call(0, -0.1), s * r, s * r * 0.4, stone, 16)
			oval(ci, V.call(0, -0.105), s * r * 0.8, s * r * 0.28, h("8cc7e0"), 16)
			if big:
				box(ci, c, s, -0.012, -0.17, 0.024, 0.07, stone)
		# ---- water's edge
		"umbrella":
			shadow(ci, c, s * 0.15)
			ln(ci, c, s, Vector2.ZERO, Vector2(0, -0.3), h("8a7a6a"), 0.016)
			var cols := [h("e85d5d"), h("f4f4f4")] if v < 0.5 else [h("3f8fd0"), h("f4f4f4")]
			for k in 4:
				var a0 := PI + PI * k / 4.0
				var a1 := PI + PI * (k + 1) / 4.0
				poly(ci, V.call(0, -0.27), s, [Vector2.ZERO, Vector2.from_angle(a0) * Vector2(0.17, 0.09), Vector2.from_angle((a0 + a1) / 2.0) * Vector2(0.17, 0.09), Vector2.from_angle(a1) * Vector2(0.17, 0.09)], cols[k % 2])
		"starfish":
			var pts: Array = []
			for k in 10:
				pts.append(Vector2.from_angle(-PI / 2 + TAU * k / 10.0) * (0.05 if k % 2 == 0 else 0.022) * Vector2(1, 0.7) + Vector2(0, -0.03))
			poly(ci, c, s, pts, h("ec8a5e"))
		"shell":
			var col := h("f2c4c0")
			for k in 5:
				var a0 := PI + PI * k / 5.0
				poly(ci, V.call(0, -0.005), s, [Vector2.ZERO, Vector2.from_angle(a0) * 0.045, Vector2.from_angle(a0 + PI / 5.0) * 0.045], col.darkened((k % 2) * 0.08))
		"pool":
			oval(ci, V.call(0, -0.08), s * 0.2, s * 0.13, h("7fbfd8"), 16)
			oval(ci, V.call(0, -0.08), s * 0.16, s * 0.1, h("94cde2"), 16)
			ln(ci, c, s, Vector2(-0.1, -0.11), Vector2(-0.03, -0.11), h("e6f4fa"), 0.01)
		"anchor":
			shadow(ci, c, s * 0.1)
			var a := h("4c5563")
			ci.draw_arc(V.call(0, -0.27), s * 0.03, 0, TAU, 10, a, s * 0.014)
			ln(ci, c, s, Vector2(0, -0.24), Vector2(0, -0.04), a, 0.022)
			ln(ci, c, s, Vector2(-0.05, -0.19), Vector2(0.05, -0.19), a, 0.018)
			ci.draw_arc(V.call(0, -0.1), s * 0.08, PI * 0.15, PI * 0.85, 10, a, s * 0.022)
		"bollard":
			shadow(ci, c, s * 0.07)
			var b := h("3f4652")
			box(ci, c, s, -0.045, -0.11, 0.09, 0.11, b)
			oval(ci, V.call(0, -0.12), s * 0.06, s * 0.025, b.lightened(0.12), 12)
			ci.draw_arc(V.call(0.06, -0.08), s * 0.05, PI * 0.5, PI * 1.6, 8, h("c9a46a"), s * 0.014)
		"rope":
			var r := h("c9a46a")
			for k in 3:
				ci.draw_arc(V.call(0, -0.03), s * (0.025 + k * 0.018), 0, TAU, 12, r.darkened(k * 0.06), s * 0.012)
		"net":
			# A fishing net left in a heap, with a float or two.
			shadow(ci, c, s * 0.15)
			var n := h("b89a6a")
			oval(ci, V.call(0, -0.06), s * 0.15, s * 0.07, n.darkened(0.25), 14)
			for k in 5:
				ln(ci, c, s, Vector2(-0.13 + k * 0.065, -0.11), Vector2(-0.1 + k * 0.05, -0.01), n, 0.008)
			for k in 3:
				ln(ci, c, s, Vector2(-0.14, -0.1 + k * 0.035), Vector2(0.14, -0.1 + k * 0.035), n, 0.008)
			disc(ci, V.call(-0.08, -0.1), s * 0.02, h("e8833a"), 8)
			disc(ci, V.call(0.09, -0.04), s * 0.02, h("e8833a"), 8)
		"barrel":
			shadow(ci, c, s * 0.08)
			var b := h("8a5a3a") if theme_dry(v) else h("4f6f9a")
			box(ci, c, s, -0.065, -0.16, 0.13, 0.16, b)
			oval(ci, V.call(0, -0.16), s * 0.065, s * 0.025, b.lightened(0.15), 12)
			for y in [-0.12, -0.04]:
				box(ci, c, s, -0.065, y, 0.13, 0.015, b.darkened(0.25))
		"barrel_tipped":
			shadow(ci, c, s * 0.14)
			var b := h("c0533f")
			box(ci, c, s, -0.12, -0.12, 0.18, 0.12, b)
			oval(ci, V.call(0.06, -0.06), s * 0.03, s * 0.06, b.lightened(0.15), 12)
			for x in [-0.08, -0.02]:
				box(ci, c, s, x, -0.12, 0.014, 0.12, b.darkened(0.25))
		# ---- heights
		"antenna":
			shadow(ci, c, s * 0.08)
			var a := h("7a8494")
			ln(ci, c, s, Vector2(-0.06, 0), Vector2(0, -0.36), a, 0.014)
			ln(ci, c, s, Vector2(0.06, 0), Vector2(0, -0.36), a, 0.014)
			for k in 3:
				var y := -0.08 - k * 0.09
				var w := 0.06 * (1.0 + y / 0.36)
				ln(ci, c, s, Vector2(-w, y), Vector2(w, y), a, 0.01)
			disc(ci, V.call(0, -0.36), s * 0.018, h("a23a32"), 8)
		"dish":
			shadow(ci, c, s * 0.09)
			var d := h("d8dde4")
			ln(ci, c, s, Vector2(0, 0), Vector2(0, -0.12), h("7a8494"), 0.02)
			poly(ci, V.call(0, -0.16), s, [Vector2(-0.1, -0.05), Vector2(-0.05, 0.03), Vector2(0.02, 0.06), Vector2(0.09, 0.05), Vector2(0.02, -0.02)], d)
			ln(ci, V.call(0, -0.16), s, Vector2(0.0, 0.02), Vector2(-0.05, -0.08), h("7a8494"), 0.01)
		"cloud", "cloud_small", "cloud_dark":
			var k := 1.0 if kind != "cloud_small" else 0.6
			var col := Color(h("ffffff"), 0.9) if kind != "cloud_dark" else h("8a8ea0")
			oval(ci, V.call(0.02, 0.0), s * 0.14 * k, s * 0.03 * k, Color(0, 0, 0, 0.08), 12)
			var cy := -0.16 * k
			oval(ci, V.call(0, cy), s * 0.15 * k, s * 0.05 * k, col, 14)
			disc(ci, V.call(-0.05 * k, cy - 0.04 * k), s * 0.055 * k, col, 12)
			disc(ci, V.call(0.04 * k, cy - 0.05 * k), s * 0.07 * k, col, 12)
		"flagpole":
			shadow(ci, c, s * 0.05)
			ln(ci, c, s, Vector2.ZERO, Vector2(0, -0.38), h("8a8f9a"), 0.016)
			disc(ci, V.call(0, -0.385), s * 0.015, h("e0b84a"), 8)
		"fence":
			var w := h("8f6a46")
			for x in [-0.14, 0.0, 0.14]:
				box(ci, c, s, x - 0.012, -0.13, 0.024, 0.13, w)
			box(ci, c, s, -0.16, -0.11, 0.32, 0.018, w.lightened(0.08))
			box(ci, c, s, -0.16, -0.06, 0.32, 0.018, w.lightened(0.08))
		# ---- the grim and the wrecked
		"skull":
			shadow(ci, c, s * 0.1)
			var b := h("efe6d2")
			ci.draw_arc(V.call(-0.07, -0.1), s * 0.05, PI * 0.9, PI * 1.6, 8, b, s * 0.018)
			ci.draw_arc(V.call(0.07, -0.1), s * 0.05, PI * 1.4, PI * 2.1, 8, b, s * 0.018)
			oval(ci, V.call(0, -0.07), s * 0.05, s * 0.06, b, 12)
			box(ci, c, s, -0.03, -0.04, 0.06, 0.04, b)
			disc(ci, V.call(-0.02, -0.08), s * 0.013, h("4a3a30"), 6)
			disc(ci, V.call(0.02, -0.08), s * 0.013, h("4a3a30"), 6)
		"bones":
			var b := h("efe6d2")
			for d in [[Vector2(-0.07, -0.05), Vector2(0.07, -0.01)], [Vector2(-0.06, 0.0), Vector2(0.06, -0.06)]]:
				ln(ci, c, s, d[0], d[1], b, 0.016)
				disc(ci, c + d[0] * s, s * 0.014, b, 6)
				disc(ci, c + d[1] * s, s * 0.014, b, 6)
		"tires":
			for k in 3:
				var y := -0.035 - k * 0.05
				oval(ci, V.call(0, y), s * 0.1, s * 0.04, h("2e3138").lightened(k * 0.05), 14)
			oval(ci, V.call(0, -0.135), s * 0.045, s * 0.016, h("5a5f68"), 10)
			shadow(ci, c, s * 0.11)
		"scrap":
			shadow(ci, c, s * 0.17)
			poly(ci, c, s, [Vector2(-0.17, 0), Vector2(0.16, 0), Vector2(0.09, -0.1), Vector2(-0.02, -0.14), Vector2(-0.1, -0.08)], h("7c7f86"))
			poly(ci, c, s, [Vector2(-0.08, -0.06), Vector2(0.02, -0.13), Vector2(0.06, -0.05)], h("a65a3a"))
			poly(ci, c, s, [Vector2(0.02, -0.03), Vector2(0.12, -0.07), Vector2(0.1, -0.01)], h("9aa2ac"))
			ln(ci, c, s, Vector2(-0.12, -0.03), Vector2(-0.04, -0.17), h("5a5f68"), 0.014)
		"oil":
			oval(ci, V.call(0, -0.02), s * 0.11, s * 0.045, Color(0.12, 0.12, 0.15, 0.55), 14)
			ci.draw_arc(V.call(0, -0.02), s * 0.06, PI * 1.1, PI * 1.6, 6, Color(0.6, 0.4, 0.9, 0.4), s * 0.01)
		"bolts":
			for k in 3:
				disc(ci, V.call(-0.04 + k * 0.04, -0.01 - (k % 2) * 0.02), s * 0.012, h("8f959e"), 6)
		# ---- the glassworks
		"kiln":
			shadow(ci, c, s * 0.17)
			var b := h("b0674a")
			poly(ci, c, s, [Vector2(-0.16, 0), Vector2(0.16, 0), Vector2(0.15, -0.12), Vector2(0.09, -0.2), Vector2(0, -0.23), Vector2(-0.09, -0.2), Vector2(-0.15, -0.12)], b)
			for y in [-0.06, -0.13]:
				ln(ci, c, s, Vector2(-0.15, y), Vector2(0.15, y), b.darkened(0.15), 0.008)
			box(ci, c, s, 0.07, -0.33, 0.05, 0.13, h("8a5a44"))
			oval(ci, V.call(0, -0.07), s * 0.06, s * 0.05, h("4a2a22"), 12)
		"bottles", "vase":
			var cols := [Color("7fd0c8"), Color("9fb8f0"), Color("c8a0e8"), Color("a8e0a0")]
			var n := 3 if kind == "bottles" else 1
			shadow(ci, c, s * (0.13 if n == 3 else 0.08))
			for k in n:
				var q: Vector2 = V.call((k - (n - 1) / 2.0) * 0.07, 0.0 if k != 1 else -0.01)
				var col := m(cols[(k + int(v * 4.0)) % cols.size()])
				col.a = 0.82
				if kind == "vase":
					oval(ci, q + Vector2(0, -0.08) * s, s * 0.07, s * 0.08, col, 14)
					box(ci, q, s, -0.03, -0.24, 0.06, 0.12, col)
					oval(ci, q + Vector2(0, -0.24) * s, s * 0.045, s * 0.015, col.lightened(0.2), 10)
					ln(ci, q, s, Vector2(-0.035, -0.1), Vector2(-0.035, -0.04), Color(1, 1, 1, 0.6), 0.012)
				else:
					var tall := 0.14 + (k % 2) * 0.04
					box(ci, q, s, -0.028, -tall, 0.056, tall, col)
					box(ci, q, s, -0.012, -tall - 0.06, 0.024, 0.06, col)
					ln(ci, q, s, Vector2(-0.015, -tall + 0.02), Vector2(-0.015, -0.03), Color(1, 1, 1, 0.55), 0.008)
		"bubble_roll":
			shadow(ci, c, s * 0.15)
			var w := m(Color("e8f2fa"))
			w.a = 0.92
			box(ci, c, s, -0.13, -0.16, 0.2, 0.16, w)
			oval(ci, V.call(0.07, -0.08), s * 0.045, s * 0.08, w.darkened(0.06), 12)
			ci.draw_arc(V.call(0.07, -0.08), s * 0.02, 0, TAU, 8, h("b8c8d8"), s * 0.008)
			for yy in 3:
				for xx in 4:
					disc(ci, V.call(-0.11 + xx * 0.045 + (yy % 2) * 0.02, -0.13 + yy * 0.045), s * 0.013, Color(1, 1, 1, 0.9), 6)
		"shards":
			for k in 3:
				var q: Vector2 = V.call(-0.06 + k * 0.06, -0.01 * (k % 2))
				poly(ci, q, s, [Vector2(-0.02, 0), Vector2(0.025, -0.005), Vector2(0.0, -0.035 - k * 0.006)], Color(m(Color("a8e4f0")), 0.85))
		"marbles":
			for k in 3:
				var q: Vector2 = V.call(-0.04 + k * 0.04, -0.012 - (k % 2) * 0.015)
				disc(ci, q, s * 0.018, Color(m(Color(["7fd0c8", "f0a0c0", "9fb8f0"][k])), 0.9), 8)
				disc(ci, q + Vector2(-0.006, -0.006) * s, s * 0.006, Color(1, 1, 1, 0.8), 5)
		# ---- out there
		"rocket":
			shadow(ci, c, s * 0.12)
			oval(ci, V.call(0, -0.015), s * 0.11, s * 0.035, h("8a8ea0"), 14)
			var body := h("eef0f4")
			poly(ci, c, s, [Vector2(-0.055, -0.06), Vector2(-0.09, -0.02), Vector2(-0.04, -0.12)], h("d9463b"))
			poly(ci, c, s, [Vector2(0.055, -0.06), Vector2(0.09, -0.02), Vector2(0.04, -0.12)], h("d9463b"))
			box(ci, c, s, -0.04, -0.26, 0.08, 0.22, body)
			poly(ci, c, s, [Vector2(-0.04, -0.26), Vector2(0.04, -0.26), Vector2(0, -0.34)], h("d9463b"))
			disc(ci, V.call(0, -0.19), s * 0.02, h("5fa8e0"), 8)
		"telescope":
			shadow(ci, c, s * 0.08)
			var t := h("4c5563")
			for x in [-0.06, 0.0, 0.06]:
				ln(ci, c, s, Vector2(x, 0), Vector2(0, -0.13), t, 0.012)
			ci.draw_set_transform(V.call(0, -0.15), -0.6, Vector2.ONE)
			ci.draw_rect(Rect2(Vector2(-0.09, -0.025) * s, Vector2(0.2, 0.05) * s), h("d8dde4"))
			ci.draw_rect(Rect2(Vector2(0.09, -0.032) * s, Vector2(0.03, 0.064) * s), t)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func theme_dry(v: float) -> bool:
	return v < 0.5


## A neon tube shape (a heart, a star or a wave) centred on `c`.
static func _neon_tube(ci, c: Vector2, s: float, v: float) -> void:
	var col := Color(["ff5fd2", "4fe3ff", "ffe14f"][int(v * 3.0) % 3])
	var pts := PackedVector2Array()
	var shape := int(v * 7.0) % 2
	for i in 17:
		var t := TAU * i / 16.0
		var q: Vector2
		if shape == 0:
			# a heart
			q = Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) / 16.0 * 0.065
		else:
			# a wave
			q = Vector2(-0.075 + 0.15 * i / 16.0, sin(t * 1.5) * 0.03)
		pts.append(c + q * s)
	ci.draw_polyline(pts, Color(col, 0.25 if not Palette.night else 0.4), s * 0.035)
	ci.draw_polyline(pts, col.lightened(0.25), s * 0.013)


# ------------------------------------------------------------------------------------------------- life

## One living thing on the ground: drawn once at its origin, then only moved, turned, stretched or faded.
class Life extends Node2D:
	var kind := ""
	var s := 100.0
	var ph := 0.0
	var base := Vector2.ZERO
	var _t := 0.0

	func _ready() -> void:
		_t = ph

	func _process(delta: float) -> void:
		_t += delta
		var t := _t
		match kind:
			"pigeon", "crow":
				# Pecks now and then.
				rotation = pow(maxf(0.0, sin(t * 1.3)), 10.0) * 0.6
			"gull", "vulture", "songbird":
				position.y = base.y + sin(t * 1.7) * s * 0.015
				rotation = sin(t * 0.8) * 0.06
			"buoy":
				position.y = base.y + sin(t * 1.4) * s * 0.012
				rotation = sin(t * 1.1) * 0.15
			"butterfly":
				scale.x = 0.25 + 0.75 * absf(sin(t * 8.0))
				position = base + Vector2(sin(t * 0.6) * s * 0.12, -s * 0.12 + sin(t * 1.3) * s * 0.05)
			"tumbleweed":
				var x := sin(t * 0.45) * s * 0.14
				position.x = base.x + x
				rotation = x / (s * 0.06)
				position.y = base.y - absf(sin(t * 2.2)) * s * 0.02
			"snow":
				var k := fmod(t * 0.25, 1.0)
				position.y = base.y - s * 0.3 + k * s * 0.4
				position.x = base.x + sin(t * 1.5) * s * 0.03
				modulate.a = sin(k * PI)
			"neon_flicker":
				modulate.a = 0.35 if sin(t * 13.0) * sin(t * 4.1) > 0.82 else 1.0
			"beacon":
				modulate.a = 1.0 if fmod(t, 1.8) < 0.5 else 0.15
			"bolt":
				var k := fmod(t, 5.0)
				modulate.a = 1.0 if (k < 0.08 or (k > 0.16 and k < 0.22)) else 0.0
			"flag":
				skew = sin(t * 3.0) * 0.18
				scale.x = 0.9 + 0.1 * sin(t * 2.1)
			"firefly":
				position = base + Vector2(sin(t * 0.7) * s * 0.15, cos(t * 0.53) * s * 0.1 - s * 0.08)
				modulate.a = 0.35 + 0.65 * maxf(0.0, sin(t * 2.0))
			"smoke", "dust":
				var k := fmod(t * (0.35 if kind == "smoke" else 0.5), 1.0)
				position.y = base.y - k * s * 0.22
				scale = Vector2.ONE * (0.6 + k * 0.9)
				modulate.a = (1.0 - k) * 0.85
			"sprinkler":
				rotation = sin(t * 0.9) * 0.9
			"spray":
				scale.y = 0.8 + 0.2 * sin(t * 6.0)
			"satellite":
				rotation = sin(t * 0.4) * 0.5
				position.y = base.y + sin(t * 1.1) * s * 0.02
			"star":
				scale = Vector2.ONE * (0.55 + 0.45 * absf(sin(t * 1.4)))
			"kiln_glow":
				modulate.a = 0.75 + 0.25 * sin(t * 5.0) * sin(t * 2.3)
			"glint":
				var k := fmod(t * 0.4, 1.0)
				var a := maxf(0.0, sin(k * PI * 3.0)) if k < 0.33 else 0.0
				scale = Vector2.ONE * maxf(a, 0.05)
				modulate.a = a

	var _mesh: ArrayMesh

	func _draw() -> void:
		if _mesh == null:
			var b := ZoneDecor.Batch.new()
			_paint(b)
			_mesh = b.mesh()
		if _mesh:
			draw_mesh(_mesh, null)

	func _paint(ci) -> void:
		var m := func(hex: String) -> Color: return ZoneDecor.h(hex)
		match kind:
			"pigeon", "crow", "songbird":
				# Origin at its feet: it pecks by turning about them.
				var body: Color = m.call({"pigeon": "8a8fa0", "crow": "2e2b33", "songbird": "4f8fd0"}[kind])
				var k := 0.8 if kind == "songbird" else 1.0
				ZoneDecor.shadow(ci, Vector2.ZERO, s * 0.06 * k)
				ZoneDecor.oval(ci, Vector2(0, -0.05) * s * k, s * 0.06 * k, s * 0.04 * k, body, 12)
				ZoneDecor.disc(ci, Vector2(0.05, -0.09) * s * k, s * 0.028 * k, body.lightened(0.08), 10)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(0.075, -0.095) * s * k, Vector2(0.1, -0.085) * s * k, Vector2(0.075, -0.078) * s * k]), m.call("e0a030"))
				ci.draw_line(Vector2(-0.01, -0.015) * s * k, Vector2(-0.01, 0) * s * k, m.call("c07050"), s * 0.008)
				ci.draw_line(Vector2(0.015, -0.015) * s * k, Vector2(0.015, 0) * s * k, m.call("c07050"), s * 0.008)
			"gull", "vulture":
				var g := kind == "gull"
				ZoneDecor.shadow(ci, Vector2(0, 0.12) * s, s * 0.06)
				ZoneDecor.oval(ci, Vector2.ZERO, s * 0.07, s * 0.04, m.call("f4f4f4" if g else "3a3036"), 12)
				ZoneDecor.oval(ci, Vector2(-0.015, -0.01) * s, s * 0.045, s * 0.022, m.call("a9b0ba" if g else "2a2228"), 10)
				ZoneDecor.disc(ci, Vector2(0.06, -0.035) * s, s * 0.025, m.call("f4f4f4" if g else "d99a8a"), 10)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(0.08, -0.04) * s, Vector2(0.11, -0.03) * s, Vector2(0.08, -0.025) * s]), m.call("f0c040" if g else "8a7a60"))
				ci.draw_line(Vector2(0, 0.035) * s, Vector2(0, 0.12) * s, m.call("e0a060" if g else "6a5a50"), s * 0.01)
			"buoy":
				ZoneDecor.oval(ci, Vector2(0, 0.02) * s, s * 0.06, s * 0.02, Color(1, 1, 1, 0.5), 12)
				ZoneDecor.disc(ci, Vector2(0, -0.02) * s, s * 0.045, m.call("e85d5d"), 12)
				ci.draw_rect(Rect2(Vector2(-0.045, -0.03) * s, Vector2(0.09, 0.018) * s), m.call("f4f4f4"))
				ci.draw_line(Vector2(0, -0.06) * s, Vector2(0, -0.11) * s, m.call("4c5563"), s * 0.01)
			"butterfly":
				for sx in [-1.0, 1.0]:
					ZoneDecor.oval(ci, Vector2(sx * 0.025, -0.01) * s, s * 0.025, s * 0.02, m.call("ff9fc0"), 10)
					ZoneDecor.oval(ci, Vector2(sx * 0.02, 0.015) * s, s * 0.017, s * 0.014, m.call("ffd166"), 8)
				ci.draw_line(Vector2(0, -0.025) * s, Vector2(0, 0.025) * s, m.call("3a3036"), s * 0.008)
			"tumbleweed":
				ZoneDecor.shadow(ci, Vector2(0, 0.06) * s, s * 0.05)
				var b: Color = m.call("b08a5a")
				for k in 4:
					ci.draw_arc(Vector2.ZERO, s * (0.025 + k * 0.012), k * 1.3, k * 1.3 + PI * 1.4, 8, b.darkened(k * 0.06), s * 0.01)
			"snow":
				for q in [Vector2(-0.08, 0.0), Vector2(0.06, -0.08), Vector2(0.02, 0.07)]:
					ZoneDecor.disc(ci, q * s, s * 0.016, Color(1, 1, 1, 0.95), 6)
			"neon_flicker":
				# A sign on a post (its origin is the post's foot, raised: the post is drawn down from it).
				ZoneDecor.draw_prop(ci, "neon", Vector2(0, 0.12) * s, s, ph / TAU)
			"beacon":
				ci.draw_circle(Vector2.ZERO, s * 0.05, Color("ff4a3a", 0.25))
				ZoneDecor.disc(ci, Vector2.ZERO, s * 0.022, Color("ff4a3a"), 10)
			"bolt":
				ci.draw_colored_polygon(PackedVector2Array([Vector2(0.0, -0.12) * s, Vector2(0.03, -0.12) * s, Vector2(0.005, -0.06) * s,
					Vector2(0.03, -0.06) * s, Vector2(-0.02, 0.03) * s, Vector2(-0.005, -0.04) * s, Vector2(-0.03, -0.04) * s]), Color("ffe14f"))
			"flag":
				# Origin at the top of the pole; the flag flies out to the right.
				ci.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(0.14, 0.03) * s, Vector2(0.0, 0.08) * s]), m.call("e85d5d"))
			"firefly":
				ci.draw_circle(Vector2.ZERO, s * 0.04, Color("e8ff7a", 0.22))
				ZoneDecor.disc(ci, Vector2.ZERO, s * 0.012, Color("f4ffb0"), 6)
			"smoke", "dust":
				var col: Color = Color(m.call("9a9aa2"), 0.6) if kind == "smoke" else Color(m.call("d9c29a"), 0.7)
				ZoneDecor.disc(ci, Vector2.ZERO, s * 0.04, col, 10)
				ZoneDecor.disc(ci, Vector2(0.03, -0.03) * s, s * 0.03, col, 10)
			"sprinkler":
				# Origin at the head: a stake under it, a fan of drops out of it.
				ZoneDecor.shadow(ci, Vector2(0, 0.1) * s, s * 0.04)
				ci.draw_line(Vector2(0, 0.1) * s, Vector2.ZERO, m.call("5a5f68"), s * 0.014)
				for k in 5:
					var a := -PI / 2 + (k - 2) * 0.3
					for j in 3:
						ZoneDecor.disc(ci, Vector2.from_angle(a) * s * (0.05 + j * 0.035), s * 0.01, Color("bfe6ff", 0.85), 6)
			"spray":
				for k in 5:
					var a := -PI / 2 + (k - 2) * 0.35
					ZoneDecor.disc(ci, Vector2.from_angle(a) * s * 0.06 + Vector2(0, -0.02) * s, s * 0.012, Color("cfeefc", 0.9), 6)
				ZoneDecor.disc(ci, Vector2(0, -0.08) * s, s * 0.014, Color("e6f7ff", 0.9), 6)
			"satellite":
				ci.draw_rect(Rect2(Vector2(-0.13, -0.025) * s, Vector2(0.08, 0.05) * s), m.call("4f7fc0"))
				ci.draw_rect(Rect2(Vector2(0.05, -0.025) * s, Vector2(0.08, 0.05) * s), m.call("4f7fc0"))
				ci.draw_line(Vector2(-0.05, 0) * s, Vector2(0.05, 0) * s, m.call("8a8f9a"), s * 0.01)
				ZoneDecor.disc(ci, Vector2.ZERO, s * 0.03, m.call("d8b84a"), 10)
			"kiln_glow":
				ci.draw_circle(Vector2.ZERO, s * 0.09, Color("ff9a3a", 0.25))
				ZoneDecor.oval(ci, Vector2.ZERO, s * 0.05, s * 0.04, Color("ffb04a"), 12)
				ZoneDecor.oval(ci, Vector2(0, 0.008) * s, s * 0.03, s * 0.022, Color("ffe08a"), 10)
			"glint":
				var pts := PackedVector2Array()
				for k in 8:
					pts.append(Vector2.from_angle(TAU * k / 8.0) * s * (0.04 if k % 2 == 0 else 0.008))
				ci.draw_colored_polygon(pts, Color(1, 1, 1, 0.95))
			"star":
				var pts := PackedVector2Array()
				for k in 8:
					pts.append(Vector2.from_angle(-PI / 2 + TAU * k / 8.0) * s * (0.05 if k % 2 == 0 else 0.015))
				ci.draw_colored_polygon(pts, Color("fff3b0", 0.95))


# ------------------------------------------------------------------------------------------------- batching

## Takes the same drawing calls as a CanvasItem (the ones the scenery uses) and gathers them as coloured
## triangles, in order, for one ArrayMesh: drawn with draw_mesh, the lot is one draw call instead of one
## per shape.
class Batch extends RefCounted:
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	var xf := Transform2D.IDENTITY

	func draw_set_transform(pos: Vector2, rot := 0.0, sc := Vector2.ONE) -> void:
		xf = Transform2D(rot, sc, 0.0, pos)

	func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
		verts.append(xf * a)
		verts.append(xf * b)
		verts.append(xf * c)
		cols.append(col)
		cols.append(col)
		cols.append(col)

	func draw_colored_polygon(pts: PackedVector2Array, col: Color, _uvs := PackedVector2Array(), _tex = null) -> void:
		var idx := Geometry2D.triangulate_polygon(pts)
		if idx.is_empty():
			for i in range(1, pts.size() - 1):
				_tri(pts[0], pts[i], pts[i + 1], col)
			return
		for i in range(0, idx.size(), 3):
			_tri(pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]], col)

	func draw_rect(r: Rect2, col: Color, _filled := true, _w := -1.0, _aa := false) -> void:
		var a := r.position
		var b := r.position + Vector2(r.size.x, 0)
		var c := r.end
		var d := r.position + Vector2(0, r.size.y)
		_tri(a, b, c, col)
		_tri(a, c, d, col)

	func draw_line(a: Vector2, b: Vector2, col: Color, w := 1.0, _aa := false) -> void:
		var d := b - a
		if d.length_squared() < 0.0001:
			return
		var n := Vector2(-d.y, d.x).normalized() * w * 0.5
		_tri(a - n, b - n, b + n, col)
		_tri(a - n, b + n, a + n, col)

	func draw_polyline(pts: PackedVector2Array, col: Color, w := 1.0, _aa := false) -> void:
		for i in pts.size() - 1:
			draw_line(pts[i], pts[i + 1], col, w)
		for i in range(1, pts.size() - 1):
			draw_circle(pts[i], w * 0.5, col)

	func draw_arc(c: Vector2, r: float, a0: float, a1: float, n: int, col: Color, w := 1.0, _aa := false) -> void:
		var prev := c + Vector2.from_angle(a0) * r
		for i in range(1, n + 1):
			var q := c + Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * r
			draw_line(prev, q, col, w)
			prev = q

	func draw_circle(c: Vector2, r: float, col: Color, _filled := true, _w := -1.0, _aa := false) -> void:
		var pts := PackedVector2Array()
		for i in 14:
			pts.append(c + Vector2.from_angle(TAU * i / 14.0) * r)
		draw_colored_polygon(pts, col)

	func mesh() -> ArrayMesh:
		if verts.is_empty():
			return null
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_COLOR] = cols
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return am
