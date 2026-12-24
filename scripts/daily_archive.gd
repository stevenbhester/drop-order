class_name DailyArchive
extends Control
## Every daily before today, newest first, from #1 (Daily.FIRST_DAY): its number, date, name and chillies,
## and how it went (solved: tries, time, points and its best badge; out of tries; not finished; missed).
## Tap one for that day's screen (DailyScreen with `day`): its score card if it was solved, or Play if it
## wasn't. A day played here is played late: kept, but never in the streak and never sent (Daily.late).

signal day_pressed(day: int)
signal back_pressed

const ROW_H := 176.0
## Drag-to-scroll that starts on a row too (a row is a button, and a button keeps the drag to itself): a
## press in the list, then a move past DRAG_SLOP, scrolls the list, and that press's tap doesn't count
## (as in the Garage).
const DRAG_SLOP := 18.0

var _top := 0.0
var _tally := ""
var _scroll: ScrollContainer
var _press_at := Vector2.INF
var _press_scroll := 0
var _dragging := false
var _swallow_tap := false
var _wide := false               # a sideways screen: the title in one line along the top, the days in two columns
var _left := 0.0                 # ...and room at the left for the notch


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	theme = UiTheme.theme()
	_top = UiTheme.insets(get_viewport()).x
	var v := size
	var sides := UiTheme.side_insets(get_viewport())
	_wide = v.x > v.y
	_left = sides.x if _wide else 0.0
	var back := JuicyButton.new()
	back.icon_name = "left"
	back.size = Vector2(112, 102)
	back.position = Vector2(36 + _left, (30 if _wide else 40) + _top)
	back.pressed.connect(func():
		Sfx.play("click")
		back_pressed.emit())
	add_child(back)
	var scroll := ScrollContainer.new()
	var list_y := (160.0 if _wide else 400.0) + _top
	var list_w := v.x - 80.0 - ((sides.x + sides.y) if _wide else 0.0)
	scroll.position = Vector2(40 + _left, list_y)
	scroll.size = Vector2(list_w, v.y - list_y - (20 if _wide else 30) - UiTheme.insets(get_viewport()).y)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_scroll = scroll
	var cols := 2 if _wide else 1
	var row_w := (list_w - (cols - 1) * 16.0 - (18.0 if _wide else 0.0)) / cols
	var list := GridContainer.new()
	list.columns = cols
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("h_separation", 16)
	list.add_theme_constant_override("v_separation", 16)
	scroll.add_child(list)
	var today := Daily.today()
	var solved := 0
	var missed := 0
	var failed := 0
	for d in range(today - 1, Daily.first_day() - 1, -1):
		var r := Progress.daily_record(d)
		if r.get("done", false):
			solved += 1
		elif Daily.out_of_tries(r):
			failed += 1
		else:
			missed += 1
		var b := JuicyButton.new()
		b.custom_minimum_size = Vector2(row_w, ROW_H)
		b.pressed.connect(func():
			if _swallow_tap:
				_swallow_tap = false      # (that was the end of a scroll, not a tap)
				return
			Sfx.play("click")
			day_pressed.emit(d))
		var face := Control.new()
		face.set_anchors_preset(Control.PRESET_FULL_RECT)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.draw.connect(_draw_row.bind(face, d))
		b.add_child(face)
		list.add_child(b)
	var bits := ["%d solved" % solved]
	if failed > 0:
		bits.append("%d out of tries" % failed)
	if missed > 0:
		bits.append("%d to play" % missed)
	_tally = " · ".join(bits)
	if list.get_child_count() == 0:
		_tally = "Nothing yet. Come back tomorrow."


func _input(event: InputEvent) -> void:
	if _scroll == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = false
			_swallow_tap = false
			_press_at = event.position if _scroll.get_global_rect().has_point(event.position) else Vector2.INF
			_press_scroll = _scroll.scroll_vertical
		else:
			if _dragging:
				_swallow_tap = true
			_dragging = false
			_press_at = Vector2.INF
	elif event is InputEventMouseMotion and _press_at != Vector2.INF and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var dy: float = event.position.y - _press_at.y
		if not _dragging and absf(dy) > DRAG_SLOP:
			_dragging = true
		if _dragging:
			_scroll.scroll_vertical = int(_press_scroll - dy)
			get_viewport().set_input_as_handled()


## `s`, cut short with "…" to fit `w` pixels at `px`.
static func _fit(s: String, px: int, w: float) -> String:
	var f := UiTheme.font()
	if f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= w:
		return s
	while s.length() > 1 and f.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		s = s.substr(0, s.length() - 1)
	return s.strip_edges() + "…"


