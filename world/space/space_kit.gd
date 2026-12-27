class_name SpaceKit
## ชิ้นส่วนภาพของอวกาศ ใช้ร่วมกันโดย world/space/star_map.gd (แผนที่) และ combat/space/ship_stage.gd (ฉากสู้ยาน)
## ภาพยาน/สถานีมาจาก scripts/tools/gen_space_ships.gd · ดาวเคราะห์กับฝุ่นอวกาศวาดด้วยเชดเดอร์เป็นพิกเซลขนาดเดียวกัน (ShipKit.PX)

const PX := ShipKit.PX
const ART := "res://art/space/%s.png"

## สีของดาว: [เงา, กลาง, สว่าง, ลาย] · kind 0 = ทราย, 1 = น้ำแข็ง, 2 = แก๊ส
const PLANETS := {
	"ashara": {"kind": 0, "c": ["3a2430", "8a5a40", "d2a26a", "f0d6a0"], "air": "e8a870", "seed": 3.0},
	"palewick": {"kind": 1, "c": ["1f2b40", "4f7088", "9fbcc4", "eef4ee"], "air": "9fd0e4", "seed": 11.0},
	"brume": {"kind": 2, "c": ["2c2338", "6a5268", "b08c86", "e4ccb0"], "air": "c8a0b8", "seed": 5.0, "ring": true},
	"red_moon": {"kind": 0, "c": ["1c0d14", "4e2226", "8c4a3c", "c08060"], "air": "c05848", "seed": 23.0},
}
## โทนสีของเขต 1..3 (4 = ถิ่นบอส)
const ZONE_SKY := {
	1: {"deep": "0b0d1c", "low": "2b2338", "cloud": "7a5140", "glow": "d49a62", "sun": "ffe0b4", "planet": "ashara"},
	2: {"deep": "070f1c", "low": "14304a", "cloud": "2f6474", "glow": "8cc4c0", "sun": "dcecff", "planet": "brume"},
	3: {"deep": "10080f", "low": "34162a", "cloud": "703036", "glow": "d88058", "sun": "ffd0b0", "planet": "red_moon"},
	4: {"deep": "10060a", "low": "3c141e", "cloud": "8c3230", "glow": "f09a5c", "sun": "ffc09a", "planet": "red_moon"},
}


static func tex(n: String) -> Texture2D:
	return load(ART % n)


## ภาพพิกเซล 1 แผ่น (เลือกเฟรมด้วย set_frame) กึ่งกลางภาพอยู่ที่ตำแหน่งของ node
static func card(n: String, frames := 1, tint := Color.WHITE) -> MeshInstance3D:
	var t := tex(n)
	@warning_ignore("integer_division")
	var size := Vector2(t.get_width() / frames, t.get_height())
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size * PX
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(LanderKit.CARD_SHADER)
	m.set_shader_parameter("tex", t)
	m.set_shader_parameter("cells", size)
	m.set_shader_parameter("hold", (size * 0.5).floor())
	m.set_shader_parameter("at", (size * 0.5).floor())
	m.set_shader_parameter("frames", frames)
	m.set_shader_parameter("tint", tint)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func set_frame(mi: MeshInstance3D, frame: int) -> void:
	(mi.material_override as ShaderMaterial).set_shader_parameter("frame", frame)


static func planet(id: String, size: float) -> MeshInstance3D:
	var d: Dictionary = PLANETS[id]
	var room := 2.3 if d.get("ring", false) else 1.24 # เผื่อวงแหวนและชั้นบรรยากาศ
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size * room
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(PLANET_SHADER)
	m.set_shader_parameter("cells", roundf(size * room / PX))
	m.set_shader_parameter("room", room)
	m.set_shader_parameter("kind", d.kind)
	m.set_shader_parameter("seed", d.seed)
	m.set_shader_parameter("ring", d.get("ring", false))
	m.set_shader_parameter("air", Color(d.air))
	for i in 4:
		m.set_shader_parameter("c%d" % i, Color(d.c[i]))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## ไอพ่น: เม็ดพิกเซลไหลไปทาง dir แล้วเย็นลง
static func jet(color: Color, dir: Vector3, amount := 26, life := 0.5, speed := 3.0, grain := 3.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-12, -6, -12), Vector3(24, 12, 24))
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir
	pm.spread = 7.0
	pm.initial_velocity_min = speed * 0.7
	pm.initial_velocity_max = speed
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0.25))
	var sc := CurveTexture.new()
	sc.curve = shrink
	pm.scale_curve = sc
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = [0.0, 0.18, 0.5, 0.78]
	g.colors = [Color(1, 0.98, 0.9) * 2.0, color * 1.7, color.darkened(0.35), color.darkened(0.7)]
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * PX * grain
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## สิ่งแวดล้อม + ดวงอาทิตย์จากบนซ้าย (ทิศเดียวกับแสงในภาพยาน)
static func environment(parent: Node, sun_color: Color, deep: Color) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = deep
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.56, 0.72)
	env.ambient_light_energy = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.88
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = sun_color
	sun.light_energy = 1.05
	sun.light_specular = 0.0
	sun.rotation_degrees = Vector3(-42, -38, 0)
	parent.add_child(sun)


