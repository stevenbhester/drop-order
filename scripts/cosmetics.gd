class_name Cosmetics
extends RefCounted
## Things to wear on the van, found on the road in some levels, won on side roads, or in treasure chests.
## Paints recolour the body (with a pattern), rides included; toppers sit on the cab roof; rides swap the
## whole vehicle (the topper still rides on the roof). A ride in Classic Cream wears its own signature colours. Most are from Frontiers Celestia, the studio's other game.
## Everything here is drawn in code, top-down, in the van's own space (facing +x).

const ITEMS := {
	"classic": {"kind": "paint", "name": "Classic Cream", "from": "", "body": Color("fffaf2"), "cab": Color("3b4a6b"), "pattern": ""},
	"deep_field": {"kind": "paint", "name": "Deep Field", "from": "Frontiers Celestia", "body": Color("2a2150"), "cab": Color("15112c"), "pattern": "stars"},
	"gloaming": {"kind": "paint", "name": "Gloaming", "from": "Frontiers Celestia", "body": Color("ff9a7a"), "cab": Color("8a4fa8"), "pattern": "dusk"},
	"duskwood": {"kind": "paint", "name": "Duskwood", "from": "Frontiers Celestia", "body": Color("5fb39a"), "cab": Color("2f5e5a"), "pattern": "leaves"},
	"mosaic_moth": {"kind": "paint", "name": "Mosaic Moth", "from": "Frontiers Celestia", "body": Color("f2e6ff"), "cab": Color("5b3f8f"), "pattern": "mosaic"},
	"racing": {"kind": "paint", "name": "Racing Stripes", "from": "", "body": Color("ff5d5d"), "cab": Color("2b2f38"), "pattern": "stripes"},
	"blueprint": {"kind": "paint", "name": "Blueprint", "from": "", "body": Color("2f6fd6"), "cab": Color("1b3f80"), "pattern": "grid"},
	"gold_rush": {"kind": "paint", "name": "Gold Rush", "from": "", "body": Color("ffcf4d"), "cab": Color("8a5a12"), "pattern": "sparkle"},
	# Hoardly Inc.'s fleet liveries: one won off the Baron at every boss on the main road (Boss.LOOT).
	"hq_grey": {"kind": "paint", "name": "Hoardly Grey", "from": "", "body": Color("9aa0ab"), "cab": Color("3a3f4b"), "pattern": "monogram"},
	"hq_pinstripe": {"kind": "paint", "name": "Pinstripe Suit", "from": "", "body": Color("27345c"), "cab": Color("141b33"), "pattern": "pinstripe"},
	"hq_boardroom": {"kind": "paint", "name": "Boardroom Mahogany", "from": "", "body": Color("7a3b24"), "cab": Color("3d1c10"), "pattern": "pinstripe"},
	"hq_gold_card": {"kind": "paint", "name": "Gold Card", "from": "", "body": Color("1f1d24"), "cab": Color("c9a227"), "pattern": "sparkle"},
	"hq_funny_money": {"kind": "paint", "name": "Funny Money", "from": "", "body": Color("5fae6e"), "cab": Color("245c34"), "pattern": "cash"},
	"hq_velvet": {"kind": "paint", "name": "Velvet Rope", "from": "", "body": Color("b3223f"), "cab": Color("5c0f22"), "pattern": "argyle"},
	"hq_penthouse": {"kind": "paint", "name": "Penthouse", "from": "", "body": Color("f3ead6"), "cab": Color("b08d3c"), "pattern": "monogram"},
	"hq_parachute": {"kind": "paint", "name": "Golden Parachute", "from": "", "body": Color("f0b93a"), "cab": Color("8a5a12"), "pattern": "dusk"},
	"hq_shareholder": {"kind": "paint", "name": "Shareholder Blue", "from": "", "body": Color("3f7fd9"), "cab": Color("1c3c73"), "pattern": "chart"},
	"hq_offshore": {"kind": "paint", "name": "Offshore Account", "from": "", "body": Color("38c2b8"), "cab": Color("176b66"), "pattern": "cash"},
	"hq_ticker": {"kind": "paint", "name": "Ticker Tape", "from": "", "body": Color("f7f7f2"), "cab": Color("23242b"), "pattern": "chart"},
	"hq_bull": {"kind": "paint", "name": "Bull Market", "from": "", "body": Color("b8742f"), "cab": Color("5a3412"), "pattern": "chart"},
	"hq_monocle": {"kind": "paint", "name": "Monocle Silver", "from": "", "body": Color("cfd4dc"), "cab": Color("6b7280"), "pattern": "monogram"},
	"hq_corner": {"kind": "paint", "name": "Corner Office", "from": "", "body": Color("5b4f8a"), "cab": Color("2c2550"), "pattern": "pinstripe"},
	"hq_buyout": {"kind": "paint", "name": "Leveraged Buyout", "from": "", "body": Color("ff7a33"), "cab": Color("7a2f0a"), "pattern": "argyle"},
	"hq_baron": {"kind": "paint", "name": "The Baron's Own", "from": "", "body": Color("2a1f3d"), "cab": Color("d4a72c"), "pattern": "baron"},
	# After the route (jobs 101-169): his wrecking crews' livery (job 111's boss), and space (the last chest).
	"hq_wrecker": {"kind": "paint", "name": "Wrecking Crew", "from": "", "body": Color("ffc93c"), "cab": Color("2b2320"), "pattern": "hazard"},
	"orbit": {"kind": "paint", "name": "Low Orbit", "from": "", "body": Color("1b1f4a"), "cab": Color("e9edf5"), "pattern": "orbit"},
	"monster_truck": {"kind": "ride", "name": "Kuma's Monster Truck", "from": "", "body": Color("e8473c"), "cab": Color("23222b")},
	"scooter": {"kind": "ride", "name": "Zippy Scooter", "from": "", "body": Color("3fc7a6"), "cab": Color("2b2f38")},
	"ice_cream": {"kind": "ride", "name": "Mr. Frosty", "from": "", "body": Color("fff4f8"), "cab": Color("ff7aa8")},
	"rocket_van": {"kind": "ride", "name": "Rocket Van", "from": "", "body": Color("e9edf5"), "cab": Color("4a57ff")},
	"hover_van": {"kind": "ride", "name": "Hover Van", "from": "", "body": Color("bfe9ff"), "cab": Color("3b3577")},
	"race_car": {"kind": "ride", "name": "Sam's Race Car", "from": "", "body": Color("1e2852"), "cab": Color("e4002b")},
	"bassinet": {"kind": "ride", "name": "James' Evil Bassinet", "from": "", "body": Color("2a1f2e"), "cab": Color("120c16")},
	"caterpillar": {"kind": "ride", "name": "Tara's Hungry Caterpillar", "from": "", "body": Color("6cc04a"), "cab": Color("c6e85a")},
	"minivan": {"kind": "ride", "name": "Orin's Green Car", "from": "", "body": Color("2f6b45"), "cab": Color("1f2a24")},
	"pillow_tower": {"kind": "ride", "name": "Violet's Tower", "from": "", "body": Color("c8a8ff"), "cab": Color("8a5cf5")},
	"shark": {"kind": "ride", "name": "Howard's Shark", "from": "", "body": Color("7f95ab"), "cab": Color("e9eef3")},
	"eazy_van": {"kind": "ride", "name": "Sheena's Eazy Van", "from": "", "body": Color("2fa8de"), "cab": Color("f4ecd8")},
	"dreamsicle": {"kind": "ride", "name": "Tay's Dreamsicle", "from": "", "body": Color("ff9a3c"), "cab": Color("ffe0a8")},
	"classic_car": {"kind": "ride", "name": "Cole's Classic", "from": "", "body": Color("c9ced6"), "cab": Color("2b2f38")},
	"lab": {"kind": "ride", "name": "Twinkle's Lab", "from": "", "body": Color("b07a4c"), "cab": Color("a78bfa")},
	"zero": {"kind": "ride", "name": "Zero the Steed", "from": "", "body": Color("1f1d24"), "cab": Color("f4f1ea")},
	"runner": {"kind": "ride", "name": "Jess & Thomas's Ideal Runner", "from": "", "body": Color("ffd23f"), "cab": Color("3346b0")},
	"wreck": {"kind": "trail", "name": "Torn-Up Road", "from": "", "need": 0},
	"river": {"kind": "trail", "name": "River Run", "from": "", "need": 70},
	"mountains": {"kind": "trail", "name": "Mountain Range", "from": "", "need": 150},
	"hearts": {"kind": "trail", "name": "Heart Trail", "from": "", "need": 225},
	"meteors": {"kind": "trail", "name": "Meteor Strikes", "from": "", "need": 350},
	"lava": {"kind": "trail", "name": "Lava Flow", "from": "", "need": 450},
	"zombies": {"kind": "trail", "name": "Zombie Horde", "from": "", "need": 550},
	"money": {"kind": "trail", "name": "Money to Burn", "from": "", "need": -1},
	# The late trails (AliveTrails), won on jobs 101-169: from the bosses and the chests (-1: not by count).
	"rats": {"kind": "trail", "name": "Rat Race", "from": "", "need": -1},
	"kraken": {"kind": "trail", "name": "Kraken Arms", "from": "", "need": -1},
	"vines": {"kind": "trail", "name": "Overgrowth", "from": "", "need": -1},
	"shrooms": {"kind": "trail", "name": "Glow Shrooms", "from": "", "need": -1},
	"lightning": {"kind": "trail", "name": "Thunder Road", "from": "", "need": -1},
	"blackhole": {"kind": "trail", "name": "Black Holes", "from": "", "need": -1},
	# Looks (Looks): the game's own styling. The first of each kind is free; the rest unlock late, with packages delivered.
	"pkg_box": {"kind": "package", "name": "Cardboard Box", "from": "", "need": 0},
	"pkg_hatbox": {"kind": "package", "name": "Hatboxes", "from": "", "need": 325},
	"pkg_crate": {"kind": "package", "name": "Wooden Crates", "from": "", "need": 475},
	"pkg_capsule": {"kind": "package", "name": "Capsules", "from": "", "need": 750},
	"bld_classic": {"kind": "building", "name": "Main Street", "from": "", "need": 0},
	"bld_gingerbread": {"kind": "building", "name": "Gingerbread Town", "from": "", "need": 375},
	"bld_castle": {"kind": "building", "name": "Castle Keeps", "from": "", "need": 725},
	"q_chute": {"kind": "queue", "name": "The Chute", "from": "", "need": 0},
	"q_conveyor": {"kind": "queue", "name": "Conveyor Belt", "from": "", "need": 275},
	"q_neon": {"kind": "queue", "name": "Neon Tube", "from": "", "need": 525},
	"q_aquarium": {"kind": "queue", "name": "Fish Tank", "from": "", "need": -1},
	"road_asphalt": {"kind": "road", "name": "Asphalt", "from": "", "need": 0},
	"road_cobbles": {"kind": "road", "name": "Cobblestones", "from": "", "need": 250},
	"road_neon": {"kind": "road", "name": "Night Drive", "from": "", "need": 600},
	"ui_classic": {"kind": "controls", "name": "Classic Buttons", "from": "", "need": 0},
	"ui_midnight": {"kind": "controls", "name": "Midnight Buttons", "from": "", "need": 210},
	"ui_bubblegum": {"kind": "controls", "name": "Bubblegum Buttons", "from": "", "need": 400},
	"ui_mint": {"kind": "controls", "name": "Mint Buttons", "from": "", "need": 625},
	# Buttons with a bit of life in them (Looks.draw_skin), from the chests past job 100.
	"ui_hazard": {"kind": "controls", "name": "Hazard Buttons", "from": "", "need": -1},
	"ui_lava": {"kind": "controls", "name": "Lava Lamp Buttons", "from": "", "need": -1},
	"ui_neon": {"kind": "controls", "name": "Neon Sign Buttons", "from": "", "need": -1},
	"ui_starfield": {"kind": "controls", "name": "Starfield Buttons", "from": "", "need": -1},
	"party_hat": {"kind": "topper", "name": "Party Hat", "from": ""},
	"hard_hat": {"kind": "topper", "name": "Hard Hat", "from": ""},
	"crown": {"kind": "topper", "name": "Gold Crown", "from": ""},
	"cone_hat": {"kind": "topper", "name": "Traffic Cone", "from": ""},
	"drizzlet": {"kind": "topper", "name": "Drizzlet", "from": "Frontiers Celestia"},
	"bonkle": {"kind": "topper", "name": "Bonkle Ears", "from": "Frontiers Celestia"},
	"sprout": {"kind": "topper", "name": "Sprout & Orbit", "from": "Frontiers Celestia"},
	"rivet": {"kind": "topper", "name": "Rivet", "from": "Frontiers Celestia"},
	"puffball": {"kind": "topper", "name": "Puffball", "from": "Frontiers Celestia"},
	"soup_bowl": {"kind": "topper", "name": "Door Bowl", "from": "Door Bowl"},
}
## Garage order.
const ORDER := ["monster_truck", "runner", "scooter", "shark", "eazy_van", "dreamsicle", "classic_car", "lab", "zero", "ice_cream", "rocket_van", "hover_van",
	"race_car", "bassinet", "caterpillar", "minivan", "pillow_tower",
	"classic", "deep_field", "gloaming", "duskwood", "mosaic_moth", "racing", "blueprint", "gold_rush",
	"hq_grey", "hq_pinstripe", "hq_boardroom", "hq_gold_card", "hq_funny_money", "hq_velvet", "hq_penthouse", "hq_parachute",
	"hq_shareholder", "hq_offshore", "hq_ticker", "hq_bull", "hq_monocle", "hq_corner", "hq_buyout", "hq_baron", "hq_wrecker", "orbit",
	"party_hat", "hard_hat", "cone_hat", "crown", "drizzlet", "bonkle", "sprout", "rivet", "puffball", "soup_bowl",
	"wreck", "river", "mountains", "hearts", "meteors", "lava", "zombies", "money",
	"rats", "kraken", "vines", "shrooms", "lightning", "blackhole",
	"road_asphalt", "road_cobbles", "road_neon",
	"pkg_box", "pkg_hatbox", "pkg_crate", "pkg_capsule", "bld_classic", "bld_gingerbread", "bld_castle",
	"q_chute", "q_conveyor", "q_neon", "q_aquarium", "ui_classic", "ui_midnight", "ui_bubblegum", "ui_mint",
	"ui_hazard", "ui_lava", "ui_neon", "ui_starfield"]
