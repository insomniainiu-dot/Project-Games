class_name BattleActor
extends MeshInstance3D
## นักสู้ 1 ตัวในฉากต่อสู้ (ฮีโร่ 7 อาชีพ หรือมอนสเตอร์) เป็นภาพพิกเซลยืนในโลก 3D
##   var h := BattleActor.hero("Psion", rim);  h.play("attack");  await h.until(8)
## ฮีโร่: ชีต characters/battle/<job>.png (แก้ท่าใน Pixelorama ได้ที่ art/pixellab_src/class_poses_battle/)
## มอนสเตอร์: ชีต monsters/battle/<id>.png (แก้ท่าได้ที่ art/pixellab_src/monster_poses_battle/ หรือวาดใหม่ด้วย gen_monster_battle.gd)
##   ตัวที่ยังไม่มีชีตนี้ใช้ภาพยืน/เดินบนกระดาน แล้วเอน/ย่อ/พุ่งแทน (POSES)

const PX := ShipKit.PX # ขนาดพิกเซลเท่ากันทั้งฮีโร่และมอนสเตอร์
const COLS := 12
const HERO_FRAME := 96.0 # ความกว้างเฟรมปกติของฮีโร่ ชีตที่เฟรมใหญ่กว่านี้ (Onyx, Argent 192) = ละเอียดกว่า แต่ตัวสูงเท่ากัน
## ท่าของฮีโร่: [เฟรมแรก, จำนวน, เฟรม/วินาที, วนไหม]
const HERO_ANIMS := {
	"stance": [0, 8, 7.0, true], "run": [8, 12, 20.0, true], "attack": [20, 14, 17.0, false], "skill": [34, 14, 15.0, false],
	"cast": [48, 14, 15.0, false], "guard": [62, 8, 12.0, false], "dodge": [70, 8, 15.0, false], "hit": [78, 6, 11.0, false],
	"item": [84, 12, 13.0, false], "win": [96, 12, 11.0, false], "lowhp": [108, 10, 8.0, true], "death": [118, 16, 13.0, false],
}
## ท่าของมอนสเตอร์ (ลำดับเดียวกับ ANIMS ใน gen_monster_battle.gd)
const MON_ANIMS := {
	"stance": [0, 8, 7.0, true], "run": [8, 8, 15.0, true], "attack": [16, 14, 17.0, false], "skill": [30, 14, 15.0, false],
	"cast": [44, 14, 15.0, false], "guard": [58, 6, 12.0, false], "dodge": [64, 6, 14.0, false], "hit": [70, 6, 11.0, false],
	"death": [76, 14, 13.0, false],
}
const MON_FEET := 10.0
## ระยะปลายอาวุธ/เขี้ยวตอนโดน (พิกเซลหน้ากลางตัว): [ท่าโจมตี, ท่าหนัก] · orb = มือที่ร่าย [ตอนรวมพลัง, ตอนปล่อย] (หน้า, สูง)
const MON := {
	"Skeleton": {"reach": [40, 40], "orb": [Vector2(-3, 31), Vector2(23, 27)]},
	"Goblin": {"reach": [38, 38]}, "Goblin Chief": {"reach": [55, 65]},
	"Bone Lord": {"reach": [49, 49], "orb": [Vector2(-1, 57), Vector2(18, 36)]},
	"Dust Stalker": {"reach": [41, 41]}, "Rockhide Grazer": {"reach": [49, 54]},
	"Ash Trooper": {"reach": [47, 47]}, "Dune Raider": {"reach": [33, 33]},
	"Veiled Oracle": {"reach": [40, 40], "orb": [Vector2(10, 48), Vector2(22, 27)]},
	"Raider Warlord": {"reach": [58, 59]},
}
## ปลายปืนของฮีโร่ในท่าที่ไม่ได้อยู่ตรงจุดปกติ (พิกเซลของชีต จากกลางตัวและพื้น): [ตอนเล็ง เฟรม 5, ตอนยิง เฟรม 8] (หน้า, สูง)
## สูงกว่าปลายปืนในภาพ 5 พิกเซล เพราะเอฟเฟกต์ลอยอยู่หน้าตัว 0.3 ม. และกล้องมองกดลง จึงเห็นต่ำลงเท่านั้นพอดี
const HERO_GUN := {
	"Marksman": {"attack": [Vector2(37, 44), Vector2(36, 45)], "skill": [Vector2(33, 36), Vector2(34, 39)], "cast": [Vector2(18, 60), Vector2(39, 43)]},
	"Onyx": {"skill": [Vector2(49, 41), Vector2(39, 42)]}, # คุกเข่ายิง
}
const HOLD_LAST := ["guard", "win", "death"] # จบแล้วค้างเฟรมสุดท้าย ท่าอื่นกลับไปยืนตั้งท่า
## มอนสเตอร์ที่ไม่มีชีตต่อสู้: ลำดับ [เวลา, เอนไปข้างหน้า, ยืดหด]
const POSES := {
	"attack": [[0.2, -0.22, 0.96], [0.1, 0.5, 1.02], [0.3, 0.0, 1.0]],
	"cast": [[0.25, -0.16, 1.05], [0.12, 0.24, 0.97], [0.35, 0.0, 1.0]],
	"guard": [[0.14, -0.1, 0.9]],
	"dodge": [[0.1, -0.3, 0.94], [0.3, 0.0, 1.0]],
	"hit": [[0.05, -0.34, 0.95], [0.3, 0.0, 1.0]],
}

