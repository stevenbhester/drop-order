extends Node
## Screen switcher: title, level select, daily puzzle, garage and the game. Caches solver results per level.
## Gas: opening a level you haven't beaten costs a tank (Game hands it back when you win); replays of beaten
## levels are free to open. With no gas, the gas station opens instead.

var levels: Array = []
var solved := {}
var screen: Node
var _cover: ColorRect
var _modal: Node
## Re-shows the current menu screen (night mode re-themes by rebuilding it).
var _reshow := Callable()
var _night := false
var _colorblind := false
var _landscape := false
## Sideways play: menus go in a portrait column in the middle (see PortraitHost).
var _host: PortraitHost
## The update offer: which build was last offered this launch, and when (seconds since launch).
var _offered_build := 0
var _offered_at := -1.0e9


func _ready() -> void:
	add_to_group("main")
	RenderingServer.set_default_clear_color(Palette.BG)
	add_child(Backdrop.new())
	# A sheet of background colour over everything, faded away after each screen change.
	var over := CanvasLayer.new()
	over.layer = 30
	add_child(over)
	_cover = ColorRect.new()
	_cover.color = Color(Backdrop.TOP.lerp(Backdrop.BOTTOM, 0.5), 0.0)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_cover)
	levels = Levels.load_all()
	if DebugRemote.on():
		# A playtest driven from outside (tools/playtest/lm.py).
		var remote := DebugRemote.new()
		remote.main = self
		add_child(remote)
	Notify.refresh(Progress)
	Friends.push_sync()
	Rating.flush()      # any level ratings that couldn't be sent last time
	_night = Progress.night
	_colorblind = Progress.colorblind
	_landscape = Progress.landscape
	_apply_orientation()
	Progress.settings_changed.connect(_on_settings)
	if levels.is_empty():
		push_error("No levels loaded")
		return
	var start := maxi(Zones.frontier(levels), 0)
	var direct := false
	var side_id := ""
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--side="):
			# Debug: straight into a side road (levels/side.json id).
			side_id = a.trim_prefix("--side=")
		elif a.begins_with("--level="):
			start = a.trim_prefix("--level=").to_int() - 1
			direct = true
		elif a.begins_with("--auto"):
			direct = true
	var speed_id := ""
	for a in args:
		if a.begins_with("--speedrun="):
			speed_id = a.trim_prefix("--speedrun=")
	var og_arg := ""
	for a in args:
		if a == "--og" or a.begins_with("--og="):
			# Debug: the OG 100's list, or (--og=N) straight into old level N.
			og_arg = a
	var lab_arg := ""
	for a in args:
		if a == "--lab" or a.begins_with("--lab="):
			# Debug: the Test track's list, or (--lab=N) straight into its job N.
			lab_arg = a
	if lab_arg == "--lab":
		show_lab()
	elif lab_arg != "":
		_start_lab(lab_arg.trim_prefix("--lab=").to_int() - 1)
	elif og_arg == "--og":
		show_og()
	elif og_arg != "":
		_start_og(og_arg.trim_prefix("--og=").to_int() - 1)
	elif speed_id == "list":
		show_speedrun()
	elif speed_id != "":
		play_speed(speed_id)
	elif side_id != "":
		# Debug: --side-part=N starts a mega route at part N (as if just arrived: it pans in).
		var pan := Vector2i.ZERO
		for a in args:
			if a.begins_with("--side-part="):
				var k := a.trim_prefix("--side-part=").to_int()
				Progress.mega[side_id] = k
				var parts: Array = SideRoads.get_def(side_id).get("parts", [])
				if k > 0 and k < parts.size():
					pan = Vector2i(signi(int(parts[k]["at"][0]) - int(parts[k - 1]["at"][0])), signi(int(parts[k]["at"][1]) - int(parts[k - 1]["at"][1])))
		_start_side(side_id, pan)
	elif args.has("--select"):
		show_select()
	elif args.has("--daily-archive"):
		show_archive()
	elif args.has("--watch-self"):
		# (Testing: today's own recording, played back as a friend's would be.)
		var wd := Daily.today()
		var wr := Progress.daily_record(wd)
		watch_friend(wd, {"name": "You, earlier", "code": "", "world": Progress.fire_world(wd), "run": Progress.daily_run(wd),
			"score": int(wr.get("score", 0)), "streak": int(wr.get("streak", 0))}, func(_ok): show_daily())
	elif args.has("--daily"):
		if direct:
			play_daily()
		else:
			show_daily()
	elif args.has("--garage"):
		show_garage()
	elif direct:
		_start(start)
	else:
		show_title()
		# Once a launch, the studio card plays over the title and dives through its door into it.
		if StudioCard.due() and not OS.get_cmdline_user_args().has("--no-intro"):
			var card := StudioCard.new()
			(screen as TitleScreen).quiet = true
			card.draining.connect(_title_audible)
			add_child(card)          # (it fits itself to any screen, tall or wide: no column sideways)
	for a in args:
		if a.begins_with("--chest=") and screen is LevelSelect:
			# Debug: open a milestone chest on the map straight away (for screenshots).
			(screen as LevelSelect)._open_chest.call_deferred(a.trim_prefix("--chest=").to_int())
	for a in args:
		if a.begins_with("--promo-ad"):
			# Debug: play one of the pretend Last Mile ads over whatever's showing (--promo-ad=fun|bait|trash).
			var ad := PromoAd.new()
			if a.contains("="):
				ad.kind = a.trim_prefix("--promo-ad=")
			add_child.call_deferred(ad)
	if args.has("--notify-prefs"):
		# Debug: the "what do you want to hear from us" card, over whatever's showing.
		NotifyPrefs.ask_if_needed.call_deferred(self, func(): pass)
	for a in args:
		if a.begins_with("--checkpoint"):
			# Debug: a zone checkpoint over whatever's showing (--checkpoint=waved: the waved-through card).
			var cp := Checkpoint.new()
			cp.zone = 1
			if a == "--checkpoint=waved":
				Progress.ads_seen = 1
			elif a == "--checkpoint=cleared":
				cp.state = "cleared"
			add_child.call_deferred(cp)
	for a in args:
		if a.begins_with("--baron-ad"):
			# Debug: play one of Hoardly Inc.'s ads over whatever's showing (--baron-ad=family|small_business|safety|planet|care).
			add_child.call_deferred(BaronAd.new())
	for a in args:
		if a.begins_with("--next="):
			# Debug: as if level N-1 was just won: the van drives up to N, then the Next card.
			var n := a.trim_prefix("--next=").to_int()
			show_next.call_deferred(n - 2, n - 1)
	for a in args:
		if a.begins_with("--ad-picks="):
			# Debug: the next N ads AdPicker would play (each remembered as seen), printed.
			var picks := []
			for k in a.trim_prefix("--ad-picks=").to_int():
				var id := AdPicker.pick(k == 0 and args.has("--gate-first"))
				Progress.saw_ad(id)
				picks.append(id)
			print("AD PICKS: ", " ".join(picks))
	for a in args:
		if a.begins_with("--party="):
			# Debug: a milestone's party, then its brag card, over whatever's showing (--party=100).
			var party := MilestoneParty.new()
			party.job = a.trim_prefix("--party=").to_int()
			party.done.connect(func():
				var mc := MilestoneCard.new()
				mc.job = party.job
				add_child(mc))
			add_child.call_deferred(party)
		elif a.begins_with("--milestone-card="):
			# Debug: just the brag card (--milestone-card=50).
			var mc := MilestoneCard.new()
			mc.job = a.trim_prefix("--milestone-card=").to_int()
			add_child.call_deferred(mc)
	for a in args:
		if a.begins_with("--rush-card="):
			# Debug: the card for a detour's rush ("undos" or "hints").
			var rc := RushCard.new()
			rc.kind = a.trim_prefix("--rush-card=")
			rc.secs = float(Progress.RUSH_SECS.get(rc.kind, 120.0))
			add_child.call_deferred(rc)
	for a in args:
		if a.begins_with("--unlock="):
			# Debug: the "you found something" card for this cosmetic.
			var u := UnlockCard.new()
			u.item = a.trim_prefix("--unlock=")
			u.wrapped = not args.has("--unlock-open")
			add_child.call_deferred(u)
	if args.has("--system-info"):
		# Debug: the device lines a feedback report carries, printed.
		print(Feedback.system_info())
	if args.has("--feedback"):
		# Debug: open the feedback card straight away (for screenshots).
		open_feedback.call_deferred()
	if args.has("--notes"):
		# Debug: open the patch notes straight away (for screenshots).
		open_notes.call_deferred()
	if args.has("--options"):
		# Debug: open the options card straight away (for screenshots).
		open_options.call_deferred(screen)
	# Is there a newer build in TestFlight? (Not during self-tests.)
	if not Progress.auto:
		var updates := UpdateCheck.new()
		updates.found.connect(func(_info: Dictionary): _offer_update())
		add_child(updates)


