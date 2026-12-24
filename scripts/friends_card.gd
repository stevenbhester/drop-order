class_name FriendsCard
extends CanvasLayer
## Friends, on one card: the day's leaderboard (you and everyone you've added: score, time, tries, streak,
## and a little of each one's fire), adding a friend by code, how much to hear about each friend, the bell
## (reactions left on your dailies, friends' results, new friends), and a friend's day (FriendDay, opened
## from their row). Once there's a friend, this is what Stats opens on; "Everyone" on it is the day's
## numbers for all players (DailyStats), as before.
##
## The first time it's opened this phone gets its profile (a code and a name: Friends.me).

signal closed
## A friend's run to watch: the host puts its cards away and plays it (Main.watch_friend).
signal watch_pressed(info: Dictionary)

const ROW_H := 164.0
const HEAD := 250.0
const FOOT := 190.0
const MEDALS := [Color("f6b93b"), Color("b8c2cc"), Color("cd8a52")]

var day := 0
## Open straight onto this friend's day (coming back from watching their run).
var open_code := ""

var _root: Control
var _list: Control
var _view := "board"            # board, add, added, name, bell
var _t := 0.0
var _board := {}
var _load := "loading"          # loading, ready, offline
var _msg := ""                  # under the code box: why it didn't work
var _busy := false
var _added := {}                # the friend just added ({code, name}), for the "how much to hear" step
var _scroll := 0.0
var _content_h := 0.0
var _hits: Array = []           # [Rect2 in _list's space, Callable]: what a tap on the list does
var _press_at := Vector2.INF
var _dragged := false
var _last_y := 0.0
var _closing := false
var _rise := 0.0
var _child: Node                # a card over this one (a friend's day, or everyone's stats)
var _wide := false              # a sideways screen: one bar along the top, the board in two columns
var _head := HEAD               # room for the title (sideways: the bar)
var _foot := FOOT               # ...and for the buttons at the foot (sideways: none, they're in the bar)

var _x: CloseX
var _bell: JuicyButton
var _add: JuicyButton
var _everyone: JuicyButton
var _back: JuicyButton
var _go: JuicyButton
var _paste: JuicyButton
var _share: JuicyButton
var _code_in: LineEdit
var _name_in: LineEdit


## Open it over `host` (a screen, or a game's overlay): a friend's run asked for from it goes to Main.
static func open(host: Node, on_day: int, code := "") -> FriendsCard:
	var card := FriendsCard.new()
	card.day = on_day
	card.open_code = code
	card.watch_pressed.connect(func(info: Dictionary):
		var main := host.get_tree().get_first_node_in_group("main")
		if main:
			main.watch_from_friends(on_day, info))
	host.add_child(card)
	return card


func _ready() -> void:
	layer = 80
	if day <= 0:
		day = Daily.today()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiTheme.theme()
	_root.draw.connect(_draw_card)
	add_child(_root)
	_list = Control.new()
	_list.clip_contents = true
	_list.mouse_filter = Control.MOUSE_FILTER_STOP
	_list.draw.connect(_draw_list)
	_list.gui_input.connect(_on_list_input)
	_root.add_child(_list)
	_x = CloseX.new()
	_x.pressed.connect(_close)
	_root.add_child(_x)
	_bell = _button("", "bell", Palette.SURFACE, Palette.TEXT, 40)
	_bell.pressed.connect(func(): _go_to("bell"))
	_add = _button("Add a friend", "plus", Palette.GOOD, Color.WHITE, 44)
	_add.pressed.connect(func(): _go_to("add"))
	_everyone = _button("Everyone", "grid", Palette.SURFACE, Palette.TEXT, 40)
	_everyone.pressed.connect(_open_everyone)
	_back = _button("Back", "left", Palette.SURFACE, Palette.TEXT, 40)
	_back.pressed.connect(func(): _go_to("board"))
	_go = _button("Add", "plus", Palette.GOOD, Color.WHITE, 46)
	_go.pressed.connect(_submit)
	_paste = _button("Paste", "", Palette.SURFACE, Palette.TEXT, 38)
	_paste.pressed.connect(func():
		Sfx.play("click")
		var clip := DisplayServer.clipboard_get()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--paste="):
				clip = a.trim_prefix("--paste=")          # (debug: what Paste gives, without touching the clipboard)
		_code_in.text = Friends.tidy_code(clip)
		_code_in.caret_column = _code_in.text.length())
	_share = _button("Send my code", "share", Color("4d8dff"), Color.WHITE, 40)
	_share.pressed.connect(_share_code)
	_code_in = _line("ABC234", 6, 84)
	_code_in.text_changed.connect(func(text: String):
		var tidy := Friends.tidy_code(text)
		if tidy != text:
			_code_in.text = tidy
			_code_in.caret_column = tidy.length()
		_msg = "")
	_code_in.text_submitted.connect(func(_text: String): _submit())
	_name_in = _line("Your name", Friends.NAME_MAX, 56)
	_name_in.text_submitted.connect(func(_text: String): _submit())
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.15)
	# What's kept from the last look shows at once; the server's answer replaces it.
	if Progress.friends_board.get("day", "") == Daily.key(day):
		_board = Progress.friends_board
	_refresh()
	Friends.bell(_root, func(_c: int, _d: Dictionary): pass)
	if open_code != "":
		_open_friend_code.call_deferred(open_code)


