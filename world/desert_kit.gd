class_name DesertKit
extends Node3D
## ชุดสร้างฉากทะเลทราย HD-2D ที่ใช้ร่วมกัน: โทนสี, แสง, ทราย, กำแพงพิกเซล, ของตกแต่ง, shader
##   world/desert_world.gd (กระดานจริง) และ tools/desert_lab.gd (ฉากทดลอง) สืบทอดจากไฟล์นี้
const PIXEL := ClassSprite3D.PIXEL # ของทุกชิ้นใช้ขนาดพิกเซลเท่าตัวละคร
const WALL_PIXEL := 0.0235 # พิกเซลของกำแพงป้อม (ใหญ่กว่านิด ให้ป้อมดูมหึมา)
# ช่องลายในภาพ art/desert/citadel.png (พิกเซล)
const BRICK := Rect2(17, 124, 53, 68)
const RELIEF := Rect2(77, 76, 104, 25)
const RELIEF_SMALL := Rect2(16, 106, 54, 16)
const TOWER_L := Rect2(14, 0, 58, 243)
const TOWER_R := Rect2(184, 0, 58, 243)
const GATE := Rect2(72, 0, 112, 243)
const DROP := 0.24 # พื้นหลังลาดลงจากที่ราบสูง ทำให้เห็นขอบฟ้าทั้งที่กล้องก้ม

const MOODS := {
	"golden": {
		"sky_top": Color(0.27, 0.38, 0.4), "sky_low": Color(0.87, 0.68, 0.45), "sun_disc": Color(1.0, 0.88, 0.68),
		"fog": Color(0.68, 0.55, 0.41), "fog_density": 0.006,
		"sun": Color(1.0, 0.87, 0.68), "sun_energy": 3.7, "lamps": 0.62, "sun_rot": Vector3(-27, 145, 0),
		"fill": Color(0.86, 0.8, 0.82), "fill_energy": 0.46,
		"ambient": Color(0.36, 0.52, 0.82), "ambient_energy": 0.72,
		"sand_dark": Color(0.5, 0.34, 0.2), "sand_light": Color(0.85, 0.65, 0.42),
		"stone": Color(0.42, 0.38, 0.33), "far_stone": Color(0.12, 0.14, 0.15),
		"shadow_tint": Vector3(0.8, 0.97, 1.16), "light_tint": Vector3(1.05, 1.0, 0.91),
	},
	"crimson": {
		"sky_top": Color(0.17, 0.18, 0.2), "sky_low": Color(0.58, 0.4, 0.33), "sun_disc": Color(0.95, 0.62, 0.45),
		"fog": Color(0.42, 0.27, 0.22), "fog_density": 0.008,
		"sun": Color(1.0, 0.76, 0.6), "sun_energy": 2.8, "lamps": 0.85, "sun_rot": Vector3(-30, 150, 0),
		"fill": Color(0.62, 0.62, 0.75), "fill_energy": 0.4,
		"ambient": Color(0.6, 0.45, 0.45), "ambient_energy": 0.4,
		"sand_dark": Color(0.2, 0.09, 0.075), "sand_light": Color(0.52, 0.25, 0.17),
		"stone": Color(0.33, 0.27, 0.26), "far_stone": Color(0.11, 0.08, 0.09),
		"shadow_tint": Vector3(0.9, 0.95, 1.08), "light_tint": Vector3(1.06, 0.98, 0.92),
	},
	"dusk": {
		"sky_top": Color(0.05, 0.1, 0.14), "sky_low": Color(0.3, 0.45, 0.48), "sun_disc": Color(0.75, 0.88, 0.9),
		"fog": Color(0.16, 0.28, 0.32), "fog_density": 0.0085,
		"sun": Color(0.62, 0.82, 0.95), "sun_energy": 1.45, "lamps": 1.1, "sun_rot": Vector3(-32, 145, 0),
		"fill": Color(0.55, 0.65, 0.8), "fill_energy": 0.35,
		"ambient": Color(0.35, 0.5, 0.6), "ambient_energy": 0.45,
		"sand_dark": Color(0.2, 0.22, 0.24), "sand_light": Color(0.46, 0.46, 0.44),
		"stone": Color(0.32, 0.35, 0.37), "far_stone": Color(0.07, 0.11, 0.13),
		"shadow_tint": Vector3(0.85, 0.98, 1.1), "light_tint": Vector3(1.05, 1.0, 0.93),
	},
}

var mood: Dictionary
var _into: Node3D # node ที่ของชิ้นใหม่จะไปอยู่ข้างใต้
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _stone: ShaderMaterial
var _far_stone: ShaderMaterial
var _dark_metal: ShaderMaterial
var _wall_tex: Texture2D
var _flames: Array[OmniLight3D] = []
static var _shaders := {}


## เรียกก่อนสร้างอย่างอื่น
func setup_mood(mood_id: String, seed_value := 11) -> void:
	mood = MOODS[mood_id]
	_into = self
	_rng.seed = seed_value
	_noise.seed = 5
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_noise.fractal_octaves = 2
	_noise.frequency = 0.022
	_wall_tex = load("res://art/desert/citadel.png")
	_stone = _stone_mat(mood.stone, 1.0)
	_far_stone = _stone_mat(mood.far_stone, 5.0)
	_dark_metal = _stone_mat((mood.stone as Color).darkened(0.55), 0.7)


