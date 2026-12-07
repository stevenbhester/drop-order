class_name MilestoneCard
extends CanvasLayer
## After a milestone's party (MilestoneParty): a card to brag with. The number big, a few of their numbers
## (Milestones.lines: packages, time a job, hints and Calls a job; skill or grit only when it's over 90), and
## on its foot Copy and Share, as the daily's ShareCard: Share opens the phone's share sheet (ShareSheet), or
## off the phone Messages, or the clipboard. Over Share, the game asks out of character for a brag
## (Milestones.BEGS) until it's tapped. The X, a tap on the dark or Escape closes it.
##
## The averages are our own count of first wins (Progress.tally), which only started with milestones. For
## someone who was most of the way there before that, or for a skill or grit worth showing off, it asks
## Dispatch for their numbers (as MyDataCard does) and uses those if they come.

signal closed

const SIZE := Vector2(900, 1300)

var job := 50

var _root: Control
var _card: Control
var _fx: Fx
var _nums := {}
var _text := ""
var _toast := ""
var _toast_t := 0.0
var _t := 0.0
var _begging := true
var _send_btn: JuicyButton
var _http: HTTPRequest
var _over: Control                  # over the card: the begging bubble (it may hang off the card's edges)


func _ready() -> void:
	layer = 89
	_refresh({})
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiTheme.theme()
	_root.draw.connect(func(): _root.draw_rect(Rect2(Vector2.ZERO, _root.size), Color(0.09, 0.06, 0.14, 0.94)))
	_root.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _t > 0.4:
			_close())
	add_child(_root)

	var v := _root.get_viewport_rect().size
	var ins := UiTheme.insets(_root.get_viewport())
	var k := minf(1.0, minf((v.x - 40.0) / SIZE.x, (v.y - ins.x - ins.y - 60.0) / SIZE.y))
	_card = Control.new()
	_card.size = SIZE
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.pivot_offset = SIZE / 2.0
	_card.position = Vector2((v.x - SIZE.x) / 2.0, ins.x + (v.y - ins.x - ins.y - SIZE.y) / 2.0 + (30.0 if k >= 1.0 else 0.0))
	_card.draw.connect(_draw_card)
	_root.add_child(_card)

	var copy := _button("Copy", "", Palette.SURFACE, Palette.TEXT, _copy)
	copy.position = Vector2(40, SIZE.y - 190.0)
	copy.size = Vector2(300, 150)
	_card.add_child(copy)
	_send_btn = _button("Share", "share", Color("4d8dff"), Color.WHITE, _send)
	_send_btn.position = Vector2(364, SIZE.y - 190.0)
	_send_btn.size = Vector2(SIZE.x - 404.0, 150)
	_card.add_child(_send_btn)
	var x := CloseX.new()
	x.size = Vector2(116, 116)
	x.position = Vector2(SIZE.x - 92.0, -28.0)
	x.pressed.connect(_close)
	_card.add_child(x)
	_over = Control.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(func():
		if _begging and _t > 0.5:
			var r := _send_btn.get_global_rect()
			Daily.draw_beg(_over, Vector2(r.get_center().x, r.position.y), Milestones.beg(job), _t, clampf((_t - 0.5) / 0.2, 0.0, 1.0)))
	_root.add_child(_over)
	_fx = Fx.new()
	_root.add_child(_fx)

	_card.scale = Vector2(0.6, 0.6) * k
	_card.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_card, "scale", Vector2.ONE * k, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card, "modulate:a", 1.0, 0.12)
	tw.chain().tween_callback(_send_btn.breathe.bind(true))
	Sfx.play("pop")
	_ask_dispatch()


## Their numbers from Dispatch (skill and grit, and the per-job averages from all their play records).
func _ask_dispatch() -> void:
	if Progress.device_id == "" or not Progress.play_stats or DebugRemote.on():
		return
	_http = HTTPRequest.new()
	_http.timeout = 8.0
	_http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray):
		var d = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
		if d is Dictionary and bool(d.get("enough", false)):
			_refresh(d))
	add_child(_http)
	if _http.request(MyDataCard.url(), PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify({"device": Progress.device_id})) != OK:
		_http.queue_free()
		_http = null


func _refresh(server: Dictionary) -> void:
	_nums = Milestones.numbers(job, server)
	_text = Milestones.share_text(job, _nums)


func _button(text: String, icon: String, bg: Color, fg: Color, cb: Callable) -> JuicyButton:
	var b := JuicyButton.new()
	b.label = text
	b.icon_name = icon
	b.bg = bg
	b.fg = fg
	b.font_px = 56
	b.pressed.connect(cb)
	return b


func _process(delta: float) -> void:
	_t += delta
	_toast_t = maxf(0.0, _toast_t - delta)
	_card.queue_redraw()
	_over.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()


func _copy() -> void:
	_begging = false
	DisplayServer.clipboard_set(_text)
	_say("Copied! Paste it in a text.")


## The phone's share sheet; without one, Messages with it filled in; failing that, the clipboard.
func _send() -> void:
	_begging = false
	_send_btn.breathe(false)
	if ShareSheet.open(_text):
		Sfx.play("click")
		Sfx.haptic(12, 1.0, "milestone_card:_send")
		return
	DisplayServer.clipboard_set(_text)
	var err := OS.shell_open("sms:&body=" + _text.uri_encode()) if not DebugRemote.on() else ERR_UNAVAILABLE
	_say("Opening Messages…" if err == OK else "Copied! Paste it in a text.")


