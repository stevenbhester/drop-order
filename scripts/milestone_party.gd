class_name MilestoneParty
extends CanvasLayer
## A milestone job won (Milestones): a little cartoon over everything, like the ones that play when you've
## eaten enough plates at a conveyor sushi place. Cheap, cheerful and over in a few seconds; a tap ends it.
## Drawn in code, side on: a street of houses with faces, the van (in the player's paint) with eyes, and
## whatever the milestone's "kind" does (Milestones.LIST):
##   "flip"    the van skids in, crouches and does a backflip; the houses pop up cheering; "50" slams down
##   "tower"   packages rain onto the van's roof and stack up (the count races to 100), the tower wobbles,
##             the van blasts off with it, the sky goes to night and fills with fireworks, and it comes
##             back down on a parachute while the packages rain back down
##   "trophy"  the Baron strolls in, sneering; the van screeches up, a giant trophy lands on its roof, he
##             bursts into tears under his own rain cloud, the van backflips with the trophy, fireworks;
##             he runs off bawling
## Then `done` (the brag card is the caller's: MilestoneCard).

signal done

const INK := Color(0.12, 0.07, 0.2)
const GOLD := Color("ffd23f")
const HOUSE_COLS := [Color("ff8fa3"), Color("ffd166"), Color("8ecae6"), Color("b5e48c"), Color("cdb4db")]
const TIMES := {"flip": 7.5, "tower": 9.8, "trophy": 10.4}

var job := 50

var _d := {}
var _kind := "flip"
var _end := 7.5
var _root: Control
var _t := 0.0
var _closing := false
var _fx: Fx
var _confetti: Confetti
## [time, Callable], in time order; each fires once as the clock passes it.
var _cues: Array = []
var _next_cue := 0
## Fireworks: [launch time, x (0..1 of the width), apex (0..1 of the height), colour, sparks].
var _shells: Array = []
## When the houses pop up and start cheering (<0: not in this one).
var _houses_at := 2.0
var _slam_at := 2.6
var _paint := "classic"


func _ready() -> void:
	add_to_group(Music.HUSH_GROUP)      # (the background music waits while this is up)
	layer = 88
	_d = Milestones.def(job)
	_kind = str(_d.get("kind", "flip"))
	_end = float(TIMES.get(_kind, 8.0))
	_paint = Progress.paint if Progress.paint != "" else "classic"
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_input)
	_root.draw.connect(_draw_it)
	add_child(_root)
	_confetti = Confetti.new()
	_root.add_child(_confetti)
	_fx = Fx.new()
	_root.add_child(_fx)
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.15)
	_plan()


func _cue(at: float, f: Callable) -> void:
	_cues.append([at, f])


## The beats: sounds, bursts and cheers, by the clock.
func _plan() -> void:
	match _kind:
		"flip":
			_houses_at = 2.0
			_slam_at = 2.6
			_cue(0.0, func(): Sfx.play("whoosh", 0.9, -2.0))
			_cue(0.75, func(): Sfx.play("screech", 1.2, -8.0))
			_cue(1.4, func():
				Sfx.play("whoosh", 1.4, -2.0)
				Sfx.play("pop", 0.8, -2.0))
			_cue(2.4, func(): _thud())
			_cue(4.6, func():
				Sfx.play("beep", 1.0, -4.0)
				Sfx.play("sparkle", 1.2, -6.0))
			_cue(4.0, func(): _cannons(50))
			_cue(5.6, func(): _cannons(40))
			_fireworks(3.2, 2, 1.0)
		"tower":
			_houses_at = 5.6
			_slam_at = 6.0
			_cue(0.0, func(): Sfx.play("whoosh", 0.9, -2.0))
			_cue(0.75, func(): Sfx.play("screech", 1.2, -8.0))
			for i in _stack_n():
				_cue(_box_lands(i), func():
					Sfx.play("thunk", 1.0 + i * 0.07, -5.0)
					Sfx.haptic(8, 0.6, "milestone_party:box"))
			_cue(4.1, func(): Sfx.play("whoomp", 0.7, -2.0))
			_cue(4.8, func():
				Sfx.play("whoosh", 0.6, 0.0)
				Sfx.play("crash", 1.3, -10.0)
				Sfx.haptic(40, 1.0, "milestone_party:blast"))
			_cue(8.8, func(): _thud())
			_cue(7.2, func(): _cannons(50))
			_fireworks(5.2, 10, 3.6)
		"trophy":
			_houses_at = 3.4
			_slam_at = 3.4
			_cue(0.1, func(): Sfx.play("laugh", 1.0, -6.0))
			_cue(1.5, func(): Sfx.play("beep", 1.0, -4.0))
			_cue(1.8, func(): Sfx.play("whoosh", 0.9, -2.0))
			_cue(2.45, func():
				Sfx.play("screech", 1.2, -8.0)
				Sfx.play("bonk", 0.7, -4.0))
			_cue(3.2, func():
				_thud()
				Sfx.play("sparkle", 1.0, -3.0))
			_cue(3.6, func(): Sfx.play("fail", 0.7, -6.0))
			_cue(5.0, func(): Sfx.play("whoosh", 1.4, -2.0))
			_cue(6.0, func(): _thud())
			_cue(6.2, func(): _cannons(50))
			_cue(8.2, func(): Sfx.play("whoosh", 0.7, -4.0))
			_fireworks(3.6, 12, 5.6)
	_cue(_slam_at, func(): _slam())
	if _houses_at >= 0.0:
		for i in HOUSE_COLS.size():
			_cue(_houses_at + i * 0.09, func(): Sfx.play("pop", 1.0 + i * 0.12, -6.0))
		var cheers: Array = _d.get("cheers", ["YAY!"])
		for k in 5:
			_cue(_slam_at + 0.5 + k * 0.7, func():
				var hi := (k * 2 + 1) % HOUSE_COLS.size()
				var h := _house_rect(hi)
				var word := str(cheers[k % cheers.size()])
				var px := int(_u() * 0.075)
				var half := UiTheme.font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.75 + 20.0
				var cx := clampf(h.get_center().x, half, maxf(half, _root.size.x - half))
				_fx.say(Vector2(cx, h.position.y - _u() * 0.06), word, HOUSE_COLS[hi].darkened(0.35), px))
	_cues.sort_custom(func(a, b): return a[0] < b[0])


