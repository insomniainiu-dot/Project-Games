class_name ForestWorld
extends Node3D
## ฉากป่ามืดมนแบบ HD-2D diorama ใช้ได้ทั้ง 2 แผนที่
##   แผนที่ 1 (StationBoard) layout "village": หมู่บ้านในหุบ มีหน้าผาหินขั้นบันไดล้อม ศาลหินเส้นชัย ทะเลสาบด้านหลัง
##   แผนที่ 2 (SpaceBoard)   layout "wilds"  : ป่าลึกเต็มแผนที่ มีหมู่บ้าน 5 แห่งให้ปลดปล่อย ค่ายเริ่มต้น และบัลลังก์ต้นไม้ตายของบอส
## ลุค: แดดเย็นสลัวส่องลอดร่มไม้ (เงาใบไม้เป็นจุด ๆ) + ลำแสงในหมอกหนาอมเขียว ไฟตะเกียงอุ่นตัดกับเงาเย็น
##       หิ่งห้อย/ละอองเรืองแสง ใบไม้ร่วง เห็ดเรืองแสง ต้นไม้ตาย
## ต้นไม้ทั้งหมดวาดด้วย MultiMesh (หลายพันต้นได้โดยไม่หน่วง)
##   var world := ForestWorld.new(); add_child(world); world.build(board, "village")

const CELL := 2.0              # ขนาดช่องตารางค้นหาตอนเช็กที่ว่าง
const TERRACE_EDGE_X := 6.4    # (village) หน้าผาซ้าย/ขวา
const CLIFF_EDGE_Z := -2.4     # (village) หน้าผาด้านหลัง
const SUN_COLOR := Color(1.0, 0.8, 0.58)
const LANTERN_COLOR := Color(1.0, 0.68, 0.36)
const WISP_COLOR := Color(0.55, 1.0, 0.85)

## ของตกแต่งหมู่บ้านในแผนที่ 2 ตามชนิด (kind จาก SpaceBoard.COLONIES)
const KIND_LOOK := {
	"farm": {roof = Color(1.0, 0.95, 0.85), light = Color(1.0, 0.7, 0.4), leaf = Color(0.8, 0.85, 0.55)},
	"ice": {roof = Color(1.25, 1.3, 1.4), light = Color(0.6, 0.8, 1.0), leaf = Color(0.75, 0.95, 1.1)},
	"rock": {roof = Color(0.8, 0.78, 0.75), light = Color(1.0, 0.75, 0.5), leaf = Color(0.7, 0.75, 0.6)},
	"jungle": {roof = Color(0.75, 0.9, 0.7), light = Color(0.5, 1.0, 0.7), leaf = Color(0.6, 1.0, 0.65)},
	"lava": {roof = Color(0.7, 0.55, 0.5), light = Color(1.0, 0.45, 0.2), leaf = Color(0.55, 0.35, 0.3)},
}

var layout := "village"
var _rng := RandomNumberGenerator.new()
var _board: Node3D               # StationBoard หรือ SpaceBoard (ใช้ positions / links / world_pos)
var _min := Vector2.ZERO         # ขอบเขตกระดาน (หน่วยโลก x,z)
var _max := Vector2.ZERO
var _cells := {}                 # Vector2i -> [[a: Vector2, b: Vector2, r: float]] ทางเดิน/สิ่งกีดขวาง
var _cam_cells := {}             # (wilds) แนวสายตากล้องด้านใต้ของทุกช่อง: ห้ามปลูกต้นไม้สูงบัง
var _torches: Array[OmniLight3D] = []
var _time := 0.0
var _mats := {}
var _env: Environment
var _overview := false
# ต้นไม้ (MultiMesh)
var _trunks: Array = []          # [Transform3D, Color]
var _leaves: Array = []
var _branches: Array = []


func build(board: Node3D, layout_name := "village") -> void:
	_board = board
	layout = layout_name
	_rng.seed = 1984 if layout == "village" else 4242
	_compute_bounds()
	_index_board()
	_build_environment()
	_build_canopy_shadow()
	_build_ground()
	_build_paths()
	if layout == "village":
		_build_village_map()
	else:
		_build_wilds_map()
	_build_props()
	_flush_trees()
	_build_particles()


func _process(delta: float) -> void:
	_time += delta
	for i in _torches.size(): # ไฟตะเกียง/กองไฟวูบวาบ
		var l := _torches[i]
		l.light_energy = l.get_meta("base") * (0.85 + 0.1 * sin(_time * 7.0 + i * 2.1) + 0.05 * sin(_time * 17.0 + i))


## มุมมองทั้งแผนที่ (กล้องสูงมาก): ปิดหมอกไม่ให้กระดานจมหาย
func set_overview(on: bool) -> void:
	if on == _overview or _env == null:
		return
	_overview = on
	_env.volumetric_fog_enabled = not on
	_env.fog_density = 0.002 if on else 0.014


## วัสดุฐานช่องกระดาน: หินปูพื้นเก่า ๆ
static func stone_tile_mat() -> StandardMaterial3D:
	return MeshFactory.mat("stone", Color(0.62, 0.64, 0.6))


# ================================================================ ขอบเขต + ตารางค้นหาที่ว่าง
func _compute_bounds() -> void:
	_min = Vector2(INF, INF)
	_max = Vector2(-INF, -INF)
	for id in _board.positions.size():
		var w := _xz(id)
		_min = _min.min(w)
		_max = _max.max(w)


func _xz(id: int) -> Vector2:
	var w: Vector3 = _board.world_pos(id)
	return Vector2(w.x, w.z)


func _index_board() -> void:
	for id in _board.positions.size():
		var a := _xz(id)
		_add_blocker(a, a, 0.8)
		for n in _board.links[id]:
			if n > id:
				_add_blocker(a, _xz(n), 0.45)
		if layout == "wilds":
			# กล้องอยู่ทางใต้ (+z) ของตัวละคร ~8 หน่วย: ต้นไม้ในแถบนี้จะบังตัวละคร
			_add_blocker(a, a + Vector2(0, 5.8), 2.4, true)


