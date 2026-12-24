class_name DailyScore
extends CanvasLayer
## The daily's win: the score, and the badges that made it, dealt in one at a time (Daily.earn /
## Daily.badge). Each slides in with its picture, flashes, and its points pop and roll onto the big number,
## a note higher each time; green ones carry points, gold ones are achievements (a star and a sparkle). When
## the last one's in, the total lands with a flourish. Quick, but each gets its moment (EVERY apart); a tap
## deals the rest at once. Then Share (the game asking you to brag over it, until today's has been shared),
## a big Get back to work (`done_pressed`: back to the map, the card up for the job your van's at) with
## Stats beside it ("How everyone did": DailyStats). A red X on the card's corner is the same way out, there
## from the start (opened again from the daily screen, it just closes the card: `dismissed`). `animate = false` shows it all straight away (opening it again from the daily screen).

signal share_pressed
signal stats_pressed
signal done_pressed
## "See the solve", on a day every try was spent on: play it again with unlimited hints and calls (nothing
## about the day's result changes).
signal solve_pressed
## The X on a card opened again from the daily screen: just put it away (stay on the daily screen).
signal dismissed

const FIRST_AT := 0.5
const EVERY := 0.36
const GREEN := Color("2f9e63")
const GOLD := Color("e0a420")
const FOOT := 350.0          # room at the card's foot for the buttons

var day := 0
var animate := true
## The brag bubble over Share (not on a past day's card, opened from the archive).
var beg := true

var _root: Control
var _fx: Fx
var _rows: Array = []        # badges, as Daily.badge() gives them
var _score := 0
var _rolled := 0.0           # the number showing, rolling up to what's landed
var _t := 0.0
var _dealt := 0
var _landed := -1.0          # when the total landed (-1: not yet)
var _beg_room := 0.0         # room kept over Share for the brag bubble (decided once: the card never jumps)
var _share: JuicyButton
var _stats: JuicyButton
var _done: JuicyButton
var _x: CloseX
var _buttons_in := false
var _closing := false
## Every try spent, never solved: the card says so, shows how far each try got, and still has Share and
## Stats; under them, See the solve.
var _missed := false
var _tries: Array = []       # Daily.rows
var _solve: JuicyButton
## Streak freezes in hand, in a chip on the card's top left corner. A Perfect that earned one (the record's
## "froze"): the chip shows the count before it, a snowflake flies up from the Perfect row, and the count
## ticks up as it lands.
const FREEZE_FLY := 0.55
var _frz := 0                # the count showing
var _frz_fly := -1.0         # when the snowflake set off (-1: none in the air)
var _frz_from := Vector2.ZERO
var _frz_hit := -9.0         # when it landed (the chip's pop)
## Streak points (embers) in hand, in a chip beside the freeze's. What today's streak paid flies from its
## row up to the chip, ember by ember, and the count ticks up. A tap on either chip says what it is
## (DailySage: the ember's goes on, for those who insist, to how the pay is worked out).
const SP_FLY := 0.5
const SP_GAP := 0.09
var _sp := 0                 # the count showing
var _sp_paid := 0            # what this solve paid (0 when the card's only being looked at again)
var _sp_fly := -1.0          # when the first ember set off (-1: none in the air)
var _sp_from := Vector2.ZERO
var _sp_home := 0            # how many have landed
var _sp_hit := -9.0
var _sage: Node
const MISSED_ROW := 62.0
const MISSED_FOOT := 210.0   # See the solve and its line, under the usual buttons


