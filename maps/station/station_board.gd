class_name StationBoard
extends Node3D
## แผนที่ 1 "ป่าทมิฬ" — (ผังเดิมจากแบบแปลนยาน ตอนนี้ฉากเป็นหมู่บ้านในหุบป่า ดู ForestWorld)
## เริ่มที่ท้ายหมู่บ้าน (ด้านล่าง) เดินขึ้นไปหาศาลหิน Waystone 4 แห่ง (ซ้าย/ขวาด้านบน)
## ช่องเก็บของ 2 ฝั่ง (ซ้าย/ขวากลางแผนที่) มีช่องไอเทม/อาวุธ/ชุดเกราะ
## หมายเหตุ: คอมเมนต์ในผังด้านล่างยังเรียกชื่อห้องแบบยานเดิม (P = Waystone, S = ช่องเก็บของ)
##   board.build()
##   board.reachable(tile, steps, blockers)  # { ช่องปลายทาง: [ช่องเริ่ม, ..., ช่องปลายทาง] }
##   board.world_pos(tile)
##
## แปลน (หน่วยช่องตาราง, x ไปขวา, y ลงล่าง)   P = ยานหลบหนี  B = บอสขวางทาง  S = ห้องเก็บอุปกรณ์
##
##                 ~~~ ห้องเครื่อง ไฟไหม้ ~~~
##        P-  o o o o o  -P            y 0
##              o   o   o                1
##              o o o o o                2
##                o   o                  3
##                o o o                  4
##        P-  o o     o o  -P            5
##                B o B                  6   <- บอสเฝ้าประตูขึ้นลำตัวบน
##        S S o o o o o S S              7.4
##        S     o   o     S              8.4
##        S     o o o     S              9.4
##                B   B                  10.4 <- ยามเฝ้าทางเดินลำตัวล่าง
##                o o o                  11.4
##                o   o                  12.4
##                o o o                  13.4
##                o o o                  15.2  (ห้องคนขับ)
##                  o                    16.2
##                  o  <- จุดเริ่ม          17.2

const UNIT := 1.1        # 1 ช่องตาราง = กี่หน่วยโลก 3D
const TILE_SIZE := 0.9
const TILE_TOP := 0.2    # ความสูงผิวบนของช่อง (พื้นยานอยู่ที่ y = 0)
const LINK_DIST := 1.5   # ช่องแนวเดียวกันที่ห่างไม่เกินนี้ = เดินถึงกัน

enum Mark { NONE, PATH, DEST, SELECTED }

const TYPE_COLORS := {
	"normal": Color(0.35, 0.55, 0.75),
	"start": Color(0.35, 0.6, 1.0),
	"goal": Color(1.0, 0.3, 0.25),    # ยานหลบหนีฉุกเฉิน (เส้นชัย)
	"hazard": Color(0.45, 0.3, 1.0),  # ผนังรั่ว/ประตูค้าง: ข้ามเทิร์นถัดไป
	"battle": Color(1.0, 0.15, 0.2),  # ต่อสู้กับศัตรูสุ่ม
	"item": Color(1.0, 0.45, 0.85),   # ได้ไอเทม
	"weapon": Color(1.0, 0.6, 0.2),   # ห้องเก็บอุปกรณ์: ได้อาวุธ
	"armor": Color(0.35, 0.85, 1.0),  # ห้องเก็บอุปกรณ์: ได้ชุดเกราะ/อุปกรณ์สวมใส่
	"chest": Color(1.0, 1.0, 1.0),    # หีบสมบัติ
	"event": Color(0.6, 0.6, 1.0),    # สุ่มเหตุการณ์
}
const TYPE_NAMES := {
	"battle": "Battle", "item": "Item", "weapon": "Weapon", "armor": "Armor / Gear",
	"chest": "Treasure", "event": "Event", "hazard": "Bramble trap", "goal": "Waystone",
}
## ชนิดช่องทั่วไป (ไม่มีช่องเงิน) วนใส่ให้ช่องที่ยังไม่มีชนิดพิเศษ
const TILE_PATTERN := ["battle", "event", "normal", "item", "battle", "chest", "event", "normal", "hazard"]