## ส่วนของเส้น a-b หนา r ห้ามวางของทับ (จุดเดียว: a == b)
func _add_blocker(a: Vector2, b: Vector2, r: float, cam := false) -> void:
	var grid: Dictionary = _cam_cells if cam else _cells
	var lo := Vector2i(floori((minf(a.x, b.x) - r) / CELL), floori((minf(a.y, b.y) - r) / CELL))
	var hi := Vector2i(floori((maxf(a.x, b.x) + r) / CELL), floori((maxf(a.y, b.y) + r) / CELL))
	for cx in range(lo.x, hi.x + 1):
		for cy in range(lo.y, hi.y + 1):
			var key := Vector2i(cx, cy)
			if not grid.has(key):
				grid[key] = []
			grid[key].append([a, b, r])


## ว่างพอจะวางของรัศมี extra ไหม (ไม่ทับช่อง ทางเดิน บ้าน ต้นไม้ใหญ่)
## tall = ของสูง (ต้นไม้): ต้องไม่อยู่ในแนวสายตากล้องด้วย
func _free(p: Vector2, extra: float, tall := false) -> bool:
	if not _in_area(p):
		return false
	if not _clear_in(_cells, p, extra):
		return false
	return not tall or _clear_in(_cam_cells, p, 0.0)


func _clear_in(grid: Dictionary, p: Vector2, extra: float) -> bool:
	var c := Vector2i(floori(p.x / CELL), floori(p.y / CELL))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for s in grid.get(c + Vector2i(dx, dy), []):
				if Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p) < s[2] + extra:
					return false
	return true


func _in_area(p: Vector2) -> bool:
	if layout == "village":
		return absf(p.x) < TERRACE_EDGE_X - 0.4 and p.y > CLIFF_EDGE_Z + 0.4 and p.y < 25.0
	return p.x > _min.x - 10.0 and p.x < _max.x + 10.0 and p.y > _min.y - 10.0 and p.y < _max.y + 10.0


# ================================================================ แสง / ท้องฟ้า / หมอก (โทนมืดมน)
func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.17, 0.2)
	sky_mat.sky_horizon_color = Color(0.36, 0.42, 0.42)
	sky_mat.ground_horizon_color = Color(0.25, 0.3, 0.28)
	sky_mat.ground_bottom_color = Color(0.06, 0.08, 0.07)
	sky_mat.sun_angle_max = 15.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.42, 0.42)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 1.1
	env.glow_strength = 1.15
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 0.75
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(0, 0.0)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(4, 0.8)
	env.set_glow_level(5, 0.6)
	env.ssao_enabled = true
	env.ssao_intensity = 2.4
	env.ssil_enabled = true
	# หมอกหนาอมเขียวเทา: ในเงายังเห็นหมอกจาง ๆ แดดที่ลอดลงมากลายเป็นลำแสง
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.032
	env.volumetric_fog_albedo = Color(0.6, 0.7, 0.66)
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_ambient_inject = 0.18
	env.fog_enabled = true # ไกล ๆ จมหายในหมอก
	env.fog_light_color = Color(0.22, 0.29, 0.29)
	env.fog_density = 0.014
	env.fog_aerial_perspective = 0.3
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.9
	env.adjustment_contrast = 1.12
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	_env = env

	var sun := DirectionalLight3D.new() # แดดเย็นต่ำ ๆ ใกล้ค่ำ
	sun.light_color = SUN_COLOR
	sun.light_energy = 1.5
	sun.light_volumetric_fog_energy = 2.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.3
	sun.directional_shadow_max_distance = 50.0
	sun.rotation_degrees = Vector3(-38, -35, 0)
	add_child(sun)
	var fill := DirectionalLight3D.new() # แสงฟ้าอมเขียวด้านเงา
	fill.light_color = Color(0.5, 0.75, 0.8)
	fill.light_energy = 0.22
	fill.light_volumetric_fog_energy = 0.0
	fill.rotation_degrees = Vector3(-35, 150, 0)
	add_child(fill)

	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SceneLighting.POST_FX_SHADER
	var fx := ShaderMaterial.new()
	fx.shader = sh
	fx.set_shader_parameter("vignette", 0.9)
	fx.set_shader_parameter("shadow_tint", Vector3(0.82, 0.97, 1.05))
	fx.set_shader_parameter("light_tint", Vector3(1.1, 1.0, 0.85))
	rect.material = fx
	layer.add_child(rect)


## ร่มไม้มองไม่เห็น (ทำเงาอย่างเดียว) ลอยเหนือฉาก: แดดตกเป็นดวง ๆ แบบแสงลอดใบไม้ (~55% เป็นเงา)
func _build_canopy_shadow() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.05
	noise.fractal_octaves = 3
	var src := noise.get_seamless_image(128, 128)
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			img.set_pixel(x, y, Color(0.1, 0.2, 0.1, 1.0 if src.get_pixel(x, y).r > 0.46 else 0.0))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var size := (_max - _min) + Vector2(70, 70)
	m.uv1_scale = Vector3(size.x / 5.7, size.y / 5.7, 1) # ปื้นแดด/เงา ~ครึ่งช่องถึง 1 ช่อง
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	mi.mesh = plane
	mi.material_override = m
	var c := (_min + _max) / 2.0
	mi.position = Vector3(c.x - 6, 11.0, c.y + 6)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(mi)


# ================================================================ พื้น / ทางเดิน
func _build_ground() -> void:
	var c := (_min + _max) / 2.0
	var size := (_max - _min) + Vector2(70, 70)
	add_child(MeshFactory.box(Vector3(size.x, 0.4, size.y), Vector3(c.x, -0.2, c.y), MeshFactory.mat("grass", Color(0.62, 0.72, 0.55))))
	# หย่อมหญ้า/ดินชื้นสีเข้มอ่อนสลับกัน
	var patches := clampi(int((_max - _min).length() * 1.5), 26, 160)
	for i in patches:
		var p := Vector3(_rng.randf_range(_min.x - 6, _max.x + 6), 0.004 + (i % 40) * 0.0003, _rng.randf_range(_min.y - 4, _max.y + 4))
		var patch := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(_rng.randf_range(1.2, 3.2), _rng.randf_range(1.0, 2.4))
		patch.mesh = plane
		var tint := Color(0.55, 0.65, 0.35) if i % 3 == 0 else Color(0.25, 0.33, 0.25)
		var key := "patch%d" % (i % 3)
		if not _mats.has(key):
			var m := MeshFactory.mat("grass", tint)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.5
			_mats[key] = m
		patch.material_override = _mats[key]
		patch.position = p
		patch.rotation.y = _rng.randf() * TAU
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(patch)


