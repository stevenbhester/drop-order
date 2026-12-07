class_name MyDataCard
extends CanvasLayer
## "Your data": what a tester's own play records add up to, from Options, Testers, "Show my data". The server
## works it out from everyone's records (heroku-musicgrid, lastmile/skill.js) and tells a phone only its own:
## an estimated skill out of 100; an estimated grit (how likely they are to push on without asking for help
## when a job gets hard); where each of those stands among the testers (said only when it's the top 60%:
## nobody needs telling they're in the bottom half; and never how many testers there are); and the same
## per-job numbers Steven's stats page shows for each tester. Asked for by the random id only this phone has;
## nothing else is sent.

## Standing worth saying: "Top N%" shows from here up.
const SAY_TOP := 60

var _root: Control
var _card: PanelContainer
var _col: VBoxContainer
var _http: HTTPRequest


## Where to ask ("-- --ratings-url=..." moves it with the ratings, for testing).
static func url() -> String:
	return Rating.url().trim_suffix("/ratings") + "/me"


func _ready() -> void:
	layer = 97
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiTheme.theme()
	_root.draw.connect(func(): _root.draw_rect(Rect2(Vector2.ZERO, _root.size), Color(0.1, 0.08, 0.16, 0.62)))
	_root.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and not _card.get_global_rect().has_point(e.global_position):
			_close())
	add_child(_root)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	_card = PanelContainer.new()
	var w := minf(900.0, _root.get_viewport_rect().size.x - 60.0)
	_card.custom_minimum_size = Vector2(w, 0)
	center.add_child(_card)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.CARD
	sb.set_corner_radius_all(64)
	sb.set_content_margin_all(52)
	sb.content_margin_top = 36
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 30
	sb.shadow_offset = Vector2(0, 14)
	sb.anti_aliasing = true
	_card.add_theme_stylebox_override("panel", sb)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 14)
	_card.add_child(_col)
	_card.pivot_offset = Vector2(w / 2.0, 400)
	_card.scale = Vector2.ONE * 0.9
	_card.modulate.a = 0.0
	var tw := _card.create_tween().set_parallel()
	tw.tween_property(_card, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card, "modulate:a", 1.0, 0.12)
	if Progress.device_id == "":
		_say("Nothing yet", "There are no play records from this phone. Turn on Send play stats in Options and play a few jobs.")
		return
	_say("Your data", "Asking Dispatch...")
	_http = HTTPRequest.new()
	_http.timeout = 15.0
	_http.request_completed.connect(_answered)
	add_child(_http)
	var err := _http.request(url(), PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify({"device": Progress.device_id}))
	if err != OK:
		_say("Your data", "Couldn't reach Dispatch. Try again later.")


