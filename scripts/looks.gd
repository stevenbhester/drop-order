class_name Looks
extends RefCounted
## The cosmetics that restyle the game rather than the van: what packages are shaped like, how the
## buildings are built, the package queue's container, the road surface and the controls' colours. Each is
## a Cosmetics kind with a free default; the rest unlock late (with stars, or from bosses). Progress.wear()
## sets them and calls apply(); everything that draws them reads these.
##   package   "pkg_box" (cardboard), "pkg_hatbox", "pkg_crate", "pkg_capsule"
##   building  "bld_classic", "bld_gingerbread", "bld_castle"
##   queue     "q_chute", "q_conveyor", "q_neon", "q_aquarium"
##   road      "road_asphalt", "road_cobbles", "road_neon"
##   controls  "ui_classic", "ui_midnight", "ui_bubblegum", "ui_mint", and the live ones (LIVE_SKINS: a little
##             animation on the button's face, draw_skin): "ui_hazard", "ui_lava", "ui_neon", "ui_starfield"

const DEFAULTS := {"package": "pkg_box", "building": "bld_classic", "queue": "q_chute", "road": "road_asphalt", "controls": "ui_classic"}
const KINDS := ["package", "building", "queue", "road", "controls"]

static var pkg := "pkg_box"
static var building := "bld_classic"
static var queue := "q_chute"
static var road := "road_asphalt"
static var controls := "ui_classic"


## Takes what's being worn from Progress.
static func apply(p: Node) -> void:
	pkg = str(p.get("look_package"))
	building = str(p.get("look_building"))
	queue = str(p.get("look_queue"))
	road = str(p.get("look_road"))
	controls = str(p.get("look_controls"))


static func is_look(kind: String) -> bool:
	return kind in KINDS


# ---------------------------------------------------------------- controls

## A plain button's colours under the worn control scheme (null colour: the palette's usual).
static func button_bg() -> Color:
	match controls:
		"ui_midnight": return Color("2b2d42")
		"ui_bubblegum": return Color("ffd1e8")
		"ui_mint": return Color("c9f2e3")
		"ui_hazard": return Color("ffc93c")
		"ui_lava": return Color("4a1f6b")
		"ui_neon": return Color("1a1530")
		"ui_starfield": return Color("141a3a")
	return Color(0, 0, 0, 0)


static func button_fg() -> Color:
	match controls:
		"ui_midnight": return Color("e9ecff")
		"ui_bubblegum": return Color("8a1f5c")
		"ui_mint": return Color("1f5f4a")
		"ui_hazard": return Color("2b2320")
		"ui_lava": return Color("ffe3b0")
		"ui_neon": return Color("ff7ae0")
		"ui_starfield": return Color("e9ecff")
	return Color(0, 0, 0, 0)


static func button_dim() -> Color:
	var b := button_bg()
	return b.lerp(Color(0.5, 0.5, 0.5), 0.45) if b.a > 0.0 else b


## Control schemes whose buttons move a little (JuicyButton redraws them a few times a second).
const LIVE_SKINS := ["ui_hazard", "ui_lava", "ui_neon", "ui_starfield"]

static var _neon_box: StyleBoxFlat


static func skin_live() -> bool:
	return controls in LIVE_SKINS


