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
var _friends: JuicyButton
var _share: JuicyButton
var _modal: Node
var _day := 0
var _top := 0.0
## Sideways, main shows this screen full width and it lays itself out in two panes: the day, its world and the
## streak on the left (centred on `_lx`), the week, Play and the rest on the right (`_rx`). Upright both are
## the middle of the screen. `_y0` is the header's top, `_week_y` the week row's middle, `_play_y` Play's top.
var _wide := false
var _lx := 0.0
var _rx := 0.0
var _y0 := 0.0
var _week_y := 0.0
var _play_y := 0.0
## Sideways, the cards this opens go in a tall column that moves in on them (PortraitHost).
var _host: PortraitHost
var _past := false            # a past day's, from the archive


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	theme = UiTheme.theme()
	_day = Daily.today() if day < 0 else day
	_past = _day < Daily.today()
	if Progress.daily_seen != _day and not _past:
		Progress.set_option("daily_seen", _day)
	if FireTour.due() and not _past:
		# The tour of the fire and friends: once, the first time this screen opens.
		_tour = FireTour.new()
		_over.call_deferred(_tour)
	_top = UiTheme.insets(get_viewport()).x
	var v := size
	_wide = v.x > v.y
	_lx = v.x * 0.27 if _wide else v.x / 2.0
	_rx = v.x * 0.73 if _wide else v.x / 2.0
	_y0 = (170.0 if _wide else 230.0) + _top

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
	if Friends.on():
		_friends = JuicyButton.new()
		_friends.icon_name = "people"
		_friends.label = "Friends"
		_friends.font_px = 36
		_friends.custom_minimum_size = Vector2(250, 102)
		_friends.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_friends.pressed.connect(func():
			Sfx.play("click")
			open_friends())
		bar.add_child(_friends)
		# What's new since the last look (reactions, friends' results): the count on the button.
		Friends.bell(self, func(_c: int, _d: Dictionary): pass)
		if Friends.has_profile():
			Friends.board(self, Daily.today(), func(_c: int, _d: Dictionary): pass)
	var coins := CoinChip.new()
	coins.visible = Progress.COINS
	bar.add_child(coins)

	var r := Progress.daily_record(_day)
	var done: bool = r.get("done", false)
	if not _past:
		var room := clampf(v.y * 0.66 - 30.0 - (_y0 + 430.0) - 470.0, 190.0, 380.0)
		_week_y = _y0 + 380.0 + room + 280.0
	else:
		_week_y = _y0 + 380.0 + _band_h + 280.0
	_play_y = v.y * 0.66
	if _wide:
		_week_y = 250.0 + _top
		_play_y = _week_y + 250.0
	if not _past:
		# Under the week's row: tend the fire, with the streak points in hand on it.
		_tend = JuicyButton.new()
		_tend.label = "Tend the fire"
		_tend.icon_name = "flame"
		_tend.font_px = 38
		_tend.badge_color = Daily.EMBER
		_tend.size = Vector2(470, 96)
		# The streak's world, where the fire stands: as tall a strip as the screen spares, its sky running up
		# behind the day's number. (No streak and nothing out: just the cold ashes, drawn in _draw_streak.)
		var w := Progress.fire_world(_day)
		_band_h = clampf(v.y * 0.66 - 30.0 - (_y0 + 430.0) - 470.0, 190.0, 380.0)
		if _wide:
			_band_h = clampf(v.y - (_y0 + 430.0) - 230.0, 190.0, 380.0)
		if int(w.get("streak", 0)) > 0 or not (w.get("on", []) as Array).is_empty():
			_scene = FireScene.new()
			_scene.show_behind_parent = true
			_scene.mode = "surround"
			_scene.world = w
			var pane := v.x * 0.54 if _wide else v.x
			_scene.area = Rect2(0, 0, pane, _y0 + 430.0 + _band_h)
			_scene.bands = [Rect2(20.0, _y0 + 430.0, pane - 40.0, _band_h)]
			add_child(_scene)
			_scene.refresh()
		_tend.position = Vector2(_rx - 235.0, _week_y + 130.0)
		_tend.pressed.connect(open_tend)
		add_child(_tend)
		# Tending opens at a 3-day streak (Progress.tend_open). Until the player has watched all three flame
		# slots fill, the slots stand where the button will: one lit per streak day, no words.
		_slots_to = Progress.tend_slots()
		_slots_from = mini(Progress.tend_seen, _slots_to)
		_slots_on = Progress.tend_seen < FireWorld.TEND_AT or not Progress.tend_open()
		if OS.get_cmdline_user_args().has("--tend-slots"):
			_slots_on = true            # (debug: watch them fill again)
			_slots_from = 0
		if _slots_on:
			_tend.visible = false
			_slots_fx = Fx.new()
			add_child(_slots_fx)
			if _slots_from == _slots_to:
				_slots_t = 99.0           # (nothing new to show)
			Progress.tend_saw(mini(_slots_to, FireWorld.TEND_AT - 1))      # (3 is saved when the button's out)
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
	_play.position = Vector2(_rx - 310.0, _play_y)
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
		_share.position = Vector2(_rx - 310.0, _play_y)
		_share.pressed.connect(_open_share)
		add_child(_share)
		# Under Share: your score (its card again) and Stats (how everyone did), then Play again, smaller.
		var row_y := _share.position.y + 190.0
		var sc := JuicyButton.new()
		sc.font_px = 42
		sc.label = "Score: %d" % int(r.get("score", 0))
		sc.icon_name = "star"
		sc.size = Vector2(300, 120)
		sc.position = Vector2(_rx - 310.0, row_y)
		sc.pressed.connect(_open_score)
		add_child(sc)
		var st := JuicyButton.new()
		st.font_px = 42
		st.label = "Stats"
		st.icon_name = "grid"
		st.size = Vector2(300, 120)
		st.position = Vector2(_rx - 310.0 + 320.0, row_y)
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
				b.position.y += 110.0 if _wide else 150.0
	elif not Daily.out_of_tries(r):
		_play.ready.connect(_play.breathe.bind(true), CONNECT_DEFERRED)
	elif _past:
		# A past day with every try spent: how everyone did, under the dimmed Play.
		var st := JuicyButton.new()
		st.font_px = 42
		st.label = "Stats"
		st.icon_name = "grid"
		st.size = Vector2(620, 120)
		st.position = Vector2(_rx - 310.0, _play.position.y + 190.0)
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
	if _slots_on and (_modal == null or not is_instance_valid(_modal)) and (_tour == null or not is_instance_valid(_tour)):
		_slots_step(delta)
	if _tend:
		# The embers in hand; it breathes when there's something they'd buy.
		var sp := Progress.sp_balance()
		_tend.badge = str(sp) if sp > 0 else ""
		var can := false
		for id in FireWorld.prop_order():
			if Progress.fire_blocked(str(id)) == "":
				can = true
				break
		if can != _tend_can:
			_tend_can = can
			_tend.breathe(can)
	if _friends:
		var n := Friends.unseen()
		var was := _friends.badge
		_friends.badge = str(n) if n > 0 else ""
		if _friends.badge != "" and was == "":
			_friends.wiggle()
	queue_redraw()