## ตำแหน่งช่องตามวงกลมในแบบแปลน: [y, [x, ...]]
const ROWS := [
	[0.0, [-2, -1, 0, 1, 2]], [1.0, [-2, 0, 2]], [2.0, [-2, -1, 0, 1, 2]], [3.0, [-1, 1]],
	[4.0, [-1, 0, 1]], [5.0, [-2, -1, 1, 2]], [6.0, [-1, 0, 1]],
	[7.4, [-3, -2, -1, 0, 1, 2, 3]], [8.4, [-3, -1, 1, 3]], [9.4, [-3, -1, 0, 1, 3]],
	[10.4, [-1, 1]], [11.4, [-1, 0, 1]], [12.4, [-1, 1]], [13.4, [-1, 0, 1]],
	[15.2, [-1, 0, 1]], [16.2, [0]], [17.2, [0]],
]
const POD_X := 3.7
const POD_ROWS := [0.0, 5.0]

var positions: Array[Vector2] = []
var links: Array = []
var types: Array[String] = []
var dist_to_goal: Array[int] = []    # ก้าวที่น้อยที่สุดถึงยานหลบหนีลำใดก็ได้
var start_tile := -1
var goals: Array[int] = []           # ช่องยานหลบหนี
var shops: Dictionary = {}           # แผนที่นี้ไม่มีร้าน (ได้ของจากห้องเก็บอุปกรณ์แทน)
var enemy_spots: Array = []          # [{tile, monster, retreat, boss}]
var warps: Array[int] = []

var base_material: Material          # วัสดุฐานช่อง (ว่าง = แผ่นโลหะยาน) ตั้งก่อน build()

var _at: Dictionary = {}             # Vector2 -> id
var _lights: Array[StandardMaterial3D] = []
var _frames: Array[MeshInstance3D] = []


func build() -> void:
	_build_layout()
	_compute_distances()
	_set_retreats()
	_build_tiles()


# ================================================================ ผังกระดาน
func _build_layout() -> void:
	for row in ROWS:
		for x in row[1]:
			_tile(Vector2(x, row[0]))
	# เชื่อมช่องแนวนอน/แนวตั้งที่อยู่ติดกัน (ไม่มีช่องอื่นคั่น)
	for a in positions.size():
		for b in range(a + 1, positions.size()):
			var pa := positions[a]
			var pb := positions[b]
			var same_row := is_equal_approx(pa.y, pb.y)
			var same_col := is_equal_approx(pa.x, pb.x)
			if (same_row or same_col) and pa.distance_to(pb) <= LINK_DIST:
				_link(a, b)
	# ประตูห้องคนขับ (2 บาน ซ้าย/ขวา)
	_link(_at[Vector2(-1, 13.4)], _at[Vector2(-1, 15.2)])
	_link(_at[Vector2(1, 13.4)], _at[Vector2(1, 15.2)])
	# ยานหลบหนี 4 ลำ ต่อจากช่องริมลำตัว
	for y in POD_ROWS:
		for side in [-1, 1]:
			var pod := _tile(Vector2(side * POD_X, y), "goal")
			_link(pod, _at[Vector2(side * 2, y)])
			goals.append(pod)

	start_tile = _at[Vector2(0, 17.2)]
	types[start_tile] = "start"

	# ห้องเก็บอุปกรณ์ซ้าย/ขวา: อาวุธ / ชุดเกราะ / ไอเทม
	for side in [-1, 1]:
		types[_at[Vector2(side * 3, 7.4)]] = "weapon"
		types[_at[Vector2(side * 3, 8.4)]] = "armor"
		types[_at[Vector2(side * 3, 9.4)]] = "item"

	# บอสเฝ้าประตูขึ้นลำตัวบน (ทุกทางขึ้นต้องผ่าน) + ยามเฝ้าทางเดินลำตัวล่าง
	enemy_spots = [
		{tile = _at[Vector2(-1, 6)], monster = "Bog Troll", boss = true, retreat = _at[Vector2(-1, 7.4)]},
		{tile = _at[Vector2(1, 6)], monster = "Bandit Chief", boss = true, retreat = _at[Vector2(1, 7.4)]},
		{tile = _at[Vector2(-1, 10.4)], monster = "Forest Bandit", boss = false},
		{tile = _at[Vector2(1, 10.4)], monster = "Restless Bones", boss = false},
	]

	var enemy_tiles := enemy_spots.map(func(s): return s.tile)
	var k := 0
	for id in positions.size():
		if types[id] != "normal" or enemy_tiles.has(id):
			continue
		types[id] = TILE_PATTERN[k % TILE_PATTERN.size()]
		k += 1