## Fireworks: `n` shells from `from`, over `span` seconds.
func _fireworks(from: float, n: int, span: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = job * 31 + n
	var cols := [Color("ff5d8f"), Color("ffd23f"), Color("5ee6ff"), Color("8cff6b"), Color("c38bff"), Color("ff9248")]
	for i in n:
		var t0 := from + span * i / maxf(1.0, n - 1.0) + rng.randf_range(-0.12, 0.12)
		_shells.append([t0, rng.randf_range(0.15, 0.85), rng.randf_range(0.12, 0.38), cols[i % cols.size()], 22 + rng.randi_range(0, 8)])
		_cue(t0 + 0.65, func(): Sfx.play("pop", rng.randf_range(0.6, 0.9), -4.0))


func _process(delta: float) -> void:
	_t += delta
	while _next_cue < _cues.size() and _t >= float(_cues[_next_cue][0]):
		var c: Callable = _cues[_next_cue][1]
		_next_cue += 1
		c.call()
	if _t >= _end:
		_finish()
	_root.queue_redraw()


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_root.accept_event()
		if _t > 0.4:
			Sfx.play("click")
			_finish()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		done.emit()
		queue_free())


# ---------------------------------------------------------------- beats

func _thud() -> void:
	Sfx.play("thunk", 0.8, -1.0)
	Sfx.haptic(30, 1.0, "milestone_party:thud")


func _slam() -> void:
	Sfx.play("slam", 1.0, -1.0)
	Sfx.play("kaching", 1.0, -3.0)
	Sfx.play("win", 1.0, -3.0)
	Sfx.haptic(45, 1.0, "milestone_party:slam")
	_cannons(70)
	_fx.burst(_banner_at(), GOLD, 26, _u() * 1.4, _u() * 0.04)


## Confetti from both bottom corners.
func _cannons(n: int) -> void:
	var v := _root.size
	_confetti.burst(Vector2(0, v.y * 0.95), -PI / 3.0, 0.35, n)
	_confetti.burst(Vector2(v.x, v.y * 0.95), -PI * 2.0 / 3.0, 0.35, n)
	Sfx.play("pop", 1.3, -4.0)


# ---------------------------------------------------------------- layout

## The scene's unit: about the width of a phone in portrait.
func _u() -> float:
	return minf(_root.size.x, _root.size.y * 0.6)


func _ground() -> float:
	return _root.size.y * 0.72


func _van_len() -> float:
	return _u() * 0.44


func _banner_at() -> Vector2:
	var ins := UiTheme.insets(_root.get_viewport())
	return Vector2(_root.size.x / 2.0, ins.x + _root.size.y * 0.2)


## House `i`'s box (fully up), standing behind the road.
func _house_rect(i: int) -> Rect2:
	var v := _root.size
	var n := HOUSE_COLS.size()
	var w := minf(v.x / n * 0.78, _u() * 0.2)
	var h := w * 0.85
	var x := v.x * (i + 0.5) / n
	return Rect2(x - w / 2.0, _ground() - _u() * 0.05 - h, w, h)


func _k(a: float, b: float) -> float:
	return clampf((_t - a) / (b - a), 0.0, 1.0)


func _out3(u: float) -> float:
	return 1.0 - pow(1.0 - clampf(u, 0.0, 1.0), 3.0)


