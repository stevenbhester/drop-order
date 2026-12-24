class_name PatchNotes
extends CanvasLayer
## What's new: the patch notes card the title screen's version badge opens. The newest release is up top
## in full colour; older ones follow, softer, for anyone scrolling back. Opening it marks the version seen.

signal closed

## Just this build's changes (Version.BUILD_NOTES), the card the title opens once after an update.
var build_only := false
## With build_only: the earlier releases' notes follow the build's own (how the title's version badge opens it).
var with_history := false

var _root: Control
var _card: PanelContainer
var _t := 0.0                # seconds the card's been up (the build card's hero plays off it)
var _hero: Control
static var _fonts := {}


## Fredoka at a weight (it's a variable font; the game's own text is 600): 700 for headlines, 500 for the
## small print, so a **bold** phrase in it reads as bold.
static func weight(w: int) -> Font:
	if not _fonts.has(w):
		var f: Font = UiTheme.font()
		var path := "res://assets/fonts/Fredoka.ttf"
		if ResourceLoader.exists(path):
			var fv := FontVariation.new()
			fv.base_font = load(path)
			fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
			fv.fallbacks = [UiTheme.font()]
			f = fv
		_fonts[w] = f
	return _fonts[w]


func _ready() -> void:
	layer = 80
	if build_only:
		Progress.see_build(Version.BUILD)
	if not build_only or with_history:
		Progress.see_version(Version.NUMBER)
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
	var vp := _root.get_viewport_rect().size
	_card.custom_minimum_size = Vector2(minf(920.0, vp.x - 60.0), minf(1420.0, vp.y - 120.0))
	center.add_child(_card)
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
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	_card.add_child(col)
	var done := JuicyButton.new()
	done.label = "Done"
	done.font_px = 42
	done.bg = Palette.GOOD
	done.fg = Color.WHITE
	done.custom_minimum_size = Vector2(220, 104)
	done.pressed.connect(_close)
	if build_only:
		# A named drop: its poster up top, the headline acts under it, one big way out at the bottom.
		sb.set_content_margin_all(28)
		_hero = Control.new()
		_hero.custom_minimum_size = Vector2(0, 400)
		_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hero.clip_contents = true
		_hero.draw.connect(_draw_hero)
		col.add_child(_hero)
	else:
		var head := HBoxContainer.new()
		var title := _label("What's new", 72, Palette.TEXT)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		head.add_child(done)
		col.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	if build_only:
		list.add_theme_constant_override("separation", 16)
		var acts := 0
		var also := false
		for n in Version.BUILD_NOTES:
			var row: Control
			if n is Dictionary:
				row = _act(n)
				acts += 1
			else:
				if not also:
					also = true
					var h := _label("ALSO", 30, Palette.TEXT_SOFT)
					h.add_theme_font_override("font", weight(700))
					list.add_child(h)
				row = _bullet(str(n), true)
			list.add_child(row)
			# They arrive one after another.
			row.modulate.a = 0.0
			var tw2 := row.create_tween()
			tw2.tween_interval(0.25 + 0.09 * list.get_child_count())
			tw2.tween_property(row, "modulate:a", 1.0, 0.22)
		done.label = "Done"
		done.font_px = 48
		done.custom_minimum_size = Vector2(0, 124)
		col.add_child(done)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--card-scroll="):
				# Debug: start scrolled that far down (the playtest harness has a mouse, and only a finger scrolls).
				var to := a.trim_prefix("--card-scroll=").to_int()
				get_tree().create_timer(0.3).timeout.connect(func(): scroll.scroll_vertical = to)
	for i in (0 if build_only and not with_history else Version.NOTES.size()):
		var rel: Dictionary = Version.NOTES[i]
		var latest := i == 0 and not build_only
		if i > 0 or build_only:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 26)
			list.add_child(gap)
		list.add_child(_heading(rel, latest))
		for n in rel["notes"]:
			list.add_child(_bullet(n, latest))
	_card.pivot_offset = _card.custom_minimum_size / 2.0
	_card.scale = Vector2.ONE * 0.85
	_card.modulate.a = 0.0
	var tw := _card.create_tween().set_parallel()
	tw.tween_property(_card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card, "modulate:a", 1.0, 0.15)
	Sfx.play("pop", 1.1, -6.0)
	if build_only:
		Sfx.play("win", 1.0, -9.0)


