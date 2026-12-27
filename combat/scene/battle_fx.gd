class_name BattleFx
extends Node3D
## เอฟเฟกต์พิกเซลของฉากต่อสู้ วาดด้วยเชดเดอร์ตัวเดียว (KINDS) บนตารางพิกเซลขนาดเท่าตัวละคร
##   fx.burst("slash", pos, 44, 0.3, BattleFx.STEEL)          # เล่นครั้งเดียวแล้วหาย
##   var orb := fx.keep("orb", pos, 18, BattleFx.PSI)          # อยู่จนกว่าจะ queue_free

const PX := ShipKit.PX
const KINDS := ["slash", "spark", "orb", "beam", "shield", "smoke", "flame", "motes", "ring", "hole", "stars", "blast", "bolt"]
## ชุดสี: [แกน, กลาง, ขอบมืด]
const STEEL := [Color(1.0, 1.0, 0.96), Color(0.72, 0.86, 0.94), Color(0.36, 0.5, 0.62)]
const EMBER := [Color(1.0, 0.95, 0.74), Color(1.0, 0.6, 0.2), Color(0.6, 0.2, 0.06)]
const PSI := [Color(0.94, 0.98, 1.0), Color(0.42, 0.7, 1.0), Color(0.16, 0.28, 0.66)]
const MIND := [Color(1.0, 0.9, 1.0), Color(0.8, 0.44, 0.92), Color(0.34, 0.14, 0.5)]
const BLOOD := [Color(1.0, 0.78, 0.7), Color(0.86, 0.2, 0.16), Color(0.38, 0.05, 0.07)]
const HEAL := [Color(0.92, 1.0, 0.86), Color(0.46, 0.86, 0.5), Color(0.14, 0.42, 0.26)]
const TOXIC := [Color(0.92, 1.0, 0.6), Color(0.56, 0.76, 0.2), Color(0.22, 0.34, 0.1)]
const GOLD := [Color(1.0, 0.97, 0.76), Color(0.96, 0.74, 0.3), Color(0.52, 0.32, 0.1)]
const DUST := [Color(0.72, 0.64, 0.54), Color(0.5, 0.43, 0.36), Color(0.3, 0.26, 0.23)]


func _quad(kind: String, pos: Vector3, size: int, colors: Array, dir: float, glow: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size * PX
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(SHADER)
	m.set_shader_parameter("kind", KINDS.find(kind))
	m.set_shader_parameter("size", float(size))
	m.set_shader_parameter("dir", dir)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("seed", randf() * 50.0)
	for i in 3:
		m.set_shader_parameter("c%d" % i, colors[i])
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	add_child(mi)
	return mi


## เล่นครั้งเดียว · size = กว้างกี่พิกเซล (เลขคู่) · dir = -1 กลับซ้ายขวา
func burst(kind: String, pos: Vector3, size: int, time: float, colors: Array, dir := 1.0, glow := 1.7) -> MeshInstance3D:
	var mi := _quad(kind, pos, size, colors, dir, glow)
	var m: ShaderMaterial = mi.material_override
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("t", v), 0.0, 1.0, time)
	tw.tween_callback(mi.queue_free)
	return mi


func keep(kind: String, pos: Vector3, size: int, colors: Array, dir := 1.0, glow := 1.7) -> MeshInstance3D:
	var mi := _quad(kind, pos, size, colors, dir, glow)
	(mi.material_override as ShaderMaterial).set_shader_parameter("t", 0.45)
	return mi


## แสงวาบส่องฉากรอบ ๆ
func light(pos: Vector3, color: Color, energy: float, time: float, radius := 4.5) -> void:
	var o := OmniLight3D.new()
	o.light_color = color
	o.light_energy = energy
	o.omni_range = radius
	o.light_volumetric_fog_energy = 0.4
	o.position = pos + Vector3(0, 0.2, 0.7)
	add_child(o)
	var tw := o.create_tween()
	tw.tween_property(o, "light_energy", 0.0, time).set_ease(Tween.EASE_OUT)
	tw.tween_callback(o.queue_free)


