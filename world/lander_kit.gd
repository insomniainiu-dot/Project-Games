class_name LanderKit
extends WalkRoom
## ยานลงจอดใน hideout แบบ 2.5D: ภาพพิกเซลวาดมือแยกชิ้น ตั้งซ้อนกันเป็นชั้น (มองจากท้ายยาน) มีกลไกขยับ และขั้นตอนบินออก
##   _build_lander() สร้างที่ LANDER · _run_lander(now, delta) ขยับทุกเฟรม · ฉากบินออกเรียกฟังก์ชันท้ายไฟล์ตามจังหวะ
## พิกัดของชิ้นยานวัดจากพื้นใต้ยาน (+z = ท้ายยานหันหากล้อง) ภาพทั้งหมดมาจาก scripts/tools/gen_lander_art.gd

const ART := "res://art/ship/lander/%s.png"
const LANDER := Vector3(0, HALL_Y, -9.4) # ที่จอดยาน
const TABLE_TURN := 45.0 # แท่นล็อกหมุนปลดก่อนออกบิน (องศา)
const HINGE := Vector3(0, 0.5, 0.36) # บานพับทางลาด
const RAMP_LEN := 1.42
const RAMP_DOWN := 20.6 # องศา ปลายแตะพื้น
const LIFT := 0.42
const COLD := Color(0.45, 0.78, 1.0)
const HOT := Color(1.0, 0.52, 0.16)
const WARM := Color(1.0, 0.72, 0.46)
const ARM_UP := 29.0 # ความยาวแขนกล (พิกเซล)
const ARM_LOW := 29.0

var _ship: Node3D
var _table: Node3D # แท่นหมุนใต้ยาน
var _ramp: Node3D
var _hoses: Node3D
var _under: MeshInstance3D # เงาใต้ท้อง
var _bay_light: OmniLight3D
var _pods: Array[Node3D] = []     # ปากไอพ่น กดลงพื้นได้
var _fans: Array[ShaderMaterial] = []
var _fan_turn := 0.0
var _nozzles: Array[ShaderMaterial] = [] # กลีบปากท่อ 5 จังหวะ
var _flaps: Array[ShaderMaterial] = []
var _tips: Array[ShaderMaterial] = []     # ปลายปีกพับ
var _rudders: Array[ShaderMaterial] = []
var _vents: Array[ShaderMaterial] = []
var _legs: Array[Node3D] = []
var _arms: Array[Dictionary] = [] # แขนกลซ่อมบำรุง
var _dish: ShaderMaterial
var _beacons: Array[Node3D] = []
var _jets: Array[OmniLight3D] = []
var _plumes: Array[ShaderMaterial] = []
var _cores: Array[ShaderMaterial] = []
var _vapour: Array[ShaderMaterial] = []
var _power := 0.0   # แรงเครื่องยนต์ 0..1
var _tilt := 0.0    # ปากไอพ่นก้มลงพื้น 0..1
var _stow := 0.0    # แขนกลหดกลับ 0..1
var _wing := 0.0    # ปลายปีกกางออก 0..1


# ================================================================ สร้าง
func _build_lander() -> void:
	_table = _node(LANDER)
	_into = _table
	_ring(Vector3(0, -0.02, 0), 2.7, 0.06, Color(0.4, 0.38, 0.36), 0.3)
	for i in 12: # ไฟรอบแท่นหมุน
		var a := TAU * i / 12.0
		_strip(Vector3(0.12, 0.03, 0.05), Vector3(cos(a), 0, sin(a)) * 2.52 + Vector3(0, 0.05, 0), 1.6).rotation.y = PI * 0.5 - a
	_ship = _node(LANDER, self)
	_into = _ship
	_wings()
	_hull_cards()
	_bay()
	for s: float in [-1.0, 1.0]:
		_pod(s)
		var leg := _card("leg", Vector3(s * 0.98, 0.02, 0.18), Vector2(13, 40))
		_legs.append(leg)
	_fold_ramp(0.0)
	_into = self
	_under = _ship_shadow()
	for s: float in [-1.0, 1.0]:
		_steam(LANDER + Vector3(s * 1.2, 0.0, 0.9), s)
		_steam(LANDER + Vector3(s * 2.0, 0.0, 0.2), s)
		_arm(s)
	for q: Array in [[Vector3(-2.2, 2.9, 3.4), 1.5], [Vector3(1.6, 1.6, 3.6), 1.0]]: # ไฟส่องลำ (มองไม่เห็นโคม) ให้เห็นท้ายยานชัดทั้งที่ย้อนแสง
		var o := OmniLight3D.new()
		o.position = LANDER + q[0]
		o.light_color = Color(0.86, 0.9, 1.0)
		o.light_energy = q[1]
		o.omni_range = 6.5
		o.light_volumetric_fog_energy = 0.0
		add_child(o)
	_hoses = _node(LANDER)
	_into = _hoses
	for s: float in [-1.0, 1.0]: # สายเติมเชื้อเพลิง
		_card("hose", Vector3(s * 1.2, 0.0, 0.62), Vector2(4, 42), s)
	_into = self


