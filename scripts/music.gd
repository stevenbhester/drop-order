extends Node
## Autoload "Music": the background music, everywhere but the title (TitleScreen plays its own theme, and
## drives its street from it). Main says what should be playing as the screen changes (Main._music_for: the
## map's tune, or the one for the kind of puzzle that's up); this blends to it, loops it, and keeps quiet while
## anything in HUSH_GROUP is up (ads and the Baron's scenes: they have their own sound). Options' Music switch
## turns it off; the Sound slider is the master volume, as ever.
##
## THE TUNES
##   "sunrise"                 the map, the garage, every screen that isn't a puzzle (tools/make_bgm.py)
##   audio/music/<name>.wav    one for each kind of puzzle: the job's flavour ("intro", "melter", "twodoor"...),
##                             "boss", "daily", "speedrun", and the detours' ("fog", "melt", "fuel", "nobrakes",
##                             "mega"). All from tools/make_bgm.py: each a variation on the title theme's hook.
##   "chill"                   (thinking hard, then an aha, over and over) kept for wherever it turns out to
##                             belong; nothing plays it yet (tools/make_chill.py).
##
## THE BLEND
## Everything but "chill" is on one grid: 120 BPM (the title theme's; 104 until 24 Nov), the same swing, whole
## bars, F major or its relative minor.
## So going from one to another is done the way a DJ does it. The new tune starts at the bar and beat the old
## one has reached, silent, and comes up with its bass held back (a high-pass on its bus) until the first bar
## line that's at least half a bar off; on that bar line the two swap basses; then the old one goes over one
## more bar. Two basslines never play at once, and nothing lands off the beat (the two players agree to within
## about 5 ms, which is as finely as their positions can be read). A tune that isn't on the grid, or one
## starting from silence, just fades in. A change asked for mid-blend waits for the blend to finish.

const DIR := "res://audio/music/"
const OTHER := {"sunrise": "res://audio/sunrise.wav", "chill": "res://audio/chill.wav"}
const OFF_GRID := ["chill"]
## A bar of the grid, in seconds (120 BPM, four beats: tools/make_bgm.py BPM).
const BAR := 60.0 / 120.0 * 4.0
const DB := -13.0
const SILENT := -50.0
const HUSH_GROUP := "hush_music"
## Where the high-pass sits while a tune's bass is held back.
const BASS_CUT := 320.0
const BUSES := ["MusicA", "MusicB"]

var _players: Array[AudioStreamPlayer] = []
var _gains := [0.0, 0.0]          # each player's level, 0..1 (under DB)
var _cur := 0                     # the player that has the music (or is being given it)
var _want := ""
var _on := ""
var _busy := false                # a blend or a fade-in is under way: the next change waits for it
var _tw: Tween
var _hushed := false
var _paused := false
var _hush_tw: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bus("Music", "Master")
	for b in BUSES:
		var i := _bus(b, "Music")
		if AudioServer.get_bus_effect_count(i) == 0:
			var hp := AudioEffectHighPassFilter.new()
			hp.cutoff_hz = 20.0
			hp.db = AudioEffectFilter.FILTER_12DB
			AudioServer.add_bus_effect(i, hp)
			AudioServer.set_bus_effect_enabled(i, 0, false)
		var p := AudioStreamPlayer.new()
		p.bus = b
		add_child(p)
		_players.append(p)
	Progress.settings_changed.connect(_sync)
	add_to_group("music_level")


## Is there a tune called `track`?
func has(track: String) -> bool:
	return track != "" and ResourceLoader.exists(_path(track))


## Plays `track` from now on. Asking for what's already playing changes nothing.
func play(track: String) -> void:
	_want = track
	_sync()


func stop() -> void:
	_want = ""
	_sync()


## What's playing (or being blended to): "" for nothing.
func playing() -> String:
	return _on


func _process(_delta: float) -> void:
	var hush := not get_tree().get_nodes_in_group(HUSH_GROUP).is_empty()
	if hush == _hushed:
		return
	_hushed = hush
	if _hush_tw and _hush_tw.is_valid():
		_hush_tw.kill()
	var bus := AudioServer.get_bus_index("Music")
	_hush_tw = create_tween()
	if hush:
		_hush_tw.tween_method(func(db: float): AudioServer.set_bus_volume_db(bus, db), AudioServer.get_bus_volume_db(bus), SILENT, 0.4)
		_hush_tw.tween_callback(_pause.bind(true))
	else:
		_pause(false)
		_hush_tw.tween_method(func(db: float): AudioServer.set_bus_volume_db(bus, db), AudioServer.get_bus_volume_db(bus), 0.0, 1.2)


