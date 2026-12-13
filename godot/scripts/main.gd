## City 2064: the first playable slice. One district of 16 x 16 tiles to look round and build on, with roads, homes,
## workplaces and parks; people moving in, money coming in, buildings growing, and day turning to night.
## See DESIGN.md in the repository for where this is heading.
##
## Command line (after --): --check runs a minute of city life with no screen and prints how it went;
## --fresh starts a new city without reading or writing the save; --time=H starts at hour H.
extends Node3D

const SAVE_PATH := "user://city.json"

var town: Town
var world: World
var builder: Builder
var rig: CameraRig
var hud: Hud
var sound: Sound
var tool := "look"
var _tick_left := 1.0
var _save_left := 10.0
var _sky_left := 0.0
var saving := true
var music := true


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--check" in args:
		_check()
		return
	saving = not "--fresh" in args
	world = World.new(self)
	world.build(Town.N * Builder.T / 2.0)
	builder = Builder.new(self, world)
	rig = CameraRig.new()
	add_child(rig)
	rig.limit = Town.N * Builder.T / 2.0 + 4
	rig.frame(Builder.centre(7, 11), 38.0) # over the road in and the old buildings
	hud = Hud.new(rig)
	add_child(hud)
	rig.blocked = hud.blocks
	rig.tapped.connect(_tap)
	hud.tool_chosen.connect(_choose)
	hud.music_toggled.connect(_music)
	hud.clock_tapped.connect(func(): town.clock += World.DAY_LENGTH / 4.0; _sky_left = 0.0; sound.tap())
	sound = Sound.new()
	add_child(sound)
	town = Town.new()
	var fresh := not _load()
	if fresh:
		town.start()
	for a in args:
		if a.begins_with("--time="):
			town.clock = (float(a.substr(7)) / 24.0 - 0.22) * World.DAY_LENGTH
	for t in town.things.values():
		builder.make(t, false)
	town.moved_in.connect(_moved_in)
	town.grew.connect(_grew)
	town.milestone_reached.connect(_milestone)
	world.set_time(town.clock)
	sound.set_switches(true, music)
	hud.music_btn.set_pressed_no_signal(music)
	hud.refresh(town, World.clock_text(town.clock))
	if fresh:
		hud.say("Tap Home, then an empty tile beside the road", Color("ffd0f0"))


func _process(dt: float) -> void:
	if town == null or world == null:
		return
	town.clock += dt
	_sky_left -= dt
	if _sky_left <= 0:
		_sky_left = 0.1
		world.set_time(town.clock)
	_tick_left -= dt
	if _tick_left <= 0:
		_tick_left += 1.0
		town.tick()
		for t in town.things.values():
			builder.update(t)
		hud.refresh(town, World.clock_text(town.clock))
	_save_left -= dt
	if _save_left <= 0:
		_save_left = 10.0
		_save()


func _choose(t: String) -> void:
	tool = t
	sound.click()
	hud.hide_card()
	match t:
		"road": hud.say("Tap tiles to lay road. Roads must reach the edge.", Hud.CYAN)
		"home": hud.say("Homes need a road beside them", Hud.PINK)
		"work": hud.say("Work gives people jobs, and you credits", Color("4fd8ff"))
		"park": hud.say("Parks make homes near them happier", Color("5fe08a"))
		"remove": hud.say("Tap something to take it away", Color("ff8090"))


func _tap(at: Vector2) -> void:
	var p: Variant = rig.ground_at(at)
	if p == null:
		return
	var tile := Builder.tile_at(p)
	if tile.x < 0:
		hud.hide_card()
		return
	match tool:
		"look":
			_look(tile)
		"remove":
			var t := town.remove(tile.x, tile.y)
			if t == null:
				sound.no()
				return
			builder.drop(t.id)
			_after_change()
			sound.remove()
		_:
			_build(tool, tile)


func _build(kind: String, tile: Vector2i) -> void:
	var p: Dictionary = Town.PIECES[kind]
	var spot: Variant = town.spot_for(kind, tile.x, tile.y)
	if spot == null:
		builder.refuse(tile.x, tile.y, 1, 1)
		sound.no()
		return
	if town.money < p.cost:
		hud.say("Not enough credits yet: %d needed" % p.cost, Hud.AMBER)
		sound.no()
		return
	var t := town.place(kind, spot.x, spot.y)
	builder.make(t)
	_after_change()
	hud.refresh(town, World.clock_text(town.clock))
	sound.build(0 if kind == "road" else (1 if kind == "park" else 2))
	if kind != "road" and kind != "park" and not t.linked:
		hud.say("It needs a road beside it, linked to the edge", Color("ff8090"))


