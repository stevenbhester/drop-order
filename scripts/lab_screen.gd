class_name LabScreen
extends Control
## The Test track: prototype jobs for rules that aren't in the game yet (levels/lab.json), three per rule,
## easiest first. Reached from Options > Testers. Free to play, like the OG 100: nothing here touches the
## real road (no gas, no stars, no keys). The jobs come from tools/lab_gen.gd, not the level engine.

signal level_chosen(index: int)
signal back_pressed

## rule -> [name, one line]: the order they're listed in.
const RULES := {
	"tipper": ["Tipper", "A ramp that turns your whole load upside down."],
	"weigh": ["Weigh bridge", "Cross with that many packages aboard, or fewer."],
	"fragile": ["Fragile", "While a fragile package is on top, nothing gets loaded on it."],
	"armor": ["Tire armor", "Once a job, bash over your own torn-up road."],
}

var levels: Array = []      # LevelData
var kinds: Array = []       # which rule each is for (parallel to levels)
var _top := 0.0


func setup(lvls: Array, rules: Array) -> void:
	levels = lvls
	kinds = rules


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	theme = UiTheme.theme()
	_top = UiTheme.insets(get_viewport()).x
	var v := size
	var back := JuicyButton.new()
	back.icon_name = "grid"
	back.size = Vector2(112, 102)
	back.position = Vector2(36, 40 + _top)
	back.pressed.connect(func():
		Sfx.play("click")
		back_pressed.emit())
	add_child(back)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(60, 330 + _top)
	scroll.size = Vector2(v.x - 120, v.y - 330 - _top - 40)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)
	for rule in RULES:
		var name_l := Label.new()
		name_l.text = RULES[rule][0]
		name_l.add_theme_font_size_override("font_size", 60)
		name_l.add_theme_color_override("font_color", Palette.TEXT)
		col.add_child(name_l)
		var line := Label.new()
		line.text = RULES[rule][1]
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", 36)
		line.add_theme_color_override("font_color", Palette.TEXT_SOFT)
		col.add_child(line)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		col.add_child(row)
		var k := 0
		for i in levels.size():
			if kinds[i] != rule:
				continue
			k += 1
			var b := JuicyButton.new()
			b.label = str(k)
			b.font_px = 52
			b.custom_minimum_size = Vector2(184, 140)
			if Progress.seen_new.has("lab_%d" % (i + 1)):
				b.bg = Palette.GOOD
				b.fg = Color.WHITE
			b.pressed.connect(func():
				Sfx.play("click")
				level_chosen.emit(i))
			row.add_child(b)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 34)
		col.add_child(gap)


func _draw() -> void:
	var f := UiTheme.font()
	var v := size
	var title := "Test track"
	var tw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	draw_string(f, Vector2((v.x - tw) / 2.0, 120 + _top + 96 * 0.8), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 96, Palette.TEXT)
	var sub := "New rules being tried. Nothing here counts."
	var sw := f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	draw_string(f, Vector2((v.x - sw) / 2.0, 250 + _top), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Palette.TEXT_SOFT)