## ภาพ 1 ชิ้น ตั้งตรงหันหากล้อง: at = จุดหมุนในภาพ (พิกเซล) ซึ่งจะวางตรง pos
## room = รัศมีของแผ่น (พิกเซล) สำหรับชิ้นที่หมุนหรือยืดได้ ภาพหมุนบนตารางพิกเซลเดิม ขอบไม่เบลอ
func _card(n: String, pos: Vector3, at: Vector2, flip := 1.0, room := 0.0) -> MeshInstance3D:
	var tex: Texture2D = load(ART % n)
	var size := Vector2(tex.get_width(), tex.get_height())
	var hold := Vector2(at.x if flip > 0.0 else size.x - at.x, at.y)
	if room > 0.0:
		size = Vector2.ONE * room * 2.0
		hold = Vector2.ONE * room
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size * px
	q.center_offset = Vector3(size.x * 0.5 - hold.x, hold.y - size.y * 0.5, 0) * px
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(CARD_SHADER)
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("cells", size)
	m.set_shader_parameter("hold", hold)
	m.set_shader_parameter("at", at)
	m.set_shader_parameter("flip", flip)
	m.set_shader_parameter("tint", mood.hull)
	mi.material_override = m
	mi.position = pos
	_into.add_child(mi)
	return mi


func _mat(mi: MeshInstance3D) -> ShaderMaterial:
	return mi.material_override


func _hull_cards() -> void:
	_card("roof", Vector3(0, 1.84, -0.35), Vector2(42, 39))
	for i in 3: # บานระบายอากาศบนหลังคา
		_vents.append(_mat(_card("vent", Vector3(0, 2.26 - i * 0.12, -0.3 + i * 0.01), Vector2(15, 0), 1.0, 17.0)))
	for s: float in [-1.0, 1.0]:
		_card("fin", Vector3(s * 0.84, 1.98, -0.42), Vector2(24, 41), -s)
		_rudders.append(_mat(_card("rudder", Vector3(s * 1.0, 2.28, -0.4), Vector2(11, 25), -s, 28.0)))
	_strip(Vector3(px, 0.62, px), Vector3(0.34, 3.1, -0.5), 0.0, Color(0.1, 0.09, 0.09)) # เสาอากาศ
	_beacons.append(_strip(Vector3(0.07, 0.07, 0.07), Vector3(0.34, 3.42, -0.5), 4.0, Color(1.0, 0.25, 0.12)))
	_strip(Vector3(px * 2.0, 0.3, px), Vector3(-0.3, 2.98, -0.5), 0.0, Color(0.16, 0.13, 0.11))
	_dish = _mat(_card("dish", Vector3(-0.3, 3.2, -0.48), Vector2(15, 7), 1.0, 17.0))
	_card("body", Vector3(0, 0.22, 0.3), Vector2(64, 72))


func _wings() -> void:
	_card("wing", Vector3(0, 2.0, -0.55), Vector2(114, 24))
	for s: float in [-1.0, 1.0]:
		for k in 2: # แฟลปท้ายปีก
			_flaps.append(_mat(_card("flap", Vector3(s * (1.5 + k * 1.02), 2.1, -0.5), Vector2(16, 0), 1.0, 18.0)))
		var tip := _card("tip", Vector3(s * 3.04, 2.18, -0.52), Vector2(5, 6), s, 46.0) # ปลายปีกพับลงตอนจอด
		_tips.append(_mat(tip))


