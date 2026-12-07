class_name AliveTrails
extends RefCounted
## The late trails (won on jobs 101-169): things that live in the road behind the van. Kraken arms reach up
## out of the boards, lightning strikes and keeps crackling down the trail, vines burst out and bloom, rats
## peek out of their holes and race from one to the next, glowing mushrooms pop up with fireflies round them,
## and the Baron's black holes swallow the road in a spin.
##
## Drawn for Wreckage, in its layers and by its rules (so a long drive stays cheap): `ground` is what the road
## has turned into (drawn once, kept, when it settles); `figure` stands up out of it (kept too once it's past
## the live tail: at live 0 it must not depend on the clock); `fx` is only drawn on the live tail behind the
## van, and fades with `live`. Every motion is a still pose plus a wobble scaled by `live`, so a figure hands
## over to its still drawing without a jump.
##
## Cheap on purpose (a trail can be dozens of tiles, and a tile's commands are drawn every frame): lines that
## share a colour go in one draw_multiline, round things are low polygons (_ngon) rather than circles, specks
## are little squares (they batch), and about as many pieces a tile as Meteor Strikes (tools/preview/alive_trails.gd
## -- --perf measures them against it).

const STYLES := ["kraken", "lightning", "vines", "rats", "shrooms", "blackhole"]
## Seconds a tile takes to turn, per look.
const TEAR := {"kraken": 0.65, "lightning": 0.6, "vines": 0.7, "rats": 0.55, "shrooms": 0.6, "blackhole": 0.6}
## Debris thrown up as a tile turns (Wreckage._impact): [first colour, second colour].
const PALETTE := {
	"kraken": [Color("8fd0ff"), Color.WHITE], "lightning": [Color("8fe6ff"), Color.WHITE],
	"vines": [Color("6cc04a"), Color("ffd84d")], "rats": [Color("8d8a93"), Color("4a3f36")],
	"shrooms": [Color("35e0c4"), Color("ff5fd2")], "blackhole": [Color("b07aff"), Color("ff9a3c")],
}
## When a bolt hits, in seconds (the tile's other changes wait for it).
const STRIKE := 0.12

const INK := Color("8e44c4")          # the kraken
const INK_LIGHT := Color("d9a3f0")
const CAPS := [Color("35e0c4"), Color("ff5fd2"), Color("9b7bff")]
const PETALS := [Color("ff7aa8"), Color("b07aff"), Color("fff3f8"), Color("ff9a3c")]


static func has(style: String) -> bool:
	return style in STYLES


static func _grow(k: float) -> float:
	return 1.0 - pow(1.0 - k, 3.0)


## Up out of the ground with a little overshoot, then still.
static func _rise(k: float) -> float:
	var g := _grow(k)
	if k < 1.0:
		g *= 1.0 + 0.2 * sin(PI * clampf((k - 0.45) / 0.55, 0.0, 1.0))
	return g


static func _ph(e: Dictionary) -> float:
	return float(int(e["seed"]) % 628) / 100.0


# ---------------------------------------------------------------- cheap shapes

## A round thing as a low polygon: `n` sides, squashed by `sy`.
static func _ngon(ci: CanvasItem, c: Vector2, r: float, col: Color, n := 8, sy := 1.0) -> void:
	if r < 0.5 or col.a <= 0.0:
		return
	var pts := PackedVector2Array()
	for q in n:
		var a := TAU * q / float(n)
		pts.append(c + Vector2(cos(a) * r, sin(a) * r * sy))
	ci.draw_colored_polygon(pts, col)


## A speck: a little square (rects batch into one draw).
static func _dot(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	if r < 0.3 or col.a <= 0.0:
		return
	ci.draw_rect(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), col)


## The trail's run to its neighbours (two strokes, one draw each for all of them): a rim and a fill set a
## little lower, and maybe a thin line along the middle.
static func _runs(w: Wreckage, c: Vector2, dirs: Array[Vector2], in0: float, rim: Color, fill: Color, wid: float, mid := Color(0, 0, 0, 0), mid_w := 0.0) -> void:
	if dirs.is_empty() or wid < 0.5:
		return
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	var m := PackedVector2Array()
	for d in dirs:
		a.append(c + d * in0)
		a.append(c + d * w.tile * 0.5)
		b.append(c + d * in0 + Vector2(0, wid * 0.1))
		b.append(c + d * w.tile * 0.5 + Vector2(0, wid * 0.1))
	w._ci.draw_multiline(a, rim, wid)
	w._ci.draw_multiline(b, fill, wid * 0.72)
	if mid.a > 0.0 and mid_w > 0.0:
		w._ci.draw_multiline(b, mid, mid_w)


## Rays out from `c` (scorch, ejecta), one draw.
static func _rays(w: Wreckage, c: Vector2, rng: RandomNumberGenerator, n: int, from: float, to: float, col: Color, wid: float) -> void:
	var pts := PackedVector2Array()
	for q in n:
		var a := TAU * q / float(n) + rng.randf_range(-0.35, 0.35)
		pts.append(c)
		pts.append(c + Vector2(cos(a), sin(a)) * rng.randf_range(from, to))
	w._ci.draw_multiline(pts, col, wid)


