class_name RunWatch
extends Node
## A friend's daily, played back: every try they had, in order, on the real board (a Game in its watch
## form: Game.watch), from the recording their phone kept (Progress.daily_rec). No waiting while they
## thought: the van just goes, and the odometer rolls to the day's clock at each move, so how long they sat
## there still shows. Undos blink back; a retry starts the board afresh. When the last try's done (or Skip
## is tapped), `finished`: their card comes up.
##
## It lives in Main, above the Game it drives (each try gets a fresh Game, as a real retry does). While it's
## alive Progress.watching is on: nothing the watched game does is this phone's play.

signal finished
signal left

var main: Node
var day := 0
## What the server sent for the friend's day: {name, code, world, run, state, score, secs, tries, badges, streak}.
var info := {}
var game: Game

var _try := 0
var _gen := 0              # goes up whenever the game under it is replaced, or the watch ends
var _bar: CanvasLayer
var _note: Control
var _skip: JuicyButton
var _clock := 0.0
var _over := false


## Why this recording can't be played here ("" if it can): none sent, or made on another build's puzzle.
static func trouble(info: Dictionary, day: int) -> String:
	var run = info.get("run")
	if not (run is Dictionary) or not (run.get("tries") is Array) or (run["tries"] as Array).is_empty():
		return "No recording of this one."
	var lv := Daily.puzzle_for(day)
	if lv == null or int(run.get("n", -1)) != Daily.number(day) or int(run.get("fp", 0)) != lv.fp:
		return "They played a different version of this puzzle. Update the game to watch it."
	return ""


func _ready() -> void:
	Progress.watching = true
	LevelStats.muted = true
	_bar = CanvasLayer.new()
	_bar.layer = 60
	add_child(_bar)
	_note = Control.new()
	_note.set_anchors_preset(Control.PRESET_FULL_RECT)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.theme = UiTheme.theme()
	_note.draw.connect(_draw_note)
	_bar.add_child(_note)
	_skip = JuicyButton.new()
	_skip.label = "Skip to the end"
	_skip.icon_name = "next"
	_skip.bg = Palette.SURFACE
	_skip.fg = Palette.TEXT
	_skip.font_px = 38
	_skip.pressed.connect(func():
		Sfx.play("click")
		_end())
	_note.add_child(_skip)
	_open(0)


func _exit_tree() -> void:
	_gen += 1
	Progress.watching = false
	LevelStats.muted = false


func tries() -> Array:
	return (info.get("run", {}) as Dictionary).get("tries", [])


func _open(i: int) -> void:
	_try = i
	_gen += 1
	game = main.start_watch(self)
	game.daily_menu_requested.connect(leave)
	game.menu_requested.connect(leave)
	_play(_gen)


## Out by the game's own back ribbon.
func leave() -> void:
	if _over:
		return
	_over = true
	_gen += 1
	left.emit()


func _end() -> void:
	if _over:
		return
	_over = true
	_gen += 1
	_skip.visible = false
	finished.emit()


func _live(gen: int) -> bool:
	return gen == _gen and is_inside_tree() and is_instance_valid(game) and game.is_inside_tree()


## Wait for the board to come to rest (the drive done, what it set off landed), or `most` seconds.
func _rest(gen: int, most := 40.0) -> void:
	var t := 0.0
	while _live(gen) and t < most:
		await get_tree().process_frame
		if not _live(gen):
			return
		t += get_process_delta_time()
		if game.state in [Game.State.IDLE, Game.State.FAILED, Game.State.WON] and game._now() >= game._effects_end:
			return


func _wait(gen: int, secs: float) -> void:
	await get_tree().create_timer(secs).timeout
	if not _live(gen):
		return


