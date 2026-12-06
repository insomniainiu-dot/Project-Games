class_name StationWorld
extends Node3D
## ฉากแผนที่ 1: ภายในยานอวกาศที่กำลังเกิดอุบัติเหตุ (ตามแบบแปลน)
## หัวยาน = ห้องคนขับ, ลำตัวล่าง + ห้องเก็บอุปกรณ์ซ้าย/ขวา, ลำตัวบน + ยานหลบหนี 4 ลำ, ปีก 2 ข้าง
## ท้ายยาน (ด้านบนของแปลน) ห้องเครื่องระเบิด ไฟลุกท่วม ควันพวยพุ่ง
## ภายใน: ไฟเตือนสีแดงหมุน, ไฟไหม้เป็นจุด ๆ, ประกายไฟ, ลัง/แผงผนัง/ท่อหล่นกระจัดกระจาย, รอยไหม้บนพื้น
##   var world := StationWorld.new(); add_child(world); world.build(board)

const U := StationBoard.UNIT
const FLOOR_TINT := Color(0.55, 0.5, 0.48)
const TALL_WALL := 1.4   # ผนังด้านเหนือของห้อง (อยู่หลังช่องเดิน ไม่บังกล้อง)
const LOW_WALL := 0.45   # ผนังด้านอื่น ๆ เตี้ยเหมือนตัดโชว์ภายใน

## ส่วนต่าง ๆ ของยาน: [ชื่อ, จุดรูปหลายเหลี่ยม (หน่วยช่องตาราง), สีประจำส่วน, ขอบที่ไม่สร้างผนัง (index)]
## รูปสี่เหลี่ยมเรียงจุด บนซ้าย, บนขวา, ล่างขวา, ล่างซ้าย -> ขอบ 0 บน, 1 ขวา, 2 ล่าง, 3 ซ้าย
var SECTIONS := [
	["upper", PackedVector2Array([Vector2(-3.1, -0.8), Vector2(3.1, -0.8), Vector2(3.1, 6.84), Vector2(-3.1, 6.84)]), Color(0.9, 0.5, 0.3), []],
	["lower", PackedVector2Array([Vector2(-2.45, 6.84), Vector2(2.45, 6.84), Vector2(2.45, 14.36), Vector2(-2.45, 14.36)]), Color(0.4, 0.7, 1.0), [0]],
	["storage_l", PackedVector2Array([Vector2(-3.75, 6.84), Vector2(-2.45, 6.84), Vector2(-2.45, 10.0), Vector2(-3.75, 10.0)]), Color(0.4, 1.0, 0.45), [1]],
	["storage_r", PackedVector2Array([Vector2(2.45, 6.84), Vector2(3.75, 6.84), Vector2(3.75, 10.0), Vector2(2.45, 10.0)]), Color(0.4, 1.0, 0.45), [3]],
	["pod_tl", PackedVector2Array([Vector2(-4.5, -0.5), Vector2(-3.1, -0.5), Vector2(-3.1, 1.8), Vector2(-4.5, 1.8)]), Color(1.0, 0.3, 0.25), [1]],
	["pod_tr", PackedVector2Array([Vector2(3.1, -0.5), Vector2(4.5, -0.5), Vector2(4.5, 1.8), Vector2(3.1, 1.8)]), Color(1.0, 0.3, 0.25), [3]],
	["pod_bl", PackedVector2Array([Vector2(-4.5, 4.5), Vector2(-3.1, 4.5), Vector2(-3.1, 6.84), Vector2(-4.5, 6.84)]), Color(1.0, 0.3, 0.25), [1]],
	["pod_br", PackedVector2Array([Vector2(3.1, 4.5), Vector2(4.5, 4.5), Vector2(4.5, 6.84), Vector2(3.1, 6.84)]), Color(1.0, 0.3, 0.25), [3]],
]
## ประตู (เว้นช่องในผนัง): [ศูนย์กลาง, ครึ่งกว้าง/ครึ่งสูง]
const DOORS := [
	[Vector2(0.08, 6.84), Vector2(1.45, 0.3)],    # ลำตัวล่าง -> ลำตัวบน
	[Vector2(-2.45, 7.6), Vector2(0.3, 0.7)],     # ห้องเก็บอุปกรณ์ซ้าย
	[Vector2(2.45, 7.6), Vector2(0.3, 0.7)],      # ห้องเก็บอุปกรณ์ขวา
	[Vector2(-1.05, 14.36), Vector2(0.5, 0.3)],   # ห้องคนขับ ซ้าย
	[Vector2(0.95, 14.36), Vector2(0.5, 0.3)],    # ห้องคนขับ ขวา
	[Vector2(-3.1, 0.0), Vector2(0.3, 0.6)], [Vector2(3.1, 0.0), Vector2(0.3, 0.6)],   # ยานหลบหนีบน
	[Vector2(-3.1, 5.0), Vector2(0.3, 0.6)], [Vector2(3.1, 5.0), Vector2(0.3, 0.6)],   # ยานหลบหนีล่าง
]

