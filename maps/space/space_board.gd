class_name SpaceBoard
extends Node3D
## แผนที่ 2 "ป่าลึก" — กระดานแบบเครือข่ายเส้นทาง (ทางเดินคดเคี้ยวในป่าเชื่อมจุดแยก/หมู่บ้าน แบบบอร์ดเกม RPG โลกกว้าง)
## (ชื่อในโค้ดยังเป็นของธีมเดิม: colony = หมู่บ้าน, citadel = Hollow Throne, dock = Old Camp, warp = Fairy ring)
## สเกลออกแบบให้ทอยเต๋า 2 ลูก (2-12 แต้ม เฉลี่ย 7):
##   - ถนนแต่ละเส้นยาว ~7-17 ช่อง  -> จากจุดแยกหนึ่งไปอีกจุดใช้ 1-2 เทิร์น
##   - โคโลนีแรกห่างจุดเริ่ม ~20 ช่อง (~3 เทิร์น), ป้อมบอสใหญ่ห่าง ~60 ช่อง (~9 เทิร์น)
##   board.build()
##   board.reachable(tile, steps, walls, optional)  # { ช่องปลายทาง: [ช่องเริ่ม, ..., ปลายทาง] }
##
## ผังโดยรวม (บน = เหนือ)
##
##                        [VOID CITADEL] บอสใหญ่ (ต้องมีโคโลนี 2 แห่งขึ้นไป)
##                      /       |        \
##                    J8        J7        J9
##                   /          |           \
##           (VERDANT)--J5      |      J6--(HELIOS FORGE)
##              |         \     |     /    |
##             J10         `--( NN )--'    J4---(FERRUM BELT)
##              |            /      \     /        |
##          (CRYO-7)--J3--(NW)  วง  (NE)          |
##                     |      \      /             |
##              (TERRA NOVA)   ( NS )             J2
##                        \      |              /
##                         `----J1------------'
##                               |
##                         [ORBITAL DOCK] จุดเริ่ม (ลงจอดแล้วฟื้น HP)

const UNIT := 1.1          # 1 หน่วยผัง = กี่หน่วยโลก 3D
const TILE_SIZE := 0.9
const NODE_SIZE := 1.25    # ช่องจุดสำคัญ (จุดเริ่ม / โคโลนี / ป้อมบอส) ใหญ่กว่าช่องทั่วไป
const TILE_TOP := 0.2
const SPACING := 1.15      # ระยะห่างช่องบนถนน (หน่วยผัง)
const REQUIRED_COLONIES := 2

enum Mark { NONE, PATH, DEST, SELECTED }

const TYPE_COLORS := {
	"normal": Color(0.35, 0.55, 0.75),
	"start": Color(0.35, 0.6, 1.0),
	"colony": Color(1.0, 0.6, 0.2),    # ดวงดาว/โคโลนี มีบอสประจำการ
	"citadel": Color(0.8, 0.3, 1.0),   # ป้อมบอสใหญ่ (เส้นชัยของแผนที่ 2)
	"battle": Color(1.0, 0.15, 0.2),
	"item": Color(1.0, 0.45, 0.85),
	"gold": Color(1.0, 0.9, 0.2),
	"chest": Color(1.0, 1.0, 1.0),
	"warp": Color(0.0, 1.0, 0.75),
	"event": Color(0.6, 0.6, 1.0),
}
const TYPE_NAMES := {
	"battle": "Battle", "gold": "Gold", "item": "Item", "chest": "Treasure", "warp": "Fairy ring",
	"event": "Event", "colony": "Village (boss)", "citadel": "Hollow Throne",
}
## ชนิดช่องบนถนน วนใส่ตามลำดับ (ไม่มีช่องกับดักในแผนที่นี้)
const TILE_PATTERN := ["battle", "gold", "item", "normal", "battle", "event", "gold", "normal", "item", "battle", "event", "chest"]

## ดวงดาว/โคโลนี: ชนะบอส = ได้เป็นเจ้าของ เก็บภาษีทุกรอบ คนอื่นมาลงต้องจ่ายค่าผ่านทาง
const COLONIES := {
	"terra": {name = "MILLBROOK", boss = "Scarecrow King", tax = 20, kind = "farm", color = Color(0.85, 0.85, 0.45)},
	"cryo": {name = "FROSTHOLLOW", boss = "Frost Wendigo", tax = 25, kind = "ice", color = Color(0.6, 0.85, 1.0)},
	"ferrum": {name = "STONEDEEP", boss = "Moss Golem", tax = 30, kind = "rock", color = Color(0.85, 0.7, 0.55)},
	"verdant": {name = "MIREWOOD", boss = "Spore Queen", tax = 30, kind = "jungle", color = Color(0.4, 1.0, 0.75)},
	"helios": {name = "EMBERGLADE", boss = "Ember Treant", tax = 35, kind = "lava", color = Color(1.0, 0.5, 0.25)},
}
const FINAL_BOSS := "Hollow King"