## The garage's tabs, by what the cosmetics change. A tab stays locked (greyed) until something in it other
## than its free defaults is yours, so the late, buried kinds don't crowd a new player.
const TABS := [
	{"name": "Van & Road", "kinds": ["ride", "paint", "topper", "trail", "road"]},
	{"name": "Packages & Buildings", "kinds": ["package", "building"]},
	{"name": "Line & Controls", "kinds": ["queue", "controls"]},
]
const KIND_TITLES := {"ride": "Rides", "paint": "Paint jobs", "topper": "Toppers",
	"trail": "Trails  ·  what the road turns into behind you", "road": "Roads  ·  the street surface",
	"package": "Package shapes", "building": "Buildings  ·  every colour, rebuilt",
	"queue": "Package line  ·  what your packages wait in", "controls": "Controls  ·  button colours"}
const BANNERS := {"ride": "NEW RIDE!", "paint": "NEW PAINT JOB!", "topper": "NEW TOPPER!", "trail": "NEW TRAIL!",
	"road": "NEW ROAD!", "package": "NEW PACKAGES!", "building": "NEW BUILDINGS!", "queue": "NEW QUEUE!", "controls": "NEW CONTROLS!"}
## Rides that move (they're redrawn every frame in the garage).
const ANIMATED := ["sprout", "rivet", "puffball", "monster_truck", "rocket_van", "hover_van", "party_hat",
	"bassinet", "caterpillar", "pillow_tower", "shark", "eazy_van", "dreamsicle", "classic_car", "lab", "zero", "runner"]
