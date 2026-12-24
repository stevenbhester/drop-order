class_name Version
extends RefCounted
## The game's version, shown as a badge on the title screen, and the patch notes the badge opens (newest
## first). Bump NUMBER and add a release to the top of NOTES with each TestFlight version; the build number
## lives in export_presets.cfg (tools/testflight.sh bumps it).

const NUMBER := "0.7b"
const NAME := "The Extra Mile"
## The iOS build number (export_presets.cfg's application/version), for bug reports. tools/testflight.sh
## keeps the two in step.
const BUILD := 41
## What changed in this build since the last one uploaded, for the "new build" card (UpdateCard, via
## tools/release_note.gd) and the "New in this build" card the title opens once after an update (PatchNotes
## with build_only, Main._offer_build_notes). Empty means the update card shows the version's top notes
## instead and the title shows nothing. Rewrite it for each build; clear it when NUMBER goes up.
## This build's own name, big on its card (PatchNotes, build_only), the way an early-access game names a drop.
const BUILD_NAME := "Slow Burn"
const BUILD_TAGLINE := "Streak fire, friends, and a notice board."

## What's in this build. A headline act is {art, tint, head, text}: `art` picks its little picture
## (PatchNotes.Art), `text` may **bold** a phrase. A plain line is a footnote under "Also".
## (tools/release_note.gd flattens the first three into the update card older builds show.)
## Keep these short and plain: what it is and where to find it, nothing more (Steven, 21 Dec 2026).
const BUILD_NOTES := [
	{"art": "fire", "tint": "ff7a3d", "head": "Streak fire",
		"text": "Your daily streak is a fire now. It grows as the streak does."},
	{"art": "friends", "tint": "4d8dff", "head": "Friends",
		"text": "Add friends by code on the daily screen. See their scores and replays."},
	{"art": "speed", "tint": "f2a100", "head": "Daily scoring",
		"text": "Every second faster scores more. New badges."},
	{"art": "sage", "tint": "a26bf5", "head": "Streak points",
		"text": "They work differently. Tap the ember on your score card."},
	{"art": "board", "tint": "c9853a", "head": "Notice board",
		"text": "After job 100, on the map. Leave a note for other players."},
	{"art": "adult", "tint": "e8503f", "head": "Over 18 switch",
		"text": "In Options. Off keeps notice boards clean."},
	{"art": "calendar", "tint": "38b6c4", "head": "14 new dailies",
		"text": "Through 31 January."},
	"Sideways: the board turns to fill the screen. Map, daily, garage, archive, friends and tending use the full width.",
	"Chute direction: Options, Controls.",
	"Fixed: 'Everyone' on the friends card froze the game.",
	"Fixed: 'Awaiting pickup' cut off with a side chute.",
]