## The options card, over whatever's showing. The game passes itself so it can pause its input meanwhile.
func open_options(from: Node = null) -> OptionsMenu:
	var m := OptionsMenu.new()
	m.feedback_pressed.connect(open_feedback.bind(from))
	# (Once the card has closed: it may have been opened from a job, which the Test track replaces.)
	m.lab_pressed.connect(func(): m.closed.connect(show_lab, CONNECT_ONE_SHOT))
	m.reset_pressed.connect(func():
		Progress.reset()
		LevelStats.wins = 0
		show_title())
	add_child(m)
	if from is Game:
		(from as Game).modal = m
		m.closed.connect(func(): (from as Game).modal = null)
	return m


## Feedback / Bug report: once the options card is gone, a screenshot of what's on screen, then the report.
func open_feedback(from: Node = null) -> void:
	await get_tree().create_timer(0.22).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var card := FeedbackCard.new()
	card.shot = img
	card.where = Feedback.where_of(screen)
	if from is Game:
		(from as Game).modal = card
		card.closed.connect(func(): (from as Game).modal = null)
	add_child(card)
	print("[feedback] opened at %s" % card.where)


## The title's version badge: the update on offer if there is one, else this version's patch notes.
func _on_badge() -> void:
	if UpdateCheck.available():
		open_update()
	else:
		open_notes()


