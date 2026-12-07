class_name AdDirector
extends Node2D
## Directs one demo ad over the real game: drives the van, fakes a hand, and draws the ad's captions, stamps,
## coins and the end card. Two cuts of about 30 seconds (-- --ad=fun|bait):
##   fun  - the legit one. Level 4: every package has someone waiting; only the top of the stack can go
##          out (it hops from the stack onto the van, again each time a new one comes up); a finger draws
##          the loop and the van delivers all three. "Seems simple enough..." dissolves to level 45,
##          "...until it isn't.": a missed turn leaves it stuck, going back crashes into its own wreckage,
##          it rewinds, and then the one perfect route goes down in violet fire. The finish dissolves to
##          the end card over the road-trip map. Scenes change by soft dissolves; captions fade.
##   bait - an affectionate parody of ragebait game ads, with a reaction face in the corner. Level 17:
##          "99% FAIL THIS LEVEL!", then the same two intro beats as the legit ad. The NOOB starts well
##          (three deliveries, "YESSS!", IQ up), stops at a fork to think, turns into its own wreckage
##          ("AWW MAN!", red X, sad trombone, IQ 2). The PRO (sunglasses) rewinds it and solves the lot,
##          fast, in fire and coins: "PSHAW. TOO EASY." Then level 45 loads: "WHAAATTT?!" and
##          "CAN YOU DO IT?".
## Beats are timed in frames (30 fps); the video ends `_end_hold` seconds after the end card starts.

signal finished

var FPS := 30.0                 # (the pitch reels render at 60: -- --fps=60)
const INK := Color(0.1, 0.07, 0.16)
const YELLOW := Color("ffe14d")
const RED := Color("ff2e3e")
const CREAM := Color("f3ead9")
const MUSIC_LEN := 37.0
const HARD_STOP := 40.0
const DEMO_STOP := 120.0         # the pitch reel and the screenshot pass are longer

var main: Node
var cut := "fun"
var g: Game

var _frame := 0
var _t := 0.0
var _font: Font
var _captions: Array = []        # {text, t0, t1}
var _hearts_t0 := -1.0
var _hand := {"on": false, "p": Vector2.ZERO, "press": 0.0, "a": 0.0}
var _coins: Array = []
var _floats: Array = []          # {text, p, t0, col}
var _shake := 0.0
var _stamp_t0 := -1.0            # red X + FAIL
var _bait_head_t0 := -1.0
var _end_t0 := -1.0
var _end_van: Van
var _end_fire: AnimeFire
var _fire_last := Vector2.INF
var _tap_t0 := -1.0
var _music: AudioStreamPlayer
var _music_db := -9.0
var _duck := 0.0
var _stop_t := -1.0              # when the video ends (set when the end card starts)
var _end_hold := 2.9             # seconds of end card
var _iq_on := false
var _iq := 100.0
var _iq_target := 100.0
var _iq_y := 1590.0
var _cap_px := 64                # caption text size
var _cap_at := Vector2.INF       # where captions sit (default: just under the board)
var _veil := 0.0                 # 0..1: a sheet of `_veil_col` over everything (scene dissolves)
var _veil_col := CREAM
var _end_map := false            # fun: the end card sits over the road-trip map
var _cam := {}                   # bait: the reaction face {face, name, col, at, r, t0, say, say_t0, say_at, say_px, say_w}
var _alarm := false              # bait: flashing red frame
var _counter_t0 := -1.0          # bait: the fake "LEVEL 9,999" counter spins up from here
var _watch_stack := false        # fly each new top package from the stack to the van
var _stack_n := -1
var _flyers: Array = []          # {col, from, size, t0, dur, landed}
var _rings: Array = []           # {t0, col}: a ring on the van as a flyer lands
var _top_ring_t0 := -1.0         # pulsing ring round the stack's top package
var _marks: Array = []           # {h, glyph, col, t0, life}: little bubbles over houses ("?" or "x")
var _think := {}                 # {t0, at}: the thinking face
var _choice := {}                # {t0, left, right}: flashing "this way or that?" arrows


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ad="):
			cut = a.trim_prefix("--ad=")
		if a.begins_with("--fps="):
			FPS = float(a.trim_prefix("--fps="))
	_font = _fredoka()
	# The game is already up (Main started it before this node was added): take hold of it now, so the
	# very first frame (the thumbnail) is already dressed for the ad.
	if main and main.get("screen") is Game:
		g = main.screen
	_music = AudioStreamPlayer.new()
	if _is_demo():
		# One calm track under the whole reel (the game's own, "sunrise"; its per-job music would change with
		# every cut), picked up where its second layer comes in. The game's sounds sit under it, on a bus of
		# their own so they can be hushed while a job is wound forward behind a card.
		Progress.music = false
		Progress.settings_changed.emit()
		_music.stream = load("res://audio/sunrise.wav")
		_music_db = -7.0
		if _is_tk():
			# (A livelier track of the game's own per ad; they're all on sunrise's grid, so the beat maths holds.)
			var track := str(TK_MUSIC.get(cut, "gauntlet"))
			_music.stream = load("res://audio/theme.wav" if track == "theme" else "res://audio/music/%s.wav" % track)
			_music_db = -2.0 if track != "theme" else -6.0
			if track == "theme":
				_bar = 60.0 / 132.0 * 4.0          # (the title theme is quicker: 132 BPM)
		AudioServer.add_bus()
		var bus := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, "ReelSfx")
		AudioServer.set_bus_send(bus, "Master")
		AudioServer.set_bus_volume_db(bus, -5.0)
		for pl in Sfx.get_children():
			if pl is AudioStreamPlayer:
				pl.bus = "ReelSfx"
	else:
		_music.stream = AdMusic.fun(MUSIC_LEN) if cut == "fun" else AdMusic.bait(MUSIC_LEN)
		_music_db = -9.0 if cut == "fun" else -8.0
	_music.volume_db = _music_db
	add_child(_music)
	if cut == "shots":
		shots_only = true
		_run_shots()
	elif _is_tk():
		# Nothing's filmed until the first shot is set up (the film's first frame is its hook).
		_music.play(MUSIC_FROM * _bar)
		_roll(false)
		_run_tk()
	elif _is_demo():
		_music.play(MUSIC_FROM * PBAR)
		_run_reel(cut == "preview")
	elif cut == "fun":
		_music.play()
		_run_fun()
	else:
		_music.play()
		_run_bait()


func _process(_delta: float) -> void:
	_frame += 1
	if not rolling:
		_skipped += 1
	_t = (_frame - _skipped) / FPS          # (the film's clock: it stands still while nothing's being filmed)
	if g == null and main and main.get("screen") is Game:
		g = main.screen
	_shake = maxf(0.0, _shake - 1.0 / FPS * 2.5)
	# Music: ducked under the trombone, faded out over the last half second.
	var fade := clampf((_t - (_stop_t - 0.6)) / 0.6, 0.0, 1.0) if _stop_t > 0.0 else 0.0
	_music.volume_db = _music_db + _duck - 40.0 * fade * fade
	_iq = lerpf(_iq, _iq_target, 0.22)
	if g and is_instance_valid(g):
		if cut != "shots":          # (a screenshot keeps the job's name and line: that's how the game looks)
			g.hint_label.visible = false
			g.title_label.visible = false
		if _is_demo():
			_demo_tick()
		if _watch_stack:
			var n: int = g.stack_view.colors.size()
			if _stack_n >= 0 and n < _stack_n and n > 0 and g.state != Game.State.REWINDING:
				_fly_top(0.34)
			_stack_n = n
	if _wall_t0 >= 0.0:
		_wall_tick()
	if _is_tk():
		_tk_tick()
		_teach_tick()
	for f in _flyers:
		if not f["landed"] and _t >= f["t0"] + f["dur"]:
			f["landed"] = true
			_rings.append({"t0": _t, "col": f["col"]})
			Sfx.play("pop", 1.4, -8.0)
			if g and is_instance_valid(g):
				g.van.nudge()
	_flyers = _flyers.filter(func(f): return not f["landed"])
	_rings = _rings.filter(func(r): return _t - r["t0"] < 0.35)
	_marks = _marks.filter(func(m): return _t - m["t0"] < m["life"])
	if _t > (DEMO_STOP if _is_demo() else HARD_STOP):
		finished.emit()
	var dt := 1.0 / FPS
	for c in _coins:
		c["v"] += Vector2(0, 2600.0) * dt
		c["p"] += c["v"] * dt
		c["spin"] += c["w"] * dt
	_coins = _coins.filter(func(c): return c["p"].y < 2200.0)
	if _end_van and _end_fire:
		var p := _end_van.position
		if _fire_last == Vector2.INF or p.distance_to(_fire_last) > 30.0:
			_fire_last = p
			_end_fire.emit(p)
	queue_redraw()


func _until(t: float) -> void:
	if not rolling:
		# (Off camera the film's clock stands still: count frames instead.)
		var left := int(ceil((t - _t) * FPS))
		while left > 0 and not rolling:
			left -= 1
			await get_tree().process_frame
		return
	while _t < t:
		await get_tree().process_frame


func _when(cond: Callable, limit := 6.0) -> void:
	var left := int(limit * FPS)
	while not cond.call() and left > 0:
		left -= 1
		await get_tree().process_frame


## A caption pill from t0 to t1. By default it sits under the board; `at` puts its centre somewhere else.
func _cap(text: String, t0: float, t1: float, at := Vector2.INF) -> void:
	_captions.append({"text": text, "t0": t0, "t1": t1, "at": at})


## A caption starting now for `dur` seconds; whatever caption is up bows out first, so two never overlap.
func _say(text: String, dur: float, at := Vector2.INF) -> void:
	for c in _captions:
		if c["t0"] <= _t and c["t1"] > _t + 0.22:
			c["t1"] = _t + 0.22
	_cap(text, _t + 0.2, _t + 0.2 + dur, at)


## Fades the veil (a flat sheet over the whole frame) to `a`: scene changes happen behind it.
func _veil_to(a: float, dur: float) -> void:
	var from := _veil
	var t0 := _t
	while _t < t0 + dur:
		_veil = lerpf(from, a, _ease((_t - t0) / dur))
		await get_tree().process_frame
	_veil = a


func _hide_ui() -> void:
	for n in [g.bar, g.mode_button, g.actions, g.hint_label, g.title_label, g.momentum_ctl, g.debug_label]:
		n.visible = false


## The two opening beats both ads share: someone's waiting for every package; only the top of the stack
## can go out (it hops onto the van, and the house it's for perks up). Takes 4.7 s.
func _intro_beats() -> void:
	var t := _t
	_cap("Every package has\nsomeone waiting.", t + 0.15, t + 2.1)
	_hearts_t0 = t + 0.3
	await _until(t + 2.1)
	_hearts_t0 = -1.0
	_cap("Only the top of the\nstack can go out.", t + 2.3, t + 4.85)
	await _until(t + 2.4)
	_top_ring_t0 = _t
	await _until(t + 2.8)
	_fly_top(0.6)
	await _until(t + 3.5)
	g.board.house_nodes[_wanting_house()].hop()
	_mark(_wanting_house(), "heart", 1.1)
	await _until(t + 4.7)
	_top_ring_t0 = -1.0


func _frame_wait() -> void:
	await get_tree().process_frame


## The cartoon hand slides in to point at `at`.
func _hand_in(at: Vector2, dur := 0.3) -> void:
	var from := at + Vector2(170, 250)
	_hand = {"on": true, "p": from, "press": 0.0, "a": 0.0}
	var t0 := _t
	while _t < t0 + dur:
		var k := (_t - t0) / dur
		_hand["a"] = minf(1.0, k * 2.0)
		_hand["p"] = from.lerp(at, _ease(k))
		await get_tree().process_frame
	_hand["a"] = 1.0
	_hand["p"] = at


func _hand_out(dur := 0.22) -> void:
	var t0 := _t
	var from: Vector2 = _hand["p"]
	_hand["press"] = 0.0
	while _t < t0 + dur:
		var k := (_t - t0) / dur
		_hand["a"] = 1.0 - k
		_hand["p"] = from + Vector2(130, 190) * _ease(k)
		await get_tree().process_frame
	_hand["on"] = false


# ---------------------------------------------------------------- the two cuts

## Where the stack's top package is, on screen.
func _stack_top_pos() -> Vector2:
	var sv := g.stack_view
	return sv.get_global_transform_with_canvas() * sv._slot(maxi(sv.boxes.size() - 1, 0))


## The top package hops from the stack onto the van: "this is the one that goes out next".
func _fly_top(dur := 0.5) -> void:
	var sv := g.stack_view
	if sv.colors.is_empty():
		return
	_flyers.append({"col": Palette.pkg(sv.colors.back()), "from": _stack_top_pos(), "size": sv.box, "t0": _t, "dur": dur, "landed": false})
	Sfx.play("whoosh", 1.3, -10.0)


func _house_at(p: Vector2i) -> int:
	for h in g.level.houses.size():
		if g.level.houses[h]["pos"] == p:
			return h
	return 0


## The house that wants the package now on top.
func _wanting_house() -> int:
	var top := Sim.top_color(g.level, g.sim_state)
	for h in g.level.houses.size():
		if g.level.houses[h]["color"] == top and g.sim_state["fills"][h] < g.level.houses[h]["order"]:
			return h
	return 0


func _mark(h: int, glyph: String, life := 1.0) -> void:
	_marks.append({"h": h, "glyph": glyph, "col": Palette.pkg(g.level.houses[h]["color"]), "t0": _t, "life": life})


## The hand (already pressed) drags through `pts` (board space), drawing the route as it goes.
func _drag_along(pts: Array, dur: float) -> void:
	var xf := g.board.get_global_transform_with_canvas()
	var t0 := _t
	while _t < t0 + dur:
		var k := (_t - t0) / dur
		var u := (0.75 * k + 0.25 * _ease(k)) * (pts.size() - 1)
		var i := mini(int(u), pts.size() - 2)
		var p: Vector2 = pts[i].lerp(pts[i + 1], u - i)
		g._drag(p)
		_hand["p"] = xf * p
		await get_tree().process_frame
	g._drag(pts.back())
	_hand["p"] = xf * pts.back()


## The hand comes in, presses on the van, draws `tiles`, holds a beat, lets go and leaves.
func _draw_route(tiles: Array, dur: float, hold := 0.18, exact := true) -> void:
	var b := g.board
	var pts: Array = []
	for p in tiles:
		pts.append(b.center(p))
	await _hand_in(b.get_global_transform_with_canvas() * pts[0], 0.25)
	_hand["press"] = 1.0
	g._press(pts[0])
	await _drag_along(pts, dur)
	if exact and g.seg != tiles:
		push_warning("ad: the drawn route didn't match; forcing it")
		g.seg = tiles.duplicate()
	await _until(_t + hold)
	g._release()
	_hand_out()