var _rng := RandomNumberGenerator.new()
var _flickers: Array[OmniLight3D] = []
var _time := 0.0


func build(board: StationBoard) -> void:
	_rng.seed = 2077
	SECTIONS.append(["cockpit", _cockpit_poly(), Color(0.4, 0.9, 1.0), [0]])
	_build_environment()
	for s in SECTIONS:
		_build_section(s)
	_build_wings()
	_build_cockpit()
	_build_storage()
	for g in board.goals:
		_build_pod(board.world_pos(g), signf(board.positions[g].x))
	_build_engine_fire()
	_build_wreckage(board)
	_build_alarms()


func _process(delta: float) -> void:
	_time += delta
	for i in _flickers.size(): # ไฟจากเปลวเพลิงวูบวาบ
		var l := _flickers[i]
		l.light_energy = l.get_meta("base") * (0.75 + 0.25 * sin(_time * 13.0 + i * 1.7) + 0.15 * sin(_time * 29.0 + i))


# ================================================================ แสง / บรรยากาศ
func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SpaceWorld.SKY_SHADER
	sky_mat.shader = sh
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.5, 0.5)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.2
	# Bloom ฟุ้งแบบ HD-2D: ของสว่างมีรัศมีนุ่ม ๆ รอบตัว
	env.glow_enabled = true
	env.glow_intensity = 1.1
	env.glow_strength = 1.15
	env.glow_bloom = 0.14
	env.glow_hdr_threshold = 0.75
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(0, 0.0)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(4, 0.8)
	env.set_glow_level(5, 0.6)
	env.ssao_enabled = true
	env.ssao_intensity = 2.0
	env.ssil_enabled = true
	# ควันลอยในยาน: ไฟแต่ละดวงเป็นวงฟุ้ง
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.02
	env.volumetric_fog_albedo = Color(0.7, 0.65, 0.65)
	env.volumetric_fog_anisotropy = 0.3
	env.volumetric_fog_length = 50.0
	env.volumetric_fog_ambient_inject = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.1
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var top := DirectionalLight3D.new() # ไฟเพดานที่ยังเหลือ (หรี่ อมส้ม)
	top.light_color = Color(1.0, 0.85, 0.7)
	top.light_energy = 0.7
	top.light_volumetric_fog_energy = 0.0
	top.shadow_enabled = true
	top.shadow_blur = 1.5
	top.directional_shadow_max_distance = 40.0
	top.rotation_degrees = Vector3(-65, -20, 0)
	add_child(top)

	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh_fx := Shader.new()
	sh_fx.code = SceneLighting.POST_FX_SHADER
	var fx_mat := ShaderMaterial.new()
	fx_mat.shader = sh_fx
	fx_mat.set_shader_parameter("vignette", 0.75) # ขอบจอมืดลึกแบบ diorama
	fx_mat.set_shader_parameter("light_tint", Vector3(1.1, 1.0, 0.85))
	rect.material = fx_mat
	layer.add_child(rect)

	_build_light_shafts()
	_build_dust_motes()


