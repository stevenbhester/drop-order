class_name FireTour
extends CanvasLayer
## The quick tour of what's new round the daily, shown once (the first time the daily's screen opens on a
## build that has it): the streak's fire, friends, and a deliberately vague word about streak points and
## the score (the sage has the rest, for those who press him: DailySage). Three pages, a moving picture and
## a couple of lines each. Tending isn't in it: that stays quiet until it opens at a 3-day streak
## (Progress.tend_open; Steven, 22 Dec 2026: "kinda overwhelming so don't message about it").

signal closed

const SEEN := "fire_tour"
const PAGES := [
	{"art": "grow", "title": "Your streak is a fire now",
		"body": "Every daily you solve feeds it.\nIt gets big. Then silly. Then worrying."},
	{"art": "friends", "title": "Bring friends",
		"body": "Trade codes. Race the daily. Watch their run,\nmove by move. Then say something about it. Loudly."},
	{"art": "secret", "title": "One more thing",
		"body": "How a streak counts toward your score\nhas changed. Don't ask how.\nIt's better that way."},
]

var _root: Control
var _stage: Control
var _scene: FireScene
var _next: JuicyButton
var _x: CloseX
var _page := 0
var _t := 0.0
var _turn := 0.0
var _closing := false
var _wicked := false


## Whether the tour's still owed (never under the self-tests).
static func due() -> bool:
	if OS.get_cmdline_user_args().has("--tour"):
		return true
	return not Progress.seen_new.has(SEEN) and not Progress.auto


func _ready() -> void:
	layer = 86
	Progress.seen_new[SEEN] = true
	Progress.set_option("seen_new", Progress.seen_new)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiTheme.theme()
	_root.draw.connect(_draw_card)
	_root.gui_input.connect(_on_input)
	add_child(_root)
	# (The world page's picture is a real scene, clipped to the picture's frame.)
	_stage = Control.new()
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.visible = false
	_root.add_child(_stage)
	_scene = FireScene.new()
	_scene.mode = "surround"
	_stage.add_child(_scene)
	_next = JuicyButton.new()
	_next.bg = Palette.ACCENT
	_next.fg = Color.WHITE
	_next.font_px = 50
	_next.pressed.connect(_on_next)
	_root.add_child(_next)
	_x = CloseX.new()
	_x.pressed.connect(_close)
	_root.add_child(_x)
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.2)


func _on_next() -> void:
	Sfx.play("click", 1.0 + 0.06 * _page)
	if _page >= PAGES.size() - 1:
		_close()
		return
	_page += 1
	_turn = 0.0


## The way out for someone who doesn't care: one tap, from any page, under the Next button.
func _skip_rect() -> Rect2:
	var r := _card_rect()
	return Rect2(r.get_center().x - 260.0, r.end.y - 112.0, 520.0, 96.0)


func _on_input(e: InputEvent) -> void:
	var tap: bool = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)
	if tap and _page < PAGES.size() - 1 and _skip_rect().has_point(e.position):
		Sfx.play("click", 0.8)
		_close()


func _close() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func():
		closed.emit()
		queue_free())


func _card_rect() -> Rect2:
	var v := _root.get_viewport_rect().size
	var ins := UiTheme.insets(_root.get_viewport())
	var w := minf(980.0, v.x - 50.0)
	var h := minf(1400.0, v.y - ins.x - ins.y - 80.0)
	return Rect2((v.x - w) / 2.0, ins.x + (v.y - ins.x - ins.y - h) / 2.0, w, h)


func _art_rect(r: Rect2) -> Rect2:
	return Rect2(r.position.x + 40.0, r.position.y + 50.0, r.size.x - 80.0, 700.0)


