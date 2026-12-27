class_name Scenery
extends Node3D
## ของตกแต่งรอบกระดาน = ดาดฟ้าในยานอวกาศ:
##   ผนังลำยาน (หลังสูง/ข้าง/ขอบหน้าเตี้ย), โรงจอด Mothership (ช่องปราสาท), โมดูล ARMORY/CREW,
##   เครื่องจักรในช่องว่างระหว่างทางเดิน, ไฟพื้น, ไฟฉุกเฉินแดง, ลัง/ถังกระจาย, ฝุ่นลอย
## ไม่ยุ่งกับระบบเกมเลย มีหน้าที่สร้างฉากอย่างเดียว
##   var scenery := Scenery.new(); add_child(scenery); scenery.build(board, rng)
## พิกัดในไฟล์นี้เป็นพิกัดกริดกระดาน (Board.grid_to_world แปลงเป็นโลก 3D, 1 ช่อง = Board.STEP)

# ขอบเขตลำยาน (พิกัดกริด)
const HULL_LEFT := -3.5
const HULL_RIGHT := 20.5
const HULL_BACK := -6.6
const HULL_FRONT := 12.0

var _torches: Array[OmniLight3D] = [] # ไฟที่กะพริบนิด ๆ (ไฟลงจอด + เตา fabricator)
var _beacons: Array[OmniLight3D] = [] # ไฟแดงกะพริบช้า (เสาอากาศ Mothership + ไฟฉุกเฉินผนัง)
var _time := 0.0
var _rng: RandomNumberGenerator
var _board: Board

var _hull: Material
var _trim: Material
var _hazard: Material
var _pipe: Material
var _grate: Material


## rng ใช้ต่อจากที่ Board ใช้ไปแล้ว ของตกแต่งจะอยู่ที่เดิมทุกครั้ง
func build(board: Board, rng: RandomNumberGenerator) -> void:
	_board = board
	_rng = rng
	load_materials()
	_build_hull()
	_build_castle()
	_build_props()
	_build_motes()


## วัสดุที่ helper ใช้ร่วมกัน (แล็บใน tools/ เรียกเองได้โดยไม่ต้อง build ทั้งยาน)
func load_materials() -> void:
	_hull = load("res://art/materials/mat_wall.tres")
	_trim = load("res://art/materials/mat_trim.tres")
	_hazard = load("res://art/materials/mat_hazard.tres")
	_pipe = load("res://art/materials/mat_pipe.tres")
	_grate = MeshFactory.ship_mat("floor_grate", Color(0.7, 0.75, 0.78), 0.55)


func _process(delta: float) -> void:
	_time += delta
	for i in _torches.size():
		_torches[i].light_energy = 1.6 + sin(_time * 9.0 + i * 2.0) * 0.25 + sin(_time * 23.0 + i) * 0.15
	for i in _beacons.size():
		_beacons[i].light_energy = 2.2 * pow(0.5 + 0.5 * sin(_time * 2.2 + i * 1.7), 3.0)


static func _w(gx: float, gy: float) -> Vector3:
	return Board.grid_to_world(Vector2(gx, gy))


func _add(node: Node3D) -> Node3D:
	add_child(node)
	return node


