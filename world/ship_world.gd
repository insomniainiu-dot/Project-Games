class_name ShipWorld
extends FlightKit
## ด่าน 2: ในยานที่กำลังบินกลางคืน — สะพานเดินเรือหน้ากระจกกว้าง โถงกังหันกลางลำ ปีกซ้ายสวนกับห้องลูกเรือ ปีกขวาห้องเครื่อง ด้านหน้าคลังสินค้า
## (คนละหน้าตากับ hideout ซึ่งอยู่ที่ world/mothership_hall.gd)
## ใช้แบบเดียวกับ DesertWorld:  world.build(board); world.follow(witch); world.set_choosing(true)
## พิกัดของตกแต่งในไฟล์นี้เป็นพิกัดกริดกระดาน (1 ช่อง = Board.STEP)

static var mood_name := "night" # night / storm / dawn (ในเกมกด F8 เพื่อดูโทนอื่น)

const BACK := -8.9    # ผนังหลัง (เมตร)
const MID := 9.0      # กลางโถง (พิกัดกริด x)
const WING_X := 6.2   # ปีกเริ่มห่างจากกลางโถงกี่เมตร
const SIDE := 13.4    # ผนังข้างห่างจากกลางโถงกี่เมตร
const FRONT := 8.6    # ขอบหน้าของดาดฟ้า
const WELL := 1.7        # ครึ่งความกว้างช่องกังหันกลางโถง

var _cam: BoardCamera
var _board: Board
var _overhead: Node3D


func build(board: Board) -> void:
	_board = board
	px = PIXEL # พิกเซลเท่าตัวละครในเกม
	haze = 0.3
	setup_flight(mood_name)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	_find_stands(board)
	_build_environment()
	_cam = BoardCamera.new()
	add_child(_cam)
	_cam.setup(mood.lamps)
	_cam.limits = Vector2(-8.0, 9.1)
	_cam.map_center = Vector3(0.55, 0, -1.2)
	_build_deck()
	_build_back()
	_build_center()
	_build_garden_wing()
	_build_engine_wing()
	_build_cargo()
	_build_lamps()
	_build_stands()
	_build_dust()
	_build_post_fx()


func follow(target: Node3D) -> void:
	_cam.follow(target)


func set_choosing(on: bool) -> void:
	_cam.set_choosing(on)


func _process(delta: float) -> void:
	flicker()
	_run_machines(delta)
	_overhead.visible = not _cam.map_view # มองจากบนทั้งกระดาน: คานเพดานจะบัง
	env.volumetric_fog_enabled = not _cam.map_view


# ================================================================ ตัวช่วยวางของ
static func _w(gx: float, gy: float, y := 0.0) -> Vector3:
	return Board.grid_to_world(Vector2(gx, gy)) + Vector3(0, y, 0)


## วางของโดยย่อให้ไม่บังช่องเดิน
func _put(n: String, gx: float, gy: float, flip := 1.0, grow := 1.0) -> MeshInstance3D:
	var tex: Texture2D = load("res://art/ship/%s.png" % n)
	var limit := _board.max_height(gx, gy, tex.get_width() * px * grow * 0.5)
	var p := _ship_prop(n, _w(gx, gy), flip, minf(grow, maxf(limit, 0.2) / (tex.get_height() * px)))
	p.visible = _standing or not _taken(gx, gy, tex.get_width() * px * grow * 0.4)
	return p


func _pylon(gx: float, gy: float) -> void:
	if _taken(gx, gy):
		return
	var l := _put("lantern", gx, gy)
	_light(l.position + Vector3(0, (l.mesh as QuadMesh).size.y * 0.86, 0.3), MINT.lerp(LAMP, 0.35), 1.3, 3.4)


## แผ่นพื้นคลุมช่องกริด (x0,y0)-(x1,y1) ยกสูง top เมตร
func _plate(x0: float, y0: float, x1: float, y1: float, top: float, region: Rect2, gloss := 0.45) -> MeshInstance3D:
	var a := _w(x0, y0)
	var b := _w(x1, y1)
	return _hull(Vector3(b.x - a.x, top + 0.1, b.z - a.z), Vector3((a.x + b.x) * 0.5, (top - 0.1) * 0.5, (a.z + b.z) * 0.5), region, gloss)