func _ready() -> void:
	layer = 72
	var r := Progress.daily_record(day)
	if Daily.late(r):
		beg = false             # (played late, from the archive: no begging over it)
	_missed = Daily.out_of_tries(r)
	if _missed:
		beg = false
		var lv := Daily.puzzle_for(day)
		_tries = Daily.rows(r, 6, lv.total_orders() if lv else 0)
	for id in r.get("badges", []):
		_rows.append(Daily.badge(str(id), r))
	_score = int(r.get("score", 0))
	_frz = Progress.freezes - (1 if animate and r.get("froze", false) else 0)
	_sp_paid = int(r.get("sp", 0)) if animate and not _missed else 0
	_sp = maxi(Progress.sp_balance() - _sp_paid, 0)
	_beg_room = 130.0 if not r.get("shared", false) and beg else 0.0
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiTheme.theme()
	_root.draw.connect(_draw_card)
	_root.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var card: Rect2 = _layout()["card"]
			var on_sp := Rect2(_sp_chip_at(card) - Daily.sp_chip_size(_sp) / 2.0, Daily.sp_chip_size(_sp)).grow(18.0).has_point(e.position)
			var on_frz := Rect2(_freeze_chip_at(card) - Daily.FREEZE_CHIP / 2.0, Daily.FREEZE_CHIP).grow(14.0).has_point(e.position)
			if (on_sp or on_frz) and (_sage == null or not is_instance_valid(_sage)):
				_root.accept_event()
				Sfx.play("click")
				var sg := DailySage.new()
				sg.freeze_first = on_frz and not on_sp
				sg.tend_pressed.connect(func():
					# (Sideways this card's in a tall column; tending wants the whole wide screen.)
					if Progress.landscape:
						get_tree().root.add_child(FireTend.new())
					else:
						add_child(FireTend.new()))
				_sage = sg
				add_child(sg)
				return
		if e is InputEventMouseButton and e.pressed and _dealt < _rows.size():
			_root.accept_event()
			_t = FIRST_AT + EVERY * _rows.size())
	add_child(_root)
	_share = _button("Share", "share", Color("4d8dff"), Color.WHITE, 56)
	_share.pressed.connect(func():
		Sfx.play("click")
		Progress.daily_shared(day)
		share_pressed.emit())
	_stats = _button("Stats", "grid", Palette.SURFACE, Palette.TEXT, 40)
	StatsFlair.dress(_stats)
	_stats.pressed.connect(func():
		Sfx.play("click")
		StatsFlair.mark_seen()
		stats_pressed.emit())
	_done = _button("Get back to work", "", Palette.GOOD, Color.WHITE, 50)
	_done.pressed.connect(_close)
	_solve = _button("See the solve", "bulb", Game.HINT_GOLD, Color("2b2233"), 50)
	_solve.pressed.connect(func():
		if _closing:
			return
		_closing = true
		Sfx.play("click")
		solve_pressed.emit()
		queue_free())
	_x = CloseX.new()
	_x.pressed.connect(func(): _close(animate))      # (opened again from the daily screen: it only closes)
	_root.add_child(_x)
	_fx = Fx.new()
	_root.add_child(_fx)
	if not animate:
		_t = FIRST_AT + EVERY * _rows.size() + 0.6
		_dealt = _rows.size()
		_rolled = _score
		_landed = 0.0
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.15)


func _button(text: String, icon: String, bg: Color, fg: Color, px: int) -> JuicyButton:
	var b := JuicyButton.new()
	b.label = text
	b.icon_name = icon
	b.bg = bg
	b.fg = fg
	b.font_px = px
	b.visible = false
	_root.add_child(b)
	return b


## The card, sized to fit its rows (and the brag bubble's room, kept even once it's gone).
func _layout() -> Dictionary:
	var v := _root.get_viewport_rect().size
	var ins := UiTheme.insets(_root.get_viewport())
	var w := minf(960.0, v.x - 50.0)
	var avail := v.y - ins.x - ins.y - 80.0 - 300.0 - FOOT - _beg_room
	var row_h := clampf(avail / maxf(_rows.size(), 1), 56.0, 86.0)
	var h := 300.0 + row_h * _rows.size() + _beg_room + FOOT
	if _missed:
		row_h = MISSED_ROW
		h = 300.0 + MISSED_ROW * _tries.size() + 20.0 + (70.0 if not _rows.is_empty() else 0.0) + FOOT + MISSED_FOOT
	var top := ins.x + maxf(40.0, (v.y - ins.x - ins.y - h) / 2.0)
	return {"card": Rect2((v.x - w) / 2.0, top, w, h), "row_h": row_h}


## Where row `i` sits, once it's in.
func _row_rect(i: int, L: Dictionary) -> Rect2:
	var card: Rect2 = L["card"]
	var row_h: float = L["row_h"]
	return Rect2(card.position.x + 40.0, card.position.y + 300.0 + i * row_h, card.size.x - 80.0, row_h - 10.0)


