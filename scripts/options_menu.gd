class_name OptionsMenu
extends CanvasLayer
## The options card. The front page has sound, haptics, night mode and colorblind mode (aka Paul mode), then
## three pages to open: Controls (steering, D-pad hand, where the package chute goes, sideways play), Extras
## (package trail, route preview, replay ghost path) and Testers (rate levels, unlimited hints); then
## Feedback / Bug report and a link to the privacy policy. Every change is saved straight away (Progress.set_option) and
## takes effect live: Main re-themes for night mode and turns the screen for horizontal play, the game
## re-lays its controls out for the D-pad and the hand.

signal closed
## Feedback / Bug report was picked (the card closes; Main takes a screenshot and opens the report).
signal feedback_pressed
## Testers > Reset progress, confirmed: Main wipes the save and starts over.
signal reset_pressed
## The Test track (prototype rules): Main shows it.
signal lab_pressed

## The game's privacy policy, on the Last Mile site.
const PRIVACY_URL := "https://www.stevenhester.com/last-mile/privacy/"

const ROW_H := 116.0

var _root: Control
var _card: PanelContainer
var _rows: VBoxContainer
var _t := 0.0
var _page := ""       # "" is the front page; else a key of PAGES


func _ready() -> void:
	layer = 80
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiTheme.theme()
	_root.draw.connect(func(): _root.draw_rect(Rect2(Vector2.ZERO, _root.size), Color(0.1, 0.08, 0.16, 0.62)))
	_root.gui_input.connect(func(e: InputEvent):
		# A tap outside the card closes it.
		if e is InputEventMouseButton and e.pressed and not _card.get_global_rect().has_point(e.global_position):
			_close())
	add_child(_root)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(920, 0)
	center.add_child(_card)
	_style_card()
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 10)
	_card.add_child(_rows)
	for arg in OS.get_cmdline_user_args():      # debug: open on a page (for screenshots)
		if arg.begins_with("--options-page="):
			_page = arg.trim_prefix("--options-page=")
	_build()
	Progress.settings_changed.connect(_on_changed)
	_card.pivot_offset = _card.size / 2.0
	_card.scale = Vector2.ONE * 0.85
	_card.modulate.a = 0.0
	var tw := _card.create_tween().set_parallel()
	tw.tween_property(_card, "scale", Vector2.ONE * _fit_k(), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card, "modulate:a", 1.0, 0.15)
	Sfx.play("pop", 1.1, -6.0)


## Sideways the screen is short: shrink the card to fit.
func _fit_k() -> float:
	var h := _card.get_combined_minimum_size().y
	return minf(1.0, (_root.get_viewport_rect().size.y - 40.0) / maxf(h, 1.0))


func _style_card() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.CARD
	sb.set_corner_radius_all(64)
	sb.set_content_margin_all(48)
	sb.content_margin_top = 40
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 30
	sb.shadow_offset = Vector2(0, 14)
	sb.anti_aliasing = true
	_card.add_theme_stylebox_override("panel", sb)


## What's on each page. The front page keeps what people reach for (sound, haptics, night, colorblind) and
## opens the rest: Controls, Extras (things on trial) and Testers (for people helping test).
const PAGES := {"controls": "Controls", "extras": "Extras", "testers": "Testers"}


