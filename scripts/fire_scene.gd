class_name FireScene
extends Node2D
## The streak fire's pictures: the fire at its eight sizes, the twenty little scenes ("props") its upgrades
## put in the world, and the mood of the air over them (FireWorld has the rules and the words).
##
## As a node it's the whole evolving scene: set `world`, `area`, `bands` and `mode`, then refresh(). The
## static helpers draw one fire, one prop or one sky anywhere (cards, thumbnails).
##
## How it's drawn: everything except the flames (AnimeFire's) is a four-point draw_primitive on one small
## atlas texture (a hard disc and a soft glow; a flat colour is the middle of the disc). They all batch
## together, so a full scene is a few dozen draw calls instead of a thousand, and there's no polygon to be
## invalid. The scratch arrays are reused, so drawing allocates nothing.

# ------------------------------------------------------------------------------------------------ colours

const INK := Color("3b3346")
const WOOD := Color("9a6a42")
const WOOD_D := Color("6f4a30")
const WOOD_L := Color("c08a58")
const CHAR := Color("3a3136")
const STONE := Color("b9b2a8")
const STONE_D := Color("8f887f")
const STONE_L := Color("d6d0c6")
const ASH := Color("a39d98")
const ASH_L := Color("c4bfb9")
const CREAM := Color("fff6e4")
const WHITE := Color("ffffff")
const PANTS := Color("4a4f6a")
const MOUTH := Color("7a3340")
const GOLD := Color("ffc53d")
const GOLD_D := Color("e0941a")
const RED := Color("e8503f")
const LEAF := Color("5fae5b")
const LEAF_D := Color("4a8f4c")
const WATER := Color("6ec3dc")
const WATER_L := Color("a6e0ee")
const SKINS := [Color("f6cfa6"), Color("e9b184"), Color("c08a5c"), Color("8f5b3c")]
const HAIRS := [Color("4a3328"), Color("2e2a33"), Color("c9853a"), Color("ecc766"), Color("8f4a2e"), Color("d9d4cc")]
const SHIRTS := [Color("ff7a59"), Color("4d8dff"), Color("2fbf71"), Color("ffc53d"), Color("a26bf5"), Color("ff9fb2"), Color("38b6c4")]
## A marsh light's flame (AnimeFire's layers, in green), and a lava one.
const PAL_WISP := [Color("1fa37a"), Color("5fe8a0"), Color("d6ffd0"), Color("ffffff")]
const SHADOW := Color(0.1, 0.06, 0.12, 0.16)

## How tall, and how wide, the fire stands at each tier, in campfire footprints.
const HEIGHTS := [0.85, 0.85, 1.3, 2.05, 2.45, 2.95, 3.45, 3.55]
const WIDTHS := [1.25, 1.25, 1.35, 1.8, 2.5, 2.5, 2.5, 2.7]

# ---------------------------------------------------------------------------------------------- the pen

const _CELL := 256
const _PAD := 128.0 / 126.0

static var _ci: CanvasItem
static var _o := Vector2.ZERO
static var _s := 1.0
static var _f := 1.0
static var _t := 0.0
static var _night := false
## Emissive: what's drawn while this is set keeps its colour at night (flames, lamps, lit windows).
static var _e := false
static var _atlas: ImageTexture
static var _q4 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _c1 := PackedColorArray([Color.WHITE])
static var _c4 := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
static var _uv_solid := PackedVector2Array([Vector2(0.25, 0.5), Vector2(0.25, 0.5), Vector2(0.25, 0.5), Vector2(0.25, 0.5)])
static var _uv_disc := PackedVector2Array([Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1)])
static var _uv_top := PackedVector2Array([Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 0.5), Vector2(0, 0.5)])
static var _uv_bot := PackedVector2Array([Vector2(0, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 1), Vector2(0, 1)])
static var _uv_glow := PackedVector2Array([Vector2(0.5, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0.5, 1)])