func _open_shop() -> void:
	if _modal != null and is_instance_valid(_modal):
		return
	_modal = GasShop.new()
	_over(_modal)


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
	_over(card)
	card.share_pressed.connect(func():
		_modal = null
		_open_share())
	card.stats_pressed.connect(func():
		_modal = null
		_open_stats())
	card.done_pressed.connect(func():
		_modal = null
		NotifyPrefs.ask_if_needed(_cards(), func(): work_pressed.emit(), true))
	card.dismissed.connect(func(): _modal = null)
	card.solve_pressed.connect(func():
		_modal = null
		practice_pressed.emit())


## How everyone did today (DailyStats).
## Friends (FriendsCard): the day's board, or straight onto one friend's day (back from watching their run).
func open_friends(code := "") -> void:
	if _modal != null and is_instance_valid(_modal) and not (_modal is DailyScore):
		return
	_modal = FriendsCard.open(self, _day, code)          # (it lays itself out for a wide screen: no column)


func _open_stats() -> void:
	Sfx.play("click")
	if _modal != null and is_instance_valid(_modal) and not (_modal is DailyScore):
		return
	StatsFlair.mark_seen()
	# Once there's a friend, Stats is about them ("Everyone" on that card is the numbers below).
	if Friends.on() and Friends.count() > 0:
		open_friends()
		return
	var card := DailyStats.new()
	card.day = _day
	_modal = card
	_over(card)
	# (What they'd like to hear from us, if it's due and never got asked on the map: NotifyPrefs.)
	card.closed.connect(func(): NotifyPrefs.ask_if_needed(_cards(), func(): pass, true))


