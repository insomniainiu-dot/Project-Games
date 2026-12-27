extends ShipKit
## ฉากทดลอง: โถงกลางในยานแม่ แบบ HD-2D (ไม่เกี่ยวกับฉากเกมจริง ใช้ตัวละครชุด v5)
##   เปิดดู:       Godot --path . res://tools/ship_lab.tscn
##   ถ่ายรูปแล้วปิด: Godot --path . res://tools/ship_lab.tscn -- shot=<ไฟล์.png> mood=amber|azure|crimson
##
## ปุ่ม: WASD / ลูกศร = เดิน   Shift = วิ่ง   Space = โจมตี   1 / 2 / 3 = เปลี่ยนโทน
## ภาพทั้งหมดอยู่ใน art/ship/ (วาดด้วย scripts/tools/gen_ship_art.gd)

const CAMERA_OFFSET := Vector3(0, 5.1, 14.0)
const LOOK_HEIGHT := 1.85
const FOV := 28.0
const V5_DIR := "res://art/pixellab_src/class_poses_v5/"


static var mood_name := "amber"

var camera: Camera3D
var hero: V5Sprite
var _orb: Node3D


func _ready() -> void:
	var shot := ""
	var cam_x := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			shot = a.substr(5)
		elif a.begins_with("mood=") and SHIP_MOODS.has(a.substr(5)):
			mood_name = a.substr(5)
		elif a.begins_with("x="):
			cam_x = a.substr(2).to_float()
	setup_ship(mood_name)
	_build_environment()
	_build_camera()
	_build_floor()
	_build_board_path()
	_build_gate()
	_build_hall()
	_build_sides()
	_build_council()
	_build_engineering()
	_build_overhead()
	_build_dust()
	_build_characters()
	_build_post_fx()
	if shot != "":
		hero.position.x += cam_x
		camera.position.x += cam_x
		_take_shot(shot)


func _process(delta: float) -> void:
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if v == Vector2.ZERO:
		v = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var run := Input.is_key_pressed(KEY_SHIFT)
	if v != Vector2.ZERO:
		hero.position += Vector3(v.x, 0, v.y) * (4.4 if run else 2.4) * delta
		hero.position.x = clampf(hero.position.x, -8.5, 8.5)
		hero.position.z = clampf(hero.position.z, -2.9, 3.0)
		hero.face(v)
	hero.move("run" if run else "walk", v != Vector2.ZERO)
	if Input.is_action_just_pressed("ui_accept"):
		hero.play("attack")
	flicker()
	var now := Time.get_ticks_msec() * 0.001
	_orb.position.y = float(_orb.get_meta("y")) + roundf(sin(now * 1.1) * 3.0) * PX
	var goal := Vector3(hero.position.x * 0.8, 0, hero.position.z * 0.5) + CAMERA_OFFSET
	camera.position = camera.position.lerp(goal, 1.0 - exp(-delta * 4.0))


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var i := k.keycode - KEY_1
	if i >= 0 and i < SHIP_MOODS.size():
		mood_name = SHIP_MOODS.keys()[i]
		get_tree().reload_current_scene()


# ================================================================ กล้อง
func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = FOV
	camera.far = 200.0
	var focus := (CAMERA_OFFSET - Vector3(0, LOOK_HEIGHT, 0)).length()
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = focus + 5.0
	attrs.dof_blur_far_transition = 16.0
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_distance = focus - 3.0
	attrs.dof_blur_near_transition = 2.6
	attrs.dof_blur_amount = 0.11
	camera.attributes = attrs
	add_child(camera)
	camera.look_at_from_position(CAMERA_OFFSET, Vector3(0, LOOK_HEIGHT, 0))
	camera.current = true


# ================================================================ พื้นโถง: แผ่นโลหะ + ลายวงแหวนสลัก + ตะแกรง
func _build_floor() -> void:
	_hull(Vector3(30, 0.5, 22), Vector3(0, -0.25, 3.0), DECK, 0.55)
	var ring := MeshFactory.cylinder(4.7, 0.04, Vector3(0, 0.0, -0.6), null)
	(ring.mesh as CylinderMesh).radial_segments = 64
	var m := ShaderMaterial.new()
	m.shader = _shader(RING_SHADER)
	m.set_shader_parameter("base", Color(0.3, 0.265, 0.23) * (mood.hull as Color))
	m.set_shader_parameter("texel", PX)
	ring.material_override = m
	add_child(ring)
	for p: Vector3 in [Vector3(-6.4, 0.0, 1.55), Vector3(6.4, 0.0, 1.55), Vector3(-3.0, 0.0, 3.3), Vector3(4.2, 0.0, 3.3)]: # ตะแกรงมีไฟใต้พื้น
		_hull(Vector3(64 * PX, 0.05, 32 * PX), p, GRATE, 0.5)
		_light(p + Vector3(0, 0.25, 0), Color(1.0, 0.45, 0.16), 0.55, 1.5)


