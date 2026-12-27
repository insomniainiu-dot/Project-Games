class_name MapView3D
extends Node3D
## ฉาก 3D รุ่นแรกของแผนที่ 1/2 เก็บไว้เทียบ (DECISIONS D-09) เปิดด้วย look = DIORAMA_3D ใน station_map / space_map
## ฟังก์ชันชุดเดียวกับ View2DMap:
##   build(board, layout)   layout = "village" (StationBoard) / "wilds" (SpaceBoard)
##   set_mark / clear_marks / set_owner_color / show_pointer / hide_pointer / pick(screen_pos, ids)
##   add_piece / place_piece / step_piece / warp_piece / add_enemy / add_merchant / move_merchant
##   zoom_step(dir) / overview / update_camera(delta, piece, look_tile)

# กล้องแบบ HD-2D diorama: ถอยไกล + เลนส์แคบ มองเฉียงลง ~40 องศา + tilt-shift ชัดเฉพาะแถบกลางจอ
const CAMERA_FOV := 28.0
const CAMERA_OFFSET := Vector3(0, 6.9, 8.3)
const CAMERA_FOLLOW := 3.2    # ความเร็วกล้องตาม (ต่ำ = หน่วงนุ่มกว่า)
const LOOK_AHEAD := 0.9       # กล้องนำหน้าไปทางที่ตัวละครเดินนิดนึง
const TILT_SHIFT_BAND := 0.11 # ช่วงชัด (สัดส่วนระยะกล้อง) แคบ = ขอบเบลอมาก
const TILT_SHIFT_BLUR := 0.16
const BIG_TYPES := ["start", "colony", "citadel"]
const PLATE_ENERGY := {"normal": 0.3, "goal": 1.6, "weapon": 1.1, "armor": 1.1, "colony": 1.4, "citadel": 1.4, "warp": 1.0}
## ค่าที่ต่างกันของแต่ละแผนที่
const LAYOUTS := {
	"village": {
		offsets = [Vector3(-0.2, 0, -0.15), Vector3(0.2, 0, -0.15), Vector3(-0.2, 0, 0.15), Vector3(0.2, 0, 0.15)],
		overview_focus = Vector3(0, 0, 7.7), overview_offset = Vector3(0, 33, 18),
		choose_zoom = 1.3, enemy_back = 0.2, pick_radius = 48.0,
	},
	"wilds": {
		offsets = [Vector3(-0.22, 0, 0.0), Vector3(0.22, 0, 0.0), Vector3(-0.22, 0, 0.28), Vector3(0.22, 0, 0.28)],
		overview_focus = Vector3(-2, 0, 5), overview_offset = Vector3(0, 135, 78),
		choose_zoom = 1.7, enemy_back = 0.62, pick_radius = 44.0,
	},
}

var overview := false

var _board: Node
var _layout: Dictionary
var _wilds := false
var _world: ForestWorld
var _camera: Camera3D
var _dof: CameraAttributesPractical
var _focus := Vector3.INF
var _zoom := 1.0
var _time := 0.0
var _pointer: Node3D
var _enemies: Array[Sprite3D] = []
var _lights: Array[StandardMaterial3D] = []
var _frames: Array[MeshInstance3D] = []
var _owner_rings: Dictionary = {}    # id โคโลนี -> MeshInstance3D วงแหวนสีเจ้าของ


