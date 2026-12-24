class_name FriendDay
extends CanvasLayer
## One friend's daily (or my own, from my row on the board): their world at the top (their fire, and what
## they've done with it), their streak, the score and what made it badge by badge, Watch the run (RunWatch
## plays their recording), the reactions on it and the over-the-top ones to add (Friends.REACTIONS), and
## how much to hear about them (Friends.NOTIFY). Opened over FriendsCard from their row.
##
## The run can't be watched until this phone's had its own go at the day (the server says so: "locked"):
## their score and time show, their route doesn't.

signal closed
signal watch_pressed(info: Dictionary)
signal notify_changed(code: String, mode: String)
signal removed(code: String)

const SCENE_H := 380.0
const GREEN := Color("2f9e63")
const GOLD := Color("e0a420")

var day := 0
var row := {}                  # their row on the board
var unlocked := false

var _root: Control
var _list: Control
var _scene: FireScene
var _x: CloseX
var _watch: JuicyButton
var _t := 0.0
var _run := {}                 # what the server sent for their day (Friends.run)
var _state := "loading"        # loading, ready, locked, none, offline
var _reactions: Array = []
var _scroll := 0.0
var _content_h := 0.0
var _hits: Array = []
var _press_at := Vector2.INF
var _dragged := false
var _last_y := 0.0
var _closing := false
var _sent_at := -9.0           # when my reaction went (its chip pops)
var _confirm_remove := false
var _wide := false             # a sideways screen: their world down the left, the day on the right
var _pw := 1000.0              # the world's pane: how wide (upright: the card)
var _sh := SCENE_H             # ...and how tall its scene is


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiTheme.theme()
	_root.draw.connect(_draw_card)
	add_child(_root)
	_scene = FireScene.new()
	_scene.mode = "surround"          # (a wide, short strip: the fire to one side, their things along the rest)
	var v0 := get_viewport().get_visible_rect().size
	if v0.x > v0.y:
		_scene.mode = "stage"         # (sideways it's a tall pane: the fire in the middle, their things round it)
	_scene.world = _world()
	_root.add_child(_scene)
	_list = Control.new()
	_list.clip_contents = true
	_list.mouse_filter = Control.MOUSE_FILTER_STOP
	_list.draw.connect(_draw_list)
	_list.gui_input.connect(_on_list_input)
	_root.add_child(_list)
	_watch = JuicyButton.new()
	_watch.label = "Watch the run"
	_watch.icon_name = "play"
	_watch.bg = Color("4d8dff")
	_watch.fg = Color.WHITE
	_watch.font_px = 50
	_watch.pressed.connect(_on_watch)
	_root.add_child(_watch)
	_x = CloseX.new()
	_x.pressed.connect(_close)
	_root.add_child(_x)
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.15)
	_fetch()


func _me() -> bool:
	return bool(row.get("me", false))


func _code() -> String:
	return str(row.get("code", ""))


func _world() -> Dictionary:
	var w := FireWorld.clean((_run if _run.has("world") else row).get("world", {}))
	w["streak"] = int(row.get("streak", w["streak"]))
	return w


func _fetch() -> void:
	Friends.run(_root, _code(), day, func(status: int, d: Dictionary):
		if status == 200:
			_run = d
			_reactions = d.get("reactions", []) if d.get("reactions") is Array else []
			_state = "ready"
			_scene.world = _world()
			_scene.refresh()
		elif status == 403 and d.get("locked", false):
			_state = "locked"
		elif status == 404:
			_state = "none"
		else:
			_state = "offline")


func _close() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func():
		closed.emit()
		queue_free())


func _can_watch() -> bool:
	return _state == "ready" and RunWatch.trouble(_run, day) == ""


func _on_watch() -> void:
	if not _can_watch():
		return
	Sfx.play("click")
	var info := _run.duplicate()
	info["day"] = day
	info["me"] = _me()
	watch_pressed.emit(info)


func _react(kind: String) -> void:
	var mine := _my_reaction()
	var send := "" if mine == kind else kind
	Sfx.play("pop" if send != "" else "untick", 1.1)
	Sfx.haptic(18, 0.7, "friend_day:react")
	_sent_at = _t
	# (Shown at once; the server's list replaces it when it answers.)
	_reactions = _reactions.filter(func(r): return not (r is Dictionary and r.get("mine", false)))
	if send != "":
		_reactions.append({"code": Progress.friend_code, "name": Progress.friend_name, "kind": send, "mine": true})
	Friends.react(_root, _code(), day, send, func(status: int, d: Dictionary):
		if status == 200 and d.get("reactions") is Array:
			_reactions = d["reactions"])


