class_name PortraitHost
extends CanvasLayer
## Sideways play: the menus and pop-ups are designed for a tall screen, so they live in a portrait column
## (a 1080 x 1920 SubViewport) shown in the middle of the wide screen. Anything added with `put()` thinks
## it's on a portrait phone (get_viewport_rect is 1080 x 1920) and gets input as usual.
## `dim`: a dark sheet over the rest of the screen while something's in it (for pop-ups over the game).
## With `auto_hide`, the host hides itself whenever it's empty.
##
## `zoom` (pop-ups over the game): the column isn't always shown whole. Most cards are a panel in the middle
## of a tall, mostly empty screen, and the whole column fitted to a sideways phone draws them at about half
## size. So the host looks at what's actually drawn (the solid part of the picture: a card, its buttons, not
## the see-through sheet behind it) and moves in on that, until the card's the size it is upright or as big
## as the screen's height allows. It keeps looking, so a card that grows gets its room back. And a card that
## dims the screen itself gets that dimming carried out to the screen's edges, instead of a darker stripe.

const SIZE := Vector2i(1080, 1920)
## Room kept above and below what's drawn.
const PAD := 44.0
## Never bigger than upright (1: a design pixel is a screen pixel).
const ZOOM_MAX := 1.0
const SHADE := Color(0.08, 0.06, 0.14, 0.62)
## Most cards' own sheets are this colour, at one strength or another.
const SHEET := Color(0.1, 0.08, 0.16)
## The picture's read at this fraction of its size: a cell is 16 design pixels.
const CELL := 16
## A card that draws right to the column's edges (sunbeams, a banner) fades out over this much of the
## column's width at each side, into the dimming beside it, instead of stopping dead.
const FADE := 0.14
const FADE_CODE := "shader_type canvas_item;
uniform float fade = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float m = 1.0;
	if (fade > 0.001) {
		m = smoothstep(0.0, fade, UV.x) * smoothstep(0.0, fade, 1.0 - UV.x);
	}
	COLOR = vec4(c.rgb, c.a * m);
}"

var dim := false
var auto_hide := false
var zoom := false

var _shade: ColorRect
var _side_l: ColorRect
var _side_r: ColorRect
var _box: SubViewportContainer
var _fade_l: TextureRect        # under the column's edges while it fades: what keeps the dimming even there
var _fade_r: TextureRect
var _fade_grad: Gradient
var _fade_for := Color(0, 0, 0, -1.0)   # the sheet the gradient was last worked out for
var _edgy := false              # the card draws out to the column's edges
var _fade := 0.0                # how much of the fade is on (0 to 1)
var vp: SubViewport

var _focus := Rect2()         # what to keep in view, in the column's own pixels (nothing: the whole column)
var _sheet := 0.0             # how dark the card's own sheet is (0: it has none)
var _sheet_hue := SHEET       # ...and its colour
var _k := 0.0                 # the scale shown now (0: not placed yet)
var _y := 0.0                 # ...and the column's top
var _since := 0.0             # seconds since something last changed (a card arrived, a touch)
var _looked := 0.0            # ...and when it was last looked at
var _had := 0
var _set := false             # the card's been sized up once: from here the view only widens, never moves in


## Where a tall card goes when it's opened from a screen that's laid out wide itself: the screen's own
## node upright (or inside a column already), a zoomed column over it on a wide screen.
static func cards(from: Node, at_layer := 90) -> Node:
	var v := from.get_viewport().get_visible_rect().size
	if v.x <= v.y:
		return from
	var h: PortraitHost = from.get_meta("cards_host") if from.has_meta("cards_host") else null
	if h == null or not is_instance_valid(h):
		h = PortraitHost.new()
		h.dim = true
		h.zoom = true
		h.auto_hide = true
		h.layer = at_layer
		from.add_child(h)
		from.set_meta("cards_host", h)
	return h.vp


