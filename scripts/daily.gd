class_name Daily
extends RefCounted
## The daily puzzle: which one is today's, and the text people share after solving it.
## Days are whole local calendar days, counted as "days since 1970-01-01" so they're easy to step through.
## Daily #1 was FIRST_DAY; the puzzles in levels/daily.json then repeat in order. Each says how spicy it is.

const PATH := "res://levels/daily.json"
const FIRST_DAY := "2026-11-10"
## The daily opens after this job's won (anyone who's played one before keeps it).
const UNLOCK_AT := 11
## Tries a day (the first go and five restarts). Out of them, today's is over.
const MAX_TRIES := 6
## What a solved daily can earn, in the order the score card deals them: [emoji (for the text that's shared;
## on screen each has a drawn icon, draw_badge_icon: emoji don't show on the phone), what it says, points].
## Points 0 is a gold achievement (worth bragging about, no points); -1 is worked out on the day and kept
## with the record (its "pts"): the speed badges (speed_points: every second counts, not just the three
## lines the names are drawn at) and the streak's (FireWorld.primes_upto: as many points as there are prime
## numbers up to the streak, which also bank as streak points to spend at the fire). The one-pointers are
## for fun: nobody should leave with nothing. The ids are what's saved and sent, so the words can change.
const BADGES := {
	"delivered": ["✅", "Delivered!", 100],
	"first_try": ["🎯", "First try", 50],
	"no_undos": ["🧘", "No undos all day", 25],
	"clean": ["🧼", "Clean finish (no undos on the winning try)", 10],
	"straight": ["📏", "Straight shot (the shortest route)", 30],
	"express": ["⚡", "Express (under 20 seconds)", -1],
	"speedy": ["💨", "Speedy (under 45 seconds)", -1],
	"steady": ["⏱️", "Steady (under 90 seconds)", -1],
	"unhurried": ["🐢", "Unhurried (the clock still pays a little)", -1],
	"scenic": ["🌄", "Scenic route (the long way round)", 10],
	"wire": ["😅", "Down to the wire (your last try)", 15],
	"streak": ["🔥", "%d-day streak", -1],
	"second": ["🥈", "Second wind (won it on try 2)", 1],
	"stubborn": ["🐂", "Stubborn (won it on try %d)", 1],
	"close": ["🤏", "So close (one tile off the shortest)", 1],
	"spent": ["↩️", "Undo enthusiast (every free undo spent)", 1],
	"sunday": ["🚜", "Sunday driver (over five minutes)", 1],
	"dot": ["🕛", "On the dot (the clock stopped on :00)", 1],
	"early": ["🐓", "Early bird (before 7 a.m.)", 1],
	"lunch": ["🥪", "Lunch break (solved between 12 and 1)", 1],
	"owl": ["🦉", "Night owl (after 11 p.m.)", 1],
	"weekend": ["🛋️", "Weekend shift", 1],
	"back": ["🐎", "Back in the saddle (after a day off)", 1],
	"perfect": ["✨", "Perfect (flawless run)", 0],
	"prime": ["🔢", "Prime day (the fire pays more from today)", 0],
	"best": ["🏆", "Personal best", 0],
	"above": ["📈", "Above your average", 0],
	"showed": ["🪑", "Showed up (your streak's safe)", 0],
	"nearly": ["🤏", "Agonisingly close (one package short)", 0],
}
## What the badges that are now worked out on the day were worth before (records without "rules": 2).
const OLD_PTS := {"express": 40, "speedy": 20, "steady": 10}
## The most speed can pay, and how many seconds halve it.
const SPEED_MAX := 60.0
const SPEED_HALF := 40.0
## Free undos a daily try has (the Undo enthusiast spent them all).
const TRY_UNDOS := 5
## Badges worth putting in the share, most impressive first (the first one earned goes in).
const SHOWOFF := ["perfect", "express", "best", "straight", "first_try"]
## Over the Share button once today's is solved (until it's been shared): the game, out of character, asking
## you to brag (Steven: break the fourth wall, stay silly).
const BEGS := ["Brag to a friend! You look smart, and Last Mile might get a new player. (We really need those.)",
	"Go on, show someone. Best case, they're impressed. Worst case, this game gets a second player.",
	"Bragging is good for you. It's even better for us. Please brag.",
	"Send it to a friend. You get to look clever, and we get to say \"players\", plural.",
	"This is the game talking. Tell one person. That would double our marketing."]
## Level numbers for dailies (so they never mix with the main levels' progress).
const NUMBER_BASE := 900

static var _puzzles: Array = []


static func _day_of(date: String) -> int:
	var parts := date.split("-")
	var t := Time.get_unix_time_from_datetime_dict({"year": parts[0].to_int(), "month": parts[1].to_int(), "day": parts[2].to_int(),
		"hour": 12, "minute": 0, "second": 0})
	return int(floor(t / 86400.0))