func _open_share() -> void:
	Sfx.play("click")
	Progress.daily_shared(_day)
	if _modal != null and is_instance_valid(_modal):
		return
	var card := ShareCard.new()
	card.day = _day
	_modal = card
	_over(card)


## Where a card goes: on this screen, or sideways in the tall column that moves in on it.
func _cards() -> Node:
	if not _wide:
		return self
	if _host == null or not is_instance_valid(_host):
		_host = PortraitHost.new()
		_host.dim = true
		_host.zoom = true
		_host.auto_hide = true
		_host.layer = 60
		add_child(_host)
	return _host.vp


func _over(node: Node) -> void:
	_cards().add_child(node)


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
	var cx := _lx
	var y0 := _y0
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

	var sy := y0 + 380.0 + _band_h
	if _past:
		_draw_past(cx, sy, r)
	else:
		_draw_streak(cx, sy, r)

	# The last seven days (to this one).
	var dy := _week_y
	for i in 7:
		var day := _day - 6 + i
		var x := _rx + (i - 3) * 120.0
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
	if _slots_on and _tend:
		_draw_slots()
	# Solved and not shared yet: please, tell someone.
	if _share and not _past and not r.get("shared", false) and (_modal == null or not is_instance_valid(_modal)):
		Daily.draw_beg(self, _share.position + Vector2(_share.size.x / 2.0, 0), Daily.beg(_day), _t)


## Where the streak freeze chip was last drawn (INF: it isn't showing). A tap on it says what it is.
var _freeze_at := Vector2.INF
var _fire_at := Rect2()
## The streak's world behind the screen (FireScene), and how tall its strip is.
var _scene: FireScene
var _band_h := 180.0
var _tend: JuicyButton
var _tend_can := false

## The three flame slots (see _ready): `_slots_from` were lit last time, `_slots_to` are lit now, and the
## ones between light one after another, `_slots_t` seconds in.
const SLOT_WAIT := 0.7           # before the first new one lights
const SLOT_EACH := 0.55          # between one lighting and the next
const SLOT_FLARE := 0.9          # all three lit: this long, then the button
var _slots_on := false
var _slots_from := 0
var _slots_to := 0
var _slots_t := 0.0
var _slots_lit := 0              # how many have had their sound and sparks this visit
var _slots_fx: Fx
var _tour: FireTour


func _slot_at(i: int) -> Vector2:
	return _tend.position + _tend.size / 2.0 + Vector2((i - (FireWorld.TEND_AT - 1) / 2.0) * 132.0, 0.0)


## When slot `i` lights, on the slots' clock (-1: it was lit already; INF: not this visit).
func _slot_when(i: int) -> float:
	if i < _slots_from:
		return -1.0
	if i >= _slots_to:
		return INF
	return SLOT_WAIT + (i - _slots_from) * SLOT_EACH