## ลำแสงส่องลงมาเฉียง ๆ ผ่านควัน (จากรอยแตกบนเพดาน/ไฟฉุกเฉินที่ยังติด) แบบแสงลอดใบไม้ในฉาก HD-2D
func _build_light_shafts() -> void:
	var spots := [
		[Vector2(-1.6, 2.2), Color(1.0, 0.78, 0.55)], [Vector2(1.8, 4.6), Color(1.0, 0.7, 0.5)],
		[Vector2(-1.2, 9.0), Color(0.75, 0.9, 1.0)], [Vector2(1.3, 11.8), Color(0.8, 0.9, 1.0)],
		[Vector2(0.2, 16.0), Color(0.6, 0.85, 1.0)],
	]
	for s in spots:
		var light := SpotLight3D.new()
		light.light_color = s[1]
		light.light_energy = 3.0
		light.light_volumetric_fog_energy = 4.0
		light.spot_range = 9.0
		light.spot_angle = 14.0
		light.spot_attenuation = 0.6
		light.shadow_enabled = true
		light.position = StationBoard.to_world(s[0] + Vector2(-1.0, -1.6), 6.5)
		add_child(light)
		light.look_at(StationBoard.to_world(s[0], 0.0))


## ฝุ่น/ละอองเรืองแสงลอยช้า ๆ ทั่วยาน (จับแสงแล้วระยิบ)
func _build_dust_motes() -> void:
	var p := CPUParticles3D.new()
	p.amount = 160
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4.0 * U, 1.2, 9.5 * U)
	p.position = StationBoard.to_world(Vector2(0, 8.5), 1.3)
	p.direction = Vector3(0.3, 1, 0)
	p.spread = 180.0
	p.gravity = Vector3(0, 0.02, 0)
	p.initial_velocity_min = 0.03
	p.initial_velocity_max = 0.12
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.9, 0.7, 0.0))
	ramp.add_point(0.3, Color(1.0, 0.9, 0.7, 0.9))
	ramp.add_point(0.7, Color(1.0, 0.9, 0.7, 0.9))
	ramp.set_color(ramp.get_point_count() - 1, Color(1.0, 0.9, 0.7, 0.0))
	p.color_ramp = ramp
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.03, 0.03)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.emission_enabled = true
	m.emission = Color(1.0, 0.85, 0.6)
	m.emission_energy_multiplier = 2.5
	mesh.material = m
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


# ================================================================ พื้น + ผนังของแต่ละส่วน
func _build_section(s: Array) -> void:
	var poly: PackedVector2Array = s[1]
	var color: Color = s[2]
	var skip: Array = s[3]
	add_child(_prism(poly, 0.0, 0.5, StationTextures.mat("hull", FLOOR_TINT)))
	var centroid := Vector2.ZERO
	for p in poly:
		centroid += p
	centroid /= poly.size()
	var wall_mat := StationTextures.mat("wall", Color(0.8, 0.8, 0.88), 0.3, 0.6)
	var trim := MeshFactory.glow_mat(color, 1.6)
	for i in poly.size():
		if skip.has(i):
			continue
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var mid := (a + b) / 2.0
		var dir := (b - a).normalized()
		var normal := Vector2(-dir.y, dir.x)
		if normal.dot(mid - centroid) < 0:
			normal = -normal
		var tall := normal.y < -0.5
		var h := TALL_WALL if tall else LOW_WALL
		var n := maxi(1, ceili(a.distance_to(b) / 0.5))
		var seg := a.distance_to(b) / n
		for k in n:
			var c := a + dir * seg * (k + 0.5)
			if _in_door(c):
				continue
			var w := MeshFactory.box(Vector3(seg * U + 0.02, h, 0.2), StationBoard.to_world(c + normal * 0.08, h / 2.0), wall_mat)
			w.rotation.y = -atan2(dir.y, dir.x)
			add_child(w)
			var t := MeshFactory.box(Vector3(seg * U + 0.02, 0.06, 0.06), StationBoard.to_world(c - normal * 0.03, h - 0.12), trim)
			t.rotation.y = w.rotation.y
			t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(t)


func _in_door(p: Vector2) -> bool:
	for d in DOORS:
		var c: Vector2 = d[0]
		var h: Vector2 = d[1]
		if absf(p.x - c.x) <= h.x and absf(p.y - c.y) <= h.y:
			return true
	return false


