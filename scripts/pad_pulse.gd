class_name PadPulse
extends Node2D
## The soft waves on a drop-off's pad: faint rings in the house's colour drifting in from the rim toward
## the building ("bring it here"). They stop once the house has everything it wants. (Pickups do the
## opposite: Shop draws waves going out from the dock to its square outline.)

const PERIOD := 2.6

var tile := 100.0
var color := Color.WHITE
var house: House
var _t := 0.0
## The two rings, each drawn once at the rim's size and then only scaled and faded. (They used to be drawn
## again every frame, eleven of them on a big job: a noticeable share of what the game cost at rest.)
var _rings: Array[Node2D] = []


func _ready() -> void:
	_t = randf() * PERIOD
	for k in 2:
		var ring := Node2D.new()
		ring.draw.connect(func(): ring.draw_arc(Vector2.ZERO, tile * 0.42, 0, TAU, 40, color, tile * 0.035, true))
		add_child(ring)
		_rings.append(ring)
	_pose()


func _process(delta: float) -> void:
	var on := house == null or not house.is_full()
	if visible != on:
		visible = on
	if on:
		_t += delta
		_pose()


func _pose() -> void:
	for k in _rings.size():
		var u := fmod(_t / PERIOD + k * 0.5, 1.0)
		_rings[k].scale = Vector2.ONE * lerpf(1.0, 0.2 / 0.42, u)
		_rings[k].modulate.a = 0.4 * sin(PI * u)