## Bits of broken road heaved up round the hole (as Wreckage._chunks, but each piece a quad primitive, so
## they all go in one batch).
static func _chunks(w: Wreckage, c: Vector2, r: float, rng: RandomNumberGenerator, alpha: float, grow: float, n := 3, side := Wreckage.SLAB, top := Wreckage.SLAB_TOP) -> void:
	var T := w.tile
	for q in n:
		var a := TAU * (q + rng.randf_range(0.1, 0.9)) / float(n)
		var at := c + Vector2(cos(a), sin(a)) * r * rng.randf_range(0.95, 1.12)
		var sz := T * rng.randf_range(0.05, 0.085) * grow
		var spin := rng.randf_range(-1.0, 1.0)
		if sz < 1.0:
			continue
		var poly := PackedVector2Array()
		for corner in [Vector2(-1, -0.7), Vector2(1, -0.85), Vector2(0.9, 0.75), Vector2(-0.8, 0.8)]:
			poly.append(at + (corner * sz).rotated(spin))
		var sh := PackedVector2Array()
		for v in poly:
			sh.append(v + Vector2(sz * 0.25, sz * 0.45))
		w._ci.draw_primitive(sh, PackedColorArray([Color(0, 0, 0, 0.25 * alpha)]), PackedVector2Array())
		w._ci.draw_primitive(poly, PackedColorArray([Color(side, alpha)]), PackedVector2Array())
		w._ci.draw_primitive(PackedVector2Array([poly[0], poly[1], poly[1].lerp(poly[2], 0.45), poly[0].lerp(poly[3], 0.45)]), PackedColorArray([Color(top, alpha)]), PackedVector2Array())


# ---------------------------------------------------------------- ground (kept once settled)

static func ground(w: Wreckage, e: Dictionary, i: int, alpha: float, k: float) -> void:
	var ci := w._ci
	var c := w.center(e["p"])
	var grow := _grow(k)
	var deck: bool = e["bridge"] and e["axis"] == 0
	var dirs := w._dirs(i, c)
	var T := w.tile
	var mo := w._mo()
	var rng := w._rng(e, 1)
	var in0 := T * 0.42 if deck else 0.0
	match w.style:
		"kraken":
			# The boards smashed through to dark water.
			_runs(w, c, dirs, in0, Color("6b4a2e", alpha), Color("1f4d6e", alpha), T * 0.46 * grow)
			if not deck:
				w._pit(c, T * 0.37 * grow, rng, Color("6b4a2e", alpha), Color("1c4766", alpha), Color(0.8, 0.95, 1.0, 0.45 * alpha))
				_ngon(ci, c + Vector2(0, T * 0.07), T * 0.17 * grow, Color("0f2a40", alpha), 10, 0.8)
				_chunks(w, c, T * 0.4, rng, alpha, grow, 3, Color("8a6038"), Color("b0814f"))
		"lightning":
			# Scorched where it hit: dark rays, a burnt pit, glowing forked cracks; a scorch line along the trail.
			var g := clampf((k - 0.2) / 0.35, 0.0, 1.0)
			var gg := _grow(g)
			if g <= 0.0:
				return
			_runs(w, c, dirs, in0, Color(0.08, 0.08, 0.12, 0.45 * alpha), Color(0.1, 0.1, 0.14, 0.3 * alpha), T * 0.24, Color(0.45, 0.85, 1.0, 0.35 * alpha), T * 0.03)
			if not deck:
				_rays(w, c, rng, 6, T * 0.34 * (1.0 + 0.2 * mo) * gg, T * 0.48 * (1.0 + 0.2 * mo) * gg, Color(0.08, 0.08, 0.12, 0.35 * alpha), T * 0.045)
				w._pit(c, T * 0.3 * gg, rng, Color("3a3d4a", alpha), Color("16171f", alpha), Color(0.6, 0.85, 1.0, 0.45 * alpha))
				_cracks(w, e, c, gg, Color(0.45, 0.88, 1.0, 0.6 * alpha), T * 0.028)
				_chunks(w, c, T * 0.4, rng, alpha, gg, 3)
		"vines":
			# Soil broken open, moss down the trail, grass coming through.
			_runs(w, c, dirs, in0, Color("5a4a32", alpha), Color("4a3b28", alpha), T * 0.36 * grow, Color("6fb04a", 0.8 * alpha), T * 0.07 * grow)
			if not deck:
				w._pit(c, T * 0.34 * grow, rng, Color("5a4a32", alpha), Color("3e3222", alpha), Color(0.7, 0.9, 0.5, 0.35 * alpha))
				var blades := PackedVector2Array()
				for q in 3:
					var a := TAU * (q + rng.randf_range(0.1, 0.9)) / 3.0
					var at := c + Vector2(cos(a), sin(a)) * T * 0.36
					for b in 3:
						blades.append(at)
						blades.append(at + Vector2((b - 1) * T * 0.035, -T * 0.08) * grow)
				ci.draw_multiline(blades, Color("5fae4a", alpha), T * 0.022)
				_chunks(w, c, T * 0.42, rng, alpha, grow, 3)
		"rats":
			# A burrow in the rubbish, a run worn between the holes, litter about.
			_runs(w, c, dirs, in0, Color("4a3f36", alpha), Color("3a302a", alpha), T * 0.3 * grow)
			if not deck:
				w._pit(c, T * 0.31 * grow, rng, Color("4a3f36", alpha), Color("1d1814", alpha), Color(0.85, 0.75, 0.6, 0.35 * alpha))
				# A can, a banana peel, a scrap of paper.
				var p1 := c + Vector2(rng.randf_range(0.26, 0.36), rng.randf_range(-0.3, 0.1)) * T
				ci.draw_rect(Rect2(p1 - Vector2(T * 0.05, T * 0.03), Vector2(T * 0.1, T * 0.06) * grow), Color("d9473c", alpha))
				ci.draw_rect(Rect2(p1 + Vector2(T * 0.02, -T * 0.03), Vector2(T * 0.015, T * 0.06) * grow), Color("c9ccd6", alpha))
				var p2 := c + Vector2(rng.randf_range(-0.36, -0.24), rng.randf_range(0.1, 0.3)) * T
				w._poly(PackedVector2Array([p2, p2 + Vector2(T * 0.08, -T * 0.05) * grow, p2 + Vector2(T * 0.03, T * 0.01), p2 + Vector2(T * 0.07, T * 0.05) * grow]), Color("f2cf4a", alpha))
				var p3 := c + Vector2(rng.randf_range(-0.3, -0.15), rng.randf_range(-0.36, -0.26)) * T
				w._poly(PackedVector2Array([p3, p3 + Vector2(T * 0.08, T * 0.01) * grow, p3 + Vector2(T * 0.07, T * 0.07) * grow, p3 + Vector2(-T * 0.01, T * 0.06) * grow]), Color(0.95, 0.94, 0.9, 0.9 * alpha))
				_chunks(w, c, T * 0.4, rng, alpha, grow, 2)
		"shrooms":
			# Dark moss, a faint glowing thread of mycelium along the trail, a fairy ring of little stones.
			_runs(w, c, dirs, in0, Color("2c3a2e", alpha), Color("24342a", alpha), T * 0.34 * grow, Color(0.37, 0.95, 0.82, 0.3 * alpha), T * 0.025 * grow)
			if not deck:
				w._pit(c, T * 0.36 * grow, rng, Color("2c3a2e", alpha), Color("1c2a22", alpha), Color(0.37, 0.95, 0.82, 0.3 * alpha))
				for q in 5:
					var a := TAU * q / 5.0 + rng.randf_range(-0.2, 0.2)
					_dot(ci, c + Vector2(cos(a), sin(a) * 0.8) * T * 0.41, T * 0.022 * grow, Color("3d5a44", alpha))
				_chunks(w, c, T * 0.42, rng, alpha, grow, 2)
		"blackhole":
			# A hole in space: starry black, a violet haze round it, the road's broken edge.
			_runs(w, c, dirs, in0, Color("2a1f3d", alpha), Color("120c22", alpha), T * 0.32 * grow, Color(0.7, 0.5, 1.0, 0.35 * alpha), T * 0.02 * grow)
			if not deck:
				_ngon(ci, c, T * 0.46 * grow, Color(0.55, 0.3, 1.0, (0.08 + 0.08 * mo) * alpha), 12)
				w._pit(c, T * 0.36 * grow, rng, Color("2a1f3d", alpha), Color("0b0716", alpha), Color(0.75, 0.55, 1.0, 0.6 * alpha))
				for q in 4:
					_dot(ci, c + Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.16, 0.2)) * T * grow, T * 0.01, Color(1, 1, 1, 0.75 * alpha))
				_chunks(w, c, T * 0.42, rng, alpha, grow, 3, Color("3a3046"), Color("514563"))


