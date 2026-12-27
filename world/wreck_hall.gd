class_name WreckHall
extends WalkRoom
## ห้องโถงเรือโดยสารร้าง The Quiet Star (HD-2D): แสงดาวลอดหน้าต่างกับรูโหว่ ไฟฉุกเฉินแดง ต้นไม้ที่โตเองสี่สิบปี
## ไฟฟ้าดับจนกว่าจะเรียก power_up() แล้วไฟติดไล่จากขวาไปซ้ายและประตูห้องแกนข้อมูลเปิด
## ฉาก การเดิน และกล้องอยู่ไฟล์นี้ เนื้อเรื่องกับของรางวัลอยู่ที่ game/space/wreck_visit.gd · ภาพจาก scripts/tools/gen_wreck_art.gd
##   var w := WreckHall.new();  viewport.add_child(w);  w.build("Psion")

const CAM := Vector3(0, 7.62, 24.84)
const LOOK_Y := 2.35
const FOV := 16.0
const BAY := 176 * PX # ความกว้างผนัง 1 ช่วง
const WALL := -4.2
const H_WALL := 216 * PX
const AREA := Rect2(-19.0, -3.75, 38.0, 6.2)
const BAYS := ["airlock", "sign", "window", "breach", "window", "bar", "pods", "vault"]
const CARPET := Rect2(0, 208, 64, 48)
const RED := Color(1.0, 0.27, 0.16)
const TEAL := Color(0.42, 0.86, 0.86)
const LAMP := Color(1.0, 0.76, 0.46)

const MOOD := {
	"sun": Color(0.62, 0.82, 0.92), "sun_energy": 3.8, "lamps": 1.0,
	"fill": Color(0.78, 0.78, 0.82), "fill_energy": 0.55, "ambient": Color(0.38, 0.43, 0.5), "ambient_energy": 0.72,
	"hull": Color(0.94, 0.98, 1.0), "haze": Color(0.4, 0.66, 0.76), "haze_density": 0.008,
	"stone": Color(0.3, 0.33, 0.34), "far_stone": Color(0.06, 0.09, 0.1), "sand_light": Color(0.42, 0.48, 0.5), "sky_low": Color(0.55, 0.72, 0.78),
	"shadow_tint": Vector3(0.86, 0.98, 1.1), "light_tint": Vector3(1.04, 1.0, 0.94),
}

## จุดที่ใช้งานได้ (ดู WalkRoom.stations)
const STATIONS := {
	"airlock": {"pos": Vector3(-17.0, 4.05, -4.0), "at": Vector2(-17.0, -3.3), "reach": 1.3, "stand": Vector2(-17.0, -2.9)},
	"log": {"pos": Vector3(-12.6, 2.1, -2.7), "at": Vector2(-12.6, -1.9), "reach": 1.2, "stand": Vector2(-12.6, -1.75)},
	"bags": {"pos": Vector3(-9.9, 2.05, -3.0), "at": Vector2(-9.9, -2.2), "reach": 1.15, "stand": Vector2(-9.9, -2.05)},
	"bar": {"pos": Vector3(7.3, 2.0, -2.6), "at": Vector2(7.3, -1.6), "reach": 1.1, "stand": Vector2(6.9, -1.35)},
	"pod": {"pos": Vector3(11.7, 3.15, -3.3), "at": Vector2(11.7, -2.6), "reach": 1.0, "stand": Vector2(11.7, -2.35)},
	"breaker": {"pos": Vector3(14.6, 2.65, -3.5), "at": Vector2(14.6, -2.9), "reach": 1.05, "stand": Vector2(14.6, -2.6)},
	"core": {"pos": Vector3(17.0, 3.1, -4.2), "at": Vector2(17.0, -3.4), "reach": 1.2, "stand": Vector2(17.0, -3.1)},
}
## สิ่งกีดขวาง (x, z, กว้าง, ลึก)
const BOXES: Array[Rect2] = [Rect2(-15.35, -3.75, 1.5, 0.95), Rect2(-13.85, -3.3, 2.5, 1.05), Rect2(-11.25, -3.75, 2.7, 1.15), Rect2(-8.2, -3.75, 2.4, 1.0),
	Rect2(-4.0, -3.75, 3.3, 1.7), Rect2(1.2, -3.0, 2.5, 0.95), Rect2(3.9, -3.75, 1.7, 0.95), Rect2(5.4, -3.1, 3.8, 0.9), Rect2(9.2, -3.75, 4.6, 0.85),
	Rect2(13.9, -3.75, 1.35, 0.6), Rect2(-16.9, 1.65, 2.6, 0.8), Rect2(-0.6, 1.75, 1.9, 0.7), Rect2(10.0, 1.7, 1.6, 0.75)]