func build(board: Node, layout: String) -> void:
	_board = board
	_layout = LAYOUTS[layout]
	_wilds = layout == "wilds"
	_build_tiles()
	_world = ForestWorld.new()
	add_child(_world)
	_world.build(board, layout)
	_camera = Camera3D.new()
	_camera.fov = CAMERA_FOV
	_camera.far = 400.0
	_dof = CameraAttributesPractical.new()
	_dof.dof_blur_far_enabled = true
	_dof.dof_blur_near_enabled = true
	_camera.attributes = _dof
	add_child(_camera)
	_camera.current = true
	_pointer = Node3D.new()
	add_child(_pointer)
	var cone := _cone(0.25, 0.45, 3.0)
	_pointer.add_child(cone)
	var t := cone.create_tween().set_loops() # ลอยเด้ง
	t.tween_property(cone, "position:y", 0.2, 0.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(cone, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	_pointer.visible = false


func _process(delta: float) -> void:
	_time += delta
	for s in _enemies:
		s.frame = int(_time * 4.0) % s.hframes


# ================================================================ ช่อง
func _build_tiles() -> void:
	var base_mat := ForestWorld.stone_tile_mat()
	var colors: Dictionary = _board.TYPE_COLORS
	var plate_mats := {}
	for id in _board.positions.size():
		var p: Vector3 = _board.world_pos(id)
		var type: String = _board.types[id]
		var top: float = _board.TILE_TOP
		var size: float = SpaceBoard.NODE_SIZE if _wilds and type in BIG_TYPES else _board.TILE_SIZE
		add_child(MeshFactory.box(Vector3(size, top, size), p - Vector3(0, top / 2.0, 0), base_mat))
		if not plate_mats.has(type):
			var energy: float = 1.0 if _wilds and type == "start" else PLATE_ENERGY.get(type, 0.8)
			plate_mats[type] = StationTextures.tile_mat(type, colors[type], energy)
		var plate := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * size * 0.88
		plate.mesh = plane
		plate.material_override = plate_mats[type]
		plate.position = p + Vector3(0, 0.006, 0)
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plate)
		var frame_mat := StandardMaterial3D.new()
		frame_mat.emission_enabled = true
		var frame := MeshFactory.box(Vector3(size + 0.16, 0.06, size + 0.16), p - Vector3(0, 0.06, 0), frame_mat)
		frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frame.visible = false
		add_child(frame)
		_frames.append(frame)
		_lights.append(frame_mat)
		_build_prop(type, p, colors)


func _build_prop(type: String, p: Vector3, colors: Dictionary) -> void:
	match type:
		"chest":
			add_child(MeshFactory.box(Vector3(0.42, 0.24, 0.28), p + Vector3(0, 0.14, -0.22), _flat(Color(0.55, 0.32, 0.15))))
			add_child(MeshFactory.box(Vector3(0.44, 0.06, 0.3), p + Vector3(0, 0.2, -0.22), MeshFactory.glow_mat(Color(1.0, 0.8, 0.3), 1.5)))
		"weapon": # ลังอาวุธเปิดฝา
			add_child(MeshFactory.box(Vector3(0.5, 0.16, 0.22), p + Vector3(0, 0.09, -0.27), _flat(Color(0.35, 0.38, 0.3))))
			add_child(MeshFactory.box(Vector3(0.42, 0.04, 0.06), p + Vector3(0, 0.19, -0.27), MeshFactory.glow_mat(colors.weapon, 2.0)))
		"armor": # หุ่นแขวนชุด
			add_child(MeshFactory.box(Vector3(0.05, 0.4, 0.05), p + Vector3(0, 0.2, -0.3), _flat(Color(0.5, 0.52, 0.6))))
			add_child(MeshFactory.box(Vector3(0.3, 0.22, 0.1), p + Vector3(0, 0.36, -0.3), MeshFactory.glow_mat(colors.armor, 1.2)))
		"warp":
			var ring := _torus(0.3, 0.38, colors.warp, 3.0)
			ring.position = p + Vector3(0, 0.08, 0)
			add_child(ring)
			var pulse := ring.create_tween().set_loops()
			pulse.tween_property(ring, "scale", Vector3(1.15, 1.0, 1.15), 0.6).set_trans(Tween.TRANS_SINE)
			pulse.tween_property(ring, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_SINE)


func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m


func _torus(inner: float, outer: float, color: Color, energy: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	mi.mesh = t
	mi.material_override = MeshFactory.glow_mat(color, energy)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## ไฮไลต์ = กรอบเรืองแสงรอบช่อง (หน้าช่องยังเห็นไอคอนเดิม)
func set_mark(id: int, mark: int) -> void:
	_frames[id].visible = mark != StationBoard.Mark.NONE
	match mark:
		StationBoard.Mark.PATH: _light_frame(id, Color(0.6, 0.75, 1.0), 1.6)
		StationBoard.Mark.DEST: _light_frame(id, Color.WHITE, 3.0)
		StationBoard.Mark.SELECTED: _light_frame(id, Color(1.0, 0.85, 0.25), 5.0)


func _light_frame(id: int, color: Color, energy: float) -> void:
	_lights[id].albedo_color = color
	_lights[id].emission = color
	_lights[id].emission_energy_multiplier = energy


func clear_marks() -> void:
	for f in _frames:
		f.visible = false


## วงแหวนสีเจ้าของรอบช่องโคโลนี
func set_owner_color(id: int, color: Color) -> void:
	if not _owner_rings.has(id):
		var ring := _torus(SpaceBoard.NODE_SIZE * 0.72, SpaceBoard.NODE_SIZE * 0.84, Color.WHITE, 2.5)
		ring.position = _board.world_pos(id) + Vector3(0, 0.02, 0)
		add_child(ring)
		_owner_rings[id] = ring
	var m: StandardMaterial3D = _owner_rings[id].material_override
	m.albedo_color = color
	m.emission = color


func show_pointer(id: int) -> void:
	_pointer.position = _board.world_pos(id) + Vector3(0, 1.5, 0)
	_pointer.visible = true


func hide_pointer() -> void:
	_pointer.visible = false


## index ใน ids ของช่องที่อยู่ใกล้ตำแหน่งเมาส์ที่สุด หรือ -1
func pick(screen_pos: Vector2, ids: Array[int]) -> int:
	var best := -1
	var best_d: float = _layout.pick_radius
	for i in ids.size():
		var wp: Vector3 = _board.world_pos(ids[i])
		if _camera.is_position_behind(wp):
			continue
		var d := _camera.unproject_position(wp).distance_to(screen_pos)
		if d < best_d:
			best_d = d
			best = i
	return best


# ================================================================ ตัวละคร / ศัตรู / พ่อค้า
func add_piece(index: int, color: Color, tile: int) -> Witch:
	var piece := Witch.new()
	add_child(piece)
	piece.use_hd2d_walk()
	piece.set_tint(color)
	place_piece(piece, index, tile)
	return piece


func place_piece(piece: Node, index: int, tile: int) -> void:
	piece.position = _board.world_pos(tile) + _layout.offsets[index]


func step_piece(piece: Node, index: int, tile: int, duration: float) -> void:
	await piece.step_to(_board.world_pos(tile) + _layout.offsets[index], duration)


func warp_piece(piece: Node, index: int, tile: int) -> void:
	var shrink := piece.create_tween()
	shrink.tween_property(piece, "scale", Vector3(0.05, 1.6, 0.05), 0.3)
	await shrink.finished
	place_piece(piece, index, tile)
	var grow := piece.create_tween()
	grow.tween_property(piece, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await grow.finished


## สไปรต์มอนสเตอร์ยืนที่จุด feet
static func _monster(monster: String, feet: Vector3) -> Sprite3D:
	var m: Dictionary = GameData.MONSTERS[monster]
	var s := Sprite3D.new()
	s.texture = load(m.sprite)
	s.hframes = m.frames
	s.vframes = 2
	var height := 1.1 * float(m.scale)
	s.pixel_size = height / (s.texture.get_height() / 2.0)
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.modulate = m.tint
	s.position = feet + Vector3(0, height / 2.0, 0)
	return s


## กรวยเรืองแสงชี้ลง
static func _cone(radius: float, height: float, energy: float) -> MeshInstance3D:
	var cone := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = 0.0
	mesh.height = height
	cone.mesh = mesh
	cone.material_override = MeshFactory.glow_mat(Color(1.0, 0.85, 0.3), energy)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cone


func add_enemy(tile: int, monster: String) -> Sprite3D:
	var s := _monster(monster, _board.world_pos(tile) - Vector3(0, 0, _layout.enemy_back))
	add_child(s)
	_enemies.append(s)
	return s


func add_merchant(color: Color, title: String, tile: int) -> Node3D:
	var cart := ForestWorld.make_merchant_cart(color, title)
	add_child(cart)
	cart.position = _cart_pos(tile)
	return cart


func move_merchant(cart: Node, route: Array) -> Tween:
	var tw := cart.create_tween()
	for i in range(1, route.size()):
		var dir: Vector3 = _board.world_pos(route[i]) - _board.world_pos(route[i - 1])
		tw.tween_property(cart, "rotation:y", atan2(-dir.z, dir.x), 0.08)
		tw.tween_property(cart, "position", _cart_pos(route[i]), 0.16)
	return tw


func _cart_pos(tile: int) -> Vector3:
	return _board.world_pos(tile) + Vector3(0, -_board.TILE_TOP, -0.9) # จอดบนพื้นหลังช่อง ไม่บังตัวผู้เล่น


# ================================================================ กล้อง
func zoom_step(dir: int) -> void:
	_zoom = clampf(_zoom * (0.9 if dir > 0 else 1.1), 0.45, 2.5)


func update_camera(delta: float, piece: Node, look_tile := -1) -> void:
	var target: Vector3 = piece.position
	var offset := CAMERA_OFFSET * _zoom
	if _focus == Vector3.INF: # เฟรมแรก: ไปถึงทันที
		_focus = target
		_camera.position = _focus + offset
	if overview:
		target = _layout.overview_focus
		offset = _layout.overview_offset
	elif look_tile >= 0:
		target = (target + _board.world_pos(look_tile)) / 2.0
		offset *= _layout.choose_zoom # ถอยกล้องให้เห็นตัวเลือกรอบ ๆ
	elif piece.walking:
		target += Witch.facing_vector(piece.facing) * LOOK_AHEAD
	target.y += 0.45 # โฟกัสที่ลำตัว ไม่ใช่เท้า
	_world.set_overview(overview) # มุมสูงมาก: ลดหมอกไม่ให้มองไม่เห็นกระดาน
	var k := 1.0 - exp(-delta * CAMERA_FOLLOW)
	_focus = _focus.lerp(target, k)
	_camera.position = _camera.position.lerp(_focus + offset, k)
	_camera.look_at(_focus)
	# Tilt-shift: ชัดแค่แถบรอบจุดโฟกัส ใกล้/ไกลกว่านั้นเบลอแบบโมเดลจำลอง
	var dist := _camera.position.distance_to(_focus)
	var band := dist * (0.3 if overview else TILT_SHIFT_BAND)
	_dof.dof_blur_far_distance = dist + band
	_dof.dof_blur_far_transition = band * 2.5
	_dof.dof_blur_near_distance = maxf(0.1, dist - band)
	_dof.dof_blur_near_transition = band * 1.5
	_dof.dof_blur_amount = 0.03 if overview else TILT_SHIFT_BLUR
