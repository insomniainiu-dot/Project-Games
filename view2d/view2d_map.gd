class_name View2DMap
extends View2DScene
## ภาพ 2D ของแผนที่ 1 (StationBoard, layout "village") และแผนที่ 2 (SpaceBoard, layout "wilds")
## ฟังก์ชันชุดเดียวกับ MapView3D (ดูรายการในหัวไฟล์นั้น) เกมสลับ 2D/3D ได้โดยไม่แก้กติกา

const PITCH := 60.0      # 1 หน่วยผัง = กี่พิกเซล
const NODE_TILE := 60    # ช่องจุดสำคัญในแผนที่ 2
const CELL := 2.0        # ตารางค้นหาที่ว่าง (หน่วยผัง)
const PIECE_OFFSETS := [Vector2(-11, -4), Vector2(11, -4), Vector2(-11, 8), Vector2(11, 8)]
const BIG_TYPES := ["start", "colony", "citadel"]
const HOUSE_ROOF := {"farm": 1, "ice": 2, "rock": 3, "jungle": 4, "lava": 5}

var overview := false

var _board: Node
var _layout := "village"
var _rng := RandomNumberGenerator.new()
var _bounds := Rect2()               # ขอบเขตกระดาน (หน่วยผัง)
var _frames: Array[Sprite2D] = []
var _owner_rings: Dictionary = {}
var _blockers: Dictionary = {}       # Vector2i -> [[a, b, r]] (หน่วยผัง)
var _pointer: Node2D
var _pixel_scale := PIXEL_SCALE


func build(board: Node, layout: String) -> void:
	_board = board
	_layout = layout
	_rng.seed = 1984 if layout == "village" else 4242
	_bounds = Rect2(board.positions[0], Vector2.ZERO)
	for p: Vector2 in board.positions:
		_bounds = _bounds.expand(p)
	var dim := CanvasModulate.new() # ป่ามืดโทนเย็น ตัดกับไฟตะเกียง
	dim.color = Color(0.8, 0.86, 0.95)
	add_child(dim)
	var area := _bounds.grow(14.0)
	var side := maxf(0.0, (area.size.y * 2.5 - area.size.x) / 2.0)
	area = area.grow_individual(side, 0.0, side, 0.0)
	add_grass(Rect2(area.position * PITCH, area.size * PITCH), Color(0.62, 0.8, 0.72), _rng)
	_build_tiles()
	if layout == "village":
		_build_village()
	else:
		_build_wilds()
	_fill_forest()
	_pointer = add_arrow(Vector2.ZERO, 34.0)
	_pointer.visible = false


func tile_pos(id: int) -> Vector2:
	return (_board.positions[id] * PITCH).round()


# ================================================================ ช่อง
func _build_tiles() -> void:
	var colors: Dictionary = _board.TYPE_COLORS
	for id in _board.positions.size():
		var p := tile_pos(id)
		var type: String = _board.types[id]
		var big := _layout == "wilds" and type in BIG_TYPES
		var width := NODE_TILE if big else View2DArt.TILE
		add_dirt(p, p, width * 0.64)
		_block(_board.positions[id], _board.positions[id], 0.85)
		for n: int in _board.links[id]:
			if n > id:
				add_dirt(p, tile_pos(n), 20.0)
				_block(_board.positions[id], _board.positions[n], 0.5)
		var frame := add_tile(p, View2DArt.frame(width), true)
		frame.visible = false
		_frames.append(frame)
		add_tile(p, View2DArt.tile(type, View2DArt.TILE_COLORS.empty if type == "normal" else colors[type], width))
		if type == "warp":
			add_glow(p, Color(0.2, 1.0, 0.8, 0.45), 90.0, 14.0)