## Rides that are everybody's from the start (Progress.owns): nothing to find.
const FREE := ["runner"]


## The rides that are somebody, not something, and what to call them ("Take her out for a spin"). Zero's is
## capitalised on purpose: Zero IS Him. Anything not here is "it".
const PRONOUN := {"zero": "Him", "ice_cream": "him", "shark": "him", "caterpillar": "her", "runner": "them"}


## "it" for a thing, "him"/"her" for a somebody (PRONOUN).
static func them(id: String) -> String:
	return PRONOUN.get(id, "it")


## How each ride sets off, for the words that say "drive" to the player: [the go button (picking a job),
## the D-pad's big button, going on after a checkpoint]. The plain van (and anything not here) drives.
const GO := {
	"": ["Drive!", "DRIVE BABY DRIVE", "Drive on!"],
	"monster_truck": ["Crush it!", "CRUSH BABY CRUSH", "Crush on!"],
	"scooter": ["Zip off!", "ZIP ZIP ZIP", "Zip on!"],
	"ice_cream": ["Roll out!", "SCOOP BABY SCOOP", "Roll on!"],
	"rocket_van": ["Blast off!", "BLAST BABY BLAST", "Blast on!"],
	"hover_van": ["Float off!", "HOVER BABY HOVER", "Float on!"],
	"race_car": ["Floor it!", "VROOM BABY VROOM", "Floor it!"],
	"bassinet": ["Rock it!", "ROCK-A-BYE BABY", "Rock on!"],
	"caterpillar": ["Crawl!", "MUNCH BABY MUNCH", "Crawl on!"],
	"minivan": ["Beep beep!", "BEEP BEEP BEEP", "Beep on!"],
	"pillow_tower": ["Hop in!", "HOP BABY HOP", "Hop on!"],
	"shark": ["Dive in!", "SWIM BABY SWIM", "Swim on!"],
	"eazy_van": ["Cruise!", "EASY BABY EASY", "Cruise on!"],
	"dreamsicle": ["Slide!", "DRIP BABY DRIP", "Slide on!"],
	"classic_car": ["Motor!", "MOTOR BABY MOTOR", "Motor on!"],
	"lab": ["Brew it!", "BREW BABY BREW", "Brew on!"],
	"zero": ["Zoom!", "ZOOMIES!", "Zoom on!"],
	"runner": ["Run!!", "RUN BABY RUN", "Run on!"],
}


## The ride's word for going (GO): which 0 the go button, 1 the D-pad's, 2 after a checkpoint.
static func go_word(ride: String, which: int) -> String:
	return GO.get(ride, GO[""])[which]


## What the button that puts a new trail on says: each in its own trail's words (the generic "Burn rubber
## with it" for one not here).
const TRAIL_CTA := {
	"wreck": "Tear it up",
	"river": "Make a splash",
	"mountains": "Move mountains",
	"hearts": "Spread the love",
	"meteors": "Make an impact",
	"lava": "Turn up the heat",
	"zombies": "Raise the dead",
	"money": "Make it rain",
	"rats": "Join the rat race",
	"kraken": "Release the kraken",
	"vines": "Let it grow",
	"shrooms": "Light up the night",
	"lightning": "Bring the thunder",
	"blackhole": "Swallow the road",
}


static func trail_cta(id: String) -> String:
	return TRAIL_CTA.get(id, "Burn rubber with it")


## What the button that puts a new ride to work says: "Take it for a spin", or "Take Him out for a spin".
static func spin_cta(id: String) -> String:
	return "Take %s out for a spin" % PRONOUN[id] if PRONOUN.has(id) else "Take it for a spin"


static func name_of(id: String) -> String:
	return ITEMS.get(id, {}).get("name", id)


static func kind_of(id: String) -> String:
	return ITEMS.get(id, {}).get("kind", "")


## Kinds that unlock with packages delivered (trails and the looks) rather than being found.
static func by_count(id: String) -> bool:
	return kind_of(id) == "trail" or Looks.is_look(kind_of(id))


## Trails (what the road turns into behind the van) and looks unlock with packages delivered
## (Progress.delivered): how many this one needs (-1: not that way; it's won, from a boss).
static func need_for(id: String) -> int:
	return int(ITEMS.get(id, {}).get("need", 0))