var _cards: Array = [] # [วัสดุ, x] ภาพที่มีไฟติดเมื่อมีไฟฟ้า
var _lamps: Array = [] # [ไฟ, วงแสง, พลัง, x] ไฟที่ติดเมื่อมีไฟฟ้า
var _beacons: Array = [] # [ไฟ, วงแสง] ไฟแดงกะพริบ
var _alarmed: Array[ShaderMaterial] = []
var _floats: Array = [] # ของลอยแถวรูโหว่
var _shutter: ShaderMaterial
var _core: MeshInstance3D
var _core_glow: Array = []
var _torch: OmniLight3D # ไฟฉายติดชุดของผู้เล่น
var _since := -1.0 # วินาทีตั้งแต่ไฟมา (< 0 = ยังดับ)
var _calm := 0.0 # 1 = สัญญาณขอความช่วยเหลือเงียบแล้ว
var used := {} # จุดที่ไม่มีอะไรให้ทำแล้ว


func build(job: String) -> void:
	_setup(MOOD, "liner", 5)
	_build_environment()
	_build_sky()
	_build_camera()
	_build_shell()
	_build_walls()
	_build_lounge()
	_build_far_end()
	_build_floats()
	_build_front()
	_build_air()
	hero = ClassWalker3D.make(job, mood.sun)
	hero.position = Vector3(-17.0, 0.03, -2.3)
	add_child(hero)
	_foot_shadow(hero)
	_torch = _light(Vector3.ZERO, Color(1.0, 0.84, 0.62), 1.15, 4.4)
	get_child(-1).queue_free() # ไม่เอาวงแสงฟุ้งรอบตัว
	_build_post_fx()
	_follow(1.0)


func stations() -> Dictionary:
	var out := STATIONS.duplicate()
	if not open():
		out.erase("core")
	for id: String in used:
		out.erase(id)
	return out


func _solid(p: Vector2) -> bool:
	return not AREA.grow(-BODY).has_point(p) or BOXES.any(func(b: Rect2) -> bool: return b.grow(BODY).has_point(p))


# ================================================================ เหตุการณ์ในห้อง
## ใส่แบตเตอรี่: ไฟไล่ติดทั้งโถงแล้วประตูห้องแกนข้อมูลม้วนขึ้น (ราว 3 วินาที)
func power_up() -> void:
	_since = 0.0
	var t := create_tween()
	t.tween_interval(1.1)
	t.tween_method(func(k: float) -> void: _shutter.set_shader_parameter("shut", 1.0 - floorf(k * 32.0) / 32.0), 0.0, 1.0, 1.7).set_trans(Tween.TRANS_SINE)
	await t.finished


func open() -> bool:
	return _since > 2.7


## หยิบแกนข้อมูล: ไฟแดงที่กะพริบมาสี่สิบปีค่อย ๆ ดับ
func take_core() -> void:
	_core.visible = false
	for g: Node3D in _core_glow:
		g.visible = false
	await create_tween().tween_property(self, "_calm", 1.0, 1.4).finished


## ไฟฟ้าที่ตำแหน่ง x ตอนนี้ (0-1): ติดไล่จากตู้ไฟ มีกะพริบก่อนนิ่ง
func _power(x: float) -> float:
	var t := _since - absf(x - float(STATIONS.breaker.at.x)) * 0.075
	if _since < 0.0 or t < 0.0:
		return 0.0
	return 1.0 if t > 0.9 else (0.85 if fmod(t * 7.0 + x, 1.0) < 0.25 + t * 0.7 else 0.08)


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if _since >= 0.0:
		_since += delta
	for c: Array in _cards:
		(c[0] as ShaderMaterial).set_shader_parameter("power", _power(c[1]))
	for l: Array in _lamps:
		var p := _power(l[3])
		(l[0] as Light3D).light_energy = float(l[2]) * p
		(l[1] as Node3D).visible = p > 0.5
	var beat := pow(maxf(sin(now * 2.3), 0.0), 2.0) * (1.0 - _calm)
	for b: Array in _beacons:
		(b[0] as Light3D).light_energy = 0.5 * (1.0 - _calm) + 4.6 * beat
		(b[1] as Node3D).visible = beat > 0.3
	for m in _alarmed:
		m.set_shader_parameter("alarm", (0.25 + 0.75 * beat) * (1.0 - _calm))
	for f: Array in _floats: # ลอยช้า ๆ ขยับทีละพิกเซล
		var at: Vector3 = f[1]
		var k: float = f[2]
		(f[0] as Node3D).position = at + Vector3(roundf(sin(now * 0.23 + k) * 12.0), roundf(sin(now * 0.41 + k * 2.0) * 8.0), 0) * PX
	if _core != null:
		_core.position.y = 1.02 + roundf(sin(now * 1.4) * 2.0) * PX
	if hero != null:
		_torch.position = hero.position + Vector3(0, 1.35, 0.95)
		_follow(1.0 - exp(-delta * 4.0))