## แท่งปริซึมจากรูปหลายเหลี่ยม (หน่วยช่องตาราง) ผิวบนอยู่ที่ top
func _prism(poly: PackedVector2Array, top: float, thick: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in range(0, idx.size(), 3):
		for j in 3:
			var p := poly[idx[i + j]]
			st.set_normal(Vector3.UP)
			st.add_vertex(StationBoard.to_world(p, top))
	var centroid := Vector2.ZERO
	for p in poly:
		centroid += p
	centroid /= poly.size()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var d := (b - a).normalized()
		var nrm := Vector2(-d.y, d.x)
		if nrm.dot((a + b) / 2.0 - centroid) < 0:
			nrm = -nrm
		var n3 := Vector3(nrm.x, 0, nrm.y)
		var quad := [StationBoard.to_world(a, top), StationBoard.to_world(b, top), StationBoard.to_world(b, top - thick), StationBoard.to_world(a, top - thick)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n3)
			st.add_vertex(quad[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m: Material = mat
	if m is BaseMaterial3D:
		(m as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi


func _cockpit_poly() -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(-2.45, 14.36), Vector2(2.45, 14.36), Vector2(1.3, 17.9)])
	for i in range(1, 8): # หัวยานโค้งมน
		var a := PI * i / 8.0
		pts.append(Vector2(cos(a) * 1.3, 17.9 + sin(a) * 0.6))
	pts.append(Vector2(-1.3, 17.9))
	return pts


# ================================================================ ปีก / ห้องคนขับ / ห้องเก็บของ / ยานหลบหนี
func _build_wings() -> void:
	var mat := StationTextures.mat("hull", Color(0.5, 0.52, 0.6), 0.4, 0.5)
	for side in [-1.0, 1.0]:
		var pts := PackedVector2Array([Vector2(side * 3.1, -0.8), Vector2(side * 6.1, -0.8), Vector2(side * 6.1, -0.2)])
		for i in range(1, 10): # ส่วนโค้ง 1/4 วงรี
			var a := PI / 2.0 * i / 10.0
			pts.append(Vector2(side * (3.1 + cos(a) * 3.0), -0.2 + sin(a) * 3.3))
		pts.append(Vector2(side * 3.1, 3.1))
		if side > 0:
			pts.reverse()
		add_child(_prism(pts, -0.15, 0.35, mat.duplicate()))
		# ไฟปลายปีกกะพริบ + แผลไหม้
		var tip := MeshFactory.glow_mat(Color(1.0, 0.2, 0.15), 3.0)
		var lamp := _sphere(0.12, StationBoard.to_world(Vector2(side * 5.9, -0.5), 0.1), tip)
		add_child(lamp)
		var blink := lamp.create_tween().set_loops()
		blink.tween_property(tip, "emission_energy_multiplier", 0.0, 0.1)
		blink.tween_interval(0.6)
		blink.tween_property(tip, "emission_energy_multiplier", 3.0, 0.1)
		blink.tween_interval(0.3)
		_scorch(Vector2(side * 4.8, 0.8), 1.2)
		_small_fire(Vector2(side * 4.5, 0.5), 0.8)


func _build_cockpit() -> void:
	var c := Vector2(0, 16.6)
	# กระจกหน้าห้องคนขับ (เห็นดาวด้านนอก)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.4, 0.7, 1.0, 0.25)
	glass.emission_enabled = true
	glass.emission = Color(0.3, 0.6, 1.0)
	glass.emission_energy_multiplier = 0.6
	for i in 8:
		var a0 := PI * i / 8.0
		var a1 := PI * (i + 1) / 8.0
		var p0 := Vector2(cos(a0) * 1.3, 17.9 + sin(a0) * 0.6)
		var p1 := Vector2(cos(a1) * 1.3, 17.9 + sin(a1) * 0.6)
		var mid := (p0 + p1) / 2.0
		var pane := MeshFactory.box(Vector3(p0.distance_to(p1) * U + 0.02, 0.5, 0.05), StationBoard.to_world(mid, 0.25), glass)
		pane.rotation.y = -atan2(p1.y - p0.y, p1.x - p0.x)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pane)
	# เก้าอี้นักบิน 2 ตัว + แผงควบคุมที่ช็อตเป็นประกายไฟ
	var seat := _metal(Color(0.3, 0.32, 0.4), 0.3, 0.6)
	for side in [-1.0, 1.0]:
		add_child(MeshFactory.box(Vector3(0.45, 0.35, 0.45), StationBoard.to_world(c + Vector2(side * 0.95, 0.9), 0.18), seat))
		add_child(MeshFactory.box(Vector3(0.45, 0.5, 0.1), StationBoard.to_world(c + Vector2(side * 0.95, 1.15), 0.5), seat))
		var panel := MeshFactory.box(Vector3(0.7, 0.3, 0.35), StationBoard.to_world(c + Vector2(side * 1.25, -0.3), 0.3), _metal(Color(0.4, 0.42, 0.5), 0.5, 0.4))
		panel.rotation.y = side * 0.5
		add_child(panel)
		var screen := MeshFactory.box(Vector3(0.5, 0.04, 0.22), StationBoard.to_world(c + Vector2(side * 1.25, -0.3), 0.47), MeshFactory.glow_mat(Color(1.0, 0.25, 0.2) if side < 0 else Color(0.3, 0.9, 1.0), 2.2))
		screen.rotation.y = side * 0.5
		screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(screen)
	_sparks(c + Vector2(-1.25, -0.3), 0.55)
	_label("COCKPIT", Vector2(0, 14.6), Color(0.6, 0.9, 1.0), TALL_WALL + 0.4)


func _build_storage() -> void:
	var shelf := _metal(Color(0.45, 0.48, 0.42), 0.4, 0.5)
	var crate := _metal(Color(0.55, 0.5, 0.3), 0.2, 0.7)
	for side in [-1.0, 1.0]:
		var x: float = side * 3.45
		for y in [7.9, 8.9]:
			add_child(MeshFactory.box(Vector3(0.22, 0.9, 0.7), StationBoard.to_world(Vector2(x + side * 0.12, y), 0.45), shelf))
		# ลังหล่นจากชั้น
		var c := MeshFactory.box(Vector3(0.35, 0.3, 0.35), StationBoard.to_world(Vector2(side * 3.4, 9.85), 0.15), crate)
		c.rotation = Vector3(0.2, 0.7, 0.3)
		add_child(c)
		var light := OmniLight3D.new()
		light.light_color = Color(0.5, 1.0, 0.55)
		light.light_energy = 1.3
		light.omni_range = 3.0
		light.position = StationBoard.to_world(Vector2(side * 3.1, 8.4), 1.6)
		add_child(light)
		_label("STORAGE", Vector2(side * 3.1, 6.95), Color(0.55, 1.0, 0.6), TALL_WALL + 0.35)


func _build_pod(p: Vector3, side: float) -> void:
	var red := Color(1.0, 0.3, 0.25)
	var white := StationTextures.mat("hull", Color(1.2, 1.2, 1.25), 0.2, 0.45)
	var center := p + Vector3(side * 0.25, 0, -0.55)
	var body := _sphere(0.42, center + Vector3(0, 0.55, 0), white)
	body.scale = Vector3(1.0, 1.25, 1.0)
	add_child(body)
	add_child(_sphere(0.16, center + Vector3(0, 0.75, 0.36), MeshFactory.glow_mat(Color(0.5, 0.9, 1.0), 2.5)))
	var stripe := _torus(0.4, 0.46, center + Vector3(0, 0.45, 0), _metal(red, 0.2, 0.4))
	add_child(stripe)
	add_child(_torus(0.55, 0.62, p + Vector3(0, 0.01, 0), MeshFactory.glow_mat(red, 2.0)))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.35)
	light.light_energy = 1.6
	light.omni_range = 2.6
	light.position = center + Vector3(0, 1.4, 0.4)
	add_child(light)
	var label := Label3D.new()
	label.text = "ESCAPE POD"
	label.font_size = 44
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1.0, 0.6, 0.5)
	label.outline_size = 12
	label.position = center + Vector3(0, 1.45, 0)
	add_child(label)