func _say(msg: String) -> void:
	_toast = msg
	_toast_t = 2.2
	Sfx.play("kaching", 1.2, -6.0)
	Sfx.haptic(12, 1.0, "milestone_card:_say")
	_fx.burst(_card.get_global_transform() * Vector2(SIZE.x / 2.0, SIZE.y - 260.0), Palette.STAR_GOLD, 16, 700.0, 20.0)


func _close() -> void:
	if _card == null:
		return
	Sfx.play("click")
	if _http:
		_http.cancel_request()
	closed.emit()
	queue_free()


func _draw_card() -> void:
	var c := _card
	var w := SIZE.x
	var h := SIZE.y
	# A party-coloured tile: gold to coral, with rays turning behind the number.
	DrawUtil.rrect(c, Rect2(Vector2(0, 16), SIZE), Color(0, 0, 0, 0.3), 70)
	var top := Color("ffc94a")
	var bottom := Color("ff6b6b")
	c.draw_polygon(PackedVector2Array([Vector2(60, 0), Vector2(w - 60, 0), Vector2(w, 60), Vector2(w, h - 60), Vector2(w - 60, h), Vector2(60, h), Vector2(0, h - 60), Vector2(0, 60)]),
		PackedColorArray([top, top, top.lerp(bottom, 0.1), top.lerp(bottom, 0.9), bottom, bottom, top.lerp(bottom, 0.9), top.lerp(bottom, 0.1)]))
	var mid := Vector2(w / 2.0, 235)
	for i in 14:
		var a := _t * 0.4 + TAU * i / 14.0
		c.draw_colored_polygon(PackedVector2Array([mid, mid + Vector2(cos(a), sin(a)) * 250.0, mid + Vector2(cos(a + 0.2), sin(a + 0.2)) * 250.0]), Color(1, 1, 1, 0.14))
	_centered(c, "LAST MILE", Vector2(w / 2.0, 80), 44, Color(1, 1, 1, 0.9))
	var pop := 1.0 + 0.04 * sin(_t * 4.0)
	c.draw_set_transform(mid, -0.05, Vector2.ONE * pop)
	_centered(c, str(job), Vector2(0, 0), 250, Color.WHITE, 26)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_centered(c, "JOBS DELIVERED!", Vector2(w / 2.0, 395), 70, Color("fff3c4"), 14)
	# The numbers, a row each, with drawn icons.
	var rows := Milestones.lines(_nums)
	var y := 505.0
	for r in rows:
		_icon(c, str(r[0]), Vector2(150, y), 64.0)
		var f := UiTheme.font()
		c.draw_string_outline(f, Vector2(215, y + 18), str(r[1]), HORIZONTAL_ALIGNMENT_LEFT, w - 260.0, 46, 10, Color(0.4, 0.1, 0.2, 0.35))
		c.draw_string(f, Vector2(215, y + 18), str(r[1]), HORIZONTAL_ALIGNMENT_LEFT, w - 260.0, 46, Color.WHITE)
		y += 80.0
	# Skill or grit, only when they're something to shout about: gold pills.
	var pills := []
	if int(_nums.get("skill", -1)) > 90:
		pills.append("Skill %d / 100" % int(_nums["skill"]))
	if int(_nums.get("grit", -1)) > 90:
		pills.append("Grit %d%%" % int(_nums["grit"]))
	if not pills.is_empty():
		var f := UiTheme.font()
		var pw := []
		var total := 0.0
		for p in pills:
			pw.append(f.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x + 110.0)
			total += pw[-1] + 20.0
		var px := w / 2.0 - (total - 20.0) / 2.0
		for i in pills.size():
			DrawUtil.rrect(c, Rect2(px, y - 30, pw[i], 80), Color("2b2233"), 40)
			Icons.star(c, Vector2(px + 48, y + 10), 22.0, Color("ffd166"), _t)
			c.draw_string(f, Vector2(px + 84, y + 26), pills[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("ffd166"))
			px += pw[i] + 20.0
	if _toast_t > 0.0:
		var a := minf(_toast_t * 3.0, 1.0)
		DrawUtil.rrect(c, Rect2(w / 2.0 - 330, h - 316, 660, 96), Color(Palette.BUBBLE, a), 48)
		_centered(c, _toast, Vector2(w / 2.0, h - 268), 40, Color(Palette.TEXT, a))


func _icon(c: CanvasItem, name: String, at: Vector2, s: float) -> void:
	c.draw_circle(at, s * 0.62, Color(1, 1, 1, 0.25))
	if name == "clock":
		c.draw_circle(at, s * 0.42, Color.WHITE)
		c.draw_arc(at, s * 0.42, 0, TAU, 24, Color("2b2233"), 4.0, true)
		c.draw_line(at, at + Vector2(0, -s * 0.28), Color("2b2233"), 5.0, true)
		c.draw_line(at, at + Vector2(s * 0.2, s * 0.06), Color("2b2233"), 5.0, true)
		return
	Icons.draw(c, name, at, s * 0.8, Color.WHITE)


func _centered(c: CanvasItem, text: String, at: Vector2, px: int, col: Color, outline := 0) -> void:
	var f := UiTheme.font()
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if outline > 0:
		c.draw_string_outline(f, at + Vector2(-tw / 2.0, px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Color(0.4, 0.1, 0.2, 0.55))
	c.draw_string(f, at + Vector2(-tw / 2.0, px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
