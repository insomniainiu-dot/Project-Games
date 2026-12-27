extends DesertKit
## ฉากทดลอง art style ใหม่: ทะเลทรายอวกาศ + ภาพ 2.5D แบบ HD-2D (ไม่เกี่ยวกับฉากเกมจริง)
##   เปิดดู:       Godot --path . res://tools/desert_lab.tscn
##   ถ่ายรูปแล้วปิด: Godot --path . res://tools/desert_lab.tscn -- shot=<ไฟล์.png> mood=golden|crimson|dusk sprites=55|55soft pose=walk|strike
##
## ปุ่ม: WASD / ลูกศร = เดิน   Space = โจมตี   1 / 2 / 3 = เปลี่ยนโทน (golden / crimson / dusk)

const CAMERA_OFFSET := Vector3(0, 5.1, 14.0) # มุมต่ำกว่าเดิม เห็นฉากหลังยักษ์
const LOOK_HEIGHT := 1.2
const FOV := 28.0
const WALK_SPEED := 2.6


static var mood_name := "golden"
static var sprite_mode := "55" # 55 = พิกเซลชัด, 55soft = ขอบพิกเซลเบลอ

var camera: Camera3D
var hero: ClassSprite3D
var _pose := ""


func _ready() -> void:
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			shot = a.substr(5)
		elif a.begins_with("mood=") and MOODS.has(a.substr(5)):
			mood_name = a.substr(5)
		elif a.begins_with("sprites="):
			sprite_mode = a.substr(8)
		elif a.begins_with("pose="):
			_pose = a.substr(5)
	setup_mood(mood_name)
	_build_environment()
	_build_camera()
	_build_sand()
	_build_path()
	_build_citadel(Vector3(-3 * Board.STEP, 0.0, -9.5))
	_build_camp()
	_build_ruins()
	_scatter_nature()
	_build_horizon()
	_build_foreground()
	_build_dust()
	_build_characters()
	_build_post_fx()
	if shot != "":
		_take_shot(shot)


func _process(delta: float) -> void:
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if v == Vector2.ZERO:
		v = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if _pose == "":
		hero.position += Vector3(v.x, 0, v.y) * WALK_SPEED * delta
		hero.set_velocity(v)
		if Input.is_action_just_pressed("ui_accept"):
			hero.strike()
	flicker()
	var goal := Vector3(hero.position.x, 0, hero.position.z) + CAMERA_OFFSET
	camera.position = camera.position.lerp(goal, 1.0 - exp(-delta * 4.0))


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var i := k.keycode - KEY_1
	if i >= 0 and i < MOODS.size():
		mood_name = MOODS.keys()[i]
		get_tree().reload_current_scene()


# ================================================================ พื้นทราย
func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = FOV
	camera.far = 400.0
	var focus := (CAMERA_OFFSET - Vector3(0, LOOK_HEIGHT, 0)).length()
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = focus + 3.0
	attrs.dof_blur_far_transition = 14.0
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_distance = focus - 2.6
	attrs.dof_blur_near_transition = 3.0
	attrs.dof_blur_amount = 0.13
	camera.attributes = attrs
	add_child(camera)
	camera.look_at_from_position(CAMERA_OFFSET, Vector3(0, LOOK_HEIGHT, 0))
	camera.current = true


