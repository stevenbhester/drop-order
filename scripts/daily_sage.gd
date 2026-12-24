class_name DailySage
extends CanvasLayer
## What streak points are, and (for those who insist) exactly how they're worked out.
##
## Opened by a tap on the ember chip (the score card's, the tending screen's). It starts plain: what embers
## are and what they're for. Asking how many you get meets the sage, who'd rather not say; each time he's
## pressed he lets a little more slip (Progress.sage_asks counts the pressing, so he remembers). Press him
## enough and he gives up and teaches it properly: six pages, with the sums and a diagram each. Anyone who's
## been through it once gets the pages straight away the next time.
##
## `freeze_first` opens on the streak freeze's page instead (the snowflake chip's tap).

signal closed
## "Tend the fire" on the first page (the host opens FireTend, if it can).
signal tend_pressed

const TALK := [
	{"art": "ember", "title": "Streak points",
		"body": "Every daily you solve pays embers.\nThey count on that day's score, and they pile up here.\n\nSpend them tending your fire: marshmallows, gnomes, worse.",
		"no": "Got it", "yes": "How many do I get?"},
	{"art": "sage", "title": "You don't want to know.",
		"body": "How the amount is decided is old, and complicated, and powerful.\n\nWiser drivers than you have asked. They deliver nothing now.\n\nBe content. The fire provides.",
		"no": "Fair enough", "yes": "Tell me anyway"},
	{"art": "sage", "title": ". . .",
		"body": "It grows as your streak grows.\n\nBut not every day.\n\nOnly on certain days. Days that stand alone.",
		"no": "I'll leave it", "yes": "Which days?"},
	{"art": "sage", "title": "I have said too much.",
		"body": "Days that nothing divides. Nothing but themselves, and one.\n\nThe old drivers had a word for them. I won't say it.\n\nGo and deliver something.",
		"no": "Okay, okay", "yes": "SAY IT PLAINLY"},
	{"art": "sage", "title": "Fine.",
		"body": "Sit down.\n\nThere will be diagrams.",
		"no": "", "yes": "Show me the diagrams"},
]
## The lesson: a title, the words, and which diagram (_diagram).
const LESSON := [
	{"art": "count", "title": "1. The streak counts up",
		"body": "Solve today's daily: streak + 1.\nPlay it and don't solve it: the streak stays put.\nDon't open it at all: back to 0."},
	{"art": "freeze", "title": "2. Unless there's a freeze",
		"body": "A Perfect earns a streak freeze (3 at most).\nMiss a day and one is spent by itself:\nthe streak holds. It doesn't grow."},
	{"art": "primes", "title": "3. The prime numbers",
		"body": "A prime divides by nothing but itself and 1:\n2, 3, 5, 7, 11, 13, 17, 19, 23, 29 ...\nThey thin out the higher you go."},
	{"art": "stairs", "title": "4. What a solve pays",
		"body": "Embers = how many primes there are\nup to your streak. Maths calls it π(n).\nA step up on every prime day."},
	{"art": "ledger", "title": "5. Score, and the ledger",
		"body": "The pay goes on that day's score.\nIt also banks: earned − spent = in hand.\nSpending never touches a score."},
	{"art": "tend", "title": "6. Tending the fire",
		"body": "Each upgrade: a kind way or a wicked way.\nSame price. Buy the other one later.\nShape your world picks what's out."},
]
## Pressed this many times, the sage gives in for good.
const GIVES_IN := 4

var freeze_first := false
var can_tend := true

var _root: Control
var _x: CloseX
var _no: JuicyButton
var _yes: JuicyButton
var _page := 0                 # TALK's, then TALK.size() + LESSON's
var _t := 0.0
var _turn := 0.0               # since the page turned
var _closing := false


func _ready() -> void:
	layer = 90
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiTheme.theme()
	_root.draw.connect(_draw_card)
	add_child(_root)
	_no = _button(Palette.SURFACE, Palette.TEXT, 42)
	_no.pressed.connect(_on_no)
	_yes = _button(Palette.ACCENT, Color.WHITE, 42)
	_yes.pressed.connect(_on_yes)
	_x = CloseX.new()
	_x.pressed.connect(_close)
	_root.add_child(_x)
	if freeze_first:
		_page = TALK.size() + 1
	if not Progress.tend_open():
		can_tend = false
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.15)