func _run_fun() -> void:
	await _when(func(): return g != null)
	_hide_ui()
	_end_hold = 3.5
	_watch_stack = true
	var sol: Array = g.solve_info["shortest"]

	# 1. A small level: the hook, the rule, and one clean route.
	await _intro_beats()
	_say("So draw one route\nto deliver them all.", 2.2)
	var c1_end := _t + 2.45
	await _draw_route(sol, 1.0)
	await _when(func(): return g._fired >= 6, 4.0)
	await _until(maxf(_t, c1_end))
	_say("Seems simple enough...", 3.0)
	await _when(func(): return g.state == Game.State.WON, 6.0)
	await _until(_t + 0.28)
	g.process_mode = Node.PROCESS_MODE_DISABLED       # hold the moment (and skip this level's finish screen)
	await _until(_t + 0.3)
	await _veil_to(1.0, 0.45)

	# 2. ...until it isn't: the big one.
	g = null
	_stack_n = -1
	_captions.clear()
	main._start(44)
	await _when(func(): return g != null and is_instance_valid(g), 2.0)
	_hide_ui()
	Progress.undo_bank = 4
	var b := g.board
	sol = g.solve_info["shortest"]
	await _frame_wait()
	_say("...until it isn't.", 2.0)
	await _veil_to(0.0, 0.55)
	await _until(_t + 1.55)

	# 3. A missed turn: three delivered, then nowhere useful to go.
	_say("Plan carefully, or\nyou'll get stuck...", 3.6)
	var wrong: Array = [Vector2i(7, 10), Vector2i(7, 9), Vector2i(7, 8), Vector2i(7, 7), Vector2i(7, 6), Vector2i(7, 5), Vector2i(7, 4), Vector2i(7, 3)]
	await _draw_route(wrong, 0.8)
	await _when(func(): return g.state == Game.State.IDLE and g.route.size() == wrong.size(), 5.0)
	await _until(_t + 0.35)
	for h in g.level.houses.size():
		if g.sim_state["fills"][h] < g.level.houses[h]["order"]:
			_mark(h, "?", 1.25)
	g.van.shake()
	g.stack_view.flash_remaining()
	Sfx.play("fail", 1.0, -6.0)
	await _until(_t + 1.3)

	# 4. ...or crash: going back for the turn means driving into your own wreckage.
	_say("...or crash.", 2.0)
	await _draw_route([Vector2i(7, 3), Vector2i(7, 4), Vector2i(6, 4)], 0.45, 0.35, false)
	await _when(func(): return g.state == Game.State.FAILED, 3.0)
	await _until(_t + 0.65)

	# 5. Take it back, and find the one perfect route: every turn, bridge and gate, in fire.
	_say("So find the one\nperfect route.", 3.2)
	g.undo()
	await _when(func(): return g.state == Game.State.IDLE, 2.0)
	g.undo()
	await _when(func(): return g.state == Game.State.IDLE, 3.0)
	g.undo_used = false
	Progress.momentum = 9
	b.fire.momentum = 9
	b.wreck.momentum = 9
	await _until(_t + 0.2)
	await _draw_route(sol, 1.8)
	Engine.time_scale = 1.3
	await _when(func(): return g.finish != null, 12.0)
	Engine.time_scale = 1.0
	await _until(_t + 1.7)

	# 6. Dissolve to the end card, over the road-trip map drifting by.
	await _veil_to(1.0, 0.4)
	_watch_stack = false
	g = null
	main.show_select()
	await _frame_wait()
	await _frame_wait()
	var sel: LevelSelect = main.screen
	for ch in sel.get_children():
		if ch != sel.map:
			ch.visible = false
	var map := sel.map
	map.focus(19)
	var s0 := map.scroll
	map.focus(22)
	var s1 := map.scroll
	map.scroll = s0
	_end_map = true
	_start_end()
	_veil_to(0.0, 0.5)
	var tapped := false
	while _t < _stop_t:
		map.set("_vel", 0.0)
		map.scroll = lerpf(s0, s1, (_t - _end_t0) / _end_hold)
		if not tapped and _t >= _end_t0 + 2.3:
			tapped = true
			_tap_t0 = _t
			Sfx.play("click")
		await get_tree().process_frame
	finished.emit()


# ---------------------------------------------------------------- the pitch reels and the screenshot pass
#
# For a submission (Apple Arcade, the App Store): the real game, played by a hand, to one calm track.
#   --ad=pitch    about a minute: how it works on a first job (the top package, a route, both home); a puzzle
#                 whose obvious route delivers four of five and strands the van, backed out of, then solved;
#                 "it gets more complicated" (every piece's tooltip, crowding in); later jobs in later
#                 cosmetics; a late job at full stretch; the name.
#   --ad=preview  the opening and the wall, quicker, and the name: under 30 s.
#   --ad=shots    no reel: stages each screenshot and saves just those frames (ad_root, `shot_name`).
# Every cut lands on the music's beat (_until_cut). Nothing metered is on screen: no gas gauge, no coins, no
# counts on Hint and Call. The words on screen are two to four at a time. design/pitch_shot_list.md says
# which job each moment is, and why. tools/ads/demo.sh renders the lot.

const PBAR := 60.0 / 104.0 * 4.0     # a bar of sunrise.wav (104 BPM)
var _bar := PBAR                     # a bar of whatever's playing
const MUSIC_FROM := 8                # bars in: where its second layer (piano, bass, snaps) arrives

var _shots: Array = []           # {file, caption}
var shots_only := false          # ad_root saves only the frames named by shot_name
var shot_name := ""
var _demo_keep_modal := false    # a card that's part of the picture (the Baron's entrance, a tapped tooltip)
var _card := ""                  # words on the veil (a title card between scenes)


func _is_demo() -> bool:
	return cut == "pitch" or cut == "preview" or cut == "shots" or _is_tk()


func _is_tk() -> bool:
	return cut.begins_with("tk")


## Every frame of a reel: nothing metered on screen, and nothing may pop up that isn't part of it.
func _demo_tick() -> void:
	if g.gas_chip:
		g.gas_chip.visible = false
	if g.coin_chip:
		g.coin_chip.visible = false
	for bt in [g.hint_button, g.radio_button]:
		if bt:
			bt.badge = ""
	_no_tips()
	if _demo_keep_modal or g.modal == null or not is_instance_valid(g.modal):
		return
	if (g.modal is BossIntro and not _is_tk()) or g.modal is FinishScreen:
		return
	g.modal.queue_free()
	g.modal = null


## No passing tip bubbles either (the game queues them as a job opens).
func _no_tips() -> void:
	g._tips.clear()
	if g._tip and is_instance_valid(g._tip):
		g._tip.queue_free()


## Nothing one-off may interrupt: every card's been seen, the jets are had, nobody's asked to rate.
func _demo_setup() -> void:
	Progress.rate_asked = true
	Progress.queue_moved_seen = true
	Progress.symbol_tip_seen = true
	if not Progress.has_jets():
		Progress.grant_jets()
	for k in ["headlights", "gas", "gas2", "gas_hint", "radio", "jets_tip", "key_tip", "line_lesson", "armor"]:
		Progress.seen_new[k] = true


# ---- "it gets more complicated": the game's own explanations, one after another, till they crowd the screen

## The pieces, in the order the road brings them in (Spotlight.KINDS).
const WALL_KINDS := ["multi", "oneway", "bridge", "pickup", "gate", "return", "hub", "ice", "park", "works", "warehouse"]
const WALL_HEAD := "And it gets more\ncomplicated as you go."

var _wall: Array = []            # {pic (the tooltip's own looping picture), name, line, r (where it is now), t0}
var _wall_t0 := -1.0             # when the wall came up (-1: there isn't one)
var _wall_closing := false       # it leaves with the veil
var _wall_area := Rect2(44, 420, 992, 1430)
var _wall_head := true           # the headline over it


func _wall_add(k: String) -> void:
	var pic := Spotlight.SymbolPicture.new()
	pic.kind = Spotlight.PIC_KIND.get(k, k)
	var cname: String = ["red", "blue", "green", "yellow", "purple", "orange"][_wall.size() % 6]
	pic.col = Palette.pkg(cname)
	pic.col_name = cname
	pic.count = 2 if k in ["multi", "works"] else (3 if k == "warehouse" else (0 if k == "park" else 1))
	add_child(pic)
	_wall.append({"pic": pic, "name": str(Spotlight.KINDS[k][1]), "line": pic.line(), "r": Rect2(), "t0": _t})
	Sfx.play("pop", 1.0 + 0.05 * _wall.size(), -3.0)


## Where card `i` of `n` belongs: one fills the space, two share it, and so on down to a tight grid.
func _wall_slot(i: int, n: int) -> Rect2:
	var cols := 1 if n <= 2 else (2 if n <= 6 else 3)
	var rows := int(ceil(n / float(cols)))
	var area := _wall_area
	var gap := 22.0
	var cw := (area.size.x - gap * (cols - 1)) / cols
	var ch := minf((area.size.y - gap * (rows - 1)) / rows, 700.0 if cols == 1 else cw * 1.55)
	var y0 := area.position.y + (area.size.y - (rows * ch + (rows - 1) * gap)) / 2.0
	var row := i / cols
	var in_row := mini(cols, n - row * cols)
	var x0 := area.position.x + (area.size.x - (in_row * cw + (in_row - 1) * gap)) / 2.0
	return Rect2(x0 + (i % cols) * (cw + gap), y0 + row * (ch + gap), cw, ch)


func _wall_tick() -> void:
	var k := 1.0 - exp(-13.0 / FPS)
	var a := 1.0 if not _wall_closing else _veil
	for i in _wall.size():
		var c: Dictionary = _wall[i]
		var to := _wall_slot(i, _wall.size())
		var r: Rect2 = c["r"]
		if r.size == Vector2.ZERO:
			r = Rect2(to.get_center() - to.size * 0.3, to.size * 0.6)          # (it pops in from the middle of its place)
		c["r"] = Rect2(r.position.lerp(to.position, k), r.size.lerp(to.size, k))
		var pr := _wall_pic(c["r"])
		var pic: Control = c["pic"]
		pic.position = pr.position
		pic.size = pr.size
		pic.modulate.a = a * clampf((_t - float(c["t0"])) / 0.15, 0.0, 1.0)
	if _wall_closing and _veil <= 0.001:
		for c in _wall:
			c["pic"].queue_free()
		_wall.clear()
		_wall_t0 = -1.0
		_wall_closing = false


## A card's picture: on the left when the card's wide, on top when it's tall.
func _wall_pic(r: Rect2) -> Rect2:
	var pad := r.size.x * 0.045
	if r.size.x > r.size.y * 1.25:
		var side := minf(r.size.y - 2.0 * pad, r.size.x * 0.42)
		return Rect2(r.position + Vector2(pad, (r.size.y - side) / 2.0), Vector2(side, side))
	var s2 := minf(r.size.x - 2.0 * pad, r.size.y * 0.6)
	return Rect2(r.position + Vector2((r.size.x - s2) / 2.0, pad), Vector2(s2, s2))


