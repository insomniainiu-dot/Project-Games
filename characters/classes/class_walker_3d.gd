class_name ClassWalker3D
extends MeshInstance3D
## ตัวละคร 7 อาชีพ (5 อาชีพชุด v5 + Onyx กับ Argent ที่เฟรมละเอียดสองเท่า) เดินได้ 8 ทิศ (ชุดเดียวกับในฉากต่อสู้) ใช้ในห้องที่เดินเองได้
## ชีต characters/walk/<job>.png ส่งออกจาก art/pixellab_src/class_poses_v5/<job>_8dir.pxo
##   var c := ClassWalker3D.make("Psion", mood.sun);  c.face(Vector2(1, 0));  c.move("walk", true)

const DIRS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const FRAME := Vector2(96, 80)
const GRID := Vector2i(36, 16)
const PER_DIR := 72
const FEET := 16.0 # พิกเซลว่างใต้เท้า
const ANIMS := {"idle": [0, 8, 7.0], "walk": [8, 12, 15.0], "run": [20, 12, 18.0], "weak": [46, 10, 7.0]} # เฟรมแรก จำนวน เฟรม/วินาที

var dir := 0
var anim := "idle"
var weak := false # HP น้อย: ยืนหอบแทนยืนปกติ
var _t := 0.0
var _mat := ShaderMaterial.new()


static func make(job: String, rim: Color) -> ClassWalker3D:
	var w := ClassWalker3D.new()
	var q := QuadMesh.new()
	q.size = FRAME * ShipKit.PX
	q.center_offset = Vector3(0, (FRAME.y * 0.5 - FEET) * ShipKit.PX, 0)
	w.mesh = q
	w._mat.shader = DesertKit._shader(ClassSprite3D.SHADER)
	w._mat.set_shader_parameter("rim_color", rim)
	w._mat.set_shader_parameter("rim", 0.7)
	w._mat.set_shader_parameter("grid", Vector2(GRID))
	w.material_override = w._mat
	w.set_job(job)
	w._t = randf() * 2.0
	w._process(0.0)
	return w


## ย่อภาพ (เดินลึกเข้าไปในประตูยาน)
func resize(k: float) -> void:
	var q := mesh as QuadMesh
	q.size = FRAME * ShipKit.PX * k
	q.center_offset.y = (FRAME.y * 0.5 - FEET) * ShipKit.PX * k


func set_job(job: String) -> void:
	var tex: Texture2D = load("res://characters/walk/%s.png" % job.to_lower())
	_mat.set_shader_parameter("tex", tex)
	_mat.set_shader_parameter("frame_px", tex.get_size() / Vector2(GRID)) # ชีตละเอียดกว่าได้ ขนาดในฉากเท่าเดิม


## x = ขวา, y = เข้าหากล้อง
func face(v: Vector2) -> void:
	dir = posmod(roundi(atan2(v.x, v.y) / (PI / 4.0)), 8)


func move(how: String, moving: bool) -> void:
	var n := how if moving else ("weak" if weak else "idle")
	if anim != n:
		anim = n
		_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	var a: Array = ANIMS[anim]
	var f := dir * PER_DIR + int(a[0]) + int(_t * float(a[2])) % int(a[1])
	@warning_ignore("integer_division")
	_mat.set_shader_parameter("cell", Vector2(f % GRID.x, f / GRID.x))
