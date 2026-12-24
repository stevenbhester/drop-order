class_name LevelData
extends RefCounted
## Parsed description of one level. Pure data: no rendering, no rules.
## The text encoding is documented in levels/README.md.

enum Cell { BLOCK, ROAD, HOUSE, SHOP }

const COLOR_CODES := {
	"r": "red", "b": "blue", "g": "green", "y": "yellow", "p": "purple", "o": "orange",
}
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const ARROWS := {"^": Vector2i(0, -1), ">": Vector2i(1, 0), "v": Vector2i(0, 1), "<": Vector2i(-1, 0)}

var number := 0
var title := ""
var flavor := ""                 # what kind of puzzle the level engine made it (tools only; sent with ratings)
var hint := ""
var width := 0
var height := 0
var cells: Array = []            # Cell per index (y * width + x)
var houses: Array = []           # [{ "pos": Vector2i, "color": String, "order": int }]
var shops: Array = []            # parcel shops: [{ "pos": Vector2i, "color": String, "count": int }] (count > 1: a warehouse)
var start := Vector2i.ZERO
var stack: Array = []            # colour names; first = bottom, last = top
var no_revisit := false
var return_depot := false        # must finish parked back on the start tile
var exit := Vector2i(-1, -1)      # a part of a mega route: must finish on this edge tile (token E)
var exit_way := Vector2i.ZERO     # which way that exit leads (from the route's layout; else from its edge)
var oneway := {}                 # road Vector2i -> Vector2i: the only direction it may be left (never entered against)
var bridges := {}                # road Vector2i -> true: crossable once per axis, straight through
var gates := {}                  # road Vector2i -> colour: enterable only with that colour on top
var hubs := {}                   # road Vector2i -> true: swaps the top two packages
var ice := {}                    # road Vector2i -> true: no turning on it (leave the way you came in)
var works := {}                  # road Vector2i -> int: roadworks, closed until that many deliveries are made
var flips := {}                  # road Vector2i -> true: a tipper (token %): the whole load is turned upside down
var limits := {}                 # road Vector2i -> int: a weigh bridge (token mN): crossable with N packages aboard or fewer
var armor := 0                   # tire armor (jobs after 100, "armor": 1): how many times the van may bash over torn-up road
var rubble := {}                 # road Vector2i -> true: torn up before the van got there (token x): only a bash crosses it
var rings := {}                  # road Vector2i -> true: a roundabout (token "()"): it never tears up, however often it's driven
var fragile := false             # some package here is fragile ("red!"): while it's on top, the van loads nothing
var adjacent_houses := {}        # road Vector2i -> Array[int] of house indices
var adjacent_shops := {}         # road Vector2i -> Array[int] of shop indices
var house_roads: Array = []      # per house: Array[Vector2i] of touching road tiles
var shop_roads: Array = []       # per shop: Array[Vector2i] of touching road tiles
var lockers: Array = []          # parking lockers (token L): [{ "pos": Vector2i }]. Hold one package till you pass again
var adjacent_lockers := {}       # road Vector2i -> Array[int] of locker indices
var locker_roads: Array = []     # per locker: Array[Vector2i] of touching road tiles
var fp := 0                      # fingerprint(): the puzzle's identity, to spot redesigns
var gift := Vector2i(-1, -1)     # a road tile with a cosmetic on it (optional; not part of the rules)
var gift_item := ""              # Cosmetics id, "key" (a key that opens a locked side road) or "headlights" (the van's first, level 2)
var preview := false             # a sneak-peek level (harder than the release would have yet)
var challenge := false           # a spike: much harder than its neighbours (an intro, a badge, a big win)
var spice := 0                   # dailies: how hard today's is, 1 (mild) to 4 (a brain melter; every daily is 3 or 4 now); 0 = not said
var errors: Array = []
## The most a level may start with aboard, and the most its winning route may ever carry (the truck's
## comfortable size; bigger levels get their packages from warehouses along the way).
const MAX_LOAD := 12


## The level's puzzle, as a number: changes when its map, load or rules change (not its name, hint, present
## or key). Progress keeps the one each level was beaten on, so the map can show when a level you've beaten
## has been redesigned since.
static func fingerprint(d: Dictionary) -> int:
	var c: Dictionary = d.duplicate(true)
	for k in ["title", "hint", "gift", "challenge", "preview", "flavor"]:
		c.erase(k)
	# Spacing inside map rows doesn't count (reformatting the file mustn't look like a redesign).
	if c.get("map") is Array:
		var rows := []
		for row in c["map"]:
			rows.append(" ".join(str(row).split(" ", false)))
		c["map"] = rows
	return hash(JSON.stringify(c, "", true))


## A package's colour without its fragile mark ("red!" -> "red").
static func base(c: String) -> String:
	return c.trim_suffix("!")