## A colour that stands for the item (for gift sparkles and garage tiles).
static func tint(id: String) -> Color:
	match id:
		"wreck": return Color("6b7484")
		"river": return Color("4d9be6")
		"mountains": return Color("9aa1ae")
		"hearts": return Color("ff4d8d")
		"meteors": return Color("ff8a2a")
		"lava": return Color("ff6a1a")
		"zombies": return Color("8fbf6a")
		"money": return Color("3fae5b")
		"rats": return Color("8d8a93")
		"kraken": return Color("9b4dca")
		"vines": return Color("4caf50")
		"shrooms": return Color("35e0c4")
		"lightning": return Color("6fd8ff")
		"blackhole": return Color("7b3fe4")
		"q_aquarium": return Color("3f9fe0")
		"ui_hazard": return Color("ffc93c")
		"ui_lava": return Color("ff7a3c")
		"ui_neon": return Color("ff4fd8")
		"ui_starfield": return Color("3b4a9a")
		"pkg_hatbox": return Color("ff8fb1")
		"pkg_crate": return Color("c98a4b")
		"pkg_capsule": return Color("7ad7ff")
		"bld_gingerbread": return Color("c98a4b")
		"bld_castle": return Color("bdb9c9")
		"q_conveyor": return Color("ffc53d")
		"q_neon": return Color("00e5ff")
		"road_cobbles": return Color("a39a8c")
		"road_neon": return Color("ff4fd8")
		"ui_midnight": return Color("2b2d42")
		"ui_bubblegum": return Color("ff8fc8")
		"ui_mint": return Color("5fd3a8")
		"drizzlet": return Color(0.5, 0.78, 0.98)
		"bonkle": return Color(0.98, 0.66, 0.46)
		"sprout": return Color(0.5, 0.9, 0.74)
		"rivet": return Color(0.75, 0.78, 0.86)
		"puffball": return Color(1.0, 0.8, 0.9)
		"soup_bowl": return Color(0.66, 0.29, 0.28)
		"party_hat": return Color("ff5fa2")
		"hard_hat": return Color("ffc93c")
		"crown": return Color("ffcf4d")
		"cone_hat": return Color("ff8a3d")
	return ITEMS.get(id, {}).get("body", Palette.ACCENT)


static func body_color(paint: String) -> Color:
	return ITEMS.get(paint, ITEMS["classic"]).get("body", Palette.VAN_BODY)


static func cab_color(paint: String) -> Color:
	return ITEMS.get(paint, ITEMS["classic"]).get("cab", Palette.VAN_CAB)


## Pattern on the body rect `r` (the cargo part, behind the cab).
static func draw_pattern(ci: CanvasItem, paint: String, r: Rect2) -> void:
	var p: String = ITEMS.get(paint, {}).get("pattern", "")
	var s := r.size.y
	# The fleet liveries' marks: white, or dark on a light body.
	var ink := Color(0.12, 0.12, 0.16) if body_color(paint).get_luminance() > 0.75 else Color.WHITE
	match p:
		"stars":
			var pts := [Vector2(0.12, 0.2), Vector2(0.35, 0.72), Vector2(0.55, 0.3), Vector2(0.8, 0.78), Vector2(0.88, 0.18), Vector2(0.25, 0.48)]
			for i in pts.size():
				var c: Vector2 = r.position + pts[i] * r.size
				if i % 2 == 0:
					Icons.star(ci, c, s * 0.09, Color("ffe9a8"))
				else:
					ci.draw_circle(c, s * 0.03, Color(1, 1, 1, 0.8))
		"dusk":
			ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.55), Vector2(r.size.x, r.size.y * 0.3)), Color("ffd27a", 0.75))
			ci.draw_circle(r.position + Vector2(r.size.x * 0.3, r.size.y * 0.5), s * 0.16, Color("fff1b8"))
		"leaves":
			for i in 4:
				var c := r.position + Vector2(r.size.x * (0.15 + i * 0.22), r.size.y * (0.3 if i % 2 == 0 else 0.7))
				ci.draw_colored_polygon(_ellipse(c, s * 0.12, s * 0.06, 0.7 if i % 2 == 0 else -0.7), Color("2f5e5a", 0.6))
		"mosaic":
			var cols := [Color("ff8fb1"), Color("8fd3ff"), Color("ffd166"), Color("a78bfa")]
			var n := 4
			for gx in n:
				for gy in 2:
					var cell := Rect2(r.position + Vector2(gx * r.size.x / n, gy * r.size.y / 2.0), Vector2(r.size.x / n, r.size.y / 2.0)).grow(-s * 0.05)
					DrawUtil.rrect(ci, cell, Color(cols[(gx + gy * 3) % cols.size()], 0.7), s * 0.06)
		"grid":
			# Blueprint lines.
			var n := 5
			for k in range(1, n):
				var x := r.position.x + r.size.x * k / n
				ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(1, 1, 1, 0.45), s * 0.03)
			for k in range(1, 3):
				var y := r.position.y + r.size.y * k / 3.0
				ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(1, 1, 1, 0.45), s * 0.03)
			ci.draw_arc(r.get_center(), s * 0.22, 0, TAU, 20, Color(1, 1, 1, 0.7), s * 0.04, true)
		"sparkle":
			# A shine across it and a few glints.
			ci.draw_colored_polygon(PackedVector2Array([r.position + Vector2(r.size.x * 0.2, 0), r.position + Vector2(r.size.x * 0.38, 0),
				r.position + Vector2(r.size.x * 0.22, r.size.y), r.position + Vector2(r.size.x * 0.04, r.size.y)]), Color(1, 1, 1, 0.35))
			for g in [Vector2(0.6, 0.3), Vector2(0.82, 0.7), Vector2(0.45, 0.75)]:
				Icons.star(ci, r.position + g * r.size, s * 0.09, Color(1, 1, 1, 0.9))
		"pinstripe":
			# A suit's pinstripes.
			var n := 9
			for k in range(1, n):
				var x := r.position.x + r.size.x * k / n
				ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(ink, 0.38), s * 0.025)
		"monogram":
			# Hoardly Inc.'s crest: a gold ring with an H in it.
			_crest(ci, r.get_center(), s * 0.26)
		"cash":
			# Dollar signs, scattered.
			var f := UiTheme.font()
			var px := int(s * 0.34)
			for g in [Vector2(0.18, 0.32), Vector2(0.5, 0.7), Vector2(0.8, 0.3)]:
				var at: Vector2 = r.position + g * r.size
				ci.draw_string(f, at + Vector2(-px * 0.3, px * 0.35), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(ink, 0.6))
		"argyle":
			# Diamonds in a row, with a thin cross-hatch.
			var n := 4
			for k in n:
				var c := r.position + Vector2(r.size.x * (k + 0.5) / n, r.size.y * 0.5)
				var hw := r.size.x / n * 0.42
				var hh := r.size.y * 0.36
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -hh), c + Vector2(hw, 0), c + Vector2(0, hh), c + Vector2(-hw, 0)]),
						Color(ink, 0.22 if k % 2 == 0 else 0.1))
		"chart":
			# A stock chart, going up (for him).
			var pts := PackedVector2Array()
			for k in 7:
				var x := r.position.x + r.size.x * (0.08 + k * 0.14)
				var up := k / 6.0
				var y := r.end.y - r.size.y * (0.22 + 0.55 * up) + (s * 0.08 if k % 2 == 1 else 0.0)
				pts.append(Vector2(x, y))
			ci.draw_polyline(pts, Color(ink, 0.75), s * 0.05, true)
			var tip: Vector2 = pts[pts.size() - 1]
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(s * 0.08, -s * 0.06), tip + Vector2(-s * 0.06, -s * 0.07), tip + Vector2(0, s * 0.06)]),
					Color(ink, 0.75))
		"baron":
			# His own: pinstripes and his crest.
			for k in range(1, 9):
				var x := r.position.x + r.size.x * k / 9.0
				ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color("d4a72c", 0.35), s * 0.025)
			_crest(ci, r.get_center(), s * 0.28)
		"hazard":
			# Black-and-yellow hazard stripes, slanted, down the side; a little amber beacon.
			var n := 7
			for k in n:
				var x0 := r.position.x + r.size.x * k / n
				var x1 := x0 + r.size.x / n * 0.5
				var sl := r.size.y * 0.35
				var poly := PackedVector2Array([Vector2(maxf(x0, r.position.x), r.position.y), Vector2(minf(x1, r.end.x), r.position.y),
					Vector2(clampf(x1 - sl, r.position.x, r.end.x), r.end.y), Vector2(clampf(x0 - sl, r.position.x, r.end.x), r.end.y)])
				if Geometry2D.triangulate_polygon(poly).size() > 0:
					ci.draw_colored_polygon(poly, Color("2b2320", 0.85))
			ci.draw_circle(r.position + Vector2(r.size.x * 0.82, r.size.y * 0.5), s * 0.12, Color("ff8a2a"))
			ci.draw_circle(r.position + Vector2(r.size.x * 0.82, r.size.y * 0.5), s * 0.06, Color("ffe28a"))
		"orbit":
			# A ringed planet (its ring edge-on) and stars.
			for g in [Vector2(0.1, 0.2), Vector2(0.9, 0.78), Vector2(0.72, 0.16), Vector2(0.2, 0.82)]:
				ci.draw_circle(r.position + g * r.size, s * 0.025, Color(1, 1, 1, 0.85))
			var pc := r.position + Vector2(r.size.x * 0.45, r.size.y * 0.5)
			ci.draw_circle(pc, s * 0.2, Color("ff9a5c"))
			ci.draw_circle(pc + Vector2(-s * 0.05, -s * 0.05), s * 0.09, Color("ffc08a"))
			ci.draw_line(pc + Vector2(-s * 0.36, s * 0.1), pc + Vector2(s * 0.36, -s * 0.1), Color("e9edf5", 0.9), s * 0.05, true)
			Icons.star(ci, r.position + Vector2(r.size.x * 0.82, r.size.y * 0.42), s * 0.08, Color("ffe9a8"))
		"stripes":
			for sy in [-0.12, 0.12]:
				ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y * (0.5 + sy) - s * 0.05), Vector2(r.size.x, s * 0.1)), Color.WHITE)


