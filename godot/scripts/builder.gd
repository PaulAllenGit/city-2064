## Draws the pieces of the town: roads, homes, workplaces and parks, each as a small node tree under one Node3D,
## and the little things that float over them (a red "!" when a building has no road out, "+2" when people move in).
## Buildings use Sky Lanes' building shader: homes the framed look in warm colours, workplaces glass, the old
## buildings the original look.
class_name Builder
extends RefCounted

const T := 4.0 ## world units per tile

var root: Node3D
var world: World
var nodes := {} ## thing id -> {node, body, rim, mark, level}
var mat_home: ShaderMaterial
var mat_work: ShaderMaterial
var mat_old: ShaderMaterial
var road_mats := {} ## mask -> material
var box := BoxMesh.new()
var font: Font
var rng := RandomNumberGenerator.new()


func _init(parent: Node3D, w: World) -> void:
	root = parent
	world = w
	font = load("res://fonts/chakra-petch-latin-700-normal.woff2")
	var base: Shader = load("res://shaders/building.gdshader")
	mat_home = ShaderMaterial.new()
	mat_home.shader = base
	mat_home.set_shader_parameter("style", 3)
	mat_home.set_shader_parameter("lit", 1.5)
	mat_home.set_shader_parameter("wall_tint", Color(1.05, 0.92, 0.82))
	mat_work = ShaderMaterial.new()
	mat_work.shader = base
	mat_work.set_shader_parameter("style", 2)
	mat_work.set_shader_parameter("lit", 1.35)
	mat_work.set_shader_parameter("wall_tint", Color(0.8, 0.95, 1.15))
	mat_old = ShaderMaterial.new()
	mat_old.shader = base
	mat_old.set_shader_parameter("style", 0)
	mat_old.set_shader_parameter("lit", 1.2)
	for m in [mat_home, mat_work, mat_old]:
		w.mats.append(m)


static func centre(x: float, z: float, w := 1, d := 1) -> Vector3:
	return Vector3((x + w / 2.0 - Town.N / 2.0) * T, 0, (z + d / 2.0 - Town.N / 2.0) * T)


## The tile under a point on the ground, or (-1, -1) outside the district.
static func tile_at(p: Vector3) -> Vector2i:
	var x := floori(p.x / T + Town.N / 2.0)
	var z := floori(p.z / T + Town.N / 2.0)
	if x < 0 or z < 0 or x >= Town.N or z >= Town.N:
		return Vector2i(-1, -1)
	return Vector2i(x, z)


func _road_mat(mask: int) -> ShaderMaterial:
	if not road_mats.has(mask):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/road.gdshader")
		m.set_shader_parameter("mask", mask)
		m.set_shader_parameter("day", world.day)
		world.mats.append(m)
		road_mats[mask] = m
	return road_mats[mask]