## The atlas: a white disc (hard, one pixel of soft edge) and a soft round glow, side by side.
static func _make_atlas() -> void:
	var n := _CELL
	var img := Image.create(n * 2, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var c := n * 0.5
	var rad := c - 2.0
	for y in n:
		var dy := y + 0.5 - c
		var hw2 := rad * rad - dy * dy
		if hw2 <= 0.0:
			continue
		var hw := sqrt(hw2)
		var x0 := c - hw
		var x1 := c + hw
		var ix0 := int(ceil(x0))
		var ix1 := int(floor(x1))
		if ix1 > ix0:
			img.fill_rect(Rect2i(ix0, y, ix1 - ix0, 1), Color.WHITE)
		if ix0 - 1 >= 0:
			img.set_pixel(ix0 - 1, y, Color(1, 1, 1, clampf(ix0 - x0, 0.0, 1.0)))
		if ix1 < n:
			img.set_pixel(ix1, y, Color(1, 1, 1, clampf(x1 - ix1, 0.0, 1.0)))
	var m := 64
	var glow := Image.create(m, m, false, Image.FORMAT_RGBA8)
	for y in m:
		for x in m:
			var dd := Vector2(x + 0.5 - m * 0.5, y + 0.5 - m * 0.5).length() / (m * 0.5 - 1.0)
			var a := 0.0 if dd >= 1.0 else pow(1.0 - dd * dd, 2.0)
			glow.set_pixel(x, y, Color(1, 1, 1, a))
	glow.resize(n, n, Image.INTERPOLATE_CUBIC)
	img.blit_rect(glow, Rect2i(0, 0, n, n), Vector2i(n, 0))
	img.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(img)


static func _begin(ci: CanvasItem, base: Vector2, s: float, t: float, flip := false) -> void:
	_ci = ci
	_o = base
	_s = s
	_f = -1.0 if flip else 1.0
	_t = t
	_night = Palette.night
	_e = false
	if _atlas == null:
		_make_atlas()


## A number from 0 to 1 that's always the same for the same two numbers.
static func _h(a: float, b: float) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


static func _pt(x: float, y: float) -> Vector2:
	return Vector2(_o.x + x * _s * _f, _o.y + y * _s)


static func _put(col: Color, uv: PackedVector2Array) -> void:
	if _night and not _e:
		col = Color(col.r * 0.5 + 0.03, col.g * 0.52 + 0.05, col.b * 0.62 + 0.13, col.a)
	_c1[0] = col
	_ci.draw_primitive(_q4, _c1, uv, _atlas)


## A disc.
static func d(x: float, y: float, rad: float, col: Color) -> void:
	var cx := _o.x + x * _s * _f
	var cy := _o.y + y * _s
	var k := rad * _s * _PAD
	_q4[0] = Vector2(cx - k, cy - k)
	_q4[1] = Vector2(cx + k, cy - k)
	_q4[2] = Vector2(cx + k, cy + k)
	_q4[3] = Vector2(cx - k, cy + k)
	_put(col, _uv_disc)


## An oval.
static func o(x: float, y: float, rx: float, ry: float, col: Color) -> void:
	var cx := _o.x + x * _s * _f
	var cy := _o.y + y * _s
	var kx := rx * _s * _PAD
	var ky := ry * _s * _PAD
	_q4[0] = Vector2(cx - kx, cy - ky)
	_q4[1] = Vector2(cx + kx, cy - ky)
	_q4[2] = Vector2(cx + kx, cy + ky)
	_q4[3] = Vector2(cx - kx, cy + ky)
	_put(col, _uv_disc)


## An oval turned by `ang`.
static func orot(x: float, y: float, rx: float, ry: float, ang: float, col: Color) -> void:
	var c := Vector2(_o.x + x * _s * _f, _o.y + y * _s)
	var ax := Vector2(cos(ang) * _f, sin(ang)) * (rx * _s * _PAD)
	var ay := Vector2(-sin(ang) * _f, cos(ang)) * (ry * _s * _PAD)
	_q4[0] = c - ax - ay
	_q4[1] = c + ax - ay
	_q4[2] = c + ax + ay
	_q4[3] = c - ax + ay
	_put(col, _uv_disc)


## A dome: the top half of an oval, its flat side along y.
static func hd(x: float, y: float, rx: float, ry: float, col: Color) -> void:
	var cx := _o.x + x * _s * _f
	var cy := _o.y + y * _s
	var kx := rx * _s * _PAD
	var ky := ry * _s * _PAD
	_q4[0] = Vector2(cx - kx, cy - ky)
	_q4[1] = Vector2(cx + kx, cy - ky)
	_q4[2] = Vector2(cx + kx, cy)
	_q4[3] = Vector2(cx - kx, cy)
	_put(col, _uv_top)


## A bowl: the bottom half of an oval, its flat side along y.
static func bw(x: float, y: float, rx: float, ry: float, col: Color) -> void:
	var cx := _o.x + x * _s * _f
	var cy := _o.y + y * _s
	var kx := rx * _s * _PAD
	var ky := ry * _s * _PAD
	_q4[0] = Vector2(cx - kx, cy)
	_q4[1] = Vector2(cx + kx, cy)
	_q4[2] = Vector2(cx + kx, cy + ky)
	_q4[3] = Vector2(cx - kx, cy + ky)
	_put(col, _uv_bot)


## A half oval turned by `ang` (0: a dome), its flat side through (x, y).
static func hdr(x: float, y: float, rx: float, ry: float, ang: float, col: Color) -> void:
	var c := Vector2(_o.x + x * _s * _f, _o.y + y * _s)
	var ax := Vector2(cos(ang) * _f, sin(ang)) * (rx * _s * _PAD)
	var ay := Vector2(-sin(ang) * _f, cos(ang)) * (ry * _s * _PAD)
	_q4[0] = c - ax - ay
	_q4[1] = c + ax - ay
	_q4[2] = c + ax
	_q4[3] = c - ax
	_put(col, _uv_top)


## A box from its top left corner.
static func r(x: float, y: float, w: float, h: float, col: Color) -> void:
	var x0 := _o.x + x * _s * _f
	var x1 := _o.x + (x + w) * _s * _f
	var y0 := _o.y + y * _s
	var y1 := _o.y + (y + h) * _s
	_q4[0] = Vector2(x0, y0)
	_q4[1] = Vector2(x1, y0)
	_q4[2] = Vector2(x1, y1)
	_q4[3] = Vector2(x0, y1)
	_put(col, _uv_solid)


## Any four-cornered shape (corners in order round it).
static func q(ax: float, ay: float, bx: float, by: float, cx: float, cy: float, dx: float, dy: float, col: Color) -> void:
	_q4[0] = Vector2(_o.x + ax * _s * _f, _o.y + ay * _s)
	_q4[1] = Vector2(_o.x + bx * _s * _f, _o.y + by * _s)
	_q4[2] = Vector2(_o.x + cx * _s * _f, _o.y + cy * _s)
	_q4[3] = Vector2(_o.x + dx * _s * _f, _o.y + dy * _s)
	_put(col, _uv_solid)


## A triangle.
static func t3(ax: float, ay: float, bx: float, by: float, cx: float, cy: float, col: Color) -> void:
	_q4[0] = Vector2(_o.x + ax * _s * _f, _o.y + ay * _s)
	_q4[1] = Vector2(_o.x + bx * _s * _f, _o.y + by * _s)
	_q4[2] = Vector2(_o.x + cx * _s * _f, _o.y + cy * _s)
	_q4[3] = _q4[2]
	_put(col, _uv_solid)


## A line `w` thick with square ends.
static func l(ax: float, ay: float, bx: float, by: float, w: float, col: Color) -> void:
	var a := Vector2(_o.x + ax * _s * _f, _o.y + ay * _s)
	var b := Vector2(_o.x + bx * _s * _f, _o.y + by * _s)
	var dir := b - a
	var n := dir.length()
	if n < 0.0001:
		return
	var side := Vector2(-dir.y, dir.x) * (w * _s * 0.5 / n)
	_q4[0] = a - side
	_q4[1] = b - side
	_q4[2] = b + side
	_q4[3] = a + side
	_put(col, _uv_solid)


## A line with round ends.
static func lr(ax: float, ay: float, bx: float, by: float, w: float, col: Color) -> void:
	l(ax, ay, bx, by, w, col)
	d(ax, ay, w * 0.5, col)
	d(bx, by, w * 0.5, col)


## A line that tapers from `w0` at its start to `w1` at its end.
static func lt(ax: float, ay: float, bx: float, by: float, w0: float, w1: float, col: Color) -> void:
	var a := Vector2(_o.x + ax * _s * _f, _o.y + ay * _s)
	var b := Vector2(_o.x + bx * _s * _f, _o.y + by * _s)
	var dir := b - a
	var n := dir.length()
	if n < 0.0001:
		return
	var side := Vector2(-dir.y, dir.x) * (_s * 0.5 / n)
	_q4[0] = a - side * w0
	_q4[1] = b - side * w1
	_q4[2] = b + side * w1
	_q4[3] = a + side * w0
	_put(col, _uv_solid)


## Part of an oval's outline, from angle a0 to a1 (0 is to the right, a quarter turn is down), `w` thick.
static func arc(x: float, y: float, rx: float, ry: float, a0: float, a1: float, w: float, col: Color, n := 6) -> void:
	var px := x + cos(a0) * rx
	var py := y + sin(a0) * ry
	d(px, py, w * 0.5, col)
	for i in range(1, n + 1):
		var a := lerpf(a0, a1, float(i) / n)
		var nx := x + cos(a) * rx
		var ny := y + sin(a) * ry
		l(px, py, nx, ny, w, col)
		d(nx, ny, w * 0.5, col)
		px = nx
		py = ny


## A box with round corners.
static func rr(x: float, y: float, w: float, h: float, rad: float, col: Color) -> void:
	rad = minf(rad, minf(w, h) * 0.5)
	r(x + rad, y, w - rad * 2.0, h, col)
	r(x, y + rad, w, h - rad * 2.0, col)
	d(x + rad, y + rad, rad, col)
	d(x + w - rad, y + rad, rad, col)
	d(x + rad, y + h - rad, rad, col)
	d(x + w - rad, y + h - rad, rad, col)


## A soft round glow (never dimmed by the night).
static func g(x: float, y: float, rad: float, col: Color) -> void:
	var cx := _o.x + x * _s * _f
	var cy := _o.y + y * _s
	var k := rad * _s
	_q4[0] = Vector2(cx - k, cy - k)
	_q4[1] = Vector2(cx + k, cy - k)
	_q4[2] = Vector2(cx + k, cy + k)
	_q4[3] = Vector2(cx - k, cy + k)
	_c1[0] = col
	_ci.draw_primitive(_q4, _c1, _uv_glow, _atlas)


## A soft glow, squashed.
static func go(x: float, y: float, rx: float, ry: float, col: Color) -> void:
	var cx := _o.x + x * _s * _f
	var cy := _o.y + y * _s
	_q4[0] = Vector2(cx - rx * _s, cy - ry * _s)
	_q4[1] = Vector2(cx + rx * _s, cy - ry * _s)
	_q4[2] = Vector2(cx + rx * _s, cy + ry * _s)
	_q4[3] = Vector2(cx - rx * _s, cy + ry * _s)
	_c1[0] = col
	_ci.draw_primitive(_q4, _c1, _uv_glow, _atlas)


## A four-cornered shape with a colour at each corner (never dimmed by the night: the caller picks).
static func gq(ax: float, ay: float, bx: float, by: float, cx: float, cy: float, dx: float, dy: float, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	_q4[0] = Vector2(_o.x + ax * _s * _f, _o.y + ay * _s)
	_q4[1] = Vector2(_o.x + bx * _s * _f, _o.y + by * _s)
	_q4[2] = Vector2(_o.x + cx * _s * _f, _o.y + cy * _s)
	_q4[3] = Vector2(_o.x + dx * _s * _f, _o.y + dy * _s)
	_c4[0] = ca
	_c4[1] = cb
	_c4[2] = cc
	_c4[3] = cd
	_ci.draw_primitive(_q4, _c4, _uv_solid, _atlas)


## A word on a sign, centred on x with its baseline at y, `size` tall (the only lettering there is).
static func tx(x: float, y: float, text: String, size: float, col: Color) -> void:
	var f := UiTheme.font()
	var px := int(size * _s)
	if px < 5:
		return
	if _night and not _e:
		col = Color(col.r * 0.5 + 0.03, col.g * 0.52 + 0.05, col.b * 0.62 + 0.13, col.a)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_ci.draw_string(f, _pt(x, y) - Vector2(w * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


## A four-pointed twinkle.
static func twinkle(x: float, y: float, rad: float, col: Color) -> void:
	var was := _e
	_e = true
	t3(x - rad, y, x + rad, y, x, y - rad * 0.28, col)
	t3(x - rad, y, x + rad, y, x, y + rad * 0.28, col)
	t3(x, y - rad, x, y + rad, x - rad * 0.28, y, col)
	t3(x, y - rad, x, y + rad, x + rad * 0.28, y, col)
	_e = was


## One of AnimeFire's flames standing at (x, y), `w` wide and `h` tall, burning a little slower than the
## van's trail does (this is a fire to sit by).
static func flame(x: float, y: float, w: float, h: float, seed: float, pal: Array, ux := 0.0, uy := -1.0) -> void:
	AnimeFire.draw_flame(_ci, _pt(x, y), w * _s, h * _s, _t * 0.5 + seed * 3.0, seed, pal, Vector2(ux * _f, uy).normalized())


## Sparks climbing from around (x, y): `n` of them, spread `w` wide, rising `rise`.
static func sparks(n: int, x: float, y: float, w: float, rise: float, size: float, col: Color, seed := 0.0) -> void:
	var was := _e
	_e = true
	for i in n:
		var sp := 0.22 + 0.2 * _h(i, seed + 1.0)
		var u := fposmod(_t * sp + _h(i, seed + 2.0), 1.0)
		var px := x + (_h(i, seed + 3.0) - 0.5) * w * (0.4 + u) + sin(u * 7.0 + i * 1.3) * w * 0.08
		var py := y - u * rise * (0.6 + 0.4 * _h(i, seed + 4.0))
		d(px, py, size * (1.0 - u * 0.8), Color(col, (1.0 - u) * 0.95))
	_e = was


## A thread of smoke wandering up from (x, y).
static func smoke_thread(x: float, y: float, rise: float, w: float, col: Color, seed := 0.0, amp := 1.0) -> void:
	var px := x
	var py := y
	for i in range(1, 10):
		var u := i / 9.0
		var nx := x + (sin(u * 5.0 - _t * 0.9 + seed) * 0.07 * u + u * u * 0.06) * amp
		var ny := y - u * rise
		l(px, py, nx, ny, w * (1.0 + u * 1.5), Color(col, col.a * (1.0 - u)))
		px = nx
		py = ny


## Puffs of smoke or steam rolling up from (x, y).
static func puffs(n: int, x: float, y: float, rise: float, size: float, col: Color, seed := 0.0, drift := 0.1) -> void:
	for i in n:
		var u := fposmod(_t * 0.16 + float(i) / n + _h(seed, 5.0), 1.0)
		var px := x + sin(u * 4.0 + i * 2.1 + seed) * drift * u + drift * u * 0.6
		d(px, y - u * rise, size * (0.5 + u * 0.9), Color(col, col.a * sin(PI * minf(u * 1.15, 1.0))))


# ----------------------------------------------------------------------------------------------- people

## A little peg person standing with their feet at (x, y), `h` tall (sitting: about 0.8 of it).
## face: 0 smile, 1 glare, 2 "ooh", 3 plain, 4 blissful, 5 the back of their head, 6 glum.
static func person(x: float, y: float, h: float, shirt: Color, skin: Color, hair: Color, face := 0, look := 0.0, sit := false) -> void:
	var half := h * 0.2
	var top := y - h * (0.36 if sit else 0.56)
	if not sit:
		r(x - half * 0.86, y - h * 0.24, half * 0.76, h * 0.24, PANTS)
		r(x + half * 0.1, y - h * 0.24, half * 0.76, h * 0.24, PANTS)
	elif look != 0.0:
		var fw := signf(look)
		lr(x, y - h * 0.06, x + fw * h * 0.26, y - h * 0.06, h * 0.13, PANTS)
		lr(x + fw * h * 0.26, y - h * 0.06, x + fw * h * 0.28, y + h * 0.14, h * 0.11, PANTS)
	var bot := y if sit else y - h * 0.2
	r(x - half, top, half * 2.0, bot - top, shirt)
	hd(x, top + h * 0.004, half, h * 0.09, shirt)
	head(x, top - h * 0.24, h * 0.2, skin, hair, face, look)


static func head(x: float, y: float, rad: float, skin: Color, hair: Color, face := 0, look := 0.0) -> void:
	d(x, y, rad, skin)
	if face == 5:
		d(x, y - rad * 0.06, rad * 1.02, hair)
		return
	if hair.a > 0.0:
		hd(x, y - rad * 0.22, rad * 1.03, rad * 0.84, hair)
	var ex := rad * 0.42
	var ey := y + rad * 0.12
	var lx := look * rad * 0.25
	if face == 4:
		arc(x - ex + lx, ey + rad * 0.05, rad * 0.17, rad * 0.14, PI * 1.1, PI * 1.9, rad * 0.11, INK, 3)
		arc(x + ex + lx, ey + rad * 0.05, rad * 0.17, rad * 0.14, PI * 1.1, PI * 1.9, rad * 0.11, INK, 3)
		arc(x + lx, ey + rad * 0.22, rad * 0.22, rad * 0.2, PI * 0.15, PI * 0.85, rad * 0.11, INK, 3)
		return
	d(x - ex + lx, ey, rad * 0.15, INK)
	d(x + ex + lx, ey, rad * 0.15, INK)
	match face:
		0:
			arc(x + lx, ey + rad * 0.2, rad * 0.26, rad * 0.24, PI * 0.15, PI * 0.85, rad * 0.11, INK, 3)
		1:
			l(x - ex - rad * 0.3 + lx, ey - rad * 0.46, x - ex + rad * 0.26 + lx, ey - rad * 0.2, rad * 0.15, INK)
			l(x + ex + rad * 0.3 + lx, ey - rad * 0.46, x + ex - rad * 0.26 + lx, ey - rad * 0.2, rad * 0.15, INK)
			l(x - rad * 0.22 + lx, ey + rad * 0.46, x + rad * 0.22 + lx, ey + rad * 0.46, rad * 0.11, INK)
		2:
			o(x + lx, ey + rad * 0.45, rad * 0.17, rad * 0.21, MOUTH)
		6:
			arc(x + lx, ey + rad * 0.62, rad * 0.24, rad * 0.2, PI * 1.15, PI * 1.85, rad * 0.11, INK, 3)


## An arm: a sleeve from the shoulder to a hand.
static func arm(ax: float, ay: float, bx: float, by: float, w: float, sleeve: Color, skin: Color) -> void:
	lr(ax, ay, bx, by, w, sleeve)
	d(bx, by, w * 0.62, skin)


static func shirt_of(seed: float, k: float) -> Color:
	return SHIRTS[int(_h(seed, k) * 6.999) % SHIRTS.size()]


static func skin_of(seed: float, k: float) -> Color:
	return SKINS[int(_h(seed, k + 0.5) * 3.999) % SKINS.size()]


static func hair_of(seed: float, k: float) -> Color:
	return HAIRS[int(_h(seed, k + 0.25) * 5.999) % HAIRS.size()]


# ------------------------------------------------------------------------------------------------- fire

## How tall draw_fire gets at a tier (from its base to the tip of everything).
static func fire_height(s: float, tier: int) -> float:
	return s * float(HEIGHTS[clampi(tier, 0, 7)])


## How wide it gets.
static func fire_width(s: float, tier: int) -> float:
	return s * float(WIDTHS[clampi(tier, 0, 7)])


## The fire at a tier (0..7), standing on `base` (bottom centre). `s` is the width of a tier-2 campfire.
static func draw_fire(ci: CanvasItem, base: Vector2, s: float, tier: int, t: float) -> void:
	_begin(ci, base, s, t)
	match clampi(tier, 0, 7):
		0: _fire_ashes()
		1: _fire_spark()
		2: _fire_camp()
		3: _fire_bonfire()
		4: _fire_blaze()
		5: _fire_inferno()
		6: _fire_storm()
		7: _fire_sun()
	_ci = null


static func _stones(front: bool) -> void:
	for i in 9:
		var a := TAU * i / 9.0 + 0.35
		var sy := sin(a)
		if (sy > 0.0) != front:
			continue
		var x := cos(a) * 0.47
		var y := -0.075 + sy * 0.085
		var k := 0.085 + 0.022 * _h(i, 3.0)
		o(x, y + 0.016, k * 1.05, k * 0.72, STONE_D)
		o(x, y, k, k * 0.7, STONE)
		o(x - k * 0.25, y - k * 0.24, k * 0.45, k * 0.24, STONE_L)


## The warm light a fire throws on the ground and the air (stronger at night).
static func _fire_light(y: float, rad: float, col: Color, k := 1.0) -> void:
	var a := (0.34 if _night else 0.2) * k
	g(0, y, rad, Color(col, a))
	go(0, -0.02, rad * 0.9, rad * 0.16, Color(col, a * 0.9))


static func _log(ax: float, ay: float, bx: float, by: float, w: float, col: Color) -> void:
	lr(ax, ay, bx, by, w, col)
	l(ax, ay - w * 0.2, bx, by - w * 0.2, w * 0.22, col.lightened(0.14))
	d(bx, by, w * 0.36, WOOD_L)
	d(bx, by, w * 0.17, WOOD)


static func _fire_ashes() -> void:
	o(0, 0, 0.62, 0.1, SHADOW)
	_stones(false)
	o(0, -0.045, 0.4, 0.085, Color("5d5753"))
	hd(0, -0.03, 0.3, 0.17, ASH)
	hd(-0.07, -0.07, 0.17, 0.1, ASH_L)
	lr(-0.3, -0.05, -0.04, -0.16, 0.075, CHAR)
	d(-0.3, -0.05, 0.03, ASH)
	lr(0.33, -0.045, 0.09, -0.17, 0.07, CHAR)
	d(0.33, -0.045, 0.028, ASH)
	l(0.02, -0.19, 0.2, -0.42, 0.018, WOOD_D)
	rr(0.17, -0.47, 0.06, 0.06, 0.02, CHAR)
	d(0.06, -0.12, 0.02, Color("6b6560"))
	d(-0.14, -0.1, 0.014, Color("6b6560"))
	_stones(true)
	smoke_thread(-0.03, -0.2, 0.62, 0.016, Color(0.55, 0.53, 0.56, 0.75))


static func _fire_spark() -> void:
	var pal: Array = AnimeFire.TIERS[0]
	o(0, 0, 0.62, 0.1, SHADOW)
	_fire_light(-0.16, 0.42, pal[0], 0.8)
	_stones(false)
	o(0, -0.045, 0.38, 0.08, Color("5d5753"))
	hd(0, -0.03, 0.22, 0.07, ASH)
	l(-0.19, -0.03, 0.02, -0.25, 0.028, WOOD_D)
	l(0.2, -0.03, -0.02, -0.25, 0.028, WOOD)
	flame(0, -0.05, 0.2, 0.36, 1.0, pal)
	l(-0.06, -0.02, 0.05, -0.23, 0.026, WOOD_L)
	l(0.1, -0.02, -0.06, -0.21, 0.024, WOOD_D)
	_stones(true)
	sparks(4, 0, -0.3, 0.2, 0.5, 0.016, pal[1], 1.0)


static func _fire_camp() -> void:
	var pal: Array = AnimeFire.TIERS[0]
	o(0, 0, 0.64, 0.1, SHADOW)
	_fire_light(-0.4, 0.95, pal[0])
	_stones(false)
	o(0, -0.045, 0.38, 0.08, CHAR)
	flame(-0.17, -0.08, 0.3, 0.66, 2.0, pal)
	flame(0.17, -0.08, 0.3, 0.74, 3.0, pal)
	flame(0, -0.06, 0.46, 1.1, 1.0, pal)
	_log(-0.36, -0.045, 0.2, -0.2, 0.09, WOOD_D)
	_log(0.36, -0.045, -0.2, -0.2, 0.09, WOOD)
	_log(-0.12, -0.03, 0.08, -0.1, 0.085, WOOD_D.lightened(0.06))
	flame(0.02, -0.03, 0.22, 0.34, 4.0, [pal[1], pal[2], pal[3]])
	_stones(true)
	sparks(6, 0, -0.6, 0.4, 0.7, 0.02, pal[1], 2.0)


static func _fire_bonfire() -> void:
	var pal: Array = AnimeFire.TIERS[0]
	o(0, 0, 0.9, 0.12, SHADOW)
	o(0, -0.01, 0.74, 0.09, Color(0.2, 0.15, 0.16, 0.5))
	_fire_light(-0.7, 1.6, pal[0])
	flame(-0.34, -0.1, 0.52, 1.25, 2.0, pal)
	flame(0.36, -0.1, 0.52, 1.38, 3.0, pal)
	flame(0, -0.1, 0.74, 1.9, 1.0, pal)
	# A cone of long logs leaning together.
	var feet := [-0.66, -0.42, -0.16, 0.14, 0.42, 0.66]
	for i in feet.size():
		var fx: float = feet[i]
		var col := WOOD_D if i % 2 == 0 else WOOD
		lr(fx, -0.03, -fx * 0.16, -0.78 - 0.04 * (i % 3), 0.085, col)
		l(fx - 0.015, -0.05, -fx * 0.16 - 0.015, -0.78 - 0.04 * (i % 3), 0.02, col.lightened(0.15))
	_log(-0.5, -0.03, 0.3, -0.1, 0.1, WOOD_D)
	_log(0.52, -0.03, -0.2, -0.14, 0.1, WOOD)
	flame(-0.2, -0.08, 0.34, 0.8, 4.0, pal)
	flame(0.24, -0.08, 0.34, 0.7, 5.0, pal)
	flame(0.0, -0.03, 0.3, 0.46, 6.0, [pal[1], pal[2], pal[3]])
	sparks(9, 0, -1.0, 0.7, 1.0, 0.026, pal[1], 3.0)


static func _fire_blaze() -> void:
	var hot: Array = AnimeFire.TIERS[1]
	var pal: Array = AnimeFire.TIERS[0]
	var cx := -0.2
	o(cx, 0, 1.05, 0.13, SHADOW)
	o(cx, -0.01, 0.9, 0.1, Color(0.2, 0.15, 0.16, 0.55))
	_fire_light(-0.9, 2.0, hot[0])
	var xs := [-0.66, 0.66, -0.34, 0.36, 0.0]
	var hs := [1.25, 1.2, 1.85, 1.75, 2.36]
	for i in 5:
		flame(cx + xs[i], -0.08, 0.7 if i < 4 else 0.86, hs[i], 1.0 + i, hot)
	for i in 5:
		var fx := -0.7 + i * 0.35
		_log(cx + fx, -0.03, cx + fx * 0.2 + 0.1, -0.3 - 0.06 * (i % 2), 0.1, CHAR.lightened(0.08 * (i % 2)))
	var xs2 := [-0.5, -0.17, 0.2, 0.52]
	var hs2 := [0.8, 1.05, 0.95, 0.72]
	for i in 4:
		flame(cx + xs2[i], -0.03, 0.42, hs2[i], 7.0 + i, pal)
	sparks(10, cx, -1.2, 1.0, 1.2, 0.03, hot[2], 4.0)
	# The fire brigade has questions.
	var px := 0.98
	o(px, 0, 0.16, 0.03, SHADOW)
	lr(px - 0.1, -0.2, px - 0.28, -0.02, 0.035, Color("d9c27a"))
	arc(px - 0.38, -0.02, 0.1, 0.03, 0.0, PI, 0.035, Color("d9c27a"), 4)
	person(px, 0, 0.44, Color("3b4a6b"), SKINS[1], HAIRS[1], 3, -0.8)
	r(px - 0.088, -0.15, 0.176, 0.03, GOLD)
	hd(px, -0.385, 0.1, 0.085, GOLD)
	r(px - 0.125, -0.392, 0.25, 0.026, GOLD_D)
	arm(px + 0.07, -0.22, px + 0.15, -0.13, 0.05, Color("3b4a6b"), SKINS[1])
	rr(px + 0.09, -0.21, 0.11, 0.14, 0.015, CREAM)
	r(px + 0.12, -0.225, 0.05, 0.025, STONE_D)
	l(px + 0.11, -0.16, px + 0.18, -0.16, 0.012, STONE_D)
	l(px + 0.11, -0.13, px + 0.18, -0.13, 0.012, STONE_D)
	arm(px - 0.07, -0.22, px - 0.15, -0.35, 0.05, Color("3b4a6b"), SKINS[1])
	# A thought with a question mark in it (drawn, not typed).
	var bob := sin(_t * 1.6) * 0.012
	d(px + 0.1, -0.5, 0.02, WHITE)
	d(px + 0.15, -0.56 + bob * 0.5, 0.03, WHITE)
	d(px + 0.22, -0.7 + bob, 0.115, WHITE)
	arc(px + 0.22, -0.735 + bob, 0.04, 0.04, PI * 1.05, PI * 2.45, 0.026, INK, 5)
	l(px + 0.221, -0.7 + bob, px + 0.221, -0.675 + bob, 0.026, INK)
	d(px + 0.221, -0.635 + bob, 0.016, INK)


static func _plane(x: float, y: float, dirx: float, k: float) -> void:
	var was := _f
	_f *= dirx
	var px := x * dirx
	o(px, y, 0.14 * k, 0.04 * k, CREAM)
	t3(px - 0.14 * k, y, px - 0.2 * k, y - 0.09 * k, px - 0.07 * k, y - 0.01 * k, RED)
	q(px - 0.03 * k, y, px + 0.05 * k, y, px - 0.01 * k, y + 0.1 * k, px - 0.07 * k, y + 0.1 * k, RED)
	d(px + 0.07 * k, y - 0.01 * k, 0.018 * k, WATER)
	var spin := sin(_t * 30.0)
	l(px + 0.145 * k, y - 0.05 * k * spin, px + 0.145 * k, y + 0.05 * k * spin, 0.012 * k, INK)
	_f = was


static func _fire_inferno() -> void:
	var hot: Array = AnimeFire.TIERS[1]
	var blue: Array = AnimeFire.TIERS[2]
	o(0, 0, 1.05, 0.13, SHADOW)
	o(0, -0.01, 0.92, 0.1, Color(0.16, 0.11, 0.14, 0.6))
	_fire_light(-1.1, 2.4, hot[0])
	# A little plane circles it: behind the fire on the far half of its round.
	var ang := _t * 0.55
	var ax := cos(ang) * 1.08
	var ay := -2.45 + sin(ang) * 0.17
	var far := sin(ang) < 0.0
	if far:
		for i in 6:
			var ta := ang - 0.16 - i * 0.13
			if sin(ta) < 0.0:
				d(cos(ta) * 1.08, -2.45 + sin(ta) * 0.17, 0.03 - i * 0.003, Color(1, 1, 1, 0.85 - i * 0.12))
		_plane(ax, ay, 1.0 if -sin(ang) > 0.0 else -1.0, 1.7)
	flame(-0.74, -0.08, 0.56, 1.3, 4.0, hot)
	flame(0.76, -0.08, 0.56, 1.2, 5.0, hot)
	flame(-0.42, -0.1, 0.74, 2.1, 2.0, hot)
	flame(0.44, -0.1, 0.74, 2.3, 3.0, hot)
	flame(0, -0.1, 1.0, 2.95, 1.0, hot)
	for i in 5:
		var fx := -0.72 + i * 0.36
		_log(fx, -0.03, fx * 0.2 + 0.08, -0.26 - 0.06 * (i % 2), 0.1, CHAR.lightened(0.06 * (i % 2)))
	# The heart of it has gone blue.
	flame(-0.24, -0.05, 0.36, 0.85, 6.0, blue)
	flame(0.25, -0.05, 0.36, 0.95, 7.0, blue)
	flame(0, -0.04, 0.5, 1.4, 8.0, blue)
	sparks(12, 0, -1.4, 1.1, 1.5, 0.03, hot[2], 5.0)
	if not far:
		for i in 6:
			var ta := ang - 0.16 - i * 0.13
			if sin(ta) >= 0.0:
				d(cos(ta) * 1.08, -2.45 + sin(ta) * 0.17, 0.03 - i * 0.003, Color(1, 1, 1, 0.85 - i * 0.12))
		_plane(ax, ay, 1.0 if -sin(ang) > 0.0 else -1.0, 1.7)


static func _parcel(x: float, y: float, k: float, ang: float) -> void:
	var c := cos(ang) * k
	var sn := sin(ang) * k
	q(x - c + sn, y - sn - c, x + c + sn, y + sn - c, x + c - sn, y + sn + c, x - c - sn, y - sn + c, Color("c99a62"))
	l(x + sn, y - c, x - sn, y + c, k * 0.4, Color("e9d3a8"))


static func _fire_storm() -> void:
	var hot: Array = AnimeFire.TIERS[1]
	var blue: Array = AnimeFire.TIERS[2]
	o(0, 0, 1.0, 0.13, SHADOW)
	o(0, -0.01, 0.86, 0.1, Color(0.16, 0.11, 0.14, 0.6))
	_fire_light(-1.2, 2.5, hot[0])
	# Parcels caught in the updraught, the far ones first.
	for i in 4:
		var pa := _t * (1.5 + 0.2 * i) + i * 1.7
		if sin(pa) < 0.0:
			_parcel(cos(pa) * (0.42 + i * 0.2), -0.6 - i * 0.55 + sin(pa) * 0.07, 0.06, pa * 1.3)
	# The whirl: a funnel of fire, a stack of rings that widens as it climbs and wanders as it turns. Flames
	# lick off its sides, the far side's first.
	var n := 11
	for k in range(1, n, 2):
		var u := float(k) / (n - 1)
		var side := -1.0 if (k / 2) % 2 == 0 else 1.0
		var sx := sin(_t * 1.3 + k * 0.55) * 0.05 * k * 0.4
		flame(sx + side * (0.12 + 0.5 * u) * 0.8, -0.12 - k * 0.27, 0.34 + 0.1 * u, 0.62 + 0.2 * u, 20.0 + k, hot, side * 0.9, -1.0)
	flame(-0.3, -0.05, 0.4, 0.75, 1.0, hot)
	flame(0.3, -0.05, 0.4, 0.68, 2.0, hot)
	for layer in 3:
		var shrink: float = [1.0, 0.72, 0.42][layer]
		_e = true
		for k in n:
			var u := float(k) / (n - 1)
			var sx := sin(_t * 1.3 + k * 0.55) * 0.05 * k * 0.4
			var rx := (0.13 + 0.5 * u * u + 0.12 * u) * shrink
			o(sx - 0.03 * layer * u, -0.12 - k * 0.27 - 0.02 * layer, rx, (0.17 + 0.05 * u) * (0.75 + 0.25 * shrink), hot[layer])
		_e = false
	# The turn of it: pale streaks sliding round the near side of each ring.
	_e = true
	for k in range(1, n):
		var u := float(k) / (n - 1)
		var sx := sin(_t * 1.3 + k * 0.55) * 0.05 * k * 0.4
		var rx := 0.13 + 0.5 * u * u + 0.12 * u
		var a0 := fposmod(_t * 1.9 + k * 1.37, PI * 1.3) - PI * 0.15
		var a1 := minf(a0 + 0.9, PI)
		a0 = maxf(a0, 0.0)
		if a1 > a0 + 0.1:
			arc(sx, -0.12 - k * 0.27, rx * 0.92, 0.13 + 0.04 * u, a0, a1, 0.03, Color(1, 0.96, 0.75, 0.75), 4)
	_e = false
	flame(0, -0.02, 0.3, 0.6, 3.0, blue)
	flame(-0.16, -0.02, 0.24, 0.4, 4.0, hot)
	flame(0.17, -0.02, 0.24, 0.44, 5.0, hot)
	for i in 4:
		var pa := _t * (1.5 + 0.2 * i) + i * 1.7
		if sin(pa) >= 0.0:
			_parcel(cos(pa) * (0.42 + i * 0.2), -0.6 - i * 0.55 + sin(pa) * 0.07, 0.07, pa * 1.3)
	sparks(10, 0, -1.0, 1.5, 1.6, 0.03, hot[2], 6.0)
	# Its own weather: a storm cloud parked on top, lit from below, raining on nothing.
	var cy := -2.98
	var drift := sin(_t * 0.4) * 0.03
	for i in 8:
		var u := fposmod(_t * 0.9 + _h(i, 9.0), 1.0)
		var rx := (-1.0 if i % 2 == 0 else 1.0) * (0.78 + 0.3 * _h(i, 8.0)) + drift
		l(rx, cy + 0.1 + u * 0.9, rx - 0.04, cy + 0.24 + u * 0.9, 0.022, Color(0.5, 0.72, 0.95, 0.9 * (1.0 - u)))
	var cloud := Color("5b5870")
	var cloud_d := Color("454258")
	_e = true
	o(drift, cy + 0.1, 1.0, 0.1, Color(hot[1], 0.6))
	_e = false
	rr(-1.08 + drift, cy - 0.1, 2.16, 0.2, 0.1, cloud_d)
	d(-0.72 + drift, cy - 0.12, 0.26, cloud)
	d(-0.3 + drift, cy - 0.22, 0.33, cloud)
	d(0.2 + drift, cy - 0.2, 0.31, cloud)
	d(0.68 + drift, cy - 0.12, 0.27, cloud)
	d(-0.38 + drift, cy - 0.32, 0.16, cloud.lightened(0.1))
	d(0.12 + drift, cy - 0.3, 0.14, cloud.lightened(0.1))
	# Lightning, now and then, down one side or the other.
	var cyc := fposmod(_t, 2.6)
	if cyc < 0.3 or (cyc > 0.4 and cyc < 0.52):
		var side := 1.0 if int(_t / 2.6) % 2 == 0 else -1.0
		var bx := side * 0.86 + drift
		g(bx, cy + 0.4, 0.6, Color(1, 0.97, 0.7, 0.4))
		_e = true
		lt(bx, cy + 0.08, bx - side * 0.14, cy + 0.46, 0.07, 0.06, Color("fff7c2"))
		lt(bx - side * 0.17, cy + 0.44, bx + side * 0.06, cy + 0.44, 0.05, 0.05, Color("fff7c2"))
		lt(bx + side * 0.06, cy + 0.42, bx - side * 0.1, cy + 0.95, 0.06, 0.012, Color("fff7c2"))
		_e = false


static func _fire_sun() -> void:
	var pal: Array = AnimeFire.TIERS[0]
	var cy := -2.22
	var rad := 0.8
	# What it did to the ground, and the light it stands on.
	o(0, 0, 0.9, 0.12, SHADOW)
	o(0, -0.02, 0.7, 0.1, CHAR)
	_e = true
	o(0, -0.025, 0.5, 0.065, Color("ff8a1f"))
	o(0, -0.03, 0.3, 0.035, Color("ffe14d"))
	_e = false
	gq(-0.42, -0.03, 0.42, -0.03, 0.7, cy + 0.3, -0.7, cy + 0.3, Color(1, 0.85, 0.4, 0.3), Color(1, 0.85, 0.4, 0.3), Color(1, 0.85, 0.4, 0.0), Color(1, 0.85, 0.4, 0.0))
	for i in 3:
		var u := fposmod(_t * 0.25 + i / 3.0, 1.0)
		arc(-0.3 + i * 0.3, -0.25 - u * 0.7, 0.05, 0.12, -PI * 0.5, PI * 0.5, 0.018, Color(1, 0.9, 0.6, 0.5 * sin(PI * u)), 4)
	# An astronomer, upset.
	var px := -1.0
	o(px, 0, 0.2, 0.03, SHADOW)
	l(px + 0.2, -0.02, px + 0.27, -0.3, 0.022, WOOD_D)
	l(px + 0.36, -0.02, px + 0.27, -0.3, 0.022, WOOD_D)
	lt(px + 0.16, -0.24, px + 0.42, -0.42, 0.06, 0.09, Color("5a6a8c"))
	d(px + 0.42, -0.42, 0.045, WATER_L)
	person(px, 0, 0.42, Color("7a5aa8"), SKINS[0], HAIRS[5], 1, 0.9)
	var shake := sin(_t * 9.0) * 0.025
	arm(px + 0.06, -0.2, px + 0.13, -0.38 + shake, 0.045, Color("7a5aa8"), SKINS[0])
	arm(px - 0.07, -0.2, px - 0.13, -0.1, 0.045, Color("7a5aa8"), SKINS[0])
	for i in 3:
		var u := fposmod(_t * 0.3 + i * 0.37, 1.0)
		var pa := u * 5.0 + i
		q(px - 0.2 - u * 0.25 + cos(pa) * 0.04, -0.3 - u * 0.3, px - 0.14 - u * 0.25, -0.31 - u * 0.3 + sin(pa) * 0.02,
			px - 0.15 - u * 0.25, -0.24 - u * 0.3, px - 0.21 - u * 0.25 + cos(pa) * 0.04, -0.23 - u * 0.3 + sin(pa) * 0.02, Color(1, 0.98, 0.92, 1.0 - u))
	# The far half of what's in orbit.
	_orbit(cy, false)
	g(0, cy, 2.0, Color(pal[0], 0.42 if _night else 0.3))
	g(0, cy, 1.35, Color(pal[1], 0.45))
	# The corona: flames all the way round.
	for i in 14:
		var a := TAU * i / 14.0 + sin(_t * 0.3) * 0.1
		var fh := 0.5 + 0.14 * sin(_t * 1.7 + i * 2.4)
		flame(cos(a) * rad * 0.86, cy + sin(a) * rad * 0.86, 0.46, fh, 1.0 + i, [pal[0], pal[1], pal[2]], cos(a), sin(a))
	_e = true
	d(0, cy, rad, Color("ffa62b"))
	d(-0.03, cy - 0.03, rad * 0.9, Color("ffc23d"))
	d(-0.1, cy - 0.1, rad * 0.68, Color("ffdc6a"))
	d(-0.2, cy - 0.2, rad * 0.4, Color("fff1a8"))
	d(-0.3, cy - 0.3, rad * 0.14, Color(1, 1, 1, 0.9))
	# Weather on it: slow spots.
	for i in 3:
		var u := fposmod(_t * 0.04 + i * 0.37, 1.0)
		var sx := (u - 0.5) * 1.7 * rad
		var sy := cy + (0.25 - i * 0.22) * rad
		var squash := sqrt(maxf(1.0 - pow((u - 0.5) * 2.0, 2.0), 0.0))
		o(sx, sy, 0.1 * squash * (1.0 + 0.3 * i), 0.05 + 0.012 * i, Color(0.98, 0.52, 0.1, 0.55 * squash))
	_e = false
	_orbit(cy, true)


## The little planet (and its moon) going round the small sun: the near half, or the far half.
static func _orbit(cy: float, near: bool) -> void:
	var a0 := 0.0 if near else PI
	for i in 12:
		var a := a0 + PI * (i + 0.5) / 12.0
		d(cos(a) * 1.2, cy + sin(a) * 0.26 + cos(a) * 0.12, 0.009, Color(1, 1, 1, 0.5 if near else 0.28))
	var pa := _t * 0.45 + 0.9
	if (sin(pa) >= 0.0) == near:
		var px := cos(pa) * 1.2
		var py := cy + sin(pa) * 0.26 + cos(pa) * 0.12
		arc(px, py, 0.17, 0.05, PI, TAU, 0.018, Color("e9d3a8"), 5)
		d(px, py, 0.1, Color("4fb8c9"))
		hd(px, py - 0.02, 0.085, 0.07, Color("7fd4dc"))
		arc(px, py, 0.17, 0.05, 0.0, PI, 0.018, Color("e9d3a8"), 5)
	var ma := _t * 0.8 + 3.4
	if (sin(ma) >= 0.0) == near:
		d(cos(ma) * 1.05, cy + sin(ma) * 0.2 - cos(ma) * 0.2, 0.045, Color("d6d0c6"))
		d(cos(ma) * 1.05 - 0.012, cy + sin(ma) * 0.2 - cos(ma) * 0.2 - 0.012, 0.02, Color("f2eee6"))


# ------------------------------------------------------------------------------------------------ props

## One prop's whole vignette standing on `base` (bottom centre), about `s` wide and up to about 1.1 s tall
## (lanterns, fireworks, the suns and the lighthouse's beam go higher). `seed` varies the small things.
## `sky` off leaves out the part that floats up (for a card with words above it).
static func draw_prop(ci: CanvasItem, id: String, base: Vector2, s: float, t: float, seed := 0, sky := true) -> void:
	_begin(ci, base, s, t)
	_prop(id, float(seed), sky)
	_ci = null


## `sky`: draw the part of it that's up in the air too (the node hangs those in the sky itself).
static func _prop(id: String, sd: float, sky: bool) -> void:
	match id:
		"smores": _p_smores(sd)
		"firstaid": _p_firstaid(sd)
		"cookout": _p_cookout(sd)
		"gnomes": _p_gnomes(sd)
		"lanterns": _p_lanterns(sd, sky)
		"wisps": _p_wisps(sd)
		"feast": _p_feast(sd)
		"hoard": _p_hoard(sd)
		"bell": _p_bell(sd)
		"crown": _p_crown(sd)
		"fireworks": _p_fireworks(sd, sky)
		"fouram": _p_fouram(sd)
		"lighthouse": _p_lighthouse(sd)
		"wreckers": _p_wreckers(sd)
		"hatchling": _p_hatchling(sd)
		"knights": _p_knights(sd)
		"springs": _p_springs(sd)
		"moat": _p_moat(sd)
		"summer": _p_summer(sd, sky)
		"eclipse": _p_eclipse(sd, sky)
	_e = false


static func _pick(arr: Array, sd: float, k: float) -> Color:
	return arr[int(_h(sd, k) * arr.size()) % arr.size()]


## The game's ink (dark by day, cream by night), for marks that must show on either.
static func _ink(a := 1.0) -> Color:
	return Color(Palette.TEXT, a)


## A ridge tent seen end on, its front centred on x.
static func _tent(x: float, w: float, h: float, col: Color, door := true) -> void:
	t3(x - w * 0.5, 0, x + w * 0.5, 0, x, -h, col)
	t3(x, -h, x + w * 0.5, 0, x + w * 0.1, 0, col.darkened(0.1))
	if door:
		t3(x, -h * 0.7, x - w * 0.14, 0, x + w * 0.14, 0, Color("5a4a5e"))
	l(x, -h + 0.01, x, -h - 0.045, 0.014, WOOD_D)


static func _note(x: float, y: float, k: float, col: Color) -> void:
	d(x, y, k, col)
	l(x + k * 0.75, y, x + k * 0.75, y - k * 3.2, k * 0.5, col)
	l(x + k * 0.75, y - k * 3.0, x + k * 2.2, y - k * 2.4, k * 0.7, col)


static func _p_smores(sd: float) -> void:
	var pal: Array = AnimeFire.TIERS[0]
	var tent := _pick([Color("ff9f6b"), Color("6fb7e8"), Color("8fd18a"), Color("f2c14e"), Color("c79bff")], sd, 1.0)
	var c1 := shirt_of(sd, 2.0)
	var s1 := skin_of(sd, 2.0)
	var c2 := shirt_of(sd, 3.0)
	var s2 := skin_of(sd, 3.0)
	o(0, 0, 0.5, 0.06, SHADOW)
	_tent(-0.3, 0.38, 0.38, tent)
	t3(-0.3, -0.425, -0.3, -0.375, -0.22, -0.4, RED)
	g(0.03, -0.14, 0.42, Color(pal[0], 0.32 if _night else 0.18))
	# One camper on a log, toasting.
	_log(-0.36, -0.035, -0.13, -0.035, 0.07, WOOD)
	person(-0.23, -0.065, 0.36, c1, s1, hair_of(sd, 2.0), 0, 0.9, true)
	# The fire.
	lr(-0.06, -0.02, 0.11, -0.05, 0.04, WOOD_D)
	lr(0.12, -0.02, -0.04, -0.05, 0.04, WOOD)
	flame(0.03, -0.04, 0.15, 0.3, 1.0 + sd, [pal[0], pal[1], pal[2]])
	arm(-0.19, -0.2, -0.11, -0.17, 0.045, c1, s1)
	l(-0.11, -0.17, 0.02, -0.29, 0.014, WOOD_D)
	rr(-0.005, -0.335, 0.055, 0.055, 0.018, CREAM)
	r(0.0, -0.335, 0.045, 0.016, Color("e9c58a"))
	# Somebody brought a guitar.
	_log(0.4, -0.035, 0.17, -0.035, 0.07, WOOD_D)
	person(0.28, -0.065, 0.38, c2, s2, hair_of(sd, 3.0), 4, -0.6, true)
	var strum := sin(_t * 7.0) * 0.015
	l(0.26, -0.17, 0.1, -0.3, 0.024, WOOD_D)
	d(0.1, -0.3, 0.02, WOOD_D)
	d(0.3, -0.13, 0.07, Color("e0a55a"))
	d(0.24, -0.17, 0.052, Color("e0a55a"))
	d(0.275, -0.145, 0.022, WOOD_D)
	arm(0.33, -0.21, 0.3, -0.12 + strum, 0.045, c2, s2)
	arm(0.24, -0.21, 0.16, -0.25, 0.045, c2, s2)
	_e = true
	for i in 3:
		var u := fposmod(_t * 0.22 + i / 3.0, 1.0)
		_note(0.16 + sin(u * 6.0 + i * 2.0) * 0.04 + u * 0.06, -0.48 - u * 0.3, 0.018, _ink(sin(PI * u)))
	_e = false
	# And a small one with a finished s'more, very pleased.
	var c3 := shirt_of(sd, 4.0)
	var s3 := skin_of(sd, 4.0)
	var hop := absf(sin(_t * 2.4)) * 0.012
	person(0.45, -hop, 0.25, c3, s3, hair_of(sd, 4.0), 0, -0.6)
	arm(0.42, -0.12 - hop, 0.385, -0.2 - hop, 0.035, c3, s3)
	r(0.36, -0.245 - hop, 0.05, 0.014, Color("b9814a"))
	r(0.363, -0.231 - hop, 0.044, 0.012, CREAM)
	r(0.36, -0.219 - hop, 0.05, 0.014, Color("b9814a"))


## A wall tent: white, with a red cross on its gable.
static func _aid_tent(x: float, w: float, h: float, shade: float, peek: bool) -> void:
	var white := CREAM.darkened(shade)
	var wall := h * 0.52
	t3(x - w * 0.56, -wall, x + w * 0.56, -wall, x, -h, white)
	t3(x, -h, x + w * 0.56, -wall, x + w * 0.12, -wall, white.darkened(0.07))
	r(x - w * 0.5, -wall, w, wall, white.darkened(0.04))
	r(x + w * 0.2, -wall, w * 0.3, wall, white.darkened(0.11))
	# The cross.
	var cy := -wall - (h - wall) * 0.36
	var k := w * 0.085
	r(x - k * 0.36, cy - k, k * 0.72, k * 2.0, RED)
	r(x - k, cy - k * 0.36, k * 2.0, k * 0.72, RED)
	# The way in, and (in the big one) somebody inside who also remembers.
	rr(x - w * 0.15, -wall * 0.86, w * 0.3, wall * 0.86 + 0.01, w * 0.06, Color("4f4257"))
	if peek:
		var blink := fposmod(_t + 1.3, 3.7) < 0.14
		if not blink:
			_e = true
			d(x - w * 0.055, -wall * 0.52, w * 0.028, WHITE)
			d(x + w * 0.055, -wall * 0.52, w * 0.028, WHITE)
			_e = false
			l(x - w * 0.1, -wall * 0.64, x - w * 0.02, -wall * 0.57, w * 0.022, Color("4f4257"))
			l(x + w * 0.1, -wall * 0.64, x + w * 0.02, -wall * 0.57, w * 0.022, Color("4f4257"))
	l(x, -h + 0.01, x, -h - 0.06, 0.014, WOOD_D)
	t3(x, -h - 0.065, x, -h - 0.02, x + 0.07, -h - 0.042, RED)


## A camper with both hands bandaged up like mittens, glaring out of the picture.
static func _burnt_camper(x: float, h: float, sd: float, k: float) -> void:
	var c := shirt_of(sd, k)
	var sk := skin_of(sd, k)
	var look := sin(_t * 0.5 + k) * 0.25
	o(x, 0, h * 0.3, h * 0.05, SHADOW)
	person(x, 0, h, c, sk, hair_of(sd, k), 1, look)
	var wave := sin(_t * 2.0 + k * 2.0) * h * 0.015
	lr(x - h * 0.19, -h * 0.5, x - h * 0.3, -h * 0.58 + wave, h * 0.11, c)
	lr(x + h * 0.19, -h * 0.5, x + h * 0.3, -h * 0.58 - wave, h * 0.11, c)
	d(x - h * 0.31, -h * 0.63 + wave, h * 0.1, WHITE)
	d(x + h * 0.31, -h * 0.63 - wave, h * 0.1, WHITE)
	l(x - h * 0.39, -h * 0.61 + wave, x - h * 0.23, -h * 0.66 + wave, h * 0.022, STONE_L)
	l(x + h * 0.39, -h * 0.61 - wave, x + h * 0.23, -h * 0.66 - wave, h * 0.022, STONE_L)


static func _p_firstaid(sd: float) -> void:
	o(0, 0, 0.5, 0.06, SHADOW)
	_aid_tent(0.31, 0.3, 0.44, 0.07, false)
	_aid_tent(-0.2, 0.5, 0.5, 0.0, true)
	# What did it: a stick with a cinder on the end, still smoking.
	l(-0.06, -0.015, 0.1, -0.03, 0.014, WOOD_D)
	d(0.11, -0.032, 0.024, CHAR)
	smoke_thread(0.11, -0.05, 0.2, 0.008, Color(0.5, 0.48, 0.52, 0.7), sd, 0.4)
	_burnt_camper(0.12, 0.36, sd, 2.0)
	_burnt_camper(0.44, 0.27, sd, 3.0)
	if _h(sd, 5.0) > 0.4:
		_burnt_camper(-0.43, 0.26, sd, 4.0)


static func _burger(x: float, y: float, k: float, ang: float) -> void:
	hdr(x + sin(ang) * k * 0.12, y - cos(ang) * k * 0.12, k, k * 0.62, ang, Color("e2a658"))
	l(x - cos(ang) * k * 1.05, y - sin(ang) * k * 1.05, x + cos(ang) * k * 1.05, y + sin(ang) * k * 1.05, k * 0.36, Color("7a4630"))
	l(x - cos(ang) * k - sin(ang) * k * 0.1, y - sin(ang) * k + cos(ang) * k * 0.1, x + cos(ang) * k - sin(ang) * k * 0.1, y + sin(ang) * k + cos(ang) * k * 0.1, k * 0.16, Color("7ccf5a"))
	hdr(x - sin(ang) * k * 0.16, y + cos(ang) * k * 0.16, k, k * 0.42, ang + PI, Color("d39548"))


static func _p_cookout(sd: float) -> void:
	var pal: Array = AnimeFire.TIERS[0]
	o(0, 0, 0.5, 0.06, SHADOW)
	# The queue, the far end first: the whole street, paper plates at the ready.
	var xs := [0.44, 0.3, 0.15]
	var hs := [0.3, 0.38, 0.34]
	for i in 3:
		var hh: float = hs[i] * (0.9 + 0.2 * _h(sd, 10.0 + i))
		if i == 0 and _h(sd, 6.0) > 0.5:
			hh = 0.23
		var c := shirt_of(sd, 2.0 + i)
		var sk := skin_of(sd, 2.0 + i)
		var px: float = xs[i]
		var sway := sin(_t * 1.2 + i * 1.9) * 0.006
		person(px + sway, 0, hh, c, sk, hair_of(sd, 2.0 + i), 0 if i != 1 else 2, -0.9)
	for i in 3:
		var hh: float = hs[i] * (0.9 + 0.2 * _h(sd, 10.0 + i))
		if i == 0 and _h(sd, 6.0) > 0.5:
			hh = 0.23
		var px: float = xs[i]
		arm(px - hh * 0.14, -hh * 0.47, px - hh * 0.34, -hh * 0.42, hh * 0.11, shirt_of(sd, 2.0 + i), skin_of(sd, 2.0 + i))
		o(px - hh * 0.4, -hh * 0.46, 0.062, 0.017, STONE_D)
		o(px - hh * 0.4, -hh * 0.47, 0.058, 0.014, WHITE)
	# The grill.
	puffs(3, -0.33, -0.36, 0.5, 0.05, Color(1, 1, 1, 0.55 if not _night else 0.3), sd, 0.08)
	l(-0.42, 0, -0.37, -0.2, 0.02, CHAR)
	l(-0.24, 0, -0.29, -0.2, 0.02, CHAR)
	l(-0.33, 0, -0.33, -0.2, 0.02, CHAR)
	flame(-0.36, -0.24, 0.08, 0.13, 3.0 + sd, [pal[0], pal[2]])
	flame(-0.29, -0.24, 0.07, 0.1, 4.0 + sd, [pal[0], pal[2]])
	bw(-0.33, -0.25, 0.14, 0.12, Color("d9463b"))
	bw(-0.33, -0.25, 0.14, 0.05, Color("b8382f"))
	r(-0.48, -0.262, 0.3, 0.022, CHAR)
	o(-0.38, -0.275, 0.035, 0.014, Color("7a4630"))
	# The cook, mid flip.
	var cc := Color("fffaf2")
	person(-0.1, 0, 0.42, shirt_of(sd, 1.0), skin_of(sd, 1.0), Color(0, 0, 0, 0), 0, -0.7)
	rr(-0.165, -0.22, 0.13, 0.15, 0.02, cc)
	rr(-0.17, -0.49, 0.14, 0.09, 0.03, cc)
	d(-0.15, -0.5, 0.045, cc)
	d(-0.1, -0.515, 0.05, cc)
	d(-0.05, -0.5, 0.045, cc)
	var u := fposmod(_t * 0.6, 1.0)
	var up := sin(PI * minf(u * 1.4, 1.0))
	var tilt := -0.5 * sin(PI * minf(u * 3.0, 1.0))
	arm(-0.16, -0.22, -0.2, -0.27 - tilt * 0.03, 0.05, shirt_of(sd, 1.0), skin_of(sd, 1.0))
	l(-0.2, -0.27 - tilt * 0.03, -0.29, -0.3 + tilt * 0.04, 0.014, CHAR)
	l(-0.27, -0.295 + tilt * 0.03, -0.35, -0.31 + tilt * 0.07, 0.03, STONE_D)
	_burger(-0.31, -0.34 - up * 0.3, 0.04, u * TAU if u < 0.72 else 0.0)


## A garden gnome, singed: a charred hat still smoking, soot in the beard, and a level stare.
static func _gnome(x: float, y: float, h: float, hat: Color, coat: Color, look: float, ember: bool, rod: bool) -> void:
	var beard := Color("f4f1ea")
	var soot := Color(0.22, 0.2, 0.24, 0.45)
	var lx := look * h * 0.03
	o(x, y, h * 0.3, h * 0.05, SHADOW)
	if rod:
		l(x + h * 0.26, y - h * 0.3, x + h * 0.52, y - h * 0.86, h * 0.025, WOOD_D)
		l(x + h * 0.52, y - h * 0.86, x + h * 0.52, y - h * 0.5, h * 0.012, STONE_L)
		orot(x + h * 0.52, y - h * 0.46, h * 0.06, h * 0.028, PI * 0.5, CHAR)
		t3(x + h * 0.49, y - h * 0.39, x + h * 0.55, y - h * 0.39, x + h * 0.52, y - h * 0.43, CHAR)
	o(x - h * 0.1, y - h * 0.025, h * 0.11, h * 0.05, CHAR)
	o(x + h * 0.1, y - h * 0.025, h * 0.11, h * 0.05, CHAR)
	lr(x - h * 0.18, y - h * 0.4, x - h * 0.3, y - h * 0.3, h * 0.1, coat)
	lr(x - h * 0.3, y - h * 0.3, x - h * 0.18, y - h * 0.2, h * 0.1, coat)
	lr(x + h * 0.18, y - h * 0.4, x + h * 0.3, y - h * 0.3, h * 0.1, coat)
	lr(x + h * 0.3, y - h * 0.3, x + h * 0.18, y - h * 0.2, h * 0.1, coat)
	rr(x - h * 0.21, y - h * 0.48, h * 0.42, h * 0.45, h * 0.12, coat)
	r(x - h * 0.21, y - h * 0.2, h * 0.42, h * 0.055, CHAR)
	r(x - h * 0.045, y - h * 0.215, h * 0.09, h * 0.08, GOLD)
	o(x + h * 0.1, y - h * 0.11, h * 0.07, h * 0.05, soot)
	d(x, y - h * 0.57, h * 0.16, SKINS[0])
	t3(x - h * 0.19, y - h * 0.54, x + h * 0.19, y - h * 0.54, x + lx, y - h * 0.14, beard)
	d(x - h * 0.1, y - h * 0.5, h * 0.09, beard)
	d(x + h * 0.1, y - h * 0.5, h * 0.09, beard)
	o(x - h * 0.06, y - h * 0.34, h * 0.07, h * 0.045, soot)
	o(x + h * 0.1, y - h * 0.45, h * 0.045, h * 0.035, soot)
	d(x + lx, y - h * 0.535, h * 0.055, Color("f2a58c"))
	l(x - h * 0.125 + lx, y - h * 0.615, x - h * 0.035 + lx, y - h * 0.615, h * 0.034, INK)
	l(x + h * 0.035 + lx, y - h * 0.615, x + h * 0.125 + lx, y - h * 0.615, h * 0.034, INK)
	l(x - h * 0.15 + lx, y - h * 0.675, x - h * 0.02 + lx, y - h * 0.66, h * 0.04, beard)
	l(x + h * 0.02 + lx, y - h * 0.66, x + h * 0.15 + lx, y - h * 0.675, h * 0.04, beard)
	# The hat, burnt from the tip down.
	t3(x - h * 0.22, y - h * 0.66, x + h * 0.22, y - h * 0.66, x + h * 0.05, y - h * 1.0, hat)
	t3(x - h * 0.04, y - h * 0.86, x + h * 0.115, y - h * 0.86, x + h * 0.05, y - h * 1.0, CHAR)
	t3(x - h * 0.04, y - h * 0.86, x + h * 0.04, y - h * 0.86, x - h * 0.03, y - h * 0.79, CHAR)
	t3(x + h * 0.03, y - h * 0.86, x + h * 0.115, y - h * 0.86, x + h * 0.09, y - h * 0.8, CHAR)
	if ember:
		_e = true
		d(x + h * 0.045, y - h * 0.955, h * 0.03, Color(1.0, 0.55, 0.15, 0.6 + 0.4 * sin(_t * 3.0)))
		_e = false
	smoke_thread(x + h * 0.05, y - h * 1.0, h * 0.45, h * 0.022, Color(0.45, 0.43, 0.48, 0.7), x * 9.0, h)


static func _p_gnomes(sd: float) -> void:
	var hats := [RED, Color("4d7fd6"), Color("3fa06a"), RED]
	var coats := [Color("4d7fd6"), Color("3fa06a"), Color("d9a13a"), Color("7a6bc4")]
	var k := int(_h(sd, 1.0) * 3.999)
	o(0, 0, 0.5, 0.065, Color(0.2, 0.16, 0.18, 0.3))
	o(0.04, 0, 0.36, 0.04, Color(0.2, 0.16, 0.18, 0.25))
	_gnome(-0.3, -0.02, 0.36, hats[(k + 1) % 4], coats[(k + 1) % 4], 0.4, false, false)
	_gnome(0.31, -0.02, 0.32, hats[(k + 2) % 4], coats[(k + 2) % 4], -0.5, false, _h(sd, 2.0) > 0.4)
	_gnome(0.0, 0.0, 0.5, hats[k % 4], coats[k % 4], 0.0, true, false)


## A paper lantern, lit, centred on (x, y), about 2k tall.
static func _lantern(x: float, y: float, k: float, col: Color, a := 1.0) -> void:
	g(x, y, k * 2.8, Color(col, 0.34 * a))
	var was := _e
	_e = true
	q(x - k * 0.8, y - k, x + k * 0.8, y - k, x + k * 0.55, y + k * 0.9, x - k * 0.55, y + k * 0.9, Color(col, a))
	hd(x, y - k * 0.98, k * 0.8, k * 0.34, Color(col.lightened(0.25), a))
	o(x, y + k * 0.25, k * 0.36, k * 0.5, Color(1.0, 0.97, 0.75, 0.85 * a))
	l(x - k * 0.55, y + k * 0.9, x + k * 0.55, y + k * 0.9, k * 0.16, Color(col.darkened(0.3), a))
	_e = was


const LANTERN_COLS := [Color("ffb35c"), Color("ff8f6b"), Color("ffd36e"), Color("ff9fb2"), Color("ffe6a0")]


static func _p_lanterns(sd: float, sky: bool) -> void:
	o(0, 0, 0.36, 0.045, SHADOW)
	if sky:
		for i in 8:
			var u := fposmod(_t * (0.035 + 0.012 * _h(i, sd + 1.0)) + _h(i, sd + 2.0), 1.0)
			var x := (_h(i, sd + 3.0) - 0.5) * 0.9 + sin(u * 5.0 + i * 1.7) * 0.05
			var a := clampf(u * 6.0, 0.0, 1.0) * clampf((1.0 - u) * 4.0, 0.0, 1.0)
			_lantern(x, -0.62 - u * 1.2, 0.075 * (1.0 - 0.5 * u), LANTERN_COLS[i % 5], a)
	# Two people letting one go.
	var bob := fposmod(_t * 0.25, 1.0)
	var c1 := shirt_of(sd, 2.0)
	var s1 := skin_of(sd, 2.0)
	var c2 := shirt_of(sd, 3.0)
	var s2 := skin_of(sd, 3.0)
	person(-0.15, 0, 0.36, c1, s1, hair_of(sd, 2.0), 0, 0.7)
	person(0.16, 0, 0.3, c2, s2, hair_of(sd, 3.0), 2, -0.7)
	_lantern(0.0, -0.4 - bob * 0.16, 0.085, LANTERN_COLS[int(_h(sd, 4.0) * 4.99)], clampf((1.0 - bob) * 3.0, 0.0, 1.0))
	arm(-0.1, -0.2, -0.05, -0.3, 0.045, c1, s1)
	arm(0.12, -0.165, 0.06, -0.27, 0.04, c2, s2)


## A plank sign shaped like an arrow, centred on (x, y) and pointing along `ang`.
static func _arrow_board(x: float, y: float, ln: float, wd: float, ang: float, col: Color) -> void:
	var c := cos(ang)
	var sn := sin(ang)
	var a := -ln * 0.5
	var b := ln * 0.2
	var hw := wd * 0.5
	q(x + a * c + hw * sn, y + a * sn - hw * c, x + b * c + hw * sn, y + b * sn - hw * c,
		x + b * c - hw * sn, y + b * sn + hw * c, x + a * c - hw * sn, y + a * sn + hw * c, col)
	t3(x + b * c + hw * 1.5 * sn, y + b * sn - hw * 1.5 * c, x + ln * 0.5 * c, y + ln * 0.5 * sn, x + b * c - hw * 1.5 * sn, y + b * sn + hw * 1.5 * c, col)
	l(x + a * c * 0.7, y + a * sn * 0.7, x + b * c * 0.6, y + b * sn * 0.6, wd * 0.14, col.darkened(0.22))


## A marsh light: a green flame with a pair of eyes, bobbing at (x, y).
static func _wisp(x: float, y: float, k: float, seed: float) -> void:
	var bx := x + sin(_t * 0.7 + seed * 2.0) * k * 0.35
	var by := y + sin(_t * 1.3 + seed) * k * 0.3
	g(bx, by - k * 0.5, k * 2.4, Color(0.37, 0.91, 0.63, 0.4))
	flame(bx, by, k * 1.1, k * 1.9, seed, [PAL_WISP[0], PAL_WISP[1], PAL_WISP[2]])
	_e = true
	d(bx - k * 0.2, by - k * 0.42, k * 0.1, Color("0f4a3a"))
	d(bx + k * 0.2, by - k * 0.42, k * 0.1, Color("0f4a3a"))
	_e = false


static func _p_wisps(sd: float) -> void:
	var reed := Color("5d8a5a")
	o(0, -0.01, 0.5, 0.07, Color("4a6b66"))
	o(-0.04, -0.015, 0.36, 0.04, Color("6a918a"))
	for i in 5:
		var rx: float = [-0.46, -0.4, -0.34, 0.38, 0.45][i]
		var rh := 0.22 + 0.14 * _h(i, sd + 1.0)
		var lean := sin(_t * 0.8 + i) * 0.012
		l(rx, -0.01, rx + lean, -rh, 0.014, reed)
		orot(rx + lean, -rh - 0.03, 0.045, 0.018, PI * 0.5, WOOD_D)
	_wisp(-0.3, -0.42, 0.085, 1.0 + sd)
	# The signpost: every board swears it's that way.
	l(0.06, -0.01, 0.1, -0.74, 0.035, WOOD_D)
	var flip := 1.0 if _h(sd, 2.0) > 0.5 else -1.0
	_arrow_board(0.12, -0.62, 0.34, 0.085, 0.12 if flip > 0.0 else PI - 0.12, WOOD_L)
	_arrow_board(0.06, -0.49, 0.36, 0.085, PI + 0.1 if flip > 0.0 else -0.1, WOOD)
	_arrow_board(0.11, -0.36, 0.3, 0.08, 0.5 if flip > 0.0 else PI - 0.5, WOOD_L)
	_arrow_board(0.07, -0.24, 0.26, 0.075, PI * 0.5 + 0.25 * flip, WOOD)
	_arrow_board(0.1, -0.8, 0.22, 0.07, -PI * 0.5 + 0.15, WOOD)
	_wisp(0.38, -0.58, 0.07, 2.0 + sd)
	_wisp(-0.1, -0.86, 0.06, 3.0 + sd)
	# Fog, low and slow.
	for i in 3:
		var fx := sin(_t * 0.18 + i * 2.1) * 0.12 + (i - 1) * 0.28
		o(fx, -0.07 - i * 0.02, 0.26, 0.05, Color(0.86, 0.95, 0.9, 0.42 if not _night else 0.26))


static func _p_feast(sd: float) -> void:
	o(0, 0, 0.5, 0.06, SHADOW)
	# Bunting between two poles.
	l(-0.47, 0, -0.47, -0.74, 0.022, WOOD_D)
	l(0.47, 0, 0.47, -0.74, 0.022, WOOD_D)
	var px := -0.47
	var py := -0.73
	for i in range(1, 11):
		var u := i / 10.0
		var nx := lerpf(-0.47, 0.47, u)
		var ny := -0.73 + 0.11 * (1.0 - pow(u * 2.0 - 1.0, 2.0))
		l(px, py, nx, ny, 0.008, WOOD_D)
		var sway := sin(_t * 1.8 + i * 0.9) * 0.012
		t3(px + 0.012, py, nx - 0.012, ny, (px + nx) * 0.5 + sway, (py + ny) * 0.5 + 0.085, SHIRTS[(i + int(sd)) % SHIRTS.size()])
		px = nx
		py = ny
	# The town, along the far side of the table.
	for i in 4:
		var x := -0.33 + i * 0.22
		var c := shirt_of(sd, 2.0 + i)
		var sk := skin_of(sd, 2.0 + i)
		var hh := 0.36 + 0.06 * _h(sd, 6.0 + i)
		person(x, -0.2, hh, c, sk, hair_of(sd, 2.0 + i), 4 if i % 2 == 1 else 0, 0.0, true)
		if i == int(_h(sd, 9.0) * 3.99):
			var lift := 0.03 * maxf(sin(_t * 2.0), 0.0)
			arm(x + 0.06, -0.3, x + 0.1, -0.42 - lift, 0.04, c, sk)
			rr(x + 0.085, -0.49 - lift, 0.04, 0.05, 0.008, GOLD)
	# One long table.
	r(-0.42, -0.1, 0.035, 0.1, WOOD_D)
	r(0.385, -0.1, 0.035, 0.1, WOOD_D)
	r(-0.45, -0.22, 0.9, 0.13, Color("f1e7d8"))
	for i in 9:
		bw(-0.4 + i * 0.1, -0.092, 0.05, 0.032, Color("f1e7d8"))
	r(-0.45, -0.125, 0.9, 0.014, RED)
	rr(-0.47, -0.25, 0.94, 0.045, 0.02, CREAM)
	# The spread: a roast in the middle, a pie, fruit, a cake, and cups all round.
	o(0, -0.25, 0.14, 0.022, STONE_L)
	hd(0, -0.25, 0.105, 0.09, Color("c8763a"))
	hd(-0.02, -0.275, 0.06, 0.045, Color("dd9450"))
	lr(0.1, -0.27, 0.15, -0.3, 0.02, CREAM)
	puffs(2, 0.0, -0.36, 0.14, 0.022, Color(1, 1, 1, 0.5), sd, 0.03)
	hd(-0.27, -0.25, 0.065, 0.04, Color("e9bb6e"))
	l(-0.33, -0.252, -0.21, -0.252, 0.012, Color("c8914a"))
	bw(0.25, -0.285, 0.06, 0.04, Color("6fb7e8"))
	d(0.225, -0.295, 0.024, RED)
	d(0.255, -0.305, 0.024, Color("ff9233"))
	d(0.28, -0.292, 0.022, Color("a26bf5"))
	r(0.36, -0.3, 0.07, 0.05, Color("ff9fb2"))
	r(0.372, -0.34, 0.046, 0.04, CREAM)
	d(0.395, -0.35, 0.013, RED)
	for i in 4:
		r(-0.4 + i * 0.22 + 0.06, -0.285, 0.028, 0.036, SHIRTS[(i + 2) % SHIRTS.size()])


static func _p_hoard(sd: float) -> void:
	var velvet := Color("7a3b8f")
	o(0, 0, 0.5, 0.06, SHADOW)
	# The town, outside the rope, watching.
	for i in 3:
		var x: float = [0.4, 0.29, 0.46][i]
		var hh: float = [0.38, 0.31, 0.22][i]
		var c := shirt_of(sd, 2.0 + i).lerp(STONE, 0.35)
		var sk := skin_of(sd, 2.0 + i)
		person(x, 0, hh, c, sk, hair_of(sd, 2.0 + i), 6, -1.0)
		if i != 0:
			arm(x - hh * 0.12, -hh * 0.45, x - hh * 0.3, -hh * 0.36, hh * 0.1, c, sk)
			o(x - hh * 0.34, -hh * 0.38, 0.045, 0.012, WHITE)
	# A table for one.
	var chew := sin(_t * 6.0)
	r(-0.17, -0.3, 0.04, 0.3, WOOD_D)
	rr(-0.21, -0.48, 0.035, 0.3, 0.015, velvet)
	person(-0.3, -0.07, 0.5, velvet, SKINS[0], HAIRS[4], 4, 0.8, true)
	rr(-0.4, -0.25, 0.2, 0.2, 0.08, velvet)
	t3(-0.37, -0.26, -0.23, -0.26, -0.3, -0.12, WHITE)
	o(-0.25 + 0.012 * chew, -0.325, 0.04, 0.032 + 0.006 * chew, SKINS[0])
	d(-0.2, -0.34, 0.022, Color(1.0, 0.6, 0.6, 0.5))
	r(-0.05, -0.2, 0.035, 0.2, WOOD_D)
	rr(-0.22, -0.2, 0.38, 0.14, 0.02, Color("f1e7d8"))
	rr(-0.25, -0.235, 0.44, 0.05, 0.02, CREAM)
	o(-0.04, -0.235, 0.14, 0.022, GOLD)
	hd(-0.04, -0.235, 0.115, 0.125, Color("c8763a"))
	hd(-0.07, -0.27, 0.07, 0.065, Color("dd9450"))
	lr(0.06, -0.27, 0.11, -0.32, 0.024, CREAM)
	d(0.115, -0.33, 0.018, CREAM)
	puffs(2, -0.04, -0.38, 0.14, 0.024, Color(1, 1, 1, 0.5), sd, 0.03)
	for i in 5:
		o(0.135, -0.24 - i * 0.018, 0.045, 0.012, WHITE if i % 2 == 0 else STONE_L)
	l(-0.19, -0.33, -0.12, -0.38 - 0.008 * chew, 0.05, velvet)
	d(-0.12, -0.38 - 0.008 * chew, 0.03, SKINS[0])
	l(-0.12, -0.38 - 0.008 * chew, -0.12, -0.47 - 0.008 * chew, 0.012, STONE_L)
	d(-0.12, -0.485 - 0.008 * chew, 0.028, Color("c8763a"))
	# The rope.
	for i in 3:
		var x: float = [-0.47, -0.14, 0.2][i]
		r(x - 0.014, -0.2, 0.028, 0.2, GOLD)
		o(x, -0.005, 0.04, 0.014, GOLD_D)
		d(x, -0.21, 0.026, GOLD)
		if i < 2:
			var nx: float = [-0.47, -0.14, 0.2][i + 1]
			arc((x + nx) * 0.5, -0.19, (nx - x) * 0.5, 0.075, 0.0, PI, 0.03, Color("b8243c"), 6)


## A bird: its feet at (x, y), `k` long, facing `f` (1 right, -1 left). `flap` under 0: perched.
static func _bird(x: float, y: float, k: float, f: float, body: Color, wing: Color, beak: Color, nod := 0.0, up := 0.0, flap := -1.0, shades := false) -> void:
	if flap < 0.0:
		l(x - k * 0.08, y, x - k * 0.08, y - k * 0.3, k * 0.07, beak)
		l(x + k * 0.12, y, x + k * 0.12, y - k * 0.3, k * 0.07, beak)
	t3(x - f * k * 0.3, y - k * 0.5, x - f * k * 1.0, y - k * 0.22, x - f * k * 0.8, y - k * 0.55, body)
	orot(x, y - k * 0.55, k * 0.55, k * 0.4, -f * 0.3, body)
	var hx := x + f * k * 0.42
	var hy := y - k * 0.95 + nod - up * k * 0.08
	t3(hx + f * k * 0.16, hy - k * 0.13, hx + f * k * 0.16, hy + k * 0.1, hx + f * k * 0.62, hy + k * 0.03 - up * k * 0.3, beak)
	d(hx, hy, k * 0.28, body)
	if flap < 0.0:
		orot(x - f * k * 0.12, y - k * 0.52, k * 0.38, k * 0.22, -f * 0.2, wing)
	else:
		var wy := sin(flap) * k * 0.7
		t3(x - k * 0.3, y - k * 0.6, x + k * 0.3, y - k * 0.6, x - f * k * 0.25, y - k * 0.6 - wy - k * 0.25, wing)
	if shades:
		rr(hx - k * 0.2, hy - k * 0.16, k * 0.52, k * 0.2, k * 0.04, WHITE)
		r(hx - k * 0.14 + f * k * 0.04, hy - k * 0.12, k * 0.3, k * 0.12, INK)
	else:
		d(hx + f * k * 0.1, hy - k * 0.05, k * 0.06, INK if body.v > 0.5 else Color("f2eee6"))


const CROW := Color("2d2936")
const CROW_WING := Color("433e52")
const CROW_BEAK := Color("5d5766")


static func _crow(x: float, y: float, k: float, f: float, nod := 0.0, up := 0.0, shades := false) -> void:
	_bird(x, y, k, f, CROW, CROW_WING, CROW_BEAK, nod, up, -1.0, shades)


static func _dove(x: float, y: float, k: float, f: float, nod := 0.0, flap := -1.0) -> void:
	_bird(x, y, k, f, Color("fbfaf6"), Color("dfe3ee"), Color("f0a04a"), nod, 0.0, flap)


static func _p_bell(_sd: float) -> void:
	o(0, 0, 0.42, 0.055, SHADOW)
	rr(-0.3, -0.07, 0.6, 0.07, 0.02, STONE_D)
	rr(-0.26, -0.11, 0.52, 0.06, 0.02, STONE)
	r(-0.22, -0.64, 0.05, 0.54, WOOD_D)
	r(0.17, -0.64, 0.05, 0.54, WOOD_D)
	l(-0.2, -0.4, -0.09, -0.6, 0.03, WOOD_D)
	l(0.2, -0.4, 0.09, -0.6, 0.03, WOOD_D)
	# The bell, swinging.
	var ang := sin(_t * 2.4) * 0.26
	var ca := cos(ang)
	var sa := sin(ang)
	var px := 0.0
	var py := -0.6
	var clap := -sin(_t * 2.4 - 0.9) * 0.05
	l(px, py, px - 0.05 * sa, py + 0.05 * ca, 0.03, GOLD_D)
	d(px + clap * ca - 0.31 * sa, py + clap * sa + 0.31 * ca, 0.03, GOLD_D)
	q(px - 0.1 * ca - 0.16 * sa, py - 0.1 * sa + 0.16 * ca, px + 0.1 * ca - 0.16 * sa, py + 0.1 * sa + 0.16 * ca,
		px + 0.15 * ca - 0.29 * sa, py + 0.15 * sa + 0.29 * ca, px - 0.15 * ca - 0.29 * sa, py - 0.15 * sa + 0.29 * ca, GOLD)
	hdr(px - 0.165 * sa, py + 0.165 * ca, 0.1, 0.12, ang, GOLD)
	orot(px - 0.29 * sa, py + 0.29 * ca, 0.155, 0.028, ang, GOLD_D)
	l(px - 0.05 * ca - 0.1 * sa, py - 0.05 * sa + 0.1 * ca, px - 0.09 * ca - 0.25 * sa, py - 0.09 * sa + 0.25 * ca, 0.022, Color("fff1a8"))
	# It rings.
	_e = true
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var loud := maxf(sin(_t * 2.4) * side, 0.0)
		if loud > 0.2:
			arc(side * 0.22, -0.36, 0.05, 0.08, -0.9 if side > 0.0 else PI - 0.9, 0.9 if side > 0.0 else PI + 0.9, 0.016, _ink(loud * 0.7), 4)
			arc(side * 0.26, -0.36, 0.07, 0.12, -0.9 if side > 0.0 else PI - 0.9, 0.9 if side > 0.0 else PI + 0.9, 0.016, _ink(loud * 0.4), 4)
	_e = false
	# The roof, and the doves that moved in.
	r(-0.27, -0.66, 0.54, 0.05, WOOD)
	bw(0.12, -0.675, 0.055, 0.03, WOOD_L)
	d(0.105, -0.685, 0.016, CREAM)
	d(0.135, -0.685, 0.016, CREAM)
	t3(-0.36, -0.66, 0.36, -0.66, 0.0, -0.9, Color("d9634a"))
	t3(0.0, -0.9, 0.36, -0.66, 0.08, -0.66, Color("c2523c"))
	l(-0.36, -0.665, 0.36, -0.665, 0.02, Color("e88a6e"))
	d(0.0, -0.91, 0.025, GOLD)
	var nod := maxf(sin(_t * 3.0), 0.0) * 0.012
	_dove(-0.19, -0.775, 0.1, 1.0, nod)
	_dove(0.21, -0.76, 0.09, -1.0, 0.0)
	_dove(0.4, -0.01, 0.09, -1.0, maxf(sin(_t * 5.0), 0.0) * 0.03)
	_dove(0.33 + sin(_t * 0.6) * 0.06, -0.99 + sin(_t * 1.1) * 0.03, 0.095, -1.0, 0.0, _t * 9.0)


static func _p_crown(sd: float) -> void:
	var vio: Array = AnimeFire.TIERS[3]
	var stone := Color("6e6585")
	var pulse := 0.5 + 0.5 * sin(_t * 3.2)
	o(0, 0, 0.46, 0.06, SHADOW)
	# A perch, and a raven on it.
	l(-0.42, 0, -0.4, -0.5, 0.03, CHAR)
	l(-0.4, -0.42, -0.3, -0.5, 0.022, CHAR)
	l(-0.41, -0.3, -0.48, -0.38, 0.018, CHAR)
	_crow(-0.36, -0.47, 0.1, 1.0, maxf(sin(_t * 3.0), 0.0) * 0.02)
	# The altar.
	rr(-0.3, -0.07, 0.6, 0.07, 0.012, Color("564e6b"))
	r(-0.22, -0.3, 0.44, 0.24, stone)
	r(0.08, -0.3, 0.14, 0.24, Color("5f5675"))
	rr(-0.27, -0.36, 0.54, 0.065, 0.015, Color("857c9e"))
	_e = true
	var crack := Color(0.72, 0.42, 1.0, 0.55 + 0.45 * pulse)
	l(-0.1, -0.3, -0.06, -0.22, 0.014, crack)
	l(-0.06, -0.22, -0.12, -0.15, 0.014, crack)
	l(-0.12, -0.15, -0.08, -0.07, 0.014, crack)
	l(-0.06, -0.22, 0.0, -0.19, 0.012, crack)
	l(0.12, -0.3, 0.1, -0.2, 0.012, crack)
	_e = false
	# Black candles.
	for i in 2:
		var x := -0.21 + i * 0.42
		r(x - 0.018, -0.46 + i * 0.03, 0.036, 0.1 - i * 0.03, CHAR)
		g(x, -0.5 + i * 0.03, 0.12, Color(vio[1], 0.35))
		flame(x, -0.455 + i * 0.03, 0.05, 0.1, 1.0 + i + sd, [vio[0], vio[2]])
	# The crown, a little off the stone, humming.
	var bob := sin(_t * 1.5) * 0.014
	var cy := -0.5 + bob
	o(0, -0.36, 0.1 - bob, 0.014, Color(0.1, 0.05, 0.15, 0.35))
	g(0, cy - 0.06, 0.42, Color(0.7, 0.35, 1.0, 0.25 + 0.15 * pulse))
	_e = true
	for i in 2:
		var u := fposmod(_t * 0.9 + i * 0.5, 1.0)
		var rr2 := 0.2 + u * 0.12
		var a := Color(0.8, 0.55, 1.0, 0.8 * (1.0 - u))
		arc(0, cy - 0.06, rr2, rr2 * 0.9, -0.5, 0.5, 0.014, a, 4)
		arc(0, cy - 0.06, rr2, rr2 * 0.9, PI - 0.5, PI + 0.5, 0.014, a, 4)
	_e = false
	_crown_at(cy)
	# The ravens approve.
	_crow(0.17, -0.36, 0.085, -1.0, maxf(sin(_t * 3.0 + 1.5), 0.0) * 0.02)
	_crow(0.42, 0.0, 0.1, -1.0, maxf(sin(_t * 3.0 + 3.0), 0.0) * 0.02)


## A firework's burst at (x, y), `u` (0 to 1) of the way through its life.
static func _burst(x: float, y: float, rad: float, u: float, c1: Color, c2: Color, n := 12) -> void:
	var was := _e
	_e = true
	var grow := 1.0 - pow(1.0 - u, 3.0)
	var fade := clampf((1.0 - u) * 1.8, 0.0, 1.0)
	g(x, y, rad * (0.7 + grow), Color(c1, 0.3 * fade))
	var droop := rad * 0.3 * u * u
	for i in n:
		var a := TAU * i / n + 0.2
		var cx := cos(a)
		var sy := sin(a)
		var r0 := rad * grow * 0.4
		var r1 := rad * grow
		lt(x + cx * r0, y + sy * r0 + droop * 0.4, x + cx * r1, y + sy * r1 + droop, rad * 0.035, rad * 0.1, Color(c1, fade))
		d(x + cx * r1, y + sy * r1 + droop, rad * 0.075, Color(c1.lightened(0.35), fade))
		if i % 2 == 0:
			d(x + cos(a + 0.26) * r1 * 0.6, y + sin(a + 0.26) * r1 * 0.6 + droop * 0.6, rad * 0.065, Color(c2, fade))
	_e = was


## A rocket that climbs from `from_y` to (x, y) and bursts there, over and over.
static func _firework(x: float, y: float, rad: float, period: float, off: float, c1: Color, c2: Color, from_y: float) -> void:
	var cyc := fposmod(_t / period + off, 1.0)
	if cyc < 0.2:
		var u := cyc / 0.2
		var py := lerpf(from_y, y, 1.0 - pow(1.0 - u, 2.0))
		var was := _e
		_e = true
		lt(x, py, x + sin(u * 9.0) * rad * 0.04, py + rad * 0.5 * (1.0 - u * 0.5), rad * 0.05, 0.0, Color(1, 0.9, 0.6, 0.8))
		d(x, py, rad * 0.05, Color(1, 1, 0.9))
		_e = was
	else:
		_burst(x, y, rad, (cyc - 0.2) / 0.8, c1, c2)


const FW_COLS := [Color("ff4f9a"), Color("ffb92e"), Color("35c6ff"), Color("4fd67f"), Color("a678ff"), Color("ff7a3d")]


static func _p_fireworks(sd: float, sky: bool) -> void:
	o(0, 0, 0.46, 0.055, SHADOW)
	if sky:
		_firework(-0.24, -1.12, 0.3, 2.9, 0.0 + _h(sd, 1.0), FW_COLS[int(sd) % 6], FW_COLS[(int(sd) + 1) % 6], -0.5)
		_firework(0.24, -1.4, 0.26, 3.4, 0.45 + _h(sd, 2.0), FW_COLS[(int(sd) + 2) % 6], FW_COLS[(int(sd) + 3) % 6], -0.5)
		_firework(0.02, -0.82, 0.2, 2.5, 0.7 + _h(sd, 3.0), FW_COLS[(int(sd) + 4) % 6], FW_COLS[(int(sd) + 5) % 6], -0.45)
	# Everyone says ooh at the same time.
	var xs := [-0.34, -0.14, 0.06, 0.26]
	var hs := [0.3, 0.38, 0.24, 0.34]
	var flash := maxf(sin(_t * 2.2), 0.0)
	for i in 4:
		var x: float = xs[i]
		var hh: float = hs[i]
		var c := shirt_of(sd, 2.0 + i)
		var sk := skin_of(sd, 2.0 + i)
		person(x, 0, hh, c, sk, hair_of(sd, 2.0 + i), 2, 0.3 - i * 0.2)
		if i % 2 == 1:
			arm(x + hh * 0.14, -hh * 0.5, x + hh * 0.3, -hh * 0.82 - flash * 0.01, hh * 0.11, c, sk)
		else:
			arm(x - hh * 0.14, -hh * 0.5, x - hh * 0.2, -hh * 0.3, hh * 0.11, c, sk)
	# The crate the rockets came in.
	r(0.37, -0.1, 0.11, 0.1, WOOD_L)
	l(0.37, -0.05, 0.48, -0.05, 0.012, WOOD_D)
	l(0.4, -0.1, 0.42, -0.2, 0.014, RED)
	l(0.45, -0.1, 0.46, -0.17, 0.014, Color("4d8dff"))
	t3(0.405, -0.19, 0.435, -0.2, 0.425, -0.24, RED)


## A cat with its back up: feet at (x, y), `k` its half length, facing `f`.
static func _cat(x: float, y: float, k: float, f: float, col: Color, yowl: float) -> void:
	lr(x - f * k * 0.7, y - k * 0.6, x - f * k * 0.95, y - k * 1.55, k * 0.34, col)
	hd(x, y - k * 0.15, k * 0.85, k * 0.8, col)
	r(x - k * 0.78, y - k * 0.2, k * 0.24, k * 0.2, col)
	r(x + k * 0.54, y - k * 0.2, k * 0.24, k * 0.2, col)
	var hx := x + f * k * 0.85
	var hy := y - k * 0.8
	t3(hx - k * 0.4, hy - k * 0.15, hx - k * 0.08, hy - k * 0.35, hx - k * 0.32, hy - k * 0.78, col)
	t3(hx + k * 0.4, hy - k * 0.15, hx + k * 0.08, hy - k * 0.35, hx + k * 0.32, hy - k * 0.78, col)
	d(hx, hy, k * 0.44, col)
	_e = true
	d(hx - k * 0.17, hy - k * 0.08, k * 0.1, Color("e6ff6a"))
	d(hx + k * 0.17, hy - k * 0.08, k * 0.1, Color("e6ff6a"))
	if yowl > 0.0:
		o(hx, hy + k * 0.2, k * 0.12, k * 0.08 + k * 0.1 * yowl, Color("ff7a8a"))
		for i in 3:
			var a := -0.5 + i * 0.5
			var dx := f * cos(a)
			var dy := sin(a) - 0.5
			l(hx + dx * k * 0.75, hy + dy * k * 0.75, hx + dx * k * (1.05 + 0.25 * yowl), hy + dy * k * (1.05 + 0.25 * yowl), k * 0.09, _ink(0.75))
	_e = false


static func _p_fouram(sd: float) -> void:
	o(0, 0, 0.5, 0.055, SHADOW)
	# The rockets, low over the rooftops, and a moon that was asleep.
	_firework(-0.22, -0.84, 0.2, 2.1, _h(sd, 1.0), FW_COLS[0], FW_COLS[2], -0.5)
	_firework(0.27, -0.95, 0.16, 1.7, 0.5 + _h(sd, 2.0), FW_COLS[3], FW_COLS[1], -0.5)
	_e = true
	d(-0.4, -0.97, 0.075, Color("fff1b8"))
	_e = false
	t3(-0.47, -1.0, -0.34, -1.02, -0.31, -1.16, Color("6f8fd6"))
	d(-0.3, -1.165, 0.022, WHITE)
	l(-0.44, -0.985, -0.405, -0.97, 0.012, INK)
	l(-0.39, -0.97, -0.355, -0.985, 0.012, INK)
	l(-0.415, -0.935, -0.385, -0.935, 0.012, INK)
	# Three houses, every window lit.
	var walls := [Color("7c80a8"), Color("8a79a6"), Color("6e8aa2")]
	var x0 := [-0.48, -0.16, 0.17]
	var ws := [0.31, 0.32, 0.31]
	var hs := [0.34, 0.44, 0.3]
	for i in 3:
		var x: float = x0[i]
		var w: float = ws[i]
		var hh: float = hs[i]
		r(x, -hh, w, hh, walls[i])
		t3(x - 0.02, -hh, x + w + 0.02, -hh, x + w * 0.5, -hh - 0.17, Color("4d4a6b"))
		r(x + w * 0.72, -hh - 0.15, 0.04, 0.1, Color("4d4a6b"))
		rr(x + w * 0.38, -0.13, w * 0.24, 0.13, 0.02, Color("4d4a6b"))
		for k in 2:
			var lit := fposmod(_t * 0.35 - i * 0.17 - k * 0.09, 1.0) > 0.1
			var wx := x + w * (0.16 + k * 0.46)
			_e = lit
			r(wx, -hh + 0.06, w * 0.22, 0.09, Color("ffe27a") if lit else Color("3d3b5c"))
			_e = false
			if lit:
				g(wx + w * 0.11, -hh + 0.1, 0.1, Color(1.0, 0.89, 0.48, 0.3))
			l(wx + w * 0.11, -hh + 0.06, wx + w * 0.11, -hh + 0.15, 0.008, walls[i].darkened(0.2))
	# Somebody at a window, shaking a fist.
	var shake := sin(_t * 10.0) * 0.012
	d(-0.045, -0.32, 0.03, INK)
	t3(-0.075, -0.335, -0.015, -0.335, -0.02, -0.39, INK)
	l(-0.03, -0.3, 0.0, -0.36 + shake, 0.016, INK)
	d(0.0, -0.365 + shake, 0.014, INK)
	# Every cat has an opinion.
	var y1 := 0.5 + 0.5 * sin(_t * 5.0)
	_cat(-0.3, -0.5, 0.07, 1.0, Color("3a3442"), y1)
	_cat(0.36, -0.46, 0.06, -1.0, Color("e08a3c"), 1.0 - y1)
	r(0.02, -0.1, 0.1, 0.1, STONE_D)
	r(0.01, -0.115, 0.12, 0.02, STONE)
	_cat(0.07, -0.115, 0.06, -1.0 if _h(sd, 4.0) > 0.5 else 1.0, Color("d6d0c6"), 0.5 + 0.5 * sin(_t * 5.0 + 2.0))


static func _boat(x: float, y: float, k: float, hull: Color, f: float) -> void:
	l(x, y, x, y - k * 1.5, k * 0.1, WOOD_D)
	t3(x + f * k * 0.08, y - k * 1.45, x + f * k * 0.08, y - k * 0.25, x + f * k * 0.85, y - k * 0.3, CREAM)
	t3(x - f * k * 0.08, y - k * 1.2, x - f * k * 0.08, y - k * 0.25, x - f * k * 0.55, y - k * 0.3, STONE_L)
	bw(x, y - k * 0.15, k, k * 0.5, hull)
	r(x - k, y - k * 0.2, k * 2.0, k * 0.1, hull.lightened(0.2))


static func _p_lighthouse(sd: float) -> void:
	# The sea round it.
	o(0, -0.02, 0.5, 0.075, Color("4d9fc4"))
	o(0.06, -0.025, 0.38, 0.045, Color("6fb9d6"))
	for i in 4:
		var wx := -0.36 + i * 0.25 + sin(_t * 0.8 + i * 1.7) * 0.02
		l(wx, -0.03 + (i % 2) * 0.025, wx + 0.08, -0.03 + (i % 2) * 0.025, 0.012, Color(1, 1, 1, 0.7))
	# The beam, sweeping round: long to one side, then the other, a flash as it passes over us.
	var sweep := cos(_t * 0.9)
	var bl := 0.85 * sweep
	var wide := 0.07 + 0.13 * absf(sweep)
	var ba := 0.55 if _night else 0.4
	gq(-0.1, -0.86, -0.1, -0.8, -0.1 + bl, -0.83 + wide, -0.1 + bl, -0.83 - wide,
		Color(1, 0.96, 0.6, ba), Color(1, 0.96, 0.6, ba), Color(1, 0.96, 0.6, 0.0), Color(1, 0.96, 0.6, 0.0))
	g(-0.1, -0.83, 0.2 + 0.25 * (1.0 - absf(sweep)), Color(1, 0.96, 0.6, 0.35 + 0.4 * (1.0 - absf(sweep))))
	_lh_tower()
	# Little boats, coming in safe.
	var hulls := [RED, Color("4d8dff"), GOLD, Color("2fbf71")]
	var u := fposmod(_t * 0.04 + _h(sd, 1.0), 1.0)
	_boat(0.44 - u * 0.2, -0.035 + sin(_t * 1.6) * 0.008, 0.06, hulls[int(sd) % 4], -1.0)
	_boat(0.24 - u * 0.1, -0.005 + sin(_t * 1.6 + 2.0) * 0.008, 0.075, hulls[(int(sd) + 1) % 4], -1.0)
	_boat(-0.42 + u * 0.06, -0.01 + sin(_t * 1.6 + 4.0) * 0.008, 0.05, hulls[(int(sd) + 2) % 4], 1.0)


static func _crate(x: float, y: float, k: float, tilt: float) -> void:
	var c := cos(tilt) * k
	var sn := sin(tilt) * k
	var cx := x
	var cy := y - k
	q(cx - c + sn, cy - sn - c, cx + c + sn, cy + sn - c, cx + c - sn, cy + sn + c, cx - c - sn, cy - sn + c, Color("b98a55"))
	l(cx - c * 0.9 + sn * 0.75, cy - sn * 0.9 - c * 0.75, cx + c * 0.9 + sn * 0.75, cy + sn * 0.9 - c * 0.75, k * 0.16, Color("8f6740"))
	l(cx - c * 0.9 - sn * 0.75, cy - sn * 0.9 + c * 0.75, cx + c * 0.9 - sn * 0.75, cy + sn * 0.9 + c * 0.75, k * 0.16, Color("8f6740"))
	# The label: addressed to you.
	q(cx - c * 0.55 + sn * 0.4, cy - sn * 0.55 - c * 0.4, cx + c * 0.55 + sn * 0.4, cy + sn * 0.55 - c * 0.4,
		cx + c * 0.55 - sn * 0.35, cy + sn * 0.55 + c * 0.35, cx - c * 0.55 - sn * 0.35, cy - sn * 0.55 + c * 0.35, CREAM)
	l(cx - c * 0.4 + sn * 0.15, cy - sn * 0.4 - c * 0.15, cx + c * 0.15 + sn * 0.15, cy + sn * 0.15 - c * 0.15, k * 0.1, STONE_D)
	l(cx - c * 0.4 - sn * 0.1, cy - sn * 0.4 + c * 0.1, cx + c * 0.3 - sn * 0.1, cy + sn * 0.3 + c * 0.1, k * 0.1, STONE_D)
	d(cx + c * 0.36 + sn * 0.18, cy + sn * 0.36 - c * 0.18, k * 0.13, RED)


static func _p_wreckers(sd: float) -> void:
	if _h(sd, 1.0) > 0.5:
		_f = -1.0
	var rock := Color("454152")
	var rock_l := Color("605b72")
	o(0, -0.02, 0.5, 0.08, Color("2f6f7a"))
	o(-0.08, -0.03, 0.36, 0.045, Color("3f8791"))
	# What's left of a ship.
	var sway := sin(_t * 0.9) * 0.01
	hdr(-0.25, -0.03, 0.17, 0.12, -0.25, WOOD_D)
	l(-0.33, -0.03, -0.44 + sway, -0.66, 0.03, WOOD_D)
	l(-0.5 + sway, -0.5, -0.3 + sway, -0.56, 0.022, WOOD_D)
	q(-0.49 + sway, -0.5, -0.31 + sway, -0.55, -0.3 + sway * 2.0, -0.33, -0.44 + sway * 2.0, -0.36, Color(0.9, 0.87, 0.8, 0.9))
	t3(-0.44 + sway * 2.0, -0.36, -0.3 + sway * 2.0, -0.33, -0.39 + sway * 3.0, -0.26, Color(0.9, 0.87, 0.8, 0.9))
	l(-0.13, -0.03, -0.03, -0.44, 0.026, WOOD_D)
	t3(-0.045, -0.43, -0.015, -0.44, -0.01, -0.5, WOOD_D)
	l(-0.1, -0.33, 0.02, -0.3, 0.018, WOOD_D)
	l(0.02, -0.3, 0.02 + sway * 2.0, -0.18, 0.008, STONE_L)
	# The rocks, and the false light on them.
	t3(-0.02, -0.02, 0.34, -0.02, 0.17, -0.32, rock)
	t3(0.17, -0.32, 0.34, -0.02, 0.22, -0.02, rock_l)
	t3(0.2, -0.02, 0.42, -0.02, 0.33, -0.17, rock)
	t3(-0.28, -0.02, -0.14, -0.02, -0.2, -0.13, rock)
	l(0.16, -0.3, 0.2, -0.66, 0.022, CHAR)
	l(0.2, -0.65, 0.3, -0.68, 0.018, CHAR)
	var swing := sin(_t * 1.4) * 0.02
	l(0.3, -0.68, 0.3 + swing, -0.61, 0.008, CHAR)
	g(0.3 + swing, -0.56, 0.36, Color(0.82, 1.0, 0.4, 0.3 + 0.1 * sin(_t * 5.0)))
	rr(0.265 + swing, -0.62, 0.07, 0.1, 0.015, CHAR)
	_e = true
	rr(0.277 + swing, -0.605, 0.046, 0.07, 0.01, Color("dcff6e"))
	_e = false
	for i in 3:
		var fx: float = [-0.3, 0.05, 0.3][i]
		arc(fx, -0.02, 0.09, 0.025, PI, TAU, 0.014, Color(1, 1, 1, 0.75), 4)
	# Crates washing up.
	o(0.34, -0.005, 0.17, 0.035, Color("e3cf9c"))
	_crate(0.4, -0.01, 0.065, 0.12)
	_crate(0.27, -0.005, 0.045, -0.2)
	_crate(-0.02, 0.0 + sin(_t * 1.5) * 0.008, 0.05, 0.35 + sin(_t * 1.5) * 0.08)
	arc(-0.02, -0.01, 0.07, 0.02, 0.0, PI, 0.012, Color(1, 1, 1, 0.7), 4)
	_f = 1.0


static func _p_hatchling(sd: float) -> void:
	var pal: Array = AnimeFire.TIERS[0]
	var gcol := Color("6cc79a")
	o(0, 0, 0.5, 0.06, SHADOW)
	# It's very careful: there's an extinguisher, just in case.
	rr(-0.47, -0.17, 0.07, 0.17, 0.02, RED)
	r(-0.455, -0.2, 0.04, 0.035, CHAR)
	l(-0.42, -0.19, -0.38, -0.15, 0.012, CHAR)
	r(-0.47, -0.11, 0.07, 0.03, CREAM)
	# The dragon: small, sat up, tongue out in concentration.
	_dragonling()
	# The stick, the marshmallow, and the smallest flame it can manage.
	lr(-0.06, -0.24, 0.05, -0.25, 0.05, gcol)
	l(0.04, -0.25, 0.3, -0.36, 0.014, WOOD_D)
	g(0.22, -0.39, 0.16, Color(pal[0], 0.3))
	flame(0.125, -0.385, 0.06, 0.14 + 0.03 * sin(_t * 2.0), 2.0 + sd, [pal[0], pal[2]], 1.0, 0.1)
	rr(0.27, -0.4, 0.06, 0.06, 0.02, CREAM)
	r(0.275, -0.4, 0.05, 0.016, Color("e9c58a"))
	# The children it's toasting for.
	var c1 := shirt_of(sd, 2.0)
	var c2 := shirt_of(sd, 3.0)
	person(0.4, -0.01, 0.28, c1, skin_of(sd, 2.0), hair_of(sd, 2.0), 2, -0.9, true)
	var hop := absf(sin(_t * 2.6)) * 0.012
	person(0.24, -hop, 0.22, c2, skin_of(sd, 3.0), hair_of(sd, 3.0), 0, -0.4)
	arm(0.21, -0.1 - hop, 0.17, -0.19 - hop, 0.03, c2, skin_of(sd, 3.0))
	arm(0.27, -0.1 - hop, 0.31, -0.19 - hop, 0.03, c2, skin_of(sd, 3.0))
	# What it came out of.
	bw(-0.33, -0.045, 0.055, 0.045, CREAM)
	t3(-0.385, -0.045, -0.35, -0.045, -0.37, -0.08, CREAM)
	t3(-0.34, -0.045, -0.3, -0.045, -0.32, -0.085, CREAM)
	d(-0.34, -0.025, 0.01, Color("8fd1c0"))


static func _helm(x: float, y: float, k: float, plume: Color, tilt := 0.0) -> void:
	var steel := Color("c3cad8")
	hdr(x, y, k, k * 1.25, tilt, steel)
	hdr(x - k * 0.15, y - k * 0.2, k * 0.5, k * 0.7, tilt, Color("dfe4ee"))
	l(x - k * 0.7 * cos(tilt), y - k * 0.35 - k * 0.7 * sin(tilt), x + k * 0.7 * cos(tilt), y - k * 0.35 + k * 0.7 * sin(tilt), k * 0.2, INK)
	orot(x + sin(tilt) * k * 1.3, y - cos(tilt) * k * 1.3, k * 0.22, k * 0.5, tilt, plume)


## A capital Z, drawn (a sleeper's).
static func _zed(x: float, y: float, k: float, col: Color) -> void:
	l(x - k, y - k, x + k, y - k, k * 0.42, col)
	l(x + k, y - k, x - k, y + k, k * 0.42, col)
	l(x - k, y + k, x + k, y + k, k * 0.42, col)


static func _p_knights(sd: float) -> void:
	var red := Color("cc5248")
	var red_d := Color("a8403c")
	var steel := Color("9aa3b5")
	var breath := sin(_t * 1.1)
	o(0, 0, 0.5, 0.06, SHADOW)
	# The heap: helmets, shields, a breastplate or two, somebody's sword.
	hd(-0.08, 0, 0.4, 0.2, steel)
	hd(0.12, 0, 0.24, 0.14, Color("848da0"))
	l(-0.4, -0.02, -0.3, -0.42, 0.026, Color("dfe4ee"))
	l(-0.42, -0.14, -0.3, -0.17, 0.03, GOLD_D)
	d(-0.42, -0.03, 0.022, GOLD_D)
	_helm(-0.33, -0.02, 0.07, RED, -0.3)
	_helm(-0.02, -0.02, 0.075, Color("4d8dff"), 0.15)
	_helm(0.2, -0.01, 0.06, GOLD, 0.5)
	d(-0.17, -0.07, 0.075, Color("4d8dff"))
	r(-0.185, -0.14, 0.03, 0.14, CREAM)
	r(-0.24, -0.085, 0.14, 0.03, CREAM)
	rr(0.06, -0.15, 0.13, 0.12, 0.04, Color("b3bccb"))
	l(0.08, -0.12, 0.17, -0.12, 0.012, steel)
	# The dragon, asleep on top of it, and fat.
	arc(0.2, -0.2, 0.17, 0.12, -PI * 0.35, PI * 0.7, 0.07, red, 6)
	t3(0.24, -0.07, 0.32, -0.12, 0.2, -0.02, red_d)
	_helm(0.19, -0.06, 0.045, RED, 2.2)
	t3(-0.02, -0.52, 0.2, -0.48, 0.12, -0.62 - breath * 0.01, red_d)
	for i in 4:
		t3(-0.14 + i * 0.09, -0.5 - breath * 0.012, -0.07 + i * 0.09, -0.5 - breath * 0.012, -0.105 + i * 0.09, -0.57 - breath * 0.012, red_d)
	o(0.02, -0.33 - breath * 0.006, 0.3, 0.19 + breath * 0.012, red)
	o(0.04, -0.27, 0.22, 0.12 + breath * 0.008, Color("f3cfa2"))
	for i in 3:
		arc(0.04, -0.27, 0.2 - i * 0.03, 0.1 - i * 0.03 + breath * 0.006, PI * 0.2, PI * 0.8, 0.008, Color("dcb184"), 4)
	o(-0.16, -0.17, 0.07, 0.04, red_d)
	o(-0.3, -0.3, 0.13, 0.1, red)
	o(-0.4, -0.27, 0.08, 0.06, red)
	t3(-0.3, -0.39, -0.24, -0.39, -0.25, -0.47, CREAM)
	t3(-0.22, -0.37, -0.17, -0.35, -0.16, -0.44, CREAM)
	arc(-0.3, -0.32, 0.035, 0.025, 0.1, PI - 0.1, 0.014, INK, 3)
	d(-0.45, -0.285, 0.012, red_d)
	puffs(3, -0.47, -0.3, 0.3, 0.03, Color(0.75, 0.73, 0.78, 0.6), sd, 0.06)
	_e = true
	for i in 3:
		var u := fposmod(_t * 0.25 + i / 3.0, 1.0)
		_zed(-0.2 + u * 0.14 + i * 0.01, -0.55 - u * 0.3, 0.018 + u * 0.022, _ink(sin(PI * u) * 0.85))
	_e = false
	# The sign.
	l(0.37, 0, 0.37, -0.36, 0.028, WOOD_D)
	rr(0.22, -0.5, 0.29, 0.18, 0.02, WOOD_D)
	rr(0.23, -0.49, 0.27, 0.16, 0.015, Color("e9d3a8"))
	if _s * 0.052 >= 6.0:
		tx(0.365, -0.425, "KNIGHTS", 0.052, INK)
		tx(0.365, -0.365, "WANTED", 0.052, RED.darkened(0.15))
	else:
		l(0.26, -0.44, 0.47, -0.44, 0.022, INK)
		l(0.28, -0.385, 0.45, -0.385, 0.022, RED.darkened(0.15))


## A capybara's head, facing `f`, its chin at (x, y); `k` is half its length.
static func _capy_head(x: float, y: float, k: float, f: float, fur: Color) -> void:
	rr(x - k, y - k * 1.1, k * 2.0, k * 1.1, k * 0.42, fur)
	rr(x + f * k * 0.35 - k * 0.5, y - k * 0.9, k * 1.0, k * 0.9, k * 0.34, fur.darkened(0.12))
	d(x - f * k * 0.6, y - k * 1.1, k * 0.2, fur.darkened(0.2))
	d(x + f * k * 0.62, y - k * 0.62, k * 0.07, INK)
	arc(x - f * k * 0.1, y - k * 0.68, k * 0.18, k * 0.12, 0.2, PI - 0.2, k * 0.11, INK, 3)


static func _p_springs(sd: float) -> void:
	var fur := Color("b88458")
	var water := Color("7fd6d0")
	o(0, 0, 0.5, 0.06, SHADOW)
	# A sign with the hot spring mark on it (drawn).
	l(-0.4, -0.1, -0.4, -0.5, 0.024, WOOD_D)
	rr(-0.49, -0.62, 0.18, 0.17, 0.02, CREAM)
	bw(-0.4, -0.52, 0.055, 0.04, RED)
	for i in 3:
		arc(-0.435 + i * 0.035, -0.56, 0.012, 0.025, PI * 0.5, PI * 1.5, 0.012, RED, 3)
	# The pool, stones round the far side first.
	for i in 7:
		var a := PI + PI * (i + 0.5) / 7.0
		o(cos(a) * 0.44 - 0.0, -0.11 + sin(a) * 0.1, 0.075, 0.05, STONE_D if i % 2 == 0 else STONE)
	o(0, -0.1, 0.42, 0.1, water.darkened(0.12))
	o(0, -0.095, 0.38, 0.085, water)
	o(-0.1, -0.11, 0.2, 0.04, Color("a9ebe4"))
	# One in to the chin, with an orange on its head.
	var bob := sin(_t * 0.9) * 0.006
	hd(-0.2, -0.1 + bob, 0.13, 0.07, fur)
	_capy_head(-0.06, -0.09 + bob, 0.085, 1.0, fur)
	d(-0.08, -0.215 + bob, 0.036, Color("ffab3d"))
	orot(-0.065, -0.255 + bob, 0.02, 0.01, -0.5, LEAF)
	arc(-0.1, -0.095, 0.2, 0.03, 0.1, PI - 0.1, 0.01, Color(1, 1, 1, 0.8), 6)
	# A little one, only its head showing.
	_capy_head(0.14, -0.065 + sin(_t * 0.9 + 2.0) * 0.006, 0.05, -1.0, fur.lightened(0.08))
	arc(0.14, -0.065, 0.085, 0.02, 0.1, PI - 0.1, 0.008, Color(1, 1, 1, 0.8), 4)
	# The near stones.
	for i in 7:
		var a := PI * (i + 0.5) / 7.0
		o(cos(a) * 0.44, -0.1 + sin(a) * 0.1, 0.08, 0.052, STONE if i % 2 == 0 else STONE_L)
		o(cos(a) * 0.44 - 0.02, -0.115 + sin(a) * 0.1, 0.04, 0.02, STONE_L)
	# One out of the water, in a towel, towel on its head.
	var towel := _pick([Color("ff9fb2"), Color("9bd0ff"), Color("ffe08a"), Color("b9f0c8")], sd, 2.0)
	o(0.36, -0.02, 0.1, 0.03, fur.darkened(0.15))
	rr(0.26, -0.3, 0.2, 0.28, 0.08, CREAM)
	r(0.26, -0.2, 0.2, 0.035, towel)
	r(0.26, -0.13, 0.2, 0.02, towel)
	_capy_head(0.33, -0.27, 0.095, -1.0, fur)
	hd(0.35, -0.355, 0.085, 0.075, CREAM)
	d(0.37, -0.43, 0.035, CREAM)
	l(0.27, -0.365, 0.43, -0.365, 0.016, towel)
	# A bucket.
	q(-0.32, -0.1, -0.2, -0.1, -0.215, 0.0, -0.305, 0.0, WOOD_L)
	r(-0.32, -0.085, 0.12, 0.016, WOOD_D)
	r(-0.312, -0.035, 0.104, 0.014, WOOD_D)
	# Nobody is in a hurry.
	puffs(5, -0.05, -0.2, 0.6, 0.07, Color(1, 1, 1, 0.5 if not _night else 0.28), sd, 0.12)


static func _spike(x: float, y: float, w: float, h: float, lean: float) -> void:
	t3(x - w * 0.5, y, x + w * 0.5, y, x + lean, y - h, Color("2a2438"))
	t3(x - w * 0.5, y, x - w * 0.12, y, x + lean, y - h, Color("6a5a9a"))
	l(x + w * 0.05, y - h * 0.1, x + lean * 0.8 + w * 0.06, y - h * 0.7, w * 0.08, Color(1, 1, 1, 0.28))


static func _p_moat(sd: float) -> void:
	var hot: Array = AnimeFire.TIERS[1]
	var wall := Color("4f4960")
	var wall_d := Color("3e384e")
	o(0, 0, 0.5, 0.065, SHADOW)
	_spike(-0.43, -0.07, 0.1, 0.34, -0.03)
	_spike(-0.33, -0.08, 0.08, 0.2, 0.02)
	_spike(0.44, -0.07, 0.1, 0.38, 0.03)
	_spike(0.33, -0.08, 0.08, 0.22, -0.02)
	# The keep. It's looking at you.
	r(-0.16, -0.56, 0.32, 0.5, wall)
	r(0.06, -0.56, 0.1, 0.5, wall_d)
	for i in 4:
		r(-0.18 + i * 0.095, -0.62, 0.065, 0.07, wall if i < 3 else wall_d)
	_e = true
	var glare := Color(1.0, 0.45, 0.15, 0.75 + 0.25 * sin(_t * 2.0))
	q(-0.11, -0.5, -0.03, -0.465, -0.03, -0.44, -0.11, -0.46, glare)
	q(0.11, -0.5, 0.03, -0.465, 0.03, -0.44, 0.11, -0.46, glare)
	_e = false
	# The drawbridge, up, and chained that way.
	rr(-0.1, -0.4, 0.2, 0.34, 0.03, WOOD_D)
	for i in 3:
		l(-0.05 + i * 0.05, -0.39, -0.05 + i * 0.05, -0.07, 0.008, Color("57382a"))
	l(-0.13, -0.4, 0.13, -0.1, 0.022, STONE_L)
	l(0.13, -0.4, -0.13, -0.1, 0.022, STONE_L)
	for i in 5:
		d(lerpf(-0.13, 0.13, i / 4.0), lerpf(-0.4, -0.1, i / 4.0), 0.016, STONE_D)
		d(lerpf(0.13, -0.13, i / 4.0), lerpf(-0.4, -0.1, i / 4.0), 0.016, STONE_D)
	arc(0, -0.275, 0.03, 0.04, PI, TAU, 0.016, STONE_L, 4)
	rr(-0.045, -0.28, 0.09, 0.08, 0.015, GOLD)
	d(0, -0.245, 0.012, INK)
	# The moat.
	o(0, -0.035, 0.5, 0.085, CHAR)
	go(0, -0.06, 0.6, 0.2, Color(hot[1], 0.3 if _night else 0.18))
	_e = true
	o(0, -0.035, 0.45, 0.062, Color("ff5a1f"))
	o(0.05, -0.04, 0.34, 0.04, Color("ff9a1f"))
	for i in 3:
		var bx := sin(_t * 0.3 + i * 2.2) * 0.25
		o(bx, -0.035 - (i % 2) * 0.012, 0.09, 0.016, Color("ffe14d"))
	for i in 4:
		var u := fposmod(_t * 0.5 + _h(i, sd + 1.0), 1.0)
		var bx := (_h(i, sd + 2.0) - 0.5) * 0.7
		d(bx, -0.04 - u * 0.03, 0.006 + 0.022 * u, Color(1.0, 0.88, 0.3, 1.0 - u))
	_e = false
	flame(-0.3, -0.03, 0.07, 0.12, 1.0 + sd, [hot[0], hot[2]])
	flame(0.26, -0.025, 0.06, 0.1, 2.0 + sd, [hot[0], hot[2]])
	_spike(-0.14, 0.0, 0.06, 0.12, -0.01)
	_spike(0.1, 0.0, 0.07, 0.15, 0.015)
	# No visitors. Ever.
	l(0.3, 0.0, 0.3, -0.2, 0.02, CHAR)
	d(0.3, -0.25, 0.075, RED)
	d(0.3, -0.25, 0.056, WHITE)
	d(0.3, -0.275, 0.016, INK)
	rr(0.284, -0.262, 0.032, 0.045, 0.008, INK)
	l(0.26, -0.29, 0.34, -0.21, 0.02, RED)


## A plain cartoon sun.
static func _sun(x: float, y: float, rad: float, body: Color, rays: Color, spin: float) -> void:
	g(x, y, rad * 2.8, Color(rays, 0.32))
	var was := _e
	_e = true
	for i in 10:
		var a := TAU * i / 10.0 + spin
		t3(x + cos(a - 0.22) * rad * 1.08, y + sin(a - 0.22) * rad * 1.08, x + cos(a + 0.22) * rad * 1.08, y + sin(a + 0.22) * rad * 1.08,
			x + cos(a) * rad * (1.55 + 0.08 * sin(_t * 2.0 + i)), y + sin(a) * rad * (1.55 + 0.08 * sin(_t * 2.0 + i)), rays)
	d(x, y, rad, body)
	d(x - rad * 0.12, y - rad * 0.12, rad * 0.74, body.lightened(0.3))
	d(x - rad * 0.32, y - rad * 0.32, rad * 0.26, Color(1, 1, 1, 0.7))
	_e = was


## A sunflower rooted at (x, y), `h` tall, its head turned `look` (-1 left to 1 right).
static func _sunflower(x: float, y: float, h: float, look: float, sweat: bool) -> void:
	var hx := x + look * h * 0.1
	var hy := y - h
	l(x, y, x + look * h * 0.03, y - h * 0.5, h * 0.05, LEAF_D)
	l(x + look * h * 0.03, y - h * 0.5, hx, hy, h * 0.05, LEAF_D)
	orot(x - h * 0.13, y - h * 0.35, h * 0.14, h * 0.055, 0.5, LEAF)
	orot(x + h * 0.14, y - h * 0.5, h * 0.14, h * 0.055, -0.5, LEAF)
	var squash := 1.0 - 0.3 * absf(look)
	for i in 10:
		var a := TAU * i / 10.0
		orot(hx + cos(a) * h * 0.2 * squash, hy + sin(a) * h * 0.2, h * 0.1, h * 0.055, a, Color("ffc93c"))
	o(hx, hy, h * 0.15 * squash, h * 0.15, Color("7a4f2c"))
	o(hx + look * h * 0.02, hy - h * 0.01, h * 0.1 * squash, h * 0.1, Color("94633a"))
	d(hx + look * h * 0.07 - h * 0.045 * squash, hy - h * 0.02, h * 0.022, INK)
	d(hx + look * h * 0.07 + h * 0.045 * squash, hy - h * 0.02, h * 0.022, INK)
	if sweat:
		var u := fposmod(_t * 0.5, 1.0)
		d(hx - h * 0.22, hy - h * 0.1 + u * h * 0.2, h * 0.03, Color(0.55, 0.8, 1.0, 1.0 - u))


static func _p_summer(sd: float, sky: bool) -> void:
	o(0, 0, 0.44, 0.055, SHADOW)
	if sky:
		_sun(-0.3, -0.98, 0.13, Color("ffc23d"), Color("ffab2e"), _t * 0.2)
		_sun(0.3, -1.22, 0.1, Color("ff9f5a"), Color("ff7a59"), -_t * 0.25)
	# The sunflowers can't decide.
	for i in 3:
		var x: float = [-0.28, 0.02, 0.3][i]
		var hh: float = [0.44, 0.56, 0.38][i] * (0.92 + 0.16 * _h(sd, 1.0 + i))
		var look := clampf(sin(_t * 0.7 + i * 2.1 + sd) * 2.2, -1.0, 1.0)
		_sunflower(x, 0, hh, look, i == 1)
	for i in 5:
		var gx := -0.4 + i * 0.2
		l(gx, 0, gx - 0.02, -0.06, 0.012, LEAF)
		l(gx + 0.02, 0, gx + 0.04, -0.05, 0.012, LEAF_D)


## A black sun with a burning rim.
static func _black_sun(x: float, y: float, rad: float) -> void:
	var hot: Array = AnimeFire.TIERS[1]
	g(x, y, rad * 3.2, Color(hot[0], 0.3))
	g(x, y, rad * 1.9, Color(hot[1], 0.45))
	for i in 10:
		var a := TAU * i / 10.0 + _t * 0.08
		flame(x + cos(a) * rad * 0.84, y + sin(a) * rad * 0.84, rad * 0.62, rad * (0.62 + 0.16 * sin(_t * 1.6 + i * 2.2)), 1.0 + i, [hot[0], hot[1]], cos(a), sin(a))
	var was := _e
	_e = true
	d(x, y, rad * 1.04, Color("ffe14d"))
	d(x, y, rad, Color("1b1522"))
	arc(x, y, rad * 0.8, rad * 0.8, PI * 1.1, PI * 1.45, rad * 0.06, Color(0.5, 0.4, 0.65, 0.55), 5)
	_e = was


static func _p_eclipse(sd: float, sky: bool) -> void:
	o(0, 0, 0.46, 0.055, SHADOW)
	if sky:
		_black_sun(0.05, -1.16, 0.19)
	# A dead tree, and the crows who knew.
	l(-0.33, 0, -0.29, -0.46, 0.05, CHAR)
	l(-0.3, -0.34, 0.46, -0.4, 0.035, CHAR)
	l(-0.29, -0.44, -0.4, -0.6, 0.025, CHAR)
	l(-0.29, -0.46, -0.2, -0.66, 0.025, CHAR)
	l(-0.2, -0.66, -0.12, -0.7, 0.016, CHAR)
	l(0.3, -0.385, 0.38, -0.5, 0.018, CHAR)
	l(-0.36, -0.53, -0.46, -0.52, 0.014, CHAR)
	for i in 4:
		var x: float = [-0.12, 0.05, 0.2, 0.4][i]
		var y := -0.355 - (x + 0.3) * 0.079 - 0.012
		var nod := maxf(sin(_t * 2.0 + i * 1.3), 0.0) * 0.012
		_crow(x, y, 0.115 if i != 2 else 0.095, 1.0 if x < 0.05 else -1.0, -nod, 1.0, _h(sd, 3.0 + i) > 0.45 or i == 1)
	_crow(-0.44, 0.0, 0.1, 1.0, 0.0, 1.0, true)


## The cursed crown, centred over x = 0 with its band at `cy`.
static func _crown_at(cy: float) -> void:
	var iron := Color("2f2a3d")
	var xs := [-0.11, -0.055, 0.0, 0.055, 0.11]
	var hs := [0.09, 0.07, 0.15, 0.07, 0.09]
	for i in 5:
		var x: float = xs[i]
		t3(x - 0.03, cy - 0.04, x + 0.03, cy - 0.04, x * 1.25, cy - 0.04 - hs[i], iron)
	rr(-0.13, cy - 0.06, 0.26, 0.07, 0.012, iron)
	r(-0.13, cy - 0.005, 0.26, 0.014, GOLD_D)
	l(-0.12, cy - 0.05, 0.12, cy - 0.05, 0.008, Color("5a5070"))
	_e = true
	d(0, cy - 0.028, 0.026, Color("d58bff"))
	d(-0.006, cy - 0.034, 0.01, WHITE)
	d(-0.075, cy - 0.028, 0.012, Color("7dffb0"))
	d(0.075, cy - 0.028, 0.012, Color("7dffb0"))
	_e = false


## The lighthouse's rock and tower (about x = -0.1), without its sea or its beam.
static func _lh_tower() -> void:
	hd(-0.1, -0.02, 0.27, 0.13, STONE_D)
	hd(-0.14, -0.03, 0.2, 0.11, STONE)
	hd(0.1, -0.02, 0.1, 0.06, STONE_D)
	q(-0.2, -0.1, 0.0, -0.1, -0.035, -0.76, -0.165, -0.76, CREAM)
	for i in 2:
		var v0 := 0.16 + i * 0.4
		var v1 := v0 + 0.2
		q(lerpf(-0.2, -0.165, v0), lerpf(-0.1, -0.76, v0), lerpf(0.0, -0.035, v0), lerpf(-0.1, -0.76, v0),
			lerpf(0.0, -0.035, v1), lerpf(-0.1, -0.76, v1), lerpf(-0.2, -0.165, v1), lerpf(-0.1, -0.76, v1), RED)
	q(-0.06, -0.1, 0.0, -0.1, -0.035, -0.76, -0.075, -0.76, Color(0.2, 0.1, 0.2, 0.14))
	rr(-0.13, -0.19, 0.06, 0.09, 0.03, Color("4a4f6a"))
	r(-0.115, -0.5, 0.03, 0.05, Color("4a4f6a"))
	r(-0.22, -0.79, 0.24, 0.035, Color("4a4f6a"))
	_e = true
	r(-0.155, -0.9, 0.11, 0.11, Color("fff3b0"))
	d(-0.1, -0.845, 0.035, WHITE)
	_e = false
	l(-0.155, -0.9, -0.155, -0.79, 0.012, Color("4a4f6a"))
	l(-0.045, -0.9, -0.045, -0.79, 0.012, Color("4a4f6a"))
	t3(-0.185, -0.9, -0.015, -0.9, -0.1, -1.0, RED)
	d(-0.1, -1.0, 0.016, GOLD)


## The baby dragon, sat up, tongue out in concentration (it sits a little left of the pen).
static func _dragonling() -> void:
	var gcol := Color("6cc79a")
	var gd := Color("4fae86")
	var belly := Color("f8eaa8")
	arc(-0.27, -0.07, 0.11, 0.07, PI * 0.1, PI * 1.25, 0.055, gcol, 6)
	t3(-0.4, -0.13, -0.33, -0.19, -0.42, -0.23, gd)
	var flap := sin(_t * 3.0) * 0.03
	t3(-0.2, -0.26, -0.37, -0.42 - flap, -0.22, -0.16, gd)
	t3(-0.25, -0.3, -0.33, -0.3 - flap, -0.25, -0.2, gcol)
	o(-0.19, -0.02, 0.065, 0.03, gd)
	o(-0.05, -0.02, 0.065, 0.03, gd)
	o(-0.13, -0.17, 0.135, 0.165, gcol)
	o(-0.1, -0.15, 0.085, 0.125, belly)
	l(-0.15, -0.2, -0.05, -0.2, 0.008, Color("e6d28a"))
	l(-0.16, -0.14, -0.04, -0.14, 0.008, Color("e6d28a"))
	t3(-0.18, -0.5, -0.13, -0.53, -0.2, -0.6, CREAM)
	t3(-0.1, -0.53, -0.05, -0.52, -0.06, -0.62, CREAM)
	o(-0.08, -0.42, 0.14, 0.115, gcol)
	o(0.04, -0.385, 0.09, 0.07, gcol)
	d(0.09, -0.41, 0.012, gd)
	d(-0.03, -0.455, 0.045, WHITE)
	d(-0.012, -0.445, 0.026, INK)
	d(-0.02, -0.46, 0.01, WHITE)
	l(-0.08, -0.52, -0.0, -0.5, 0.014, gd)
	o(-0.1, -0.38, 0.03, 0.02, Color(1.0, 0.6, 0.65, 0.6))
	d(0.03, -0.335, 0.018, Color("ff8fa3"))


# ------------------------------------------------------------------------------------------ on the board

## The lawn's colours along the mood, by day and by night, as [how far, grass, grass_alt, yard, tree,
## tree_hi] stops (the start of each is Palette's own). Kind: mint and dewy, the trees turning teal, then
## lilac, then blossom-pink (straight from green to pink would pass through mud). Wicked: ash-grey grass
## with a bruise in its shadows, and bare dark trees. Always paler and greyer than a green house or parcel,
## and well clear of the road's slate.
const _GROUND_KIND_DAY := [
	[0.5, Color("a7dfa8"), Color("9bd69d"), Color("c7eec5"), Color("63bd9c"), Color("8fdcb8")],
	[0.75, Color("a6e2b7"), Color("99d8ab"), Color("c8f1d3"), Color("b7a3e6"), Color("d3c4f5")],
	[1.0, Color("a6e4c4"), Color("98dab8"), Color("c9f3df"), Color("f0a3c2"), Color("ffc6da")]]
const _GROUND_EVIL_DAY := [
	[0.5, Color("aec996"), Color("a6bf93"), Color("c6d9b1"), Color("577a5c"), Color("74926f")],
	[1.0, Color("b5b8a2"), Color("aca8a4"), Color("c8c9b8"), Color("4f4456"), Color("6d6074")]]
const _GROUND_KIND_NIGHT := [
	[0.5, Color("2d6259"), Color("285951"), Color("3a7466"), Color("2a6a62"), Color("3c8a7c")],
	[0.75, Color("2c6660"), Color("275c57"), Color("39786d"), Color("5a4f8c"), Color("7566ad")],
	[1.0, Color("2b6a66"), Color("275f5d"), Color("387c74"), Color("8a4f78"), Color("a9648f")]]
const _GROUND_EVIL_NIGHT := [
	[0.5, Color("3d5642"), Color("38503f"), Color("4a664e"), Color("1e2f2c"), Color("2d413f")],
	[1.0, Color("4b5339"), Color("454843"), Color("596148"), Color("1d1a22"), Color("2e2836")]]
const _GROUND_KEYS := ["grass", "grass_alt", "yard", "tree", "tree_hi"]


## The board's lawn in a world of this mood: {"grass", "grass_alt", "yard", "tree", "tree_hi"}, the same
## roles as Palette's. Exactly Palette's own colours at mood 0.
static func ground(mood: float, night: bool) -> Dictionary:
	var from: Array = [Palette.GRASS, Palette.GRASS_ALT, Palette.YARD, Palette.TREE, Palette.TREE_HI]
	if night != Palette.night:
		var base: Dictionary = Palette._NIGHT if night else Palette._DAY
		from = [base["GRASS"], base["GRASS_ALT"], base["YARD"], base["TREE"], base["TREE_HI"]]
	var stops: Array = (_GROUND_KIND_NIGHT if night else _GROUND_KIND_DAY) if mood > 0.0 else (_GROUND_EVIL_NIGHT if night else _GROUND_EVIL_DAY)
	var k := clampf(absf(mood), 0.0, 1.0)
	var at := 0.0
	var out := {}
	for stop in stops:
		if k <= 0.0:
			break
		var u := clampf((k - at) / (float(stop[0]) - at), 0.0, 1.0)
		for i in 5:
			var c: Color = from[i]
			from[i] = c.lerp(stop[i + 1], u)
		if k <= float(stop[0]):
			break
		at = float(stop[0])
	for i in 5:
		out[_GROUND_KEYS[i]] = from[i]
	return out


static var _stack: Array = []


## Move the pen to (x, y) and scale it by k, till _unsub().
static func _sub(x: float, y: float, k: float) -> void:
	_stack.append(_o)
	_stack.append(_s)
	_o = _pt(x, y)
	_s *= k


static func _unsub() -> void:
	_s = _stack.pop_back()
	_o = _stack.pop_back()


## A prop boiled down to one small thing for an empty lawn tile on the board: centred on `c`, inside a
## circle `s` across, standing the way the board's own benches and lamp posts do.
static func draw_tile_prop(ci: CanvasItem, id: String, c: Vector2, s: float, t: float, seed := 0) -> void:
	_begin(ci, c + Vector2(0.0, s * 0.36), s, t)
	var sd := float(seed)
	var pal: Array = AnimeFire.TIERS[0]
	match id:
		"smores":
			o(0, 0, 0.36, 0.07, SHADOW)
			_log(-0.3, -0.05, 0.06, -0.05, 0.1, WOOD)
			var c1 := shirt_of(sd, 2.0)
			var s1 := skin_of(sd, 2.0)
			person(-0.12, -0.09, 0.56, c1, s1, hair_of(sd, 2.0), 0, 0.9, true)
			flame(0.28, -0.03, 0.15, 0.24, 1.0 + sd, [pal[0], pal[2]])
			arm(-0.06, -0.3, 0.04, -0.27, 0.06, c1, s1)
			l(0.04, -0.27, 0.26, -0.42, 0.02, WOOD_D)
			rr(0.23, -0.5, 0.09, 0.09, 0.03, CREAM)
		"firstaid":
			o(0, 0, 0.38, 0.07, SHADOW)
			_aid_tent(0, 0.6, 0.58, 0.0, true)
		"cookout":
			o(0, 0, 0.3, 0.06, SHADOW)
			puffs(2, 0.02, -0.5, 0.3, 0.06, Color(1, 1, 1, 0.5), sd, 0.06)
			l(-0.2, 0, -0.1, -0.3, 0.035, CHAR)
			l(0.2, 0, 0.1, -0.3, 0.035, CHAR)
			l(0, 0, 0, -0.3, 0.035, CHAR)
			bw(0, -0.36, 0.27, 0.22, Color("d9463b"))
			bw(0, -0.36, 0.27, 0.09, Color("b8382f"))
			r(-0.3, -0.385, 0.6, 0.04, CHAR)
			_burger(0.0, -0.47, 0.1, 0.0)
		"gnomes":
			_gnome(0, 0, 0.7, RED, Color("4d7fd6"), 0.0, true, false)
		"lanterns":
			o(0, 0, 0.16, 0.04, SHADOW)
			l(0, 0, 0, -0.34, 0.04, WOOD_D)
			r(-0.08, -0.36, 0.16, 0.03, WOOD_D)
			_lantern(0, -0.52 + sin(_t * 1.2 + sd) * 0.01, 0.15, LANTERN_COLS[int(sd) % 5])
		"wisps":
			o(0, -0.02, 0.34, 0.09, Color("4a6b66"))
			o(-0.03, -0.03, 0.22, 0.05, Color("6a918a"))
			l(-0.27, -0.02, -0.26, -0.34, 0.022, Color("5d8a5a"))
			orot(-0.26, -0.38, 0.07, 0.028, PI * 0.5, WOOD_D)
			_wisp(0.04, -0.2, 0.17, 1.0 + sd)
		"feast":
			o(0, 0, 0.38, 0.07, SHADOW)
			l(-0.34, 0, -0.34, -0.7, 0.03, WOOD_D)
			l(0.34, 0, 0.34, -0.7, 0.03, WOOD_D)
			for i in 4:
				var x0 := -0.34 + i * 0.17
				var y0 := -0.68 + 0.07 * (1.0 - pow((i + 0.5) / 2.0 - 1.0, 2.0))
				t3(x0 + 0.01, y0, x0 + 0.16, y0, x0 + 0.085, y0 + 0.15, SHIRTS[(i + int(sd)) % SHIRTS.size()])
			r(-0.24, -0.1, 0.05, 0.1, WOOD_D)
			r(0.19, -0.1, 0.05, 0.1, WOOD_D)
			rr(-0.28, -0.3, 0.56, 0.22, 0.03, Color("f1e7d8"))
			r(-0.28, -0.15, 0.56, 0.025, RED)
			rr(-0.3, -0.34, 0.6, 0.07, 0.03, CREAM)
			o(0, -0.34, 0.2, 0.03, STONE_L)
			hd(0, -0.34, 0.15, 0.13, Color("c8763a"))
			hd(-0.03, -0.38, 0.08, 0.06, Color("dd9450"))
		"hoard":
			o(0, 0, 0.36, 0.06, SHADOW)
			o(0.0, -0.06, 0.16, 0.04, STONE_L)
			o(0.0, -0.07, 0.14, 0.03, WHITE)
			lr(-0.06, -0.08, 0.06, -0.1, 0.035, CREAM)
			d(-0.07, -0.08, 0.03, CREAM)
			d(0.07, -0.1, 0.03, CREAM)
			for i in 2:
				var x := -0.28 + i * 0.56
				r(x - 0.028, -0.44, 0.056, 0.44, GOLD)
				o(x, -0.01, 0.08, 0.03, GOLD_D)
				d(x, -0.46, 0.055, GOLD)
			arc(0, -0.42, 0.28, 0.15, 0.0, PI, 0.06, Color("b8243c"), 7)
		"bell":
			_sub(0, 0, 0.84)
			_p_bell(sd)
			_unsub()
		"crown":
			o(0, 0, 0.34, 0.07, SHADOW)
			rr(-0.26, -0.26, 0.52, 0.26, 0.06, Color("6e6585"))
			rr(-0.26, -0.26, 0.52, 0.1, 0.05, Color("857c9e"))
			_e = true
			l(-0.08, -0.16, -0.02, -0.08, 0.02, Color(0.72, 0.42, 1.0))
			l(-0.02, -0.08, -0.07, -0.01, 0.02, Color(0.72, 0.42, 1.0))
			_e = false
			_sub(0, 0, 1.9)
			_crown_at(-0.185 + sin(_t * 1.5) * 0.006)
			_unsub()
		"fireworks":
			o(0, 0, 0.2, 0.05, SHADOW)
			l(0.0, -0.2, 0.05, -0.62, 0.025, WOOD_L)
			rr(-0.1, -0.3, 0.2, 0.3, 0.05, Color("5fae7a"))
			r(-0.045, -0.42, 0.09, 0.14, Color("5fae7a"))
			l(-0.05, -0.24, -0.05, -0.08, 0.03, Color(1, 1, 1, 0.35))
			q(0.0, -0.78, 0.13, -0.76, 0.1, -0.56, -0.03, -0.58, RED)
			t3(-0.02, -0.78, 0.15, -0.76, 0.09, -0.92, CREAM)
			l(0.0, -0.68, 0.12, -0.66, 0.03, CREAM)
			twinkle(0.0, -0.5, 0.05 + 0.02 * sin(_t * 6.0), GOLD)
		"fouram":
			var shake := sin(_t * 30.0) * 0.012 * maxf(sin(_t * 1.5), 0.0)
			o(0, 0, 0.26, 0.06, SHADOW)
			l(-0.14, 0, -0.1, -0.1, 0.045, CHAR)
			l(0.14, 0, 0.1, -0.1, 0.045, CHAR)
			hdr(-0.17 + shake, -0.56, 0.11, 0.1, -0.6, GOLD)
			hdr(0.17 + shake, -0.56, 0.11, 0.1, 0.6, GOLD)
			l(shake, -0.6, shake, -0.7, 0.03, CHAR)
			d(shake, -0.32, 0.28, RED)
			d(shake, -0.32, 0.22, CREAM)
			l(shake, -0.32, shake, -0.48, 0.03, INK)
			l(shake, -0.32, 0.1 + shake, -0.26, 0.035, INK)
			d(shake, -0.32, 0.03, INK)
			l(-0.15 + shake, -0.44, -0.05 + shake, -0.4, 0.03, INK)
			l(0.15 + shake, -0.44, 0.05 + shake, -0.4, 0.03, INK)
		"lighthouse":
			o(0.0, 0, 0.3, 0.06, SHADOW)
			_sub(0.08, 0.02, 0.8)
			_lh_tower()
			_unsub()
		"wreckers":
			o(0, 0, 0.36, 0.07, SHADOW)
			l(-0.14, 0, -0.24, -0.74, 0.05, WOOD_D)
			l(-0.36, -0.52, -0.08, -0.6, 0.035, WOOD_D)
			q(-0.35, -0.5, -0.1, -0.57, -0.08, -0.3, -0.27, -0.34, Color(0.9, 0.87, 0.8, 0.92))
			t3(-0.27, -0.34, -0.08, -0.3, -0.2, -0.2, Color(0.9, 0.87, 0.8, 0.92))
			_crate(0.16, 0.0, 0.15, 0.1)
		"hatchling":
			o(0, 0, 0.36, 0.07, SHADOW)
			_sub(0.17, 0, 1.3)
			_dragonling()
			_unsub()
		"knights":
			o(0, 0, 0.38, 0.07, SHADOW)
			hd(0, 0, 0.36, 0.2, Color("9aa3b5"))
			l(-0.3, -0.02, -0.18, -0.6, 0.04, Color("dfe4ee"))
			l(-0.31, -0.2, -0.15, -0.24, 0.045, GOLD_D)
			d(0.18, -0.08, 0.11, Color("4d8dff"))
			r(0.16, -0.19, 0.04, 0.2, CREAM)
			r(0.07, -0.1, 0.22, 0.04, CREAM)
			_helm(-0.02, -0.16, 0.14, RED, 0.15)
		"springs":
			for i in 5:
				var a := PI + PI * (i + 0.5) / 5.0
				o(cos(a) * 0.32, -0.16 + sin(a) * 0.15, 0.1, 0.07, STONE_D if i % 2 == 0 else STONE)
			o(0, -0.14, 0.32, 0.15, Color("7fd6d0"))
			o(-0.05, -0.16, 0.16, 0.06, Color("a9ebe4"))
			_capy_head(0.03, -0.1, 0.11, 1.0, Color("b88458"))
			for i in 5:
				var a := PI * (i + 0.5) / 5.0
				o(cos(a) * 0.32, -0.13 + sin(a) * 0.15, 0.1, 0.07, STONE if i % 2 == 0 else STONE_L)
			puffs(3, 0.0, -0.3, 0.45, 0.07, Color(1, 1, 1, 0.5), sd, 0.08)
		"moat":
			o(0, -0.03, 0.36, 0.11, CHAR)
			_e = true
			o(0, -0.035, 0.31, 0.085, Color("ff5a1f"))
			o(0.04, -0.04, 0.2, 0.05, Color("ff9a1f"))
			o(sin(_t * 0.4) * 0.1, -0.04, 0.08, 0.02, Color("ffe14d"))
			_e = false
			_spike(-0.03, -0.03, 0.2, 0.66, 0.03)
			_spike(0.17, -0.02, 0.11, 0.3, 0.02)
		"summer":
			o(0, 0, 0.2, 0.05, SHADOW)
			_sunflower(0, 0, 0.56, sin(_t * 0.7 + sd) * 0.6, false)
		"eclipse":
			o(0.02, 0, 0.3, 0.06, SHADOW)
			l(-0.2, 0, -0.2, -0.36, 0.03, Color("8a8a5a"))
			arc(-0.12, -0.36, 0.08, 0.1, PI, PI * 1.9, 0.03, Color("8a8a5a"), 4)
			for i in 5:
				orot(-0.04 + cos(i * 1.25 + 0.6) * 0.06, -0.3 + sin(i * 1.25 + 0.6) * 0.05, 0.05, 0.025, i * 1.25 + 0.6, Color("b59a55"))
			d(-0.04, -0.3, 0.04, Color("5d4630"))
			_crow(0.16, 0.0, 0.2, -1.0, maxf(sin(_t * 2.0 + sd), 0.0) * 0.012, 1.0, true)
	_e = false
	_ci = null


# -------------------------------------------------------------------------------------------------- sky

const AURORA := [Color(0.5, 0.95, 0.8), Color(1.0, 0.66, 0.88), Color(0.72, 0.68, 1.0)]


## The mood of the air over `rect`: nothing at mood 0; toward +1 soft and ethereal (aurora ribbons, pastel
## light, motes, petals, gentle stars); toward -1 dark and creepy (a bruised sky, a sickly moon, dead trees
## at the horizon, fog, eyes that blink). The horizon is the bottom of `rect`; the gloom is kept low, so ink
## over the top of it stays readable.
static func draw_sky(ci: CanvasItem, rect: Rect2, mood: float, t: float, strength := 1.0) -> void:
	if absf(mood) * strength < 0.01:
		return
	_begin(ci, Vector2.ZERO, 1.0, t)
	_sky(rect, rect.end.y, mood, strength, 0.35)
	_ci = null


## The same, with the horizon at `hy` (the pen must be in pixels). `top` is how much of the colour reaches
## the top edge (0: it fades right out, for a sky that has no edge up there). `moon`: where a wicked sky's
## moon hangs, as fractions of the rect (x < 0: this stretch of sky has none).
static func _sky(rect: Rect2, hy: float, mood: float, k: float, top: float, moon := Vector2(0.74, 0.36)) -> void:
	var a := clampf(absf(mood) * k, 0.0, 1.0)
	var x0 := rect.position.x
	var x1 := rect.end.x
	var y0 := rect.position.y
	var w := rect.size.x
	var h := hy - y0
	if a < 0.01 or h < 12.0 or w < 12.0:
		return
	var u := minf(w, h * 2.4)
	var ym := y0 + h * 0.5
	if mood > 0.0:
		_sky_kind(x0, x1, y0, ym, hy, w, h, u, a, top)
	else:
		_sky_wicked(x0, x1, y0, ym, hy, w, h, u, a, top, moon)


static func _sky_kind(x0: float, x1: float, y0: float, ym: float, hy: float, w: float, h: float, u: float, a: float, top: float) -> void:
	var c_top := Color(0.74, 0.9, 1.0)
	var c_mid := Color(0.84, 0.97, 0.9)
	var c_low := Color(1.0, 0.8, 0.88)
	if _night:
		c_top = Color(0.2, 0.32, 0.66)
		c_mid = Color(0.26, 0.5, 0.62)
		c_low = Color(0.62, 0.38, 0.68)
	_wash(x0, x1, y0, ym, Color(c_top, top * 0.6 * a), Color(c_mid, 0.45 * a))
	_wash(x0, x1, ym, hy, Color(c_mid, 0.45 * a), Color(c_low, 0.66 * a))
	# Gentle stars (a few daytime sparkles; more of them at night).
	var stars := 16 if _night else 6
	for i in stars:
		var sx := x0 + w * (0.04 + 0.92 * _h(i, 21.0))
		var sy := y0 + h * (0.06 + 0.55 * _h(i, 22.0))
		var tw := 0.5 + 0.5 * sin(_t * (0.8 + _h(i, 23.0)) + i * 2.1)
		if i % 3 == 0:
			twinkle(sx, sy, u * 0.014 * (0.6 + 0.4 * tw), Color(1, 1, 1, a * (0.5 + 0.5 * tw)))
		else:
			g(sx, sy, u * 0.012, Color(1, 1, 0.9, a * 0.5 * tw))
			_e = true
			d(sx, sy, maxf(u * 0.0028, 1.0), Color(1, 1, 1, a * (0.4 + 0.6 * tw)))
			_e = false
	# Aurora: three slow ribbons, soft above and bright along the hem.
	var al := (0.55 if _night else 0.5) * a
	for i in 3:
		var col: Color = AURORA[i]
		var yb := y0 + h * (0.24 + 0.15 * i)
		var th := h * 0.22
		var amp := h * 0.055
		var n := 14
		var px := x0
		var py := yb + sin(_t * 0.25 + i * 2.0) * amp + sin(-_t * 0.17 + i) * amp * 0.4
		var pa := 0.0
		for j in range(1, n + 1):
			var uu := float(j) / n
			var nx := x0 + w * uu
			var ny := yb + sin(uu * 5.0 + _t * 0.25 + i * 2.0) * amp + sin(uu * 11.0 - _t * 0.17 + i) * amp * 0.4
			var na := al * sqrt(maxf(sin(PI * uu), 0.0)) * (0.75 + 0.25 * sin(uu * 17.0 + _t * 0.6 + i * 1.3))
			gq(px, py - th, nx, ny - th, nx, ny, px, py, Color(col, 0.0), Color(col, 0.0), Color(col, na), Color(col, pa))
			gq(px, py, nx, ny, nx, ny + th * 0.3, px, py + th * 0.3, Color(col, pa), Color(col, na), Color(col, 0.0), Color(col, 0.0))
			px = nx
			py = ny
			pa = na
	# Soft clouds resting on the horizon.
	var cloud := Color(1.0, 0.96, 0.98, 0.85 * a) if not _night else Color(0.62, 0.58, 0.86, 0.5 * a)
	for i in 3:
		var cw := u * (0.16 + 0.05 * i)
		var cx := lerpf(x0 + cw, x1 - cw, 0.5 + 0.5 * sin(_t * 0.02 * (i + 1) + i * 2.3 + 0.6))
		var cy := hy - cw * 0.16
		go(cx, cy, cw * 1.3, cw * 0.26, cloud)
		go(cx - cw * 0.45, cy - cw * 0.1, cw * 0.5, cw * 0.34, cloud)
		go(cx + cw * 0.05, cy - cw * 0.2, cw * 0.6, cw * 0.46, cloud)
		go(cx + cw * 0.55, cy - cw * 0.08, cw * 0.45, cw * 0.3, cloud)
	# Motes by day, fireflies by night.
	var mote := Color(1.0, 0.82, 0.36) if not _night else Color(0.8, 1.0, 0.45)
	for i in 12:
		var mx := x0 + w * (0.05 + 0.9 * _h(i, 31.0)) + sin(_t * 0.3 + i) * u * 0.02
		var my := y0 + h * (0.4 + 0.55 * _h(i, 32.0)) + sin(_t * 0.5 + i * 1.7) * h * 0.03
		var tw := 0.5 + 0.5 * sin(_t * 1.5 + i * 2.3)
		g(mx, my, u * 0.022, Color(mote, a * 0.55 * tw))
		_e = true
		d(mx, my, maxf(u * 0.0035, 1.2), Color(1, 1, 0.92, a * (0.3 + 0.7 * tw)))
		_e = false
	# Petals, drifting down.
	for i in 8:
		var v := fposmod(_t * 0.03 * (1.0 + _h(i, 41.0)) + _h(i, 42.0), 1.0)
		var px := x0 + w * (0.04 + 0.74 * _h(i, 43.0) + v * 0.2) + sin(v * 9.0 + i) * u * 0.015
		var py := y0 + h * (0.05 + v * 0.9)
		_e = true
		orot(px, py, u * 0.012, u * 0.006, v * 20.0 + i, Color(1.0, 0.72, 0.82, a * sin(PI * v)))
		_e = false


## When set, a sky has no wall at its sides: its colour thins out to nothing there (for a band that stops
## short of the screen's edge, so the mood hangs over its mound like a glow, not a box).
static var _soft := false


## A band of sky colour from y0 (colour ca) down to y1 (colour cb), across x0..x1.
static func _wash(x0: float, x1: float, y0: float, y1: float, ca: Color, cb: Color) -> void:
	if not _soft:
		gq(x0, y0, x1, y0, x1, y1, x0, y1, ca, ca, cb, cb)
		return
	var m := (x1 - x0) * 0.24
	var za := Color(ca, 0.0)
	var zb := Color(cb, 0.0)
	gq(x0, y0, x0 + m, y0, x0 + m, y1, x0, y1, za, ca, cb, zb)
	gq(x0 + m, y0, x1 - m, y0, x1 - m, y1, x0 + m, y1, ca, ca, cb, cb)
	gq(x1 - m, y0, x1, y0, x1, y1, x1 - m, y1, ca, za, zb, cb)


## A bare, crooked tree: a silhouette rooted at (x, y), `h` tall.
static func _dead_tree(x: float, y: float, h: float, lean: float, col: Color, seed: float) -> void:
	var kx := x + lean * h * 0.5 + (_h(seed, 1.0) - 0.5) * h * 0.16
	var ky := y - h * 0.5
	var tx := x + lean * h
	var ty := y - h
	lt(x, y, kx, ky, h * 0.1, h * 0.065, col)
	lt(kx, ky, tx, ty, h * 0.065, h * 0.015, col)
	d(kx, ky, h * 0.032, col)
	for i in 3:
		var v := 0.42 + i * 0.2
		var side := 1.0 if (i + int(seed)) % 2 == 0 else -1.0
		var bx := lerpf(kx, tx, (v - 0.5) * 2.0) if v > 0.5 else lerpf(x, kx, v * 2.0)
		var by := y - h * v
		var bl := h * (0.36 - i * 0.07) * (0.8 + 0.4 * _h(seed, 2.0 + i))
		var ex := bx + side * bl * 0.82
		var ey := by - bl * 0.55
		lt(bx, by, ex, ey, h * 0.04, h * 0.012, col)
		lt(lerpf(bx, ex, 0.55), lerpf(by, ey, 0.55), lerpf(bx, ex, 0.55) + side * bl * 0.1, lerpf(by, ey, 0.55) - bl * 0.42, h * 0.022, h * 0.006, col)
		lt(lerpf(bx, ex, 0.8), lerpf(by, ey, 0.8), lerpf(bx, ex, 0.8) + side * bl * 0.3, lerpf(by, ey, 0.8) + bl * 0.05, h * 0.016, h * 0.006, col)


static func _sky_wicked(x0: float, x1: float, y0: float, ym: float, hy: float, w: float, h: float, u: float, a: float, top: float, moon: Vector2) -> void:
	var c_mid := Color(0.6, 0.62, 0.42)
	var c_low := Color(0.34, 0.25, 0.42)
	var tree := Color(0.2, 0.15, 0.26)
	if _night:
		c_mid = Color(0.3, 0.12, 0.38)
		c_low = Color(0.06, 0.13, 0.1)
		tree = Color(0.03, 0.03, 0.06)
	_wash(x0, x1, y0, ym, Color(c_mid, top * 0.3 * a), Color(c_mid, 0.36 * a))
	_wash(x0, x1, ym, hy, Color(c_mid, 0.36 * a), Color(c_low, 0.82 * a))
	# A sickly moon, with rags of cloud across it.
	var mr := clampf(u * 0.07, 9.0, 64.0) * (0.55 + 0.45 * a)
	var mx := clampf(x0 + w * moon.x, x0 + mr * 1.6, x1 - mr * 1.6)
	var my := y0 + h * moon.y
	if moon.x >= 0.0:
		g(mx, my, mr * 3.0, Color(0.72, 0.95, 0.45, 0.4 * a))
		_e = true
		d(mx, my, mr * 1.08, Color(0.6, 0.7, 0.36, minf(a * 1.6, 1.0)))
		d(mx, my, mr, Color(0.84, 0.93, 0.52, minf(a * 1.6, 1.0)))
		d(mx - mr * 0.3, my - mr * 0.25, mr * 0.24, Color(0.72, 0.8, 0.46, minf(a * 1.6, 1.0)))
		d(mx + mr * 0.32, my + mr * 0.1, mr * 0.16, Color(0.72, 0.8, 0.46, minf(a * 1.6, 1.0)))
		d(mx - mr * 0.05, my + mr * 0.45, mr * 0.12, Color(0.72, 0.8, 0.46, minf(a * 1.6, 1.0)))
		for i in 2:
			var cx := mx + sin(_t * 0.07 + i * 2.6) * mr * 0.8
			var cy := my + (i * 2 - 1) * mr * 0.42
			go(cx, cy, mr * 1.9, mr * 0.3, Color(c_mid.lerp(c_low, 0.45), 0.8 * a))
			go(cx + mr * 0.5, cy + mr * 0.08, mr * 1.1, mr * 0.22, Color(c_mid.lerp(c_low, 0.45), 0.55 * a))
		_e = false
	# Bats.
	_e = true
	for i in int(a * 3.01):
		var bx := lerpf(x0 + u * 0.05, x1 - u * 0.05, 0.5 + 0.5 * sin(_t * 0.11 * (i + 1) + i * 2.0))
		var by := y0 + h * (0.44 + 0.11 * i) + sin(_t * 0.9 + i) * h * 0.04
		var bk := clampf(u * 0.022, 4.0, 15.0)
		var fl := sin(_t * 9.0 + i) * bk * 0.9
		t3(bx - bk * 0.3, by, bx - bk * 2.0, by - fl, bx - bk * 0.9, by + bk * 0.5, tree)
		t3(bx + bk * 0.3, by, bx + bk * 2.0, by - fl, bx + bk * 0.9, by + bk * 0.5, tree)
		d(bx, by, bk * 0.42, tree)
	# Dead trees at the horizon: the more wicked the world, the taller they've grown.
	var n := clampi(int(w / (u * 0.19)), 3, 9)
	var solid := Color(tree, clampf(a * 2.5, 0.0, 1.0))
	for i in n:
		var th := h * (0.26 + 0.3 * _h(i, 8.0)) * (0.35 + 0.65 * a)
		var tx := x0 + w * (i + 0.5) / n + (_h(i, 7.0) - 0.5) * w / n * 0.5
		tx = clampf(tx, x0 + maxf(th * 0.55, w * 0.14 if _soft else 0.0), x1 - maxf(th * 0.55, w * 0.14 if _soft else 0.0))
		_dead_tree(tx, hy, th, (_h(i, 9.0) - 0.5) * 0.3, solid, float(i))
	_e = false
	# Fog along the ground.
	for i in 4:
		var rx := w * 0.26
		var fx := lerpf(x0 + rx, x1 - rx, 0.5 + 0.5 * sin(_t * 0.05 * (1.0 + i * 0.4) + i * 1.9))
		var ry := h * (0.07 + 0.02 * i)
		go(fx, hy - ry, rx, ry, Color(0.8, 0.88, 0.82, (0.6 if not _night else 0.3) * a))
	# Eyes in the gloom.
	_e = true
	for i in int(round(a * 6.0)):
		var open := fposmod(_t * 0.31 + _h(i, 13.0) * 7.0, 3.0 + 2.0 * _h(i, 14.0)) > 0.22
		var here := sin(_t * 0.23 + i * 1.9) > -0.45
		if not (open and here):
			continue
		var es := clampf(u * 0.011, 2.4, 9.0)
		var ex := x0 + w * ((0.07 + 0.86 * _h(i, 11.0)) if not _soft else (0.2 + 0.6 * _h(i, 11.0)))
		var ey := hy - h * (0.05 + 0.1 * _h(i, 12.0))
		var col := Color(1.0, 0.9, 0.3) if i % 3 != 2 else Color(1.0, 0.4, 0.3)
		g(ex, ey, es * 4.0, Color(col, 0.3))
		orot(ex - es * 1.25, ey, es, es * 0.55, 0.35, col)
		orot(ex + es * 1.25, ey, es, es * 0.55, -0.35, col)
		l(ex - es * 1.25, ey - es * 0.4, ex - es * 1.25, ey + es * 0.4, es * 0.3, Color(0.1, 0.05, 0.1))
		l(ex + es * 1.25, ey - es * 0.4, ex + es * 1.25, ey + es * 0.4, es * 0.3, Color(0.1, 0.05, 0.1))
	_e = false


# ------------------------------------------------------------------------------------------------- node

## The props that live in the air: the node hangs these in the sky (one eclipse, not five) and stands only
## what's under them (the crowd, the sunflowers, the crows) on the ground.
const SKY_IDS := ["lanterns", "fireworks", "summer", "eclipse"]
const REDRAW_EVERY := 1.0 / 15.0
## Stage mode: where the props stand round the fire, a left and a right one for each, in the order they're
## filled: across (in widths from the fire), down (in heights from its base), size. A horseshoe: up both
## sides and across the front, with the last few peeping over the ridge behind.
const STAGE_SPOTS := [[0.4, 0.04, 1.0], [0.15, 0.18, 0.95], [0.36, -0.12, 0.84], [0.42, 0.19, 0.95], [0.42, -0.24, 0.7], [0.26, -0.27, 0.62]]
## The same for a crowd (more than a dozen).
const STAGE_CROWD := [[0.43, 0.18, 1.0], [0.43, -0.04, 0.9], [0.2, 0.2, 0.95], [0.36, 0.07, 0.95], [0.37, -0.15, 0.82],
	[0.08, 0.19, 0.92], [0.31, 0.19, 0.95], [0.44, -0.25, 0.74], [0.25, -0.27, 0.68], [0.12, -0.28, 0.64]]

## The world to show: {"own": [...], "on": [...], "streak": n}. Set it, then refresh().
var world := {}
## The whole rect to paint (the screen, or a card), in this node's coordinates.
var area := Rect2()
## Rect2s where things may stand.
var bands: Array = []
## "surround": round a puzzle board (the fire off-centre in the largest band, props along the rest).
## "stage": the tending screen (the fire big and centred in the first band, props in a horseshoe round it).
var mode := "surround"
var animate := true:
	set(v):
		animate = v
		set_process(animate or not _bursts.is_empty())
## The scene's clock, in seconds: it runs while `animate` is on; set it for a still.
var clock := 0.0

## What stands where, back to front: [id, base, size, seed]. (An id starting "_" is plain scenery.)
var _slots: Array = []
## The ground under each band: [band, ridge y, flush with the area's left edge, and its right].
var _hills: Array = []
## The sky over each: [rect, horizon y, soft-sided].
var _skies: Array = []
## Little things growing on the ground: [where, size, seed].
var _flora: Array = []
## The sky over the fire's band, down to its ridge, and the sky-borne props showing in it.
var _zone := Rect2()
var _sky_on: Array = []
var _fire_base := Vector2.ZERO
var _fire_s := 0.0
var _tier := 0
var _mood := 0.0
var _rise := 0.0
var _bursts := {}
var _acc := 0.0
var _laid := false
var _pack := 1.06


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	set_process(animate or not _bursts.is_empty())


func _process(delta: float) -> void:
	clock += delta
	_acc += delta
	# (A pop is quick, so it's drawn at thirty a second; the rest idles at fifteen.)
	if _acc < (REDRAW_EVERY if _bursts.is_empty() else REDRAW_EVERY * 0.5):
		return
	_acc = 0.0
	for id in _bursts.keys():
		if clock - float(_bursts[id]) > 1.1:
			_bursts.erase(id)
	if _bursts.is_empty() and not animate:
		set_process(false)
	queue_redraw()


## Lay everything out again, after `world`, `area`, `bands` or `mode` change.
func refresh() -> void:
	_slots.clear()
	_hills.clear()
	_skies.clear()
	_flora.clear()
	_sky_on.clear()
	_zone = Rect2()
	_rise = 0.0
	_laid = false
	var w := FireWorld.clean(world)
	_tier = FireWorld.tier(int(w["streak"]))
	_mood = FireWorld.mood(w)
	var ground_ids: Array = []
	for p in w["on"]:
		if SKY_IDS.has(p):
			_sky_on.append(p)
		else:
			ground_ids.append(p)
	var use: Array = []
	for b in bands:
		if b is Rect2 and b.size.x >= 40.0 and b.size.y >= 40.0:
			use.append(b)
	if use.is_empty() and area.size.x >= 40.0 and area.size.y >= 40.0:
		use.append(area)
	if not use.is_empty():
		if mode == "stage":
			_lay_stage(use[0], ground_ids)
		else:
			_lay_surround(use, ground_ids)
		_slots.sort_custom(func(a, b): return a[1].y < b[1].y)
		_laid = true
	queue_redraw()


## A prop was just bought: it pops in with a puff and sparkles.
func burst(prop_id: String) -> void:
	_bursts[prop_id] = clock
	set_process(true)
	queue_redraw()


## Which prop is drawn under local point `p`: its id, "fire" for the fire, "" for none.
func prop_at(p: Vector2) -> String:
	if not _laid:
		return ""
	var fire := Rect2(_fire_base.x - fire_width(_fire_s, _tier) * 0.5, _fire_base.y - fire_height(_fire_s, _tier), fire_width(_fire_s, _tier), fire_height(_fire_s, _tier) + _fire_s * 0.1)
	for pass_no in 2:
		# (Front to back: what's in front of the fire, the fire, then what's behind it.)
		for i in range(_slots.size() - 1, -1, -1):
			var sl: Array = _slots[i]
			var base: Vector2 = sl[1]
			var s: float = sl[2]
			if (base.y >= _fire_base.y) != (pass_no == 0) or str(sl[0]).begins_with("_"):
				continue
			if Rect2(base.x - s * 0.5, base.y - s * 1.05, s, s * 1.1).has_point(p):
				return sl[0]
		if pass_no == 0 and fire.has_point(p):
			return "fire"
	for id in _sky_on:
		if id == "eclipse" or id == "summer":
			var c := _sky_spot(id)
			if p.distance_to(c) < _sky_unit() * 0.36:
				return id
	if _zone.has_point(p):
		for id in ["fireworks", "lanterns"]:
			if _sky_on.has(id):
				return id
	return ""


# ---- layout

func _lay_surround(use: Array, ground_ids: Array) -> void:
	var big := 0
	for i in use.size():
		if use[i].get_area() > use[big].get_area():
			big = i
	var extra: Array = _sky_on.duplicate()
	var n := ground_ids.size()
	var cands: Array = []
	var sc := 1.0
	_pack = 1.06
	for attempt in 9:
		cands.clear()
		_hills.clear()
		_skies.clear()
		for i in use.size():
			_band_spots(use[i], i == big, sc, cands)
		if cands.size() >= n + extra.size():
			break
		# Too many for the room: everything a little smaller, and standing a little closer.
		sc *= 0.92
		_pack = maxf(0.84, _pack - 0.05)
	var cap := cands.size()
	# A few props are repeated so the place feels lived in (a bunch of campers, not one); many get one each.
	var target := 0
	if n > 0:
		target = cap - mini(extra.size(), cap) if n >= 4 else mini(cap - mini(extra.size(), cap), [0, 5, 8, 10][n])
		target = maxi(target, mini(n, cap))
	var seq: Array = []
	for j in target:
		seq.append(ground_ids[j % n])
	for j in extra.size():
		seq.insert(mini(seq.size(), int((j + 0.5) * (seq.size() + 1) / extra.size())), extra[j])
	var total := mini(cap, seq.size())
	var taken := {}
	for j in total:
		var at := int(floor((j + 0.5) * cap / total))
		taken[at] = true
		var c: Array = cands[at]
		_slots.append([seq[j], c[0], c[1], hash(seq[j]) % 997 + j * 7])
	# What's left over grows a tree, a bush or a rock: a quiet patch of ground is still a place.
	for at in cap:
		if not taken.has(at):
			var c: Array = cands[at]
			var roll := _h(float(at), 61.0)
			if roll < 0.72:
				_slots.append(["_tree" if roll < 0.34 else ("_bush" if roll < 0.56 else "_rock"), c[0], c[1] * 0.8, at * 13])


## Where things could stand in one band, appended to `out` left to right as [base, size]; and the band's
## ground and sky. The band the fire's in gets the fire.
func _band_spots(band: Rect2, has_fire: bool, sc: float, out: Array) -> void:
	var w := band.size.x
	var h := band.size.y
	var lip := clampf(h * 0.06, 6.0, 24.0)
	var fy := band.end.y - lip
	var mine: Array = []
	var ridge := 0.0
	var fx := 0.0
	var fw := 0.0
	if w >= h * 1.25:
		# A wide band: a front row along the bottom, a smaller back row up the hill, the fire between them.
		var s0 := minf(h * 0.44, w * 0.24) * sc
		var s1 := s0 * 0.8
		var by := fy - h * 0.3
		ridge = by - maxf(6.0, h * 0.035)
		if has_fire:
			var fire_y := fy - h * 0.14
			var room := fire_y - band.position.y - 4.0
			var s_ref := minf(room / float(HEIGHTS[7]), w * 0.32 / float(WIDTHS[7]))
			_fire_s = minf(room / float(HEIGHTS[_tier]), s_ref * lerpf(1.35, 1.0, _tier / 7.0))
			fw = fire_width(_fire_s, _tier)
			fx = clampf(band.position.x + w * 0.23, band.position.x + fw * 0.5 + 6.0, band.end.x - fw * 0.5 - 6.0)
			_fire_base = Vector2(fx, fire_y)
		_row(mine, band, fy, s0, false, has_fire, fx, fw * 0.5 + s0 * 0.36)
		_row(mine, band, by, s1, true, has_fire, fx, fw * 0.26 + s1 * 0.3)
	else:
		# A tall band: rows climbing a hillside, each smaller; the fire, if it's here, on the top.
		var s0 := minf(w * 0.46, h * 0.26) * sc
		var top_limit := band.position.y + h * 0.3
		# (The fire's band: the rows climb only as far as leaves the fire its height above them.)
		var s_ref := minf(h * 0.62 / float(HEIGHTS[7]), w * 0.94 / float(WIDTHS[7])) * lerpf(1.35, 1.0, _tier / 7.0)
		var s_fire := minf(minf(h * 0.62 / float(HEIGHTS[_tier]), w * 0.94 / float(WIDTHS[_tier])), s_ref)
		var fire_limit := band.position.y + fire_height(s_fire, _tier) + 22.0
		var rows: Array = []
		var y := fy
		var f := 1.0
		while rows.size() < 6:
			var si := s0 * f
			if not rows.is_empty() and ((y < fire_limit) if has_fire else (y - si < top_limit)):
				break
			rows.append([y, si])
			y -= si * 0.7
			f *= 0.9
		ridge = float(rows[rows.size() - 1][0]) - maxf(6.0, h * 0.02)
		if has_fire:
			var room := ridge + 2.0 - band.position.y
			_fire_s = minf(room / float(HEIGHTS[_tier]), s_fire)
			fw = fire_width(_fire_s, _tier)
			fx = band.position.x + w * 0.5
			_fire_base = Vector2(fx, ridge + 6.0)
		for k in rows.size():
			var si: float = rows[k][1]
			_row(mine, band, rows[k][0], si, k % 2 == 1, has_fire and k == rows.size() - 1, fx, fw * 0.5 + si * 0.3)
	mine.sort_custom(func(a, b): return a[0].x < b[0].x)
	out.append_array(mine)
	var flush_l := band.position.x <= area.position.x + 2.0
	var flush_r := band.end.x >= area.end.x - 2.0
	_hills.append([band, ridge, flush_l, flush_r])
	var sky_top := maxf(area.position.y, band.position.y - minf(h * 0.35, w * 0.25))
	_skies.append([Rect2(band.position.x, sky_top, w, ridge - sky_top), ridge, not (flush_l and flush_r)])
	if has_fire:
		_zone = Rect2(band.position.x, band.position.y, w, ridge - band.position.y)
	_grow(band, ridge, fy)


## One row of spots across a band, standing on y. `between`: set in the gaps of the row in front. Spots
## within `clear` of the fire (when `block`) are left out.
func _row(out: Array, band: Rect2, y: float, s: float, between: bool, block: bool, fx: float, clear: float) -> void:
	var w := band.size.x - 8.0
	var n := int(floor(w / (s * _pack)))
	if n < 1:
		if w < s * 0.85:
			return
		n = 1
	var step := w / n
	var count := n - 1 if between and n >= 2 else n
	for i in count:
		var x := band.position.x + 4.0 + step * (i + (1.0 if between and n >= 2 else 0.5))
		x += (_h(x, y) - 0.5) * step * 0.1
		x = clampf(x, band.position.x + s * 0.5, band.end.x - s * 0.5)
		if block and absf(x - fx) < clear:
			continue
		out.append([Vector2(x, y + (_h(y, x) - 0.5) * s * 0.06), s])


func _lay_stage(band: Rect2, ground_ids: Array) -> void:
	var w := band.size.x
	var h := band.size.y
	var cx := band.position.x + w * 0.5
	var fy := band.end.y - h * 0.2
	var ridge := fy - h * 0.3
	var room := fy - band.position.y - 8.0
	_fire_s = minf(minf(room / float(HEIGHTS[_tier]), w * 0.5 / float(WIDTHS[_tier])), h * 0.33)
	_fire_base = Vector2(cx, fy)
	_rise = 1.0
	var left := minf(area.position.x, band.position.x)
	var right := maxf(area.end.x, band.end.x)
	var ground_band := Rect2(left, band.position.y, right - left, h)
	_hills.append([ground_band, ridge, true, true])
	var sky_top := minf(area.position.y, band.position.y)
	_skies.append([Rect2(left, sky_top, right - left, ridge - sky_top), ridge, false])
	_zone = Rect2(left, band.position.y, right - left, ridge - band.position.y)
	_grow(ground_band, ridge, band.end.y - clampf(h * 0.06, 6.0, 24.0))
	var seq: Array = []
	var copies := 3 if ground_ids.size() == 1 else (2 if ground_ids.size() <= 3 else 1)
	for c in copies:
		for id in ground_ids:
			seq.append(id)
	for id in _sky_on:
		seq.append(id)
	var spots: Array = STAGE_SPOTS if seq.size() <= STAGE_SPOTS.size() * 2 else STAGE_CROWD
	var cnt := mini(seq.size(), spots.size() * 2)
	var sp := minf(w * 0.19, h * 0.21) * (1.0 if cnt <= 6 else (0.88 if cnt <= 12 else 0.72))
	for j in cnt:
		var spot: Array = spots[j / 2]
		var s: float = sp * float(spot[2])
		var side := -1.0 if j % 2 == 0 else 1.0
		var x := clampf(cx + side * float(spot[0]) * w, band.position.x + s * 0.5 + 4.0, band.end.x - s * 0.5 - 4.0)
		_slots.append([seq[j], Vector2(x, fy + float(spot[1]) * h), s, hash(seq[j]) % 997 + j * 7])
	# A few trees along the ridge, behind everything.
	for i in 6:
		var u := (i + 0.5) / 6.0
		if absf(u - 0.5) < 0.12:
			continue
		var roll := _h(float(i), 63.0)
		_slots.append(["_tree" if roll < 0.6 else "_bush", Vector2(left + (right - left) * u + (roll - 0.5) * 40.0, ridge + 6.0 + roll * 10.0), sp * 0.7, i * 13])


## Scatter small growing things over a band's ground.
func _grow(band: Rect2, ridge: float, fy: float) -> void:
	var n := clampi(int(band.size.x / 60.0), 4, 22)
	for i in n:
		var u := (i + 0.2 + 0.6 * _h(float(i), band.position.x + 5.0)) / n
		var v := _h(float(i), band.position.y + 9.0)
		var y := lerpf(ridge + 10.0, fy + 2.0, v)
		_flora.append([Vector2(band.position.x + band.size.x * u, y), lerpf(9.0, 15.0, v) * clampf(band.size.y / 340.0, 0.7, 1.6), i * 7 + int(band.position.x)])


# ---- drawing

func _draw() -> void:
	if not _laid:
		return
	_begin(self, Vector2.ZERO, 1.0, clock)
	var mood_a := absf(_mood)
	# The air over everything: a faint wash of the mood.
	if mood_a > 0.01 and area.size.x > 0.0:
		var tint := Color(1.0, 0.82, 0.92, 0.1 * mood_a) if _mood > 0.0 else Color(0.36, 0.3, 0.42, 0.14 * mood_a)
		if Palette.night:
			tint = Color(0.35, 0.3, 0.75, 0.1 * mood_a) if _mood > 0.0 else Color(0.0, 0.06, 0.03, 0.2 * mood_a)
		gq(area.position.x, area.position.y, area.end.x, area.position.y, area.end.x, area.end.y, area.position.x, area.end.y, tint, tint, tint, tint)
	for sk in _skies:
		var r: Rect2 = sk[0]
		var moon := Vector2(-1.0, 0.0)
		if r.position.x == _zone.position.x and _zone.size.y > 0.0:
			# The moon hangs low, clear of the words above, on the far side of the sky from the fire.
			var fxn := (_fire_base.x - r.position.x) / maxf(r.size.x, 1.0)
			var mx := 0.6 if _sky_on.has("eclipse") else 0.8
			if absf(fxn - 0.5) < 0.12:
				mx = 0.2 if _sky_on.has("eclipse") else 0.82
			elif fxn > 0.5:
				mx = 1.0 - mx
			moon = Vector2(mx, 0.72 if r.size.x > r.size.y else 0.5)
		_soft = sk[2]
		_sky(r, sk[1], _mood, 1.0, 0.0, moon)
		_soft = false
	_sky_back()
	var gnd := ground(_mood, Palette.night)
	for hl in _hills:
		_hill(hl[0], hl[1], hl[2], hl[3], gnd)
	if _rise > 0.0:
		var fw := fire_width(_fire_s, _tier)
		var top: Color = gnd["yard"]
		go(_fire_base.x, _fire_base.y + _fire_s * 0.06, fw * 0.95, _fire_s * 0.42, Color(top.lightened(0.12), 0.85))
		_e = true
		o(_fire_base.x, _fire_base.y + _fire_s * 0.05, fw * 0.62, _fire_s * 0.2, top.lightened(0.06))
		_e = false
	for fl in _flora:
		var at: Vector2 = fl[0]
		_flora_one(at.x, at.y, fl[1], float(fl[2]), _mood)
	_sky_front()
	# Back row, fire, front row.
	var fire_done := false
	for sl in _slots:
		var base: Vector2 = sl[1]
		if not fire_done and base.y >= _fire_base.y:
			_draw_fire_here()
			fire_done = true
		_draw_slot(sl, gnd)
	if not fire_done:
		_draw_fire_here()
	_ci = null


func _draw_fire_here() -> void:
	_o = _fire_base
	_s = _fire_s
	_e = false
	match _tier:
		0: _fire_ashes()
		1: _fire_spark()
		2: _fire_camp()
		3: _fire_bonfire()
		4: _fire_blaze()
		5: _fire_inferno()
		6: _fire_storm()
		_: _fire_sun()
	_o = Vector2.ZERO
	_s = 1.0
	_e = false


func _draw_slot(sl: Array, gnd: Dictionary) -> void:
	var id: String = sl[0]
	var base: Vector2 = sl[1]
	var s: float = sl[2]
	var seed := float(sl[3])
	if id.begins_with("_"):
		_scenery(id, base.x, base.y, s, seed, gnd)
		return
	var pop := -1.0
	if _bursts.has(id):
		pop = clock - float(_bursts[id])
		var k := clampf(pop / 0.45, 0.0, 1.0)
		var sc := 1.0 + 2.70158 * pow(k - 1.0, 3.0) + 1.70158 * pow(k - 1.0, 2.0)
		draw_set_transform(base * (1.0 - sc), 0.0, Vector2(sc, sc))
	_o = base
	_s = s
	_e = false
	_prop(id, seed, false)
	_o = Vector2.ZERO
	_s = 1.0
	if pop >= 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# The puff, and the sparkles.
		var u := clampf(pop / 0.9, 0.0, 1.0)
		var c := base - Vector2(0.0, s * 0.4)
		_e = true
		for i in 8:
			var a := TAU * i / 8.0 + 0.3
			var rr2 := s * (0.25 + 0.5 * (1.0 - pow(1.0 - u, 2.0)))
			d(c.x + cos(a) * rr2, c.y + sin(a) * rr2 * 0.7, s * 0.12 * (1.0 - u), Color(1, 1, 1, 0.9 * (1.0 - u)))
		for i in 7:
			var a := TAU * i / 7.0 - 0.6
			var rr2 := s * (0.3 + 0.75 * (1.0 - pow(1.0 - u, 3.0)))
			twinkle(c.x + cos(a) * rr2, c.y + sin(a) * rr2 - s * 0.15 * u, s * 0.09 * sin(PI * minf(u * 1.2, 1.0)), GOLD if i % 2 == 0 else WHITE)
		_e = false


## The ground under a band: a hill from its ridge to the band's bottom edge, where it melts away.
func _hill(band: Rect2, ridge: float, flush_l: bool, flush_r: bool, gnd: Dictionary) -> void:
	var top: Color = gnd["yard"]
	var bot: Color = gnd["grass"]
	var w := band.size.x
	var bottom := band.end.y
	var solid := bottom - clampf(band.size.y * 0.06, 6.0, 24.0) * 0.55
	var amp := band.size.y * 0.018
	var n := clampi(int(w / (36.0 if flush_l and flush_r else 20.0)), 8, 36)
	var px := 0.0
	var py := 0.0
	var pe := 0.0
	for i in n + 1:
		var u := float(i) / n
		var x := band.position.x + w * u
		var y := ridge + sin(x * 0.011 + ridge * 0.1) * amp + sin(x * 0.029 + 1.7) * amp * 0.45
		var edge := 1.0
		# (A band that stops short of the screen's edge is a mound, rounded off at that end.)
		if not flush_l:
			edge = minf(edge, sqrt(1.0 - pow(1.0 - minf(u / 0.2, 1.0), 2.0)))
		if not flush_r:
			edge = minf(edge, sqrt(1.0 - pow(1.0 - minf((1.0 - u) / 0.2, 1.0), 2.0)))
		y = lerpf(solid - 2.0, y, edge)
		# (...and its grass thins out into the page there, rather than stopping at a wall.)
		var fa := 1.0
		if not flush_l:
			fa = minf(fa, smoothstep(0.0, 0.07, u))
		if not flush_r:
			fa = minf(fa, smoothstep(0.0, 0.07, 1.0 - u))
		if i > 0:
			gq(px, py, x, y, x, solid, px, solid, Color(top, pe), Color(top, fa), Color(bot, fa), Color(bot, pe))
			gq(px, solid, x, solid, x, bottom, px, bottom, Color(bot, pe), Color(bot, fa), Color(bot, 0.0), Color(bot, 0.0))
			_e = true
			l(px, py + 1.5, x, y + 1.5, 3.0, Color(top.lightened(0.25), 0.7 * minf(fa, pe)))
			_e = false
		px = x
		py = y
		pe = fa
	# Soft patches of lighter and darker grass.
	for i in 5:
		var gx := band.position.x + w * (0.1 + 0.8 * _h(float(i), ridge))
		var gy := lerpf(ridge + 20.0, solid - 6.0, _h(float(i), ridge + 3.0))
		go(gx, gy, w * 0.09, band.size.y * 0.05, Color(top.lightened(0.2) if i % 2 == 0 else bot.darkened(0.12), 0.35))


## One small growing thing: flowers and mushrooms in a kind world, tufts and daisies in a plain one, dead
## scrub, cracks and toadstools in a wicked one. (The pen is in pixels.)
static func _flora_one(x: float, y: float, k: float, seed: float, mood: float) -> void:
	var kind := int(_h(seed, 1.0) * 3.999)
	if mood > 0.3:
		if kind < 2:
			var col: Color = [Color("ff9fb2"), Color("ffe08a"), Color("c79bff"), Color("ffffff")][int(_h(seed, 2.0) * 3.999)]
			l(x, y, x, y - k * 0.8, k * 0.12, LEAF_D)
			for i in 5:
				d(x + cos(i * 1.257) * k * 0.26, y - k * 0.85 + sin(i * 1.257) * k * 0.26, k * 0.19, col)
			d(x, y - k * 0.85, k * 0.14, GOLD)
		elif kind == 2:
			for i in 4:
				l(x + (i - 1.5) * k * 0.2, y, x + (i - 1.5) * k * 0.42, y - k * (0.55 + 0.2 * (i % 2)), k * 0.14, LEAF)
		else:
			r(x - k * 0.1, y - k * 0.4, k * 0.2, k * 0.4, CREAM)
			hd(x, y - k * 0.35, k * 0.4, k * 0.34, Color("ff8fa3"))
			d(x - k * 0.14, y - k * 0.5, k * 0.07, WHITE)
			d(x + k * 0.12, y - k * 0.46, k * 0.06, WHITE)
	elif mood < -0.3:
		if kind == 0:
			for i in 4:
				lt(x, y, x + (i - 1.5) * k * 0.45, y - k * (0.7 + 0.25 * (i % 2)), k * 0.12, k * 0.03, CHAR)
		elif kind == 1:
			l(x - k * 0.8, y, x - k * 0.2, y - k * 0.2, k * 0.09, Color(0.15, 0.1, 0.18, 0.4))
			l(x - k * 0.2, y - k * 0.2, x + k * 0.3, y + k * 0.05, k * 0.09, Color(0.15, 0.1, 0.18, 0.4))
			l(x + k * 0.3, y + k * 0.05, x + k * 0.8, y - k * 0.15, k * 0.09, Color(0.15, 0.1, 0.18, 0.4))
		elif kind == 2:
			for i in 4:
				l(x + (i - 1.5) * k * 0.2, y, x + (i - 1.5) * k * 0.45, y - k * (0.45 + 0.2 * (i % 2)), k * 0.12, Color("9a9670"))
		else:
			r(x - k * 0.09, y - k * 0.45, k * 0.18, k * 0.45, Color("d6cfe0"))
			hd(x, y - k * 0.4, k * 0.38, k * 0.3, Color("7a4a9a"))
			_e = true
			d(x - k * 0.12, y - k * 0.52, k * 0.06, Color("c8ff9a"))
			_e = false
	else:
		if kind < 2:
			for i in 4:
				l(x + (i - 1.5) * k * 0.2, y, x + (i - 1.5) * k * 0.42, y - k * (0.5 + 0.2 * (i % 2)), k * 0.14, LEAF)
		elif kind == 2:
			l(x, y, x, y - k * 0.6, k * 0.1, LEAF_D)
			for i in 5:
				d(x + cos(i * 1.257) * k * 0.2, y - k * 0.65 + sin(i * 1.257) * k * 0.2, k * 0.14, WHITE)
			d(x, y - k * 0.65, k * 0.1, GOLD)
		else:
			o(x, y - k * 0.12, k * 0.3, k * 0.18, STONE)
			o(x - k * 0.08, y - k * 0.18, k * 0.14, k * 0.07, STONE_L)


## Plain scenery where no prop stands: a tree, a bush or a rock, in the lawn's own colours for this mood.
func _scenery(id: String, x: float, y: float, s: float, seed: float, gnd: Dictionary) -> void:
	var tree: Color = gnd["tree"]
	var hi: Color = gnd["tree_hi"]
	o(x, y, s * 0.26, s * 0.045, SHADOW)
	_e = true
	if id == "_rock":
		hd(x, y, s * 0.2, s * 0.16, _dim(STONE_D))
		hd(x - s * 0.04, y - s * 0.02, s * 0.14, s * 0.12, _dim(STONE))
		hd(x + s * 0.17, y, s * 0.1, s * 0.08, _dim(STONE))
	elif id == "_bush":
		if _mood < -0.45:
			for i in 5:
				lt(x, y, x + (i - 2.0) * s * 0.1, y - s * (0.22 + 0.08 * (i % 2)), s * 0.03, s * 0.008, _dim(CHAR))
		else:
			d(x - s * 0.13, y - s * 0.09, s * 0.11, tree)
			d(x + s * 0.13, y - s * 0.08, s * 0.1, tree)
			d(x, y - s * 0.13, s * 0.15, tree)
			d(x - s * 0.04, y - s * 0.18, s * 0.07, hi)
	else:
		var th := s * (0.75 + 0.3 * _h(seed, 3.0))
		if _mood < -0.45:
			_dead_tree(x, y, th, (_h(seed, 4.0) - 0.5) * 0.3, _dim(CHAR), seed)
		else:
			var sway := sin(clock * 0.8 + seed) * th * 0.012
			r(x - th * 0.045, y - th * 0.5, th * 0.09, th * 0.5, _dim(WOOD_D))
			d(x - th * 0.17 + sway, y - th * 0.52, th * 0.2, tree)
			d(x + th * 0.18 + sway, y - th * 0.55, th * 0.21, tree)
			d(x + sway, y - th * 0.7, th * 0.27, tree)
			d(x - th * 0.08 + sway, y - th * 0.8, th * 0.12, hi)
			if _mood > 0.45:
				for i in 4:
					d(x + (_h(seed, 5.0 + i) - 0.5) * th * 0.5 + sway, y - th * (0.5 + 0.35 * _h(seed, 9.0 + i)), th * 0.035, WHITE)
	_e = false


## A colour as the night would have it (for things drawn with the lawn's own, already-night colours).
static func _dim(c: Color) -> Color:
	return Color(c.r * 0.5 + 0.03, c.g * 0.52 + 0.05, c.b * 0.62 + 0.13, c.a) if Palette.night else c


func _sky_unit() -> float:
	return minf(_zone.size.y, _zone.size.x * 0.5)


## Where a sun or the eclipse hangs: clear of the fire's side of the sky.
func _sky_spot(id: String) -> Vector2:
	var z := _zone
	var u := _sky_unit()
	var fxn := (_fire_base.x - z.position.x) / maxf(z.size.x, 1.0)
	var both := _sky_on.has("eclipse") and _sky_on.has("summer")
	var fr := 0.8
	var fyy := 0.4
	if absf(fxn - 0.5) < 0.12:
		fr = 0.84 if id == "eclipse" or not both else 0.14
	else:
		fr = 0.82 if id == "eclipse" or not both else 0.56
		if fxn > 0.5:
			fr = 1.0 - fr
	if id == "summer":
		fyy = 0.36
	var m := u * 0.42
	return Vector2(clampf(z.position.x + z.size.x * fr, z.position.x + m, z.end.x - m), maxf(z.position.y + z.size.y * fyy, z.position.y + m))


## The suns and the eclipse: behind the hills.
func _sky_back() -> void:
	if _zone.size.y < 24.0:
		return
	var u := _sky_unit()
	if _sky_on.has("summer"):
		var p := _sky_spot("summer")
		var dir := 1.0 if p.x < _zone.position.x + _zone.size.x * 0.5 else -1.0
		_sun(p.x, p.y, u * 0.16, Color("ffc23d"), Color("ffab2e"), clock * 0.2)
		_sun(p.x + dir * u * 0.52, p.y - u * 0.08, u * 0.11, Color("ff9f5a"), Color("ff7a59"), -clock * 0.25)
	if _sky_on.has("eclipse"):
		var p := _sky_spot("eclipse")
		_black_sun(p.x, p.y, u * 0.2)


## Lanterns and fireworks: in the air, in front of the hills and behind everyone.
func _sky_front() -> void:
	if _zone.size.y < 24.0:
		return
	var z := _zone
	var u := _sky_unit()
	var fxn := (_fire_base.x - z.position.x) / maxf(z.size.x, 1.0)
	if _sky_on.has("lanterns"):
		var n := clampi(int(z.size.x / 80.0), 6, 14)
		for i in n:
			var v := fposmod(clock * (0.02 + 0.012 * _h(i, 51.0)) + _h(i, 52.0), 1.0)
			var x := z.position.x + z.size.x * (0.05 + 0.9 * _h(i, 53.0)) + sin(v * 6.0 + i * 1.7) * u * 0.04
			var k := u * 0.07 * (1.0 - 0.45 * v)
			var y := lerpf(z.end.y + u * 0.12, z.position.y + k * 2.0, v)
			_lantern(x, y, k, LANTERN_COLS[i % 5], clampf(v * 8.0, 0.0, 1.0) * clampf((1.0 - v) * 5.0, 0.0, 1.0))
	if _sky_on.has("fireworks"):
		for i in 3:
			var fr: float = [0.56, 0.74, 0.9][i]
			if absf(fxn - 0.5) < 0.12:
				fr = [0.12, 0.86, 0.3][i]
			elif fxn > 0.5:
				fr = 1.0 - fr
			var rad := u * (0.3 - 0.04 * i)
			var x := clampf(z.position.x + z.size.x * fr, z.position.x + rad * 1.2, z.end.x - rad * 1.2)
			var y := maxf(z.position.y + z.size.y * (0.4 + 0.12 * (i % 2)), z.position.y + rad * 1.2)
			_firework(x, y, rad, 2.9 + 0.5 * i, i * 0.37, FW_COLS[(i * 2) % 6], FW_COLS[(i * 2 + 1) % 6], z.end.y)