func set_mark(id: int, mark: int) -> void:
	var f := _frames[id]
	f.visible = mark != StationBoard.Mark.NONE
	match mark:
		StationBoard.Mark.PATH: f.modulate = Color("7fa6e8")
		StationBoard.Mark.DEST: f.modulate = Color(1.3, 1.3, 1.3)
		StationBoard.Mark.SELECTED: f.modulate = Color(1.5, 1.15, 0.25)


func clear_marks() -> void:
	for f in _frames:
		f.visible = false


func set_owner_color(id: int, color: Color) -> void:
	if not _owner_rings.has(id):
		var ring := Sprite2D.new()
		ring.texture = View2DArt.ellipse(104, 92, true)
		ring.position = tile_pos(id) + Vector2(0, 2)
		ring.set_meta("flat", true)
		tiles.add_child(ring)
		_owner_rings[id] = ring
	_owner_rings[id].modulate = color


func show_pointer(id: int) -> void:
	_pointer.position = tile_pos(id) + Vector2(0, -34)
	_pointer.visible = true


func hide_pointer() -> void:
	_pointer.visible = false


## index ใน ids ของช่องที่อยู่ใกล้ตำแหน่งเมาส์ที่สุด หรือ -1
func pick(screen_pos: Vector2, ids: Array[int]) -> int:
	var best := -1
	var best_d := PITCH * 0.55
	var at: Vector2 = screen_to_world.call(screen_pos)
	for i in ids.size():
		var d := tile_pos(ids[i]).distance_to(at)
		if d < best_d:
			best_d = d
			best = i
	return best


# ================================================================ ตัวละคร / ศัตรู / พ่อค้า
func add_piece(index: int, color: Color, tile: int) -> View2DPiece:
	var piece := View2DPiece.new(Color.WHITE.lerp(color, 0.6), color)
	piece.position = tile_pos(tile) + PIECE_OFFSETS[index]
	objects.add_child(piece)
	return piece


func place_piece(piece: Node, index: int, tile: int) -> void:
	piece.position = tile_pos(tile) + PIECE_OFFSETS[index]


func step_piece(piece: Node, index: int, tile: int, duration: float) -> void:
	await piece.step_to(tile_pos(tile) + PIECE_OFFSETS[index], duration)