## ทางเดินกระดาน: ช่องเดียวกับในเกม แต่ฝังในพื้นยาน
func _build_board_path() -> void:
	var types := GameData.TILE_TYPES.keys()
	for x in range(-10, 11):
		var pos := Vector3(x * Board.STEP, 0.03, 0.0)
		var slab := _hull(Vector3(1.0, 0.14, 1.0), pos, MONO, 0.45)
		(slab.material_override as ShaderMaterial).set_shader_parameter("shift", Vector2(_rng.randi_range(0, 60), _rng.randi_range(0, 120)))
		var col: Color = GameData.TILE_TYPES[types[((x + 10) * 3) % types.size()]].color
		col = col.lerp(mood.sand_light, 0.35)
		for q: Array in [[0.46, 0.074, _dark_metal], [0.31, 0.078, MeshFactory.glow_mat(col * 0.5, 0.55)]]:
			var d := _box(Vector3(q[0], 0.012, q[0]), Vector3(0, q[1], 0), q[2], slab)
			d.rotation_degrees.y = 45
			_no_shadow(d)
	for z: float in [-0.66, 0.66]: # ไฟเส้นขอบทางเดิน
		_strip(Vector3(22.6, 0.02, 0.03), Vector3(0, 0.02, z), 0.5)


# ================================================================ ปีกซ้ายขวา: ค้ำยันเอียง ชั้นลอย ท่อ ธง
func _build_sides() -> void:
	_hull(Vector3(30, 0.6, 24), Vector3(0, 9.2, 5.0), MONO) # เพดาน กันแดดรั่ว
	for s: float in [-1.0, 1.0]:
		_hull(Vector3(0.6, 10, 24), Vector3(s * 11.6, 4.5, 5.0), PANEL)
		_hull(Vector3(5.6, 1.25, 0.3), Vector3(s * 8.5, 1.45, WALL_Z + 0.2), CONDUIT)
		_hull(Vector3(5.8, 0.7, 0.24), Vector3(s * 8.5, 0.35, WALL_Z + 0.2), RIB)
		# ชั้นลอย
		_hull(Vector3(5.7, 0.3, 1.7), Vector3(s * 8.55, 2.5, WALL_Z + 0.95), DECK)
		_hull(Vector3(5.75, 18 * PX, 0.14), Vector3(s * 8.55, 2.42, WALL_Z + 1.84), TRIM)
		_strip(Vector3(5.5, 0.025, 0.03), Vector3(s * 8.55, 2.14, WALL_Z + 1.8), 1.3)
		for i in 3:
			_ship_prop("rail", Vector3(s * (6.85 + i * 80 * PX), 2.65, WALL_Z + 1.72))
		_hull(Vector3(4.6, 1.5, 0.3), Vector3(s * 8.9, 3.9, WALL_Z + 0.1), GREEBLE)
		_light(Vector3(s * 7.4, 1.5, WALL_Z + 1.3), Color(1.0, 0.6, 0.3), 1.1, 2.6)
		_light(Vector3(s * 8.4, 3.6, WALL_Z + 1.2), Color(1.0, 0.66, 0.36), 1.3, 3.0)
		# ค้ำยันยักษ์เอียงเข้าหาช่องประตู
		var b := _hull(Vector3(0.95, 11, 1.3), Vector3(s * 5.15, 4.2, WALL_Z + 0.75), MONO)
		b.rotation_degrees.z = s * 11.0
		var e := _hull(Vector3(0.3, 11, 1.42), Vector3(s * 5.72, 4.2, WALL_Z + 0.75), RIB)
		e.rotation_degrees.z = s * 11.0
		var l := _strip(Vector3(0.035, 3.2, 0.02), Vector3(s * 5.05, 2.6, WALL_Z + 1.42), 1.8)
		l.rotation_degrees.z = s * 11.0
		_banner_on_wall(Vector3(s * 7.2, 4.95, WALL_Z + 0.55))
	for q: Array in [[-7.7, -4.2], [7.95, -4.1]]:
		_ship_prop("pipes", Vector3(q[0], 0.0, q[1]))