var positions: Array[Vector2] = []   # id -> ตำแหน่งในผัง
var links: Array = []                # id -> Array ของ id ที่เดินถึงได้ใน 1 ก้าว
var types: Array[String] = []
var dist_to_goal: Array[int] = []    # ก้าวที่น้อยที่สุดถึงป้อมบอสใหญ่
var dist_from_start: Array[int] = [] # ใช้แบ่งความยากของศัตรูสุ่ม
var start_tile := -1
var citadel_tile := -1
var nodes: Dictionary = {}           # ชื่อจุด -> id
var colonies: Dictionary = {}        # id -> ข้อมูลจาก COLONIES + {key, out: Vector2 ทิศที่วางดาว}
var roads: Array = []                # [[id ทุกช่องตามลำดับ รวมหัวท้าย]] ให้ SpaceWorld วาดลำแสงทาง
var warps: Array[int] = []
var merchant_spawns: Array[int] = []
var base_material: Material          # วัสดุฐานช่อง (ว่าง = แผ่นโลหะเดิม) ตั้งก่อน build()

var _lights: Array[StandardMaterial3D] = []
var _frames: Array[MeshInstance3D] = []
var _owner_rings: Dictionary = {}    # id โคโลนี -> MeshInstance3D วงแหวนสีเจ้าของ


func build() -> void:
	_build_layout()
	dist_to_goal = _bfs(citadel_tile)
	dist_from_start = _bfs(start_tile)
	_build_tiles()


# ================================================================ ผังกระดาน
func _build_layout() -> void:
	var spots := {
		dock = [Vector2(0, 34), "start"],
		j1 = [Vector2(0, 24), "normal"],
		terra = [Vector2(-14, 27), "colony"],
		j2 = [Vector2(13, 26), "normal"],
		ns = [Vector2(0, 12), "normal"],
		nw = [Vector2(-7, 6), "normal"],
		ne = [Vector2(7, 6), "normal"],
		nn = [Vector2(0, 0), "normal"],
		j3 = [Vector2(-20, 15), "normal"],
		cryo = [Vector2(-31, 8), "colony"],
		j10 = [Vector2(-33, -5), "normal"],
		ferrum = [Vector2(29, 14), "colony"],
		j4 = [Vector2(19, 4), "normal"],
		j5 = [Vector2(-14, -8), "normal"],
		verdant = [Vector2(-25, -16), "colony"],
		j6 = [Vector2(14, -8), "normal"],
		helios = [Vector2(25, -16), "colony"],
		j7 = [Vector2(0, -14), "normal"],
		j8 = [Vector2(-12, -26), "normal"],
		j9 = [Vector2(12, -26), "normal"],
		citadel = [Vector2(0, -33), "citadel"],
	}
	for key in spots:
		nodes[key] = _add(spots[key][0], spots[key][1])
	start_tile = nodes.dock
	citadel_tile = nodes.citadel

	# ถนน [ต้น, ปลาย, ความโค้ง] (โค้ง = ระยะเบี่ยงกลางทางเทียบกับความยาว, + / - = เบี่ยงคนละฝั่ง)
	var road_list := [
		["dock", "j1", 0.08], ["j1", "terra", -0.15], ["terra", "j3", 0.15], ["j1", "j2", 0.12],
		["j2", "ferrum", -0.12], ["j1", "ns", -0.06], ["ns", "nw", 0.1], ["nw", "nn", 0.1],
		["nn", "ne", 0.1], ["ne", "ns", 0.1], ["nw", "j3", -0.1], ["j3", "cryo", 0.12],
		["cryo", "j10", -0.15], ["j10", "verdant", -0.12], ["ne", "j4", 0.1], ["j4", "ferrum", -0.12],
		["nn", "j5", -0.12], ["nn", "j6", 0.12], ["j5", "verdant", 0.1], ["j6", "helios", -0.1],
		["j4", "j6", 0.12], ["nn", "j7", 0.0], ["verdant", "j8", 0.12], ["helios", "j9", -0.12],
		["j8", "citadel", -0.1], ["j9", "citadel", 0.1], ["j7", "citadel", 0.0],
	]
	for r in road_list:
		roads.append(_road(nodes[r[0]], nodes[r[1]], r[2]))

	for key in COLONIES:
		var id: int = nodes[key]
		var info: Dictionary = COLONIES[key].duplicate()
		info.key = key
		info.out = _outward(id)
		colonies[id] = info

	# วาร์ป 4 จุด กลางถนนคนละภูมิภาค
	for i in [2, 13, 20, 4]:
		var road: Array = roads[i]
		var id: int = road[road.size() / 2]
		types[id] = "warp"
		warps.append(id)

	merchant_spawns = [nodes.j3, nodes.j4, nodes.j5]

	# ช่องบนถนนที่ยังไม่มีชนิด ใส่วนตาม TILE_PATTERN (จุดแยกคงเป็นช่องว่าง)
	var node_ids := nodes.values()
	var k := 0
	for id in positions.size():
		if types[id] != "normal" or node_ids.has(id):
			continue
		types[id] = TILE_PATTERN[k % TILE_PATTERN.size()]
		k += 1