## ตีกลับไปช่องปลายทางเดินฝั่งที่ห่างยานหลบหนีกว่า
func _set_retreats() -> void:
	for s in enemy_spots:
		if s.has("retreat"):
			continue
		var best := -1
		for n in links[s.tile]:
			var prev: int = s.tile
			var cur: int = n
			while links[cur].size() == 2:
				var nxt: int = links[cur][0] if links[cur][0] != prev else links[cur][1]
				prev = cur
				cur = nxt
			if best < 0 or dist_to_goal[cur] > dist_to_goal[best]:
				best = cur
		s.retreat = best


func _add(p: Vector2, type := "normal") -> int:
	positions.append(p)
	links.append([])
	types.append(type)
	return positions.size() - 1


func _link(a: int, b: int) -> void:
	if a == b or links[a].has(b):
		return
	links[a].append(b)
	links[b].append(a)


func _tile(p: Vector2, type := "normal") -> int:
	if _at.has(p):
		return _at[p]
	var id := _add(p, type)
	_at[p] = id
	return id


func _compute_distances() -> void:
	dist_to_goal.resize(positions.size())
	dist_to_goal.fill(-1)
	var queue: Array[int] = []
	for g in goals:
		dist_to_goal[g] = 0
		queue.append(g)
	while not queue.is_empty():
		var n: int = queue.pop_front()
		for m in links[n]:
			if dist_to_goal[m] == -1:
				dist_to_goal[m] = dist_to_goal[n] + 1
				queue.append(m)


# ================================================================ คำนวณการเดิน
## หาทุกช่องที่ไปถึงได้ด้วยแต้ม steps พอดี
## กติกา: ห้ามเดินย้อนกลับทางที่เพิ่งมา (ยกเว้นเจอทางตัน), ก้าวแรกของเทิร์นไปทางไหนก็ได้
##        ช่อง "จุดหยุด" (ยานหลบหนี, ช่องที่ศัตรูยืนขวาง = blockers) เดินเข้าแล้วต้องหยุดทันที
func reachable(from: int, steps: int, blockers: Dictionary = {}) -> Dictionary:
	var result := {}
	_search(from, -1, steps, [from], result, blockers)
	return result


func is_stop(tile: int, blockers: Dictionary) -> bool:
	return types[tile] == "goal" or shops.has(tile) or blockers.has(tile)


func _search(node: int, prev: int, left: int, path: Array, result: Dictionary, blockers: Dictionary) -> void:
	if path.size() > 1 and is_stop(node, blockers):
		if not result.has(node) or result[node].size() > path.size():
			result[node] = path.duplicate()
		return
	if left == 0:
		if not result.has(node):
			result[node] = path.duplicate()
		return
	var options: Array = links[node].filter(func(n): return n != prev)
	if options.is_empty():
		options = links[node] # ทางตัน -> หันกลับ
	for n in options:
		path.append(n)
		_search(n, node, left - 1, path, result, blockers)
		path.pop_back()


