class_name MonsterSprite3D
extends MeshInstance3D
## มอนสเตอร์พิกเซลในโลก 3D: ยืนหายใจอยู่กับที่ ขนาดพิกเซลและแสงเหมือนตัวละคร (ใช้เชดเดอร์ร่วมกับ ClassSprite3D)
##   var g := MonsterSprite3D.make(GameData.MONSTERS["Goblin Chief"])   # position = เท้า

const FPS := 3.0

static var _shared := Shader.new()

var _mat: ShaderMaterial
var _frames := 1
var _t := 0.0


static func make(m: Dictionary, rim := Color(1.0, 0.8, 0.55)) -> MonsterSprite3D:
	var s := MonsterSprite3D.new()
	var tex: Texture2D = load(m.sprite)
	var size := Vector2(tex.get_width() / float(m.frames), tex.get_height() / 2.0)
	var q := QuadMesh.new()
	q.size = size * ClassSprite3D.PIXEL
	q.center_offset = Vector3(0, q.size.y * 0.5 - float(m.feet) * ClassSprite3D.PIXEL, 0)
	s.mesh = q
	if _shared.code == "":
		_shared.code = ClassSprite3D.SHADER
	s._mat = ShaderMaterial.new()
	s._mat.shader = _shared
	s._mat.set_shader_parameter("tex", tex)
	s._mat.set_shader_parameter("grid", Vector2(m.frames, 2))
	s._mat.set_shader_parameter("frame_px", size)
	s._mat.set_shader_parameter("rim_color", rim)
	var tint: Color = m.get("tint", Color.WHITE)
	s._mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	s.material_override = s._mat
	s._frames = m.frames
	s._t = randf() * 2.0
	return s


func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("cell", Vector2(int(_t * FPS) % _frames, 0))
