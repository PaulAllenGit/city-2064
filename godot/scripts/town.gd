## The city as data, and the rules that make it grow. Nothing here draws: main.gd and builder.gd show what this says.
##
## The district is N x N tiles. Every piece sits on one or more tiles. Roads that link back to the edge of the district
## (the highway in) carry people: a home or a workplace only works when a road beside it links to the edge.
## Each tick (one second): people move into linked homes with room, find jobs at linked workplaces, and pay; happy,
## full homes and busy workplaces grow a level. There is no losing: money only goes up or gets spent.
class_name Town
extends RefCounted

const N := 16

## What you can build. cost in credits; w x d tiles; per level: cap (homes: people; work: jobs) and height.
const PIECES := {
	"road": {"name": "Road", "cost": 10, "w": 1, "d": 1},
	"home": {"name": "Home", "cost": 60, "w": 1, "d": 1, "cap": [4, 10, 20, 36], "h": [2.6, 5.0, 8.4, 13.0]},
	"work": {"name": "Work", "cost": 100, "w": 1, "d": 1, "cap": [6, 14, 26, 44], "h": [3.4, 6.4, 10.5, 16.5]},
	"park": {"name": "Park", "cost": 150, "w": 2, "d": 2},
}
const MAX_LEVEL := 4
## Happiness a home needs to grow from level 1, 2, 3.
const GROW_HAPPY := [50, 70, 90]
const GROW_TIME := 8 ## seconds full and happy before a home grows; workplaces need the same busy
const PARK_REACH := 3 ## tiles from a home's edge to a park's edge for the park to count
const WORK_REACH := 5
## Population milestones and their names.
const MILESTONES := [[0, "Outpost"], [50, "Village"], [200, "Town"], [1000, "City"], [5000, "Megacity"]]

var tiles: PackedInt32Array ## N*N: -1 empty, else the id of the piece on it
var things := {} ## id -> Thing
var next_id := 1
var money := 400.0
var clock := 0.0 ## seconds played, for the day and night
var people := 0
var jobs := 0
var employed := 0
var income := 0.0 ## credits a second, last tick
var milestone := 0 ## index into MILESTONES reached so far

signal moved_in(t: Thing, n: int)
signal grew(t: Thing)
signal milestone_reached(i: int)


class Thing:
	var id: int
	var kind: String
	var x: int
	var z: int
	var w := 1
	var d := 1
	var level := 1
	var old := false ## one of the buildings that was here first
	var linked := false
	var people := 0 ## homes: people living here; workplaces: people working here
	var happy := 0
	var grow := 0.0
	var mask := 0 ## roads: which sides join another road (1 north, 2 east, 4 south, 8 west)
	var why := "" ## what it is waiting for, in a few words; empty when all is well

	func cap() -> int:
		var p: Dictionary = Town.PIECES[kind]
		return p.cap[level - 1] if p.has("cap") else 0


func _init() -> void:
	tiles = PackedInt32Array()
	tiles.resize(N * N)
	tiles.fill(-1)


## The starting district: a road in from the south edge to the middle, an old workshop and a block of old flats.
func start() -> void:
	for z in range(9, N):
		place("road", 7, z, true)
	var w := place("work", 8, 12, true)
	w.old = true
	var h := place("home", 6, 11, true)
	h.old = true
	tick()


func at(x: int, z: int) -> int:
	if x < 0 or z < 0 or x >= N or z >= N:
		return -2
	return tiles[z * N + x]


func fits(kind: String, x: int, z: int) -> bool:
	var p: Dictionary = PIECES[kind]
	for i in p.w:
		for j in p.d:
			if at(x + i, z + j) != -1:
				return false
	return true


## For a piece bigger than one tile, the spot covering (x, z) that fits, trying (x, z) as each corner; or null.
func spot_for(kind: String, x: int, z: int) -> Variant:
	var p: Dictionary = PIECES[kind]
	for j in p.d:
		for i in p.w:
			if fits(kind, x - i, z - j):
				return Vector2i(x - i, z - j)
	return null


func place(kind: String, x: int, z: int, free := false) -> Thing:
	var p: Dictionary = PIECES[kind]
	if not fits(kind, x, z) or (not free and money < p.cost):
		return null
	if not free:
		money -= p.cost
	var t := Thing.new()
	t.id = next_id
	next_id += 1
	t.kind = kind
	t.x = x
	t.z = z
	t.w = p.w
	t.d = p.d
	things[t.id] = t
	for i in t.w:
		for j in t.d:
			tiles[(z + j) * N + x + i] = t.id
	_masks()
	return t


## Takes a piece away and gives half its cost back. Returns what was removed, or null.
func remove(x: int, z: int) -> Thing:
	var id := at(x, z)
	if id < 0:
		return null
	var t: Thing = things[id]
	for i in t.w:
		for j in t.d:
			tiles[(t.z + j) * N + t.x + i] = -1
	things.erase(id)
	money += PIECES[t.kind].cost / 2.0
	_masks()
	return t


func _masks() -> void:
	for t in things.values():
		if t.kind != "road":
			continue
		var m := 0
		for k in 4:
			var o: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][k]
			var id := at(t.x + o.x, t.z + o.y)
			if id >= 0 and things[id].kind == "road":
				m |= 1 << k
			elif id == -2 and _edge_road(t):
				m |= 1 << k # a road at the edge runs on out to the highway
		t.mask = m


func _edge_road(t: Thing) -> bool:
	return t.x == 0 or t.z == 0 or t.x == N - 1 or t.z == N - 1