## Today, as a day number. "-- --day=+3" pretends it's three days later (for testing).
static func today() -> int:
	var d := Time.get_datetime_dict_from_system()
	var n := _day_of("%d-%d-%d" % [d.year, d.month, d.day])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--day="):
			n += a.trim_prefix("--day=").to_int()
	return n


static func key(day: int) -> String:
	return Time.get_datetime_string_from_unix_time(day * 86400 + 43200).substr(0, 10)


## Daily #1 is FIRST_DAY.
static func number(day: int) -> int:
	return day - _day_of(FIRST_DAY) + 1


## The day daily #1 was.
static func first_day() -> int:
	return _day_of(FIRST_DAY)


## "Nov 12" (for the archive).
static func short_date(day: int) -> String:
	var k := key(day)
	var m := k.substr(5, 2).to_int()
	return "%s %d" % [["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][clampi(m, 1, 12) - 1], k.substr(8, 2).to_int()]


## A day played from the archive, after its own day had gone (Progress.daily_attempt with `late`): it's
## kept, but never counts toward the streak and is never sent as that day's result.
static func late(r: Dictionary) -> bool:
	return bool(r.get("late", false))


static func puzzles() -> Array:
	if _puzzles.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		var list: Array = data.get("levels", []) if data is Dictionary else []
		for i in list.size():
			var L := LevelData.from_dict(list[i], NUMBER_BASE + i + 1)
			for e in L.errors:
				push_error("Daily %d: %s" % [i + 1, e])
			_puzzles.append(L)
	return _puzzles


static func puzzle_for(day: int) -> LevelData:
	var all := puzzles()
	if all.is_empty():
		return null
	return all[posmod(number(day) - 1, all.size())]


## The simulated drivers' numbers for day `day`'s puzzle (levels/daily_sim.json, from
## tools/engine/daily_sim.py: the same thirty made-up drivers test-drive every daily), in the shape the
## server sends for a day. {} if there are none.
static var _sim: Array = []
static var _sim_read := false

static func sim_stats(day: int) -> Dictionary:
	if not _sim_read:
		_sim_read = true
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://levels/daily_sim.json")) if FileAccess.file_exists("res://levels/daily_sim.json") else null
		if data is Dictionary and data.get("puzzles") is Array:
			_sim = data["puzzles"]
	var all := puzzles()
	if all.is_empty() or _sim.size() != all.size():
		return {}
	var d = _sim[posmod(number(day) - 1, all.size())]
	return d if d is Dictionary else {}


static func clock(secs: float) -> String:
	var s := int(round(secs))
	return "%d:%02d" % [s / 60, s % 60]


## Is the daily open to play? (Progress looked up by name: the tools load this without the autoloads.)
static func unlocked() -> bool:
	var p = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Progress")
	if p == null:
		return true
	return p.is_complete(UNLOCK_AT) or p.completed.size() >= UNLOCK_AT or not p.daily.is_empty() or p.all_open


## Points for the day's clock: SPEED_MAX at no time at all, halving every SPEED_HALF seconds (20 s: 42,
## 45 s: 28, 90 s: 13, three minutes: 3), so a second saved is always worth something.
static func speed_points(secs: float) -> int:
	return int(round(SPEED_MAX * pow(0.5, maxf(secs, 0.0) / SPEED_HALF)))


## What a solved day earns: {ids (in order), score, pts ({id: points} for the ones worked out here)}. From its
## record (attempts, time, tiles, undos on the winning try, "undid": undos over the whole day, shortest,
## "clock": the local minute it was solved, "back": yesterday wasn't played), the scores of the days before
## it (`prior`), the streak with it counted, and the day (for the weekend; -1: not known).
static func earn(r: Dictionary, prior: Array, streak: int, day := -1) -> Dictionary:
	var ids := ["delivered"]
	var pts := {}
	var tries := int(r.get("attempts", 1))
	var undos := int(r.get("undos", 0))
	var undid := maxi(undos, int(r.get("undid", undos)))
	var tiles := int(r.get("tiles", 0))
	var shortest := int(r.get("shortest", 0))
	var secs := float(r.get("time", 999.0))
	if tries <= 1:
		ids.append("first_try")
	if undid == 0:
		ids.append("no_undos")
	elif undos == 0:
		ids.append("clean")          # (none on the try that won; earlier tries used some)
	var straight := shortest > 0 and tiles > 0 and tiles <= shortest
	if straight:
		ids.append("straight")
	var speed := "express" if secs < 20.0 else ("speedy" if secs < 45.0 else ("steady" if secs < 90.0 else "unhurried"))
	pts[speed] = speed_points(secs)
	if pts[speed] > 0:
		ids.append(speed)
	if shortest > 0 and tiles >= shortest + 6:
		ids.append("scenic")
	if tries >= MAX_TRIES:
		ids.append("wire")
	if streak > 0:
		ids.append("streak")
		pts["streak"] = FireWorld.primes_upto(streak)
	# The one-pointers.
	if tries == 2:
		ids.append("second")
	elif tries > 2 and tries < MAX_TRIES:
		ids.append("stubborn")
	if shortest > 0 and tiles == shortest + 1:
		ids.append("close")
	if undos >= TRY_UNDOS:
		ids.append("spent")
	if secs >= 300.0:
		ids.append("sunday")
	if secs >= 1.0 and int(round(secs)) % 60 == 0:
		ids.append("dot")
	var clock := int(r.get("clock", -1))
	if clock >= 0 and not late(r):
		if clock < 7 * 60:
			ids.append("early")
		elif clock >= 12 * 60 and clock < 13 * 60:
			ids.append("lunch")
		elif clock >= 23 * 60:
			ids.append("owl")
	if day >= 0 and not late(r) and weekday(day) in [0, 6]:
		ids.append("weekend")
	if r.get("back", false):
		ids.append("back")
	var score := 0
	for id in ids:
		score += int(pts[id]) if pts.has(id) else int(BADGES[id][2])
	if tries <= 1 and undid == 0 and straight:
		ids.append("perfect")
	if streak > 1 and FireWorld.is_prime(streak):
		ids.append("prime")
	if not prior.is_empty():
		var best := 0
		var total := 0
		for p in prior:
			best = maxi(best, int(p))
			total += int(p)
		if score > best:
			ids.append("best")
		elif prior.size() >= 3 and score > total / prior.size():
			ids.append("above")
	return {"ids": ids, "score": score, "pts": pts}


## What a day that ran out of tries still gets (gold, no points: it was never solved): turning up, and
## a nod if the best try was one package short.
static func consolation(r: Dictionary, packages: int) -> Array:
	var ids := ["showed"]
	var best := int(r.get("reach", 0))
	for got in r.get("tries", []):
		best = maxi(best, int(got))
	if packages > 1 and best == packages - 1:
		ids.append("nearly")
	return ids


## 0 Sunday to 6 Saturday (day 0, 1970-01-01, was a Thursday).
static func weekday(day: int) -> int:
	return posmod(day + 4, 7)


## What badge `id` was worth on the day of record `r` (0: a gold one).
static func badge_points(id: String, r: Dictionary) -> int:
	var kept = r.get("pts", {})
	if kept is Dictionary and kept.has(id):
		return int(kept[id])
	if int(r.get("rules", 1)) < 2:
		# A day scored by the first rules: fixed speed points, and a point a day of streak (up to 30).
		if id == "streak":
			return mini(int(r.get("streak", 0)), 30)
		if OLD_PTS.has(id):
			return int(OLD_PTS[id])
	return maxi(int((BADGES.get(id, ["", "", 0]) as Array)[2]), 0)


## A badge as the score card shows it: {id, icon, text, pts (0: a gold one)}, on the day of record `r`
## ({}: any day, for the lists: a worked-out one says -1).
static func badge(id: String, r := {}) -> Dictionary:
	var b: Array = BADGES.get(id, ["⭐", id, 0])
	var text := str(b[1])
	if id == "streak":
		text = text % int(r.get("streak", 0))
	elif id == "stubborn":
		text = (text % int(r.get("attempts", 3))) if not r.is_empty() else "Stubborn (won it on try 3, 4 or 5)"
	return {"id": id, "icon": str(b[0]), "text": text, "pts": int(b[2]) if r.is_empty() else badge_points(id, r)}


## A badge's picture, about `s` across, centred on `c` (emoji don't draw on the phone, so these are drawn).
static func draw_badge_icon(ci: CanvasItem, id: String, c: Vector2, s: float, t := 0.0) -> void:
	var ink := Color("2b2233")
	match id:
		"delivered":
			ci.draw_circle(c, s * 0.5, Color("2f9e63"))
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.22, 0.0) * s, c + Vector2(-0.06, 0.16) * s, c + Vector2(0.24, -0.18) * s]), Color.WHITE, s * 0.13, true)
		"first_try":
			# A target, an arrow in the middle of it.
			ci.draw_circle(c, s * 0.5, Color("e8473c"))
			ci.draw_circle(c, s * 0.36, Color.WHITE)
			ci.draw_circle(c, s * 0.22, Color("e8473c"))
			ci.draw_circle(c, s * 0.08, Color.WHITE)
			ci.draw_line(c, c + Vector2(0.5, -0.5) * s, ink, s * 0.08, true)
		"no_undos":
			# The undo arrow, struck through.
			ci.draw_circle(c, s * 0.5, Color("4d8dff"))
			Icons.draw(ci, "undo", c, s * 0.7, Color.WHITE)
			ci.draw_line(c + Vector2(-0.34, 0.34) * s, c + Vector2(0.34, -0.34) * s, Color("e8473c"), s * 0.12, true)
		"straight":
			# A ruler-straight arrow.
			ci.draw_circle(c, s * 0.5, Color("16a98f"))
			ci.draw_line(c + Vector2(-0.3, 0.0) * s, c + Vector2(0.16, 0.0) * s, Color.WHITE, s * 0.13, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.34, 0.0) * s, c + Vector2(0.08, -0.2) * s, c + Vector2(0.08, 0.2) * s]), Color.WHITE)
		"express", "speedy":
			# A bolt (express), or speed lines behind a dot (speedy).
			ci.draw_circle(c, s * 0.5, Color("ffc53d") if id == "express" else Color("8fd3ff"))
			if id == "express":
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.1, -0.38) * s, c + Vector2(-0.2, 0.06) * s, c + Vector2(0.0, 0.06) * s,
					c + Vector2(-0.1, 0.38) * s, c + Vector2(0.22, -0.08) * s, c + Vector2(0.02, -0.08) * s]), ink)
			else:
				for k in 3:
					var y := (k - 1) * 0.17 * s
					ci.draw_line(c + Vector2(-0.32 + 0.06 * absf(k - 1.0), 0) * s + Vector2(0, y), c + Vector2(0.02, 0) * s + Vector2(0, y), ink, s * 0.07, true)
				ci.draw_circle(c + Vector2(0.2, 0) * s, s * 0.14, ink)
		"steady":
			# A clock.
			ci.draw_circle(c, s * 0.5, Color("b7a98f"))
			ci.draw_circle(c, s * 0.36, Color.WHITE)
			ci.draw_line(c, c + Vector2(0, -0.24) * s, ink, s * 0.07, true)
			ci.draw_line(c, c + Vector2(0.16, 0.06) * s, ink, s * 0.07, true)
		"scenic":
			# Hills and a sun.
			ci.draw_circle(c, s * 0.5, Color("ffd9b0"))
			ci.draw_circle(c + Vector2(0.18, -0.16) * s, s * 0.12, Color("ff9a3c"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.4, 0.26) * s, c + Vector2(-0.12, -0.14) * s, c + Vector2(0.14, 0.26) * s]), Color("5fae5a"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.08, 0.26) * s, c + Vector2(0.18, -0.02) * s, c + Vector2(0.4, 0.26) * s]), Color("4f9e4c"))
		"wire":
			# A stopwatch on its last tick.
			ci.draw_circle(c, s * 0.5, Color("ff8a5c"))
			ci.draw_rect(Rect2(c + Vector2(-0.07, -0.5) * s, Vector2(0.14, 0.14) * s), ink)
			ci.draw_circle(c + Vector2(0, 0.04) * s, s * 0.32, Color.WHITE)
			ci.draw_arc(c + Vector2(0, 0.04) * s, s * 0.2, -PI / 2.0, PI * 1.3, 20, Color("e8473c"), s * 0.1, true)
		"streak":
			AnimeFire.draw_flame(ci, c + Vector2(0, s * 0.46), s * 0.7, s * 1.0, t, 1.0, AnimeFire.palette(4))
		"perfect":
			# A gold star, twinkling.
			Icons.star(ci, c, s * 0.5, Color("ffc53d"), sin(t * 2.0) * 0.15)
			Icons.star(ci, c + Vector2(0.34, -0.34) * s, s * 0.16 * (0.6 + 0.4 * sin(t * 6.0)), Color.WHITE)
		"best":
			# A trophy.
			var gold := Color("ffc53d")
			ci.draw_arc(c + Vector2(0, -0.14) * s, s * 0.34, 0.2, PI - 0.2, 12, gold.darkened(0.15), s * 0.08, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.26, -0.4) * s, c + Vector2(0.26, -0.4) * s, c + Vector2(0.16, 0.08) * s, c + Vector2(-0.16, 0.08) * s]), gold)
			ci.draw_rect(Rect2(c + Vector2(-0.05, 0.08) * s, Vector2(0.1, 0.2) * s), gold.darkened(0.15))
			ci.draw_rect(Rect2(c + Vector2(-0.2, 0.28) * s, Vector2(0.4, 0.12) * s), gold.darkened(0.25))
		"above":
			# A line going up, with an arrowhead.
			ci.draw_circle(c, s * 0.5, Color("d9f2e3"))
			var pts := PackedVector2Array([c + Vector2(-0.3, 0.2) * s, c + Vector2(-0.08, 0.0) * s, c + Vector2(0.06, 0.1) * s, c + Vector2(0.28, -0.18) * s])
			ci.draw_polyline(pts, Color("2f9e63"), s * 0.1, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.36, -0.28) * s, c + Vector2(0.1, -0.24) * s, c + Vector2(0.32, -0.02) * s]), Color("2f9e63"))
		"clean":
			# A sparkle on a clean plate.
			ci.draw_circle(c, s * 0.5, Color("7cc9f2"))
			ci.draw_circle(c, s * 0.32, Color.WHITE)
			Icons.star(ci, c, s * 0.2, Color("4d8dff"), sin(t * 2.0) * 0.2)
		"unhurried":
			# A snail.
			ci.draw_circle(c, s * 0.5, Color("cfe8b8"))
			ci.draw_line(c + Vector2(-0.3, 0.22) * s, c + Vector2(0.3, 0.22) * s, Color("8a6f4d"), s * 0.13, true)
			ci.draw_circle(c + Vector2(-0.06, 0.0) * s, s * 0.21, Color("e2903a"))
			ci.draw_arc(c + Vector2(-0.06, 0.0) * s, s * 0.1, 0.0, TAU * 0.8, 12, ink, s * 0.05, true)
			ci.draw_line(c + Vector2(0.26, 0.2) * s, c + Vector2(0.32, -0.04) * s, Color("8a6f4d"), s * 0.07, true)
			ci.draw_circle(c + Vector2(0.32, -0.06) * s, s * 0.05, ink)
		"second", "stubborn":
			# A medal with the try's place on it (2), or a pair of horns (stubborn).
			ci.draw_circle(c, s * 0.5, Color("c9d1dc") if id == "second" else Color("c98a5a"))
			if id == "second":
				ci.draw_circle(c, s * 0.33, Color("eef2f7"))
				var f2 := UiTheme.font()
				var px := int(s * 0.5)
				ci.draw_string(f2, c + Vector2(-f2.get_string_size("2", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2.0, px * 0.35), "2", HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
			else:
				ci.draw_circle(c + Vector2(0, 0.08) * s, s * 0.24, Color("6e4a2f"))
				ci.draw_arc(c + Vector2(-0.24, -0.08) * s, s * 0.16, PI * 0.5, PI * 1.5, 10, Color.WHITE, s * 0.08, true)
				ci.draw_arc(c + Vector2(0.24, -0.08) * s, s * 0.16, -PI * 0.5, PI * 0.5, 10, Color.WHITE, s * 0.08, true)
				ci.draw_circle(c + Vector2(-0.09, 0.04) * s, s * 0.04, Color.WHITE)
				ci.draw_circle(c + Vector2(0.09, 0.04) * s, s * 0.04, Color.WHITE)
		"close", "nearly":
			# Two dots, a hair apart.
			ci.draw_circle(c, s * 0.5, Color("ffd9b0") if id == "close" else Color("e9c46a"))
			ci.draw_circle(c + Vector2(-0.17, 0) * s, s * 0.14, ink)
			ci.draw_circle(c + Vector2(0.17, 0) * s, s * 0.14, Color("e8473c"))
		"spent":
			# The undo arrow, five times happy.
			ci.draw_circle(c, s * 0.5, Color("8b7fd8"))
			Icons.draw(ci, "undo", c, s * 0.72, Color.WHITE)
		"sunday":
			# A deck chair's stripes.
			ci.draw_circle(c, s * 0.5, Color("f6c453"))
			for k in 3:
				ci.draw_line(c + Vector2(-0.24 + 0.2 * k, 0.26) * s, c + Vector2(-0.04 + 0.2 * k, -0.26) * s, Color.WHITE if k != 1 else Color("e8473c"), s * 0.12, true)
		"dot":
			# A clock, both hands straight up.
			ci.draw_circle(c, s * 0.5, Color("2b2233"))
			ci.draw_circle(c, s * 0.36, Color.WHITE)
			ci.draw_line(c, c + Vector2(0, -0.26) * s, ink, s * 0.09, true)
			ci.draw_circle(c, s * 0.06, Color("e8473c"))
		"early":
			# A sun coming up.
			ci.draw_circle(c, s * 0.5, Color("bfe3ff"))
			ci.draw_circle(c + Vector2(0, 0.14) * s, s * 0.22, Color("ffb52e"))
			ci.draw_rect(Rect2(c + Vector2(-0.4, 0.14) * s, Vector2(0.8, 0.3) * s), Color("bfe3ff"))
			ci.draw_line(c + Vector2(-0.36, 0.14) * s, c + Vector2(0.36, 0.14) * s, ink, s * 0.07, true)
			for k in 3:
				var a := -PI * 0.5 + (k - 1) * 0.7
				ci.draw_line(c + Vector2(0, 0.14) * s + Vector2(cos(a), sin(a)) * s * 0.3, c + Vector2(0, 0.14) * s + Vector2(cos(a), sin(a)) * s * 0.42, Color("ffb52e"), s * 0.06, true)
		"lunch":
			# A sandwich.
			ci.draw_circle(c, s * 0.5, Color("d9f2e3"))
			ci.draw_rect(Rect2(c + Vector2(-0.28, -0.22) * s, Vector2(0.56, 0.14) * s), Color("e8b46a"))
			ci.draw_rect(Rect2(c + Vector2(-0.31, -0.08) * s, Vector2(0.62, 0.08) * s), Color("5fae5a"))
			ci.draw_rect(Rect2(c + Vector2(-0.29, 0.0) * s, Vector2(0.58, 0.08) * s), Color("e8473c"))
			ci.draw_rect(Rect2(c + Vector2(-0.28, 0.08) * s, Vector2(0.56, 0.14) * s), Color("e8b46a"))
		"owl":
			# A crescent moon and a star.
			ci.draw_circle(c, s * 0.5, Color("2c2152"))
			ci.draw_circle(c + Vector2(-0.04, 0.0) * s, s * 0.28, Color("ffe9a8"))
			ci.draw_circle(c + Vector2(0.08, -0.08) * s, s * 0.24, Color("2c2152"))
			Icons.star(ci, c + Vector2(0.24, -0.22) * s, s * 0.09 * (0.7 + 0.3 * sin(t * 5.0)), Color.WHITE)
		"weekend":
			# A sofa.
			ci.draw_circle(c, s * 0.5, Color("ff9fb2"))
			DrawUtil.rrect(ci, Rect2(c + Vector2(-0.28, -0.2) * s, Vector2(0.56, 0.3) * s), Color.WHITE, s * 0.08)
			DrawUtil.rrect(ci, Rect2(c + Vector2(-0.36, 0.0) * s, Vector2(0.72, 0.2) * s), Color("fff1f4"), s * 0.07)
			ci.draw_rect(Rect2(c + Vector2(-0.3, 0.2) * s, Vector2(0.08, 0.1) * s), ink)
			ci.draw_rect(Rect2(c + Vector2(0.22, 0.2) * s, Vector2(0.08, 0.1) * s), ink)
		"back":
			# A horseshoe.
			ci.draw_circle(c, s * 0.5, Color("9be7c4"))
			ci.draw_arc(c + Vector2(0, -0.02) * s, s * 0.22, PI * 0.85, PI * 2.15, 16, ink, s * 0.12, true)
			ci.draw_line(c + Vector2(-0.2, 0.08) * s, c + Vector2(-0.2, 0.26) * s, ink, s * 0.12, true)
			ci.draw_line(c + Vector2(0.2, 0.08) * s, c + Vector2(0.2, 0.26) * s, ink, s * 0.12, true)
		"prime":
			# A flame with an ember-bright core: the fire got hotter.
			ci.draw_circle(c, s * 0.5, Color("3a2a4d"))
			AnimeFire.draw_flame(ci, c + Vector2(0, s * 0.36), s * 0.52, s * 0.74, t, 2.0, AnimeFire.palette(8))
		"showed":
			# A raised hand: present.
			ci.draw_circle(c, s * 0.5, Color("b7a98f"))
			Icons.draw(ci, "hand", c, s * 0.66, Color.WHITE)
		_:
			Icons.star(ci, c, s * 0.45, Color("ffc53d"))


## The most impressive badge a day earned, for the share (or "" if none is impressive enough).
static func showoff(r: Dictionary) -> String:
	var got: Array = r.get("badges", [])
	for id in SHOWOFF:
		if got.has(id):
			return id
	return ""


## Tries left today (the first go counts as one); 0 once they're spent, MAX_TRIES before any.
static func tries_left(r: Dictionary) -> int:
	return maxi(MAX_TRIES - int(r.get("attempts", 0)), 0)


## Tries there are still to play today: the ones not started, and the one in hand if it was left part-way
## (Progress.daily_live).
static func tries_open(r: Dictionary) -> int:
	return tries_left(r) + (1 if r.get("live") is Dictionary and not r.get("done", false) else 0)


## A streak freeze's picture (a snowflake on an ice-blue disc), about `s` across, centred on `c`.
const ICE := Color("5cb8f0")

static func draw_freeze(ci: CanvasItem, c: Vector2, s: float, disc := true, flake := Color.WHITE) -> void:
	if disc:
		ci.draw_circle(c, s * 0.5, ICE)
	var ink := flake
	var arm := s * 0.34
	for k in 3:
		var d := Vector2.RIGHT.rotated(PI / 2.0 + k * PI / 3.0)
		ci.draw_line(c - d * arm, c + d * arm, ink, s * 0.08, true)
		for side in [-1.0, 1.0]:
			var tip: Vector2 = c + d * arm * side
			for turn in [-0.7, 0.7]:
				ci.draw_line(tip - d * side * arm * 0.3, tip - d * side * arm * 0.3 + d.rotated(turn) * side * arm * 0.32, ink, s * 0.07, true)


## The streak freezes in hand, as the daily's screen and its score card show them: the snowflake and the
## count in a pill, centred on `c` (no words: a tap on the daily's screen says what it is). `k` scales it
## (the pop when one's earned); with none it's faint.
const FREEZE_CHIP := Vector2(150, 76)

static func draw_freeze_chip(ci: CanvasItem, c: Vector2, n: int, k := 1.0) -> void:
	var sz := FREEZE_CHIP * k
	var r := Rect2(c - sz / 2.0, sz)
	var a := 1.0 if n > 0 else 0.45
	DrawUtil.rrect(ci, Rect2(r.position + Vector2(0, 6) * k, r.size), Color(0, 0, 0, 0.14 * a), sz.y / 2.0)
	DrawUtil.rrect(ci, r, Color(Palette.SURFACE, a), sz.y / 2.0)
	var disc := c + Vector2(-sz.x / 2.0 + sz.y / 2.0, 0)
	ci.draw_circle(disc, sz.y * 0.4, Color(ICE, a))
	draw_freeze(ci, disc, sz.y * 0.8, false, Color(1, 1, 1, a))
	var f := UiTheme.font()
	var px := int(44 * k)
	var text := str(n)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	ci.draw_string(f, Vector2(c.x + sz.y * 0.36 - w / 2.0, c.y + px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Palette.TEXT, a))


## A streak point: an ember (a glowing coal with a bright heart). What a streak pays and the fire's spent with.
const EMBER := Color("ff7a1a")

static func draw_sp(ci: CanvasItem, c: Vector2, s: float, a := 1.0) -> void:
	var pts := PackedVector2Array()
	var core := PackedVector2Array()
	for k in 6:
		var ang := TAU * k / 6.0 - PI / 2.0
		pts.append(c + Vector2(cos(ang), sin(ang)) * s * 0.5)
		core.append(c + Vector2(cos(ang), sin(ang)) * s * 0.26 + Vector2(0, s * 0.03))
	ci.draw_colored_polygon(pts, Color(Color("d9480f"), a))
	var mid := PackedVector2Array()
	for k in 6:
		var ang := TAU * k / 6.0 - PI / 2.0
		mid.append(c + Vector2(cos(ang), sin(ang)) * s * 0.4 + Vector2(0, -s * 0.03))
	ci.draw_colored_polygon(mid, Color(EMBER, a))
	ci.draw_colored_polygon(core, Color(Color("ffd23f"), a))
	ci.draw_circle(c + Vector2(-s * 0.06, -s * 0.05), s * 0.08, Color(1, 1, 1, 0.9 * a))


## Streak points in hand: the ember and a count, on a pill (the freeze chip's twin). `k` scales it.
static func draw_sp_chip(ci: CanvasItem, c: Vector2, n: int, k := 1.0) -> void:
	var f := UiTheme.font()
	var px := int(44 * k)
	var text := str(n)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var sz := Vector2(maxf(FREEZE_CHIP.x * k, FREEZE_CHIP.y * k + w + 34.0 * k), FREEZE_CHIP.y * k)
	var r := Rect2(c - sz / 2.0, sz)
	DrawUtil.rrect(ci, Rect2(r.position + Vector2(0, 6) * k, r.size), Color(0, 0, 0, 0.14), sz.y / 2.0)
	DrawUtil.rrect(ci, r, Palette.SURFACE, sz.y / 2.0)
	var disc := c + Vector2(-sz.x / 2.0 + sz.y / 2.0, 0)
	draw_sp(ci, disc, sz.y * 0.74)
	ci.draw_string(f, Vector2(disc.x + sz.y * 0.5, c.y + px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.TEXT)


## How wide draw_sp_chip draws for `n`.
static func sp_chip_size(n: int, k := 1.0) -> Vector2:
	var w := UiTheme.font().get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, int(44 * k)).x
	return Vector2(maxf(FREEZE_CHIP.x * k, FREEZE_CHIP.y * k + w + 34.0 * k), FREEZE_CHIP.y * k)


## On the last try (or past it) and still not solved. The try may still be going: see out_of_tries.
static func last_try(r: Dictionary) -> bool:
	return not r.get("done", false) and int(r.get("attempts", 0)) >= MAX_TRIES


## Every try spent and still not solved: today's is over. (Not while the last try's still in hand, kept
## for when the player comes back: Progress.daily_live.)
static func out_of_tries(r: Dictionary) -> bool:
	return last_try(r) and not (r.get("live") is Dictionary)


## Today's begging line (BEGS), the same all day.
static func beg(day: int) -> String:
	return BEGS[posmod(day, BEGS.size())]


## A speech bubble pointing down at `at` (the top middle of the Share button), saying `text`, bobbing.
static func draw_beg(ci: CanvasItem, at: Vector2, text: String, t: float, alpha := 1.0) -> void:
	var px := 34
	var w := minf(860.0, ci.get_viewport_rect().size.x - 60.0)
	var lines := BossIntro.wrap_text(text, px, w - 60.0)
	var h := lines.size() * px * 1.25 + 40.0
	var bob := sin(t * 3.0) * 6.0
	var x := clampf(at.x - w / 2.0, 30.0, ci.get_viewport_rect().size.x - 30.0 - w)
	var box := Rect2(x, at.y - 30.0 - h + bob, w, h)
	DrawUtil.rrect(ci, Rect2(box.position + Vector2(0, 8), box.size), Color(0, 0, 0, 0.22 * alpha), 30)
	DrawUtil.rrect(ci, box.grow(3), Color(Palette.BUBBLE_RIM, Palette.BUBBLE_RIM.a * alpha), 33)
	DrawUtil.rrect(ci, box, Color(Palette.BUBBLE, alpha), 30)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(at.x - 22, box.end.y - 1), Vector2(at.x + 22, box.end.y - 1), Vector2(at.x, box.end.y + 26)]), Color(Palette.BUBBLE, alpha))
	var f := UiTheme.font()
	for i in lines.size():
		var lw := f.get_string_size(str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		ci.draw_string(f, Vector2(box.get_center().x - lw / 2.0, box.position.y + 20.0 + px + i * px * 1.25), str(lines[i]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Palette.TEXT, alpha))


## Rows for the share, one per try: [packages it delivered, packages in all, won]. The failed tries first
## (as far as each got), the win last. Never the colours or the order: that would give the puzzle away.
## At most `most` rows (the latest).
## `packages` is how many the puzzle has, for a day that was never solved (its record has no order to count).
static func rows(r: Dictionary, most := 6, packages := 0) -> Array:
	var total := maxi((r.get("order", []) as Array).size(), packages)
	var out := []
	for got in r.get("tries", []):
		total = maxi(total, int(got))
		out.append([int(got), 0, false])
	if out_of_tries(r) and out.size() < int(r.get("attempts", 0)):
		# Every try spent: the last one's on the record as how far it's got (it never became a "try before").
		total = maxi(total, int(r.get("reach", 0)))
		out.append([int(r.get("reach", 0)), 0, false])
	for row in out:
		row[1] = total
	if r.get("done", false):
		out.append([total, total, true])
	return out.slice(maxi(0, out.size() - most))


## Tries the record doesn't know how far went (dailies played before it kept them): the share says how many
## redos instead.
static func untracked(r: Dictionary) -> bool:
	return (r.get("tries", []) as Array).size() < int(r.get("attempts", 1)) - 1


## The emoji text people paste into a message after solving today's puzzle: a row per try, green as far as
## it got (a 💥 where it died, a 📦 on the one that made it).
static func share_text(day: int, r: Dictionary, streak: int) -> String:
	var L := puzzle_for(day)
	var lines := []
	lines.append("🚚 Last Mile Daily #%d%s" % [number(day), (" · “%s”" % L.title) if L and L.title != "" else ""])
	var all := rows(r, 99, L.total_orders() if L else 0)
	if all.size() > 6:
		lines.append("…%d more tries" % (all.size() - 6))
	for row in all.slice(maxi(0, all.size() - 6)):
		lines.append("🟩".repeat(row[0]) + "⬛".repeat(row[1] - row[0]) + (" 📦" if row[2] else " 💥"))
	var redos := maxi(int(r.get("attempts", 1)) - 1, 0)
	var tail := "⏱️ %s" % clock(float(r.get("time", r.get("spent", 0.0))))
	if out_of_tries(r):
		tail += "   💥 out of tries"
	if r.has("score"):
		tail += "   🏁 %d points" % int(r["score"])
	if untracked(r):
		tail += "   🔁 %s" % ("no redos" if redos == 0 else ("1 redo" if redos == 1 else "%d redos" % redos))
	lines.append(tail)
	# The most impressive badge, if it's one worth showing off.
	var best := showoff(r)
	if best != "":
		var b := badge(best)
		lines.append("%s %s" % [b["icon"], str(b["text"]).get_slice(" (", 0)])
	if streak > 0:
		lines.append("%s %d-day streak" % ["🔥".repeat(mini(streak, 7)), streak])
	elif late(r):
		lines.append("📅 Played from the archive")
	return "\n".join(lines)