func _button(bg: Color, fg: Color, px: int) -> JuicyButton:
	var b := JuicyButton.new()
	b.bg = bg
	b.fg = fg
	b.font_px = px
	_root.add_child(b)
	return b


func _lesson() -> bool:
	return _page >= TALK.size()


func _cur() -> Dictionary:
	if freeze_first:
		return {"art": "freeze", "title": "Streak freezes",
			"body": "A Perfect earns a streak freeze (3 at most).\nMiss a day and one is spent by itself:\nthe streak holds. It doesn't grow."}
	if _page == 0 and not Progress.tend_open():
		# Tending isn't out yet (a 3-day streak opens it): embers are just the points, for now.
		var c: Dictionary = (TALK[0] as Dictionary).duplicate()
		c["body"] = "Every daily you solve pays embers.\nThey count on that day's score, and they pile up here."
		return c
	return LESSON[_page - TALK.size()] if _lesson() else TALK[_page]


func _go(page: int) -> void:
	_page = page
	_turn = 0.0


func _on_no() -> void:
	Sfx.play("click")
	if _lesson() and _page > TALK.size() and not freeze_first:
		_go(_page - 1)             # (Back, in the lesson)
	elif _page == 0 and can_tend:
		tend_pressed.emit()
		_close()
	else:
		_close()


func _on_yes() -> void:
	if _lesson():
		Sfx.play("click")
		if _page - TALK.size() >= LESSON.size() - 1 or freeze_first:
			_close()
		else:
			_go(_page + 1)
		return
	if _page >= 1:
		Progress.sage_asked()
	Sfx.play("click", 1.0 + 0.08 * _page)
	if _page == 0 and Progress.sage_asks >= GIVES_IN:
		_go(TALK.size())           # (he's told this one before: straight to the diagrams)
	elif _page >= TALK.size() - 1:
		Sfx.play("star", 0.8, -4.0)
		_go(TALK.size())
	else:
		_go(_page + 1)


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
	var h := minf(1500.0, v.y - ins.x - ins.y - 80.0)
	return Rect2((v.x - w) / 2.0, ins.x + (v.y - ins.x - ins.y - h) / 2.0, w, h)


func _process(delta: float) -> void:
	_t += delta
	_turn += delta
	var r := _card_rect()
	var c := _cur()
	_x.position = Vector2(r.end.x - _x.size.x + 22.0, r.position.y - 26.0)
	var by := r.end.y - 160.0
	if _lesson():
		var last := _page - TALK.size() >= LESSON.size() - 1 or freeze_first
		_no.visible = _page > TALK.size() and not freeze_first
		_no.label = "Back"
		_no.icon_name = "left"
		_yes.label = "Got it" if last else "Next"
		_yes.icon_name = "" if last else "right"
		_yes.recolor(Palette.GOOD, Color.WHITE)
	else:
		_no.visible = str(c["no"]) != ""
		_no.label = "Tend the fire" if (_page == 0 and can_tend) else str(c["no"])
		_no.icon_name = "flame" if (_page == 0 and can_tend) else ""
		_yes.label = str(c["yes"])
		_yes.icon_name = ""
		# (Asking gets less comfortable: the button reddens as he's pressed.)
		_yes.recolor(Palette.ACCENT.lerp(Palette.CRASH, clampf((_page - 1) / 3.0, 0.0, 1.0)) if _page > 0 else Palette.SURFACE.lerp(Palette.TEXT_SOFT, 0.15), Color.WHITE if _page > 0 else Palette.TEXT)
		_yes.font_px = 42 if _page > 0 else 36
	var gap := 20.0
	if _no.visible:
		var nw := floorf((r.size.x - 80.0 - gap) * (0.5 if not _lesson() else 0.36))
		_no.size = Vector2(nw, 120)
		_no.position = Vector2(r.position.x + 40.0, by)
		_yes.size = Vector2(r.size.x - 80.0 - gap - nw, 120)
		_yes.position = Vector2(r.position.x + 40.0 + nw + gap, by)
	else:
		_yes.size = Vector2(r.size.x - 80.0, 120)
		_yes.position = Vector2(r.position.x + 40.0, by)
	for b in [_no, _yes]:
		b.pivot_offset = b.size / 2.0
	_root.queue_redraw()