## ห้องท้ายยาน เดินเข้าไปได้จริง: แผ่นตัวถังมีช่องประตู ข้างในเป็นอีกภาพอยู่ลึกเข้าไป
func _bay() -> void:
	_card("bay", Vector3(0, 0.12, -0.92), Vector2(42, 66))
	_bay_light = _light(Vector3(0, 1.45, -0.4), WARM, 1.9, 2.6)
	_ramp = _node(HINGE)
	for n: String in ["ramp", "hatch"]: # สองด้านของแผ่นเดียวกัน
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(1.3, RAMP_LEN)
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = _shader(CARD_SHADER)
		m.set_shader_parameter("tex", load(ART % n))
		m.set_shader_parameter("cells", Vector2(48, 52))
		m.set_shader_parameter("tint", mood.hull)
		m.set_shader_parameter("flat_on", true)
		mi.material_override = m
		mi.position = Vector3(0, 0.0 if n == "ramp" else -0.012, RAMP_LEN * 0.5)
		if n == "hatch":
			mi.rotation.x = PI
		_ramp.add_child(mi)


## ฝักเครื่องยนต์: ตัวฝัก เปลวข้างใน ใบพัดหมุน กลีบปากท่อหุบ-บาน
func _pod(s: float) -> void:
	_card("cowl", Vector3(s * 2.02, 1.42, 0.1), Vector2(32, 38))
	var pod := _node(Vector3(s * 2.02, 1.42, 0.1))
	pod.set_meta("y", 1.42)
	var keep := _into
	_into = pod
	var glow := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 34.0 * px
	glow.mesh = q
	glow.position.z = 0.02
	var m := ShaderMaterial.new()
	m.shader = _shader(CORE_SHADER)
	glow.material_override = m
	_no_shadow(glow)
	pod.add_child(glow)
	_cores.append(m)
	_fans.append(_flat_wheel(FAN, Vector3(0, 0, 0.04), 0.45, 9, Color(1.3, 1.15, 1.0)))
	var noz := _card("nozzle", Vector3(0, 0, 0.06), Vector2(24, 24), 1.0, 24.0)
	_mat(noz).set_shader_parameter("frames", 5)
	_nozzles.append(_mat(noz))
	var l := _light(Vector3(0, 0, 0.75), HOT, 1.0, 3.2)
	l.set_meta("e", l.light_energy)
	l.set_meta("rest", l.light_energy)
	_flames.append(l)
	_jets.append(l)
	for ring: Array in [[2.3, HOT], [0.95, Color(1.0, 0.86, 0.62)]]: # เปลวตอนเร่งเครื่อง (ปกติดับ)
		_halo(Vector3(0, 0, 0.5), ring[1], ring[0], 0.0)
		_plumes.append((pod.get_child(-1) as MeshInstance3D).material_override)
	_pods.append(pod)
	_into = keep


func _ship_shadow() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(150, 58) * px
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(CONTACT_SHADER)
	m.set_shader_parameter("cells", Vector2(150, 58))
	mi.material_override = m
	mi.position = LANDER + Vector3(0, 0.055, 0.1)
	_no_shadow(mi)
	_into.add_child(mi)
	return mi


## แขนกลห้อยจากเพดานทางเดิน เชื่อมตัวถัง
func _arm(s: float) -> void:
	var base := _node(LANDER + Vector3(s * 1.75, 3.45, 1.0))
	_into = base
	var low := _card("arm_low", Vector3.ZERO, Vector2(7, 6), 1.0, 33.0)
	var up := _card("arm_up", Vector3(0, 0, 0.01), Vector2(8, 7), 1.0, 40.0)
	_card("arm_base", Vector3(0, 0.0, 0.02), Vector2(15, 14))
	var hand := _node(Vector3.ZERO)
	_into = hand
	var spark := _light(Vector3(0, 0, 0.05), Color(0.7, 0.88, 1.0), 2.4, 1.5)
	var bits := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * PX * 1.2
	bm.material = MeshFactory.glow_mat(Color(1.0, 0.8, 0.5), 4.0)
	bits.mesh = bm
	bits.amount = 14
	bits.lifetime = 0.5
	bits.direction = Vector3(0, 0.6, 1)
	bits.spread = 60.0
	bits.initial_velocity_min = 0.7
	bits.initial_velocity_max = 1.7
	bits.gravity = Vector3(0, -4.5, 0)
	bits.local_coords = false
	hand.add_child(bits)
	_arms.append({"base": base, "up": _mat(up), "low": _mat(low), "elbow": low, "hand": hand, "spark": spark, "halo": hand.get_child(hand.get_child_count() - 2), "bits": bits, "s": s})
	_into = self


