class_name Friends
extends RefCounted
## Friends: add one by their code, and see each other's daily. The server (MusicGrid, /lm/friends/...) keeps
## who's friends with whom, each player's name and world (FireWorld), the day's recordings (RunWatch plays
## them) and the reactions left on them. This is the game's end of it: the calls, and the words.
##
## Who you are to the server is Progress.device_id, as for the daily's results; who you are to friends is a
## six-character code and a name you pick. The phone's id is never shown to anyone, and never comes back
## in anything a friend's phone is sent.
##
## Everything is a POST with a JSON body (the id never sits in a URL). `done` gets (status code, the JSON
## answer as a Dictionary): 200 is fine, 0 means it never got there (offline).

## The reactions a friend can leave on a daily: over the top on purpose. [id (what's sent), the shout on its
## button, the whole thing as the friend reads it, its colour].
const REACTIONS := [
	["legend", "LEGEND", "ABSOLUTE LEGEND. They'll build a statue. I'm paying for it.", "ffc53d"],
	["witch", "WITCHCRAFT", "WITCHCRAFT. I'm calling the authorities.", "8b7fd8"],
	["louvre", "FRAME IT", "I'm framing this run and hanging it in the Louvre.", "4d8dff"],
	["wept", "I WEPT", "I wept. Openly. In a supermarket.", "5cb8f0"],
	["baron", "BARON FAINTED", "The Baron saw this and fainted into his caviar.", "2f9e63"],
	["robbed", "ROBBED", "You were ROBBED. I demand a recount, and an apology.", "e8473c"],
	["glacier", "GLACIAL", "A glacier overtook you. It waved.", "7cc9f2"],
	["chaos", "WHAT WAS THAT", "What WAS that? Art? A cry for help? Both?", "ff8a5c"],
	["teach", "TEACH ME", "Teach me, wise one. I'll carry your packages forever.", "16a98f"],
	["war", "THIS MEANS WAR", "This means WAR. Same time tomorrow.", "c0392b"],
]
## How much to hear about a friend's daily: [what's sent, what the switch says, the small print].
const NOTIFY := [
	["all", "Every daily", "Tell me every time they finish one."],
	["big", "Fail or nail", "Only when they miss it entirely, or get it Perfect."],
	["none", "Don't bother me", "I'll look when I look."],
]
const CODE_CHARS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const NAME_MAX := 16


static func reaction(id: String) -> Array:
	for r in REACTIONS:
		if r[0] == id:
			return r
	return [id, id.to_upper(), id.capitalize() + ".", "b7a98f"]


## Are friends on at all? (Never under the self-tests or a simulated playtest, unless they point at a server.)
static func on() -> bool:
	if OS.get_cmdline_user_args().has("--friends-off"):
		return false
	return not ((DebugRemote.on() or Progress.auto) and DailyResults.base() == DailyResults.BASE)


static func has_profile() -> bool:
	return Progress.friend_code != ""


## Is there a friend this phone wants to hear about? (Their row's "notify": every time, or fail-or-nail.)
## That's what has the game ask iOS for notifications and a push address at all (Notify).
static func wants_push() -> bool:
	if not has_profile() or OS.get_cmdline_user_args().has("--friends-off"):
		return false
	for row in Progress.friends_board.get("rows", []):
		if row is Dictionary and not row.get("me", false) and str(row.get("notify", "none")) in ["all", "big"]:
			return true
	return false


## Hands this phone's push address (left by the plugin in Notify.PUSH_FILE) to the server, once per address.
## Quietly: without it the bell still works, there's just no notification.
static func push_sync() -> void:
	if not on() or not has_profile() or not wants_push() or not FileAccess.file_exists(Notify.PUSH_FILE):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(Notify.PUSH_FILE))
	if not (d is Dictionary):
		return
	var token := str(d.get("token", ""))
	var env := "dev" if str(d.get("env", "prod")) == "dev" else "prod"
	if token.length() < 64 or token + "|" + env == Progress.push_sent:
		return
	post((Engine.get_main_loop() as SceneTree).root, "push", {"token": token, "env": env}, func(code: int, _d: Dictionary):
		if code == 200:
			Progress.push_kept(token + "|" + env))


## How many friends the last board had (0 before there's ever been one): what decides whether Stats opens
## on friends or on everyone.
static func count() -> int:
	var n := 0
	for row in Progress.friends_board.get("rows", []):
		if row is Dictionary and not row.get("me", false):
			n += 1
	return n


static func device() -> String:
	if Progress.device_id == "":
		Progress.set_option("device_id", Crypto.new().generate_random_bytes(16).hex_encode())
	return Progress.device_id


## A code as it's typed, made into what's sent: capitals, letters and digits only, six at most.
static func tidy_code(text: String) -> String:
	var out := ""
	for ch in text.to_upper():
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out.substr(0, 6)


## A code as it's shown: two threes (K7M-2QX).
static func pretty_code(code: String) -> String:
	return code if code.length() != 6 else code.substr(0, 3) + "-" + code.substr(3, 3)