# ================================================================ ห้องเครื่องไฟไหม้ (ท้ายยาน)
func _build_engine_fire() -> void:
	# หัวฉีดเครื่องยนต์พังที่ผนังท้าย
	var metal := _metal(Color(0.35, 0.33, 0.35), 0.6, 0.5)
	for x in [-1.8, 0.0, 1.8]:
		var noz := MeshFactory.cylinder(0.5, 0.9, StationBoard.to_world(Vector2(x, -1.3), 0.3), metal)
		(noz.mesh as CylinderMesh).top_radius = 0.35
		noz.rotation.x = PI / 2.0
		add_child(noz)
	# เปลวไฟเป็นยอดแหลมหลายยอด (เหมือนในแปลน)
	var spots := [Vector2(-2.6, -2.0), Vector2(-1.5, -3.6), Vector2(-0.4, -2.6), Vector2(0.6, -5.5), Vector2(1.6, -3.0), Vector2(2.6, -4.2), Vector2(3.6, -2.2), Vector2(0.0, -1.6), Vector2(-2.0, -1.2), Vector2(2.2, -1.4)]
	for i in spots.size():
		var s: Vector2 = spots[i]
		_flame(StationBoard.to_world(s, 0.0), 0.9 + 0.25 * (i % 3), 2.2 + 0.6 * ((i * 7) % 4))
	for x in [-1.8, 0.6, 2.6]:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.5, 0.15)
		light.light_energy = 4.0
		light.omni_range = 9.0
		light.position = StationBoard.to_world(Vector2(x, -2.2), 1.6)
		light.set_meta("base", 4.0)
		add_child(light)
		_flickers.append(light)
	_smoke(Vector2(0.4, -3.0), 3.0, 40)
	_label("ENGINE ROOM - FIRE!", Vector2(0.4, -1.2), Color(1.0, 0.6, 0.3), 3.4)