## ทางดินตามเส้นเชื่อมช่อง + ลานดินใต้ทุกช่อง
func _build_paths() -> void:
	var dirt := _tex_mat("dirt", Color(0.85, 0.85, 0.85))
	for a in _board.positions.size():
		var pa: Vector3 = _board.world_pos(a)
		var pad := MeshFactory.box(Vector3(1.25, 0.04, 1.25), Vector3(pa.x, 0.01, pa.z), dirt)
		pad.rotation.y = _rng.randf_range(-0.12, 0.12)
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pad)
		for b in _board.links[a]:
			if b < a:
				continue
			var pb: Vector3 = _board.world_pos(b)
			var mid := (pa + pb) / 2.0
			var d := pb - pa
			var seg := MeshFactory.box(Vector3(Vector2(d.x, d.z).length(), 0.03, 0.62), Vector3(mid.x, 0.012, mid.z), dirt)
			seg.rotation.y = -atan2(d.z, d.x)
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(seg)


# ================================================================ แผนที่ 1: หมู่บ้านในหุบ
func _build_village_map() -> void:
	_build_terraces()
	_build_lake_backdrop()
	for g in _board.goals:
		_shrine(_board.world_pos(g), signf(_board.positions[g].x))
	for spec in [[Vector3(-3.7, 0, 12.6), 0.85], [Vector3(3.8, 0, 13.4), 0.75], [Vector3(-5.2, 0, 2.7), 0.8], [Vector3(5.25, 0, 2.9), 0.7]]:
		_hut(spec[0], spec[1], Color(0.85, 0.82, 0.75))
	for p in [Vector3(-2.2, 0, 16.0), Vector3(2.2, 0, 11.0), Vector3(-2.8, 0, 6.3), Vector3(2.8, 0, 6.3), Vector3(-1.9, 0, 1.2), Vector3(1.9, 0, 3.4), Vector3(0.0, 0, 20.0)]:
		if _free(Vector2(p.x, p.z), 0.35):
			_lantern(p)
	# ต้นใหญ่ริมกระดาน (มีต้นตายปน)
	var spots := [
		Vector3(-4.6, 0, 8.2), Vector3(4.7, 0, 9.6), Vector3(-4.9, 0, -1.2), Vector3(4.6, 0, -1.4),
		Vector3(-3.4, 0, 18.6), Vector3(3.5, 0, 17.2), Vector3(-5.4, 0, 15.6), Vector3(5.6, 0, 6.6),
	]
	for i in spots.size():
		var p: Vector3 = spots[i]
		if not _free(Vector2(p.x, p.z), 0.5):
			continue
		if i % 3 == 2:
			_dead_tree(p, _rng.randf_range(1.0, 1.3))
		else:
			_tree(p, _rng.randf_range(1.0, 1.35))
		_add_blocker(Vector2(p.x, p.z), Vector2(p.x, p.z), 0.6)
	for side in [-1.0, 1.0]:
		for i in 10:
			_tree(Vector3(side * _rng.randf_range(TERRACE_EDGE_X + 1.0, 13.0), 1.25, _rng.randf_range(-2.0, 25.0)), _rng.randf_range(1.1, 1.7))
	# ต้นไม้หน้ากล้องขอบจอล่าง (เบลอจาก tilt-shift)
	for p in [Vector3(-5.2, 0, 23.0), Vector3(5.4, 0, 24.0)]:
		_tree(p, 1.25)


func _build_terraces() -> void:
	var stone := MeshFactory.mat("stone", Color(0.5, 0.52, 0.48))
	var grass := MeshFactory.mat("grass", Color(0.62, 0.74, 0.52))
	for side in [-1.0, 1.0]:
		var z := -3.0
		while z < 26.0:
			var length := _rng.randf_range(1.4, 2.4)
			var edge: float = TERRACE_EDGE_X + _rng.randf_range(-0.35, 0.35)
			var h := _rng.randf_range(1.0, 1.5)
			_block(Vector3(12.0, h, length + 0.05), Vector3(side * (edge + 6.0), h / 2.0, z + length / 2.0), stone, grass)
			if _rng.randf() < 0.75:
				_fence_post(Vector3(side * (edge + 0.25), h, z + length / 2.0))
			z += length
	var x := -18.0
	while x < 18.0:
		var length := _rng.randf_range(1.5, 2.6)
		var h := _rng.randf_range(1.9, 2.6)
		_block(Vector3(length + 0.05, h, 10.0), Vector3(x + length / 2.0, h / 2.0, CLIFF_EDGE_Z + _rng.randf_range(-0.4, 0.3) - 5.0), stone, grass)
		x += length
	for side in [-1.0, 1.0]:
		var z0: float = 15.5 if side < 0 else 9.0
		for i in 5:
			var hh := 0.24 * (i + 1)
			add_child(MeshFactory.box(Vector3(0.4, hh, 1.0), Vector3(side * (TERRACE_EDGE_X - 0.2 - (4 - i) * 0.36), hh / 2.0, z0), stone))


func _block(size: Vector3, center: Vector3, side_mat: Material, top_mat: Material) -> void:
	add_child(MeshFactory.box(size, center, side_mat))
	add_child(MeshFactory.box(Vector3(size.x + 0.12, 0.14, size.z + 0.12), Vector3(center.x, center.y + size.y / 2.0, center.z), top_mat))


func _fence_post(top: Vector3) -> void:
	var wood := MeshFactory.mat("wood", Color(0.45, 0.38, 0.32))
	add_child(MeshFactory.box(Vector3(0.09, 0.55, 0.09), top + Vector3(0, 0.27, 0), wood))
	add_child(MeshFactory.box(Vector3(0.05, 0.05, 1.2), top + Vector3(0, 0.42, 0), wood))
	add_child(MeshFactory.box(Vector3(0.05, 0.05, 1.2), top + Vector3(0, 0.22, 0), wood))


