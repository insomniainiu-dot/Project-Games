class_name PlanetKit
extends WalkRoom
## ชุดสร้างฉากบนดาว HD-2D: แสงของดาว พื้นหลายพื้นที่ในผืนเดียว ของตกแต่งแบบวาดรวดเดียว (MultiMesh) น้ำ ไอ และฝุ่น
##   world/planet/planet_ground.gd (แผนที่ที่เดินได้) และ combat/scene/battle_planet.gd (ฉากต่อสู้) สืบทอดจากไฟล์นี้
## สีและภาพของแต่ละพื้นที่: planet_look.gd · ภาพวาดด้วย scripts/tools/gen_planet_art.gd

const PIX := 1.0 / PX # พิกเซลต่อเมตร
const CHUNK := 22.0 # ของตกแต่งแบ่งเป็นก้อนละกี่เมตร (นอกจอไม่ต้องวาด)

static var _spreads := {} # ภาพ -> MeshInstance ต้นแบบ

var planet := ""
var sun: DirectionalLight3D
var _cards: Array[ShaderMaterial] = [] # วัสดุของของตกแต่ง (บอกตำแหน่งผู้เล่นทุกเฟรม)


func setup_planet(id: String, seed_value := 7) -> void:
	planet = id
	_setup(PlanetLook.MOODS[id], "hull", seed_value)


func _build_light() -> void:
	_build_environment()
	env.background_color = (mood.far_stone as Color)
	env.volumetric_fog_enabled = false # แผนที่กว้าง หมอกเป็นก้อนเหลี่ยมและกินเครื่อง
	if mood.has("sea"):
		env.background_color = mood.sea[1]
	for c in get_children():
		if c is DirectionalLight3D and c.shadow_enabled:
			sun = c
			sun.rotation_degrees = mood.sun_rot
			sun.light_volumetric_fog_energy = 0.4
			sun.directional_shadow_max_distance = 58.0
			sun.shadow_bias = 0.1


