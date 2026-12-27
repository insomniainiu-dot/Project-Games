class_name Board
extends Node
## กระดาน: ผังช่อง + ชนิดช่อง (ไม่มีภาพ: ฉากอยู่ที่ StageView)
##   var board := Board.new(); add_child(board); board.build("ship")
##   board.neighbors(cell)       # ทิศที่เดินไปได้จากช่องนี้
##   Board.tile_pos(cell)        # ตำแหน่งเท้าตัวละครบนช่องในโลก 3D (static)
## มี 2 ด่าน ("desert" / "ship" ดู GameData.STAGES) แต่ละด่านมีผังของตัวเอง

const STEP := 1.1          # ระยะห่างระหว่างช่อง (หน่วยโลก 3D)
const TILE_SIZE := 1.0
const TILE_TOP := 0.2      # ความสูงผิวบนของช่อง
const GRID_CENTER := Vector2(8.5, 4.0) # จุดกึ่งกลางกระดาน (พิกัดกริด)
const NO_TILE := Vector2i(9999, 9999)

const UP := Vector2i(0, -1)
const DOWN := Vector2i(0, 1)
const LEFT := Vector2i(-1, 0)
const RIGHT := Vector2i(1, 0)
const DIRS: Array[Vector2i] = [UP, DOWN, LEFT, RIGHT]

# ช่องปราสาท = โรงจอด Mothership (จุดเริ่มต้น)
const CASTLE_TILE := Vector2i(9, -2)

# ขนาดวงรอบนอก (ทางเดินรอบดาดฟ้ายาน)
const RING_W := 18 # x = 0..17
const RING_H := 11 # y = 0..10
const SPINE_Y := 5 # แกนกลางแนวนอน
const CROSS_X: Array[int] = [6, 12] # ทางเดินแนวตั้งสองเส้น

var stage := GameData.START_STAGE
var layout_seed := 0
var tile_types: Dictionary = {}  # Vector2i -> "shop"/"town"/"mystery"/...
var towns: Dictionary = {}  # Vector2i (ช่องที่บอส/เมืองอยู่) -> รหัสเมือง (key ใน GameData.TOWNS)


## แผนผังกระดาน 90 ช่อง = ทางเดินบนดาดฟ้ายาน (พิกัดกริด x = ขวา, y = ลงมาทางกล้อง)
##
##                    C                    <- โรงจอด Mothership (9,-2) จุดเริ่ม
##                    e                    <- หน้าโรงจอด (9,-1)
##    o-o-o-o-o-o-+-o-+-o-o-+-o-o-o-o-o    <- วงรอบบน y=0
##    |           |           |       |
##    o           o           o       o    <- ทางเดินตั้ง x=6, x=12
##    |           |           |       |
##  T-+-o-o-o-o-o-+-o-o-o-o-o-+-o-o-o-+-T  <- แกนกลาง y=5, T = เมือง (-1,5) (18,5)
##    |           |           |       |
##    o           o           o       o
##    |           |           |       |
##    o-o-o-o-o-o-+-o-o-o-o-o-+-o-o-o-o    <- วงรอบล่าง y=10
##
## วงรอบ 54 + แกนกลาง 16 + ทางเดินตั้ง 16 + ทางขึ้นโรงจอด 2 + เมือง 2 = 90
static func layout(of_stage := GameData.START_STAGE) -> Array[Vector2i]:
	return _ship_layout() if of_stage == "ship" else _desert_layout()


## ช่องเริ่มต้นของด่าน (แพ้แล้วกลับมาที่นี่ / ปุ่มย้ายด่านอยู่ที่นี่)
static func start_tile(of_stage: String) -> Vector2i:
	return GameData.STAGES[of_stage].start


static func _desert_layout() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	# วงรอบนอก 18x11 (54 ช่อง)
	for x in RING_W:
		cells.append(Vector2i(x, 0))
		cells.append(Vector2i(x, RING_H - 1))
	for y in range(1, RING_H - 1):
		cells.append(Vector2i(0, y))
		cells.append(Vector2i(RING_W - 1, y))
	# แกนกลางแนวนอน (16 ช่อง)
	for x in range(1, RING_W - 1):
		cells.append(Vector2i(x, SPINE_Y))
	# ทางเดินแนวตั้ง 2 เส้น บน+ล่างแกนกลาง (16 ช่อง)
	for cx in CROSS_X:
		for y in range(1, RING_H - 1):
			if y != SPINE_Y:
				cells.append(Vector2i(cx, y))
	# ทางขึ้นโรงจอด (2 ช่อง)
	cells.append(Vector2i(CASTLE_TILE.x, -1))
	cells.append(CASTLE_TILE)
	# เมืองซ้าย/ขวา ปลายแกนกลาง (2 ช่อง)
	cells.append(Vector2i(-1, SPINE_Y))
	cells.append(Vector2i(RING_W, SPINE_Y))
	return cells # รวม 90 ช่อง