# ================================================================ ซ้าย: ห้องสภา วงแหวนยกพื้น กับลูกกลมลอย (แสงเย็น)
func _build_council() -> void:
	var c := Vector3(-5.6, 0.0, -2.75)
	for i in 3:
		var disc := MeshFactory.cylinder(1.75 - i * 0.35, 0.1, c + Vector3(0, 0.05 + i * 0.1, 0), null)
		(disc.mesh as CylinderMesh).radial_segments = 40
		var m := ShaderMaterial.new()
		m.shader = _shader(RING_SHADER)
		m.set_shader_parameter("base", Color(0.42, 0.4, 0.38) * (mood.hull as Color))
		m.set_shader_parameter("texel", PX)
		m.set_shader_parameter("gap", 0.2)
		disc.material_override = m
		add_child(disc)
	_ship_prop("bench", c + Vector3(0, 0.3, 0.25))
	_orb = _make_orb(c + Vector3(0, 2.05, 0))
	var cold := Color(0.45, 0.78, 1.0)
	_light(c + Vector3(0, 1.7, 0.9), cold, 3.0, 4.2)
	_beam(c + Vector3(0, 0.3, -0.1), 5.6, 0.75, 1.9, cold, 0.3)
	_ship_prop("console", Vector3(-3.45, 0.0, -3.5))
	_light(Vector3(-3.45, 0.9, -3.0), cold, 0.8, 1.6)
	_ship_prop("suits", Vector3(-8.7, 0.0, -2.6))
	_light(Vector3(-8.6, 1.4, -2.0), Color(1.0, 0.8, 0.55), 0.9, 2.0)
	_ship_prop("canisters", Vector3(-7.55, 0.0, -1.55))


# ================================================================ ขวา: ห้องเครื่อง ถังอำพันกับเครื่องปั่นไฟ (แสงร้อน)
func _build_engineering() -> void:
	var c := Vector3(5.1, 0.0, -3.3)
	_hull(Vector3(2.3, 0.24, 1.5), c + Vector3(0.05, 0.08, 0), MONO)
	_hull(Vector3(2.35, 0.1, 1.56), c + Vector3(0.05, 0.16, 0), TRIM)
	_ship_prop("tank", c + Vector3(-0.1, 0.22, 0.2))
	var amber := Color(1.0, 0.52, 0.16)
	var l := _light(c + Vector3(-0.1, 0.9, 1.3), amber, 2.4, 4.0)
	l.set_meta("e", l.light_energy)
	_flames.append(l)
	_ship_prop("generator", Vector3(7.0, 0.0, -2.5))
	_light(Vector3(7.0, 0.5, -1.9), amber, 0.9, 2.0)
	_ship_prop("console", Vector3(3.3, 0.0, -3.6), -1.0)
	_light(Vector3(3.3, 0.9, -3.1), Color(0.45, 0.78, 1.0), 0.7, 1.6)
	_ship_prop("crates", Vector3(9.3, 0.0, -1.5))
	_ship_prop("canisters", Vector3(8.0, 0.0, -1.1), -1.0)
	_ship_prop("crates", Vector3(-10.0, 0.0, 1.9), -1.0)
	_ship_prop("canisters", Vector3(10.2, 0.0, 1.8))
	# ท่อโค้งจากถังไปเครื่องปั่นไฟ
	_cable(c + Vector3(0.6, 0.45, 0.35), Vector3(6.2, 0.3, -2.3), 0.22, 0.09)