## ไฟวูบวาบ (เรียกทุกเฟรม)
func flicker() -> void:
	var now := Time.get_ticks_msec() * 0.001
	for i in _flames.size():
		_flames[i].light_energy = float(_flames[i].get_meta("e")) * (0.86 + 0.1 * sin(now * 9.0 + i * 2.1) + 0.08 * sin(now * 23.0 + i))

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = _shader(SKY_SHADER)
	sm.set_shader_parameter("top", mood.sky_top)
	sm.set_shader_parameter("low", mood.sky_low)
	sm.set_shader_parameter("disc", mood.sun_disc)
	sm.set_shader_parameter("horizon", -DROP)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = mood.ambient
	env.ambient_light_energy = mood.ambient_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_enabled = true
	env.ssao_intensity = 0.7 # เงามุมนุ่ม ๆ ทำให้ดูเป็นโมเดล 3D ใช้แค่บาง ๆ
	# หมอกฝุ่น: ของยิ่งไกลยิ่งจมไปในสีฟ้า ทำให้สิ่งก่อสร้างดูใหญ่มาก
	env.fog_enabled = true
	env.fog_light_color = mood.fog
	env.fog_density = float(mood.fog_density) * 0.7
	env.fog_sun_scatter = 0.12
	env.fog_sky_affect = 0.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.003
	env.volumetric_fog_albedo = mood.sky_low
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 64.0
	env.volumetric_fog_ambient_inject = 0.1
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.94
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	_into.add_child(we)

	# แดดต่ำจากด้านหลังซ้าย: เงายาวพุ่งเข้าหากล้อง
	var sun := DirectionalLight3D.new()
	sun.light_color = mood.sun
	sun.light_energy = mood.sun_energy
	sun.light_angular_distance = 0.8
	sun.light_volumetric_fog_energy = 1.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.shadow_bias = 0.2 # กันเงาเป็นเม็ดบนภาพแบน
	sun.shadow_opacity = 0.96
	sun.directional_shadow_max_distance = 64.0
	sun.rotation_degrees = mood.sun_rot
	_into.add_child(sun)
	# ไฟเติมจากฝั่งกล้อง (ไม่มีเงา) ให้เห็นหน้าตัวละคร
	var fill := DirectionalLight3D.new()
	fill.light_color = mood.fill
	fill.light_energy = mood.fill_energy
	fill.light_specular = 0.0
	fill.light_volumetric_fog_energy = 0.0
	fill.rotation_degrees = Vector3(-35, 20, 0)
	_into.add_child(fill)


## ความสูงพื้น: ที่ราบรอบทางเดิน แล้วเป็นเนินทราย ลาดลงไปทางขอบฟ้า
func _height(x: float, z: float) -> float:
	var d := Vector2(maxf(absf(x) - 9.0, 0.0), maxf(maxf(-z - 5.5, z - 4.0), 0.0)).length()
	var dune := (_noise.get_noise_2d(x, z * 1.7) * 0.5 + 0.5)
	var amp := smoothstep(0.0, 9.0, d) * 1.7 + smoothstep(20.0, 90.0, d) * 3.0
	return dune * amp - maxf(-z - 7.0, 0.0) * DROP - smoothstep(0.0, 5.0, d) * 0.6


