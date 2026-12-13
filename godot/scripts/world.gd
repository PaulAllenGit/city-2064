## Everything round the buildings: sky, fog, sun and moon, the day and night cycle, the ground with its tile lines,
## and the skyline of the wider city beyond the district. The night look is Sky Lanes' (city.gd there).
class_name World
extends RefCounted

const DAY_LENGTH := 240.0 ## seconds for a whole day and night
const HAZE_NIGHT := Color("34134a")
const HAZE_DAY := Color("7d97bd")

var root: Node3D
var env: Environment
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var ground_mat: ShaderMaterial
var mats: Array = [] ## every material with a `day` uniform, updated together
var skyline_mat: ShaderMaterial
var rng := RandomNumberGenerator.new()
var day := 0.0 ## 0 night, 1 full day, as last set


func _init(parent: Node3D) -> void:
	root = parent
	rng.seed = 2064


func build(half_size: float) -> void:
	env = Environment.new()
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 0.4
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 90.0
	env.fog_depth_end = 260.0
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color("fff1dc")
	root.add_child(sun)
	moon = DirectionalLight3D.new()
	moon.light_color = Color("cbbcff")
	moon.light_energy = 0.45
	root.add_child(moon)
	moon.look_at_from_position(Vector3(-25, 50, 15), Vector3.ZERO)
	# ground
	var g := PlaneMesh.new()
	g.size = Vector2(1400, 1400)
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = load("res://shaders/ground.gdshader")
	ground_mat.set_shader_parameter("half_size", half_size)
	mats.append(ground_mat)
	var gi := MeshInstance3D.new()
	gi.mesh = g
	gi.material_override = ground_mat
	root.add_child(gi)
	_skyline(half_size)


## The wider city: towers on a loose grid from a little way past the district out into the haze, taller further out.
## The ring just outside the district is left empty: land for later districts.
func _skyline(half_size: float) -> void:
	skyline_mat = ShaderMaterial.new()
	skyline_mat.shader = load("res://shaders/building.gdshader")
	skyline_mat.set_shader_parameter("style", 2)
	skyline_mat.set_shader_parameter("lit", 1.1)
	mats.append(skyline_mat)
	var xf: Array = []
	const SP := 9.0
	var inner := half_size + 40.0
	for gx in range(-26, 27):
		for gz in range(-26, 27):
			var p := Vector3(gx * SP, 0, gz * SP) + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5))
			var r := maxf(absf(p.x), absf(p.z))
			if r < inner or rng.randf() < 0.25:
				continue
			var k := clampf((r - inner) / 120.0, 0, 1)
			var h := lerpf(6, 22, k) + rng.randf() * lerpf(10, 40, k)
			var w := rng.randf_range(4.0, 6.5)
			xf.append(Transform3D(Basis.from_scale(Vector3(w, h, w)), p + Vector3(0, h / 2, 0)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = skyline_mat
	root.add_child(mi)


## t is seconds played. The day starts at dawn; most of the cycle is day or night, with short golden dusks between.
func set_time(t: float) -> void:
	var f := fposmod(t / DAY_LENGTH + 0.22, 1.0) # 0 midnight, 0.25 dawn, 0.5 noon, 0.75 dusk
	var sun_h := sin((f - 0.25) * TAU) # -1 midnight, 1 noon
	day = smoothstep(-0.12, 0.25, sun_h)
	var dusk := clampf(1.0 - absf(sun_h) / 0.3, 0, 1) # 1 as the sun crosses the horizon
	# sky colours: night (Sky Lanes), day blue, dusk warm
	var top := Color(0.027, 0.016, 0.059).lerp(Color(0.16, 0.36, 0.78), day)
	var mid := Color(0.102, 0.043, 0.188).lerp(Color(0.38, 0.6, 0.9), day)
	var hor := Color(0.204, 0.075, 0.29).lerp(Color(0.78, 0.86, 0.96), day)
	var glow := Color(0.478, 0.165, 0.471).lerp(Color(0.9, 0.95, 1.0), day)
	hor = hor.lerp(Color(1.0, 0.55, 0.35), dusk * 0.7)
	glow = glow.lerp(Color(1.0, 0.45, 0.25), dusk * 0.8)
	sky_mat.set_shader_parameter("top_col", top)
	sky_mat.set_shader_parameter("mid_col", mid)
	sky_mat.set_shader_parameter("hor_col", hor)
	sky_mat.set_shader_parameter("glow_col", glow)
	sky_mat.set_shader_parameter("stars", 1.0 - day)
	sky_mat.set_shader_parameter("neon", 1.0 - day)
	sky_mat.set_shader_parameter("sun", day)
	sky_mat.set_shader_parameter("sun_col", Color(1.0, 0.92, 0.75).lerp(Color(1.0, 0.55, 0.3), dusk))
	# the sun crosses from east to west
	var ang := (f - 0.25) * TAU
	var dir := Vector3(cos(ang), sin(ang), 0.35).normalized()
	sun.look_at_from_position(dir * 100.0, Vector3.ZERO)
	sun.light_energy = 1.15 * day
	sun.light_color = Color("fff1dc").lerp(Color("ffb070"), dusk)
	sun.visible = day > 0.01
	moon.light_energy = 0.45 * (1.0 - day)
	env.ambient_light_color = Color("8f7cff").lerp(Color("140a26"), 0.4).lerp(Color("b8c8e8"), day)
	env.ambient_light_energy = lerpf(0.55, 0.45, day)
	env.fog_density = 1.0
	env.fog_depth_begin = lerpf(90.0, 130.0, day)
	env.fog_light_color = HAZE_NIGHT.lerp(HAZE_DAY, day).lerp(Color("d88a70"), dusk * 0.5)
	env.glow_hdr_threshold = lerpf(0.4, 1.0, day)
	for m in mats:
		(m as ShaderMaterial).set_shader_parameter("day", day)


## A label for the time of day, for the HUD.
static func clock_text(t: float) -> String:
	var f := fposmod(t / DAY_LENGTH + 0.22, 1.0)
	var mins := int(f * 24 * 60)
	return "%02d:%02d" % [mins / 60, mins % 60]