func _process(delta: float) -> void:
	if _closing:
		return
	_t += delta
	var L := _layout()
	var card: Rect2 = L["card"]
	var hurried := _t >= FIRST_AT + EVERY * _rows.size() and _dealt < _rows.size() - 1
	while _dealt < _rows.size() and _t >= FIRST_AT + _dealt * EVERY:
		var b: Dictionary = _rows[_dealt]
		var rr := _row_rect(_dealt, L)
		_dealt += 1
		if animate and str(b["id"]) == "perfect" and Progress.daily_record(day).get("froze", false) and _frz < Progress.freezes:
			# A Perfect earned a streak freeze: it flies from the row's star to the chip.
			_frz_fly = _t + (0.25 if not hurried else 0.0)
			_frz_from = Vector2(rr.end.x - 46.0, rr.get_center().y)
		if _sp_paid > 0 and str(b["id"]) == "streak" and _sp_fly < 0.0 and _sp_home == 0:
			# What the streak paid sets off for the chip.
			_sp_fly = _t + (0.3 if not hurried else 0.0)
			_sp_from = Vector2(rr.end.x - 60.0, rr.get_center().y)
		if animate and not hurried and not _missed:
			# Its moment: a rising note (a chime for a gold one), a tap, a puff of its colour.
			if int(b["pts"]) > 0:
				Sfx.play("pickup", 0.9 + 0.07 * _dealt, -3.0)
				_fx.burst(Vector2(rr.end.x - 60.0, rr.get_center().y), GREEN, 8, 380.0, 12.0)
			else:
				Sfx.play("star", 1.0 + 0.05 * _dealt, -3.0)
				_fx.burst(Vector2(rr.end.x - 46.0, rr.get_center().y), Palette.STAR_GOLD, 14, 520.0, 14.0)
			Sfx.haptic(12, 0.5, "daily_score:_process")
	if _frz_fly >= 0.0 and _t >= _frz_fly + FREEZE_FLY:
		# The snowflake's home: the count ticks up, the chip pops.
		_frz_fly = -1.0
		_frz = Progress.freezes
		_frz_hit = _t
		var at := _freeze_chip_at(card)
		Sfx.play("star", 1.5, -2.0)
		Sfx.play("pop", 1.3, -6.0)
		Sfx.haptic(20, 0.8, "daily_score:freeze")
		_fx.ring(at, Daily.ICE, 130.0)
		_fx.burst(at, Daily.ICE, 14, 520.0, 12.0)
		_fx.burst(at, Color.WHITE, 8, 380.0, 9.0)
	if _sp_fly >= 0.0:
		# Each ember home ticks the count; the last one pops the chip.
		var flying := mini(_sp_paid, 8)
		while _sp_home < flying and _t >= _sp_fly + SP_FLY + SP_GAP * _sp_home:
			_sp_home += 1
			_sp = maxi(Progress.sp_balance() - _sp_paid, 0) + int(round(float(_sp_paid) * _sp_home / flying))
			_sp_hit = _t
			Sfx.play("pickup", 1.2 + 0.06 * _sp_home, -5.0)
			Sfx.haptic(8, 0.4, "daily_score:ember")
			_fx.burst(_sp_chip_at(card), Daily.EMBER, 5, 320.0, 9.0)
		if _sp_home >= flying:
			_sp_fly = -1.0
			_sp = Progress.sp_balance()
			_fx.ring(_sp_chip_at(card), Daily.EMBER, 130.0)
	# The number rolls up to what's landed.
	var landed := 0
	for i in _dealt:
		landed += int(_rows[i]["pts"])
	_rolled = move_toward(_rolled, float(landed), delta * maxf(140.0, (landed - _rolled) * 9.0))
	if _missed and _landed < 0.0 and _t >= 0.2 + 0.12 * _tries.size():
		_landed = _t            # (no fanfare: the tries are in, then the buttons)
	if _landed < 0.0 and _dealt >= _rows.size() and _rolled >= float(landed) - 0.5 and _t >= FIRST_AT + (_rows.size() - 1) * EVERY + 0.45:
		# The total lands: a flourish.
		_landed = _t
		_rolled = _score
		Sfx.play("kaching", 1.0, -2.0)
		Sfx.play("win", 1.1, -8.0)
		Sfx.haptic(35, 0.9, "daily_score:_process")
		var c := Vector2(card.get_center().x, card.position.y + 190.0)
		_fx.ring(c, Palette.STAR_GOLD, 220.0)
		for col in [Palette.STAR_GOLD, GREEN, Color("4d8dff")]:
			_fx.burst(c, col, 12, 700.0, 16.0)
	if _landed >= 0.0 and not _buttons_in and _t >= _landed + 0.25:
		_buttons_in = true
		for b in ([_share, _stats, _done, _solve] if _missed else [_share, _stats, _done]):
			b.visible = true
			b.scale = Vector2.ZERO if animate else Vector2.ONE
			if animate:
				b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_share.breathe(not _missed)
	# The buttons keep to the card's foot, the X to its corner (wherever the card is).
	var y := card.end.y - FOOT + 30.0 - (MISSED_FOOT if _missed else 0.0)
	_solve.size = Vector2(card.size.x - 80.0, 120)
	_solve.position = Vector2(card.position.x + 40.0, y + 310.0)
	_solve.pivot_offset = _solve.size / 2.0
	_share.size = Vector2(card.size.x - 80.0, 140)
	_share.position = Vector2(card.position.x + 40.0, y)
	var sw := floorf((card.size.x - 100.0) * 0.3)
	_stats.size = Vector2(sw, 130)
	_stats.position = Vector2(card.position.x + 40.0, y + 160.0)
	_done.size = Vector2(card.size.x - 100.0 - sw, 130)
	_done.position = Vector2(card.position.x + 60.0 + sw, y + 160.0)
	for b in [_share, _stats, _done]:
		b.pivot_offset = b.size / 2.0
	_x.position = Vector2(card.end.x - _x.size.x + 22.0, card.position.y - 26.0)
	_root.queue_redraw()