func _draw_wall() -> void:
	var a := 1.0 if not _wall_closing else _veil
	var t := _t - _wall_t0
	var lines := WALL_HEAD.split("\n") if _wall_head else PackedStringArray()
	for i in lines.size():
		_center_text(lines[i], Vector2(540, 190 + i * 96 + 18.0 * (1.0 - _ease(t / 0.4))), 76, Color(Palette.TEXT, a * clampf(t / 0.35, 0.0, 1.0)))
	for c in _wall:
		var r: Rect2 = c["r"]
		var ca := a * clampf((_t - float(c["t0"])) / 0.15, 0.0, 1.0)
		DrawUtil.rrect(self, Rect2(r.position + Vector2(0, 8), r.size), Color(0.23, 0.2, 0.27, 0.16 * ca), 34)
		DrawUtil.rrect(self, r, Color(Palette.BUBBLE, 0.98 * ca), 34)          # (white by day, slate at night)
		var pr := _wall_pic(r)
		var wide := r.size.x > r.size.y * 1.25
		var tx := (pr.end.x + r.size.x * 0.04) if wide else (r.position.x + r.size.x * 0.06)
		var tw := (r.end.x - tx - r.size.x * 0.04) if wide else r.size.x * 0.88
		var name_px := int(clampf(r.size.x * (0.07 if wide else 0.095), 28.0, 70.0))
		var name_w := _font.get_string_size(str(c["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, name_px).x
		if name_w > tw:          # (a long name shrinks to fit its card)
			name_px = int(name_px * tw / name_w)
		var line_px := int(clampf(r.size.x * (0.042 if wide else 0.062), 20.0, 44.0))
		var ty := (r.position.y + r.size.y * 0.36) if wide else (pr.end.y + name_px * 1.15)
		draw_string(_font, Vector2(tx, ty), str(c["name"]), HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_CENTER, tw, name_px, Color(Palette.TEXT, ca))
		draw_multiline_string(UiTheme.font(), Vector2(tx, ty + line_px * 1.5), str(c["line"]), HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_CENTER, tw, line_px,
				5, Color(Palette.TEXT, 0.72 * ca))


## The wall: the headline, then a card a beat, quicker and quicker, each one squeezing the rest.
func _reel_wall(fast: bool) -> void:
	_card = ""
	await _veil_to(1.0, 0.25)
	if g and is_instance_valid(g):
		g.process_mode = Node.PROCESS_MODE_DISABLED
	_wall_t0 = _t
	await _until_cut(1.1 if not fast else 0.6)
	# The first card gets long enough to be read, the second nearly, and then they come quicker and quicker.
	var beat := PBAR / 4.0
	var gaps := [4.0, 3.0, 2.0, 1.5, 1.0, 0.75, 0.5, 0.5, 0.4, 0.4, 0.4]
	if fast:
		gaps = [2.2, 1.2, 0.6, 0.4, 0.3, 0.3, 0.3, 0.3, 0.3, 0.3, 0.3]
	for i in WALL_KINDS.size():
		_wall_add(WALL_KINDS[i])
		await _until(_t + beat * float(gaps[mini(i, gaps.size() - 1)]))
	await _until_cut(1.5 if not fast else 0.9)


## What the van's wearing from here on: a ride, a trail, and any looks ({"building": "bld_castle", ...}). Later
## jobs show later finds. ("" and "wreck": the plain van on the torn-up road.)
func _wear(ride := "", wake := "wreck", looks := {}) -> void:
	Progress.ride = ride
	Progress.wake = wake
	for id in [ride, wake]:
		if id != "":
			Progress.owned[id] = true
	var plain := {"package": "pkg_box", "building": "bld_classic", "queue": "q_chute", "road": "road_asphalt", "controls": "ui_classic"}
	for kind in plain:
		var id: String = str(looks.get(kind, plain[kind]))
		Progress.set("look_" + kind, id)
		Progress.owned[id] = true
	Looks.apply(Progress)
	Progress.changed.emit()


## The next beat of the music, at least `hold` seconds from now: every cut lands on the beat.
func _until_cut(hold := 0.0) -> void:
	var beat := _bar / 4.0
	await _until(ceilf((_t + hold) / beat - 0.01) * beat)


func _sfx(on: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("ReelSfx"), not on)


func _tiles_from(start: Vector2i, letters: String) -> Array:
	var out: Array = [start]
	for ch in letters:
		out.append(out.back() + {"U": Vector2i(0, -1), "D": Vector2i(0, 1), "L": Vector2i(-1, 0), "R": Vector2i(1, 0)}[ch])
	return out


## Cuts to job `n` (its number) through a quick dissolve, with the answer's first `pre` tiles already driven
## (wound forward fast and silently behind the veil, or behind `card`'s words). `wear`: what the van has on
## from this job on ([ride, trail, looks], as _wear takes them), changed only once the veil is fully up: the
## job on screen must never be seen swapping its skin.
func _reel_load(n: int, pre := 0, card := "", wear: Array = []) -> void:
	_card = card
	await _veil_to(1.0, 0.2)
	Engine.time_scale = 1.0
	if g and is_instance_valid(g):
		g.process_mode = Node.PROCESS_MODE_DISABLED
	if not wear.is_empty():
		_wear(str(wear[0]), str(wear[1]), wear[2] if wear.size() > 2 else {})
	g = null
	_stack_n = -1
	_captions.clear()
	main._start(n - 1)
	await _when(func(): return g != null and is_instance_valid(g), 2.0)
	await _frame_wait()
	await _frame_wait()
	if pre > 0:
		await _pre_drive(pre)
	if card != "":
		await _until_cut(0.9)
	_card = ""
	if _wall_t0 >= 0.0:
		_wall_closing = true
	_veil_to(0.0, 0.22)


func _pre_drive(upto: int) -> void:
	var sol: Array = g.solve_info["shortest"]
	upto = clampi(upto, 0, sol.size() - 2)
	if upto < 1:
		return
	_sfx(false)
	Engine.time_scale = 14.0
	g.drive_tiles(sol.slice(0, upto + 1))
	await _when(func(): return g.state == Game.State.IDLE and g.route.size() >= upto + 1, 8.0)
	await _until(_t + 0.1)
	Engine.time_scale = 1.0
	_sfx(true)


## The hand draws `tiles` from the van, the van drives them, and the job's won: hold on the celebration, then
## the next beat.
func _reel_solve(tiles: Array, draw := 0.8, speed := 1.4, hold := 0.75) -> void:
	Engine.time_scale = speed
	await _draw_route(tiles, draw)
	await _when(func(): return g.state == Game.State.WON, 20.0)
	Engine.time_scale = 1.0
	await _until(_t + hold)
	g.process_mode = Node.PROCESS_MODE_DISABLED          # (hold the celebration: the finish screen isn't part of the reel)
	await _until_cut()


# ---- deciding: the van stops at a junction, and the ways on flash in turn

var _fork := {}                  # {t0, at (screen), dirs, len}


## Which ways the van could go from where it stands (the rules' own answer).
func _ways() -> Array:
	var out: Array = []
	for d in LevelData.DIRS:
		if Sim.can_extend(g.level, g.route, g.route.back() + d, g.sim_state):
			out.append(d)
	return out


## The van's at a junction: this way, or that? The ways on flash in turn for `dur` seconds. (Nothing, where
## there's only one way.)
func _decide(dur := 1.25) -> void:
	var dirs := _ways()
	if dirs.size() < 2 or g.state != Game.State.IDLE:
		return
	var xf := g.board.get_global_transform_with_canvas()
	_fork = {"t0": _t, "at": xf * g.van.position, "dirs": dirs, "len": g.board.tile * xf.get_scale().x}
	await _until(_t + dur)
	_fork = {}


func _draw_fork() -> void:
	var n: int = _fork["dirs"].size()
	var lit := int((_t - float(_fork["t0"])) / 0.3) % n
	for i in n:
		var d := Vector2(_fork["dirs"][i])
		var reach: float = float(_fork["len"]) * (1.28 + (0.07 * sin(_t * 16.0) if i == lit else 0.0))
		if i == lit:
			_arrow(_fork["at"] + d * reach, d, 0.62, false)
		else:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var tip: Vector2 = _fork["at"] + d * reach
			var side := Vector2(-d.y, d.x)
			draw_colored_polygon(PackedVector2Array([tip, tip - d * 58.0 + side * 49.0, tip - d * 58.0 - side * 49.0]), Color(INK, 0.22))


## The hand draws `tiles` (from the van) a stretch at a time, stopping to decide at each index in `stops`
## (where the van waits and the ways on flash), and the van drives each stretch before the next is drawn.
func _reel_drive(tiles: Array, stops: Array, speed := 1.0, per_tile := 0.13) -> void:
	var cuts: Array = stops.duplicate()
	cuts.sort()
	cuts.append(tiles.size() - 1)
	var from := 0
	for k in cuts:
		if k == 0 and from == 0:
			await _decide()
			continue
		if k <= from:
			continue
		var seg := tiles.slice(from, k + 1)
		var want: int = g.route.size() + seg.size() - 1
		Engine.time_scale = speed
		await _draw_route(seg, maxf(0.5, per_tile * seg.size()) / speed)
		await _when(func(): return g.state == Game.State.WON or g.state == Game.State.FAILED or (g.state == Game.State.IDLE and g.route.size() >= want), 14.0)
		Engine.time_scale = 1.0
		if k < tiles.size() - 1:
			await _until(_t + 0.15)
			await _decide()
		from = k


## The win, held: the celebration for `hold` seconds, then the next beat.
func _reel_won(hold := 0.9) -> void:
	await _when(func(): return g.state == Game.State.WON, 6.0)
	await _until(_t + hold)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	await _until_cut()


## The junctions along `tiles` (driven from where the van is now): the indices where there'd be a choice.
func _junctions(tiles: Array) -> Array:
	var out: Array = []
	var r: Array = g.route.duplicate()
	var st := Sim.copy_state(g.sim_state)
	for i in tiles.size() - 1:
		var ways := 0
		for d in LevelData.DIRS:
			if Sim.can_extend(g.level, r, r.back() + d, st):
				ways += 1
		if ways >= 2 and i > 0:
			out.append(i)
		Sim.arrive(g.level, st, tiles[i + 1], r)
		r.append(tiles[i + 1])
	return out


## "This one goes out next": a ring round the top package, its hop over to the van, and the house it's for
## perks up. About 2.2 s.
func _show_top() -> void:
	_top_ring_t0 = _t
	await _until(_t + 0.55)
	_fly_top(0.6)
	await _until(_t + 0.75)
	var h := _wanting_house()
	g.board.house_nodes[h].hop()
	_mark(h, "heart", 1.2)
	await _until(_t + 0.9)
	_top_ring_t0 = -1.0


func _rest(sol: Array) -> Array:
	return sol.slice(g.route.size() - 1)


func _run_reel(short: bool) -> void:
	await _when(func(): return g != null)
	_demo_setup()
	_cap_px = 60
	_end_hold = 2.5 * PBAR if not short else 1.25 * PBAR
	_cap_at = Vector2(540, (g.board.get_global_transform_with_canvas() * Vector2.ZERO).y - 215.0)
	_veil = 1.0
	_veil_to(0.0, 0.3)

	# 1. How it works, on a first job (the run starts on job 4): the package on top is the one that goes
	# out, to the house of its colour; then a route, drawn slowly, and both packages home.
	var sp := 1.0 if not short else 1.6
	Progress.stack_side = "top"          # (the line of packages stays along the top, job after job)
	_watch_stack = true
	var sol: Array = g.solve_info["shortest"]
	await _until(0.45)
	_say("Top package first.", 2.5)
	await _show_top()
	_say("Draw the route.", 2.6)
	await _reel_solve(sol, 1.5 / sp, 0.9 * sp, 0.9)

	# 2. A puzzle, thought through with whoever's watching. The obvious route looks right at every turn: the
	# top package's house is straight ahead, so are the next two, and at the bottom the next house is just
	# to the left. Four of five delivered; then it loops back for the last and meets its own torn-up road
	# (the red X), nowhere left to go. Back it out, and the route that goes the long way round first.
	# (Not a turn right into the corner at the bottom: Steven, 19 Nov, "it seems he should have just turned
	# left". Every step of the wrong route has to be one the viewer would take.)
	await _reel_load(8)
	_stack_n = -1
	await _until(_t + 0.5)
	await _show_top()
	# (It stops to choose at the start, at the bottom, and where it turns back: each time the way it takes
	# is the one that looks right.)
	var wrong := _tiles_from(g.level.start, "DDDDLLUUR")
	await _reel_drive(wrong, [0, 4, 8] if not short else [4], 0.9 * sp)
	Engine.time_scale = 1.0
	await _until(_t + 0.2)
	for h in g.level.houses.size():
		if g.sim_state["fills"][h] < g.level.houses[h]["order"]:
			_mark(h, "?", 2.4 if not short else 1.6)
	g.van.shake()
	g.stack_view.flash_remaining()
	var ahead: Vector2i = wrong.back() + (wrong.back() - wrong[wrong.size() - 2])
	g.board.show_block(wrong.back(), ahead)          # (the game's own red X: the way on is road it already drove)
	_say("One left. No road.", 2.6 if not short else 1.6)
	await _until(_t + (2.3 if not short else 1.2))
	g.board.clear_block()
	# Back it out: the hand on Undo, and the road comes back.
	_watch_stack = false
	await _hand_in(g.undo_button.get_global_rect().get_center(), 0.25)
	Engine.time_scale = 2.0
	for u in 8:
		if g.route.size() <= 1 or not g.can_undo():
			break
		_hand["press"] = 1.0
		g.undo()
		await _until(_t + 0.08)
		_hand["press"] = 0.0
		await _when(func(): return g.state == Game.State.IDLE, 4.0)
	Engine.time_scale = 1.0
	await _hand_out()
	_stack_n = -1
	_watch_stack = true
	_say("Plan the whole route.", 3.2)
	await _until(_t + 0.45)
	sol = g.solve_info["shortest"]
	await _reel_drive(sol, [0] if not short else [], 0.9 * sp, 0.15)
	await _reel_won(1.1)
	_watch_stack = false

	# 3. "And it gets more complicated as you go": every piece's own explanation, crowding in.
	await _reel_wall(short)

	if not short:
		# 4. Two jobs from later on, wearing what's been found by then. A big one first, on a hot streak (its
		# first tiles wound forward while the wall is still up), with a stop to choose half-way.
		Progress.momentum = 9
		await _reel_load(94, 9, "", ["rocket_van", "lava", {"building": "bld_castle", "queue": "q_conveyor"}])
		await _until(_t + 0.5)
		var rest := _rest(g.solve_info["shortest"])
		var forks := _junctions(rest)
		var mid: Array = []
		for k in forks:
			if mid.is_empty() or absi(k - rest.size() / 2) < absi(int(mid[0]) - rest.size() / 2):
				mid = [k]
		await _reel_drive(rest, mid, 1.1, 0.07)
		await _reel_won(1.0)

		# 5. ...and a small, clever one: the red package has to stay aboard to open the gate, so the two streets
		# that look like the way are both wrong. It stops to choose at each.
		Progress.momentum = 4
		await _reel_load(87, 0, "", ["zero", "meteors", {"road": "road_cobbles"}])
		await _until(_t + 0.5)
		sol = g.solve_info["shortest"]
		await _reel_drive(sol, [2, 4, 11], 1.0, 0.14)
		await _reel_won(1.1)

	# 6. The road map, and the name. (As it stands a third of the way along: the road beyond still to come.)
	await _veil_to(1.0, 0.25)
	_wear()
	for n in range(30, 400):
		Progress.completed.erase(n)
	g = null
	main.show_select()
	await _frame_wait()
	await _frame_wait()
	var sel: LevelSelect = main.screen
	for ch in sel.get_children():
		if ch != sel.map:
			ch.visible = false
	var map := sel.map
	map.focus(20)
	var s0 := map.scroll
	map.focus(27)
	var s1 := map.scroll
	map.scroll = s0
	_veil_to(0.0, 0.3)
	_end_map = true
	_start_end()
	var t0 := _t
	while _t < _stop_t:
		map.set("_vel", 0.0)
		map.scroll = lerpf(s0, s1, (_t - t0) / _end_hold)
		await get_tree().process_frame
	finished.emit()


func _draw_demo_end() -> void:
	var t := _t - _end_t0
	draw_rect(Rect2(0, 0, 1080, 1920), Color(CREAM, 0.84 * clampf(t / 0.5, 0.0, 1.0)))
	var cols := ["red", "yellow", "blue"]
	for i in 3:
		var pk := _pop((t - 0.35 - i * 0.12) / 0.4)
		if pk > 0.01:
			var hop := absf(sin(t * 4.0 + i * 1.1)) * 22.0
			DrawUtil.package(self, Vector2(400 + i * 140, 700 - hop), 110.0 * pk, Palette.pkg(cols[i]))
	_titled("Last Mile", Vector2(540, 930), 200, Color(Palette.TEXT, clampf((t - 0.2) / 0.5, 0.0, 1.0)), 1.0)
	_center_text("A puzzle game by Steven Hester", Vector2(540, 1112), 46, Color(Palette.TEXT, 0.7 * clampf((t - 0.8) / 0.4, 0.0, 1.0)))


# ---- the screenshot pass

## Saves this frame as `file`.png (ad_root does the saving, once it's drawn) and notes its caption.
func _snap(file: String, caption: String) -> void:
	_shots.append({"file": file, "caption": caption})
	shot_name = file
	await _frame_wait()
	await _frame_wait()


func _shots_load(n: int, present := false) -> void:
	Engine.time_scale = 1.0
	if present:          # (this job's present is still out there, whatever the garage holds)
		Progress.owned.erase(str(main.levels[n - 1].gift_item))
	if g and is_instance_valid(g):
		g.process_mode = Node.PROCESS_MODE_DISABLED
	g = null
	main._start(n - 1)
	await _when(func(): return g != null and is_instance_valid(g), 2.0)
	await _until(_t + 0.5)


## Drives the answer's first `upto` tiles (fast), then lets everything settle.
func _shots_drive(upto: int) -> void:
	await _pre_drive(upto)
	await _until(_t + 0.9)


## The finger's route so far, held down: the blue line, not yet let go.
func _shots_plan(tiles: Array) -> void:
	var b := g.board
	g._press(b.center(tiles[0]))
	for k in range(1, tiles.size()):
		for q in 4:
			g._drag(b.center(tiles[k - 1]).lerp(b.center(tiles[k]), (q + 1) / 4.0))
	await _frame_wait()
	await _frame_wait()


## Where on the answer the first tile of this kind is (-1: none).
func _first_on(sol: Array, where: Dictionary) -> int:
	for i in sol.size():
		if where.has(sol[i]):
			return i
	return -1


func _run_shots() -> void:
	await _when(func(): return g != null)
	_demo_setup()
	_demo_keep_modal = true
	Progress.momentum = 0
	var sol: Array

	# The rule: an early job, the whole route planned and the first package on its way.
	await _shots_load(4)
	sol = g.solve_info["shortest"]
	await _shots_plan(sol.slice(0, 8))
	await _until(_t + 0.55)
	await _snap("02_rule", "Draw one route. The top package drops off at the first house of its color.")
	g._release()

	# The road crumbles: part of the way along, pushing back into it.
	await _shots_load(9)
	sol = g.solve_info["shortest"]
	await _shots_drive(5)
	g._press(g.board.center(sol[5]))
	g._drag(g.board.center(sol[4]))
	if g.blocked_at == Game.NOWHERE:
		g._block(sol[4])
	await _until(_t + 0.4)
	await _snap("03_crumbles", "The road crumbles behind you. You can never use the same road twice.")
	g._release()
	g._unblock()

	# Three pieces, each with its own explanation tapped open, before the van has reached it.
	_wear("eazy_van")
	await _shots_load(21)
	sol = g.solve_info["shortest"]
	var stop := 0
	for i in sol.size():
		if g.level.adjacent_shops.has(sol[i]):
			stop = i
			break
	await _shots_drive(maxi(stop - 2, 1))
	g._explain(g.level.shops[0].pos)
	await _until(_t + 0.7)
	await _snap("04_pickup", "Pick-ups load a package on top of the stack. Tap anything to see what it does.")
	_wear("dreamsicle", "river", {"package": "pkg_hatbox"})
	await _shots_load(34)
	sol = g.solve_info["shortest"]
	stop = _first_on(sol, g.level.hubs)
	await _shots_drive(maxi(stop - 2, 1))
	g._explain(sol[stop])
	await _until(_t + 0.7)
	await _snap("05_spinner", "Spinners swap your top two packages.")
	_wear("ice_cream", "wreck", {"building": "bld_gingerbread"})
	await _shots_load(42)
	sol = g.solve_info["shortest"]
	stop = _first_on(sol, g.level.ice)
	await _shots_drive(maxi(stop - 2, 1))
	g._explain(sol[stop])
	await _until(_t + 0.7)
	await _snap("06_ice", "On ice, you slide straight across.")

	# A present on the road.
	_wear()
	await _shots_load(12, true)
	sol = g.solve_info["shortest"]
	await _shots_drive(2)
	g._explain(g.level.gift)
	await _until(_t + 0.7)
	await _snap("07_present", "Presents wait off the obvious route: new rides and paint jobs.")

	# The hero: a mind-melter, one move from done, on a hot streak.
	_wear("monster_truck")
	Progress.momentum = 9
	await _shots_load(23, true)
	sol = g.solve_info["shortest"]
	await _shots_drive(sol.size() - 5)
	await _shots_plan(_rest(sol))
	await _snap("01_hero", "Plan the whole delivery before the road runs out.")
	g._release()

	# A late job, most of the way through, in the best of the garage.
	_wear("rocket_van", "lava", {"building": "bld_castle", "queue": "q_conveyor", "package": "pkg_crate"})
	await _shots_load(97)
	sol = g.solve_info["shortest"]
	await _shots_drive(int(sol.size() * 0.72))
	await _snap("09_late", "100 jobs, from one-minute warm-ups to 25-package monsters.")

	# The Baron: his entrance, then his job beaten.
	_wear("shark", "river")
	Progress.completed.erase(16)
	await _shots_load(16)
	await _when(func(): return g.modal is BossIntro, 2.0)
	await _until(_t + 3.4)
	await _snap("08_baron", "The villain: Baron Von Bottomline, a billionaire who booked you a job he's sure you'll fail.")
	if g.modal is BossIntro:
		g.modal._close()
	await _when(func(): return not g._busy_modal(), 2.0)
	sol = g.solve_info["shortest"]
	Engine.time_scale = 6.0
	g.drive_tiles(sol)
	await _when(func(): return g.finish != null and is_instance_valid(g.finish), 20.0)
	Engine.time_scale = 1.0
	await _until(_t + 3.0)
	await _snap("10_delivered", "Beat him and he takes it badly.")

	# The road map, and the garage.
	for n in range(40, 400):
		Progress.completed.erase(n)
	g = null
	main.show_select()
	await _until(_t + 0.3)
	var sel: LevelSelect = main.screen
	for ch in sel.get_children():
		if ch != sel.map:
			ch.visible = false
	sel.map.focus(33)
	await _until(_t + 1.2)
	await _snap("11_map", "A road trip across 15 zones, with detours, treasure chests and a new puzzle every day.")
	for id in Cosmetics.ITEMS:
		Progress.owned[id] = true
	_wear("zero", "meteors")
	main.show_garage()
	await _until(_t + 1.6)
	await _snap("12_garage", "The garage: rides, paint jobs and road trails you've found along the way.")
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	if out != "":
		_shots.sort_custom(func(x, y): return str(x["file"]) < str(y["file"]))
		var f := FileAccess.open(out + "/shots.json", FileAccess.WRITE)
		f.store_string(JSON.stringify({"shots": _shots}))
		f.close()
	finished.emit()


## The reaction face changes (it pops), and optionally says something (clears what it was saying if not).
func _face(face: String, say := "") -> void:
	_cam["face"] = face
	_cam["t0"] = _t
	_cam["say"] = say
	_cam["say_t0"] = _t


func _run_bait() -> void:
	await _when(func(): return g != null)
	for n in [g.mode_button, g.debug_label]:
		n.visible = false
	Progress.undo_bank = 5
	_end_hold = 3.2
	var b := g.board
	var xf := b.get_global_transform_with_canvas()
	var tile := b.tile
	var sol: Array = g.solve_info["shortest"]
	_iq_y = (xf * Vector2(0, b.size_px().y)).y + 120.0
	_iq_on = true
	_watch_stack = true
	var cam_home := Vector2(935, _iq_y + 250.0)
	_cap_px = 54
	_cap_at = Vector2(515, _iq_y + 190.0)
	_cam = {"face": "🙂", "name": "NOOB", "col": Color("8ea2b6"), "at": cam_home, "r": 118.0, "t0": 0.0,
		"say": "", "say_t0": 0.0, "say_at": cam_home + Vector2(-430, -6), "say_px": 104, "say_w": 540.0}
	_bait_head_t0 = 0.05
	_alarm = true
	_shake = 1.0
	Sfx.play("slam", 1.0, 0.0)
	await _until(1.3)
	_bait_head_t0 = -1.0
	_alarm = false

	# The same opening as the legit ad: what the game is.
	await _intro_beats()

	# The NOOB starts well: round the corner, three deliveries in a row.
	var first: Array = sol.slice(0, 8)
	await _draw_route(first, 0.8)
	await _when(func(): return g._fired >= 5, 4.0)
	_face("😄")
	_iq_target = 124.0
	await _when(func(): return g.state == Game.State.IDLE and g.route.size() == first.size(), 5.0)
	_face("🤩", "YESSS!")
	_iq_target = 152.0
	Sfx.play("star", 1.0, 0.0)
	_floats.append({"text": "+52 IQ", "p": Vector2(670, _iq_y - 110.0), "t0": _t, "col": Palette.GOOD.lightened(0.2), "px": 84, "life": 0.9})
	await _until(_t + 1.05)

	# On to the next fork... where it stops to think. Left: open road. Right: the road it just tore up.
	_face("🙂")
	var c := func(x: int, y: int) -> Vector2: return b.center(Vector2i(x, y))
	var fork: Vector2 = c.call(4, 6)
	await _hand_in(xf * c.call(4, 4), 0.25)
	_hand["press"] = 1.0
	g._press(c.call(4, 4))
	await _drag_along([c.call(4, 4), c.call(4, 5), fork], 0.4)
	_face("🤔")
	_think = {"t0": _t, "at": xf * fork + Vector2(0, -300)}
	_choice = {"t0": _t, "left": xf * c.call(3, 6), "right": xf * c.call(5, 6)}
	Sfx.play("hint", 0.7, -4.0)
	var t0 := _t
	while _t < t0 + 1.4:
		var k := (_t - t0) / 1.4
		_hand["p"] = xf * (fork + Vector2(-0.3 * tile * sin(k * TAU * 1.25), 0))
		await get_tree().process_frame
	_choice = {}
	_think = {}

	# It goes right. The path turns red, there's a warning sign... and it lets go.
	await _drag_along([fork + Vector2(-0.3 * tile, 0), c.call(5, 6)], 0.22)
	_face("😬")
	_iq_target = 31.0
	_shake = 0.7
	Sfx.play("empty", 1.0, 0.0)
	_floats.append({"text": "-121 IQ", "p": Vector2(670, _iq_y - 110.0), "t0": _t, "col": RED, "px": 84, "life": 0.9})
	await _until(_t + 0.8)
	g._release()
	_hand_out(0.15)
	await _when(func(): return g.state == Game.State.FAILED, 5.0)
	_stamp_t0 = _t
	_alarm = true
	_iq_target = 2.0
	_shake = 1.0
	_face("😭", "AWW MAN!")
	Sfx.play("punch", 0.8, 0.0)
	var trombone := AudioStreamPlayer.new()
	trombone.stream = AdMusic.sad_trombone()
	trombone.volume_db = -2.0
	add_child(trombone)
	trombone.play()
	_duck = -12.0
	await _until(_t + 2.0)
	_duck = 0.0
	_stamp_t0 = -1.0
	_alarm = false

	# The PRO takes over: rewinds the lot...
	_cam["name"] = "PRO"
	_cam["col"] = YELLOW
	_face("😎", "PSHAW.")
	Sfx.play("whoosh", 0.8, 0.0)
	_iq_target = 180.0
	for i in 3:
		g.undo()
		await _when(func(): return g.state == Game.State.IDLE, 3.0)
	g.undo_used = false
	Progress.momentum = 8
	b.fire.momentum = 9
	b.wreck.momentum = 9
	await _until(_t + 0.5)
	_face("😎", "TOO EASY.")
	await _until(_t + 0.5)

	# ...and solves it in one go, fast, in fire and coins.
	await _draw_route(sol, 1.2)
	Engine.time_scale = 1.5
	var run_t0 := _t
	var next_coin := _t
	while g.state != Game.State.WON and _t < run_t0 + 7.0:
		_iq_target = lerpf(180.0, 900.0, clampf((_t - run_t0) / 2.6, 0.0, 1.0))
		if _t >= next_coin:
			next_coin = _t + 0.14
			_burst_coins(xf * g.van.position, 4, 900.0)
		await get_tree().process_frame
	Engine.time_scale = 1.0
	_iq_target = 999.0
	Sfx.play("kaching", 1.0, 0.0)
	Sfx.play("jingle", 1.2, -2.0)
	_burst_coins(Vector2(540, 900), 40, 2200.0)
	_floats.append({"text": "+999,999", "p": Vector2(540, 760), "t0": _t, "col": YELLOW, "px": 130, "life": 1.3})
	_shake = 0.8
	await _until(_t + 1.6)

	# Next level. It's the big one.
	_veil_col = Color.WHITE
	await _veil_to(1.0, 0.12)
	g = null
	_stack_n = -1
	_watch_stack = false
	_iq_on = false
	_coins.clear()
	_face("😎", "NEXT!")
	main._start(44)
	await _when(func(): return g != null and is_instance_valid(g), 2.0)
	for n in [g.mode_button, g.debug_label]:
		n.visible = false
	_counter_t0 = _t
	Sfx.play("whoosh", 1.1, 0.0)
	await _veil_to(0.0, 0.3)
	await _until(_t + 1.0)
	# ...
	_face("😱")
	_alarm = true
	_shake = 1.0
	Sfx.play("slam", 0.8, 0.0)
	var from_at: Vector2 = _cam["at"]
	t0 = _t
	while _t < t0 + 0.3:
		var k := _out((_t - t0) / 0.3)
		_cam["at"] = from_at.lerp(Vector2(540, 860), k)
		_cam["r"] = lerpf(118.0, 250.0, k)
		await get_tree().process_frame
	_cam["name"] = ""
	_cam["say_at"] = Vector2(540, 1290)
	_cam["say_px"] = 190
	_cam["say_w"] = 1000.0
	_face("😱", "WHAAATTT?!")
	_shake = 1.0
	await _until(_t + 2.2)
	_alarm = false
	_cam = {}

	_start_end()
	await _until(_end_t0 + 1.7)
	_tap_t0 = _t
	Sfx.play("click")
	_burst_coins(Vector2(540, 1480), 24, 1700.0)
	await _until(_stop_t)
	finished.emit()


func _start_end() -> void:
	_end_t0 = _t
	_stop_t = _t + _end_hold
	_hand["on"] = false
	if _end_map:
		return
	Sfx.play("whoosh", 0.9, 0.0)
	_end_fire = AnimeFire.new()
	_end_fire.tile = 190.0
	_end_fire.momentum = 5 if cut == "fun" else 9
	add_child(_end_fire)
	_end_van = Van.new()
	_end_van.follow_progress = false
	_end_van.size = 300.0
	if cut == "bait":
		_end_van.ride = "monster_truck"
		_end_van.topper = "bonkle"
	else:
		_end_van.topper = "soup_bowl"
	_end_van.position = Vector2(-300, 1130)
	add_child(_end_van)
	_end_van.set_top("red")
	var tw := _end_van.create_tween()
	tw.tween_property(_end_van, "position:x", 540.0, 0.85).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_end_van.stop_bounce)
	if cut == "bait":
		_burst_coins(Vector2(540, 400), 30, 1800.0)


func _burst_coins(at: Vector2, n: int, speed: float) -> void:
	for i in n:
		var a := randf_range(-PI * 0.95, -PI * 0.05)
		_coins.append({"p": at, "v": Vector2(cos(a), sin(a)) * randf_range(0.4, 1.0) * speed, "spin": randf() * TAU,
			"w": randf_range(-10.0, 10.0), "s": randf_range(46.0, 80.0)})
	if n >= 4:
		Sfx.play("coin", randf_range(0.9, 1.2), -6.0)


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 26.0 * _shake
	if _hearts_t0 >= 0.0 and _t >= _hearts_t0 and g:
		_draw_hearts()
	for c in _captions:
		if _t >= c["t0"] and _t < c["t1"]:
			_caption(c["text"], c["t0"], c["t1"], c["at"])
	if cut == "bait":
		_draw_bait(off)
	if _end_t0 < 0.0:
		_draw_coins()
		_draw_marks()
		_draw_stack_fx()
		_draw_think()
	for f in _floats:
		var k: float = (_t - f["t0"]) / f["life"]
		if k >= 0.0 and k < 1.0:
			var pop := _pop(k * 5.0)
			_outlined(f["text"], f["p"] + Vector2(0, -80.0 * k), f["px"], f["col"], INK, 18, -0.08, pop, 1.0 - maxf(0.0, k - 0.7) / 0.3)
	if _hand["on"]:
		_draw_hand(_hand["p"], _hand["press"], _hand["a"])
	if _end_t0 < 0.0:
		_draw_cam(off)
	if not _baron.is_empty():
		_draw_baron()
	if _end_t0 >= 0.0:
		if _is_tk():
			_draw_tk_end()
		elif _is_demo():
			_draw_demo_end()
		elif _end_map:
			_draw_end_map()
		else:
			_draw_end()
	if _veil > 0.001:
		draw_rect(Rect2(0, 0, 1080, 1920), Color(_veil_col, _veil))
		if _card != "":
			_titled(_card, Vector2(540, 960), 120, Color(Palette.TEXT, _veil), 1.0)
	if _wall_t0 >= 0.0:
		_draw_wall()
	if not _fork.is_empty():
		_draw_fork()
	if _is_tk():
		if g and is_instance_valid(g) and _end_t0 < 0.0 and _veil < 0.5:
			if not _aim.is_empty() and _t < float(_aim["t1"]):
				_draw_aim()
			if not _qnum.is_empty():
				_draw_qnums()
		if not _stamp.is_empty():
			_draw_tk_stamp()
		_draw_punch()
		if not _timer.is_empty():
			_draw_timer()
		if _flash > 0.0:
			draw_rect(Rect2(0, 0, 1080, 1920), Color(1, 1, 1, 0.92 * _flash))


func _draw_coins() -> void:
	for c in _coins:
		draw_set_transform(c["p"], c["spin"] * 0.2, Vector2(absf(cos(c["spin"])) * 0.7 + 0.3, 1.0))
		Icons.draw(self, "coin", Vector2.ZERO, c["s"], Color.WHITE)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A white rounded caption pill near the top, popping in and fading out.
func _caption(text: String, t0: float, t1: float, at := Vector2.INF) -> void:
	var lines := text.split("\n")
	var px := _cap_px
	var w := 0.0
	for l in lines:
		w = maxf(w, _font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var h := lines.size() * px * 1.18 + 56.0
	var k := _pop((_t - t0) / 0.3)
	var a := clampf((t1 - _t) / 0.18, 0.0, 1.0)
	var rise := 0.0
	if cut == "fun":
		# No pop: it fades up into place and fades away.
		k = 1.0
		var fade_in := _ease((_t - t0) / 0.35)
		a = minf(fade_in, clampf((t1 - _t) / 0.3, 0.0, 1.0))
		rise = 22.0 * (1.0 - fade_in)
	var top := 1260.0
	if g:
		top = (g.board.get_global_transform_with_canvas() * Vector2(0, g.board.size_px().y)).y + 70.0
	var c := Vector2(650, top + h / 2.0)
	if at != Vector2.INF:
		c = at
	elif _cap_at != Vector2.INF:
		c = _cap_at
	c.y += rise
	draw_set_transform(c, -0.02 if cut == "bait" else 0.0, Vector2.ONE * k)
	var r := Rect2(Vector2(-w / 2.0 - 48, -h / 2.0), Vector2(w + 96, h))
	DrawUtil.rrect(self, Rect2(r.position + Vector2(0, 10), r.size), Color(0.23, 0.2, 0.27, 0.18 * a), 46)
	DrawUtil.rrect(self, r, Color(1, 1, 1, 0.97 * a), 46)
	for i in lines.size():
		var lw := _font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(_font, Vector2(-lw / 2.0, -h / 2.0 + 28 + px * 0.95 + i * px * 1.18), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Palette.TEXT, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Speech bubbles with a heart in each house's colour pop up over the houses, one by one.
func _draw_hearts() -> void:
	var xf := g.board.get_global_transform_with_canvas()
	var tile := g.board.tile
	for h in g.board.house_nodes.size():
		var k := _pop((_t - _hearts_t0 - h * 0.09) / 0.3)
		if k <= 0.01:
			continue
		var house: Node2D = g.board.house_nodes[h]
		var c := xf * (house.position + Vector2(0, -tile * 0.95)) + Vector2(0, -6.0 * sin(_t * 6.0 + h))
		var r := tile * 0.36 * k
		draw_circle(c + Vector2(0, 6), r, Color(0, 0, 0, 0.12))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, r * 0.7), c + Vector2(r * 0.1, r * 1.35), c + Vector2(r * 0.35, r * 0.6)]), Color.WHITE)
		draw_circle(c, r, Color.WHITE)
		_heart(c + Vector2(0, r * 0.05), r * 0.5, Palette.pkg(g.level.houses[h].color))