static func post(owner: Node, path: String, body: Dictionary, done: Callable) -> void:
	if not on():
		done.call(0, {})
		return
	var http := HTTPRequest.new()
	http.timeout = 12.0
	owner.add_child(http)
	body["device"] = device()
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, bytes: PackedByteArray):
		http.queue_free()
		var d = JSON.parse_string(bytes.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
		done.call(code if result == HTTPRequest.RESULT_SUCCESS else 0, d if d is Dictionary else {}))
	if http.request("%s/friends/%s" % [DailyResults.base(), path], PackedStringArray(["Content-Type: application/json"]),
			HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		http.queue_free()
		done.call(0, {})


## This phone's profile (made the first time): its code and name. `name` "" leaves the name as it is.
static func me(owner: Node, done: Callable, name := "", with_world := true) -> void:
	var body := {}
	if name != "":
		body["name"] = name
	if with_world:
		body["world"] = Progress.fire_world()
	post(owner, "me", body, func(code: int, d: Dictionary):
		if code == 200 and str(d.get("code", "")) != "":
			Progress.friends_keep(str(d["code"]), str(d.get("name", "")))
		done.call(code, d))


static func add(owner: Node, code: String, done: Callable) -> void:
	post(owner, "add", {"code": code}, done)


static func remove(owner: Node, code: String, done: Callable) -> void:
	post(owner, "remove", {"code": code}, done)


static func notify(owner: Node, code: String, mode: String, done: Callable) -> void:
	post(owner, "notify", {"code": code, "mode": mode}, done)


## The day's leaderboard: me and every friend. Kept (Progress.friends_board) so the next look has something
## to show at once.
static func board(owner: Node, day: int, done: Callable) -> void:
	post(owner, "board", {"day": Daily.key(day)}, func(code: int, d: Dictionary):
		if code == 200 and d.get("rows") is Array:
			if d.get("me") is Dictionary:
				Progress.friends_keep(str(d["me"].get("code", Progress.friend_code)), str(d["me"].get("name", Progress.friend_name)))
			if day == Daily.today():
				Progress.friends_cache(d)
				# (Who's heard about may have changed: the plugin's told, and a push address goes up.)
				Notify.refresh(Progress)
				push_sync()
		done.call(code, d))


## A friend's day: their recording, score, badges, world and the reactions on it. 403 with "locked" until
## this phone's had its own go at that day.
static func run(owner: Node, code: String, day: int, done: Callable) -> void:
	post(owner, "run", {"code": code, "day": Daily.key(day)}, done)


static func react(owner: Node, code: String, day: int, kind: String, done: Callable) -> void:
	post(owner, "react", {"code": code, "day": Daily.key(day), "kind": kind}, done)


## The bell: reactions on my dailies, friends' results (as each friend's switch allows), new friends.
## What's new since the last look is kept for the dot on the bell.
static func bell(owner: Node, done: Callable) -> void:
	if not has_profile():
		done.call(0, {})
		return
	post(owner, "bell", {"since": 0}, func(code: int, d: Dictionary):
		if code == 200 and d.get("items") is Array:
			Progress.bell_keep((d["items"] as Array).slice(0, 30))
		done.call(code, d))


## How many bell items are newer than the last look.
static func unseen() -> int:
	var n := 0
	for it in Progress.bell_items:
		if it is Dictionary and float(it.get("at", 0.0)) > Progress.bell_seen:
			n += 1
	return n


static func bell_looked() -> void:
	var newest := Progress.bell_seen
	for it in Progress.bell_items:
		if it is Dictionary:
			newest = maxf(newest, float(it.get("at", 0.0)))
	Progress.bell_keep(Progress.bell_items, newest)


## What a bell item says: [headline, small print].
static func bell_text(it: Dictionary) -> Array:
	var who := str(it.get("name", "A friend"))
	var when := Daily.short_date(Daily._day_of(str(it.get("day", Daily.key(Daily.today()))))) if it.has("day") else ""
	match str(it.get("type", "")):
		"reaction":
			return ["%s: %s" % [who, reaction(str(it.get("kind", "")))[2]], "on your %s daily" % when]
		"result":
			if str(it.get("state", "")) == "missed":
				return ["%s ran out of tries." % who, "%s daily. Be nice. Or don't." % when]
			if it.get("perfect", false):
				return ["%s NAILED it: Perfect, %d points." % [who, int(it.get("score", 0))], "%s daily" % when]
			return ["%s solved it: %d points." % [who, int(it.get("score", 0))], "%s daily" % when]
		"friend":
			return ["%s added you as a friend." % who, "Their dailies are on your board now."]
	return [who, ""]


## After a daily ends (solved, or out of tries): the recording and the world go up, for friends to see.
## Only once this phone has a profile (it's made the first time the friends card is opened). Quietly: if
## it doesn't get there, the board just has no replay for the day.
static func publish(day: int) -> void:
	if not on() or not has_profile() or Daily.late(Progress.daily_record(day)):
		return
	var run_now := Progress.daily_run(day)
	if run_now.is_empty():
		return
	var r := Progress.daily_record(day)
	run_now["pts"] = r.get("pts", {})
	run_now["rules"] = int(r.get("rules", 1))
	run_now["undid"] = int(r.get("undid", r.get("undos", 0)))
	var root := (Engine.get_main_loop() as SceneTree).root
	post(root, "run/save", {"day": Daily.key(day), "run": run_now}, func(_c: int, _d: Dictionary):
		# (The board as it stands now: whether Stats opens on friends goes by the last one kept.)
		board(root, day, func(_c2: int, _d2: Dictionary): pass))
	sync_world()


## The world as it is now (after tending the fire, or a streak change), for friends' boards.
static func sync_world() -> void:
	if not on() or not has_profile():
		return
	me((Engine.get_main_loop() as SceneTree).root, func(_c: int, _d: Dictionary): pass)
