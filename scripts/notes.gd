class_name Notes
extends RefCounted
## The notice board at every hundredth job: each driver who gets that far may pin one note for everyone who
## comes after, for good. It's mad libs: the driver gives a thing, a doing word and a describing word BLIND,
## and only then sees the sentence they landed in (one of the templates in levels/note_words.json, picked
## for them). A note can carry a gift from its writer's own stock (a hint or a call): the first other driver
## to take it gets it, and a driver takes one gift a board at most.
##
## Words. The file has clean lists (noun, verb, adj) and mature ones (drugs, rock and roll, innuendo). With
## "I'm over 18" on (Progress.adult; on by default while the game's in beta) any word can be typed and Random
## deals a good share of mature ones. With it off, only clean-list words can be entered, and a note with any
## word off the clean lists is never shown: the server leaves those out (it's told `adult`), and the board
## checks again here. The server also refuses slurs outright, and anything that isn't one plain word.
##
## The server (MusicGrid, /lm/notes/...) keeps the notes. This is the game's end of it: the words and the calls.

const EVERY := 100
const KINDS := ["noun", "verb", "adj"]
const KIND_NAMES := {"noun": "a thing", "verb": "a doing word", "adj": "a describing word"}
## [what's sent, what the button says, the small print].
const GIFTS := [["hint", "A hint", "bulb"], ["call", "A call", "radio"], ["", "Just the note", ""]]

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open("res://levels/note_words.json", FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text()) if f else null
		_data = d if d is Dictionary else {"templates": [], "noun": [], "verb": [], "adj": []}
	return _data


static func templates() -> Array:
	return data().get("templates", [])


static func words(kind: String) -> Array:
	return data().get(kind, [])


## The kinds of a template's three blanks, in order.
static func slots(tpl: int) -> Array:
	var out: Array = []
	if tpl >= 0 and tpl < templates().size():
		for part in templates()[tpl]:
			if KINDS.has(part):
				out.append(part)
	return out


## A word as typed, the way the lists keep them.
static func tidy(word: String) -> String:
	return word.strip_edges().to_lower()


static func knows(kind: String, word: String) -> bool:
	return words(kind).has(tidy(word))


## The mature words of a kind (drugs, rock and roll, innuendo): Random's, for adults.
static func mature(kind: String) -> Array:
	var m = data().get("mature", {})
	return m.get(kind, []) if m is Dictionary else []


## On a clean list, whichever kind: fit for anybody's eyes.
static func clean_word(word: String) -> bool:
	var w := tidy(word)
	for kind in KINDS:
		if words(kind).has(w):
			return true
	return false


## A note nobody needs to be over 18 to read: all its words are clean.
static func clean_note(filled: Array) -> bool:
	for w in filled:
		if not clean_word(str(w)):
			return false
	return true


## One plain word: letters, one hyphen at most, 2 to 16 long (the server's rule: no digits, spaces or dots, so
## no phone numbers, links or handles on a public board).
static func plain(word: String) -> bool:
	var w := tidy(word)
	if w.length() < 2 or w.length() > 16 or w.begins_with("-") or w.ends_with("-") or w.count("-") > 1:
		return false
	for i in w.length():
		var c := w.unicode_at(i)
		if not ((c >= 97 and c <= 122) or c == 45):
			return false
	return true


## May this word go on a note? Anything plain for an adult; a clean-list word of its kind for anybody else.
static func allowed(kind: String, word: String, adult: bool) -> bool:
	return plain(word) if adult else knows(kind, word)


static func adult() -> bool:
	return Progress.adult


## A word out of the hat. For adults, a good share of them mature.
const MATURE_SHARE := 0.45
static func random_word(kind: String, rng: RandomNumberGenerator, adult: bool) -> String:
	var list := words(kind)
	if adult and not mature(kind).is_empty() and rng.randf() < MATURE_SHARE:
		list = mature(kind)
	return str(list[rng.randi() % list.size()]) if not list.is_empty() else ""