## ฉากไกลของแผนที่ 1: ทะเลสาบมืด + เนินเขาเงาดำ + ป่าบนหน้าผาด้านหลัง
func _build_lake_backdrop() -> void:
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.12, 0.2, 0.22)
	water.metallic = 0.4
	water.roughness = 0.1
	add_child(MeshFactory.box(Vector3(160, 0.1, 80), Vector3(0, 0.6, -55), water))
	var hill := MeshFactory.mat("grass", Color(0.25, 0.32, 0.3))
	for spec in [[Vector3(14, 0, -34), 9.0, 12.0], [Vector3(-20, 0, -40), 12.0, 9.0], [Vector3(2, 0, -48), 7.0, 6.0]]:
		var m := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.8
		cone.bottom_radius = spec[1]
		cone.height = spec[2]
		cone.radial_segments = 10
		m.mesh = cone
		m.material_override = hill
		m.position = spec[0] + Vector3(0, spec[2] / 2.0, 0)
		add_child(m)
	for i in 22:
		var p := Vector3(_rng.randf_range(-16, 16), 2.2, _rng.randf_range(-9, CLIFF_EDGE_Z - 0.8))
		if i % 5 == 0:
			_dead_tree(p, _rng.randf_range(1.1, 1.6))
		else:
			_tree(p, _rng.randf_range(1.0, 1.6))