## เปลวไฟ = กรวยเรืองแสงซ้อน 2 ชั้น (ส้มนอก เหลืองใน) ขยับวูบวาบ
func _flame(pos: Vector3, radius: float, height: float) -> void:
	for layer in 2:
		var r := radius * (1.0 if layer == 0 else 0.55)
		var h := height * (1.0 if layer == 0 else 0.7)
		var color := Color(1.0, 0.42, 0.1) if layer == 0 else Color(1.0, 0.85, 0.35)
		var mi := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = r
		cone.height = h
		cone.radial_segments = 7
		mi.mesh = cone
		var m := MeshFactory.glow_mat(color, 3.5 if layer == 0 else 5.0)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(color.r, color.g, color.b, 0.75)
		mi.material_override = m
		mi.position = pos + Vector3(0, h / 2.0, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var t := mi.create_tween().set_loops()
		var dur := _rng.randf_range(0.18, 0.32)
		t.tween_property(mi, "scale", Vector3(1.1, _rng.randf_range(0.8, 0.9), 1.1), dur).set_trans(Tween.TRANS_SINE)
		t.tween_property(mi, "scale", Vector3(0.92, _rng.randf_range(1.05, 1.2), 0.92), dur).set_trans(Tween.TRANS_SINE)


func _smoke(at: Vector2, spread: float, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(spread, 0.2, spread * 0.6)
	p.direction = Vector3(0, 1, 0)
	p.spread = 15.0
	p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.2
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var mesh := SphereMesh.new()
	mesh.radius = 0.6
	mesh.height = 1.2
	mesh.radial_segments = 8
	mesh.rings = 4
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.12, 0.11, 0.12, 0.35)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	p.mesh = mesh
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = curve
	p.position = StationBoard.to_world(at, 2.5)
	add_child(p)


# ================================================================ ซากของกระจัดกระจาย / ไฟไหม้ย่อย / ประกายไฟ
func _build_wreckage(board: StationBoard) -> void:
	var inside := ["upper", "lower", "cockpit"]
	var placed := 0
	var tries := 0
	while placed < 34 and tries < 3000:
		tries += 1
		var p := Vector2(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-0.6, 17.6))
		var ok := false
		for s in SECTIONS:
			if inside.has(s[0]) and Geometry2D.is_point_in_polygon(p, s[1]):
				ok = true
		if not ok or not _clear(board, p, 0.62):
			continue
		match placed % 6:
			0: _debris_crate(p)
			1: _debris_panel(p)
			2: _scorch(p, _rng.randf_range(0.5, 0.9))
			3: _debris_pipe(p)
			4: _small_fire(p, _rng.randf_range(0.35, 0.55))
			5: _sparks(p, 1.0)
		placed += 1


func _clear(board: StationBoard, p: Vector2, margin: float) -> bool:
	for q in board.positions:
		if absf(q.x - p.x) < margin and absf(q.y - p.y) < margin:
			return false
	return true


