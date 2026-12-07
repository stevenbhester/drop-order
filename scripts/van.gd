class_name Van
extends Node2D
## The delivery van (top-down, drawn facing +x). Rotation follows travel direction;
## squash/bounce live on a child `body` so they stay aligned with the van.

var size := 180.0
var target_rotation := 0.0
var inviting := false:
	set(v):
		inviting = v
		queue_redraw()

var body: Node2D
## What it's wearing: a Cosmetics paint id and topper id. Empty paint = whatever Progress says.
var paint := ""
var topper := ""
## A whole other vehicle (Cosmetics "ride" id), or "" for the van.
var ride := ""
## Wear what Progress says (and follow changes in the garage).
var follow_progress := true
var _top_color := Color.WHITE
## Tire armor (jobs after 100): -1 none on this job, 1 a bash ready (the tires glow), 0 spent.
var armor := -1:
	set(v):
		if armor != v:
			armor = v
			if _tires:
				_tires.visible = v >= 0
				_tires.queue_redraw()
## The route being planned uses the bash: the glow flickers, to say it's about to go.
var armor_pending := false
var _armor_flash := 0.0          # the bash's flash, 1 fading to 0
var _ram_off := -1.0             # seconds since the ram came off in a bash (it flies away), or -1
var _ram: Node2D                 # the ram, over the ride (ArmorRam)
var _tires: Node2D
var _has_top := false
var _t := 0.0
var _scale_tw: Tween
var _pos_tw: Tween
## Seconds into a win celebration (RideWins), or -1.
var _win_t := -1.0
var _win_ride := ""
var _fx: Node2D
var _fx_under: Node2D
## The runner's legs: how much it's on the move, 0 stood still to 1 flat out (it eases between).
var _run := 0.0
var _last_pos := Vector2.INF


func _ready() -> void:
	# The celebration's ground effects go under the ride (smoke, splashes), its words and flourishes over.
	_fx_under = Node2D.new()
	_fx_under.draw.connect(func():
		if _win_t >= 0.0:
			RideWins.overlay(_fx_under, _win_ride, _win_t, size, global_rotation, true, topper != ""))
	add_child(_fx_under)
	body = Node2D.new()
	add_child(body)
	body.draw.connect(_draw_body)
	_tires = Node2D.new()
	_tires.visible = armor >= 0
	_tires.show_behind_parent = true
	_tires.draw.connect(_draw_tires)
	body.add_child(_tires)
	_ram = Node2D.new()
	_ram.draw.connect(_draw_ram)
	body.add_child(_ram)
	_fx = Node2D.new()
	_fx.draw.connect(func():
		if _win_t >= 0.0:
			RideWins.overlay(_fx, _win_ride, _win_t, size, global_rotation, false, topper != ""))
	add_child(_fx)
	rotation = target_rotation
	if follow_progress:
		_wear()
		Progress.changed.connect(_wear)


func _wear() -> void:
	paint = Progress.paint
	ride = Progress.ride
	# Toppers are shelved for now (the garage's are taped off: WIP), so nothing's worn; except Violet's
	# Tower, whose win needs something on top to dive off, so it always wears a party hat.
	topper = "party_hat" if ride == "pillow_tower" else ""
	if body:
		body.queue_redraw()


func set_top(color_name: String) -> void:
	_has_top = color_name != ""
	if _has_top:
		_top_color = Palette.pkg(color_name)
	if body:
		body.queue_redraw()


func _process(delta: float) -> void:
	rotation = lerp_angle(rotation, target_rotation, 1.0 - exp(-24.0 * delta))
	_t += delta
	if _armor_flash > 0.0:
		_armor_flash = maxf(0.0, _armor_flash - delta * 3.2)
		if _tires:
			_tires.queue_redraw()
	if _tires and armor > 0:
		_tires.queue_redraw()
	if _ram_off >= 0.0:
		_ram_off += delta
		if _ram_off > 0.9:
			_ram_off = -1.0
	if _ram and (armor > 0 or _ram_off >= 0.0):
		_ram.queue_redraw()
	elif _ram and _ram.visible:
		_ram.queue_redraw()
	if _win_t >= 0.0:
		_celebration(delta)
	if inviting:
		queue_redraw()
	if topper == "sprout" or topper == "rivet" or topper == "puffball" or ride != "":
		body.queue_redraw()
	if ride == "pillow_tower":
		# It stacks up the screen, whichever way it's facing.
		body.queue_redraw()
	if ride == "runner":
		# It runs while it's going somewhere, and wobbles on the spot when it isn't.
		var going := _last_pos != Vector2.INF and position.distance_squared_to(_last_pos) > 0.01
		_last_pos = position
		_run = move_toward(_run, 1.0 if going else 0.0, delta * (9.0 if going else 4.0))


