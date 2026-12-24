class_name FireTend
extends CanvasLayer
## Tending the flames: where streak points (embers) are spent. The world's on a stage at the top (FireScene:
## the fire at its size, and every scene that's out). Under it, two tabs:
##   Upgrades: each one is something to do with the fire, a kind way and a wicked way. Either costs the
##     same; the other way can be bought later. An upgrade shows once the best streak's reached it.
##   Shape your world: everything owned, to put out or put away. More kinds out, fewer of each on the board.
## Nothing here changes the puzzle: it's the look of the daily's surround and lawns, and what friends see.
## (FireWorld has the rules and the words; Progress the ledger: sp_balance, fire_buy, fire_show.)

signal closed

const STAGE_H := 800.0
const NICE := Color("2f9e63")
const EVIL := Color("7a4fb0")
const NICE_BG := Color("dff3e4")
const EVIL_BG := Color("e6dcf2")

var _root: Control
var _scene: FireScene
var _list: Control
var _x: CloseX
var _tab_up: JuicyButton
var _tab_shape: JuicyButton
var _tab := "up"
var _t := 0.0
var _scroll := 0.0
var _content_h := 0.0
var _hits: Array = []
var _press_at := Vector2.INF
var _last_y := 0.0
var _dragged := false
var _closing := false
var _armed := ""               # the prop a first tap picked ("Sure?"): a second tap buys it
var _armed_at := 0.0
var _said := ""                # the line for what was just done, over the stage's foot
var _said_at := -99.0
var _said_evil := false
var _shown_sp := 0.0           # the ember count as it's drawn (it rolls down after a buy)
var _top := 0.0
var _wide := false             # a sideways screen: the fire on the left, the lists on the right
var _lw := 1080.0              # the fire's pane: how wide (upright: the whole screen)
var _sy := STAGE_H             # ...and where its stage ends
var _lx := 0.0                 # room at the left for the notch


func _ready() -> void:
	layer = 80
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiTheme.theme()
	_root.draw.connect(_draw_page)
	add_child(_root)
	_scene = FireScene.new()
	_scene.mode = "stage"
	_scene.world = Progress.fire_world()
	_root.add_child(_scene)
	# (What's said about a buy, and the names, go over the stage: a plain layer above the scene.)
	var over := Control.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(_draw_over.bind(over))
	over.name = "Over"
	_root.add_child(over)
	_list = Control.new()
	_list.clip_contents = true
	_list.mouse_filter = Control.MOUSE_FILTER_STOP
	_list.draw.connect(_draw_list)
	_list.gui_input.connect(_on_list_input)
	_root.add_child(_list)
	_tab_up = _tab_button("Upgrades", "flame", "up")
	_tab_shape = _tab_button("Shape your world", "wand", "shape")
	_x = CloseX.new()
	_x.pressed.connect(_close)
	_root.add_child(_x)
	_shown_sp = float(Progress.sp_balance())
	_top = UiTheme.insets(get_viewport()).x
	# A tap on the embers: what they are (and, for those who insist, how they're worked out).
	_root.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT \
				and Rect2(_lw - 360.0, _sy + 10.0, 360.0, 160.0).has_point(e.position):
			_root.accept_event()
			Sfx.play("click")
			var sg := DailySage.new()
			sg.can_tend = false
			PortraitHost.cards(self).add_child(sg))
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.2)


func _tab_button(text: String, icon: String, id: String) -> JuicyButton:
	var b := JuicyButton.new()
	b.label = text
	b.icon_name = icon
	b.font_px = 36
	b.pressed.connect(func():
		Sfx.play("click")
		_tab = id
		_scroll = 0.0
		_armed = "")
	_root.add_child(b)
	return b


func _close() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func():
		closed.emit()
		queue_free())


func _best() -> int:
	return maxi(Progress.best_streak, Progress.streak(Daily.today()))


