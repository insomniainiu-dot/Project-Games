class_name BoardWalker
extends Node
## เดินตัวละครบนกระดานตามจำนวนก้าว ถ้าเจอทางแยกให้ผู้เล่นเลือกทิศ
## ตำแหน่งบนกระดานเก็บใน PlayerStats (tile / came_from) ไม่ได้เก็บที่นี่
##   await walker.walk(player, witch, 7)

signal choosing(active: bool) # กำลังรอเลือกทางแยก (กล้องถอยให้เห็นทาง)

var _board: Board
var _ui: MainUI
var _markers: Array[Node3D] = []


func setup(board: Board, ui: MainUI) -> void:
	_board = board
	_ui = ui


## ย้ายด่าน: เดินบนกระดานใหม่
func set_board(board: Board) -> void:
	_board = board


func walk(player: PlayerStats, piece: Witch, steps: int) -> void:
	var first_step := true
	for i in steps:
		_ui.set_steps_text("Steps left: %d" % (steps - i))
		var options := _board.neighbors(player.tile)
		# ห้ามเดินย้อนกลับ ยกเว้นก้าวแรก หรือเจอทางตัน
		if not first_step and options.size() > 1:
			options.erase(player.came_from - player.tile)
		var dir: Vector2i
		if options.size() == 1:
			dir = options[0]
		else:
			piece.end_walk(false)
			dir = await _ask_direction(player.tile, options)
		first_step = false
		if not piece.walking:
			piece.begin_walk()
		player.remember_step(player.tile) # ใช้ตอนอีเวนต์สั่ง "ถอย N"
		player.came_from = player.tile
		player.tile += dir
		await piece.step_to(Board.tile_pos(player.tile))
	piece.end_walk()
	_ui.set_steps_text("Steps left: 0")


func _ask_direction(from: Vector2i, options: Array[Vector2i]) -> Vector2i:
	_ui.append_steps_text("  - Choose a way! (Arrow keys / buttons)")
	for d in options:
		_markers.append(_make_marker(from + d))
	var cells: Array[Vector2i] = []
	cells.assign(options.map(func(d: Vector2i) -> Vector2i: return from + d))
	_board.highlight(cells)
	choosing.emit(true)
	var chosen: Vector2i = await _ui.choose_direction(options)
	for m in _markers:
		m.queue_free()
	_markers.clear()
	_board.highlight([])
	choosing.emit(false)
	return chosen


## ลูกศรทองลอยอยู่เหนือช่องที่เลือกได้ (ตัวช่องเรืองแสงเองด้วย Board.highlight)
func _make_marker(cell: Vector2i) -> Node3D:
	var marker := Node3D.new()
	marker.position = Board.tile_pos(cell) + Vector3(0, 0.55, 0)
	_board.add_child(marker)
	var cone := Sprite3D.new()
	cone.texture = _arrow_texture()
	cone.pixel_size = 0.0215 # เท่าพิกเซลของตัวละคร
	cone.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cone.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	cone.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	cone.modulate = Color(1.35, 1.25, 1.1) # เกิน 1 = ฟุ้งผ่าน Glow
	cone.no_depth_test = true
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(cone)
	var bob := cone.create_tween().set_loops() # ผูกกับ cone จะหยุดเองเมื่อ marker ถูกลบ
	bob.tween_property(cone, "position:y", 0.15, 0.4).set_trans(Tween.TRANS_SINE)
	bob.tween_property(cone, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	return marker


## ลูกศรพิกเซลสีทอง (. ว่าง, # ขอบ, o ทอง, + สว่าง)
static func _arrow_texture() -> ImageTexture:
	var rows := [
		"....#####....",
		"....#++o#....",
		"....#+oo#....",
		"....#+oo#....",
		".####+oo####.",
		".#+++ooooo#..",
		"..#+ooooo#...",
		"...#+ooo#....",
		"....#+o#.....",
		".....##......",
	]
	var colors := {"#": Color(0.2, 0.1, 0.05), "o": Color(0.95, 0.66, 0.22), "+": Color(1.0, 0.92, 0.6)}
	var img := Image.create_empty(13, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in 13:
			if colors.has(rows[y][x]):
				img.set_pixel(x, y, colors[rows[y][x]])
	return ImageTexture.create_from_image(img)