func warp_piece(piece: Node, index: int, tile: int) -> void:
	var shrink := piece.create_tween()
	shrink.tween_property(piece, "scale", Vector2(0.05, 1.6), 0.3)
	await shrink.finished
	place_piece(piece, index, tile)
	var grow := piece.create_tween()
	grow.tween_property(piece, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await grow.finished


func add_enemy(tile: int, monster: String) -> Node2D:
	return add_monster(monster, tile_pos(tile) + Vector2(0, -26)) # ยืนท้ายช่อง ไม่ทับตัวผู้เล่น


func add_merchant(color: Color, title: String, tile: int) -> Node2D:
	var root := Node2D.new()
	root.position = _cart_pos(tile)
	var s := Sprite2D.new()
	s.texture = View2DArt.prop("cart")
	s.modulate = Color.WHITE.lerp(color, 0.7)
	s.offset.y = -s.texture.get_height() / 2.0
	root.add_child(s)
	add_label(title, Vector2(0, -56), color, root)
	objects.add_child(root)
	return root


## เลื่อนรถเข็นตามช่องใน route คืน Tween ให้รอ
func move_merchant(cart: Node, route: Array) -> Tween:
	var tw := cart.create_tween()
	for i in range(1, route.size()):
		tw.tween_property(cart, "position", _cart_pos(route[i]), 0.24)
	return tw


func _cart_pos(tile: int) -> Vector2:
	return tile_pos(tile) + Vector2(0, -22)


# ================================================================ กล้อง
func zoom_step(dir: int) -> void:
	_pixel_scale = clampi(_pixel_scale + dir, 1, 4)


## look_tile >= 0 = กำลังเลือกช่อง: ถอยกล้องให้เห็นทั้งตัวละครและช่องนั้น
func update_camera(delta: float, piece: Node, look_tile := -1) -> void:
	if overview:
		var area := _bounds.grow(2.0)
		move_camera(area.get_center() * PITCH, 1, delta, area.size * PITCH)
		return
	var target: Vector2 = piece.position + Vector2(0, -20)
	var pixels := _pixel_scale
	if look_tile >= 0:
		target = (target + tile_pos(look_tile)) / 2.0
		pixels = maxi(1, pixels - 1)
	elif piece.walking:
		target += piece.facing() * 40.0
	move_camera(target, pixels, delta)


# ================================================================ แผนที่ 1: หมู่บ้าน
func _build_village() -> void:
	for id: int in _board.goals:
		var g: Vector2 = _board.positions[id]
		_place("shrine", g + Vector2(0, -0.3), 0.8)
		add_glow(g * PITCH + Vector2(0, -42), Color(0.4, 0.8, 1.0, 0.6), 130.0, 30.0)
		add_label("WAYSTONE", g * PITCH + Vector2(0, -116), Color("9fe6ff"))
	for spec in [[Vector2(-3.6, 12.4), 1], [Vector2(3.7, 13.2), 0], [Vector2(-4.4, 3.2), 4], [Vector2(4.5, 3.4), 1]]:
		_house_at(spec[0], spec[1], Color(1.0, 0.7, 0.35, 0.4))
	for g in [Vector2(-1.0, 16.6), Vector2(2.0, 11.0), Vector2(-2.0, 10.3), Vector2(-2.9, 6.2), Vector2(2.9, 6.2),
			Vector2(-1.9, 13.9), Vector2(1.9, 15.6), Vector2(3.0, 1.6), Vector2(-3.0, 1.6)]:
		_lantern_at(g)
	_place("well", Vector2(-2.8, 15.3), 0.5)
	_place("barrel", Vector2(-2.6, 12.6), 0.3)
	_place("barrel", Vector2(2.7, 13.4), 0.3)


# ================================================================ แผนที่ 2: ป่าลึก
func _build_wilds() -> void:
	var camp: Vector2 = _board.positions[_board.start_tile]
	_place("campfire", camp + Vector2(0, 1.5), 0.5)
	add_glow((camp + Vector2(0, 1.3)) * PITCH, Color(1.0, 0.55, 0.25, 0.7), 180.0)
	for side in [-1.0, 1.0]:
		_place("tent", camp + Vector2(side * 1.3, 1.5), 0.6)
	add_label("OLD CAMP", (camp + Vector2(0, 1.9)) * PITCH, Color("ffd09a"))

	for id: int in _board.colonies:
		_hamlet(_board.positions[id], _board.colonies[id])

	var throne: Vector2 = _board.positions[_board.citadel_tile]
	var tree := _place("dead_tree", throne + Vector2(0, -1.3), 1.5, 1)
	tree.scale = Vector2(3, 3)
	tree.modulate = Color(0.75, 0.6, 0.95)
	for x in [-2.2, -1.4, 1.4, 2.2]:
		_place("stone", throne + Vector2(x, -0.9 - 0.3 * absf(x)), 0.4, 1)
	add_glow((throne + Vector2(0, -2.2)) * PITCH, Color(0.65, 0.3, 1.0, 0.6), 340.0)
	add_label("HOLLOW THRONE", throne * PITCH + Vector2(0, 46), Color("d9a6ff"))

	for road: Array in _board.roads: # ตะเกียงริมทางทุก ~10 ช่อง
		for i in range(5, road.size() - 3, 10):
			var a: Vector2 = _board.positions[road[i]]
			var side: Vector2 = (_board.positions[road[i + 1]] - a).orthogonal().normalized() * 0.95
			_lantern_at(a + side * (1 if i % 20 == 5 else -1))


func _hamlet(g: Vector2, info: Dictionary) -> void:
	var out: Vector2 = info.out
	var c := g + out * 2.4
	var light: Color = info.color
	_house_at(c + Vector2(0, -0.5), HOUSE_ROOF[info.kind], Color(light, 0.4))
	_house_at(c + Vector2(out.x * 1.7, 0.5), HOUSE_ROOF[info.kind], Color(light, 0.4))
	add_label(info.name, g * PITCH + Vector2(0, 48), light)
	var decor: Array = {
		"farm": ["hay", 0], "ice": ["pine", 2], "rock": ["stone", 0], "jungle": ["mushroom", 0], "lava": ["campfire", 1],
	}[info.kind]
	for d in [Vector2(-0.9, 1.0), Vector2(0.2, 1.3), Vector2(1.0, 1.8)]:
		var p: Vector2 = c + Vector2(d.x * signf(out.x), d.y)
		if _free(p, 0.1, info.kind == "ice"):
			_place(decor[0], p, 0.4, decor[1])
			if info.kind == "lava" or info.kind == "jungle":
				add_glow(p * PITCH + Vector2(0, -10), Color(light, 0.5), 80.0)


# ================================================================ ป่า + ของเล็ก ๆ ในที่ว่าง
func _fill_forest() -> void:
	var area := _bounds.grow(10.0)
	var step := 1.15 if _layout == "village" else 1.5
	var y := area.position.y
	while y < area.end.y:
		var x := area.position.x
		while x < area.end.x:
			var p := Vector2(x + _rng.randf_range(-0.4, 0.4), y + _rng.randf_range(-0.4, 0.4))
			x += step
			var roll := _rng.randf()
			if roll < 0.62 and _free(p, 0.1, true):
				var kind: String = "dead_tree" if roll < 0.07 else ("pine" if roll < 0.22 else "tree")
				add_prop(kind, p * PITCH, _rng.randi() % (2 if kind != "tree" else 4))
			elif _free(p, 0.0):
				var small: Array = [["tuft", 3], ["tuft", 3], ["bush", 6], ["rock", 3], ["mushroom", 1]][_rng.randi() % 5]
				add_prop(small[0], p * PITCH, _rng.randi() % int(small[1]))
		y += step


func _place(kind: String, g: Vector2, radius: float, variant := 0) -> Sprite2D:
	_block(g, g, radius)
	return add_prop(kind, g * PITCH, variant)


func _house_at(g: Vector2, variant: int, light: Color) -> void:
	_place("house", g, 0.9, variant)
	_block(g + Vector2(0, -0.9), g + Vector2(0, -0.9), 0.7)
	add_glow(g * PITCH + Vector2(0, -24), light, 130.0)


func _lantern_at(g: Vector2) -> void:
	if _free(g, -0.1):
		_block(g, g, 0.35)
		add_lantern(g * PITCH)


## เส้น a-b หนา r (หน่วยผัง) ห้ามวางของทับ
func _block(a: Vector2, b: Vector2, r: float) -> void:
	var lo := Vector2i(((a.min(b) - Vector2(r, r)) / CELL).floor())
	var hi := Vector2i(((a.max(b) + Vector2(r, r)) / CELL).floor())
	for cx in range(lo.x, hi.x + 1):
		for cy in range(lo.y, hi.y + 1):
			_blockers.get_or_add(Vector2i(cx, cy), []).append([a, b, r])


## tall = ของสูง: ยอดต้องไม่บังช่องที่อยู่ด้านหลัง (เหนือ) ด้วย
func _free(p: Vector2, extra: float, tall := false) -> bool:
	var points := [p]
	if tall:
		points = [p, p + Vector2(0, -0.6), p + Vector2(0, -1.1), p + Vector2(0, -1.7)]
	for q: Vector2 in points:
		var c := Vector2i((q / CELL).floor())
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for s: Array in _blockers.get(c + Vector2i(dx, dy), []):
					if Geometry2D.get_closest_point_to_segment(q, s[0], s[1]).distance_to(q) < s[2] + extra:
						return false
	return true
