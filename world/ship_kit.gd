class_name ShipKit
extends DesertKit
## ชุดสร้างฉากในยาน HD-2D ที่ใช้ร่วมกัน: โทนสี แสง ประตูหกเหลี่ยม แผ่นโลหะพิกเซล ของตกแต่ง shader
##   world/ship_world.gd (กระดานด่านในยาน) และ tools/ship_lab.gd (โถงทดลอง) สืบทอดจากไฟล์นี้
## ภาพทั้งหมดอยู่ใน art/ship/ (วาดด้วย scripts/tools/gen_ship_art.gd)

const PX := 0.0276 # 1 พิกเซล = กี่เมตร เท่าตัวละคร v5 (= 4 พิกเซลจอที่ 1080p)

# ช่องลายใน art/ship/hull.png
const PANEL := Rect2(0, 0, 128, 128)
const GREEBLE := Rect2(128, 0, 128, 64)
const TRIM := Rect2(128, 64, 128, 18)
const RIB := Rect2(128, 84, 32, 44)
const CONDUIT := Rect2(160, 84, 96, 44)
const GRATE := Rect2(0, 128, 64, 64)
const STEP_TEX := Rect2(0, 192, 64, 16)
const MONO := Rect2(64, 128, 64, 128)
const DECK := Rect2(128, 128, 128, 128)

const WALL_Z := -6.0
const HALL_Y := 0.42 # พื้นทางเดินหลังช่องหกเหลี่ยมสูงกว่าโถง
## ครึ่งขวาของช่องหกเหลี่ยม (ล่าง -> บน) นับจากพื้นทางเดิน
const HEX: Array[Vector2] = [Vector2(3.1, 0.0), Vector2(4.5, 1.5), Vector2(2.5, 3.75), Vector2(0.24, 3.75)]

const SHIP_MOODS := {
	"amber": {
		"sun": Color(1.0, 0.68, 0.36), "sun_energy": 4.3, "lamps": 1.0,
		"fill": Color(0.92, 0.8, 0.74), "fill_energy": 0.62, "ambient": Color(0.48, 0.42, 0.52), "ambient_energy": 0.62,
		"hull": Color(1.0, 0.95, 0.9), "haze": Color(1.0, 0.6, 0.3), "haze_density": 0.016,
		"vista": [Color(0.2, 0.09, 0.05), Color(0.62, 0.29, 0.12), Color(0.97, 0.6, 0.26), Color(1.0, 0.88, 0.6)],
		"stone": Color(0.36, 0.32, 0.28), "far_stone": Color(0.1, 0.08, 0.07), "sand_light": Color(0.7, 0.5, 0.32), "sky_low": Color(0.95, 0.66, 0.38),
		"shadow_tint": Vector3(0.88, 0.97, 1.12), "light_tint": Vector3(1.05, 1.0, 0.92),
	},
	"azure": {
		"sun": Color(0.52, 0.8, 1.0), "sun_energy": 2.5, "lamps": 1.25,
		"fill": Color(0.6, 0.7, 0.9), "fill_energy": 0.62, "ambient": Color(0.3, 0.48, 0.66), "ambient_energy": 0.62,
		"hull": Color(0.86, 0.97, 1.05), "haze": Color(0.35, 0.72, 0.95), "haze_density": 0.016,
		"vista": [Color(0.03, 0.09, 0.13), Color(0.09, 0.27, 0.36), Color(0.3, 0.6, 0.7), Color(0.85, 0.97, 1.0)],
		"stone": Color(0.3, 0.34, 0.36), "far_stone": Color(0.06, 0.1, 0.12), "sand_light": Color(0.42, 0.48, 0.5), "sky_low": Color(0.5, 0.78, 0.9),
		"shadow_tint": Vector3(0.84, 0.98, 1.12), "light_tint": Vector3(1.04, 1.0, 0.95),
	},
	"crimson": {
		"sun": Color(1.0, 0.36, 0.18), "sun_energy": 3.8, "lamps": 1.1,
		"fill": Color(0.62, 0.66, 0.85), "fill_energy": 0.62, "ambient": Color(0.46, 0.38, 0.5), "ambient_energy": 0.62,
		"hull": Color(1.0, 0.92, 0.9), "haze": Color(0.95, 0.3, 0.16), "haze_density": 0.018,
		"vista": [Color(0.11, 0.03, 0.04), Color(0.42, 0.1, 0.07), Color(0.82, 0.29, 0.15), Color(1.0, 0.72, 0.48)],
		"stone": Color(0.32, 0.27, 0.26), "far_stone": Color(0.09, 0.05, 0.05), "sand_light": Color(0.52, 0.32, 0.26), "sky_low": Color(0.9, 0.42, 0.28),
		"shadow_tint": Vector3(0.9, 0.96, 1.08), "light_tint": Vector3(1.04, 1.0, 0.95),
	},
}

var px := PX # ขนาดพิกเซลของฉากนี้ (กระดานจริงใช้เท่าตัวละครในเกม)
var haze := 1.0 # ความหนาของฝุ่นในอากาศ (กล้องไกลกว่า = ใช้น้อยลง)
var env: Environment
var _hull_tex: Texture2D
var _hull_n: Texture2D
var _sand := 0.55 # คราบทรายบนพื้น