var is_hero := false
var home := Vector3.ZERO
var ahead := 1.0   # ทิศที่หันหน้าไป: +1 = ขวา, -1 = ซ้าย
var height := 1.3  # ความสูงตัว (เมตร) ใช้วางเอฟเฟกต์และตัวเลข
var weak := false  # HP เหลือน้อย: ยืนหอบแทนท่าตั้งการ์ด
var anim := "stance"
var _id := "" # เจ้าของชีตท่าต่อสู้ (คีย์ใน MON) ฮีโร่ = ชื่ออาชีพ (คีย์ใน HERO_GUN)
var _px := PX  # มอนสเตอร์ตัวใหญ่ (scale > 1) ขยายพิกเซล
var _anims := {}   # ว่าง = ไม่มีภาพท่าต่อสู้ ใช้การเอนตัวแทน
var _t := 0.0
var _frozen := -1  # ค้างเฟรมนี้ไว้ (ท่าเงื้อก่อนลงมือ)
var _frames := 4
var _mat := ShaderMaterial.new()
var _pose: Tween


static func hero(job: String, rim: Color) -> BattleActor:
	var a := BattleActor.new()
	a.is_hero = true
	a._id = job
	a.ahead = -1.0
	a._anims = HERO_ANIMS
	a.height = 1.28
	var tex: Texture2D = load("res://characters/battle/%s.png" % job.to_lower())
	var fine := tex.get_width() / (COLS * HERO_FRAME)
	a._px = PX / fine
	a._setup(tex, Vector2(COLS, 12), 16.0 * fine, rim)
	return a


static func monster(id: String, rim: Color) -> BattleActor:
	var m: Dictionary = GameData.MONSTERS[id]
	var a := BattleActor.new()
	a._id = _sheet_owner(id)
	a._frames = m.frames
	a._px = PX * float(m.scale)
	var tint: Color = m.tint
	a._mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	if MON.has(a._id):
		var own: Dictionary = GameData.MONSTERS[a._id] # ความสูงวัดจากภาพบนกระดานของเจ้าของชีต
		a.height = ((load(own.sprite) as Texture2D).get_height() * 0.5 - float(own.feet) - 4.0) * a._px
		a._anims = MON_ANIMS
		a._setup(load("res://monsters/battle/%s" % (own.sprite as String).get_file()), Vector2(COLS, 8), MON_FEET, rim)
	else:
		var tex: Texture2D = load(m.sprite)
		var feet: float = m.get("feet", 0)
		a.height = (tex.get_height() * 0.5 - feet - 4.0) * a._px
		a._setup(tex, Vector2(m.frames, 2), feet, rim)
	return a


## ชีตท่าต่อสู้ของตัวนี้เป็นของใคร: ของตัวเอง หรือของตัวที่ยืมภาพมาย้อมสี (มอนสเตอร์ของแผนที่ 1/2 ยืม goblin.png / skeleton.png)
static func _sheet_owner(id: String) -> String:
	if MON.has(id):
		return id
	var file := (GameData.MONSTERS[id].sprite as String).get_file()
	for other: String in MON:
		if (GameData.MONSTERS[other].sprite as String).get_file() == file and ResourceLoader.exists("res://monsters/battle/" + file):
			return other
	return id


func _setup(tex: Texture2D, grid: Vector2, feet: float, rim: Color) -> void:
	var size := Vector2(tex.get_width(), tex.get_height()) / grid
	var q := QuadMesh.new()
	q.size = size * _px
	q.center_offset = Vector3(0, q.size.y * 0.5 - feet * _px, 0)
	mesh = q
	custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(4, 4, 4)) # เอนแล้วไม่หลุดการวาด
	_mat.shader = DesertKit._shader(SHADER)
	_mat.set_shader_parameter("tex", tex)
	_mat.set_shader_parameter("grid", grid)
	_mat.set_shader_parameter("frame_px", size)
	_mat.set_shader_parameter("rim_color", rim)
	material_override = _mat
	_show()