## The win celebration for whatever it's riding (RideWins): its moves, its sounds, its effects.
func celebrate() -> void:
	_win_ride = ride
	_win_t = 0.0
	if ride == "race_car" and get_parent():
		# Rubber on the road: it stays on the board after the van's done.
		var marks := RideWins.TyreMarks.new()
		marks.size = size
		marks.position = position
		marks.rotation = rotation
		marks.z_index = z_index
		get_parent().add_child(marks)
		get_parent().move_child(marks, get_index())
	for tw in [_scale_tw, _pos_tw]:
		if tw and tw.is_valid():
			tw.kill()


func celebrating() -> bool:
	return _win_t >= 0.0


func _celebration(delta: float) -> void:
	var before := _win_t
	_win_t += delta
	for c in RideWins.cues(_win_ride):
		if float(c[0]) >= before and float(c[0]) < _win_t:
			Sfx.play(c[1], c[2], c[3])
	if _win_t > RideWins.time(_win_ride) + 0.15:
		_win_t = -1.0
		body.position = Vector2.ZERO
		body.rotation = 0.0
		body.scale = Vector2.ONE
	else:
		var p := RideWins.pose(_win_ride, _win_t, size)
		body.position = p["pos"]
		body.rotation = p["rot"]
		body.scale = p["scale"]
	body.queue_redraw()
	_fx.queue_redraw()
	_fx_under.queue_redraw()


func squash() -> void:
	_scale_to([[Vector2(0.84, 1.14), 0.06], [Vector2.ONE, 0.18]])


func stop_bounce() -> void:
	_scale_to([[Vector2(1.18, 0.86), 0.07], [Vector2(0.94, 1.06), 0.1], [Vector2.ONE, 0.14]])


func nudge() -> void:
	_scale_to([[Vector2(1.15, 1.15), 0.07], [Vector2.ONE, 0.2]])


func shake() -> void:
	if _pos_tw and _pos_tw.is_valid():
		_pos_tw.kill()
	_pos_tw = create_tween()
	for off in [10.0, -9.0, 6.0, -3.0, 0.0]:
		_pos_tw.tween_property(body, "position:y", off * size / 180.0, 0.04)


func _scale_to(steps: Array) -> void:
	if _scale_tw and _scale_tw.is_valid():
		_scale_tw.kill()
	_scale_tw = create_tween()
	for st in steps:
		var pt := _scale_tw.tween_property(body, "scale", st[0], st[1])
		if st[0] == Vector2.ONE:
			pt.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	if not inviting:
		return
	for k0 in [0.0, 0.5]:
		var k := fmod(_t / 1.3 + k0, 1.0)
		var r := size * (0.36 + 0.22 * k)
		draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(1, 1, 1, 0.75 * (1.0 - k)), size * 0.04, true)


## The tire armor is drawn as a ram bumper on the front (ArmorRam, _draw_ram). Under the ride: only the bash's
## flash. (The studded tires and the gold ring are gone: Steven couldn't tell what they meant.)
func _draw_tires() -> void:
	if _armor_flash > 0.0:
		_tires.draw_circle(Vector2.ZERO, size * (0.5 + 0.5 * (1.0 - _armor_flash)), Color(1, 0.95, 0.7, 0.55 * _armor_flash))
	return
	var L := size * 0.74
	var W := size * 0.46
	var ready := armor > 0
	if ride != "":
		return
	for sx in [-0.28, 0.28]:
		for sy in [-1.0, 1.0]:
			var c := Vector2(L * sx, sy * W * 0.56)
			var r := Rect2(c - Vector2(L * 0.13, W * 0.13), Vector2(L * 0.26, W * 0.26))
			DrawUtil.rrect(_tires, r, Color("5a6577") if ready else Color("4a4d55"), W * 0.07)
			DrawUtil.rrect(_tires, Rect2(r.position, Vector2(r.size.x, r.size.y * 0.45)), Color("93a1b5") if ready else Color("62666f"), W * 0.07)
			for k in 3:
				var p := Vector2(c.x + (k - 1) * L * 0.08, c.y + sy * W * 0.14)
				_tires.draw_colored_polygon(PackedVector2Array([p + Vector2(-L * 0.025, -sy * W * 0.03), p + Vector2(L * 0.025, -sy * W * 0.03), p + Vector2(0, sy * W * 0.07)]),
						Color("ffd24a") if ready else Color("7a7d86"))