func _text(text: String, at: Vector2, px: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var f := UiTheme.font()
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := at.x if align == HORIZONTAL_ALIGNMENT_LEFT else (at.x - tw / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else at.x - tw)
	_root.draw_string(f, Vector2(x, at.y + px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _draw_card() -> void:
	var v := _root.size
	var sage := not _lesson() and _page >= 1
	_root.draw_rect(Rect2(Vector2.ZERO, v), Color(0.08, 0.06, 0.14, 0.8 if not sage else 0.9))
	var r := _card_rect()
	var bg := Palette.CARD if not sage else Color("2a2140")
	var ink := Palette.TEXT if not sage else Color("f3ecff")
	var soft := Palette.TEXT_SOFT if not sage else Color("b9a9d9")
	DrawUtil.rrect(_root, Rect2(r.position + Vector2(0, 14), r.size), Color(0, 0, 0, 0.3), 56)
	DrawUtil.rrect(_root, r, bg, 56)
	var c := _cur()
	var cx := r.get_center().x
	# The picture.
	var art := Rect2(r.position.x + 40.0, r.position.y + 50.0, r.size.x - 80.0, 680.0)
	var a := clampf(_turn / 0.25, 0.0, 1.0)
	match str(c["art"]):
		"ember": _art_ember(art)
		"sage": _art_sage(art)
		_: _diagram(str(c["art"]), art)
	# The words.
	var f := UiTheme.font()
	var ty := art.end.y + 70.0
	_text(str(c["title"]), Vector2(cx, ty), 56 if not _lesson() else 48, Color(ink, a))
	var body := str(c["body"])
	# (The sage speaks slowly: his words arrive a few at a time.)
	if sage:
		body = body.substr(0, int(_turn * 60.0))
	_root.draw_multiline_string(f, Vector2(r.position.x + 60.0, ty + 100.0), body, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 120.0, 40, -1, Color(soft if not sage else ink, a))
	if _lesson() and not freeze_first:
		# Where in the lesson: six dots.
		for i in LESSON.size():
			var on := i == _page - TALK.size()
			_root.draw_circle(Vector2(cx + (i - (LESSON.size() - 1) / 2.0) * 36.0, r.end.y - 196.0), 9.0 if on else 6.0, Palette.ACCENT if on else Color(Palette.TEXT, 0.2))


## Page one: an ember becomes a fire becomes a world.
func _art_ember(art: Rect2) -> void:
	var cy := art.get_center().y + 30.0
	var xs := [art.position.x + art.size.x * 0.17, art.get_center().x, art.end.x - art.size.x * 0.17]
	DrawUtil.rrect(_root, art, Color(Daily.EMBER, 0.1), 40)
	Daily.draw_sp(_root, Vector2(xs[0], cy - 30.0 + 8.0 * sin(_t * 2.0)), 150.0)
	FireScene.draw_fire(_root, Vector2(xs[1], cy + 90.0), 120.0, 3, _t)
	FireScene.draw_prop(_root, "smores", Vector2(xs[2], cy + 90.0), 230.0, _t, 2)
	for i in 2:
		var ax: float = (xs[i] + xs[i + 1]) / 2.0
		Icons.draw(_root, "right", Vector2(ax + 6.0 * sin(_t * 3.0 + i), cy), 60.0, Color(Palette.TEXT, 0.35))
	_text("solve", Vector2(xs[0], art.end.y - 50.0), 30, Palette.TEXT_SOFT)
	_text("feed", Vector2(xs[1], art.end.y - 50.0), 30, Palette.TEXT_SOFT)
	_text("spend", Vector2(xs[2], art.end.y - 50.0), 30, Palette.TEXT_SOFT)


## The sage: a hood, a beard, two lit eyes, a staff with an ember on it. He leans in as he's pressed.
func _art_sage(art: Rect2) -> void:
	var k := clampf((_page - 1) / 3.0, 0.0, 1.0)
	var c := Vector2(art.get_center().x, art.end.y - 20.0)
	var s := 1.0 + 0.16 * k
	var sway := 6.0 * sin(_t * 1.3)
	# A glow behind him, redder the more he's pushed.
	for i in 5:
		_root.draw_circle(c + Vector2(0, -260.0 * s), (330.0 - i * 52.0) * s, Color(Color("7a4fb0").lerp(Color("d9480f"), k), 0.07))
	# Stars, slowly.
	for i in 14:
		var p := art.position + Vector2(fposmod(i * 197.3 + _t * 6.0, art.size.x), fposmod(i * 83.7, art.size.y * 0.8))
		_root.draw_circle(p, 3.0 + 2.0 * sin(_t * 2.0 + i), Color(1, 1, 1, 0.25 + 0.2 * sin(_t * 1.7 + i * 2.0)))
	# The staff, and its ember.
	var top := c + Vector2(230.0 * s, -470.0 * s)
	_root.draw_line(c + Vector2(210.0 * s, 0), top, Color("5a3f2e"), 16.0 * s, true)
	Daily.draw_sp(_root, top + Vector2(0, -30.0 + 5.0 * sin(_t * 3.0)), 90.0 * s)
	# The robe.
	var robe := PackedVector2Array([c + Vector2(-230, 0) * s, c + Vector2(-120 + sway * 0.3, -330) * s, c + Vector2(0 + sway, -470) * s, c + Vector2(120 + sway * 0.3, -330) * s, c + Vector2(230, 0) * s])
	_root.draw_colored_polygon(robe, Color("3d2f63"))
	_root.draw_colored_polygon(PackedVector2Array([c + Vector2(-60, 0) * s, c + Vector2(-20 + sway * 0.5, -300) * s, c + Vector2(20 + sway * 0.5, -300) * s, c + Vector2(60, 0) * s]), Color("4b3a78"))
	# The hood's dark, and what's in it.
	var face := c + Vector2(sway * 0.8, -330.0) * s
	_root.draw_circle(face, 92.0 * s, Color("17111f"))
	var blink := 1.0 if fposmod(_t, 4.3) > 0.14 else 0.15
	var eye := Color("ffd23f").lerp(Color("ff5a2a"), k)
	for e in [-1.0, 1.0]:
		_root.draw_circle(face + Vector2(e * 34.0, -8.0) * s, 20.0 * s, Color(eye, 0.25))
		_root.draw_set_transform(face + Vector2(e * 34.0, -8.0) * s, 0.0, Vector2(1.0, blink))
		_root.draw_circle(Vector2.ZERO, 11.0 * s, eye)
		_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# (Brows that come down as the asking goes on.)
		_root.draw_line(face + Vector2(e * 54.0, -34.0 - 6.0 * (1.0 - k)) * s, face + Vector2(e * 14.0, -34.0 + 14.0 * k) * s, Color("17111f"), 10.0 * s, true)
	# The beard.
	var beard := PackedVector2Array([face + Vector2(-58, 30) * s, face + Vector2(58, 30) * s, face + Vector2(30, 150) * s, face + Vector2(sway * 0.6, 230) * s, face + Vector2(-30, 150) * s])
	_root.draw_colored_polygon(beard, Color("e9e4f2"))
	_root.draw_colored_polygon(PackedVector2Array([face + Vector2(-30, 40) * s, face + Vector2(30, 40) * s, face + Vector2(sway * 0.4, 150) * s]), Color("cfc8e0"))


func _diagram(id: String, art: Rect2) -> void:
	DrawUtil.rrect(_root, art, Color(Palette.TEXT, 0.05), 40)
	var f := UiTheme.font()
	var cx := art.get_center().x
	var streak := Progress.streak(Daily.today())
	match id:
		"count":
			# A week: solved, solved, played, solved, missed (back to 0), solved, solved, with the count under.
			var days := ["s", "s", "p", "s", "x", "s", "s"]
			var n := 4
			var cell := (art.size.x - 80.0) / 7.0
			for i in 7:
				var c := Vector2(art.position.x + 40.0 + cell * (i + 0.5), art.position.y + 190.0)
				var col := Palette.GOOD
				if days[i] == "s":
					n += 1
				elif days[i] == "p":
					col = Color(Palette.ACCENT, 0.5)
				else:
					col = Color(Palette.TEXT, 0.12)
					n = 0
				DrawUtil.rrect(_root, Rect2(c - Vector2(52, 52), Vector2(104, 104)), col, 28)
				if days[i] == "s":
					Icons.star(_root, c, 28.0, Color.WHITE)
				elif days[i] == "p":
					_text("played", c, 24, Color.WHITE)
				else:
					_text("—", c, 40, Palette.TEXT_SOFT)
				_text(str(n), c + Vector2(0, 120), 60, Palette.TEXT if days[i] != "x" else Palette.CRASH)
				_text(["+1", "+1", "stays", "+1", "gone", "+1", "+1"][i], c + Vector2(0, 186), 26, Palette.TEXT_SOFT)
			_text("the streak, day by day", Vector2(cx, art.position.y + 70.0), 32, Palette.TEXT_SOFT)
			_text("solved = star     played = kept     nothing = 0", Vector2(cx, art.end.y - 60.0), 28, Palette.TEXT_SOFT)
		"freeze":
			var cell := (art.size.x - 80.0) / 5.0
			var days := ["s", "s", "f", "s", "s"]
			var n := 11
			for i in 5:
				var c := Vector2(art.position.x + 40.0 + cell * (i + 0.5), art.position.y + 230.0)
				if days[i] == "s":
					n += 1
				DrawUtil.rrect(_root, Rect2(c - Vector2(64, 64), Vector2(128, 128)), Palette.GOOD if days[i] == "s" else Daily.ICE, 32)
				if days[i] == "s":
					Icons.star(_root, c, 34.0, Color.WHITE)
				else:
					Daily.draw_freeze(_root, c, 96.0, true)
				_text(str(n), c + Vector2(0, 140), 64, Palette.TEXT)
				_text("+1" if days[i] == "s" else "held", c + Vector2(0, 204), 28, Palette.TEXT_SOFT if days[i] == "s" else Daily.ICE.darkened(0.3))
			Daily.draw_freeze_chip(_root, Vector2(cx - 150.0, art.position.y + 84.0), 1, 1.1)
			Icons.draw(_root, "right", Vector2(cx, art.position.y + 84.0), 50.0, Color(Palette.TEXT, 0.35))
			Daily.draw_freeze_chip(_root, Vector2(cx + 150.0, art.position.y + 84.0), 0, 1.1)
			_text("a missed day, covered: the count holds at 13", Vector2(cx, art.end.y - 60.0), 28, Palette.TEXT_SOFT)
		"primes":
			# 1 to 30 on a grid; the primes lit, yours ringed.
			var cols := 10
			var cell := (art.size.x - 60.0) / cols
			for k in range(1, 31):
				var c := Vector2(art.position.x + 30.0 + cell * ((k - 1) % cols + 0.5), art.position.y + 110.0 + cell * ((k - 1) / cols) + cell * 0.5)
				var prime := FireWorld.is_prime(k)
				var pulse := 1.0 + (0.08 * sin(_t * 4.0 + k) if prime else 0.0)
				_root.draw_circle(c, cell * 0.4 * pulse, Daily.EMBER if prime else Color(Palette.TEXT, 0.08))
				_text(str(k), c, 34, Color.WHITE if prime else Palette.TEXT_SOFT)
				if k == streak:
					_root.draw_arc(c, cell * 0.47, 0.0, TAU, 32, Palette.TEXT, 6.0, true)
			_text("orange = prime" + ("     ring = your streak" if streak >= 1 and streak <= 30 else ""), Vector2(cx, art.position.y + 62.0), 30, Palette.TEXT_SOFT)
			_text("12 = 3 × 4, not prime.   13 = only 13 × 1, prime.", Vector2(cx, art.end.y - 50.0), 28, Palette.TEXT_SOFT)
		"stairs":
			# π(n) for n = 1..30 as a staircase; a marker on today's streak.
			var x0 := art.position.x + 90.0
			var y0 := art.end.y - 110.0
			var w := art.size.x - 150.0
			var h := art.size.y - 220.0
			_root.draw_line(Vector2(x0, y0), Vector2(x0 + w, y0), Color(Palette.TEXT, 0.4), 4.0)
			_root.draw_line(Vector2(x0, y0), Vector2(x0, y0 - h), Color(Palette.TEXT, 0.4), 4.0)
			var pts := PackedVector2Array()
			for n in range(1, 31):
				var pi := FireWorld.primes_upto(n)
				var xa := x0 + w * (n - 1) / 30.0
				var xb := x0 + w * n / 30.0
				var y := y0 - h * pi / 10.0
				pts.append(Vector2(xa, y))
				pts.append(Vector2(xb, y))
				if FireWorld.is_prime(n):
					_root.draw_circle(Vector2(xa, y), 9.0, Daily.EMBER)
					if n in [2, 3, 5, 7, 11, 13, 17, 19, 23, 29]:
						_root.draw_string(f, Vector2(xa - 10.0, y0 + 38.0), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Palette.TEXT_SOFT)
			_root.draw_polyline(pts, Daily.EMBER.darkened(0.15), 8.0, true)
			for k in [2, 4, 6, 8, 10]:
				_root.draw_string(f, Vector2(x0 - 46.0, y0 - h * k / 10.0 + 10.0), str(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Palette.TEXT_SOFT)
			_text("embers per solve", Vector2(x0 + 150.0, art.position.y + 56.0), 28, Palette.TEXT_SOFT)
			_text("streak (days)", Vector2(x0 + w - 100.0, y0 + 76.0), 26, Palette.TEXT_SOFT)
			var sn := clampi(streak, 1, 30)
			var sx := x0 + w * (sn - 0.5) / 30.0
			var sy := y0 - h * FireWorld.primes_upto(sn) / 10.0
			_root.draw_line(Vector2(sx, y0), Vector2(sx, sy), Color(Palette.TEXT, 0.35), 4.0)
			_root.draw_circle(Vector2(sx, sy), 16.0, Palette.TEXT)
			var note := "you: streak %d pays %d" % [streak, FireWorld.primes_upto(streak)]
			var nw := f.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 40.0
			var nc := Vector2(clampf(sx, art.position.x + 40.0 + nw / 2.0, art.end.x - 40.0 - nw / 2.0), maxf(sy - 74.0, art.position.y + 110.0))
			DrawUtil.rrect(_root, Rect2(nc - Vector2(nw / 2.0, 28.0), Vector2(nw, 56.0)), Palette.TEXT, 28)
			_text(note, nc, 30, Color.WHITE)
		"ledger":
			# Earned, spent, in hand: three bars and the sum.
			var rows := [["earned", Progress.sp_earned, Palette.GOOD], ["spent", Progress.sp_spent, Color("7a4fb0")], ["in hand", Progress.sp_balance(), Daily.EMBER]]
			var most := maxf(float(Progress.sp_earned), 1.0)
			for i in 3:
				var y := art.position.y + 190.0 + i * 110.0
				_text(str(rows[i][0]), Vector2(art.position.x + 190.0, y), 34, Palette.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
				var bw := (art.size.x - 420.0) * clampf(float(rows[i][1]) / most, 0.02, 1.0) * clampf(_turn / 0.6, 0.0, 1.0)
				DrawUtil.rrect(_root, Rect2(art.position.x + 220.0, y - 34.0, maxf(bw, 20.0), 68.0), rows[i][2], 22)
				_text(str(int(rows[i][1])), Vector2(art.position.x + 240.0 + maxf(bw, 20.0), y), 44, Palette.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
			Daily.draw_sp(_root, Vector2(art.position.x + 110.0, art.position.y + 86.0), 80.0)
			_text("your ledger, as it stands", Vector2(cx + 30.0, art.position.y + 86.0), 34, Palette.TEXT)
			var next := FireWorld.next_prime(streak)
			_text("today's solve at streak %d pays %d.  Next raise: day %d." % [streak, FireWorld.primes_upto(streak), next], Vector2(cx, art.end.y - 56.0), 28, Palette.TEXT_SOFT)
		"tend":
			var xs := [art.position.x + art.size.x * 0.25, art.end.x - art.size.x * 0.25]
			for i in 2:
				var evil := i == 1
				var tile := Rect2(xs[i] - 190.0, art.position.y + 50.0, 380.0, 400.0)
				DrawUtil.rrect(_root, tile, FireTend.EVIL_BG if evil else FireTend.NICE_BG, 36)
				FireScene.draw_prop(_root, "firstaid" if evil else "smores", Vector2(xs[i], tile.position.y + 290.0), 280.0, _t, 2)
				_text("wicked" if evil else "kind", Vector2(xs[i], tile.end.y - 46.0), 40, FireTend.EVIL if evil else FireTend.NICE)
			_text("or", Vector2(cx, art.position.y + 250.0), 44, Palette.TEXT_SOFT)
			Daily.draw_sp_chip(_root, Vector2(cx, art.end.y - 56.0), 2, 1.0)