func _follow(k: float) -> void:
	var to := Vector3(clampf(hero.position.x, -13.2, 13.2), 0, hero.position.z * 0.3) + CAM
	camera.position = camera.position.lerp(to, k)


# ================================================================ กล้อง แสง และข้างนอก
func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 10.0
	camera.far = 200.0
	var focus := (CAM - Vector3(0, LOOK_Y, 0)).length()
	var at := CameraAttributesPractical.new()
	at.dof_blur_near_enabled = true
	at.dof_blur_near_distance = focus - 4.2
	at.dof_blur_near_transition = 2.4
	at.dof_blur_amount = 0.1
	camera.attributes = at
	add_child(camera)
	camera.look_at_from_position(CAM, Vector3(0, LOOK_Y, 0))
	camera.current = true


func _build_sky() -> void:
	for c in get_children(): # แสงดาวเฉียงลงมาทางหน้าต่าง
		if c is DirectionalLight3D and c.shadow_enabled:
			c.rotation_degrees = Vector3(-27, 163, 0)
			c.light_volumetric_fog_energy = 1.5
	var sky: Dictionary = SpaceKit.ZONE_SKY[2]
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(96, 54)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(SpaceKit.SKY_SHADER)
	m.set_shader_parameter("grid", Vector2(720, 405))
	m.set_shader_parameter("speed", 0.25)
	for k: String in ["deep", "low", "cloud", "glow"]:
		m.set_shader_parameter(k, Color(sky[k]))
	mi.material_override = m
	mi.position = Vector3(0, -7, -60)
	_no_shadow(mi)
	add_child(mi)
	var p := SpaceKit.planet("brume", 7.5)
	p.position = Vector3(-4.6, -1.9, -40)
	add_child(p)


# ================================================================ โครงห้อง
func _build_shell() -> void:
	var w := BAY * BAYS.size()
	_hull(Vector3(w + 6, 0.5, 14), Vector3(0, -0.25, WALL + 6.9), DECK, 0.5)
	for q: Array in [[-19.4, -4.7], [-0.9, 13.6]]: # พรมขาดตรงรูโหว่
		var c := _hull(Vector3(float(q[1]) - float(q[0]), 0.03, 48 * PX), Vector3((float(q[0]) + float(q[1])) * 0.5, 0.0, LANE + 0.05), CARPET)
		_no_shadow(c)
	var roof := _hull(Vector3(w + 8, 0.6, 16), Vector3(0, 6.4, 3.4), MONO) # เพดานกันแสงรั่ว (กล้องมองทะลุ)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_hull(Vector3(w + 8, 3.0, 0.3), Vector3(0, H_WALL + 1.48, WALL + 0.12), GREEBLE)
	_hull(Vector3(w + 8, 18 * PX, 0.34), Vector3(0, H_WALL + 0.2, WALL + 0.16), TRIM)
	for s: float in [-1.0, 1.0]:
		_hull(Vector3(3.0, 9, 0.3), Vector3(s * (w * 0.5 + 1.45), 3.0, WALL + 0.25), PANEL)
		_hull(Vector3(0.34, 9, 0.2), Vector3(s * (w * 0.5 + 0.1), 3.0, WALL + 0.35), RIB)


