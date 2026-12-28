class_name StageKit
extends Node3D
## เครื่องมือปั้นฉาก 3D ของด่านแถวแบบ HD-2D: ท่อ กล่อง แผ่น พุ่มไม้ หญ้า น้ำ ไฟ
## ทุกพิกัดเป็นหน่วยของด่าน (node นี้ย่อด้วย PlanetBoard.SCALE) · texture 24 พิกเซลต่อหน่วย (scripts/tools/gen_stage_art.gd)
## ของแต่ละชนิด: stage_props.gd · ด่านจริง: stage_area.gd · ความสูงพื้น: planet_land.gd

const ART := "res://art/stage/"
const TINT_MAX := 3.0 # สีจุดยอดเก็บได้ 0-1 จึงย่อไว้แล้วคูณคืนในเชดเดอร์

var place := ""
var middle := Vector2.ZERO # กลางด่านในพิกัดของ PlanetLand
var land: PlanetLand
var rng := RandomNumberGenerator.new()
var _st := {} # texture -> SurfaceTool
var _leaves: Array = [] # [Transform3D, สี, normal]


func setup(id: String, metres: Vector2) -> void:
	place = id
	middle = metres / PlanetBoard.SCALE
	rng.seed = hash(id)
	scale = Vector3.ONE * PlanetBoard.SCALE
	position = Vector3(metres.x, 0, metres.y)


## ความสูงพื้นดิน · floor_y = ที่เท้าเหยียบ (รวมบันไดกับสะพาน)
func height(x: float, z: float) -> float:
	return land.at(middle.x + x, middle.y + z)


func floor_y(x: float, z: float) -> float:
	return height(x, z)


func fbm(x: float, z: float) -> float: # 0-1
	return land.fbm(x, z)


static func ss(a: float, b: float, v: float) -> float:
	return smoothstep(a, b, v)


# ================================================================ mesh
func _tool(tex: String) -> SurfaceTool:
	if not _st.has(tex):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[tex] = s
	return _st[tex]


func tri(tex: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, tint: Color, glow := 0.0) -> void:
	var s := _tool(tex)
	s.set_color(Color(tint.r / TINT_MAX, tint.g / TINT_MAX, tint.b / TINT_MAX))
	s.set_uv2(Vector2(glow, 0))
	for v: Array in [[a, na], [b, nb], [c, nc]]:
		s.set_normal(v[1])
		s.add_vertex(v[0])


func quad(tex: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, glow := 0.0) -> void:
	var n := (b - a).cross(c - a).normalized()
	tri(tex, a, b, c, n, n, n, tint, glow)
	tri(tex, a, c, d, n, n, n, tint, glow)


## ท่อตามจุด pts รัศมี rad ต่อจุด
func tube(tex: String, pts: Array, rad: Array, sides: int, tint: Color, glow := 0.0) -> void:
	var rings: Array = []
	var norms: Array = []
	var side := Vector3.ZERO
	for i in pts.size():
		var ax: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = ax.cross(Vector3.RIGHT if absf(ax.x) < 0.8 else Vector3.UP).normalized()
		side = (side - ax * side.dot(ax)).normalized()
		var up := ax.cross(side)
		var lean := 0.0
		if i > 0:
			lean = (float(rad[i - 1]) - float(rad[i])) / maxf((pts[i] as Vector3).distance_to(pts[i - 1]), 0.01)
		var ring: Array = []
		var norm: Array = []
		for k in sides:
			var a := k * TAU / sides
			var o := side * cos(a) + up * sin(a)
			ring.append(pts[i] + o * float(rad[i]))
			norm.append((o + ax * clampf(lean, -3.0, 3.0)).normalized())
		rings.append(ring)
		norms.append(norm)
	for i in pts.size() - 1:
		for k in sides:
			var j := (k + 1) % sides
			tri(tex, rings[i][k], rings[i + 1][k], rings[i + 1][j], norms[i][k], norms[i + 1][k], norms[i + 1][j], tint, glow)
			tri(tex, rings[i][k], rings[i + 1][j], rings[i][j], norms[i][k], norms[i + 1][j], norms[i][j], tint, glow)