func _debris_crate(p: Vector2) -> void:
	var size := _rng.randf_range(0.22, 0.4)
	var b := MeshFactory.box(Vector3.ONE * size, StationBoard.to_world(p, size * 0.4), _metal(Color(0.55, 0.45, 0.3).darkened(_rng.randf() * 0.3), 0.2, 0.7))
	b.rotation = Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf() * TAU, _rng.randf_range(-0.5, 0.5))
	add_child(b)


func _debris_panel(p: Vector2) -> void:
	var b := MeshFactory.box(Vector3(_rng.randf_range(0.4, 0.7), 0.04, _rng.randf_range(0.3, 0.5)), StationBoard.to_world(p, 0.06), StationTextures.mat("wall", Color(0.7, 0.7, 0.78)))
	b.rotation = Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(0.1, 0.35))
	add_child(b)


func _debris_pipe(p: Vector2) -> void:
	var pipe := MeshFactory.cylinder(0.06, _rng.randf_range(0.5, 0.8), StationBoard.to_world(p, 0.07), _metal(Color(0.7, 0.45, 0.3), 0.6, 0.4))
	pipe.rotation = Vector3(0, _rng.randf() * TAU, PI / 2.0)
	add_child(pipe)


func _scorch(p: Vector2, size: float) -> void:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.02, 0.015, 0.01, 0.7)
	m.roughness = 1.0
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size * 0.8) * U
	mi.mesh = plane
	mi.material_override = m
	mi.position = StationBoard.to_world(p, 0.012)
	mi.rotation.y = _rng.randf() * TAU
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _small_fire(p: Vector2, size: float) -> void:
	_scorch(p, size * 1.6)
	_flame(StationBoard.to_world(p, 0.0), size * 0.5, size * 1.4)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.15)
	light.light_energy = 1.6
	light.omni_range = 2.5
	light.position = StationBoard.to_world(p, 0.7)
	light.set_meta("base", 1.6)
	add_child(light)
	_flickers.append(light)


func _sparks(p: Vector2, height: float) -> void:
	var s := CPUParticles3D.new()
	s.amount = 18
	s.lifetime = 0.7
	s.explosiveness = 0.6
	s.direction = Vector3(0, 1, 0)
	s.spread = 70.0
	s.initial_velocity_min = 1.0
	s.initial_velocity_max = 2.2
	s.gravity = Vector3(0, -6, 0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.035
	mesh.material = MeshFactory.glow_mat(Color(1.0, 0.8, 0.35), 6.0)
	s.mesh = mesh
	s.position = StationBoard.to_world(p, height)
	add_child(s)


# ================================================================ ไฟเตือนฉุกเฉินสีแดงหมุน
func _build_alarms() -> void:
	for spot in [Vector2(-2.9, -0.6), Vector2(2.9, -0.6), Vector2(-2.3, 7.0), Vector2(2.3, 7.0), Vector2(0, 14.5)]:
		var root := Node3D.new()
		root.position = StationBoard.to_world(spot, TALL_WALL + 0.15)
		add_child(root)
		root.add_child(_sphere(0.12, Vector3.ZERO, MeshFactory.glow_mat(Color(1.0, 0.15, 0.1), 4.0)))
		var light := SpotLight3D.new()
		light.light_color = Color(1.0, 0.15, 0.1)
		light.light_energy = 6.0
		light.spot_range = 7.0
		light.spot_angle = 30.0
		light.rotation_degrees = Vector3(-35, 0, 0)
		root.add_child(light)
		var spin := root.create_tween().set_loops()
		spin.tween_property(root, "rotation:y", TAU, 1.6).from(0.0)


# ================================================================ ตัวช่วย
func _label(text: String, at: Vector2, color: Color, height: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 52
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	label.outline_size = 14
	label.position = StationBoard.to_world(at, height)
	add_child(label)


static func _metal(color: Color, metallic := 0.35, rough := 0.45) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	return m


static func _torus(inner: float, outer: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	mi.mesh = t
	mi.material_override = material
	mi.position = pos
	return mi


static func _sphere(radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	mi.mesh = s
	mi.material_override = material
	mi.position = pos
	return mi
