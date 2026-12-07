class_name ArmorCard
extends CanvasLayer
## "TIRE ARMOR!": what was in the chest past the last checkpoint of the route (LevelSelect._armor_chest),
## shown the once, right after it. Small: a looping picture (the van bashing over torn-up road) and two short
## lines. `closed` when it's put away.

signal closed

var _root: Control
var _card: PanelContainer
var _pic: Spotlight.SymbolPicture
var _slot: Control
var _done := false


func _ready() -> void:
	layer = 84
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiTheme.theme()
	_root.draw.connect(func(): _root.draw_rect(Rect2(Vector2.ZERO, _root.size), Color(0.1, 0.08, 0.16, 0.7)))
	add_child(_root)
	_card = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.CARD
	sb.set_corner_radius_all(44)
	sb.set_content_margin_all(32)
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 30
	sb.shadow_offset = Vector2(0, 14)
	sb.anti_aliasing = true
	_card.add_theme_stylebox_override("panel", sb)
	_card.custom_minimum_size = Vector2(minf(660.0, _root.get_viewport_rect().size.x - 200.0), 0)
	_root.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_card.add_child(col)
	col.add_child(_label("TIRE ARMOR!", 58, Palette.TEXT))
	_slot = Control.new()
	_slot.custom_minimum_size = Vector2(0, 210)
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_slot)
	_pic = Spotlight.SymbolPicture.new()
	_pic.kind = "armor"
	_slot.add_child(_pic)
	col.add_child(_label("Bash across torn-up road.", 38, Palette.TEXT))
	col.add_child(_label("Once a job. Across, never back.", 28, Palette.TEXT_SOFT))
	var ok := JuicyButton.new()
	ok.label = "Got it"
	ok.font_px = 40
	ok.bg = GasChip.FUEL
	ok.fg = Color.WHITE
	ok.custom_minimum_size = Vector2(0, 96)
	ok.pressed.connect(_finish)
	col.add_child(ok)
	_card.modulate.a = 0.0
	create_tween().tween_property(_card, "modulate:a", 1.0, 0.18)
	Sfx.play("sparkle", 1.0, -4.0)
	Sfx.play("thunk", 0.8, -6.0)


func _label(t: String, px: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _process(_delta: float) -> void:
	var v := _root.get_viewport_rect().size
	var sz := _card.get_combined_minimum_size()
	_card.position = (v - sz) / 2.0
	_card.size = sz
	var side := minf(_slot.size.y, _slot.size.x)
	_pic.size = Vector2(side, side)
	_pic.position = Vector2((_slot.size.x - side) / 2.0, 0)
	_pic.queue_redraw()


func _finish() -> void:
	if _done:
		return
	_done = true
	Sfx.play("click")
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func():
		closed.emit()
		queue_free())