## Hoardly Inc.'s crest: a gold ring with an H.
static func _crest(ci: CanvasItem, c: Vector2, rad: float) -> void:
	ci.draw_circle(c, rad, Color("d4a72c"))
	ci.draw_circle(c, rad * 0.78, Color("2a1f3d", 0.85))
	var w := rad * 0.42
	var h := rad * 0.5
	var col := Color("f5d76e")
	ci.draw_line(c + Vector2(-w, -h), c + Vector2(-w, h), col, rad * 0.18)
	ci.draw_line(c + Vector2(w, -h), c + Vector2(w, h), col, rad * 0.18)
	ci.draw_line(c + Vector2(-w, 0), c + Vector2(w, 0), col, rad * 0.16)


static func _ellipse(c: Vector2, rx: float, ry: float, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


## Topper on the cab roof, centred on `c`, `s` = the van's width.
static func draw_topper(ci: CanvasItem, id: String, c: Vector2, s: float, t := 0.0) -> void:
	var u := s * 0.3
	match id:
		"drizzlet":
			var col := Color(0.5, 0.78, 0.98)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.5, -0.55) * u, c + Vector2(-1.35, 0) * u, c + Vector2(-0.5, 0.55) * u]), col)
			ci.draw_circle(c, u * 0.82, col)
			ci.draw_circle(c + Vector2(0.15, -0.22) * u, u * 0.18, Color.WHITE)
			ci.draw_circle(c + Vector2(0.15, 0.22) * u, u * 0.18, Color.WHITE)
			ci.draw_circle(c + Vector2(0.2, -0.22) * u, u * 0.09, Color(0.05, 0.04, 0.12))
			ci.draw_circle(c + Vector2(0.2, 0.22) * u, u * 0.09, Color(0.05, 0.04, 0.12))
		"bonkle":
			var col := Color(0.98, 0.66, 0.46)
			for sy in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(0, sy * 0.62) * u, u * 0.5, col)
				ci.draw_circle(c + Vector2(0, sy * 0.62) * u, u * 0.26, col.lightened(0.35))
		"sprout":
			var leaf := Color(0.5, 0.9, 0.74)
			var orbit := PackedVector2Array()
			for k in 25:
				var a := t * 1.5 + TAU * 0.85 * k / 24.0
				orbit.append(c + Vector2(cos(a) * u * 1.1, sin(a) * u * 0.5))
			ci.draw_polyline(orbit, Color(0.74, 0.62, 0.94), u * 0.16, true)
			for sy in [-1.0, 1.0]:
				ci.draw_colored_polygon(_ellipse(c + Vector2(0, sy * u * 0.5), u * 0.55, u * 0.26, sy * 0.9), leaf)
			Icons.star(ci, c, u * (0.55 + 0.08 * sin(t * 5.0)), Color(1.0, 0.9, 0.6), t)
		"rivet":
			DrawUtil.rrect(ci, Rect2(c - Vector2(0.7, 0.7) * u, Vector2(1.4, 1.4) * u), Color(0.75, 0.78, 0.86), u * 0.35)
			ci.draw_circle(c + Vector2(0.25, -0.32) * u, u * 0.2, Color(0.3, 0.95, 0.85))
			ci.draw_circle(c + Vector2(0.25, 0.32) * u, u * 0.2, Color(0.3, 0.95, 0.85))
			ci.draw_line(c + Vector2(-0.4, 0) * u, c + Vector2(-1.2, 0) * u, Color(0.5, 0.52, 0.6), u * 0.14, true)
			ci.draw_circle(c + Vector2(-1.25, 0) * u, u * 0.24, Color(1.0, 0.82, 0.3) if fmod(t, 1.0) < 0.6 else Color(1.0, 0.5, 0.4))
		"puffball":
			var col := Color(1.0, 0.86, 0.93)
			for k in 6:
				var a := TAU * k / 6.0 + t * 0.4
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * u * 0.55, u * 0.5, col)
			ci.draw_circle(c, u * 0.62, Color(1.0, 0.94, 0.97))
		"party_hat":
			# A striped cone seen from above (a pinwheel of stripes) with a pom-pom.
			var cols := [Color("ff5fa2"), Color("ffd84d"), Color("5fc8ff")]
			for k in 6:
				var a0 := TAU * k / 6.0 + t * 0.6
				var pts := PackedVector2Array([c])
				for j in 5:
					var a := a0 + TAU / 6.0 * j / 4.0
					pts.append(c + Vector2(cos(a), sin(a)) * u * 0.95)
				ci.draw_colored_polygon(pts, cols[k % 3])
			ci.draw_arc(c, u * 0.95, 0, TAU, 28, Color(1, 1, 1, 0.7), u * 0.08, true)
			ci.draw_circle(c, u * 0.26, Color.WHITE)
		"hard_hat":
			# A yellow hard hat: dome, brim, ridge.
			ci.draw_circle(c, u * 1.0, Color("e0a92a"))
			ci.draw_circle(c, u * 0.78, Color("ffc93c"))
			ci.draw_line(c + Vector2(-u * 0.7, 0), c + Vector2(u * 0.7, 0), Color("e0a92a"), u * 0.16, true)
			ci.draw_circle(c + Vector2(u * 0.2, -u * 0.25), u * 0.12, Color(1, 1, 1, 0.55))
		"cone_hat":
			# A traffic cone from above: orange rings and a white band round its tip.
			ci.draw_circle(c, u * 1.0, Color("e0702a"))
			ci.draw_circle(c, u * 0.8, Color("ff8a3d"))
			ci.draw_circle(c, u * 0.55, Color.WHITE)
			ci.draw_circle(c, u * 0.38, Color("ff8a3d"))
			ci.draw_circle(c + Vector2(u * 0.1, -u * 0.1), u * 0.12, Color(1, 1, 1, 0.6))
		"crown":
			# A gold crown: a ring of points round a red jewel.
			var pts := PackedVector2Array()
			for k in 10:
				var a := TAU * k / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * u * (1.0 if k % 2 == 0 else 0.68))
			ci.draw_colored_polygon(pts, Color("ffcf4d"))
			ci.draw_circle(c, u * 0.5, Color("e8a92a"))
			ci.draw_circle(c, u * 0.24, Color("e8473c"))
			for k in 5:
				var a := TAU * k / 5.0
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * u * 0.9, u * 0.1, Color.WHITE)
		"soup_bowl":
			ci.draw_circle(c, u * 0.95, Color(0.8, 0.76, 0.7))
			ci.draw_circle(c, u * 0.72, Color(0.45, 0.2, 0.32))
			ci.draw_arc(c, u * 0.95, 0, TAU, 24, Color(0.27, 0.36, 0.6), u * 0.12, true)
			DrawUtil.rrect(ci, Rect2(c + Vector2(0.55, -0.22) * u, Vector2(0.5, 0.44) * u), Color(0.66, 0.29, 0.28), u * 0.1)
			ci.draw_circle(c + Vector2(-0.2, -0.2) * u, u * 0.12, Color(0.82, 0.76, 0.56))