## ศาลหินเส้นชัย: ประตูหินมีลูกแก้วเรืองแสงลอยอยู่
func _shrine(p: Vector3, side: float) -> void:
	var stone := MeshFactory.mat("stone", Color(0.7, 0.72, 0.75))
	var c := p + Vector3(side * 0.2, 0, -0.55)
	for dx in [-0.38, 0.38]:
		add_child(MeshFactory.box(Vector3(0.16, 1.15, 0.16), c + Vector3(dx, 0.57, 0), stone))
	add_child(MeshFactory.box(Vector3(1.05, 0.14, 0.24), c + Vector3(0, 1.2, 0), stone))
	add_child(MeshFactory.box(Vector3(0.85, 0.08, 0.2), c + Vector3(0, 1.04, 0), stone))
	var orb := _sphere(0.15, c + Vector3(0, 0.62, 0), MeshFactory.glow_mat(Color(0.45, 0.85, 1.0), 4.5))
	add_child(orb)
	var bob := orb.create_tween().set_loops()
	bob.tween_property(orb, "position:y", c.y + 0.72, 1.2).set_trans(Tween.TRANS_SINE)
	bob.tween_property(orb, "position:y", c.y + 0.62, 1.2).set_trans(Tween.TRANS_SINE)
	var ring := _torus(0.5, 0.56, p + Vector3(0, 0.01, 0), MeshFactory.glow_mat(Color(0.45, 0.85, 1.0), 2.0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	_light(c + Vector3(0, 0.8, 0.3), Color(0.5, 0.85, 1.0), 1.6, 2.8, false)
	_add_blocker(Vector2(c.x, c.z), Vector2(c.x, c.z), 0.8)
	_label("WAYSTONE", c + Vector3(0, 1.65, 0), Color(0.6, 0.9, 1.0))


# ================================================================ แผนที่ 2: ป่าลึก
func _build_wilds_map() -> void:
	_camp(_board.world_pos(_board.start_tile))
	for id in _board.colonies:
		var info: Dictionary = _board.colonies[id]
		var out: Vector2 = info.out
		_hamlet(_board.world_pos(id), Vector3(out.x, 0, out.y), info)
	_hollow_throne(_board.world_pos(_board.citadel_tile))
	# ตะเกียงริมทางทุก ๆ ~10 ช่อง
	for road in _board.roads:
		for i in range(5, road.size() - 3, 10):
			var a := _xz(road[i])
			var b := _xz(road[i + 1])
			var side := Vector2(-(b - a).y, (b - a).x).normalized() * 0.85
			var p := a + side * (1 if i % 20 == 5 else -1)
			if _free(p, 0.2):
				_lantern(Vector3(p.x, 0, p.y))
	_fill_forest()


## ป่าเต็มพื้นที่ว่าง: ต้นไม้ใหญ่ ต้นตาย พุ่มไม้ (เว้นทางเดิน)
func _fill_forest() -> void:
	var step := 2.3
	var x := _min.x - 10.0
	while x < _max.x + 10.0:
		var z := _min.y - 10.0
		while z < _max.y + 10.0:
			var p := Vector2(x + _rng.randf_range(-0.9, 0.9), z + _rng.randf_range(-0.9, 0.9))
			z += step
			if not _free(p, 0.7):
				continue
			var at := Vector3(p.x, 0, p.y)
			if not _clear_in(_cam_cells, p, 0.0): # แนวสายตากล้อง: ได้แค่พุ่มเตี้ย
				if _rng.randf() < 0.35:
					_bush(at)
				continue
			var roll := _rng.randf()
			if roll < 0.72:
				_tree(at, _rng.randf_range(0.95, 1.45))
			elif roll < 0.85:
				_dead_tree(at, _rng.randf_range(0.95, 1.35))
			else:
				_bush(at)
		x += step


## ค่ายเริ่มต้น: กองไฟ เต็นท์ 2 หลัง ขอนไม้นั่ง
func _camp(p: Vector3) -> void:
	var c := p + Vector3(0, 0, 1.6)
	_campfire(c)
	var cloth := MeshFactory.mat("wood", Color(0.7, 0.62, 0.5))
	for side in [-1.0, 1.0]:
		var tent := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(1.0, 0.8, 1.2)
		tent.mesh = prism
		tent.material_override = cloth
		tent.position = c + Vector3(side * 1.4, 0.4, -0.2)
		tent.rotation.y = side * 0.4
		add_child(tent)
		_add_blocker(Vector2(tent.position.x, tent.position.z), Vector2(tent.position.x, tent.position.z), 0.8)
	_log(c + Vector3(0, 0, 0.7), 0.0)
	_label("OLD CAMP", c + Vector3(0, 1.3, 0.2), Color(1.0, 0.8, 0.55)) # ลอยเหนือกองไฟ ไม่บังช่องเดิน


func _campfire(c: Vector3) -> void:
	var stone := MeshFactory.mat("stone", Color(0.5, 0.5, 0.48))
	for i in 7:
		var a := TAU * i / 7.0
		add_child(_sphere(0.09, c + Vector3(cos(a) * 0.3, 0.04, sin(a) * 0.3), stone))
	for k in 2:
		var flame := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.2 if k == 0 else 0.12
		cone.height = 0.5 if k == 0 else 0.35
		cone.radial_segments = 7
		flame.mesh = cone
		flame.material_override = MeshFactory.glow_mat(Color(1.0, 0.45, 0.12) if k == 0 else Color(1.0, 0.85, 0.4), 4.0 + k)
		flame.position = c + Vector3(0, cone.height / 2.0, 0)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flame)
		var t := flame.create_tween().set_loops()
		t.tween_property(flame, "scale", Vector3(1.1, 0.85, 1.1), 0.2).set_trans(Tween.TRANS_SINE)
		t.tween_property(flame, "scale", Vector3(0.92, 1.15, 0.92), 0.2).set_trans(Tween.TRANS_SINE)
	_light(c + Vector3(0, 0.6, 0), Color(1.0, 0.55, 0.25), 2.4, 4.5, true)
	_add_blocker(Vector2(c.x, c.z), Vector2(c.x, c.z), 0.6)


## หมู่บ้านที่ถูกยึด (โคโลนีเดิม): กระท่อม + ของตกแต่งตามชนิด + ป้ายชื่อ
func _hamlet(p: Vector3, out: Vector3, info: Dictionary) -> void:
	var look: Dictionary = KIND_LOOK.get(info.kind, KIND_LOOK.farm)
	var c := p + out * 2.6
	var side := Vector3(-out.z, 0, out.x)
	_hut(c + side * 0.9, 0.8, look.roof)
	_hut(c - side * 1.0 + out * 0.6, 0.65, look.roof)
	_light(p + Vector3(0, 1.4, -0.4), look.light, 1.6, 4.0, true)
	_label(info.name, p + Vector3(0, 2.1, -0.4), info.color)
	match info.kind:
		"farm": # กองฟาง + ฟักทอง
			for i in 3:
				var hp := c + out * 1.6 + side * (i - 1) * 0.9
				add_child(MeshFactory.cylinder(0.32, 0.5, hp + Vector3(0, 0.25, 0), _tex_mat("straw", Color(1, 1, 1))))
				add_child(_sphere(0.14, hp + Vector3(0.45, 0.1, 0.3), MeshFactory.glow_mat(Color(1.0, 0.5, 0.1), 0.6)))
		"ice": # หิมะเป็นหย่อม ๆ + ต้นไม้ขาวซีด
			var snow := StandardMaterial3D.new()
			snow.albedo_color = Color(0.85, 0.9, 1.0)
			snow.roughness = 0.6
			for i in 6:
				var sp := c + Vector3(_rng.randf_range(-2.5, 2.5), 0.02, _rng.randf_range(-2.5, 2.5))
				var patch := MeshFactory.cylinder(_rng.randf_range(0.5, 1.1), 0.03, sp, snow)
				patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(patch)
			for i in 3:
				_tree(c + out * 2.0 + side * (i - 1) * 1.6, 1.2, look.leaf)
		"rock": # วงหินตั้ง
			var stone := MeshFactory.mat("stone", Color(0.6, 0.6, 0.58))
			for i in 5:
				var a := TAU * i / 5.0
				var sp := c + out * 1.4 + Vector3(cos(a), 0, sin(a)) * 1.0
				var s := MeshFactory.box(Vector3(0.3, _rng.randf_range(0.7, 1.2), 0.22), sp + Vector3(0, 0.45, 0), stone)
				s.rotation = Vector3(_rng.randf_range(-0.1, 0.1), a, _rng.randf_range(-0.08, 0.08))
				add_child(s)
		"jungle": # เห็ดยักษ์เรืองแสง + บึงน้ำ
			var bog := StandardMaterial3D.new()
			bog.albedo_color = Color(0.1, 0.18, 0.12)
			bog.roughness = 0.05
			bog.metallic = 0.3
			add_child(MeshFactory.cylinder(1.2, 0.03, c + out * 1.6 + Vector3(0, 0.02, 0), bog))
			for i in 4:
				_mushroom(c + side * (i - 1.5) * 0.9 + out * 0.4, _rng.randf_range(1.8, 3.0))
		"lava": # กระถางไฟ + ต้นไม้ไหม้เกรียม
			for i in 2:
				var bp := c + side * (i * 2 - 1) * 1.6 + out * 0.6
				add_child(MeshFactory.cylinder(0.18, 0.5, bp + Vector3(0, 0.25, 0), MeshFactory.mat("stone", Color(0.4, 0.38, 0.36))))
				_campfire(bp + Vector3(0, 0.5, 0))
			for i in 3:
				_dead_tree(c + out * 2.2 + side * (i - 1) * 1.7, 1.3, Color(0.3, 0.24, 0.22))
	_add_blocker(Vector2(c.x, c.z), Vector2(c.x, c.z), 2.0)


## บัลลังก์ของบอสใหญ่: ต้นไม้ตายยักษ์ ลูกไฟสีม่วง วงเสาหิน
func _hollow_throne(p: Vector3) -> void:
	var c := p + Vector3(0, 0, -2.6)
	_dead_tree(c, 3.2, Color(0.35, 0.3, 0.38))
	var stone := MeshFactory.mat("stone", Color(0.45, 0.43, 0.5))
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		var sp := p + Vector3(cos(a) * 2.4, 0, sin(a) * 2.0 - 1.0)
		if not _free(Vector2(sp.x, sp.z), 0.0) and i != 0:
			continue
		add_child(MeshFactory.box(Vector3(0.32, 1.4, 0.32), sp + Vector3(0, 0.7, 0), stone))
		add_child(_sphere(0.12, sp + Vector3(0, 1.55, 0), MeshFactory.glow_mat(Color(0.75, 0.35, 1.0), 4.0)))
	for i in 5:
		var orb := _sphere(0.18, c + Vector3(_rng.randf_range(-1.6, 1.6), _rng.randf_range(3.0, 5.0), _rng.randf_range(-0.8, 0.8)), MeshFactory.glow_mat(Color(0.75, 0.35, 1.0), 5.0))
		add_child(orb)
		var bob := orb.create_tween().set_loops()
		bob.tween_property(orb, "position:y", orb.position.y + 0.3, 1.5 + i * 0.2).set_trans(Tween.TRANS_SINE)
		bob.tween_property(orb, "position:y", orb.position.y, 1.5 + i * 0.2).set_trans(Tween.TRANS_SINE)
	_light(c + Vector3(0, 3.0, 1.5), Color(0.7, 0.35, 1.0), 3.0, 9.0, true)
	_label("HOLLOW THRONE", p + Vector3(0, 2.4, -0.6), Color(0.85, 0.55, 1.0))
	_add_blocker(Vector2(c.x, c.z), Vector2(c.x, c.z), 2.5)


## รถเข็นพ่อค้าเร่ (หันตามแกน x ตอน rotation.y = 0) ใช้แทนยานพ่อค้าในแผนที่ 2
static func make_merchant_cart(color: Color, title: String) -> Node3D:
	var root := Node3D.new()
	var wood := MeshFactory.mat("wood", Color(0.6, 0.48, 0.36))
	root.add_child(MeshFactory.box(Vector3(1.1, 0.35, 0.6), Vector3(0, 0.42, 0), wood))
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = color.darkened(0.2)
	cloth.roughness = 0.9
	var cover := MeshFactory.cylinder(0.32, 1.0, Vector3(0, 0.62, 0), cloth)
	cover.rotation.z = PI / 2.0
	(cover.mesh as CylinderMesh).radial_segments = 12
	root.add_child(cover)
	var dark := MeshFactory.mat("wood", Color(0.35, 0.28, 0.22))
	for dx in [-0.32, 0.32]:
		for dz in [-0.34, 0.34]:
			var wheel := MeshFactory.cylinder(0.22, 0.06, Vector3(dx, 0.22, dz), dark)
			wheel.rotation.x = PI / 2.0
			root.add_child(wheel)
	root.add_child(MeshFactory.box(Vector3(0.6, 0.04, 0.04), Vector3(0.85, 0.32, 0), dark))
	root.add_child(MeshFactory.box(Vector3(0.12, 0.14, 0.12), Vector3(0.6, 0.95, 0), MeshFactory.glow_mat(LANTERN_COLOR, 3.0)))
	var light := OmniLight3D.new()
	light.light_color = LANTERN_COLOR
	light.light_energy = 1.2
	light.omni_range = 2.5
	light.position = Vector3(0.6, 1.0, 0.2)
	root.add_child(light)
	var label := Label3D.new()
	label.text = title
	label.font_size = 40
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	label.outline_size = 12
	label.position = Vector3(0, 1.4, 0)
	root.add_child(label)
	return root


# ================================================================ สิ่งปลูกสร้าง / ต้นไม้
func _hut(pos: Vector3, r: float, roof_tint: Color) -> void:
	var h := 1.0 * r / 0.8
	var wall := MeshFactory.cylinder(r, h, pos + Vector3(0, h / 2.0, 0), _tex_mat("planks", Color(0.8, 0.8, 0.8)))
	(wall.mesh as CylinderMesh).radial_segments = 14
	add_child(wall)
	var straw := _tex_mat("straw", roof_tint * Color(0.8, 0.8, 0.8))
	for l in [[r * 1.5, r * 0.95, h * 0.55, h], [r * 1.15, r * 0.6, h * 0.5, h * 1.4], [r * 0.75, 0.05, h * 0.6, h * 1.8]]:
		var roof := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.bottom_radius = l[0]
		cone.top_radius = l[1]
		cone.height = l[2]
		cone.radial_segments = 14
		roof.mesh = cone
		roof.material_override = straw
		roof.position = pos + Vector3(0, l[3] + l[2] / 2.0 - 0.05, 0)
		add_child(roof)
	var front := pos + Vector3(0, 0, r - 0.02)
	add_child(MeshFactory.box(Vector3(0.36, h * 0.72, 0.08), front + Vector3(0, h * 0.36, 0), MeshFactory.mat("wood", Color(0.35, 0.26, 0.2))))
	for dx in [-0.5, 0.5]:
		var w := MeshFactory.box(Vector3(0.2, 0.18, 0.06), pos + Vector3(dx * r, h * 0.62, r * 0.88), MeshFactory.glow_mat(LANTERN_COLOR, 3.0))
		w.rotation.y = -dx * 0.9
		add_child(w)
	_light(front + Vector3(0, h * 0.6, 0.4), LANTERN_COLOR, 1.2, 2.8, true)
	add_child(MeshFactory.cylinder(0.16, 0.34, pos + Vector3(r + 0.15, 0.17, r * 0.4), MeshFactory.mat("wood", Color(0.55, 0.45, 0.35))))
	_add_blocker(Vector2(pos.x, pos.z), Vector2(pos.x, pos.z), r * 1.6)


func _lantern(pos: Vector3) -> void:
	var wood := MeshFactory.mat("wood", Color(0.45, 0.38, 0.32))
	add_child(MeshFactory.box(Vector3(0.08, 1.1, 0.08), pos + Vector3(0, 0.55, 0), wood))
	add_child(MeshFactory.box(Vector3(0.3, 0.05, 0.05), pos + Vector3(0.11, 1.08, 0), wood))
	add_child(MeshFactory.box(Vector3(0.14, 0.18, 0.14), pos + Vector3(0.22, 0.93, 0), MeshFactory.glow_mat(LANTERN_COLOR, 3.6)))
	_light(pos + Vector3(0.22, 0.9, 0.1), LANTERN_COLOR, 1.1, 2.6, true)
	_add_blocker(Vector2(pos.x, pos.z), Vector2(pos.x, pos.z), 0.3)


func _tree(pos: Vector3, s: float, leaf_tint := Color(1, 1, 1)) -> void:
	var yaw := _rng.randf() * TAU
	_trunks.append([Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), pos + Vector3(0, 0.85 * s, 0)), Color(0.85, 0.8, 0.75)])
	var base := Color(0.3, 0.45, 0.27).lerp(Color(0.2, 0.32, 0.24), _rng.randf()) * leaf_tint
	for b in [[Vector3(0, 2.0, 0), 0.95], [Vector3(0.55, 2.3, 0.15), 0.7], [Vector3(-0.55, 2.25, -0.1), 0.72], [Vector3(0.1, 2.75, -0.15), 0.65], [Vector3(-0.2, 1.75, 0.45), 0.6]]:
		var r: float = b[1] * s
		var off: Vector3 = Basis(Vector3.UP, yaw) * (b[0] * s)
		var col := base.lerp(base.lightened(0.15), _rng.randf())
		_leaves.append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(r, r * 0.85, r)), pos + off), col])