## Is this package fragile ("red!")? While a fragile package is on top, nothing can be loaded on it: pickups
## the van passes stay shut, and a parking locker won't hand its package back (it will take the fragile one).
static func is_fragile(c: String) -> bool:
	return c.ends_with("!")


## Does a package of colour `pkg` go to a house wanting `want`? The same colour (fragile or not).
static func fits(pkg: String, want: String) -> bool:
	return pkg != "" and base(pkg) == want


static func from_dict(d: Dictionary, num: int) -> LevelData:
	var L := LevelData.new()
	L.number = num
	L.fp = fingerprint(d)
	L.title = str(d.get("title", ""))
	L.flavor = str(d.get("flavor", ""))
	L.hint = str(d.get("hint", ""))
	L.no_revisit = bool(d.get("no_revisit", true))
	L.return_depot = bool(d.get("return", false))
	L.preview = bool(d.get("preview", false))
	L.challenge = bool(d.get("challenge", false))
	L.spice = int(d.get("spice", 0))
	L.armor = maxi(0, int(d.get("armor", 0)))
	var ew = d.get("exit_dir", null)
	if ew is Array and ew.size() == 2:
		L.exit_way = Vector2i(int(ew[0]), int(ew[1]))
	var g = d.get("gift", null)
	if g is Dictionary and g.get("at", null) is Array and g["at"].size() == 2:
		L.gift = Vector2i(int(g["at"][0]), int(g["at"][1]))
		L.gift_item = str(g.get("item", ""))
	var rows: Array = d.get("map", [])
	L.height = rows.size()
	var starts := 0
	for y in rows.size():
		var toks: PackedStringArray = str(rows[y]).split(" ", false)
		if y == 0:
			L.width = toks.size()
			L.cells.resize(L.width * L.height)
		elif toks.size() != L.width:
			L.errors.append("row %d has %d cells, expected %d" % [y, toks.size(), L.width])
		for x in L.width:
			var t: String = toks[x] if x < toks.size() else "."
			L._parse_token(t, Vector2i(x, y))
			if t == "S":
				starts += 1
	if starts != 1:
		L.errors.append("expected exactly one S, found %d" % starts)

	for c in d.get("stack", []):
		var s := str(c)
		var frag := s.ends_with("!")
		s = s.trim_suffix("!")
		L.stack.append(str(COLOR_CODES.get(s, s)) + ("!" if frag else ""))
		L.fragile = L.fragile or frag

	L._index_neighbours()
	L._validate()
	if L.gift_item != "":
		if L.gift_item != "key" and L.gift_item != "headlights" and not Cosmetics.ITEMS.has(L.gift_item):
			L.errors.append("gift: unknown item '%s'" % L.gift_item)
		elif not L.is_road(L.gift) or L.gift == L.start:
			L.errors.append("gift must be on a road tile other than S")
	return L


func _parse_token(t: String, p: Vector2i) -> void:
	var i := p.y * width + p.x
	cells[i] = Cell.ROAD
	match t:
		".":
			cells[i] = Cell.BLOCK
		"#":
			pass
		"S":
			start = p
		"E":
			exit = p
		"+":
			bridges[p] = true
		"@":
			hubs[p] = true
		"~":
			ice[p] = true
		"%":
			flips[p] = true
		"x":
			rubble[p] = true
		"()":
			rings[p] = true
		"^", ">", "v", "<":
			oneway[p] = ARROWS[t]
		"L":
			# A parking locker: drive past it empty and it keeps your top package; drive past again
			# (another road beside it) and you get it back, on top.
			cells[i] = Cell.HOUSE
			lockers.append({"pos": p})
		_:
			var code := t.substr(0, 1)
			if code == "=" and t.length() == 2 and COLOR_CODES.has(t.substr(1)):
				gates[p] = COLOR_CODES[t.substr(1)]
			elif code == "c" and t.length() > 1 and t.substr(1).is_valid_int():
				# Roadworks: closed until this many deliveries have been made.
				works[p] = maxi(1, t.substr(1).to_int())
			elif code == "m" and t.length() > 1 and t.substr(1).is_valid_int():
				# A weigh bridge: crossable with this many packages aboard, or fewer.
				limits[p] = maxi(0, t.substr(1).to_int())
			elif t.length() == 2 and t[1] == "!" and code == code.to_upper() and COLOR_CODES.has(code.to_lower()):
				# A pickup holding one fragile package.
				cells[i] = Cell.SHOP
				shops.append({"pos": p, "color": COLOR_CODES[code.to_lower()] + "!", "count": 1})
				fragile = true
			elif code == "w" and (t.length() == 1 or t.substr(1).is_valid_int()):
				# A parcel locker: takes whatever package is on top (wN: that many).
				cells[i] = Cell.HOUSE
				var lorder := 1
				if t.length() > 1:
					lorder = maxi(1, t.substr(1).to_int())
				houses.append({"pos": p, "color": "any", "order": lorder})
			elif COLOR_CODES.has(code):
				cells[i] = Cell.HOUSE
				var order := 1
				if t.length() > 1:
					order = maxi(1, t.substr(1).to_int())
				houses.append({"pos": p, "color": COLOR_CODES[code], "order": order})
			elif COLOR_CODES.has(code.to_lower()) and code == code.to_upper() and (t.length() == 1 or t.substr(1).is_valid_int()):
				# A parcel shop; with a number, a warehouse holding that many parcels.
				cells[i] = Cell.SHOP
				var count := 1
				if t.length() > 1:
					count = maxi(1, t.substr(1).to_int())
				shops.append({"pos": p, "color": COLOR_CODES[code.to_lower()], "count": count})
			else:
				cells[i] = Cell.BLOCK
				errors.append("unknown token '%s' at %d,%d" % [t, p.x, p.y])