func _process(delta: float) -> void:
	_t += delta
	if _hero:
		_hero.queue_redraw()


## The build card's poster: a night sky, the fire, and the drop's name landing over it.
func _draw_hero() -> void:
	var sz := _hero.size
	var r := Rect2(Vector2.ZERO, sz)
	DrawUtil.rrect(_hero, r, Color("191530"), 44)
	# Dusk low down, behind the fire: the sky warms toward the ground.
	var warm := Color("55283a")
	var top := Color("191530")
	_hero.draw_polygon(PackedVector2Array([Vector2(0, 90), Vector2(sz.x, 90), Vector2(sz.x, sz.y - 44), Vector2(0, sz.y - 44)]),
		PackedColorArray([top, top, warm, warm]))
	DrawUtil.rrect(_hero, Rect2(0, sz.y - 90, sz.x, 90), warm, 44)
	# Stars.
	for k in 26:
		var p := Vector2(fposmod(k * 137.5, sz.x - 40.0) + 20.0, fposmod(k * 61.3, sz.y * 0.55) + 14.0)
		var a := 0.35 + 0.45 * (0.5 + 0.5 * sin(_t * (1.3 + (k % 5) * 0.4) + k))
		_hero.draw_circle(p, 2.0 + (k % 3), Color(1, 0.96, 0.85, a))
	# The fire, and its light.
	var base := Vector2(sz.x / 2.0, 252.0)
	for k in 5:
		_hero.draw_circle(base + Vector2(0, -90), 270.0 - 44.0 * k, Color(Color("ffb347"), 0.05))
	# (The ground it all stands on.)
	_hero.draw_set_transform(base + Vector2(0, 8), 0.0, Vector2(1.0, 0.09))
	_hero.draw_circle(Vector2.ZERO, sz.x * 0.47, Color("2a1c2e"))
	_hero.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	FireScene.draw_prop(_hero, "smores", base + Vector2(-sz.x * 0.33, 4), 170.0, _t, 2, false)
	FireScene.draw_prop(_hero, "firstaid", base + Vector2(sz.x * 0.33, 4), 170.0, _t, 5, false)
	FireScene.draw_fire(_hero, base, 74.0, 5, _t)
	# Which build.
	var f7 := weight(700)
	var tag := "BUILD %d  ·  v%s" % [Version.BUILD, Version.NUMBER]
	var tw := f7.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	DrawUtil.rrect(_hero, Rect2(22, 20, tw + 40, 50), Color(1, 1, 1, 0.16), 25)
	_hero.draw_string(f7, Vector2(42, 55), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("ffe9c7"))
	var nw := f7.get_string_size("NEW", HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	DrawUtil.rrect(_hero, Rect2(sz.x - nw - 62, 20, nw + 40, 50), Palette.ACCENT, 25)
	_hero.draw_string(f7, Vector2(sz.x - nw - 42, 55), "NEW", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
	# The name: lands with a bounce, as big as fits.
	var name := Version.BUILD_NAME.to_upper()
	var px := 124
	while px > 40 and f7.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > sz.x - 56.0:
		px -= 2
	var land := clampf((_t - 0.12) / 0.45, 0.0, 1.0)
	var pop := 1.0 + 0.5 * pow(1.0 - land, 2.0) - 0.06 * sin(land * PI)
	var nwid := f7.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(sz.x / 2.0, 306.0)
	_hero.draw_set_transform(at, -0.025, Vector2.ONE * pop)
	_hero.draw_string_outline(f7, Vector2(-nwid / 2.0, px * 0.34 + 5.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 18, Color(Color("191530"), land))
	_hero.draw_string(f7, Vector2(-nwid / 2.0, px * 0.34 + 5.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Color("c2410c"), land))
	_hero.draw_string_outline(f7, Vector2(-nwid / 2.0, px * 0.34), name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 10, Color(Color("191530"), land))
	_hero.draw_string(f7, Vector2(-nwid / 2.0, px * 0.34), name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Color("ffd866"), land))
	_hero.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var line := Version.BUILD_TAGLINE
	var f5 := weight(600)
	var lpx := 32
	while lpx > 22 and f5.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, lpx).x > sz.x - 48.0:
		lpx -= 1
	var lw := f5.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, lpx).x
	var la := clampf((_t - 0.5) / 0.3, 0.0, 1.0)
	_hero.draw_string(f5, Vector2((sz.x - lw) / 2.0, 382.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, lpx, Color(1, 0.95, 0.88, la))


## One headline act: its picture, its headline, and the pitch (with its **bold** phrases bold).
func _act(n: Dictionary) -> PanelContainer:
	var tint := Color(str(n.get("tint", "ff7a59")))
	var dark: bool = Palette.CARD.get_luminance() < 0.4
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tint, 0.16 if dark else 0.11)
	sb.set_corner_radius_all(36)
	sb.set_content_margin_all(22)
	sb.border_color = Color(tint, 0.5)
	sb.border_width_left = 8
	sb.anti_aliasing = true
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE    # (nothing in an act takes the finger: the list scrolls under it)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var art := Art.new()
	art.kind = str(n.get("art", ""))
	art.tint = tint
	row.add_child(art)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	var head := _label(str(n.get("head", "")).to_upper(), 42, tint.lightened(0.25) if dark else tint.darkened(0.32))
	head.add_theme_font_override("font", weight(700))
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_theme_constant_override("line_spacing", -6)
	words.add_child(head)
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_font_override("normal_font", weight(450))
	body.add_theme_font_override("bold_font", weight(700))
	body.add_theme_font_size_override("normal_font_size", 31)
	body.add_theme_font_size_override("bold_font_size", 31)
	body.add_theme_color_override("default_color", Palette.TEXT)
	# **this** is bold.
	var parts := str(n.get("text", "")).split("**")
	var bb := ""
	for i in parts.size():
		bb += ("[b]%s[/b]" % parts[i]) if i % 2 == 1 else parts[i]
	body.text = bb
	words.add_child(body)
	return panel


