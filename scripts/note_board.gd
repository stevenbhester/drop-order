class_name NoteBoard
extends CanvasLayer
## The notice board at a hundredth job (Notes): a cork board of the sticky notes drivers have pinned there,
## and the page for writing your own. Two views: "board" (read them, take one gift) and "write" (pick a
## sentence, fill its three blanks by Random or by typing a word the board knows, pin a gift from your own
## stock or none, and pin it for good).

signal closed

const CORK := Color("c99a62")
const CORK_DK := Color("b48550")
const WOOD := Color("8a5a34")
const WOOD_DK := Color("6d4526")
const PAPERS := [Color("fff3a6"), Color("ffd0dc"), Color("c9f2d6"), Color("cfe6ff"), Color("e6d8ff"), Color("ffe0b8")]
const INK := Color("3b3346")
const KIND_COL := {"noun": Color("2f7fe0"), "verb": Color("d9483b"), "adj": Color("2f9e63")}
const NOTE_W := 446.0
const NOTE_H := 380.0

## Which board (the job it stands at).
var mark := 100
## Open on the writing page (when the board's just been reached and nothing's pinned yet).
var offer := false

var _root: Control
var _list: Control
var _x: CloseX
var _main: JuicyButton
var _back: JuicyButton
var _dice: JuicyButton
var _in: LineEdit
var _view := "board"
var _t := 0.0
var _board := {}
var _loaded := false
var _failed := false
var _busy := false
var _zoom := 1.0                # (under 1 when the card's drawn smaller to fit a short screen: _fit)
var _over: Control              # (the message strip: above the notes and the buttons)
var _msg := ""
var _msg_t := 0.0
var _scroll := 0.0
var _last_y := 0.0
var _dragging := false
var _moved := 0.0
var _content_h := 0.0
var _hits: Array = []           # the board: [rect in the list, note]
var _wh: Array = []             # the writing page: [rect, what ("slot", "word", "gift"), value]
var _tpl := 0
var _words: Array = []
var _slot := -1                 # (no blank is "the one being filled" any more: the words are given blind)
var _step := 0                  # the writing page: 0..2, which word is being asked for; 3, the sentence is showing
var _given := {}                # kind -> the word given for it
var _seed := 0                  # (this go's: which words are offered to tap, the note's paper)
var _reveal_t := -9.0
var _flag_id = null             # a note whose flag was tapped once (again: it's reported)
var _gift := ""
var _sure := false
var _roll_t := 9.0
var _pinned_t := -1.0
var _rng := RandomNumberGenerator.new()


static func open(host: Node, at_mark: int, write := false) -> NoteBoard:
	var b := NoteBoard.new()
	b.mark = at_mark
	b.offer = write
	host.add_child(b)
	return b


func _ready() -> void:
	layer = 84
	_rng.randomize()
	_root = Control.new()
	_fit()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiTheme.theme()
	_root.draw.connect(_draw_card)
	_root.gui_input.connect(_on_root_input)
	add_child(_root)
	_list = Control.new()
	_list.clip_contents = true
	_list.mouse_filter = Control.MOUSE_FILTER_STOP
	_list.draw.connect(_draw_list)
	_list.gui_input.connect(_on_list_input)
	_root.add_child(_list)
	_main = _button("Leave a note", "pencil", Palette.GOOD, Color.WHITE, 46)
	_main.pressed.connect(_on_main)
	_back = _button("Back", "left", Palette.SURFACE, Palette.TEXT, 40)
	_back.pressed.connect(_on_back)
	_dice = _button("Random      ", "", Color("8b7fd8"), Color.WHITE, 42)          # (the spaces: room for its die, drawn on top)
	_dice.pressed.connect(_roll)
	_in = LineEdit.new()
	_in.max_length = 16
	_in.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_in.add_theme_font_size_override("font_size", 44)
	_in.add_theme_color_override("font_color", Palette.TEXT)
	_in.add_theme_color_override("font_placeholder_color", Color(Palette.TEXT_SOFT, 0.55))
	_in.add_theme_color_override("caret_color", Palette.ACCENT)
	_in.add_theme_constant_override("caret_width", 6)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.SURFACE
	sb.set_corner_radius_all(28)
	sb.set_content_margin_all(18)
	sb.border_color = Color(Palette.TEXT, 0.15)
	sb.set_border_width_all(4)
	_in.add_theme_stylebox_override("normal", sb)
	var sf := sb.duplicate() as StyleBoxFlat
	sf.border_color = Palette.ACCENT
	_in.add_theme_stylebox_override("focus", sf)
	_in.text_changed.connect(_typed)
	_in.text_submitted.connect(func(_s: String): _next_word())
	_root.add_child(_in)
	_x = CloseX.new()
	_x.pressed.connect(_close)
	_root.add_child(_x)
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	_root.add_child(_over)
	_restart()
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.18)
	_fetch()
	if offer:
		_view = "write"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--note-type="):
			# Debug: as if that had been typed into the box (the playtest harness has no keyboard).
			(func():
				_in.text = a.trim_prefix("--note-type=")
				_typed(_in.text)).call_deferred()
		if a.begins_with("--note-words="):
			# Debug: those three (thing,doing,describing) given, and the sentence showing.
			(func():
				var ws := a.trim_prefix("--note-words=").split(",")
				for i in mini(ws.size(), 3):
					_given[Notes.KINDS[i]] = Notes.tidy(ws[i])
				_step = 3
				_words = Notes.by_slot(_tpl, _given)
				_reveal_t = _t).call_deferred()