func _button(text: String, icon: String, bg: Color, fg: Color, px: int) -> JuicyButton:
	var b := JuicyButton.new()
	b.label = text
	b.icon_name = icon
	b.bg = bg
	b.fg = fg
	b.font_px = px
	_root.add_child(b)
	return b


func _line(hint: String, most: int, px: int) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.max_length = most
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_size_override("font_size", px)
	e.add_theme_color_override("font_color", Palette.TEXT)
	e.add_theme_color_override("font_placeholder_color", Color(Palette.TEXT_SOFT, 0.5))
	e.add_theme_color_override("caret_color", Palette.ACCENT)
	e.add_theme_constant_override("caret_width", 6)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.SURFACE
	sb.set_corner_radius_all(30)
	sb.set_content_margin_all(22)
	sb.border_color = Color(Palette.TEXT, 0.15)
	sb.set_border_width_all(4)
	e.add_theme_stylebox_override("normal", sb)
	var sf := sb.duplicate() as StyleBoxFlat
	sf.border_color = Palette.ACCENT
	e.add_theme_stylebox_override("focus", sf)
	e.visible = false
	_root.add_child(e)
	return e


## The profile (made on the first look) and the day's board.
func _refresh() -> void:
	if not Friends.on():
		_load = "offline"
		return
	var fetch := func():
		Friends.board(_root, day, func(code: int, d: Dictionary):
			if code == 200 and d.get("rows") is Array:
				_board = d
				_load = "ready"
			elif _board.is_empty():
				_load = "offline")
	if Friends.has_profile():
		fetch.call()
	else:
		Friends.me(_root, func(code: int, _d: Dictionary):
			if code == 200:
				Friends.publish(day)       # (a day already played before the profile was made: its run goes up now)
				fetch.call()
			else:
				_load = "offline")


## The board's rows. My own row shows what this phone knows (its streak and world now), not what the server
## last heard.
func _rows() -> Array:
	var rows: Array = _board.get("rows", []) if _board.get("rows") is Array else []
	for row in rows:
		if row is Dictionary and row.get("me", false):
			row["streak"] = Progress.streak(day)
			row["best"] = maxi(Progress.best_streak, int(row.get("best", 0)))
			row["world"] = Progress.fire_world(day)
	return rows


func _friend_count() -> int:
	var n := 0
	for row in _rows():
		if not row.get("me", false):
			n += 1
	return n


func _go_to(view: String) -> void:
	Sfx.play("click")
	DisplayServer.virtual_keyboard_hide()
	_view = view
	_scroll = 0.0
	_msg = ""
	_busy = false
	if view == "add":
		_code_in.text = ""
		_code_in.grab_focus.call_deferred()
	elif view == "name":
		_name_in.text = Progress.friend_name
		_name_in.grab_focus.call_deferred()
		_name_in.select_all.call_deferred()
	elif view == "bell":
		Friends.bell_looked()


func _close() -> void:
	if _closing:
		return
	_closing = true
	DisplayServer.virtual_keyboard_hide()
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func():
		closed.emit()
		queue_free())


func _share_code() -> void:
	Sfx.play("click")
	var text := "Add me on Last Mile! My friend code is %s. (Daily screen, Friends, Add a friend.)" % Friends.pretty_code(Progress.friend_code)
	if not ShareSheet.open(text):
		DisplayServer.clipboard_set(Friends.pretty_code(Progress.friend_code))
		_msg = "Copied your code."


## Add (the code typed) or Save (the name typed).
func _submit() -> void:
	if _busy:
		return
	if _view == "name":
		var name := _name_in.text.strip_edges()
		if name == "":
			return
		_busy = true
		Friends.me(_root, func(code: int, _d: Dictionary):
			_busy = false
			if code == 200:
				_go_to("board")
				_refresh()
			else:
				_msg = "Couldn't save that just now.", name, false)
		return
	var code := Friends.tidy_code(_code_in.text)
	if code.length() != 6:
		_msg = "A code is six letters and numbers."
		return
	if code == Progress.friend_code:
		_msg = "That's your own code. Flattering, though."
		return
	_busy = true
	Sfx.play("click")
	Friends.add(_root, code, func(status: int, d: Dictionary):
		_busy = false
		if status == 200 and d.get("friend") is Dictionary:
			DisplayServer.virtual_keyboard_hide()
			_added = d["friend"]
			_view = "added"
			Sfx.play("win", 1.2, -6.0)
			Sfx.haptic(25, 0.8, "friends:add")
			_refresh()
		elif status == 404:
			_msg = "Nobody has that code. Check it with them?"
		elif status == 0:
			_msg = "Couldn't reach the server. Try again in a bit."
		else:
			_msg = str(d.get("error", "That didn't work. Try again?")))