## ตะแกรงพื้นมีไฟใต้พื้น
func _grate(gx: float, gy: float, across := true) -> void:
	var g := _hull(Vector3(64, 0, 32) * px + Vector3(0, 0.05, 0), _w(gx, gy, 0.02), GRATE, 0.5)
	if not across:
		g.rotation_degrees.y = 90
	_light(_w(gx, gy, 0.25), EMBER if gx > MID + 5.0 else MINT, 0.5, 1.5)


## ห้องย่อยมีประตูเรืองแสง ป้ายชื่อ ท่อบนหลังคา
func _module(gx: float, gy: float, w: float, h: float, title: String, glow: Color) -> void:
	var p := _w(gx, gy)
	var d := 1.4
	var front := p.z + d * 0.5
	_hull(Vector3(w, h, d), p + Vector3(0, h * 0.5, 0), PANEL)
	_hull(Vector3(w + 0.14, 18 * px, d + 0.14), p + Vector3(0, h, 0), TRIM)
	_hull(Vector3(w + 0.1, 0.24, d + 0.1), p + Vector3(0, 0.1, 0), MONO)
	_hull(Vector3(w * 0.6, 0.42, d * 0.6), p + Vector3(-w * 0.1, h + 0.36, -0.15), GREEBLE)
	for s: float in [-1.0, 1.0]:
		_hull(Vector3(0.2, h + 0.1, 0.22), Vector3(p.x + s * (w * 0.5 - 0.02), h * 0.5, front), RIB)
		_strip(Vector3(0.035, 0.95, 0.03), Vector3(p.x + s * 0.4, 0.72, front + 0.07), 1.8, glow)
	_hull(Vector3(0.94, 1.36, 0.12), Vector3(p.x, 0.68, front), MONO)
	_box(Vector3(0.7, 1.12, 0.03), Vector3(p.x, 0.62, front + 0.06), _dark_metal)
	_strip(Vector3(0.7, 0.035, 0.03), Vector3(p.x, 1.24, front + 0.07), 2.0, glow)
	_strip(Vector3(0.02, 1.08, 0.03), Vector3(p.x, 0.62, front + 0.075), 0.7, glow)
	_light(Vector3(p.x, 0.95, front + 0.7), glow, 1.5, 3.0)
	if title != "":
		_label(Vector3(p.x, h - 0.02, front + 0.2), title, 24)


## กำแพงเตี้ยกั้นห้อง วิ่งตามแนวลึก: ยิ่งใกล้ช่องที่อยู่ด้านหลังยิ่งเตี้ย
func _bulkhead(gx: float, y0: float, y1: float, tall: float) -> void:
	var n := roundi((y1 - y0) / 0.62)
	for i in n:
		var gy := lerpf(y0, y1, (i + 0.5) / n)
		var h := clampf(_board.max_height(gx, gy - 0.3, 0.1), 0.2, tall)
		_hull(Vector3(0.34, h, (y1 - y0) / n * Board.STEP), _w(gx, gy, h * 0.5), GREEBLE if i % 3 == 1 else PANEL)
		_hull(Vector3(0.44, 0.07, (y1 - y0) / n * Board.STEP), _w(gx, gy, h), MONO, 0.5)
		_strip(Vector3(0.02, 0.03, 0.3), _w(gx, gy, h * 0.6) + Vector3(-0.18 if gx > MID else 0.18, 0, 0), 1.3, MINT)