func _build() -> void:
	for c in _rows.get_children():
		c.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	if _page != "":
		var back := JuicyButton.new()
		back.icon_name = "undo"
		back.custom_minimum_size = Vector2(110, 104)
		back.pressed.connect(_go.bind(""))
		head.add_child(back)
	var title := _label(PAGES.get(_page, "Options"), 76, Palette.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(title)
	var done := JuicyButton.new()
	done.label = "Done"
	done.font_px = 42
	done.bg = Palette.GOOD
	done.fg = Color.WHITE
	done.custom_minimum_size = Vector2(220, 104)
	done.pressed.connect(_close)
	head.add_child(done)
	_rows.add_child(head)
	_gap(8)
	match _page:
		"controls":
			_rows.add_child(_choice("Steering", "drive_mode", [["draw", "Draw", "finger"], ["dpad", "D-pad", "dpad"]]))
			_rows.add_child(_choice("D-pad hand", "left_hand", [[false, "Right", "right"], [true, "Left", "left"]]))
			_rows.add_child(_sides())
			_rows.add_child(_flow())
			_rows.add_child(_toggle("Play sideways", "landscape", "turn"))
			return
		"extras":
			_rows.add_child(_toggle("Package trail", "trail", "trail", "your next packages follow the van on drones"))
			_rows.add_child(_toggle("Replay ghost path", "ghost_path", "ghost", "after a restart, your last try shows faintly"))
			_rows.add_child(_toggle("Hoardly ads", "hoardly_ads", "ad", "the Baron's commercials, in with the other pretend ads"))
			return
		"testers":
			_rows.add_child(_toggle("Rate jobs", "rate_levels", "star", "a quick card after each win; goes to Steven"))
			_rows.add_child(_toggle("Unlimited gas", "unlimited_hints", "gas", "extra hints and undos are free"))
			_rows.add_child(_toggle("Open every zone", "all_open", "key", "play any job, however many packages you've delivered"))
			_rows.add_child(_toggle("Full license", "licensed", "key", "pretend premium: no zone checkpoints"))
			_rows.add_child(_foresight())
			_gap(10)
			_rows.add_child(_my_data_button())
			_rows.add_child(_lab_button())
			_rows.add_child(_unlock_button())
			_rows.add_child(_reset_button())
			return
	_rows.add_child(_slider("Sound", "volume", "sound", ["Off", "Loud"], Progress.LOUDEST))
	_rows.add_child(_slider("Music", "music_volume", "note", ["Off", "Loud"], Progress.LOUDEST))
	_rows.add_child(_slider("Haptics", "haptics", "buzz", ["None", "Max"]))
	_rows.add_child(_toggle("Night mode", "night", "moon"))
	_rows.add_child(_toggle("Colorblind mode", "colorblind", "eye", "aka Paul mode"))
	_rows.add_child(_toggle("Send play stats", "play_stats", "megaphone", "time, undos, hints per job; no name, goes to Steven"))
	_rows.add_child(_toggle("I'm over 18", "adult", "lock", "rude words on the notice boards: to write, and to read"))
	_gap(6)
	_rows.add_child(_page_link("controls", "steer", "steering, hand, chute, sideways"))
	_rows.add_child(_page_link("extras", "trail", "trail, ghost path"))
	_rows.add_child(_page_link("testers", "star", "ratings, hints, unlock all, reset"))
	_gap(10)
	# What they hear from us (the same card the game asks with, opened on what's set now: NotifyPrefs).
	var nb := JuicyButton.new()
	nb.label = "Notifications"
	nb.icon_name = "megaphone"
	nb.font_px = 40
	nb.custom_minimum_size = Vector2(0, 110)
	nb.pressed.connect(func():
		Sfx.play("click")
		var card := NotifyPrefs.new()
		card.from_options = true
		add_child(card))
	_rows.add_child(nb)
	var fb := JuicyButton.new()
	fb.label = "Feedback / Bug report"
	fb.icon_name = "peek"
	fb.font_px = 40
	fb.custom_minimum_size = Vector2(0, 110)
	fb.pressed.connect(func():
		Sfx.play("click")
		feedback_pressed.emit()
		_close())
	_rows.add_child(fb)
	# What the game keeps (almost nothing), on the web; and which build this is, for bug chats.
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 22)
	var privacy := LinkButton.new()
	privacy.text = "Privacy policy"
	privacy.underline = LinkButton.UNDERLINE_MODE_ALWAYS
	privacy.add_theme_font_size_override("font_size", 34)
	for k in ["font_color", "font_hover_color", "font_focus_color"]:
		privacy.add_theme_color_override(k, Palette.TEXT_SOFT)
	privacy.add_theme_color_override("font_pressed_color", Palette.ACCENT)
	privacy.focus_mode = Control.FOCUS_NONE
	privacy.pressed.connect(func():
		Sfx.play("click")
		if not DebugRemote.on():
			OS.shell_open(PRIVACY_URL))
	foot.add_child(privacy)
	foot.add_child(_label("v%s (build %d)" % [Version.NUMBER, Version.BUILD], 30, Palette.TEXT_SOFT))
	_rows.add_child(foot)