# ================================================================ ทางเดิน = แผ่นหินฝังทราย สีชนิดช่องเป็นแถบฝังตรงกลาง
func _build_path() -> void:
	var cells: Array[Vector2i] = []
	for x in range(-8, 9):
		cells.append(Vector2i(x, 0))
	for z in range(-4, 0):
		cells.append(Vector2i(-3, z))
	for z in range(1, 4):
		cells.append(Vector2i(4, z))
	# แผ่นหินปูลานรอบทางเดิน แตก ๆ จมทรายไม่เท่ากัน
	for gx in range(-15, 16):
		for gz in range(-7, 5):
			var p := Vector3(gx * 0.72 + (0.36 if gz % 2 else 0.0) + _rng.randf_range(-0.04, 0.04), 0, gz * 0.62 - 0.2)
			var near := maxf(0.0, minf(absf(p.z) - 0.9, minf(maxf(absf(p.x + 3.3) - 0.9, p.z), maxf(absf(p.x - 4.4) - 0.9, -p.z))))
			if _rng.randf() < 0.12 + near * 0.42:
				continue
			var h := _rng.randf_range(0.02, 0.1)
			var flag := _box(Vector3(_rng.randf_range(0.6, 0.7), 0.2, _rng.randf_range(0.5, 0.6)), Vector3(p.x, h - 0.1, p.z), _stone)
			flag.rotation_degrees = Vector3(_rng.randf_range(-2, 2), _rng.randf_range(-4, 4), _rng.randf_range(-2, 2))
	var types := GameData.TILE_TYPES.keys()
	for i in cells.size():
		var c := cells[i]
		var pos := Vector3(c.x * Board.STEP, Board.TILE_TOP * 0.5 + _rng.randf_range(-0.03, 0.0), c.y * Board.STEP)
		var slab := _box(Vector3(1.0, Board.TILE_TOP + 0.3, 1.0), pos - Vector3(0, 0.15, 0), _stone)
		slab.rotation_degrees.y = _rng.randf_range(-1.2, 1.2)
		var col: Color = GameData.TILE_TYPES[types[(i * 3) % types.size()]].color
		col = col.lerp(mood.sand_light, 0.15)
		var top := (Board.TILE_TOP + 0.3) * 0.5
		var rim_mat := _wall_mat(RELIEF_SMALL, Vector3(0.98, 0.34, 0.98), 0.0215)
		_box(Vector3(1.02, 0.2, 1.02), Vector3(0, top - 0.14, 0), rim_mat, slab)
		var frame := _box(Vector3(0.5, 0.01, 0.5), Vector3(0, top + 0.003, 0), _dark_metal, slab)
		frame.rotation_degrees.y = 45
		_no_shadow(frame)
		var inlay := _box(Vector3(0.34, 0.012, 0.34), Vector3(0, top + 0.006, 0), MeshFactory.glow_mat(Color(col * 0.55, 1.0), 0.6), slab)
		inlay.rotation_degrees.y = 45
		inlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ================================================================ ค่ายพัก: เต็นท์ ลัง ไห เครื่องกลั่นน้ำ
func _build_camp() -> void:
	_prop("tent", Vector3(5.5, 0.02, -3.5))
	_light(Vector3(5.9, 0.7, -3.1), Color(1.0, 0.6, 0.3), 1.6, 2.6)
	_prop("condenser", Vector3(8.0, 0.02, -2.8))
	_light(Vector3(8.2, 0.6, -2.3), Color(0.35, 0.75, 1.0), 0.8, 1.8)
	_prop("crates", Vector3(3.5, 0.03, -2.6))
	_prop("crates", Vector3(9.6, 0.03, -3.6), -1.0)
	_prop("jars", Vector3(6.9, 0.03, -1.9))
	_prop("jars", Vector3(-5.5, 0.03, -2.9), -1.0)
	_flame_light(_prop("brazier", Vector3(1.15, 0.03, -2.5)), 0.6, 2.4, 3.8)
	for p: Vector3 in [Vector3(-7.4, 0.02, -1.5), Vector3(-1.8, 0.02, -1.5), Vector3(3.3, 0.02, 2.6), Vector3(6.4, 0.02, 2.2)]:
		_prop("lantern", p)
		_light(p + Vector3(0, 0.8, 0.3), Color(1.0, 0.6, 0.28), 1.5, 3.0)
	_prop("crates", Vector3(-6.3, 0.03, 1.9))
	_prop("jars", Vector3(-5.1, 0.03, 2.2))
	# เชือกธงราวระหว่างเสา
	_bunting(Vector3(3.6, 2.7, -4.3), Vector3(8.8, 2.9, -4.2))
	_bunting(Vector3(-0.2, 3.3, -5.2), Vector3(3.6, 2.7, -4.3))


# ================================================================ ซากกำแพงและเสาหัก
func _build_ruins() -> void:
	for w: Array in [[-10.6, -2.6, 5, 1.7], [-9.4, 2.4, 4, 0.9], [9.6, 2.5, 4, 0.8], [11.6, -1.6, 4, 1.5]]:
		for i in int(w[2]):
			var hh := float(w[3]) * _rng.randf_range(0.35, 1.0)
			var b := _wall(Vector3(0.62, hh + 0.4, 0.55), Vector3(float(w[0]) + i * 0.6 - 0.9, hh * 0.5 - 0.2, float(w[1])), BRICK, 0.0215)
			b.rotation_degrees = Vector3(0, _rng.randf_range(-3, 3), _rng.randf_range(-2, 2))
	for p: Vector3 in [Vector3(-8.6, 0, -4.3), Vector3(1.4, 0, -4.4), Vector3(10.4, 0, -5.0)]:
		var hh := _rng.randf_range(1.3, 2.8)
		_wall(Vector3(0.75, 0.36, 0.75), p + Vector3(0, 0.1, 0), RELIEF_SMALL, 0.0215)
		_wall(Vector3(0.52, hh, 0.52), p + Vector3(0, hh * 0.5, 0), BRICK, 0.0215)
		_wall(Vector3(0.66, 0.3, 0.66), p + Vector3(0, hh * 0.72, 0), RELIEF_SMALL, 0.0215)
		var fallen := _wall(Vector3(0.5, 1.0, 0.5), p + Vector3(0.95, 0.14, 0.5), BRICK, 0.0215)
		fallen.rotation_degrees = Vector3(8, 24, 82)