func _heart(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c + Vector2(-r * 0.5, -r * 0.25), r * 0.56, col)
	draw_circle(c + Vector2(r * 0.5, -r * 0.25), r * 0.56, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.04, -r * 0.08), c + Vector2(r * 1.04, -r * 0.08), c + Vector2(0, r * 1.1)]), col)


func _draw_bait(off: Vector2) -> void:
	if _end_t0 < 0.0:
		# The fake level counter over the real one, spinning up to an absurd number.
		if _counter_t0 >= 0.0:
			var n := int(lerpf(18.0, 9999.0, pow(clampf((_t - _counter_t0) / 0.9, 0.0, 1.0), 0.35)))
			var label := "LEVEL %s" % Progress.commas(n)
			var w := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x + 70
			var r := Rect2(Vector2(540 - w / 2.0, 42), Vector2(w, 112))
			DrawUtil.rrect(self, r.grow(8), Color.WHITE, 60)
			DrawUtil.rrect(self, r, RED, 56)
			draw_string(_font, Vector2(540 - (w - 70) / 2.0, 120), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 60, Color.WHITE)
		# Flashing red frame, for the dramatic bits.
		if _alarm and int(_t * 8.0) % 2 == 0:
			var e := 22.0
			for rr in [Rect2(0, 0, 1080, e), Rect2(0, 1920 - e, 1080, e), Rect2(0, 0, e, 1920), Rect2(1080 - e, 0, e, 1920)]:
				draw_rect(rr, Color(RED, 0.9))
	if _iq_on and _end_t0 < 0.0:
		_draw_iq(off)
	if _bait_head_t0 >= 0.0:
		var k := _pop((_t - _bait_head_t0) / 0.28)
		var big := 1.0 + 1.6 * maxf(0.0, 1.0 - (_t - _bait_head_t0) / 0.18)
		_outlined("99% FAIL", Vector2(540, 620) + off, 190, YELLOW, RED.darkened(0.35), 30, -0.09, k * big)
		_outlined("THIS LEVEL!", Vector2(540, 810) + off, 150, Color.WHITE, RED.darkened(0.35), 28, -0.09, k * big)
	if _stamp_t0 >= 0.0 and g:
		var bc := g.board.get_global_transform_with_canvas() * (g.board.size_px() / 2.0) + off
		var s := 330.0
		for i in 2:
			var k := clampf((_t - _stamp_t0 - i * 0.12) / 0.12, 0.0, 1.0)
			if k <= 0.0:
				continue
			var a := bc + Vector2(-s if i == 0 else s, -s)
			var b := a.lerp(bc + Vector2(s if i == 0 else -s, s), k)
			draw_line(a, b, Color.WHITE, 120.0, true)
			draw_circle(a, 60.0, Color.WHITE)
			draw_circle(b, 60.0, Color.WHITE)
			draw_line(a, b, RED, 86.0, true)
			draw_circle(a, 43.0, RED)
			draw_circle(b, 43.0, RED)
		var ks := clampf((_t - _stamp_t0 - 0.3) / 0.14, 0.0, 1.0)
		if ks > 0.0:
			var sc := lerpf(2.4, 1.0, ks)
			draw_set_transform(bc + Vector2(0, 470), -0.14, Vector2.ONE * sc)
			var r := Rect2(-300, -110, 600, 220)
			DrawUtil.rrect(self, r.grow(14), Color(1, 1, 1, ks), 40)
			DrawUtil.rrect(self, r, Color(RED, ks), 32)
			var fw := _font.get_string_size("FAIL", HORIZONTAL_ALIGNMENT_LEFT, -1, 190).x
			draw_string(_font, Vector2(-fw / 2.0, 66), "FAIL", HORIZONTAL_ALIGNMENT_LEFT, -1, 190, Color(1, 1, 1, ks))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## The IQ meter under the board: about 100, plummets to 2 on the crash, rockets past 900 for the genius.