## Unlock all cosmetics: every ride, paint, topper, trail and look goes in the garage (nothing is put on).
## What this phone's play records add up to (MyDataCard): estimated skill, standing among testers, per-job numbers.
func _my_data_button() -> JuicyButton:
	var b := JuicyButton.new()
	b.label = "Show my data"
	b.icon_name = "star"
	b.font_px = 38
	b.custom_minimum_size = Vector2(0, 110)
	b.pressed.connect(func():
		Sfx.play("click")
		get_parent().add_child(MyDataCard.new()))
	return b


## The Test track: jobs for rules that aren't in the game yet (LabScreen).
func _lab_button() -> JuicyButton:
	var b := JuicyButton.new()
	b.label = "Test track"
	b.icon_name = "steer"
	b.font_px = 38
	b.custom_minimum_size = Vector2(0, 110)
	b.pressed.connect(func():
		Sfx.play("click")
		lab_pressed.emit()
		_close())
	return b


func _unlock_button() -> JuicyButton:
	var b := JuicyButton.new()
	b.label = "Unlock all cosmetics"
	b.icon_name = "paint"
	b.font_px = 38
	b.custom_minimum_size = Vector2(0, 110)
	b.pressed.connect(func():
		var n := Progress.unlock_all_cosmetics()
		Sfx.play("kaching", 1.1, -4.0)
		b.label = "All yours! (%d new)" % n if n > 0 else "You have them all"
		b.bg = Palette.GOOD
		b.fg = Color.WHITE
		b.restyle())
	return b


## Reset progress: a first tap arms it (it goes red and asks again), a second within a few seconds wipes
## every level, star, present, key and Dollaroo. Settings stay.
func _reset_button() -> JuicyButton:
	var b := JuicyButton.new()
	b.label = "Reset progress"
	b.icon_name = "retry"
	b.font_px = 38
	b.custom_minimum_size = Vector2(0, 110)
	var armed := [false]
	b.pressed.connect(func():
		if not armed[0]:
			armed[0] = true
			Sfx.play("bonk", 1.1, -6.0)
			b.label = "Tap again: wipe everything"
			b.bg = Palette.CRASH
			b.fg = Color.WHITE
			b.restyle()
			get_tree().create_timer(4.0).timeout.connect(func():
				if is_instance_valid(b) and armed[0]:
					armed[0] = false
					b.label = "Reset progress"
					b.bg = Color(0, 0, 0, 0)
					b.fg = Color(0, 0, 0, 0)
					b.restyle())
			return
		Sfx.play("whoosh", 0.8, -4.0)
		reset_pressed.emit()
		_close())
	return b


## A row that opens another page of options: the whole row is one chunky button (icon, name, what's in it,
## and a chevron), so it reads as something to tap.
func _page_link(page: String, icon: String, sub: String) -> Control:
	var b := JuicyButton.new()
	b.custom_minimum_size = Vector2(0, 124)
	b.pressed.connect(_go.bind(page))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 22
	row.offset_right = -22
	row.offset_bottom = -8
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := Control.new()
	ic.custom_minimum_size = Vector2(64, 0)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect(func(): Icons.draw(ic, icon, Vector2(32, ic.size.y / 2.0), 52.0, Palette.TEXT))
	row.add_child(ic)
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", -6)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(PAGES[page], 44, Palette.TEXT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.add_child(l)
	var s2 := _label(sub, 28, Palette.TEXT_SOFT)
	s2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.add_child(s2)
	row.add_child(names)
	var chev := Control.new()
	chev.custom_minimum_size = Vector2(56, 0)
	chev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chev.draw.connect(func():
		var c := Vector2(28, chev.size.y / 2.0)
		DrawUtil.rrect(chev, Rect2(c - Vector2(26, 26), Vector2(52, 52)), Palette.ACCENT, 26)
		chev.draw_polyline(PackedVector2Array([c + Vector2(-6, -12), c + Vector2(7, 0), c + Vector2(-6, 12)]), Color.WHITE, 6.0, true))
	row.add_child(chev)
	b.add_child(row)
	return b


