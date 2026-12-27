class_name Witch
extends Node3D
## ตัวหมากผู้เล่นบนกระดาน 3D: สไปรต์พิกเซลตามอาชีพ (ClassSprite3D) ยืนอยู่ในโลก 3D
## (ชื่อคลาสยังเป็น Witch เพื่อไม่ต้องแก้โค้ดที่เรียกใช้)
##   piece.set_job("Psion");  await piece.move_to(cell, 0.3)

enum Dir { DOWN, LEFT, RIGHT, UP }

const DIR_NAMES := ["down", "left", "right", "up"]
const BOB_RATE := 9.0 / 3.0 # ครั้ง/วินาที: เท้าแตะพื้นทุก 3 เฟรมของท่าเดิน (ClassSprite3D.ANIMS)

var facing: Dir = Dir.DOWN
var walking := false
var job := ""
var sprite: ClassSprite3D
var cell_to_pos: Callable = Board.tile_pos # แปลงช่อง -> ตำแหน่งเท้า (เปลี่ยนได้)

# ---- โหมดเดินแบบ HD-2D (เปิดด้วย use_hd2d_walk()) ----
# เดินลื่นต่อเนื่องข้ามช่อง ตัวเด้งเบา ๆ ตามจังหวะก้าว มีฝุ่นฟุ้งที่เท้า หยุดแล้วหันทางเดิม
var hop_height := 0.05        # กระโดดต่อช่อง / 0 = ไม่กระโดด
var walk_bob := 0.0           # เด้งตามก้าว (หน่วยโลก)
var face_camera_on_stop := true
var _dust: CPUParticles3D
var _tint := Color.WHITE
var _walk_time := 0.0


func _init() -> void:
	set_job(GameData.START_JOB)


## เปลี่ยนภาพตามอาชีพ (เรียกซ้ำด้วยอาชีพเดิมได้ ไม่ทำอะไร)
func set_job(new_job: String) -> void:
	if new_job == job:
		return
	job = new_job
	if sprite != null:
		sprite.queue_free()
	sprite = ClassSprite3D.make(job.to_lower())
	sprite.set_tint(_tint)
	add_child(sprite)
	DesertKit._contact(sprite, 0.62)


## ย้อมสีตัว (แยกผู้เล่นหลายคนบนแผนที่เดียวกัน)
func set_tint(color: Color) -> void:
	_tint = color
	sprite.set_tint(color)


## เปิดโหมดเดินแบบ HD-2D (ใช้ในแผนที่ 1/2)
func use_hd2d_walk() -> void:
	hop_height = 0.0
	walk_bob = 0.045
	face_camera_on_stop = false
	_build_dust()
	# แสงอุ่นอ่อน ๆ รอบตัว (เหมือนถือตะเกียง) ให้ตัวละครไม่จมเงาในป่ามืด
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.82, 0.6)
	glow.light_energy = 0.9
	glow.omni_range = 1.8
	glow.omni_attenuation = 1.4
	glow.light_volumetric_fog_energy = 0.3
	glow.position = Vector3(0.0, 0.9, 0.55)
	add_child(glow)


func _process(delta: float) -> void:
	sprite.set_state(DIR_NAMES[facing], walking)
	if walking and walk_bob > 0.0:
		_walk_time += delta
		sprite.position.y = absf(sin(_walk_time * BOB_RATE * PI)) * walk_bob


## ทิศที่หันอยู่เป็นเวกเตอร์ในโลก 3D (ใช้ให้กล้องนำหน้าทางเดิน)
static func facing_vector(dir: Dir) -> Vector3:
	match dir:
		Dir.LEFT: return Vector3.LEFT
		Dir.RIGHT: return Vector3.RIGHT
		Dir.UP: return Vector3.FORWARD
	return Vector3.BACK


func face_toward(direction: Vector3) -> void:
	if absf(direction.x) > absf(direction.z):
		facing = Dir.RIGHT if direction.x > 0 else Dir.LEFT
	elif direction.z != 0:
		facing = Dir.DOWN if direction.z > 0 else Dir.UP


## เริ่ม/จบการเดิน (ใช้ร่วมกับ step_to)
func begin_walk() -> void:
	walking = true
	_walk_time = 0.0
	sprite.position = Vector3.ZERO
	if _dust:
		_dust.emitting = true


func end_walk(face_camera := true) -> void:
	walking = false
	sprite.position.y = 0.0
	if face_camera and face_camera_on_stop:
		facing = Dir.DOWN # หยุดแล้วหันหน้าเข้ากล้อง
	if _dust:
		_dust.emitting = false


## เดิน 1 ก้าวไปยังจุด p (ใช้ await ได้)
func step_to(p: Vector3, step_time := 0.3) -> void:
	face_toward(p - position)
	var move := create_tween()
	move.tween_property(self, "position", p, step_time)
	if hop_height > 0.0:
		var hop := create_tween()
		hop.tween_property(sprite, "position:y", hop_height, step_time * 0.5) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hop.tween_property(sprite, "position:y", 0.0, step_time * 0.5) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await move.finished


## ฝุ่นฟุ้งเล็ก ๆ ที่เท้าตอนเดิน
func _build_dust() -> void:
	_dust = CPUParticles3D.new()
	_dust.amount = 10
	_dust.lifetime = 0.55
	_dust.emitting = false
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_dust.emission_sphere_radius = 0.08
	_dust.direction = Vector3(0, 1, 0)
	_dust.spread = 60.0
	_dust.gravity = Vector3(0, 0.3, 0)
	_dust.initial_velocity_min = 0.15
	_dust.initial_velocity_max = 0.35
	_dust.scale_amount_min = 0.6
	_dust.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(1, 1.4))
	_dust.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.85, 0.8, 0.72, 0.45))
	ramp.set_color(1, Color(0.85, 0.8, 0.72, 0.0))
	_dust.color_ramp = ramp
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.12, 0.12)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	mesh.material = m
	_dust.mesh = mesh
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.position.y = 0.05
	add_child(_dust)


## เดินไปตามจุดทีละจุด (ใช้ await ได้)
func move_along(points: Array[Vector3], step_time := 0.3) -> void:
	begin_walk()
	for p in points:
		await step_to(p, step_time)
	end_walk()


# ================================================================ interface ที่ logic ใช้ (ARCHITECTURE 4.3 เหมือน View2DPiece)
func place(cell: Vector2i) -> void:
	position = cell_to_pos.call(cell)


func move_to(cell: Vector2i, duration: float) -> void:
	await step_to(cell_to_pos.call(cell), duration)


func play(anim: String) -> void:
	if anim == "walk":
		if not walking:
			begin_walk()
	elif walking:
		end_walk(false)


func set_facing(dir: Vector2i) -> void:
	face_toward(Vector3(dir.x, 0, dir.y))