## After building or removing: road markings and the red "!" marks catch up straight away.
func _after_change() -> void:
	town.links()
	town._masks()
	for t in town.things.values():
		builder.update(t)


func _look(tile: Vector2i) -> void:
	var id := town.at(tile.x, tile.y)
	if id < 0:
		hud.hide_card()
		return
	sound.tap()
	var t: Town.Thing = town.things[id]
	var name: String = Town.PIECES[t.kind].name
	var lines: Array = []
	match t.kind:
		"road":
			lines = ["Road", "Linked to the highway" if t.linked else "Not linked to the highway yet: join it to a road at the edge"]
		"park":
			lines = ["Park", "Homes within %d tiles are happier." % Town.PARK_REACH]
		"home":
			lines = ["%s%s · level %d" % ["Old " if t.old else "", name, t.level],
				"%d of %d people · %d%% happy" % [t.people, t.cap(), t.happy]]
		"work":
			lines = ["%s%s · level %d" % ["Old " if t.old else "", name, t.level],
				"%d of %d jobs filled" % [t.people, t.cap()]]
	if t.kind == "home" or t.kind == "work":
		if t.why != "":
			lines.append("Wants: " + t.why)
		elif t.level >= Town.MAX_LEVEL:
			lines.append("As big as it gets!")
		elif t.grow > 0:
			lines.append("Growing... %d%%" % int(100 * t.grow / Town.GROW_TIME))
		elif t.kind == "home":
			lines.append("Grows when full and %d%% happy" % Town.GROW_HAPPY[t.level - 1])
	hud.show_card("\n".join(lines))


func _moved_in(t: Town.Thing, n: int) -> void:
	builder.float_text(t, "+%d" % n, Color("ffd0f0"))


func _grew(t: Town.Thing) -> void:
	builder.update(t)
	builder.float_text(t, "Level %d!" % t.level, Color("ffe14a"))
	sound.play("win1", -6.0)


func _milestone(i: int) -> void:
	hud.say("You're a %s now!" % Town.MILESTONES[i][1], Color("ffe14a"))
	sound.play("win3")


func _music(on: bool) -> void:
	music = on
	sound.set_switches(true, on)
	_save()


# ---------- saving ----------
func _save() -> void:
	if not saving or town == null:
		return
	var d := town.to_dict()
	d["music"] = music
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func _load() -> bool:
	if not saving or not FileAccess.file_exists(SAVE_PATH):
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not d is Dictionary:
		return false
	music = bool(d.get("music", true))
	return town.from_dict(d)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_save()


# ---------- a check with no screen ----------
## Builds a small town by the rules, runs three minutes of city life and prints what happened.
func _check() -> void:
	var t := Town.new()
	t.start()
	t.money = 5000
	var grown := [0]
	t.grew.connect(func(_x): grown[0] += 1)
	for z in range(3, 9):
		t.place("road", 7, z)
	for z in range(4, 13):
		if t.at(6, z) == -1:
			t.place("home", 6, z)
		if t.at(8, z) == -1:
			t.place("work" if z % 3 == 0 else "home", 8, z)
	t.place("park", 4, 6)
	t.place("park", 9, 6)
	var lonely := t.place("home", 1, 1) # no road: should never fill
	t.links()
	for i in 180:
		t.tick()
	var d := t.to_dict()
	var t2 := Town.new()
	var ok := t2.from_dict(d)
	print("CHECK people=%d jobs=%d employed=%d money=%d income=%.1f happy=%d%% milestone=%s grown=%d lonely_people=%d lonely_linked=%s reload=%s things=%d/%d" % [
		t.people, t.jobs, t.employed, int(t.money), t.income, t.happiness(), t.milestone_name(), grown[0],
		lonely.people, lonely.linked, ok, t2.things.size(), t.things.size()])
	get_tree().quit(0 if t.people > 0 and lonely.people == 0 and not lonely.linked and ok and t2.things.size() == t.things.size() else 1)