## Which roads link to the edge of the district.
func _linked_roads() -> Dictionary:
	var seen := {}
	var todo: Array = []
	for t in things.values():
		if t.kind == "road" and _edge_road(t):
			seen[t.id] = true
			todo.append(t)
	while not todo.is_empty():
		var t: Thing = todo.pop_back()
		for o in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var id := at(t.x + o.x, t.z + o.y)
			if id >= 0 and not seen.has(id) and things[id].kind == "road":
				seen[id] = true
				todo.append(things[id])
	return seen


## Tiles apart between two pieces' edges (0 when touching or overlapping).
static func gap(a: Thing, b: Thing) -> int:
	var dx := maxi(0, maxi(a.x - (b.x + b.w), b.x - (a.x + a.w)))
	var dz := maxi(0, maxi(a.z - (b.z + b.d), b.z - (a.z + a.d)))
	return maxi(dx, dz)


## Works out which pieces link to the highway, without anything else changing (after building or removing).
func links() -> void:
	var roads := _linked_roads()
	for t in things.values():
		_link(t, roads)


func _link(t: Thing, roads: Dictionary) -> void:
	if t.kind == "road":
		t.linked = roads.has(t.id)
	elif t.kind == "home" or t.kind == "work":
		t.linked = false
		for i in range(-1, t.w + 1):
			for j in range(-1, t.d + 1):
				if (i == -1 or i == t.w) == (j == -1 or j == t.d):
					continue # corners and the piece itself
				var id := at(t.x + i, t.z + j)
				if id >= 0 and roads.has(id):
					t.linked = true


## One second of city life.
func tick() -> void:
	var roads := _linked_roads()
	var homes: Array = []
	var works: Array = []
	var parks: Array = []
	for t in things.values():
		_link(t, roads)
		match t.kind:
			"park":
				parks.append(t)
			"home":
				homes.append(t)
			"work":
				works.append(t)
	# jobs on offer
	jobs = 0
	for w in works:
		if w.linked:
			jobs += w.cap()
	# happiness, then people moving in or out
	people = 0
	for h in homes:
		var happy := 40
		var why := ""
		if parks.any(func(p): return gap(h, p) <= PARK_REACH):
			happy += 30
		else:
			why = "a park nearby"
		if works.any(func(w): return w.linked and gap(h, w) <= WORK_REACH):
			happy += 20
		elif why == "":
			why = "work nearby"
		h.happy = happy
		if not h.linked:
			h.why = "a road to the highway"
			if h.people > 0:
				h.people -= 1
		else:
			h.why = why
			if h.people < h.cap() and happy >= 30:
				var n := mini(h.cap() - h.people, 1 + h.level / 2)
				h.people += n
				moved_in.emit(h, n)
		people += h.people
	employed = mini(people, jobs)
	# share the workers out over the workplaces, in order
	var left := employed
	for w in works:
		w.people = mini(w.cap(), left) if w.linked else 0
		left -= w.people
		w.why = "" if w.linked else "a road to the highway"
		if w.linked and w.people < w.cap():
			w.why = "more people living nearby"
	# growing
	for t in homes + works:
		var ready: bool = t.linked and t.level < MAX_LEVEL and t.people >= t.cap()
		if t.kind == "home":
			ready = ready and t.happy >= GROW_HAPPY[t.level - 1]
		t.grow = t.grow + 1.0 if ready else 0.0
		if t.grow >= GROW_TIME:
			t.grow = 0.0
			t.level += 1
			grew.emit(t)
	income = employed * 0.4 + people * 0.1
	money += income
	while milestone + 1 < MILESTONES.size() and people >= MILESTONES[milestone + 1][0]:
		milestone += 1
		milestone_reached.emit(milestone)


func milestone_name() -> String:
	return MILESTONES[milestone][1]


## Progress to the next milestone, 0 to 1 (1 at the last).
func milestone_progress() -> float:
	if milestone + 1 >= MILESTONES.size():
		return 1.0
	var a: int = MILESTONES[milestone][0]
	var b: int = MILESTONES[milestone + 1][0]
	return clampf(float(people - a) / (b - a), 0, 1)


func happiness() -> int:
	var n := 0
	var s := 0
	for t in things.values():
		if t.kind == "home" and t.people > 0:
			s += t.happy * t.people
			n += t.people
	return s / n if n > 0 else 0


# ---------- saving ----------
func to_dict() -> Dictionary:
	var list: Array = []
	for t in things.values():
		list.append({"id": t.id, "k": t.kind, "x": t.x, "z": t.z, "l": t.level, "o": t.old, "p": t.people, "g": t.grow})
	return {"v": 1, "money": money, "clock": clock, "next": next_id, "ms": milestone, "things": list}


func from_dict(d: Dictionary) -> bool:
	if int(d.get("v", 0)) != 1 or not d.get("things") is Array:
		return false
	for e in d.things:
		if not e is Dictionary or not PIECES.has(e.get("k", "")):
			continue
		var t := place(e.k, int(e.x), int(e.z), true)
		if t == null:
			continue
		things.erase(t.id)
		t.id = int(e.id)
		things[t.id] = t
		for i in t.w:
			for j in t.d:
				tiles[(t.z + j) * N + t.x + i] = t.id
		t.level = clampi(int(e.get("l", 1)), 1, MAX_LEVEL)
		t.old = bool(e.get("o", false))
		t.people = int(e.get("p", 0))
		t.grow = float(e.get("g", 0))
	money = float(d.get("money", 400))
	clock = float(d.get("clock", 0))
	next_id = maxi(int(d.get("next", 1)), next_id)
	for id in things:
		next_id = maxi(next_id, id + 1)
	milestone = int(d.get("ms", 0))
	_masks()
	return true