func _go(page: String) -> void:
	Sfx.play("click")
	_page = page
	_build()
	_refit.call_deferred()


func _gap(h: float) -> void:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_child(g)


func _label(text: String, px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _row(name: String, icon: String, sub := "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, ROW_H)
	row.add_theme_constant_override("separation", 18)
	var ic := Control.new()
	ic.custom_minimum_size = Vector2(64, ROW_H)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect(func(): Icons.draw(ic, icon, Vector2(32, ROW_H / 2.0), 52.0, Palette.TEXT_SOFT))
	row.add_child(ic)
	var l := _label(name, 44, Palette.TEXT)
	l.custom_minimum_size = Vector2(280, 0)
	if sub == "":
		row.add_child(l)
		return row
	# A little line under the name.
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", -6)
	names.add_child(l)
	names.add_child(_label(sub, 28, Palette.TEXT_SOFT))
	row.add_child(names)
	return row


## Two (or more) chunky choices side by side; the chosen one is filled in.
func _choice(name: String, key: String, opts: Array) -> HBoxContainer:
	var icon: String = opts[0][2] if key != "left_hand" else ("left" if Progress.left_hand else "right")
	var row := _row(name, "steer" if key == "drive_mode" else "hand")
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(box)
	for o in opts:
		var on: bool = Progress.get(key) == o[0]
		var b := JuicyButton.new()
		b.label = o[1]
		b.icon_name = o[2]
		b.font_px = 36
		b.icon_scale = 0.8
		b.custom_minimum_size = Vector2(196, 96)
		b.bg = Palette.ACCENT if on else Color(0, 0, 0, 0)
		b.fg = Color.WHITE if on else Color(0, 0, 0, 0)
		var value: Variant = o[0]
		b.pressed.connect(func():
			if Progress.get(key) == value:
				return
			Sfx.play("click")
			Sfx.haptic(12, 0.6, "options_menu:_choice")
			if key == "drive_mode":
				Progress.set_drive_mode(value)
			else:
				Progress.set_option(key, value))
		box.add_child(b)
	return row


## Where the package chute goes: four choices on a line of their own under the name.
func _sides() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var row := _row("Package chute", "chute")
	var note := _label("always on top sideways" if Progress.landscape else ("Auto: whatever gives the map most room" if Progress.stack_side == "auto" else ""), 26, Palette.TEXT_SOFT)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(note)
	col.add_child(row)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	col.add_child(box)
	for o in [["auto", "Auto"], ["left", "Left"], ["right", "Right"], ["top", "Top"], ["bottom", "Bottom"]]:
		var on: bool = Progress.stack_side == o[0]
		var b := JuicyButton.new()
		b.label = o[1]
		b.icon_name = "side_" + o[0]
		b.font_px = 30
		b.icon_scale = 0.7
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 96)
		b.bg = Palette.ACCENT if on else Color(0, 0, 0, 0)
		b.fg = Color.WHITE if on else Color(0, 0, 0, 0)
		var value: String = o[0]
		b.pressed.connect(func():
			if Progress.stack_side == value:
				return
			Sfx.play("click")
			Sfx.haptic(12, 0.6, "options_menu:_sides")
			Progress.stack_chosen = true
			Progress.set_option("stack_side", value))
		box.add_child(b)
	return col


## Which way the chute runs: which end the next package is at. Two wide buttons on a line of their own, named
## for how the chute lies right now (along the board, or standing beside it; Auto can be either).
func _flow() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var lying: bool = Progress.landscape or Progress.stack_side in ["top", "bottom"]
	var auto: bool = not Progress.landscape and Progress.stack_side == "auto"
	var row := _row("Chute runs", "chute")
	var note := _label("flipped: next package at the left, or the bottom" if auto else "", 26, Palette.TEXT_SOFT)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(note)
	col.add_child(row)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	col.add_child(box)
	var opts := [["ltr", "Next on top", "up"], ["rtl", "Next at bottom", "down"]]
	if auto:
		opts = [["ltr", "Normal", "right"], ["rtl", "Flipped", "left"]]
	elif lying:
		opts = [["ltr", "Left to right", "right"], ["rtl", "Right to left", "left"]]
	for o in opts:
		var on: bool = Progress.stack_flow == o[0]
		var b := JuicyButton.new()
		b.label = o[1]
		b.icon_name = o[2]
		b.font_px = 32
		b.icon_scale = 0.7
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 96)
		b.bg = Palette.ACCENT if on else Color(0, 0, 0, 0)
		b.fg = Color.WHITE if on else Color(0, 0, 0, 0)
		var value: String = o[0]
		b.pressed.connect(func():
			if Progress.stack_flow == value:
				return
			Sfx.play("click")
			Sfx.haptic(12, 0.6, "options_menu:_flow")
			Progress.set_option("stack_flow", value))
		box.add_child(b)
	return col