func _button(text: String, icon: String, bg: Color, fg: Color, px: int) -> JuicyButton:
	var b := JuicyButton.new()
	b.label = text
	b.icon_name = icon
	b.bg = bg
	b.fg = fg
	b.font_px = px
	_root.add_child(b)
	return b


func _fetch() -> void:
	Notes.board(_root, mark, func(status: int, d: Dictionary):
		_loaded = true
		_failed = status != 200
		if status == 200:
			_board = d
			if bool(d.get("mine", false)) and _view == "write" and _pinned_t < 0.0:
				_view = "board"          # (already pinned one here: nothing to write)
		)


func _mine() -> bool:
	return bool(_board.get("mine", false))


func _go(view: String) -> void:
	_view = view
	if view == "write":
		_restart()
	_sure = false
	_msg = ""
	_in.release_focus()
	DisplayServer.virtual_keyboard_hide()


func _say(text: String) -> void:
	_msg = text
	_msg_t = _t


func _close() -> void:
	DisplayServer.virtual_keyboard_hide()
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.14)
	tw.tween_callback(func():
		closed.emit()
		queue_free())


# ---- writing

func _kind() -> String:
	return str(Notes.KINDS[clampi(_step, 0, 2)])


## Random: a word out of the hat into the box (for adults, a good share of them rude). Theirs to keep, roll
## again, or type over.
func _roll() -> void:
	Sfx.play("click", 1.2)
	_in.text = Notes.random_word(_kind(), _rng, Notes.adult())
	_in.caret_column = _in.text.length()
	_roll_t = 0.0
	_sure = false
	_msg = ""


## A new go: another sentence (never the one just seen), nobody's told which, and three words to give.
func _restart() -> void:
	var n := maxi(Notes.templates().size(), 1)
	var was := _tpl
	_tpl = _rng.randi() % n
	if n > 1 and _tpl == was:
		_tpl = (_tpl + 1 + _rng.randi() % (n - 1)) % n
	_seed = _rng.randi()
	_given = {}
	_words = []
	_step = 0
	_gift = ""
	_sure = false
	_in.text = ""
	for a in OS.get_cmdline_user_args():
		# (Debug, as in _ready: a fresh page would lose them.)
		if a.begins_with("--note-type="):
			_in.text = a.trim_prefix("--note-type=")
		if a.begins_with("--note-words="):
			var ws := a.trim_prefix("--note-words=").split(",")
			for i in mini(ws.size(), 3):
				_given[Notes.KINDS[i]] = Notes.tidy(ws[i])
			_step = 3
			_words = Notes.by_slot(_tpl, _given)
			_reveal_t = _t


## The word in the box is the one: on to the next, or (after the third) the sentence at last.
func _next_word() -> void:
	if _step >= 3:
		return
	var kind := _kind()
	var w := Notes.tidy(_in.text)
	if w == "":
		_say("Give me %s first." % Notes.KIND_NAMES[kind])
		return
	if not Notes.allowed(kind, w, Notes.adult()):
		Sfx.play("bonk", 1.1, -6.0)
		return                  # (why not is said under the box: _draw_write)
	_given[kind] = w
	_in.text = ""
	_msg = ""
	_step += 1
	if _step >= 3:
		_words = Notes.by_slot(_tpl, _given)
		_reveal_t = _t
		_in.release_focus()
		DisplayServer.virtual_keyboard_hide()
		Sfx.play("win", 1.25, -8.0)
		Sfx.haptic(22, 0.8, "note:reveal")
	else:
		Sfx.play("click", 1.1)


func _on_back() -> void:
	Sfx.play("click")
	_sure = false
	if _step >= 3:
		_restart()               # ("Again": another blind go)
	elif _step > 0:
		_step -= 1
		_in.text = str(_given.get(_kind(), ""))
	else:
		_go("board")


func _typed(_text: String) -> void:
	_sure = false
	_msg = ""


func _stock(gift: String) -> int:
	return Progress.hints if gift == "hint" else (Progress.radio if gift == "call" else 0)


func _on_main() -> void:
	if _busy:
		return
	if _view == "board":
		Sfx.play("click")
		_go("write")
		return
	if _step < 3:
		_next_word()
		return
	if not _sure:
		Sfx.play("click")
		_sure = true
		return
	_busy = true
	var gift := _gift
	Notes.leave(_root, mark, _tpl, _words, gift, func(status: int, d: Dictionary):
		_busy = false
		_sure = false
		if status == 200:
			# The gift comes out of this driver's own stock, now that it's really pinned.
			if gift == "hint":
				Progress.add_hints(-1)
			elif gift == "call":
				Progress.add_radio(-1)
			Sfx.play("win", 1.15, -6.0)
			Sfx.haptic(25, 0.8, "note:pin")
			_pinned_t = _t
			_board["mine"] = true
			_go("board")
			_scroll = 0.0
			_fetch()
		elif status == 409:
			_say("You've already pinned one here.")
			_go("board")
			_fetch()
		elif status == 0:
			_say("Couldn't reach the board. Try again in a bit.")
		else:
			_say(str(d.get("error", "The board wouldn't take it.")))
		)