# ================================================================ ลำยาน
func _build_hull() -> void:
	var s := Board.STEP
	var width := (HULL_RIGHT - HULL_LEFT) * s
	var depth := (HULL_FRONT - HULL_BACK) * s
	var mid_x := (HULL_LEFT + HULL_RIGHT) / 2.0
	var mid_y := (HULL_BACK + HULL_FRONT) / 2.0
	var back_h := 4.5
	var side_h := 3.2

	# ผนังหลัง (สูง) + ผนังข้าง + ขอบหน้าเตี้ย (ไม่บังกล้อง)
	var back := _w(mid_x, HULL_BACK)
	_add(MeshFactory.box(Vector3(width, back_h, 0.6), back + Vector3(0, back_h / 2.0, 0), _hull))
	for gx in [HULL_LEFT, HULL_RIGHT]:
		_add(MeshFactory.box(Vector3(0.6, side_h, depth), _w(gx, mid_y) + Vector3(0, side_h / 2.0, 0), _hull))
	_add(MeshFactory.box(Vector3(width, 0.5, 0.5), _w(mid_x, HULL_FRONT) + Vector3(0, 0.25, 0), _trim))

	# โครงซี่ผนัง + แถบลายเตือนโคนผนัง
	var front_face := back.z + 0.3
	var gx := HULL_LEFT + 1.5
	while gx < HULL_RIGHT - 1.0:
		_add(MeshFactory.box(Vector3(0.35, back_h, 0.25), Vector3(_w(gx, 0).x, back_h / 2.0, front_face + 0.12), _trim))
		gx += 3.0
	_add(MeshFactory.box(Vector3(width, 0.25, 0.05), Vector3(back.x, 0.125, front_face + 0.03), _hazard))
	for side: float in [-1.0, 1.0]:
		var wx := _w(HULL_LEFT if side < 0 else HULL_RIGHT, 0).x - side * 0.32
		var gy := HULL_BACK + 2.0
		while gy < HULL_FRONT - 1.0:
			_add(MeshFactory.box(Vector3(0.22, side_h, 0.3), Vector3(wx - side * 0.1, side_h / 2.0, _w(0, gy).z), _trim))
			gy += 3.0

	# ท่อยาวตามผนังหลัง
	for spec in [[3.7, 0.16], [3.25, 0.1], [0.55, 0.12]]:
		var tube := MeshFactory.cylinder(spec[1], width, Vector3(back.x, spec[0], front_face + 0.35), _pipe)
		tube.rotation_degrees = Vector3(0, 0, 90)
		_add(tube)

	# หน้าต่างมองอวกาศ 2 บาน (ดาวเป็นจุดเรืองแสง)
	for wgx in [1.5, 15.5]:
		var c := Vector3(_w(wgx, 0).x, 2.4, front_face + 0.02)
		_add(MeshFactory.box(Vector3(4.6, 1.9, 0.08), c, _trim))
		_add(MeshFactory.box(Vector3(4.2, 1.5, 0.05), c + Vector3(0, 0, 0.03), MeshFactory.glow_mat(Color(0.03, 0.05, 0.12), 0.6)))
		for i in 14:
			var star := MeshFactory.box(Vector3.ONE * 0.04, c + Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(-0.7, 0.7), 0.06), MeshFactory.glow_mat(Color(0.9, 0.95, 1.0), _rng.randf_range(1.5, 4.0)))
			star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_add(star)

	# ไฟฉุกเฉินแดงบนผนังหลัง
	for egx in [-1.0, 5.0, 13.0, 19.0]:
		var p := Vector3(_w(egx, 0).x, 4.0, front_face + 0.1)
		_add(MeshFactory.box(Vector3(0.35, 0.2, 0.15), p, MeshFactory.glow_mat(Color(1, 0.12, 0.08), 3.0)))
		var red := OmniLight3D.new()
		red.light_color = Color(1, 0.15, 0.1)
		red.omni_range = 5.0
		red.position = p + Vector3(0, -0.2, 0.5)
		_add(red)
		_beacons.append(red)

	# ประตูเมือง (hatch) บนผนังข้าง ตรงกับช่องเมือง + ป้ายชื่อ
	for cell in GameData.TOWNS:
		var left: bool = cell.x < 0
		var wx := _w(HULL_LEFT if left else HULL_RIGHT, 0).x + (0.32 if left else -0.32)
		var p := Vector3(wx, 1.0, _w(0, cell.y).z)
		_add(MeshFactory.box(Vector3(0.06, 2.0, 1.6), p, _hazard))
		_add(MeshFactory.box(Vector3(0.08, 1.7, 1.2), p, MeshFactory.glow_mat(Color(1.0, 0.65, 0.3), 0.6)))
		_sign(p + Vector3(0.4 if left else -0.4, 1.4, 0), String(GameData.TOWNS[cell].name).to_upper(), Color(1.0, 0.78, 0.45))