func _add(p: Vector2, type := "normal") -> int:
	positions.append(p)
	links.append([])
	types.append(type)
	return positions.size() - 1


func _link(a: int, b: int) -> void:
	links[a].append(b)
	links[b].append(a)


## ถนนโค้ง (เบซิเยร์กำลังสอง) จาก a ไป b วางช่องห่างเท่า ๆ กันตามความยาวโค้ง คืน id ทุกช่องรวมหัวท้าย
func _road(a: int, b: int, bend: float) -> Array:
	var pa := positions[a]
	var pb := positions[b]
	var dir := pb - pa
	var ctrl := (pa + pb) / 2.0 + Vector2(-dir.y, dir.x) * bend
	# วัดความยาวโค้ง
	const SAMPLES := 96
	var pts: Array[Vector2] = []
	var cum: Array[float] = [0.0]
	for i in SAMPLES + 1:
		var t := float(i) / SAMPLES
		pts.append(pa.lerp(ctrl, t).lerp(ctrl.lerp(pb, t), t))
		if i > 0:
			cum.append(cum[-1] + pts[i].distance_to(pts[i - 1]))
	var length: float = cum[-1]
	var n := maxi(1, roundi(length / SPACING) - 1)
	var ids := [a]
	var prev := a
	var j := 0
	for i in n:
		var target := length * (i + 1) / (n + 1)
		while j < SAMPLES - 1 and cum[j + 1] < target:
			j += 1
		var f := (target - cum[j]) / maxf(0.0001, cum[j + 1] - cum[j])
		var id := _add(pts[j].lerp(pts[j + 1], f))
		_link(prev, id)
		ids.append(id)
		prev = id
	_link(prev, b)
	ids.append(b)
	return ids


## ทิศวางดวงดาว: ด้านข้างฝั่งที่ไม่มีถนน เยื้องขึ้นเหนือเล็กน้อย (ไม่ให้ดาวบังกระดานจากมุมกล้องที่มองจากทิศใต้)
func _outward(id: int) -> Vector2:
	var sum := Vector2.ZERO
	for n in links[id]:
		sum += (positions[n] - positions[id]).normalized()
	var side := -signf(sum.x) if absf(sum.x) > 0.05 else 1.0
	return Vector2(side, -0.35).normalized()


func _bfs(from: int) -> Array[int]:
	var dist: Array[int] = []
	dist.resize(positions.size())
	dist.fill(-1)
	dist[from] = 0
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var n: int = queue.pop_front()
		for m in links[n]:
			if dist[m] == -1:
				dist[m] = dist[n] + 1
				queue.append(m)
	return dist


## ระดับความยากของศัตรูสุ่ม 0-2 ตามระยะจากจุดเริ่ม
func danger(id: int) -> int:
	var d := dist_from_start[id]
	if d < 22:
		return 0
	if d < 42:
		return 1
	return 2


# ================================================================ คำนวณการเดิน
## หาทุกช่องที่ไปถึงได้ด้วยแต้ม steps พอดี
## กติกา: ห้ามเดินย้อนทางที่เพิ่งมา (ยกเว้นทางตัน), ก้าวแรกไปทางไหนก็ได้
##   walls    = ช่องที่เข้าไม่ได้ (ป้อมบอสใหญ่ตอนยังมีโคโลนีไม่ครบ)
##   optional = ช่องที่ "แวะหยุดได้" แม้แต้มยังเหลือ (โคโลนี, ยานพ่อค้า) — ถ้าไม่หยุดก็เดินผ่านต่อได้
##   ป้อมบอสใหญ่ = เดินเข้าแล้วต้องหยุดทันที
func reachable(from: int, steps: int, walls: Dictionary = {}, optional: Dictionary = {}) -> Dictionary:
	var result := {}
	_search(from, -1, steps, [from], result, walls, optional)
	return result