## The worn scheme's life, over a button's face `r` (its rounded top, above the lip; corners `rad`): hazard
## stripes crawling along its edges, lava-lamp blobs rising and sinking, a neon tube that buzzes now and then,
## stars drifting with the odd shooting star. `dim`: faded (a dimmed button). `seed` sets each button apart.
## Everything stays inside the face (nothing is clipped), and the middle is left clear for the label.
static func draw_skin(ci: CanvasItem, r: Rect2, rad: float, t: float, dim := false, seed := 0.0) -> void:
	var fa := 0.45 if dim else 1.0
	var h := r.size.y
	match controls:
		"ui_hazard":
			# A band of black stripes along the top and the bottom, crawling sideways like a warning sign.
			var bh := clampf(h * 0.13, 3.0, 14.0)
			var x0 := r.position.x + rad * 0.85
			var x1 := r.end.x - rad * 0.85
			var per := bh * 2.4
			var off := fmod(t * per * 0.5, per)
			for band in 2:
				var y0 := r.position.y + bh * 0.5 if band == 0 else r.end.y - bh * 1.5
				var y1 := y0 + bh
				var x := x0 - per + off
				while x < x1:
					var poly := PackedVector2Array([Vector2(clampf(x, x0, x1), y0), Vector2(clampf(x + per * 0.5, x0, x1), y0),
						Vector2(clampf(x + per * 0.5 - bh, x0, x1), y1), Vector2(clampf(x - bh, x0, x1), y1)])
					if absf(poly[1].x - poly[0].x) + absf(poly[2].x - poly[3].x) > 1.0:
						ci.draw_colored_polygon(poly, Color(0.17, 0.14, 0.12, 0.85 * fa))
					x += per
		"ui_lava":
			# A warm glow along the bottom and three blobs rising and sinking, swelling as they go.
			DrawUtil.rrect(ci, Rect2(r.position.x, r.end.y - h * 0.34, r.size.x, h * 0.34), Color(1.0, 0.45, 0.2, 0.18 * fa), rad)
			for q in 3:
				var br := minf(minf(h * (0.15 + 0.04 * sin(t * 0.9 + q * 2.0)), rad * 0.9), r.size.x * 0.12)
				var u := fmod(t * (0.09 + 0.03 * q) + q * 0.37 + seed, 1.0)
				var y := lerpf(r.end.y - br - 2.0, r.position.y + br + 2.0, 0.5 - 0.5 * cos(u * TAU))
				var xu := fmod(q * 0.38 + 0.15 + seed * 0.3, 1.0) + 0.04 * sin(t * 0.6 + q)
				var x := lerpf(r.position.x + rad, r.end.x - rad, clampf(xu, 0.0, 1.0))
				ci.draw_circle(Vector2(x, y), br, Color(1.0, 0.48, 0.24, 0.55 * fa))
				ci.draw_circle(Vector2(x - br * 0.25, y - br * 0.25), br * 0.45, Color(1.0, 0.72, 0.42, 0.5 * fa))
		"ui_neon":
			# A neon tube round the edge: steady, but now and then it buzzes and stutters.
			var on := 1.0
			var u := fmod(t * 0.21 + seed, 1.0)
			if u < 0.05:
				on = 0.25 + 0.75 * float(int(t * 28.0) % 2)
			if _neon_box == null:
				_neon_box = StyleBoxFlat.new()
				_neon_box.draw_center = false
				_neon_box.anti_aliasing = true
			var ins := clampf(h * 0.1, 3.0, 8.0)
			for k in 2:
				_neon_box.set_border_width_all(int(ins * 0.9) if k == 0 else maxi(2, int(ins * 0.32)))
				_neon_box.border_color = Color(0.0, 0.9, 1.0, 0.28 * on * fa) if k == 0 else Color(0.75, 0.98, 1.0, 0.95 * on * fa)
				_neon_box.set_corner_radius_all(maxi(2, int(rad - ins)))
				ci.draw_style_box(_neon_box, r.grow(-ins + (ins * 0.3 if k == 0 else 0.0)))
		"ui_starfield":
			# Stars drifting slowly past, twinkling; now and then a shooting star.
			var ax := r.position.x + rad * 0.6
			var aw := r.size.x - rad * 1.2
			var ay := r.position.y + h * 0.12
			var ah := h * 0.76
			for q in 9:
				var fx := fmod(q * 0.618 + 0.1 + seed - t * 0.015 * (1.0 + 0.5 * (q % 3)), 1.0)
				if fx < 0.0:
					fx += 1.0
				var p := Vector2(ax + aw * fx, ay + ah * fmod(q * 0.377 + 0.13, 1.0))
				var tw := 0.5 + 0.5 * sin(t * (1.5 + 0.3 * q) + q * 1.3 + seed * 7.0)
				var sz := maxf(1.0, h * 0.022 * (0.6 + 0.8 * tw)) * (1.6 if q % 4 == 0 else 1.0)
				ci.draw_circle(p, sz, Color(1, 1, 1, (0.35 + 0.55 * tw) * fa))
				if q % 4 == 0 and tw > 0.6:
					ci.draw_line(p - Vector2(sz * 2.5, 0), p + Vector2(sz * 2.5, 0), Color(1, 1, 1, 0.5 * tw * fa), 1.0)
					ci.draw_line(p - Vector2(0, sz * 2.5), p + Vector2(0, sz * 2.5), Color(1, 1, 1, 0.5 * tw * fa), 1.0)
			var su := fmod(t * 0.17 + seed * 3.0, 1.0)
			if su < 0.14:
				var v := su / 0.14
				var a := Vector2(ax + aw * 0.15, ay + ah * 0.15)
				var b := Vector2(ax + aw * 0.85, ay + ah * 0.55)
				var head := a.lerp(b, v)
				ci.draw_line(a.lerp(b, maxf(0.0, v - 0.25)), head, Color(0.85, 0.9, 1.0, 0.7 * (1.0 - v) * fa), maxf(1.0, h * 0.025), true)
				ci.draw_circle(head, maxf(1.0, h * 0.03), Color(1, 1, 1, (1.0 - v) * fa))