## Lightning's forked cracks out from where it struck (the same every time for the same tile): one draw.
static func _cracks(w: Wreckage, e: Dictionary, c: Vector2, g: float, col: Color, width: float) -> void:
	var rng := w._rng(e, 5)
	var seg := PackedVector2Array()
	for q in 4:
		var a := TAU * q / 4.0 + rng.randf_range(-0.5, 0.5)
		var p := c
		var first := c
		for s in 3:
			a += rng.randf_range(-0.6, 0.6)
			var nxt := p + Vector2(cos(a), sin(a)) * w.tile * 0.13 * g
			seg.append(p)
			seg.append(nxt)
			if s == 0:
				first = nxt
			p = nxt
		# A fork off the first bend.
		seg.append(first)
		seg.append(first + Vector2(cos(a + 0.9), sin(a + 0.9)) * w.tile * 0.1 * g)
	w._ci.draw_multiline(seg, col, width)


# ---------------------------------------------------------------- figures (kept once past the tail)

static func figure(w: Wreckage, e: Dictionary, i: int, alpha: float, k: float, live: float) -> void:
	var deck: bool = e["bridge"] and e["axis"] == 0
	if deck:
		return
	var ci := w._ci
	var c := w.center(e["p"])
	var T := w.tile
	var mo := w._mo()
	var t := w._t
	var ph := _ph(e)
	var rng := w._rng(e, 2)
	match w.style:
		"kraken":
			var rise := _rise(k)
			var side := -1.0 if int(e["seed"]) % 2 == 0 else 1.0
			_tentacle(w, c + Vector2(T * 0.02, T * 0.08), T * 0.62 * (1.0 + 0.15 * mo) * rise, T * 0.19, side, t, ph, live, alpha)
			# On a hot run a second, smaller one comes up beside it (every other tile).
			if w.momentum >= 6 and int(e["seed"]) % 4 < 2:
				_tentacle(w, c + Vector2(-side * T * 0.17, T * 0.15), T * 0.38 * rise, T * 0.12, -side, t, ph + 2.0, live, alpha)
		"lightning":
			# Glass shards where the bolt fused the road, faintly lit; they flicker while it's live.
			var g := _grow(clampf((k - 0.2) / 0.35, 0.0, 1.0))
			if g <= 0.0:
				return
			var flick := 0.0
			if live > 0.0:
				flick = live * (0.5 + 0.5 * sin(t * 23.0 + ph * 3.0) * sin(t * 7.0 + ph))
			_ngon(ci, c + Vector2(0, -T * 0.06), T * 0.17 * g, Color(0.45, 0.85, 1.0, (0.12 + 0.25 * flick) * alpha), 10)
			var lit := Color(0.62, 0.86, 1.0, 0.92 * alpha)
			var shade := Color(0.31, 0.56, 0.75, 0.92 * alpha)
			var glints := PackedVector2Array()
			for q in 3:
				var base := c + Vector2((q - 1) * T * 0.08 + rng.randf_range(-0.02, 0.02) * T, T * 0.04 - absf(q - 1) * T * 0.02)
				var h := T * rng.randf_range(0.22, 0.32) * (1.2 if q == 1 else 0.85) * g
				var lean := rng.randf_range(-0.3, 0.3) + (q - 1) * 0.35
				var tip := base + Vector2(sin(lean), -cos(lean)) * h
				var hw := T * 0.055
				# A shard: lit face and shaded face, as one polygon pair.
				ci.draw_primitive(PackedVector2Array([base + Vector2(-hw, 0), tip, base]), PackedColorArray([lit]), PackedVector2Array())
				ci.draw_primitive(PackedVector2Array([base, tip, base + Vector2(hw, 0)]), PackedColorArray([shade]), PackedVector2Array())
				glints.append(base.lerp(tip, 0.2) + Vector2(-hw * 0.3, 0))
				glints.append(base.lerp(tip, 0.8))
			ci.draw_multiline(glints, Color(1, 1, 1, (0.5 + 0.5 * flick) * alpha), maxf(1.0, T * 0.012))
		"vines":
			var rise := _rise(k)
			var n := 3 + (1 if w.momentum >= 6 else 0)
			for q in n:
				var a0 := TAU * q / float(n) + rng.randf_range(-0.4, 0.4)
				var curl := (1.0 if q % 2 == 0 else -1.0) * rng.randf_range(0.5, 0.8)
				var sway := sin(t * (1.6 + 0.8 * mo) + ph + q * 1.7) * 0.3 * live
				var ln := T * rng.randf_range(0.3, 0.4) * (1.0 + 0.2 * mo) * rise
				var p := c + Vector2(cos(a0), sin(a0)) * T * 0.06
				var pts := PackedVector2Array([p])
				var a := a0
				for s in 5:
					a += curl * (0.25 + 0.2 * s) + sway * 0.4
					p += Vector2(cos(a), sin(a) * 0.8) * ln / 5.0 + Vector2(0, -ln * 0.06)
					pts.append(p)
				ci.draw_polyline(pts, Color("2f7a35", alpha), T * 0.045 * maxf(rise, 0.2), true)
				# A leaf on it, turning with the sway.
				_leaf(w, pts[3], T * 0.085 * rise, a0 + curl * 3.0 + sway, Color("6cc04a", alpha))
			# The flower in the middle opens last, bobbing and turning on a live tail.
			var open := clampf((k - 0.55) / 0.45, 0.0, 1.0)
			if open > 0.0:
				var fc := c + Vector2(0, -T * 0.1 + sin(t * 2.0 + ph) * T * 0.02 * live)
				var rot := ph + sin(t * 1.1 + ph) * 0.4 * live
				var col: Color = PETALS[int(e["seed"]) % PETALS.size()]
				var pr := T * 0.14 * open * (1.0 + 0.06 * sin(t * 3.0 + ph) * live)
				_ngon(ci, fc + Vector2(T * 0.03, T * 0.04), T * 0.14 * open, Color(0, 0, 0, 0.18 * alpha), 10)
				var petals := PackedVector2Array()
				for q in 20:
					var aa := rot + TAU * q / 20.0
					petals.append(fc + Vector2(cos(aa), sin(aa)) * pr * (0.62 + 0.38 * absf(cos(aa * 2.5 - rot * 2.5))))
				w._poly(petals, Color(col, alpha))
				_ngon(ci, fc, T * 0.05 * open, Color("ffd84d", alpha), 8)
				_dot(ci, fc + Vector2(-T * 0.015, -T * 0.015), T * 0.012 * open, Color(1, 1, 1, 0.7 * alpha))
		"rats":
			# One peeks out of most holes (all of them on a hot run), ducking and sniffing while it's live.
			if int(e["seed"]) % 3 == 0 and w.momentum < 5:
				return
			var g := _rise(k)
			if g <= 0.0:
				return
			var duck := (0.5 + 0.5 * sin(t * 1.4 + ph)) * live
			var hc := c + Vector2(0, -T * 0.05 + duck * T * 0.1)
			_rat_face(w, hc, T * 0.16 * g, t, ph, live, alpha)
			# The hole's near lip over its chin, so it's peeking out of it.
			var lip := PackedVector2Array()
			for q in 9:
				var a := PI * q / 8.0
				lip.append(c + Vector2(cos(a) * T * 0.3, T * 0.06 + sin(a) * T * 0.12) * maxf(g, 0.01))
			w._poly(lip, Color("4a3f36", alpha))
		"shrooms":
			var rise := _rise(k)
			var n := 2 + (1 if w.momentum >= 6 else 0)
			var caps := []
			for q in n:
				caps.append([c + Vector2((q - (n - 1) / 2.0) * T * 0.24 + rng.randf_range(-0.04, 0.04) * T, T * (0.12 - 0.08 * absf(q - (n - 1) / 2.0))),
					T * rng.randf_range(0.15, 0.2), T * rng.randf_range(0.15, 0.23), q])
			caps.sort_custom(func(x, y): return x[0].y < y[0].y)
			for cp in caps:
				var base: Vector2 = cp[0]
				var q: int = cp[3]
				var r: float = cp[1] * rise
				var h: float = cp[2] * rise
				if r < 0.5:
					continue
				var col: Color = CAPS[(int(e["seed"]) + q) % CAPS.size()]
				var pulse := 0.5 + 0.5 * sin(t * 2.2 + ph + q * 1.9)
				var squash := 1.0 + 0.1 * sin(t * 3.0 + ph + q) * live
				var top := base + Vector2(0, -h)
				_ngon(ci, top, r * 1.5, Color(col, (0.14 + 0.22 * pulse * live) * alpha), 10)
				_ngon(ci, base + Vector2(T * 0.02, 0), r * 0.7, Color(0, 0, 0, 0.28 * alpha), 8, 0.4)
				ci.draw_rect(Rect2(base + Vector2(-r * 0.28, -h), Vector2(r * 0.56, h)), Color("efe6d6", alpha))
				var dome := PackedVector2Array()
				for s in 9:
					var a := PI + PI * s / 8.0
					dome.append(top + Vector2(cos(a) * r / squash, sin(a) * r * 0.75 * squash))
				dome.append(top + Vector2(r * 0.6 / squash, r * 0.12))
				dome.append(top + Vector2(-r * 0.6 / squash, r * 0.12))
				w._poly(dome, Color(col.lerp(Color.WHITE, 0.25 * pulse * live), alpha))
				_ngon(ci, top + Vector2(-r * 0.35, -r * 0.35 * squash), r * 0.16, Color(1, 1, 1, 0.75 * alpha), 6)
				_dot(ci, top + Vector2(r * 0.25, -r * 0.5 * squash), r * 0.09, Color(1, 1, 1, 0.6 * alpha))
		"blackhole":
			# Its spiral arms, standing still once it's past the tail (the live tail spins them: fx).
			var g := _grow(k)
			var still := 1.0 - live
			if still > 0.0:
				_arms(w, c, g, ph, alpha * still)
			_ngon(ci, c, T * 0.11 * g, Color("05030a", alpha), 10)
			ci.draw_arc(c, T * 0.12 * g, 0, TAU, 14, Color(1.0, 0.8, 0.5, 0.8 * alpha), maxf(1.0, T * 0.02), true)