## เรียกก่อนสร้างอย่างอื่น
func setup_ship(mood_id: String, seed_value := 7) -> void:
	_setup(SHIP_MOODS[mood_id], "hull", seed_value)


## skin = ชุดผิวโลหะใน art/ship: "hull" (น้ำตาลเก่า) หรือ "deck" (เหล็กเขียวน้ำเงินกับทองแดง)
func _setup(look: Dictionary, skin: String, seed_value: int) -> void:
	mood = look
	_sand = 0.55 if skin == "hull" else 0.0
	_into = self
	_rng.seed = seed_value
	_hull_tex = load("res://art/ship/%s.png" % skin)
	_hull_n = load("res://art/ship/%s_n.png" % skin)
	_stone = _stone_mat(mood.stone, 1.0)
	_far_stone = _stone_mat(mood.far_stone, 5.0)
	_dark_metal = _stone_mat((mood.stone as Color).darkened(0.6), 0.7)


# ================================================================ แสง
func _build_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = mood.ground[0] if mood.has("ground") else Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = mood.ambient
	env.ambient_light_energy = mood.ambient_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_enabled = true
	env.ssao_intensity = 0.7 # เงามุมนุ่ม ๆ ทำให้ดูเป็นโมเดล 3D ใช้แค่บาง ๆ
	# ฝุ่นในอากาศ: ทำให้แสงที่ลอดช่องหกเหลี่ยมเห็นเป็นลำ
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = float(mood.haze_density) * haze * 0.7
	env.volumetric_fog_albedo = Color(0.9, 0.86, 0.82)
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_length = 60.0
	env.volumetric_fog_ambient_inject = 0.05
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.95
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	_into.add_child(we)
	# แดดจากนอกยาน ลอดช่องหกเหลี่ยมเข้าหากล้อง
	var sun := DirectionalLight3D.new()
	sun.light_color = mood.sun
	sun.light_energy = mood.sun_energy
	sun.light_angular_distance = 0.5
	sun.light_specular = 0.0
	sun.light_volumetric_fog_energy = 0.8
	sun.shadow_enabled = true
	sun.shadow_blur = 0.8
	sun.shadow_bias = 0.12
	sun.directional_shadow_max_distance = 60.0
	sun.rotation_degrees = Vector3(-20, 175, 0)
	_into.add_child(sun)
	var fill := DirectionalLight3D.new() # ฝั่งกล้อง ไม่มีเงา ให้เห็นหน้าตัวละคร
	fill.light_color = mood.fill
	fill.light_energy = mood.fill_energy
	fill.light_specular = 0.0
	fill.light_volumetric_fog_energy = 0.0
	fill.rotation_degrees = Vector3(-38, 22, 0)
	_into.add_child(fill)


func _strip(size: Vector3, pos: Vector3, energy := 1.6, col := Color(1.0, 0.62, 0.28)) -> MeshInstance3D:
	var s := _box(size, pos, MeshFactory.glow_mat(col, energy))
	_no_shadow(s)
	return s


# ================================================================ ผนังหลังกับช่องหกเหลี่ยม
## wall_x = ผนังเรียบกว้างออกไปแค่ไหนจากกลางประตู (ที่เหลือฉากต่อเอง)
func _build_gate(wall_x := 15.0) -> void:
	for s: float in [-1.0, 1.0]:
		var outer: Array[Vector2] = [Vector2(HEX[0].x, -HALL_Y), HEX[0], HEX[1], HEX[2], HEX[3], Vector2(HEX[3].x, 9.0), Vector2(wall_x, 9.0), Vector2(wall_x, -HALL_Y)]
		_plane(outer, s, WALL_Z, PANEL)
		# ขอบช่องแสงแนวตั้งเหนือประตู
		_hull(Vector3(0.3, 5.0, 0.8), Vector3(s * (HEX[3].x + 0.15), HALL_Y + HEX[3].y + 2.5, WALL_Z + 0.1), RIB)
	_plane([Vector2(-HEX[3].x, 8.6), Vector2(HEX[3].x, 8.6), Vector2(HEX[3].x, 9.0), Vector2(-HEX[3].x, 9.0)], 1.0, WALL_Z, MONO)
	_arch_card("gate", WALL_Z + 0.06) # กรอบวาดเป็นภาพแบน
	for i in 4: # ขั้นบันไดกว้าง
		var top := HALL_Y - i * 0.105
		_hull(Vector3(6.2 + i * 0.5, 0.4, 0.5), Vector3(0, top - 0.2, WALL_Z + 0.35 + i * 0.36), STEP_TEX)
	for s: float in [-1.0, 1.0]: # แท่นข้างบันไดมีโคม
		_hull(Vector3(0.62, 0.75, 1.5), Vector3(s * 4.35, 0.32, WALL_Z + 1.0), MONO)
		_hull(Vector3(0.7, 0.1, 1.58), Vector3(s * 4.35, 0.72, WALL_Z + 1.0), TRIM)
		var p := Vector3(s * 4.35, 0.76, WALL_Z + 1.35)
		_ship_prop("pylon", p)
		_light(p + Vector3(0, 1.3, 0.3), Color(1.0, 0.66, 0.32), 1.5, 3.2)