# ================================================================ ดาดฟ้า
func _build_deck() -> void:
	var c := _w(MID, 0).x
	var h := _w(MID, 3) # พื้นสี่ชิ้นเว้นช่องกังหัน
	for q: Rect2 in [Rect2(c - SIDE, BACK, SIDE * 2.0, h.z - WELL - BACK), Rect2(c - SIDE, h.z + WELL, SIDE * 2.0, FRONT - h.z - WELL),
			Rect2(c - SIDE, h.z - WELL, SIDE - WELL, WELL * 2.0), Rect2(c + WELL, h.z - WELL, SIDE - WELL, WELL * 2.0)]:
		_hull(Vector3(q.size.x, 0.5, q.size.y), Vector3(q.get_center().x, -0.25, q.get_center().y), DECK, 0.5)
	# ขอบหน้า: แถบเตือน ไฟ แล้วตกลงไปเป็นห้องเครื่องมืด ๆ ด้านล่าง
	_hull(Vector3(SIDE * 2.0, 18 * px, 0.3), Vector3(c, -0.1, FRONT + 0.1), TRIM)
	_strip(Vector3(SIDE * 2.0, 0.03, 0.03), Vector3(c, 0.1, FRONT + 0.2), 1.2, MINT)
	_hull(Vector3(SIDE * 2.0, 0.5, 8.0), Vector3(c, -2.4, FRONT + 4.0), GREEBLE)
	# พื้นห้องคนละลาย
	_plate(-0.62, -0.62, 3.62, 6.62, 0.05, PANEL, 0.4)
	_plate(14.38, -0.62, 18.62, 6.62, 0.05, PANEL, 0.4)
	_plate(1.3, 7.42, 16.7, 8.66, 0.05, MONO, 0.35)
	for y: float in [2.42, 3.58]: # สะพานเชื่อมสามห้อง มีไฟขอบทาง
		_strip(Vector3(2.2, 0.03, 0.04), _w(4.5, y, 0.03), 1.4, MINT)
		_strip(Vector3(2.2, 0.03, 0.04), _w(13.5, y, 0.03), 1.4, MINT)
	for q: Array in [[4.5, 0.4], [4.5, 5.4], [13.5, 0.4], [13.5, 5.4]]:
		_grate(q[0], q[1], false)
	for x: float in [0.4, 5.9, 12.1, 17.6]:
		_grate(x, 7.35)
	# เส้นไฟรอบห้อง
	for q: Array in [[-0.62, 3.62], [5.38, 12.62], [14.38, 18.62]]:
		for y: float in [-0.62, 6.62]:
			_strip(_w(q[1], 0).x * Vector3.RIGHT - _w(q[0], 0).x * Vector3.RIGHT + Vector3(0, 0.02, 0.03), _w((q[0] + q[1]) * 0.5, y, 0.06), 0.55)


# ================================================================ ผนังหลัง: กระจกสะพานเดินเรือตรงกลาง สองปีกเป็นช่องหน้าต่างกลม
func _build_back() -> void:
	var root := _node(Vector3(_w(MID, 0).x, 0, BACK - WALL_Z))
	_into = root
	_windscreen(0.0, 5.6, 1.05, 4.7, WALL_Z, WING_X)
	_sky(Vector3(0, -14.2, -66), Vector2(110, 23))
	for s: float in [-1.0, 1.0]:
		_wing_wall(s)
	_overhead = _node(Vector3.ZERO)
	_into = _overhead
	for z: float in [WALL_Z + 0.9, WALL_Z + 3.4]: # โครงโค้งของลำตัวยาน
		_arch(Vector3(0, 0.6, z), Vector2(SIDE - 0.2, 5.7), 0.0, PI, 26, 0.42, 0.6, MONO)
		_arch(Vector3(0, 0.6, z + 0.32), Vector2(SIDE - 0.42, 5.48), 0.0, PI, 26, 0.1, 0.1, STEP_TEX)
	_cable(Vector3(-11.5, 4.9, -4.6), Vector3(-3.2, 5.9, -4.6), 0.7, 0.05)
	_cable(Vector3(2.4, 5.9, -4.5), Vector3(11.4, 4.8, -4.5), 0.8, 0.05)
	for g in _overhead.get_children(): # ไม่ให้บังแสงจันทร์ที่ลอดหน้าต่าง
		if g is GeometryInstance3D:
			_no_shadow(g)
	_into = self