## A kraken arm out of the water at `base`, `h` tall, `wid` thick at the root, curling to `side`; sways and
## coils while it's live. Foam round its root.
static func _tentacle(w: Wreckage, base: Vector2, h: float, wid: float, side: float, t: float, ph: float, live: float, alpha: float) -> void:
	if h < 1.0:
		return
	var n := 7
	var lean := side * 0.25 + sin(t * 2.0 + ph) * 0.35 * live
	var curl := side * (1.5 + 0.9 * sin(t * 2.7 + ph + 1.0) * live)
	var spine := PackedVector2Array([base])
	var angs := []
	var p := base
	for j in n:
		var s := float(j) / float(n - 1)
		var a := lean + curl * s * s
		angs.append(a)
		p += Vector2(sin(a), -cos(a)) * h / float(n)
		spine.append(p)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for j in spine.size():
		var s := float(j) / float(spine.size() - 1)
		var a: float = angs[mini(j, n - 1)]
		var nrm := Vector2(cos(a), sin(a))
		var half := wid * 0.5 * (1.0 - 0.85 * s)
		left.append(spine[j] - nrm * half)
		right.append(spine[j] + nrm * half)
	right.reverse()
	var body := left + right
	var shadow := PackedVector2Array()
	for v in body:
		shadow.append(base + (v - base) * Vector2(1.0, 0.35) + Vector2(wid * 0.6, wid * 0.3))
	w._poly(shadow, Color(0, 0, 0, 0.22 * alpha))
	w._poly(body, Color(INK, alpha))
	# Its paler underside down the inner edge, and suckers (specks: they batch).
	var under := PackedVector2Array()
	for j in spine.size() - 1:
		var s := float(j) / float(spine.size() - 1)
		var a: float = angs[mini(j, n - 1)]
		under.append(spine[j] + Vector2(cos(a), sin(a)) * side * wid * 0.22 * (1.0 - 0.85 * s))
	w._ci.draw_polyline(under, Color(INK_LIGHT, alpha), maxf(1.0, wid * 0.28), true)
	for j in [1, 3, 5]:
		var s := float(j) / float(spine.size() - 1)
		_dot(w._ci, under[j], wid * 0.1 * (1.0 - 0.6 * s) + 0.5, Color("f7dcfb", alpha))
	w._ci.draw_arc(base + Vector2(0, wid * 0.1), wid * 0.65, PI * 0.05, PI * 0.95, 8, Color(0.85, 0.95, 1.0, 0.7 * alpha), wid * 0.16, true)