# ---------------------------------------------------------------- road

## [curb, surface, lane marks] for the worn road.
static func road_colors() -> Array:
	match road:
		"road_cobbles": return [Color("5e574e"), Color("8d8478"), Color(1, 1, 1, 0.0)]
		"road_neon": return [Color("00e5ff"), Color("1d1b33"), Color("ff4fd8")]
	return [Palette.ROAD_EDGE, Palette.ROAD, Palette.ROAD_MARK]


## The surface's texture on one road tile (cobbles), centred on `c`, `s` across.
static func road_detail(ci: CanvasItem, c: Vector2, s: float, seed: int) -> void:
	if road != "road_cobbles":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for gy in 3:
		for gx in 3:
			var p := c + (Vector2(gx - 1, gy - 1) + Vector2(rng.randf_range(-0.12, 0.12) + (0.15 if gy % 2 == 1 else 0.0), rng.randf_range(-0.1, 0.1))) * s * 0.26
			var sh := rng.randf_range(0.0, 0.12)
			ci.draw_set_transform(p, rng.randf_range(-0.3, 0.3), Vector2(1.0, 0.75))
			ci.draw_circle(Vector2(0, s * 0.012), s * 0.1, Color("5e574e"))
			ci.draw_circle(Vector2.ZERO, s * 0.1, Color("a39a8c").darkened(sh))
			ci.draw_circle(Vector2(-s * 0.03, -s * 0.03), s * 0.035, Color(1, 1, 1, 0.18))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- previews

