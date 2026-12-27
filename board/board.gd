class_name Board
extends Node3D
## กระดาน: ผังช่อง + ชนิดช่อง + การแปลงพิกัดกริด <-> โลก 3D
##   var board := Board.new(); add_child(board); board.build(rng)
##   board.neighbors(cell)       # ทิศที่เดินไปได้จากช่องนี้
##   Board.tile_pos(cell)        # ตำแหน่งเท้าตัวละครบนช่อง (static)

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

var tiles: Dictionary = {}       # Vector2i -> MeshInstance3D
var tile_types: Dictionary = {}  # Vector2i -> "battle"/"gold"/...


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
static func layout() -> Array[Vector2i]:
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


## สร้างช่องทั้งหมด = แผ่นพื้นเหล็กยกนูน + แผงไฟสีตามชนิดช่องฝังตรงกลาง
## (rng ใช้ย้อมสีแผ่นเหล็กนิด ๆ ให้ดูไม่ซ้ำกัน)
func build(rng: RandomNumberGenerator) -> void:
	var k := 0
	var glow_cache := {} # type -> material (ใช้ร่วมกัน ไม่สร้าง 90 อัน)
	for cell in layout():
		# ชนิดช่อง: ช่องพิเศษตาม GameData ที่เหลือวนตามรูปแบบ
		var type: String
		if GameData.SPECIAL_TILES.has(cell):
			type = GameData.SPECIAL_TILES[cell]
		else:
			type = GameData.TILE_PATTERN[k % GameData.TILE_PATTERN.size()]
			k += 1
		tile_types[cell] = type
		var type_color: Color = GameData.TILE_TYPES[type].color
		var tint := rng.randf_range(0.9, 1.05)
		var plate := Color(0.62, 0.66, 0.7).lerp(type_color, 0.22) * tint
		plate.a = 1.0
		var tile := MeshFactory.box(Vector3(TILE_SIZE, TILE_TOP, TILE_SIZE), tile_pos(cell) - Vector3(0, TILE_TOP / 2.0, 0), MeshFactory.ship_mat("metal_plate", plate))
		add_child(tile)
		tiles[cell] = tile
		if not glow_cache.has(type):
			var c := type_color
			c.a = 1.0
			glow_cache[type] = MeshFactory.glow_mat(c * 0.6, 0.35)
		var lamp := MeshFactory.box(Vector3(0.5, 0.012, 0.5), tile_pos(cell) + Vector3(0, 0.004, 0), glow_cache[type])
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tile.add_child(lamp)
		lamp.position = Vector3(0, TILE_TOP / 2.0 + 0.004, 0)


func type_of(cell: Vector2i) -> String:
	return tile_types.get(cell, "empty")


## ทิศที่เดินไปได้จากช่องนี้ (เฉพาะทิศที่มีช่องอยู่)
func neighbors(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for d in DIRS:
		if tiles.has(cell + d):
			result.append(d)
	return result


## มีช่องกระดานอยู่ใกล้จุด g (พิกัดกริด) ภายในระยะ dist หรือไม่
func near_tile(g: Vector2, dist: float) -> bool:
	for cell in tiles:
		if g.distance_to(Vector2(cell)) < dist:
			return true
	return false


## จุดกึ่งกลางผิวบนของช่อง (ตำแหน่งเท้าตัวละคร)
static func tile_pos(cell: Vector2i) -> Vector3:
	return grid_to_world(Vector2(cell)) + Vector3(0, TILE_TOP, 0)


static func grid_to_world(g: Vector2) -> Vector3:
	return Vector3((g.x - GRID_CENTER.x) * STEP, 0, (g.y - GRID_CENTER.y) * STEP)