## Headlights (an experiment): how far ahead of the van a route can be planned. Off is the game as it's
## always been (plan the whole route, then send it); Earned is as bright as bosses beaten have made them;
## a number fixes it, for trying things out.
func _foresight() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var row := _row("Headlights", "peek")
	var says := "off: plan the whole route, then drive (old way)"
	if Progress.foresight < 0 and Progress.headlights() == 0:
		says = "dark until you finish job %d" % Progress.LIGHTS_LEVEL
	elif Progress.foresight < 0:
		says = "%s: plan %d ahead, the van follows" % [Progress.light_name(Progress.headlights()), Progress.headlights()]
	elif Progress.foresight > 0:
		says = "fixed: plan %d ahead, the van follows" % Progress.foresight
	var note := _label(says, 26, Palette.TEXT_SOFT)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(note)
	col.add_child(row)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	col.add_child(box)
	for o in [[0, "Off"], [-1, "Earned"], [1, "1"], [2, "2"], [3, "3"], [5, "5"]]:
		var on: bool = Progress.foresight == o[0]
		var b := JuicyButton.new()
		b.label = o[1]
		b.font_px = 30
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 2.0 if str(o[1]).length() > 1 else 1.0
		b.custom_minimum_size = Vector2(0, 96)
		b.bg = Palette.ACCENT if on else Color(0, 0, 0, 0)
		b.fg = Color.WHITE if on else Color(0, 0, 0, 0)
		var value: int = o[0]
		b.pressed.connect(func():
			if Progress.foresight == value:
				return
			Sfx.play("click")
			Sfx.haptic(12, 0.6, "options_menu:_foresight")
			Progress.set_option("foresight", value))
		box.add_child(b)
	return col


## A big switch: a pill with a knob that slides across.
func _toggle(name: String, key: String, icon: String, sub := "") -> HBoxContainer:
	var row := _row(name, icon, sub)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	var sw := Switch.new()
	sw.on = bool(Progress.get(key))
	sw.custom_minimum_size = Vector2(170, 96)
	sw.toggled.connect(func(v: bool):
		Sfx.play("click", 1.1 if v else 0.9)
		Sfx.haptic(14, 0.7, "options_menu:_toggle")
		Progress.set_option(key, v))
	row.add_child(sw)
	return row


## `span`: the setting at the far right (the sound sliders go to 125%; a mark shows where 100% is).
func _slider(name: String, key: String, icon: String, ends: Array, span := 1.0) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	var row := _row(name, icon)
	var val := _label("", 36, Palette.TEXT_SOFT)
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	col.add_child(row)
	var sl := OptionSlider.new()
	sl.value = float(Progress.get(key)) / span
	sl.mark = 1.0 / span if span > 1.0 else -1.0
	sl.custom_minimum_size = Vector2(0, 92)
	sl.ends = ends
	var show := func(v: float):
		val.text = ends[0] if v <= 0.01 else ("%d%%" % int(round(v * span * 100.0)))
	show.call(sl.value)
	sl.moved.connect(func(v: float):
		show.call(v)
		Progress.set(key, v * span)
		if key == "volume":
			Progress.apply_volume()
		elif key == "music_volume":
			Progress.music = v > 0.001
			get_tree().call_group("music_level", "refresh_level")
		elif key == "haptics":
			# Feel it: a tap at the new strength (none at zero).
			Sfx.haptic(16, 1.0, "options_menu:_slider"))
	sl.stepped.connect(func(v: float):
		if key == "volume":
			Sfx.play("tick", 0.8 + 0.6 * v, -4.0))
	sl.released.connect(func(v: float): Progress.set_option(key, v * span))
	col.add_child(sl)
	return col