## A whole vehicle in place of the van, facing +x, `L` long and `W` wide (the van's own size). Returns where
## the topper goes. `cargo` is the top package's colour (or null for an empty bed). `paint` recolours it
## (and puts the paint's pattern on its sides); Classic Cream leaves its own colours. `win` is seconds into
## its win celebration (RideWins), or -1; `up` is screen-up in its own space (for the pillow tower).
## `base`: the transform the caller has set on `ci` with draw_set_transform, if any (a ride that turns
## its own parts, like the pillow tower, has to draw within it).
static func draw_ride(ci: CanvasItem, id: String, L: float, W: float, cargo: Variant, t := 0.0, paint := "classic", win := -1.0, up := Vector2.UP, base := Transform2D.IDENTITY) -> Vector2:
	if id in ["race_car", "bassinet", "caterpillar", "minivan", "pillow_tower", "shark", "eazy_van", "dreamsicle", "classic_car", "lab", "zero", "runner"]:
		return FriendRides.draw(ci, id, L, W, cargo, t, paint, win, up, base)
	match id:
		"monster_truck":
			return _monster_truck(ci, L, W, cargo, t, paint)
		"scooter":
			return _scooter(ci, L, W, cargo, t, paint)
		"ice_cream":
			return _ice_cream(ci, L, W, cargo, t, paint)
		"rocket_van":
			return _rocket_van(ci, L, W, cargo, t, paint)
		"hover_van":
			return _hover_van(ci, L, W, cargo, t, paint)
	return Vector2.ZERO


static func _custom(paint: String) -> bool:
	return paint != "" and paint != "classic" and ITEMS.has(paint)


## A ride's body and trim colours: its own, or the paint's.
static func _ride_cols(id: String, paint: String) -> Array:
	if _custom(paint):
		return [body_color(paint), cab_color(paint)]
	return [ITEMS[id]["body"], ITEMS[id]["cab"]]


static func _cargo(ci: CanvasItem, at: Vector2, s: float, cargo: Variant) -> void:
	if cargo is Color:
		DrawUtil.package(ci, at, s, cargo, false)


static func _wheels(ci: CanvasItem, L: float, W: float, xs: Array, ln: float, wid: float) -> void:
	for sx in xs:
		for sy in [-1.0, 1.0]:
			DrawUtil.rrect(ci, Rect2(Vector2(L * sx - ln / 2.0, sy * W * 0.5 - wid / 2.0), Vector2(ln, wid)), Palette.WHEEL, wid * 0.4)