# ================================================================ ปราสาท = Mothership (ยานจอดในโรงจอด)
## ช่องปราสาทเข้าฉากยาน (DerelictVisit) เลยวาดเป็นยานอวกาศ low-poly จอดอยู่หลังช่อง
func _build_castle() -> void:
	var base := Board.tile_pos(Board.CASTLE_TILE)
	# ลานจอด: พื้นตะแกรง + ขอบลายเตือน
	var pad := Vector3(base.x, 0.012, base.z - 2.3)
	_add(MeshFactory.box(Vector3(5.6, 0.02, 3.6), pad, _grate))
	for sz in [-1.0, 1.0]:
		_add(MeshFactory.box(Vector3(5.8, 0.03, 0.16), pad + Vector3(0, 0, sz * 1.8), _hazard))
	for sx in [-1.0, 1.0]:
		_add(MeshFactory.box(Vector3(0.16, 0.03, 3.6), pad + Vector3(sx * 2.8, 0, 0), _hazard))

	var ship := Node3D.new()
	ship.name = "Mothership"
	ship.position = Vector3(base.x, 0.0, base.z - 2.3)
	ship.scale = Vector3.ONE * 1.25 # ให้ใหญ่ใกล้ปราสาทเดิม (สูง ~3.4)
	add_child(ship)

	var window := MeshFactory.glow_mat(Color(0.35, 0.95, 1.0), 2.5)
	var door := MeshFactory.glow_mat(Color(0.25, 0.55, 0.5), 0.25)

	# ขาลงจอด + ฐาน
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			ship.add_child(MeshFactory.cylinder(0.07, 0.6, Vector3(sx * 1.25, 0.3, sz * 0.7), _pipe))
			ship.add_child(MeshFactory.box(Vector3(0.35, 0.06, 0.35), Vector3(sx * 1.25, 0.03, sz * 0.7), _trim))
	# ลำตัวล่าง + แถบลายเตือน
	ship.add_child(MeshFactory.box(Vector3(3.0, 0.9, 2.0), Vector3(0, 1.0, 0), _hull))
	ship.add_child(MeshFactory.box(Vector3(3.04, 0.12, 2.04), Vector3(0, 0.6, 0), _hazard))
	# pod เครื่องยนต์สองข้าง + หัวฉีดเรืองแสงด้านหน้า
	for sx in [-1.0, 1.0]:
		ship.add_child(MeshFactory.box(Vector3(0.6, 0.55, 2.4), Vector3(sx * 1.78, 0.95, -0.1), _trim))
		ship.add_child(MeshFactory.box(Vector3(0.36, 0.2, 0.04), Vector3(sx * 1.78, 0.95, 1.11), window))
	# ดาดฟ้าบน + สะพานเดินเรือ (หน้าต่างเรืองแสง)
	ship.add_child(MeshFactory.box(Vector3(2.2, 0.7, 1.6), Vector3(0, 1.8, -0.1), _hull))
	ship.add_child(MeshFactory.box(Vector3(1.3, 0.5, 1.0), Vector3(0, 2.4, 0.05), _trim))
	ship.add_child(MeshFactory.box(Vector3(1.1, 0.14, 0.03), Vector3(0, 2.45, 0.56), window))
	for x in [-0.7, -0.25, 0.25, 0.7]: # ช่องหน้าต่างลำตัว
		ship.add_child(MeshFactory.box(Vector3(0.22, 0.12, 0.03), Vector3(x, 1.95, 0.71), window))
	# ท่อข้างลำ
	var tube := MeshFactory.cylinder(0.08, 2.0, Vector3(0, 1.55, 0.95), _pipe)
	tube.rotation_degrees = Vector3(0, 0, 90)
	ship.add_child(tube)
	# เสาอากาศ + ไฟสัญญาณแดง
	ship.add_child(MeshFactory.cylinder(0.03, 0.9, Vector3(0.45, 3.1, -0.2), _pipe))
	ship.add_child(MeshFactory.box(Vector3(0.1, 0.1, 0.1), Vector3(0.45, 3.58, -0.2), MeshFactory.glow_mat(Color(1, 0.15, 0.1), 4.0)))
	# ประตู + ทางลาดลงมาที่ช่อง
	ship.add_child(MeshFactory.box(Vector3(0.7, 0.6, 0.04), Vector3(0, 0.95, 1.01), door))
	var ramp := MeshFactory.box(Vector3(0.7, 0.05, 0.75), Vector3(0, 0.42, 1.3), _trim)
	ramp.rotation_degrees = Vector3(28, 0, 0)
	ship.add_child(ramp)
	for c in ship.get_children():
		if c is GeometryInstance3D:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	# ไฟ: ไฟลงจอดสีฟ้าเย็นสองข้างประตู (กะพริบนิด ๆ) + ไฟสัญญาณแดงบนเสา
	for side in [-1, 1]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(0.55, 0.95, 1.0)
		lamp.light_energy = 1.6
		lamp.omni_range = 2.5
		lamp.position = Vector3(base.x + side * 0.55, 0.8, base.z - 0.6)
		_add(lamp)
		_torches.append(lamp)
	var beacon := OmniLight3D.new()
	beacon.light_color = Color(1, 0.15, 0.1)
	beacon.omni_range = 3.0
	beacon.position = ship.position + Vector3(0.45, 3.6, -0.2) * ship.scale
	_add(beacon)
	_beacons.append(beacon)