# ================================================================ ภาพช่อง
func _build_tiles() -> void:
	var base_mat: Material = base_material if base_material else StationTextures.mat("hull", Color(0.85, 0.87, 0.95))
	var plate_mesh := PlaneMesh.new()
	plate_mesh.size = Vector2(TILE_SIZE * 0.88, TILE_SIZE * 0.88)
	var plate_mats := {}
	for id in positions.size():
		var p := world_pos(id)
		add_child(MeshFactory.box(Vector3(TILE_SIZE, TILE_TOP, TILE_SIZE), p - Vector3(0, TILE_TOP / 2.0, 0), base_mat))
		var type := types[id]
		if not plate_mats.has(type):
			plate_mats[type] = StationTextures.tile_mat(type, TYPE_COLORS[type], _plate_energy(type))
		var plate := MeshInstance3D.new()
		plate.mesh = plate_mesh
		plate.material_override = plate_mats[type]
		plate.position = p + Vector3(0, 0.006, 0)
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plate)
		var frame_mat := StandardMaterial3D.new()
		frame_mat.emission_enabled = true
		var frame := MeshFactory.box(Vector3(TILE_SIZE + 0.16, 0.06, TILE_SIZE + 0.16), p - Vector3(0, 0.06, 0), frame_mat)
		frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frame.visible = false
		add_child(frame)
		_frames.append(frame)
		_lights.append(frame_mat)
		_build_prop(id, p)


func _plate_energy(type: String) -> float:
	match type:
		"normal": return 0.3
		"goal": return 1.6
		"weapon", "armor": return 1.1
	return 0.8


func _build_prop(id: int, p: Vector3) -> void:
	match types[id]:
		"chest":
			var wood := StandardMaterial3D.new()
			wood.albedo_color = Color(0.55, 0.32, 0.15)
			add_child(MeshFactory.box(Vector3(0.42, 0.24, 0.28), p + Vector3(0, 0.14, -0.22), wood))
			add_child(MeshFactory.box(Vector3(0.44, 0.06, 0.3), p + Vector3(0, 0.2, -0.22), MeshFactory.glow_mat(Color(1.0, 0.8, 0.3), 1.5)))
		"weapon": # ลังอาวุธเปิดฝา
			var crate := StandardMaterial3D.new()
			crate.albedo_color = Color(0.35, 0.38, 0.3)
			add_child(MeshFactory.box(Vector3(0.5, 0.16, 0.22), p + Vector3(0, 0.09, -0.27), crate))
			add_child(MeshFactory.box(Vector3(0.42, 0.04, 0.06), p + Vector3(0, 0.19, -0.27), MeshFactory.glow_mat(TYPE_COLORS.weapon, 2.0)))
		"armor": # หุ่นแขวนชุด
			var stand := StandardMaterial3D.new()
			stand.albedo_color = Color(0.5, 0.52, 0.6)
			add_child(MeshFactory.box(Vector3(0.05, 0.4, 0.05), p + Vector3(0, 0.2, -0.3), stand))
			add_child(MeshFactory.box(Vector3(0.3, 0.22, 0.1), p + Vector3(0, 0.36, -0.3), MeshFactory.glow_mat(TYPE_COLORS.armor, 1.2)))


## ไฮไลต์ = กรอบเรืองแสงรอบช่อง (หน้าช่องยังเห็นไอคอนเดิม)
func set_mark(id: int, mark: Mark) -> void:
	var frame := _frames[id]
	var color: Color
	var energy: float
	match mark:
		Mark.PATH:
			color = Color(0.6, 0.75, 1.0)
			energy = 1.6
		Mark.DEST:
			color = Color(1.0, 1.0, 1.0)
			energy = 3.0
		Mark.SELECTED:
			color = Color(1.0, 0.85, 0.25)
			energy = 5.0
		_:
			frame.visible = false
			return
	var m := _lights[id]
	m.albedo_color = color
	m.emission = color
	m.emission_energy_multiplier = energy
	frame.visible = true


func clear_marks() -> void:
	for id in positions.size():
		set_mark(id, Mark.NONE)


func world_pos(id: int) -> Vector3:
	return to_world(positions[id], TILE_TOP)


static func to_world(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x * UNIT, y, p.y * UNIT)