## ทางเดินหลังช่อง: กรอบหกเหลี่ยมวาดเป็นภาพแบนตั้งซ้อนกันเหมือนฉากกระดาษ ลึกเข้าไปจนเห็นข้างนอก
func _build_hall(vista_y := -0.9, vista_grow := 1.0) -> void:
	var z_end := -17.0
	_no_shadow(_hull(Vector3(9.4, 0.4, WALL_Z - z_end), Vector3(0, HALL_Y - 0.2, (WALL_Z + z_end) * 0.5), DECK, 0.4))
	for i in 3:
		_arch_card("arch%d" % (i + 1), [-7.4, -11.4, -15.4][i], [0.92, 0.78, 0.66][i])
	for s: float in [-1.0, 1.0]:
		_strip(Vector3(0.05, 0.03, WALL_Z - z_end), Vector3(s * 2.75, HALL_Y + 0.01, (WALL_Z + z_end) * 0.5), 0.9)
	_halo(Vector3(0.8, 2.4, -16.0), mood.sun, 7.0, 0.1)
	_vista(Vector3(0, vista_y, -70), false, vista_grow)


func _arch_card(n: String, z: float, tone := 1.0) -> void:
	var tex: Texture2D = load("res://art/ship/lander/%s.png" % n)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(tex.get_width(), tex.get_height()) * px
	q.center_offset.y = q.size.y * 0.5
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(ARCH_SHADER)
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("tint", (mood.hull as Color) * tone)
	mi.material_override = m
	mi.position = Vector3(0, HALL_Y, z)
	_no_shadow(mi)
	_into.add_child(mi)


## วิวทะเลทรายนอกยาน (flip = กลับซ้ายขวา ใช้ต่อข้างให้กว้างขึ้นโดยรอยต่อไม่สะดุด)
func _vista(pos: Vector3, flip := false, grow := 1.0) -> void:
	var v := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(320, 120) * 0.155 * grow
	v.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(VISTA_SHADER)
	m.set_shader_parameter("tex", load("res://art/ship/vista.png"))
	for i in 4:
		m.set_shader_parameter("c%d" % i, mood.vista[i])
	v.material_override = m
	m.set_shader_parameter("flip", flip)
	v.position = pos
	_no_shadow(v)
	_into.add_child(v)


## ธงแขวน ไม่มีเสา
func _banner_on_wall(top: Vector3) -> void:
	_box(Vector3(0.95, 0.07, 0.07), top, _dark_metal)
	var cloth := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = Vector2(0.78, 2.35)
	q.subdivide_depth = 16
	q.subdivide_width = 4
	cloth.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(CLOTH_SHADER)
	m.set_shader_parameter("cloth", Color(0.36, 0.085, 0.055))
	m.set_shader_parameter("trim", Color(0.72, 0.52, 0.28))
	cloth.material_override = m
	cloth.position = top - Vector3(0, 1.18, -0.03)
	_into.add_child(cloth)


## ลูกกลมลอยมีเส้นพันรอบ หมุนช้า ๆ
func _make_orb(pos: Vector3, grow := 1.0) -> MeshInstance3D:
	var orb := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(44, 60) * px * grow
	orb.mesh = q
	var om := ShaderMaterial.new()
	om.shader = _shader(ORB_SHADER)
	orb.material_override = om
	orb.position = pos
	orb.set_meta("y", pos.y)
	_into.add_child(orb)
	return orb


## เงานุ่มใต้เท้า ให้ตัวละครติดพื้นแม้ยืนในที่มืด
func _foot_shadow(who: Node3D) -> void:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(24, 14) * px
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(FOOT_SHADER)
	mi.material_override = m
	mi.position = Vector3(0, 0.012, 0.03)
	_no_shadow(mi)
	who.add_child(mi)


# ================================================================ ตัวช่วยสร้างชิ้นส่วนยาน
func _hull(size: Vector3, pos: Vector3, region: Rect2, gloss := 0.25) -> MeshInstance3D:
	return _box(size, pos, _hull_mat(size, region, gloss))