static func unlit(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


static func std(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _add(parent: Node3D, m: Mesh, mat: Material, pos: Vector3, scale := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale
	parent.add_child(mi)
	return mi


## A thin glowing frame round a roof `a` wide, sitting on y = 0.
static func rim_mesh(a: float) -> Mesh:
	var h := a / 2 + 0.03
	var t := 0.1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in [[Vector3(2 * h, 0.1, t), Vector3(0, 0.05, h - t / 2)], [Vector3(2 * h, 0.1, t), Vector3(0, 0.05, -h + t / 2)],
			[Vector3(t, 0.1, 2 * h - 2 * t), Vector3(h - t / 2, 0.05, 0)], [Vector3(t, 0.1, 2 * h - 2 * t), Vector3(-h + t / 2, 0.05, 0)]]:
		var bm := BoxMesh.new()
		bm.size = b[0]
		var arr := bm.get_mesh_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in arr[Mesh.ARRAY_INDEX]:
			st.set_normal(n[i])
			st.add_vertex(v[i] + b[1])
	return st.commit()


# ---------- making and updating pieces ----------
func make(t: Town.Thing, pop := true) -> void:
	var n := Node3D.new()
	n.position = centre(t.x, t.z, t.w, t.d)
	root.add_child(n)
	var rec := {"node": n, "level": t.level}
	nodes[t.id] = rec
	match t.kind:
		"road":
			var q := PlaneMesh.new()
			q.size = Vector2(1, 1)
			rec.body = _add(n, q, _road_mat(t.mask), Vector3(0, 0.03, 0), Vector3(T, 1, T))
			rec.mask = t.mask
		"park":
			_park(n, t)
		"home", "work":
			_building(n, t, rec)
	if pop:
		n.scale = Vector3(0.3, 0.3, 0.3)
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	update(t)


func _width(t: Town.Thing) -> float:
	return (3.0 if t.kind == "home" else 3.3) - (0.2 if t.old else 0.0)


func _height(t: Town.Thing) -> float:
	return Town.PIECES[t.kind].h[t.level - 1]


func _building(n: Node3D, t: Town.Thing, rec: Dictionary) -> void:
	var w := _width(t)
	var h := _height(t)
	# a low plinth the size of the tile, so the building sits on its own lot
	_add(n, box, std(Color("1b1530"), 0.6, 0.3), Vector3(0, 0.08, 0), Vector3(T - 0.3, 0.16, T - 0.3))
	var mat := mat_old if t.old else (mat_home if t.kind == "home" else mat_work)
	rec.body = _add(n, box, mat, Vector3(0, h / 2, 0), Vector3(w, h, w))
	var col := Color("ff4fb8") if t.kind == "home" else Color("2de2ff")
	if t.old:
		col = Color("ff9a14")
	rec.rim_mat = unlit(col * 1.4)
	rec.rim = _add(n, rim_mesh(w), rec.rim_mat, Vector3(0, h, 0))
	rec.top = Node3D.new() # roof details that ride up with the roof
	rec.top.position.y = h
	n.add_child(rec.top)
	_roof(rec, t)
	var mark := Label3D.new()
	mark.text = "!"
	mark.font = font
	mark.font_size = 96
	mark.pixel_size = 0.012
	mark.modulate = Color("ff3355")
	mark.outline_size = 18
	mark.outline_modulate = Color(0, 0, 0, 0.8)
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.position.y = h + 1.6
	n.add_child(mark)
	rec.mark = mark


## Roof details by level: from level 3 a red light; at level 4 homes get a little roof garden, workplaces an antenna.
func _roof(rec: Dictionary, t: Town.Thing) -> void:
	for c in (rec.top as Node3D).get_children():
		c.queue_free()
	rec.rim.visible = t.level >= 2 or t.old
	if t.level >= 3:
		_add(rec.top, box, unlit(Color("ff3344") * 1.8), Vector3(0.9, 0.35, 0.9), Vector3(0.3, 0.5, 0.3))
	if t.level >= 4:
		if t.kind == "home":
			_add(rec.top, box, std(Color("2f8a5e"), 0.8), Vector3(-0.5, 0.25, -0.5), Vector3(1.4, 0.5, 1.4))
		else:
			_add(rec.top, box, unlit(Color("2de2ff") * 1.5), Vector3(0, 1.6, 0), Vector3(0.12, 3.2, 0.12))


func _park(n: Node3D, t: Town.Thing) -> void:
	rng.seed = t.x * 131 + t.z * 7 + 2064
	var size := Vector3(t.w * T - 0.3, 0.3, t.d * T - 0.3)
	_add(n, box, std(Color("1d4a3c"), 0.9), Vector3(0, 0.15, 0), size)
	# paths in a cross, a round pond in the middle, trees round about and four lamps
	_add(n, box, std(Color("2a2440"), 0.7), Vector3(0, 0.31, 0), Vector3(size.x, 0.02, 0.6))
	_add(n, box, std(Color("2a2440"), 0.7), Vector3(0, 0.31, 0), Vector3(0.6, 0.02, size.z))
	var pond := CylinderMesh.new()
	pond.top_radius = 1.3
	pond.bottom_radius = 1.3
	pond.height = 0.05
	var pm := std(Color("1a3a6a"), 0.05, 0.6)
	pm.emission_enabled = true
	pm.emission = Color("2de2ff") * 0.25
	_add(n, pond, pm, Vector3(0, 0.33, 0))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.75
	cone.height = 1.7
	cone.radial_segments = 8
	var leaf := std(Color("2f8a5e"), 0.8)
	var bark := std(Color("3b2a26"), 0.9)
	for i in 14:
		var p := Vector3(rng.randf_range(-size.x / 2 + 0.6, size.x / 2 - 0.6), 0.3, rng.randf_range(-size.z / 2 + 0.6, size.z / 2 - 0.6))
		if absf(p.x) < 0.7 or absf(p.z) < 0.7 or p.length() < 1.8:
			continue # off the paths and the pond
		var k := rng.randf_range(0.8, 1.3)
		_add(n, box, bark, p + Vector3(0, 0.3, 0), Vector3(0.16, 0.6, 0.16))
		_add(n, cone, leaf, p + Vector3(0, 0.55 + 0.85 * k, 0), Vector3(k, k, k))
	for c in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var p := Vector3(c.x * 0.75, 0.3, c.y * 0.75)
		_add(n, box, std(Color("1b1530"), 0.5, 0.5), p + Vector3(0, 0.6, 0), Vector3(0.08, 1.2, 0.08))
		_add(n, box, unlit(Color(1.6, 1.4, 0.9)), p + Vector3(0, 1.25, 0), Vector3(0.2, 0.12, 0.2))


func update(t: Town.Thing) -> void:
	var rec: Dictionary = nodes.get(t.id, {})
	if rec.is_empty():
		return
	if t.kind == "road":
		if rec.mask != t.mask:
			rec.mask = t.mask
			(rec.body as MeshInstance3D).material_override = _road_mat(t.mask)
		return
	if rec.has("mark"):
		(rec.mark as Label3D).visible = not t.linked
	if rec.has("body") and rec.level != t.level:
		_grow(t, rec)


## A building grows to its new level: it rises with a little overshoot, and its roof details come along.
func _grow(t: Town.Thing, rec: Dictionary) -> void:
	rec.level = t.level
	var w := _width(t)
	var h := _height(t)
	var body: MeshInstance3D = rec.body
	var tw := body.create_tween().set_parallel()
	tw.tween_property(body, "scale", Vector3(w, h, w), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "position:y", h / 2, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(rec.rim, "position:y", h, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(rec.top, "position:y", h, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(rec.mark, "position:y", h + 1.6, 0.9)
	_roof(rec, t)


func drop(id: int) -> void:
	var rec: Dictionary = nodes.get(id, {})
	if rec.is_empty():
		return
	nodes.erase(id)
	var n: Node3D = rec.node
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(0.05, 0.05, 0.05), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)


## "+2" floating up from a home when people move in.
func float_text(t: Town.Thing, text: String, col: Color) -> void:
	var rec: Dictionary = nodes.get(t.id, {})
	if rec.is_empty():
		return
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = 64
	l.pixel_size = 0.012
	l.modulate = col
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.6)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	var h := _height(t) if rec.has("body") else 1.0
	l.position = (rec.node as Node3D).position + Vector3(0, h + 0.8, 0)
	root.add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y + 2.5, 1.4)
	tw.tween_property(l, "modulate:a", 0.0, 1.4).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(l.queue_free)


## A brief glow over a tile where a piece cannot go.
func refuse(x: int, z: int, w: int, d: int) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(w * T, d * T)
	var m := unlit(Color(1, 0.2, 0.3, 0.6))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mi := _add(root, q, m, centre(x, z, w, d) + Vector3(0, 0.2, 0))
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.5)
	tw.tween_callback(mi.queue_free)