## Do the thing: the embers go, the scene arrives on the stage with a burst, and its line is said.
func _buy(prop: String) -> void:
	if not Progress.fire_buy(prop):
		return
	var p: Dictionary = FireWorld.props()[prop]
	_armed = ""
	_said = str(p["line"])
	_said_evil = str(p["side"]) == "evil"
	_said_at = _t
	Sfx.play("win", 0.8 if _said_evil else 1.25, -4.0)
	Sfx.haptic(30, 0.9, "fire_tend:buy")
	_scene.world = Progress.fire_world()
	_scene.refresh()
	_scene.burst(prop)
	Friends.sync_world()


func _toggle(prop: String) -> void:
	var on := not Progress.fire_showing(prop)
	Progress.fire_show(prop, on)
	Sfx.play("pop" if on else "untick", 1.1)
	Sfx.haptic(12, 0.5, "fire_tend:toggle")
	_scene.world = Progress.fire_world()
	_scene.refresh()
	if on:
		_scene.burst(prop)
	Friends.sync_world()


func _tap_way(prop: String) -> void:
	match Progress.fire_blocked(prop):
		"":
			if _armed == prop:
				_buy(prop)
			else:
				_armed = prop
				_armed_at = _t
				Sfx.play("click", 1.15)
		"owned":
			_toggle(prop)
		"short":
			Sfx.play("untick")
			var need := int(FireWorld.props()[prop]["cost"]) - Progress.sp_balance()
			_said = "%d more ember%s. Every solved daily pays some." % [need, "" if need == 1 else "s"]
			_said_evil = false
			_said_at = _t
		_:
			Sfx.play("untick")


func _process(delta: float) -> void:
	_t += delta
	var v := _root.get_viewport_rect().size
	_top = UiTheme.insets(get_viewport()).x
	var ins_b := UiTheme.insets(get_viewport()).y
	var sides := UiTheme.side_insets(get_viewport())
	_wide = v.x > v.y
	_lx = sides.x if _wide else 0.0
	_lw = roundf(v.x * 0.46) if _wide else v.x
	_sy = (v.y - 200.0 - ins_b) if _wide else (_top + STAGE_H)
	var stage := Rect2(0, 0, _lw, _sy)
	if _scene.area != stage:
		_scene.area = stage
		_scene.bands = [Rect2(30.0 + _lx, _top + 150.0, _lw - 60.0 - _lx, _sy - _top - 170.0)]
		_scene.refresh()
	_x.position = Vector2(v.x - _x.size.x - 20.0 - (sides.y if _wide else 0.0), _top + 24.0)
	# Upright the tabs and the list sit under the fire; sideways they're the right-hand pane, from the top.
	var ty := (_top + 24.0) if _wide else (_sy + 190.0)
	var px := (_lw + 30.0) if _wide else 40.0
	var pr := (_x.position.x - 24.0) if _wide else (v.x - 40.0)
	var tw := (pr - px - 20.0) / 2.0
	for i in 2:
		var b: JuicyButton = [_tab_up, _tab_shape][i]
		var on: bool = _tab == str(["up", "shape"][i])
		b.size = Vector2(tw, 104)
		b.position = Vector2(px + i * (tw + 20.0), ty)
		b.pivot_offset = b.size / 2.0
		b.recolor(Palette.ACCENT if on else Palette.SURFACE, Color.WHITE if on else Palette.TEXT)
	if _wide:
		_list.position = Vector2(_lw + 10.0, ty + 124.0)
		_list.size = Vector2(v.x - sides.y - _lw - 20.0, v.y - ty - 124.0 - ins_b - 6.0)
	else:
		_list.position = Vector2(20.0, ty + 130.0)
		_list.size = Vector2(v.x - 40.0, v.y - ty - 130.0 - ins_b - 10.0)
	if _armed != "" and _t - _armed_at > 4.0:
		_armed = ""
	_shown_sp = lerpf(_shown_sp, float(Progress.sp_balance()), minf(1.0, delta * 6.0))
	var most := maxf(_content_h - _list.size.y, 0.0)
	if _press_at == Vector2.INF:
		_scroll = lerpf(_scroll, clampf(_scroll, 0.0, most), 0.3)
	_root.queue_redraw()
	_list.queue_redraw()
	_root.get_node("Over").queue_redraw()


