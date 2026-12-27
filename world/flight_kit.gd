class_name FlightKit
extends ShipKit
## ชิ้นส่วนฉากของด่านในยานที่กำลังบินกลางคืน: กระจกสะพานเดินเรือเห็นฟ้าไหลผ่าน ช่องหน้าต่างกลม โครงโค้ง กังหัน เฟือง ลูกสูบ สวน
## ใช้ร่วมกันโดย world/ship_world.gd (กระดาน) และ combat/scene/battle_ship.gd (ฉากต่อสู้)
## ตั้งใจให้ต่างจากโถง hideout (MothershipHall): ไม่มีประตูหกเหลี่ยม ไม่มีลูกกลมลอย สีเย็น โครงโค้ง

const MINT := Color(0.62, 1.0, 0.86)
const PINK := Color(0.82, 0.55, 1.0)
const EMBER := Color(1.0, 0.45, 0.2)
const LAMP := Color(1.0, 0.86, 0.66)

const FLIGHT_MOODS := {
	"night": {
		"sun": Color(0.7, 0.82, 0.96), "sun_energy": 2.1, "lamps": 1.15,
		"fill": Color(0.72, 0.85, 0.9), "fill_energy": 0.6, "ambient": Color(0.36, 0.42, 0.52), "ambient_energy": 0.7,
		"hull": Color(1.0, 1.0, 1.0), "haze": Color(0.45, 0.57, 0.72), "haze_density": 0.012,
		"sky": [Color(0.025, 0.04, 0.085), Color(0.08, 0.135, 0.22), Color(0.25, 0.35, 0.44), Color(0.9, 0.96, 1.0)], "ground": [Color(0.03, 0.05, 0.1), Color(0.25, 0.33, 0.44)], "bolt": 0.0,
		"stone": Color(0.3, 0.36, 0.38), "far_stone": Color(0.05, 0.08, 0.1), "sand_light": Color(0.4, 0.5, 0.54), "sky_low": Color(0.3, 0.45, 0.6),
		"shadow_tint": Vector3(0.92, 0.98, 1.06), "light_tint": Vector3(1.03, 1.0, 0.97),
	},
	"storm": {
		"sun": Color(0.74, 0.62, 1.0), "sun_energy": 1.9, "lamps": 1.25,
		"fill": Color(0.74, 0.74, 1.0), "fill_energy": 0.6, "ambient": Color(0.4, 0.36, 0.6), "ambient_energy": 0.7,
		"hull": Color(1.02, 0.96, 1.06), "haze": Color(0.55, 0.42, 0.8), "haze_density": 0.015,
		"sky": [Color(0.05, 0.03, 0.09), Color(0.15, 0.09, 0.22), Color(0.36, 0.24, 0.42), Color(0.95, 0.9, 1.0)], "ground": [Color(0.05, 0.03, 0.07), Color(0.3, 0.22, 0.34)], "bolt": 1.0,
		"stone": Color(0.33, 0.32, 0.38), "far_stone": Color(0.07, 0.05, 0.09), "sand_light": Color(0.5, 0.44, 0.54), "sky_low": Color(0.45, 0.35, 0.55),
		"shadow_tint": Vector3(0.9, 0.94, 1.12), "light_tint": Vector3(1.03, 0.99, 1.0),
	},
	"dawn": {
		"sun": Color(1.0, 0.66, 0.6), "sun_energy": 2.6, "lamps": 1.0,
		"fill": Color(0.66, 0.8, 0.95), "fill_energy": 0.62, "ambient": Color(0.38, 0.45, 0.6), "ambient_energy": 0.7,
		"hull": Color(1.04, 1.0, 0.98), "haze": Color(0.95, 0.6, 0.55), "haze_density": 0.012,
		"sky": [Color(0.08, 0.14, 0.26), Color(0.32, 0.3, 0.44), Color(0.92, 0.55, 0.44), Color(1.0, 0.93, 0.8)], "ground": [Color(0.13, 0.09, 0.15), Color(0.62, 0.36, 0.34)], "bolt": 0.0,
		"stone": Color(0.36, 0.36, 0.36), "far_stone": Color(0.09, 0.08, 0.1), "sand_light": Color(0.56, 0.5, 0.5), "sky_low": Color(0.85, 0.6, 0.55),
		"shadow_tint": Vector3(0.86, 0.97, 1.1), "light_tint": Vector3(1.05, 1.0, 0.95),
	},
}