func _build_sand(front := 12.0, near_width := 44.0, near_depth := 30.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 170
	var nz := 130
	for j in nz + 1:
		# แถวถี่ใกล้กล้อง ห่างขึ้นเมื่อไกล
		var t := j / float(nz)
		var z := front - near_depth * t - 200.0 * t * t * t
		for i in nx + 1:
			var x := (i / float(nx) - 0.5) * lerpf(near_width, 300.0, t * t)
			st.add_vertex(Vector3(x, _height(x, z), z))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			var b := a + nx + 1
			for v: int in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = _shader(SAND_SHADER)
	m.set_shader_parameter("dark", mood.sand_dark)
	m.set_shader_parameter("bright", mood.sand_light)
	m.set_shader_parameter("paint", load("res://art/desert/sand.png"))
	mi.material_override = m
	_into.add_child(mi)


func _build_citadel(c: Vector3) -> void:
	var h := 243.0 * WALL_PIXEL
	var tower := 58.0 * WALL_PIXEL
	var gate := 112.0 * WALL_PIXEL
	var floor_y := 0.62
	# ฐานยกพื้น + บันได
	_wall(Vector3(12.4, 0.95, 4.6), c + Vector3(0, floor_y - 0.475, 0.7), BRICK, 0.0215)
	_wall(Vector3(12.6, 0.34, 4.8), c + Vector3(0, floor_y - 0.15, 0.7), RELIEF_SMALL, 0.0215)
	for i in 5:
		var top := floor_y - 0.12 * (i + 1)
		_wall(Vector3(2.5, 0.5, 0.34), c + Vector3(0, top - 0.25, 3.25 + i * 0.3), BRICK, 0.0215)
	for s: float in [-1.0, 1.0]:
		_wall(Vector3(0.5, 1.0, 1.5), c + Vector3(s * 1.52, floor_y - 0.42, 3.6), RELIEF, 0.0135)
		_box(Vector3(0.6, 0.08, 1.6), c + Vector3(s * 1.52, floor_y + 0.1, 3.6), _stone)
	# ประตู + หอคอยสองข้าง
	_wall(Vector3(gate, h, 1.2), c + Vector3(0, floor_y + h * 0.5, -0.2), GATE, WALL_PIXEL)
	_wall(Vector3(tower, h, 1.7), c + Vector3(-(gate + tower) * 0.5, floor_y + h * 0.5, 0.1), TOWER_L, WALL_PIXEL)
	_wall(Vector3(tower, h, 1.7), c + Vector3((gate + tower) * 0.5, floor_y + h * 0.5, 0.1), TOWER_R, WALL_PIXEL)
	# ปีกกำแพงลดหลั่นออกไป + ชั้นบนด้านหลัง
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var hh := 4.3 - i * 1.25
			var x := s * (gate * 0.5 + tower + 0.75 + i * 1.35)
			_wall(Vector3(1.6, hh, 1.5 - i * 0.2), c + Vector3(x, floor_y + hh * 0.5 - 0.5, -0.2 - i * 0.15), BRICK, WALL_PIXEL)
			_wall(Vector3(1.75, 0.42, 1.65 - i * 0.2), c + Vector3(x, floor_y + hh - 0.6, -0.2 - i * 0.15), RELIEF_SMALL, WALL_PIXEL)
			for k in 3: # ฟันกำแพง หักบ้าง
				if _rng.randf() < 0.75:
					_wall(Vector3(0.34, _rng.randf_range(0.2, 0.42), 0.5), c + Vector3(x - 0.55 + k * 0.55, floor_y + hh - 0.25, 0.1 - i * 0.2), BRICK, WALL_PIXEL)
	_wall(Vector3(4.4, 1.6, 2.0), c + Vector3(-0.2, h + floor_y + 0.1, -1.6), BRICK, WALL_PIXEL)
	_wall(Vector3(4.6, 0.4, 2.2), c + Vector3(-0.2, h + floor_y + 0.75, -1.6), RELIEF, WALL_PIXEL)
	_wall(Vector3(2.4, 1.1, 1.6), c + Vector3(-0.5, h + floor_y + 1.3, -1.9), BRICK, WALL_PIXEL)
	# แสงจากประตูและช่องหน้าต่าง
	_light(c + Vector3(0, floor_y + 0.9, 1.3), Color(1.0, 0.6, 0.26), 3.2, 4.4)
	_light(c + Vector3(0, floor_y + 5.0, 1.0), Color(1.0, 0.66, 0.3), 1.2, 3.0)
	for s: float in [-1.0, 1.0]:
		_flame_light(_prop("brazier", c + Vector3(s * 2.35, floor_y + 0.02, 2.5), 1.0), 0.62, 2.6, 4.2)
		_banner(c + Vector3(s * 2.75 - 0.4, floor_y, 1.3))
	for x: float in [-5.2, 5.2]:
		_prop("lantern", c + Vector3(x, floor_y, 2.3))
		_light(c + Vector3(x, floor_y + 0.8, 2.6), Color(1.0, 0.62, 0.28), 1.3, 2.8)


## ที่ตั้งแผงร้าน/ซุ้มประตูของช่องที่สุ่มได้ (พิกัดกริด) ของตกแต่งทั่วไปหลบให้
var _stands: Array[Vector2] = []


func _find_stands(board: Board) -> void:
	for cell: Vector2i in board.tile_types:
		var type := board.type_of(cell)
		if type in ["shop", "smithy", "town"] and not BoardPlaces.has_own_scenery(board.stage, cell, type):
			_stands.append(BoardPlaces.stand(board.stage, cell))


func _taken(gx: float, gy: float, half := 0.5) -> bool:
	return _stands.any(func(s: Vector2): return absf(gx - s.x) < 1.15 + half and gy > s.y - 0.8 and gy < s.y + 0.5)


func _label(pos: Vector3, text: String, size: int) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 10
	l.pixel_size = 0.0055
	l.modulate = Color(1.0, 0.86, 0.6)
	l.outline_modulate = Color(0.14, 0.07, 0.04)
	l.position = pos
	_into.add_child(l)


func _bunting(a: Vector3, b: Vector3) -> void:
	_box(Vector3(0.07, b.y + 0.3, 0.07), Vector3(b.x, b.y * 0.5, b.z), _dark_metal)
	var n := 13
	for i in n:
		var t := (i + 0.5) / n
		var p := a.lerp(b, t) - Vector3(0, sin(PI * t) * 0.55, 0)
		var slope := (b.y - a.y) / n - cos(PI * t) * PI * 0.55 / n
		var rope := _box(Vector3(a.distance_to(b) / n * 1.05, 0.02, 0.02), p, _dark_metal)
		rope.rotation.z = atan(slope / ((b.x - a.x) / n))
		var tri := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.2, 0.26, 0.012)
		tri.mesh = pm
		var m := StandardMaterial3D.new()
		m.albedo_color = [Color(0.5, 0.13, 0.08), Color(0.7, 0.5, 0.25), Color(0.2, 0.33, 0.33)][i % 3]
		m.roughness = 1.0
		tri.material_override = m
		tri.position = p - Vector3(0, 0.14, 0)
		tri.rotation_degrees = Vector3(_rng.randf_range(-18, 18), 0, 180.0 + _rng.randf_range(-8, 8))
		_into.add_child(tri)