func _back(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 + 2.7 * pow(u - 1.0, 3.0) + 1.7 * pow(u - 1.0, 2.0)


# ---------------------------------------------------------------- the tower (job 100)

func _stack_n() -> int:
	return 11


## When box `i` lands on the roof: slow at first, then faster and faster.
func _box_lands(i: int) -> float:
	return 1.25 + 2.7 * pow(float(i) / _stack_n(), 0.7)


# ---------------------------------------------------------------- drawing

func _draw_it() -> void:
	var v := _root.size
	var night := Palette.night
	var space := _k(4.8, 5.8) if _kind == "tower" else 0.0
	# Sky (day or night; the tower's goes to night as the van heads for space), and stars.
	var top := Color("5cbcff") if not night else Color("141a3a")
	var bot := Color("c6efff") if not night else Color("3a3f78")
	top = top.lerp(Color("0b0d2a"), space)
	bot = bot.lerp(Color("2b2266"), space)
	_root.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(v.x, 0), Vector2(v.x, v.y), Vector2(0, v.y)]), PackedColorArray([top, top, bot, bot]))
	var stars := maxf(1.0 if night else 0.0, space)
	if stars > 0.0:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 40:
			var p := Vector2(rng.randf() * v.x, rng.randf() * _ground() * 0.9)
			var tw := 0.5 + 0.5 * sin(_t * 3.0 + i)
			_root.draw_circle(p, 2.0 + 2.5 * tw, Color(1, 1, 0.9, stars * (0.4 + 0.5 * tw)))
	elif _kind != "tower":
		# A sun, beaming.
		var sp := Vector2(v.x * 0.84, _ground() * 0.2)
		for i in 12:
			var a := _t * 0.6 + TAU * i / 12.0
			_root.draw_colored_polygon(PackedVector2Array([sp + Vector2(cos(a), sin(a)) * _u() * 0.09, sp + Vector2(cos(a + 0.12), sin(a + 0.12)) * _u() * 0.16,
				sp + Vector2(cos(a + 0.24), sin(a + 0.24)) * _u() * 0.09]), Color(1, 0.86, 0.3, 0.8))
		_root.draw_circle(sp, _u() * 0.08, Color("ffd23f"))
	_draw_sunburst()
	_draw_shells()
	# The street: a lawn behind, the houses, the road.
	var g := _ground()
	var lawn := Color("7ed957") if not night else Color("2f5a4b")
	_root.draw_rect(Rect2(0, g - _u() * 0.08, v.x, v.y), lawn)
	for i in HOUSE_COLS.size():
		_draw_house(i)
	var road := Color("5b5f6e") if not night else Color("3a4052")
	_root.draw_rect(Rect2(0, g - _u() * 0.05, v.x, _u() * 0.16), road)
	var dash := _u() * 0.09
	var shift := fmod(_t * 60.0, dash * 2.0)
	var x := -shift
	while x < v.x:
		_root.draw_rect(Rect2(x, g + _u() * 0.025, dash, _u() * 0.014), Color(1, 0.95, 0.8, 0.7))
		x += dash * 2.0
	_root.draw_rect(Rect2(0, g + _u() * 0.11, v.x, v.y), lawn.darkened(0.08))
	# Flowers and tufts down the near lawn, nodding.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 14:
		var p := Vector2(rng.randf() * v.x, g + _u() * 0.2 + rng.randf() * (v.y - g - _u() * 0.25))
		var sway := sin(_t * 3.0 + i) * 0.15
		if i % 2 == 0:
			var petal: Color = HOUSE_COLS[i % HOUSE_COLS.size()]
			var stem := p + Vector2(sin(sway) * _u() * 0.04, -_u() * 0.04)
			_root.draw_line(p, stem, lawn.darkened(0.3), 4.0, true)
			for k in 5:
				var a := TAU * k / 5.0 + sway
				_root.draw_circle(stem + Vector2(cos(a), sin(a)) * _u() * 0.014, _u() * 0.012, petal)
			_root.draw_circle(stem, _u() * 0.009, Color("ffd23f"))
		else:
			for k in 3:
				var b := p + Vector2((k - 1) * _u() * 0.012, 0)
				_root.draw_line(b, b + Vector2((k - 1) * _u() * 0.01 + sway * 8.0, -_u() * 0.03), lawn.darkened(0.25), 4.0, true)
	match _kind:
		"flip":
			_draw_flip()
		"tower":
			_draw_tower()
		"trophy":
			_draw_trophy()
	_draw_banner()
	# "Tap to go on", once the big moment's been.
	if _t > _slam_at + 0.8:
		var f := UiTheme.font()
		var tip := "Tap to go on"
		var px := int(_u() * 0.05)
		var w := f.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var ins := UiTheme.insets(_root.get_viewport())
		var a := _k(_slam_at + 0.8, _slam_at + 1.2) * (0.55 + 0.35 * sin(_t * 4.0))
		var at := Vector2(v.x / 2.0 - w / 2.0, v.y - ins.y - _u() * 0.08)
		_root.draw_string_outline(UiTheme.font(), at, tip, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(INK, a))
		_root.draw_string(UiTheme.font(), at, tip, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1, a))


## The van skids in from the left to `to_x` over `secs` (from `t0`): where its middle is, and its lean.
func _drive_in(t0: float, secs: float, to_x: float) -> Array:
	var u := _k(t0, t0 + secs)
	var x := lerpf(-_van_len(), to_x, _out3(u))
	var lean := 0.1 * smoothstep(0.55, 0.9, u) * (1.0 - _k(t0 + secs, t0 + secs + 0.25))
	return [x, lean]


func _van_y() -> float:
	return _ground() + _u() * 0.04 - _van_len() * 0.3


func _draw_flip() -> void:
	var L := _van_len()
	var cx := _root.size.x / 2.0
	var di := _drive_in(0.0, 1.0, cx)
	var x: float = di[0]
	var rot: float = di[1]
	var y := _van_y()
	var squash := 0.0
	var eyes := "normal"
	var hop := 0.0
	if _t >= 0.95 and _t < 1.4:
		squash = sin(PI * _k(0.95, 1.4) * 0.5)          # crouching for it
		eyes = "squint"
	elif _t >= 1.4 and _t < 2.4:
		var u := _k(1.4, 2.4)
		hop = _u() * 0.62 * sin(PI * u)
		rot = -TAU * smoothstep(0.08, 0.92, u)
		squash = -0.3 * (1.0 - u)
		eyes = "wide"
	elif _t >= 2.4:
		var u := _k(2.4, 2.75)
		squash = sin(PI * u) * 0.7
		eyes = "happy"
		if _t > 2.75:
			hop = absf(sin((_t - 2.75) * PI / 0.55)) * _u() * 0.05
			rot = sin((_t - 2.75) * PI / 0.55) * 0.05
	if _t > 4.6 and _t < 6.4:
		eyes = "hearts"
		for k in 6:
			var a := fmod(_t - 4.6 + k * 0.3, 1.8) / 1.8
			_heart(Vector2(x + (k - 2.5) * L * 0.16 + sin(_t * 3.0 + k) * 10.0, y - L * 0.4 - a * L * 0.9), L * 0.07 * (1.0 - a * 0.4), Color(1, 0.35, 0.5, 1.0 - a))
	_draw_shadow(x, L, hop)
	_draw_van(Vector2(x, y - hop), L, rot, squash, eyes, _t < 1.0 or _t > 2.75)
	if _t > 0.6 and _t < 1.3:
		_dust(Vector2(x - L * 0.3, _ground() + _u() * 0.05), _k(0.6, 1.3))


