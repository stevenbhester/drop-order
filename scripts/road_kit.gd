class_name RoadKit
extends Node2D
## The road pieces that came after job 100, each drawn on its tile, origin at the tile's centre:
##   "tipper"  a ramp that turns the whole load upside down (kick() as the van goes over);
##   "weigh"   a weigh bridge: a sign with the most packages it takes (`n`), red while the van has too many;
##   "ring"    a roundabout: the one junction that never tears up;
##   "rubble"  road torn up before the van got there: only a bash of the tire armor crosses it.

var kind := "tipper"
var tile := 100.0
var n := 0
var ok := true:
	set(v):
		if ok != v:
			ok = v
			queue_redraw()
var seed_of := 0
var _tw: Tween


## The van's gone over it (the tipper tips).
func kick() -> void:
	if _tw and _tw.is_valid():
		_tw.kill()
	scale = Vector2.ONE
	_tw = create_tween()
	_tw.tween_property(self, "scale", Vector2(1.25, 0.8), 0.08)
	_tw.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var t := tile
	match kind:
		"tipper":
			# A hazard-striped plate with two arrows passing each other: top goes down, bottom comes up.
			var r := Rect2(-t * 0.34, -t * 0.34, t * 0.68, t * 0.68)
			DrawUtil.rrect(self, Rect2(r.position + Vector2(0, t * 0.03), r.size), Color(0, 0, 0, 0.25), t * 0.12)
			DrawUtil.rrect(self, r, Color("ffb020"), t * 0.12)
			DrawUtil.rrect(self, r.grow(-t * 0.05), Color("2b2233"), t * 0.08)
			for sx in [-1.0, 1.0]:
				var x: float = sx * t * 0.11
				var a := Vector2(x, sx * t * 0.17)
				var b := Vector2(x, -sx * t * 0.17)
				draw_line(a, b, Color("ffb020"), t * 0.06, true)
				draw_colored_polygon(PackedVector2Array([b + Vector2(0, -sx * t * 0.07), b + Vector2(-t * 0.08, sx * t * 0.03), b + Vector2(t * 0.08, sx * t * 0.03)]), Color("ffb020"))
		"weigh":
			# Planks across the road and a round limit sign.
			for k in 4:
				var y := -t * 0.3 + k * t * 0.2
				DrawUtil.rrect(self, Rect2(-t * 0.36, y - t * 0.07, t * 0.72, t * 0.14), Color("b98b5a"), t * 0.03)
				draw_line(Vector2(-t * 0.36, y + t * 0.07), Vector2(t * 0.36, y + t * 0.07), Color("8a623a"), t * 0.015)
			var rim := Color("35c27a") if ok else Color("ff3b3b")
			draw_circle(Vector2(0, t * 0.02), t * 0.25, Color(0, 0, 0, 0.2))
			draw_circle(Vector2.ZERO, t * 0.25, rim)
			draw_circle(Vector2.ZERO, t * 0.19, Color.WHITE)
			var f := UiTheme.font()
			var txt := str(n)
			var px := int(t * 0.26)
			var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			draw_string(f, Vector2(-w / 2.0, px * 0.25), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("2b2233"))
			var px2 := int(t * 0.09)
			var w2 := f.get_string_size("MAX", HORIZONTAL_ALIGNMENT_LEFT, -1, px2).x
			draw_string(f, Vector2(-w2 / 2.0, -t * 0.085), "MAX", HORIZONTAL_ALIGNMENT_LEFT, -1, px2, Color("2b2233"))
		"ring":
			# A roundabout: a kerbed island with a little tree, and the lane curling round it.
			draw_arc(Vector2.ZERO, t * 0.33, 0, TAU, 40, Color(1, 1, 1, 0.5), t * 0.03, true)
			for k in 3:
				# (arrows going round, anticlockwise)
				var a := k * TAU / 3.0 + 0.5
				var c := Vector2(cos(a), -sin(a)) * t * 0.33
				var along := Vector2(-sin(a), -cos(a))
				var out := Vector2(cos(a), -sin(a))
				draw_colored_polygon(PackedVector2Array([c + along * t * 0.07, c - along * t * 0.04 + out * t * 0.05, c - along * t * 0.04 - out * t * 0.05]), Color.WHITE)
			draw_circle(Vector2(0, t * 0.02), t * 0.22, Color(0, 0, 0, 0.22))
			draw_circle(Vector2.ZERO, t * 0.22, Color("f2ead8"))
			draw_circle(Vector2.ZERO, t * 0.17, Color("6fbf5a"))
			draw_circle(Vector2(-t * 0.02, -t * 0.03), t * 0.09, Color("3f9a4a"))
			draw_circle(Vector2(-t * 0.045, -t * 0.055), t * 0.04, Color("63b765"))
		"rubble":
			rubble(self, Vector2.ZERO, t, seed_of)


## Road torn up before the van got there (the Baron's wrecking crew): a gouged pit, flipped slabs and a
## knocked-over cone, `t` a tile across. `sd` varies it from tile to tile.
## (`org`, `scl`: the transform the caller is already drawing in, kept through the slabs' own turns.)
static func rubble(ci: CanvasItem, c: Vector2, t: float, sd: int, org := Vector2.ZERO, scl := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 7919 + 13
	var pit := PackedVector2Array()
	for k in 12:
		var a := k * TAU / 12.0
		pit.append(c + Vector2(cos(a), sin(a)) * t * rng.randf_range(0.26, 0.36))
	ci.draw_colored_polygon(pit, Wreckage.DARK)
	var inner := PackedVector2Array()
	for p in pit:
		inner.append(c + (p - c) * 0.6)
	ci.draw_colored_polygon(inner, Wreckage.DEEP)
	for k in 5:
		var a := rng.randf() * TAU
		var at := c + Vector2(cos(a), sin(a)) * t * rng.randf_range(0.08, 0.3)
		var sz := t * rng.randf_range(0.1, 0.17)
		ci.draw_set_transform(org + at * scl, rng.randf() * TAU, Vector2.ONE * scl)
		ci.draw_rect(Rect2(-sz * 0.5, -sz * 0.36 + t * 0.02, sz, sz * 0.72), Color(0, 0, 0, 0.3))
		ci.draw_rect(Rect2(-sz * 0.5, -sz * 0.36, sz, sz * 0.72), Wreckage.SLAB)
		ci.draw_rect(Rect2(-sz * 0.5, -sz * 0.36, sz, sz * 0.2), Wreckage.SLAB_TOP)
	ci.draw_set_transform(org + (c + Vector2(t * 0.2, -t * 0.18)) * scl, 0.9, Vector2.ONE * scl)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-t * 0.1, -t * 0.05), Vector2(t * 0.1, -t * 0.02), Vector2(t * 0.1, t * 0.02), Vector2(-t * 0.1, t * 0.05)]), Color("ff7a1a"))
	ci.draw_rect(Rect2(-t * 0.02, -t * 0.04, t * 0.04, t * 0.08), Color.WHITE)
	ci.draw_set_transform(org, 0.0, Vector2.ONE * scl)
