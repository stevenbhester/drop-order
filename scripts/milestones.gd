class_name Milestones
extends RefCounted
## Big round numbers on the main road. The first time job 50, 100 or 150 is won, the win card stops for a
## party (MilestoneParty: a short silly cartoon, Kura-sushi style, tap to skip), then a card to brag with
## (MilestoneCard: the milestone, a few numbers, Share).
##
## Only a first win counts, and only one won since this came in (Rating.play tells note() about every play):
## anyone already past a milestone never gets it out of the blue. They get the next one.
##
## Adding one is a line in LIST. "kind" is which cartoon plays (MilestoneParty: "flip", "tower", "trophy");
## the rest are its words. "cheers" are what the houses shout; "baron" is his line, if he's in it ("trophy");
## "brag" goes in the shared text.
const LIST := {
	50: {"kind": "flip", "word": "JOBS!", "cheers": ["FIFTY!", "YAY!", "Nice van!", "WOO!"],
		"brag": "Fifty jobs. The van did a backflip about it."},
	100: {"kind": "tower", "word": "JOBS!", "cheers": ["ONE HUNDRED!", "WHEEE!", "Triple digits!", "WOW!"],
		"brag": "Triple digits. The van went to space about it."},
	150: {"kind": "trophy", "word": "JOBS!", "cheers": ["150!", "HOORAY!", "Look at him go!", "BRAVO!"],
		"baron": "150 jobs? Pfft. I have 150 yachts.",
		"brag": "A hundred and fifty jobs. The Baron is crying about it."},
}

## Over the Share button (MilestoneCard): the game, out of character, asking for a brag (as Daily.BEGS).
const BEGS := [
	"This is the game talking. You're really good at me. Tell someone, so I can feel popular.",
	"A milestone nobody hears about is just a number. Go on, make it a brag.",
	"Bragging rights unlocked. They only work if you use them. (Also, this button is our whole marketing plan.)",
	"Send it to a friend. You look clever, and we get to say \"players\", plural.",
]
## Averages need this many jobs behind them (fewer and they'd be a fluke).
const MIN_JOBS := 3

## The milestone just won, waiting for its win card (0: none).
static var _due := 0


static func is_one(n: int) -> bool:
	return LIST.has(n)


static func def(n: int) -> Dictionary:
	return LIST.get(n, LIST[50])


## Every play record goes past here (Rating.play). A main-road job won for the first time: its numbers go in
## the running tally (Progress.tally), and if it's a milestone, its party is due.
static func note(level: LevelData, outcome: String, stats: Dictionary) -> void:
	if outcome != "won" or level == null or not bool(stats.get("first_time", false)):
		return
	if bool(stats.get("daily", false)) or str(stats.get("detour", "")) != "" or level.number >= Daily.NUMBER_BASE:
		return
	Progress.add_tally({"secs": float(stats.get("seconds_active", 0.0)), "hints": float(stats.get("hints", 0.0)),
		"calls": float(stats.get("radio", 0.0)), "undos": float(stats.get("undos", 0.0)), "restarts": float(stats.get("restarts", 0.0))})
	if is_one(level.number):
		_due = level.number


## The win card for job `n` asks: is its party due? (Once: it's used up.)
static func take(n: int) -> bool:
	if _due != n or not is_one(n):
		return false
	_due = 0
	return true


## The numbers to show off: {jobs, secs, hints, calls (averages a job, or -1 with too little to go on),
## skill, grit (only when over 90, else -1)}. Our own tally of first wins, which only starts with this
## version; with too little in it (someone who was most of the way there already), what Dispatch has from
## their play records (`server`: MyDataCard's answer, or {}).
static func numbers(n: int, server := {}) -> Dictionary:
	var out := {"jobs": n, "secs": -1.0, "hints": -1.0, "calls": -1.0, "skill": -1, "grit": -1}
	var t: Dictionary = Progress.tally.duplicate()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tally="):
			# Debug: "--tally=JOBS:SECS:HINTS:CALLS" (totals), as if they'd been counted.
			var p := a.trim_prefix("--tally=").split(":")
			if p.size() >= 4:
				t = {"jobs": p[0].to_float(), "secs": p[1].to_float(), "hints": p[2].to_float(), "calls": p[3].to_float()}
	var jobs := float(t.get("jobs", 0.0))
	var per: Dictionary = server.get("perJob", {}) if server.get("perJob") is Dictionary else {}
	if jobs < maxf(MIN_JOBS, n * 0.5) and per.get("secs") != null:
		out["secs"] = float(per.get("secs", -1.0)) if per.get("secs") != null else -1.0
		out["hints"] = float(per.get("hints", -1.0)) if per.get("hints") != null else -1.0
		out["calls"] = float(per.get("calls", -1.0)) if per.get("calls") != null else -1.0
	elif jobs >= MIN_JOBS:
		out["secs"] = float(t.get("secs", 0.0)) / jobs
		out["hints"] = float(t.get("hints", 0.0)) / jobs
		out["calls"] = float(t.get("calls", 0.0)) / jobs
	if server.get("skill") != null and int(server["skill"]) > 90:
		out["skill"] = mini(int(server["skill"]), 100)
	if server.get("grit") != null and int(server["grit"]) > 90:
		out["grit"] = mini(int(server["grit"]), 100)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--skill="):
			out["skill"] = a.trim_prefix("--skill=").to_int()        # (debug: as if Dispatch said so)
	return out


## An average to one place ("0.4"; "0" under a twentieth).
static func one(v: float) -> String:
	return "%.1f" % v if v >= 0.05 else "0"


## The lines the card and the text share: [icon (Icons.draw name, or "clock"), words, emoji for the text].
static func lines(nums: Dictionary) -> Array:
	var out := []
	out.append(["box", "%s packages delivered" % Progress.commas(Progress.delivered()), "📦"])
	if float(nums["secs"]) >= 0.0:
		out.append(["clock", "%s a job, on average" % Progress.clock(float(nums["secs"])), "⏱️"])
	if float(nums["hints"]) >= 0.0:
		var h := float(nums["hints"])
		out.append(["bulb", "No hints. None." if h < 0.05 else "%s hints a job" % one(h), "💡"])
	if float(nums["calls"]) >= 0.0:
		var c := float(nums["calls"])
		out.append(["radio", "Never called the depot" if c < 0.05 else "%s Calls a job" % one(c), "📻"])
	return out


## The text that's shared: the brag, the numbers, a dare. (Emoji are fine here: it's not drawn by the game.)
static func share_text(n: int, nums: Dictionary) -> String:
	var d := def(n)
	var out := ["🚚🎉 I just delivered job %d in Last Mile!" % n, str(d.get("brag", ""))]
	out.append("")
	for l in lines(nums):
		out.append("%s %s" % [l[2], l[1]])
	if int(nums["skill"]) > 90:
		out.append("🧠 Skill %d out of 100" % int(nums["skill"]))
	if int(nums["grit"]) > 90:
		out.append("💪 Grit %d%%" % int(nums["grit"]))
	out.append("")
	out.append("Think you can get to %d? 😏" % n)
	return "\n".join(out)


static func beg(n: int) -> String:
	return BEGS[posmod(n / 50, BEGS.size())]