func _hull_mat(size: Vector3, region: Rect2, gloss := 0.25) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(HULL_SHADER)
	m.set_shader_parameter("tex", _hull_tex)
	m.set_shader_parameter("norm", _hull_n)
	m.set_shader_parameter("region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("texel", px)
	m.set_shader_parameter("tint", mood.hull)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("sand", _sand)
	return m


## แท่นกลมสลักวงแหวน
func _ring(at: Vector3, radius: float, height: float, base: Color, gap: float) -> MeshInstance3D:
	var disc := MeshFactory.cylinder(radius, height, at + Vector3(0, height * 0.5, 0), null)
	(disc.mesh as CylinderMesh).radial_segments = 64
	var m := ShaderMaterial.new()
	m.shader = _shader(RING_SHADER)
	m.set_shader_parameter("paint", load("res://art/desert/rock.png"))
	m.set_shader_parameter("base", base * (mood.hull as Color))
	m.set_shader_parameter("texel", px)
	m.set_shader_parameter("gap", gap)
	disc.material_override = m
	_into.add_child(disc)
	return disc


# ================================================================ ชิ้นส่วนที่ขยับ/เอียงได้ (แสงตามหน้าจริง ลายไม่ไหลเวลาเคลื่อน)
func _node(pos: Vector3, parent: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	(parent if parent != null else _into).add_child(n)
	return n


func _part_mat(region: Rect2, tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(PART_SHADER)
	m.set_shader_parameter("tex", _hull_tex)
	m.set_shader_parameter("norm", _hull_n)
	m.set_shader_parameter("region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	m.set_shader_parameter("texel", px)
	m.set_shader_parameter("tint", tint * (mood.hull as Color))
	return m


func _part(size: Vector3, pos: Vector3, region: Rect2, tint := Color.WHITE) -> MeshInstance3D:
	var m := _part_mat(region, tint)
	m.set_shader_parameter("size", size)
	return _box(size, pos, m)


## ตัวถังหลายเหลี่ยม: sections = [[z, จุดรอบรูป (Vector2)], ...] จากหลังไปหน้า จำนวนจุดเท่ากันทุกหน้าตัด
func _loft(sections: Array, region: Rect2, tint := Color.WHITE, cap_back := true, cap_front := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(q: Array, away: Vector3) -> void:
		var n: Vector3 = (q[2] - q[0]).cross(q[3] - q[1]).normalized()
		if n.dot(away) < 0.0:
			n = -n
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.add_vertex(q[i])
	for k in sections.size() - 1:
		var a: Array = sections[k][1]
		var b: Array = sections[k + 1][1]
		var mid := Vector2.ZERO
		for p: Vector2 in a:
			mid += p / a.size()
		for i in a.size():
			var j := (i + 1) % a.size()
			var za := float(sections[k][0])
			var zb := float(sections[k + 1][0])
			var out: Vector2 = (a[i] + a[j]) * 0.5 - mid
			quad.call([Vector3(a[i].x, a[i].y, za), Vector3(a[j].x, a[j].y, za), Vector3(b[j].x, b[j].y, zb), Vector3(b[i].x, b[i].y, zb)], Vector3(out.x, out.y, 0))
	for cap: Array in [[cap_back, sections[0], 1.0], [cap_front, sections[-1], -1.0]]:
		if not cap[0]:
			continue
		var z := float(cap[1][0])
		var p: Array = cap[1][1]
		for i in range(1, p.size() - 1):
			for v: Vector2 in [p[0], p[i], p[i + 1]]:
				st.set_normal(Vector3(0, 0, cap[2]))
				st.add_vertex(Vector3(v.x, v.y, z))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _part_mat(region, tint)
	_into.add_child(mi)
	return mi


static func _circle(r: float, n := 14) -> Array:
	return range(n).map(func(i: int) -> Vector2: return Vector2.from_angle(TAU * (i + 0.5) / n) * r)


## ผนังแบนรูปหลายเหลี่ยม (side = -1 กลับด้านซ้ายขวา)
func _plane(points: Array[Vector2], side: float, z: float, region: Rect2) -> void:
	var pts := PackedVector2Array()
	for p in points:
		pts.append(Vector2(p.x * side, p.y + HALL_Y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := Geometry2D.triangulate_polygon(pts)
	for k in range(0, tri.size(), 3):
		var t: Array[Vector2] = [pts[tri[k]], pts[tri[k + 1]], pts[tri[k + 2]]]
		if (t[1] - t[0]).cross(t[2] - t[0]) > 0.0: # ให้หน้าสามเหลี่ยมหันหากล้องเสมอ
			t.reverse()
		for p in t:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3(p.x, p.y, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _hull_mat(Vector3(30, 20, 0.1), region)
	mi.position.z = z
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_into.add_child(mi)


## แท่งตามขอบหกเหลี่ยมจาก a ถึง b ลึกจาก z0 ถึง z1 (out = เลื่อนออกนอกช่อง)
func _edge(a: Vector2, b: Vector2, side: float, thick: float, z0: float, z1: float, region: Rect2, out := 0.0) -> MeshInstance3D:
	var d := (b - a).normalized()
	var n := Vector2(d.y, -d.x) # ชี้ออกนอกช่อง
	var mid := (a + b) * 0.5 + n * out
	var e := _hull(Vector3(a.distance_to(b) + thick * 0.55, thick, z1 - z0), Vector3(mid.x * side, mid.y + HALL_Y, (z0 + z1) * 0.5), region)
	e.rotation.z = atan2(d.y, d.x * side)
	return e


func _ship_prop(n: String, pos: Vector3, flip := 1.0, grow := 1.0) -> MeshInstance3D:
	var tex: Texture2D = load("res://art/ship/%s.png" % n)
	var q := QuadMesh.new()
	q.size = Vector2(tex.get_width(), tex.get_height()) * px * grow
	q.center_offset = Vector3(0, q.size.y * 0.5, 0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(SHIP_PROP_SHADER)
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("rim_color", mood.sun)
	m.set_shader_parameter("tint", (mood.hull as Color))
	m.set_shader_parameter("flip", flip)
	mi.material_override = m
	mi.position = pos
	_into.add_child(mi)
	if pos.y < 0.1:
		_contact(mi, q.size.x * 0.96)
	return mi


func _cable(a: Vector3, b: Vector3, sag: float, r: float) -> void:
	var n := 18
	var prev := a
	for i in range(1, n + 1):
		var t := i / float(n)
		var p := a.lerp(b, t) - Vector3(0, sin(PI * t) * sag, 0)
		var seg := _box(Vector3(r, r, prev.distance_to(p) * 1.08), (prev + p) * 0.5, _dark_metal)
		seg.look_at_from_position(seg.position, p, Vector3.UP)
		prev = p


## ลำแสงโปร่งจากเพดาน (ฐานกว้าง bottom ปลายบนกว้าง top)
func _beam(foot: Vector3, height: float, top: float, bottom: float, col: Color, strength: float, tilt := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(bottom, height)
	q.center_offset = Vector3(0, height * 0.5, 0)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(BEAM_SHADER)
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("narrow", top / bottom)
	mi.material_override = m
	mi.position = foot
	mi.rotation_degrees.z = tilt
	_no_shadow(mi)
	_into.add_child(mi)


# ================================================================ เครื่องจักรวาดเป็นภาพพิกเซลแบน (หมุนโดยวาดใหม่ทีละพิกเซล ไม่ใช่หมุนโมเดล)
enum {GEAR, FAN}

## คืนวัสดุ: หมุนด้วย set_shader_parameter("turn", มุมเรเดียน)
func _flat_wheel(kind: int, c: Vector3, r: float, teeth: int, tint: Color, on_floor := false) -> ShaderMaterial:
	var n := ceilf((r + 0.2) * 2.0 / px)
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Y if on_floor else PlaneMesh.FACE_Z
	q.size = Vector2.ONE * n * px
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(WHEEL_SHADER)
	m.set_shader_parameter("n", n)
	m.set_shader_parameter("texel", px)
	m.set_shader_parameter("r", r)
	m.set_shader_parameter("teeth", float(teeth))
	m.set_shader_parameter("fan", kind == FAN)
	m.set_shader_parameter("tint", tint * (mood.hull as Color))
	mi.material_override = m
	mi.position = c
	_into.add_child(mi)
	return m


# ================================================================ shaders
## เส้นขอบที่วาดด้วยมือ: ขอบล่างกับข้างเข้ม ขอบบนสว่าง เหมือนเส้นขอบของตัวละครและของตกแต่ง
const INK := """
float line(vec2 q, vec2 ends, bool top) {
	vec2 room = step(vec2(5.0), ends); // ชิ้นบางเกินไปไม่ต้องมีเส้น
	float dark = max(max(step(q.x, 0.5), step(ends.x - 0.5, q.x)) * room.x, step(ends.y - 0.5, q.y) * room.y * (top ? 0.0 : 1.0));
	float light = (top ? step(ends.y - 0.5, q.y) : step(q.y, 0.5)) * room.y;
	return mix(1.0 + light * 0.55, 0.4, dark);
}
"""

const HULL_SHADER := """
shader_type spatial;
render_mode diffuse_lambert;
uniform sampler2D tex : source_color, filter_nearest;
uniform sampler2D norm : filter_nearest;
uniform vec4 region;
uniform vec3 size;
uniform float texel;
uniform float gloss = 0.25;
uniform float sand = 0.55;
uniform vec2 shift = vec2(0.0);
uniform vec3 tint : source_color;
varying vec3 lp;
varying vec3 ln;
varying vec3 wp;
""" + NOISE + BRUSH + INK + """
void vertex() { lp = VERTEX; ln = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a = abs(ln);
	bool top = a.y > 0.6;
	bool side = a.x > 0.6;
	// แถบยาว (ท่อ ขอบ) ให้ลายวิ่งตามด้านยาวเสมอ
	vec2 m = top ? vec2(lp.x + size.x * 0.5, lp.z + size.z * 0.5) : vec2((side ? lp.z + size.z * 0.5 : lp.x + size.x * 0.5), size.y * 0.5 - lp.y);
	vec2 q = floor(m / texel + 0.001);
	cel = q;
	vec2 k = (q + 0.5) * texel;
	vec3 lv = top ? vec3(k.x - size.x * 0.5, lp.y, k.y - size.z * 0.5) : side ? vec3(lp.x, size.y * 0.5 - k.y, k.x - size.z * 0.5) : vec3(k.x - size.x * 0.5, size.y * 0.5 - k.y, lp.z);
	LIGHT_VERTEX = (VIEW_MATRIX * MODEL_MATRIX * vec4(lv, 1.0)).xyz;
	vec2 ends = floor((top ? size.xz : side ? size.zy : size.xy) / texel + 0.5) - 1.0;
	float ink = line(q, ends, top);
	vec2 at = q + shift;
	if (region.z > 100.0 && region.w > 100.0) { // ผนังและพื้นกว้าง: สุ่มสลับช่อง 64x64
		vec2 block = floor(at / 64.0);
		float pick = floor(hash(block + region.xy * 0.13 + 2.7) * 4.0);
		at = mod(at, 64.0) + vec2(mod(pick, 2.0), floor(pick * 0.5)) * 64.0;
	}
	ivec2 p = ivec2(region.xy + mod(at, region.zw));

	vec4 c = texelFetch(tex, p, 0);
	vec3 t = texelFetch(norm, p, 0).rgb * 2.0 - 1.0;
	t = normalize(vec3(t.xy * 0.25, t.z)); // รอยนูนแค่นิดเดียว ให้อ่านเป็นลายวาด
	vec3 n = top ? vec3(t.x, sign(ln.y) * t.z, -t.y) : side ? vec3(sign(ln.x) * t.z, t.y, t.x) : vec3(t.x, t.y, sign(ln.z) * t.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * n, 0.0)).xyz);
	vec2 g = floor(vec2(top ? wp.x : wp.x + wp.z, top ? wp.z : wp.y) / texel) * texel;
	float stain = floor((vnoise(g * 0.8) * 0.65 + vnoise(g * 2.7 + 5.0) * 0.35) * 6.0 + 0.5) / 6.0; // คราบใหญ่ ไม่ให้ลายซ้ำดูซ้ำ
	vec3 col = c.rgb * tint * (0.8 + 0.8 * stain);
	if (top) col = mix(col, vec3(0.42, 0.3, 0.2) * tint * 0.55, sand * smoothstep(0.55, 0.85, vnoise(g * 1.6 + 9.0))); // ทรายบาง ๆ ที่ปลิวเข้ามา
	float lamp = step(c.a, 0.9);
	ALBEDO = min(col * ink, vec3(1.0)) * (1.0 - lamp);
	EMISSION = c.rgb * lamp * 1.7;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
}
"""

## ภาพแบนรับแสงจากหน้า (แสงเป็นขั้นแบบเดียวกับพื้นและผนัง)
const ARCH_SHADER := """
shader_type spatial;
render_mode diffuse_lambert;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec3 tint : source_color;
""" + BRUSH + """
void fragment() {
	vec4 c = textureLod(tex, UV, 0.0);
	if (c.a < 0.4) discard;
	cel = floor(UV * vec2(textureSize(tex, 0)));
	float lamp = step(c.a, 0.9);
	ALBEDO = min(c.rgb * tint * 1.35, vec3(1.0)) * (1.0 - lamp);
	EMISSION = c.rgb * lamp * 1.9;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
}
"""

const PART_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, cull_disabled;
uniform sampler2D tex : source_color, filter_nearest;
uniform sampler2D norm : filter_nearest;
uniform vec4 region;
uniform vec3 size = vec3(0.0); // กล่อง: ใช้วาดเส้นขอบ (0 = รูปอื่น ไม่มีเส้น)
uniform float texel;
uniform vec3 tint : source_color;
varying vec3 lp;
varying vec3 ln;
""" + NOISE + BRUSH + INK + """
void vertex() { lp = VERTEX + (size.x > 0.0 ? size * 0.5 : vec3(40.0)); ln = NORMAL; }
void fragment() {
	vec3 a = abs(ln);
	bool top = a.y >= max(a.x, a.z);
	bool side = !top && a.x > a.z;
	float up = size.x > 0.0 ? size.y : 0.0;
	vec2 q = floor((top ? lp.xz : side ? vec2(lp.z, up - lp.y) : vec2(lp.x, up - lp.y)) / texel + 0.001);
	cel = q;
	float ink = size.x > 0.0 ? line(q, floor((top ? size.xz : side ? size.zy : size.xy) / texel + 0.5) - 1.0, top) : 1.0;
	ivec2 p = ivec2(region.xy + mod(q, region.zw));
	vec4 c = texelFetch(tex, p, 0);
	vec3 t = texelFetch(norm, p, 0).rgb * 2.0 - 1.0;
	vec3 n = normalize(ln + 0.15 * (top ? vec3(t.x, 0.0, -t.y) : side ? vec3(0.0, t.y, t.x) : vec3(t.x, t.y, 0.0)));
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * n, 0.0)).xyz);
	vec2 g = q * texel;
	float stain = floor((vnoise(g * 1.1) * 0.65 + vnoise(g * 3.1 + 5.0) * 0.35) * 6.0 + 0.5) / 6.0;
	float lamp = step(c.a, 0.9);
	ALBEDO = min(c.rgb * tint * ink * (0.95 + 0.75 * stain), vec3(1.0)) * (1.0 - lamp);
	EMISSION = c.rgb * lamp * 1.7;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
}
"""

## พื้นสลักวงแหวนซ้อน ร่องรับแสงคนละด้าน
const WHEEL_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float n = 40.0;
uniform float texel = 0.0276;
uniform float r = 1.0;
uniform float teeth = 14.0;
uniform float turn = 0.0;
uniform bool fan = false;
uniform vec3 tint : source_color = vec3(1.0);
""" + BRUSH + """
// 0 = ว่าง, 1 = เนื้อ, 2 = ดุมกลาง
float part(vec2 p) {
	p = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p;
	float d = length(p);
	float a = atan(p.y, p.x) / 6.28318 + 0.5;
	if (d < (fan ? 0.24 * r : 0.2 * r + 0.05)) return 2.0;
	if (fan) return d < r && fract(a * teeth + d / r * 0.35) < 0.52 ? 1.0 : 0.0;
	float edge = r + 0.13 * step(fract(a * teeth), 0.52);
	if (d < edge && d > r - max(0.2, r * 0.2)) return 1.0;
	float w = abs(fract(a * 5.0) - 0.5) / 5.0 * 6.28318 * d;
	return d < r && w < 0.075 ? 1.0 : 0.0;
}
void fragment() {
	vec2 q = floor(UV * n);
	cel = q;
	vec2 p = (q + 0.5 - n * 0.5) * texel * vec2(1.0, -1.0);
	float s = part(p);
	if (s < 0.5) discard;
	float d = length(p);
	float shade = s > 1.5 ? 0.92 : fan ? 0.6 + 0.3 * d / r : d > r - 0.08 ? 0.72 : 0.6;
	if (part(p + vec2(0.0, texel)) != s || part(p - vec2(texel, 0.0)) != s) shade *= 1.6; // ขอบรับแสง
	if (part(p - vec2(0.0, texel)) != s || part(p + vec2(texel, 0.0)) != s) shade *= 0.22; // เส้นขอบเข้ม
	if (s > 1.5 && d < texel * 1.6) shade = 0.25;
	ALBEDO = min(vec3(0.13, 0.14, 0.14) * tint * shade, vec3(1.0));
	ROUGHNESS = 1.0;
}
"""

const RING_SHADER := """
shader_type spatial;
render_mode diffuse_lambert;
uniform vec3 base : source_color;
uniform float texel;
uniform float gap = 0.36;
uniform sampler2D paint : filter_nearest, repeat_enable; // เนื้อหินสกัด
varying vec3 lp;
varying vec3 ln;
""" + NOISE + BRUSH + """
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec2 q = (floor(lp.xz / texel) + 0.5) * texel;
	cel = floor(lp.xz / texel);
	if (abs(ln.y) > 0.5) LIGHT_VERTEX = (VIEW_MATRIX * MODEL_MATRIX * vec4(q.x, lp.y, q.y, 1.0)).xyz;
	float r = length(q);
	float k = r / gap;
	float ring = floor(k);
	float f = fract(k);
	float ang = atan(q.y, q.x) / 6.28318;
	float seg = floor((ring + 2.0) * 3.0);
	float cell = floor(ang * seg + hash(vec2(ring, 2.0)));
	float cut = step(fract(ang * seg + hash(vec2(ring, 2.0))), texel * 1.1 / max(r, 0.1) * seg / 6.28318);
	float w = texel / gap;
	float groove = step(f, w * 1.5);
	float lip = step(w * 1.5, f) * step(f, w * 2.6);
	float tone = 0.86 + 0.26 * hash(vec2(ring, cell)) + (vnoise(q * 1.7) - 0.5) * 0.5 + (hash(q * 31.0) - 0.5) * 0.1;
	tone = floor(tone * 9.0) / 9.0;
	if (mod(ring, 3.0) == 1.0) tone *= 0.72; // วงเข้มสลับ
	float t = textureLod(paint, (cel + vec2(ring * 37.0, cell * 53.0) + 0.5) / 256.0, 0.0).r;
	t += (f > 0.72 ? -0.14 : 0.0); // ขอบนอกของแต่ละก้อนเข้มลง
	vec3 c = base * tone * mix(0.5, 1.5, t) * mix(vec3(0.88, 0.85, 1.1), vec3(1.08, 1.02, 0.92), t);
	c = mix(c, base * 0.3, max(groove, cut * 0.8));
	c = mix(c, base * 1.7, lip);
	ALBEDO = abs(ln.y) > 0.5 ? c : base * 0.6;
	vec2 dir = q / max(r, 0.01);
	vec3 n = vec3(0.0, 1.0, 0.0) + vec3(dir.x, 0.0, dir.y) * (groove * 0.2 - lip * 0.2);
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * (abs(ln.y) > 0.5 ? normalize(n) : ln), 0.0)).xyz);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
}
"""

const SHIP_PROP_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec3 rim_color : source_color;
uniform vec3 tint : source_color = vec3(1.0);
uniform float flip = 1.0;
uniform float shut = 1.0; // บานเลื่อน: 0 = ม้วนเก็บ, 1 = ลงสุด
""" + NOISE + SpriteLight.CODE + """
void vertex() {
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(right, vec3(0.0, 1.0, 0.0)));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	vec2 n = vec2(textureSize(tex, 0));
	vec2 uv = vec2(flip > 0.0 ? UV.x : 1.0 - UV.x, UV.y + 1.0 - shut);
	if (uv.y > 1.0) discard;
	vec4 c = textureLod(tex, uv, 0.0);
	if (c.a < 0.4) discard;
	vec2 e = 1.0 / n;
	vec4 face = figure(vec4(textureLod(tex, uv - vec2(flip * e.x * 2.0, 0.0), 0.0).a, textureLod(tex, uv + vec2(flip * e.x * 2.0, 0.0), 0.0).a, textureLod(tex, uv - vec2(0.0, e.y * 2.0), 0.0).a, textureLod(tex, uv + vec2(0.0, e.y * 2.0), 0.0).a),
		vec4(textureLod(tex, uv - vec2(flip * e.x * 5.0, 0.0), 0.0).a, textureLod(tex, uv + vec2(flip * e.x * 5.0, 0.0), 0.0).a, textureLod(tex, uv - vec2(0.0, e.y * 5.0), 0.0).a, textureLod(tex, uv + vec2(0.0, e.y * 5.0), 0.0).a), VIEW_MATRIX, INV_VIEW_MATRIX);
	cel = floor(uv * n);
	float fluid = step(c.a, 0.7);
	float lamp = step(c.a, 0.9) * (1.0 - fluid);
	vec2 q = floor(uv * n);
	float slow = floor(TIME * 7.0) / 7.0;
	float s = vnoise(q * vec2(0.13, 0.075) + vec2(sin(slow * 0.3) * 1.2, slow * 0.55)) * 0.65 + vnoise(q * vec2(0.3, 0.17) + vec2(3.0, slow * 0.9)) * 0.35;
	s = floor(s * 6.0) / 5.0; // ควันอำพันลอยเป็นขั้นสี
	vec3 brew = mix(vec3(0.3, 0.035, 0.0), vec3(1.0, 0.33, 0.035), s) * (0.45 + c.r * 0.75);
	ALBEDO = min(c.rgb * tint * 1.2, vec3(1.0)) * (1.0 - lamp - fluid);
	EMISSION = c.rgb * tint * 0.03 * (1.0 - fluid) + step(0.3, tint.g) * (c.rgb * lamp * 1.9 + brew * fluid * 0.75);
	NORMAL = face.xyz;
	brim = face.w;
	ROUGHNESS = 1.0;
}
"""

const ORB_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
""" + NOISE + """
void vertex() {
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(right, vec3(0.0, 1.0, 0.0)));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 n = vec2(44.0, 60.0);
	vec2 p = (floor(UV * n) + 0.5) / n * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float z = sqrt(1.0 - r * r);
	vec3 s = vec3(p.x, -p.y, z);
	float light = dot(s, normalize(vec3(-0.45, 0.75, 0.5)));
	float u = asin(clamp(p.x / max(sqrt(1.0 - p.y * p.y), 0.05), -1.0, 1.0)) + floor(TIME * 5.0) / 5.0 * 0.12;
	float row = floor((p.y * 0.5 + 0.5) * n.y);
	float line = vnoise(vec2(u * 5.0 + row * 0.7, row * 0.55)); // เส้นพันรอบลูกกลม
	float t = 0.42 + light * 0.42 + (step(0.52, line) - 0.5) * 0.24;
	t = floor(clamp(t, 0.0, 1.0) * 6.0) / 6.0;
	vec3 c = mix(vec3(0.05, 0.14, 0.24), vec3(0.75, 0.93, 1.0), t);
	if (r > 0.95) c = light > 0.3 ? vec3(0.8, 0.95, 1.0) : vec3(0.03, 0.07, 0.12);
	ALBEDO = c * c * 1.25;
}
"""

const FOOT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
void fragment() {
	vec2 n = vec2(24.0, 14.0);
	float d = length((floor(UV * n) + 0.5) / n * 2.0 - 1.0);
	ALBEDO = vec3(0.02, 0.015, 0.03);
	ALPHA = d < 0.62 ? 0.62 : d < 1.0 ? 0.32 : 0.0;
}
"""

const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
uniform vec3 color : source_color;
uniform float strength = 0.2;
uniform float narrow = 0.5;
""" + NOISE + """
void fragment() {
	float w = mix(narrow, 1.0, UV.y);
	float x = abs(UV.x - 0.5) * 2.0 / w;
	float a = smoothstep(1.0, 0.35, x) * smoothstep(1.0, 0.75, UV.y) * (1.0 - 0.55 * UV.y);
	a *= 0.75 + 0.5 * vnoise(vec2(UV.x / w * 9.0, UV.y * 1.5 - TIME * 0.08));
	ALBEDO = color * a * strength;
}
"""

const VISTA_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec3 c0 : source_color;
uniform vec3 c1 : source_color;
uniform vec3 c2 : source_color;
uniform vec3 c3 : source_color;
uniform bool flip = false;
void fragment() {
	float t = pow(textureLod(tex, vec2(flip ? 1.0 - UV.x : UV.x, UV.y), 0.0).r, 1.0 / 2.2); // กลับเป็นค่าเทาตามที่วาด
	vec3 c = t < 0.45 ? mix(c0, c1, smoothstep(0.2, 0.45, t)) : t < 0.7 ? mix(c1, c2, (t - 0.45) / 0.25) : mix(c2, c3, (t - 0.7) / 0.3);
	ALBEDO = c * (t > 0.97 ? 2.6 : 1.05);
}
"""