## A look's picture for the garage and the unlock card: centred on `c`, about `s` across.
static func draw_preview(ci: CanvasItem, id: String, c: Vector2, s: float, t: float) -> void:
	var kind := Cosmetics.kind_of(id)
	var keep: Variant = null
	match kind:
		"package":
			keep = pkg
			pkg = id
			var cols := ["red", "blue", "yellow"]
			for k in 3:
				var p := c + Vector2((k - 1) * s * 0.3, sin(t * 2.0 + k) * s * 0.03)
				DrawUtil.package(ci, p, s * 0.26, Palette.pkg(cols[k]))
			pkg = keep
		"queue":
			keep = queue
			queue = id
			queue_strip(ci, Rect2(c - Vector2(s * 0.45, s * 0.14), Vector2(s * 0.9, s * 0.28)), t)
			var cols := ["green", "yellow", "blue"]
			for k in 3:
				DrawUtil.package(ci, c + Vector2((k - 1) * s * 0.27, 0), s * 0.2, Palette.pkg(cols[k]))
			queue = keep
		"road":
			keep = road
			road = id
			var rc: Array = road_colors()
			var r := Rect2(c - Vector2(s * 0.45, s * 0.17), Vector2(s * 0.9, s * 0.34))
			DrawUtil.rrect(ci, Rect2(r.position + Vector2(0, s * 0.02), r.size), rc[0], s * 0.1)
			DrawUtil.rrect(ci, r, rc[1], s * 0.1)
			for k in 3:
				road_detail(ci, c + Vector2((k - 1) * s * 0.3, 0), s * 0.32, k * 7 + 3)
			if rc[2].a > 0.0:
				ci.draw_dashed_line(c - Vector2(s * 0.4, 0), c + Vector2(s * 0.4, 0), rc[2], s * 0.025, s * 0.07, true, true)
			road = keep
		"controls":
			keep = controls
			controls = id
			var b := button_bg()
			var f := button_fg()
			if b.a <= 0.0:
				b = Palette.SURFACE
				f = Palette.TEXT
			for k in 2:
				var r := Rect2(c + Vector2(-s * 0.42 + k * s * 0.46, -s * 0.13), Vector2(s * 0.38, s * 0.26))
				DrawUtil.rrect(ci, Rect2(r.position + Vector2(0, s * 0.03), r.size), b.darkened(0.25), s * 0.07)
				DrawUtil.rrect(ci, r, b, s * 0.07)
				if skin_live():
					draw_skin(ci, r, s * 0.07, t, false, k * 0.31)
				Icons.draw(ci, "bulb" if k == 0 else "undo", r.get_center(), s * 0.14, f)
			controls = keep


## Buildings can't be drawn onto another canvas, so their preview is a node: two houses in theme `id`
## (centred on the origin, about `s` across). The garage tile and the unlock card add it as a child.
static func building_preview(id: String, s: float) -> Node2D:
	var n := Node2D.new()
	for k in 2:
		var h := House.new()
		h.theme = id
		h.size = s * 0.6
		h.color = Palette.pkg(["red", "blue"][k])
		h.position = Vector2((k - 0.5) * s * 0.46, s * 0.22 + k * s * 0.04)
		n.add_child(h)
	return n


## The package queue's body under the worn skin, as a plain strip in `r` (previews; StackView draws the
## real one along its own axis with skin_tube()).
static func queue_strip(ci: CanvasItem, r: Rect2, t: float) -> void:
	skin_tube(ci, r, r.size.y, maxf(2.0, r.size.y * 0.06), Vector2(1, 0), fmod(t, 1.0))