func _draw_tower() -> void:
	var L := _van_len()
	var cx := _root.size.x / 2.0
	var di := _drive_in(0.0, 1.0, cx)
	var x: float = di[0]
	var rot: float = di[1]
	var base_y := _van_y()
	var y := base_y
	var eyes := "normal"
	var squash := 0.0
	var n := _stack_n()
	var landed := 0
	for i in n:
		if _t >= _box_lands(i):
			landed = i + 1
	if _t > 1.2 and _t < 4.1:
		eyes = "wide" if landed > 6 else "normal"
		var last := _box_lands(maxi(landed - 1, 0))
		squash = 0.35 * maxf(0.0, 1.0 - (_t - last) / 0.18) if landed > 0 else 0.0
	var shake := Vector2.ZERO
	if _t >= 4.1 and _t < 4.8:
		shake = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _u() * 0.008
		eyes = "squint"
	var lift := 0.0
	if _t >= 4.8:
		var u := _k(4.8, 5.9)
		lift = u * u * (_root.size.y * 1.3)
		eyes = "wide"
	var flying := _t >= 4.1 and _t < 6.0
	var bs := L * 0.3
	if _t < 6.2:
		if lift < _u() * 0.3:
			_draw_shadow(x, L, lift)
		# Flames under it while it builds up and lifts off.
		if flying:
			var pal := AnimeFire.palette(9)
			var grow := _k(4.1, 4.8)
			for k in 3:
				var fx := x + (k - 1) * L * 0.3
				AnimeFire.draw_flame(_root, Vector2(fx, y - lift + L * 0.2) + shake, L * 0.22, L * (0.25 + 0.55 * grow) * (1.0 + 0.2 * sin(_t * 30.0 + k)), _t, k * 1.3, pal, Vector2(0, 1))
		_draw_van(Vector2(x, y - lift) + shake, L, rot, squash, eyes, _t < 1.0)
		# The stack on the roof, wobbling more the taller it gets.
		var roof := Vector2(x, y - lift - L * 0.3) + shake
		var sway := sin(_t * 2.6) * clampf(landed / float(n), 0.0, 1.0) * (1.0 - _k(4.8, 5.2) * 0.6)
		for i in n:
			var t0 := _box_lands(i)
			var at := roof + Vector2(sway * pow(float(i) / n, 2.0) * L * 0.5, -bs * (i + 0.5) * 0.98)
			if _t < t0 - 0.35:
				continue
			if _t < t0:
				var u := (_t - (t0 - 0.35)) / 0.35
				at = Vector2(at.x, lerpf(-bs, at.y, u * u))
			_root.draw_set_transform(at, sway * 0.12 * float(i) / n, Vector2.ONE)
			DrawUtil.package(_root, Vector2.ZERO, bs, Palette.pkg(["red", "yellow", "blue", "green", "purple", "orange"][i % 6]))
			_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# The count, racing up to 100 beside the stack.
		if _t > 1.2 and _t < 5.2:
			var c := int(round(job * clampf((_t - 1.25) / 2.75, 0.0, 1.0)))
			var px := int(_u() * (0.12 + 0.02 * sin(_t * 18.0)))
			var txt := "×%d" % c
			var f := UiTheme.font()
			var pos := Vector2(minf(x + L * 0.75, _root.size.x - _u() * 0.3), roof.y - bs * 2.0)
			_root.draw_set_transform(pos, -0.1, Vector2.ONE)
			_root.draw_string_outline(f, Vector2.ZERO, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 16, INK)
			_root.draw_string(f, Vector2.ZERO, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, GOLD)
			_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _t > 4.8 and _t < 6.6:
		# Smoke where it took off.
		var u := _k(4.8, 6.6)
		for k in 9:
			var a := (k - 4) / 4.0
			var p := Vector2(x + a * L * (0.6 + 1.4 * u), _ground() + _u() * 0.02 - absf(a) * L * 0.1 * u - L * 0.1)
			_root.draw_circle(p, L * (0.12 + 0.2 * u) * (1.0 - absf(a) * 0.3), Color(0.92, 0.9, 0.88, 0.85 * (1.0 - u)))
	if _t > 6.2:
		# The packages come back down all over town...
		var rng := RandomNumberGenerator.new()
		rng.seed = 100
		for j in 22:
			var t0 := 6.2 + j * 0.13
			var a := _t - t0
			if a < 0.0:
				continue
			var p := Vector2(rng.randf_range(0.05, 0.95) * _root.size.x, -bs + a * _root.size.y * 0.55)
			if p.y > _ground() + _u() * 0.04:
				continue
			_root.draw_set_transform(p, a * rng.randf_range(-4.0, 4.0), Vector2.ONE)
			DrawUtil.package(_root, Vector2.ZERO, bs * 0.7, Palette.pkg(["red", "yellow", "blue", "green", "purple", "orange"][j % 6]))
			_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# ...and the van floats down after them on a parachute, swinging.
		var u := _k(6.9, 8.8)
		var py := lerpf(-L * 1.6, base_y, _out3(u))
		var swing := sin(_t * 2.4) * 0.16 * (1.0 - u)
		var land := _k(8.8, 9.1)
		var top_c := Vector2(x, py - L * 1.25)
		if land < 1.0:
			_draw_chute(top_c, Vector2(x, py) , L, swing, 1.0 - land)
		_draw_shadow(x, L, base_y - py)
		_draw_van(Vector2(x, py), L, swing, sin(PI * land) * 0.6, "happy", false)


