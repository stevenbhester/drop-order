extends SceneTree
## Checks the daily streak rules on a throwaway save (nothing is written).
##   godot --headless --path . --script res://tools/test_daily.gd


func _init() -> void:
	var bad := 0
	var cases := [
		# [description, days as [attempts, solved] from oldest to today, expected streak today]
		["nothing played", [], 0],
		["solved today first try", [[1, true]], 1],
		["three days in a row", [[1, true], [2, true], [1, true]], 3],
		["today with one redo still counts", [[1, true], [2, true]], 2],
		["today on the last try still counts", [[1, true], [6, true]], 2],
		["yesterday's streak survives until today is played", [[1, true], [1, true], [0, false]], 2],
		["two redos used today, not solved yet: still alive", [[1, true], [3, false]], 1],
		["every try used today, unsolved: the streak stays", [[1, true], [6, false]], 1],
		["a missed day breaks it", [[1, true], [0, false], [1, true]], 1],
		["a day played and not solved doesn't break it", [[1, true], [2, false], [1, true]], 2],
		["out of tries yesterday, solved today", [[1, true], [1, true], [6, false], [1, true]], 3],
		["played and never solved: no streak, nothing broken", [[3, false], [6, false]], 0],
		["played days don't bridge a missed one", [[1, true], [0, false], [2, false], [1, true]], 1],
		["a day solved on its last try keeps it going", [[1, true], [6, true], [1, true], [1, true]], 4],
	]
	for c in cases:
		var p = load("res://scripts/progress.gd").new()
		p.volatile = true
		var days: Array = c[1]
		var today := 20000
		for i in days.size():
			var day := today - (days.size() - 1 - i)
			for a in days[i][0]:
				p.daily_attempt(day)
			if days[i][1]:
				p.daily_done(day, 30.0, [])
		var got: int = p.streak(today)
		var ok: bool = got == c[2]
		if not ok:
			bad += 1
		print("%s  %-50s streak %d (wanted %d)" % ["ok  " if ok else "FAIL", c[0], got, c[2]])
		p.free()
	# Archive plays (a past day, played late): kept, but they never repair or extend the streak.
	var late_cases := [
		# [description, days as [attempts, solved, late] from oldest to today, expected streak today]
		["a missed day won late doesn't repair it", [[1, true, false], [1, true, true], [1, true, false]], 1],
		["yesterday won late doesn't extend it", [[1, true, false], [1, true, true], [0, false, false]], 0],
		["an old day won late leaves today's streak alone", [[1, true, true], [1, true, false], [1, true, false]], 2],
	]
	for c in late_cases:
		var p = load("res://scripts/progress.gd").new()
		p.volatile = true
		var days: Array = c[1]
		var today := 20000
		for i in days.size():
			var day := today - (days.size() - 1 - i)
			for a in days[i][0]:
				p.daily_attempt(day, days[i][2])
			if days[i][1]:
				p.daily_done(day, 30.0, [])
		var got: int = p.streak(today)
		var ok: bool = got == c[2]
		for i in days.size():
			var r: Dictionary = p.daily_record(today - (days.size() - 1 - i))
			if days[i][2] and days[i][1]:
				# A late win: on the record, no streak on it or its badges.
				ok = ok and r.get("done", false) and r.get("late", false) and int(r.get("streak", -1)) == 0 and not (r.get("badges", []) as Array).has("streak")
		if p.best_streak > c[2] + 1:
			ok = false
		if not ok:
			bad += 1
		print("%s  %-50s streak %d (wanted %d)" % ["ok  " if ok else "FAIL", c[0], got, c[2]])
		p.free()
	# Streak freezes: a Perfect day earns one; a day that goes by unopened spends one, if that saves a streak.
	var perfect := {"tiles": 10, "shortest": 10, "undos": 0}
	var freeze_cases := [
		# [description, days as "P" (perfect), "S" (solved), "T" (tried, not solved) or "-" (never opened) from
		#  oldest to today, expected streak today, freezes left]
		["a perfect day earns a freeze", "P", 1, 1],
		["a solve that isn't perfect earns none", "S", 1, 0],
		["a freeze covers one missed day", "PS-S", 3, 0],
		["missed yesterday, not played today: covered", "PS--", 2, 0],
		["two missed with one freeze: gone, freeze kept", "PS---", 0, 1],
		["one freeze can't cover two missed days", "PS--S", 1, 1],
		["two freezes cover two", "PP--S", 3, 0],
		["no freeze spent with no streak behind the gap", "P-----S", 1, 1],
		["at most three in hand", "PPPPP", 5, 3],
		["a freeze isn't spent on a day that was played", "PTS", 2, 1],
		["nothing's spent while today can still be played", "PS-", 2, 1],
	]
	for c in freeze_cases:
		var p = load("res://scripts/progress.gd").new()
		p.volatile = true
		var days: String = c[1]
		var today := 20000
		for i in days.length():
			var day := today - (days.length() - 1 - i)
			var k := days[i]
			if k == "-":
				continue
			p.streak(day)             # (the game's opened that day: a freeze is spent then, if it's needed)
			p.daily_attempt(day)
			if k == "P":
				p.daily_done(day, 30.0, [], perfect)
			elif k == "S":
				p.daily_done(day, 30.0, [], {"tiles": 14, "shortest": 10, "undos": 1})
		var got: int = p.streak(today)
		var ok: bool = got == c[2] and p.freezes == c[3]
		if not ok:
			bad += 1
		print("%s  %-50s streak %d (wanted %d), freezes %d (wanted %d)" % ["ok  " if ok else "FAIL", c[0], got, c[2], p.freezes, c[3]])
		p.free()
	# A try left in hand: kept on the day's record, not a try spent, and the last one isn't "out of tries" till it's over.
	var q = load("res://scripts/progress.gd").new()
	q.volatile = true
	for a in Daily.MAX_TRIES:
		q.daily_attempt(20000)
	q.daily_keep(20000, {"v": 1, "secs": 12.0})
	var r6: Dictionary = q.daily_record(20000)
	var live_ok: bool = Daily.last_try(r6) and not Daily.out_of_tries(r6) and Daily.tries_open(r6) == 1 and not q.daily_attempt(20000) \
			and int(q.daily_record(20000).get("attempts", 0)) == Daily.MAX_TRIES and not q.daily_live(20000).is_empty()
	q.daily_drop_live(20000)
	live_ok = live_ok and Daily.out_of_tries(q.daily_record(20000)) and Daily.tries_open(q.daily_record(20000)) == 0
	q.daily_attempt(20001)
	q.daily_keep(20001, {"v": 1})
	q.daily_attempt(20001)
	live_ok = live_ok and q.daily_live(20001).is_empty() and int(q.daily_record(20001)["attempts"]) == 2
	if not live_ok:
		bad += 1
	print("%s  a try left in hand is kept, and isn't out of tries till it's over" % ("ok  " if live_ok else "FAIL"))
	q.free()
	# Scoring (Daily.earn): the speed curve, undos over the whole day, the streak's prime pay, the one-pointers.
	var score_cases := [
		# [description, record, streak, ids it must have, ids it must not have, score (-1: not checked)]
		["a perfect 15-second first day", {"attempts": 1, "time": 15.0, "tiles": 10, "shortest": 10, "undos": 0, "undid": 0}, 1,
			["delivered", "first_try", "no_undos", "straight", "express", "perfect"], ["clean", "prime"], 100 + 50 + 25 + 30 + 46],
		["undos on an earlier try: no 'No undos', but a clean finish", {"attempts": 2, "time": 50.0, "tiles": 12, "shortest": 10, "undos": 0, "undid": 3}, 1,
			["clean", "second", "steady"], ["no_undos", "first_try", "perfect"], 100 + 10 + 25 + 1],
		["undos on the winning try: neither", {"attempts": 1, "time": 50.0, "tiles": 12, "shortest": 10, "undos": 1, "undid": 1}, 1,
			["first_try"], ["no_undos", "clean", "perfect"], -1],
		["day 17 pays 7 and is a prime day", {"attempts": 1, "time": 15.0, "tiles": 10, "shortest": 10, "undos": 0}, 17,
			["streak", "prime"], [], 100 + 50 + 25 + 30 + 46 + 7],
		["day 100 pays 25, not 100", {"attempts": 1, "time": 15.0, "tiles": 10, "shortest": 10, "undos": 0}, 100,
			["streak"], ["prime"], 100 + 50 + 25 + 30 + 46 + 25],
		["one off the shortest, on the last try, in five minutes", {"attempts": Daily.MAX_TRIES, "time": 300.0, "tiles": 11, "shortest": 10, "undos": 0, "undid": 2}, 1,
			["wire", "close", "sunday", "dot", "clean"], ["straight", "stubborn", "second"], -1],
	]
	for c in score_cases:
		var e: Dictionary = Daily.earn(c[1], [], c[2])
		var ok := true
		for id in c[3]:
			ok = ok and (e["ids"] as Array).has(id)
		for id in c[4]:
			ok = ok and not (e["ids"] as Array).has(id)
		if c[5] >= 0:
			ok = ok and int(e["score"]) == c[5]
		if not ok:
			bad += 1
		print("%s  %-58s %d points  %s" % ["ok  " if ok else "FAIL", c[0], int(e["score"]), ", ".join(PackedStringArray(e["ids"]))])
	# Faster always pays more, down to nothing; primes are counted right; the lawn's share of the empty tiles.
	var curve_ok: bool = Daily.speed_points(0.0) == 60 and Daily.speed_points(40.0) == 30 and Daily.speed_points(10.0) > Daily.speed_points(13.0) \
			and Daily.speed_points(30.0) > Daily.speed_points(80.0) and Daily.speed_points(80.0) > Daily.speed_points(200.0) and Daily.speed_points(900.0) == 0
	var primes_ok: bool = FireWorld.primes_upto(1) == 0 and FireWorld.primes_upto(2) == 1 and FireWorld.primes_upto(10) == 4 \
			and FireWorld.primes_upto(30) == 10 and FireWorld.primes_upto(100) == 25 and FireWorld.is_prime(97) and not FireWorld.is_prime(91)
	var lawn_ok: bool = WorldLawn.share(0, 20) == 0 and WorldLawn.share(1, 20) == 7 and WorldLawn.share(10, 20) == 17 \
			and WorldLawn.share(5, 3) == 3 and WorldLawn.share(2, 20) > WorldLawn.share(1, 20)
	for chk in [["the speed curve", curve_ok], ["prime counting", primes_ok], ["the lawn's share of empty tiles", lawn_ok]]:
		if not chk[1]:
			bad += 1
		print("%s  %s" % ["ok  " if chk[1] else "FAIL", chk[0]])
	print("daily test: %s" % ("all ok" if bad == 0 else "%d FAILED" % bad))
	quit(1 if bad > 0 else 0)