func _pause(on: bool) -> void:
	_paused = on
	for p in _players:
		p.stream_paused = on
	if _tw and _tw.is_valid():
		if on:
			_tw.pause()
		else:
			_tw.play()


func _sync() -> void:
	var want := _want if Progress.music and has(_want) else ""
	if want == _on:
		return
	if want == "":
		_silence()
		return
	if _busy:
		return                  # (it looks again when the blend's done)
	var st := load(_path(want)) as AudioStreamWAV
	if st == null:
		return
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_begin = 0
	st.loop_end = int(round(st.get_length() * st.mix_rate))
	var old := _cur
	var matched := _on != "" and _players[old].playing and not (_on in OFF_GRID) and not (want in OFF_GRID)
	_cur = 1 - _cur
	_on = want
	var p := _players[_cur]
	p.stream = st
	_gain(_cur, 0.0)
	_busy = true
	_kill()
	_tw = create_tween()
	if matched:
		# Beat-matched: in at the bar and beat the old one's on (and the same bar of the loop, when both loops
		# are as long), bass held back; the basses swap on the first bar line that's half a bar or more away.
		_cut(_cur, 1.0)
		var pos := _players[old].get_playback_position()
		p.play(fmod(pos, st.get_length()))
		var swap := BAR - fmod(pos, BAR)
		if swap < BAR * 0.5:
			swap += BAR
		_tw.tween_method(_blend.bind(old, _cur, swap), 0.0, swap + BAR, swap + BAR)
	else:
		_cut(_cur, 0.0)
		p.play()
		_tw.tween_method(_fade.bind(old, _cur, _gains[old]), 0.0, 1.2, 1.2)
	_tw.tween_callback(_settled.bind(old))
	if _paused:
		_pause(true)


## `s` seconds into a blend from player `a` to player `b` whose basses swap at `swap` seconds.
func _blend(s: float, a: int, b: int, swap: float) -> void:
	_gain(b, sin(0.5 * PI * clampf(s / swap, 0.0, 1.0)))
	var u := clampf((s - swap) / (BAR * 0.25), 0.0, 1.0)
	_cut(b, 1.0 - u)
	_cut(a, u)
	_gain(a, cos(0.5 * PI * clampf((s - swap) / BAR, 0.0, 1.0)))


## `s` seconds into a plain change: `a` (at level `from`) out over 0.4, `b` in over 1.2.
func _fade(s: float, a: int, b: int, from: float) -> void:
	_gain(a, from * clampf(1.0 - s / 0.4, 0.0, 1.0))
	_gain(b, clampf(s / 1.2, 0.0, 1.0))


func _settled(old: int) -> void:
	_players[old].stop()
	_gain(old, 0.0)
	_cut(old, 0.0)
	_busy = false
	_sync()                     # (in case what's wanted changed meanwhile)


## Everything out, quickly (the title, or Music switched off).
func _silence() -> void:
	_on = ""
	_busy = false
	_kill()
	_tw = create_tween()
	_tw.tween_method(_fade_out.bind(_gains.duplicate()), 1.0, 0.0, 0.4)
	_tw.tween_callback(_stop_all)
	if _paused:
		_pause(true)


func _fade_out(k: float, from: Array) -> void:
	for i in 2:
		_gain(i, from[i] * k)


func _stop_all() -> void:
	for i in 2:
		_players[i].stop()
		_cut(i, 0.0)


func _kill() -> void:
	if _tw and _tw.is_valid():
		_tw.kill()


func _gain(i: int, g: float) -> void:
	_gains[i] = g
	_players[i].volume_db = DB + Progress.music_db() + linear_to_db(maxf(g, 0.003))


## The Music slider moved: both players to the new level at once (OptionsMenu, while it's being dragged).
func refresh_level() -> void:
	for i in _players.size():
		_gain(i, _gains[i])


## Holds player `i`'s bass back by `k` (0 not at all, 1 fully).
func _cut(i: int, k: float) -> void:
	var bus := AudioServer.get_bus_index(BUSES[i])
	var hp := AudioServer.get_bus_effect(bus, 0) as AudioEffectHighPassFilter
	AudioServer.set_bus_effect_enabled(bus, 0, k > 0.01)
	hp.cutoff_hz = 20.0 * pow(BASS_CUT / 20.0, k)


func _path(track: String) -> String:
	return OTHER.get(track, DIR + track + ".wav")


func _bus(bus_name: String, send: String) -> int:
	var i := AudioServer.get_bus_index(bus_name)
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, send)
	return i
