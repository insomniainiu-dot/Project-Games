class_name BoardView3D
extends Node3D
## ฉาก 3D รุ่นแรกของกระดานหลัก เก็บไว้เทียบ (DECISIONS D-09) เปิดด้วย look = DIORAMA_3D ใน main.tscn
## ฟังก์ชันชุดเดียวกับ View2DBoard

var _lighting: SceneLighting
var _guards: Dictionary = {} # Vector2i -> Sprite3D
var _markers: Array[Node3D] = []
var _time := 0.0


func build(board: Board, rng: RandomNumberGenerator) -> void:
	_lighting = SceneLighting.new()
	add_child(_lighting)
	_lighting.build()
	for cell: Vector2i in board.tile_types:
		# ผสมกับสีหินเดิม ให้สีช่องนุ่มลงแต่ยังแยกชนิดออก
		var tint := rng.randf_range(0.92, 1.04)
		var color: Color = Color(0.9, 0.86, 0.8).lerp(GameData.TILE_TYPES[board.type_of(cell)].color, 0.6) * tint
		color.a = 1.0
		add_child(MeshFactory.box(Vector3(Board.TILE_SIZE, Board.TILE_TOP, Board.TILE_SIZE),
			Board.tile_pos(cell) - Vector3(0, Board.TILE_TOP / 2.0, 0), MeshFactory.mat("stone", color)))
	var scenery := Scenery.new()
	add_child(scenery)
	scenery.build(board, rng)
	for cell: Vector2i in GameData.TOWNS:
		_guards[cell] = make_monster(GameData.TOWNS[cell].guard, Board.tile_pos(cell) + Vector3(0, 0, -0.15))
		add_child(_guards[cell])


func make_piece() -> Witch:
	var piece := Witch.new()
	add_child(piece)
	_lighting.follow(piece)
	return piece


func _process(delta: float) -> void:
	_time += delta
	for g: Sprite3D in _guards.values():
		g.frame = int(_time * 4.0) % g.hframes


func remove_guard(cell: Vector2i) -> void:
	if _guards.has(cell):
		_guards[cell].queue_free()
		_guards.erase(cell)


func show_choices(cells: Array[Vector2i]) -> void:
	for c in cells:
		_markers.append(_make_marker(c))


func hide_choices() -> void:
	for m in _markers:
		m.queue_free()
	_markers.clear()


## สไปรต์มอนสเตอร์ยืนที่จุด feet (ใช้ใน MapView3D ด้วย)
static func make_monster(monster: String, feet: Vector3) -> Sprite3D:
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


## กรวยเรืองแสงชี้ลง ลอยเด้ง (ใช้ใน MapView3D ด้วย)
static func make_cone(radius: float, height: float, energy: float) -> MeshInstance3D:
	var cone := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = 0.0
	mesh.height = height
	cone.mesh = mesh
	cone.material_override = MeshFactory.glow_mat(Color(1.0, 0.85, 0.3), energy)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cone


static func bob(node: Node3D, height: float) -> void:
	var t := node.create_tween().set_loops() # ผูกกับ node จะหยุดเองเมื่อถูกลบ
	t.tween_property(node, "position:y", height, 0.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(node, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_SINE)


## ลูกศรเรืองแสงลอยอยู่เหนือช่องที่เลือกได้
func _make_marker(cell: Vector2i) -> Node3D:
	var marker := Node3D.new()
	marker.position = Board.tile_pos(cell) + Vector3(0, 0.55, 0)
	add_child(marker)
	var cone := make_cone(0.2, 0.35, 2.5)
	marker.add_child(cone)
	bob(cone, 0.15)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.36
	torus.outer_radius = 0.44
	ring.mesh = torus
	ring.material_override = MeshFactory.glow_mat(Color(1.0, 0.85, 0.3), 1.5)
	ring.position = Vector3(0, -0.52, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(ring)
	return marker