# ================================================================ ของตกแต่ง
func _build_props() -> void:
	var blocked: Array[Vector2] = [] # จุดที่มีของแล้ว (พิกัดกริด) กันของสุ่มทับ

	# โมดูลสองข้างโรงจอด (แทนบ้าน): ARMORY อยู่หลังช่อง Smithy
	_module(Vector2(4.4, -2.3), 2.6, "ARMORY", true)
	_module(Vector2(13.6, -2.3), 2.4, "CREW DECK")
	for g in [Vector2(4.4, -2.3), Vector2(13.6, -2.3)]:
		for dx in [-1.5, -0.75, 0.0, 0.75, 1.5]:
			for dy in [-0.8, 0.0, 0.8]:
				blocked.append(g + Vector2(dx, dy))
	for dx in range(-3, 4): # โรงจอด
		for dy in [-4.5, -3.5, -2.5, -1.5]:
			blocked.append(Vector2(9 + dx, dy))

	# ช่องว่างระหว่างทางเดิน 6 ห้อง: พื้นตะแกรงยุบ + เครื่องจักรตรงกลาง
	var rooms := [
		[Vector2(3, 2.5), "reactor"], [Vector2(9, 2.5), "consoles"], [Vector2(14.5, 2.5), "cargo"],
		[Vector2(3, 7.5), "tanks"], [Vector2(9, 7.5), "holo"], [Vector2(14.5, 7.5), "cargo_low"],
	]
	for r in rooms:
		var c: Vector2 = r[0]
		var half_w := 2.2 if c.x != 14.5 else 1.7
		_add(MeshFactory.box(Vector3(half_w * 2.0 * Board.STEP, 0.02, 3.6 * Board.STEP), _w(c.x, c.y) + Vector3(0, 0.011, 0), _grate))
		match r[1]:
			"reactor": _reactor(_w(c.x, c.y))
			"consoles": _console_bank(_w(c.x, c.y))
			"cargo": _crate_stack(_w(c.x, c.y), 1.6)
			"tanks": _tanks(_w(c.x, c.y))
			"holo": _holo_table(_w(c.x, c.y))
			"cargo_low": _crate_stack(_w(c.x, c.y), 0.9)
		for dx in [-1.5, -0.75, 0.0, 0.75, 1.5]:
			for dy in [-1.2, 0.0, 1.2]:
				blocked.append(c + Vector2(dx, dy))

	# ร้าน Supply หน้าช่อง Shop (ขอบล่าง ใกล้กล้อง = เตี้ย)
	var shop_cell := Vector2(9, 11.2)
	_add(MeshFactory.box(Vector3(1.4, 0.55, 0.6), _w(shop_cell.x, shop_cell.y) + Vector3(0, 0.275, 0), _trim))
	_add(MeshFactory.box(Vector3(1.2, 0.05, 0.4), _w(shop_cell.x, shop_cell.y) + Vector3(0, 0.58, 0), MeshFactory.glow_mat(Color(0.4, 1.0, 0.85), 1.2)))
	_sign(_w(shop_cell.x, shop_cell.y) + Vector3(0, 1.0, 0), "SUPPLY", Color(0.55, 1.0, 0.9))
	blocked.append(shop_cell)

	# ไฟพื้น (bollard) ตามมุม/ทางแยก แทนตะเกียง
	var bollards := [
		Vector2(-0.6, -0.6), Vector2(17.6, -0.6), Vector2(-0.6, 10.6), Vector2(17.6, 10.6),
		Vector2(5.4, 4.4), Vector2(6.6, 5.6), Vector2(11.4, 4.4), Vector2(12.6, 5.6),
		Vector2(-1.6, 4.4), Vector2(18.6, 5.6), Vector2(8.4, -0.6), Vector2(9.6, -0.6),
		Vector2(5.4, 10.6), Vector2(12.6, 10.6), Vector2(-0.6, 5.6), Vector2(17.6, 4.4),
	]
	for g in bollards:
		_bollard(_w(g.x, g.y))
		blocked.append(g)

	# ลัง/ถังกระจายรอบ ๆ (ไม่ทับช่องเดินและของอื่น)
	var placed := 0
	var tries := 0
	while placed < 34 and tries < 3000:
		tries += 1
		var g := Vector2(_rng.randf_range(HULL_LEFT + 0.8, HULL_RIGHT - 0.8), _rng.randf_range(HULL_BACK + 1.0, HULL_FRONT - 0.6))
		if _board.near_tile(g, 0.85) or _near_any(g, blocked, 0.9):
			continue
		_clutter(_w(g.x, g.y))
		blocked.append(g)
		placed += 1