static func _leaf(w: Wreckage, at: Vector2, s: float, rot: float, col: Color) -> void:
	if s < 1.0:
		return
	var tip := at + Vector2(cos(rot), sin(rot)) * s * 2.0
	var side := Vector2(cos(rot), sin(rot)).orthogonal() * s * 0.6
	var mid := at.lerp(tip, 0.5)
	w._ci.draw_primitive(PackedVector2Array([at, mid + side, tip, mid - side]), PackedColorArray([col]), PackedVector2Array())


## A rat's face peeking up, `s` across: grey head, pink ears, shiny eyes, whiskers that twitch.
static func _rat_face(w: Wreckage, c: Vector2, s: float, t: float, ph: float, live: float, alpha: float) -> void:
	if s < 1.0:
		return
	var ci := w._ci
	var fur := Color("8d8a93")
	for sd in [-1.0, 1.0]:
		var ec := c + Vector2(sd * s * 0.62, -s * 0.62)
		_ngon(ci, ec, s * 0.38, Color(fur, alpha), 8)
		_ngon(ci, ec, s * 0.22, Color("f2a5b8", alpha), 6)
	_ngon(ci, c, s * 0.75, Color(fur, alpha), 12, 0.85)
	_ngon(ci, c + Vector2(0, s * 0.3), s * 0.42, Color("a7a4ad", alpha), 8)
	# Eyes, blinking now and then on a live tail.
	var blink := live > 0.0 and fmod(t * 0.7 + ph, 1.0) < 0.06
	for sd in [-1.0, 1.0]:
		var e := c + Vector2(sd * s * 0.3, -s * 0.12)
		if blink:
			ci.draw_rect(Rect2(e - Vector2(s * 0.1, s * 0.03), Vector2(s * 0.2, s * 0.06)), Color("1a1418", alpha))
		else:
			_ngon(ci, e, s * 0.13, Color("1a1418", alpha), 6)
			_dot(ci, e + Vector2(-s * 0.04, -s * 0.05), s * 0.04, Color(1, 1, 1, alpha))
	var nose := c + Vector2(0, s * 0.42)
	_ngon(ci, nose, s * 0.11, Color("f27a9a", alpha), 6)
	var tw := sin(t * 19.0 + ph) * 0.12 * live
	var wh := PackedVector2Array()
	for sd in [-1.0, 1.0]:
		for q in 2:
			var a := (0.15 + q * 0.3) + tw
			wh.append(nose + Vector2(sd * s * 0.12, 0))
			wh.append(nose + Vector2(sd * cos(a), sin(a) * (0.6 if q == 1 else -0.25)).normalized() * s * 0.85)
	ci.draw_multiline(wh, Color(0.95, 0.95, 0.95, 0.75 * alpha), maxf(1.0, s * 0.03))


