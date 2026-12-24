extends Node
## Checks the milestone notes' words and sentences (Notes, levels/note_words.json). Nothing is sent anywhere.
## Run as a scene, so the game's autoloads exist (Notes asks Progress whether you're over 18), on a made-up
## save, which is never written:
##   godot --headless --path . res://tools/test_notes.tscn -- --save=done:1

var bad := 0


func fail(msg: String) -> void:
	bad += 1
	print("FAIL  " + msg)


func _ready() -> void:
	var tpls: Array = Notes.templates()
	if tpls.size() < 8:
		fail("only %d sentences" % tpls.size())
	# Every sentence asks for one thing, one doing word and one describing word, and never opens on a blank
	# (the words are given blind, lowercase).
	for t in tpls.size():
		var kinds: Array = Notes.slots(t)
		var sorted := kinds.duplicate()
		sorted.sort()
		if sorted != ["adj", "noun", "verb"]:
			fail("sentence %d asks for %s, not one of each" % [t, kinds])
		if Notes.KINDS.has(str(tpls[t][0])):
			fail("sentence %d opens on a blank" % t)
	# Rolls. Under 18: only the board's clean words. Over 18: a good share of rude ones, all plain words.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var rude := 0
	var drawn := 0
	for t in tpls.size():
		var kinds: Array = Notes.slots(t)
		for go in 60:
			var grown := go % 2 == 1
			var w: Array = Notes.roll(t, rng, grown)
			var s: String = Notes.sentence(t, w)
			for i in w.size():
				if grown:
					drawn += 1
					if not Notes.clean_word(str(w[i])):
						rude += 1
					if not Notes.plain(str(w[i])):
						fail("sentence %d rolled '%s', not a plain word" % [t, w[i]])
				elif not Notes.knows(str(kinds[i]), str(w[i])):
					fail("sentence %d rolled '%s' for an under-18, not a clean %s" % [t, w[i], kinds[i]])
			if not grown and not Notes.clean_note(w):
				fail("an under-18 roll isn't a clean note: %s" % [w])
			if s.contains("  ") or s.strip_edges() != s or s.length() > 130:
				fail("sentence %d reads badly: '%s'" % [t, s])
			# "a" before a vowel sound is "an".
			for vowel in ["a", "e", "i", "o", "u"]:
				if (" a " + vowel) in (" " + s.to_lower()):
					fail("'a' before a vowel: '%s'" % s)
	var share := float(rude) / maxf(drawn, 1.0)
	if share < 0.3 or share > 0.6:
		fail("an over-18's Random is %d%% rude words, not about %d%%" % [int(share * 100.0), int(Notes.MATURE_SHARE * 100.0)])
	# The lists: plain lowercase words, none twice; no rude word hiding in a clean list's clothes.
	for kind in Notes.KINDS:
		var seen := {}
		for pair in [["clean", Notes.words(kind), 40], ["rude", Notes.mature(kind), 25]]:
			var list: Array = pair[1]
			if list.size() < int(pair[2]):
				fail("only %d %s %s words" % [list.size(), pair[0], kind])
			for w in list:
				var word := str(w)
				if seen.has(word):
					fail("'%s' is among the %s words twice" % [word, kind])
				seen[word] = true
				if word != Notes.tidy(word) or not Notes.plain(word):
					fail("'%s' (%s, %s) isn't a plain lowercase word of 2 to 16 letters" % [word, pair[0], kind])
				if pair[0] == "rude" and Notes.clean_word(word):
					fail("'%s' is in a rude list and a clean one" % word)
	# What may be given. Over 18: any plain word. Under: only a clean word of the right kind.
	var thing := str(Notes.words("noun")[0])
	var rude_thing := str(Notes.mature("noun")[0])
	for w in ["flurble", "deep-fried", thing, rude_thing, "  " + thing.to_upper() + " "]:
		if not Notes.allowed("noun", Notes.tidy(w), true):
			fail("an over-18 can't give '%s'" % w)
	for w in ["a", "", "ab1", "two words", "x-y-z", "-ab", "ab-", "abcdefghijklmnopq", "né"]:
		if Notes.allowed("noun", Notes.tidy(w), true):
			fail("'%s' passes for a word" % w)
	for w in ["flurble", rude_thing, str(Notes.words("verb")[0]) if not Notes.knows("noun", str(Notes.words("verb")[0])) else "flurble"]:
		if Notes.allowed("noun", w, false):
			fail("an under-18 can give '%s' as a thing" % w)
	if not Notes.allowed("noun", thing, false) or not Notes.knows("noun", "  " + thing.to_upper() + " "):
		fail("an under-18 can't give the clean word '%s'" % thing)
	if Notes.clean_note([thing, rude_thing]) or Notes.clean_note(["flurble"]) or not Notes.clean_note([thing]):
		fail("clean_note is wrong about rude or made-up words")
	# Typing: a start of a word finds it, nonsense finds nothing, and rude words are only offered to over-18s.
	if not Notes.suggest("noun", thing.substr(0, 3), 8).has(thing):
		fail("typing '%s' doesn't offer '%s'" % [thing.substr(0, 3), thing])
	if not Notes.suggest("noun", "zzqx", 8, true).is_empty():
		fail("nonsense is offered a word")
	if Notes.suggest("noun", rude_thing, 8, false).has(rude_thing) or not Notes.suggest("noun", rude_thing, 8, true).has(rude_thing):
		fail("'%s' is offered to the wrong drivers" % rude_thing)
	# The marks: every hundredth job, and only those.
	for pair in [[100, 100], [200, 200], [99, 0], [101, 0], [0, 0], [150, 0]]:
		if Notes.mark_of(int(pair[0])) != int(pair[1]):
			fail("mark_of(%d) is %d, not %d" % [pair[0], Notes.mark_of(int(pair[0])), pair[1]])
	# The server keeps its own copy of the lists (it decides what an under-18 is sent): the two must match.
	var here := FileAccess.get_file_as_string("res://levels/note_words.json")
	var there_path := ProjectSettings.globalize_path("res://").path_join("../heroku-musicgrid/lastmile/note_words.json")
	if FileAccess.file_exists(there_path):
		if FileAccess.get_file_as_string(there_path) != here:
			fail("the server's note_words.json differs from the game's: copy levels/note_words.json over it")
	else:
		print("note: the server repo isn't beside this one, so its word list wasn't compared")
	print("notes test: %s" % ("all ok" if bad == 0 else "%d FAILED" % bad))
	get_tree().quit(1 if bad > 0 else 0)