## ของ 1 ชิ้นเป็นภาพพิกเซลยืนหันหากล้อง (flip = -1 กลับซ้ายขวา)
func _prop(n: String, pos: Vector3, flip := 1.0, grow := 1.0) -> MeshInstance3D:
	var tex: Texture2D = load("res://art/desert/%s.png" % n)
	var q := QuadMesh.new()
	q.size = Vector2(tex.get_width(), tex.get_height()) * PIXEL * grow
	q.center_offset = Vector3(0, q.size.y * 0.5, 0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(PROP_SHADER)
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("rim_color", mood.sun)
	m.set_shader_parameter("tint", (mood.sand_light as Color).lerp(Color.WHITE, 0.65))
	m.set_shader_parameter("flip", flip)
	m.set_shader_parameter("sway", 1.0 if n in ["grass", "shrub"] else 0.0)
	m.set_shader_parameter("fire", 1.0 if n == "brazier" else 0.0)
	m.set_shader_parameter("glow", 1.0 if n == "lantern" else 0.0)
	mi.material_override = m
	mi.position = pos
	_into.add_child(mi)
	if not n in ["grass", "shrub", "bone"]:
		_contact(mi, q.size.x * 0.8)
	return mi


## ของมืด ๆ เบลออยู่หน้าเลนส์ตามขอบล่างจอ ให้ภาพมีชั้นหน้าแบบ Octopath
## items = [ไฟล์ภาพ, ตำแหน่งบนจอ x 0-1, ฐานอยู่ที่ y 0-1, ห่างกล้องกี่เมตร, ขนาด]
func foreground(camera: Camera3D, screen: Vector2, items: Array) -> void:
	for q: Array in items:
		var tex: Texture2D = load(q[0])
		var mi := MeshInstance3D.new()
		var mesh := QuadMesh.new()
		mesh.size = Vector2(tex.get_width(), tex.get_height()) * PIXEL * float(q[4])
		mesh.center_offset = Vector3(0, mesh.size.y * 0.5, 0)
		mi.mesh = mesh
		var m := ShaderMaterial.new()
		m.shader = _shader(PROP_SHADER)
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("tint", Color(0.5, 0.48, 0.56))
		m.set_shader_parameter("ghost", 0.16)
		m.set_shader_parameter("flip", 1.0 if float(q[1]) < 0.5 else -1.0)
		mi.material_override = m
		mi.position = camera.project_position(screen * Vector2(q[1], q[2]), q[3])
		_no_shadow(mi)
		_into.add_child(mi)


## เงาเข้มใต้ฐาน ให้ของที่ยืนอยู่ติดพื้น ไม่ลอยเหมือนแปะ (width = ความกว้างเงา เมตร)
static func _contact(who: Node3D, width: float) -> void:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(width, minf(width * 0.5, 0.5))
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(CONTACT_SHADER)
	m.set_shader_parameter("cells", (q.size / PIXEL).round())
	mi.material_override = m
	mi.position = Vector3(0, 0.035, 0.02)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	who.add_child(mi)


func _flame_light(at: Node3D, y: float, energy: float, radius: float) -> void:
	var l := _light(at.position + Vector3(0, y, 0.25), Color(1.0, 0.5, 0.18), energy, radius)
	l.set_meta("e", l.light_energy)
	_flames.append(l)
	var p := GPUParticles3D.new() # สะเก็ดไฟ
	p.amount = 14
	p.lifetime = 1.8
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.14
	pm.direction = Vector3(0.25, 1, 0)
	pm.spread = 18.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * PIXEL
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(3.0, 1.3, 0.35)
	q.material = m
	p.draw_pass_1 = q
	p.position = at.position + Vector3(0, y, 0.05)
	_into.add_child(p)


## กล่องที่ปูผิวด้วยลายพิกเซลจากภาพป้อม (วนซ้ำในช่อง region)
func _wall(size: Vector3, pos: Vector3, region: Rect2, texel: float, lit := false) -> MeshInstance3D:
	var m := _wall_mat(region, size, texel)
	m.set_shader_parameter("lit", 1.0 if lit or region.size.y > 200.0 else 0.0) # มีหน้าต่าง/ประตูเรืองแสง
	return _box(size, pos, m)


func _wall_mat(region: Rect2, size: Vector3, texel: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(WALL_SHADER)
	m.set_shader_parameter("tex", _wall_tex)
	m.set_shader_parameter("region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("texel", texel)
	m.set_shader_parameter("sand", mood.sand_light)
	m.set_shader_parameter("tint", (mood.stone as Color).lerp(Color.WHITE, 0.55))
	return m


func _banner(pos: Vector3) -> void:
	_box(Vector3(0.09, 3.4, 0.09), pos + Vector3(0, 1.7, 0), _dark_metal)
	_box(Vector3(0.95, 0.07, 0.07), pos + Vector3(0.38, 3.3, 0), _dark_metal)
	var cloth := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = Vector2(0.72, 2.3)
	q.subdivide_depth = 16
	q.subdivide_width = 4
	cloth.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(CLOTH_SHADER)
	cloth.material_override = m
	cloth.position = pos + Vector3(0.45, 2.1, 0.02)
	_into.add_child(cloth)


func _build_horizon() -> void:
	# เมืองแท่งคอนกรีตไล่ระยะ 3 ชั้น
	for layer: Array in [[-36.0, 9, 7.5], [-60.0, 13, 11.5], [-100.0, 17, 17.0]]:
		var z: float = layer[0]
		var span := -z * 0.85
		for i in int(layer[1]):
			var x := lerpf(-span, span, (i + 0.5) / float(layer[1])) + _rng.randf_range(-3, 3)
			var dir := x / (14.0 - z)
			if dir > 0.0 and dir < 0.37:
				continue # เปิดช่องให้เห็นวงแหวน + ดวงอาทิตย์
			_monolith(Vector3(x, _height(x, z) - 2.0, z), float(layer[2]) * _rng.randf_range(0.6, 1.3))
	# วงแหวนโบราณครึ่งจมทราย (จุดเด่นของโลกนี้)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 10.0
	tm.outer_radius = 13.0
	tm.rings = 48
	tm.ring_segments = 4 # หน้าตัดสี่เหลี่ยม ดูเป็นคอนกรีต
	ring.mesh = tm
	ring.material_override = _far_stone
	ring.position = Vector3(13.0, -11.5, -62.0)
	ring.rotation_degrees = Vector3(78, 0, 16)
	_no_shadow(ring)
	_into.add_child(ring)
	# ยานลอยไกล ๆ
	for p: Vector3 in [Vector3(6.4, 1.3, -46.0), Vector3(9.6, 2.0, -56.0), Vector3(4.0, 1.4, -70.0)]:
		var hull := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(2.6, 0.45, 1.0)
		pm.left_to_right = 0.85
		hull.mesh = pm
		hull.material_override = _far_stone
		hull.position = p
		_no_shadow(hull)
		_into.add_child(hull)


func _monolith(pos: Vector3, h: float) -> void:
	var w := h * _rng.randf_range(0.22, 0.42)
	_no_shadow(_box(Vector3(w, h, w * 0.7), pos + Vector3(0, h * 0.5, 0), _far_stone))
	for i in _rng.randi_range(1, 3): # ก้อนเกาะข้าง ลดหลั่น
		var k := _rng.randf_range(0.35, 0.8)
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		_no_shadow(_box(Vector3(w * 0.55, h * k, w * 0.8), pos + Vector3(side * w * _rng.randf_range(0.4, 0.75), h * k * 0.5, w * 0.12), _far_stone))
	if _rng.randf() < 0.6: # แผ่นยื่นด้านบน
		_no_shadow(_box(Vector3(w * 1.35, h * 0.09, w * 0.85), pos + Vector3(0, h * _rng.randf_range(0.75, 0.95), 0), _far_stone))


func _build_dust() -> void:
	# ฝุ่นลอยตามลม
	var p := GPUParticles3D.new()
	p.amount = 260
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.visibility_aabb = AABB(Vector3(-16, -3, -14), Vector3(32, 10, 26))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14, 2.4, 8)
	pm.direction = Vector3(1, 0.08, 0.15)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.3
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.scale_min = 0.4
	pm.scale_max = 1.2
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.028, 0.028)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color((mood.sky_low as Color).lightened(0.35), 0.55)
	q.material = m
	p.draw_pass_1 = q
	p.position = Vector3(0, 1.8, -1)
	_into.add_child(p)


func _box(size: Vector3, pos: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var b := MeshFactory.box(size, pos, material)
	if parent == null:
		_into.add_child(b)
	else:
		parent.add_child(b)
	return b


func _no_shadow(g: GeometryInstance3D) -> void:
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _light(pos: Vector3, color: Color, energy: float, radius: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = color
	o.light_energy = energy * float(mood.lamps)
	o.omni_range = radius
	o.light_volumetric_fog_energy = 0.0 # ไม่ให้หมอกสีส้มกลบเงา ใช้วงแสงบาง ๆ แทน
	_into.add_child(o)
	_halo(pos, color, radius * 0.34, 0.09 * o.light_energy)
	return o


## วงแสงฟุ้งรอบไฟ (แผ่นโปร่งบวกสี หันหากล้อง)
func _halo(pos: Vector3, color: Color, radius: float, strength: float) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * radius * 2.0
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(HALO_SHADER)
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("strength", strength)
	mi.material_override = m
	mi.position = pos
	_no_shadow(mi)
	_into.add_child(mi)


static func _shader(code: String) -> Shader:
	if not _shaders.has(code): # ใช้ร่วมกัน ไม่คอมไพล์ซ้ำทุกชิ้น
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	return _shaders[code]


func _stone_mat(color: Color, block: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(STONE_SHADER)
	m.set_shader_parameter("paint", load("res://art/desert/rock.png"))
	m.set_shader_parameter("base", color)
	m.set_shader_parameter("sand", mood.sand_light)
	m.set_shader_parameter("block", block)
	return m


func _build_post_fx(vignette := 0.8) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	_into.add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = _shader(SceneLighting.POST_FX_SHADER)
	m.set_shader_parameter("shadow_tint", mood.shadow_tint)
	m.set_shader_parameter("light_tint", mood.light_tint)
	m.set_shader_parameter("vignette", vignette)
	m.set_shader_parameter("punch", 0.55)
	rect.material = m
	layer.add_child(rect)


# ================================================================ shaders
const NOISE := """
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
"""

## แสงแบบภาพวาด (2.5D): สว่างเป็นขั้นสีเหมือนระบายมือ รอยต่อขั้นเป็นลายตารางพิกเซล ไม่มีไล่เฉดนุ่มแบบโมเดล 3D
## ใช้คู่กับ LIGHT_VERTEX ที่ปัดเข้ากลางพิกเซลของลาย เงาและวงไฟจึงคมเป็นพิกเซลเดียวกับภาพ
const BRUSH := """
varying vec2 cel; // เลขพิกเซลของลาย
void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	if (!LIGHT_IS_DIRECTIONAL) d = 0.3 + d * 0.55;
	float x = sqrt(d * ATTENUATION) * 5.0 + 0.47 + 0.06 * mod(cel.x + cel.y, 2.0);
	float b = floor(x) / 5.0;
	DIFFUSE_LIGHT += b * b * LIGHT_COLOR / PI;
}
"""

const CONTACT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform vec2 cells = vec2(30.0, 14.0);
void fragment() {
	float d = length((floor(UV * cells) + 0.5) / cells * 2.0 - 1.0);
	ALBEDO = vec3(0.03, 0.015, 0.04);
	ALPHA = d < 0.55 ? 0.6 : d < 0.8 ? 0.38 : d < 1.0 ? 0.16 : 0.0;
}
"""

const SKY_SHADER := """
shader_type sky;
uniform vec3 top : source_color;
uniform vec3 low : source_color;
uniform vec3 disc : source_color;
uniform float horizon = -0.17;
""" + NOISE + """
void sky() {
	float e = EYEDIR.y - horizon;
	vec3 c = mix(low, top, smoothstep(0.03, 0.2, e));
	vec3 s = normalize(vec3(0.175, horizon + 0.088, -1.0));
	float d = distance(normalize(EYEDIR), s);
	c += disc * (smoothstep(0.046, 0.044, d) * 0.5 + 0.22 * exp(-d * 9.0));
	vec2 q = floor(vec2(EYEDIR.x / -EYEDIR.z, e) * 260.0) / 260.0; // เมฆฝุ่นเป็นชั้น
	float cl = vnoise(q * vec2(5.0, 34.0) + vec2(TIME * 0.02, 0.0)) * 0.6 + vnoise(q * vec2(13.0, 80.0) + 3.0) * 0.4;
	cl = floor(smoothstep(0.42, 0.8, cl) * 5.0) / 5.0 * smoothstep(0.0, 0.06, e);
	c = mix(c, mix(low, disc, exp(-d * 5.0)), cl * 0.5);
	COLOR = c;
}
"""

const SAND_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec3 dark : source_color;
uniform vec3 bright : source_color;
uniform sampler2D paint : filter_nearest, repeat_enable; // art/desert/sand.png
varying vec3 wp;
""" + NOISE + BRUSH + """
vec3 ramp(float t) { // เงาอมม่วง กลางเป็นสีทราย สว่างอมเหลือง เหมือนไล่สีบนตัวละคร
	vec3 deep = dark * vec3(0.34, 0.3, 0.46);
	vec3 low = dark * vec3(0.86, 0.8, 0.88);
	vec3 mid = mix(dark, bright, 0.52);
	vec3 top = bright * vec3(1.12, 1.08, 0.98);
	t = clamp(t, 0.0, 1.0);
	return t < 0.25 ? mix(deep, low, t * 4.0) : t < 0.5 ? mix(low, mid, (t - 0.25) * 4.0) : t < 0.75 ? mix(mid, bright, (t - 0.5) * 4.0) : mix(bright, top, (t - 0.75) * 4.0);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float dist = length(VERTEX);
	float near = 1.0 - smoothstep(18.0, 42.0, dist);
	vec2 q = floor(wp.xz * 40.0) / 40.0;
	cel = wp.xz * 40.0;
	cel = floor(cel);
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(q.x + 0.0125, wp.y, q.y + 0.0125, 1.0)).xyz;
	vec3 p = textureLod(paint, (cel + 0.5) / 256.0, 0.0).rgb;
	float macro = floor((vnoise(q * 0.33 + 7.0) * 0.7 + vnoise(q * 1.1) * 0.3) * 6.0 + 0.5) / 6.0; // ลานใหญ่เข้มอ่อนสลับกัน ไม่ให้ลายซ้ำ
	float t = mix(0.46, p.r, mix(0.35, 1.0, near)) + (macro - 0.5) * 0.4;
	ALBEDO = ramp(t) * mix(vec3(1.0), vec3(0.78, 0.8, 0.86), p.g);
	ROUGHNESS = 1.0;
}
"""

const STONE_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec3 base : source_color;
uniform vec3 sand : source_color;
uniform float block = 1.0; // ขนาดแผ่นคอนกรีต (เมตร)
uniform float loose = 0.0; // 1 = ก้อนเดี่ยว ๆ: ไม่มีรอยต่อแผ่น สีต่างกันเป็นก้อน
uniform sampler2D paint : filter_nearest, repeat_enable; // art/desert/rock.png
varying flat vec3 half_size; // ครึ่งขนาดกล่อง (มุมกล่องบอกเอง)
varying vec3 lp;
varying flat float stone_id;
varying vec3 wp;
varying vec3 wn;
""" + NOISE + BRUSH + """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 grow = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	half_size = abs(VERTEX) * grow;
	lp = VERTEX * grow;
	stone_id = hash(floor(MODEL_MATRIX[3].xz * 50.0) * 0.37);
}
void fragment() {
	vec3 a = abs(wn);
	vec2 uv = a.y > 0.6 ? wp.xz : (a.x > a.z ? wp.zy : wp.xy);
	float texel = 40.0 / block;
	vec2 q = (floor(uv * texel) + 0.5) / texel;
	cel = floor(uv * texel);
	if (block < 2.0) LIGHT_VERTEX = (VIEW_MATRIX * vec4(a.y > 0.6 ? vec3(q.x, wp.y, q.y) : a.x > a.z ? vec3(wp.x, q.y, q.x) : vec3(q, wp.z), 1.0)).xyz;
	vec2 u = q / block;
	float row = floor(u.y * 1.6);
	vec2 cell = vec2(u.x * 0.9 + hash(vec2(row, 3.0)) * 3.0, u.y * 1.6);
	vec2 f = fract(cell);
	float seam = (step(f.x, 0.035) + step(f.y, 0.06)) * (1.0 - loose);
	float tone = 0.8 + 0.22 * mix(hash(floor(cell) + 1.7), stone_id, loose);
	tone += (vnoise(u * 3.0) - 0.5) * 0.3 + (hash(u * 91.0) - 0.5) * 0.12;
	tone -= smoothstep(0.55, 0.9, vnoise(vec2(u.x * 5.0, u.y * 0.7))) * 0.16; // คราบไหลลง
	tone *= seam > 0.5 && a.y < 0.6 ? 0.62 : 1.0;
	vec2 at = cel + floor(stone_id * vec2(173.0, 91.0));
	float t = textureLod(paint, (at + 0.5) / 256.0, 0.0).r;
	if (block < 2.0) { // ก้อนใกล้: ขอบบนรับแสง ขอบล่างเข้ม เหมือนก้อนหินในภาพกำแพง
		vec2 room = (a.y > 0.6 ? half_size.xz - abs(lp.xz) : a.x > a.z ? half_size.zy - abs(lp.zy) : half_size.xy - abs(lp.xy)) * 40.0;
		bool high = a.y > 0.6 ? lp.z < 0.0 : lp.y > 0.0;
		float rough = (textureLod(paint, (at.yx + 40.5) / 256.0, 0.0).r - 0.4) * 2.2; // ขอบบิ่นไม่ตรง
		if (min(half_size.x, half_size.z) > 0.1) {
			if (min(room.x, room.y) < 1.1 + rough) t = high && room.y < room.x ? 0.92 : 0.02;
			else if (min(room.x, room.y) < 2.2 + rough) t = high ? t + 0.16 : t - 0.16;
		}
		tone = 0.9 + 0.3 * stone_id;
	}
	tone *= mix(0.42, 1.62, clamp(t, 0.0, 1.0));
	vec3 c = base * tone * mix(vec3(0.88, 0.84, 1.12), vec3(1.1, 1.03, 0.9), clamp(t, 0.0, 1.0));
	float dust = a.y > 0.6 ? smoothstep(0.35, 0.75, vnoise(u * 2.2 + 4.0)) * 0.7 : smoothstep(0.5, 0.0, wp.y + vnoise(u * 4.0) * 0.4) * 0.6;
	ALBEDO = mix(c, sand * 0.85, block < 2.0 ? floor(dust * 4.0) * 0.2 : 0.0);
	ROUGHNESS = 1.0;
}
"""

const CLOTH_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 cloth : source_color = vec3(0.42, 0.09, 0.06);
uniform vec3 trim : source_color = vec3(0.85, 0.6, 0.3);
void vertex() {
	float k = UV.y;
	VERTEX.z += sin(TIME * 1.7 + UV.y * 5.0 + MODEL_MATRIX[3].x) * 0.09 * k;
	VERTEX.x += sin(TIME * 1.1 + UV.y * 3.0) * 0.05 * k;
}
void fragment() {
	vec2 g = vec2(27.0, 86.0);
	vec2 p = (floor(UV * g) + 0.5) / g;
	vec3 c = cloth * (0.85 + 0.15 * sin(p.x * 22.0));
	if (p.x < 0.08 || p.x > 0.92) c = trim * 0.7;
	vec2 e = (p - vec2(0.5, 0.33)) * vec2(0.72, 2.3);
	float r = length(e);
	if ((r > 0.15 && r < 0.2 && e.y < 0.09) || (abs(e.x) < 0.025 && e.y > -0.02 && e.y < 0.34)) c = trim; // วงแหวนแตก + เสา
	if (UV.y > 0.93 && abs(fract(p.x * 4.5) - 0.5) < (UV.y - 0.93) * 6.0) discard; // ชายขาด
	ALBEDO = c;
	BACKLIGHT = c * 0.6;
	ROUGHNESS = 1.0;
}
"""

const HALO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 color : source_color;
uniform float strength = 0.3;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, 0.4, 0.0));
}
void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = color * d * d * strength * (0.94 + 0.06 * sin(TIME * 7.0 + NODE_POSITION_WORLD.x * 3.0));
}
"""

const PROP_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec3 rim_color : source_color;
uniform vec3 tint : source_color = vec3(1.0);
uniform float flip = 1.0;
uniform float sway = 0.0;
uniform float fire = 0.0;
uniform float glow = 0.0;
uniform float ghost = 0.0; // ของหน้าเลนส์: สว่างจาง ๆ เอง ไม่ดำทึบ
""" + SpriteLight.CODE + """
void vertex() {
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(right, vec3(0.0, 1.0, 0.0)));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	VERTEX *= length(MODEL_MATRIX[1].xyz); // ขนาดของแต่ละกอใน MultiMesh
	VERTEX.x += sway * (1.0 - UV.y) * 0.035 * sin(TIME * 2.2 + MODEL_MATRIX[3].x * 1.7);
}
void fragment() {
	vec2 n = vec2(textureSize(tex, 0));
	vec2 uv = vec2(flip > 0.0 ? UV.x : 1.0 - UV.x, UV.y);
	if (fire > 0.5 && uv.y < 0.42) { // เปลวไฟขยับเป็นขั้นพิกเซล
		float tick = floor(TIME * 9.0);
		uv.x += round(sin(floor(uv.y * n.y) * 0.9 + tick * 1.9) * 1.4 * (1.0 - uv.y / 0.42)) / n.x;
	}
	vec4 c = textureLod(tex, uv, 0.0);
	if (c.a < 0.5) discard;
	vec2 e = 1.0 / n;
	vec4 face = figure(vec4(textureLod(tex, uv - vec2(flip * e.x * 2.0, 0.0), 0.0).a, textureLod(tex, uv + vec2(flip * e.x * 2.0, 0.0), 0.0).a, textureLod(tex, uv - vec2(0.0, e.y * 2.0), 0.0).a, textureLod(tex, uv + vec2(0.0, e.y * 2.0), 0.0).a),
		vec4(textureLod(tex, uv - vec2(flip * e.x * 5.0, 0.0), 0.0).a, textureLod(tex, uv + vec2(flip * e.x * 5.0, 0.0), 0.0).a, textureLod(tex, uv - vec2(0.0, e.y * 5.0), 0.0).a, textureLod(tex, uv + vec2(0.0, e.y * 5.0), 0.0).a), VIEW_MATRIX, INV_VIEW_MATRIX);
	cel = floor(uv * n);
	float hot = smoothstep(0.75, 0.95, c.r) * smoothstep(0.35, 0.6, c.r - c.b) * step(uv.y, 0.55) * fire;
	float lamp = step(0.93, c.r) * step(0.78, c.g) * step(c.b, 0.75) * glow; // ช่องไฟในโคม
	ALBEDO = min(c.rgb * tint * 1.24, vec3(1.0)) * (1.0 - hot);
	EMISSION = c.rgb * tint * (0.03 + ghost) + c.rgb * (hot * 2.6 + lamp * 1.6 * step(0.5, tint.g));
	NORMAL = face.xyz;
	brim = face.w;
	ROUGHNESS = 1.0;
}
"""