# ================================================================ ขยับทุกเฟรม
func _run_lander(now: float, delta: float) -> void:
	_fan_turn += delta * (2.2 + _power * 26.0)
	for i in _fans.size(): # ใบพัดหมุนช้า ๆ ตอนอุ่นเครื่อง
		_fans[i].set_shader_parameter("turn", _fan_turn * (1.0 if i == 0 else -1.0))
	for i in _nozzles.size(): # กลีบปากท่อหุบ-บานทดสอบ เร่งเครื่อง = บานสุด
		var open := lerpf(smoothstep(0.15, 0.85, sin(now * 0.8 + i * 0.5) * 0.5 + 0.5), 1.0, _power)
		_nozzles[i].set_shader_parameter("frame", roundi(open * 4.0))
	for i in _pods.size(): # ปากไอพ่นขยับหาศูนย์ทีละพิกเซล / กดลงพื้นตอนยกตัว
		var test := sin(now * 0.55 + i * PI) * smoothstep(0.55, 0.95, sin(now * 0.23)) * (1.0 - _power)
		_pods[i].position.y = float(_pods[i].get_meta("y")) + roundf(test * 1.4 - _tilt * 5.0) * px
		_pods[i].scale.y = 1.0 - _tilt * 0.22
	for i in _flaps.size(): # แฟลปเช็กทีละชิ้น
		var f := sin(now * 1.7 - i * 0.9) * smoothstep(-0.2, 0.3, sin(now * 0.42)) * (1.0 - _power) + _tilt * 0.8
		_flaps[i].set_shader_parameter("grow", Vector2(1.0, 0.75 + 0.45 * f))
	for i in _rudders.size():
		_rudders[i].set_shader_parameter("turn", sin(now * 1.1 + 1.0) * 0.2 * smoothstep(0.0, 0.4, sin(now * 0.31 + 2.0)))
	for i in _vents.size():
		_vents[i].set_shader_parameter("grow", Vector2(1.0, 1.0 - 0.72 * maxf(0.0, sin(now * 0.7 - i * 0.35)) * (1.0 - _power * 0.8)))
	for i in _tips.size():
		var s := -1.0 if i == 0 else 1.0
		_tips[i].set_shader_parameter("turn", -s * lerpf(1.32 + sin(now * 0.6 + i) * 0.05, -0.04, _wing))
	var spin := cos(now * 1.4)
	_dish.set_shader_parameter("grow", Vector2(signf(spin) * maxf(absf(spin), 0.16), 1.0))
	for i in _beacons.size(): # ไฟกะพริบ
		_beacons[i].visible = fmod(now + i * 0.7, 1.4) < 0.45
	if _power == 0.0 and _tilt == 0.0: # ระบบไฮดรอลิกพยุงลำขึ้นลงเบา ๆ ขาจอดยืดหด
		var y := roundf(sin(now * 1.3) * 0.8) * px
		_ship.position.y = LANDER.y + y
		for l in _legs:
			l.position.y = 0.02 - y
	_under.transparency = clampf((_ship.position.y - LANDER.y) * 1.2 + (1.0 - _ship.scale.x) * 8.0, 0.0, 1.0)
	for a in _arms:
		_move_arm(a, now)


func _move_arm(a: Dictionary, now: float) -> void:
	var s: float = a.s
	var t: float = now * 0.5 + (0.0 if s > 0 else 2.1)
	var reach := smoothstep(-0.25, 0.35, sin(t)) * (1.0 - _stow) # ยื่นไปทำงาน แล้วหดกลับเป็นรอบ
	var up := s * lerpf(1.35, 0.35 + sin(t * 3.0) * 0.12, reach) # มุมจากแนวดิ่ง
	var low := up - s * lerpf(2.5, 0.75 + sin(t * 3.0 + 1.0) * 0.2, reach)
	(a.up as ShaderMaterial).set_shader_parameter("turn", up)
	(a.low as ShaderMaterial).set_shader_parameter("turn", low)
	var elbow := (Vector2(sin(up), -cos(up)) * ARM_UP).round() * px
	var tip := elbow + (Vector2(sin(low), -cos(low)) * ARM_LOW).round() * px
	(a.elbow as Node3D).position = Vector3(elbow.x, elbow.y, 0)
	(a.hand as Node3D).position = Vector3(tip.x, tip.y, 0.04)
	(a.base as Node3D).position.y = LANDER.y + 3.45 + roundf(_stow * 18.0) * px
	var weld := reach > 0.95 and fmod(now * 1.3 + s, 2.0) < 1.3
	(a.bits as CPUParticles3D).emitting = weld
	(a.spark as Node3D).visible = weld and randf() > 0.25
	(a.halo as Node3D).visible = (a.spark as Node3D).visible


