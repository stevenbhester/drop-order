class_name FireWorld
extends RefCounted
## The streak fire and the world it makes: the rules and the words. (The pictures are FireScene's.)
##
## Every solved daily pays streak points: as many as there are prime numbers up to the streak (primes_upto).
## They count toward that day's score, and they bank in a ledger (Progress.sp_earned, sp_spent) that's spent
## here, "tending the flames": each upgrade is something to do with the fire, with a kind way and a wicked
## way to do it. Either one puts a little scene (a "prop") in the surround of the daily's board. The other
## way can be bought later, and Shape your world picks which of the props owned are showing.
##
## A world is a plain Dictionary, so it saves, and goes to friends, as it is:
##   {"own": [prop ids], "on": [prop ids showing], "streak": days (the fire's size)}

## The fire, by streak: [days, name, what it's good for]. Its size is the streak today; what it's ever been
## (the best streak) is what unlocks upgrades, so a lost streak shrinks the fire and takes nothing back.
## Tending opens at a streak this long (Progress.tend_open).
const TEND_AT := 3
const TIERS := [
	[0, "Cold ashes", "Solve a daily to strike a spark."],
	[1, "A spark", "Barely warm. Keep it fed."],
	[3, "Campfire", "Big enough to sit around."],
	[7, "Bonfire", "Visible from the next town."],
	[14, "Blaze", "The fire brigade has questions."],
	[30, "Inferno", "Pilots report it as a landmark."],
	[60, "Firestorm", "It has its own weather now."],
	[100, "A small sun", "Astronomers are upset."],
]

## The upgrades, cheapest first: id, name, the streak (best ever) that unlocks it, what either way costs,
## and the two ways. A way: its prop id (what's saved), a title, and the line the tending screen says.
const UPGRADES := [
	{"id": "marsh", "name": "Marshmallows", "at": 2, "cost": 2, "ask": "A bag of marshmallows, and a stick.",
		"nice": {"prop": "smores", "title": "S'mores for everyone", "line": "Campers gather. Somebody brought a guitar."},
		"evil": {"prop": "firstaid", "title": "Hand them the hot end", "line": "Tiny first-aid tents go up. The campers remember your face."}},
	{"id": "grill", "name": "The grill", "at": 4, "cost": 5, "ask": "The fire's hot enough to cook on.",
		"nice": {"prop": "cookout", "title": "Burgers for the block", "line": "The whole street lines up with paper plates."},
		"evil": {"prop": "gnomes", "title": "Toast the garden gnomes", "line": "They don't melt. They just stand there, singed, judging you."}},
	{"id": "lantern", "name": "Lanterns", "at": 7, "cost": 8, "ask": "A flame this size can be shared out.",
		"nice": {"prop": "lanterns", "title": "Let paper lanterns go", "line": "A hundred small lights climb the sky."},
		"evil": {"prop": "wisps", "title": "Light the marsh lights", "line": "Green flames bob in the fog. The signposts all point the wrong way."}},
	{"id": "spit", "name": "The spit roast", "at": 10, "cost": 12, "ask": "Something large is turning over the coals.",
		"nice": {"prop": "feast", "title": "A feast for the town", "line": "One long table, bunting, and seconds for everybody."},
		"evil": {"prop": "hoard", "title": "Eat it all yourself", "line": "A table for one behind a velvet rope. The town watches you chew."}},
	{"id": "forge", "name": "The forge", "at": 14, "cost": 20, "ask": "Hot enough to melt metal. What shall it be?",
		"nice": {"prop": "bell", "title": "Cast a town bell", "line": "It rings on the hour. Doves have moved in."},
		"evil": {"prop": "crown", "title": "Forge a cursed crown", "line": "It hums on its altar. The ravens approve."}},
	{"id": "rocket", "name": "Fireworks", "at": 21, "cost": 30, "ask": "A crate of rockets, and one long fuse.",
		"nice": {"prop": "fireworks", "title": "Light up the festival", "line": "The sky blooms. Everyone says ooh at the same time."},
		"evil": {"prop": "fouram", "title": "Set them off at 4 a.m.", "line": "Every window lights up. Every cat has an opinion."}},
	{"id": "beacon", "name": "The beacon", "at": 30, "cost": 45, "ask": "They can see it from the sea now.",
		"nice": {"prop": "lighthouse", "title": "Light the way home", "line": "The beam sweeps round. Little boats come in safe."},
		"evil": {"prop": "wreckers", "title": "A false light on the rocks", "line": "Masts lean out of the surf. Crates wash up, addressed to you."}},
	{"id": "egg", "name": "The egg", "at": 45, "cost": 70, "ask": "Something in the embers has started to hatch.",
		"nice": {"prop": "hatchling", "title": "Raise it gentle", "line": "A small dragon toasts marshmallows for the children. It's very careful."},
		"evil": {"prop": "knights", "title": "Feed it knights", "line": "A fat dragon naps on a heap of empty armour. There's a sign: KNIGHTS WANTED."}},
	{"id": "vent", "name": "The volcano", "at": 60, "cost": 110, "ask": "The ground has given up and joined in.",
		"nice": {"prop": "springs", "title": "Hot springs for all", "line": "Steaming pools. Capybaras in towels. Nobody is in a hurry."},
		"evil": {"prop": "moat", "title": "Dig a lava moat", "line": "Obsidian spikes, a chained drawbridge, and no visitors, ever."}},
	{"id": "sun", "name": "The second sun", "at": 100, "cost": 200, "ask": "It left the ground some time ago.",
		"nice": {"prop": "summer", "title": "Hang it beside the first", "line": "Two suns. Endless summer. The sunflowers can't decide."},
		"evil": {"prop": "eclipse", "title": "Blot the first one out", "line": "A black sun with a burning rim. The crows knew this was coming."}},
]


