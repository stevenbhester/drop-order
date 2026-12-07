class_name PackageBox
extends Node2D
## A single package sprite (the chute's load and flying deliveries): `size` tall, `aspect` times as wide.
## `fogged`: lost in the fog (a side road's twist): a plain grey crate with a "?".
## `plan`: only a preview, while a route is planned (the real load is untouched until it's driven):
## "gone", the plan delivers it (washed out, with the houses' outlined ghost tick); "new", the plan picks it
## up (a see-through outline with a "+"); "park", the plan leaves it in a parking locker (washed out, a "P").
## Solid parcels and solid green ticks are the real thing.

var color := Color.WHITE
## Two-tone (fits a house of either colour): its other colour. Transparent on a plain package.
var color2 := Color(0, 0, 0, 0)
## Fragile (LevelData.is_fragile): nothing can be loaded on it while it's on top. It wears the glass badge.
var fragile := false
var size := 64.0
var aspect := 1.0
var fogged := false
var plan := "":
	set(v):
		if plan != v:
			plan = v
			queue_redraw()


func _draw() -> void:
	var sz := Vector2(size * aspect, size)
	if plan == "new":
		# Not aboard yet: a see-through outline of it, and a "+".
		var m := minf(sz.x, sz.y)
		var r := Rect2(-sz / 2.0, sz)
		DrawUtil.rrect(self, r, Color(color, 0.85), m * 0.2)
		DrawUtil.rrect(self, r.grow(-m * 0.09), Color(color.lerp(Color.WHITE, 0.72), 0.85), m * 0.13)
		_badge(sz, "+")
		return
	if fogged:
		var m := minf(sz.x, sz.y)
		var r := Rect2(-sz / 2.0, sz)
		DrawUtil.rrect(self, Rect2(r.position + Vector2(0, m * 0.09), r.size), Color(0, 0, 0, 0.14), m * 0.2)
		DrawUtil.rrect(self, r, Color("a9a3b5"), m * 0.2)
		DrawUtil.rrect(self, Rect2(r.position, Vector2(sz.x, sz.y - m * 0.1)), Color("c4bfce"), m * 0.2)
		var f := UiTheme.font()
		var px := int(m * 0.5)
		var w := f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(f, Vector2(-w / 2.0, px * 0.3), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1, 0.9))
		_plan_mark(sz)
		return
	if color2.a > 0.0:
		# Two half boxes strapped side by side, one of each colour.
		var half := Vector2(sz.x * 0.5, sz.y)
		DrawUtil.parcel(self, Vector2(-sz.x * 0.25, 0), half, color)
		DrawUtil.parcel(self, Vector2(sz.x * 0.25, 0), half, color2, false)
		draw_line(Vector2(0, -sz.y * 0.5), Vector2(0, sz.y * 0.4), Color(1, 1, 1, 0.9), maxf(1.5, sz.y * 0.06))
	else:
		DrawUtil.parcel(self, Vector2.ZERO, sz, color)
	if fragile:
		var m := minf(sz.x, sz.y)
		draw_fragile(self, Vector2(-sz.x * 0.36, -sz.y * 0.34), m * 0.3)
	_plan_mark(sz)


const FRAGILE_INK := Color("c8323c")


## The fragile badge: a white disc with the shipping symbol on it (a wine glass), centred on `c`, radius `r`.
## (Packages, the pickups holding one, the chute, the symbol card.)
static func draw_fragile(ci: CanvasItem, c: Vector2, r: float, a := 1.0) -> void:
	ci.draw_circle(c + Vector2(0, r * 0.1), r * 1.04, Color(0, 0, 0, 0.16 * a))
	ci.draw_circle(c, r, Color(1, 1, 1, a))
	var ink := Color(FRAGILE_INK, a)
	# The bowl: a cup, wide at the rim, round at the bottom.
	var bowl := PackedVector2Array()
	for i in 13:
		var u := PI * i / 12.0
		bowl.append(c + Vector2(cos(u) * 0.36, -0.42 + sin(u) * 0.34) * r)
	ci.draw_colored_polygon(bowl, ink)
	ci.draw_line(c + Vector2(0, -0.1) * r, c + Vector2(0, 0.42) * r, ink, maxf(1.2, r * 0.13), true)
	ci.draw_line(c + Vector2(-0.24, 0.44) * r, c + Vector2(0.24, 0.44) * r, ink, maxf(1.2, r * 0.13), true)
	# A glint on the glass.
	ci.draw_line(c + Vector2(-0.18, -0.34) * r, c + Vector2(-0.12, -0.18) * r, Color(1, 1, 1, 0.75 * a), maxf(1.0, r * 0.07), true)


## The plan delivers it: washed out, and the houses' ghost tick (an outlined one; the real one's solid).
func _plan_mark(sz: Vector2) -> void:
	if plan != "gone" and plan != "park":
		return
	var m := minf(sz.x, sz.y)
	DrawUtil.rrect(self, Rect2(-sz / 2.0, sz).grow(1.0), Color(1, 1, 1, 0.55), m * 0.2)
	_badge(sz, "tick" if plan == "gone" else "P")


## A little round badge on its top-right corner: the ghost tick, or a "+".
func _badge(sz: Vector2, what: String) -> void:
	var m := minf(sz.x, sz.y)
	var c := Vector2(sz.x * 0.38, -sz.y * 0.36)
	var r := m * 0.3
	if what == "P":
		# Left in a parking locker: its sign.
		draw_circle(c, r, Color.WHITE)
		draw_circle(c, r * 0.8, Color("6f7a90"))
		var f := UiTheme.font()
		var px := int(r * 1.3)
		var w := f.get_string_size("P", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(f, c + Vector2(-w / 2.0, px * 0.36), "P", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)
	elif what == "tick":
		draw_circle(c, r, Color(1, 1, 1, 0.95))
		draw_arc(c, r * 0.86, 0, TAU, 28, Palette.CHECK, r * 0.2, true)
		draw_polyline(PackedVector2Array([c + Vector2(-0.43, 0.0) * r, c + Vector2(-0.13, 0.3) * r, c + Vector2(0.46, -0.3) * r]),
				Palette.CHECK, r * 0.23, true)
	else:
		draw_circle(c, r, Color.WHITE)
		draw_circle(c, r * 0.8, color)
		draw_line(c - Vector2(r * 0.42, 0), c + Vector2(r * 0.42, 0), Color.WHITE, r * 0.22, true)
		draw_line(c - Vector2(0, r * 0.42), c + Vector2(0, r * 0.42), Color.WHITE, r * 0.22, true)