# ================================================================ ขั้นตอนบินออก (เรียกจาก MothershipHall.depart)
func _turn_table(yaw: float) -> void:
	_table.rotation_degrees.y = yaw


## ทางลาดพับขึ้นเป็นประตูท้าย
func _fold_ramp(k: float) -> void:
	_ramp.rotation_degrees.x = lerpf(RAMP_DOWN, -90.0, k)
	_bay_light.light_energy = 1.9 * (1.0 - k * 0.8)


func _throttle(k: float) -> void:
	_power = k
	for l in _jets:
		l.set_meta("e", float(l.get_meta("rest")) * (1.0 + k * 3.0))
	for i in _plumes.size():
		_plumes[i].set_shader_parameter("strength", k * (0.32 if i % 2 == 0 else 0.8))
	for m in _cores:
		m.set_shader_parameter("power", k)
	for m in _vapour:
		m.set_shader_parameter("power", 1.0 + k * 1.6)


func _raise_legs(k: float) -> void:
	for l in _legs:
		l.position.y = 0.02 + roundf(k * 24.0) * px


## 0 = ลอยอยู่ในทางเดิน, 1 = ลับขอบฟ้า
func _fly(k: float) -> void:
	var far := pow(k, 2.6)
	_wing = smoothstep(0.1, 0.32, far)
	var bank := sin(clampf((far - 0.1) / 0.9, 0.0, 1.0) * PI)
	_ship.position = LANDER + Vector3(1.1 * far, LIFT - 11.0 * pow(maxf(0.0, far - 0.1), 1.25), -56.0 * far)
	_ship.rotation.z = -0.2 * bank # เอียงในระนาบภาพ
	_ship.scale = Vector3.ONE * (1.0 - 0.36 * far) # เลนส์แคบทำให้ของไกลดูใหญ่ ย่อช่วยให้ดูบินไกลออกไป
	for m in _vapour:
		m.set_shader_parameter("power", lerpf(2.6, 0.3, k))


## ภาพชิ้นส่วน: หมุน ยืด พลิก สลับเฟรมบนตารางพิกเซลเดิม รับแสงแบบเดียวกับตัวละคร
const CARD_SHADER := """
shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec2 cells = vec2(32.0); // ขนาดแผ่น (พิกเซล)
uniform vec2 hold = vec2(0.0);   // จุดหมุนบนแผ่น
uniform vec2 at = vec2(0.0);     // จุดหมุนในภาพ
uniform float turn = 0.0;        // ทวนเข็ม (เรเดียน)
uniform vec2 grow = vec2(1.0);
uniform float flip = 1.0;
uniform int frames = 1;
uniform int frame = 0;
uniform bool flat_on = false; // แผ่นนอน ใช้ทิศของผิวจริง
uniform vec3 tint : source_color = vec3(1.0);
""" + SpriteLight.CODE + """
vec4 dot_at(vec2 q) {
	vec2 p = q + 0.5 - hold;
	p = vec2(cos(turn) * p.x - sin(turn) * p.y, sin(turn) * p.x + cos(turn) * p.y) / grow;
	p.x *= flip;
	vec2 s = floor(p + at + 0.001);
	vec2 n = vec2(textureSize(tex, 0));
	n.x /= float(frames);
	if (s.x < 0.0 || s.y < 0.0 || s.x >= n.x || s.y >= n.y) return vec4(0.0);
	return texelFetch(tex, ivec2(s) + ivec2(int(n.x) * frame, 0), 0);
}
void fragment() {
	vec2 q = floor(UV * cells);
	vec4 c = dot_at(q);
	if (c.a < 0.4) discard;
	cel = q;
	brim = 0.0;
	if (!flat_on) {
		vec4 face = figure(vec4(dot_at(q - vec2(2.0, 0.0)).a, dot_at(q + vec2(2.0, 0.0)).a, dot_at(q - vec2(0.0, 2.0)).a, dot_at(q + vec2(0.0, 2.0)).a),
			vec4(dot_at(q - vec2(5.0, 0.0)).a, dot_at(q + vec2(5.0, 0.0)).a, dot_at(q - vec2(0.0, 5.0)).a, dot_at(q + vec2(0.0, 5.0)).a), VIEW_MATRIX, INV_VIEW_MATRIX);
		NORMAL = face.xyz;
		brim = face.w;
	}
	float lamp = step(c.a, 0.9);
	ALBEDO = min(c.rgb * tint * 1.25, vec3(1.0)) * (1.0 - lamp);
	EMISSION = c.rgb * tint * 0.04 + c.rgb * lamp * 1.9;
	ROUGHNESS = 1.0;
}
"""