var _wheels: Array = [] # [วัสดุของวงล้อ, ความเร็ว]
var _pump_rods: Array = [] # [node, ความสูงกลาง, ช่วงชัก, เฟส]


func setup_flight(mood_id: String, seed_value := 7) -> void:
	_setup(FLIGHT_MOODS[mood_id], "deck", seed_value)


## เรียกทุกเฟรม: ของหมุน ลูกสูบ ไจโร
func _run_machines(_delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	for w: Array in _wheels:
		(w[0] as ShaderMaterial).set_shader_parameter("turn", now * float(w[1]))
	for p: Array in _pump_rods:
		(p[0] as Node3D).position.y = snappedf(float(p[1]) + sin(now * 3.2 + float(p[3])) * float(p[2]), px)


# ================================================================ ฟ้านอกยาน
func _sky(pos: Vector3, size: Vector2) -> void:
	var v := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	v.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(FLIGHT_SKY)
	m.set_shader_parameter("grid", Vector2(roundf(size.x / size.y * 180.0), 180.0))
	for i in 4:
		m.set_shader_parameter("c%d" % i, mood.sky[i])
	m.set_shader_parameter("g0", mood.ground[0])
	m.set_shader_parameter("g1", mood.ground[1])
	m.set_shader_parameter("bolt", mood.bolt)
	v.material_override = m
	v.position = pos
	_no_shadow(v)
	_into.add_child(v)


# ================================================================ โครงสร้าง
## คานจากจุด a ไป b ในระนาบ xy
func _spar(a: Vector2, b: Vector2, z: float, thick: float, depth: float, region: Rect2) -> MeshInstance3D:
	var d := b - a
	var s := _hull(Vector3(d.length(), thick, depth), Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, z), region)
	s.rotation.z = d.angle()
	return s


## โครงโค้งตั้ง (ระนาบ xy) จากมุม a0 ถึง a1 (เรเดียน)
func _arch(c: Vector3, r: Vector2, a0: float, a1: float, n: int, thick: float, depth: float, region: Rect2) -> void:
	for i in n:
		var p := Vector2.from_angle(lerpf(a0, a1, i / float(n))) * r
		var q := Vector2.from_angle(lerpf(a0, a1, (i + 1.0) / n)) * r
		var over := (q - p).normalized() * thick * 0.12
		_spar(Vector2(c.x, c.y) + p - over, Vector2(c.x, c.y) + q + over, c.z, thick, depth, region)


## วงแหวนนอน (ระนาบ xz)
func _hoop(c: Vector3, r: float, wide: float, tall: float, n: int, region: Rect2) -> void:
	for i in n:
		var a := TAU * (i + 0.5) / n
		var h := _hull(Vector3(TAU * (r + wide * 0.5) / n * 1.01, tall, wide), c + Vector3(cos(a), 0, sin(a)) * r, region, 0.45)
		h.rotation.y = PI * 0.5 - a


## กระจกสะพานเดินเรือ: บานกว้างซี่เอียงแผ่ออก ใต้กระจกเป็นแผงบังคับ (half = ครึ่งความกว้างด้านล่าง)
func _windscreen(cx: float, half: float, low: float, high: float, z: float, wall_half: float) -> void:
	var lean := 0.84
	_hull(Vector3(wall_half * 2.0, low + 0.1, 0.5), Vector3(cx, (low - 0.1) * 0.5, z), PANEL)
	_hull(Vector3(wall_half * 2.0, 9.4 - high, 0.5), Vector3(cx, (9.4 + high) * 0.5, z), PANEL)
	for s: float in [-1.0, 1.0]: # ผนังสองข้างเอียงตามกระจก
		var pts: Array[Vector2] = [Vector2(half, low - 0.1), Vector2(half * lean, high + 0.1), Vector2(wall_half, high + 0.1), Vector2(wall_half, low - 0.1)]
		_loft([[z + 0.24, pts.map(func(p: Vector2) -> Vector2: return Vector2(cx + p.x * s, p.y))], [z - 0.24, pts.map(func(p: Vector2) -> Vector2: return Vector2(cx + p.x * s, p.y))]], PANEL)
	var n := 7
	for i in n + 1:
		var k := i / float(n) * 2.0 - 1.0
		var edge := absf(k) > 0.99
		_spar(Vector2(cx + k * half, low - 0.1), Vector2(cx + k * half * lean, high + 0.1), z + (0.2 if edge else 0.05), 0.4 if edge else 0.13, 0.7 if edge else 0.3, MONO)
	_spar(Vector2(cx - half * 0.89, high - 0.8), Vector2(cx + half * 0.89, high - 0.8), z + 0.02, 0.07, 0.2, MONO)
	_hull(Vector3(half * 2.0 * lean + 0.8, 0.36, 0.9), Vector3(cx, high + 0.1, z + 0.25), TRIM)
	_hull(Vector3(half * 2.0 + 0.8, 0.22, 0.9), Vector3(cx, low, z + 0.25), MONO)
	_strip(Vector3(half * 2.0 * lean, 0.03, 0.03), Vector3(cx, high - 0.1, z + 0.7), 1.3, MINT)
	_strip(Vector3(half * 2.0, 0.03, 0.03), Vector3(cx, low + 0.13, z + 0.7), 0.9, MINT)