## พิกัดในฟังก์ชันนี้นับจากกลางกระจก
func _wing_wall(s: float) -> void:
	var w := SIDE - WING_X
	var mid := s * (WING_X + w * 0.5)
	var r := 0.92
	var eye := 3.35
	_hull(Vector3(w, eye - r + 0.1, 0.4), Vector3(mid, (eye - r - 0.1) * 0.5, WALL_Z - 0.2), PANEL)
	_hull(Vector3(w, 9.4 - eye - r, 0.4), Vector3(mid, (9.4 + eye + r) * 0.5, WALL_Z - 0.2), PANEL)
	var eyes := [WING_X + 1.75, WING_X + 4.95]
	var edges := [WING_X, eyes[0] - r, eyes[0] + r, eyes[1] - r, eyes[1] + r, SIDE]
	for i in 3:
		var a: float = edges[i * 2]
		var b: float = edges[i * 2 + 1]
		_hull(Vector3(b - a, r * 2.0, 0.4), Vector3(s * (a + b) * 0.5, eye, WALL_Z - 0.2), PANEL)
	for x: float in eyes:
		_porthole(Vector3(s * x, eye, WALL_Z), r)
		_light(Vector3(s * x, 1.6, WALL_Z + 1.2), LAMP if s < 0.0 else EMBER, 1.0, 2.8)
	_hull(Vector3(w, 0.8, 0.26), Vector3(mid, 1.75, WALL_Z + 0.1), CONDUIT)
	_hull(Vector3(w, 0.7, 0.24), Vector3(mid, 0.35, WALL_Z + 0.1), RIB)
	for x: float in [WING_X + 0.15, WING_X + 3.35, SIDE - 0.2]: # ซี่โครงโค้งแนบผนัง
		_hull(Vector3(0.34, 5.2, 0.5), Vector3(s * x, 2.6, WALL_Z + 0.2), MONO)
		_strip(Vector3(0.04, 1.3, 0.02), Vector3(s * x, 1.5, WALL_Z + 0.47), 1.4, MINT if s < 0.0 else EMBER)
	# ผนังข้าง
	var rest := FRONT - BACK - 9.0
	_hull(Vector3(0.5, 5.4, 9.0), Vector3(s * (SIDE + 0.1), 2.7, WALL_Z + 4.3), PANEL)
	_hull(Vector3(0.5, 2.6, rest), Vector3(s * (SIDE + 0.1), 1.3, WALL_Z + 8.8 + rest * 0.5), PANEL)
	_hull(Vector3(0.6, 18 * px, rest), Vector3(s * (SIDE + 0.1), 2.6, WALL_Z + 8.8 + rest * 0.5), TRIM)
	_hull(Vector3(0.6, 18 * px, 9.0), Vector3(s * (SIDE + 0.1), 2.6, WALL_Z + 4.3), TRIM)


# ================================================================ กลางลำ: บ่อกังหันกับไจโรนำร่อง สะพานเดินเรืออยู่หน้ากระจก
func _build_center() -> void:
	var c := _w(MID, 3)
	_turbine(c, WELL)
	_gyroscope(c + Vector3(0, 0.62, 0), 0.5)
	for q: Array in [[7.0, 1.0], [11.0, 1.0], [7.0, 5.0], [11.0, 5.0]]: # ไฟพื้นสี่มุม
		_hull(Vector3(0.3, 0.14, 0.3), _w(q[0], q[1], 0.06), MONO)
		_strip(Vector3(0.14, 0.03, 0.14), _w(q[0], q[1], 0.14), 1.8, MINT)
	var wide := 96 * px
	for i in 3: # แผงบังคับหน้ากระจก
		var x := (i - 1) * (wide + 0.04)
		_ship_prop("dash", Vector3(_w(MID, 0).x + x, 0.0, BACK + 0.95))
		_light(Vector3(_w(MID, 0).x + x, 0.95, BACK + 1.5), MINT, 0.9, 1.9)
	for s: float in [-1.0, 1.0]:
		_put("seat", MID + s * 1.25, -2.2, s)
		_put("dash", MID + s * 3.6, -1.6, s, 0.8)
		_light(_w(MID + s * 3.6, -1.2, 0.7), MINT, 0.7, 1.7)
		_strip(Vector3(0.03, 0.03, 2.1), _w(MID + s * 0.6, -1.5, 0.03), 1.6, MINT)