## ไอน้ำพุ่งออกข้าง (พิกเซล ไล่จางเป็นขั้น)
func _steam(pos: Vector3, side: float) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(56, 36) * px
	q.center_offset = Vector3(side * q.size.x * 0.5, q.size.y * 0.5, 0)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(STEAM_SHADER)
	m.set_shader_parameter("flip", side)
	m.set_shader_parameter("seed", pos.x * 3.7)
	m.set_shader_parameter("color", (mood.sun as Color).lerp(Color(0.8, 0.78, 0.75), 0.6))
	mi.material_override = m
	mi.position = pos
	_no_shadow(mi)
	_vapour.append(m)
	_into.add_child(mi)


## ไฟในปากไอพ่น: แกนสว่าง เปลวไหลวนเป็นขั้นสี
const CORE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float power = 0.0;
""" + NOISE + """
void fragment() {
	vec2 q = (floor(UV * 34.0) + 0.5) / 34.0 - 0.5;
	float r = length(q) * 2.0;
	if (r > 1.0) discard;
	float t = floor(TIME * 10.0) / 10.0;
	float a = atan(q.y, q.x) / 6.28318;
	float s = vnoise(vec2(a * 9.0 + 20.0 + t * 0.7, r * 3.0 - t * 2.2)) * 0.6 + vnoise(vec2(a * 18.0 + 9.0 - t, r * 6.0 - t * 3.0)) * 0.4;
	float heat = 1.3 - r * (0.95 - 0.35 * power) + (s - 0.5) * 0.7 + power * 0.25;
	heat = floor(clamp(heat, 0.0, 1.0) * 6.0) / 6.0;
	vec3 c = mix(vec3(0.16, 0.025, 0.01), vec3(1.0, 0.32, 0.05), smoothstep(0.1, 0.55, heat));
	c = mix(c, vec3(1.0, 0.88, 0.6), smoothstep(0.55, 0.95, heat));
	ALBEDO = c * (0.8 + heat * (1.3 + power * 1.6));
}
"""

const STEAM_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform vec3 color : source_color;
uniform float flip = 1.0;
uniform float seed = 0.0;
uniform float power = 1.0;
""" + NOISE + """
void fragment() {
	vec2 n = vec2(56.0, 36.0);
	vec2 q = floor(vec2(flip > 0.0 ? UV.x : 1.0 - UV.x, 1.0 - UV.y) * n); // x = ห่างจากปากท่อ, y = สูงจากพื้น
	float t = floor(TIME * 9.0) / 9.0 + seed;
	float far = q.x / n.x;
	float puff = 0.55 + 0.45 * sin(t * 1.3); // พ่นเป็นจังหวะ
	float s = vnoise(vec2(q.x * 0.11 - t * 1.9, q.y * 0.16 - t * 0.35 + seed)) * 0.65 + vnoise(vec2(q.x * 0.24 - t * 2.6, q.y * 0.3)) * 0.35;
	float tall = (0.12 + far * 0.75) * n.y;
	float a = s * smoothstep(tall, tall * 0.25, q.y) * smoothstep(1.0, 0.35, far) * smoothstep(0.0, 0.06, far) * (0.4 + puff) * power;
	a = floor(clamp(a * 2.1, 0.0, 1.0) * 5.0) / 5.0;
	if (a < 0.1) discard;
	ALBEDO = color * (0.65 + 0.35 * a);
	ALPHA = a * 0.85;
}
"""