func _near_any(g: Vector2, points: Array[Vector2], dist: float) -> bool:
	for p in points:
		if g.distance_to(p) < dist:
			return true
	return false


## โมดูลกล่องติดผนัง (แทนบ้าน): ประตูเรืองแสง หน้าต่าง ป้ายชื่อ (fabricator = เตาส้มหน้าร้านอาวุธ)
func _module(g: Vector2, width: float, label: String, fabricator := false) -> void:
	var pos := _w(g.x, g.y)
	var depth := 1.6
	var height := 1.9
	_add(MeshFactory.box(Vector3(width, height, depth), pos + Vector3(0, height / 2.0, 0), _hull))
	_add(MeshFactory.box(Vector3(width + 0.15, 0.18, depth + 0.15), pos + Vector3(0, height + 0.09, 0), _trim))
	_add(MeshFactory.box(Vector3(width + 0.04, 0.12, depth + 0.04), pos + Vector3(0, 0.06, 0), _hazard))
	var front_z := pos.z + depth / 2.0 + 0.02
	_add(MeshFactory.box(Vector3(0.6, 1.0, 0.05), Vector3(pos.x, 0.55, front_z), MeshFactory.glow_mat(Color(0.4, 0.85, 0.8), 0.5)))
	for side in [-1, 1]:
		_add(MeshFactory.box(Vector3(0.5, 0.16, 0.05), Vector3(pos.x + side * width * 0.3, 1.3, front_z), MeshFactory.glow_mat(Color(0.35, 0.95, 1.0), 2.0)))
	var light := OmniLight3D.new()
	light.light_color = Color(0.6, 0.9, 1.0)
	light.light_energy = 1.0
	light.omni_range = 3.0
	light.position = Vector3(pos.x, 1.4, front_z + 0.6)
	_add(light)
	_sign(Vector3(pos.x, 1.62, front_z + 0.04), label, Color(0.55, 0.95, 1.0), false)
	if fabricator:
		var fx := pos.x + width * 0.5 + 0.4
		_add(MeshFactory.box(Vector3(0.5, 0.55, 0.45), Vector3(fx, 0.275, front_z - 0.35), _trim))
		_add(MeshFactory.box(Vector3(0.36, 0.14, 0.05), Vector3(fx, 0.35, front_z - 0.11), MeshFactory.glow_mat(Color(1.0, 0.45, 0.15), 3.0)))
		var forge := OmniLight3D.new()
		forge.light_color = Color(1.0, 0.5, 0.2)
		forge.light_energy = 1.5
		forge.omni_range = 2.2
		forge.position = Vector3(fx, 0.5, front_z + 0.1)
		_add(forge)
		_torches.append(forge)