# ================================================================ ปีกซ้าย: สวนในยานกับห้องลูกเรือ
func _build_garden_wing() -> void:
	var c := _w(2.0, -1.9)
	_hoop(c + Vector3(0, 0.06, 0), 0.95, 0.5, 0.14, 20, STEP_TEX)
	_ship_prop("garden", c + Vector3(0, 0.08, 0))
	_light(c + Vector3(0, 1.2, 0.9), MINT, 2.4, 3.8)
	_beam(c + Vector3(0, 0.3, -0.1), 5.6, 0.6, 1.4, MINT, 0.16)
	_put("bunk", -0.4, -1.7)
	_light(_w(-0.4, -1.2, 1.0), LAMP, 0.9, 2.2)
	_put("planter", 4.0, -1.2)
	for i in 4: # แปลงผักกลางห้อง ไฟปลูกสีม่วงอ่อน
		var y := 1.7 + i * 1.12
		_put("planter", 1.5, y, 1.0 if i % 2 == 0 else -1.0)
		_light(_w(1.5, y + 0.5, 0.8), PINK if i % 2 == 0 else MINT, 0.75, 1.8)
	_town(-1.0, Vector2i(-1, 3), MINT)


# ================================================================ ปีกขวา: ห้องเครื่อง เฟืองกับลูกสูบ
func _build_engine_wing() -> void:
	_module(14.7, -2.2, 1.9, 1.7, "ARMORY" if _board.type_of(Vector2i(15, 0)) == "smithy" else "", LAMP)
	var z := BACK + 0.75
	for q: Array in [[16.55, 1.25, 0.95, 0.7], [18.05, 1.75, 0.62, -1.07], [18.55, 0.75, 0.42, 1.55]]: # เฟืองขบกัน
		_gear(Vector3(_w(q[0], 0).x, q[1], z), q[2], q[3], Color(1.6, 1.05, 0.75) if q[2] < 0.7 else Color(1.1, 1.15, 1.2))
	_hot_light(Vector3(_w(17.3, 0).x, 1.2, z + 1.0), 1.7, 3.4)
	_put("pump", 19.2, -1.3)
	_pistons(_w(16.5, 2.0))
	_put("pump", 16.5, 3.4)
	_hot_light(_w(16.5, 3.9, 0.6), 0.9, 2.2)
	_pistons(_w(16.5, 4.9))
	_town(1.0, Vector2i(19, 3), EMBER)


func _hot_light(at: Vector3, energy: float, radius: float) -> void:
	var l := _light(at, EMBER, energy, radius)
	l.set_meta("e", l.light_energy)
	_flames.append(l)


## ทางเข้าดาดฟ้าที่ถูกยึด ("เมือง" ของด่านนี้)
func _town(side: float, cell: Vector2i, glow: Color) -> void:
	var x := float(cell.x)
	_module(x + side * 1.55, 1.15, 2.1, 1.75, String(GameData.TOWNS[_board.towns[cell]].name).to_upper() if _board.towns.has(cell) else "", glow)
	_module(x + side * 1.9, 4.95, 1.7, 1.2, "", glow)
	_hull(Vector3(0.5, 2.6, 0.5), _w(x + side * 2.6, 3.0, 1.3), RIB)
	_plate(x - 0.62, 2.38, x + 0.62, 3.62, 0.05, MONO)
	_pylon(x + side * 0.95, 2.3)
	_pylon(x + side * 0.95, 4.1)
	_put("cargo", x + side * 1.3, 6.4, side)


# ================================================================ ห้องเก็บของด้านหน้า
func _build_cargo() -> void:
	for x: float in [4.5, 13.5]:
		_bulkhead(x, -0.9, 2.2, 0.8)
		_bulkhead(x, 3.9, 6.5, 0.8)
	_put("cargo", 4.1, 7.1)
	_put("planter", 5.1, 7.0)
	_put("cargo", 13.9, 7.1, -1.0)
	_put("planter", 12.95, 7.0, -1.0)
	_put("pump", 7.4, 10.3)
	_put("pump", 10.6, 10.3, -1.0)
	_put("cargo", 9.05, 10.2)
	if _board.type_of(Vector2i(9, 8)) == "shop":
		_label(_w(9.05, 10.5, 0.85), "SUPPLY", 24)
	_put("cargo", 2.4, 10.4, -1.0)
	_put("planter", 3.6, 10.3)
	_put("pump", 15.4, 10.9)
	_put("cargo", 0.3, 8.7)
	_put("pump", 17.6, 8.6)
	_put("cargo", 18.9, 8.4, -1.0)
	for r: Array in [[0.09, 7.0], [0.06, 7.13]]: # ท่อเดินตามพื้น
		for q: Array in [[2.55, 8.45], [9.55, 15.45]]:
			_box(Vector3((q[1] - q[0]) * Board.STEP, r[0], r[0]), _w((q[0] + q[1]) * 0.5, r[1], r[0] * 0.5), _dark_metal)