func disc(tex: String, at: Vector3, r: float, sides: int, tint: Color, glow := 0.0) -> void:
	for k in sides:
		var a := k * TAU / sides
		var b := (k + 1) * TAU / sides
		tri(tex, at, at + Vector3(cos(a), 0, sin(a)) * r, at + Vector3(cos(b), 0, sin(b)) * r, Vector3.UP, Vector3.UP, Vector3.UP, tint, glow)


func box(tex: String, at: Vector3, size: Vector3, turn: float, tint: Color, glow := 0.0) -> void:
	var b := Basis(Vector3.UP, turn)
	var h := size * 0.5
	for f: Array in [[Vector3.RIGHT, Vector3.BACK], [Vector3.LEFT, Vector3.FORWARD], [Vector3.UP, Vector3.RIGHT], [Vector3.DOWN, Vector3.LEFT], [Vector3.BACK, Vector3.LEFT], [Vector3.FORWARD, Vector3.RIGHT]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v := n.cross(u)
		quad(tex, at + b * ((n + u + v) * h), at + b * ((n - u + v) * h), at + b * ((n - u - v) * h), at + b * ((n + u - v) * h), tint, glow)


## รวมทุกชิ้นเป็น mesh ละ texture แล้ววางในฉาก
func finish() -> void:
	for tex: String in _st:
		var mi := MeshInstance3D.new()
		mi.mesh = (_st[tex] as SurfaceTool).commit()
		mi.material_override = solid_mat(tex)
		add_child(mi)
	_st.clear()
	_plant_leaves()


func solid_mat(tex: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(SOLID_SHADER)
	m.set_shader_parameter("flat_colour", tex == "white")
	if tex != "white":
		m.set_shader_parameter("tex", load(ART + tex + ".png"))
		if ResourceLoader.exists(ART + tex + "_n.png"):
			m.set_shader_parameter("norm", load(ART + tex + "_n.png"))
			m.set_shader_parameter("bump", 1.0)
	return m


# ================================================================ น้ำ ไอ
## ของเหลวหรือไอในร่อง: สีเข้ม -> สว่าง · glow = เรืองแสง · speed = ไหลเร็วแค่ไหน
func water(rect: Rect2, y: float, dark: Color, bright: Color, glow := 0.25, speed := 1.0) -> void:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = rect.size
	mi.mesh = q
	mi.position = Vector3(rect.get_center().x, y, rect.get_center().y)
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(WATER_SHADER)
	m.set_shader_parameter("dark", dark)
	m.set_shader_parameter("bright", bright)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("speed", speed)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ================================================================ ไฟ
func lamp(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = color
	o.light_energy = energy
	o.omni_range = reach * PlanetBoard.SCALE # ไฟไม่ย่อตาม node
	o.light_specular = 0.0
	o.position = at
	add_child(o)
	return o


# ================================================================ พืชและของ
## พุ่มใบไม้ (แผ่นใบเล็กหลายแผ่นบนผิวทรงรี)
func lobe(at: Vector3, wide: float, tall: float, count: int, tint: Color, leaf := 0.7) -> void:
	for i in count:
		var n := Vector3(rng.randfn(), rng.randfn() * 0.8 + 0.25, rng.randfn() + 0.2).normalized()
		var p := at + n * Vector3(wide, tall, wide) * rng.randf_range(0.55, 1.0)
		var b := Basis(Vector3.UP, rng.randf_range(-0.7, 0.7)) * Basis(Vector3.RIGHT, rng.randf_range(-0.7, 0.2)) * Basis(Vector3.BACK, rng.randf() * TAU)
		_leaves.append([Transform3D(b.scaled(Vector3.ONE * leaf * rng.randf_range(0.8, 1.2)), p), tint * rng.randf_range(0.75, 1.3), n])


func tree(x: float, z: float, tall: float, wide: float, tint: Color, count := 150) -> void:
	var o := Vector3(x, height(x, z) - 0.2, z)
	var top := o + Vector3(tall * 0.06, tall * 0.62, 0)
	tube("plank", [o, o.lerp(top, 0.5) + Vector3(0.12, 0, 0), top], [0.34, 0.24, 0.16], 7, Color(0.55, 0.42, 0.42))
	for k in 5:
		var a := k * 1.26 + x
		lobe(top + Vector3(cos(a) * wide * 0.5, rng.randf_range(-0.1, 0.5) * wide * 0.6, sin(a) * wide * 0.4), wide * 0.55, wide * 0.42, count / 5, tint, 0.85)


func bush(x: float, z: float, r: float, tint: Color) -> void:
	lobe(Vector3(x, height(x, z) + r * 0.35, z), r, r * 0.75, int(110 * r), tint, 0.6)


func _plant_leaves() -> void:
	if _leaves.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = _leaves.size()
	for i in _leaves.size():
		mm.set_instance_transform(i, _leaves[i][0])
		mm.set_instance_color(i, _leaves[i][1])
		var n: Vector3 = _leaves[i][2]
		mm.set_instance_custom_data(i, Color(n.x, n.y, n.z, i % 4))
	_multi(mm, LEAF_SHADER, "leaf", true)
	_leaves.clear()


## กอหญ้า: list = [[ตำแหน่ง, ขนาด, แบบ, สี]]
func grass(list: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.center_offset.y = 0.5
	mm.mesh = q
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(list[i][1])), list[i][0]))
		mm.set_instance_color(i, list[i][3])
		mm.set_instance_custom_data(i, Color(list[i][2], 0, 0))
	_multi(mm, GRASS_SHADER, "tuft", false)


func _multi(mm: MultiMesh, code: String, tex: String, shadow: bool) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(code)
	m.set_shader_parameter("tex", load(ART + tex + ".png"))
	mi.material_override = m
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func crate(x: float, z: float, s: float, turn: float) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(s, s * 0.88, s * 0.9)
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(ART + "crate.png")
	m.uv1_scale = Vector3(3, 2, 1)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mi.material_override = m
	mi.position = Vector3(x, floor_y(x, z) + s * 0.42, z)
	mi.rotation.y = turn
	add_child(mi)


func barrel(x: float, z: float, steel := false) -> void:
	var o := Vector3(x, height(x, z), z)
	if steel:
		tube("hull", [o, o + Vector3(0, 0.95, 0)], [0.36, 0.36], 12, Color(0.5, 0.62, 0.72))
		disc("deck", o + Vector3(0, 0.95, 0), 0.36, 12, Color(0.8, 0.8, 0.86))
		for y: float in [0.05, 0.45, 0.85]:
			tube("white", [o + Vector3(0, y, 0), o + Vector3(0, y + 0.07, 0)], [0.39, 0.39], 12, Color(0.26, 0.27, 0.32))
		return
	tube("plank", [o, o + Vector3(0, 0.45, 0), o + Vector3(0, 0.9, 0)], [0.32, 0.4, 0.32], 12, Color(1.1, 0.7, 0.5))
	disc("plank", o + Vector3(0, 0.88, 0), 0.32, 12, Color(0.7, 0.5, 0.42))
	for y: float in [0.2, 0.7]:
		tube("white", [o + Vector3(0, y - 0.03, 0), o + Vector3(0, y + 0.03, 0)], [0.385, 0.385], 12, Color(0.2, 0.17, 0.19))


# ================================================================ shaders
## ลายพิกเซลฉายสามด้าน (24 พิกเซลต่อหน่วย, ภาพกว้าง 96 = 4 หน่วย)
const PROJECT := """
varying vec3 lp;
varying vec3 ln;
void side(vec3 n, out vec2 uv, out vec3 u, out vec3 v) {
	vec3 a = abs(n);
	if (a.y > a.x && a.y > a.z) { uv = lp.xz; u = vec3(1.0, 0.0, 0.0); v = vec3(0.0, 0.0, 1.0); }
	else if (a.x > a.z) { uv = vec2(lp.z, -lp.y); u = vec3(0.0, 0.0, 1.0); v = vec3(0.0, -1.0, 0.0); }
	else { uv = vec2(lp.x, -lp.y); u = vec3(1.0, 0.0, 0.0); v = vec3(0.0, -1.0, 0.0); }
	uv *= 0.25;
}
"""

const SOLID_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert;
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D norm : filter_nearest_mipmap, repeat_enable;
uniform float bump = 0.0;
uniform bool flat_colour = false;
varying float glow;
""" + PROJECT + """
void vertex() { lp = VERTEX; ln = NORMAL; glow = UV2.x; }
void fragment() {
	vec2 uv; vec3 u; vec3 v;
	vec3 n = normalize(ln);
	side(n, uv, u, v);
	vec3 c = COLOR.rgb * 3.0;
	if (!flat_colour) c *= texture(tex, uv).rgb;
	if (bump > 0.0) { vec3 b = texture(norm, uv).rgb * 2.0 - 1.0; n = normalize(n + (u * b.x + v * b.y) * bump); }
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = min(c, vec3(1.0));
	EMISSION = c * glow;
	ROUGHNESS = 1.0;
}
"""

const LEAF_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D tex : source_color, filter_nearest;
varying flat vec3 out_dir;
varying flat float kind;
void vertex() { out_dir = INSTANCE_CUSTOM.xyz; kind = INSTANCE_CUSTOM.w; }
void fragment() {
	vec4 c = textureLod(tex, vec2((floor(kind + 0.5) + clamp(UV.x, 0.01, 0.99)) * 0.25, UV.y), 0.0);
	if (c.a < 0.5) discard;
	NORMAL = normalize((VIEW_MATRIX * vec4(out_dir, 0.0)).xyz);
	ALBEDO = c.rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
}
"""

const GRASS_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D tex : source_color, filter_nearest;
varying flat float kind;
void vertex() {
	kind = INSTANCE_CUSTOM.x;
	float t = floor((TIME * 1.6 + MODEL_MATRIX[3].x * 1.3 + MODEL_MATRIX[3].z) * 5.0) / 5.0;
	VERTEX.x += (1.0 - UV.y) * (1.0 - UV.y) * 0.09 * sin(t);
}
void fragment() {
	vec4 c = textureLod(tex, vec2((floor(kind + 0.5) + clamp(UV.x, 0.01, 0.99)) / 6.0, UV.y), 0.0);
	if (c.a < 0.5) discard;
	bool bloom = c.a < 0.9;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.86, 0.5, 0.0)).xyz);
	ALBEDO = bloom ? c.rgb : c.rgb * COLOR.rgb;
	EMISSION = bloom ? c.rgb * 0.22 : vec3(0.0);
	ROUGHNESS = 1.0;
}
"""

const WATER_SHADER := """
shader_type spatial;
render_mode specular_disabled, shadows_disabled;
uniform vec3 dark : source_color;
uniform vec3 bright : source_color;
uniform float glow = 0.25;
uniform float speed = 1.0;
varying vec3 lp;
""" + PlanetKit.EVEN_NOISE + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 q = floor(lp.xz * vec2(24.0, 12.0)) / vec2(24.0, 12.0);
	float t = floor(TIME * 6.0) / 6.0 * speed;
	float n = vnoise(q * vec2(0.9, 3.0) + vec2(t * 0.35, 0.0)) * 0.6 + vnoise(q * vec2(2.2, 6.5) - vec2(t * 0.2, 0.0)) * 0.4;
	vec3 c = mix(dark, bright, floor(n * 5.0) / 4.0);
	ALBEDO = c;
	EMISSION = c * glow + bright * step(0.84, n) * (0.4 + glow);
	ROUGHNESS = 1.0;
}
"""