static func post_fx(parent: Node, vignette := 0.75) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	parent.add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(SceneLighting.POST_FX_SHADER)
	m.set_shader_parameter("shadow_tint", Vector3(0.93, 0.97, 1.07))
	m.set_shader_parameter("light_tint", Vector3(1.04, 1.0, 0.95))
	m.set_shader_parameter("vignette", vignette)
	m.set_shader_parameter("punch", 0.5)
	rect.material = m
	layer.add_child(rect)


# ================================================================ shaders
## ตัวสุ่มแบบจำนวนเต็ม: ของ DesertKit ปัดเศษไม่เท่ากันบนการ์ดจอเมื่อพิกัดกว้าง ๆ ทำให้ฝุ่นมีรอยตัดตรง
const NOISE := """
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(round(p * 8.0)));
	uint h = q.x * 374761393u + q.y * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 0xffffffu) / 16777216.0;
}
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
"""

const PLANET_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float cells = 200.0;
uniform float room = 1.24;
uniform int kind = 0;
uniform float seed = 0.0;
uniform bool ring = false;
uniform vec3 air : source_color;
uniform vec3 c0 : source_color;
uniform vec3 c1 : source_color;
uniform vec3 c2 : source_color;
uniform vec3 c3 : source_color;
""" + NOISE + """
float fbm(vec2 p) { return vnoise(p) * 0.5 + vnoise(p * 2.1 + 5.0) * 0.28 + vnoise(p * 4.3 + 9.0) * 0.15 + vnoise(p * 8.7 + 2.0) * 0.07; }
vec3 ramp(float t) { return t < 0.34 ? mix(c0, c1, t / 0.34) : t < 0.67 ? mix(c1, c2, (t - 0.34) / 0.33) : mix(c2, c3, (t - 0.67) / 0.33); }
void fragment() {
	vec2 q = floor(UV * cells);
	vec2 p = ((q + 0.5) / cells * 2.0 - 1.0) * room;
	p.y = -p.y;
	float r = length(p), chk = mod(q.x + q.y, 2.0) - 0.5;
	vec3 col = vec3(0.0);
	float a = 0.0;
	vec3 L = normalize(vec3(-0.62, 0.55, 0.56));
	if (r < 1.0) {
		vec3 n = vec3(p, sqrt(1.0 - r * r));
		float tilt = 0.38;
		vec3 m = vec3(n.x * cos(tilt) + n.y * sin(tilt), -n.x * sin(tilt) + n.y * cos(tilt), n.z);
		vec2 g = vec2(atan(m.x, m.z) + TIME * 0.035, asin(clamp(m.y, -1.0, 1.0)));
		float h, bump = 0.0;
		if (kind == 0) { // ทราย: ที่ราบ เนินเป็นริ้ว หลุม
			h = fbm(g * vec2(2.2, 3.0) + seed);
			float dune = sin(g.y * 46.0 + fbm(g * 5.0 + seed) * 12.0);
			h += smoothstep(0.42, 0.6, h) * dune * 0.07;
			bump = (fbm(g * vec2(2.2, 3.0) + seed + vec2(-0.03, 0.03)) - fbm(g * vec2(2.2, 3.0) + seed + 0.03)) * 2.2;
			h = mix(0.16, 0.9, h * 1.15);
			h = mix(h, 0.98, smoothstep(1.12, 1.24, abs(g.y) + fbm(g * 4.0) * 0.2));
		} else if (kind == 1) { // น้ำแข็ง: รอยแตก หลุมอุกกาบาต
			h = 0.45 + fbm(g * vec2(3.0, 3.6) + seed) * 0.6;
			float crack = abs(vnoise(g * 5.0 + seed) - 0.5) + abs(vnoise(g * 11.0) - 0.5) * 0.35;
			h -= (1.0 - smoothstep(0.0, 0.07, crack)) * 0.42;
			for (int i = 0; i < 7; i++) {
				vec2 c = vec2(hash(vec2(float(i), seed)) * 6.28 - 3.14, hash(vec2(float(i) + 3.0, seed)) * 1.8 - 0.9);
				vec2 d = g - c; d.x = mod(d.x + 3.14159, 6.28318) - 3.14159; d.x *= cos(g.y);
				float k = length(d) / (0.1 + 0.13 * hash(vec2(float(i), 7.0)));
				if (k < 1.15) { h += k > 0.86 ? 0.16 : -0.13; bump += k < 1.0 ? dot(normalize(d + 0.001), vec2(0.7, -0.7)) * k * 0.35 : 0.0; }
			}
		} else { // แก๊ส: แถบหมุนวน
			float w = fbm(vec2(g.x * 1.6 + TIME * 0.01, g.y * 5.0) + seed);
			h = 0.5 + 0.34 * sin(g.y * 15.0 + w * 5.0) * (0.6 + 0.4 * w) + (fbm(vec2(g.x * 2.4, g.y * 16.0) + seed) - 0.5) * 0.5;
			vec2 d = vec2(mod(g.x - 0.6 + 3.14159, 6.28318) - 3.14159, (g.y + 0.32) * 2.1);
			float s = length(d); if (s < 0.42) h = 0.35 + 0.5 * smoothstep(0.1, 0.42, s) + 0.14 * sin(s * 40.0 - TIME * 0.4);
		}
		float lit = dot(n, L) * 1.05 + 0.1 + bump;
		lit = floor((lit + chk * 0.09) * 7.0) / 7.0;
		float t = floor((h + chk * 0.05) * 9.0) / 9.0;
		col = ramp(clamp(t, 0.0, 1.0)) * (0.1 + 1.12 * clamp(lit, 0.0, 1.0)) + c0 * 0.35 * (1.0 - clamp(lit, 0.0, 1.0));
		float rim = smoothstep(0.86, 1.0, r) * clamp(dot(n, L) + 0.35, 0.0, 1.0);
		col = mix(col, air, floor(rim * 4.0 + chk * 0.6) / 4.0 * 0.75);
		a = 1.0;
		if (ring) { float sh = (p.y - p.x * 0.24) / 0.3 + 0.55; if (abs(sh) < 0.14) col *= 0.55; } // เงาวงแหวน
	} else if (r < 1.07) { // ชั้นบรรยากาศบาง ๆ ด้านรับแสง
		float glow = (1.07 - r) / 0.07 * clamp(dot(normalize(vec3(p, 0.2)), L) + 0.5, 0.0, 1.0);
		if (glow > 0.5 || (glow > 0.18 && chk > 0.0)) { col = air * (glow > 0.5 ? 0.62 : 0.42); a = 1.0; }
	}
	if (ring) {
		vec2 e = vec2(p.x * 0.97 + p.y * 0.24, (p.y * 0.97 - p.x * 0.24) / 0.27);
		float d = length(e);
		if (d > 1.32 && d < 2.12 && (r > 1.0 || e.y < 0.0)) {
			float band = vnoise(vec2(d * 26.0, seed)) * 0.7 + vnoise(vec2(d * 60.0, 1.0)) * 0.3;
			float dark = (e.x > 0.0 && e.y > 0.0 && r < 1.5) ? 0.4 : 1.0;
			if (band > 0.3 + chk * 0.14 && !(d > 1.76 && d < 1.82)) { col = mix(c1, c3, floor(band * 5.0) / 5.0) * dark; a = 1.0; }
		}
	}
	if (a < 0.5) discard;
	ALBEDO = col;
}
"""

## พื้นอวกาศใต้ยาน: ฝุ่นเรืองแสงเป็นชั้น สีเปลี่ยนตามเขต ดาวกระพริบ
const FLOOR_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform float cell = 0.05;
uniform vec3 deep[3] : source_color;
uniform vec3 low[3] : source_color;
uniform vec3 cloud[3] : source_color;
uniform vec3 glow[3] : source_color;
uniform bool only_stars = false;
varying vec3 w;
""" + NOISE + """
float fbm(vec2 p) { return vnoise(p) * 0.5 + vnoise(p * 2.03 + 7.0) * 0.27 + vnoise(p * 4.1 + 3.0) * 0.15 + vnoise(p * 8.3 + 1.0) * 0.08; }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = floor(w.xz / cell);
	vec2 p = q * cell;
	float chk = mod(q.x + q.y, 2.0) - 0.5;
	float star = hash(q * 0.731 + 3.0);
	float tw = 0.6 + 0.4 * step(0.35, fract(star * 71.0 + TIME * 0.3));
	if (only_stars) {
		if (star < 0.9991) discard;
		ALBEDO = mix(vec3(0.62, 0.76, 1.0), vec3(1.0, 0.86, 0.66), step(0.5, fract(star * 913.0))) * tw * (star > 0.9997 ? 2.4 : 0.9);
	} else {
		float z = clamp((p.x + 34.0 + (fbm(p * 0.09) - 0.5) * 22.0) / 34.0, 0.0, 1.999);
		int i = int(z); float f = smoothstep(0.15, 0.85, fract(z));
		vec3 d = mix(deep[i], deep[i + 1 > 2 ? 2 : i + 1], f), l = mix(low[i], low[i + 1 > 2 ? 2 : i + 1], f), c = mix(cloud[i], cloud[i + 1 > 2 ? 2 : i + 1], f), g = mix(glow[i], glow[i + 1 > 2 ? 2 : i + 1], f);
		vec2 u = p * 0.075 + vec2(TIME * 0.004, 0.0);
		float warp = fbm(u + 11.0);
		float n = fbm(u * vec2(1.0, 1.7) + warp * 1.5);
		float wisp = 1.0 - abs(fbm(u * 2.2 + warp * 2.4 + 4.0) - 0.5) * 5.0; // เส้นใยสว่าง
		float t = clamp((n - 0.3) * 1.9, 0.0, 1.0);
		t = floor((t + chk * 0.07) * 8.0) / 8.0;
		vec3 col = t < 0.5 ? mix(d, l, t * 2.0) : mix(l, c, (t - 0.5) * 2.0);
		float v = clamp(wisp, 0.0, 1.0) * smoothstep(0.4, 0.75, n);
		col = mix(col, g, floor((v + chk * 0.12) * 5.0) / 5.0 * 0.34);
		if (star > 0.9984) col += vec3(0.5, 0.55, 0.62) * tw * (1.0 - t * 0.7);
		ALBEDO = col * 0.95;
	}
}
"""