## The ram bumper: on the front while the bash is ready (hot and shaking while a planned route spends it); in a
## bash it flies off forward, tumbling, and is gone.
func _draw_ram() -> void:
	var L := size * 0.74
	var W := size * 0.46
	if _ram_off >= 0.0:
		var u := _ram_off / 0.9
		var at := Vector2(L * (0.2 + 1.6 * u), -W * 1.4 * sin(PI * minf(1.0, u * 1.3)))
		ArmorRam.draw(_ram, L, W, _t, 1.0 - u, at, u * 5.0, 1.0 - u * u)
		return
	if armor <= 0:
		return
	var heat := (0.6 + 0.4 * sin(_t * 18.0)) if armor_pending else 0.0
	var jig := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * W * 0.025 if armor_pending else Vector2.ZERO
	ArmorRam.draw(_ram, L, W, _t, heat, jig)


## The bash: the van rears up and slams down, the ram flies off, and the flash goes out.
func bash() -> void:
	_armor_flash = 1.0
	_ram_off = 0.0
	_scale_to([[Vector2(1.42, 1.42), 0.07], [Vector2(0.8, 1.22), 0.07], [Vector2(1.12, 0.92), 0.08], [Vector2.ONE, 0.16]])
	shake()


func _draw_body() -> void:
	var b := body
	var L := size * 0.74
	var W := size * 0.46
	if ride != "":
		var up := Vector2.UP.rotated(-(global_rotation + b.rotation))
		if ride == "runner":
			FriendRides.runner(b, L, W, _top_color if _has_top else null, _t, paint if paint != "" else "classic", _win_t if _win_ride == ride else -1.0, up, Transform2D.IDENTITY, _run)
			return
		var at := Cosmetics.draw_ride(b, ride, L, W, _top_color if _has_top else null, _t, paint if paint != "" else "classic", _win_t if _win_ride == ride else -1.0, up)
		if topper != "" and ride == "pillow_tower" and _win_ride == ride and _win_t >= 0.0:
			# The tower's win: whatever's riding on top dives off into the puddle (RideWins draws the
			# splash), and is back up on the stack once the water's settled.
			var pool := FriendRides.puddle_at(L, W, up)
			if _win_t < 0.15:
				Cosmetics.draw_topper(b, topper, at - up * W * 0.08 * sin(_win_t / 0.15 * PI), W, _t)     # a little crouch
			elif _win_t < 0.95:
				var u := (_win_t - 0.15) / 0.8
				b.draw_set_transform(at.lerp(pool, u) + up * W * 1.2 * sin(PI * u), u * TAU, Vector2.ONE * (1.0 - 0.25 * u * u))
				Cosmetics.draw_topper(b, topper, Vector2.ZERO, W, _t)
				b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			elif _win_t >= 1.3:
				var k := clampf((_win_t - 1.3) / 0.25, 0.0, 1.0)
				Cosmetics.draw_topper(b, topper, at, W * (k + 0.3 * sin(PI * k)), _t)
		elif topper != "":
			Cosmetics.draw_topper(b, topper, at, W, _t)
		return
	DrawUtil.rrect(b, Rect2(-L / 2 - 4, -W / 2 - 2, L + 8, W + 12), Color(0, 0, 0, 0.2), W * 0.32)
	# wheels
	for sx in [-0.28, 0.28]:
		for sy in [-1.0, 1.0]:
			DrawUtil.rrect(b, Rect2(Vector2(L * sx - L * 0.1, sy * W * 0.5 - W * 0.09), Vector2(L * 0.2, W * 0.18)), Palette.WHEEL, W * 0.06)
	var p := paint if paint != "" else "classic"
	DrawUtil.rrect(b, Rect2(-L / 2, -W / 2, L, W), Cosmetics.body_color(p), W * 0.28)
	Cosmetics.draw_pattern(b, p, Rect2(-L / 2 + W * 0.12, -W / 2 + W * 0.1, L * 0.7 - W * 0.12, W * 0.8))
	# cab at the front (+x)
	var cab := L * 0.3
	DrawUtil.rrect(b, Rect2(L / 2 - cab, -W / 2, cab, W), Cosmetics.cab_color(p), W * 0.28)
	DrawUtil.rrect(b, Rect2(L / 2 - cab + W * 0.06, -W * 0.36, cab * 0.42, W * 0.72), Palette.VAN_GLASS, W * 0.1)
	for sy in [-1.0, 1.0]:
		b.draw_circle(Vector2(L / 2 - W * 0.06, sy * W * 0.32), W * 0.07, Color("ffe28a"))
	# cargo bay shows the current top package
	var cargo_c := Vector2(-L * 0.13, 0)
	if _has_top:
		DrawUtil.package(b, cargo_c, W * 0.66, _top_color, false)
	else:
		DrawUtil.rrect(b, Rect2(cargo_c - Vector2(W, W) * 0.33, Vector2(W, W) * 0.66), Color("ece4d6"), W * 0.12)
	if topper != "":
		Cosmetics.draw_topper(b, topper, Vector2(L / 2 - cab * 0.62, 0), W, _t)