func _set_notify(code: String, mode: String) -> void:
	Sfx.play("click", 1.1)
	for row in _rows():
		if str(row.get("code", "")) == code:
			row["notify"] = mode
	Friends.notify(_root, code, mode, func(_c: int, _d: Dictionary):
		# (The kept board has the new choice: iOS is asked now if this is the first friend to hear about.)
		Progress.friends_notify(code, mode)
		Notify.refresh(Progress)
		Friends.push_sync())


## Everyone's numbers for the day (DailyStats), over this card.
func _open_everyone() -> void:
	Sfx.play("click")
	var st := DailyStats.new()
	st.day = day
	st.layer = layer + 2
	_child = st
	PortraitHost.cards(self, layer + 2).add_child(st)


func _open_friend_code(code: String) -> void:
	for row in _rows():
		if str(row.get("code", "")) == code:
			_open_friend(row)
			return
	# (The board's not in yet: once it is.)
	Friends.board(_root, day, func(status: int, d: Dictionary):
		if status == 200 and d.get("rows") is Array:
			_board = d
			_load = "ready"
			for row in _rows():
				if str(row.get("code", "")) == code:
					_open_friend(row))


## A friend's day (or my own), over this card.
func _open_friend(row: Dictionary) -> void:
	if _child != null and is_instance_valid(_child):
		return
	Sfx.play("click")
	var fd := FriendDay.new()
	fd.day = day
	fd.row = row
	fd.unlocked = bool(_board.get("unlocked", false))
	fd.layer = layer + 2
	fd.watch_pressed.connect(func(info: Dictionary): watch_pressed.emit(info))
	fd.notify_changed.connect(_set_notify)
	fd.removed.connect(func(_code: String):
		_refresh())
	_child = fd
	add_child(fd)


var _h := 0.0


func _card_rect() -> Rect2:
	var v := _root.get_viewport_rect().size
	var ins := UiTheme.insets(_root.get_viewport())
	_wide = v.x > v.y
	_head = 170.0 if _wide else HEAD
	_foot = 30.0 if _wide else FOOT
	if _wide:
		# Sideways: nearly the whole screen, and what's typed into sits at the top, clear of the keyboard.
		var sides := UiTheme.side_insets(_root.get_viewport())
		_rise = 0.0
		return Rect2(50.0 + sides.x, ins.x + 34.0, v.x - 100.0 - sides.x - sides.y, v.y - ins.x - ins.y - 64.0)
	var w := minf(1000.0, v.x - 40.0)
	# (Each view is as tall as what's in it: the board and the bell get the room, the rest sit snug.)
	var want: float = {"add": 1170.0, "added": 1280.0}.get(_view, 1560.0)
	_h = want if _h <= 0.0 else lerpf(_h, want, 0.35)
	var h := minf(_h, v.y - ins.x - ins.y - 60.0)
	var r := Rect2((v.x - w) / 2.0, ins.x + (v.y - ins.x - ins.y - h) / 2.0, w, h)
	# Typing: up above the keyboard.
	var kb := 0.0
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) and (_view == "add" or _view == "name"):
		var screen_h := float(DisplayServer.window_get_size().y)
		if screen_h > 0.0:
			kb = DisplayServer.virtual_keyboard_get_height() * v.y / screen_h
	_rise = lerpf(_rise, kb, 0.3)
	if _rise > 1.0:
		r.size.y = minf(r.size.y, maxf(v.y - _rise - ins.x - 40.0, 700.0))
		r.position.y = maxf(ins.x + 20.0, v.y - _rise - r.size.y - 20.0)
	return r