## A headline act's little moving picture.
class Art extends Control:
	var kind := ""
	var tint := Color.WHITE
	var _t := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(140, 140)
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _process(delta: float) -> void:
		_t += delta
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var c := size / 2.0
		var bob := Vector2(0, sin(_t * 2.4) * 4.0)
		var f := PatchNotes.weight(700)
		match kind:
			"fire":
				DrawUtil.rrect(self, r, Color("231a3a"), 32)
				for k in 3:
					draw_circle(Vector2(c.x, size.y - 50), 70.0 - 16.0 * k, Color(Color("ffb347"), 0.1))
				FireScene.draw_fire(self, Vector2(c.x, size.y - 20), 40.0, 4, _t)
			"tend":
				DrawUtil.rrect(self, r, Color("bfe6a8"), 32)
				DrawUtil.rrect(self, Rect2(0, size.y - 36, size.x, 36), Color("8ccf7a"), 32)
				FireScene.draw_prop(self, "smores", Vector2(c.x, size.y - 22), 120.0, _t, 2, false)
			"friends":
				DrawUtil.rrect(self, r, tint, 32)
				Icons.draw(self, "people", c + Vector2(0, 6) + bob, 96.0, Color.WHITE)
				# A little something said loudly.
				var say := c + Vector2(36, -44) - bob
				DrawUtil.rrect(self, Rect2(say - Vector2(22, 14), Vector2(44, 28)), Color("ffd866"), 14)
				draw_string(f, say + Vector2(-13, 9), "!!!", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("5a3d00"))
			"speed":
				DrawUtil.rrect(self, r, tint, 32)
				# A stopwatch, its hand flying round.
				var w := c + Vector2(0, 8)
				DrawUtil.rrect(self, Rect2(w + Vector2(-9, -62), Vector2(18, 20)), Color.WHITE, 5)
				draw_line(w + Vector2(30, -38), w + Vector2(40, -48), Color.WHITE, 9, true)
				draw_circle(w, 46, Color.WHITE)
				draw_circle(w, 36, Color("fff3d6"))
				for k in 12:
					var a := TAU * k / 12.0
					draw_line(w + Vector2(cos(a), sin(a)) * 28, w + Vector2(cos(a), sin(a)) * 33, Color(tint.darkened(0.35), 0.7), 3)
				var ha := _t * 5.0 - PI / 2.0
				draw_line(w, w + Vector2(cos(ha), sin(ha)) * 26, Color("e8503f"), 6, true)
				draw_circle(w, 6, Color("3b3346"))
			"sage":
				DrawUtil.rrect(self, r, Color("3a2a66"), 32)
				for k in 5:
					var a := _t * 0.7 + TAU * k / 5.0
					Icons.star(self, c + Vector2(cos(a) * 48, sin(a) * 44), 8.0 + 3.0 * sin(_t * 3.0 + k), Color("ffd866"), _t + k)
				var q := "?"
				var px := 92
				var qw := f.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				draw_set_transform(c + bob, sin(_t * 1.7) * 0.12, Vector2.ONE)
				draw_string(f, Vector2(-qw / 2.0, px * 0.34), q, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("d9c2ff"))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"board":
				DrawUtil.rrect(self, r, Color("8a5a33"), 32)
				DrawUtil.rrect(self, r.grow(-10), Color("d3a063"), 24)
				var notes := [[Vector2(46, 50), Color("fff29c"), -0.12], [Vector2(96, 56), Color("ffc9d6"), 0.1], [Vector2(70, 98), Color("cfe6ff"), -0.04]]
				for k in notes.size():
					var e: Array = notes[k]
					draw_set_transform(e[0], float(e[2]) + sin(_t * 2.0 + k * 1.7) * 0.05, Vector2.ONE)
					draw_rect(Rect2(-22, -20, 44, 42), Color(0, 0, 0, 0.14))
					draw_rect(Rect2(-23, -23, 44, 42), e[1])
					for ln in 3:
						draw_rect(Rect2(-15, -10 + ln * 9, 30 - ln * 7, 3), Color(0.25, 0.2, 0.3, 0.45))
					draw_circle(Vector2(0, -20), 5, [Color("e8503f"), Color("4d8dff"), Color("2fbf71")][k])
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"adult":
				DrawUtil.rrect(self, r, Color("2b2430"), 32)
				var pulse := 1.0 + 0.05 * sin(_t * 4.0)
				draw_circle(c, 50 * pulse, tint)
				draw_circle(c, 40 * pulse, Color("2b2430"))
				var txt := "18+"
				var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
				draw_string(f, c + Vector2(-tw / 2.0, 14), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)
			"calendar":
				DrawUtil.rrect(self, r, tint, 32)
				Icons.draw(self, "calendar", c + Vector2(-6, 6) + bob, 104.0, Color.WHITE)
				draw_circle(Vector2(size.x - 38, 38), 28, Color("ffd866"))
				var t2 := "+14"
				var w2 := f.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
				draw_string(f, Vector2(size.x - 38 - w2 / 2.0, 47), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("5a3d00"))
			_:
				DrawUtil.rrect(self, r, tint, 32)
				Icons.star(self, c, 40.0, Color.WHITE, _t)