func _play(gen: int) -> void:
	await get_tree().process_frame
	if not _live(gen):
		return
	game.actions.visible = false
	if game.gas_chip:
		game.gas_chip.visible = false
	var evs: Array = tries()[_try] if _try < tries().size() and tries()[_try] is Array else []
	if game.odometer:
		game.odometer.shown = _clock
	await _wait(gen, 1.0 if _try == 0 else 0.7)
	for ev in evs:
		if not _live(gen):
			return
		if not (ev is Array) or ev.size() < 2:
			continue
		_clock = maxf(float(ev[1]), _clock)
		if game.odometer:
			game.odometer.shown = _clock
		match str(ev[0]):
			"d":
				if game.state != Game.State.IDLE:
					break
				game._begin_plan()
				var fits := true
				for k in range(2, ev.size() - 1, 2):
					var t := game.level.local(Vector2i(int(ev[k]), int(ev[k + 1])))      # (recorded as written)
					if not Sim.can_extend(game.level, game.route + game.seg.slice(1), t, game.seg_states.back()):
						fits = false
						break
					game._extend(t)
				if not fits or game.seg.size() < 2:
					# (It doesn't fit this board: stop here rather than drive through a wall.)
					game.seg = []
					game.seg_states = []
					game.state = Game.State.IDLE
					game.board.show_path([])
					break
				game._drive()
				await _rest(gen)
			"l":
				if game.state == Game.State.IDLE and game.use_locker():
					await _wait(gen, 0.5)
					await _rest(gen, 6.0)
			"u":
				if ev.size() >= 5 and game.state in [Game.State.IDLE, Game.State.FAILED]:
					game.watch_undo(int(ev[2]), ev[3], int(ev[4]))
					await _wait(gen, 0.45)
	if not _live(gen):
		return
	if _try + 1 < tries().size():
		# That try's over: a beat on how it ended, then the next one on a fresh board.
		await _wait(gen, 1.3 if game.state == Game.State.FAILED else 0.8)
		if _live(gen):
			Sfx.play("rewind", 0.9, -4.0)
			_open(_try + 1)
	else:
		var total := float((info.get("run", {}) as Dictionary).get("secs", _clock))
		_clock = maxf(_clock, total)
		if game.odometer:
			game.odometer.shown = _clock
		await _wait(gen, 2.2 if game.state == Game.State.WON else 1.6)
		if _live(gen):
			_end()


func _process(_delta: float) -> void:
	if _over or not is_instance_valid(game) or not game.is_inside_tree():
		return
	var vp := _note.size
	var ins := UiTheme.insets(_note.get_viewport())
	if Progress.landscape:
		# Sideways the board has the screen's whole height: Skip and the note keep to the right-hand column,
		# where Hint and Undo would be.
		var col := _land_col()
		_skip.label = "Skip to the end" if col.size.x >= 400.0 else "Skip"
		_skip.size = Vector2(col.size.x, 104)
		_skip.position = Vector2(col.position.x, col.end.y - 104.0)
	else:
		_skip.label = "Skip to the end"
		_skip.size = Vector2(430, 104)
		_skip.position = Vector2(vp.x - 40.0 - _skip.size.x, vp.y - ins.y - 40.0 - _skip.size.y)
	_note.queue_redraw()


## Sideways: the foot of the right-hand column (the note over Skip).
func _land_col() -> Rect2:
	var vp := _note.size
	var ins := UiTheme.insets(_note.get_viewport())
	var sides := UiTheme.side_insets(_note.get_viewport())
	var w: float = game._side_cols().y - 64.0
	return Rect2(vp.x - sides.y - 28.0 - w, vp.y - ins.y - 28.0 - 224.0, w, 224.0)


## Bottom left, where the buttons would be: whose run this is, and which try.
func _draw_note() -> void:
	if _over:
		return
	var vp := _note.size
	var ins := UiTheme.insets(_note.get_viewport())
	var f := UiTheme.font()
	var n := tries().size()
	var name := str(info.get("name", "A friend"))
	var y := vp.y - ins.y - 40.0 - 104.0
	var w := vp.x - 80.0 - 430.0 - 24.0
	var r := Rect2(40.0, y, w, 104.0)
	if Progress.landscape:
		var col := _land_col()
		w = col.size.x
		r = Rect2(col.position, Vector2(w, 104.0))
	DrawUtil.rrect(_note, Rect2(r.position + Vector2(0, 6), r.size), Color(0, 0, 0, 0.16), 30)
	DrawUtil.rrect(_note, r, Palette.CARD, 30)
	Icons.draw(_note, "eye", r.position + Vector2(52, 52), 50.0, Palette.ACCENT)
	_note.draw_string(f, r.position + Vector2(96, 46), name, HORIZONTAL_ALIGNMENT_LEFT, w - 110.0, 34, Palette.TEXT)
	_note.draw_string(f, r.position + Vector2(96, 84), "Try %d of %d" % [_try + 1, n], HORIZONTAL_ALIGNMENT_LEFT, w - 110.0, 28, Palette.TEXT_SOFT)