func _my_reaction() -> String:
	for r in _reactions:
		if r is Dictionary and r.get("mine", false):
			return str(r.get("kind", ""))
	return ""


func _card_rect() -> Rect2:
	var v := _root.get_viewport_rect().size
	var ins := UiTheme.insets(_root.get_viewport())
	_wide = v.x > v.y
	if _wide:
		var sides := UiTheme.side_insets(_root.get_viewport())
		var wr := Rect2(50.0 + sides.x, ins.x + 34.0, v.x - 100.0 - sides.x - sides.y, v.y - ins.x - ins.y - 64.0)
		_pw = roundf(wr.size.x * 0.42)
		_sh = wr.size.y - 330.0
		return wr
	_pw = minf(1000.0, v.x - 40.0)
	_sh = SCENE_H
	var w := minf(1000.0, v.x - 40.0)
	var h := minf(1900.0, v.y - ins.x - ins.y - 60.0)
	if _content_h > 0.0:
		# As tall as what's on it (a locked day, or one with nothing to break down, is a short card).
		h = minf(h, SCENE_H + 150.0 + _content_h + (190.0 if _watch != null and _watch.visible else 40.0))
	return Rect2((v.x - w) / 2.0, ins.x + (v.y - ins.x - ins.y - h) / 2.0, w, h)


func _process(delta: float) -> void:
	_t += delta
	var r := _card_rect()
	_x.position = Vector2(r.end.x - _x.size.x + 22.0, r.position.y - 26.0)
	var area := Rect2(r.position, Vector2(_pw, _sh))
	if _scene.area != area:
		_scene.area = area
		_scene.bands = [Rect2(area.position.x + 24.0, area.position.y + 70.0, area.size.x - 48.0, area.size.y - 84.0)]
		_scene.refresh()
	var show_watch := _state == "ready" and not _me()
	_watch.visible = show_watch or (_me() and _can_watch())
	_watch.dim = not _can_watch()
	_watch.size = Vector2(_pw - 100.0, 130)
	_watch.position = Vector2(r.position.x + 50.0, r.end.y - 160.0)
	_watch.pivot_offset = _watch.size / 2.0
	var foot := 190.0 if _watch.visible else 30.0
	if _wide:
		_list.position = Vector2(r.position.x + _pw + 10.0, r.position.y + 56.0)
		_list.size = Vector2(r.size.x - _pw - 30.0, r.size.y - 76.0)
	else:
		_list.position = Vector2(r.position.x + 20.0, r.position.y + SCENE_H + 150.0)
		_list.size = Vector2(r.size.x - 40.0, r.size.y - SCENE_H - 150.0 - foot)
	var most := maxf(_content_h - _list.size.y, 0.0)
	if _press_at == Vector2.INF:
		_scroll = lerpf(_scroll, clampf(_scroll, 0.0, most), 0.3)
	_root.queue_redraw()
	_list.queue_redraw()


func _on_list_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press_at = e.position
			_last_y = e.position.y
			_dragged = false
		else:
			if not _dragged and _press_at != Vector2.INF:
				for h in _hits:
					if (h[0] as Rect2).has_point(e.position):
						(h[1] as Callable).call()
						break
			_press_at = Vector2.INF
	elif e is InputEventMouseMotion and _press_at != Vector2.INF:
		if absf(e.position.y - _press_at.y) > 18.0:
			_dragged = true
		if _dragged:
			_scroll -= e.position.y - _last_y       # (its own count: not every source of motion fills `relative`)
		_last_y = e.position.y
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll += 60.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0