func _process(delta: float) -> void:
	_t += delta
	var r := _card_rect()
	var board := _view == "board"
	var typing := _view == "add" or _view == "name"
	_x.position = Vector2(r.end.x - _x.size.x + 22.0, r.position.y - 26.0)
	_list.position = Vector2(r.position.x + 20.0, r.position.y + _head)
	_list.size = Vector2(r.size.x - 40.0, r.size.y - _head - _foot)
	_list.visible = not typing and _view != "added"
	var fy := r.end.y - FOOT + 34.0
	# The board's foot: Add a friend (big), Everyone beside it; the bell up by the title.
	_add.visible = board
	_everyone.visible = board
	_bell.visible = board
	var ew := floorf((r.size.x - 100.0) * 0.36)
	_everyone.size = Vector2(ew, 124)
	_everyone.position = Vector2(r.position.x + 40.0, fy)
	_add.size = Vector2(r.size.x - 100.0 - ew, 124)
	_add.position = Vector2(r.position.x + 60.0 + ew, fy)
	_bell.size = Vector2(110, 110)
	_bell.position = Vector2(r.end.x - 250.0, r.position.y + 44.0)
	var unseen := Friends.unseen()
	_bell.badge = str(unseen) if unseen > 0 else ""
	if unseen > 0 and int(_t * 2.0) != int((_t - delta) * 2.0) and int(_t) % 4 == 0:
		_bell.wiggle()
	# Other views: Back at the foot; typing ones have their box and buttons.
	_back.visible = not board and _view != "added"
	_back.size = Vector2(260, 116)
	_back.position = Vector2(r.position.x + 40.0, fy + 4.0)
	_code_in.visible = _view == "add"
	_paste.visible = _view == "add"
	_share.visible = _view == "add"
	_name_in.visible = _view == "name"
	_go.visible = typing
	_go.label = "Add" if _view == "add" else "Save"
	_go.icon_name = "plus" if _view == "add" else ""
	_go.dim = _busy
	_go.size = Vector2(r.size.x - 360.0, 116)
	_go.position = Vector2(r.position.x + 320.0, fy + 4.0)
	_code_in.size = Vector2(r.size.x - 360.0, 150)
	_code_in.position = Vector2(r.position.x + 60.0, r.position.y + HEAD + 30.0)
	_paste.size = Vector2(220, 130)
	_paste.position = Vector2(r.end.x - 280.0, r.position.y + HEAD + 40.0)
	_name_in.size = Vector2(r.size.x - 120.0, 130)
	_name_in.position = Vector2(r.position.x + 60.0, r.position.y + HEAD + 30.0)
	_share.size = Vector2(r.size.x - 120.0, 116)
	_share.position = Vector2(r.position.x + 60.0, fy - 150.0)
	if _wide:
		_place_wide(r)
	for b in [_add, _everyone, _back, _go, _paste, _share, _bell]:
		b.pivot_offset = b.size / 2.0
	# The list springs back inside its ends.
	var most := maxf(_content_h - _list.size.y, 0.0)
	if _press_at == Vector2.INF:
		_scroll = lerpf(_scroll, clampf(_scroll, 0.0, most), 0.3)
	_root.queue_redraw()
	_list.queue_redraw()


## Sideways: the board's buttons in the bar along the top; a typing view's box top left, its buttons under it,
## and what goes with it (your own code) on the right.
func _place_wide(r: Rect2) -> void:
	var by := r.position.y + 34.0
	var right := r.end.x - 120.0          # (the X sits on the corner)
	_add.size = Vector2(430, 104)
	_add.position = Vector2(right - 430.0, by)
	_everyone.size = Vector2(300, 104)
	_everyone.position = Vector2(_add.position.x - 320.0, by)
	_bell.size = Vector2(104, 104)
	_bell.position = Vector2(_everyone.position.x - 124.0, by)
	_back.size = Vector2(260, 104)
	_back.position = Vector2(right - 260.0, by)
	var half := r.size.x / 2.0
	var top := r.position.y + _head + 24.0
	_code_in.size = Vector2(half - 330.0, 150)
	_code_in.position = Vector2(r.position.x + 60.0, top)
	_paste.size = Vector2(220, 130)
	_paste.position = Vector2(r.position.x + half - 250.0, top + 10.0)
	_name_in.size = Vector2(half - 90.0, 130)
	_name_in.position = Vector2(r.position.x + 60.0, top)
	_go.size = Vector2(half - 90.0, 116)
	_go.position = Vector2(r.position.x + 60.0, top + (236.0 if _view == "add" else 160.0))
	_share.size = Vector2(half - 110.0, 116)
	_share.position = Vector2(r.position.x + half + 50.0, top + 250.0 + 84.0)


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