## Zippy Scooter: a moped with a delivery box on the back and its rider's helmet (the topper goes there).
static func _scooter(ci: CanvasItem, L: float, W: float, cargo: Variant, t: float, paint: String) -> Vector2:
	var cols := _ride_cols("scooter", paint)
	var body: Color = cols[0]
	var trim: Color = cols[1]
	DrawUtil.rrect(ci, Rect2(-L * 0.52, -W * 0.36, L * 1.04, W * 0.8), Color(0, 0, 0, 0.16), W * 0.3)
	# Two wheels in line.
	for x in [-0.3, 0.36]:
		DrawUtil.rrect(ci, Rect2(Vector2(L * x - L * 0.11, -W * 0.09), Vector2(L * 0.22, W * 0.18)), Palette.WHEEL, W * 0.08)
	# Body, footboard and front shield.
	DrawUtil.rrect(ci, Rect2(-L * 0.2, -W * 0.2, L * 0.56, W * 0.4), body, W * 0.18)
	if _custom(paint):
		draw_pattern(ci, paint, Rect2(-L * 0.18, -W * 0.18, L * 0.5, W * 0.36))
	DrawUtil.rrect(ci, Rect2(L * 0.3, -W * 0.24, L * 0.12, W * 0.48), body.darkened(0.12), W * 0.1)
	# Handlebars and headlight.
	ci.draw_line(Vector2(L * 0.33, -W * 0.4), Vector2(L * 0.33, W * 0.4), trim, W * 0.07, true)
	for sy in [-1.0, 1.0]:
		ci.draw_circle(Vector2(L * 0.33, sy * W * 0.4), W * 0.06, trim)
	ci.draw_circle(Vector2(L * 0.45, 0), W * 0.07, Color("ffe28a"))
	# The delivery box, lid off, with the package in it.
	var bx := Rect2(-L * 0.52, -W * 0.33, L * 0.36, W * 0.66)
	DrawUtil.rrect(ci, bx, trim, W * 0.1)
	DrawUtil.rrect(ci, bx.grow(-W * 0.05), trim.lightened(0.15), W * 0.07)
	_cargo(ci, bx.get_center(), W * 0.42, cargo)
	# The rider's helmet.
	ci.draw_circle(Vector2(L * 0.08, 0), W * 0.2, trim)
	ci.draw_circle(Vector2(L * 0.11, -W * 0.05), W * 0.06, Color(1, 1, 1, 0.5))
	return Vector2(L * 0.08, 0)


## Mr. Frosty: an ice cream truck with candy stripes, a serving hatch (the package waits in it) and a big
## two-scoop cone on the roof.
static func _ice_cream(ci: CanvasItem, L: float, W: float, cargo: Variant, t: float, paint: String) -> Vector2:
	var cols := _ride_cols("ice_cream", paint)
	var body: Color = cols[0]
	var trim: Color = cols[1]
	DrawUtil.rrect(ci, Rect2(-L / 2 - 4, -W / 2 - 2, L + 8, W + 12), Color(0, 0, 0, 0.2), W * 0.3)
	_wheels(ci, L, W, [-0.28, 0.28], L * 0.2, W * 0.18)
	DrawUtil.rrect(ci, Rect2(-L / 2, -W / 2, L, W), body, W * 0.24)
	var side := Rect2(-L / 2 + W * 0.08, -W / 2 + W * 0.06, L * 0.66, W * 0.88)
	if _custom(paint):
		draw_pattern(ci, paint, side)
	else:
		# Candy stripes.
		var n := 7
		for k in n:
			if k % 2 == 0:
				ci.draw_rect(Rect2(side.position + Vector2(side.size.x * k / n, 0), Vector2(side.size.x / n, side.size.y)), Color(trim, 0.45))
	var cab := L * 0.28
	DrawUtil.rrect(ci, Rect2(L / 2 - cab, -W / 2, cab, W), trim, W * 0.24)
	DrawUtil.rrect(ci, Rect2(L / 2 - cab + W * 0.06, -W * 0.34, cab * 0.42, W * 0.68), Palette.VAN_GLASS, W * 0.1)
	# The hatch with the package, then the cone (scoops from above, a cherry on top).
	_cargo(ci, Vector2(-L * 0.3, 0), W * 0.5, cargo)
	var cc := Vector2(-L * 0.02, 0)
	ci.draw_circle(cc, W * 0.27, Color("e3b072"))
	ci.draw_circle(cc + Vector2(-W * 0.06, 0), W * 0.21, Color("ffb3cf"))
	ci.draw_circle(cc + Vector2(W * 0.06, 0), W * 0.18, Color("fff6e0"))
	ci.draw_circle(cc + Vector2(W * 0.08, -W * 0.02), W * 0.06, Color("e8473c"))
	return Vector2(L / 2 - cab * 0.62, 0)


## Rocket Van: sleek, with tail fins and twin jets that roar behind it.
static func _rocket_van(ci: CanvasItem, L: float, W: float, cargo: Variant, t: float, paint: String) -> Vector2:
	var cols := _ride_cols("rocket_van", paint)
	var body: Color = cols[0]
	var trim: Color = cols[1]
	# Jet flames behind.
	for sy in [-0.22, 0.22]:
		AnimeFire.draw_flame(ci, Vector2(-L * 0.56, W * sy), W * 0.3, L * (0.32 + 0.06 * sin(t * 23.0 + sy * 9.0)), t, 5.0 + sy * 10.0, AnimeFire.palette(4), Vector2(-1, 0))
	DrawUtil.rrect(ci, Rect2(-L / 2 - 4, -W / 2 - 2, L + 8, W + 12), Color(0, 0, 0, 0.2), W * 0.32)
	_wheels(ci, L, W, [-0.24, 0.3], L * 0.17, W * 0.16)
	# Fins.
	for sy in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-L * 0.5, sy * W * 0.62), Vector2(-L * 0.22, sy * W * 0.44), Vector2(-L * 0.46, sy * W * 0.36)]), trim)
	DrawUtil.rrect(ci, Rect2(-L / 2, -W / 2, L * 1.02, W), body, W * 0.4)
	if _custom(paint):
		draw_pattern(ci, paint, Rect2(-L / 2 + W * 0.12, -W / 2 + W * 0.1, L * 0.62, W * 0.8))
	else:
		# A racing flash down the middle.
		ci.draw_rect(Rect2(-L * 0.46, -W * 0.06, L * 0.7, W * 0.12), Color(trim, 0.8))
	# Nozzles.
	for sy in [-0.22, 0.22]:
		DrawUtil.rrect(ci, Rect2(Vector2(-L * 0.56, W * sy - W * 0.11), Vector2(L * 0.1, W * 0.22)), Color("55565f"), W * 0.06)
	# Pointed nose and bubble cockpit.
	ci.draw_colored_polygon(PackedVector2Array([Vector2(L * 0.42, -W * 0.42), Vector2(L * 0.62, 0), Vector2(L * 0.42, W * 0.42)]), trim)
	DrawUtil.rrect(ci, Rect2(L * 0.14, -W * 0.3, L * 0.26, W * 0.6), Palette.VAN_GLASS, W * 0.28)
	_cargo(ci, Vector2(-L * 0.16, 0), W * 0.56, cargo)
	return Vector2(L * 0.26, 0)