# ================================================================ ท่าทาง
func play(n: String, from := 0) -> void:
	if n == "stance" and weak and _anims.has("lowhp"):
		n = "lowhp"
	anim = n
	_frozen = -1
	_t = 0.0
	if not _anims.is_empty():
		if not _anims.has(n):
			n = "cast"
			anim = n
		_t = from / float(_anims[n][2])
	else:
		_strike_pose(POSES.get(n, [[0.12, 0.0, 1.0]]))
	_show()


## ค้างท่าไว้ที่เฟรมนี้ (มอนสเตอร์: เอนตัวเงื้อ)
func hold(n: String, frame: int) -> void:
	play(n)
	if not _anims.is_empty():
		_frozen = frame
	else:
		_strike_pose([POSES.get(n, [[0.12, 0.0, 1.0]])[0]])
	_show()


func _strike_pose(steps: Array) -> void:
	if _pose != null:
		_pose.kill()
	if not is_inside_tree():
		return
	_pose = create_tween()
	var now := _get_lean()
	for s: Array in steps:
		var to := Vector2(float(s[1]) * ahead, s[2])
		_pose.tween_method(_set_lean, now, to, s[0])
		now = to


func _get_lean() -> Vector2:
	var v = _mat.get_shader_parameter("lean")
	return v if v != null else Vector2(0, 1)


func _set_lean(v: Vector2) -> void:
	_mat.set_shader_parameter("lean", v)


## รอจนท่าเล่นถึงเฟรมนี้ (มอนสเตอร์ใช้เวลาเทียบเท่า)
func until(frame: int) -> void:
	var fps: float = _anims.get(anim, [0, 1, 14.0])[2]
	var left := frame / fps - _t if not _anims.is_empty() else 0.24
	if left > 0.0:
		await get_tree().create_timer(left).timeout


func _process(delta: float) -> void:
	_t += delta
	_show()


func _show() -> void:
	if _anims.is_empty():
		var moving := anim == "run"
		_mat.set_shader_parameter("cell", Vector2(int(_t * (9.0 if moving else 3.0)) % _frames, 1 if moving else 0))
		return
	var a: Array = _anims[anim]
	var f := int(_t * float(a[2]))
	if _frozen >= 0:
		f = _frozen
	elif a[3]:
		f %= int(a[1])
	elif f >= int(a[1]):
		if anim in HOLD_LAST:
			f = int(a[1]) - 1
		else:
			play("stance")
			return
	f += int(a[0])
	@warning_ignore("integer_division")
	_mat.set_shader_parameter("cell", Vector2(f % COLS, f / COLS))


# ================================================================ เคลื่อนที่ / โดนตี
## พุ่งไปที่ x (ท่าวิ่ง) แล้วหยุด
func dash_to(x: float, time := 0.24) -> void:
	play("run")
	await create_tween().tween_property(self, "position:x", x, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).finished


## กระโดดถอยกลับที่เดิม
func go_home(time := 0.28) -> void:
	if position.distance_to(home) < 0.02:
		return
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "position:x", home.x, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t: float) -> void: position.y = home.y + sin(t * PI) * 0.35, 0.0, 1.0, time)
	await tw.finished
	position = home


## ถอยหลบฉาก แล้วกลับมา
func sidestep() -> void:
	play("dodge")
	var tw := create_tween()
	tw.tween_property(self, "position:x", home.x - ahead * 0.85, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.22)
	tw.tween_property(self, "position:x", home.x, 0.24)


func flinch(power := 1.0) -> void:
	flash(Color(1.0, 0.95, 0.9), 0.16)
	var tw := create_tween()
	tw.tween_property(self, "position:x", home.x - ahead * 0.2 * power, 0.06)
	tw.tween_property(self, "position:x", home.x, 0.26)


func flash(color: Color, time := 0.2) -> void:
	_mat.set_shader_parameter("flash_color", color)
	create_tween().tween_method(func(v: float) -> void: _mat.set_shader_parameter("flash", v), 1.0, 0.0, time)


## แพ้: ฮีโร่ล้มลงนอน มอนสเตอร์ล้มแล้วสลายเป็นเม็ดพิกเซล
func fall() -> void:
	if is_hero:
		weak = false
		play("death")
		await get_tree().create_timer(1.15).timeout
		return
	if _anims.has("death"):
		play("death")
		await until(12)
	else:
		anim = "stance"
		set_process(false)
		_strike_pose([[0.35, -0.42, 0.86]])
		await get_tree().create_timer(0.25).timeout
	await create_tween().tween_method(func(v: float) -> void: _mat.set_shader_parameter("gone", v), 0.0, 1.0, 0.75).finished
	visible = false


