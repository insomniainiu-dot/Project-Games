class_name Board
extends Node3D
## กระดาน: ผังช่อง + ชนิดช่อง + การแปลงพิกัดกริด <-> โลก 3D
##   var board := Board.new(); add_child(board); board.build()
##   board.neighbors(cell)       # ทิศที่เดินไปได้จากช่องนี้
##   Board.tile_pos(cell)        # ตำแหน่งเท้าตัวละครบนช่อง (static)
## มี 2 ด่าน ("desert" / "ship" ดู GameData.STAGES) แต่ละด่านมีผังของตัวเอง: board.build(sand, "ship")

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

# ลำดับหน้าช่องใน art/desert/tiles.png
const TILE_ART: Array[String] = ["castle", "town", "shop", "smithy", "battle", "item", "gold", "trap", "event", "derelict", "empty"]

var stage := GameData.START_STAGE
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


## สร้างช่องทั้งหมด = แผ่นหินแกะสลัก มีสัญลักษณ์และสีเคลือบบอกชนิดช่อง
## (หน้าช่องวาดด้วย scripts/tools/gen_board_tiles.gd ใช้วัสดุก้อนเดียวร่วมกันทุกช่อง)
func build(sand := Color(0.85, 0.65, 0.42), of_stage := GameData.START_STAGE) -> void:
	stage = of_stage
	var in_ship := stage == "ship"
	var special: Dictionary = GameData.STAGES[stage].special
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = TILE_SHADER
	var art := "res://art/ship/" if in_ship else "res://art/desert/"
	m.set_shader_parameter("tiles", load(art + "tiles.png"))
	m.set_shader_parameter("tiles_n", load(art + "tiles_n.png"))
	m.set_shader_parameter("wall", load("res://art/ship/hull.png" if in_ship else "res://art/desert/citadel.png"))
	if in_ship: # ขอบช่องเป็นแผ่นโลหะ ผิวมันขึ้น ทรายเหลือแค่คราบบาง ๆ
		m.set_shader_parameter("side", Vector4(64, 130, 64, 16))
		m.set_shader_parameter("dust", 0.35)
	m.set_shader_parameter("sand", sand)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(TILE_SIZE, TILE_TOP + 0.3, TILE_SIZE) # ฝังลงทราย 0.3
	var k := 0
	for cell in layout(stage):
		# ชนิดช่อง: ช่องพิเศษตาม GameData ที่เหลือวนตามรูปแบบ
		var type: String
		if special.has(cell):
			type = special[cell]
		else:
			type = GameData.TILE_PATTERN[k % GameData.TILE_PATTERN.size()]
			k += 1
		tile_types[cell] = type
		var tile := MeshInstance3D.new()
		tile.mesh = mesh
		tile.material_override = m
		tile.position = tile_pos(cell) - Vector3(0, mesh.size.y * 0.5, 0)
		add_child(tile)
		tile.set_instance_shader_parameter("kind", float(TILE_ART.find(type)))
		tiles[cell] = tile


## ให้ช่องพวกนี้เรืองแสงเต้นเป็นจังหวะ (ทางที่เลือกได้) ส่ง [] = ปิดทั้งหมด
func highlight(cells: Array[Vector2i]) -> void:
	for cell in tiles:
		tiles[cell].set_instance_shader_parameter("pulse", 1.0 if cells.has(cell) else 0.0)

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


## ของที่วางตรงนี้สูงได้กี่เมตรโดยไม่บังช่องเดินที่อยู่ด้านหลัง (กล้องต่ำกว่าเมื่ออยู่แถวบน)
func max_height(gx: float, gy: float, half_width: float) -> float:
	var best := 99.0
	for cell: Vector2i in tiles:
		if cell.y < gy and absf(cell.x - gx) < half_width / STEP + 0.42:
			best = minf(best, (gy - cell.y - 0.5) * STEP / (2.5 if cell.y <= 0 else 1.75))
	return best


## จุดกึ่งกลางผิวบนของช่อง (ตำแหน่งเท้าตัวละคร)
static func tile_pos(cell: Vector2i) -> Vector3:
	return grid_to_world(Vector2(cell)) + Vector3(0, TILE_TOP, 0)


static func grid_to_world(g: Vector2) -> Vector3:
	return Vector3((g.x - GRID_CENTER.x) * STEP, 0, (g.y - GRID_CENTER.y) * STEP)


const TILE_SHADER := """
shader_type spatial;
uniform sampler2D tiles : source_color, filter_nearest;
uniform sampler2D tiles_n : filter_nearest;
uniform sampler2D wall : source_color, filter_nearest;
uniform vec3 sand : source_color;
uniform vec4 side = vec4(16.0, 106.0, 54.0, 16.0); // ลายขอบช่องในภาพ wall
uniform float dust = 0.8;
instance uniform float kind = 10.0;
instance uniform float pulse = 0.0;
varying vec3 lp;
varying vec3 ln;
varying vec3 wp;
varying flat vec2 tile_id;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
""" + DesertKit.BRUSH + """
void vertex() { lp = VERTEX; ln = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; tile_id = floor(MODEL_MATRIX[3].xz * 3.0); }
void fragment() {
	vec3 a = abs(ln);
	vec2 g = floor(wp.xz * 48.0) / 48.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (a.y > 0.6) {
		ivec2 p = ivec2(clamp(floor((lp.xz + 0.5) * 48.0), vec2(0.0), vec2(47.0))) + ivec2(int(kind + 0.5) * 48, 0);
		vec3 c = texelFetch(tiles, p, 0).rgb;
		cel = vec2(p);
		LIGHT_VERTEX = (VIEW_MATRIX * MODEL_MATRIX * vec4((floor(lp.x * 48.0) + 0.5) / 48.0, lp.y, (floor(lp.z * 48.0) + 0.5) / 48.0, 1.0)).xyz;
		vec3 n = texelFetch(tiles_n, p, 0).rgb;
		float glow = n.b;
		float tone = 0.86 + 0.26 * hash(tile_id + 3.0); // แต่ละแผ่นเก่าไม่เท่ากัน
		c *= mix(tone, 1.0, step(0.05, glow));
		// ทรายปลิวมาเกาะตามขอบ
		float edge = max(abs(lp.x), abs(lp.z)) * 2.0;
		float drift = smoothstep(0.5, 0.72, vnoise(g * 3.1) * 0.62 + edge * 0.36) * step(glow, 0.05);
		c = mix(c, sand * (0.88 + 0.12 * hash(g)), drift * dust);
		vec2 s = (n.rg * 2.0 - 1.0) * (1.0 - drift * 0.7) * 0.3;
		NORMAL = normalize((VIEW_MATRIX * vec4(s.x, 1.0, s.y, 0.0)).xyz);
		ALBEDO = c;
		float beat = 0.5 + 0.5 * sin(TIME * 5.0);
		EMISSION = c * glow * (0.55 + pulse * (0.8 + 2.2 * beat)) + vec3(1.0, 0.75, 0.3) * pulse * step(0.86, edge) * (0.5 + 1.2 * beat);
	} else {
		vec2 m = vec2((a.x > a.z ? lp.z : lp.x) + 0.5, 0.25 - lp.y);
		vec2 q = floor(m * 48.0);
		cel = q;
		vec3 c = texelFetch(wall, ivec2(side.xy + mod(q, side.zw)), 0).rgb;
		ALBEDO = mix(c * 1.15, sand * dust, smoothstep(0.12, 0.0, wp.y + (vnoise(g * 6.0) - 0.5) * 0.1));
	}
}
"""