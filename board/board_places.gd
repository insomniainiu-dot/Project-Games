class_name BoardPlaces
## ตำแหน่งร้านค้าและเมือง (บอส) บนกระดาน: สุ่มใหม่ทุกเกมจาก GameState.board_seed
##   BoardPlaces.pick("desert", seed)   # {"special": {cell: ชนิดช่อง}, "towns": {cell: รหัสเมือง}}
## seed เดิมได้ตำแหน่งเดิมเสมอ (เซฟเก็บแค่ seed) · seed 0 = ตำแหน่งตั้งต้นใน GameData (เซฟเก่า)
## รหัสเมือง = key ใน GameData.TOWNS (เซฟเก็บเมืองที่ยึดแล้วเป็นรหัสนี้ ไม่ใช่ช่องที่ยืน)

const SHOP_FROM_START := 4  # ห่างจุดเริ่มอย่างน้อยกี่ก้าว
const BOSS_FROM_START := 9
const APART := 4            # ร้าน/บอสห่างกันอย่างน้อย
const BOSSES_APART := 12
const TRIES := 300
const SHIP_FRONT_ROW := 8   # แถวห้องเก็บของในยาน: ด้านหลังแคบ แผงร้านจึงอยู่ด้านหน้าช่อง


static func pick(stage: String, board_seed: int) -> Dictionary:
	var special: Dictionary = GameData.STAGES[stage].special
	var ids := GameData.stage_towns(stage)
	var fixed := {"special": special, "towns": {}}
	for id in ids:
		fixed.towns[id] = id
	if board_seed == 0:
		return fixed
	var rng := RandomNumberGenerator.new()
	rng.seed = board_seed + GameData.STAGES.keys().find(stage) * 7919
	var cells := {}
	for c in Board.layout(stage):
		cells[c] = true
	var from_start := _steps(cells, Board.start_tile(stage))
	var shops := sites(stage, "shop").filter(func(c): return from_start[c] >= SHOP_FROM_START)
	var smithies := sites(stage, "smithy").filter(func(c): return from_start[c] >= SHOP_FROM_START)
	var lairs := sites(stage, "town").filter(func(c): return from_start[c] >= BOSS_FROM_START)
	for i in TRIES:
		var spots: Array[Vector2i] = [_any(shops, rng), _any(smithies, rng)]
		for id in ids:
			spots.append(_any(lairs, rng))
		if not _spread(cells, spots):
			continue
		var out := {"special": {}, "towns": {}}
		for c: Vector2i in special: # จุดเริ่มและช่องปลอดภัยอยู่ที่เดิม
			if not special[c] in ["shop", "smithy", "town"]:
				out.special[c] = special[c]
		out.special[spots[0]] = "shop"
		out.special[spots[1]] = "smithy"
		for k in ids.size():
			out.special[spots[2 + k]] = "town"
			out.towns[spots[2 + k]] = ids[k]
		return out
	push_warning("BoardPlaces: no layout for seed %d, using the default" % board_seed)
	return fixed


## ช่องที่วาง type ได้: มีที่ว่างด้านหลังพอตั้งร้าน/ซุ้มประตูโดยไม่บังช่องอื่น หรือเป็นที่ตั้งต้นซึ่งมีฉากของตัวเอง
static func sites(stage: String, type: String) -> Array[Vector2i]:
	var special: Dictionary = GameData.STAGES[stage].special
	var cells := Board.layout(stage)
	var out: Array[Vector2i] = []
	for c in cells:
		var here: String = special.get(c, "")
		if here in ["castle", "empty"]:
			continue
		var open := here != "town"
		for dx in [-1, 0, 1]:
			for dy in [-1, -2]:
				open = open and not cells.has(c + Vector2i(dx, dy))
			for dy in [-3, -4, -5]: # ซุ้มประตูบอสสูง จะบังช่องแถวบนสุดที่กล้องก้มต่ำ
				open = open and not (type == "town" and c.y + dy <= 0 and cells.has(c + Vector2i(dx, dy)))
		if open or here == type or (type != "town" and in_front(stage, c) and c.x > 3 and c.x < 15):
			out.append(c)
	return out


## ช่องนี้ใช้ฉากที่สร้างไว้แล้ว (หมู่บ้านปลายทาง / ห้อง ARMORY / เต็นท์ SUPPLY) ไม่ต้องตั้งแผงใหม่
static func has_own_scenery(stage: String, cell: Vector2i, type: String) -> bool:
	return GameData.STAGES[stage].special.get(cell, "") == type


static func in_front(stage: String, cell: Vector2i) -> bool:
	return stage == "ship" and cell.y == SHIP_FRONT_ROW


## พิกัดกริดที่ตั้งแผงร้าน/ซุ้มประตูของช่องนี้
static func stand(stage: String, cell: Vector2i) -> Vector2:
	return Vector2(cell) + (Vector2(0.05, 2.2) if in_front(stage, cell) else Vector2(0, -0.95))


static func _any(list: Array[Vector2i], rng: RandomNumberGenerator) -> Vector2i:
	return list[rng.randi_range(0, list.size() - 1)]


static func _spread(cells: Dictionary, spots: Array[Vector2i]) -> bool:
	for i in spots.size():
		var steps := _steps(cells, spots[i])
		for j in range(i + 1, spots.size()):
			if steps[spots[j]] < (BOSSES_APART if i >= 2 else APART):
				return false
	return true


## จำนวนก้าวจากช่อง from ไปทุกช่อง
static func _steps(cells: Dictionary, from: Vector2i) -> Dictionary:
	var out := {from: 0}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in Board.DIRS:
			if cells.has(c + d) and not out.has(c + d):
				out[c + d] = out[c] + 1
				queue.append(c + d)
	return out