func _on_changed() -> void:
	# Night mode re-colours the card; any change refreshes which choices are lit.
	_style_card()
	_build()
	_refit.call_deferred()


## The card is a different height on each page: keep it centred and inside the screen.
func _refit() -> void:
	_card.reset_size()
	_card.pivot_offset = _card.size / 2.0
	_card.scale = Vector2.ONE * _fit_k()


func _close() -> void:
	if Progress.settings_changed.is_connected(_on_changed):
		Progress.settings_changed.disconnect(_on_changed)
	Sfx.play("click")
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := _card.create_tween().set_parallel()
	tw.tween_property(_card, "scale", Vector2.ONE * 0.9, 0.14)
	tw.tween_property(_card, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(func():
		closed.emit()
		queue_free())


## A pill switch with a knob.
class Switch:
	extends Control
	signal toggled(on: bool)
	var on := false
	var _k := -1.0

	func _ready() -> void:
		_k = 1.0 if on else 0.0
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			accept_event()
			on = not on
			toggled.emit(on)

	func _process(delta: float) -> void:
		var want := 1.0 if on else 0.0
		if absf(_k - want) > 0.001:
			_k = move_toward(_k, want, delta * 7.0)
			queue_redraw()

	func _draw() -> void:
		var h := size.y * 0.78
		var r := Rect2(Vector2(0, (size.y - h) / 2.0), Vector2(size.x, h))
		var track := Color(Palette.TEXT, 0.16).lerp(Palette.GOOD, _k)
		DrawUtil.rrect(self, Rect2(r.position + Vector2(0, 5), r.size), Color(0, 0, 0, 0.12), h / 2.0)
		DrawUtil.rrect(self, r, track, h / 2.0)
		var knob := h * 0.42
		var x := lerpf(r.position.x + h / 2.0, r.end.x - h / 2.0, _k)
		draw_circle(Vector2(x, size.y / 2.0 + 4), knob, Color(0, 0, 0, 0.18))
		draw_circle(Vector2(x, size.y / 2.0), knob, Color.WHITE)


## A chunky slider: drag (or tap) anywhere along it. Emits moved while dragging, stepped every tenth, and
## released at the end.
class OptionSlider:
	extends Control
	signal moved(value: float)
	signal stepped(value: float)
	signal released(value: float)
	var value := 0.5
	var ends: Array = ["", ""]
	var mark := -1.0          # where to draw a small notch (the 100% point on a slider that goes past it)
	var _down := false
	var _last_step := -1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _set_from(x: float) -> void:
		var pad := size.y * 0.42
		value = clampf((x - pad) / maxf(size.x - pad * 2.0, 1.0), 0.0, 1.0)
		var step := int(round(value * 10.0))
		if step != _last_step:
			_last_step = step
			stepped.emit(value)
		moved.emit(value)
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			_down = e.pressed
			if _down:
				_set_from(e.position.x)
			else:
				released.emit(value)
		elif e is InputEventMouseMotion and _down:
			accept_event()
			_set_from(e.position.x)

	func _draw() -> void:
		var pad := size.y * 0.42
		var y := size.y / 2.0
		var w := size.x - pad * 2.0
		DrawUtil.rrect(self, Rect2(pad - 14, y - 14, w + 28, 28), Color(Palette.TEXT, 0.14), 14)
		DrawUtil.rrect(self, Rect2(pad - 14, y - 14, w * value + 28, 28), Palette.ACCENT, 14)
		if mark > 0.0:
			var mx := pad + w * mark
			draw_line(Vector2(mx, y - 24), Vector2(mx, y + 24), Color(Palette.TEXT, 0.35), 4.0, true)
		var x := pad + w * value
		var r := size.y * 0.36 * (1.12 if _down else 1.0)
		draw_circle(Vector2(x, y + 5), r, Color(0, 0, 0, 0.18))
		draw_circle(Vector2(x, y), r, Color.WHITE)
		draw_circle(Vector2(x, y), r * 0.42, Palette.ACCENT)