## หน้าต่างกลมมีวงล็อก (ผนังต้องเจาะช่องสี่เหลี่ยมกว้าง 2r ไว้)
func _porthole(c: Vector3, r: float) -> void:
	_arch(c, Vector2.ONE * (r + 0.2), 0.0, TAU, 18, 0.46, 0.5, MONO)
	_arch(c + Vector3(0, 0, 0.24), Vector2.ONE * (r + 0.06), 0.0, TAU, 18, 0.1, 0.14, STEP_TEX)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		_strip(Vector3(0.07, 0.07, 0.02), c + Vector3(cos(a), sin(a), 0) * (r + 0.26) + Vector3(0, 0, 0.26), 1.4, LAMP)
	_spar(Vector2(c.x - r, c.y), Vector2(c.x + r, c.y), c.z, 0.07, 0.12, MONO)
	_spar(Vector2(c.x, c.y - r), Vector2(c.x, c.y + r), c.z, 0.07, 0.12, MONO)


# ================================================================ เครื่องจักรที่ขยับ
## เฟืองหน้าตั้ง
func _gear(c: Vector3, r: float, speed: float, tint := Color.WHITE) -> void:
	_wheels.append([_flat_wheel(GEAR, c, r, maxi(8, roundi(r * 13.0)), tint), speed])


## เสื้อสูบกับก้านสูบชักขึ้นลง (ภาพแบนซ้อนกัน)
func _pistons(c: Vector3) -> void:
	_ship_prop("engine", c)
	for i in 4:
		var y := c.y + 14.0 * px
		var rod := _ship_prop("piston", Vector3(c.x + (i - 1.5) * 18.0 * px, y, c.z - 0.06))
		_pump_rods.append([rod, y + 5.0 * px, 5.0 * px, i * PI * 0.5])
	var l := _light(c + Vector3(0, 0.6, 0.9), EMBER, 1.5, 2.6)
	l.set_meta("e", l.light_energy)
	_flames.append(l)


## บ่อกังหันกลางโถง: ปล่องลึกลงไปใต้พื้น ใบพัดสองชั้นหมุนสวนทาง (พื้นต้องเว้นช่องสี่เหลี่ยมครึ่งกว้าง r ไว้)
func _turbine(c: Vector3, r: float) -> void:
	_hoop(c + Vector3(0, 0.03, 0), r + 0.36, 0.8, 0.12, 28, STEP_TEX)
	_hoop(c + Vector3(0, 0.09, 0), r + 0.02, 0.1, 0.12, 28, MONO)
	for i in 20: # ผนังปล่อง
		var a := TAU * (i + 0.5) / 20.0
		var w := _hull(Vector3(TAU * r / 20.0 * 1.06, 3.4, 0.2), c + Vector3(cos(a) * (r + 0.1), -1.7, sin(a) * (r + 0.1)), RIB)
		w.rotation.y = PI * 0.5 - a
	for y: float in [-0.35, -1.5]:
		for i in 14:
			var a := TAU * i / 14.0
			_strip(Vector3(0.16, 0.05, 0.03), c + Vector3(cos(a) * (r - 0.03), y, sin(a) * (r - 0.03)), 1.6, MINT).rotation.y = PI * 0.5 - a
	for k in 2:
		_wheels.append([_flat_wheel(FAN, c + Vector3(0, -0.5 - k * 0.8, 0), r * 0.97, 9, Color(0.75, 0.66, 0.6) if k == 0 else Color(0.35, 0.36, 0.42), true), 0.7 if k == 0 else -0.45])
	var core := MeshInstance3D.new() # พลาสมาก้นปล่อง
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * r * 2.1
	core.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(PLASMA_SHADER)
	m.set_shader_parameter("low", Color(0.12, 0.06, 0.3))
	m.set_shader_parameter("high", PINK)
	core.material_override = m
	core.position = c + Vector3(0, -2.6, 0)
	_no_shadow(core)
	_into.add_child(core)
	_light(c + Vector3(0, -0.9, 0), PINK, 3.2, 3.6)
	_beam(c + Vector3(0, -1.6, 0), 3.0, r * 0.9, r * 0.75, PINK, 0.16)