## ยิงของบินจาก a ไป b (arc = โค้งขึ้นสูงกี่เมตร) แล้วหายไป
func fly(kind: String, a: Vector3, b: Vector3, size: int, time: float, colors: Array, arc := 0.0) -> void:
	var mi := keep(kind, a, size, colors, signf(b.x - a.x))
	var glow := OmniLight3D.new()
	glow.light_color = colors[1]
	glow.light_energy = 1.4
	glow.omni_range = 2.4
	glow.position.z = 0.5
	mi.add_child(glow)
	var tw := mi.create_tween()
	tw.tween_method(func(t: float) -> void: mi.position = a.lerp(b, t) + Vector3(0, sin(t * PI) * arc, 0), 0.0, 1.0, time)
	await tw.finished
	mi.queue_free()


## เส้นกระสุนจาก a ไป b
func tracer(a: Vector3, b: Vector3, thick: float, time: float, colors: Array) -> void:
	var px := int(a.distance_to(b) / PX / 2.0) * 2
	var mi := _quad("beam", (a + b) * 0.5, px, colors, signf(b.x - a.x), 2.4)
	mi.rotation.z = atan((b.y - a.y) / (b.x - a.x)) if absf(b.x - a.x) > 0.01 else 0.0
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("thick", thick)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("t", v), 0.0, 1.0, time)
	tw.tween_callback(mi.queue_free)


## โดรนตัวเล็ก (ภาพพิกเซลเขียนเป็นตัวอักษรด้านล่าง)
func drone(pos: Vector3) -> Sprite3D:
	var img := Image.create_empty(DRONE[0].length(), DRONE.size(), false, Image.FORMAT_RGBA8)
	for y in DRONE.size():
		for x in DRONE[0].length():
			img.set_pixel(x, y, DRONE_COLORS[DRONE[y][x]])
	var s := Sprite3D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.pixel_size = PX
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = false
	s.modulate = Color(1.15, 1.15, 1.15)
	s.position = pos
	add_child(s)
	return s


const DRONE := [
	"kkkkkk....kkkkkk",
	"..kk........kk..",
	"..kGkkkkkkkkGk..",
	".kGGLLLLLLLGGGk.",
	"kGLLLGGGGGGGGDGk",
	"kOOGGkBBBkGGGDDk",
	".kDDDkBWBkDDDDk.",
	"..kkDDkBkDDDkk..",
	"....kkkkkkkk....",
	".....k....k.....",
]
const DRONE_COLORS := {".": Color(0, 0, 0, 0), "k": Color(0.07, 0.06, 0.08), "L": Color(0.62, 0.63, 0.62), "G": Color(0.42, 0.43, 0.45),
	"D": Color(0.27, 0.27, 0.3), "O": Color(0.78, 0.42, 0.18), "B": Color(0.36, 0.72, 1.0), "W": Color(1, 1, 1)}