## หัวใจของตัว (จุดที่เอฟเฟกต์โดน) / เหนือหัว
func chest() -> Vector3:
	return position + Vector3(0, height * 0.5, 0.3)


func head() -> Vector3:
	return position + Vector3(0, height + 0.12, 0.3)


## ยืนห่างเป้าเท่าไรให้อาวุธถึงตัวพอดี
func gap(to: BattleActor, pose: String) -> float:
	if not is_hero and not _anims.is_empty():
		return float(MON[_id].reach[1 if pose == "skill" else 0]) * _px - 0.1
	return 0.62 + (to.height * 0.22 if not to.is_hero else 0.0) + (height * 0.2 if not is_hero else 0.0)


## ปลายอาวุธ (จุดปล่อยกระสุน / ลูกพลัง)  gather = ยังรวมพลังอยู่ในมือ
func muzzle(gather := false) -> Vector3:
	if not is_hero and MON.get(_id, {}).has("orb") and not _anims.is_empty():
		var at: Vector2 = MON[_id].orb[0 if gather else 1] * _px
		return position + Vector3(ahead * at.x, at.y, 0.3)
	var gun: Dictionary = HERO_GUN.get(_id, {}) if is_hero else {}
	if gun.has(anim):
		var tip: Vector2 = gun[anim][0 if gather else 1] * _px
		return position + Vector3(ahead * tip.x, tip.y, 0.3)
	return position + Vector3(ahead * (0.62 if is_hero else 0.5), 0.66 if is_hero else height * 0.55, 0.3)


const SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec3 rim_color : source_color = vec3(1.0, 0.8, 0.5);
uniform float rim = 0.6;
uniform vec2 cell = vec2(0.0);
uniform vec2 grid = vec2(12.0, 12.0);
uniform vec2 frame_px = vec2(96.0, 80.0);
uniform vec2 lean = vec2(0.0, 1.0);     // x = เอนไปทางขวา, y = ยืดหดความสูง
uniform vec3 tint = vec3(1.0);
uniform vec3 flash_color : source_color = vec3(1.0);
uniform float flash = 0.0;
uniform float gone = 0.0;               // 0 = เต็มตัว, 1 = สลายหมด
uniform float mirror = 0.0;             // 1 = หันกลับหลัง (ตอนวิ่งหนี)
""" + SpriteLight.CODE + """
void vertex() {
	VERTEX.y *= lean.y;
	VERTEX.x += max(VERTEX.y, 0.0) * lean.x;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(right, vec3(0.0, 1.0, 0.0)));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
vec4 pick(vec2 uv) { // ภาพในชีตหันอีกทาง จึงกลับซ้ายขวาตรงนี้ (แสงขอบยังมาจากฝั่งเดิม)
	uv.x = mirror > 0.5 ? uv.x : 1.0 - uv.x;
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return textureLod(tex, (cell + clamp(uv, vec2(0.002), vec2(0.998))) / grid, 0.0) * inside.x * inside.y;
}
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	vec4 c = pick(UV);
	if (c.a < 0.5) discard;
	c.rgb /= c.a;
	vec2 cellp = floor(UV * frame_px);
	float left = hash(cellp) * 0.6 + UV.y * 0.4 - gone * 1.1; // สลายจากหัวลงเท้า
	if (gone > 0.0 && left < 0.0) discard;
	vec2 p = 1.0 / frame_px;
	cel = cellp;
	vec4 face = figure(vec4(pick(UV - vec2(p.x * 2.0, 0.0)).a, pick(UV + vec2(p.x * 2.0, 0.0)).a, pick(UV - vec2(0.0, p.y * 2.0)).a, pick(UV + vec2(0.0, p.y * 2.0)).a),
		vec4(pick(UV - vec2(p.x * 5.0, 0.0)).a, pick(UV + vec2(p.x * 5.0, 0.0)).a, pick(UV - vec2(0.0, p.y * 5.0)).a, pick(UV + vec2(0.0, p.y * 5.0)).a), VIEW_MATRIX, INV_VIEW_MATRIX);
	ALBEDO = min(c.rgb * tint * 1.3, vec3(1.0)) * (1.0 - flash);
	EMISSION = c.rgb * 0.035 + flash_color * flash * 1.1;
	if (gone > 0.0 && left < 0.1) EMISSION += vec3(1.6, 0.7, 0.25);
	NORMAL = face.xyz;
	brim = face.w;
	ROUGHNESS = 1.0;
}
"""