## The black hole's three spiral arms, turned by `rot`: one draw for the arms, the hot ends batch.
static func _arms(w: Wreckage, c: Vector2, g: float, rot: float, alpha: float) -> void:
	if alpha <= 0.0 or g <= 0.0:
		return
	var T := w.tile
	var seg := PackedVector2Array()
	for q in 3:
		var prev := Vector2.ZERO
		for s in 7:
			var u := s / 6.0
			var a := rot + TAU * q / 3.0 + u * 2.4
			var r := T * (0.34 - 0.22 * u) * g
			var p := c + Vector2(cos(a), sin(a) * 0.8) * r
			if s > 0:
				seg.append(prev)
				seg.append(p)
			else:
				_dot(w._ci, p, T * 0.016, Color(1.0, 0.7, 0.4, 0.8 * alpha))
			prev = p
	w._ci.draw_multiline(seg, Color(0.78, 0.55, 1.0, 0.6 * alpha), T * 0.035)


# ---------------------------------------------------------------- the live tail

static func fx(w: Wreckage, e: Dictionary, i: int, alpha: float, live: float) -> void:
	if live <= 0.0 or alpha <= 0.0:
		return
	var ci := w._ci
	var deck: bool = e["bridge"] and e["axis"] == 0
	var c := w.center(e["p"])
	var T := w.tile
	var mo := w._mo()
	var t := w._t
	var ph := _ph(e)
	var rng := w._rng(e, 3)
	var a := alpha * live
	match w.style:
		"kraken":
			if deck:
				return
			# Ripples spreading from where it comes up, drips falling back off it.
			for q in 2:
				var u := fmod(t * (0.5 + 0.3 * mo) + q * 0.5 + ph, 1.0)
				ci.draw_set_transform(c + Vector2(T * 0.02, T * 0.1), 0.0, Vector2(1.0, 0.5))
				ci.draw_arc(Vector2.ZERO, T * (0.14 + 0.28 * u), 0, TAU, 14, Color(0.85, 0.95, 1.0, 0.5 * (1.0 - u) * a), T * 0.025, true)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for q in 2 + int(mo * 2.0):
				var u := fmod(t * 0.9 + rng.randf(), 1.0)
				var p := c + Vector2(rng.randf_range(-0.16, 0.2) * T, -T * rng.randf_range(0.2, 0.45) + u * u * T * 0.5)
				_dot(ci, p, T * 0.016 * (1.0 - 0.5 * u), Color(0.7, 0.88, 1.0, (1.0 - u) * a))
		"lightning":
			# Electricity crackling up the trail to the next tile (a new jag a dozen times a second), sparks
			# hopping round the shards; on a hot run the odd fresh strike from above.
			var tick := int(t * 13.0)
			var jr := RandomNumberGenerator.new()
			jr.seed = int(e["seed"]) * 17 + tick
			if i + 1 < w._entries.size() and i + 1 < w._tiles.size():
				var to := w.center(w._tiles[i + 1])
				if jr.randf() < 0.55 + 0.4 * mo:
					var pts := PackedVector2Array([c])
					var side := (to - c).normalized().orthogonal()
					for s in range(1, 5):
						pts.append(c.lerp(to, s / 5.0) + side * T * jr.randf_range(-0.13, 0.13))
					pts.append(to)
					ci.draw_polyline(pts, Color(0.45, 0.85, 1.0, 0.45 * a), T * 0.07)
					ci.draw_polyline(pts, Color(0.92, 0.98, 1.0, 0.95 * a), T * 0.022)
			if deck:
				return
			for q in 2 + int(mo * 3.0):
				if jr.randf() < 0.5:
					var sp := c + Vector2(jr.randf_range(-0.22, 0.22), jr.randf_range(-0.3, 0.12)) * T
					var sr := T * jr.randf_range(0.03, 0.06)
					ci.draw_multiline(PackedVector2Array([sp - Vector2(sr, 0), sp + Vector2(sr, 0), sp - Vector2(0, sr), sp + Vector2(0, sr)]), Color(0.85, 0.97, 1.0, a), maxf(1.0, T * 0.014))
			# The cracks pulse.
			_cracks(w, e, c, 1.0, Color(0.75, 0.95, 1.0, 0.45 * a * (0.5 + 0.5 * sin(t * 9.0 + ph))), T * 0.018)
			if w.momentum >= 3:
				var u := fmod(t / (2.2 - 0.8 * mo) + ph, 1.0)
				if u < 0.07:
					_bolt(w, c + Vector2(T * 0.25, -T * 1.6), c, int(e["seed"]) + int(t), T * 0.6, a * (1.0 - u / 0.07))
		"vines":
			if deck:
				return
			# A butterfly flitting about some of them, pollen drifting up.
			if int(e["seed"]) % 2 == 0 or w.momentum >= 5:
				var bp := c + Vector2(cos(t * 0.9 + ph) * T * 0.3, -T * 0.32 + sin(t * 1.7 + ph) * T * 0.12)
				var flap := absf(sin(t * 13.0 + ph))
				var col: Color = PETALS[(int(e["seed"]) + 1) % PETALS.size()]
				for sd in [-1.0, 1.0]:
					var wing := bp + Vector2(sd * T * 0.07 * (0.25 + 0.75 * flap), 0)
					_ngon(ci, wing + Vector2(0, -T * 0.022), T * 0.055 * (0.3 + 0.7 * flap), Color(col, a), 7)
					_ngon(ci, wing + Vector2(0, T * 0.03), T * 0.038 * (0.3 + 0.7 * flap), Color(col.darkened(0.2), a), 6)
				ci.draw_rect(Rect2(bp - Vector2(T * 0.01, T * 0.045), Vector2(T * 0.02, T * 0.095)), Color("2b2320", a))
			for q in 1 + int(mo * 2.0):
				var u := fmod(t * 0.35 + rng.randf(), 1.0)
				var p := c + Vector2(rng.randf_range(-0.25, 0.25) * T + sin(t * 2.0 + q) * T * 0.04, -T * 0.05 - u * T * 0.5)
				_dot(ci, p, T * 0.014, Color(1.0, 0.9, 0.4, 0.8 * (1.0 - u) * a))
		"rats":
			# A rat scurrying along its run to the next hole, tail wiggling; a second on a hot run.
			var flow := w._flow(i, c)
			for q in 1 + (1 if w.momentum >= 5 else 0):
				var u := fmod(t * (0.7 + 0.5 * mo) + ph + q * 0.5, 1.0)
				var fade := clampf(u / 0.12, 0.0, 1.0) * clampf((1.0 - u) / 0.12, 0.0, 1.0)
				var p := c + flow * T * (u - 0.1) + flow.orthogonal() * sin(u * TAU * 2.0 + q) * T * 0.04
				_rat_run(w, p, flow, T * 0.16, t * 30.0 + ph, a * fade)
		"shrooms":
			if deck:
				return
			# Fireflies wandering and blinking; spores puffing up off the caps.
			for q in 2 + int(mo * 2.0):
				var fp := c + Vector2(sin(t * (0.6 + 0.2 * q) + ph + q * 2.1) * T * 0.36, -T * 0.22 + cos(t * (0.9 + 0.25 * q) + ph * q) * T * 0.16)
				var blink := clampf(sin(t * 2.6 + q * 1.7 + ph) * 2.0 - 0.6, 0.0, 1.0)
				_ngon(ci, fp, T * 0.075, Color(0.85, 1.0, 0.42, 0.22 * blink * a), 8)
				_dot(ci, fp, T * 0.018, Color(0.95, 1.0, 0.7, (0.35 + 0.65 * blink) * a))
			for q in 2:
				var u := fmod(t * 0.45 + q * 0.5 + ph, 1.0)
				var p := c + Vector2(rng.randf_range(-0.15, 0.15) * T + u * T * 0.1, -T * 0.25 - u * T * 0.35)
				_ngon(ci, p, T * (0.02 + 0.03 * u), Color(CAPS[q % CAPS.size()], 0.45 * (1.0 - u) * a), 6)
		"blackhole":
			if deck:
				return
			# The arms spin; bits of road spiral in and vanish.
			_arms(w, c, 1.0, ph + t * (1.6 + 1.2 * mo), a)
			for q in 2 + int(mo * 2.0):
				var u := fmod(t * (0.45 + 0.25 * mo) + q / 3.0 + ph, 1.0)
				var ang := ph + q * 2.1 + u * 5.0
				var r := T * 0.46 * (1.0 - u)
				var p := c + Vector2(cos(ang), sin(ang) * 0.8) * r
				var sz := T * 0.035 * (1.0 - 0.7 * u)
				var poly := PackedVector2Array()
				for corner in [Vector2(-1, -0.7), Vector2(1, -0.8), Vector2(0.9, 0.75), Vector2(-0.8, 0.8)]:
					poly.append(p + (corner * sz).rotated(ang * 2.0))
				ci.draw_primitive(poly, PackedColorArray([Color(0.55, 0.5, 0.62, (1.0 - u * u) * a)]), PackedVector2Array())
			ci.draw_arc(c, T * 0.12, 0, TAU, 14, Color(1.0, 0.85, 0.6, 0.5 * a * (0.5 + 0.5 * sin(t * 6.0 + ph))), T * 0.03, true)