## A template's three words in the order its blanks come, from one word of each kind.
static func by_slot(tpl: int, by_kind: Dictionary) -> Array:
	var out: Array = []
	for kind in slots(tpl):
		out.append(str(by_kind.get(kind, "")))
	return out


## Up to `most` of the list's words for what's been typed so far: the ones that start with it, then the ones
## that have it in them.
static func suggest(kind: String, typed: String, most := 8, adult := false) -> Array:
	var t := tidy(typed)
	var out: Array = []
	if t == "":
		return out
	var list: Array = words(kind) + (mature(kind) if adult else [])
	for w in list:
		if str(w).begins_with(t):
			out.append(w)
	for w in list:
		if out.size() >= most:
			break
		if not out.has(w) and str(w).contains(t):
			out.append(w)
	return out.slice(0, most)


static func roll(tpl: int, rng: RandomNumberGenerator, adult := false) -> Array:
	var out: Array = []
	for kind in slots(tpl):
		out.append(random_word(kind, rng, adult))
	return out


## A note's sentence as pieces: [text, kind ("" for the words between the blanks), which blank]. "a" before a
## blank becomes "an" when the word wants it.
static func pieces(tpl: int, filled: Array) -> Array:
	var out: Array = []
	if tpl < 0 or tpl >= templates().size():
		return out
	var parts: Array = templates()[tpl]
	var k := 0
	for i in parts.size():
		var part := str(parts[i])
		if KINDS.has(part):
			out.append([str(filled[k]) if k < filled.size() else "", part, k])
			k += 1
			continue
		if part.ends_with(" a ") and i + 1 < parts.size() and KINDS.has(str(parts[i + 1])) and k < filled.size() \
				and str(filled[k]).substr(0, 1) in ["a", "e", "i", "o", "u"]:
			part = part.substr(0, part.length() - 1) + "n "
		out.append([part, "", -1])
	return out


static func sentence(tpl: int, filled: Array) -> String:
	var s := ""
	for p in pieces(tpl, filled):
		s += str(p[0])
	return s


## The board a job belongs to (0: none): the hundredth, two hundredth...
static func mark_of(job: int) -> int:
	return job if job > 0 and job % EVERY == 0 and job < SideRoads.NUMBER_BASE else 0


## The boards this save has reached (their jobs are done), oldest first.
static func reached() -> Array:
	var out: Array = []
	var m := EVERY
	while Progress.completed.has(m):
		out.append(m)
		m += EVERY
	return out


## The seen_new key for a board that's been looked at.
static func seen_key(mark: int) -> String:
	return "note_%d" % mark


static func on() -> bool:
	return Friends.on()


static func post(owner: Node, path: String, body: Dictionary, done: Callable) -> void:
	if not on():
		done.call(0, {})
		return
	var http := HTTPRequest.new()
	http.timeout = 12.0
	owner.add_child(http)
	body["device"] = Friends.device()
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, bytes: PackedByteArray):
		http.queue_free()
		var d = JSON.parse_string(bytes.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
		done.call(code if result == HTTPRequest.RESULT_SUCCESS else 0, d if d is Dictionary else {}))
	if http.request("%s/notes/%s" % [DailyResults.base(), path], PackedStringArray(["Content-Type: application/json"]),
			HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		http.queue_free()
		done.call(0, {})


static func board(owner: Node, mark: int, done: Callable) -> void:
	post(owner, "board", {"mark": mark, "adult": adult()}, done)


static func leave(owner: Node, mark: int, tpl: int, filled: Array, gift: String, done: Callable) -> void:
	post(owner, "leave", {"mark": mark, "tpl": tpl, "words": filled, "gift": gift, "adult": adult()}, done)


## "This one shouldn't be here": it's gone from this driver's board at once, and from everybody's once a few
## drivers have said so.
static func report(owner: Node, id, done: Callable) -> void:
	post(owner, "report", {"id": id}, done)


static func claim(owner: Node, id, done: Callable) -> void:
	post(owner, "claim", {"id": id}, done)