## แผนผังด่านในยาน 86 ช่อง: สามห้องเชื่อมกัน กับทางเดินห้องเก็บของด้านล่าง
##
##                         C                      <- สะพานเดินเรือ (9,-2) หน้าประตูหกเหลี่ยม
##                         o
##      o-o-o-o     o-o-o-o-o-o-o     o-o-o-o     <- y=0
##      |     |     |           |     |     |
##    T-+     +-o-o-+  โถงกลาง   +-o-o-+     +-T   <- สะพานเชื่อม y=3, T = Crew Deck (-1,3) / Reactor Deck (19,3)
##      |     |     |           |     |     |
##      o-o-+-o     o-o-o-+-o-o-o     o-+-o-o     <- y=6
##          |             |             |
##          o-o-o-o-o-o-o-o-o-o-o-o-o-o-o         <- ห้องเก็บของ y=8
##
## ปีกซ้าย 18 + โถงกลาง 24 + ปีกขวา 18 + สะพานเชื่อม 4 + ทางขึ้น 2 + ทางลง 3 + ห้องเก็บของ 15 + เมือง 2 = 86
static func _ship_layout() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for room: Rect2i in [Rect2i(0, 0, 4, 7), Rect2i(6, 0, 7, 7), Rect2i(15, 0, 4, 7)]:
		for x in range(room.position.x, room.end.x):
			cells.append(Vector2i(x, room.position.y))
			cells.append(Vector2i(x, room.end.y - 1))
		for y in range(room.position.y + 1, room.end.y - 1):
			cells.append(Vector2i(room.position.x, y))
			cells.append(Vector2i(room.end.x - 1, y))
	for x: int in [4, 5, 13, 14]:
		cells.append(Vector2i(x, 3))
	for x: int in [2, 9, 16]:
		cells.append(Vector2i(x, 7))
	for x in range(2, 17):
		cells.append(Vector2i(x, 8))
	cells.append(Vector2i(9, -1))
	cells.append(Vector2i(9, -2))
	cells.append(Vector2i(-1, 3))
	cells.append(Vector2i(19, 3))
	return cells


## กำหนดชนิดของทุกช่อง (board_seed: ตำแหน่งร้าน/บอสของเกมนี้ ดู BoardPlaces, 0 = ตำแหน่งตั้งต้น)
func build(of_stage := GameData.START_STAGE, board_seed := 0) -> void:
	stage = of_stage
	layout_seed = board_seed
	var places := BoardPlaces.pick(stage, board_seed)
	var special: Dictionary = places.special
	towns = places.towns
	for cell in layout(stage):
		# ร้าน บอส และจุดเริ่มเห็นล่วงหน้า ที่เหลือซ่อนไว้ ผลสุ่มตอนหยุด (TileEvents.land)
		tile_types[cell] = special.get(cell, "mystery")


func type_of(cell: Vector2i) -> String:
	return tile_types.get(cell, "empty")


## ช่องที่เมืองรหัสนี้อยู่ในเกมนี้ (NO_TILE = เมืองของด่านอื่น)
func town_cell(id: Vector2i) -> Vector2i:
	var cell: Variant = towns.find_key(id)
	return NO_TILE if cell == null else cell


## ทิศที่เดินไปได้จากช่องนี้ (เฉพาะทิศที่มีช่องอยู่)
func neighbors(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for d in DIRS:
		if tile_types.has(cell + d):
			result.append(d)
	return result


## มีช่องกระดานอยู่ใกล้จุด g (พิกัดกริด) ภายในระยะ dist หรือไม่
func near_tile(g: Vector2, dist: float) -> bool:
	for cell in tile_types:
		if g.distance_to(Vector2(cell)) < dist:
			return true
	return false


## ของที่วางตรงนี้สูงได้กี่เมตรโดยไม่บังช่องเดินที่อยู่ด้านหลัง (กล้องต่ำกว่าเมื่ออยู่แถวบน)
func max_height(gx: float, gy: float, half_width: float) -> float:
	var best := 99.0
	for cell: Vector2i in tile_types:
		if cell.y < gy and absf(cell.x - gx) < half_width / STEP + 0.42:
			best = minf(best, (gy - cell.y - 0.5) * STEP / (2.5 if cell.y <= 0 else 1.75))
	return best


## จุดกึ่งกลางผิวบนของช่อง (ตำแหน่งเท้าตัวละคร)
static func tile_pos(cell: Vector2i) -> Vector3:
	return grid_to_world(Vector2(cell)) + Vector3(0, TILE_TOP, 0)


static func grid_to_world(g: Vector2) -> Vector3:
	return Vector3((g.x - GRID_CENTER.x) * STEP, 0, (g.y - GRID_CENTER.y) * STEP)