func _card_mat(tex: Texture2D, x: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(CARD_SHADER)
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("tint", mood.hull)
	_cards.append([m, x])
	return m


## ภาพแบนหันหากล้อง ฐานอยู่ที่ pos
func _flat(n: String, pos: Vector3, flip := false) -> ShaderMaterial:
	var tex: Texture2D = load("res://art/ship/wreck/%s.png" % n)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(tex.get_width(), tex.get_height()) * PX
	q.center_offset.y = q.size.y * 0.5
	mi.mesh = q
	var m := _card_mat(tex, pos.x)
	m.set_shader_parameter("flip", flip)
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED # แสงดาวลอดเฉพาะช่องที่โปร่ง
	add_child(mi)
	return m


func _build_walls() -> void:
	for i in BAYS.size():
		var m := _flat("wall_" + BAYS[i], Vector3((i - (BAYS.size() - 1) * 0.5) * BAY, 0, WALL), i == 4)
		if BAYS[i] in ["airlock", "vault"]:
			_alarmed.append(m)
	for x: float in [-17.0, 17.0]:
		_beacon(Vector3(x, 4.5 if x < 0.0 else 4.55, WALL + 0.75))
	for q: Array in [[-13.55, 2.95, 2.1], [-10.7, 2.95, 2.1], [12.14, 4.1, 2.4], [7.3, 3.3, 2.5], [-7.3, 5.0, 1.8], [2.4, 5.0, 1.8], [-2.4, 5.0, 1.4], [-17.0, 5.0, 1.4]]:
		_lamp(Vector3(q[0], q[1], WALL + 0.8), LAMP, q[2], 4.2)
	_lamp(Vector3(17.0, 2.3, WALL + 0.7), TEAL, 1.3, 3.0)


func _lamp(pos: Vector3, col: Color, energy: float, radius: float) -> void:
	var l := _light(pos, col, energy, radius)
	_lamps.append([l, get_child(-1), l.light_energy, pos.x])


func _beacon(pos: Vector3) -> void:
	var l := _light(pos, RED, 2.0, 5.0)
	_beacons.append([l, get_child(-1)])


## ของตั้งพื้น หันหากล้อง (ภาพใน art/ship/wreck)
func _thing(n: String, pos: Vector3, flip := 1.0, grow := 1.0) -> MeshInstance3D:
	var mi := _ship_prop("wreck/" + n, pos, flip, grow)
	var m := mi.material_override as ShaderMaterial
	m.shader = _shader(PROP_CODE)
	_cards.append([m, pos.x])
	return mi


func _build_lounge() -> void:
	_thing("cart", Vector3(-14.6, 0, -3.2))
	_thing("desk", Vector3(-12.6, 0, -2.7))
	_lamp(Vector3(-12.0, 1.35, -2.2), Color(0.6, 0.95, 0.8), 0.7, 1.8)
	_thing("luggage", Vector3(-9.9, 0, -3.0))
	_thing("sofa", Vector3(-7.0, 0, -3.1))
	_thing("girder", Vector3(-1.9, 0, -3.5))
	_thing("chandelier", Vector3(-2.6, 0, -2.35))
	_thing("rubble", Vector3(-0.6, 0, -3.2))
	_thing("piano", Vector3(2.45, 0, -2.5))
	_thing("stool", Vector3(0.75, 0, -2.1))
	_thing("wild", Vector3(4.75, 0, -3.35))
	_glow_spot(Vector3(4.75, 1.9, -2.8), Color(0.5, 0.95, 0.7), 0.7, 2.6)
	_thing("counter", Vector3(7.3, 0, -2.5))
	for x: float in [6.1, 7.7, 8.7]:
		_thing("stool", Vector3(x, 0, -2.12))
	for q: Array in [[3.3, 5.75, 1.0], [5.9, 5.9, -1.0], [-4.4, 5.6, -1.0], [-0.5, 5.8, 1.0], [-8.9, 5.95, 1.0]]: # เถาห้อยจากเพดาน
		var tall := 104 * PX
		_no_shadow(_thing("vine", Vector3(q[0], float(q[1]) - tall, WALL + 0.35), q[2]))


func _build_far_end() -> void:
	_thing("sleeper", Vector3(10.05, 0, -3.35))
	_thing("sleeper_open", Vector3(11.7, 0, -3.35))
	_thing("sleeper", Vector3(13.2, 0, -3.35), -1.0)
	for x: float in [10.05, 13.2]:
		_glow_spot(Vector3(x, 1.2, -2.7), TEAL, 0.65, 2.0)
	var b := _thing("breaker", Vector3(14.62, 0, -3.65))
	_alarmed.append(b.material_override)
	_flat("vault_in", Vector3(17.0, -0.1, WALL - 0.55))
	_shutter = _flat("shutter", Vector3(17.0, 0.3, WALL - 0.12))
	_core = _thing("core", Vector3(17.0, 1.02, WALL - 0.45))
	_glow_spot(Vector3(17.0, 1.35, WALL + 0.1), TEAL, 1.9, 2.4)
	_core_glow = [get_child(-1), get_child(-2)]


func _glow_spot(pos: Vector3, col: Color, energy: float, radius: float) -> void:
	_light(pos, col, energy, radius)


## แรงโน้มถ่วงเสียแถวรูโหว่ ของเลยลอยค้างมาสี่สิบปี
func _build_floats() -> void:
	for q: Array in [["f_chair", -4.3, 2.3, -1.5], ["f_cup", -3.3, 3.0, -1.2], ["f_book", -1.0, 2.55, -1.0], ["f_bottle", -2.1, 3.5, -1.8], ["f_case", 0.3, 3.05, -1.9],
			["f_cup", 0.1, 1.9, -0.9], ["f_book", -5.2, 3.4, -2.2]]:
		var at := Vector3(q[1], q[2], q[3])
		_floats.append([_thing(q[0], at), at, at.x * 3.7])


func _build_front() -> void:
	_thing("rubble", Vector3(-15.6, 0, 1.95), -1.0)
	_thing("rubble", Vector3(0.35, 0, 2.0))
	_thing("rubble2", Vector3(-3.6, 0, 1.5))
	_thing("rubble2", Vector3(-1.4, 0, 0.75), -1.0)
	_thing("rubble2", Vector3(16.2, 0, 1.6))
	_thing("stool", Vector3(10.8, 0, 2.0))
	var dark := Color(0.16, 0.2, 0.25)
	for q: Array in [["wild", -18.6, 1.0, -1.5], ["luggage", -11.6, 1.0, 0.25], ["sofa", -6.4, -1.0, 0.3], ["chandelier", 5.4, 1.0, 0.1], ["luggage", 10.2, -1.0, 0.05], ["wild", 18.4, -1.0, -1.5]]: # เงาเบลอหน้าเลนส์
		var mi := _thing(q[0], Vector3(q[1], q[3], 7.9), q[2], 1.1)
		(mi.material_override as ShaderMaterial).set_shader_parameter("tint", dark)
		_no_shadow(mi)


func _build_air() -> void:
	_build_dust()
	var p := get_child(-1) as GPUParticles3D
	p.amount = 420
	p.visibility_aabb = AABB(Vector3(-24, -3, -14), Vector3(48, 10, 26))
	(p.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(20, 2.4, 5)
	(p.process_material as ParticleProcessMaterial).initial_velocity_min = 0.05
	(p.process_material as ParticleProcessMaterial).initial_velocity_max = 0.3
	for x: float in [-7.9, 1.8]: # ลำแสงดาวจากหน้าต่าง
		_beam(Vector3(x - 0.9, 0.0, -1.9), 4.6, 1.6, 2.3, mood.sun, 0.1, -13.0)
	_beam(Vector3(-3.5, 0.0, -1.7), 5.0, 2.2, 3.4, mood.sun, 0.13, -13.0)
	for i in 3: # ปลายบนจางหาย ไม่เห็นขอบลำแสงบนหน้าต่าง
		((get_child(-1 - i) as MeshInstance3D).material_override as ShaderMaterial).shader = _shader(BEAM_SHADER.replace("smoothstep(1.0, 0.75, UV.y)", "smoothstep(1.0, 0.75, UV.y) * smoothstep(0.0, 0.45, UV.y)"))


## ของตั้งพื้นแบบเดียวกับในยาน แต่ไฟแยกเป็นไฟฟ้า (power) กับไฟฉุกเฉิน (alarm)
static var PROP_CODE := SHIP_PROP_SHADER.replace("uniform float flip = 1.0;", "uniform float flip = 1.0;\nuniform float power = 0.0;\nuniform float alarm = 1.0;") \
	.replace("ALBEDO = min(c.rgb * tint * 1.2, vec3(1.0)) * (1.0 - lamp - fluid);", "float lit = c.a > 0.85 ? alarm : power;\n\tALBEDO = min(c.rgb * tint * 1.2, vec3(1.0)) * (1.0 - fluid) * (1.0 - lamp * (0.65 + 0.35 * lit));") \
	.replace("c.rgb * lamp * 1.9", "c.rgb * lamp * lit * 1.7")

const CARD_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, cull_disabled;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec3 tint : source_color;
uniform bool flip = false;
uniform float shut = 1.0; // บานม้วน: 0 = เก็บหมด, 1 = ลงสุด
uniform float power = 0.0;
uniform float alarm = 1.0;
""" + BRUSH + """
void fragment() {
	vec2 uv = vec2(flip ? 1.0 - UV.x : UV.x, UV.y + 1.0 - shut);
	if (uv.y > 1.0) discard;
	vec4 c = textureLod(tex, uv, 0.0);
	if (c.a < 0.4) discard;
	cel = floor(uv * vec2(textureSize(tex, 0)));
	float lamp = step(c.a, 0.95);
	float lit = c.a > 0.85 ? alarm : power;
	ALBEDO = min(c.rgb * tint * 1.3, vec3(1.0)) * (1.0 - lamp * (0.6 + 0.4 * lit));
	EMISSION = c.rgb * lamp * lit * 1.7;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
}
"""