func _draw_trophy() -> void:
	var L := _van_len()
	var v := _root.size
	var cx := v.x * 0.36
	# The Baron: strolls in from the right, sneering at his phone, panics, bawls, runs off.
	var bx := v.x * 0.76
	var feet := Vector2(bx, _ground() + _u() * 0.06)
	var tall := _u() * 0.5
	var mood := "smug"
	var face := -1.0
	if _t < 0.8:
		feet.x = lerpf(v.x + tall * 0.6, bx, _out3(_t / 0.8))
	elif _t < 2.3:
		mood = "laugh" if _t < 1.5 else "smug"
	elif _t < 3.2:
		mood = "panic"
	elif _t < 8.2:
		mood = "cry"
	else:
		mood = "cry"
		face = 1.0
		var u := _k(8.2, 9.2)
		feet.x = lerpf(bx, v.x + tall, u * u)
		feet.y -= absf(sin(_t * 20.0)) * tall * 0.05
	if _t > 3.6 and feet.x < v.x + tall * 0.4:
		_draw_cloud(Vector2(feet.x, feet.y - tall * 1.35), tall, _k(3.6, 4.0))
	Boss.draw(_root, feet, tall, _t, mood, face)
	if mood == "cry":
		var f := UiTheme.font()
		for k in 3:
			var a := fmod(_t - 3.2 + k * 0.33, 1.0)
			var at := Vector2(feet.x + (k - 1) * tall * 0.3 - a * tall * 0.15, feet.y - tall * 1.05 - a * tall * 0.3)
			var px := int(_u() * 0.055)
			var w := f.get_string_size("WAAAH!", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			_root.draw_set_transform(at, (k - 1) * 0.25, Vector2.ONE * (0.7 + 0.5 * a))
			_root.draw_string_outline(f, Vector2(-w / 2.0, 0), "WAAAH!", HORIZONTAL_ALIGNMENT_LEFT, -1, px, 10, Color(INK, 1.0 - a))
			_root.draw_string(f, Vector2(-w / 2.0, 0), "WAAAH!", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0.6, 0.85, 1.0, 1.0 - a))
			_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# His line, before the van turns up.
	if _t > 0.6 and _t < 2.5:
		var s := _out3(_k(0.6, 0.8)) * (1.0 - _k(2.3, 2.5))
		_bubble(Vector2(clampf(bx - tall * 0.2, _u() * 0.45, v.x - _u() * 0.45), feet.y - tall * 1.45), str(_d.get("baron", "Pfft.")), s)
	# The van: screeches up, a trophy lands on it, it backflips with it, then hops for joy.
	var di := _drive_in(1.8, 0.7, cx)
	var x: float = di[0]
	var rot: float = di[1]
	var y := _van_y()
	var squash := 0.0
	var hop := 0.0
	var eyes := "normal"
	if _t >= 3.2 and _t < 3.6:
		squash = sin(PI * _k(3.2, 3.6)) * 0.8
		eyes = "squint"
	elif _t >= 3.6 and _t < 5.0:
		eyes = "happy"
		hop = absf(sin((_t - 3.6) * PI / 0.5)) * _u() * 0.03
	elif _t >= 5.0 and _t < 6.0:
		var u := _k(5.0, 6.0)
		hop = _u() * 0.62 * sin(PI * u)
		rot = -TAU * smoothstep(0.08, 0.92, u)
		eyes = "wide"
	elif _t >= 6.0:
		squash = sin(PI * _k(6.0, 6.3)) * 0.6
		eyes = "happy"
		if _t > 6.3:
			hop = absf(sin((_t - 6.3) * PI / 0.5)) * _u() * 0.05
	if _t >= 1.8:
		_draw_shadow(x, L, hop)
		_draw_van(Vector2(x, y - hop), L, rot, squash, eyes, _t < 2.5 or _t > 6.3)
		if _t > 2.2 and _t < 2.9:
			_dust(Vector2(x - L * 0.3, _ground() + _u() * 0.05), _k(2.2, 2.9))
	# The trophy: falls from the sky onto the roof, and rides there (through the flip too).
	if _t >= 2.8:
		var c := Vector2(x, y - hop)
		var u := _k(2.8, 3.2)
		var sit := Vector2(0, -L * 0.3 + 4.0)
		var fall := Vector2(0, lerpf(-v.y, 0.0, u * u))
		var q := Transform2D(rot, c) * (sit + Vector2(0, L * 0.3 * squash * 0.2))
		_draw_cup(q + fall, L * 0.62, rot)


# ---------------------------------------------------------------- bits