# ================================================================ พื้น
## สีและลายพื้นของทุกพื้นที่ -> วัสดุพื้น · index = ภาพแผนที่ (R = ลำดับพื้นที่) 1 พิกเซลต่อเมตร เริ่มที่ origin
func _ground_mat(index: Texture2D, height: Texture2D, origin: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(GROUND_SHADER)
	var dark := PackedVector3Array()
	var bright := PackedVector3Array()
	var kind := PackedInt32Array()
	var all: Array = PlanetLook.AREAS[planet].values()
	while all.size() < 7:
		all.append(PlanetLook.BRIDGE)
	for a: Dictionary in all:
		var d := (a.dark as Color).srgb_to_linear()
		var b := (a.bright as Color).srgb_to_linear()
		dark.append(Vector3(d.r, d.g, d.b))
		bright.append(Vector3(b.r, b.g, b.b))
		kind.append(a.ground)
	m.set_shader_parameter("dark", dark)
	m.set_shader_parameter("bright", bright)
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("paint", load("res://art/planet/ground.png"))
	m.set_shader_parameter("rock", mood.rock)
	m.set_shader_parameter("index_map", index)
	m.set_shader_parameter("height_map", height)
	m.set_shader_parameter("origin", origin)
	m.set_shader_parameter("map_size", Vector2(index.get_size()))
	return m


## บ่อน้ำ (พิกเซลไหว) ขอบไม่กลม
func _pool(at: Vector2, r: float, shallow: Color, deep: Color) -> void:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * r * 2.3
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader(POOL_SHADER)
	m.set_shader_parameter("shallow", shallow)
	m.set_shader_parameter("deep", deep)
	m.set_shader_parameter("radius", r)
	mi.material_override = m
	mi.position = Vector3(at.x, 0.03, at.y)
	_no_shadow(mi)
	add_child(mi)


## ทะเลเมฆใต้เกาะ
func _cloud_sea(size: Vector2, y: float) -> void:
	for layer: Array in [[y, 0.0], [y + 1.6, 0.52]]:
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = size
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = _shader(SEA_SHADER)
		for i in 3:
			m.set_shader_parameter("c%d" % i, mood.sea[i])
		m.set_shader_parameter("cut", layer[1])
		mi.material_override = m
		mi.position.y = layer[0]
		_no_shadow(mi)
		add_child(mi)


# ================================================================ ของตกแต่ง
static func _tex(kind: String) -> Texture2D:
	return load(PlanetLook.art(kind))


func _card_mat(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(CARD_SHADER)
	m.set_shader_parameter("tex", _tex(kind))
	m.set_shader_parameter("tint", (mood.rock as Color).lightened(0.35) if kind == "den" else mood.hull)
	m.set_shader_parameter("sway", 1.0 if kind in PlanetLook.SWAY else 0.0)
	m.set_shader_parameter("fire", 1.0 if kind == "brazier" else 0.0)
	_cards.append(m)
	return m


func _card_mesh(kind: String) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(_tex(kind).get_size()) * PX
	q.center_offset = Vector3(0, q.size.y * 0.5 - PX, 0)
	return q


## ของ 1 ชิ้น (ของในเคส ของที่เปลี่ยนภาพได้)
func card(kind: String, at: Vector2, grow := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _card_mesh(kind)
	mi.material_override = _card_mat(kind)
	mi.position = Vector3(at.x, 0.02, at.y)
	mi.scale = Vector3.ONE * grow
	add_child(mi)
	_contact(mi, (mi.mesh as QuadMesh).size.x * 0.9)
	return mi


func set_card(mi: MeshInstance3D, kind: String) -> void:
	(mi.material_override as ShaderMaterial).set_shader_parameter("tex", _tex(kind))


## วางของทั้งหมดรวดเดียว: list = [{"kind", "at", "grow", "flip", "y"}] แยกตามภาพและก้อนพื้นที่
func _scatter(list: Array) -> void:
	var groups := {} # [ภาพ, ก้อน] -> รายการ
	var lamps: Array = []
	for p: Dictionary in list:
		groups.get_or_add([p.kind, Vector2i(((p.at as Vector2) / CHUNK).floor())], []).append(p)
		if PlanetLook.LAMPS.has(p.kind) and p.get("walk", true):
			lamps.append(p)
	var mats := {}
	var meshes := {}
	for key: Array in groups:
		var kind: String = key[0]
		if not mats.has(kind):
			mats[kind] = _card_mat(kind)
			meshes[kind] = _card_mesh(kind)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = meshes[kind]
		mm.instance_count = groups[key].size()
		var shade := MultiMesh.new() # เงาใต้ฐาน
		shade.transform_format = MultiMesh.TRANSFORM_3D
		var flat := PlaneMesh.new()
		var wide: float = (meshes[kind] as QuadMesh).size.x * 0.86
		flat.size = Vector2(wide, minf(wide * 0.5, 0.7))
		shade.mesh = flat
		shade.instance_count = mm.instance_count
		for i in mm.instance_count:
			var p: Dictionary = groups[key][i]
			var t := Transform3D(Basis.from_scale(Vector3.ONE * float(p.grow)), Vector3(p.at.x, p.get("y", 0.0), p.at.y))
			mm.set_instance_transform(i, t)
			mm.set_instance_custom_data(i, Color(1.0 if p.flip > 0.0 else 0.0, 0.88 + 0.24 * fposmod(p.at.x * 7.31 + p.at.y * 3.17, 1.0), 0, 0)) # กลับด้าน, สว่างไม่เท่ากัน
			shade.set_instance_transform(i, t.translated(Vector3(0, 0.03, 0.02)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mats[kind]
		mi.extra_cull_margin = 4.0 # หันหากล้องในเชดเดอร์ กล่องเดิมแบน
		add_child(mi)
		if kind in ["grass", "reed", "snow_tuft", "moss", "reef_tuft", "bloom"]:
			_no_shadow(mi)
			continue
		var sm := MultiMeshInstance3D.new()
		sm.multimesh = shade
		var cm := ShaderMaterial.new()
		cm.shader = _shader(CONTACT_SHADER)
		cm.set_shader_parameter("cells", (flat.size * PIX).round())
		sm.material_override = cm
		_no_shadow(sm)
		add_child(sm)
	var lit: Array[Vector2] = []
	for p: Dictionary in lamps: # ไฟเว้นระยะกัน ไม่ให้ซ้อนเยอะเกิน
		if lit.any(func(o: Vector2) -> bool: return o.distance_to(p.at) < 3.4):
			continue
		lit.append(p.at)
		var l: Array = PlanetLook.LAMPS[p.kind]
		var o := _light(Vector3(p.at.x, float(l[3]) * float(p.grow), p.at.y + 0.5), l[0], l[1], float(l[2]) * float(p.grow))
		o.distance_fade_enabled = true
		o.distance_fade_begin = 40.0
		o.distance_fade_length = 8.0
		if p.kind == "brazier":
			o.set_meta("e", o.light_energy)
			_flames.append(o)
	for p: Dictionary in list:
		if PlanetLook.STEAM.has(p.kind):
			_steam(Vector3(p.at.x, p.get("y", 0.0) + float(PlanetLook.STEAM[p.kind][0]) * float(p.grow), p.at.y), PlanetLook.STEAM[p.kind][1])


func _steam(at: Vector3, color: Color) -> void:
	var p := _puffs(10, 2.6, color, 0.11)
	var pm := p.process_material as ParticleProcessMaterial
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.16
	pm.direction = Vector3(0.12, 1, 0)
	pm.spread = 9.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.3
	pm.scale_min = 1.0
	pm.scale_max = 3.2
	p.position = at
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	add_child(p)


func _puffs(amount: int, life: float, color: Color, size: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	var pm := ParticleProcessMaterial.new()
	pm.gravity = Vector3.ZERO
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	q.material = m
	p.draw_pass_1 = q
	_no_shadow(p)
	return p


## ฝุ่น หิมะ หรือละอองสปอร์ ลอยรอบกล้อง
func _weather(amount := 240, box := Vector3(15, 4, 11)) -> GPUParticles3D:
	var p := _puffs(amount, 6.0, mood.air, PX * 1.3)
	var pm := p.process_material as ParticleProcessMaterial
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	var w: Vector3 = mood.wind
	pm.direction = w.normalized()
	pm.spread = 16.0
	pm.initial_velocity_min = w.length() * 0.7
	pm.initial_velocity_max = w.length() * 1.4
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.scale_min = 0.6
	pm.scale_max = 1.5
	p.visibility_aabb = AABB(-box * 2.0, box * 4.0)
	add_child(p)
	return p


# ================================================================ shaders
## เหมือน DesertKit.NOISE แต่สุ่มจากบิตตรง ๆ: ผืนใหญ่ไม่เห็นรอยต่อเป็นสี่เหลี่ยม
const EVEN_NOISE := """
float hash(vec2 p) {
	uvec2 q = floatBitsToUint(p + 4096.0);
	uint n = q.x * 1597334677u ^ q.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) >> 8u) / 16777216.0;
}
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
"""

const GROUND_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec3 dark[7];
uniform vec3 bright[7];
uniform int kind[7];
uniform vec3 rock : source_color;
uniform sampler2D paint : filter_nearest, repeat_enable; // art/planet/ground.png
uniform sampler2D index_map : filter_nearest, repeat_disable; // R = พื้นที่, G = เคยถูกเหยียบเป็นทาง
uniform sampler2D path_map : filter_linear, repeat_disable;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform vec2 origin;
uniform vec2 map_size;
varying vec3 wp;
""" + EVEN_NOISE + BRUSH + """
vec3 ramp(int i, float t) { // เงาอมม่วง สว่างอมเหลือง เหมือนไล่สีบนตัวละคร
	vec3 deep = dark[i] * vec3(0.4, 0.36, 0.52);
	vec3 low = dark[i] * vec3(0.88, 0.84, 0.92);
	vec3 mid = mix(dark[i], bright[i], 0.5);
	vec3 top = bright[i] * vec3(1.12, 1.09, 1.02);
	t = clamp(t, 0.0, 1.0);
	return t < 0.25 ? mix(deep, low, t * 4.0) : t < 0.5 ? mix(low, mid, (t - 0.25) * 4.0) : t < 0.75 ? mix(mid, bright[i], (t - 0.5) * 4.0) : mix(bright[i], top, (t - 0.75) * 4.0);
}
void vertex() {
	vec2 at = (VERTEX.xz - origin + 0.5) / map_size;
	VERTEX.y = textureLod(height_map, at, 0.0).r;
	vec2 e = vec2(1.0, 0.0) / map_size.x;
	vec2 f = vec2(0.0, 1.0) / map_size.y;
	NORMAL = normalize(vec3(textureLod(height_map, at - e, 0.0).r - textureLod(height_map, at + e, 0.0).r, 2.0, textureLod(height_map, at - f, 0.0).r - textureLod(height_map, at + f, 0.0).r));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 face = normalize(cross(dFdx(wp), dFdy(wp)));
	float steep = 1.0 - abs(face.y);
	bool wall = steep > 0.3 + (vnoise(wp.xz * 1.7) - 0.5) * 0.12;
	vec2 side = vec2(abs(face.x) > abs(face.z) ? wp.z : wp.x, -wp.y * 1.15);
	cel = floor((wall ? side : wp.xz) * 36.232);
	vec2 q = (floor(wp.xz * 36.232) + 0.5) / 36.232;
	if (!wall) LIGHT_VERTEX = (VIEW_MATRIX * vec4(q.x, wp.y, q.y, 1.0)).xyz;
	// รอยต่อพื้นที่: ขอบหยักแล้วแตกเป็นเม็ดพิกเซล
	vec2 jag = (vec2(vnoise(q * 0.8), vnoise(q * 0.8 + 31.0)) - 0.5) * 5.0 + (vec2(hash(q * 3.1), hash(q * 5.7 + 2.0)) - 0.5) * 1.5;
	int i = int(textureLod(index_map, (q + jag - origin + 0.5) / map_size, 0.0).r * 255.0 + 0.5);
	i = clamp(i, 0, 6);
	float worn = textureLod(path_map, (q - origin + 0.5) / map_size, 0.0).g;
	float macro = floor((vnoise(q * 0.21 + 7.0) * 0.65 + vnoise(q * 0.9) * 0.35) * 6.0 + 0.5) / 6.0;
	vec3 c;
	if (wall) { // หน้าผา: ชั้นหิน
		float h = wp.y + (vnoise(vec2(side.x * 0.5, 3.0)) - 0.5) * 0.7;
		float band = hash(vec2(floor(h * 2.6), 5.0));
		float seam = step(fract(h * 2.6), 0.13);
		float p = textureLod(paint, (vec2(512.0, 0.0) + mod(cel, 128.0) + 0.5) / vec2(640.0, 128.0), 0.0).r;
		float t = 0.32 + band * 0.42 + (p - 0.5) * 0.55 - seam * 0.32 + (vnoise(vec2(side.x * 2.2, h * 0.7)) - 0.5) * 0.4;
		t = floor(clamp(t, 0.0, 1.0) * 7.0) / 6.0;
		c = mix(rock * vec3(0.26, 0.24, 0.36), rock * 1.35, t);
	} else {
		float p = textureLod(paint, (vec2(float(kind[i]) * 128.0, 0.0) + mod(cel, 128.0) + 0.5) / vec2(640.0, 128.0), 0.0).r;
		if (kind[i] == 1) p = max(p, 0.3); // ร่องระหว่างแผ่นไม่ดำสนิท ไม่เห็นลายซ้ำ
		float w = smoothstep(0.35, 0.75, worn + (vnoise(q * 2.3) - 0.5) * 0.5 + (hash(q * 9.0) - 0.5) * 0.25);
		float t = mix(p, 0.5 + (p - 0.5) * 0.45, w) + (macro - 0.5) * 0.42 + w * 0.05;
		c = ramp(i, mix(0.5, t, 0.86));
		float lip = smoothstep(0.12, 0.3, steep);
		c = mix(c, rock * 0.8, floor(lip * 3.0) / 3.0 * 0.6);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""

const POOL_SHADER := """
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;
uniform vec3 shallow : source_color;
uniform vec3 deep : source_color;
uniform float radius = 3.0;
varying vec3 wp;
varying vec3 lp;
""" + EVEN_NOISE + """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lp = VERTEX; }
void fragment() {
	vec2 q = floor(lp.xz * 36.232) / 36.232;
	vec2 w = floor(wp.xz * 36.232) / 36.232;
	float a = atan(q.y, q.x);
	float r = length(q) / radius + (vnoise(vec2(a * 2.2 + 9.0, radius)) - 0.5) * 0.16 * sin(a * 0.5) * sin(a * 0.5);
	if (r > 1.0) discard;
	float slow = floor(TIME * 6.0) / 6.0;
	float n = vnoise(w * vec2(1.6, 3.4) + vec2(slow * 0.25, slow * 0.1)) * 0.6 + vnoise(w * vec2(3.3, 7.0) - vec2(slow * 0.3, 0.0)) * 0.4;
	float depth = floor((1.0 - r) * 5.0 + n) / 5.0;
	vec3 c = mix(shallow, deep, clamp(depth * 1.3, 0.0, 1.0));
	c += step(0.72, n) * 0.16 + step(0.84, n) * 0.3; // ประกายน้ำ
	if (r > 0.95) c = shallow * 1.35;
	ALBEDO = c;
	ALPHA = r > 0.97 ? 0.6 : 0.94;
}
"""

const SEA_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 c0 : source_color;
uniform vec3 c1 : source_color;
uniform vec3 c2 : source_color;
uniform float cut = 0.0;
varying vec3 wp;
""" + EVEN_NOISE + """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = floor(wp.xz * 12.0) / 12.0;
	vec2 d = vec2(TIME * 0.22, TIME * 0.05) * (1.0 + cut);
	float n = vnoise(q * vec2(0.1, 0.17) + d * 0.2) * 0.5 + vnoise(q * vec2(0.28, 0.5) + d * 0.5) * 0.3 + vnoise(q * vec2(0.9, 1.6) + d) * 0.2;
	n += (hash(q) - 0.5) * 0.03;
	if (n < cut) discard;
	float t = floor(clamp((n - 0.22 - cut * 0.35) * 2.0, 0.0, 1.0) * 6.0) / 5.0;
	ALBEDO = t < 0.5 ? mix(c0, c1, t * 2.0) : mix(c1, c2, t * 2.0 - 1.0);
}
"""

const CARD_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.0;
uniform float fire = 0.0;
uniform vec3 hero = vec3(9999.0); // ของที่บังผู้เล่นจะโปร่งเป็นตาราง
varying flat float flip;
varying flat float front;
varying vec3 wp;
varying flat float tone;
""" + SpriteLight.CODE + """
void vertex() {
	bool many = INSTANCE_CUSTOM.y > 0.1;
	flip = many && INSTANCE_CUSTOM.x < 0.5 ? -1.0 : 1.0;
	tone = many ? INSTANCE_CUSTOM.y : 1.0;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(right, vec3(0.0, 1.0, 0.0)));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	front = MODEL_MATRIX[3].z - hero.z;
	VERTEX *= length(MODEL_MATRIX[1].xyz);
	VERTEX.x += sway * pow(1.0 - UV.y, 1.5) * 0.07 * sin(floor((TIME * 2.0 + MODEL_MATRIX[3].x * 1.7) * 5.0) / 5.0);
}
void fragment() {
	vec2 n = vec2(textureSize(tex, 0));
	vec2 uv = vec2(flip > 0.0 ? UV.x : 1.0 - UV.x, UV.y);
	if (fire > 0.5 && uv.y < 0.42) {
		float tick = floor(TIME * 9.0);
		uv.x += round(sin(floor(uv.y * n.y) * 0.9 + tick * 1.9) * 1.4 * (1.0 - uv.y / 0.42)) / n.x;
	}
	vec4 c = textureLod(tex, uv, 0.0);
	if (c.a < 0.5) discard;
	if (front > 0.25 && front < 6.0 && PROJECTION_MATRIX[3][3] < 0.5) { // ไม่ทำในรอบวาดเงา
		vec2 off = VERTEX.xy - (VIEW_MATRIX * vec4(hero + vec3(0.0, 0.85, 0.0), 1.0)).xy;
		vec2 pix = floor(uv * n);
		if (length(off * vec2(1.2, 0.9)) < 1.25 && mod(pix.x + pix.y, 2.0) < 0.5) discard;
	}
	vec2 e = 1.0 / n;
	vec4 face = figure(vec4(textureLod(tex, uv - vec2(flip * e.x * 2.0, 0.0), 0.0).a, textureLod(tex, uv + vec2(flip * e.x * 2.0, 0.0), 0.0).a, textureLod(tex, uv - vec2(0.0, e.y * 2.0), 0.0).a, textureLod(tex, uv + vec2(0.0, e.y * 2.0), 0.0).a),
		vec4(textureLod(tex, uv - vec2(flip * e.x * 5.0, 0.0), 0.0).a, textureLod(tex, uv + vec2(flip * e.x * 5.0, 0.0), 0.0).a, textureLod(tex, uv - vec2(0.0, e.y * 5.0), 0.0).a, textureLod(tex, uv + vec2(0.0, e.y * 5.0), 0.0).a), VIEW_MATRIX, INV_VIEW_MATRIX);
	cel = floor(uv * n);
	float hot = smoothstep(0.75, 0.95, c.r) * smoothstep(0.35, 0.6, c.r - c.b) * step(uv.y, 0.55) * fire;
	float lamp = max(step(c.a, 0.9), hot); // ความโปร่ง 204 = เรืองแสง
	ALBEDO = min(c.rgb * tint * tone * 1.22, vec3(1.0)) * (1.0 - lamp);
	EMISSION = c.rgb * tint * 0.03 + c.rgb * lamp * (1.5 + 0.25 * sin(TIME * 2.0 + float(int(cel.y)) * 0.1));
	NORMAL = face.xyz;
	brim = face.w;
	ROUGHNESS = 1.0;
}
"""