func _label(text: String, px: int, c: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	return l


## "v0.4  The Chute Update", the version in a little pill.
func _heading(rel: Dictionary, latest: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var pill := Control.new()
	pill.custom_minimum_size = Vector2(150, 64)
	var txt := "v" + str(rel["version"])
	pill.draw.connect(func():
		var bg := Palette.ACCENT if latest else Color(Palette.TEXT, 0.16)
		DrawUtil.rrect(pill, Rect2(Vector2(0, 4), pill.size), bg.darkened(0.2), 32)
		DrawUtil.rrect(pill, Rect2(Vector2.ZERO, pill.size), bg, 32)
		var f := UiTheme.font()
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
		pill.draw_string(f, Vector2((pill.size.x - w) / 2.0, 45), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color.WHITE if latest else Palette.TEXT))
	row.add_child(pill)
	var name := _label(str(rel["name"]), 46 if latest else 40, Palette.TEXT if latest else Palette.TEXT_SOFT)
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name)
	return row


func _bullet(text: String, latest: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var dot := Control.new()
	dot.custom_minimum_size = Vector2(36, 40)
	dot.draw.connect(func():
		if latest:
			Icons.star(dot, Vector2(18, 24), 12.0, Palette.STAR_GOLD)
		else:
			dot.draw_circle(Vector2(18, 24), 6.0, Color(Palette.TEXT, 0.3)))
	row.add_child(dot)
	var l := _label(text, 36 if latest else 32, Palette.TEXT if latest else Palette.TEXT_SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row


func _close() -> void:
	Sfx.play("click")
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := _card.create_tween().set_parallel()
	tw.tween_property(_card, "scale", Vector2.ONE * 0.9, 0.14)
	tw.tween_property(_card, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(func():
		closed.emit()
		queue_free())