const WALL_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec4 region;
uniform vec3 size;
uniform float texel;
uniform float lit = 0.0;
uniform vec3 sand : source_color;
uniform vec3 tint : source_color;
varying vec3 lp;
varying vec3 ln;
varying vec3 wp;
""" + NOISE + BRUSH + """
void vertex() { lp = VERTEX; ln = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a = abs(ln);
	bool top = a.y > 0.6;
	vec2 m = top ? vec2(lp.x + size.x * 0.5, lp.z + size.z * 0.5) : vec2((a.x > a.z ? lp.z + size.z * 0.5 : lp.x + size.x * 0.5), size.y * 0.5 - lp.y);
	vec2 q = floor(m / texel);
	cel = q;
	vec2 k = (q + 0.5) * texel;
	vec3 lv = top ? vec3(k.x - size.x * 0.5, lp.y, k.y - size.z * 0.5) : a.x > a.z ? vec3(lp.x, size.y * 0.5 - k.y, k.x - size.z * 0.5) : vec3(k.x - size.x * 0.5, size.y * 0.5 - k.y, lp.z);
	LIGHT_VERTEX = (VIEW_MATRIX * MODEL_MATRIX * vec4(lv, 1.0)).xyz;
	ivec2 p = ivec2(region.xy + mod(q, region.zw));
	vec3 c = texelFetch(tex, p, 0).rgb;
	float lamp = step(0.88, c.r) * step(0.62, c.g) * step(c.b, 0.45) * lit * (a.z > 0.6 ? 1.0 : 0.0);
	vec3 col = c * tint * 1.5;
	vec2 g = floor(vec2(wp.x + wp.z, wp.y) / texel) * texel;
	col *= 0.86 + 0.28 * floor(vnoise(g * 0.9) * 5.0) * 0.25; // คราบใหญ่ ไม่ให้ลายซ้ำดูซ้ำ
	if (top) col = mix(col * 1.05, sand * 0.9, smoothstep(0.3, 0.6, vnoise(floor(wp.xz / texel) * texel * 2.5)));
	else col = mix(col, sand * 0.8, 0.75 * smoothstep(0.42, 0.0, wp.y + (vnoise(g * vec2(2.5, 5.0)) - 0.5) * 0.5));
	ALBEDO = min(col, vec3(1.0));
	EMISSION = c * lamp * 2.4;
	ROUGHNESS = 1.0;
}
"""
