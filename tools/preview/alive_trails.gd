extends Node2D
## Design preview for the late trails (AliveTrails), next to Meteor Strikes: each torn along an S-shaped
## road at no momentum (left) and a hot run (right), driven a tile at a time. Render with:
##   godot --path . --write-movie out/f.png --fixed-fps 30 --quit-after 150 res://tools/preview/alive_trails.tscn [-- --night --styles=kraken,rats,vines]
## Or measure what each costs on a long drive (48 tiles, a hot run), against the meteor:
##   godot --path . res://tools/preview/alive_trails.tscn -- --perf

const STYLES := ["meteors", "rats", "kraken", "vines", "shrooms", "lightning", "blackhole"]
const PATH := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2)]
const T := 100.0

var _w: Array = []
var _t := 0.0
var _perf := false
var _shots := ""
var _vp: SubViewport
var _holder: Node
var _saved := {}
const SHOT_AT := [0.5, 1.0, 2.2, 2.3, 2.4]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_holder = self
	# --shots=DIR: drawn full size in a viewport of its own (the project's window is half that), saved as
	# PNGs at a few moments, then it quits.
	for a in args:
		if a.begins_with("--shots="):
			_shots = a.trim_prefix("--shots=")
	if _shots != "":
		_vp = SubViewport.new()
		_vp.size = Vector2i(1080, 1260)
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_vp)
		_holder = _vp
	Palette.apply(args.has("--night"))
	RenderingServer.set_default_clear_color(Palette.GRASS)
	_perf = args.has("--perf")
	if _perf:
		_run_perf()
		return
	# --styles=a,b,c: just those (three fit down the screen).
	var styles: Array = STYLES.slice(0, 3)
	for a in args:
		if a.begins_with("--styles="):
			styles = Array(a.trim_prefix("--styles=").split(","))
	for r in styles.size():
		for m in 2:
			var o := Vector2(20 + m * 530, 60 + r * 340)
			_road(o, PATH, T)
			var w := Wreckage.new()
			w.tile = T
			w.style = styles[r]
			w.momentum = 0 if m == 0 else 9
			w.loud = false
			w.position = o
			_holder.add_child(w)
			_w.append(w)


func _road(o: Vector2, path: Array, tile: float) -> void:
	var road := Node2D.new()
	road.position = o
	road.draw.connect(func():
		for p in path:
			road.draw_rect(Rect2(Vector2(p) * tile + Vector2(4, 4), Vector2(tile - 8, tile - 8)), Palette.ROAD)
		for i in path.size() - 1:
			road.draw_line((Vector2(path[i]) + Vector2(0.5, 0.5)) * tile, (Vector2(path[i + 1]) + Vector2(0.5, 0.5)) * tile, Palette.ROAD, tile - 8))
	_holder.add_child(road)


func _process(delta: float) -> void:
	if _perf:
		return
	_t += delta
	var n := mini(int(_t / 0.16) + 1, PATH.size())
	for w in _w:
		w.set_route(PATH, n)
	if _vp:
		for k in SHOT_AT.size():
			if _t >= SHOT_AT[k] and not _saved.has(k):
				_saved[k] = true
				_vp.get_texture().get_image().save_png(_shots.path_join("t%d.png" % k))
		if _saved.size() == SHOT_AT.size():
			get_tree().quit()


## One style at a time on a 48-tile snake, driven in, then two seconds of frames: the drawing's triangles
## and draw calls a frame (the road under it counted separately and taken off).
func _run_perf() -> void:
	var path := []
	for row in 6:
		for col in 8:
			path.append(Vector2i(col if row % 2 == 0 else 7 - col, row * 2))
		if row < 5:
			path.append(Vector2i(7 if row % 2 == 0 else 0, row * 2 + 1))
	path.resize(48)
	var tile := 60.0
	_road(Vector2(20, 20), path, tile)
	var base := await _measure()
	print("PERF road alone: %d triangles, %d draw calls" % base)
	for st in STYLES:
		var w := Wreckage.new()
		w.tile = tile
		w.style = st
		w.momentum = 9
		w.loud = false
		w.position = Vector2(20, 20)
		add_child(w)
		for k in path.size():
			w.set_route(path, k + 1)
			for f in 3:
				await get_tree().process_frame
		for f in 40:
			await get_tree().process_frame
		var m := await _measure()
		print("PERF %-10s %6d triangles  %4d draw calls (over the road)" % [st, m[0] - base[0], m[1] - base[1]])
		w.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _measure() -> Array:
	var tri := 0
	var dc := 0
	for f in 30:
		await get_tree().process_frame
		tri += int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		dc += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	return [tri / 30, dc / 30]