## The van, side on, facing right, its middle at `c`, `L` long: cargo box in the player's paint, cab, wheels,
## big cartoon eyes on the windscreen and a grin on the bumper. `squash` (+ down, - stretched).
func _draw_van(c: Vector2, L: float, rot: float, squash: float, eyes: String, spinning: bool) -> void:
	var H := L * 0.6
	_root.draw_set_transform(c + Vector2(0, H * 0.5 * squash * 0.2), rot, Vector2(1.0 + squash * 0.18, 1.0 - squash * 0.22))
	var body := Cosmetics.body_color(_paint)
	var cab := Cosmetics.cab_color(_paint)
	var dark := Color(INK, 0.85)
	# Outline, then the cargo box and the cab.
	DrawUtil.rrect(_root, Rect2(-L * 0.5 - 6, -H * 0.5 - 6, L * 0.72 + 12, H * 0.82 + 12), dark, L * 0.09)
	DrawUtil.rrect(_root, Rect2(L * 0.14 - 6, -H * 0.18 - 6, L * 0.37 + 12, H * 0.5 + 12), dark, L * 0.1)
	DrawUtil.rrect(_root, Rect2(-L * 0.5, -H * 0.5, L * 0.72, H * 0.82), body, L * 0.08)
	DrawUtil.rrect(_root, Rect2(L * 0.14, -H * 0.18, L * 0.37, H * 0.5), cab, L * 0.09)
	# A stripe and a parcel on the side.
	_root.draw_rect(Rect2(-L * 0.5, H * 0.08, L * 0.72, H * 0.07), body.darkened(0.18))
	DrawUtil.package(_root, Vector2(-L * 0.15, -H * 0.15), H * 0.36, Palette.pkg("orange"), false)
	# Windscreen, with the eyes.
	var glass := Palette.VAN_GLASS
	_root.draw_colored_polygon(PackedVector2Array([Vector2(L * 0.24, -H * 0.12), Vector2(L * 0.4, -H * 0.12), Vector2(L * 0.47, H * 0.06), Vector2(L * 0.24, H * 0.06)]), glass)
	for k in 2:
		var e := Vector2(L * (0.29 + 0.1 * k), -H * 0.03)
		var r := H * 0.085
		match eyes:
			"happy":
				_root.draw_arc(e + Vector2(0, r * 0.3), r, PI * 1.1, PI * 1.9, 12, INK, r * 0.45, true)
			"squint":
				_root.draw_line(e + Vector2(-r, -r * 0.3 * (1 - 2 * k)), e + Vector2(r, r * 0.3 * (1 - 2 * k)), INK, r * 0.45, true)
			"hearts":
				_heart(e, r * 1.3, Color("ff3d6e"))
			_:
				var big := 1.35 if eyes == "wide" else 1.0
				_root.draw_circle(e, r * big, Color.WHITE)
				_root.draw_circle(e + Vector2(r * 0.25, r * 0.1), r * 0.5 * big, INK)
				_root.draw_circle(e + Vector2(r * 0.4, -r * 0.15), r * 0.16, Color.WHITE)
	# Grin, headlight, bumper.
	_root.draw_arc(Vector2(L * 0.42, H * 0.17), H * 0.07, 0.2, PI - 0.2, 10, INK, H * 0.03, true)
	_root.draw_circle(Vector2(L * 0.49, H * 0.08), H * 0.045, Color("fff3a0"))
	DrawUtil.rrect(_root, Rect2(L * 0.38, H * 0.26, L * 0.15, H * 0.07), Color("c9ccd6"), H * 0.03)
	# Wheels.
	for wx: float in [-L * 0.3, L * 0.3]:
		var wc := Vector2(wx, H * 0.33)
		var wr := L * 0.105
		_root.draw_circle(wc, wr + 5, dark)
		_root.draw_circle(wc, wr, Palette.WHEEL)
		_root.draw_circle(wc, wr * 0.48, Color("d9dce6"))
		var spin := _t * (18.0 if spinning else 2.0)
		for s in 3:
			var a := spin + TAU * s / 3.0
			_root.draw_line(wc, wc + Vector2(cos(a), sin(a)) * wr * 0.45, Color("8a8fa0"), 4.0, true)
	_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_shadow(x: float, L: float, hop: float) -> void:
	var k := clampf(1.0 - hop / (_u() * 0.8), 0.25, 1.0)
	_root.draw_set_transform(Vector2(x, _ground() + _u() * 0.075), 0.0, Vector2(1.0, 0.18))
	_root.draw_circle(Vector2.ZERO, L * 0.5 * k, Color(0, 0, 0, 0.25 * k))
	_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _dust(at: Vector2, u: float) -> void:
	for k in 5:
		var p := at + Vector2(-k * _u() * 0.05 - u * _u() * 0.1, -k * 6.0 - u * 20.0)
		_root.draw_circle(p, _u() * (0.025 + 0.02 * k) * (0.5 + u), Color(0.9, 0.86, 0.8, 0.7 * (1.0 - u)))


## A house with a face, popping up from behind the road and (once it's up) jumping and cheering.
func _draw_house(i: int) -> void:
	if _houses_at < 0.0 or _t < _houses_at + i * 0.09:
		return
	var r := _house_rect(i)
	var col: Color = HOUSE_COLS[i]
	if Palette.night:
		col = col.darkened(0.25)
	var age := _t - _houses_at - i * 0.09
	var up := _back(age / 0.35)
	var jump := absf(sin(age * 7.0 + i * 1.1)) * r.size.y * 0.14 if age > 0.35 else 0.0
	var base := Vector2(r.get_center().x, r.end.y)
	_root.draw_set_transform(base + Vector2(0, -jump), sin(age * 5.0 + i) * 0.06, Vector2(1.0, up))
	var w := r.size.x
	var h := r.size.y
	# Arms, waving.
	for sd: float in [-1.0, 1.0]:
		var sh := Vector2(sd * w * 0.48, -h * 0.5)
		var hand := sh + Vector2(sd * w * 0.25, -h * 0.35 + sin(age * 12.0 + sd) * h * 0.1)
		_root.draw_line(sh, hand, INK, w * 0.07, true)
		_root.draw_circle(hand, w * 0.07, Color.WHITE)
	DrawUtil.rrect(_root, Rect2(-w / 2.0 - 4, -h - 4, w + 8, h + 8), Color(INK, 0.85), w * 0.08)
	DrawUtil.rrect(_root, Rect2(-w / 2.0, -h, w, h), col, w * 0.07)
	# Roof and chimney.
	_root.draw_rect(Rect2(w * 0.18, -h - w * 0.45, w * 0.14, w * 0.3), col.darkened(0.45))
	_root.draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.62, -h + 4), Vector2(0, -h - w * 0.5), Vector2(w * 0.62, -h + 4)]), col.darkened(0.35))
	# Face: happy eyes, a big open mouth (the door).
	for sd: float in [-1.0, 1.0]:
		_root.draw_arc(Vector2(sd * w * 0.2, -h * 0.62), w * 0.09, PI * 1.1, PI * 1.9, 10, INK, w * 0.05, true)
		_root.draw_circle(Vector2(sd * w * 0.3, -h * 0.45), w * 0.05, Color(1, 0.45, 0.5, 0.5))
	var m := PackedVector2Array()
	for k in 13:
		var a := PI * k / 12.0
		m.append(Vector2(-cos(a) * w * 0.2, -h * 0.38 + sin(a) * h * (0.22 + 0.06 * sin(age * 14.0))))
	_root.draw_colored_polygon(m, Color("7a1f3d"))
	_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _heart(c: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		var x := 16.0 * pow(sin(a), 3.0)
		var y := 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)
		p.append(c + Vector2(x, -y) * r / 16.0)
	_root.draw_colored_polygon(p, col)