## "A new version is out!", over the title.
func open_update() -> UpdateCard:
	var c := UpdateCard.new()
	c.info = UpdateCheck.latest
	add_child(c)
	return c


## The Big Changes card (ChangesCard): once, for a save that was past the first boss when the helpers changed,
## on the title or the map with nothing else open.
func _offer_changes() -> void:
	if not bool(Progress.changes_note.get("due", false)) or Progress.auto or not (screen is TitleScreen or screen is LevelSelect):
		return
	if screen is TitleScreen and (screen as TitleScreen).quiet:
		return
	for c in get_children():
		if c is PatchNotes or c is OptionsMenu or c is FeedbackCard or c is UpdateCard or c is ChangesCard or c is StudioCard:
			return
	add_child(ChangesCard.new())


## The "New in this build" card: once per build, on the first quiet title after the update. Someone who has
## only just started (no jobs done) never gets it: nothing changed for them.
func _offer_build_notes() -> void:
	if Version.BUILD_NOTES.is_empty() or Progress.seen_build >= Version.BUILD or Progress.auto:
		return
	if Progress.completed.is_empty():
		Progress.see_build(Version.BUILD)
		return
	if not (screen is TitleScreen) or (screen as TitleScreen).quiet:
		return
	for c in get_children():
		# (A StudioCard still here is on its way out: the title stops being quiet as it starts to go.)
		if c is PatchNotes or c is OptionsMenu or c is FeedbackCard or c is UpdateCard or c is ChangesCard:
			return
	var p := PatchNotes.new()
	p.build_only = true
	add_child(p)


## Offers the newer build when the player's on the title with nothing else open: once a launch, and again if
## they come back to the game hours later.
func _offer_update() -> void:
	_offer_changes()
	_offer_build_notes()
	if not UpdateCheck.available() or not (screen is TitleScreen) or (screen as TitleScreen).quiet:
		return
	var build := int(UpdateCheck.latest.get("build", 0))
	var now := Time.get_ticks_msec() / 1000.0
	if build == _offered_build and now - _offered_at < 4 * 3600.0:
		return
	for c in get_children():
		if c is PatchNotes or c is OptionsMenu or c is FeedbackCard or c is UpdateCard:
			return
	_offered_build = build
	_offered_at = now
	open_update()


## What's new: the patch notes (from the title's version badge).
func open_notes() -> PatchNotes:
	var n := PatchNotes.new()
	# While this build has a card of its own, the badge opens that again, with the older notes under it.
	if not Version.BUILD_NOTES.is_empty():
		n.build_only = true
		n.with_history = true
	add_child(n)
	return n


## Portrait (1080 wide, any height) or sideways (1080 tall, any width), and on a phone, lock the screen to it.
func _apply_orientation() -> void:
	var land := Progress.landscape
	var root := get_tree().root
	root.content_scale_size = Vector2i(1920, 1080) if land else Vector2i(1080, 1920)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT if land else Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE if land else DisplayServer.SCREEN_PORTRAIT)
	elif DisplayServer.get_name() != "headless" and not Progress.auto:
		# On a computer, turn the window to match.
		var ws := DisplayServer.window_get_size()
		if (ws.x > ws.y) != land:
			DisplayServer.window_set_size(Vector2i(ws.y, ws.x))
	if land and _host == null:
		_host = PortraitHost.new()
		_host.auto_hide = true      # only there while it holds a menu (a level plays full width)
		add_child(_host)