## เส้นวงกลมประบนระนาบแผนที่ (เขตจอด / วงโคจร)
const ORBIT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float radius = 4.0;
uniform float cell = 0.05;
uniform float dashes = 40.0;
uniform vec4 color : source_color = vec4(1.0);
void fragment() {
	vec2 p = (floor(UV * radius * 2.1 / cell) + 0.5) * cell - radius * 1.05;
	float d = abs(length(p) - radius);
	float a = fract((atan(p.y, p.x) / 6.28318 + TIME * 0.006) * dashes);
	if (d > cell * 0.9 || a > 0.55) discard;
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
"""

## ฉากหลังของการสู้ยาน: ดาว ฝุ่น และขอบดาวเคราะห์ใหญ่ด้านล่าง ไหลช้า ๆ
const SKY_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform vec2 grid = vec2(480.0, 270.0);
uniform vec3 deep : source_color;
uniform vec3 low : source_color;
uniform vec3 cloud : source_color;
uniform vec3 glow : source_color;
uniform float speed = 1.0;
""" + NOISE + """
float fbm(vec2 p) { return vnoise(p) * 0.5 + vnoise(p * 2.03 + 7.0) * 0.27 + vnoise(p * 4.1 + 3.0) * 0.15 + vnoise(p * 8.3 + 1.0) * 0.08; }
void fragment() {
	vec2 q = floor(UV * grid);
	float chk = mod(q.x + q.y, 2.0) - 0.5, t0 = floor(TIME * 12.0) / 12.0 * speed;
	vec3 col = deep;
	vec2 u = q / grid.y * vec2(2.4, 3.4) + vec2(t0 * 0.012, 0.0);
	float warp = fbm(u + 3.0), n = fbm(u * vec2(1.0, 1.5) + warp * 1.6), band = 1.0 - abs(q.y / grid.y - 0.42 - (q.x / grid.x - 0.5) * 0.22) * 2.2;
	float t = clamp((n - 0.36) * 1.9 * smoothstep(-0.2, 0.9, band) + band * 0.16, 0.0, 1.0);
	t = floor((t + chk * 0.06) * 9.0) / 9.0;
	col = t < 0.5 ? mix(deep, low, t * 2.0) : mix(low, cloud, (t - 0.5) * 2.0);
	float wisp = clamp(1.0 - abs(fbm(u * 1.9 + warp * 2.2) - 0.5) * 6.0, 0.0, 1.0) * smoothstep(0.44, 0.7, n) * smoothstep(0.1, 0.8, band);
	col = mix(col, glow, floor((wisp + chk * 0.1) * 5.0) / 5.0 * 0.4);
	for (int i = 0; i < 3; i++) { // ดาวสามชั้น ชั้นใกล้วิ่งเร็วกว่า
		float f = float(i); vec2 s = q + vec2(floor(t0 * (1.5 + f * 5.0)), f * 37.0); float k = hash(s * 0.713 + f);
		if (k > 0.9972 - f * 0.0002) col += mix(vec3(0.6, 0.74, 1.0), vec3(1.0, 0.85, 0.65), step(0.5, fract(k * 700.0))) * (0.35 + f * 0.4) * (1.0 - t * 0.6);
	}
	ALBEDO = col;
}
"""