# โปร่งแสงใช้ลายตารางหมากรุก (ไม่ใช้ alpha จริง) เพื่อให้คมแบบพิกเซลและไม่โดนเบลอฉากหลัง
const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform int kind = 0;
uniform float t = 0.0;
uniform float size = 40.0;
uniform float dir = 1.0;
uniform float glow = 1.7;
uniform float thick = 2.0;
uniform float seed = 0.0;
uniform vec2 oval = vec2(1.25, 1.0); // รูปทรงของโล่
uniform vec3 c0 : source_color = vec3(1.0);
uniform vec3 c1 : source_color = vec3(0.6);
uniform vec3 c2 : source_color = vec3(0.2);
float h(float n) { return fract(sin(n * 12.9898 + seed) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); float a = h(i.x + i.y * 57.0), b = h(i.x + 1.0 + i.y * 57.0), c = h(i.x + i.y * 57.0 + 57.0), d = h(i.x + i.y * 57.0 + 58.0); return mix(mix(a, b, f.x), mix(c, d, f.x), f.y); }
void fragment() {
	vec2 p = floor((UV - 0.5) * size) + 0.5;
	p.y = -p.y;
	p.x *= dir;
	float R = size * 0.5, r = length(p), a = 0.0;
	vec3 col = c1;
	if (kind == 0) { // รอยฟัน กวาดจากบนลงล่าง
		float an = atan(p.y, p.x), head = mix(2.1, -1.5, smoothstep(0.0, 0.45, t)), tail = mix(2.1, -1.5, smoothstep(0.4, 1.0, t));
		if (an > head && an < tail) {
			float k = (an - head) / max(tail - head, 0.01), w = R * 0.17 * sin(3.1416 * pow(k, 0.55)), d = abs(r - R * 0.74);
			if (d < w) { a = 1.0 - k * 0.45; col = d < w * 0.5 ? c0 : k < 0.6 ? c1 : c2; }
		}
	} else if (kind == 1) { // ประกายกระแทก
		float s = R * 0.72 * (1.0 - t * t), m = min(abs(p.x), abs(p.y)), g = max(abs(p.x), abs(p.y));
		if (m * 3.2 + g < s) { a = 1.0; col = m * 3.2 + g < s * 0.45 ? c0 : c1; }
		for (int i = 0; i < 12; i++) {
			float an = float(i) * 0.5236 + h(float(i)) * 0.5, q = R * (0.25 + 0.72 * sqrt(t) * (0.5 + 0.5 * h(float(i) + 9.0)));
			vec2 c = vec2(cos(an), sin(an)) * q - vec2(0.0, t * t * R * 0.25);
			if (t < 0.5 + 0.5 * h(float(i) + 3.0) && max(abs(p.x - c.x), abs(p.y - c.y)) < (i % 3 == 0 ? 1.5 : 1.0)) { a = 1.0; col = t < 0.4 ? c0 : c1; }
		}
	} else if (kind == 2) { // ลูกพลัง
		float b = R * (0.56 + 0.05 * sin(TIME * 22.0));
		if (r < b) { a = 1.0; float l = (-p.x + p.y) / b; col = r > b - 1.3 ? c2 : l > 0.55 || r < b * 0.35 ? c0 : c1; }
		for (int i = 0; i < 6; i++) { float an = float(i) * 1.047 + TIME * 7.0; vec2 c = vec2(cos(an), sin(an) * 0.7) * R * 0.82; if (max(abs(p.x - c.x), abs(p.y - c.y)) < 0.9) { a = 1.0; col = c0; } }
	} else if (kind == 3) { // ลำกระสุน
		float w = thick * (1.0 - t), x = (p.x + R) / size, head = smoothstep(0.0, 0.25, t) * 1.05, tail = smoothstep(0.2, 1.0, t);
		if (abs(p.y) < w + 0.5 && x < head && x > tail * 0.9) { a = 1.0; col = abs(p.y) < max(w * 0.45, 0.6) ? c0 : c1; }
	} else if (kind == 4) { // โล่พลังรังผึ้ง
		float g = R * mix(0.72, 0.94, smoothstep(0.0, 0.25, t)); vec2 e = p * oval; float d = length(e);
		if (d < g) {
			vec2 u = p / 7.0; vec2 s = vec2(1.0, 1.732); vec2 ha = mod(u, s) - s * 0.5, hb = mod(u - s * 0.5, s) - s * 0.5; vec2 q = dot(ha, ha) < dot(hb, hb) ? ha : hb; q = abs(q);
			float hex = max(q.x, dot(q, vec2(0.5, 0.866))), fade = 1.0 - smoothstep(0.45, 1.0, t);
			if (d > g - 1.6) { a = 0.4 + fade; col = c0; } else if (hex > 0.4) { a = (0.06 + 0.7 * pow(d / g, 4.0)) * fade; col = c1; } else { a = 0.28 * fade * step(0.8, d / g); col = c2; }
			a *= step(0.02, fade);
		}
	} else if (kind == 5) { // ควัน
		for (int i = 0; i < 9; i++) {
			float an = h(float(i)) * 6.283, k = h(float(i) + 4.0); vec2 c = vec2(cos(an), sin(an) * 0.55) * R * 0.6 * sqrt(t) * (0.4 + k) + vec2(0.0, R * (t * 0.45 - 0.3));
			float b = R * (0.16 + 0.24 * k) * (0.5 + 0.7 * sqrt(t)), d = length(p - c);
			if (d < b) { a = max(a, 1.25 - t * 1.2); col = (p - c).y > b * 0.25 ? c0 : (p - c).y > -b * 0.35 ? c1 : c2; }
		}
	} else if (kind == 6) { // เปลวไฟลุกจากพื้น
		float y = (p.y + R) / size, w = (1.0 - y) * 0.5 * (0.55 + 0.6 * n2(vec2(p.x * 0.18, y * 5.0 - TIME * 5.0)));
		float life = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.65, 1.0, t)), f = n2(vec2(p.x * 0.22 + 7.0, y * 6.0 - TIME * 7.0));
		float v = w - abs(p.x) / size - (1.0 - life) * 0.45 - y * 0.12 * f;
		if (v > 0.0) { a = 1.0; col = v > 0.2 ? c0 : v > 0.07 ? c1 : c2; }
	} else if (kind == 7) { // เครื่องหมายบวกลอยขึ้น
		for (int i = 0; i < 11; i++) {
			float k = h(float(i)), q = clamp(t * 1.5 - k * 0.5, 0.0, 1.0); vec2 c = floor(vec2((h(float(i) + 5.0) - 0.5) * size * 0.72, -R * 0.8 + q * size * 0.8)) + 0.5; vec2 d = abs(p - c); float s = i % 3 == 0 ? 2.5 : 1.5;
			if (q > 0.0 && q < 1.0 && ((d.x < 0.6 && d.y < s) || (d.y < 0.6 && d.x < s))) { a = q > 0.75 ? 0.5 : 1.0; col = q < 0.4 ? c0 : c1; }
		}
	} else if (kind == 8) { // คลื่นวงแหวนบนพื้น
		float d = length(vec2(p.x, p.y * 3.4)), q = R * sqrt(t) * 0.95, w = 3.6 * (1.0 - t) + 1.0;
		if (abs(d - q) < w) { a = 1.15 - t; col = abs(d - q) < w * 0.4 ? c0 : c1; }
	} else if (kind == 9) { // หลุมดำ
		float g = R * 0.5 * smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.82, 1.0, t)), an = atan(p.y, p.x);
		float d = length(vec2(p.x, p.y * 2.6)), sw = fract((an + TIME * 9.0) / 6.283 * 3.0 + d * 0.06);
		if (r < g) { a = 1.0; col = r > g - 1.4 ? c0 : vec3(0.004, 0.002, 0.01); }
		if (d > g * 1.25 && d < g * 2.0 && !(r < g && p.y > 0.0)) { a = sw > 0.35 ? 1.0 : 0.5; col = sw > 0.75 ? c0 : sw > 0.4 ? c1 : c2; }
		for (int i = 0; i < 10; i++) { float q = fract(h(float(i)) + t * 2.2), b = float(i) * 0.63 + q * 3.0; vec2 c = vec2(cos(b), sin(b)) * R * (1.0 - q) * 0.95; if (g > 1.0 && max(abs(p.x - c.x), abs(p.y - c.y)) < 0.9) { a = 1.0; col = c1; } }
	} else if (kind == 10) { // ดาวมึนวนเหนือหัว
		for (int i = 0; i < 3; i++) { float an = TIME * 4.0 + float(i) * 2.094; vec2 c = floor(vec2(cos(an) * R * 0.75, sin(an) * R * 0.24)) + 0.5; vec2 d = abs(p - c); if (min(d.x, d.y) * 2.5 + max(d.x, d.y) < 3.2) { a = 1.0; col = max(d.x, d.y) < 1.0 ? c0 : c1; } }
	} else if (kind == 11) { // ระเบิด: ก้อนไฟหลายลูกรวมเป็นก้อนเดียว ร้อนตรงกลาง
		float hot = 9.0;
		for (int i = 0; i < 9; i++) {
			float an = h(float(i)) * 6.283, k = h(float(i) + 2.0); vec2 c = vec2(cos(an), sin(an)) * R * 0.5 * sqrt(t) * k + vec2(0.0, t * R * 0.2); float b = R * (0.24 + 0.3 * k) * sin(3.1416 * min(1.0, 0.25 + t * 0.8)), d = length(p - c);
			if (d < b) { a = max(a, 1.35 - t * 1.1); hot = min(hot, d / b + t * 1.3); }
		}
		hot += (n2(p * 0.22 + t * 3.0) - 0.5) * 0.7;
		col = hot < 0.5 ? c0 : hot < 1.15 ? c1 : c2;
	} else { // สายฟ้า
		float y = (p.y + R) / size, seg = floor(y * 7.0), k = fract(y * 7.0), s = floor(t * 4.0) * 13.0;
		float x = mix((h(seg + s) - 0.5), (h(seg + 1.0 + s) - 0.5), k) * R * 0.7 * smoothstep(0.0, 0.2, y), w = 2.6 * (1.0 - t * 0.6);
		if (abs(p.x - x) < w && y > 1.0 - t * 5.0) { a = 1.2 - t; col = abs(p.x - x) < w * 0.45 ? c0 : c1; }
	}
	float chk = mod(floor(p.x) + floor(p.y), 2.0) * 0.5 + 0.25;
	if (a <= chk) discard;
	ALBEDO = col * (dot(col, vec3(0.33)) > 0.45 ? glow : 1.0);
}
"""
