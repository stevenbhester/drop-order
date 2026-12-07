class_name DailyScreen
extends Control
## Today's puzzle: its number and name, the streak (in fire), the last week as a row of days, and Play, or
## Share once it's done (with a little begging over it until it's been shared). A day counts toward the
## streak if it's solved at all; there are Daily.MAX_TRIES tries a day. Archive (top right) lists the days
## before. Set `day` to a past day for that day's screen instead (from the archive): no streak there, just
## how it went, its score card straight up if it was solved, or Play if it was missed (a late play: it never
## counts toward the streak, Daily.late).

signal play_pressed
signal practice_pressed          # See the solve, on a day every try was spent on
signal back_pressed
signal work_pressed
signal archive_pressed

## The day shown (-1: today).
var day := -1

var _t := 0.0
var _play: JuicyButton
var _share: JuicyButton
var _modal: Node
var _day := 0
var _top := 0.0
var _past := false            # a past day's, from the archive


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	theme = UiTheme.theme()
	_day = Daily.today() if day < 0 else day
	_past = _day < Daily.today()
	if Progress.daily_seen != _day and not _past:
		Progress.set_option("daily_seen", _day)
	_top = UiTheme.insets(get_viewport()).x
	var v := size

	var bar := HBoxContainer.new()
	bar.position = Vector2(36, 40 + _top)
	bar.size = Vector2(v.x - 72, 110)
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	var back := JuicyButton.new()
	back.icon_name = "left" if _past else "grid"
	back.custom_minimum_size = Vector2(112, 102)
	back.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func():
		Sfx.play("click")
		back_pressed.emit())
	bar.add_child(back)
	var gas := GasChip.new()
	gas.shop_requested.connect(_open_shop)
	bar.add_child(gas)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(gap)
	if not _past and Daily.number(_day) > 1:
		var arch := JuicyButton.new()
		arch.icon_name = "calendar"
		arch.label = "Archive"
		arch.font_px = 36
		arch.custom_minimum_size = Vector2(250, 102)
		arch.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		arch.pressed.connect(func():
			Sfx.play("click")
			archive_pressed.emit())
		bar.add_child(arch)
	var coins := CoinChip.new()
	coins.visible = Progress.COINS
	bar.add_child(coins)

	var r := Progress.daily_record(_day)
	var done: bool = r.get("done", false)
	_play = JuicyButton.new()
	_play.font_px = 72
	_play.bg = Palette.ACCENT if not done else Palette.SURFACE
	_play.fg = Color.WHITE if not done else Palette.TEXT
	_play.label = "Play" if int(r.get("attempts", 0)) == 0 else ("Play again" if done else "Keep going")
	if Daily.out_of_tries(r):
		# Every try spent: the button opens the day's card (Share, Stats, See the solve).
		_play.label = "Out of tries"
		_play.icon_name = ""
		_play.bg = Palette.SURFACE
		_play.fg = Palette.TEXT
	elif not done:
		# Tries left today, on the button.
		_play.badge = "%d left" % Daily.tries_open(r)
	if not Daily.out_of_tries(r):
		_play.icon_name = "play"
	_play.size = Vector2(620, 170)
	_play.position = Vector2((v.x - 620) / 2.0, v.y * 0.62)
	_play.pressed.connect(func():
		if Daily.out_of_tries(Progress.daily_record(_day)):
			_open_score()
			return
		Sfx.play("click")
		play_pressed.emit())
	add_child(_play)
	if done:
		_share = JuicyButton.new()
		_share.font_px = 72
		_share.bg = Color("4d8dff")
		_share.fg = Color.WHITE
		_share.label = "Share"
		_share.icon_name = "share"
		_share.size = Vector2(620, 170)
		_share.position = Vector2((v.x - 620) / 2.0, v.y * 0.62)
		_share.pressed.connect(_open_share)
		add_child(_share)
		# Under Share: your score (its card again) and Stats (how everyone did), then Play again, smaller.
		var row_y := _share.position.y + 190.0
		var sc := JuicyButton.new()
		sc.font_px = 42
		sc.label = "Score: %d" % int(r.get("score", 0))
		sc.icon_name = "star"
		sc.size = Vector2(300, 120)
		sc.position = Vector2((v.x - 620) / 2.0, row_y)
		sc.pressed.connect(_open_score)
		add_child(sc)
		var st := JuicyButton.new()
		st.font_px = 42
		st.label = "Stats"
		st.icon_name = "grid"
		st.size = Vector2(300, 120)
		st.position = Vector2((v.x - 620) / 2.0 + 320.0, row_y)
		st.pressed.connect(_open_stats)
		add_child(st)
		StatsFlair.dress(st)
		if not r.has("score"):
			# (Solved before days had scores: just Stats, the full width.)
			sc.visible = false
			st.position.x = sc.position.x
			st.size.x = 620.0
		_play.position.y = row_y + 140.0
		_play.size = Vector2(620, 100)
		_play.font_px = 40
		if not r.get("shared", false) and not _past:
			# Room for the begging bubble over Share.
			for b in [_share, sc, st, _play]:
				b.position.y += 150.0
	elif not Daily.out_of_tries(r):
		_play.ready.connect(_play.breathe.bind(true), CONNECT_DEFERRED)
	elif _past:
		# A past day with every try spent: how everyone did, under the dimmed Play.
		var st := JuicyButton.new()
		st.font_px = 42
		st.label = "Stats"
		st.icon_name = "grid"
		st.size = Vector2(620, 120)
		st.position = Vector2((v.x - 620) / 2.0, _play.position.y + 190.0)
		st.pressed.connect(_open_stats)
		add_child(st)
	if done and _past and r.has("score"):
		_open_score.call_deferred(false)      # (a day played before: its result, straight up)
	if done and OS.get_cmdline_user_args().has("--share"):
		_open_share.call_deferred()
	if done and OS.get_cmdline_user_args().has("--daily-stats"):
		_open_stats.call_deferred()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _open_shop() -> void:
	if _modal != null and is_instance_valid(_modal):
		return
	_modal = GasShop.new()
	add_child(_modal)


