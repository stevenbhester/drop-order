class_name ArmorRam
extends RefCounted
## The tire armor, as it's seen: a steel ram bumper bolted to the front of whatever's being driven (a chevron
## of riveted plate with a hazard-yellow nose). Steven, 24 Nov: "Tire armor doesn't look right. I forget what it
## is. We need a better visual that communicates visually what it does." (The studded tires and the gold ring
## before it said "upgrade" but not "bash through".) Ready: on the front, a glint sweeping across it. A planned
## route spends it: glowing hot and shaking. The bash: it hits, flies off forward and tumbles away (Van.bash),
## so gone means used for this job.

const STEEL := Color("9aa7b8")
const STEEL_LIGHT := Color("d4dce6")
const STEEL_DARK := Color("4f5a6b")
const INK := Color("1b1530")
const NOSE := Color("ffc53d")
const HOT := Color("ff6a2a")

## The plate's outline, in units of the van's length (x, forward) and width (y).
## (Wider than the van and well out in front, so it reads at the board's size.)
const OUTER := [Vector2(0.3, -0.98), Vector2(1.0, 0.0), Vector2(0.3, 0.98)]
const INNER := [Vector2(0.46, 0.5), Vector2(0.72, 0.0), Vector2(0.46, -0.5)]


static func _pts(list: Array, L: float, W: float, at: Vector2, rot: float, grow := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var mid := Vector2(0.6 * L, 0.0)
	for p in list:
		var q := Vector2(p.x * L, p.y * W)
		q = mid + (q - mid) * (1.0 + grow)
		out.append(at + q.rotated(rot))
	return out


## Draws the ram on `ci` for a van `L` long and `W` wide, centred on `at` and turned `rot` (its front is +x).
## `heat` 0..1: how hot it glows (a planned route is about to spend it). `t`: time, for the glint. `a`: alpha.
static func draw(ci: CanvasItem, L: float, W: float, t: float, heat := 0.0, at := Vector2.ZERO, rot := 0.0, a := 1.0) -> void:
	if a <= 0.01:
		return
	# The struts back to the van.
	for sy in [-0.32, 0.32]:
		var p0 := at + Vector2(0.3 * L, sy * W).rotated(rot)
		var p1 := at + Vector2(0.48 * L, sy * W).rotated(rot)
		ci.draw_line(p0, p1, Color(INK, a), W * 0.16, true)
		ci.draw_line(p0, p1, Color(STEEL_DARK, a), W * 0.09, true)
	var shape := OUTER + INNER
	ci.draw_colored_polygon(_pts(shape, L, W, at, rot, 0.14), Color(INK, 0.9 * a))
	var body := STEEL.lerp(HOT, heat * 0.75)
	ci.draw_colored_polygon(_pts(shape, L, W, at, rot), Color(body, a))
	# The top edge catches the light; the nose is hazard yellow.
	var edge := _pts([OUTER[0], OUTER[1], INNER[1], INNER[2]], L, W, at, rot)
	ci.draw_colored_polygon(edge, Color(STEEL_LIGHT.lerp(HOT.lightened(0.3), heat), 0.55 * a))
	var nose := _pts([Vector2(0.82, -0.26), OUTER[1], Vector2(0.82, 0.26), Vector2(0.74, 0.0)], L, W, at, rot)
	ci.draw_colored_polygon(nose, Color(NOSE.lerp(HOT, heat), a))
	# Rivets.
	# Teeth along the front edges: it smashes.
	for side in [-1.0, 1.0]:
		for k in 3:
			var u := 0.2 + 0.25 * k
			var p := OUTER[1].lerp(Vector2(OUTER[0].x, side * absf(OUTER[0].y)), u)
			var n := Vector2(1.0, side * 0.72).normalized()
			var tip := at + (Vector2(p.x * L, p.y * W) + n * W * 0.2).rotated(rot)
			var b0 := at + Vector2((p.x - 0.05) * L, (p.y - side * 0.06) * W).rotated(rot)
			var b1 := at + Vector2((p.x + 0.05) * L, (p.y + side * 0.06) * W).rotated(rot)
			ci.draw_colored_polygon(PackedVector2Array([b0, tip, b1]), Color(INK, 0.9 * a))
			ci.draw_colored_polygon(PackedVector2Array([b0.lerp(b1, 0.15), b0.lerp(tip, 0.75).lerp(b1.lerp(tip, 0.75), 0.5), b1.lerp(b0, 0.15)]), Color(STEEL_LIGHT, a))
	for p in [Vector2(0.42, -0.72), Vector2(0.6, -0.38), Vector2(0.6, 0.38), Vector2(0.42, 0.72)]:
		var c := at + Vector2(p.x * L, p.y * W).rotated(rot)
		ci.draw_circle(c, W * 0.06, Color(INK, 0.8 * a))
		ci.draw_circle(c - Vector2(W * 0.012, W * 0.012), W * 0.032, Color(STEEL_LIGHT, a))
	# A glint sweeping along the plate every couple of seconds.
	var g := fmod(t * 0.55, 1.0)
	if g < 0.35 and heat < 0.5:
		var u := g / 0.35
		var y := lerpf(-0.85, 0.85, u)
		var c := at + Vector2((0.36 + 0.55 * (1.0 - absf(y) / 0.98)) * L, y * W).rotated(rot)
		ci.draw_circle(c, W * 0.09, Color(1, 1, 1, 0.55 * sin(PI * u) * a))
	if heat > 0.0:
		ci.draw_circle(at + Vector2(0.62 * L, 0.0).rotated(rot), W * (0.5 + 0.15 * sin(t * 30.0)), Color(HOT, 0.18 * heat * a))