## Draws the queue's tube in rect `r` (`tube` across, `lw` line width) for the conveyor and neon skins, `back`
## the direction toward the back of the queue, `roll` how far the belt has moved (0..1 of a place).
static func skin_tube(ci: CanvasItem, r: Rect2, tube: float, lw: float, back: Vector2, roll: float) -> void:
	match queue:
		"q_conveyor":
			DrawUtil.rrect(ci, r.grow(lw * 1.6), Color("2b2f38"), tube * 0.22 + lw)
			DrawUtil.rrect(ci, r, Color("3d434f"), tube * 0.2)
			# Slats across the belt, sliding toward the mouth; yellow roller caps along both edges.
			var horiz := absf(back.x) > 0.5
			var along := r.size.x if horiz else r.size.y
			var width := r.size.y if horiz else r.size.x
			var start := Vector2(r.position.x if back.x > 0.0 else r.end.x, r.position.y) if horiz else Vector2(r.position.x, r.position.y if back.y > 0.0 else r.end.y)
			var across := Vector2(0, 1) if horiz else Vector2(1, 0)
			var step := tube * 0.45
			for k in int(along / step) + 2:
				var d := (k + 1.0 - roll) * step
				if d < lw or d > along - lw:
					continue
				var p := start + back * d
				ci.draw_line(p + across * lw, p + across * (width - lw), Color("566074"), lw * 1.3)
			for k in int(along / (tube * 0.9)) + 1:
				var p := start + back * (k * tube * 0.9 + tube * 0.35)
				if (p - start).length() > along:
					continue
				ci.draw_circle(p, lw * 1.5, Color("ffc53d"))
				ci.draw_circle(p + across * width, lw * 1.5, Color("ffc53d"))
		"q_aquarium":
			# A glass tank of water: two little fish swimming up and down it, bubbles rising.
			var t := Time.get_ticks_msec() / 1000.0
			DrawUtil.rrect(ci, r.grow(lw * 1.6), Color(0.86, 0.95, 1.0, 0.95), tube * 0.28 + lw)
			DrawUtil.rrect(ci, r, Color("2f86d0"), tube * 0.26)
			DrawUtil.rrect(ci, r.grow(-lw * 1.2), Color("3f9fe0"), tube * 0.22)
			var horiz := r.size.x >= r.size.y
			var along := r.size.x if horiz else r.size.y
			var axis := Vector2(1, 0) if horiz else Vector2(0, 1)
			var across := Vector2(0, 1) if horiz else Vector2(1, 0)
			var o := r.position
			var width := r.size.y if horiz else r.size.x
			var fs := maxf(2.0, width * 0.15)
			for q in 2:
				var u := fmod(t * (0.05 + 0.02 * q) * 300.0 / maxf(along, 60.0) + q * 0.5, 2.0)
				var go := 1.0 if u < 1.0 else -1.0
				var d := (u if u < 1.0 else 2.0 - u)
				d = 0.5 - 0.5 * cos(d * PI)
				var p := o + axis * lerpf(fs * 2.0, along - fs * 2.0, d) + across * width * (0.35 + 0.3 * q + 0.06 * sin(t * 1.3 + q))
				var fwd := axis * go
				var wag := across * fs * 0.45 * sin(t * 9.0 + q * 2.0)
				var col := Color("ff9a3c") if q == 0 else Color("ffd84d")
				ci.draw_colored_polygon(PackedVector2Array([p - fwd * fs * 0.7, p - fwd * fs * 1.5 + across * fs * 0.6 + wag, p - fwd * fs * 1.5 - across * fs * 0.6 + wag]), col.darkened(0.15))
				ci.draw_circle(p, fs * 0.62, col)
				ci.draw_circle(p + fwd * fs * 0.45, fs * 0.42, col)
				ci.draw_circle(p + fwd * fs * 0.55 - across * fs * 0.12, fs * 0.13, Color("1a1418"))
			for q in 4:
				var u := fmod(t * 0.35 + q * 0.27, 1.0)
				var bp: Vector2
				if horiz:
					bp = o + axis * along * fmod(q * 0.31 + 0.12, 1.0) + across * width * (0.9 - 0.8 * u) + axis * sin(t * 3.0 + q) * width * 0.04
				else:
					bp = o + across * width * fmod(q * 0.31 + 0.2, 0.8) + axis * along * (fmod(q * 0.29 + 0.3, 0.7) + 0.25 - 0.2 * u)
				ci.draw_arc(bp, maxf(1.5, width * 0.05), 0, TAU, 8, Color(1, 1, 1, 0.7 * sin(PI * u)), maxf(1.0, lw * 0.5), true)
		"q_neon":
			var t := Time.get_ticks_msec() / 1000.0
			var glow := 0.6 + 0.4 * sin(t * 2.4)
			DrawUtil.rrect(ci, r.grow(lw * 4.0), Color(1.0, 0.3, 0.85, 0.12 * glow), tube * 0.3 + lw * 4.0)
			DrawUtil.rrect(ci, r.grow(lw * 1.6), Color(0.0, 0.9, 1.0, 0.9), tube * 0.28 + lw)
			DrawUtil.rrect(ci, r, Color(0.1, 0.08, 0.2, 0.85), tube * 0.28)
			DrawUtil.rrect(ci, r.grow(-lw * 1.2), Color(1.0, 0.3, 0.85, 0.35 * glow), tube * 0.24)
			DrawUtil.rrect(ci, r.grow(-lw * 2.2), Color(0.1, 0.08, 0.2, 0.9), tube * 0.22)