## Today's score card again, all dealt (DailyScore).
func _open_score(click := true) -> void:
	if click:
		Sfx.play("click")
	if _modal != null and is_instance_valid(_modal):
		return
	var card := DailyScore.new()
	card.day = _day
	card.animate = false
	card.beg = not _past
	_modal = card
	add_child(card)
	card.share_pressed.connect(func():
		_modal = null
		_open_share())
	card.stats_pressed.connect(func():
		_modal = null
		_open_stats())
	card.done_pressed.connect(func():
		_modal = null
		NotifyPrefs.ask_if_needed(self, func(): work_pressed.emit(), true))
	card.dismissed.connect(func(): _modal = null)
	card.solve_pressed.connect(func():
		_modal = null
		practice_pressed.emit())


## How everyone did today (DailyStats).
func _open_stats() -> void:
	Sfx.play("click")
	if _modal != null and is_instance_valid(_modal) and not (_modal is DailyScore):
		return
	StatsFlair.mark_seen()
	var card := DailyStats.new()
	card.day = _day
	_modal = card
	add_child(card)
	# (What they'd like to hear from us, if it's due and never got asked on the map: NotifyPrefs.)
	card.closed.connect(func(): NotifyPrefs.ask_if_needed(self, func(): pass, true))


func _open_share() -> void:
	Sfx.play("click")
	Progress.daily_shared(_day)
	if _modal != null and is_instance_valid(_modal):
		return
	var card := ShareCard.new()
	card.day = _day
	_modal = card
	add_child(card)