## ต้นไม้ตาย: ลำต้นเปลือย กิ่งแห้งชี้ออก 4-5 กิ่ง
func _dead_tree(pos: Vector3, s: float, bark := Color(0.45, 0.42, 0.42)) -> void:
	_trunks.append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s * 0.8, s * 1.1, s * 0.8)), pos + Vector3(0, 0.93 * s, 0)), bark])
	var n := _rng.randi_range(4, 5)
	for i in n:
		var yaw := TAU * i / n + _rng.randf_range(-0.3, 0.3)
		var tilt := _rng.randf_range(0.6, 1.1)
		var length := _rng.randf_range(0.7, 1.1) * s
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt) * Basis.from_scale(Vector3(s * 0.7, length, s * 0.7))
		var start := pos + Vector3(0, _rng.randf_range(1.1, 1.8) * s, 0)
		_branches.append([Transform3D(basis, start + basis.y * 0.5), bark])


func _bush(at: Vector3) -> void:
	var r := _rng.randf_range(0.35, 0.6)
	_leaves.append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(r * 1.2, r * 0.75, r)), at + Vector3(0, r * 0.4, 0)), Color(0.24, 0.36, 0.25)])


func _mushroom(at: Vector3, s: float) -> void:
	var stem := StandardMaterial3D.new()
	stem.albedo_color = Color(0.75, 0.72, 0.65)
	add_child(MeshFactory.cylinder(0.05 * s, 0.35 * s, at + Vector3(0, 0.17 * s, 0), stem))
	var cap := _sphere(0.16 * s, at + Vector3(0, 0.36 * s, 0), MeshFactory.glow_mat(Color(0.35, 0.95, 0.85), 1.6))
	cap.scale = Vector3(1, 0.5, 1)
	add_child(cap)
	if s > 1.5:
		_light(at + Vector3(0, 0.4 * s, 0), Color(0.4, 1.0, 0.85), 0.8, 2.0, false)