## A rat running along `dir`, `s` long, its legs on cycle `cyc`.
static func _rat_run(w: Wreckage, p: Vector2, dir: Vector2, s: float, cyc: float, alpha: float) -> void:
	if alpha <= 0.02:
		return
	var ci := w._ci
	ci.draw_set_transform(p, dir.angle(), Vector2.ONE)
	_ngon(ci, Vector2(-s * 0.1, s * 0.25), s * 0.5, Color(0, 0, 0, 0.18 * alpha), 8, 0.6)
	# Tail, wiggling behind.
	var tail := PackedVector2Array()
	for q in 5:
		tail.append(Vector2(-s * (0.55 + q * 0.28), sin(cyc * 0.4 + q * 1.2) * s * 0.14 * q / 4.0))
	ci.draw_polyline(tail, Color("e5a3b4", alpha), maxf(1.0, s * 0.08))
	# Feet, a blur of steps.
	for q in 4:
		var fx := s * (0.3 if q < 2 else -0.3) + sin(cyc + q * PI) * s * 0.1
		var fy := s * 0.32 * (1.0 if q % 2 == 0 else -1.0)
		_dot(ci, Vector2(fx, fy), s * 0.07, Color("e5a3b4", alpha))
	_ngon(ci, Vector2.ZERO, s * 0.55, Color("8d8a93", alpha), 10, 0.62)
	_ngon(ci, Vector2(s * 0.5, 0), s * 0.3, Color("8d8a93", alpha), 8)
	for sd in [-1.0, 1.0]:
		_ngon(ci, Vector2(s * 0.38, sd * s * 0.24), s * 0.14, Color("f2a5b8", alpha), 6)
	_dot(ci, Vector2(s * 0.8, 0), s * 0.07, Color("f27a9a", alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A jagged bolt of lightning from `from` down to `to`, with a fork.
static func _bolt(w: Wreckage, from: Vector2, to: Vector2, seed: int, width: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var pts := PackedVector2Array([from])
	var side := (to - from).normalized().orthogonal()
	var span := (to - from).length()
	for s in range(1, 6):
		pts.append(from.lerp(to, s / 6.0) + side * span * r.randf_range(-0.09, 0.09))
	pts.append(to)
	var fork := PackedVector2Array([pts[2], pts[2] + (to - from).normalized().rotated(r.randf_range(0.4, 0.8) * (1.0 if r.randf() < 0.5 else -1.0)) * span * 0.3])
	w._ci.draw_polyline(pts, Color(0.45, 0.8, 1.0, 0.5 * alpha), width * 0.22, true)
	w._ci.draw_polyline(fork, Color(0.45, 0.8, 1.0, 0.4 * alpha), width * 0.12, true)
	w._ci.draw_polyline(pts, Color(1, 1, 1, alpha), width * 0.07, true)


# ---------------------------------------------------------------- the moment it turns

## The burst as a tile turns; true if that's all of it (Wreckage's own ring and debris are skipped).
static func impact(w: Wreckage, e: Dictionary, i: int, alpha: float, k: float, age: float) -> bool:
	var ci := w._ci
	var c := w.center(e["p"])
	var T := w.tile
	var mo := w._mo()
	var pw := 1.0 + 0.7 * mo
	match w.style:
		"lightning":
			# The strike: a bolt from the sky and a white flash, then Wreckage's ring and debris (sparks).
			if age < STRIKE + 0.1:
				var u := clampf(age / (STRIKE + 0.1), 0.0, 1.0)
				_bolt(w, c + Vector2(T * 0.3, -T * 2.0) * (1.0 + 0.2 * mo), c, int(e["seed"]), T * pw, alpha * (1.0 - u * 0.6))
				_ngon(ci, c, T * 0.5 * pw, Color(0.85, 0.95, 1.0, 0.6 * (1.0 - u) * alpha), 16)
			return false
		"blackhole":
			# It implodes: a ring pulled in to nothing, the road round it sucked in, then a pop of light.
			var rng := w._rng(e, 4)
			var u := k
			ci.draw_arc(c, T * 0.8 * (1.0 - u) * pw + 1.0, 0, TAU, 24, Color(0.75, 0.55, 1.0, 0.7 * u * alpha), T * 0.05 * u + 1.0, true)
			for q in 5 + int(mo * 5.0):
				var a := rng.randf() * TAU + u * 3.0
				var r := T * rng.randf_range(0.5, 0.8) * pw * (1.0 - u)
				_dot(ci, c + Vector2(cos(a), sin(a) * 0.8) * r, T * 0.03 * (1.0 - 0.5 * u), Color(0.6, 0.55, 0.68, alpha))
			if u > 0.75:
				var f := (u - 0.75) / 0.25
				_ngon(ci, c, T * 0.4 * f * pw, Color(1.0, 0.92, 0.8, 0.7 * (1.0 - f) * alpha), 16)
			return true
		"kraken":
			# A spout of water as it bursts up through the boards.
			var u := k
			for q in 3:
				var hgt := T * (0.5 + 0.2 * q) * pw * 4.0 * u * (1.0 - u)
				_ngon(ci, c + Vector2((q - 1) * T * 0.08, -hgt), T * (0.09 - 0.02 * q) * (1.0 - 0.5 * u), Color(0.75, 0.9, 1.0, 0.8 * (1.0 - u) * alpha), 10)
			return false
	return false