func _text(text: String, at: Vector2, px: int, col: Color, outline := 0) -> void:
	var f := UiTheme.font()
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if outline > 0:
		draw_string_outline(f, at + Vector2(-w / 2.0, px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Color.WHITE)
	draw_string(f, at + Vector2(-w / 2.0, px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _chilli(c: Vector2, lit: bool) -> void:
	chilli(self, c, lit)


## A chilli (how spicy a daily is), lit or not, `k` times its usual size (the archive draws them small).
static func chilli(ci: CanvasItem, c: Vector2, lit: bool, k := 1.0) -> void:
	var col := Color("e8473c") if lit else Color(Palette.TEXT, 0.14)
	var pts := PackedVector2Array()
	for j in 13:
		var u := j / 12.0
		pts.append(c + (Vector2(-14.0 + u * 30.0, -6.0 + 12.0 * u * u) + Vector2(0, -9.0 * sin(PI * u) * (1.0 - u * 0.6))) * k)
	for j in range(12, -1, -1):
		var u := j / 12.0
		pts.append(c + (Vector2(-14.0 + u * 30.0, -6.0 + 12.0 * u * u) + Vector2(0, 9.0 * sin(PI * u) * (1.0 - u * 0.6))) * k)
	ci.draw_colored_polygon(pts, col)
	ci.draw_line(c + Vector2(-14, -4) * k, c + Vector2(-22, -14) * k, Color("35c27a") if lit else Color(Palette.TEXT, 0.14), 5.0 * k, true)


func _draw() -> void:
	var v := size
	var cx := v.x / 2.0
	var y0 := 230.0 + _top
	var L := Daily.puzzle_for(_day)
	var r := Progress.daily_record(_day)
	_text("DAILY PUZZLE" if not _past else "FROM THE ARCHIVE · %s" % Daily.short_date(_day).to_upper(), Vector2(cx, y0), 46, Palette.TEXT_SOFT)
	_text("#%d" % Daily.number(_day), Vector2(cx, y0 + 120), 170, Palette.TEXT, 14)
	if L:
		_text("“%s”" % L.title, Vector2(cx, y0 + 250), 54, Palette.TEXT)
		_text("%d × %d · %d packages" % [L.width, L.height, L.total_orders()], Vector2(cx, y0 + 320), 38, Palette.TEXT_SOFT)
		if L.spice > 0:
			# How hot today's is: one to three chillies, or four for a brain melter (every daily is 3 or 4 since 24 Nov).
			var word: String = ["", "Mild", "Medium", "Spicy!", "Brain melter!"][clampi(L.spice, 1, 4)]
			var n := 4 if L.spice >= 4 else 3
			for i in n:
				_chilli(Vector2(cx - 150 - (n - 3) * 80 + i * 56, y0 + 392), i < L.spice)
			_text(word, Vector2(cx + 60 + (n - 3) * 50, y0 + 392), 40, Palette.CRASH if L.spice >= 3 else Palette.TEXT_SOFT)

	var sy := y0 + 520.0
	if _past:
		_draw_past(cx, sy, r)
	else:
		_draw_streak(cx, sy, r)

	# The last seven days (to this one).
	var dy := sy + 280.0
	for i in 7:
		var day := _day - 6 + i
		var x := cx + (i - 3) * 120.0
		var rec := Progress.daily_record(day)
		var col := Color(Palette.TEXT, 0.1)
		if rec.get("done", false):
			col = Palette.GOOD if not Daily.late(rec) else Color(Palette.GOOD, 0.45)     # (paler: won late, from the archive)
		elif rec.get("frozen", false):
			col = Daily.ICE                 # (missed, and a streak freeze covered it)
		elif Progress.daily_played(day):
			col = Color(Palette.ACCENT, 0.45)     # (played, not solved: the streak rode through)
		DrawUtil.rrect(self, Rect2(x - 46, dy - 46, 92, 92), col, 26)
		if day == _day:
			draw_arc(Vector2(x, dy), 60, 0, TAU, 40, Palette.ACCENT, 6.0, true)
		if rec.get("done", false):
			Icons.star(self, Vector2(x, dy), 26.0, Color.WHITE)
		elif rec.get("frozen", false):
			Daily.draw_freeze(self, Vector2(x, dy), 64.0, true)
		var label := Daily.key(day).substr(8, 2)
		var f := UiTheme.font()
		var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		draw_string(f, Vector2(x - w / 2.0, dy + 90), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Palette.TEXT_SOFT)
	# Solved and not shared yet: please, tell someone.
	if _share and not _past and not r.get("shared", false) and (_modal == null or not is_instance_valid(_modal)):
		Daily.draw_beg(self, _share.position + Vector2(_share.size.x / 2.0, 0), Daily.beg(_day), _t)


## Where the streak freeze chip was last drawn (INF: it isn't showing). A tap on it says what it is.
var _freeze_at := Vector2.INF

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _freeze_at != Vector2.INF \
			and Rect2(_freeze_at - Daily.FREEZE_CHIP / 2.0, Daily.FREEZE_CHIP).grow(16.0).has_point(e.position):
		accept_event()
		Sfx.play("click")
		var tip := TipBubble.new()
		tip.text = "Streak freezes. Miss a day and one\nsaves your streak. A Perfect earns one."
		tip.target = _freeze_at + Vector2(0, -Daily.FREEZE_CHIP.y / 2.0)
		tip.above = true
		add_child(tip)


## Today's streak, with fire that grows with it, and a line under it.
func _draw_streak(cx: float, sy: float, r: Dictionary) -> void:
	var streak := Progress.streak(_day)
	var flames := clampi(streak, 1, 7)
	for i in flames:
		var x := cx + (i - (flames - 1) / 2.0) * 84.0
		if streak > 0:
			AnimeFire.draw_flame(self, Vector2(x, sy + 30), 70, 110 + 8.0 * i + 10.0 * sin(_t * 3.0 + i), _t, i * 1.3, AnimeFire.palette(streak + 2))
		else:
			AnimeFire.draw_flame(self, Vector2(x, sy + 30), 70, 90, _t, 0.0, [Color(Palette.TEXT, 0.12), Color(Palette.TEXT, 0.08)])
	_text("%d-day streak" % streak if streak != 1 else "1-day streak", Vector2(cx, sy + 100), 60, Palette.TEXT, 10)
	# Showing up keeps the streak; solving it makes it grow.
	var note := "Play today to keep the streak. Solve it to grow it."
	if r.get("done", false):
		note = "Solved today! Come back tomorrow."
	elif Daily.out_of_tries(r):
		note = "All %d tries used. Your streak's safe: you showed up." % Daily.MAX_TRIES
	elif Daily.tries_open(r) == 1:
		note = "Last try today. Solve it and the streak grows!"
	elif Progress.daily_played(_day):
		note = "Streak's safe for today. Solve it to make it grow."
	_text(note, Vector2(cx, sy + 170), 36, Palette.TEXT_SOFT)
	# Streak freezes in hand: the snowflake and a count, beside the streak (a tap says what it is: _freeze_tip).
	var sw := UiTheme.font().get_string_size("%d-day streak" % streak, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
	_freeze_at = Vector2(minf(cx + sw / 2.0 + 30.0 + Daily.FREEZE_CHIP.x / 2.0, size.x - 20.0 - Daily.FREEZE_CHIP.x / 2.0), sy + 100)
	Daily.draw_freeze_chip(self, _freeze_at, Progress.freezes)


## A past day (from the archive), where today's streak would be: how it went, and what a late play means.
func _draw_past(cx: float, sy: float, r: Dictionary) -> void:
	var big := "Missed it?"
	var small := "Play it now. It won't count toward your streak."
	var col := Palette.TEXT
	if r.get("done", false):
		big = "Solved!"
		col = Palette.GOOD
		if Daily.late(r):
			small = "Solved late, from the archive. No streak for it."
		elif int(r.get("streak", 0)) > 1:
			small = "On the day: a %d-day streak." % int(r["streak"])
		else:
			small = "Solved on the day."
	elif Daily.out_of_tries(r):
		big = "Out of tries"
		col = Palette.CRASH
		small = "All %d tries used. On to the next one." % Daily.MAX_TRIES
	elif int(r.get("attempts", 0)) > 0:
		big = "Not finished"
		small = "%d tries left. It won't count toward your streak." % Daily.tries_open(r)
	_text(big, Vector2(cx, sy + 40), 76, col, 10)
	_text(small, Vector2(cx, sy + 150), 36, Palette.TEXT_SOFT)