## ไจโรนำร่อง: ห่วงซ้อนสามชั้นหมุนคนละแกน วาดเป็นภาพพิกเซลหันหากล้อง
func _gyroscope(c: Vector3, r: float) -> void:
	var n := ceilf(r * 2.2 / px)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * n * px
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(GYRO_SHADER)
	m.set_shader_parameter("n", n)
	m.set_shader_parameter("glow", PINK)
	mi.material_override = m
	mi.position = c
	_no_shadow(mi)
	_into.add_child(mi)
	_light(c + Vector3(0, 0, 0.4), PINK, 1.3, 2.4)


# ================================================================ shaders
## ฟ้ากลางคืนที่ยานบินฝ่าไป: ดาว ดวงจันทร์สองดวง เมฆไหล เนินทรายวิ่งเข้าหา (ทั้งหมดเป็นพิกเซล)
const FLIGHT_SKY := """
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
uniform vec2 grid = vec2(400.0, 180.0);
uniform vec3 c0 : source_color;
uniform vec3 c1 : source_color;
uniform vec3 c2 : source_color;
uniform vec3 c3 : source_color;
uniform vec3 g0 : source_color;
uniform vec3 g1 : source_color;
uniform float bolt = 0.0;
""" + NOISE + """
float disc(vec2 p, vec2 c, float r) { return step(length(p - c), r); }
void fragment() {
	vec2 q = floor(UV * grid);
	vec2 p = (q + 0.5 - vec2(grid.x * 0.5, 0.0)); // พิกเซลนับจากกลางภาพ
	float t = floor(TIME * 12.0) / 12.0;
	float hz = 70.0; // เส้นขอบฟ้า
	float up = clamp(1.0 - p.y / hz, 0.0, 1.0);
	float dither = mod(q.x + q.y, 2.0) * 0.045;
	float k = floor((1.0 - up + dither) * 9.0) / 9.0;
	vec3 c = k < 0.5 ? mix(c0, c1, k * 2.0) : mix(c1, c2, (k - 0.5) * 2.0);
	float star = hash(q * 1.37);
	c += c3 * step(0.9955, star) * up * (0.45 + 0.55 * step(0.4, fract(star * 91.0 + t * 0.35)));
	// ดวงจันทร์
	vec2 m1 = vec2(42.0, 24.0);
	if (disc(p, m1, 15.5) > 0.5) {
		float shade = vnoise((p - m1) * 0.22 + 7.0) * 0.6 + vnoise((p - m1) * 0.5) * 0.3;
		float lit = step(length(p - m1 - vec2(-4.0, -3.0)), 14.5);
		c = mix(c1 * 1.3, c3 * (0.72 + 0.34 * floor(shade * 4.0) / 4.0), lit);
	}
	c = mix(c, mix(c2, c3, 0.45), disc(p, vec2(-62.0, 30.0), 5.5) * step(length(p - vec2(-60.0, 29.0)), 5.5));
	c += c3 * 0.08 * (1.0 - smoothstep(14.0, 34.0, length(p - m1)));
	// เมฆสามชั้นไหลสวน
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		float y0 = 36.0 + f * 11.0;
		vec2 u = vec2(p.x * (0.03 - f * 0.005) * sign(1.0) + t * (0.25 + f * 0.35), p.y * 0.12 + f * 9.0);
		float n = vnoise(u) * 0.65 + vnoise(u * 2.3 + 3.0) * 0.35;
		float band = 1.0 - abs(p.y - y0) / (11.0 + f * 3.0);
		float cloud = step(0.62, n * 0.75 + band * 0.4);
		float top = step(0.62, (vnoise(u + vec2(0.0, 0.24)) * 0.65 + vnoise((u + vec2(0.0, 0.24)) * 2.3 + 3.0) * 0.35) * 0.75 + band * 0.4);
		if (band > 0.0) c = mix(c, mix(c1, c2, 0.35 + f * 0.3) * (cloud > top ? 0.75 : 1.12), cloud * 0.85);
	}
	// ทะเลทรายข้างล่างวิ่งเข้าหา
	if (p.y > hz) {
		float d = 26.0 / (p.y - hz + 1.6);
		vec2 g = vec2(p.x * d * 0.045, d * 2.2 + t * 2.6);
		float n = vnoise(g * vec2(1.0, 1.5)) * 0.6 + vnoise(g * vec2(2.4, 3.6) + 4.0) * 0.4;
		float ridge = floor(clamp((n - 0.28) * 2.0, 0.0, 1.0) * 5.0) / 5.0;
		c = mix(mix(g0, g1, ridge), c2 * 0.8, clamp(d * 0.075, 0.0, 0.9));
	}
	float flash = bolt * step(0.93, vnoise(vec2(t * 1.7, 3.0))) * step(0.4, fract(t * 5.0));
	float path = abs(p.x + 90.0 - (vnoise(vec2(p.y * 0.12, floor(t * 0.6) * 7.0)) - 0.5) * 34.0);
	c += c3 * flash * (0.16 * (1.0 - p.y / 150.0) + step(path, 0.8) * step(p.y, hz) * 1.6);
	ALBEDO = c * 1.15;
}
"""