## Where a menu screen goes: in the portrait column when sideways, else straight in. (The title has its own
## wide layout, so it's straight in too.)
func _put(node: Node) -> void:
	if Progress.landscape and not (node is Game or node is TitleScreen or node is DailyScreen or node is LevelSelect or node is Garage or node is DailyArchive):
		_host.put(node)
	else:
		add_child(node)


## Where a card goes that opens over whatever's showing (a checkpoint, a chest, the gas station). Sideways
## over a screen with a wide layout of its own that's a dimmed column that moves in on the card (and takes
## the taps beside it); otherwise wherever a menu goes.
func _put_card(node: Node) -> void:
	if Progress.landscape and (screen is TitleScreen or screen is DailyScreen or screen is LevelSelect or screen is Garage or screen is DailyArchive):
		PortraitHost.cards(self, 60).add_child(node)
	else:
		_put(node)


func _on_settings() -> void:
	if Progress.landscape != _landscape:
		_landscape = Progress.landscape
		_apply_orientation()
		if not (screen is Game) and _reshow.is_valid():
			_reshow.call()
	if Progress.colorblind != _colorblind:
		_colorblind = Progress.colorblind
		get_tree().root.propagate_call("queue_redraw")
	if Progress.night != _night:
		_night = Progress.night
		Palette.apply(_night)
		UiTheme.refresh()
		RenderingServer.set_default_clear_color(Palette.BG)
		get_tree().root.propagate_call("restyle")
		get_tree().root.propagate_call("queue_redraw")
		if screen is Game:
			(screen as Game).retheme()
		elif _reshow.is_valid():
			_reshow.call()


## Daily reminders are rescheduled whenever the game goes to the background (and at launch, below).
# ---------------------------------------------------------------- frame rate (battery)

## The phone's screen can run at 120 fps; this is a puzzle, so it runs at 60 while things move and drops to
## 30 when nobody's touched it for a moment and nothing's driving or popping up (most of play is thinking).
## That keeps the phone cool and the battery going: half the frames, then half again. A long think (nothing
## touched for DEEP_AFTER seconds) drops to 20: only slow pulses are moving by then, and the first touch brings
## it straight back. (Not on the title: its street keeps time with the theme.)
const FPS_ACTIVE := 60
const FPS_IDLE := 30
const FPS_DEEP := 20
const IDLE_AFTER := 2.0
const DEEP_AFTER := 8.0
var _last_touch := 0.0
var _perf := OS.get_cmdline_user_args().has("--perf")


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_last_touch = Time.get_ticks_msec() / 1000.0


func _pace() -> void:
	if Progress.auto:
		if Engine.time_scale == 1.0:
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--test-speed="):
					# Self-tests: everything that's timed (tweens, timers, the game's clock) runs N times as fast.
					Engine.time_scale = clampf(a.trim_prefix("--test-speed=").to_float(), 1.0, 20.0)
		if Engine.max_fps != 0:
			Engine.max_fps = 0      # self-tests run flat out
		return
	var calm := Time.get_ticks_msec() / 1000.0 - _last_touch > IDLE_AFTER
	if calm and screen is Game:
		var g := screen as Game
		calm = (g.state == Game.State.IDLE or g.state == Game.State.FAILED) and not g._busy_modal()
	elif calm and screen is LevelSelect:
		calm = not (screen as LevelSelect).map.driving()
	# Anything popped up over the screen (the finish card, a present, an ad, a card) gets the full rate.
	if calm:
		for c in get_children():
			if c is CanvasLayer and c.visible and c.layer >= 60 and c.get_child_count() > 0:
				calm = false
				break
		if calm and screen and not (screen is Game):    # (a level's own pop-ups are its modal, above)
			for c in screen.get_children():
				if c is CanvasLayer and c.visible and c.get_child_count() > 0 and not (c is PortraitHost):
					calm = false
					break
	var want := FPS_IDLE if calm else FPS_ACTIVE
	if calm and not (screen is TitleScreen) and Time.get_ticks_msec() / 1000.0 - _last_touch > DEEP_AFTER:
		want = FPS_DEEP
	if Engine.max_fps != want:
		Engine.max_fps = want