func _slots_step(delta: float) -> void:
	_slots_t += delta
	if _slots_lit == 0:
		_slots_lit = _slots_from
	while _slots_lit < _slots_to and _slots_t >= _slot_when(_slots_lit):
		Sfx.play("click", 1.0 + 0.18 * _slots_lit)
		Sfx.haptic(8, 0.5, "daily_screen:slot")
		_slots_fx.burst(_slot_at(_slots_lit), Daily.EMBER, 8, 300.0, 10.0)
		_slots_lit += 1
	if _slots_to < FireWorld.TEND_AT or not Progress.tend_open():
		return
	# All three: they flare, and the button takes their place.
	var done_at := maxf(_slot_when(FireWorld.TEND_AT - 1), 0.0) + SLOT_FLARE
	if _slots_t >= done_at:
		_slots_on = false
		Progress.tend_saw(FireWorld.TEND_AT)
		for i in FireWorld.TEND_AT:
			_slots_fx.burst(_slot_at(i), Daily.EMBER, 10, 420.0, 12.0)
		_slots_fx.ring(_tend.position + _tend.size / 2.0, Daily.EMBER, 260.0)
		Sfx.play("win", 1.2)
		Sfx.haptic(14, 0.8, "daily_screen:tend_open")
		_tend.visible = true
		_tend.pop()


func _draw_slots() -> void:
	var all := _slots_to >= FireWorld.TEND_AT and Progress.tend_open()
	var flare := 0.0
	if all:
		flare = clampf((_slots_t - maxf(_slot_when(FireWorld.TEND_AT - 1), 0.0)) / SLOT_FLARE, 0.0, 1.0)
	for i in FireWorld.TEND_AT:
		var c := _slot_at(i)
		var since := _slots_t - _slot_when(i)
		var lit := since >= 0.0
		# The socket: a dark hollow with a ring round it.
		draw_circle(c + Vector2(0, 5), 54.0, Color(0, 0, 0, 0.12))
		draw_circle(c, 52.0, Color(Palette.TEXT, 0.10))
		draw_arc(c, 52.0, 0.0, TAU, 40, Color(Palette.TEXT, 0.22) if not lit else Color(Daily.EMBER, 0.9), 5.0, true)
		if not lit:
			Icons.draw(self, "flame", c + Vector2(0, 2), 62.0, Color(Palette.TEXT, 0.13))
			continue
		# Lit: a warm glow, and a little fire that jumps up as it catches.
		var k := 1.0 if since > 0.5 else 1.0 + 0.5 * sin(minf(since / 0.5, 1.0) * PI) * (1.0 - since / 0.5)
		k *= clampf(since / 0.12, 0.05, 1.0) if _slot_when(i) >= 0.0 else 1.0      # (never nothing: a flame of no size can't be drawn)
		k *= 1.0 + 0.35 * sin(flare * PI)
		draw_circle(c, 47.0 + 12.0 * flare, Color(Daily.EMBER, 0.26 + 0.3 * flare))
		# (A plain flame, flickering: at this size a campfire with its stones is a smudge.)
		var lick := 1.0 + 0.05 * sin(_t * 9.0 + i * 2.1) + 0.03 * sin(_t * 15.0 + i)
		Icons.draw(self, "flame", c + Vector2(0, 4.0 - 6.0 * (lick - 1.0) * 10.0 * 0.1), 78.0 * k * lick, Daily.EMBER)

## Tending the flames (FireTend): where streak points are spent.
func open_tend() -> void:
	if _modal != null and is_instance_valid(_modal):
		return
	if _tend == null or not _tend.visible:
		return           # (not out yet: the flame slots are still filling)
	Sfx.play("click")
	var ft := FireTend.new()
	_modal = ft
	add_child(ft)          # (it lays itself out for a wide screen: no column)
	ft.closed.connect(func():
		_modal = null
		# Back from tending: the strip shows what was just bought or put away.
		if _scene:
			_scene.world = Progress.fire_world(_day)
			_scene.refresh())


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not _past and _fire_at.has_point(e.position):
		accept_event()
		open_tend()
		return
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
	# The streak's fire, at its size (FireScene; FireWorld.TIERS says how big by how many days): a tap tends it.
	var tier := FireWorld.tier(streak)
	if _scene:
		_fire_at = _scene.bands[0]
	else:
		var fs := minf(130.0, 172.0 / (FireScene.HEIGHTS[tier] as float))
		_fire_at = Rect2(cx - 220.0, sy - 140.0, 440.0, 190.0)
		FireScene.draw_fire(self, Vector2(cx, sy + 44.0), fs, tier, _t)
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