const GYRO_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float n = 40.0;
uniform vec3 glow : source_color;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = (floor(UV * n) + 0.5) / n * 2.0 - 1.0;
	float t = floor(TIME * 14.0) / 14.0;
	float px = 2.0 / n;
	float best = 9.0;
	vec3 c = vec3(0.0);
	float front = -9.0;
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		float r = 0.9 - f * 0.23;
		float a = t * (0.7 - f * 0.45) + f * 1.2;
		float b = t * (0.5 + f * 0.3) + f * 0.9;
		vec3 u = vec3(cos(a), 0.0, sin(a));
		vec3 v = vec3(-sin(a) * sin(b), cos(b), cos(a) * sin(b));
		for (int i = 0; i < 60; i++) {
			float g = float(i) / 60.0 * 6.28318;
			vec3 s = (u * cos(g) + v * sin(g)) * r;
			float d = length(p - s.xy);
			if (d < px * 2.1 && s.z > front - 0.12 && d < best + px * 0.6) {
				front = max(front, s.z);
				float shade = d < px * 1.25 ? (s.z > 0.0 ? 1.0 : 0.5) : 0.16;
				c = (k == 1 ? vec3(0.5, 0.58, 0.6) : vec3(0.68, 0.36, 0.17)) * shade;
				best = d;
			}
		}
	}
	float core = abs(p.x) + abs(p.y);
	if (core < 0.3 && front < 0.25) { c = mix(glow, vec3(1.0), step(core, 0.16)) * 2.2; best = 0.0; }
	if (best > 8.0) discard;
	ALBEDO = c;
}
"""

const PLASMA_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
""" + NOISE + """
void fragment() {
	vec2 q = (floor(UV * 56.0) + 0.5) / 56.0 - 0.5;
	float r = length(q) * 2.0;
	float t = floor(TIME * 9.0) / 9.0;
	float a = atan(q.y, q.x) / 6.28318;
	float s = vnoise(vec2(a * 8.0 + 30.0 + r * 3.0 - t * 0.6, r * 4.0 - t)) * 0.6 + vnoise(vec2(a * 16.0 + 9.0 + r * 5.0 + t, r * 9.0)) * 0.4;
	float h = floor(clamp(1.15 - r * 0.9 + (s - 0.5) * 0.9, 0.0, 1.0) * 6.0) / 6.0;
	ALBEDO = mix(low, high, h) * (0.5 + h * 1.8);
}
"""