# ---- the board

func _take(note: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	Notes.claim(_root, note.get("id"), func(status: int, d: Dictionary):
		_busy = false
		if status == 200:
			var gift := str(d.get("gift", ""))
			if gift == "hint":
				Progress.add_hints(1)
			elif gift == "call":
				Progress.add_radio(1)
			note["taken"] = true
			note["got"] = _t
			_board["claimed"] = true
			Sfx.play("win", 1.3, -6.0)
			Sfx.haptic(20, 0.7, "note:take")
			_say("Yours: one %s. Somebody out there is rooting for you." % ("hint" if gift == "hint" else "call"))
		elif status == 409 and d.get("claimed", false):
			_board["claimed"] = true
			_say("One gift a board. Leave some for the next van.")
		elif status == 409:
			note["taken"] = true
			_say("Somebody got there first.")
		elif status == 0:
			_say("Couldn't reach the board. Try again in a bit.")
		else:
			_say(str(d.get("error", "That one's stuck to the board.")))
		)


## A note's flag tapped: the first time it turns red and says what a second tap does; the second reports it
## (it's off this driver's board at once, and off everybody's once a few drivers have said the same).
func _flag(note: Dictionary) -> void:
	var id = note.get("id")
	if _flag_id == null or str(_flag_id) != str(id):
		Sfx.play("click")
		_flag_id = id
		_say("Tap the flag again to report this note.")
		return
	_flag_id = null
	if _busy:
		return
	_busy = true
	Notes.report(_root, id, func(status: int, d: Dictionary):
		_busy = false
		if status == 200:
			var kept: Array = []
			for n in (_board.get("notes", []) as Array):
				if not (n is Dictionary and str(n.get("id")) == str(id)):
					kept.append(n)
			_board["notes"] = kept
			_say("Reported. It's off your board.")
		elif status == 0:
			_say("Couldn't reach the board. Try again in a bit.")
		else:
			_say(str(d.get("error", "The board didn't hear that.")))
		)


func _on_list_input(e: InputEvent) -> void:
	if _view != "board":
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_dragging = true
			_moved = 0.0
			_last_y = e.position.y
		else:
			_dragging = false
			if _moved < 14.0:
				var hit := false
				for h in _hits:
					if (h[0] as Rect2).has_point(e.position):
						hit = true
						if str(h[2]) == "flag":
							_flag(h[1])
						else:
							_take(h[1])
						break
				if not hit:
					_flag_id = null
	elif e is InputEventMouseMotion and _dragging:
		var dy: float = e.position.y - _last_y
		_last_y = e.position.y
		_moved += absf(dy)
		_scroll = clampf(_scroll - dy, 0.0, maxf(_content_h - _list.size.y, 0.0))
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll = clampf(_scroll + (-90.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 90.0), 0.0, maxf(_content_h - _list.size.y, 0.0))


func _on_root_input(e: InputEvent) -> void:
	if _view != "write" or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	for h in _wh:
		if not (h[0] as Rect2).has_point(e.position):
			continue
		match str(h[1]):
			"word":
				_in.text = str(h[2])
				_next_word()
			"gift":
				if str(h[2]) != "" and _stock(str(h[2])) <= 0:
					_say("You've none of those to give.")
				else:
					Sfx.play("click")
					_gift = str(h[2])
					_sure = false
		return
	_in.release_focus()
	DisplayServer.virtual_keyboard_hide()


# ---- layout and drawing

const CARD_H := 1640.0

## The board is laid out 1640 tall. Where the screen's shorter than that (the phone on its side), the whole
## card is drawn smaller to fit, not squashed: _root is scaled, and sized so it still covers the screen.
func _fit() -> void:
	var v := get_viewport().get_visible_rect().size
	var ins := UiTheme.insets(get_viewport())
	_zoom = minf(1.0, (v.y - ins.x - ins.y) / (CARD_H + 60.0))
	_root.scale = Vector2(_zoom, _zoom)
	_root.position = Vector2.ZERO
	_root.size = v / _zoom


func _card_rect() -> Rect2:
	var v := _root.size
	var ins := UiTheme.insets(_root.get_viewport()) / _zoom
	var w := minf(1020.0, v.x - 30.0)
	var h := minf(CARD_H, v.y - ins.x - ins.y - 60.0)
	return Rect2((v.x - w) / 2.0, ins.x + (v.y - ins.x - ins.y - h) / 2.0, w, h)


func _process(delta: float) -> void:
	_fit()
	_t += delta
	_roll_t += delta
	var r := _card_rect()
	var write := _view == "write"
	_x.position = Vector2(r.end.x - _x.size.x + 20.0, r.position.y - 24.0)
	_list.visible = not write
	_list.position = r.position + Vector2(34.0, 196.0)
	_list.size = Vector2(r.size.x - 68.0, r.size.y - 196.0 - 190.0)
	_main.visible = write or (_loaded and not _failed and not _mine())
	var asking := write and _step < 3
	_main.label = "Leave a note"
	if asking:
		_main.label = "Next word" if _step < 2 else "Show me the sentence"
	elif write:
		_main.label = "Sure? It's there for good." if _sure else "Pin it. Forever."
	_back.label = "Again" if (write and _step >= 3) else "Back"
	_back.icon_name = "retry" if (write and _step >= 3) else "left"
	_main.icon_name = "" if write else "pencil"
	_main.bg = Palette.ACCENT if (write and _sure) else Palette.GOOD
	_back.visible = write
	_back.size = Vector2(230, 130)
	_back.position = Vector2(r.position.x + 40.0, r.end.y - 166.0)
	_main.size = Vector2(r.size.x - 80.0 - (250.0 if write else 0.0), 130)
	_main.position = Vector2(r.position.x + 40.0 + (250.0 if write else 0.0), r.end.y - 166.0)
	_main.pivot_offset = _main.size / 2.0
	for b in [_dice, _in]:
		b.visible = asking
	var row := r.position.y + 660.0
	_dice.size = Vector2(330, 110)
	_dice.position = Vector2(r.end.x - 50.0 - 330.0, row)
	_in.size = Vector2(r.size.x - 100.0 - 330.0 - 20.0, 110)
	_in.position = Vector2(r.position.x + 50.0, row)
	_in.placeholder_text = "type %s" % Notes.KIND_NAMES[_kind()]
	_root.queue_redraw()
	_list.queue_redraw()
	_over.queue_redraw()


func _text(ci: CanvasItem, text: String, at: Vector2, px: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f := UiTheme.font()
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := at.x if align == HORIZONTAL_ALIGNMENT_LEFT else (at.x - tw / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else at.x - tw)
	ci.draw_string(f, Vector2(x, at.y + px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _pin(ci: CanvasItem, at: Vector2, col: Color) -> void:
	ci.draw_circle(at + Vector2(3, 5), 15.0, Color(0, 0, 0, 0.2))
	ci.draw_circle(at, 15.0, col)
	ci.draw_circle(at + Vector2(-4, -5), 5.0, Color(1, 1, 1, 0.55))


## A die, drawn (no emoji on the phone): for the Random button.
func _die(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	DrawUtil.rrect(ci, Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s)), col, s * 0.22)
	for p in [Vector2(-0.24, -0.24), Vector2(0.24, 0.24), Vector2(0, 0), Vector2(0.24, -0.24), Vector2(-0.24, 0.24)]:
		ci.draw_circle(c + p * s, s * 0.085, Color("8b7fd8"))


func _draw_card() -> void:
	var v := _root.size
	_root.draw_rect(Rect2(Vector2.ZERO, v), Color(0.1, 0.08, 0.16, 0.74))
	var r := _card_rect()
	# The frame, and the cork in it.
	DrawUtil.rrect(_root, Rect2(r.position + Vector2(0, 14), r.size), Color(0, 0, 0, 0.3), 44)
	DrawUtil.rrect(_root, r, WOOD_DK, 44)
	DrawUtil.rrect(_root, r.grow(-8.0), WOOD, 38)
	var cork := r.grow(-26.0)
	DrawUtil.rrect(_root, cork, CORK, 22)
	for i in 90:
		var p := cork.position + Vector2(fposmod(i * 137.51, cork.size.x - 20.0) + 10.0, fposmod(i * 211.3 + 40.0, cork.size.y - 20.0) + 10.0)
		_root.draw_circle(p, 3.0 + (i % 3) * 1.5, Color(CORK_DK, 0.55))
	# The plaque.
	var pl := Rect2(r.get_center().x - 330.0, r.position.y + 46.0, 660.0, 124.0)
	DrawUtil.rrect(_root, Rect2(pl.position + Vector2(0, 6), pl.size), Color(0, 0, 0, 0.2), 26)
	DrawUtil.rrect(_root, pl, Color("fff6dc"), 26)
	_text(_root, ("JOB %d · NOTICE BOARD" % mark) if _view == "board" else "LEAVE A NOTE", pl.get_center() + Vector2(0, -18), 44, INK, HORIZONTAL_ALIGNMENT_CENTER)
	var sub := "One sentence. It stays up for every van after you."
	if _view == "board":
		var n := int(_board.get("count", 0))
		sub = "Pinned by drivers who got this far." if n != 1 else "One driver has been here."
		if not _loaded:
			sub = "Reading the board..."
		elif _failed:
			sub = "Couldn't reach the board."
		elif n == 0:
			sub = "Nobody's pinned anything yet."
	_text(_root, sub, pl.get_center() + Vector2(0, 30), 27, Color(INK, 0.62), HORIZONTAL_ALIGNMENT_CENTER)
	_pin(_root, pl.position + Vector2(34, 30), Color("d9483b"))
	_pin(_root, Vector2(pl.end.x - 34.0, pl.position.y + 30.0), Color("2f7fe0"))
	if _view == "write":
		_draw_write(r)
	elif _loaded and not _failed and _mine():
		_text(_root, "Your note's up there for good." if not bool(_board.get("hidden_mine", false)) or Notes.adult() else "Your note's up, where over-18s can see it.",
			Vector2(r.get_center().x, r.end.y - 104.0), 38, Color("fff6dc"), HORIZONTAL_ALIGNMENT_CENTER)


## What the board has to say (a taken gift, a word it doesn't know), on a dark strip over everything else
## (it used to be drawn on the card, and the notes covered it).
func _draw_over() -> void:
	if _view == "write" and _dice.visible and _step < 3:
		# (The Random button's die: on top of the button, which is a child and would cover it.)
		_die(_over, _dice.position + Vector2(_dice.size.x - 62.0, 53.0), 50.0 * (1.0 + 0.12 * sin(minf(_roll_t, 0.35) / 0.35 * PI)), Color.WHITE)
	if _msg == "" or _t - _msg_t >= 4.0:
		return
	var r := _card_rect()
	var a := clampf((4.0 - (_t - _msg_t)) / 0.4, 0.0, 1.0) * clampf((_t - _msg_t) / 0.15, 0.0, 1.0)
	var px := 32
	var tw := UiTheme.font().get_string_size(_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 60.0
	if tw > r.size.x - 60.0:
		px = 27
		tw = UiTheme.font().get_string_size(_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 60.0
	var at := Vector2(r.get_center().x, r.end.y - 220.0 if _view == "board" else r.position.y + 610.0)
	DrawUtil.rrect(_over, Rect2(at.x - tw / 2.0, at.y - 36.0 + 5.0, tw, 72.0), Color(0, 0, 0, 0.25 * a), 30)
	DrawUtil.rrect(_over, Rect2(at.x - tw / 2.0, at.y - 36.0, tw, 72.0), Color(Color("2b2233"), 0.95 * a), 30)
	_text(_over, _msg, at, px, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER)


## The sentence, flowed onto `box` word by word, the blanks as chips. Returns [rect, blank] for each blank.
func _flow(ci: CanvasItem, tpl: int, filled: Array, box: Rect2, px: int, chips: bool) -> Array:
	var f := UiTheme.font()
	var line := px * 1.5
	var out: Array = []
	var tokens: Array = []
	for p in Notes.pieces(tpl, filled):
		if str(p[1]) != "":
			tokens.append([str(p[0]) if str(p[0]) != "" else "______", str(p[1]), int(p[2])])
		else:
			for wd in str(p[0]).split(" ", false):
				tokens.append([wd, "", -1])
	# (Punctuation right after a blank rides with it: no space before a full stop.)
	var x := box.position.x
	var y := box.position.y + px
	var space := f.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	for i in tokens.size():
		var tk: Array = tokens[i]
		var word := str(tk[0])
		var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var glued := str(tk[1]) == "" and word.length() <= 2 and word.substr(0, 1) in [".", ",", "!", "?", ":"]
		if glued:
			x -= space
		elif x + w > box.end.x and x > box.position.x:
			x = box.position.x
			y += line
		if str(tk[1]) != "":
			var col: Color = KIND_COL[str(tk[1])]
			var chip := Rect2(x - 8.0, y - px * 0.92, w + 16.0, px * 1.28)
			if chips:
				var on := int(tk[2]) == _slot
				var shake := 0.0
				if _roll_t < 0.35:
					shake = sin(_roll_t * 60.0 + int(tk[2])) * 5.0 * (1.0 - _roll_t / 0.35)
				chip.position.y += shake
				DrawUtil.rrect(ci, chip, Color(col, 0.2 if not on else 0.34), 14)
				if on:
					ci.draw_rect(Rect2(chip.position.x + 8.0, chip.end.y - 6.0, chip.size.x - 16.0, 5.0), col)
				ci.draw_string(f, Vector2(x, y + shake), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col.darkened(0.35))
			else:
				ci.draw_string(f, Vector2(x, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col.darkened(0.3))
			out.append([chip, int(tk[2])])
		else:
			ci.draw_string(f, Vector2(x, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK)
		x += w + space
	return out


## What each prompt says: the word wanted, and a nudge.
const ASK := {
	"noun": ["A THING", "a person, a place, a vegetable, a car part"],
	"verb": ["A DOING WORD", "something you do: honk, wobble, juggle"],
	"adj": ["A DESCRIBING WORD", "what's it like? shiny, doomed, enormous"],
}

## A few words to tap for the one being asked: what fits what's typed, or (nothing typed) a handful out of
## the lists, half of them from the rude ones for adults. The same handful until the next go.
func _offers(kind: String) -> Array:
	if Notes.tidy(_in.text) != "":
		return Notes.suggest(kind, _in.text, 6, Notes.adult())
	var lists: Array = [Notes.words(kind)]
	if Notes.adult() and not Notes.mature(kind).is_empty():
		lists.append(Notes.mature(kind))
	var picked: Array = []
	for li in lists.size():
		var list: Array = lists[li]
		if list.is_empty():
			continue
		# (A stride through the list that shares no factor with its length: never a word twice.)
		var start := posmod(hash([_seed, _step, li]), list.size())
		var stride := 37
		while list.size() % stride == 0:
			stride += 2
		var some: Array = []
		for i in mini(6 / lists.size(), list.size()):
			some.append(list[(start + i * stride) % list.size()])
		picked.append(some)
	var out: Array = []
	for i in 6:
		for some in picked:
			if i < (some as Array).size() and not out.has(some[i]):
				out.append(some[i])
	return out


## The note's blank side: which word is wanted, and the three given so far.
func _face_ask(local: Rect2) -> void:
	var kind := _kind()
	var col: Color = KIND_COL[kind]
	_text(_root, "WORD %d OF 3  ·  NO PEEKING" % (clampi(_step, 0, 2) + 1), Vector2(0, local.position.y + 80.0), 26, Color(INK, 0.55), HORIZONTAL_ALIGNMENT_CENTER)
	_text(_root, "Give me", Vector2(0, local.position.y + 134.0), 40, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_text(_root, str(ASK[kind][0]), Vector2(0, local.position.y + 204.0), 78, col.darkened(0.25), HORIZONTAL_ALIGNMENT_CENTER)
	_text(_root, str(ASK[kind][1]), Vector2(0, local.position.y + 268.0), 28, Color(INK, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	var f := UiTheme.font()
	for i in 3:
		var k2: String = Notes.KINDS[i]
		var c2: Color = KIND_COL[k2]
		var chip := Rect2(-387.0 + i * 262.0, local.end.y - 84.0, 250.0, 58.0)
		var word := str(_given.get(k2, "")) if i < _step else ""
		DrawUtil.rrect(_root, chip, Color(c2, 0.3 if i == _step else 0.16), 18)
		if i == _step:
			_root.draw_rect(Rect2(chip.position.x + 14.0, chip.end.y - 7.0, chip.size.x - 28.0, 5.0), c2)
		var px := 30
		if f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > chip.size.x - 20.0:
			px = 22
		_text(_root, word if word != "" else "?", chip.get_center(), px, c2.darkened(0.35) if word != "" else Color(c2, 0.6), HORIZONTAL_ALIGNMENT_CENTER)


func _draw_write(r: Rect2) -> void:
	_wh.clear()
	var cx := r.get_center().x
	var cream := Color("fff6dc")
	# The note: its blank side while the words are asked for, then it flips, and there's the sentence.
	var note := Rect2(cx - 420.0, r.position.y + 214.0, 840.0, 400.0)
	var local := Rect2(-note.size / 2.0, note.size)
	var flip := clampf((_t - _reveal_t) / 0.5, 0.0, 1.0) if _step >= 3 else 0.0
	var front := _step >= 3 and flip >= 0.5
	var sx := 1.0
	if _step >= 3 and flip < 1.0:
		sx = maxf(absf(cos(flip * PI)), 0.02)
	var bump := 1.0 + (0.08 * sin(clampf((flip - 0.5) * 2.0, 0.0, 1.0) * PI) if front else 0.0)
	_root.draw_set_transform(note.get_center(), -0.012, Vector2(sx * bump, bump))
	_root.draw_rect(Rect2(local.position + Vector2(8, 12), local.size), Color(0, 0, 0, 0.2))
	_root.draw_rect(local, PAPERS[posmod(_seed, PAPERS.size())])
	_pin(_root, Vector2(0, local.position.y + 26.0), Color("d9483b"))
	if front:
		var px := 48 if Notes.sentence(_tpl, _words).length() <= 84 else 42
		_flow(_root, _tpl, _words, Rect2(local.position + Vector2(50, 80), local.size - Vector2(100, 110)), px, true)
	else:
		_face_ask(local)
	_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var kind := _kind()
	if _step < 3:
		# What's typed can't go up: why, under the box, for as long as it's so. Else, a few to tap.
		var row := r.position.y + 660.0
		var typed := Notes.tidy(_in.text)
		var bad := typed != "" and not Notes.allowed(kind, typed, Notes.adult())
		var line := "OR TAP ONE"
		if bad and Notes.adult():
			line = "ONE WORD, LETTERS ONLY, 2 TO 16 LONG"
		elif bad and Notes.suggest(kind, typed, 1).is_empty():
			line = "NOT ONE THE BOARD KNOWS. TRY ANOTHER?"
		_text(_root, line, Vector2(r.position.x + 54.0, row + 150.0), 24, cream)
		var f := UiTheme.font()
		var x := r.position.x + 50.0
		var y := row + 180.0
		for wd in _offers(kind):
			var w := f.get_string_size(str(wd), HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 48.0
			if x + w > r.end.x - 46.0:
				x = r.position.x + 50.0
				y += 82.0
			if y > row + 270.0:
				break
			var chip := Rect2(x, y, w, 68.0)
			DrawUtil.rrect(_root, Rect2(chip.position + Vector2(0, 5), chip.size), Color(0, 0, 0, 0.16), 28)
			DrawUtil.rrect(_root, chip, cream, 28)
			_text(_root, str(wd), chip.get_center(), 36, (KIND_COL[kind] as Color).darkened(0.3), HORIZONTAL_ALIGNMENT_CENTER)
			_wh.append([chip, "word", wd])
			x += w + 14.0
		# How it works, on a scrap (where the phone's keyboard comes up: it's only read before typing).
		var scrap := Vector2(cx, r.position.y + 1200.0)
		_root.draw_set_transform(scrap, 0.02, Vector2.ONE)
		_root.draw_rect(Rect2(-374, -116, 760, 244), Color(0, 0, 0, 0.16))
		_root.draw_rect(Rect2(-380, -124, 760, 244), Color("fffdf2"))
		_pin(_root, Vector2(-340, -90), Color("2f7fe0"))
		_text(_root, "Three words, given blind.", Vector2(0, -64), 38, INK, HORIZONTAL_ALIGNMENT_CENTER)
		_text(_root, "Then you see the sentence you landed in.", Vector2(0, -8), 30, Color(INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
		_text(_root, "Pin it for every van after you, or go again.", Vector2(0, 36), 30, Color(INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
		_text(_root, "Any word goes." if Notes.adult() else "Words from the board's own list.", Vector2(0, 86), 26, Color(INK, 0.5), HORIZONTAL_ALIGNMENT_CENTER)
		_root.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	# The sentence is showing: who'll see it, and the gift.
	var a := clampf((flip - 0.6) / 0.4, 0.0, 1.0)
	var rude := not Notes.clean_note(_words)
	_text(_root, "There it is. Pin it, or go again for another." if not rude else "There it is. Only over-18 drivers will see this one.",
		Vector2(cx, r.position.y + 668.0), 30, Color(cream, a), HORIZONTAL_ALIGNMENT_CENTER)
	var gy := r.position.y + 800.0
	_text(_root, "PIN A GIFT TO IT? IT COMES OUT OF YOUR OWN GLOVEBOX.", Vector2(r.position.x + 54.0, gy - 30.0), 24, Color(cream, a))
	var gw := (r.size.x - 100.0 - 28.0) / 3.0
	for i in Notes.GIFTS.size():
		var g: Array = Notes.GIFTS[i]
		var id := str(g[0])
		var box := Rect2(r.position.x + 50.0 + i * (gw + 14.0), gy, gw, 190.0)
		var have := _stock(id)
		var can := id == "" or have > 0
		var on := _gift == id
		DrawUtil.rrect(_root, Rect2(box.position + Vector2(0, 7), box.size), Color(0, 0, 0, 0.18 * a), 30)
		DrawUtil.rrect(_root, box, Color(cream, a) if on else Color(cream, (0.62 if can else 0.32) * a), 30)
		if on:
			_root.draw_arc(box.position + Vector2(box.size.x - 38.0, 38.0), 20.0, 0, TAU, 24, Palette.GOOD, 7.0, true)
			_root.draw_circle(box.position + Vector2(box.size.x - 38.0, 38.0), 11.0, Palette.GOOD)
		if str(g[2]) != "":
			Icons.draw(_root, str(g[2]), box.position + Vector2(box.size.x / 2.0, 62.0), 66.0, Color(INK, (1.0 if can else 0.35) * a))
		else:
			_root.draw_rect(Rect2(box.position.x + box.size.x / 2.0 - 30.0, box.position.y + 34.0, 60.0, 56.0), Color(PAPERS[0], a))
			_root.draw_circle(box.position + Vector2(box.size.x / 2.0, 40.0), 7.0, Color(Color("d9483b"), a))
		_text(_root, str(g[1]), box.position + Vector2(box.size.x / 2.0, 122.0), 34, Color(INK, (1.0 if can else 0.4) * a), HORIZONTAL_ALIGNMENT_CENTER)
		_text(_root, ("you have %d" % have) if id != "" else "still nice", box.position + Vector2(box.size.x / 2.0, 160.0), 24, Color(INK, (0.55 if can else 0.35) * a), HORIZONTAL_ALIGNMENT_CENTER)
		_wh.append([box, "gift", id])
	_text(_root, "The first van to take it keeps it.", Vector2(cx, gy + 226.0), 26, Color(cream, 0.85 * a), HORIZONTAL_ALIGNMENT_CENTER)


func _draw_list() -> void:
	_hits.clear()
	if _view != "board":
		return
	var w := _list.size.x
	var notes: Array = []
	for n0 in (_board.get("notes", []) if _board.get("notes") is Array else []):
		# (The server leaves out what isn't for these eyes; checked again here, for a switch flipped since.)
		if n0 is Dictionary and (Notes.adult() or Notes.clean_note(n0.get("words", []) if n0.get("words") is Array else [])):
			notes.append(n0)
	if not _loaded or _failed or notes.is_empty():
		var c := Vector2(w / 2.0, _list.size.y * 0.4)
		if _loaded and not _failed:
			# An empty board: one blank note, waiting.
			_list.draw_set_transform(c, 0.03, Vector2.ONE)
			_list.draw_rect(Rect2(-190, -150, 380, 300).grow(0).abs(), PAPERS[0])
			_pin(_list, Vector2(0, -124), Color("d9483b"))
			_text(_list, "You're the first", Vector2(0, -30), 40, INK, HORIZONTAL_ALIGNMENT_CENTER)
			_text(_list, "van this far.", Vector2(0, 24), 40, INK, HORIZONTAL_ALIGNMENT_CENTER)
			_text(_list, "Say something.", Vector2(0, 92), 30, Color(INK, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
			_list.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_content_h = 0.0
		return
	var gap := (w - NOTE_W * 2.0) / 3.0
	for i in notes.size():
		var n: Dictionary = notes[i] if notes[i] is Dictionary else {}
		var col := i % 2
		var row := i / 2
		var sd := hash([str(n.get("id", i)), mark])
		var c := Vector2(gap + NOTE_W / 2.0 + col * (NOTE_W + gap), 30.0 + NOTE_H / 2.0 + row * (NOTE_H + 34.0) + (18.0 if col == 1 else 0.0) - _scroll)
		if c.y < -NOTE_H or c.y > _list.size.y + NOTE_H:
			continue
		var mine: bool = n.get("mine", false)
		var pop := 1.0
		if mine and _pinned_t >= 0.0:
			# Just pinned: it lands with a thump.
			var k := clampf((_t - _pinned_t) / 0.35, 0.0, 1.0)
			pop = 1.0 + 0.5 * (1.0 - k) * (1.0 - k)
		_list.draw_set_transform(c, (posmod(sd, 100) / 100.0 - 0.5) * 0.11, Vector2(pop, pop))
		var local := Rect2(-NOTE_W / 2.0, -NOTE_H / 2.0, NOTE_W, NOTE_H)
		_list.draw_rect(Rect2(local.position + Vector2(6, 10), local.size), Color(0, 0, 0, 0.2))
		_list.draw_rect(local, PAPERS[posmod(sd / 7, PAPERS.size())])
		_pin(_list, Vector2(0, local.position.y + 22.0), [Color("d9483b"), Color("2f7fe0"), Color("2f9e63"), Color("f2a93b")][posmod(sd / 3, 4)])
		var filled: Array = n.get("words", []) if n.get("words") is Array else []
		_flow(_list, int(n.get("tpl", 0)), filled, Rect2(local.position + Vector2(30, 50), Vector2(NOTE_W - 60.0, 200.0)),
			31 if Notes.sentence(int(n.get("tpl", 0)), filled).length() <= 80 else 27, false)
		if not mine:
			# A small flag in the corner: "this one shouldn't be here". Two taps (the first turns it red).
			var fl := Vector2(local.end.x - 34.0, local.position.y + 34.0)
			var hot: bool = _flag_id != null and str(_flag_id) == str(n.get("id"))
			var fc := Color("d9483b") if hot else Color(INK, 0.28)
			_list.draw_line(fl + Vector2(-8, -12), fl + Vector2(-8, 14), fc, 3.0)
			_list.draw_colored_polygon(PackedVector2Array([fl + Vector2(-7, -12), fl + Vector2(12, -5), fl + Vector2(-7, 2)]), fc)
			_hits.append([Rect2(fl + c - Vector2(34, 34), Vector2(68, 68)), n, "flag"])
		var who := "yours" if mine else (str(n["name"]) if str(n.get("name", "")) != "" else "van no. %d" % int(n.get("nth", i + 1)))
		_text(_list, "— " + who, Vector2(local.position.x + 30.0, local.end.y - 44.0), 26, Color(INK, 0.6))
		# The gift, on a tag.
		var gift := str(n.get("gift", ""))
		if gift != "":
			var taken: bool = n.get("taken", false)
			var can := not taken and not mine and not bool(_board.get("claimed", false))
			var tag := Rect2(local.end.x - 196.0, local.end.y - 84.0, 180.0, 68.0)
			var bob := sin(_t * 3.0 + i) * 3.0 if can else 0.0
			tag.position.y += bob
			DrawUtil.rrect(_list, Rect2(tag.position + Vector2(0, 5), tag.size), Color(0, 0, 0, 0.18), 22)
			DrawUtil.rrect(_list, tag, Palette.GOOD if can else Color(INK, 0.16), 22)
			Icons.draw(_list, "bulb" if gift == "hint" else "radio", tag.position + Vector2(36, 34), 40.0, Color.WHITE if can else Color(INK, 0.45))
			var word := "Take it" if can else ("taken" if taken else ("waiting" if mine else "a gift"))
			_text(_list, word, tag.position + Vector2(66, 34), 28, Color.WHITE if can else Color(INK, 0.5))
			if can:
				# (Where it really is, for the tap: the note's tilt is small enough to ignore.)
				_hits.append([Rect2(tag.position + c, tag.size).grow(16.0), n, "take"])
		_list.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_content_h = 30.0 + ceili(notes.size() / 2.0) * (NOTE_H + 34.0) + 40.0