func _text(ci: CanvasItem, text: String, at: Vector2, px: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	var f := UiTheme.font()
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > 0.0:
		tw = minf(tw, w)
	var x := at.x if align == HORIZONTAL_ALIGNMENT_LEFT else (at.x - tw / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else at.x - tw)
	ci.draw_string(f, Vector2(x, at.y + px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, w, px, col)


## The card: the world's frame at its top (FireScene draws inside it), then who it is.
func _draw_card() -> void:
	var v := _root.size
	_root.draw_rect(Rect2(Vector2.ZERO, v), Color(0.1, 0.08, 0.16, 0.78))
	var r := _card_rect()
	DrawUtil.rrect(_root, Rect2(r.position + Vector2(0, 14), r.size), Color(0, 0, 0, 0.3), 56)
	DrawUtil.rrect(_root, r, Palette.CARD, 56)
	# The scene's own sky sits in a rounded window: the card's colour under it at the foot.
	DrawUtil.rrect(_root, Rect2(r.position, Vector2(_pw, _sh)), Backdrop.TOP.lerp(Backdrop.BOTTOM, 0.4), 56)
	_root.draw_rect(Rect2(r.position.x, r.position.y + _sh - 60.0, _pw, 60.0), Backdrop.TOP.lerp(Backdrop.BOTTOM, 0.4))
	if _wide:
		_root.draw_rect(Rect2(r.position.x + _pw - 60.0, r.position.y, 60.0, _sh), Backdrop.TOP.lerp(Backdrop.BOTTOM, 0.4))
	var world := _world()
	var streak := int(row.get("streak", 0))
	var y := r.position.y + _sh + 52.0
	var x0 := r.position.x + 56.0
	_text(_root, str(row.get("name", "?")) + ("  (you)" if _me() else ""), Vector2(x0, y), 52, Palette.TEXT, HORIZONTAL_ALIGNMENT_LEFT, _pw - 400.0)
	var shown: Array = world["on"]
	var sub := "%s  ·  %s world" % [FireWorld.tier_name(streak), FireWorld.mood_name(FireWorld.mood(world), shown.size())]
	_text(_root, sub, Vector2(x0, y + 58.0), 30, Palette.TEXT_SOFT)
	# Streak, right: the flame and the count, the best under it.
	var rx := r.position.x + _pw - 56.0
	var sw := UiTheme.font().get_string_size(str(streak), HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
	_text(_root, str(streak), Vector2(rx, y), 60, Palette.ACCENT.darkened(0.1), HORIZONTAL_ALIGNMENT_RIGHT)
	Icons.draw(_root, "flame", Vector2(rx - sw - 40.0, y - 4.0), 60.0, Palette.ACCENT)
	_text(_root, "day streak  ·  best %d" % maxi(int(row.get("best", 0)), streak), Vector2(rx, y + 58.0), 28, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	_root.draw_line(Vector2(x0, y + 96.0), Vector2(rx, y + 96.0), Color(Palette.TEXT, 0.12), 4.0)
	if _watch.visible and not _can_watch() and _state == "ready":
		_text(_root, RunWatch.trouble(_run, day), Vector2(r.position.x + _pw / 2.0, _watch.position.y - 30.0), 26, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_list() -> void:
	_hits.clear()
	var w := _list.size.x
	var y := 16.0 - _scroll
	var state := str((_run if _state == "ready" else row).get("state", row.get("state", "none")))
	var data: Dictionary = _run if _state == "ready" else row
	var f := UiTheme.font()
	# The day's result.
	match state:
		"solved":
			var score := int(data.get("score", 0))
			_text(_list, str(score), Vector2(40.0, y + 60.0), 120, GOLD.darkened(0.12))
			var nw := f.get_string_size(str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 120).x
			_text(_list, "points", Vector2(56.0 + nw, y + 84.0), 32, Palette.TEXT_SOFT)
			var tries := int(data.get("tries", 1))
			_text(_list, Daily.clock(float(data.get("secs", 0.0))), Vector2(w - 40.0, y + 36.0), 56, Palette.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
			_text(_list, "first try" if tries <= 1 else "on try %d" % tries, Vector2(w - 40.0, y + 92.0), 32, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
			y += 150.0
		"missed":
			_text(_list, "Out of tries", Vector2(40.0, y + 50.0), 72, Palette.CRASH)
			_text(_list, "Six goes, no delivery. It happens to the best vans.", Vector2(40.0, y + 116.0), 30, Palette.TEXT_SOFT)
			y += 160.0
		"open":
			_text(_list, "On the road" + ".".repeat(1 + int(_t * 2.0) % 3), Vector2(40.0, y + 50.0), 60, Palette.TEXT)
			_text(_list, "Started today's, not finished yet.", Vector2(40.0, y + 110.0), 30, Palette.TEXT_SOFT)
			y += 150.0
		_:
			_text(_list, "Hasn't played yet", Vector2(40.0, y + 50.0), 60, Palette.TEXT)
			_text(_list, "Nothing to see for this daily. Yet.", Vector2(40.0, y + 110.0), 30, Palette.TEXT_SOFT)
			y += 150.0
	if _state == "loading":
		_text(_list, "Fetching their day" + ".".repeat(int(_t * 3.0) % 4), Vector2(w / 2.0, y + 40.0), 32, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		y += 90.0
	elif _state == "locked":
		var lock := Rect2(20.0, y, w - 40.0, 110.0)
		DrawUtil.rrect(_list, lock, Color(Palette.TEXT, 0.07), 30)
		Icons.draw(_list, "lock", lock.position + Vector2(60, 55), 54.0, Palette.TEXT_SOFT)
		_text(_list, "Finish this daily yourself to watch their run", Vector2(110.0, y + 38.0), 30, Palette.TEXT)
		_text(_list, "and see what it was made of. No peeking.", Vector2(110.0, y + 78.0), 28, Palette.TEXT_SOFT)
		y += 130.0
	elif _state == "offline":
		_text(_list, "Couldn't fetch the rest just now.", Vector2(w / 2.0, y + 40.0), 32, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		y += 90.0
	# The reactions on it, loudest thing on the card.
	if _state == "ready":
		if not _reactions.is_empty():
			_text(_list, "WHAT PEOPLE ARE SAYING", Vector2(30.0, y + 20.0), 28, Palette.TEXT_SOFT)
			y += 60.0
			for rc in _reactions:
				if not (rc is Dictionary):
					continue
				var rx: Array = Friends.reaction(str(rc.get("kind", "")))
				var col := Color(str(rx[3]))
				var mine := bool(rc.get("mine", false))
				var lines := f.get_multiline_string_size(str(rx[2]), HORIZONTAL_ALIGNMENT_LEFT, w - 150.0, 34).y
				var rr := Rect2(20.0, y, w - 40.0, lines + 74.0)
				var pop := 1.0 + (0.06 * clampf(1.0 - (_t - _sent_at) / 0.25, 0.0, 1.0) if mine else 0.0)
				if rr.end.y > -10.0 and rr.position.y < _list.size.y + 10.0:
					DrawUtil.rrect(_list, rr.grow(rr.size.y * (pop - 1.0)), Color(col, 0.16), 30)
					# (A speech bubble's tail, bottom left.)
					_list.draw_colored_polygon(PackedVector2Array([rr.position + Vector2(50, rr.size.y - 2.0), rr.position + Vector2(90, rr.size.y - 2.0), rr.position + Vector2(44, rr.size.y + 22.0)]), Color(col, 0.16))
					_text(_list, ("You" if mine else str(rc.get("name", "Someone"))).to_upper(), rr.position + Vector2(36, 34), 26, col.darkened(0.3))
					_list.draw_multiline_string(f, rr.position + Vector2(36, 82), str(rx[2]), HORIZONTAL_ALIGNMENT_LEFT, w - 150.0, 34, -1, Palette.TEXT)
				y += rr.size.y + 34.0
	# What the score was made of (their record's own points when their phone sent them).
	if _state == "ready" and state in ["solved", "missed"]:
		var rec := {"streak": int(data.get("streak", row.get("streak", 0))), "attempts": int(data.get("tries", 1))}
		var run: Dictionary = data.get("run", {}) if data.get("run") is Dictionary else {}
		if run.get("pts") is Dictionary:
			rec["pts"] = run["pts"]
			rec["rules"] = int(run.get("rules", 2))
		for id in data.get("badges", []):
			var b := Daily.badge(str(id), rec)
			var gold := int(b["pts"]) == 0
			var col := GOLD if gold else GREEN
			var rr := Rect2(20.0, y, w - 40.0, 62.0)
			if rr.end.y > -10.0 and rr.position.y < _list.size.y + 10.0:
				DrawUtil.rrect(_list, rr, Color(col, 0.13), 18)
				DrawUtil.rrect(_list, Rect2(rr.position, Vector2(10, rr.size.y)), col, 6)
				Daily.draw_badge_icon(_list, str(id), Vector2(rr.position.x + 52.0, rr.position.y + 31.0), 46.0, _t)
				_list.draw_string(f, Vector2(rr.position.x + 92.0, rr.position.y + 42.0), str(b["text"]), HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 210.0, 30, Palette.TEXT)
				if gold:
					Icons.star(_list, Vector2(rr.end.x - 40.0, rr.position.y + 31.0), 16.0, GOLD)
				else:
					_text(_list, "+%d" % int(b["pts"]), Vector2(rr.end.x - 22.0, rr.position.y + 31.0), 34, col, HORIZONTAL_ALIGNMENT_RIGHT)
			y += 70.0
		y += 20.0
	# Ten ways to say something about it.
	if _state == "ready":
		if not _me():
			_text(_list, "SAY SOMETHING. LOUDLY." if _my_reaction() == "" else "YOU SAID IT. (TAP AGAIN TO TAKE IT BACK.)", Vector2(30.0, y + 22.0), 28, Palette.TEXT_SOFT)
			y += 62.0
			var cw := (w - 60.0) / 2.0
			for i in Friends.REACTIONS.size():
				var rx: Array = Friends.REACTIONS[i]
				var col := Color(str(rx[3]))
				var on := _my_reaction() == str(rx[0])
				var rr := Rect2(20.0 + (i % 2) * (cw + 20.0), y + (i / 2) * 104.0, cw, 88.0)
				if rr.end.y > -10.0 and rr.position.y < _list.size.y + 10.0:
					DrawUtil.rrect(_list, Rect2(rr.position + Vector2(0, 6), rr.size), col.darkened(0.3), 28)
					DrawUtil.rrect(_list, rr, col if on else col.lerp(Palette.CARD, 0.25), 28)
					_text(_list, str(rx[1]), rr.get_center(), 32, Color.WHITE if col.get_luminance() < 0.62 else Color("2b2233"), HORIZONTAL_ALIGNMENT_CENTER, cw - 30.0)
					if on:
						_list.draw_arc(rr.get_center(), 1.0, 0.0, 0.1, 2, Color.WHITE, 1.0)
						DrawUtil.rrect(_list, Rect2(rr.position - Vector2(5, 5), rr.size + Vector2(10, 10)), Color(1, 1, 1, 0.0), 30)
						_list.draw_circle(rr.position + Vector2(rr.size.x - 24.0, 22.0), 16.0, Color.WHITE)
						_list.draw_polyline(PackedVector2Array([rr.position + Vector2(rr.size.x - 32.0, 22.0), rr.position + Vector2(rr.size.x - 26.0, 28.0), rr.position + Vector2(rr.size.x - 16.0, 15.0)]), GREEN, 5.0, true)
					_hits.append([rr, _react.bind(str(rx[0]))])
			y += ((Friends.REACTIONS.size() + 1) / 2) * 104.0 + 20.0
	# How much to hear about them, and the way out of the friendship.
	if not _me():
		_text(_list, "HEAR ABOUT THEIR DAILY", Vector2(30.0, y + 22.0), 28, Palette.TEXT_SOFT)
		y += 58.0
		var mode := str(row.get("notify", "all"))
		var sw := (w - 40.0) / 3.0
		DrawUtil.rrect(_list, Rect2(20.0, y, w - 40.0, 96.0), Color(Palette.TEXT, 0.08), 30)
		for i in Friends.NOTIFY.size():
			var n: Array = Friends.NOTIFY[i]
			var rr := Rect2(20.0 + i * sw, y, sw, 96.0)
			var on := mode == str(n[0])
			if on:
				DrawUtil.rrect(_list, rr.grow(-8.0), Palette.GOOD if i < 2 else Palette.TEXT_SOFT, 24)
			_text(_list, str(n[1]), rr.get_center(), 30, Color.WHITE if on else Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER, sw - 20.0)
			_hits.append([rr, func():
				row["notify"] = str(n[0])
				notify_changed.emit(_code(), str(n[0]))])
		y += 110.0
		for n in Friends.NOTIFY:
			if mode == str(n[0]):
				_text(_list, str(n[2]), Vector2(w / 2.0, y + 14.0), 26, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		y += 70.0
		var rm := Rect2(w / 2.0 - 220.0, y, 440.0, 70.0)
		_text(_list, "Tap again to unfriend %s" % str(row.get("name", "them")) if _confirm_remove else "Remove friend", rm.get_center(), 28,
			Palette.CRASH if _confirm_remove else Color(Palette.TEXT_SOFT, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
		_hits.append([rm, func():
			if not _confirm_remove:
				_confirm_remove = true
				Sfx.play("untick")
				return
			Sfx.play("click")
			Friends.remove(_root, _code(), func(_s: int, _d: Dictionary):
				removed.emit(_code())
				_close())])
		y += 90.0
	_content_h = y + _scroll + 20.0
