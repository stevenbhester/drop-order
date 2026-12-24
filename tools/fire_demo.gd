extends Node
## Design aid for the streak fire's pictures (FireScene): renders a still to a PNG and quits.
##   godot --path . res://tools/fire_demo.tscn -- --out=/abs/path.png --mode=surround --streak=9 --on=smores,firstaid --night=0 --t=3.2
##   ... -- --out=/abs/sheet.png --sheet=props [--only=smores,bell] [--night=1]
##   ... -- --out=/abs/sheet.png --sheet=fires
##   ... -- --out=/abs/sheet.png --sheet=sky
## Modes: surround (a portrait daily: one band over a placeholder board), landscape (two side bands), stage
## (the tending screen), card (a small friend's card). --crop=x,y,w,h saves just that part. Runs windowed.

var _a := {}
var _vp: SubViewport
var _canvas: Node2D
var _scene: FireScene
var _size := Vector2i(1080, 1920)
var _t := 3.2
var _world := {}
var _band := Rect2()
var _bands: Array = []
var _board := Rect2()


func _arg(k: String, def: String) -> String:
	return str(_a.get(k, def))


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			_a[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	Palette.apply(_arg("night", "0") == "1")
	_t = float(_arg("t", "3.2"))
	var sheet := _arg("sheet", "")
	var mode := _arg("mode", "surround")
	var on: Array = []
	for p in _arg("on", "").split(",", false):
		on.append(p)
	if _arg("on", "") == "all":
		on = FireWorld.prop_order()
	elif _arg("on", "") == "nice" or _arg("on", "") == "evil":
		on = []
		for p in FireWorld.prop_order():
			if FireWorld.side_of(p) == _arg("on", ""):
				on.append(p)
	_world = {"own": on, "on": on, "streak": int(_arg("streak", "5"))}
	if sheet == "props":
		var only := _only()
		var n := only.size()
		var cols := mini(n, int(_arg("cols", "4")))
		_size = Vector2i(cols * 470 + 30, int(ceil(n / float(cols))) * 400 + 30)
	elif sheet == "fires":
		_size = Vector2i(2440, 640)
	elif sheet == "sky":
		_size = Vector2i(5 * 440 + 40, 440)
	elif sheet == "tiles":
		_size = Vector2i(10 * 150 + 40, 2 * 200 + 40)
	elif sheet == "ground":
		_size = Vector2i(5 * 300 + 40, 2 * 300 + 40)
	elif mode == "landscape":
		_size = Vector2i(1920, 1080)
	elif mode == "card":
		_size = Vector2i(700, 420)
	if _a.has("size"):
		_size = Vector2i(int(_arg("size", "").get_slice("x", 0)), int(_arg("size", "").get_slice("x", 1)))
	_vp = SubViewport.new()
	_vp.size = _size
	_vp.transparent_bg = false
	_vp.msaa_2d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_canvas = Node2D.new()
	_canvas.draw.connect(_paint.bind(sheet, mode))
	_vp.add_child(_canvas)
	if sheet == "":
		_scene = FireScene.new()
		_scene.animate = false
		_scene.clock = _t
		_scene.world = _world
		_scene.mode = "stage" if mode == "stage" else "surround"
		var full := Rect2(Vector2.ZERO, Vector2(_size))
		_scene.area = full
		if mode == "surround":
			_band = Rect2(0, 250, 1080, 340)
			_board = Rect2(60, 630, 960, 960)
			_bands = [_band]
		elif mode == "landscape":
			_board = Rect2(480, 60, 960, 960)
			_bands = [Rect2(20, 200, 440, 820), Rect2(1460, 200, 440, 820)]
		elif mode == "stage":
			_bands = [Rect2(0, 260, 1080, 900)]
		elif mode == "card":
			_bands = [Rect2(0, 60, _size.x, _size.y - 60)]
		_scene.bands = _bands
		_scene.refresh()
		_vp.add_child(_scene)
		if _a.has("burst"):
			_scene.burst(_arg("burst", ""))
			_scene.clock = _t
		var over := Node2D.new()
		over.draw.connect(_paint_over.bind(over, mode))
		_vp.add_child(over)
	for i in 8:
		await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	if _a.has("crop"):
		var c := _arg("crop", "").split(",")
		img = img.get_region(Rect2i(int(c[0]), int(c[1]), int(c[2]), int(c[3])))
	var out := _arg("out", "user://fire_demo.png")
	img.save_png(out)
	var calls := RenderingServer.viewport_get_render_info(_vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	print("saved ", out, "  canvas draw calls in the viewport: ", calls, "  total in frame: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if _scene and _a.has("at"):
		var c := _arg("at", "").split(",")
		print("prop_at: ", _scene.prop_at(Vector2(float(c[0]), float(c[1]))))
	get_tree().quit()


func _only() -> Array:
	var only: Array = []
	for p in _arg("only", "").split(",", false):
		only.append(p)
	return only if not only.is_empty() else FireWorld.prop_order()


func _backdrop(ci: CanvasItem) -> void:
	var size := Vector2(_size)
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([Backdrop.TOP, Backdrop.TOP, Backdrop.BOTTOM, Backdrop.BOTTOM]))


func _paint(sheet: String, _mode: String) -> void:
	var ci := _canvas
	var f := UiTheme.font()
	_backdrop(ci)
	if sheet == "props":
		var only := _only()
		var cols := mini(only.size(), int(_arg("cols", "4")))
		for i in only.size():
			var x := 30.0 + (i % cols) * 470.0
			var y := 30.0 + (i / cols) * 400.0
			var id: String = only[i]
			var side := FireWorld.side_of(id)
			ci.draw_rect(Rect2(x, y, 440, 370), Color(1, 1, 1, 0.1 if Palette.night else 0.35))
			ci.draw_rect(Rect2(x, y + 330, 440, 40), Color(Palette.GRASS, 0.8))
			ci.draw_string(f, Vector2(x + 10, y + 30), "%s (%s)" % [id, side], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Palette.TEXT)
			# (Thin guides: how wide and tall the prop was asked to be.)
			ci.draw_rect(Rect2(x + 150 - 130, y + 340 - 286, 260, 286), Color(Palette.TEXT, 0.12), false, 1.0)
			ci.draw_rect(Rect2(x + 365 - 55, y + 340 - 121, 110, 121), Color(Palette.TEXT, 0.12), false, 1.0)
			FireScene.draw_prop(ci, id, Vector2(x + 150, y + 340), 260.0, _t, int(_arg("seed", "0")), _arg("nosky", "0") != "1")
			FireScene.draw_prop(ci, id, Vector2(x + 365, y + 340), 110.0, _t, int(_arg("seed", "0")) + 1, _arg("nosky", "0") != "1")
	elif sheet == "fires":
		var s := 130.0
		var x := 40.0
		for tier in 8:
			var w := FireScene.fire_width(s, tier)
			var cx := x + w * 0.5
			var by := 540.0
			ci.draw_rect(Rect2(cx - w * 0.5, by - FireScene.fire_height(s, tier), w, FireScene.fire_height(s, tier)), Color(Palette.TEXT, 0.1), false, 1.0)
			ci.draw_rect(Rect2(cx - w * 0.5 - 10, by, w + 20, 40), Color(Palette.GRASS, 0.8))
			FireScene.draw_fire(ci, Vector2(cx, by), s, tier, _t)
			ci.draw_string(f, Vector2(cx - 150, by + 80), "%d  %s" % [tier, FireWorld.TIERS[tier][1]], HORIZONTAL_ALIGNMENT_CENTER, 300, 26, Palette.TEXT)
			x += w + 22.0
	elif sheet == "sky":
		var moods := [-1.0, -0.5, 0.0, 0.5, 1.0]
		for i in 5:
			var rect := Rect2(30 + i * 440, 50, 410, 340)
			FireScene.draw_sky(ci, rect, moods[i], _t)
			ci.draw_rect(rect, Color(Palette.TEXT, 0.25), false, 1.0)
			ci.draw_string(f, rect.position + Vector2(10, 34), "Mood %+.1f: is this ink readable?" % moods[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Palette.TEXT)
	elif sheet == "tiles":
		# The twenty tile props at s = 100, each on a lawn tile beside a strip of road, with a bench or a lamp
		# post from the board's own scenery next to the first few for scale.
		var order := FireWorld.prop_order()
		for i in order.size():
			var x := 30.0 + (i % 10) * 150.0
			var y := 30.0 + (i / 10) * 200.0
			ci.draw_rect(Rect2(x, y, 140, 140), Palette.GRASS)
			ci.draw_rect(Rect2(x, y + 100, 140, 40), Palette.ROAD)
			ci.draw_rect(Rect2(x + 20, y, 100, 100), Palette.GRASS_ALT)
			FireScene.draw_tile_prop(ci, order[i], Vector2(x + 70, y + 50), 100.0, _t, i)
			ci.draw_string(f, Vector2(x, y + 168), order[i], HORIZONTAL_ALIGNMENT_CENTER, 140, 20, Palette.TEXT)
	elif sheet == "ground":
		# The board's lawn at five moods, by day (top row) and by night, with a road, a tree, a yard and the
		# six package colours on it.
		var moods := [-1.0, -0.5, 0.0, 0.5, 1.0]
		for n in 2:
			Palette.apply(n == 1)
			for i in 5:
				var gnd: Dictionary = FireScene.ground(moods[i], n == 1)
				var x := 30.0 + i * 300.0
				var y := 30.0 + n * 300.0
				ci.draw_rect(Rect2(x, y, 280, 280), gnd["grass"])
				for k in 4:
					ci.draw_rect(Rect2(x + (k % 2) * 140, y + (k / 2) * 140, 70, 70), gnd["grass_alt"])
				ci.draw_rect(Rect2(x, y + 110, 280, 60), Palette.ROAD)
				ci.draw_rect(Rect2(x + 110, y, 60, 280), Palette.ROAD)
				DrawUtil.rrect(ci, Rect2(x + 180, y + 10, 90, 90), gnd["yard"], 14)
				ci.draw_circle(Vector2(x + 50, y + 55), 30, gnd["tree"])
				ci.draw_circle(Vector2(x + 42, y + 46), 13, gnd["tree_hi"])
				var names := ["red", "blue", "green", "yellow", "purple", "orange"]
				for k in 6:
					DrawUtil.rrect(ci, Rect2(x + 14 + k * 43, y + 200, 36, 36), Palette.pkg(names[k]), 8)
				ci.draw_circle(Vector2(x + 225, y + 55), 26, Palette.pkg("green"))
				ci.draw_string(f, Vector2(x + 6, y + 272), "%+.1f %s" % [moods[i], "night" if n == 1 else "day"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Palette.TEXT)
		Palette.apply(_arg("night", "0") == "1")


func _paint_over(ci: Node2D, mode: String) -> void:
	var f := UiTheme.font()
	if mode == "surround":
		ci.draw_string(f, Vector2(0, 150), "Daily #412", HORIZONTAL_ALIGNMENT_CENTER, 1080, 54, Palette.TEXT)
		ci.draw_string(f, Vector2(0, 216), "Tuesday's job: two pickups, one way out.", HORIZONTAL_ALIGNMENT_CENTER, 1080, 32, Palette.TEXT)
		ci.draw_string(f, Vector2(0, 290), "Streak 9  ·  3 tries left", HORIZONTAL_ALIGNMENT_CENTER, 1080, 30, Palette.TEXT_SOFT)
	if mode == "surround" or mode == "landscape":
		DrawUtil.rrect(ci, Rect2(_board.position + Vector2(0, 10), _board.size), Palette.BOARD_SHADOW, 40)
		DrawUtil.rrect(ci, _board, Palette.GRASS, 40)
		ci.draw_string(f, _board.position + Vector2(0, _board.size.y * 0.5), "(the board)", HORIZONTAL_ALIGNMENT_CENTER, _board.size.x, 40, Color(Palette.TEXT, 0.4))
	if mode == "landscape":
		ci.draw_string(f, Vector2(20, 90), "Daily #412", HORIZONTAL_ALIGNMENT_CENTER, 440, 48, Palette.TEXT)
		ci.draw_string(f, Vector2(20, 150), "Two pickups, one way out.", HORIZONTAL_ALIGNMENT_CENTER, 440, 28, Palette.TEXT)
	if mode == "stage":
		ci.draw_string(f, Vector2(0, 150), "Tend the fire", HORIZONTAL_ALIGNMENT_CENTER, 1080, 60, Palette.TEXT)
		ci.draw_string(f, Vector2(0, 216), "%s  ·  %d days" % [FireWorld.tier_name(int(_world["streak"])), int(_world["streak"])], HORIZONTAL_ALIGNMENT_CENTER, 1080, 34, Palette.TEXT_SOFT)
	if _arg("guides", "0") == "1":
		for b in _bands:
			ci.draw_rect(b, Color(1, 0, 1, 0.5), false, 2.0)
