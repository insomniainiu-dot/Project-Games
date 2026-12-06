class_name Witch
extends Node3D
## ตัวละครผู้เล่นแบบ HD-2D: สไปรต์พิกเซล 2D (Sprite3D) ที่ยืนอยู่ในโลก 3D
## (ชื่อคลาสยังเป็น Witch เพื่อไม่ต้องแก้โค้ดที่เรียกใช้ — ภาพเป็นตัว scout แล้ว)
## ใช้สไปรต์ชีต characters/scout_pixel/scout_sheet.png = 10 คอลัมน์ x 4 แถว (เฟรม 41x60)
##   แถว 0-3 : หันลง / ซ้าย / ขวา / ขึ้น
##   คอลัมน์ 0-3 : หายใจ (พัก, อกยก, หัวยกตาม, อกลง-หัวตามช้า)
##   คอลัมน์ 4-5 : ตาปิดครึ่ง, ตาปิดสนิท (วาดบนท่าพัก คอลัมน์ 0)
##   คอลัมน์ 6-9 : เดิน 4 เฟรม

enum Dir { DOWN, LEFT, RIGHT, UP }

const SHEET := "res://characters/scout_pixel/scout_sheet.png"
const COLS := 10
const ROWS := 4
const HEIGHT := 1.25 # ความสูงเฟรมในหน่วยโลก 3D (1 ช่อง = 1.0)
const FEET_PAD := 2  # พิกเซลว่างใต้เท้าในเฟรม
const WALK_FPS := 8.0
const WALK_COL := 6
const BLINK_HALF_COL := 4
const BLINK_SHUT_COL := 5

# ---- ปรับความมีชีวิตชีวาตรงนี้ ----
# ระยะเวลาของเฟรมหายใจ คอลัมน์ 0..3 (วินาที) รวม ~2.8 วิ/รอบ
const BREATH_TIMES := [1.2, 0.3, 1.0, 0.3]
const BLINK_HALF := 0.06      # ตาปิดครึ่ง (ขาลง/ขาขึ้น)
const BLINK_SHUT := 0.12      # ตาปิดสนิท
const BLINK_MIN := 2.0        # กระพริบตาทุก ๆ 2-5 วินาที
const BLINK_MAX := 5.0

var facing: Dir = Dir.DOWN
var walking := false
var sprite: Sprite3D
var cell_to_pos: Callable = Board.tile_pos

# ---- โหมดเดินแบบ HD-2D (เปิดด้วย use_hd2d_walk()) ----
# เดินลื่นต่อเนื่องข้ามช่อง ไม่กระโดดทีละช่อง ตัวเด้งเบา ๆ ตามจังหวะก้าว
# มีฝุ่นฟุ้งที่เท้า + เงานุ่มใต้เท้า หยุดแล้วหันทางเดิม (ไม่หันกลับเข้ากล้อง)
var hop_height := 0.12        # กระโดดต่อช่อง (โหมดเดิม) / 0 = ไม่กระโดด
var walk_bob := 0.0           # เด้งตามก้าว (หน่วยโลก) 2 ครั้งต่อรอบท่าเดิน
var face_camera_on_stop := true
var _dust: CPUParticles3D
var _anim_time := 0.0
var _breath_col := 0
var _breath_left := 0.0
var _base_y := 0.0
var _blink_wait := 0.0
var _blink_t := -1.0 # < 0 = ไม่ได้กระพริบอยู่
var _double_blink := false


func _init() -> void:
	sprite = Sprite3D.new()
	sprite.texture = load(SHEET)
	sprite.hframes = COLS
	sprite.vframes = ROWS
	var frame_height := sprite.texture.get_height() / float(ROWS)
	sprite.pixel_size = HEIGHT / frame_height
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y # หันเข้ากล้องเสมอ แต่ยืนตรง
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST # พิกเซลคม
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD # ทำให้เงาเป็นรูปตัวละคร
	sprite.shaded = true # รับแสงจากตะเกียง/แสงแดด
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# ยกขึ้นให้เท้าแตะพื้นที่จุด position
	_base_y = HEIGHT / 2.0 - FEET_PAD * sprite.pixel_size
	sprite.position.y = _base_y
	add_child(sprite)
	_blink_wait = randf_range(BLINK_MIN, BLINK_MAX)
	# สุ่มจังหวะหายใจเริ่มต้น ตัวละครหลายตัวจะได้ไม่หายใจพร้อมกัน
	_breath_col = randi() % BREATH_TIMES.size()
	_breath_left = randf() * float(BREATH_TIMES[_breath_col])
	_update_frame()