func _process(_delta: float) -> void:
	# Debug: "-- --perf" prints, every two seconds, how fast it's running and how much it's drawing a frame.
	if _perf and Engine.get_process_frames() % 120 == 0:
		print("[perf] %d fps (limit %d), %d draw calls, %d triangles" % [int(Performance.get_monitor(Performance.TIME_FPS)), Engine.max_fps,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
	_pace()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android's back gesture (project.godot: quit_on_go_back is off, so it never just closes the game):
		# the same as Escape, which in a job opens its menu. Elsewhere it does nothing for now.
		for pressed in [true, false]:
			var k := InputEventKey.new()
			k.keycode = KEY_ESCAPE
			k.physical_keycode = KEY_ESCAPE
			k.pressed = pressed
			Input.parse_input_event(k)
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Notify.refresh(Progress)
		_let_go_of_touches()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_let_go_of_touches()
		Friends.push_sync()


## Lets go of every finger the game thinks is down. A phone doesn't always tell a game that a touch ended
## when the app's put away in the middle of one (the swipe up to go home starts as a touch on the game), and
## the engine waits for the finger it took for "the mouse" to lift before any other finger counts: with that
## lift lost, the game came back showing the job and took no taps at all until it was closed and opened again.
## So going away and coming back both lift every finger (as cancelled: nothing's pressed by it, and a route
## being drawn is dropped, not driven).
func _let_go_of_touches() -> void:
	for i in 12:
		var t := InputEventScreenTouch.new()
		t.index = i
		t.pressed = false
		t.canceled = true
		t.position = Vector2(-200, -200)
		Input.parse_input_event(t)
	Input.flush_buffered_events()


func show_title() -> void:
	_reshow = show_title
	var t := TitleScreen.new()
	t.setup(levels)
	t.play_pressed.connect(func(): play(maxi(Zones.frontier(levels), 0)))
	t.levels_pressed.connect(show_select)
	t.daily_pressed.connect(show_daily)
	t.garage_pressed.connect(show_garage)
	t.options_pressed.connect(open_options)
	t.notes_pressed.connect(_on_badge)
	t.speedrun_pressed.connect(show_speedrun)
	t.og_pressed.connect(show_og)
	_swap(t)
	_offer_update.call_deferred()


func _title_audible() -> void:
	if screen is TitleScreen:
		(screen as TitleScreen).quiet = false
		_offer_update()


## Opens level `i` (free: gas only pays for extra hints and undos).
func play(i: int) -> void:
	i = clampi(i, 0, levels.size() - 1)
	# Into a zone not played in yet: its checkpoint first (Checkpoint), then the job.
	var n: int = levels[i].number
	if not Zones.level_open(n):
		return              # (not reached yet: the map says why)
	if Checkpoint.due(n):
		if screen is LevelSelect:
			# On the map: the checkpoint, the zone opening, the drive in, then this job's card.
			(screen as LevelSelect).checkpoint(i)
			return
		var cp := Checkpoint.new()
		cp.zone = Zones.of(n)
		_put_card(cp)
		cp.done.connect(_armor_chest_then.bind(n, _start.bind(i, false)))
		return
	_armor_chest_then(n, _start.bind(i, false))


## Off the map (Play on the title, Next on a win): the tire armor's chest all the same, before the first job
## that has it (LevelSelect._armor_chest is the map's own). Then `then`.
func _armor_chest_then(n: int, then: Callable) -> void:
	if n < Progress.ARMOR_FROM or Progress.has_armor() or Progress.auto:
		then.call()
		return
	Progress.grant_armor()
	var card := ChestCard.new()
	card.got = {"armor": true}
	card.title = "FROM THE WHOLE TOWN"
	_put_card(card)
	await card.closed
	var ac := ArmorCard.new()
	_put_card(ac)
	await ac.closed
	then.call()


## Opens level `i` (a retry is already paid for in the game; `paid` just shows the charge).
func _start(i: int, paid := false) -> void:
	i = clampi(i, 0, levels.size() - 1)
	var L: LevelData = levels[i]
	if not solved.has(i):
		solved[i] = Solver.solve(L)
	_reshow = Callable()
	var g := Game.new()
	g.charged = paid
	g.setup(L, i, levels.size(), solved[i])
	g.options_requested.connect(open_options.bind(g))
	g.level_requested.connect(play)
	g.next_requested.connect(show_next)
	g.retry_requested.connect(func(j): _start(j, g.retry_paid))
	g.menu_requested.connect(show_select)
	_swap(g)


## The OG 100: the levels as they were before the level engine redrew them (levels/og.json), an easter egg
## that shows on the title once all of today's levels are beaten. Their keys are taken off the road (keys
## open real detours); their presents stay, for anyone who missed one.
var _og_levels: Array = []
var _og_solved := {}

func og_levels() -> Array:
	if _og_levels.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://levels/og.json"))
		if data is Dictionary:
			var list: Array = data.get("levels", [])
			for i in list.size():
				var d: Dictionary = list[i]
				if d.get("gift", {}).get("item", "") == "key":
					d.erase("gift")
				_og_levels.append(LevelData.from_dict(d, i + 1))
	return _og_levels


func show_og() -> void:
	_reshow = show_og
	var s := OgScreen.new()
	s.setup(og_levels())
	s.level_chosen.connect(_start_og)
	s.back_pressed.connect(show_title)
	_swap(s)


func _start_og(i: int) -> void:
	var list := og_levels()
	if list.is_empty():
		show_title()
		return
	i = clampi(i, 0, list.size() - 1)
	if not _og_solved.has(i):
		_og_solved[i] = Solver.solve(list[i])
	_reshow = Callable()
	var g := Game.new()
	g.og = true
	g.setup(list[i], i, list.size(), _og_solved[i])
	g.options_requested.connect(open_options.bind(g))
	g.level_requested.connect(_start_og)
	g.retry_requested.connect(func(j): _start_og(j))
	g.menu_requested.connect(show_og)
	_swap(g)


## The Test track: prototype jobs for rules being tried (levels/lab.json), from Options > Testers. Played
## like the OG levels: free, and nothing on the real road changes.
var _lab_levels: Array = []
var _lab_kinds: Array = []
var _lab_solved := {}

func lab_levels() -> Array:
	if _lab_levels.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://levels/lab.json"))
		if data is Dictionary:
			var list: Array = data.get("levels", [])
			for i in list.size():
				_lab_levels.append(LevelData.from_dict(list[i], i + 1))
				_lab_kinds.append(str(list[i].get("lab", "")))
	return _lab_levels


func show_lab() -> void:
	_reshow = show_lab
	var s := LabScreen.new()
	s.setup(lab_levels(), _lab_kinds)
	s.level_chosen.connect(_start_lab)
	s.back_pressed.connect(show_title)
	_swap(s)


func _start_lab(i: int) -> void:
	var list := lab_levels()
	if list.is_empty():
		show_title()
		return
	i = clampi(i, 0, list.size() - 1)
	if not _lab_solved.has(i):
		_lab_solved[i] = Solver.solve(list[i])
	_reshow = Callable()
	var g := Game.new()
	g.og = true
	g.lab = true
	g.setup(list[i], i, list.size(), _lab_solved[i])
	g.options_requested.connect(open_options.bind(g))
	g.level_requested.connect(_start_lab)
	g.retry_requested.connect(func(j): _start_lab(j))
	g.menu_requested.connect(show_lab)
	_swap(g)


## Speedrun mode: the course list (locked until level Speedrun.UNLOCK_LEVEL is beaten).
func show_speedrun() -> void:
	_reshow = show_speedrun
	var s := SpeedrunScreen.new()
	s.course_chosen.connect(play_speed)
	s.back_pressed.connect(show_title)
	_swap(s)


func play_speed(id: String) -> void:
	_start_speed(id, 0, 0.0, Vector2i.ZERO)


## Zone `k` of a speedrun course, with `elapsed` already on the clock; `pan` is the way the camera came.
func _start_speed(id: String, k: int, elapsed: float, pan: Vector2i) -> void:
	var d := Speedrun.get_def(id)
	var L := Speedrun.zone_level(id, k)
	if L == null:
		show_speedrun()
		return
	var key := "speed_%s_%d" % [id, k]
	if not solved.has(key):
		solved[key] = Solver.solve(L)
	_reshow = Callable()
	var g := Game.new()
	g.side = d
	g.part = k
	g.pan_from = pan
	g.speed_elapsed = elapsed
	g.options_requested.connect(open_options.bind(g))
	g.setup(L, 0, 1, solved[key])
	g.retry_requested.connect(func(_i): _start_speed(id, 0, 0.0, Vector2i.ZERO))
	g.menu_requested.connect(show_speedrun)
	g.part_finished.connect(func(dir: Vector2i): _start_speed(id, k + 1, elapsed + g.play_time, dir))
	_swap(g)


## A side road off the map (SideRoads): free to play and to retry; back to the map after.
func play_side(id: String) -> void:
	_start_side(id)


## A mega route picks up at the part it was left on; `pan` is the way the last part's exit led (the camera
## pans on that way).
func _start_side(id: String, pan := Vector2i.ZERO) -> void:
	var d := SideRoads.get_def(id)
	var mega := SideRoads.is_mega(d)
	var k := Progress.mega_part(id) if mega else 0
	var L := SideRoads.part_level(id, k) if mega else SideRoads.level(id)
	if L == null:
		show_select()
		return
	var key := "side_%s_%d" % [id, k]
	if not solved.has(key):
		solved[key] = Solver.solve(L)
	_reshow = Callable()
	var g := Game.new()
	g.side = d
	g.part = k
	g.pan_from = pan
	g.options_requested.connect(open_options.bind(g))
	g.setup(L, 0, 1, solved[key])
	g.retry_requested.connect(func(_i): _start_side(id))
	g.menu_requested.connect(show_select)
	g.part_finished.connect(func(dir: Vector2i): _start_side(id, dir))
	_swap(g)


## Today's puzzle (or day `day`'s, from the archive). A try left in hand carries on where it stopped;
## otherwise this start counts as an attempt. A past day is played late: never in the streak (Daily.late).
func play_daily(day := -1) -> void:
	if day < 0:
		day = Daily.today()
	var live := Progress.daily_live(day)
	if not live.is_empty() and not Progress.daily_record(day).get("done", false):
		# A try was left in hand (the game left, or the app closed): it carries on, and no try's spent.
		Progress.daily_resume(day, day < Daily.today())
		_start_daily(false, day, false, live)
		return
	if not Progress.daily_attempt(day, day < Daily.today()):
		show_daily(day)            # (every try spent: nothing to start)
		return
	if int(Progress.daily_record(day).get("attempts", 0)) == 1:
		DailyResults.send(day)     # (the day's first try: "open", so the streak's known to have been kept)
	_start_daily(false, day)


## A daily every try was spent on, again as practice ("See the solve": free hints and calls, nothing kept).
func play_daily_practice(day := -1) -> void:
	_start_daily(false, day, true)


func _start_daily(paid := false, day := -1, practice := false, resume := {}) -> void:
	if day < 0:
		day = Daily.today()
	var L := Daily.puzzle_for(day)
	var key := "daily%d" % L.number
	if not solved.has(key):
		solved[key] = Solver.solve(L)
	_reshow = Callable()
	var g := Game.new()
	g.daily_day = day
	g.practice = practice
	g.resume = resume
	g.world = Progress.fire_world(day)
	g.charged = paid
	g.options_requested.connect(open_options.bind(g))
	g.setup(L, 0, 1, solved[key])
	g.retry_requested.connect(func(_i): _start_daily(g.retry_paid, day, practice))
	g.practice_requested.connect(play_daily_practice.bind(day))
	g.daily_menu_requested.connect(show_daily.bind(day))
	g.work_requested.connect(show_work)
	g.menu_requested.connect(show_daily.bind(day))
	_swap(g)


# ---------------------------------------------------------------- watching a friend's daily

var _watch: RunWatch
## What to do when a watch ends (its card, or back where it was opened from).
var _watch_done := Callable()

## Play a friend's day back (RunWatch). `info` is what the server sent for it (Friends.run); `done` is
## called with true when it's played out (their card's due) or false when it was left by the back ribbon.
func watch_friend(day: int, info: Dictionary, done: Callable) -> void:
	_end_watch()
	_reshow = Callable()
	_watch_done = done
	_watch = RunWatch.new()
	_watch.main = self
	_watch.day = day
	_watch.info = info
	_watch.finished.connect(func():
		var cb := _watch_done
		_watch_done = Callable()
		if cb.is_valid():
			cb.call(true))
	_watch.left.connect(func():
		var cb := _watch_done
		_end_watch()
		if cb.is_valid():
			cb.call(false))
	add_child(_watch)


## Watch the run a friends card asked for, then come back to the daily's screen with that friend's card up
## again (the place to say something about what was just watched).
func watch_from_friends(day: int, info: Dictionary) -> void:
	var code := str(info.get("code", ""))
	watch_friend(day, info, func(played: bool):
		if played:
			# (A beat on the finished board first.)
			var w := _watch
			await get_tree().create_timer(1.6).timeout
			if w == null or not is_instance_valid(w) or w != _watch:
				return
		_end_watch()
		show_daily(day if day < Daily.today() else -1)
		if screen is DailyScreen:
			(screen as DailyScreen).open_friends(code))


## The Game for the try a watch is on (RunWatch asks for one per try, as a retry makes one).
func start_watch(w: RunWatch) -> Game:
	var L := Daily.puzzle_for(w.day)
	var key := "daily%d" % L.number
	if not solved.has(key):
		solved[key] = Solver.solve(L)
	var g := Game.new()
	g.daily_day = w.day
	g.practice = true
	g.watch = w
	g.world = FireWorld.clean(w.info.get("world", {}))
	g.options_requested.connect(open_options.bind(g))
	g.setup(L, 0, 1, solved[key])
	_swap(g)
	return g


func _end_watch() -> void:
	_watch_done = Callable()
	if _watch and is_instance_valid(_watch):
		_watch.queue_free()
	_watch = null
	Progress.watching = false
	LevelStats.muted = false


## The daily's screen: today's, or a past day's (from the archive: Back goes to the archive).
func show_daily(day := -1) -> void:
	if not Daily.unlocked():
		show_select()
		return
	if day >= Daily.today():
		day = -1
	_reshow = show_daily.bind(day)
	var d := DailyScreen.new()
	d.day = day
	d.play_pressed.connect(play_daily.bind(day))
	d.practice_pressed.connect(play_daily_practice.bind(day))
	d.back_pressed.connect(show_title if day < 0 else show_archive)
	d.work_pressed.connect(show_work)
	d.archive_pressed.connect(show_archive)
	_swap(d)


## Every past daily (DailyArchive): tap one to see it, or play it if it was missed.
func show_archive() -> void:
	_reshow = show_archive
	var a := DailyArchive.new()
	a.day_pressed.connect(show_daily)
	a.back_pressed.connect(show_daily.bind(-1))
	_swap(a)


## "Get back to work" after the daily: the map, with the card up for the job the van's at.
func show_work() -> void:
	show_select()
	var s := screen as LevelSelect
	if s:
		s.offer.call_deferred(s.map.here)


func show_garage() -> void:
	_reshow = show_garage
	var g := Garage.new()
	g.setup(levels)
	g.back_pressed.connect(show_title)
	_swap(g)


## No gas to start with: the gas station opens over whatever's showing, and a purchase carries on.
func _out_of_gas(then: Callable) -> void:
	Sfx.play("empty")
	if _modal != null and is_instance_valid(_modal):
		return
	var shop := GasShop.new()
	_modal = shop
	_put_card(shop)
	shop.closed.connect(func(bought: bool):
		_modal = null
		if bought:
			then.call())


## After a win: the map, the van driving up to the next stop, then the Next card.
func show_next(from_i: int, to_i: int) -> void:
	# On to the next level if its zone's open (and it isn't beaten and put behind); else wherever's next.
	if to_i >= levels.size() or not Zones.level_open(levels[to_i].number) or (Progress.is_complete(levels[to_i].number) and from_i + 1 == to_i and Zones.frontier(levels) > to_i):
		to_i = Zones.frontier(levels)
	if to_i < 0 or not Zones.level_open(levels[to_i].number):
		show_select()
		return
	show_select()
	(screen as LevelSelect).advance(from_i, to_i)


func show_select() -> void:
	_reshow = show_select
	var s := LevelSelect.new()
	s.setup(levels)
	s.level_chosen.connect(play)
	s.side_chosen.connect(play_side)
	s.daily_pressed.connect(show_daily)
	s.garage_pressed.connect(show_garage)
	s.title_pressed.connect(show_title)
	s.options_pressed.connect(open_options)
	_swap(s)


## The tune for a screen (Music): the map's everywhere but in a puzzle; in one, the tune for its kind. A job
## goes by its flavour (what kind of puzzle the level engine made it), a detour by its twist.
const TWIST_MUSIC := {"fuel": "fuel", "melt": "melt", "one_shot": "nobrakes", "fog": "fog", "mega": "mega", "boss": "boss"}

func _music_for(s: Node) -> String:
	if not (s is Game):
		return "sunrise"
	var g := s as Game
	var track := ""
	if g._speedrun():
		track = "speedrun"
	elif not g.side.is_empty():
		track = TWIST_MUSIC.get(g._twist(), "")
	elif g.daily_day >= 0:
		track = "daily"
	elif g._boss_level() and g.level.flavor != "hoard":
		track = "boss"              # (his warehouse jobs at the very end have their own, bigger tune)
	elif g.level != null:
		track = g.level.flavor
	return track if Music.has(track) else "sunrise"


func _swap(next: Node) -> void:
	if _watch and not (next is Game and (next as Game).watch == _watch):
		_end_watch()             # (any other screen: the watch is over)
	if screen:
		screen.process_mode = Node.PROCESS_MODE_DISABLED
		screen.queue_free()
		if not Progress.auto:
			# (In the backdrop's colours as they are now: night mode's, not the day's it started with.)
			# (Half-strength: a full sheet of cream between a dark card and the next screen read as a flash.)
			_cover.color = Color(Backdrop.TOP.lerp(Backdrop.BOTTOM, 0.5), 0.5)
			create_tween().tween_property(_cover, "color:a", 0.0, 0.3)
	screen = next
	_put(next)
	# The title has its own theme; everywhere else gets the background music: its own for each kind of puzzle.
	if next is TitleScreen:
		Music.stop()
	else:
		Music.play(_music_for(next))
	# A breadcrumb for bug reports (the log rides along with them).
	print("[screen] %s" % Feedback.where_of(next))