func _on_list_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press_at = e.position
			_last_y = e.position.y
			_dragged = false
		else:
			if not _dragged and _press_at != Vector2.INF:
				var hit := false
				for h in _hits:
					if (h[0] as Rect2).has_point(e.position):
						(h[1] as Callable).call()
						hit = true
						break
				if not hit:
					_armed = ""
			_press_at = Vector2.INF
	elif e is InputEventMouseMotion and _press_at != Vector2.INF:
		if absf(e.position.y - _press_at.y) > 18.0:
			_dragged = true
		if _dragged:
			_scroll -= e.position.y - _last_y
		_last_y = e.position.y
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll += 60.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0


func _text(ci: CanvasItem, text: String, at: Vector2, px: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, outline := 0) -> void:
	var f := UiTheme.font()
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > 0.0:
		tw = minf(tw, w)
	var x := at.x if align == HORIZONTAL_ALIGNMENT_LEFT else (at.x - tw / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else at.x - tw)
	if outline > 0:
		ci.draw_string_outline(f, Vector2(x, at.y + px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, w, px, outline, Color(1, 1, 1, 0.9))
	ci.draw_string(f, Vector2(x, at.y + px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, w, px, col)


## The page under the stage: the fire's name and what it's good for, and the embers in hand.
func _draw_page() -> void:
	var v := _root.size
	_root.draw_rect(Rect2(Vector2.ZERO, v), Palette.CARD)
	var world := Progress.fire_world()
	var streak := int(world["streak"])
	var y := _sy + 60.0
	var x0 := 50.0 + _lx
	_text(_root, FireWorld.tier_name(streak), Vector2(x0, y), 60, Palette.TEXT)
	var tier: Array = FireWorld.TIERS[FireWorld.tier(streak)]
	_text(_root, str(tier[2]), Vector2(x0, y + 62.0), 30, Palette.TEXT_SOFT)
	var next := FireWorld.next_tier_at(streak)
	var line := "%d-day streak" % streak
	if next > 0:
		line += "  ·  %s at %d" % [FireWorld.tier_name(next), next]
	_text(_root, line, Vector2(x0, y + 106.0), 28, Palette.ACCENT.darkened(0.15))
	# Embers in hand, big, right.
	var n := int(round(_shown_sp))
	var sz := Daily.sp_chip_size(n, 1.5)
	Daily.draw_sp_chip(_root, Vector2(_lw - 50.0 - sz.x / 2.0, y + 14.0), n, 1.5)
	_text(_root, "embers to spend", Vector2(_lw - 50.0, y + 96.0), 26, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)


## Over the stage: the screen's name, and the line for what was just done.
func _draw_over(over: Control) -> void:
	_text(over, "TENDING THE FLAMES", Vector2(44.0 + _lx, _top + 76.0), 40, Palette.TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10)
	var world := Progress.fire_world()
	var shown: Array = world["on"]
	_text(over, "%s world" % FireWorld.mood_name(FireWorld.mood(world), shown.size()), Vector2(44.0 + _lx, _top + 126.0), 28, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 8)
	# The stage's foot fades into the page.
	var age := _t - _said_at
	if _said != "" and age < 5.0:
		var a := clampf(age / 0.2, 0.0, 1.0) * clampf((5.0 - age) / 0.5, 0.0, 1.0)
		var f := UiTheme.font()
		var w := minf(_lw - 80.0, 940.0)
		var h := f.get_multiline_string_size(_said, HORIZONTAL_ALIGNMENT_CENTER, w - 60.0, 34).y + 44.0
		var r := Rect2((_lw - w) / 2.0, _sy - h - 26.0 - 10.0 * (1.0 - clampf(age / 0.25, 0.0, 1.0)), w, h)
		var col := EVIL if _said_evil else NICE
		DrawUtil.rrect(over, Rect2(r.position + Vector2(0, 8), r.size), Color(0, 0, 0, 0.2 * a), 30)
		DrawUtil.rrect(over, r, Color(col.darkened(0.25), 0.94 * a), 30)
		over.draw_multiline_string(f, r.position + Vector2(30, 54), _said, HORIZONTAL_ALIGNMENT_CENTER, w - 60.0, 34, -1, Color(1, 1, 1, a))


func _draw_list() -> void:
	_hits.clear()
	if _tab == "up":
		_draw_upgrades()
	else:
		_draw_shape()


## Every upgrade, cheapest first: open ones with both ways to pick from, then what's still locked.
func _draw_upgrades() -> void:
	var w := _list.size.x
	var y := 10.0 - _scroll
	var best := _best()
	var teased := false
	for up in FireWorld.UPGRADES:
		var open := best >= int(up["at"])
		if not open:
			# Still locked: the next one says what it takes; the ones after are only shapes in the smoke.
			var rr := Rect2(20.0, y, w - 40.0, 124.0)
			if rr.end.y > -10.0 and rr.position.y < _list.size.y + 10.0:
				DrawUtil.rrect(_list, rr, Color(Palette.TEXT, 0.06), 32)
				Icons.draw(_list, "lock", rr.position + Vector2(66, 62), 56.0, Color(Palette.TEXT_SOFT, 0.7))
				_text(_list, str(up["name"]) if not teased else "? ? ?", rr.position + Vector2(124, 44), 38, Color(Palette.TEXT, 0.75 if not teased else 0.4))
				_text(_list, "Feed the fire to a %d-day streak" % int(up["at"]), rr.position + Vector2(124, 90), 28, Palette.TEXT_SOFT)
			teased = true
			y += 144.0
			continue
		var card := Rect2(20.0, y, w - 40.0, 520.0)
		if card.end.y > -10.0 and card.position.y < _list.size.y + 10.0:
			DrawUtil.rrect(_list, Rect2(card.position + Vector2(0, 8), card.size), Color(0, 0, 0, 0.1), 40)
			DrawUtil.rrect(_list, card, Palette.SURFACE, 40)
			_text(_list, str(up["name"]), card.position + Vector2(36, 50), 44, Palette.TEXT)
			_text(_list, str(up["ask"]), card.position + Vector2(36, 100), 28, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 260.0)
			# What either way costs.
			var cost := int(up["cost"])
			var cs := Daily.sp_chip_size(cost, 0.9)
			Daily.draw_sp_chip(_list, Vector2(card.end.x - 36.0 - cs.x / 2.0, card.position.y + 62.0), cost, 0.9)
			var tw := (card.size.x - 84.0) / 2.0
			for i in 2:
				var side: String = ["nice", "evil"][i]
				var way: Dictionary = up[side]
				var tile := Rect2(card.position.x + 28.0 + i * (tw + 28.0), card.position.y + 140.0, tw, 356.0)
				_draw_way(tile, way, side == "evil")
				_hits.append([tile, _tap_way.bind(str(way["prop"]))])
		y += 544.0
	_content_h = y + _scroll + 30.0


## One way to do an upgrade: its little scene, what it's called, and where it stands (do it, short, done).
func _draw_way(tile: Rect2, way: Dictionary, evil: bool) -> void:
	var prop := str(way["prop"])
	var state := Progress.fire_blocked(prop)
	var col := EVIL if evil else NICE
	var armed := _armed == prop
	var grow := 6.0 * sin(_t * 9.0) if armed else 0.0
	var r := tile.grow(maxf(grow, 0.0))
	DrawUtil.rrect(_list, r, (EVIL_BG if evil else NICE_BG) if state != "short" else (EVIL_BG if evil else NICE_BG).lerp(Palette.SURFACE, 0.5), 30)
	if armed:
		DrawUtil.rrect(_list, Rect2(r.position, Vector2(r.size.x, 12)), col, 6)
	# Its scene, standing on the tile.
	FireScene.draw_prop(_list, prop, Vector2(r.get_center().x, r.position.y + 196.0), minf(r.size.x * 0.58, 250.0), _t, 3, false)
	var f := UiTheme.font()
	_list.draw_multiline_string(f, Vector2(r.position.x + 16.0, r.position.y + 240.0), str(way["title"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 32.0, 30, 2, Palette.TEXT)
	# The foot: what a tap does.
	var foot := Rect2(r.position.x + 16.0, r.end.y - 78.0, r.size.x - 32.0, 62.0)
	match state:
		"owned":
			var on := Progress.fire_showing(prop)
			DrawUtil.rrect(_list, foot, Color(col, 0.2 if on else 0.08), 31)
			_text(_list, "Done  ·  out" if on else "Done  ·  put away", foot.get_center(), 28, col.darkened(0.2) if on else Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		"short":
			DrawUtil.rrect(_list, foot, Color(Palette.TEXT, 0.08), 31)
			_text(_list, "Not enough embers", foot.get_center(), 26, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		_:
			DrawUtil.rrect(_list, Rect2(foot.position + Vector2(0, 5), foot.size), col.darkened(0.3), 31)
			DrawUtil.rrect(_list, foot, col, 31)
			_text(_list, "Sure? Tap again" if armed else ("Be wicked" if evil else "Be kind"), foot.get_center(), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


## Shape your world: everything owned, out or put away.
func _draw_shape() -> void:
	var w := _list.size.x
	var y := 10.0 - _scroll
	var owned: Array = []
	for id in FireWorld.prop_order():
		if Progress.fire_owns(str(id)):
			owned.append(str(id))
	if owned.is_empty():
		Icons.draw(_list, "wand", Vector2(w / 2.0, y + 150.0), 130.0, Color(Palette.TEXT_SOFT, 0.35))
		_text(_list, "Nothing to arrange yet.", Vector2(w / 2.0, y + 280.0), 42, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		_text(_list, "Do something with your fire first:", Vector2(w / 2.0, y + 340.0), 32, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		_text(_list, "it shows up here to put out or away.", Vector2(w / 2.0, y + 384.0), 32, Palette.TEXT_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		_content_h = 0.0
		return
	var out := 0
	for id in owned:
		if Progress.fire_showing(id):
			out += 1
	_text(_list, "Tap to put a thing out or away.", Vector2(30.0, y + 26.0), 32, Palette.TEXT)
	_text(_list, "%d of %d out. More kinds out, fewer of each on the board." % [out, owned.size()], Vector2(30.0, y + 70.0), 28, Palette.TEXT_SOFT)
	y += 116.0
	var cols := 4 if _wide else 3
	var tw := (w - 40.0 - (cols - 1) * 20.0) / cols
	for i in owned.size():
		var id: String = owned[i]
		var p: Dictionary = FireWorld.props()[id]
		var evil := str(p["side"]) == "evil"
		var on := Progress.fire_showing(id)
		var tile := Rect2(20.0 + (i % cols) * (tw + 20.0), y + (i / cols) * 330.0, tw, 310.0)
		if tile.end.y > -10.0 and tile.position.y < _list.size.y + 10.0:
			var col := EVIL if evil else NICE
			DrawUtil.rrect(_list, Rect2(tile.position + Vector2(0, 6), tile.size), Color(0, 0, 0, 0.1), 30)
			DrawUtil.rrect(_list, tile, (EVIL_BG if evil else NICE_BG) if on else Color(Palette.TEXT, 0.06), 30)
			_list.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			FireScene.draw_prop(_list, id, Vector2(tile.get_center().x, tile.position.y + 190.0), tw * 0.66, _t if on else 0.0, 3, false)
			if not on:
				DrawUtil.rrect(_list, tile, Color(Palette.CARD, 0.62), 30)
			_list.draw_multiline_string(UiTheme.font(), Vector2(tile.position.x + 12.0, tile.position.y + 232.0), str(p["title"]), HORIZONTAL_ALIGNMENT_CENTER, tw - 24.0, 24, 2, Palette.TEXT if on else Palette.TEXT_SOFT)
			# Out: a tick in its corner. Away: an empty ring.
			var cc := tile.position + Vector2(tw - 38.0, 38.0)
			if on:
				_list.draw_circle(cc, 24.0, col)
				_list.draw_polyline(PackedVector2Array([cc + Vector2(-11, 0), cc + Vector2(-3, 9), cc + Vector2(12, -9)]), Color.WHITE, 6.0, true)
			else:
				_list.draw_arc(cc, 20.0, 0.0, TAU, 28, Color(Palette.TEXT_SOFT, 0.6), 5.0, true)
			_hits.append([tile, _toggle.bind(id)])
	y += ((owned.size() + cols - 1) / cols) * 330.0
	_content_h = y + _scroll + 30.0
