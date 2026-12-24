class_name Odometer
extends Control
## The daily's clock, in the corner under the Options button: a little odometer, minutes and seconds on four
## drums that roll. The seconds drum turns over at the end of each second, and takes the drum beside it
## along when it passes 9 (as a real one does). It shows the day's time so far: the tries before this one
## and this one (Progress.daily_time), which is what the score's time badges go by. It stops when the
## game does (a card up, the app away, the daily solved).

const DIAL := Vector2(46, 64)
const GAP := 4.0
const PAD := 10.0
const COLON := 18.0
## How much of each second the last drum spends turning (the rest it sits still, readable).
const TURN := 0.32
const HOUSING := Color("23202b")
const DRUM := Color("f6f1e7")
const DRUM_LAST := Color("ffd166")      # (the seconds drum, as the tenths wheel is the odd one out)
const INK := Color("23202b")

var game: Game
var _strip: Control
var _glass: Control
var _secs := 0.0
## Watching a friend's run (RunWatch): the clock to show, rolled to quickly (-1: the game's own).
var shown := -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(PAD * 2.0 + DIAL.x * 4.0 + GAP * 2.0 + COLON, DIAL.y + PAD * 2.0)
	size = custom_minimum_size
	# The drums turn behind a window: what rolls out of it is cut off.
	_strip = Control.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.clip_contents = true
	_strip.position = Vector2(0, PAD)
	_strip.size = Vector2(size.x, DIAL.y)
	_strip.draw.connect(_draw_drums)
	add_child(_strip)
	_glass = Control.new()
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.position = _strip.position
	_glass.size = _strip.size
	_glass.draw.connect(_draw_glass)
	add_child(_glass)


func _process(_delta: float) -> void:
	if game == null or not is_instance_valid(game):
		return
	if shown >= 0.0:
		_secs = clampf(move_toward(_secs, shown, maxf(absf(shown - _secs) * 6.0, 1.5) * _delta), 0.0, 99.0 * 60.0 + 59.0)
		_strip.queue_redraw()
		return
	var r := Progress.daily_record(game.daily_day)
	_secs = float(r.get("time", 0.0)) if r.get("done", false) and game.state == Game.State.WON else Progress.daily_time(game.daily_day, game.play_time)
	_secs = clampf(_secs, 0.0, 99.0 * 60.0 + 59.0)
	_strip.queue_redraw()


## Where each drum stands, left to right (tens of minutes, minutes, tens of seconds, seconds): the digit
## showing, plus how far it's turned toward the next.
static func drums(secs: float) -> Array:
	var whole := int(floor(secs))
	var digits := [whole / 600 % 10, whole / 60 % 10, whole % 60 / 10, whole % 10]
	var tops := [9, 9, 5, 9]
	var u := clampf((secs - whole - (1.0 - TURN)) / TURN, 0.0, 1.0)
	var turn := u * u * (3.0 - 2.0 * u)
	var out := [0.0, 0.0, 0.0, 0.0]
	for i in range(3, -1, -1):
		out[i] = digits[i] + turn
		if digits[i] != tops[i]:
			turn = 0.0          # (only a drum going over the top takes the next one with it)
	return out


func _dial_x(i: int) -> float:
	return PAD + i * DIAL.x + (GAP if i % 2 == 1 else 0.0) + (COLON + GAP if i >= 2 else 0.0)


func _draw() -> void:
	DrawUtil.rrect(self, Rect2(Vector2(0, 6), size), Color(0, 0, 0, 0.18), 20)
	DrawUtil.rrect(self, Rect2(Vector2.ZERO, size), HOUSING, 20)
	# The colon between minutes and seconds.
	var cx := _dial_x(1) + DIAL.x + (COLON + GAP) / 2.0
	for dy in [-11.0, 11.0]:
		draw_circle(Vector2(cx, size.y / 2.0 + dy), 4.5, Color(DRUM, 0.85))


func _draw_drums() -> void:
	var f := UiTheme.font()
	var px := 50
	var at := drums(_secs)
	var tops := [10, 10, 6, 10]
	for i in 4:
		var x := _dial_x(i)
		var paper := DRUM_LAST if i == 3 else DRUM
		DrawUtil.rrect(_strip, Rect2(x, 0, DIAL.x - 2.0, DIAL.y), paper, 8)
		var digit := int(floor(at[i]))
		var turned: float = at[i] - digit
		# The digit showing slides up and out; the next comes up from under it.
		for k in 2:
			var ch := str((digit + k) % int(tops[i]))
			var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var y := DIAL.y / 2.0 + px * 0.35 + (k - turned) * DIAL.y
			_strip.draw_string(f, Vector2(x + (DIAL.x - 2.0 - w) / 2.0, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK)


## The drums are round: darker toward the top and bottom of the window, a thin shine across the middle.
func _draw_glass() -> void:
	for i in 4:
		var x := _dial_x(i)
		var w := DIAL.x - 2.0
		var steps := 6
		for s in steps:
			var a := 0.26 * pow(1.0 - s / float(steps), 2.0)
			var h := DIAL.y * 0.42 / steps
			_glass.draw_rect(Rect2(x, s * h, w, h + 0.5), Color(0, 0, 0, a))
			_glass.draw_rect(Rect2(x, DIAL.y - (s + 1) * h, w, h + 0.5), Color(0, 0, 0, a))
		_glass.draw_rect(Rect2(x, DIAL.y * 0.44, w, 2.0), Color(1, 1, 1, 0.35))