func _ready() -> void:
	_shade = ColorRect.new()
	_shade.color = SHADE if dim else Color(0, 0, 0, 0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP if dim else Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_side_l = ColorRect.new()
	_side_r = ColorRect.new()
	for s: ColorRect in [_side_l, _side_r]:
		s.color = Color(SHEET, 0.0)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(s)
	_fade_grad = Gradient.new()
	var gt := GradientTexture2D.new()
	gt.gradient = _fade_grad
	gt.width = 64
	gt.height = 4
	_fade_l = TextureRect.new()
	_fade_r = TextureRect.new()
	for t: TextureRect in [_fade_l, _fade_r]:
		t.texture = gt
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.visible = false
		add_child(t)
	_fade_r.flip_h = true
	_box = SubViewportContainer.new()
	_box.stretch = false
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	if zoom:
		var sh := Shader.new()
		sh.code = FADE_CODE
		var mat := ShaderMaterial.new()
		mat.shader = sh
		_box.material = mat
	add_child(_box)
	vp = SubViewport.new()
	vp.size = SIZE
	vp.transparent_bg = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.handle_input_locally = true
	_box.add_child(vp)
	_place(true)
	get_viewport().size_changed.connect(_place.bind(true))


## Where the column should be: {k, y}.
func _aim() -> Dictionary:
	var v := get_viewport().get_visible_rect().size
	var whole := v.y / float(SIZE.y)
	if not zoom or _focus.size.y <= 0.0:
		return {"k": whole, "y": 0.0}
	var k := clampf(v.y / (_focus.size.y + 2.0 * PAD), whole, minf(ZOOM_MAX, v.x / float(SIZE.x)))
	# (What's drawn in the middle of the screen; never past the column's own top or bottom.)
	var half := v.y / k / 2.0
	var cy := clampf(_focus.get_center().y, half, maxf(SIZE.y - half, half))
	return {"k": k, "y": v.y / 2.0 - cy * k}


func _place(at_once := false, delta := 0.0) -> void:
	var v := get_viewport().get_visible_rect().size
	var to := _aim()
	if at_once or _k <= 0.0:
		_k = to["k"]
		_y = to["y"]
	else:
		var w := 1.0 - exp(-delta * 14.0)
		_k = lerpf(_k, to["k"], w)
		_y = lerpf(_y, to["y"], w)
		if absf(_k - float(to["k"])) < 0.0005:
			_k = to["k"]
			_y = to["y"]
	# (A whole number of pixels wide, at a whole pixel: no seam where the column meets the shade beside it.)
	var wide := roundf(SIZE.x * _k)
	var k := wide / SIZE.x
	var x := roundf((v.x - wide) / 2.0)
	_box.size = Vector2(SIZE)
	_box.scale = Vector2(k, k)
	_box.position = Vector2(x, roundf(_y))
	# The card's own sheet, carried out to the edges (and then this host's isn't needed on top of it).
	var own := zoom and _sheet > 0.12
	_side_l.position = Vector2.ZERO
	_side_l.size = Vector2(maxf(x, 0.0), v.y)
	_side_r.position = Vector2(x + wide, 0)
	_side_r.size = Vector2(maxf(v.x - _side_r.position.x, 0.0), v.y)
	var side_a := _sheet if own else 0.0
	var shade_a := 0.0 if own or not dim else SHADE.a
	var w2 := 1.0 if at_once else 1.0 - exp(-delta * 10.0)
	_side_l.color = Color(_sheet_hue, lerpf(_side_l.color.a, side_a, w2))
	_side_r.color = _side_l.color
	_shade.color.a = lerpf(_shade.color.a, shade_a, w2)
	# The fade at the column's edges, and under it a strip that makes up exactly the dimming the fade takes
	# away (so it's the card's sunbeams that fade, never the dark behind them).
	_fade = lerpf(_fade, 1.0 if (own and _edgy) else 0.0, w2)
	if _box.material:
		(_box.material as ShaderMaterial).set_shader_parameter("fade", FADE * _fade)
	var on := _fade > 0.01
	_fade_l.visible = on
	_fade_r.visible = on
	if on:
		var now := Color(_sheet_hue, _sheet)
		if absf(now.a - _fade_for.a) > 0.004 or absf(now.r - _fade_for.r) + absf(now.g - _fade_for.g) + absf(now.b - _fade_for.b) > 0.01:
			_fade_for = now
			var offs := PackedFloat32Array()
			var cols := PackedColorArray()
			for i in 17:
				var t := i / 16.0
				var m := t * t * (3.0 - 2.0 * t)
				offs.append(t)
				cols.append(Color(_sheet_hue, clampf(1.0 - (1.0 - _sheet) / maxf(1.0 - _sheet * m, 0.0001), 0.0, 1.0)))
			_fade_grad.offsets = offs
			_fade_grad.colors = cols
		var fw := wide * FADE * _fade
		var rise := _side_l.color.a / maxf(_sheet, 0.01)
		for t: TextureRect in [_fade_l, _fade_r]:
			t.size = Vector2(fw, v.y)
			t.modulate.a = clampf(rise, 0.0, 1.0)
		_fade_l.position = Vector2(x, 0)
		_fade_r.position = Vector2(x + wide - fw, 0)


func put(node: Node) -> void:
	vp.add_child(node)
	visible = true
	_since = 0.0
	_looked = -1.0


func _input(e: InputEvent) -> void:
	# (A touch usually changes what's showing: look again soon.)
	if zoom and visible and (e is InputEventMouseButton or e is InputEventScreenTouch) and not e.is_pressed():
		_since = 0.0
		_looked = -1.0


func _process(delta: float) -> void:
	var n := vp.get_child_count()
	if auto_hide:
		visible = n > 0
	if n != _had:
		_had = n
		_since = 0.0
		_looked = -1.0
		_set = false
		_focus = Rect2()
		if n == 0:
			_focus = Rect2()
			_sheet = 0.0
			_k = 0.0
			_place(true)
	if not zoom or n == 0:
		return
	_since += delta
	# Looks at the picture a few times as a card settles in, then every couple of seconds.
	var due := false
	for at: float in [0.3, 0.8, 1.4]:
		if _since >= at and _looked < at:
			due = true
	if _since - _looked >= 2.0:
		due = true
	if due:
		_looked = _since
		_look()
	_place(false, delta)


## A card that knows better than the picture says so: `land_focus() -> Rect2`, in the column's pixels (the
## win card, whose sunbeams fill the screen but aren't what needs seeing).
func _told() -> Rect2:
	for c in vp.get_children():
		if c.has_method("land_focus"):
			return c.land_focus()
	return Rect2()


## Finds what's drawn, and how dark the sheet behind it is.
func _look() -> void:
	var tex := vp.get_texture()
	var img: Image = tex.get_image() if tex else null
	if img == null or img.is_empty():
		return
	var step := 1
	while step < CELL:
		img.shrink_x2()
		step *= 2
	var w := img.get_width()
	var h := img.get_height()
	# The sheet: the corners, where no card is. (Some sheets are nearly solid, like the dark behind a present:
	# then it's by colour that the card's told from it.)
	var c0 := img.get_pixel(1, 1)
	var sheet_a := minf(minf(c0.a, img.get_pixel(w - 2, 1).a), minf(img.get_pixel(1, h - 2).a, img.get_pixel(w - 2, h - 2).a))
	var same := true
	for c: Color in [img.get_pixel(w - 2, 1), img.get_pixel(1, h - 2), img.get_pixel(w - 2, h - 2)]:
		if absf(c.r - c0.r) + absf(c.g - c0.g) + absf(c.b - c0.b) + absf(c.a - c0.a) > 0.08:
			same = false
	var top := -1
	var bottom := -1
	for y in h:
		var n := 0
		for x in w:
			var c := img.get_pixel(x, y)
			# What's drawn: anything that isn't the sheet. (With no one sheet to tell it from, as on a stage
			# of sunbeams, that's everything solid.)
			if same:
				if absf(c.r - c0.r) + absf(c.g - c0.g) + absf(c.b - c0.b) + absf(c.a - c0.a) > 0.15:
					n += 1
			elif c.a >= 0.5:
				n += 1
		# (A row counts with a short word's worth in it: a text link under a card must stay in view, a stray
		# spark needn't.)
		if n >= 3:
			if top < 0:
				top = y
			bottom = y
	var told: Rect2 = _told()
	if told.size.y > 0.0:
		_focus = told
	elif top < 0:
		if not _set:
			_focus = Rect2()
	else:
		var r := Rect2(0, top * step, SIZE.x, (bottom - top + 1) * step)
		# Sized up once as the card arrives. After that the view only ever widens, to take in something new
		# (a button that turns up late): a card that kept moving in and out would slide its buttons out from
		# under a thumb.
		if not _set or _focus.size.y <= 0.0:
			_focus = r
			_set = _since >= 0.3
		elif r.position.y < _focus.position.y - 24.0 or r.end.y > _focus.end.y + 24.0:
			_focus = _focus.merge(r)
	# The sheet goes out to the screen's edges in its own colour once it's nearly solid (a dark stage with
	# sunbeams, a page with a background of its own): the corners' average. Lighter sheets are all one hue.
	# (Any sheet at all is matched from the picture: a see-through one comes out of the column a touch darker
	# than its own colour says, and over a pale screen that shows as a stripe.)
	_sheet = sheet_a
	if sheet_a > 0.12 and same:
		_sheet_hue = Color(c0.r, c0.g, c0.b)
	elif sheet_a >= 0.8:
		var sum := Color(0, 0, 0, 0)
		for c: Color in [c0, img.get_pixel(w - 2, 1), img.get_pixel(1, h - 2), img.get_pixel(w - 2, h - 2)]:
			sum += c
		_sheet_hue = Color(sum.r / 4.0, sum.g / 4.0, sum.b / 4.0)
	else:
		_sheet_hue = SHEET
	# A card that says it draws right out to the column's edges (`land_bleed()`: sunbeams, a banner) has them
	# fade out there. Its bare sheet is the darkest thing down the two edges, since its corners may be in a beam.
	_edgy = false
	if _bleeds():
		var bare := c0
		var dark := 99.0
		for y in h:
			for x: int in [1, w - 2]:
				var c := img.get_pixel(x, y)
				var lum := (c.r + c.g + c.b) * c.a + (1.0 - c.a) * 3.0
				if lum < dark:
					dark = lum
					bare = c
		_edgy = bare.a > 0.12
		if _edgy:
			_sheet = bare.a
			_sheet_hue = Color(bare.r, bare.g, bare.b)


func _bleeds() -> bool:
	for c in vp.get_children():
		if c.has_method("land_bleed") and c.land_bleed():
			return true
	return false