## How many primes there are up to `n` (2, 3, 5, 7...): what a solved day pays at a streak of `n`.
static func primes_upto(n: int) -> int:
	var count := 0
	for k in range(2, n + 1):
		if is_prime(k):
			count += 1
	return count


static func is_prime(k: int) -> bool:
	if k < 2:
		return false
	var d := 2
	while d * d <= k:
		if k % d == 0:
			return false
		d += 1
	return true


## The next streak that pays more than `n` does (the next prime after it).
static func next_prime(n: int) -> int:
	var k := n + 1
	while not is_prime(k):
		k += 1
	return k


## Which TIERS row a streak makes of the fire (0: cold ashes).
static func tier(streak: int) -> int:
	var at := 0
	for i in TIERS.size():
		if streak >= int(TIERS[i][0]):
			at = i
	return at


static func tier_name(streak: int) -> String:
	return str(TIERS[tier(streak)][1])


## Days of streak the fire's next size needs (0 at the top).
static func next_tier_at(streak: int) -> int:
	var i := tier(streak)
	return int(TIERS[i + 1][0]) if i + 1 < TIERS.size() else 0


static func upgrade(id: String) -> Dictionary:
	for u in UPGRADES:
		if u["id"] == id:
			return u
	return {}


## Every prop there is: {prop id: {"upgrade": id, "side": "nice" or "evil", "title", "line", "cost", "at"}}.
static func props() -> Dictionary:
	var out := {}
	for u in UPGRADES:
		for side in ["nice", "evil"]:
			var w: Dictionary = u[side]
			out[w["prop"]] = {"upgrade": u["id"], "side": side, "title": w["title"], "line": w["line"], "cost": u["cost"], "at": u["at"]}
	return out


## The prop ids in the order they're listed (cheapest upgrade first, the kind way before the wicked one).
static func prop_order() -> Array:
	var out := []
	for u in UPGRADES:
		out.append(u["nice"]["prop"])
		out.append(u["evil"]["prop"])
	return out


static func side_of(prop: String) -> String:
	return str(props().get(prop, {}).get("side", ""))


## A world with nothing wrong in it: only props that exist, "on" only what's owned, in listed order.
static func clean(world) -> Dictionary:
	var w: Dictionary = world if world is Dictionary else {}
	var own := []
	var on := []
	var has_own: Array = w.get("own", []) if w.get("own") is Array else []
	var has_on: Array = w.get("on", []) if w.get("on") is Array else []
	for p in prop_order():
		if has_own.has(p):
			own.append(p)
			if has_on.has(p):
				on.append(p)
	return {"own": own, "on": on, "streak": maxi(int(w.get("streak", 0)), 0)}


## The props a world is showing, in listed order.
static func shown(world: Dictionary) -> Array:
	return clean(world)["on"]


## -1 (every prop showing is wicked) to +1 (every one kind); 0 with none or an even split. Dearer props
## weigh more, so the dragon colours a world more than the marshmallows do.
static func mood(world: Dictionary) -> float:
	var all := props()
	var sum := 0.0
	var total := 0.0
	for p in shown(world):
		var w := 1.0 + sqrt(float(all[p]["cost"])) * 0.5
		total += w
		sum += w if all[p]["side"] == "nice" else -w
	return clampf(sum / total, -1.0, 1.0) if total > 0.0 else 0.0


## What a mood's called, for the tending screen and a friend's card.
static func mood_name(m: float, count: int) -> String:
	if count == 0:
		return "Untouched"
	if m >= 0.75:
		return "Radiant"
	if m >= 0.3:
		return "Kindly"
	if m > -0.3:
		return "Complicated"
	if m > -0.75:
		return "Ominous"
	return "Dreadful"