## ป้ายตัวอักษร (billboard = หันหากล้องเสมอ ใช้กับป้ายบนผนังข้าง)
func _sign(pos: Vector3, text: String, color: Color, billboard := true) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 26
	label.outline_size = 8
	label.pixel_size = 0.0042
	label.modulate = color
	label.outline_modulate = Color(0.02, 0.04, 0.06)
	label.position = pos
	if billboard:
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_add(label)


func _reactor(pos: Vector3) -> void:
	_add(MeshFactory.cylinder(1.05, 0.3, pos + Vector3(0, 0.15, 0), _trim))
	_add(MeshFactory.cylinder(0.75, 1.5, pos + Vector3(0, 1.05, 0), _hull))
	for y in [0.75, 1.35]:
		_add(MeshFactory.cylinder(0.8, 0.1, pos + Vector3(0, y, 0), MeshFactory.glow_mat(Color(0.3, 0.9, 1.0), 2.2)))
	_add(MeshFactory.cylinder(0.5, 0.2, pos + Vector3(0, 1.9, 0), _trim))
	for a in 4: # ท่อเลี้ยงเตาปฏิกรณ์
		var dir := Vector3(cos(a * PI / 2.0 + 0.4), 0, sin(a * PI / 2.0 + 0.4))
		var t := MeshFactory.cylinder(0.08, 1.0, pos + dir * 1.45 + Vector3(0, 0.1, 0), _pipe)
		t.basis = Basis(Vector3.UP.cross(dir).normalized(), PI / 2.0) # แกนท่อ (Y) ชี้ออกจากเตา นอนกับพื้น
		_add(t)
	var light := OmniLight3D.new()
	light.light_color = Color(0.35, 0.9, 1.0)
	light.light_energy = 1.6
	light.omni_range = 4.0
	light.position = pos + Vector3(0, 1.2, 0.9)
	_add(light)


func _console_bank(pos: Vector3) -> void:
	var screen := MeshFactory.glow_mat(Color(0.25, 0.85, 0.45), 0.6)
	for i in 3:
		var p := pos + Vector3((i - 1) * 1.25, 0, 0)
		_add(MeshFactory.box(Vector3(1.0, 0.8, 0.6), p + Vector3(0, 0.4, 0), _trim))
		var mon := MeshFactory.box(Vector3(0.9, 0.6, 0.08), p + Vector3(0, 1.15, -0.2), _trim)
		mon.rotation_degrees = Vector3(-12, 0, 0)
		_add(mon)
		var scr := MeshFactory.box(Vector3(0.78, 0.48, 0.02), p + Vector3(0, 1.16, -0.15), screen)
		scr.rotation_degrees = Vector3(-12, 0, 0)
		_add(scr)
	var light := OmniLight3D.new()
	light.light_color = Color(0.35, 1.0, 0.55)
	light.light_energy = 1.2
	light.omni_range = 3.5
	light.position = pos + Vector3(0, 1.2, 0.8)
	_add(light)


func _crate_stack(pos: Vector3, max_h: float) -> void:
	for i in 7:
		var size := _rng.randf_range(0.45, 0.8)
		var p := pos + Vector3(_rng.randf_range(-1.3, 1.3), 0, _rng.randf_range(-1.2, 1.2))
		var mat := _hazard if _rng.randf() < 0.25 else _trim
		var crate := MeshFactory.box(Vector3.ONE * size, p + Vector3(0, size / 2.0, 0), mat)
		crate.rotation_degrees.y = _rng.randf_range(-15, 15)
		_add(crate)
		if size < max_h - 0.4 and _rng.randf() < 0.4: # วางซ้อน
			var top := _rng.randf_range(0.3, 0.45)
			_add(MeshFactory.box(Vector3.ONE * top, p + Vector3(0, size + top / 2.0, 0), _trim))


func _tanks(pos: Vector3) -> void:
	for i in 3:
		var p := pos + Vector3((i - 1) * 1.15, 0, -0.2 + (i % 2) * 0.4)
		_add(MeshFactory.cylinder(0.42, 1.1, p + Vector3(0, 0.55, 0), _pipe))
		_add(MeshFactory.cylinder(0.44, 0.12, p + Vector3(0, 0.7, 0), _hazard))
		_add(MeshFactory.box(Vector3(0.12, 0.12, 0.04), p + Vector3(0, 0.9, 0.42), MeshFactory.glow_mat(Color(1.0, 0.7, 0.2), 2.0)))