func _answered(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var d = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
	if code != 200 or not d is Dictionary:
		_say("Your data", "Couldn't reach Dispatch. Try again later.")
		return
	if not bool(d.get("enough", false)):
		_say("Not enough yet", "There's too little to go on so far. Play a few more jobs (with Send play stats on in Options) and look again.")
		return
	_show(d)


func _clear() -> void:
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()


func _say(title: String, line: String) -> void:
	_clear()
	_col.add_child(_label(title, 64, Palette.TEXT))
	var l := _label(line, 36, Palette.TEXT_SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_col.add_child(l)
	_col.add_child(_done())


func _show(d: Dictionary) -> void:
	_clear()
	_col.add_child(_label("Your data", 64, Palette.TEXT))
	var skill := clampi(int(d.get("skill", 0)), 0, 100)
	var grit := clampi(int(d.get("grit", 0)), 0, 100)
	_col.add_child(_meter(str(skill), "Estimated skill, out of 100", skill, Palette.ACCENT, int(d.get("skillTop", 100)), "skill"))
	_col.add_child(_meter("%d%%" % grit, "Grit: how likely you are to push on without asking for help", grit, Palette.GOOD, int(d.get("gritTop", 100)), "grit"))
	_col.add_child(_rule())
	var per: Dictionary = d.get("perJob", {}) if d.get("perJob") is Dictionary else {}
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 8)
	var rows := []
	# Against par (the usual time, hints and tries for each job; what par is stays with Dispatch).
	if d.get("vsPar") != null:
		var v := int(d.get("vsPar"))
		rows.append(["Against par", "%d%% %s overall" % [absi(v), "better" if v >= 0 else "worse"]])
		if d.get("parTime") != null:
			var t := int(d.get("parTime"))
			rows.append(["  time", "%d%% %s on a typical job" % [absi(t), "faster" if t >= 0 else "slower"]])
		if d.get("parHints") != null:
			rows.append(["  hints", _more_or_fewer(float(d.get("parHints")), "a job")])
		if d.get("parTries") != null:
			rows.append(["  tries", _more_or_fewer(float(d.get("parTries")), "a job")])
	rows.append_array([
		["Furthest job", str(int(d.get("furthest", 0)))],
		["Jobs played", "%d (%d finished)" % [int(d.get("jobsPlayed", 0)), int(d.get("jobsWon", 0))]],
		["Sessions", str(int(d.get("sessions", 0)))],
		["Time a job", _secs(per.get("secs"))],
		["Hints a job", _one(per.get("hints"))],
		["Calls a job", _one(per.get("calls"))],
		["Undos a job", _one(per.get("undos"))],
		["Restarts a job", _one(per.get("restarts"))],
	])
	var given: Dictionary = d.get("ratings", {}) if d.get("ratings") is Dictionary else {}
	if int(d.get("jobsRated", 0)) > 0:
		rows.append(["Jobs rated", str(int(d.get("jobsRated", 0)))])
		rows.append(["You rate them", "difficulty %s, fun %s, frustration %s" % [_one(given.get("difficulty")), _one(given.get("fun")), _one(given.get("frustration"))]])
	for r in rows:
		grid.add_child(_label(r[0], 34, Palette.TEXT_SOFT))
		var v := _label(r[1], 34, Palette.TEXT)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(v)
	_col.add_child(grid)
	var note := _label("Estimates, from your play records. Skill: how you did next to the other testers and to par, and how much of the game you've beaten. Grit: of the jobs that got hard, how many you saw through without a hint (three calls count as one). A try is a retry; an undo is a part of one. They move as you play.", 28, Palette.TEXT_SOFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_col.add_child(note)
	_col.add_child(_done())


## One estimate: the number big, what it is, a bar it fills, and (if it's worth saying) where it stands.
func _meter(big: String, what: String, fill: int, col: Color, top: int, of_what: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	var num := _label(big, 118, col, true)
	num.custom_minimum_size = Vector2(250, 0)
	head.add_child(num)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	var l := _label(what, 32, Palette.TEXT_SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(l)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 26)
	bar.draw.connect(func():
		DrawUtil.rrect(bar, Rect2(Vector2.ZERO, bar.size), Color(Palette.TEXT, 0.12), 13)
		DrawUtil.rrect(bar, Rect2(Vector2.ZERO, Vector2(maxf(26.0, bar.size.x * fill / 100.0), bar.size.y)), col, 13))
	side.add_child(bar)
	head.add_child(side)
	box.add_child(head)
	if top <= SAY_TOP:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var star := Control.new()
		star.custom_minimum_size = Vector2(40, 44)
		star.draw.connect(func(): Icons.star(star, Vector2(20, 24), 15.0, Palette.STAR_GOLD))
		row.add_child(star)
		row.add_child(_label("Top %d%% of testers for %s" % [top, of_what], 38, Palette.TEXT))
		box.add_child(row)
	return box


func _more_or_fewer(v: float, per: String) -> String:
	if absf(v) < 0.05:
		return "right on par"
	return "%.1f %s %s" % [absf(v), "fewer" if v < 0.0 else "more", per]


func _secs(v: Variant) -> String:
	if v == null:
		return "-"
	var s := float(v)
	return "%d:%02d" % [int(s) / 60, int(s) % 60] if s >= 60.0 else "%d s" % int(round(s))


func _one(v: Variant) -> String:
	return "-" if v == null else "%.1f" % float(v)


func _rule() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 14)
	c.draw.connect(func(): c.draw_line(Vector2(0, 7), Vector2(c.size.x, 7), Color(Palette.TEXT, 0.14), 3.0))
	return c


func _done() -> JuicyButton:
	var b := JuicyButton.new()
	b.label = "Done"
	b.font_px = 42
	b.bg = Palette.GOOD
	b.fg = Color.WHITE
	b.custom_minimum_size = Vector2(0, 110)
	b.pressed.connect(func():
		Sfx.play("click")
		_close())
	return b


func _label(text: String, px: int, c: Color, heavy := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	if heavy:
		l.add_theme_font_override("font", UiTheme.font())
	return l


func _close() -> void:
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := _card.create_tween().set_parallel()
	tw.tween_property(_card, "scale", Vector2.ONE * 0.9, 0.14)
	tw.tween_property(_card, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(queue_free)