# ================================================================ ธรรมชาติ: หิน ต้นไม้แห้ง หญ้า กระดูก
func _scatter_nature() -> void:
	for q: Array in [["spire", 9.9, -6.2, 1.9], ["spire", 12.3, -7.4, 3.0], ["spire", -11.2, -6.5, 2.4], ["spire", 6.9, -7.6, 1.3],
			["boulder", 11.0, -4.2, 1.2], ["boulder", -9.6, -3.4, 1.0], ["boulder", 0.6, 2.9, 0.9], ["boulder", -2.4, -3.2, 0.7],
			["tree", -6.6, -3.6, 1.15], ["tree", 10.2, -2.2, 1.25], ["tree", 2.3, -4.2, 0.95], ["tree", -10.0, 1.7, 1.2],
			["bone", -1.4, 3.1, 0.75], ["bone", 7.9, 2.9, 1.0], ["shrub", -3.7, 2.4, 1.0], ["shrub", 9.0, 1.6, 1.1], ["shrub", 4.4, -4.6, 1.0]]:
		var p := Vector3(q[1], 0, q[2])
		_prop(q[0], Vector3(p.x, _height(p.x, p.z) - 0.03, p.z), 1.0 if _rng.randf() < 0.5 else -1.0, q[3])
	for i in 95: # หญ้าแห้งและพุ่มเล็กเป็นกระจุก
		var p := Vector3(_rng.randf_range(-12, 12), 0, _rng.randf_range(-6, 4.4))
		if (p.z > -0.75 and p.z < 1.5) or (absf(p.x + 3.3) < 1.4 and p.z < 0.0) or (absf(p.x - 4.4) < 0.8 and p.z > 0.0):
			continue
		if _noise.get_noise_2d(p.x * 9.0, p.z * 9.0) < -0.1:
			continue
		_prop("grass" if _rng.randf() < 0.85 else "shrub", Vector3(p.x, _height(p.x, p.z) - 0.02, p.z), 1.0 if _rng.randf() < 0.5 else -1.0, _rng.randf_range(0.65, 1.1))
	for i in 130: # เศษหิน
		var p := Vector3(_rng.randf_range(-12, 12), 0.03, _rng.randf_range(-5, 4.0))
		if absf(p.z) < 0.7:
			continue
		var s := _rng.randf_range(0.04, 0.17)
		var r := _box(Vector3(s * 1.5, s, s * 1.2), p, _stone)
		r.rotation_degrees = Vector3(_rng.randf_range(-20, 20), _rng.randf_range(0, 180), _rng.randf_range(-20, 20))


# ================================================================ ฉากหลังยักษ์: เงาทึบในหมอกฝุ่น
## ของมืดเบลอหน้ากล้อง เพิ่มความลึกแบบฉากจำลอง
func _build_foreground() -> void:
	for q: Array in [["tree", -4.3, 5.6, 1.5, 1.0], ["grass", -3.1, 5.9, 1.5, 1.0], ["boulder", 4.5, 5.7, 1.1, 1.0], ["grass", 3.3, 5.5, 1.3, -1.0], ["shrub", 5.4, 5.2, 1.4, 1.0]]:
		var p := _prop(q[0], Vector3(q[1], _height(q[1], q[2]) - 0.05, q[2]), q[4], q[3])
		(p.material_override as ShaderMaterial).set_shader_parameter("tint", Color(0.3, 0.25, 0.23))
		_no_shadow(p)

# ================================================================ ตัวละคร 5 อาชีพ
func _build_characters() -> void:
	var order := {"infiltrator": -5, "marksman": -2, "psion": 0, "engineer": 2, "vanguard": 5}
	var dirs := {"infiltrator": "right", "marksman": "right", "psion": "down", "engineer": "left", "vanguard": "left"}
	for job: String in order:
		var n := ClassSprite3D.make(job, mood.sun, sprite_mode == "55soft")
		n.position = Vector3(float(order[job]) * Board.STEP, Board.TILE_TOP + 0.02, 0.05)
		add_child(n)
		if job == "psion":
			hero = n
		if _pose != "": # ถ่ายรูปท่าทาง
			n.set_state(dirs[job], _pose == "walk")
			if _pose == "strike":
				n.strike()

# ================================================================ ตัวช่วย
func _take_shot(path: String) -> void:
	for i in 60:
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for i in 30:
		await get_tree().process_frame
	print("ms/frame: ", (Time.get_ticks_usec() - t0) / 30000.0)
	var err := get_viewport().get_texture().get_image().save_png(path)
	print("desert_lab shot: ", path, " err=", err)
	get_tree().quit()