## เปิดโหมดเดินแบบ HD-2D (ใช้ในแผนที่ 1)
func use_hd2d_walk() -> void:
	hop_height = 0.0
	walk_bob = 0.045
	face_camera_on_stop = false
	_build_contact_shadow()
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
	if walking:
		_anim_time += delta
		if walk_bob > 0.0:
			# เด้งขึ้นทุกครั้งที่เท้าแตะพื้น (2 ครั้งต่อ 4 เฟรมท่าเดิน)
			var phase := _anim_time * WALK_FPS / 4.0 * TAU * 2.0
			sprite.position.y = _base_y + absf(sin(phase)) * walk_bob
	else:
		_anim_time = 0.0
		_update_breathing(delta)
		_update_blink(delta)
	_update_frame()


func _update_frame() -> void:
	var row := int(facing) * COLS
	if walking:
		sprite.frame = row + WALK_COL + int(_anim_time * WALK_FPS) % 4
		return
	var col := _breath_col
	if _blink_t >= 0.0 and facing != Dir.UP:
		col = BLINK_SHUT_COL if _blink_t >= BLINK_HALF and _blink_t < BLINK_HALF + BLINK_SHUT else BLINK_HALF_COL
	sprite.frame = row + col


## หายใจด้วยเฟรมพิกเซล (อก/หัวขยับทีละ 1 px) — ไม่ยืดสไปรต์ พิกเซลเลยคม
func _update_breathing(delta: float) -> void:
	if _blink_t >= 0.0:
		return # ค้างท่าพักไว้ระหว่างกระพริบตา
	_breath_left -= delta
	if _breath_left <= 0.0:
		_breath_col = (_breath_col + 1) % BREATH_TIMES.size()
		_breath_left += float(BREATH_TIMES[_breath_col])


## กระพริบตาแบบสุ่ม บางครั้งกระพริบ 2 ครั้งติดกัน
## เฟรมกระพริบวาดบนท่าพัก จึงเริ่มกระพริบเฉพาะตอนหายใจอยู่ท่าพัก (คอลัมน์ 0)
func _update_blink(delta: float) -> void:
	if _blink_t >= 0.0:
		_blink_t += delta
		if _blink_t >= BLINK_HALF * 2.0 + BLINK_SHUT:
			_blink_t = -1.0
			if _double_blink:
				_double_blink = false
				_blink_wait = 0.12
			else:
				_blink_wait = randf_range(BLINK_MIN, BLINK_MAX)
		return
	_blink_wait -= delta
	if _blink_wait <= 0.0 and _breath_col == 0:
		_blink_t = 0.0
		if _double_blink == false:
			_double_blink = randf() < 0.25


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
	_blink_t = -1.0
	sprite.position = Vector3(0, _base_y, 0)
	if _dust:
		_dust.emitting = true


func end_walk(face_camera := true) -> void:
	walking = false
	sprite.position.y = _base_y
	if face_camera and face_camera_on_stop:
		facing = Dir.DOWN # หยุดแล้วหันหน้าเข้ากล้อง
	_breath_col = 0
	_breath_left = float(BREATH_TIMES[0])
	if _dust:
		_dust.emitting = false
	_blink_wait = randf_range(0.6, 1.5) # หยุดแล้วเดี๋ยวกระพริบตา


## เดิน 1 ก้าวไปยังจุด p (โหมดเดิมกระโดดเล็กน้อย / โหมด HD-2D เดินลื่นความเร็วคงที่) ใช้ await ได้
func step_to(p: Vector3, step_time := 0.3) -> void:
	face_toward(p - position)
	var move := create_tween()
	move.tween_property(self, "position", p, step_time)
	if hop_height > 0.0:
		var hop := create_tween()
		hop.tween_property(sprite, "position:y", _base_y + hop_height, step_time * 0.5) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hop.tween_property(sprite, "position:y", _base_y, step_time * 0.5) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await move.finished


## เงานุ่มกลม ๆ ใต้เท้า (ช่วยให้ตัวละครดูยืนติดพื้นแบบ diorama)
func _build_contact_shadow() -> void:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			img.set_pixel(x, y, Color(0, 0, 0, clampf(1.0 - d, 0.0, 1.0) * 0.55))
	var blob := Sprite3D.new()
	blob.texture = ImageTexture.create_from_image(img)
	blob.pixel_size = 0.55 / 32.0
	blob.axis = Vector3.AXIS_Y
	blob.scale = Vector3(1.0, 1.0, 0.6)
	blob.position.y = 0.02
	blob.shaded = false
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(blob)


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