func _close(to_work := true) -> void:
	if _closing:
		return
	_closing = true
	Sfx.play("click")
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func():
		if to_work:
			done_pressed.emit()
		else:
			dismissed.emit()
		queue_free())


func _text(text: String, at: Vector2, px: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, w := -1.0) -> void:
	var f := UiTheme.font()
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := at.x - tw / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else (at.x - tw if align == HORIZONTAL_ALIGNMENT_RIGHT else at.x)
	_root.draw_string(f, Vector2(x, at.y + px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, w, px, col)


static func _out_back(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 + 2.7 * pow(u - 1.0, 3.0) + 1.7 * pow(u - 1.0, 2.0)


func _draw_card() -> void:
	var v := _root.size
	_root.draw_rect(Rect2(Vector2.ZERO, v), Color(0.1, 0.08, 0.16, 0.7))
	var L := _layout()
	var card: Rect2 = L["card"]
	var row_h: float = L["row_h"]
	DrawUtil.rrect(_root, Rect2(card.position + Vector2(0, 14), card.size), Color(0, 0, 0, 0.3), 56)
	DrawUtil.rrect(_root, card, Palette.CARD, 56)
	var cx := card.get_center().x
	var lv := Daily.puzzle_for(day)
	var head := ("  ·  “%s”" % lv.title) if lv and lv.title != "" else ""
	if Daily.late(Progress.daily_record(day)):
		head = "  ·  played late, no streak"
	_text("DAILY #%d%s" % [Daily.number(day), head], Vector2(cx, card.position.y + 60.0), 32, Palette.TEXT_SOFT)
	_draw_freeze_chip(card)
	if _missed:
		_draw_missed(card)
		return
	# The score: it jumps a little as each badge lands, and pops (and turns gold) when the total's in.
	var bump := 1.0
	if _landed >= 0.0:
		bump = 1.0 + (0.3 * clampf(1.0 - (_t - _landed) / 0.3, 0.0, 1.0) if animate else 0.0)
	elif _dealt > 0:
		bump = 1.0 + 0.14 * clampf(1.0 - (_t - FIRST_AT - (_dealt - 1) * EVERY) / 0.16, 0.0, 1.0)
	var f := UiTheme.font()
	var px := int(150 * bump)
	var num := str(int(round(_rolled)))
	var nw := f.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_root.draw_string(f, Vector2(cx - nw / 2.0, card.position.y + 200.0 + px * 0.3), num, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
		GOLD.darkened(0.12) if _landed >= 0.0 else Palette.TEXT)
	_text("points", Vector2(cx, card.position.y + 268.0), 30, Palette.TEXT_SOFT)
	# The rows: each overshoots in from the right, flashes white, and its points pop.
	for i in _dealt:
		var b: Dictionary = _rows[i]
		var age := (_t - FIRST_AT - i * EVERY) if animate else 9.0
		var e := _out_back(age / 0.22)
		var gold := int(b["pts"]) == 0
		var col := GOLD if gold else GREEN
		var r := _row_rect(i, L)
		r.position.x += (1.0 - e) * 420.0
		DrawUtil.rrect(_root, r, Color(col, 0.13), 20)
		DrawUtil.rrect(_root, Rect2(r.position, Vector2(10, r.size.y)), col, 6)
		var mid := r.position.y + r.size.y / 2.0
		var tpx := int(clampf(row_h * 0.4, 24.0, 34.0))
		Daily.draw_badge_icon(_root, str(b["id"]), Vector2(r.position.x + 56.0, mid), minf(r.size.y - 18.0, 56.0), _t)
		_root.draw_string(f, Vector2(r.position.x + 100.0, mid + tpx * 0.36), str(b["text"]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 230.0, tpx, Palette.TEXT)
		var pop := (1.0 + 0.7 * clampf(1.0 - (age - 0.1) / 0.22, 0.0, 1.0)) if age > 0.1 else 0.0
		if pop > 0.0 and not gold:
			_text("+%d" % int(b["pts"]), Vector2(r.end.x - 26.0, mid), int((tpx + 4) * pop), col, HORIZONTAL_ALIGNMENT_RIGHT)
		elif pop > 0.0:
			Icons.star(_root, Vector2(r.end.x - 46.0, mid), 18.0 * pop, GOLD, age * 3.0 if age < 0.5 else 0.0)
		var flash := clampf(1.0 - age / 0.3, 0.0, 1.0)
		if flash > 0.0:
			DrawUtil.rrect(_root, r, Color(1, 1, 1, 0.75 * flash), 20)
	# A streak freeze just earned, on its way from the Perfect row up to the chip.
	if _frz_fly >= 0.0 and _t >= _frz_fly:
		var u := clampf((_t - _frz_fly) / FREEZE_FLY, 0.0, 1.0)
		var e2 := u * u * (3.0 - 2.0 * u)
		var to := _freeze_chip_at(card) + Vector2(-Daily.FREEZE_CHIP.x / 2.0 + Daily.FREEZE_CHIP.y / 2.0, 0)
		var p := _frz_from.lerp(to, e2) + Vector2(0, -160.0 * sin(u * PI))
		for k in 4:
			# (A short trail behind it.)
			var back := clampf(u - 0.05 * (k + 1), 0.0, 1.0)
			var be := back * back * (3.0 - 2.0 * back)
			_root.draw_circle(_frz_from.lerp(to, be) + Vector2(0, -160.0 * sin(back * PI)), 16.0 - 3.0 * k, Color(Daily.ICE, 0.3 - 0.06 * k))
		_root.draw_set_transform(p, u * TAU * 1.5, Vector2.ONE)
		Daily.draw_freeze(_root, Vector2.ZERO, 70.0 + 30.0 * sin(u * PI))
		_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Today's streak points, on their way from the streak's row to their chip.
	if _sp_fly >= 0.0:
		var flying := mini(_sp_paid, 8)
		var home := _sp_chip_at(card) + Vector2(-Daily.sp_chip_size(_sp).x / 2.0 + Daily.FREEZE_CHIP.y / 2.0, 0)
		for k in range(_sp_home, flying):
			var u := clampf((_t - _sp_fly - SP_GAP * k) / SP_FLY, 0.0, 1.0)
			if u <= 0.0:
				continue
			var e3 := u * u * (3.0 - 2.0 * u)
			var side := -1.0 if k % 2 == 0 else 1.0
			var p := _sp_from.lerp(home, e3) + Vector2(side * 70.0 * sin(u * PI), -90.0 * sin(u * PI))
			_root.draw_circle(p, 26.0, Color(Daily.EMBER, 0.25))
			Daily.draw_sp(_root, p, 46.0 + 16.0 * sin(u * PI))
	# Not shared yet today: the game, asking you to brag, over Share.
	if _buttons_in and beg and not Progress.daily_record(day).get("shared", false):
		Daily.draw_beg(_root, _share.position + Vector2(_share.size.x / 2.0, 0), Daily.beg(day), _t, clampf((_t - _landed - 0.6) / 0.3, 0.0, 1.0) if animate else 1.0)


## The streak freeze chip: on the card's top left corner, as the X is on its right.
func _freeze_chip_at(card: Rect2) -> Vector2:
	return card.position + Vector2(Daily.FREEZE_CHIP.x / 2.0 - 16.0, 4.0)


func _draw_freeze_chip(card: Rect2) -> void:
	var pop := 1.0 + 0.4 * clampf(1.0 - (_t - _frz_hit) / 0.35, 0.0, 1.0)
	Daily.draw_freeze_chip(_root, _freeze_chip_at(card), _frz, pop)
	var spop := 1.0 + 0.25 * clampf(1.0 - (_t - _sp_hit) / 0.25, 0.0, 1.0)
	var at := _sp_chip_at(card)
	Daily.draw_sp_chip(_root, at, _sp, spop)
	# A scrap with a question mark, stuck on its corner at an angle: tap, if you must.
	var sz := Daily.sp_chip_size(_sp)
	var q := at + Vector2(sz.x / 2.0 - 6.0, -sz.y / 2.0 + 2.0)
	_root.draw_set_transform(q, 0.22 + 0.06 * sin(_t * 2.3), Vector2.ONE)
	DrawUtil.rrect(_root, Rect2(-19, -21, 38, 42), Color("fff3b0"), 8)
	_root.draw_rect(Rect2(-19, -21, 38, 42), Color(Palette.TEXT, 0.35), false, 3.0)
	var f := UiTheme.font()
	_root.draw_string(f, Vector2(-9, 13), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Palette.TEXT)
	_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The streak points chip: beside the freeze's.
func _sp_chip_at(card: Rect2) -> Vector2:
	return _freeze_chip_at(card) + Vector2(Daily.FREEZE_CHIP.x / 2.0 + 14.0 + Daily.sp_chip_size(_sp).x / 2.0, 0)


## The card for a day that got away: no score, how far each try got (a square a package, as the share has
## them), and under the buttons a quiet line for See the solve.
func _draw_missed(card: Rect2) -> void:
	var cx := card.get_center().x
	_text("Out of tries", Vector2(cx, card.position.y + 150.0), 96, Palette.TEXT)
	_text("Tomorrow: new map, new you. Still worth sharing.", Vector2(cx, card.position.y + 240.0), 32, Palette.TEXT_SOFT)
	for ri in _tries.size():
		var row: Array = _tries[ri]
		var n := maxi(int(row[1]), 1)
		var sq := minf(MISSED_ROW - 16.0, (card.size.x - 240.0) / n - 8.0)
		var span := n * (sq + 8.0) - 8.0
		var x0 := cx - (span + sq + 12.0) / 2.0
		var y := card.position.y + 300.0 + ri * MISSED_ROW + MISSED_ROW / 2.0
		for i in n:
			var k := clampf((_t - 0.15 - ri * 0.12 - i * 0.03) / 0.25, 0.0, 1.0) if animate else 1.0
			var s := sq * k
			var at := Vector2(x0 + i * (sq + 8.0) + sq / 2.0, y)
			DrawUtil.rrect(_root, Rect2(at - Vector2(s, s) / 2.0, Vector2(s, s)), GREEN if i < int(row[0]) else Color(Palette.TEXT, 0.14), s * 0.22)
		var end := Vector2(x0 + span + 12.0 + sq / 2.0, y)
		_root.draw_colored_polygon(Icons.star_points(end, sq * 0.5, sq * 0.24, 0.3), Palette.CRASH)
	# What the day still earned (gold, no points): a chip each, under the tries.
	var chips: Array = _rows
	if not chips.is_empty():
		var f2 := UiTheme.font()
		var widths := []
		var total := -16.0
		for b in chips:
			var cw := f2.get_string_size(str(b["text"]).get_slice(" (", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 86.0
			widths.append(cw)
			total += cw + 16.0
		var x := cx - total / 2.0
		var cy := card.position.y + 300.0 + _tries.size() * MISSED_ROW + 34.0
		for i in chips.size():
			var k := clampf((_t - 0.5 - 0.12 * _tries.size() - 0.15 * i) / 0.25, 0.0, 1.0) if animate else 1.0
			if k <= 0.0:
				x += widths[i] + 16.0
				continue
			var rr := Rect2(x, cy - 28.0, widths[i], 56.0)
			DrawUtil.rrect(_root, rr, Color(GOLD, 0.18 * k), 28)
			Daily.draw_badge_icon(_root, str(chips[i]["id"]), Vector2(x + 34.0, cy), 40.0 * _out_back(k), _t)
			_root.draw_string(f2, Vector2(x + 64.0, cy + 10.0), str(chips[i]["text"]).get_slice(" (", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(Palette.TEXT, k))
			x += widths[i] + 16.0
	if _buttons_in:
		# (Small, slanted: a whisper under the button.)
		var line := "try again with unlimited hints"
		var px := 30
		var f := UiTheme.font()
		var w := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var base := Vector2(cx - w / 2.0, _solve.position.y + _solve.size.y + 44.0)
		_root.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-0.2, 1), Vector2(0.2 * base.y, 0)))
		_root.draw_string(f, base, line, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.TEXT_SOFT)
		_root.draw_set_transform_matrix(Transform2D.IDENTITY)
