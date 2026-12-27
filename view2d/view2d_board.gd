class_name View2DBoard
extends View2DScene
## ภาพ 2D ของกระดานหลัก (Board): ช่อง ปราสาท บ้าน ต้นไม้ ผู้คุมเมือง ลูกศรเลือกทาง
## ฟังก์ชันชุดเดียวกับ BoardView3D:
##   view.build(board, rng); var piece := view.make_piece()
##   view.remove_guard(cell) / view.show_choices(cells) / view.hide_choices()

const PITCH := 58.0 # ระยะห่างช่อง (พิกเซล)

var _guards: Dictionary = {} # Vector2i -> Node2D
var _markers: Array[Node2D] = []
var _piece: View2DPiece


func build(board: Board, rng: RandomNumberGenerator) -> void:
	var area := Rect2(grid_pos(Vector2(-14, -12)), grid_pos(Vector2(31, 21)) - grid_pos(Vector2(-14, -12)))
	add_grass(area, Color(0.82, 0.92, 0.82), rng)
	for cell: Vector2i in board.tile_types:
		var p := cell_pos(cell)
		add_dirt(p, p, 32.0)
		for d in board.neighbors(cell):
			if d == Board.RIGHT or d == Board.DOWN:
				add_dirt(p, cell_pos(cell + d), 22.0)
		var type := board.type_of(cell)
		add_tile(p, View2DArt.tile(type, View2DArt.TILE_COLORS[type]))
	_build_scenery(board, rng)
	for cell in GameData.stage_towns(board.stage):
		var town: Dictionary = GameData.TOWNS[cell]
		_guards[cell] = add_monster(town.guard, cell_pos(cell) + Vector2(0, -24))
		add_label(town.name, cell_pos(cell) + Vector2(0, 44), Color("ffe2a8"))


func make_piece() -> View2DPiece:
	_piece = View2DPiece.new()
	objects.add_child(_piece)
	return _piece


func _process(delta: float) -> void:
	super(delta)
	if _piece != null:
		move_camera(_piece.position + Vector2(0, -20), PIXEL_SCALE, delta)


func remove_guard(cell: Vector2i) -> void:
	if _guards.has(cell):
		_guards[cell].queue_free()
		_guards.erase(cell)


func show_choices(cells: Array[Vector2i]) -> void:
	for c in cells:
		var marker := add_arrow(cell_pos(c) + Vector2(0, -22), 22.0)
		var frame := Sprite2D.new()
		frame.texture = View2DArt.frame()
		frame.modulate = Color("ffd95a")
		frame.position = Vector2(0, 22 + View2DArt.LIP / 2.0)
		frame.set_meta("flat", true)
		marker.add_child(frame)
		_markers.append(marker)


func hide_choices() -> void:
	for m in _markers:
		m.queue_free()
	_markers.clear()


static func cell_pos(cell: Vector2i) -> Vector2:
	return grid_pos(Vector2(cell))


static func grid_pos(g: Vector2) -> Vector2:
	return (g * PITCH).round()


# ================================================================ ของตกแต่ง
func _build_scenery(board: Board, rng: RandomNumberGenerator) -> void:
	var blocked: Array[Vector2] = [] # พิกัดกริดที่มีของแล้ว
	var castle := Sprite2D.new()
	castle.texture = load("res://castle_sheet.png")
	castle.hframes = 4
	castle.offset.y = -castle.texture.get_height() / 2.0
	castle.position = cell_pos(Board.CASTLE_TILE) + Vector2(0, -20)
	objects.add_child(castle)
	for side in [-1, 1]:
		add_glow(castle.position + Vector2(side * 20, -24), Color(1.0, 0.6, 0.3, 0.4), 64.0)
	for x in [-1.0, 0.0, 1.0]:
		for y in [-0.5, -1.5, -2.5]:
			blocked.append(Vector2(Board.CASTLE_TILE) + Vector2(x, y))

	# บ้านสองข้างทางขึ้นปราสาท + บ้านที่เมือง
	for spec in [[Vector2(4.2, -0.85), 0], [Vector2(13.6, -0.85), 0], [Vector2(-1.8, 4.2), 1], [Vector2(18.8, 4.2), 3]]:
		var p := grid_pos(spec[0])
		add_prop("house", p, spec[1])
		add_glow(p + Vector2(0, -24), Color(1.0, 0.7, 0.35, 0.3), 100.0)
		for dx in [-0.6, 0.0, 0.6]:
			blocked.append(spec[0] + Vector2(dx, 0))
			blocked.append(spec[0] + Vector2(dx, -0.9))
	add_label("WEAPONS & ARMOR", grid_pos(Vector2(4.2, -0.85)) + Vector2(0, -86), Color("ffd98a"))
	add_prop("anvil", grid_pos(Vector2(5.2, -0.75)))
	blocked.append(Vector2(5.2, -0.75))
	add_prop("well", grid_pos(Vector2(3.0, 2.8)))
	blocked.append(Vector2(3.0, 2.7))
	add_prop("tree", grid_pos(Vector2(9.0, 3.2)))
	blocked.append(Vector2(9.0, 3.0))
	for g in [Vector2(14.6, 7.5), Vector2(14.3, 7.65)]:
		add_prop("barrel", grid_pos(g))
		blocked.append(g)
	for g in [Vector2(8.35, -0.6), Vector2(9.65, -0.6), Vector2(-0.65, -0.5), Vector2(17.65, -0.5), Vector2(-0.65, 10.7),
			Vector2(17.65, 10.7), Vector2(5.4, 4.4), Vector2(12.6, 4.4), Vector2(5.4, 5.7), Vector2(12.6, 5.7)]:
		add_lantern(grid_pos(g))
		blocked.append(g)

	# พุ่มไม้ หญ้า หิน ใกล้กระดาน / ป่าล้อมรอบด้านนอก
	for i in 1600:
		var g := Vector2(rng.randf_range(-13.0, 30.0), rng.randf_range(-9.0, 19.0))
		var outside := not Rect2(-2.6, -4.8, 22.2, 16.6).has_point(g)
		var gap := 0.75 if outside else 0.55
		if board.near_tile(g, 0.9) or (outside and (board.near_tile(g + Vector2(0, -0.9), 0.9) or board.near_tile(g + Vector2(0, -1.8), 0.9))) or _near_any(g, blocked, gap):
			continue
		if outside:
			add_prop("pine" if rng.randf() < 0.3 else "tree", grid_pos(g), rng.randi() % 2 if i % 3 == 0 else 0)
		else:
			var kinds: Array = [["bush", 6], ["tuft", 3], ["tuft", 3], ["rock", 3]]
			var kind: Array = kinds[rng.randi() % kinds.size()]
			add_prop(kind[0], grid_pos(g), rng.randi() % int(kind[1]))
		blocked.append(g)


func _near_any(g: Vector2, points: Array[Vector2], dist: float) -> bool:
	for p in points:
		if g.distance_to(p) < dist:
			return true
	return false