## Rays behind the big number, turning.
func _draw_sunburst() -> void:
	if _t < _slam_at:
		return
	var at := _banner_at()
	var k := _out3(_k(_slam_at, _slam_at + 0.4))
	var R := _root.size.length() * k
	for i in 18:
		var a := _t * 0.5 + TAU * i / 18.0
		_root.draw_colored_polygon(PackedVector2Array([at, at + Vector2(cos(a), sin(a)) * R, at + Vector2(cos(a + 0.17), sin(a + 0.17)) * R]), Color(1, 0.95, 0.6, 0.22))


func _draw_shells() -> void:
	for s in _shells:
		var t0: float = s[0]
		var a := _t - t0
		if a < 0.0:
			continue
		var v := _root.size
		var apex := Vector2(float(s[1]) * v.x, float(s[2]) * v.y)
		var col: Color = s[3]
		if a < 0.65:
			var u := a / 0.65
			var p := Vector2(apex.x, lerpf(_ground(), apex.y, _out3(u)))
			_root.draw_circle(p, 6.0, Color(1, 0.95, 0.8))
			_root.draw_line(p, p + Vector2(0, 40.0), Color(1, 0.9, 0.6, 0.5), 4.0)
			continue
		var b := a - 0.65
		if b > 1.4:
			continue
		var alpha := 1.0 - b / 1.4
		var n: int = s[4]
		var R := _u() * 0.24 * (1.0 - exp(-b * 4.5))
		if b < 0.12:
			_root.draw_circle(apex, _u() * 0.06 * (1.0 - b / 0.12), Color(1, 1, 1, 0.8))
		for j in n:
			var ang := TAU * j / n
			var dir := Vector2(cos(ang), sin(ang))
			var p := apex + dir * R + Vector2(0, 90.0 * b * b)
			_root.draw_line(p - dir * R * 0.18, p, Color(col, alpha * 0.6), 4.0, true)
			_root.draw_circle(p, 3.0 + 4.0 * alpha, Color(col.lerp(Color.WHITE, 0.3 * sin(_t * 20.0 + j)), alpha))


## The big number slamming down, with its word on a ribbon under it.
func _draw_banner() -> void:
	if _t < _slam_at:
		return
	var a := _t - _slam_at
	var f := UiTheme.font()
	var at := _banner_at()
	var s := lerpf(3.0, 1.0, _out3(a / 0.22)) * (1.0 + 0.04 * sin(_t * 5.0))
	var px := int(_u() * 0.42)
	var title := str(_d.get("title", str(job)))
	var w := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var alpha := clampf(a / 0.1, 0.0, 1.0)
	_root.draw_set_transform(at, -0.06 + sin(_t * 2.0) * 0.02, Vector2.ONE * s)
	_root.draw_string_outline(f, Vector2(-w / 2.0, px * 0.35 + 14), title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 40, Color(0, 0, 0, 0.3 * alpha))
	_root.draw_string_outline(f, Vector2(-w / 2.0, px * 0.35), title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 40, Color(INK, alpha))
	_root.draw_string_outline(f, Vector2(-w / 2.0, px * 0.35), title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 16, Color(1, 1, 1, alpha))
	_root.draw_string(f, Vector2(-w / 2.0, px * 0.35), title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(GOLD, alpha))
	# The ribbon.
	var word := str(_d.get("word", "JOBS!"))
	var wpx := int(_u() * 0.1)
	var ww := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, wpx).x + _u() * 0.12
	var ry := px * 0.62
	var rh := wpx * 1.4
	var red := Color("e63946")
	for sd: float in [-1.0, 1.0]:
		var e := Vector2(sd * ww / 2.0, ry + rh * 0.2)
		_root.draw_colored_polygon(PackedVector2Array([e, e + Vector2(sd * rh * 0.9, 0), e + Vector2(sd * rh * 0.6, rh * 0.5), e + Vector2(sd * rh * 0.9, rh), e + Vector2(0, rh)]), red.darkened(0.3))
	_root.draw_rect(Rect2(-ww / 2.0, ry, ww, rh), red)
	_root.draw_string(f, Vector2(-ww / 2.0 + _u() * 0.06, ry + rh * 0.5 + wpx * 0.35), word, HORIZONTAL_ALIGNMENT_LEFT, -1, wpx, Color.WHITE)
	_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A parachute over the van: a striped dome, its lines down to the roof.
