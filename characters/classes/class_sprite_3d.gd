class_name ClassSprite3D
extends MeshInstance3D
## ตัวละคร 7 อาชีพแบบพิกเซลในโลก 3D: ยืนหายใจ / เดิน 4 ทิศ / โจมตี
## ใช้ชีต characters/classes/<job>_sheet.png (วาด/แก้ท่าได้ที่ <job>.pxo ใน Pixelorama)
##   var c := ClassSprite3D.make("psion");  c.set_state("left", true);  c.strike()

const FRAME := 55
const COLS := 14
const ROWS := ["down", "left", "right", "up"]
const PIXEL := 0.0215            # 1 พิกเซล = กี่เมตร (ตัวสูง ~1.05 ม.)
const FEET_PAD := 2.7            # พิกเซลว่างใต้เท้า
## ชื่อท่า: [คอลัมน์แรก, จำนวนเฟรม, เฟรมต่อวินาที]
const ANIMS := {"idle": [0, 4, 2.2], "walk": [4, 6, 9.0], "strike": [10, 4, 9.0]}

static var _shared := Shader.new()
static var _shared_soft := Shader.new()

var facing := "down"
var anim := "idle"
var _t := 0.0
var _frame := -1
var _mat: ShaderMaterial


static func make(job: String, rim := Color(1.0, 0.8, 0.55), soft := false) -> ClassSprite3D:
	var s := ClassSprite3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * FRAME * PIXEL
	q.center_offset = Vector3(0, q.size.y * 0.5 - FEET_PAD * PIXEL, 0)
	s.mesh = q
	var sh := _shared_soft if soft else _shared
	if sh.code == "":
		sh.code = SHADER.replace("filter_nearest", "filter_linear") if soft else SHADER
	s._mat = ShaderMaterial.new()
	s._mat.shader = sh
	var tex: Texture2D = load("res://characters/classes/%s_sheet.png" % job)
	s._mat.set_shader_parameter("tex", tex)
	s._mat.set_shader_parameter("frame_px", tex.get_size() / Vector2(COLS, ROWS.size())) # ชีตละเอียดกว่า 55 ได้ (Onyx, Argent 86)
	s._mat.set_shader_parameter("rim_color", rim)
	s.material_override = s._mat
	s._t = randf() * 2.0 # ไม่ให้หายใจพร้อมกันทุกตัว
	s._show()
	return s


## ย้อมสีทั้งตัว (แยกผู้เล่นหลายคน)
func set_tint(color: Color) -> void:
	_mat.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))


func set_state(dir: String, moving: bool) -> void:
	facing = dir
	if anim != "strike":
		_play("walk" if moving else "idle")


## หันตามทิศที่เดินบนพื้น (x = ขวา, y = เข้าหากล้อง)
func set_velocity(v: Vector2) -> void:
	if v.length_squared() < 0.001:
		set_state(facing, false)
	elif absf(v.x) >= absf(v.y):
		set_state("right" if v.x > 0.0 else "left", true)
	else:
		set_state("down" if v.y > 0.0 else "up", true)


func strike() -> void:
	_play("strike")


func _play(n: String) -> void:
	if anim != n:
		anim = n
		_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	if anim == "strike" and _t * float(ANIMS.strike[2]) >= float(ANIMS.strike[1]):
		_play("idle")
	_show()


func _show() -> void:
	var a: Array = ANIMS[anim]
	var f := ROWS.find(facing) * COLS + int(a[0]) + int(_t * float(a[2])) % int(a[1])
	if f != _frame:
		_frame = f
		@warning_ignore("integer_division")
		_mat.set_shader_parameter("cell", Vector2(f % COLS, f / COLS))


const SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec3 rim_color : source_color = vec3(1.0, 0.8, 0.5);
uniform float rim = 0.5; // (เลิกใช้แล้ว แสงขอบมาจากไฟจริงในฉาก)
uniform vec2 cell = vec2(0.0);
uniform vec2 grid = vec2(14.0, 4.0);   // คอลัมน์ x แถวของชีต
uniform vec2 frame_px = vec2(55.0);     // ขนาดเฟรม (พิกเซล)
uniform vec3 tint = vec3(1.0);
""" + SpriteLight.CODE + """
void vertex() {
	// หันหากล้องเฉพาะแกน Y (ยืนตรงเสมอ)
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(right, vec3(0.0, 1.0, 0.0)));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
vec4 pick(vec2 uv) { // อ่านเฉพาะในเฟรมตัวเอง
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return textureLod(tex, (cell + clamp(uv, vec2(0.005), vec2(0.995))) / grid, 0.0) * inside.x * inside.y;
}
void fragment() {
	vec4 c = pick(UV);
	if (c.a < 0.5) discard;
	c.rgb /= c.a;
	vec2 p = 1.0 / frame_px;
	cel = floor(UV * frame_px);
	vec4 face = figure(vec4(pick(UV - vec2(p.x * 2.0, 0.0)).a, pick(UV + vec2(p.x * 2.0, 0.0)).a, pick(UV - vec2(0.0, p.y * 2.0)).a, pick(UV + vec2(0.0, p.y * 2.0)).a),
		vec4(pick(UV - vec2(p.x * 5.0, 0.0)).a, pick(UV + vec2(p.x * 5.0, 0.0)).a, pick(UV - vec2(0.0, p.y * 5.0)).a, pick(UV + vec2(0.0, p.y * 5.0)).a), VIEW_MATRIX, INV_VIEW_MATRIX);
	ALBEDO = min(c.rgb * tint * 1.3, vec3(1.0));
	EMISSION = c.rgb * 0.035;
	NORMAL = face.xyz;
	brim = face.w;
	ROUGHNESS = 1.0;
}
"""