func _index_neighbours() -> void:
	for hi in houses.size():
		house_roads.append(_touching(houses[hi].pos, adjacent_houses, hi))
	for si in shops.size():
		shop_roads.append(_touching(shops[si].pos, adjacent_shops, si))
	for li in lockers.size():
		locker_roads.append(_touching(lockers[li].pos, adjacent_lockers, li))


func _touching(p: Vector2i, index: Dictionary, id: int) -> Array:
	var out := []
	for dir in DIRS:
		var rp := p + dir
		if is_road(rp):
			out.append(rp)
			if not index.has(rp):
				index[rp] = []
			index[rp].append(id)
	return out


func _validate() -> void:
	for hi in houses.size():
		_check_building("house", houses[hi].pos, house_roads[hi])
	for si in shops.size():
		_check_building("shop", shops[si].pos, shop_roads[si])
	for li in lockers.size():
		_check_building("locker", lockers[li].pos, locker_roads[li])
	# Two houses of one colour beside the same road: which one gets the package would come down to a
	# hidden tie-break, so no job is built that way (a playtester planned around the wrong house).
	for rp in adjacent_houses:
		var cols := {}
		for hi in adjacent_houses[rp]:
			var c: String = houses[hi].color
			if c == "any":
				continue
			if cols.has(c):
				errors.append("road at %s is beside two %s houses (which one gets the package would be a guess)" % [rp, c])
				break
			cols[c] = true
		# Nor a pickup beside a house of its own colour: the parcel would come aboard and go straight
		# out again in one stop, which reads as a muddle.
		for si in adjacent_shops.get(rp, []):
			if cols.has(base(shops[si].color)):
				errors.append("road at %s is beside a %s pickup and a %s house" % [rp, shops[si].color, base(shops[si].color)])
				break
	for rp in adjacent_lockers:
		if adjacent_lockers[rp].size() > 1:
			errors.append("road at %s is beside two parking lockers (tapping one must be clear)" % rp)
	for b in bridges:
		for dir in DIRS:
			if not is_road(b + dir):
				errors.append("bridge at %s needs road on all four sides" % b)
				break
	if has_exit():
		if exit.x != 0 and exit.y != 0 and exit.x != width - 1 and exit.y != height - 1:
			errors.append("the exit (E) must be on the map's edge")
		if return_depot:
			errors.append("a job can't have both an exit and a return to the depot")
	for r in rings:
		for dir in DIRS:
			if rings.has(r + dir):
				errors.append("roundabouts at %s and %s touch (the van could circle for ever)" % [r, r + dir])
				break
	for w in works:
		if w == start:
			errors.append("roadworks can't be on the start tile")
	if bridges.has(start) or oneway.has(start) or gates.has(start) or hubs.has(start) or ice.has(start) \
			or flips.has(start) or limits.has(start) or rubble.has(start) or rings.has(start):
		errors.append("the start tile must be plain road")
	if adjacent_houses.has(start) or adjacent_shops.has(start) or adjacent_lockers.has(start):
		errors.append("a house/shop touches the start tile (the van only acts on tiles it drives onto)")

	# House orders must match the packages that exist (van stack + shop parcels) exactly.
	# (Parking lockers keep nothing for good, so they don't count.)
	# Old-style lockers ("any", the OG levels) take whatever's left over: every colour must have enough, and the totals must match.
	var need := {}
	var any := 0
	for h in houses:
		if h.color == "any":
			any += h.order
		else:
			need[h.color] = need.get(h.color, 0) + h.order
	var have := {}
	for c in stack:
		have[base(c)] = have.get(base(c), 0) + 1
	for s in shops:
		have[base(s.color)] = have.get(base(s.color), 0) + s.count
	var spare := 0
	var ok := true
	for c in have:
		if have[c] < need.get(c, 0):
			ok = false
		spare += have[c] - need.get(c, 0)
	for c in need:
		if not have.has(c):
			ok = false
	if not ok or spare != any:
		errors.append("house orders %s (+%d any) don't match packages (stack + shops) %s" % [need, any, have])
	if stack.size() > MAX_LOAD:
		errors.append("starts with %d packages aboard; the most is %d (use warehouses for more)" % [stack.size(), MAX_LOAD])