func _draw_iq(off: Vector2) -> void:
	var v := _iq + (sin(_t * 23.0) * 3.0 if _iq > 20.0 else 0.0)
	var low := v < 40.0
	var c := Vector2(670, _iq_y) + (off * 0.6 if low else Vector2.ZERO)
	var r := Rect2(c - Vector2(370, 56), Vector2(740, 112))
	var flash := low and int(_t * 9.0) % 2 == 0
	DrawUtil.rrect(self, r.grow(9), Color.WHITE, 64)
	DrawUtil.rrect(self, r, RED.darkened(0.2) if flash else INK, 56)
	draw_string(_font, r.position + Vector2(36, 80), "IQ", HORIZONTAL_ALIGNMENT_LEFT, -1, 72, YELLOW)
	var track := Rect2(r.position + Vector2(150, 34), Vector2(330, 44))
	DrawUtil.rrect(self, track, Color(1, 1, 1, 0.18), 22)
	var k := clampf(v / 200.0, 0.03, 1.0)
	var col := RED.lerp(YELLOW, clampf(k * 2.0, 0.0, 1.0)).lerp(Palette.GOOD, clampf(k * 2.0 - 1.0, 0.0, 1.0))
	if v > 200.0:
		col = Color.from_hsv(fmod(_t * 2.0, 1.0), 0.75, 1.0)
	DrawUtil.rrect(self, Rect2(track.position, Vector2(maxf(track.size.x * k, 44.0), track.size.y)), col, 22)
	var num := str(int(round(v))) + ("+" if v > 950.0 else "")
	var px := 84
	var nw := _font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(_font, Vector2(r.end.x - 36 - nw, r.position.y + 86), num, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE if not low else YELLOW)