func _draw_chute(top: Vector2, van: Vector2, L: float, swing: float, alpha: float) -> void:
	var R := L * 0.75
	var pts := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		pts.append(top + Vector2(cos(a) * R, sin(a) * R * 0.7).rotated(swing))
	var bottom := []
	for k in 5:
		bottom.append(top + Vector2(-R + R * 0.5 * k, 0).rotated(swing))
	for k in 4:
		var a0 := PI + PI * k / 4.0
		var a1 := PI + PI * (k + 1) / 4.0
		var seg := PackedVector2Array([top + Vector2(cos(a0) * R, 0).rotated(swing)])
		for q in 5:
			var a := lerpf(a0, a1, q / 4.0)
			seg.append(top + Vector2(cos(a) * R, sin(a) * R * 0.7).rotated(swing))
		seg.append(top + Vector2(cos(a1) * R, 0).rotated(swing))
		_root.draw_colored_polygon(seg, Color(Color("e63946") if k % 2 == 0 else Color.WHITE, alpha))
	_root.draw_polyline(pts, Color(INK, alpha), 5.0, true)
	for b: Vector2 in bottom:
		_root.draw_line(b, van + Vector2(0, -L * 0.3).rotated(swing), Color(INK, 0.7 * alpha), 3.0, true)


## A big gold cup, `s` tall, standing on `base` (tilted `rot`), with the milestone on it.
func _draw_cup(base: Vector2, s: float, rot: float) -> void:
	_root.draw_set_transform(base, rot, Vector2.ONE)
	var gold := Color("ffc53d")
	var edge := Color("b57a12")
	# Handles.
	for sd: float in [-1.0, 1.0]:
		_root.draw_arc(Vector2(sd * s * 0.3, -s * 0.72), s * 0.14, -PI / 2.0 if sd > 0 else PI / 2.0, PI / 2.0 if sd > 0 else PI * 1.5, 14, edge, s * 0.05, true)
	# Base, stem, bowl.
	DrawUtil.rrect(_root, Rect2(-s * 0.26, -s * 0.12, s * 0.52, s * 0.12), Color("6b3e1f"), s * 0.03)
	DrawUtil.rrect(_root, Rect2(-s * 0.08, -s * 0.36, s * 0.16, s * 0.26), gold.darkened(0.1), s * 0.03)
	var bowl := PackedVector2Array([Vector2(-s * 0.34, -s * 0.95)])
	for k in 13:
		var a := PI * k / 12.0
		bowl.append(Vector2(-cos(a) * s * 0.34, -s * 0.95 + sin(a) * s * 0.6))
	bowl.append(Vector2(s * 0.34, -s * 0.95))
	_root.draw_colored_polygon(bowl, gold)
	_root.draw_rect(Rect2(-s * 0.36, -s * 0.99, s * 0.72, s * 0.06), gold.lightened(0.2))
	_root.draw_line(Vector2(-s * 0.2, -s * 0.85), Vector2(-s * 0.16, -s * 0.5), Color(1, 1, 1, 0.6), s * 0.04, true)
	var f := UiTheme.font()
	var px := int(s * 0.22)
	var txt := str(job)
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_root.draw_string(f, Vector2(-w / 2.0, -s * 0.6 + px * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge.darkened(0.2))
	# A glint, now and then.
	var g := fmod(_t, 1.6)
	if g < 0.4:
		Icons.star(_root, Vector2(s * 0.22, -s * 0.9), s * 0.08 * sin(PI * g / 0.4), Color.WHITE)
	_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A little grey rain cloud of his very own, raining on him.
func _draw_cloud(c: Vector2, tall: float, k: float) -> void:
	var r := tall * 0.18 * _back(k)
	var col := Color(0.55, 0.58, 0.66)
	for q in 12:
		var a := fmod(_t * 1.6 + q * 0.37, 1.0)
		var p := c + Vector2((q - 5.5) * tall * 0.05, r * 0.5 + a * tall * 1.1)
		_root.draw_line(p, p + Vector2(-4, tall * 0.07), Color(0.55, 0.75, 1.0, 0.8 * k), 4.0, true)
	for o: Vector2 in [Vector2(-1.2, 0.2), Vector2(-0.4, -0.3), Vector2(0.5, -0.2), Vector2(1.2, 0.25), Vector2(0, 0.3)]:
		_root.draw_circle(c + o * r, r * 0.85, col)
	_root.draw_rect(Rect2(c.x - r * 1.2, c.y, r * 2.4, r * 0.6), col)


## A speech bubble centred on `c`, scaled by `s` (0 hides it).
func _bubble(c: Vector2, text: String, s: float) -> void:
	if s <= 0.01:
		return
	var px := int(_u() * 0.05)
	var f := UiTheme.font()
	var lines: Array = BossIntro.wrap_text(text, px, _u() * 0.8)
	var bw := 0.0
	for l in lines:
		bw = maxf(bw, f.get_string_size(str(l), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	bw += px * 1.4
	var bh := lines.size() * px * 1.25 + px * 0.9
	_root.draw_set_transform(c, sin(_t * 20.0) * 0.015, Vector2.ONE * s)
	DrawUtil.rrect(_root, Rect2(-bw / 2.0, -bh / 2.0 + 8, bw, bh), Color(0, 0, 0, 0.3), 30.0)
	DrawUtil.rrect(_root, Rect2(-bw / 2.0, -bh / 2.0, bw, bh), Color.WHITE, 30.0)
	_root.draw_colored_polygon(PackedVector2Array([Vector2(bw * 0.1, bh / 2.0 - 2), Vector2(bw * 0.25, bh / 2.0 - 2), Vector2(bw * 0.22, bh / 2.0 + px * 0.8)]), Color.WHITE)
	for i in lines.size():
		var lw := f.get_string_size(str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		_root.draw_string(f, Vector2(-lw / 2.0, -bh / 2.0 + px * 0.45 + px + i * px * 1.25), str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("d62839"))
	_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Sideways (PortraitHost): what's behind this card runs right out to the column's edges, so it fades there.
func land_bleed() -> bool:
	return true