func _check_building(kind: String, p: Vector2i, roads: Array) -> void:
	if roads.is_empty():
		errors.append("%s at %s touches no road" % [kind, p])
	for rp in roads:
		if bridges.has(rp) or hubs.has(rp) or flips.has(rp) or rings.has(rp):
			errors.append("%s at %s touches a bridge/hub/tipper/roundabout" % [kind, p])


## The same puzzle laid on its side: a quarter turn clockwise (the top row becomes the right-hand column).
## Sideways play uses it for boards taller than they're wide (Game._lay_flat), so the board fills a wide
## screen; everything on it is still drawn upright. Nothing about the puzzle changes: houses, pickups and
## lockers keep their order (the rules go by it when two stand by one road), and the rules only ever ask
## what's next to what. `turn` says it's been done; local() and canon() go between this level's tiles and
## the level as it's written (what's saved and sent is always as written).
var turn := 0

func turned() -> LevelData:
	var L := LevelData.new()
	assert(turn == 0, "a level is only ever turned once")
	L.turn = 1
	for k in ["number", "title", "flavor", "hint", "no_revisit", "return_depot", "armor", "fragile", "fp", "gift_item",
			"preview", "challenge", "spice"]:
		L.set(k, get(k))
	L.stack = stack.duplicate()
	L.errors = errors.duplicate()
	L.width = height
	L.height = width
	var h := height
	var at := func(p: Vector2i) -> Vector2i: return Vector2i(h - 1 - p.y, p.x)
	var way := func(d: Vector2i) -> Vector2i: return Vector2i(-d.y, d.x)
	L.cells.resize(L.width * L.height)
	for y in height:
		for x in width:
			var q: Vector2i = at.call(Vector2i(x, y))
			L.cells[q.y * L.width + q.x] = cells[y * width + x]
	for e in houses:
		var c: Dictionary = e.duplicate()
		c["pos"] = at.call(e.pos)
		L.houses.append(c)
	for e in shops:
		var c: Dictionary = e.duplicate()
		c["pos"] = at.call(e.pos)
		L.shops.append(c)
	for e in lockers:
		var c: Dictionary = e.duplicate()
		c["pos"] = at.call(e.pos)
		L.lockers.append(c)
	L.start = at.call(start)
	if has_exit():
		L.exit = at.call(exit)
		L.exit_way = way.call(exit_dir())
	if gift != Vector2i(-1, -1):
		L.gift = at.call(gift)
	for p in oneway:
		L.oneway[at.call(p)] = way.call(oneway[p])
	for name in ["bridges", "gates", "hubs", "ice", "works", "flips", "limits", "rubble", "rings"]:
		var from: Dictionary = get(name)
		var to: Dictionary = L.get(name)
		for p in from:
			to[at.call(p)] = from[p]
	L._index_neighbours()
	return L


## A tile of the level as it's written, on this (maybe turned) level; and back. (One quarter turn is all
## there ever is: the as-written height is a turned level's width.)
func local(p: Vector2i) -> Vector2i:
	return Vector2i(width - 1 - p.y, p.x) if turn == 1 else p


func canon(p: Vector2i) -> Vector2i:
	return Vector2i(p.y, width - 1 - p.x) if turn == 1 else p


## How far round the board's been turned, as an angle (for a heading that was kept as written).
func turn_angle() -> float:
	return turn * PI / 2.0


func has_exit() -> bool:
	return exit != Vector2i(-1, -1)


## Which way the exit leads off the map.
func exit_dir() -> Vector2i:
	if exit_way != Vector2i.ZERO:
		return exit_way
	if exit.x == 0:
		return Vector2i(-1, 0)
	if exit.x == width - 1:
		return Vector2i(1, 0)
	if exit.y == 0:
		return Vector2i(0, -1)
	return Vector2i(0, 1)


func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height


func cell(p: Vector2i) -> int:
	return cells[p.y * width + p.x] if in_bounds(p) else Cell.BLOCK


func is_road(p: Vector2i) -> bool:
	return cell(p) == Cell.ROAD


func road_count() -> int:
	return cells.count(Cell.ROAD)


## Parcels waiting in shops and warehouses at the start.
func total_parcels() -> int:
	var n := 0
	for s in shops:
		n += s.count
	return n


func total_orders() -> int:
	var n := 0
	for h in houses:
		n += h.order
	return n