## Little bubbles over houses: a heart, a "?" (out of reach) or a red x (not your turn).
func _draw_marks() -> void:
	if g == null or not is_instance_valid(g):
		return
	var xf := g.board.get_global_transform_with_canvas()
	var tile := g.board.tile
	for m in _marks:
		var age: float = _t - m["t0"]
		var k := _pop(age / 0.25)
		var a := clampf((m["life"] - age) / 0.18, 0.0, 1.0)
		var house: Node2D = g.board.house_nodes[m["h"]]
		var c := xf * (house.position + Vector2(0, -tile * 0.95)) + Vector2(0, -6.0 * sin(_t * 6.0 + m["h"]))
		var r := tile * 0.36 * k
		if r < 2.0:
			continue
		draw_circle(c + Vector2(0, 6), r, Color(0, 0, 0, 0.12 * a))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, r * 0.7), c + Vector2(r * 0.1, r * 1.35), c + Vector2(r * 0.35, r * 0.6)]), Color(1, 1, 1, a))
		draw_circle(c, r, Color(1, 1, 1, a))
		match m["glyph"]:
			"heart":
				_heart(c + Vector2(0, r * 0.05), r * 0.5, Color(m["col"], a))
			"x":
				for sx in [-1.0, 1.0]:
					draw_line(c + Vector2(-sx, -1) * r * 0.42, c + Vector2(sx, 1) * r * 0.42, Color(RED, a), r * 0.26, true)
			_:
				var gl := str(m["glyph"])
				var px := int(r * 1.5)
				if gl.length() > 2:
					# (Words: a pill over the bubble.)
					px = int(tile * 0.3)
					var ww := _font.get_string_size(gl, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
					DrawUtil.rrect(self, Rect2(c.x - ww / 2.0 - 22.0, c.y - r, ww + 44.0, r * 2.0), Color(1, 1, 1, a), int(r))
					draw_string(_font, c + Vector2(-ww / 2.0, px * 0.36), gl, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(INK, a))
				else:
					var w := _font.get_string_size(gl, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
					draw_string(_font, c + Vector2(-w / 2.0, px * 0.36), gl, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(m["col"].darkened(0.1), a))


## The stack's top package: a pulsing ring round it, and its hop over to the van.
func _draw_stack_fx() -> void:
	if g == null or not is_instance_valid(g):
		return
	if _top_ring_t0 >= 0.0:
		var c := _stack_top_pos()
		var r := g.stack_view.box * (0.86 + 0.08 * sin((_t - _top_ring_t0) * 11.0))
		draw_arc(c, r + 16.0, 0, TAU, 48, Color(Palette.ACCENT, 0.3), 8.0, true)
		draw_arc(c, r, 0, TAU, 48, Palette.ACCENT, 10.0, true)
	var to: Vector2 = g.board.get_global_transform_with_canvas() * g.van.position
	for f in _flyers:
		var k := clampf((_t - f["t0"]) / f["dur"], 0.0, 1.0)
		var from: Vector2 = f["from"]
		var lift := 180.0 + from.distance_to(to) * 0.2
		for j in [4, 3, 2, 1, 0]:
			var kk := maxf(0.0, k - j * 0.045)
			var e := _ease(kk)
			var p := from.lerp(to, e) + Vector2(0, -lift * sin(PI * kk))
			var sz := lerpf(f["size"], g.board.tile * 0.36, e) * (1.0 + 0.4 * sin(PI * kk))
			if j == 0:
				DrawUtil.package(self, p, sz, f["col"])
			else:
				draw_circle(p, sz * 0.34 * (1.0 - j * 0.15), Color(f["col"], 0.4 - j * 0.08))
	for r in _rings:
		var k: float = (_t - r["t0"]) / 0.35
		draw_arc(to, g.board.tile * (0.3 + 0.5 * k), 0, TAU, 40, Color(r["col"], 1.0 - k), 12.0 * (1.0 - k) + 2.0, true)


## The thinking face, and the "this way or that?" arrows at a fork.
func _draw_think() -> void:
	if not _choice.is_empty():
		var left_on := int((_t - _choice["t0"]) * 5.0) % 2 == 0
		var wob := 10.0 * sin(_t * 18.0)
		if left_on:
			_arrow(_choice["left"] + Vector2(-50 - wob, 0), Vector2(-1, 0), 0.75, false)
		else:
			_arrow(_choice["right"] + Vector2(50 + wob, 0), Vector2(1, 0), 0.75, false)
	if _think.is_empty():
		return
	var k := _pop((_t - _think["t0"]) / 0.25)
	var px := int(230.0 * k)
	if px < 8:
		return
	var at: Vector2 = _think["at"] + Vector2(0, -10.0 * sin(_t * 6.0))
	var w := _font.get_string_size("🤔", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_set_transform(at, 0.1 * sin(_t * 4.0), Vector2.ONE)
	draw_circle(Vector2(0, 14), px * 0.52, Color(0, 0, 0, 0.18))
	draw_string(_font, Vector2(-w / 2.0, px * 0.36), "🤔", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The reaction face: a "player cam" bubble with an emoji, a name tag and whatever it's shouting.
func _draw_cam(off: Vector2) -> void:
	if _cam.is_empty():
		return
	var at: Vector2 = _cam["at"] + off * 0.5
	var r: float = _cam["r"]
	var k := _pop((_t - _cam["t0"]) / 0.25)
	draw_circle(at + Vector2(0, 12), r + 16, Color(0, 0, 0, 0.22))
	draw_circle(at, r + 16, Color.WHITE)
	draw_circle(at, r, _cam["col"])
	var face: String = _cam["face"]
	var px := int(r * 1.62 * (0.72 + 0.28 * k))
	var w := _font.get_string_size(face, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(_font, at + Vector2(-w / 2.0, px * 0.36 + 4.0 * sin(_t * 9.0)), face, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)
	var tag: String = _cam["name"]
	if tag != "":
		var tw := _font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x + 56.0
		var tr := Rect2(at.x - tw / 2.0, at.y + r - 10.0, tw, 74)
		DrawUtil.rrect(self, tr.grow(8), INK, 30)
		DrawUtil.rrect(self, tr, _cam["col"], 24)
		draw_string(_font, tr.position + Vector2(28, 54), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 50, INK if tag == "PRO" else Color.WHITE)
	var say: String = _cam["say"]
	if say != "":
		var sk := _pop((_t - _cam["say_t0"]) / 0.25)
		_outlined(say, _cam["say_at"] + off, _cam["say_px"], YELLOW, INK, 24, -0.06, sk, 1.0, _cam["say_w"])


## A chunky flashing yellow arrow, tip at `tip`, pointing along `dir`.
func _arrow(tip: Vector2, dir: Vector2, s: float, flash := true) -> void:
	if flash and int(_t * 7.0) % 2 == 1:
		return
	var side := Vector2(-dir.y, dir.x)
	var L := 190.0 * s
	var pts := PackedVector2Array([tip, tip - dir * L * 0.5 + side * L * 0.42, tip - dir * L * 0.5 + side * L * 0.17,
		tip - dir * L + side * L * 0.17, tip - dir * L - side * L * 0.17, tip - dir * L * 0.5 - side * L * 0.17,
		tip - dir * L * 0.5 - side * L * 0.42])
	var outline := PackedVector2Array()
	var mid := tip - dir * L * 0.55
	for p in pts:
		outline.append(mid + (p - mid) * 1.16)
	draw_colored_polygon(outline, INK)
	draw_colored_polygon(pts, YELLOW)


## A cartoon pointing hand in a white glove, fingertip at `tip`.
func _draw_hand(tip: Vector2, press: float, a: float) -> void:
	var sc := 1.0 - 0.08 * press
	draw_set_transform(tip + Vector2(10, 16), -0.42, Vector2.ONE * sc)
	_hand_shape(Color(0, 0, 0, 0.18 * a), 0.0)
	draw_set_transform(tip, -0.42, Vector2.ONE * sc)
	_hand_shape(Color(INK, a), 9.0)
	_hand_shape(Color(1, 1, 1, a), 0.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if press > 0.0:
		draw_arc(tip, 46.0 + 8.0 * sin(_t * 14.0), 0, TAU, 32, Color(1, 1, 1, 0.8 * a), 8.0, true)


func _hand_shape(col: Color, grow: float) -> void:
	DrawUtil.rrect(self, Rect2(-30, -6, 60, 170).grow(grow), col, 30 + grow)
	DrawUtil.rrect(self, Rect2(-62, 104, 178, 160).grow(grow), col, 62 + grow)
	for k in 3:
		draw_circle(Vector2(52 + k * 26, 118 + k * 10), 30 + grow, col)
	draw_colored_polygon(_ellipse(Vector2(-60, 170), 40 + grow, 26 + grow, -0.9), col)
	DrawUtil.rrect(self, Rect2(-46, 250, 150, 70).grow(grow), col, 26 + grow)


func _ellipse(c: Vector2, rx: float, ry: float, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 20:
		var ang := TAU * k / 20.0
		pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry).rotated(rot))
	return pts


func _draw_end() -> void:
	var k := clampf((_t - _end_t0) / 0.35, 0.0, 1.0)
	var c := Vector2(540, 960)
	var rad := 2300.0 * _out(k)
	var bg := CREAM if cut == "fun" else Color("2a1650")
	draw_circle(c, rad, bg)
	if k < 1.0:
		return
	var t := _t - _end_t0
	# Rays.
	var ray := Color(Palette.ACCENT, 0.08) if cut == "fun" else Color(YELLOW, 0.13)
	var spin := t * (0.25 if cut == "fun" else 1.2)
	for i in 16:
		var a0 := spin + TAU * i / 16.0
		var a1 := a0 + TAU / 32.0
		draw_colored_polygon(PackedVector2Array([Vector2(540, 900), Vector2(540, 900) + Vector2(cos(a0), sin(a0)) * 2400.0,
			Vector2(540, 900) + Vector2(cos(a1), sin(a1)) * 2400.0]), ray)
	# Coins fall behind the words and the button.
	_draw_coins()
	# Road strip the van arrives on.
	draw_rect(Rect2(0, 1060, 1080, 140), Color("596273"))
	draw_rect(Rect2(0, 1060, 1080, 10), Color("444b59"))
	for i in 9:
		draw_rect(Rect2(i * 140 - fmod(t * 0.0, 140.0) + 20, 1125, 70, 10), Color(1, 1, 1, 0.5))
	if cut == "fun":
		# Three parcels bouncing in, one per beat.
		var cols := ["red", "yellow", "blue"]
		for i in 3:
			var pk := _pop((t - 0.25 - i * 0.1) / 0.35)
			if pk > 0.01:
				var hop := absf(sin(t * 5.0 + i * 1.1)) * 26.0
				DrawUtil.package(self, Vector2(400 + i * 140, 330 - hop), 110.0 * pk, Palette.pkg(cols[i]))
		var tk := _pop((t - 0.15) / 0.4)
		_titled("Last Mile", Vector2(540, 560), 200, Palette.TEXT, tk)
		var gk := clampf((t - 0.45) / 0.3, 0.0, 1.0)
		_center_text("Plan the route. Burn the road.", Vector2(540, 720), 56, Color(Palette.TEXT, 0.7 * gk))
	else:
		var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 10.0
		var tk := _pop((t - 0.05) / 0.3)
		var flash := YELLOW if int(_t * 8.0) % 2 == 0 else Color.WHITE
		_outlined("CAN YOU", Vector2(540, 470) + off, 170, flash, INK, 30, -0.07, tk)
		_outlined("DO IT?", Vector2(540, 680) + off, 210, flash, INK, 34, -0.07, tk)
		_titled("Last Mile", Vector2(540, 880), 96, Color.WHITE, _pop((t - 0.3) / 0.3))
	_draw_cta(t, 0.6, 0.9, Vector2(540, 1440))
	_center_text("a Door Bowl game", Vector2(540, 1760), 42, Color(Palette.TEXT, 0.6) if cut == "fun" else Color(1, 1, 1, 0.7))


## The "Playtest now" button (it pops in at `cta_at`), and the hand that comes in at `hand_at` to tap it.
func _draw_cta(t: float, cta_at: float, hand_at: float, bc: Vector2) -> void:
	var bk := _pop((t - cta_at) / 0.35)
	var breathe := 1.0 + 0.04 * sin(t * 6.0)
	var press := 0.0
	if _tap_t0 >= 0.0:
		press = clampf(1.0 - absf(_t - _tap_t0 - 0.1) / 0.1, 0.0, 1.0)
	draw_set_transform(bc, 0.0, Vector2.ONE * bk * breathe * (1.0 - 0.07 * press))
	var r := Rect2(-340, -95, 680, 190)
	var btn := Palette.ACCENT if cut == "fun" else Palette.GOOD
	DrawUtil.rrect(self, Rect2(r.position + Vector2(0, 16), r.size), btn.darkened(0.3), 95)
	DrawUtil.rrect(self, r, btn, 95)
	var label := "Playtest now"
	var lw := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 84).x
	Icons.draw(self, "play", Vector2(-lw / 2.0 - 30, 0), 64, Color.WHITE)
	draw_string(_font, Vector2(-lw / 2.0 + 20, 30), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 84, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _tap_t0 >= 0.0:
		var rk := clampf((_t - _tap_t0) / 0.5, 0.0, 1.0)
		draw_arc(bc, 340.0 + 120.0 * rk, 0, TAU, 64, Color(btn, 1.0 - rk), 14.0, true)
	if cut == "bait" and bk > 0.5:
		_arrow(bc + Vector2(-420, 12 * sin(_t * 20.0)), Vector2(1, 0), 0.8)
		_arrow(bc + Vector2(420, 12 * sin(_t * 20.0)), Vector2(-1, 0), 0.8)
	var hk := clampf((t - hand_at) / 0.5, 0.0, 1.0)
	if hk > 0.0:
		var tip := (bc + Vector2(340, 80)).lerp(bc + Vector2(290, 55), _ease(hk)) + Vector2(260, 330) * (1.0 - _ease(hk))
		_draw_hand(tip, press, minf(1.0, hk * 3.0))


## The legit end card, over the road-trip map: a cream wash with a clearer window across the middle where the
## road drifts by, the title above it and the button below. Everything fades in; nothing slams.
func _draw_end_map() -> void:
	var t := _t - _end_t0
	var top := 860.0
	var bot := 1330.0
	var band := 110.0
	var steps := 11
	draw_rect(Rect2(0, 0, 1080, top), Color(CREAM, 0.9))
	draw_rect(Rect2(0, bot, 1080, 1920.0 - bot), Color(CREAM, 0.9))
	for i in steps:
		var a := lerpf(0.9, 0.08, (i + 1.0) / steps)
		draw_rect(Rect2(0, top + i * band / steps, 1080, band / steps + 1.0), Color(CREAM, a))
		draw_rect(Rect2(0, bot - (i + 1) * band / steps, 1080, band / steps + 1.0), Color(CREAM, a))
	draw_rect(Rect2(0, top + band, 1080, bot - top - 2.0 * band), Color(CREAM, 0.08))
	var cols := ["red", "yellow", "blue"]
	for i in 3:
		var pk := _pop((t - 0.5 - i * 0.12) / 0.4)
		if pk > 0.01:
			var hop := absf(sin(t * 4.0 + i * 1.1)) * 22.0
			DrawUtil.package(self, Vector2(400 + i * 140, 290 - hop), 110.0 * pk, Palette.pkg(cols[i]))
	_titled("Last Mile", Vector2(540, 510), 200, Color(Palette.TEXT, clampf((t - 0.3) / 0.5, 0.0, 1.0)), 1.0)
	_center_text("Plan the route. Burn the road.", Vector2(540, 672), 56, Color(Palette.TEXT, 0.75 * clampf((t - 0.7) / 0.4, 0.0, 1.0)))
	_center_text("45 stops  ·  a daily puzzle  ·  hidden presents", Vector2(540, 772), 45, Color(Palette.TEXT, 0.82 * clampf((t - 1.0) / 0.4, 0.0, 1.0)))
	_draw_cta(t, 1.2, 1.75, Vector2(540, 1510))
	_center_text("a Door Bowl game", Vector2(540, 1770), 42, Color(Palette.TEXT, 0.6 * clampf((t - 1.2) / 0.4, 0.0, 1.0)))


# ---------------------------------------------------------------- text

func _fredoka() -> Font:
	var path := "res://assets/fonts/Fredoka.ttf"
	if not ResourceLoader.exists(path):
		return UiTheme.font()
	var f := FontVariation.new()
	f.base_font = load(path)
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	return f


func _center_text(text: String, at: Vector2, px: int, col: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(_font, at + Vector2(-w / 2.0, px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


## The game's title look: big Fredoka with a soft drop shadow.
func _titled(text: String, at: Vector2, px: int, col: Color, k: float) -> void:
	if k <= 0.01:
		return
	draw_set_transform(at, 0.0, Vector2.ONE * k)
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(_font, Vector2(-w / 2.0, px * 0.35 + 12), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0.23, 0.2, 0.27, 0.16 * col.a))
	draw_string(_font, Vector2(-w / 2.0, px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Mobile-ad text: thick outline, slanted, scaled about its centre.
func _outlined(text: String, at: Vector2, px: int, fill: Color, outline: Color, ow: int, rot: float, k: float, alpha := 1.0, maxw := 1000.0) -> void:
	if k <= 0.01 or alpha <= 0.0:
		return
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var fit := minf(1.0, maxw / maxf(w, 1.0))
	draw_set_transform(at, rot, Vector2.ONE * k * fit)
	var p := Vector2(-w / 2.0, px * 0.35)
	draw_string_outline(_font, p + Vector2(0, 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ow, Color(0, 0, 0, 0.3 * alpha))
	draw_string_outline(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ow, Color(outline, alpha))
	draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(fill, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _pop(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 + 2.7 * pow(u - 1.0, 3.0) + 1.7 * pow(u - 1.0, 2.0)


func _out(u: float) -> float:
	return 1.0 - pow(1.0 - clampf(u, 0.0, 1.0), 3.0)


func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


# ---------------------------------------------------------------- TikTok ads (-- --ad=tk1|tk2|tk3|tk5|tk7|tk8|tk9)
## Short ads for TikTok's feed (numbered as the outlines in the doc "Last Mile: TikTok ad spec"; 4 and 6 aren't
## built): a hook in
## the first second, a fast explainer, a question left open, then the name. TikTok lays its own caption and
## button over the bottom quarter of the picture and a column of icons down the right edge, so the game is
## drawn smaller and higher (TK_WIN), the words go above it (TK_TEXT_Y), and nothing that matters sits outside
## x 60..940, y 190..1400. Rendered by tools/ads/tiktok.sh.
const TK_MUSIC := {"tk1": "gauntlet", "tk2": "speedrun", "tk3": "nobrakes", "tk5": "boss", "tk7": "twodoor", "tk8": "longcon", "tk9": "theme"}
## (Steven, 19 Nov, on the first renders: "you've made the playing field way too tiny. Make it large so it's
## attention grabbing and fun." So the board takes all the room TikTok leaves, and the words sit tight above it.)
const TK_WIN := Rect2(36, 345, 928, 1175)
const TK_X := 500.0
const TK_TEXT_Y := 232.0

var rolling := true              # ad_root keeps a frame only while this is true
var _skipped := 0                # frames not kept
var _punch := {}                 # the words up now: {lines, t0, t1, col, px, x, maxw}
var _tk_view := Transform2D()    # where the game is drawn
var _tk_on := false
var _flash := 0.0                # a white flash on a hard cut
var _timer := {}                 # the countdown dial: {t0 (-1: not started), secs}
var _baron := {}                 # him, drawn over the picture: {mood, t0, feet, h, wash, rise}
var _end_lead := ""              # the line over the name on the end card
var _stamp := {}                 # a red stamp slammed over the board: {t0, text}
var _tk_win := TK_WIN            # where the board goes
var _plates: Array = []          # words in the studio's colours on a dark plate, over the game: {lines, t0, y, px}
var _end_tag := "Free beta on iPhone"          # the pill under the name on the end card
# The order the packages go out in, shown on the board (Steven, 19 Nov: "'Top package first' is not doing enough
# to explain the package queue mechanic"): each package in the line carries its turn, lines run from the next
# one to the houses it can go to, every delivery pops its number over the house, and a house passed out of turn
# says "Not yet".
var _teach := false
var _qnum := {}                  # {t0, base (packages at the start)}
var _aim := {}                   # {t0, t1}
var _fills_seen: Array = []
var _noted := {}                 # houses that have said "Not yet"
var _not_yet := 0                # how many more may say it
var _keep_outro := false         # the Baron's own exit is part of this ad
var _outro: BossOutro            # ...and here it is, once it's up
var _neon := {}                  # a title card in the studio's colours: {lines, t0, px, gap}


## Filming, or not (loading a job, winding it forward): what's not filmed leaves no frame and no sound.
func _roll(on: bool) -> void:
	rolling = on
	_music.stream_paused = not on
	AudioServer.set_bus_mute(0, not on)


## Fits the line of packages and the board into TK_WIN.
func _tk_fit() -> void:
	var b := g.board
	var r: Rect2 = b.get_global_transform() * Rect2(Vector2.ZERO, b.size_px())
	var sv := g.stack_view
	var sr := Rect2(sv.global_position - sv.origin_in(), sv.extent())          # (the chute, from its top-left corner)
	r = r.merge(Rect2(sr.position - Vector2(0, 30), sr.size + Vector2(0, 30)))
	var k := minf(1.0, minf(_tk_win.size.x / r.size.x, _tk_win.size.y / r.size.y))
	var at := Vector2(_tk_win.position.x + (_tk_win.size.x - r.size.x * k) / 2.0, _tk_win.position.y + (_tk_win.size.y - r.size.y * k) * 0.12)
	_tk_view = Transform2D(0.0, Vector2(k, k), 0.0, at - r.position * k)
	_tk_on = true


## Every frame: the game's layers are drawn through the view (shaken on a crash), and its buttons stay away.
func _tk_tick() -> void:
	_flash = maxf(0.0, _flash - 1.0 / FPS / 0.2)
	var v := _tk_view if _tk_on else Transform2D()
	if _shake > 0.0:
		v.origin += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 20.0 * _shake
	get_viewport().canvas_transform = v
	for n in main.find_children("*", "CanvasLayer", true, false):
		var cl := n as CanvasLayer
		if cl is BossOutro:
			if _keep_outro:
				_outro = cl
			else:
				cl.queue_free()          # (the ad has its own last word from him)
			continue
		if cl is Backdrop or cl.layer < 0 or cl.layer >= 30:
			continue
		cl.transform = v
	if g and is_instance_valid(g):
		_hide_ui()
		if g.exit_ribbon:
			g.exit_ribbon.visible = false
		if not g._zoom_rest.is_empty():
			# The win's zoom would push the board out of the part of the picture TikTok leaves clear.
			if g._zoom_tw and g._zoom_tw.is_valid():
				g._zoom_tw.kill()
			g.board.position = g._zoom_rest["pos"]
			g.board.scale = g._zoom_rest["scale"]
			g._zoom_rest = {}


## The words: big, white, outlined, over the board. `now`: already there (the film's first frame).
## `tag`: the first line is a label (NOOB, PRO), bigger and in that colour.
func _tk_say(text: String, dur := 60.0, col := Color.WHITE, now := false, px := 88, x := TK_X, maxw := 880.0, tag := Color(0, 0, 0, 0)) -> void:
	_punch = {"lines": text.split("\n"), "t0": _t - (1.0 if now else 0.0), "t1": _t + dur, "col": col, "px": px, "x": x, "maxw": maxw, "tag": tag}
	if not now:
		Sfx.play("pop", 0.8, -9.0)


func _tk_hush() -> void:
	if not _punch.is_empty():
		_punch["t1"] = minf(float(_punch["t1"]), _t + 0.1)


func _draw_punch() -> void:
	_draw_words(_punch, TK_TEXT_Y)
	for pl in _plates:
		_draw_plate(pl)
	if not _neon.is_empty():
		_draw_neon()


func _draw_words(_punch: Dictionary, y: float) -> void:
	if _punch.is_empty() or _t >= float(_punch["t1"]):
		return
	var lines: PackedStringArray = _punch["lines"]
	var px: int = _punch["px"]
	var k := _pop((_t - float(_punch["t0"])) / 0.16)
	var a := clampf((float(_punch["t1"]) - _t) / 0.1, 0.0, 1.0)
	var step := px * 1.14
	var y0 := y - step * (lines.size() - 1) / 2.0
	var tag: Color = _punch.get("tag", Color(0, 0, 0, 0))
	for i in lines.size():
		if i == 0 and tag.a > 0.0:
			_outlined(lines[i], Vector2(float(_punch["x"]), y0 - px * 0.2), int(px * 1.45), tag, INK, int(px * 0.34), -0.04, k, a, float(_punch["maxw"]))
			continue
		_outlined(lines[i], Vector2(float(_punch["x"]), y0 + i * step), px, _punch["col"], INK, int(px * 0.26), 0.0, k, a, float(_punch["maxw"]))


## The countdown dial, right of the words: a ring that drains and the seconds left, ticking.
func _draw_timer() -> void:
	var c := Vector2(838, TK_TEXT_Y)
	var r := 108.0
	var secs: float = _timer["secs"]
	var left := secs if float(_timer["t0"]) < 0.0 else clampf(secs - (_t - float(_timer["t0"])), 0.0, secs)
	var n := int(ceil(left - 0.001))
	var since := float(n) - left          # (seconds since this number came up)
	var pop := 1.0 + 0.28 * maxf(0.0, 1.0 - since / 0.16) if float(_timer["t0"]) >= 0.0 else 1.0
	draw_circle(c + Vector2(0, 10), r + 8.0, Color(0, 0, 0, 0.18))
	draw_circle(c, r + 8.0, INK)
	draw_circle(c, r, Color.WHITE)
	if left > 0.0:
		draw_arc(c, r - 15.0, -PI / 2.0, -PI / 2.0 + TAU * left / secs, 64, RED if left <= 2.0 else Palette.ACCENT, 22.0, true)
	var px := int(150.0 * pop)
	_center_text(str(n), c + Vector2(0, 4), px, INK)


func _draw_baron() -> void:
	var age := _t - float(_baron["t0"])
	var wash: Color = _baron.get("wash", Color(0, 0, 0, 0))
	if wash.a > 0.0:
		draw_rect(Rect2(0, 0, 1080, 1920), Color(wash, wash.a * (1.0 if _baron.get("now", false) else clampf(age / 0.2, 0.0, 1.0))))
	var rise := float(_baron.get("rise", 0.0)) * (1.0 - _out(age / 0.3))
	Boss.draw(self, Vector2(_baron["feet"]) + Vector2(0, rise), float(_baron["h"]), _t, str(_baron["mood"]))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _baron.has("say") and age > float(_baron.get("say_at", 0.0)):
		# What he yells, in a speech bubble over his head (his own line from the game).
		var lines: PackedStringArray = str(_baron["say"]).split("\n")
		var px := 46
		var w := 0.0
		for l in lines:
			w = maxf(w, _font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		var h := lines.size() * px * 1.2 + 44.0
		var c := Vector2(TK_X, float(_baron["say_y"]))
		var k := _pop((age - float(_baron.get("say_at", 0.0))) / 0.2)
		draw_set_transform(c, -0.02, Vector2.ONE * k)
		var r := Rect2(-w / 2.0 - 40.0, -h / 2.0, w + 80.0, h)
		draw_colored_polygon(PackedVector2Array([Vector2(-40, h / 2.0 - 4), Vector2(10, h / 2.0 + 54), Vector2(40, h / 2.0 - 4)]), Color.WHITE)
		DrawUtil.rrect(self, r, Color.WHITE, 36)
		for i in lines.size():
			var lw := _font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			draw_string(_font, Vector2(-lw / 2.0, -h / 2.0 + 22 + px * 0.92 + i * px * 1.2), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The end card: a line of its own, the name, and where to get it. Then the film stops.
func _tk_end(lead: String) -> void:
	_tk_hush()
	_fork = {}
	_timer = {}
	_end_lead = lead
	_end_hold = 2.1
	_end_t0 = _t
	_stop_t = _t + _end_hold
	_hand["on"] = false
	Sfx.play("whoosh", 0.9, -2.0)
	await _until(_stop_t)
	finished.emit()


func _draw_tk_end() -> void:
	var t := _t - _end_t0
	draw_rect(Rect2(0, 0, 1080, 1920), Color(CREAM, 0.94 * clampf(t / 0.2, 0.0, 1.0)))
	if _end_lead != "":
		var lw := _font.get_string_size(_end_lead, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
		_titled(_end_lead, Vector2(TK_X, 500), int(96.0 * minf(1.0, 860.0 / lw)), Palette.TEXT, _pop(t / 0.22))
	var cols := ["red", "yellow", "blue"]
	for i in 3:
		var pk := _pop((t - 0.12 - i * 0.07) / 0.3)
		if pk > 0.01:
			var hop := absf(sin(t * 5.0 + i * 1.1)) * 22.0
			DrawUtil.package(self, Vector2(TK_X - 140 + i * 140, 730 - hop), 110.0 * pk, Palette.pkg(cols[i]))
	_titled("Last Mile", Vector2(TK_X, 950), 190, Color(Palette.TEXT, clampf((t - 0.1) / 0.25, 0.0, 1.0)), 1.0)
	var tag := _end_tag
	var tpx := 60 if tag.length() > 12 else 84          # (a short one, "Play Now!", is a button)
	var ta := clampf((t - 0.35) / 0.25, 0.0, 1.0)
	var tw := _font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tpx).x
	var th := tpx * 1.8
	var tr := Rect2(TK_X - tw / 2.0 - tpx * 0.8, 1092, tw + tpx * 1.6, th)
	if tpx > 60:
		tr = tr.grow(4.0 * sin(t * 7.0))          # (and beats, like one)
	DrawUtil.rrect(self, Rect2(tr.position + Vector2(0, 8), tr.size), Color(0.23, 0.2, 0.27, 0.16 * ta), int(th / 2.0))
	DrawUtil.rrect(self, tr, Color(Palette.ACCENT, ta), int(th / 2.0))
	_center_text(tag, tr.get_center() + Vector2(0, 2), tpx, Color(1, 1, 1, ta))


## Loads job `n` off camera (wearing `wear`, as _wear takes it), fits it into the frame and lets it settle.
func _tk_load(n: int, wear: Array = []) -> void:
	Engine.time_scale = 1.0
	if g and is_instance_valid(g):
		g.process_mode = Node.PROCESS_MODE_DISABLED
	if not wear.is_empty():
		_wear(str(wear[0]), str(wear[1]), wear[2] if wear.size() > 2 else {})
	g = null
	_stack_n = -1
	_captions.clear()
	main._start(n - 1)
	await _when(func(): return g != null and is_instance_valid(g), 2.0)
	await _tk_settle()


func _tk_settle() -> void:
	for i in 4:
		await _frame_wait()
	_hide_ui()
	_tk_fit()
	await _until(_t + 0.9)


## The hand draws `tiles` (from the van) in `draw` seconds and the van drives them in about `secs`: the game's
## own clock is quickened or slowed to fit. Without the hand, the van just goes.
func _tk_drive(tiles: Array, secs: float, draw := 0.45, hand := true) -> void:
	var want: int = g.route.size() + tiles.size() - 1
	var natural := (tiles.size() - 1) / Game.DRIVE_SPEED + 0.45
	Engine.time_scale = clampf(natural / maxf(secs, 0.1), 0.45, 4.0)
	if hand:
		await _draw_route(tiles, draw)
	else:
		g.drive_tiles(tiles)
	await _when(func(): return g.state == Game.State.WON or g.state == Game.State.FAILED or (g.state == Game.State.IDLE and g.route.size() >= want), 20.0)
	Engine.time_scale = 1.0


## Undo after undo, fast, until the route is `to_len` tiles long.
func _tk_rewind(to_len: int, speed := 3.5) -> void:
	Engine.time_scale = speed
	for u in 40:
		if g.route.size() <= to_len or not g.can_undo():
			break
		g.undo()
		await _frame_wait()
		await _when(func(): return g.state != Game.State.REWINDING, 4.0)
	Engine.time_scale = 1.0


## Stuck: the game's own red X on the way ahead, a "?" over every house still waiting, and the picture shakes.
func _tk_crash(tiles: Array) -> void:
	for h in g.level.houses.size():
		if g.sim_state["fills"][h] < g.level.houses[h]["order"]:
			_mark(h, "?", 1.5)
	g.van.shake()
	g.stack_view.flash_remaining()
	var ahead: Vector2i = tiles.back() + (tiles.back() - tiles[tiles.size() - 2])
	g.board.show_block(tiles.back(), ahead)
	_shake = 1.0
	Sfx.play("fail", 1.0, -1.0)


## A hard cut: off camera until `ready` is done, then a white flash.
func _tk_cut_in() -> void:
	_roll(true)
	_flash = 1.0
	Sfx.play("thunk", 1.0, 0.0)


func _run_tk() -> void:
	await _when(func(): return g != null)
	_demo_setup()
	if Palette.night:
		_veil_col = Backdrop.TOP.lerp(Backdrop.BOTTOM, 0.5)
	_cap_px = 60
	await _tk_settle()
	match cut:
		"tk1":
			await _tk_trapped()
		"tk2":
			await _tk_five()
		"tk3":
			await _tk_jobs()
		"tk7":
			await _tk_noob()
		"tk8":
			await _tk_wait()
		"tk9":
			await _tk_indie()
		_:
			await _tk_baron()


## 1. "I just trapped myself." Job 8: the crash first, then how it happened, then the junction where it went
## wrong, left open.
func _tk_trapped() -> void:
	var wrong := _tiles_from(g.level.start, "DDDDLLUUR")
	var n := wrong.size()
	# Off camera: everything but the last tile.
	_sfx(false)
	Engine.time_scale = 14.0
	g.drive_tiles(wrong.slice(0, n - 1))
	await _when(func(): return g.state == Game.State.IDLE and g.route.size() >= n - 1, 8.0)
	Engine.time_scale = 1.0
	await _until(_t + 0.3)
	_sfx(true)
	# Hook: the last tile, and it's stuck.
	_tk_say("I just\ntrapped myself.", 60.0, YELLOW, true)
	_roll(true)
	await _tk_drive(wrong.slice(n - 2), 0.3, 0.0, false)
	_tk_crash(wrong)
	await _until_cut(1.0)
	g.board.clear_block()
	# How: back to the start, and through it again with the rules.
	_tk_hush()
	await _tk_rewind(1, 4.0)
	_stack_n = -1
	_watch_stack = true
	_tk_say("Top package first.")
	_top_ring_t0 = _t
	await _until(_t + 0.3)
	_fly_top(0.4)
	await _until(_t + 0.5)
	var hw := _wanting_house()
	g.board.house_nodes[hw].hop()
	_mark(hw, "heart", 0.9)
	await _until_cut(0.35)
	_top_ring_t0 = -1.0
	_tk_say("Drive past its house.")
	await _tk_drive(wrong.slice(0, 5), 1.3, 0.4)
	await _until_cut(0.1)
	_tk_say("The road crumbles\nbehind you.")
	await _tk_drive(wrong.slice(4, 7), 1.0, 0.35)
	await _until_cut(0.1)
	_tk_say("So this was\na mistake.", 60.0, YELLOW)
	await _tk_drive(wrong.slice(6), 0.9, 0.35)
	_tk_crash(wrong)
	await _until_cut(0.9)
	g.board.clear_block()
	# The junction before it: which way? No answer.
	_watch_stack = false
	_marks.clear()
	await _tk_rewind(5, 4.0)
	_tk_say("Which way\nwould you go?")
	await _decide(2.4)
	await _tk_end("Find out.")


## 2. "Solve this in 5 seconds?" A small plain board (job 7). First how it works, shown on the board itself (the
## order on the packages, the lines to their houses); then the five seconds; then the answer, each delivery
## popping its number.
func _tk_five() -> void:
	var sol: Array = g.solve_info["shortest"]
	var lx := 372.0
	_timer = {"t0": -1.0, "secs": 5.0}
	_tk_say("Solve this in\n5 seconds?", 60.0, YELLOW, true, 82, lx, 610.0)
	_roll(true)
	await _until_cut(1.0)
	# How it works.
	_teach_on()
	_tk_say("Packages go out\nin this order.", 60.0, Color.WHITE, false, 76, lx, 610.0)
	await _until_cut(1.9)
	_tk_say("Each to a house\nof its colour.", 60.0, Color.WHITE, false, 76, lx, 610.0)
	_tk_aim(1.9)
	await _until_cut(1.9)
	_tk_say("The road crumbles\nbehind you.", 60.0, Color.WHITE, false, 76, lx, 610.0)
	await _decide(1.5)
	await _until_cut(0.1)
	# Five seconds.
	_timer["t0"] = _t
	_count_ticks()
	_tk_say("Go! Plan the\nwhole route.", 60.0, YELLOW, false, 80, lx, 610.0)
	await _until(float(_timer["t0"]) + 5.0)
	Sfx.play("bonk", 0.8, 0.0)
	_flash = 0.7
	_timer = {}
	_tk_say("Time's up.", 60.0, YELLOW)
	await _until(_t + 0.6)
	# The answer: watch the numbers land in order.
	_watch_stack = true
	_stack_n = -1
	_tk_say("In order: 1, 2, 3, 4.")
	await _tk_drive(sol, 3.6, 0.8)
	await _when(func(): return g.state == Game.State.WON, 6.0)
	await _until(_t + 0.7)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	_watch_stack = false
	_teach_off()
	_tk_say("Saw it in time?\nSay so.")
	await _until_cut(1.8)
	_end_tag = "Play Now!"
	await _tk_end("Over 100 more.")


func _count_ticks() -> void:
	for i in 5:
		Sfx.play("tick", 1.0 + 0.06 * i, 2.0)
		await _until(float(_timer["t0"]) + i + 1.0)
		if _timer.is_empty():
			return


## 3. "Job 4. Easy." / "Job 94. Good luck." Then every piece the road adds, one a beat, and back to job 94.
func _tk_jobs() -> void:
	var sol: Array = g.solve_info["shortest"]
	_tk_say("Job 4. Easy.", 60.0, Color.WHITE, true)
	_roll(true)
	await _tk_drive(sol, 0.8, 0.4)
	await _when(func(): return g.state == Game.State.WON, 4.0)
	await _until_cut(0.2)
	# The hard cut: job 94 loaded and wound nine tiles in, off camera.
	_roll(false)
	_tk_hush()
	_punch = {}
	Progress.momentum = 9
	await _tk_load(94, ["rocket_van", "lava", {"building": "bld_castle", "queue": "q_conveyor"}])
	await _pre_drive(9)
	_sfx(false)
	await _until(_t + 0.3)
	_sfx(true)
	_tk_say("Job 94.\nGood luck.", 60.0, YELLOW, true)
	_tk_cut_in()
	var rest := _rest(g.solve_info["shortest"])
	var a := mini(7, rest.size() - 1)
	await _tk_drive(rest.slice(0, a + 1), 1.5, 0.4)
	await _until_cut(0.1)
	# The pieces, crowding in.
	_tk_hush()
	_wall_area = Rect2(60, 200, 880, 1200)
	_wall_head = false
	await _veil_to(1.0, 0.12)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	_wall_t0 = _t
	var beat := PBAR / 4.0
	var gaps := [1.0, 1.0, 0.5, 0.5, 0.5, 0.5, 0.5, 0.25, 0.25, 0.25, 0.25]
	for i in WALL_KINDS.size():
		_wall_add(WALL_KINDS[i])
		await _until(_t + beat * float(gaps[i]))
	await _until_cut(0.5)
	_wall_closing = true
	g.process_mode = Node.PROCESS_MODE_INHERIT
	_veil_to(0.0, 0.15)
	# Back to job 94, still going.
	rest = _rest(g.solve_info["shortest"])
	var b := mini(12, rest.size() - 1)
	_tk_say("Same rule\nevery time.")
	_tk_drive(rest.slice(0, b + 1), 2.6, 0.5)
	await _until_cut(1.2)
	_tk_say("Top package first.", 60.0, YELLOW)
	await _until_cut(1.2)
	# The road map, end to end.
	_tk_hush()
	await _veil_to(1.0, 0.12)
	Engine.time_scale = 1.0
	_wear()
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g = null
	_tk_on = false
	main.show_select()
	await _frame_wait()
	await _frame_wait()
	var sel: LevelSelect = main.screen
	for ch in sel.get_children():
		if ch != sel.map:
			ch.visible = false
	var map := sel.map
	map.focus(3)
	var s0 := map.scroll
	map.focus(98)
	var s1 := map.scroll
	map.scroll = s0
	_veil_to(0.0, 0.15)
	_tk_say("How far\nwould you get?")
	var t0 := _t
	var dur := 2.3
	while _t < t0 + dur:
		map.set("_vel", 0.0)
		map.scroll = lerpf(s0, s1, _ease((_t - t0) / dur))
		await get_tree().process_frame
	_tk_end("Find out.")
	while _t < _stop_t:
		map.set("_vel", 0.0)
		map.scroll = s1
		await get_tree().process_frame


## 5. "A billionaire bet I'd fail this delivery." His face, his first job (6), and him in tears.
func _tk_baron() -> void:
	var sol: Array = g.solve_info["shortest"]
	_baron = {"mood": "smug", "t0": _t, "feet": Vector2(TK_X, 2560), "h": 2150.0, "wash": Color("2a1650"), "now": true}
	_tk_say("A billionaire bet I'd\nfail this delivery.", 60.0, YELLOW, true, 84)
	_roll(true)
	await _until_cut(1.75)
	_baron = {}
	_flash = 1.0
	Sfx.play("thunk", 1.0, 0.0)
	_tk_say("He books the hardest\njobs in town.", 60.0, Color.WHITE, false, 84)
	await _until_cut(1.5)
	_watch_stack = true
	_stack_n = -1
	_tk_say("Top package first.")
	var half := sol.size() / 2
	_tk_drive(sol, 4.4, 0.8)
	await _until_cut(1.9)
	_tk_say("No road twice.")
	await _when(func(): return g.state == Game.State.WON, 8.0)
	_tk_say("Delivered.", 60.0, YELLOW)
	await _until_cut(1.0)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	_watch_stack = false
	# He takes it badly.
	_baron = {"mood": "panic", "t0": _t, "feet": Vector2(TK_X, 1400), "h": 800.0, "wash": Color(0.1, 0.07, 0.16, 0.6), "rise": 700.0,
		"say": "You DELIVERED it?!\nThat's harassment. You're BLOCKED!", "say_y": 520.0, "say_at": 0.35}
	Sfx.play("fail", 0.8, -3.0)
	_tk_say("He cried.", 60.0, Color.WHITE)
	await _until(_t + 0.5)
	_baron["mood"] = "cry"
	await _until_cut(0.8)
	_tk_say("He cried.\nHe has more jobs.", 60.0, Color.WHITE)
	await _until_cut(1.7)
	_baron = {}
	await _tk_end("Make him cry again.")


## The stamp of every "fail" ad: a red block slammed down over the board, askew.
func _draw_tk_stamp() -> void:
	if g == null or not is_instance_valid(g):
		return
	var ks := clampf((_t - float(_stamp["t0"])) / 0.14, 0.0, 1.0)
	var text := str(_stamp["text"])
	var bc := g.board.get_global_transform_with_canvas() * (g.board.size_px() / 2.0)
	draw_set_transform(bc, -0.14, Vector2.ONE * lerpf(2.4, 1.0, ks))
	var fw := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 170).x
	var r := Rect2(-fw / 2.0 - 60.0, -105, fw + 120.0, 210)
	DrawUtil.rrect(self, r.grow(14), Color(1, 1, 1, ks), 40)
	DrawUtil.rrect(self, r, Color(RED, ks), 32)
	draw_string(_font, Vector2(-fw / 2.0, 60), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 170, Color(1, 1, 1, ks))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 7. "NOOB vs PRO": the format most puzzle-game ads run on, with our game in it. Job 8: the Noob takes the
## route that looks right at every turn and gets stuck; the Pro draws the whole route in one line. (The format
## only: no made-up numbers, nothing like "99% fail".)
func _tk_noob() -> void:
	var grey := Color("a9bdd0")
	var wrong := _tiles_from(g.level.start, "DDDDLLUUR")
	_tk_say("NOOB\nThis looks easy.", 60.0, Color.WHITE, true, 84, TK_X, 880.0, grey)
	_watch_stack = true
	_roll(true)
	await _tk_drive(wrong.slice(0, 5), 1.1, 0.4)
	await _tk_drive(wrong.slice(4), 1.4, 0.45)
	_tk_crash(wrong)
	_stamp = {"t0": _t, "text": "FAIL"}
	_tk_say("NOOB\nOne left. No road.", 60.0, Color.WHITE, false, 84, TK_X, 880.0, grey)
	await _until_cut(1.5)
	# The Pro: the same job again (loaded off camera), in a faster van.
	_roll(false)
	_stamp = {}
	_punch = {}
	_marks.clear()
	_watch_stack = false
	Progress.momentum = 9
	await _tk_load(8, ["rocket_van", "lava", {}])
	_tk_say("PRO\nPlans the whole route.", 60.0, Color.WHITE, true, 84, TK_X, 880.0, YELLOW)
	_tk_cut_in()
	_watch_stack = true
	_stack_n = -1
	var sol: Array = g.solve_info["shortest"]
	await _tk_drive(sol, 3.2, 0.8)
	await _when(func(): return g.state == Game.State.WON, 6.0)
	_tk_say("PRO\nToo easy.", 60.0, Color.WHITE, false, 84, TK_X, 880.0, YELLOW)
	await _until_cut(1.0)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	_watch_stack = false
	_tk_say("Which one\nare you?")
	await _until_cut(1.9)
	await _tk_end("Prove it.")


## 8. "Wait for it...": the other format that travels, the satisfying run. Job 46 (ten packages on a board that
## fills the frame; a 8x12 one would be all small tiles): the whole route goes down as one line, and the van
## takes it all without a word.
func _tk_wait() -> void:
	# (A tall board: it gets the words' room too, and the words go over its top edge.)
	Progress.momentum = 9
	await _tk_load(46, ["zero", "lava", {"road": "road_cobbles"}])
	var sol: Array = g.solve_info["shortest"]
	_tk_say("One line.\nEvery package.", 60.0, YELLOW, true)
	_watch_stack = true
	_stack_n = -1
	_roll(true)
	_tk_drive(sol, 7.0, 2.2)
	await _until_cut(2.5)
	_tk_say("Wait for it...")
	await _when(func(): return g.state == Game.State.WON, 14.0)
	_tk_say("Clean.", 60.0, YELLOW)
	await _until_cut(0.9)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	_watch_stack = false
	_tk_say("Could you\nplan that?")
	await _until_cut(1.9)
	await _tk_end("Try it.")


## A title card in the studio's colours (StudioCard's dark and its juice): big cream words with a soft glow in
## the soup's colours, a line popping in every `gap` seconds, the glow breathing. `now`: all there at once.
func _tk_neon(lines: Array, px := 118, gap := 0.2, now := false) -> void:
	_neon = {"lines": lines, "t0": _t - (5.0 if now else 0.0), "px": px, "gap": gap}
	if not now:
		Sfx.play("whoosh", 1.1, -6.0)


func _draw_neon() -> void:
	var age := _t - float(_neon["t0"])
	draw_rect(Rect2(0, 0, 1080, 1920), StudioCard.BACKDROP)
	draw_circle(Vector2(TK_X, 800), 640.0, StudioCard.SPOT)
	draw_circle(Vector2(TK_X, 800), 400.0, StudioCard.SPOT_CORE)
	var lines: Array = _neon["lines"]
	var px: int = _neon["px"]
	var step := px * 1.3
	var y0 := 800.0 - step * (lines.size() - 1) / 2.0
	for i in lines.size():
		var la := age - i * float(_neon["gap"])
		if la < 0.0:
			continue
		var text := str(lines[i])
		var juice: Color = StudioCard.JUICE[i % StudioCard.JUICE.size()]
		var pulse := 0.5 + 0.5 * sin(_t * 4.6 + i * 1.4)
		var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var fit := minf(1.0, 880.0 / maxf(w, 1.0))
		draw_set_transform(Vector2(TK_X, y0 + i * step), 0.0, Vector2.ONE * _pop(la / 0.2) * fit)
		var p := Vector2(-w / 2.0, px * 0.35)
		# The glow: three soft rims of the line's colour, breathing; then the tube itself.
		for rim in [[0.5, 0.07], [0.3, 0.13], [0.13, 0.75]]:
			draw_string_outline(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(px * float(rim[0]) * (0.8 + 0.4 * pulse)), Color(juice, float(rim[1]) * (0.65 + 0.35 * pulse)))
		draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, StudioCard.LETTER.lerp(juice.lightened(0.6), 0.3))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _neon.has("foot"):
		var fa := clampf((age - 1.1) / 0.3, 0.0, 1.0)
		_center_text(str(_neon["foot"]), Vector2(TK_X, y0 + lines.size() * step + 30.0), 54, Color(StudioCard.LETTER, 0.85 * fa))


## 9. Steven's script (19 Nov), his words: "What do Billionaires hate? A little guy making it on his own" / the
## van cruising round a map / "Announcing a puzzle game from a one-person indie dev studio..." / a simpler
## level, the obvious way then the less obvious one, with "Deliver your packages in order to the right houses.
## Don't cross road you already tore up behind ya" over the top and bottom / "Keep up as the puzzles grow" / the
## pitch reel's list of road hazards / "Beat the billionaires, in game and in real life. Support indie games.
## Playtest LAST MILE!"
func _tk_indie() -> void:
	var sol: Array = g.solve_info["shortest"]
	_tk_neon(["What do", "billionaires", "hate?"], 150, 0.2, true)
	_roll(true)
	await _until_cut(1.3)
	# The answer lands on the van itself, out on a job (an edit to the script: no second card of words alone).
	_neon = {}
	_flash = 1.0
	Sfx.play("thunk", 1.0, 0.0)
	_tk_plate(["A little guy", "making it on his own."], TK_TEXT_Y, 78)
	_watch_stack = true
	_stack_n = -1
	await _tk_drive(sol, 3.2, 0.7)
	await _when(func(): return g.state == Game.State.WON, 6.0)
	await _until_cut(0.4)
	_watch_stack = false
	_plates.clear()
	# The announcement; job 8 loads behind it.
	_tk_neon(["Announcing", "a puzzle game", "from a one-person", "indie dev studio..."], 104, 0.3)
	var card_t := _t
	await _tk_load(8)
	await _until_cut(maxf(0.0, 2.3 - (_t - card_t)))
	_neon = {}
	_flash = 1.0
	Sfx.play("thunk", 1.0, 0.0)
	# The obvious way, and why it fails; then the less obvious one. His two lines over the top and the bottom.
	var wrong := _tiles_from(g.level.start, "DDDDLLUUR")
	_tk_plate(["Deliver your packages in order", "to the right houses."], TK_TEXT_Y, 58)
	_watch_stack = true
	_stack_n = -1
	# What "in order" means, on the board: each package's turn, then where the next one can go.
	_teach_on()
	await _until_cut(1.4)
	_tk_aim(1.5)
	await _until_cut(1.3)
	await _tk_drive(wrong.slice(0, 5), 1.6, 0.45)
	await _tk_drive(wrong.slice(4), 1.3, 0.45)
	_tk_crash(wrong)
	_tk_plate(["Don't cross road you already", "tore up behind ya."], 1405.0, 58)
	await _until_cut(1.5)
	g.board.clear_block()
	_marks.clear()
	await _tk_rewind(1, 4.0)
	_stack_n = -1
	_noted.clear()
	_not_yet = 0
	# (The bottom words go once they've been read: the last two deliveries happen right under them.)
	get_tree().create_timer(1.3).timeout.connect(func():
		if _plates.size() > 1:
			_plates.remove_at(1))
	await _tk_drive(g.solve_info["shortest"], 2.8, 0.7)
	await _when(func(): return g.state == Game.State.WON, 6.0)
	await _until_cut(0.7)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	_watch_stack = false
	_teach_off()
	# "Keep up as the puzzles grow", and everything the road adds.
	_plates.clear()
	_veil = 1.0
	_tk_neon(["Keep up", "as the puzzles", "grow"], 128)
	await _until_cut(1.4)
	_neon = {}
	_wall_area = Rect2(50, 170, 900, 1320)
	_wall_head = false
	_wall_t0 = _t
	var beat := _bar / 4.0
	var gaps := [1.5, 1.0, 1.0, 0.5, 0.5, 0.5, 0.5, 0.5, 0.25, 0.25, 0.25]
	for i in WALL_KINDS.size():
		_wall_add(WALL_KINDS[i])
		await _until(_t + beat * float(gaps[i]))
	await _until_cut(0.6)
	# The last word.
	for c in _wall:
		c["pic"].queue_free()
	_wall.clear()
	_wall_t0 = -1.0
	_tk_neon(["Beat the", "billionaires,", "in game and", "in real life."], 120, 0.22)
	await _until_cut(2.0)
	# One of his jobs, start to finish (Steven, 19 Nov: "show a billionaire level - intro through running away"):
	# the game's own scenes on job 6, as if for the first time, so he says who he is and what he's up to. He
	# laughs you in, the job gets delivered anyway, and he runs for it.
	_roll(false)
	_neon = {}
	_veil = 0.0
	BossIntro._seen[6] = true          # (his entrance comes on cue, not as the job loads)
	Progress.completed.erase(6)
	await _tk_load(6)
	_demo_keep_modal = true
	_keep_outro = true
	g._show_boss()
	_roll(true)
	await _until(_t + BossIntro.OPEN + 3.4)          # his opening, the lift, the laugh, the stamp, his line read
	if g.modal is BossIntro:
		g.modal._close()
	await _when(func(): return g.modal == null or not is_instance_valid(g.modal), 2.0)
	_tk_plate(["Deliver it anyway."], TK_TEXT_Y, 74)
	_watch_stack = true
	_stack_n = -1
	await _tk_drive(g.solve_info["shortest"], 3.6, 0.8)
	await _when(func(): return g.state == Game.State.WON, 8.0)
	_plates.clear()
	_watch_stack = false
	await _when(func(): return is_instance_valid(_outro), 5.0)
	if is_instance_valid(_outro):
		# (Until he's turned, run, and gone.)
		await _when(func(): return not is_instance_valid(_outro) or _outro._t >= _outro._run + 0.9, 14.0)          # (before "Tap to open!" comes up)
	if is_instance_valid(_outro):
		_outro.queue_free()
	g.process_mode = Node.PROCESS_MODE_DISABLED
	_keep_outro = false
	# (Steven, 19 Nov: "Make the end card say 'Play Now!'")
	_tk_neon(["Support", "indie games.", "LAST MILE", "Play Now!"], 136, 0.22)
	_stop_t = _t + 2.8
	await _until(_stop_t)
	finished.emit()


## Words in the studio's colours on a dark plate, over the game, centred on `y`.
func _tk_plate(lines: Array, y: float, px := 70) -> void:
	_plates.append({"lines": lines, "t0": _t, "y": y, "px": px})
	Sfx.play("pop", 0.8, -8.0)


func _draw_plate(pl: Dictionary) -> void:
	var lines: Array = pl["lines"]
	var px: int = pl["px"]
	var step := px * 1.22
	var w := 0.0
	for l in lines:
		w = maxf(w, _font.get_string_size(str(l), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var fit := minf(1.0, 860.0 / maxf(w, 1.0))
	var h := lines.size() * step + 44.0
	var k := _pop((_t - float(pl["t0"])) / 0.18)
	var c := Vector2(TK_X, float(pl["y"]))
	draw_set_transform(c, 0.0, Vector2.ONE * k * fit)
	var r := Rect2(-w / 2.0 - 46.0, -h / 2.0, w + 92.0, h)
	DrawUtil.rrect(self, Rect2(r.position + Vector2(0, 10), r.size), Color(0, 0, 0, 0.22), 40)
	DrawUtil.rrect(self, r, Color(StudioCard.BACKDROP, 0.93), 40)
	for i in lines.size():
		var text := str(lines[i])
		var juice: Color = StudioCard.JUICE[i % StudioCard.JUICE.size()]
		var pulse := 0.5 + 0.5 * sin(_t * 4.6 + i * 1.4)
		var lw := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var p := Vector2(-lw / 2.0, -h / 2.0 + 22.0 + px * 0.95 + i * step)
		for rim in [[0.42, 0.1], [0.16, 0.7]]:
			draw_string_outline(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(px * float(rim[0]) * (0.8 + 0.4 * pulse)), Color(juice, float(rim[1]) * (0.65 + 0.35 * pulse)))
		draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, StudioCard.LETTER.lerp(juice.lightened(0.6), 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---- the order the packages go out in, shown on the board

func _teach_on() -> void:
	_teach = true
	_fills_seen = []
	_noted = {}
	_not_yet = 2
	_qnum = {"t0": _t + 0.15, "base": g.stack_view.boxes.size()}


func _teach_off() -> void:
	_teach = false
	_qnum = {}
	_aim = {}


## Lines from the next package to every house it can go to, for `dur` seconds; those houses hop.
func _tk_aim(dur: float) -> void:
	_aim = {"t0": _t, "t1": _t + dur}
	var top := Sim.top_color(g.level, g.sim_state)
	for h in g.level.houses.size():
		if g.level.houses[h]["color"] == top and g.sim_state["fills"][h] < g.level.houses[h]["order"]:
			g.board.house_nodes[h].hop()
	Sfx.play("whoosh", 1.3, -8.0)


func _teach_tick() -> void:
	if not _teach or g == null or not is_instance_valid(g):
		return
	var fills: Array = g.sim_state["fills"]
	if _fills_seen.size() == fills.size():
		var done := 0
		for f in fills:
			done += int(f)
		for h in fills.size():
			if int(fills[h]) > int(_fills_seen[h]):
				# Delivered: its turn's number, over the house.
				_marks.append({"h": h, "glyph": str(done), "col": Palette.pkg(g.level.houses[h]["color"]), "t0": _t, "life": 1.2})
	_fills_seen = fills.duplicate()
	# A house the van is passing that wants a package, but not the one that's next: "Not yet".
	if _not_yet > 0 and g.state == Game.State.DRIVING:
		var top := Sim.top_color(g.level, g.sim_state)
		var at: Vector2i = g.route.back()
		for h in g.level.houses.size():
			var hd: Dictionary = g.level.houses[h]
			if _noted.has(h) or hd["color"] == top or fills[h] >= hd["order"]:
				continue
			var d: Vector2i = hd["pos"] - at
			if absi(d.x) + absi(d.y) == 1:
				_noted[h] = true
				_not_yet -= 1
				_marks.append({"h": h, "glyph": "Not yet", "col": Palette.pkg(hd["color"]), "t0": _t, "life": 1.1})
				break


## Each package in the line carries its turn: 1 on the next one out, then 2, 3...
func _draw_qnums() -> void:
	var sv := g.stack_view
	var n: int = sv.boxes.size()
	var base: int = _qnum["base"]
	for i in n:
		var turn := base - i
		var age := _t - float(_qnum["t0"]) - (n - 1 - i) * 0.13
		if age < 0.0 or not is_instance_valid(sv.boxes[i]):
			continue
		var xf: Transform2D = sv.boxes[i].get_global_transform_with_canvas()
		var px := int(sv.box * xf.get_scale().x * 0.62)
		_outlined(str(turn), xf.origin + Vector2(0, -2), px, Color.WHITE, INK, int(px * 0.3), 0.0, _pop(age / 0.2))


## Marching dashes from the next package to each house it can go to, in its colour.
func _draw_aim() -> void:
	var a := clampf((_t - float(_aim["t0"])) / 0.15, 0.0, 1.0) * clampf((float(_aim["t1"]) - _t) / 0.2, 0.0, 1.0)
	var from := _stack_top_pos()
	var top := Sim.top_color(g.level, g.sim_state)
	var col: Color = Palette.pkg(top)
	var xf := g.board.get_global_transform_with_canvas()
	for h in g.level.houses.size():
		if g.level.houses[h]["color"] != top or g.sim_state["fills"][h] >= g.level.houses[h]["order"]:
			continue
		var to: Vector2 = xf * g.board.house_nodes[h].position
		var dist := from.distance_to(to)
		var dir := (to - from) / maxf(dist, 1.0)
		var stop := dist - g.board.tile * xf.get_scale().x * 0.55
		var d := fmod(_t * 260.0, 52.0)
		while d < stop:
			var e := minf(d + 30.0, stop)
			draw_line(from + dir * d, from + dir * e, Color(1, 1, 1, a), 24.0, true)
			draw_line(from + dir * d, from + dir * e, Color(col.darkened(0.12), a), 14.0, true)
			d += 52.0
		var tip := from + dir * (stop + 26.0)
		var side := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([tip + dir * 8.0, tip - dir * 44.0 + side * 36.0, tip - dir * 44.0 - side * 36.0]), Color(1, 1, 1, a))
		draw_colored_polygon(PackedVector2Array([tip, tip - dir * 36.0 + side * 26.0, tip - dir * 36.0 - side * 26.0]), Color(col.darkened(0.12), a))