func _log(at: Vector3, yaw: float) -> void:
	var l := MeshFactory.cylinder(0.12, 0.9, at + Vector3(0, 0.12, 0), MeshFactory.mat("wood", Color(0.45, 0.36, 0.28)))
	l.rotation = Vector3(0, yaw, PI / 2.0)
	add_child(l)


## สร้าง MultiMesh ของต้นไม้ทั้งหมดครั้งเดียว
func _flush_trees() -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.26
	trunk.height = 1.7
	trunk.radial_segments = 8
	var branch := CylinderMesh.new()
	branch.top_radius = 0.025
	branch.bottom_radius = 0.07
	branch.height = 1.0
	branch.radial_segments = 5
	var leaf := SphereMesh.new()
	leaf.radius = 1.0
	leaf.height = 2.0
	leaf.radial_segments = 12
	leaf.rings = 6
	var bark := MeshFactory.mat("wood", Color(1, 1, 1))
	bark.vertex_color_use_as_albedo = true
	var leaf_mat := _tex_mat("leaf", Color(1, 1, 1)).duplicate()
	leaf_mat.vertex_color_use_as_albedo = true
	leaf_mat.uv1_scale = Vector3(1.5, 1.5, 1.5)
	_multimesh(trunk, bark, _trunks)
	_multimesh(branch, bark, _branches)
	_multimesh(leaf, leaf_mat, _leaves)


func _multimesh(mesh: Mesh, mat: Material, items: Array) -> void:
	if items.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_color(i, items[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)


# ================================================================ ของตกแต่งเล็ก: หิน หญ้า เห็ด ดอกไม้ ขอนไม้
func _build_props() -> void:
	var area := (_max - _min).x * (_max - _min).y if layout == "wilds" else 300.0
	var target := clampi(int(area / 9.0), 150, 650)
	var placed := 0
	var tries := 0
	while placed < target and tries < target * 40:
		tries += 1
		var p: Vector2
		if layout == "village":
			p = Vector2(_rng.randf_range(-6.2, 6.2), _rng.randf_range(-2.0, 22.0))
		else:
			p = Vector2(_rng.randf_range(_min.x - 3, _max.x + 3), _rng.randf_range(_min.y - 3, _max.y + 3))
		if not _free(p, 0.0):
			continue
		var at := Vector3(p.x, 0, p.y)
		match placed % 12:
			0, 5: _rock(at)
			3: _mushroom(at, _rng.randf_range(0.6, 1.1))
			7: _flowers(at)
			11:
				if placed % 48 == 11:
					_log(at, _rng.randf() * TAU)
				else:
					_tuft(at, _rng.randf_range(0.4, 0.6))
			_: _tuft(at, _rng.randf_range(0.3, 0.6))
		placed += 1


func _rock(at: Vector3) -> void:
	var r := _rng.randf_range(0.12, 0.3)
	var m := _sphere(r, at + Vector3(0, r * 0.25, 0), MeshFactory.mat("stone", Color(0.55, 0.57, 0.53)))
	(m.mesh as SphereMesh).radial_segments = 7
	(m.mesh as SphereMesh).rings = 4
	m.scale = Vector3(1.0, 0.6, 0.85)
	m.rotation.y = _rng.randf() * TAU
	add_child(m)


func _flowers(at: Vector3) -> void:
	var color: Color = [Color(0.7, 0.85, 1.0), Color(0.85, 0.7, 1.0), Color(0.95, 0.95, 0.85)][_rng.randi() % 3]
	var key := "petal" + color.to_html()
	if not _mats.has(key):
		_mats[key] = MeshFactory.glow_mat(color, 0.35)
	_tuft(at, 0.3)
	for i in 4:
		var f := MeshFactory.box(Vector3.ONE * 0.05, at + Vector3(_rng.randf_range(-0.16, 0.16), _rng.randf_range(0.12, 0.24), _rng.randf_range(-0.16, 0.16)), _mats[key])
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)