func _process(delta: float) -> void:
	_t += delta
	_turn += delta
	var r := _card_rect()
	_x.position = Vector2(r.end.x - _x.size.x + 22.0, r.position.y - 26.0)
	_next.label = "Let's go" if _page >= PAGES.size() - 1 else "Next"
	_next.icon_name = "" if _page >= PAGES.size() - 1 else "right"
	_next.size = Vector2(r.size.x - 80.0, 130)
	_next.position = Vector2(r.position.x + 40.0, r.end.y - 250.0)
	_next.pivot_offset = _next.size / 2.0
	var world_page := str(PAGES[_page]["art"]) == "world"
	_stage.visible = world_page
	if world_page:
		var art := _art_rect(r)
		_stage.position = art.position
		_stage.size = art.size
		# The same hill, kind and then wicked, turn about.
		var wicked := int(_turn / 3.2) % 2 == 1
		var area := Rect2(Vector2.ZERO, art.size)
		if _scene.area != area or wicked != _wicked or _scene.world.is_empty():
			_wicked = wicked
			var out: Array = ["firstaid", "gnomes", "wisps", "hoard", "crown", "fouram"] if wicked else ["smores", "cookout", "lanterns", "feast", "bell", "fireworks"]
			_scene.world = {"own": out, "on": out.duplicate(), "streak": 20}
			_scene.area = area
			_scene.bands = [Rect2(10.0, art.size.y * 0.3, art.size.x - 20.0, art.size.y * 0.66)]
			_scene.refresh()
	_root.queue_redraw()