func _search(node: int, prev: int, left: int, path: Array, result: Dictionary, walls: Dictionary, optional: Dictionary) -> void:
	if path.size() > 1:
		if node == citadel_tile:
			_keep_shortest(result, node, path)
			return
		if left > 0 and optional.has(node):
			_keep_shortest(result, node, path)
	if left == 0:
		_keep_shortest(result, node, path)
		return
	var options: Array = links[node].filter(func(n): return n != prev and not walls.has(n))
	if options.is_empty():
		options = links[node].filter(func(n): return not walls.has(n)) # ทางตัน -> หันกลับ
	for n in options:
		path.append(n)
		_search(n, node, left - 1, path, result, walls, optional)
		path.pop_back()


func _keep_shortest(result: Dictionary, node: int, path: Array) -> void:
	if not result.has(node) or result[node].size() > path.size():
		result[node] = path.duplicate()


# ================================================================ ภาพช่อง
func _build_tiles() -> void:
	var base_mat: Material = base_material if base_material else StationTextures.mat("hull", Color(0.85, 0.87, 0.95))
	var big_mat: Material = base_material if base_material else StationTextures.mat("hull", Color(1.0, 0.95, 0.8))
	var plate_mats := {}
	var small_plate := PlaneMesh.new()
	small_plate.size = Vector2.ONE * TILE_SIZE * 0.88
	var big_plate := PlaneMesh.new()
	big_plate.size = Vector2.ONE * NODE_SIZE * 0.88
	for id in positions.size():
		var p := world_pos(id)
		var type := types[id]
		var big := type == "start" or type == "colony" or type == "citadel"
		var size := NODE_SIZE if big else TILE_SIZE
		add_child(MeshFactory.box(Vector3(size, TILE_TOP, size), p - Vector3(0, TILE_TOP / 2.0, 0), big_mat if big else base_mat))
		# ใต้ช่อง: เสาสั้น ๆ ให้ดูเป็นแท่นลอยกลางอวกาศ
		var under := MeshFactory.box(Vector3(size * 0.6, 0.35, size * 0.6), p - Vector3(0, TILE_TOP + 0.17, 0), base_mat)
		under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(under)
		if not plate_mats.has(type):
			plate_mats[type] = StationTextures.tile_mat(type, TYPE_COLORS[type], _plate_energy(type))
		var plate := MeshInstance3D.new()
		plate.mesh = big_plate if big else small_plate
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
		_build_prop(id, p)


func _plate_energy(type: String) -> float:
	match type:
		"normal": return 0.3
		"colony", "citadel": return 1.4
		"warp", "start": return 1.0
	return 0.8


func _build_prop(id: int, p: Vector3) -> void:
	match types[id]:
		"chest":
			var wood := StandardMaterial3D.new()
			wood.albedo_color = Color(0.55, 0.32, 0.15)
			add_child(MeshFactory.box(Vector3(0.42, 0.24, 0.28), p + Vector3(0, 0.14, -0.22), wood))
			add_child(MeshFactory.box(Vector3(0.44, 0.06, 0.3), p + Vector3(0, 0.2, -0.22), MeshFactory.glow_mat(Color(1.0, 0.8, 0.3), 1.5)))
		"warp":
			var ring := _torus_mesh(0.3, 0.38, TYPE_COLORS.warp, 3.0)
			ring.position = p + Vector3(0, 0.08, 0)
			add_child(ring)
			var pulse := ring.create_tween().set_loops()
			pulse.tween_property(ring, "scale", Vector3(1.15, 1.0, 1.15), 0.6).set_trans(Tween.TRANS_SINE)
			pulse.tween_property(ring, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_SINE)


## วงแหวนสีเจ้าของรอบช่องโคโลนี (Color(0,0,0,0) = ไม่มีเจ้าของ)
func set_owner_color(id: int, color: Color) -> void:
	if not _owner_rings.has(id):
		var ring := _torus_mesh(NODE_SIZE * 0.72, NODE_SIZE * 0.84, Color.WHITE, 2.5)
		ring.position = world_pos(id) + Vector3(0, 0.02, 0)
		add_child(ring)
		_owner_rings[id] = ring
	var r: MeshInstance3D = _owner_rings[id]
	r.visible = color.a > 0.0
	var m: StandardMaterial3D = r.material_override
	m.albedo_color = color
	m.emission = color


func _torus_mesh(inner: float, outer: float, color: Color, energy: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	mi.mesh = t
	mi.material_override = MeshFactory.glow_mat(color, energy)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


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