## The card, its title, and whatever isn't the scrolling list.
func _draw_card() -> void:
	var v := _root.size
	_root.draw_rect(Rect2(Vector2.ZERO, v), Color(0.1, 0.08, 0.16, 0.72))
	var r := _card_rect()
	DrawUtil.rrect(_root, Rect2(r.position + Vector2(0, 14), r.size), Color(0, 0, 0, 0.3), 56)
	DrawUtil.rrect(_root, r, Palette.CARD, 56)
	var x0 := r.position.x + 56.0
	var y := r.position.y + (62.0 if _wide else 84.0)
	var titles := {"board": "FRIENDS", "add": "ADD A FRIEND", "added": "FRIENDS!", "name": "YOUR NAME", "bell": "THE BELL"}
	Icons.draw(_root, "bell" if _view == "bell" else "people", Vector2(x0 + 30.0, y), 64.0, Palette.ACCENT)
	_text(_root, str(titles[_view]), Vector2(x0 + 84.0, y), 46, Palette.TEXT)
	var lv := Daily.puzzle_for(day)
	var sub := "Daily #%d%s" % [Daily.number(day), ("  ·  “%s”" % lv.title) if lv and lv.title != "" else ""]
	match _view:
		"add":
			sub = "Type their code, or send them yours."
		"name":
			sub = "What friends see on their board."
		"bell":
			sub = "What's happened since you last looked."
		"added":
			sub = ""
	_text(_root, sub, Vector2(x0, y + (62.0 if _wide else 74.0)), 32, Palette.TEXT_SOFT)
	_root.draw_line(Vector2(x0, r.position.y + _head - 26.0), Vector2(r.end.x - 56.0, r.position.y + _head - 26.0), Color(Palette.TEXT, 0.12), 4.0)
	var cx := r.get_center().x
	if _wide and _view in ["add", "name"]:
		_draw_typing_wide(r)
		return
	match _view:
		"add":
			var top := r.position.y + HEAD + 210.0
			if _msg != "":
				_text(_root, _msg, Vector2(cx, top), 34, Palette.ACCENT.darkened(0.15), HORIZONTAL_ALIGNMENT_CENTER)
			# My own code, big, to read out or send.
			var box := Rect2(r.position.x + 60.0, top + 60.0, r.size.x - 120.0, 250.0)
			if box.end.y < _share.position.y - 20.0:
				DrawUtil.rrect(_root, box, Color(Palette.ACCENT, 0.1), 36)
				_text(_root, "YOUR CODE", Vector2(cx, box.position.y + 50.0), 30, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
				_text(_root, Friends.pretty_code(Progress.friend_code) if Friends.has_profile() else "...", Vector2(cx, box.position.y + 140.0), 110, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
				_text(_root, "Friends see each other's daily: score, streak, fire, and a replay.", Vector2(cx, box.end.y + 44.0), 30, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		"name":
			if _msg != "":
				_text(_root, _msg, Vector2(cx, r.position.y + HEAD + 210.0), 34, Palette.ACCENT.darkened(0.15), HORIZONTAL_ALIGNMENT_CENTER)
			_text(_root, "Up to %d characters. Keep it friendly: it's your friends reading it." % Friends.NAME_MAX, Vector2(cx, r.position.y + HEAD + 270.0), 30, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		"added":
			_draw_added(r)


## Sideways, a typing view: why it didn't work under the box on the left; your own code on the right.
func _draw_typing_wide(r: Rect2) -> void:
	var half := r.size.x / 2.0
	var top := r.position.y + _head + 24.0
	var lx := r.position.x + 60.0 + (half - 90.0) / 2.0
	var rx := r.position.x + half + 50.0 + (half - 110.0) / 2.0
	if _view == "add":
		if _msg != "":
			_text(_root, _msg, Vector2(lx, top + 194.0), 32, Palette.ACCENT.darkened(0.15), HORIZONTAL_ALIGNMENT_CENTER, half - 90.0)
		var box := Rect2(r.position.x + half + 50.0, top, half - 110.0, 250.0)
		DrawUtil.rrect(_root, box, Color(Palette.ACCENT, 0.1), 36)
		_text(_root, "YOUR CODE", Vector2(rx, box.position.y + 50.0), 30, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		_text(_root, Friends.pretty_code(Progress.friend_code) if Friends.has_profile() else "...", Vector2(rx, box.position.y + 140.0), 110, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		_text(_root, "Friends see each other's daily: score, streak, fire, and a replay.", Vector2(rx, box.end.y + 44.0), 28, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER, half - 110.0)
	else:
		if _msg != "":
			_text(_root, _msg, Vector2(rx, top + 150.0), 32, Palette.ACCENT.darkened(0.15), HORIZONTAL_ALIGNMENT_CENTER, half - 110.0)
		_text(_root, "Up to %d characters." % Friends.NAME_MAX, Vector2(rx, top + 40.0), 34, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		_text(_root, "Keep it friendly: it's your friends reading it.", Vector2(rx, top + 90.0), 30, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER, half - 110.0)


## Just added: two fires touch, and the one question: how much do you want to hear about them?
func _draw_added(r: Rect2) -> void:
	var cx := r.get_center().x
	var y := r.position.y + HEAD + 150.0
	if _wide:
		# Sideways: the two fires on the left, the three answers down the right.
		cx = r.position.x + r.size.x * 0.27
		y = r.position.y + _head + (r.size.y - _head) * 0.5 - 150.0
	var k := clampf(_t * 2.0, 0.0, 1.0)
	# Your fire and theirs, each at its own size.
	var mine := FireWorld.tier(Progress.streak(Daily.today()))
	var theirs := 1
	for row in _rows():
		# (Their streak comes with the board, which is fetched as soon as the add goes through.)
		if row is Dictionary and str(row.get("code", "")) == str(_added.get("code", "?")):
			theirs = maxi(FireWorld.tier(int(row.get("streak", 0))), 1)
	FireScene.draw_fire(_root, Vector2(cx - 150.0 * k - 40.0, y + 60.0), minf(120.0, 230.0 / (FireScene.HEIGHTS[mine] as float)), mine, _t)
	FireScene.draw_fire(_root, Vector2(cx + 150.0 * k + 40.0, y + 60.0), minf(120.0, 230.0 / (FireScene.HEIGHTS[theirs] as float)), theirs, _t + 1.7)
	_text(_root, "You and %s are friends!" % str(_added.get("name", "they")), Vector2(cx, y + 140.0), 50, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_text(_root, "Want to hear when they finish their daily?", Vector2(cx, y + 210.0), 34, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_hits_root.clear()
	var by := y + 280.0
	if _wide:
		by = r.position.y + _head + (r.size.y - _head - _foot - 508.0) / 2.0
	for i in Friends.NOTIFY.size():
		var n: Array = Friends.NOTIFY[i]
		var box := Rect2(r.position.x + 70.0, by + i * 176.0, r.size.x - 140.0, 156.0)
		if _wide:
			box = Rect2(r.position.x + r.size.x * 0.52, by + i * 176.0, r.size.x * 0.48 - 70.0, 156.0)
		DrawUtil.rrect(_root, Rect2(box.position + Vector2(0, 8), box.size), Color(0, 0, 0, 0.14), 34)
		DrawUtil.rrect(_root, box, Palette.SURFACE, 34)
		Icons.draw(_root, "bell" if i < 2 else "moon", box.position + Vector2(76, 78), 70.0, [Palette.GOOD, Palette.STAR_GOLD.darkened(0.1), Palette.TEXT_SOFT][i])
		_text(_root, str(n[1]), box.position + Vector2(150, 56), 42, Palette.TEXT)
		_text(_root, str(n[2]), box.position + Vector2(150, 108), 28, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 180.0)
		_hits_root.append([box, func():
			_set_notify(str(_added.get("code", "")), str(n[0]))
			_go_to("board")])


var _hits_root: Array = []


func _input(e: InputEvent) -> void:
	# (The "how much to hear" choices are drawn on the card itself, not in the list.)
	if _view == "added" and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed \
			and (_child == null or not is_instance_valid(_child)):
		for h in _hits_root:
			if (h[0] as Rect2).has_point(e.position):
				get_viewport().set_input_as_handled()
				(h[1] as Callable).call()
				return


## The scrolling part: the board's rows, or the bell's items.
func _draw_list() -> void:
	_hits.clear()
	var w := _list.size.x
	if _view == "bell":
		_draw_bell(w)
		return
	if _view != "board":
		return
	var rows := _rows()
	if _load == "loading" and rows.is_empty():
		_text(_list, "Fetching your friends" + ".".repeat(int(_t * 3.0) % 4), Vector2(w / 2.0, 200.0), 38, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		return
	if _load == "offline" and rows.is_empty():
		_text(_list, "Couldn't reach the server just now.", Vector2(w / 2.0, 180.0), 40, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		_text(_list, "Friends need a connection. Try again in a bit.", Vector2(w / 2.0, 240.0), 32, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var y := 10.0 - _scroll
	# Me, first: my name and code (tap to change the name).
	var chip := Rect2(20.0, y, w - 40.0, 96.0)
	DrawUtil.rrect(_list, chip, Color(Palette.ACCENT, 0.1), 30)
	_text(_list, "You're %s" % Progress.friend_name, Vector2(48.0, y + 48.0), 34, Palette.TEXT, HORIZONTAL_ALIGNMENT_LEFT, w - 420.0)
	_text(_list, Friends.pretty_code(Progress.friend_code), Vector2(w - 110.0, y + 48.0), 38, Palette.ACCENT.darkened(0.15), HORIZONTAL_ALIGNMENT_RIGHT)
	Icons.draw(_list, "pencil", Vector2(w - 66.0, y + 48.0), 40.0, Palette.TEXT_SOFT)
	_hits.append([chip, func(): _go_to("name")])
	y += 116.0
	if _friend_count() == 0:
		_draw_empty(w, y)
		_content_h = 760.0
		return
	if not _board.get("unlocked", false):
		Icons.draw(_list, "lock", Vector2(54.0, y + 28.0), 40.0, Palette.TEXT_SOFT)
		_text(_list, "Finish today's daily to watch their runs. No peeking.", Vector2(86.0, y + 28.0), 30, Palette.TEXT_SOFT)
		y += 70.0
	var rank := 0
	var cols := 2 if _wide else 1
	var cw := (w - 40.0 - (cols - 1) * 20.0) / cols
	for i in rows.size():
		var row: Dictionary = rows[i]
		var solved := str(row.get("state", "")) == "solved"
		if solved:
			rank += 1
		var rr := Rect2(20.0 + (i % cols) * (cw + 20.0), y + (i / cols) * ROW_H, cw, ROW_H - 14.0)
		if rr.end.y > -20.0 and rr.position.y < _list.size.y + 20.0:
			_draw_row(row, rr, rank if solved else 0)
			_hits.append([rr, _open_friend.bind(row)])
	y += ((rows.size() + cols - 1) / cols) * ROW_H
	_content_h = y + _scroll + 20.0


func _draw_row(row: Dictionary, rr: Rect2, rank: int) -> void:
	var me := bool(row.get("me", false))
	var state := str(row.get("state", "none"))
	DrawUtil.rrect(_list, Rect2(rr.position + Vector2(0, 6), rr.size), Color(0, 0, 0, 0.1), 34)
	DrawUtil.rrect(_list, rr, Palette.SURFACE if not me else Palette.SURFACE.lerp(Palette.ACCENT, 0.14), 34)
	var mid := rr.position.y + rr.size.y / 2.0
	# Place: a medal for the top three, a number after, a dash if it isn't solved.
	var pc := Vector2(rr.position.x + 56.0, mid)
	if rank >= 1 and rank <= 3:
		_list.draw_circle(pc, 34.0, MEDALS[rank - 1])
		_list.draw_circle(pc, 26.0, MEDALS[rank - 1].lightened(0.3))
		_text(_list, str(rank), pc, 40, Color("2b2233"), HORIZONTAL_ALIGNMENT_CENTER)
	elif rank > 3:
		_text(_list, str(rank), pc, 40, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_text(_list, "–", pc, 40, Color(Palette.TEXT_SOFT, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	# Their fire, on a disc the colour of their world's mood.
	var world := FireWorld.clean(row.get("world", {}))
	var streak := int(row.get("streak", 0))
	var mood := FireWorld.mood(world)
	var fc := Vector2(rr.position.x + 160.0, mid)
	var disc := Color("efe6d6").lerp(Color("bfe9d6") if mood > 0.0 else Color("5a3f6b"), absf(mood) * 0.85) if not world["on"].is_empty() else Color("efe6d6")
	_list.draw_circle(fc, 54.0, disc)
	FireScene.draw_fire(_list, fc + Vector2(0, 36.0), 46.0 / maxf(1.0, FireScene.fire_height(46.0, FireWorld.tier(streak)) / 80.0), FireWorld.tier(streak), _t + rr.position.x)
	# Name, and how the day's going.
	var nx := rr.position.x + 236.0
	var name := str(row.get("name", "?")) + ("  (you)" if me else "")
	_text(_list, name, Vector2(nx, mid - 28.0), 40, Palette.TEXT, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 480.0)
	var line := "Hasn't played yet"
	var line_col := Palette.TEXT_SOFT
	match state:
		"solved":
			var tries := int(row.get("tries", 1))
			line = "%s  ·  %s" % [Daily.clock(float(row.get("secs", 0.0))), "first try" if tries <= 1 else "try %d" % tries]
			if (row.get("badges", []) as Array).has("perfect"):
				line += "  ·  Perfect"
				line_col = Palette.STAR_GOLD.darkened(0.25)
		"missed":
			line = "Out of tries"
			line_col = Palette.CRASH
		"open":
			line = "On the road" + ".".repeat(1 + int(_t * 2.0) % 3)
	_text(_list, line, Vector2(nx, mid + 26.0), 30, line_col)
	# Score (when there is one), streak under it, reactions as a little bubble.
	var rx := rr.end.x - 36.0
	if state == "solved":
		_text(_list, str(int(row.get("score", 0))), Vector2(rx, mid - 24.0), 56, Palette.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	if streak > 0:
		var sw := UiTheme.font().get_string_size(str(streak), HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		_text(_list, str(streak), Vector2(rx, mid + 34.0 if state == "solved" else mid), 32, Palette.ACCENT.darkened(0.1), HORIZONTAL_ALIGNMENT_RIGHT)
		Icons.draw(_list, "flame", Vector2(rx - sw - 26.0, (mid + 32.0) if state == "solved" else mid - 2.0), 36.0, Palette.ACCENT)
	var reacts := int(row.get("reactions", 0))
	if reacts > 0:
		var bc := Vector2(rr.end.x - 190.0, mid + 34.0)
		DrawUtil.rrect(_list, Rect2(bc - Vector2(34, 22), Vector2(68, 44)), Color("8b7fd8"), 22)
		_text(_list, str(reacts), bc + Vector2(8, 0), 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		Icons.draw(_list, "megaphone", bc + Vector2(-14, 0), 26.0, Color.WHITE)


## Nobody added yet: what friends are for, in a picture and two lines.
func _draw_empty(w: float, y: float) -> void:
	var cx := w / 2.0
	var by := y + 250.0
	# Two fires, and the road between them.
	_list.draw_line(Vector2(cx - 170.0, by), Vector2(cx + 170.0, by), Color(Palette.TEXT, 0.18), 26.0, true)
	for k in 5:
		_list.draw_line(Vector2(cx - 150.0 + k * 70.0, by), Vector2(cx - 120.0 + k * 70.0, by), Color.WHITE, 5.0)
	var slide := fposmod(_t * 0.25, 1.0)
	DrawUtil.package(_list, Vector2(cx - 150.0 + 300.0 * slide, by - 34.0), 44.0, Palette.pkg("red"))
	FireScene.draw_fire(_list, Vector2(cx - 250.0, by + 30.0), 110.0, 3, _t)
	FireScene.draw_fire(_list, Vector2(cx + 250.0, by + 30.0), 110.0, 2, _t + 2.0)
	_text(_list, "Race your friends at the daily", Vector2(cx, by + 130.0), 46, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_text(_list, "Their score, their streak, their fire,", Vector2(cx, by + 200.0), 34, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_text(_list, "and a replay of every move they made.", Vector2(cx, by + 246.0), 34, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_text(_list, "Tap Add a friend to trade codes.", Vector2(cx, by + 330.0), 34, Palette.GOOD.darkened(0.15), HORIZONTAL_ALIGNMENT_CENTER)


## The bell: one line each, newest first; the ones since the last look carry a dot.
func _draw_bell(w: float) -> void:
	var items: Array = Progress.bell_items
	if items.is_empty():
		Icons.draw(_list, "bell", Vector2(w / 2.0, 170.0), 150.0, Color(Palette.TEXT_SOFT, 0.35))
		_text(_list, "Nothing yet.", Vector2(w / 2.0, 300.0), 42, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		_text(_list, "Reactions to your dailies and news of", Vector2(w / 2.0, 364.0), 32, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		_text(_list, "your friends' turn up here.", Vector2(w / 2.0, 408.0), 32, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		_content_h = 0.0
		return
	var y := 10.0 - _scroll
	var cols := 2 if _wide else 1
	var cw := (w - 40.0 - (cols - 1) * 20.0) / cols
	var at := 0
	for it in items:
		if not (it is Dictionary):
			continue
		var words := Friends.bell_text(it)
		var kind := str(it.get("type", ""))
		var rr := Rect2(20.0 + (at % cols) * (cw + 20.0), y, cw, 150.0)
		at += 1
		if rr.end.y > -20.0 and rr.position.y < _list.size.y + 20.0:
			var col := Color("8b7fd8") if kind == "reaction" else (Palette.GOOD if kind == "friend" else Palette.ACCENT)
			if kind == "reaction":
				col = Color(str(Friends.reaction(str(it.get("kind", "")))[3]))
			DrawUtil.rrect(_list, rr, Color(col, 0.13), 30)
			DrawUtil.rrect(_list, Rect2(rr.position, Vector2(12, rr.size.y)), col, 6)
			Icons.draw(_list, "megaphone" if kind == "reaction" else ("people" if kind == "friend" else "flame"), rr.position + Vector2(66, 75), 60.0, col.darkened(0.15))
			var f := UiTheme.font()
			_list.draw_multiline_string(f, rr.position + Vector2(120, 52), str(words[0]), HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 150.0, 32, 2, Palette.TEXT)
			_text(_list, str(words[1]), rr.position + Vector2(120, 124), 26, Palette.TEXT_SOFT)
			if float(it.get("at", 0.0)) > _bell_was:
				_list.draw_circle(rr.position + Vector2(rr.size.x - 30.0, 30.0), 12.0, Palette.ACCENT)
		if at % cols == 0:
			y += 164.0
	if at % cols != 0:
		y += 164.0
	_content_h = y + _scroll + 20.0


## (What was already seen when the bell was opened: its dots stay for this look.)
var _bell_was := Progress.bell_seen