func _text(text: String, at: Vector2, px: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var f := UiTheme.font()
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := at.x if align == HORIZONTAL_ALIGNMENT_LEFT else (at.x - tw / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else at.x - tw)
	_root.draw_string(f, Vector2(x, at.y + px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _draw_card() -> void:
	var v := _root.size
	_root.draw_rect(Rect2(Vector2.ZERO, v), Color(0.08, 0.06, 0.14, 0.82))
	var r := _card_rect()
	var p: Dictionary = PAGES[_page]
	var secret := str(p["art"]) == "secret"
	DrawUtil.rrect(_root, Rect2(r.position + Vector2(0, 14), r.size), Color(0, 0, 0, 0.3), 56)
	DrawUtil.rrect(_root, r, Palette.CARD if not secret else Color("2a2140"), 56)
	var art := _art_rect(r)
	var cx := r.get_center().x
	var a := clampf(_turn / 0.25, 0.0, 1.0)
	DrawUtil.rrect(_root, art, Backdrop.TOP.lerp(Backdrop.BOTTOM, 0.5) if not secret else Color("1d1630"), 40)
	match str(p["art"]):
		"grow": _art_grow(art)
		"choose": _art_choose(art)
		"friends": _art_friends(art)
		"secret": _art_secret(art)
	var ink := Palette.TEXT if not secret else Color("f3ecff")
	var soft := Palette.TEXT_SOFT if not secret else Color("b9a9d9")
	_text("NEW", Vector2(cx, art.end.y + 50.0), 28, Color(Palette.ACCENT, a))
	_text(str(p["title"]), Vector2(cx, art.end.y + 112.0), 58, Color(ink, a))
	_root.draw_multiline_string(UiTheme.font(), Vector2(r.position.x + 50.0, art.end.y + 200.0), str(p["body"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 100.0, 36, -1, Color(soft, a))
	if _page < PAGES.size() - 1:
		var sk := _skip_rect()
		_text("Don't care, let me play", sk.get_center(), 34, Color(soft, 0.9))
		var tw := UiTheme.font().get_string_size("Don't care, let me play", HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		_root.draw_line(sk.get_center() + Vector2(-tw / 2.0, 24.0), sk.get_center() + Vector2(tw / 2.0, 24.0), Color(soft, 0.45), 3.0)
	for i in PAGES.size():
		var on := i == _page
		_root.draw_circle(Vector2(cx + (i - (PAGES.size() - 1) / 2.0) * 36.0, r.end.y - 286.0), 9.0 if on else 6.0, Palette.ACCENT if on else Color(ink, 0.25))


## Four fires in a row, each bigger than the last, lighting up one after another.
func _art_grow(art: Rect2) -> void:
	var tiers := [1, 2, 3, 5]
	var days := ["day 1", "day 3", "day 7", "day 30"]
	var base := art.end.y - 110.0
	var xs := [0.11, 0.3, 0.53, 0.81]
	for i in 4:
		var lit := clampf((_turn - 0.25 - i * 0.45) / 0.3, 0.0, 1.0)
		var x: float = art.position.x + art.size.x * xs[i]
		var s := minf(100.0 + i * 22.0, minf((art.size.y - 190.0) / FireScene.HEIGHTS[tiers[i]], art.size.x * 0.3 / FireScene.WIDTHS[tiers[i]]))
		if lit > 0.0:
			_root.draw_set_transform(Vector2(x, base), 0.0, Vector2(lit, lit))
			FireScene.draw_fire(_root, Vector2.ZERO, s, tiers[i], _t + i)
			_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_text(str(days[i]), Vector2(x, art.end.y - 50.0), 30, Color(Palette.TEXT_SOFT, 0.4 + 0.6 * lit))
		if i < 3:
			Icons.draw(_root, "right", Vector2(art.position.x + art.size.x * (xs[i] + xs[i + 1]) / 2.0, base - 40.0), 44.0, Color(Palette.TEXT, 0.25))


## Kind or wicked: the same marshmallows, two ways, and the ember it costs dropping in.
func _art_choose(art: Rect2) -> void:
	var cx := art.get_center().x
	var xs := [art.position.x + art.size.x * 0.26, art.end.x - art.size.x * 0.26]
	var pick := int(_turn / 1.6) % 2
	for i in 2:
		var evil := i == 1
		var grow := 14.0 if pick == i else 0.0
		var tile := Rect2(xs[i] - 200.0, art.position.y + 120.0, 400.0, 460.0).grow(grow)
		DrawUtil.rrect(_root, Rect2(tile.position + Vector2(0, 8), tile.size), Color(0, 0, 0, 0.12), 36)
		DrawUtil.rrect(_root, tile, FireTend.EVIL_BG if evil else FireTend.NICE_BG, 36)
		FireScene.draw_prop(_root, "firstaid" if evil else "smores", Vector2(xs[i], tile.position.y + 330.0), 300.0, _t, 2)
		_text("Be wicked" if evil else "Be kind", Vector2(xs[i], tile.end.y - 54.0), 40, FireTend.EVIL if evil else FireTend.NICE)
	_text("or", Vector2(cx, art.position.y + 350.0), 44, Palette.TEXT_SOFT)
	# The ember, dropping onto whichever's picked.
	var u := fposmod(_turn, 1.6) / 1.6
	var from := Vector2(cx, art.position.y + 64.0)
	var to := Vector2(xs[pick], art.position.y + 150.0)
	Daily.draw_sp(_root, from.lerp(to, clampf(u * 2.0, 0.0, 1.0)) + Vector2(0, -30.0 * sin(clampf(u * 2.0, 0.0, 1.0) * PI)), 80.0)


## Two fires with a road between them, a board of three, and a shout.
func _art_friends(art: Rect2) -> void:
	var cx := art.get_center().x
	var names := ["Erin", "You", "Thomas"]
	var scores := ["251", "238", "168"]
	for i in 3:
		var slide := clampf((_turn - 0.2 - i * 0.18) / 0.3, 0.0, 1.0)
		var row := Rect2(art.position.x + 70.0 + 80.0 * (1.0 - slide), art.position.y + 60.0 + i * 128.0, art.size.x - 140.0, 108.0)
		DrawUtil.rrect(_root, Rect2(row.position + Vector2(0, 6), row.size), Color(0, 0, 0, 0.1 * slide), 30)
		DrawUtil.rrect(_root, row, Color(Palette.SURFACE if i != 1 else Palette.SURFACE.lerp(Palette.ACCENT, 0.16), slide), 30)
		var mc := row.position + Vector2(60, 54)
		_root.draw_circle(mc, 32.0, Color(FriendsCard.MEDALS[i], slide))
		_text(str(i + 1), mc, 36, Color(Color("2b2233"), slide))
		FireScene.draw_fire(_root, row.position + Vector2(150, 92), 36.0, [4, 3, 2][i], _t + i * 1.3)
		_text(str(names[i]), row.position + Vector2(216, 54), 40, Color(Palette.TEXT, slide), HORIZONTAL_ALIGNMENT_LEFT)
		_text(str(scores[i]), row.position + Vector2(row.size.x - 36.0, 54), 50, Color(Palette.TEXT, slide), HORIZONTAL_ALIGNMENT_RIGHT)
	# A reaction, popping in under the board.
	var pop := clampf((_turn - 1.1) / 0.25, 0.0, 1.0)
	if pop > 0.0:
		var b := Rect2(cx - 380.0, art.end.y - 220.0 + 30.0 * (1.0 - pop), 760.0, 150.0)
		var col := Color("8b7fd8")
		DrawUtil.rrect(_root, b, Color(col, 0.2 * pop), 36)
		_root.draw_colored_polygon(PackedVector2Array([b.position + Vector2(70, 148), b.position + Vector2(120, 148), b.position + Vector2(64, 180)]), Color(col, 0.2 * pop))
		Icons.draw(_root, "megaphone", b.position + Vector2(76, 75), 80.0 * (1.0 + 0.08 * sin(_t * 8.0)), Color(col.darkened(0.2), pop))
		_text("THOMAS", b.position + Vector2(150, 44), 26, Color(col.darkened(0.3), pop), HORIZONTAL_ALIGNMENT_LEFT)
		_text("WITCHCRAFT. I'm calling the authorities.", b.position + Vector2(150, 96), 32, Color(Palette.TEXT, pop), HORIZONTAL_ALIGNMENT_LEFT)


## An ember in the dark, a question mark circling it, and eyes that open late.
func _art_secret(art: Rect2) -> void:
	var c := art.get_center() + Vector2(0, 20.0)
	for i in 5:
		_root.draw_circle(c, 300.0 - i * 50.0, Color(Color("7a4fb0"), 0.07))
	for i in 12:
		var p := art.position + Vector2(fposmod(i * 211.7 + _t * 5.0, art.size.x), fposmod(i * 97.3, art.size.y))
		_root.draw_circle(p, 3.0 + 2.0 * sin(_t * 2.0 + i), Color(1, 1, 1, 0.2 + 0.2 * sin(_t * 1.7 + i * 2.0)))
	Daily.draw_sp(_root, c + Vector2(0, 10.0 * sin(_t * 1.6)), 230.0)
	# Numbers that drift off it and fade: 2, 3, 5, 7, 11... for anyone paying attention.
	var hints := ["2", "3", "5", "7", "11", "13"]
	for i in hints.size():
		var u := fposmod(_t * 0.22 + i / float(hints.size()), 1.0)
		var ang := i * 1.9 + 0.4
		var p := c + Vector2(cos(ang), sin(ang) * 0.7) * (150.0 + 190.0 * u)
		_text(str(hints[i]), p, 44, Color(Color("ffd23f"), 0.55 * sin(u * PI)))
	var f := UiTheme.font()
	var qa := _t * 0.9
	_root.draw_string(f, c + Vector2(cos(qa) * 250.0 - 20.0, sin(qa) * 120.0 - 150.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 90, Color(1, 1, 1, 0.75))
	# The sage's eyes, down in the corner, once the page has sat a while.
	var e := clampf((_turn - 1.2) / 0.5, 0.0, 1.0)
	if e > 0.0:
		var ec := Vector2(art.end.x - 150.0, art.end.y - 100.0)
		var blink := 1.0 if fposmod(_t, 3.7) > 0.14 else 0.1
		for sgn in [-1.0, 1.0]:
			_root.draw_circle(ec + Vector2(sgn * 30.0, 0), 22.0, Color(Color("ffd23f"), 0.2 * e))
			_root.draw_set_transform(ec + Vector2(sgn * 30.0, 0), 0.0, Vector2(1.0, blink))
			_root.draw_circle(Vector2.ZERO, 11.0, Color(Color("ffd23f"), e))
			_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