const NOTES := [
	{"version": "0.7b", "name": "The Extra Mile", "notes": [
		"69 new jobs: 101 to 169, in six new zones past Death Valley. The Baron went to space. He's still calling.",
		"TIRE ARMOR! Finish job 100 and the town chips in: from job 101 on you can bash over torn-up road once a job. Your own tracks, or road somebody wrecked before you got there. It takes you across, not back. Sometimes it's the only way through. Sometimes it's bait.",
		"Torn-up road: the Baron's wrecking crews got there first. Only your one bash crosses it.",
		"Daily archive: missed a daily? Play it from the Archive on the daily screen. It won't count toward your streak.",
		"Kinder dailies: closing the game never costs a try, a bad day doesn't end your streak, and a Perfect earns a streak freeze for the day you miss. The day's clock is an odometer in the corner.",
		"Jobs 50, 100 and 150 throw a party. Then brag about it.",
		"New late-game rewards from the bosses and chests after job 110: six living trails, four animated button skins, a fish tank, and two paint jobs.",
		"Every zone dresses its own empty lots now, from cactus to kilns to rockets.",
		"Tipper: a ramp that turns your whole load upside down. The bottom package is next out.",
		"Weigh bridge: it only takes so many packages. Deliver first, or leave something behind.",
		"Fragile packages: while one's on top, nothing gets loaded on it. Pickups stay shut and lockers won't give back. Glassworks (jobs 134 to 144) is full of them.",
		"Roundabout: the one junction that never tears up. Drive through it again and again; the roads in still break.",
		"The win card's TIME is now the whole time the job was open, restarts and thinking included.",
		"Every job flavour has its own background track, and they blend on the beat as you move between jobs.",
		"Ghost path is on for everyone now: restart a job and your last try shows faintly on the road. (Options, Extras, to switch it off.)",
		"New ride for everyone: Jess & Thomas's Ideal Runner. Runs like nobody's watching, and gets a marathon medal for every job.",
		"31 new dailies (69 in all), harder than any before.",
		"Colorblind mode, redone: one big plain shape per colour, on packages, buildings, pickups and gates.",
		"Out of hints or calls? One tap on the button pours in a can of gas and uses what it bought. No more holding.",
	]},
	{"version": "0.7a", "name": "Park & Ride", "notes": [
		"Parking lockers! Stop beside a P and tap it to stash your top package. Swing back later and tap again to grab it. Jobs 55 to 83 are brand new to go with them.",
		"The title screen has a theme tune, and the little street is its rhythm section: every house is a note, the bridges and the gate are the percussion, and each package lands on the beat.",
		"Background music everywhere else: up before everyone, watching the sun come up on a big day. It builds a layer at a time and steps aside for ads and the Baron. (Music has its own switch in Options.)",
		"Every ride has its own swagger: Zoom! with Zero, Dive in! with the shark, Hop in! with Violet's Tower. Win, and the camera pushes in on the celebration.",
		"No more guessing who gets the package: two houses of one colour never share a stop, and neither do a pickup and a house of its colour. And the van pulls up to the curb, so every package lands right where it belongs.",
		"Awaiting pickup: packages still out there sit beside the chute, ×N per colour. Empty the van with some left and it flashes red at you.",
		"The daily got serious: a clock that runs across every try, a Rules button where Hint used to be, undos per try (gas can't buy more), a Stats button with a live chart, and a heads-up on your last three tries.",
		"All 38 dailies are new, and most have more than one way through. Find a way, then check your badges: Straight shot says whether you found the shortest. Mild isn't a freebie any more.",
		"The Baron learned some manners: he lets you read his parting shot, skips the grand entrance when you retry, and stops standing on your next package.",
		"Dead-end hints pin the last spot you could still win from, not the start of your whole drag. One Undo lands you there.",
		"Put on a new ride or paint job and you get a green Continue, straight back to the road. Changed your mind? Undo on its tile (or Wear it, if you said Maybe later).",
		"Trails get their own buttons: Move mountains, Make a splash, Raise the dead, Make it rain. The garage says where to find each thing in two short lines, with a progress bar.",
		"Night mode, properly: dark fog over locked zones, cream text on dark bubbles everywhere, and greyed-out buttons and paint names you can actually read.",
		"Finish card glow-up: no gas pump peeking through Replay, solid reward cards, and a new ride waits to be unwrapped before it shows off.",
		"Next to a full locker with every road gone? You're not stuck: tap the locker. A quick tap always uses it; hold to read what it is. Hints show a finger pressing it.",
		"Headlights on? Undo back past a park and your package stays parked.",
		"Stuck says more: \"Stuck! 2 packages left.\" or \"Can't reach the exit.\"",
		"Unlimited gas flips hints and calls together, never just one. The daily score card's X just closes it.",
		"Vibrations calm down when you reopen the game (one tester's phone buzzed nonstop). Play stats now note which notifications you picked.",
	]},
	{"version": "0.7", "name": "The Long Road", "notes": [
		"50 new jobs (41 to 90) across seven new zones, each with its own mix of mechanics.",
		"New on the road: ice (no turning on it), parcel lockers (they take whatever's on top) and roadworks (open after enough deliveries).",
		"The old Long Haul and Death Valley jobs are now the endgame, 91 to 100. Your progress on them moved with them.",
		"Speedrun mode! Three courses of quick puzzles against the clock. Opens after job 18.",
		"28 new daily puzzles, and each day says how spicy it is.",
		"More treasure chests, every ten jobs, and a new ride every few jobs.",
		"Somebody else's van has been seen on the map.",
		"Feedback / Bug report in Options: tell Steven what broke, with a screenshot if you like.",
		"The game lets you know when a newer build is waiting in TestFlight.",
		"Hints and calls are free while you learn. After job 11 the Baron meters them: a few to carry from job to job, more from chests and wins, and gas for the rest.",
		"The way on to the next part is a road off the map, with a gate that opens once everything's delivered.",
	]},
	{"version": "0.6", "name": "Road Signs", "notes": [
		"Forgot what a symbol means? Tap it (or hold it) for a one-line reminder with a little picture.",
		"Pickups look nothing like houses now: a dark loading dock in a chunky dashed outline, big bouncing packages, and +N for how many they give.",
		"Pickups empty out and show a tick once collected (and fade while your planned route is going to take them).",
		"Package queue: Auto (the new default) puts it wherever gives the map the most room. You can still pin it left, right, top or bottom.",
		"Hints don't restart anything: at a dead end they tell you so (Retry to start over), and cost no star.",
		"Detours hand out power-ups once a day: spare gas tanks (used only when you run dry), or free hints or undos for a while.",
	]},
	{"version": "0.5", "name": "Side Roads", "notes": [
		"Mega routes: big deliveries in parts. Clear a part, drive into its exit and the map pans on to the next. Saved as you go. Twin Towns (2 parts) and The Big Map (4) each win a paint job.",
		"Package trail: the next three packages follow the van on little drones (Options, Package trail).",
		"Detours! Four detours branch off the road trip, each with a twist: a tiny tank, a melting clock, no brakes, thick fog.",
		"Beat a detour to win its ride: Zippy Scooter, Mr. Frosty, Rocket Van and Hover Van.",
		"Treasure chests at jobs 10, 20, 30, 40 and 50: gas, Dollaroos, and sometimes a hat (Party Hat, Hard Hat, Gold Crown).",
		"Paint jobs work on every ride now, Kuma's Monster Truck included.",
		"Colorblind mode (aka Paul mode): bold marks on every package, and a matching sign on every building and gate.",
		"The side chute reads like a puzzle game's next column: next on top, the rest below. Its boxes stand tall, so the board gets more room.",
		"Every colour is its own kind of place: a home, a lab, a factory, a tower, a barn and a diner.",
		"Much bigger ×N badges on buildings and warehouses.",
	]},
	{"version": "0.4", "name": "The Chute Update", "notes": [
		"Your load rides in a package chute now. Pick left, right, top or bottom in Options.",
		"Every colour is its own kind of package: gifts, biohazard, caution, mystery, organic and hot stuff.",
		"Deliveries drop out of the chute into the van, then fly to the house.",
		"Challenge jobs! Eight extra-spicy jobs get hazard tape on the map, a big intro, and 500 Dollaroos for crushing them.",
		"The start is a depot. A checkered flag in the chute means you finish back there.",
		"Depots show their stock bouncing inside. The houses next in line glow in their colour.",
		"The thinking bubble is off the map and off by default (Options, Route preview).",
		"This badge. Hi!",
	]},
	{"version": "0.3", "name": "Before that", "notes": [
		"Options: night mode, play sideways, sound and haptics sliders, and a left-hand D-pad.",
		"A bigger D-pad that clicks, sinks and buzzes like real buttons. Hint takes two taps there.",
		"Death Valley: five insane warehouse jobs (46 to 50). Big loads scroll.",
		"The road-trip map, daily puzzles with streaks, and the Garage (hi, Kuma's Monster Truck).",
		"The road tears up behind you, and the van brakes before it crashes.",
		"Gas, hints and (pretend) Dollaroos.",
	]},
]


## Is there a version the player hasn't opened the notes for yet?
static func unseen() -> bool:
	# (Nothing's new to someone who's only just arrived: no jobs done, no notes ever opened.)
	if Progress.seen_version == "" and Progress.completed.is_empty():
		return false
	return Progress.seen_version != NUMBER