# ================================================================ เหนือหัว: คานเอียง สายไฟห้อย ลำแสงจากช่องเพดาน
func _build_overhead() -> void:
	for s: float in [-1.0, 1.0]:
		var b := _hull(Vector3(7.0, 0.8, 0.9), Vector3(s * 7.4, 5.55, -2.6), MONO)
		b.rotation_degrees.z = s * -16.0
		var t := _hull(Vector3(7.0, 18 * PX, 0.96), Vector3(s * 7.32, 5.1, -2.6), TRIM)
		t.rotation_degrees.z = s * -16.0
	_cable(Vector3(-9.5, 5.3, -3.4), Vector3(-3.2, 5.6, -3.4), 0.75, 0.05)
	_cable(Vector3(-8.8, 5.4, -3.2), Vector3(-1.6, 5.7, -3.2), 0.4, 0.035)
	_cable(Vector3(2.4, 5.7, -3.3), Vector3(9.4, 5.2, -3.3), 0.85, 0.05)
	_cable(Vector3(3.6, 5.6, -3.1), Vector3(9.0, 5.4, -3.1), 0.45, 0.035)
	_beam(Vector3(8.3, 0.0, -1.2), 6.0, 0.35, 1.0, mood.sun, 0.14, -9.0)
	_beam(Vector3(-8.2, 0.0, -0.9), 6.0, 0.35, 1.0, mood.sun, 0.12, 9.0)


# ================================================================ ตัวละคร v5
func _build_characters() -> void:
	for q: Array in [["psion", "SE", "idle", -4.75, -0.95], ["marksman", "SE", "idle", -2.1, 0.05], ["vanguard", "S", "idle", 0.0, 0.05], ["infiltrator", "SW", "idle", 2.15, 0.05], ["engineer", "NE", "idle", 4.2, -1.35]]:
		var n := V5Sprite.new()
		n.setup(q[0], mood.sun)
		n.dir = V5Sprite.DIRS.find(q[1])
		n.anim = q[2]
		n.position = Vector3(q[3], 0.11 if absf(q[4]) < 0.5 else 0.03, q[4])
		add_child(n)
		_foot_shadow(n)
		if q[0] == "vanguard":
			hero = n


func _take_shot(path: String) -> void:
	for i in 60:
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for i in 30:
		await get_tree().process_frame
	print("ms/frame: ", (Time.get_ticks_usec() - t0) / 30000.0)
	print("ship_lab shot: ", path, " err=", get_viewport().get_texture().get_image().save_png(path))
	get_tree().quit()


# ================================================================ ตัวละครชุด v5 (8 ทิศ) อ่านชีตตรงจากไฟล์ ยังไม่ใช่ชุดในเกม
class V5Sprite extends MeshInstance3D:
	const DIRS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
	const ANIMS := {"idle": [0, 8, 7.0], "walk": [8, 12, 14.0], "run": [20, 12, 17.0], "attack": [32, 14, 14.0]} # เฟรมแรก จำนวน เฟรม/วินาที
	var dir := 0
	var anim := "idle"
	var _t := 0.0
	var _mat := ShaderMaterial.new()

	func setup(job: String, rim: Color) -> void:
		var q := QuadMesh.new()
		q.size = Vector2(96, 80) * PX
		q.center_offset = Vector3(0, (40.0 - 16.0) * PX, 0)
		mesh = q
		_mat.shader = DesertKit._shader(ClassSprite3D.SHADER)
		var img := Image.load_from_file(ProjectSettings.globalize_path(V5_DIR + job + "_8dir_sheet.png"))
		_mat.set_shader_parameter("tex", ImageTexture.create_from_image(img))
		_mat.set_shader_parameter("rim_color", rim)
		_mat.set_shader_parameter("rim", 0.7)
		_mat.set_shader_parameter("grid", Vector2(36, 16))
		_mat.set_shader_parameter("frame_px", Vector2(96, 80))
		material_override = _mat
		_t = float(hash(job) % 100) * 0.01

	func face(v: Vector2) -> void: # x = ขวา, y = เข้าหากล้อง
		dir = posmod(roundi(atan2(v.x, v.y) / (PI / 4.0)), 8)

	func move(how: String, moving: bool) -> void:
		if anim != "attack":
			play(how if moving else "idle")

	func play(n: String) -> void:
		if anim != n:
			anim = n
			_t = 0.0

	func _process(delta: float) -> void:
		_t += delta
		var a: Array = ANIMS[anim]
		if anim == "attack" and _t * float(a[2]) >= float(a[1]):
			play("idle")
			a = ANIMS[anim]
		var f := dir * 72 + int(a[0]) + int(_t * float(a[2])) % int(a[1])
		@warning_ignore("integer_division")
		_mat.set_shader_parameter("cell", Vector2(f % 36, f / 36))