# ================================================================ ร้านและเมืองที่สุ่มที่ได้
var _standing := false # กำลังวางของของแผงร้านเอง


func _build_stands() -> void:
	_standing = true
	for cell: Vector2i in _board.tile_types:
		var type := _board.type_of(cell)
		if not type in ["shop", "smithy", "town"] or BoardPlaces.has_own_scenery("ship", cell, type):
			continue
		var at := BoardPlaces.stand("ship", cell)
		if type == "town":
			_deck_gate(at.x, at.y, GameData.TOWNS[_board.towns[cell]].name)
			continue
		var p := _put("cargo" if type == "shop" else "suits", at.x, at.y)
		var h := (p.mesh as QuadMesh).size.y
		var front := BoardPlaces.in_front("ship", cell)
		_light(p.position + Vector3(0, h * 0.8, 0.7), MINT if type == "shop" else LAMP, 1.4, 2.8)
		_label(p.position + Vector3(0, h * 0.7 if front else (h + 0.14 if type == "shop" else h * 0.9), 0.33 if front else 0.06), "SUPPLY" if type == "shop" else "ARMORY", 24)
	_standing = false


## กรอบประตูดาดฟ้าหลังบอส
func _deck_gate(gx: float, gy: float, title: String) -> void:
	var p := _w(gx, gy)
	var glow := EMBER if gx > MID else MINT
	for s: float in [-1.0, 1.0]:
		_hull(Vector3(0.36, 1.9, 0.4), p + Vector3(s * 0.98, 0.95, 0), RIB)
		_hull(Vector3(0.5, 0.22, 0.52), p + Vector3(s * 0.98, 0.11, 0), MONO)
		_strip(Vector3(0.035, 1.3, 0.03), p + Vector3(s * 0.78, 0.95, 0.2), 1.8, glow)
		_light(p + Vector3(s * 0.9, 1.0, 0.6), glow, 1.0, 2.2)
	_hull(Vector3(2.4, 18 * px, 0.5), p + Vector3(0, 1.98, 0), TRIM)
	_strip(Vector3(1.5, 0.03, 0.03), p + Vector3(0, 1.72, 0.2), 1.8, glow)
	_label(p + Vector3(0, 1.98, 0.3), title.to_upper(), 26)


func _build_lamps() -> void:
	for g: Vector2 in [Vector2(-0.8, -0.7), Vector2(3.8, -0.7), Vector2(5.35, -0.7), Vector2(12.65, -0.7), Vector2(18.8, -0.7),
			Vector2(3.75, 6.3), Vector2(5.4, 6.4), Vector2(12.6, 6.4), Vector2(14.25, 6.3), Vector2(-0.75, 6.6), Vector2(18.75, 6.6),
			Vector2(1.3, 8.1), Vector2(16.75, 8.1)]:
		_pylon(g.x, g.y)
	# แสงนุ่มจากเพดาน (มองไม่เห็นตัวโคม) ให้อ่านช่องออกทุกห้อง
	for q: Array in [[1.5, 1.5, LAMP], [1.5, 5.0, MINT], [16.5, 1.5, LAMP], [16.5, 5.0, EMBER], [5.5, 8.0, LAMP], [9.0, 8.0, LAMP], [12.5, 8.0, LAMP], [9.0, 5.6, LAMP]]:
		var o := OmniLight3D.new()
		o.position = _w(q[0], q[1], 3.0)
		o.light_color = q[2]
		o.light_energy = 1.1 * float(mood.lamps)
		o.omni_range = 5.0
		o.light_volumetric_fog_energy = 0.0
		add_child(o)