## กอหญ้า = ภาพพิกเซล 2 แผ่นไขว้กัน
func _tuft(at: Vector3, size: float) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = _rng.randf() * TAU
	add_child(root)
	var mat: Material = _tuft_mat(_rng.randi() % 3)
	for k in 2:
		var q := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(size, size)
		q.mesh = quad
		q.material_override = mat
		q.position.y = size / 2.0
		q.rotation.y = k * PI / 2.0
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(q)


# ================================================================ อนุภาค: หิ่งห้อย ละออง ใบไม้ร่วง
func _build_particles() -> void:
	var c := (_min + _max) / 2.0
	var half := (_max - _min) / 2.0 + Vector2(4, 4)
	if layout == "village":
		c = Vector2(0, 10.5)
		half = Vector2(6.5, 12.5)
	var density := half.x * half.y / 80.0
	var flies := _particles(clampi(int(density * 90), 120, 900), 8.0, Vector3(half.x, 1.0, half.y), Vector3(c.x, 1.0, c.y), WISP_COLOR, 0.045, 3.5)
	flies.gravity = Vector3(0, 0.03, 0)
	flies.initial_velocity_max = 0.2
	var motes := _particles(clampi(int(density * 60), 80, 600), 10.0, Vector3(half.x, 1.4, half.y), Vector3(c.x, 1.6, c.y), Color(0.9, 0.9, 0.8), 0.03, 1.2)
	motes.gravity = Vector3(0, 0.01, 0)
	var leaves := _particles(clampi(int(density * 25), 30, 250), 8.0, Vector3(half.x, 0.5, half.y), Vector3(c.x, 5.5, c.y), Color(0.45, 0.5, 0.3), 0.07, 0.0)
	leaves.gravity = Vector3(0.15, -0.35, 0)
	leaves.initial_velocity_min = 0.1
	leaves.initial_velocity_max = 0.3


func _particles(amount: int, life: float, extents: Vector3, at: Vector3, color: Color, size: float, glow: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.position = at
	p.direction = Vector3(0.3, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 0.03
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color, 0.0))
	ramp.add_point(0.2, Color(color, 1.0))
	ramp.add_point(0.8, Color(color, 1.0))
	ramp.set_color(ramp.get_point_count() - 1, Color(color, 0.0))
	p.color_ramp = ramp
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	mesh.material = m
	p.mesh = mesh
	p.visibility_aabb = AABB(-extents - Vector3(2, 3, 2), extents * 2.0 + Vector3(4, 6, 4))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


# ================================================================ ตัวช่วย
func _light(pos: Vector3, color: Color, energy: float, light_range: float, flicker: bool) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.position = pos
	add_child(l)
	if flicker:
		l.set_meta("base", energy)
		_torches.append(l)


func _label(text: String, pos: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 48
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	label.outline_size = 12
	label.position = pos
	add_child(label)


static func _sphere(radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	mi.mesh = s
	mi.material_override = material
	mi.position = pos
	return mi


static func _torus(inner: float, outer: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	mi.mesh = t
	mi.material_override = material
	mi.position = pos
	return mi


# ================================================================ เท็กซ์เจอร์พิกเซลสร้างด้วยโค้ด
func _tex_mat(tex_name: String, tint: Color) -> StandardMaterial3D:
	var key := "%s_%s" % [tex_name, tint.to_html()]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _texture(tex_name)
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.roughness = 0.95
	_mats[key] = m
	return m


func _tuft_mat(variant: int) -> StandardMaterial3D:
	var key := "tuft%d" % variant
	if _mats.has(key):
		return _mats[key]
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var base: Color = [Color(0.22, 0.36, 0.2), Color(0.3, 0.42, 0.22), Color(0.2, 0.32, 0.24)][variant]
	var r := RandomNumberGenerator.new()
	r.seed = 99 + variant
	for blade in 16:
		var x0 := r.randf_range(5, 27)
		var height := r.randi_range(10, 30)
		var lean := r.randf_range(-0.35, 0.35)
		for t in height:
			var x := int(x0 + lean * t * t / height)
			if x < 0 or x > 31:
				break
			img.set_pixel(x, 31 - t, base.lerp(Color(0.55, 0.65, 0.35), float(t) / height * 0.7))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	_mats[key] = m
	return m


static func _texture(tex_name: String) -> ImageTexture:
	var n := 16
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var h := _hash(x, y)
			var c := Color.WHITE
			match tex_name:
				"leaf": # กลุ่มใบไม้: เข้ม/กลาง/สว่างเป็นจุด ๆ (สีจริงมาจาก instance color)
					var cluster := _hash(int(x / 3.0), int(y / 3.0))
					c = Color(0.55, 0.6, 0.55).lerp(Color(1.0, 1.0, 0.95), cluster)
					if h > 0.85:
						c = Color(1.25, 1.25, 1.1)
					elif h < 0.12:
						c = Color(0.3, 0.35, 0.3)
				"dirt": # ดินชื้น มีกรวดเล็ก ๆ
					c = Color(0.36, 0.3, 0.22).lerp(Color(0.45, 0.37, 0.27), h)
					if h > 0.92:
						c = Color(0.6, 0.57, 0.5)
				"straw": # ฟางเป็นเส้นแนวตั้ง ซ้อนเป็นชั้นทุก 5 แถว
					c = Color(0.55, 0.45, 0.3).lerp(Color(0.7, 0.58, 0.38), _hash(x, 0))
					if y % 5 == 4:
						c = c.darkened(0.35)
					elif h > 0.85:
						c = c.lightened(0.15)
				"planks": # ไม้กระดานแนวตั้ง
					c = Color(0.45, 0.34, 0.25).lerp(Color(0.55, 0.42, 0.3), _hash(int(x / 4.0), 3))
					if x % 4 == 0:
						c = Color(0.25, 0.18, 0.13)
					elif h > 0.9:
						c = c.darkened(0.2)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _hash(x: int, y: int) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