## Hover Van: no wheels, four glowing lift pads and a soft shadow well below it (it floats, gently bobbing).
static func _hover_van(ci: CanvasItem, L: float, W: float, cargo: Variant, t: float, paint: String) -> Vector2:
	var cols := _ride_cols("hover_van", paint)
	var body: Color = cols[0]
	var trim: Color = cols[1]
	var bob := sin(t * 3.0) * W * 0.04
	DrawUtil.rrect(ci, Rect2(-L * 0.46, -W * 0.36 + W * 0.3, L * 0.92, W * 0.84), Color(0, 0, 0, 0.13), W * 0.4)
	var o := Vector2(0, bob - W * 0.04)
	var glow := 0.55 + 0.25 * sin(t * 6.0)
	for sx in [-0.3, 0.3]:
		for sy in [-1.0, 1.0]:
			var pc := o + Vector2(L * sx, sy * W * 0.46)
			ci.draw_circle(pc, W * 0.2, Color("6ff3ff", 0.25 * glow))
			ci.draw_circle(pc, W * 0.13, Color("6ff3ff", 0.6 * glow))
			ci.draw_circle(pc, W * 0.07, Color.WHITE)
	DrawUtil.rrect(ci, Rect2(o + Vector2(-L / 2, -W / 2), Vector2(L, W)), body, W * 0.45)
	if _custom(paint):
		draw_pattern(ci, paint, Rect2(o + Vector2(-L / 2 + W * 0.14, -W / 2 + W * 0.12), Vector2(L * 0.62, W * 0.76)))
	# A glowing seam all round and a domed cockpit.
	ci.draw_arc(o + Vector2(-L * 0.1, 0), W * 0.62, -0.9, 0.9, 16, Color(trim, 0.6), W * 0.05, true)
	DrawUtil.rrect(ci, Rect2(o + Vector2(L * 0.1, -W * 0.36), Vector2(L * 0.36, W * 0.72)), trim, W * 0.34)
	DrawUtil.rrect(ci, Rect2(o + Vector2(L * 0.2, -W * 0.27), Vector2(L * 0.22, W * 0.54)), Palette.VAN_GLASS, W * 0.26)
	_cargo(ci, o + Vector2(-L * 0.18, 0), W * 0.58, cargo)
	return o + Vector2(L * 0.24, 0)


static func _monster_truck(ci: CanvasItem, L: float, W: float, cargo: Variant, t: float, paint := "classic") -> Vector2:
	var cols := _ride_cols("monster_truck", paint)
	var red: Color = cols[0]
	var black: Color = cols[1]
	var gold := Color("ffc53d")
	var tire := Color("1b1b20")
	var bob := sin(t * 9.0) * W * 0.015
	# Big shadow, then four huge tyres sticking out past the body, with chunky treads and gold hubs.
	DrawUtil.rrect(ci, Rect2(-L * 0.6, -W * 0.82, L * 1.2, W * 1.74), Color(0, 0, 0, 0.18), W * 0.4)
	for sx in [-0.32, 0.32]:
		for sy in [-1.0, 1.0]:
			var c := Vector2(L * sx, sy * W * 0.56)
			var r := Rect2(c - Vector2(L * 0.19, W * 0.25), Vector2(L * 0.38, W * 0.5))
			DrawUtil.rrect(ci, r, tire, W * 0.14)
			for k in 6:
				var x := r.position.x + r.size.x * (k + 0.5) / 6.0
				ci.draw_line(Vector2(x, r.position.y + W * 0.03), Vector2(x, r.end.y - W * 0.03), Color("3a3a44"), W * 0.05)
			ci.draw_circle(c, W * 0.1, gold)
			ci.draw_circle(c, W * 0.045, black)
	# Axles and suspension.
	for sx in [-0.32, 0.32]:
		DrawUtil.rrect(ci, Rect2(Vector2(L * sx - W * 0.05, -W * 0.5), Vector2(W * 0.1, W)), Color("55565f"), W * 0.04)
	# Body, raised (a little bob), the open bed behind and the cab in front.
	var o := Vector2(0, bob)
	DrawUtil.rrect(ci, Rect2(o + Vector2(-L * 0.46, -W * 0.4), Vector2(L * 0.92, W * 0.8)), red.darkened(0.25), W * 0.2)
	DrawUtil.rrect(ci, Rect2(o + Vector2(-L * 0.45, -W * 0.38), Vector2(L * 0.9, W * 0.76)), red, W * 0.2)
	# Painted: the paint's pattern down the body. Its own colours: gold flame licks down both sides.
	if _custom(paint):
		draw_pattern(ci, paint, Rect2(o + Vector2(-L * 0.43, -W * 0.36), Vector2(L * 0.86, W * 0.72)))
	for sy in ([] if _custom(paint) else [-1.0, 1.0]):
		var pts := PackedVector2Array()
		pts.append(o + Vector2(L * 0.3, sy * W * 0.36))
		for k in 5:
			var x := L * (0.2 - k * 0.12)
			pts.append(o + Vector2(x, sy * W * (0.18 if k % 2 == 0 else 0.3)))
		pts.append(o + Vector2(-L * 0.36, sy * W * 0.36))
		ci.draw_colored_polygon(pts, gold)
	# Bed: dark floor, roll bar, the cargo.
	var bed := Rect2(o + Vector2(-L * 0.42, -W * 0.27), Vector2(L * 0.44, W * 0.54))
	DrawUtil.rrect(ci, bed, black.lightened(0.08), W * 0.08)
	ci.draw_line(o + Vector2(L * 0.0, -W * 0.36), o + Vector2(L * 0.0, W * 0.36), Color("c9ccd6"), W * 0.08, true)
	var cargo_c := bed.get_center()
	if cargo is Color:
		DrawUtil.package(ci, cargo_c, W * 0.46, cargo, false)
	# Cab with windscreen, and a white bear paw on the bonnet (Kuma's).
	DrawUtil.rrect(ci, Rect2(o + Vector2(L * 0.04, -W * 0.34), Vector2(L * 0.26, W * 0.68)), black, W * 0.16)
	DrawUtil.rrect(ci, Rect2(o + Vector2(L * 0.2, -W * 0.27), Vector2(L * 0.08, W * 0.54)), Palette.VAN_GLASS, W * 0.06)
	var paw := o + Vector2(L * 0.385, 0)
	ci.draw_circle(paw + Vector2(-W * 0.02, 0), W * 0.085, Color.WHITE)
	for k in 4:
		var a := -1.1 + k * 0.73
		ci.draw_circle(paw + Vector2(cos(a), sin(a)) * W * 0.13 + Vector2(W * 0.02, 0), W * 0.035, Color.WHITE)
	# Roof lights.
	for sy in [-1.0, 1.0]:
		ci.draw_circle(o + Vector2(L * 0.08, sy * W * 0.24), W * 0.05, Color("ffe28a"))
	return o + Vector2(L * 0.12, 0)