static func _str(ci: CanvasItem, s: String, at: Vector2, px: int, col: Color, right := false) -> void:
	var f := UiTheme.font()
	var x := at.x - (f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x if right else 0.0)
	ci.draw_string(f, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


## One day's row: number and date, name and chillies, then how it went, on the right.
func _draw_row(ci: Control, d: int) -> void:
	var w := ci.size.x
	var h := ci.size.y
	var r := Progress.daily_record(d)
	var L := Daily.puzzle_for(d)
	var done: bool = r.get("done", false)
	var out := Daily.out_of_tries(r)
	var strip := Palette.GOOD if done else (Palette.CRASH if out else Palette.ACCENT)
	if done and Daily.late(r):
		strip = Color(Palette.GOOD, 0.5)
	DrawUtil.rrect(ci, Rect2(10, 18, 12, h - 36), strip, 6)
	# Number and date.
	_str(ci, "#%d" % Daily.number(d), Vector2(44, 88), 60, Palette.TEXT)
	_str(ci, Daily.short_date(d), Vector2(46, 134), 30, Palette.TEXT_SOFT)
	# Name and chillies.
	var mx := 232.0
	var mid_w := w - mx - 330.0
	if L:
		_str(ci, _fit(L.title, 40, mid_w), Vector2(mx, 80), 40, Palette.TEXT)
		var n := 4 if L.spice >= 4 else 3
		if L.spice > 0:
			for i in n:
				DailyScreen.chilli(ci, Vector2(mx + 22 + i * 44, 122), i < L.spice, 0.8)
	# How it went.
	var ic := Vector2(w - 70, h / 2.0)
	var tx := w - 128.0
	if done:
		Daily.draw_badge_icon(ci, "delivered", ic, 74.0)
		var tries := int(r.get("attempts", 1))
		_str(ci, "%d %s · %s" % [tries, "try" if tries == 1 else "tries", Daily.clock(float(r.get("time", 0.0)))], Vector2(tx, 80), 34, Palette.TEXT, true)
		var line2 := ("%d pts" % int(r["score"])) if r.has("score") else "Solved"
		if Daily.late(r):
			line2 = "Late · " + line2
		var best := Daily.showoff(r)
		var lx := tx
		if best != "":
			Daily.draw_badge_icon(ci, best, Vector2(tx - 20, 120), 38.0)
			lx = tx - 50
		_str(ci, line2, Vector2(lx, 132), 30, Palette.TEXT_SOFT, true)
	elif out:
		ci.draw_circle(ic, 37.0, Palette.CRASH)
		Icons.draw(ci, "x", ic, 44.0, Color.WHITE)
		_str(ci, "Out of tries", Vector2(tx, 80), 34, Palette.TEXT, true)
		_str(ci, "Tap for stats", Vector2(tx, 128), 30, Palette.TEXT_SOFT, true)
	else:
		ci.draw_circle(ic, 37.0, Palette.ACCENT)
		Icons.draw(ci, "play", ic + Vector2(3, 0), 40.0, Color.WHITE)
		var started := int(r.get("attempts", 0)) > 0
		_str(ci, "Play" if not started else "Keep going", Vector2(tx, 80), 38, Palette.TEXT, true)
		var how := "Missed" if not started else "%d tries left" % Daily.tries_open(r)
		if r.get("frozen", false) and not started:
			how = "Missed · streak frozen"
		_str(ci, how, Vector2(tx, 128), 30, Palette.TEXT_SOFT, true)


func _draw() -> void:
	var cx := size.x / 2.0
	var f := UiTheme.font()
	if _wide:
		# One line along the top: the name by the back button, the two small lines beside it.
		var x := 180.0 + _left
		draw_string(f, Vector2(x, 108.0 + _top), "Archive", HORIZONTAL_ALIGNMENT_LEFT, -1, 76, Palette.TEXT)
		x += f.get_string_size("Archive", HORIZONTAL_ALIGNMENT_LEFT, -1, 76).x + 50.0
		draw_string(f, Vector2(x, 72.0 + _top), _fit("Missed one? Play it. It won't count toward your streak.", 30, size.x - x - 40.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Palette.TEXT_SOFT)
		draw_string(f, Vector2(x, 116.0 + _top), _fit(_tally, 30, size.x - x - 40.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Palette.TEXT_SOFT)
		return
	var lines := [["Archive", 96, Palette.TEXT, 120.0 + 96 * 0.8],
		["Missed one? Play it. It won't count toward your streak.", 32, Palette.TEXT_SOFT, 268.0],
		[_tally, 32, Palette.TEXT_SOFT, 318.0]]
	for ln in lines:
		var s: String = _fit(str(ln[0]), int(ln[1]), size.x - 60.0)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(ln[1])).x
		draw_string(f, Vector2(cx - w / 2.0, float(ln[3]) + _top), s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(ln[1]), ln[2])