func _holo_table(pos: Vector3) -> void:
	_add(MeshFactory.cylinder(0.85, 0.65, pos + Vector3(0, 0.325, 0), _trim))
	_add(MeshFactory.cylinder(0.7, 0.04, pos + Vector3(0, 0.67, 0), MeshFactory.glow_mat(Color(0.3, 0.85, 1.0), 1.6)))
	var holo := StandardMaterial3D.new() # แผนที่ดาวโฮโลแกรมโปร่งแสง
	holo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	holo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	holo.albedo_color = Color(0.4, 0.9, 1.0, 0.3)
	var sphere := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	sm.radial_segments = 8
	sm.rings = 4
	sphere.mesh = sm
	sphere.material_override = holo
	sphere.position = pos + Vector3(0, 1.1, 0)
	sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(sphere)
	var light := OmniLight3D.new()
	light.light_color = Color(0.35, 0.85, 1.0)
	light.light_energy = 1.3
	light.omni_range = 3.2
	light.position = pos + Vector3(0, 1.1, 0)
	_add(light)


func _bollard(pos: Vector3) -> void:
	_add(MeshFactory.box(Vector3(0.16, 0.6, 0.16), pos + Vector3(0, 0.3, 0), _trim))
	_add(MeshFactory.box(Vector3(0.18, 0.1, 0.18), pos + Vector3(0, 0.62, 0), MeshFactory.glow_mat(Color(0.7, 0.92, 1.0), 1.4)))
	var light := OmniLight3D.new()
	light.light_color = Color(0.7, 0.9, 1.0)
	light.light_energy = 1.1
	light.omni_range = 3.2
	light.position = pos + Vector3(0, 1.4, 0)
	_add(light)


func _clutter(pos: Vector3) -> void:
	if _rng.randf() < 0.55:
		var size := _rng.randf_range(0.3, 0.55)
		var crate := MeshFactory.box(Vector3.ONE * size, pos + Vector3(0, size / 2.0, 0), _hazard if _rng.randf() < 0.2 else _trim)
		crate.rotation_degrees.y = _rng.randf_range(0, 90)
		_add(crate)
	else:
		var r := _rng.randf_range(0.16, 0.26)
		var h := _rng.randf_range(0.4, 0.7)
		_add(MeshFactory.cylinder(r, h, pos + Vector3(0, h / 2.0, 0), _pipe))


## ฝุ่นลอยในอากาศยาน (เรืองแสงเย็น ๆ จับ Glow)
func _build_motes() -> void:
	var p := GPUParticles3D.new()
	p.amount = 260
	p.lifetime = 10.0
	p.preprocess = 10.0 # มีฝุ่นตั้งแต่เปิดเกม
	p.visibility_aabb = AABB(Vector3(-16, -2, -12), Vector3(32, 8, 26))
	p.position = _w(8.5, 3.0) + Vector3(0, 1.4, 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(13, 1.4, 9)
	pm.direction = Vector3(0.3, 1, 0)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.08
	pm.gravity = Vector3(0, 0.008, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.5
	pm.scale_max = 1.1
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.7, 0.9, 1.0, 0))
	ramp.set_color(1, Color(0.7, 0.9, 1.0, 0))
	ramp.add_point(0.25, Color(0.75, 0.92, 1.0, 0.8))
	ramp.add_point(0.75, Color(0.7, 0.88, 1.0, 0.6))
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pm.color_ramp = ramp_tex
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.06, 0.06)
	var dot := GradientTexture2D.new() # จุดกลมขอบนุ่ม
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.gradient = Gradient.new()
	dot.gradient.set_color(0, Color(1, 1, 1, 1))
	dot.gradient.set_color(1, Color(1, 1, 1, 0))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = dot
	m.albedo_color = Color(1.1, 1.3, 1.6) # เกิน 1 = เรืองแสงผ่าน Glow
	quad.material = m
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
