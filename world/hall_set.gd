class_name HallSet
extends StageProps
## ฉาก 3D ของโถงยานแม่ แนวเดียวกับด่านบนดาว (skill octopath-stage-look): เหล็กเทา แถบเหลืองดำ พื้นสามระดับ
## ทุกพิกัดในไฟล์นี้เป็นเมตรของห้อง (ตัวช่วยท้ายไฟล์แปลงเป็นหน่วยของ StageKit ให้ลายพิกเซลเท่าด่านอื่น)
## ของที่ขยับ ไฟ และจุดใช้งานอยู่ที่ mothership_hall.gd · ลาย: scripts/tools/gen_hall_art.gd

const U := 1.0 / PlanetBoard.SCALE
const WALL := -6.0  # ผนังหลัง
const EDGE := 3.35  # ขอบหน้าของพื้นห้อง
const SIDE := 11.2  # ผนังข้าง
const DOCK := ShipKit.HALL_Y # พื้นอู่จอดยาน
const LOFT := 2.45  # ชั้นลอย
const LIGHT := Color(1.0, 1.0, 1.0)
const GREY := Color(0.78, 0.8, 0.84)
const DARK := Color(0.42, 0.44, 0.5)
const INK := Color(0.1, 0.105, 0.125)
const YELLOW := Color(0.86, 0.62, 0.13)
const AMBER := Color(1.0, 0.66, 0.26)
const ICE := Color(0.42, 0.82, 1.0)


func _init() -> void:
	scale = Vector3.ONE * PlanetBoard.SCALE
	rng.seed = 7


func height(_x: float, _z: float) -> float:
	return 0.0


func build() -> void:
	_floors()
	_back_wall()
	_gate()
	_dock()
	for s: float in [-1.0, 1.0]:
		_loft(s)
		_side(s)
	_orb_stand(Vector3(-5.6, 0, -2.75))
	_rack(Vector3(-8.6, 0, -3.12))
	_console(Vector3(-3.35, 0, -3.5))
	_pod(Vector3(3.3, 0, -3.4))
	_tank(Vector3(5.15, 0, -3.1))
	_generator(Vector3(7.1, 0, -3.0))
	_table(Vector3(-5.6, 0, 1.5))
	_sim(Vector3(5.7, 0, 1.3))
	_stores()
	finish()


# ================================================================ พื้น
func _floors() -> void:
	b("steel_floor", Vector3(0, -0.2, (EDGE + WALL) * 0.5), Vector3(SIDE * 2.0, 0.4, EDGE - WALL), LIGHT)
	b("hazard", Vector3(0, -0.02, EDGE - 0.11), Vector3(SIDE * 2.0, 0.06, 0.24), LIGHT)
	b("steel", Vector3(0, -0.95, EDGE - 0.05), Vector3(SIDE * 2.0, 1.5, 0.1), GREY) # ผาหน้า
	for i in 9:
		b("vent", Vector3(-10.0 + i * 2.5, -0.9, EDGE + 0.05), Vector3(0.7, 1.2, 0.14), GREY)
	for y: float in [-0.5, -1.15]:
		t("white", [Vector3(-SIDE, y, EDGE + 0.2), Vector3(SIDE, y, EDGE + 0.2)], 0.07, YELLOW * 0.8 if y > -1.0 else DARK)
	b("vent", Vector3(0, -1.7, EDGE + 3.0), Vector3(SIDE * 2.0, 0.2, 6.0), DARK)
	# วงกลางห้อง: แผ่นกลมต่ำ ขอบเหลืองดำ
	plate(Vector3(0, 0, -0.9), 2.75, 0.035, "hazard", LIGHT)
	plate(Vector3(0, 0, -0.9), 2.55, 0.05, "steel_floor", GREY * 1.12)
	plate(Vector3(0, 0, -0.9), 1.16, 0.055, "white", YELLOW * 0.8)
	plate(Vector3(0, 0, -0.9), 1.1, 0.06, "steel", LIGHT)
	for s: float in [-1.0, 1.0]: # เส้นนำทางไปสองปีก
		b("white", Vector3(s * 6.4, 0.004, 0.2), Vector3(6.6, 0.012, 0.05), YELLOW)
		b("white", Vector3(s * 6.4, 0.004, -0.72), Vector3(5.0, 0.012, 0.05), YELLOW * 0.7)
	for p: Vector2 in [Vector2(-2.4, 2.5), Vector2(2.4, 2.5), Vector2(8.5, 1.1), Vector2(-8.5, 0.9)]: # ตะแกรงมีไฟใต้พื้น
		b("white", Vector3(p.x, 0.0, p.y), Vector3(1.7, 0.012, 0.8), Color(0.6, 0.27, 0.07), 0.3)
		for i in 9:
			b("white", Vector3(p.x - 0.8 + i * 0.2, 0.014, p.y), Vector3(0.09, 0.03, 0.84), INK * 2.0)
		for z: float in [-0.4, 0.4]:
			b("white", Vector3(p.x, 0.016, p.y + z), Vector3(1.78, 0.034, 0.07), GREY * 0.7)


# ================================================================ ผนังหลังกับประตูหกเหลี่ยม
func _back_wall() -> void:
	var h := ShipKit.HEX
	var y := DOCK
	for s: float in [-1.0, 1.0]:
		var x := s * (SIDE + 0.2)
		_sheet_quad([Vector2(s * h[0].x, 0), Vector2(x, 0), Vector2(x, h[1].y + y), Vector2(s * h[1].x, h[1].y + y)], s)
		_sheet_quad([Vector2(s * h[0].x, 0), Vector2(s * h[1].x, h[1].y + y), Vector2(s * h[0].x, y), Vector2(s * h[0].x, 0)], s)
		_sheet_quad([Vector2(s * h[1].x, h[1].y + y), Vector2(x, h[1].y + y), Vector2(x, h[2].y + y), Vector2(s * h[2].x, h[2].y + y)], s)
		_sheet_quad([Vector2(0, h[2].y + y), Vector2(x, h[2].y + y), Vector2(x, 9), Vector2(0, 9)], s)
		for px: float in [5.0, 7.9, 10.7]: # เสาแนบผนัง
			b("steel", Vector3(s * px, 2.4, WALL + 0.16), Vector3(0.42, 4.8, 0.34), GREY)
			b("hazard", Vector3(s * px, 0.32, WALL + 0.18), Vector3(0.46, 0.44, 0.36), LIGHT)
		for i in 3: # ท่อนอน
			t("white" if i == 1 else "steel", [Vector3(s * 5.2, 1.25 + i * 0.27, WALL + 0.3), Vector3(s * 11.0, 1.25 + i * 0.27, WALL + 0.3)], [0.11, 0.06, 0.09][i], YELLOW if i == 1 else GREY)
		b("vent", Vector3(s * 6.45, 0.62, WALL + 0.12), Vector3(2.2, 0.8, 0.24), GREY)
		b("vent", Vector3(s * 9.3, 0.62, WALL + 0.12), Vector3(2.2, 0.8, 0.24), GREY)
		b("vent", Vector3(s * 6.45, 3.5, WALL + 0.12), Vector3(2.0, 1.1, 0.24), DARK * 1.3)
		b("white", Vector3(s * 9.3, 3.55, WALL + 0.06), Vector3(1.9, 0.7, 0.08), ICE * 0.5, 0.25) # หน้าต่างห้องควบคุม
		for i in 4:
			b("white", Vector3(s * (8.4 + i * 0.6), 3.55, WALL + 0.12), Vector3(0.07, 0.8, 0.08), INK * 2.0)


func _sheet_quad(p: Array, s: float) -> void:
	var v := p.map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, WALL) * U)
	if s < 0.0:
		quad("steel", v[3], v[2], v[1], v[0], GREY)
	else:
		quad("steel", v[0], v[1], v[2], v[3], GREY)


func _gate() -> void:
	var up := Vector2(0, DOCK)
	for s: float in [-1.0, 1.0]:
		var p: Array[Vector2] = []
		for q in ShipKit.HEX:
			p.append(Vector2(q.x * s, q.y) + up)
		p[3].x = 0.0
		for i in 3:
			beam(p[i], p[i + 1], 0.62, WALL - 0.35, WALL + 0.42, "steel", LIGHT)
			beam(p[i], p[i + 1], 0.3, WALL + 0.4, WALL + 0.47, "hazard", LIGHT)
		for i: int in [1, 2]: # ข้อต่อมุมมีไฟ
			var c := Vector3(p[i].x, p[i].y, WALL)
			t("steel", [c + Vector3(0, 0, 0.4), c + Vector3(0, 0, 0.6)], 0.44, GREY, 10)
			_cap("steel", c + Vector3(0, 0, 0.6), 0.44, 10, LIGHT)
			t("white", [c + Vector3(0, 0, 0.6), c + Vector3(0, 0, 0.68)], 0.14, AMBER, 8, 0.6)
			_cap("white", c + Vector3(0, 0, 0.68), 0.14, 8, AMBER, 0.7)
		# แท่นข้างบันได มีโคม
		var a := Vector3(s * 4.35, 0, WALL + 1.0)
		b("steel", a + Vector3(0, 0.36, 0), Vector3(0.7, 0.72, 1.5), LIGHT)
		b("hazard", a + Vector3(0, 0.75, 0), Vector3(0.78, 0.08, 1.58), LIGHT)
		t("steel", [a + Vector3(0, 0.78, 0.4), a + Vector3(0, 1.75, 0.4)], 0.05, DARK, 6)
		b("white", a + Vector3(0, 1.92, 0.4), Vector3(0.2, 0.36, 0.2), Color(1.0, 0.86, 0.6), 2.0)
		b("steel", a + Vector3(0, 2.13, 0.4), Vector3(0.28, 0.07, 0.28), DARK)


# ================================================================ อู่จอดยาน
func _dock() -> void:
	b("steel_floor", Vector3(0, DOCK - 0.3, -11.6), Vector3(13.0, 0.6, 11.2), GREY * 1.08)
	for i in 4: # บันได (ตรงกับ MothershipHall._ground)
		var top := DOCK - i * 0.105
		b("steel", Vector3(0, top * 0.5 - 0.02, WALL + 0.35 + i * 0.36), Vector3(6.9 + i * 0.3, top + 0.04, 0.5), GREY * (1.15 - i * 0.05))
		b("white", Vector3(0, top - 0.02, WALL + 0.6 + i * 0.36), Vector3(6.9 + i * 0.3, 0.045, 0.03), YELLOW)
	for s: float in [-1.0, 1.0]:
		b("hazard", Vector3(s * 3.35, DOCK + 0.005, -11.0), Vector3(0.3, 0.02, 9.6), LIGHT)
		b("steel", Vector3(s * 6.4, DOCK + 1.6, -11.6), Vector3(0.3, 3.4, 11.2), DARK * 1.4)
		for i in 4:
			b("steel", Vector3(s * 6.1, DOCK + 1.7, -7.6 - i * 2.7), Vector3(0.5, 3.6, 0.4), GREY)
			b("white", Vector3(s * 5.82, DOCK + 1.5, -7.6 - i * 2.7), Vector3(0.05, 1.3, 0.1), AMBER, 1.1)
		_crate_at(Vector3(s * 4.9, DOCK, -8.2), 0.85, 0.2 * s)
		_crate_at(Vector3(s * 5.3, DOCK, -9.3), 0.7, -0.3 * s)
		_can(Vector3(s * 4.2, DOCK, -7.4), YELLOW)
		_can(Vector3(s * 4.0, DOCK, -7.8), GREY)
	b("hazard", Vector3(0, DOCK + 0.005, -6.95), Vector3(7.0, 0.02, 0.24), LIGHT)


# ================================================================ ชั้นลอยและผนังข้าง
func _loft(s: float) -> void:
	var c := s * 8.35
	b("steel_floor", Vector3(c, LOFT - 0.12, WALL + 0.85), Vector3(5.7, 0.24, 1.7), GREY)
	b("hazard", Vector3(c, LOFT - 0.12, WALL + 1.72), Vector3(5.7, 0.3, 0.08), LIGHT)
	b("white", Vector3(c, LOFT - 0.3, WALL + 1.68), Vector3(5.5, 0.035, 0.04), AMBER, 1.4)
	for y: float in [0.42, 0.82]:
		t("white", [Vector3(c - 2.8, LOFT + y, WALL + 1.66), Vector3(c + 2.8, LOFT + y, WALL + 1.66)], 0.03, YELLOW if y > 0.5 else DARK * 1.4, 5)
	for i in 8:
		var x := c - 2.8 + i * 0.8
		t("steel", [Vector3(x, LOFT, WALL + 1.66), Vector3(x, LOFT + 0.84, WALL + 1.66)], 0.035, GREY, 5)
	for x: float in [-2.7, 2.7]: # เสารับ
		b("steel", Vector3(c + x, LOFT * 0.5, WALL + 1.5), Vector3(0.24, LOFT, 0.24), GREY)
	_crate_at(Vector3(c + 1.5, LOFT, WALL + 0.7), 0.8, 0.15)
	_can(Vector3(c - 1.6, LOFT, WALL + 0.8), YELLOW)
	_can(Vector3(c - 1.25, LOFT, WALL + 0.65), GREY)


func _side(s: float) -> void:
	b("steel", Vector3(s * (SIDE + 0.15), 2.4, -1.3), Vector3(0.3, 4.8, EDGE + 6.0), GREY)
	b("hazard", Vector3(s * (SIDE - 0.02), 0.16, -1.3), Vector3(0.1, 0.32, EDGE + 6.0), LIGHT)
	for i in 4:
		b("steel", Vector3(s * (SIDE - 0.12), 2.4, -5.0 + i * 2.6), Vector3(0.34, 4.8, 0.36), LIGHT)
	for i in 3: # ท่อตั้งมุมห้อง
		t("white" if i == 1 else "steel", [Vector3(s * (10.05 + i * 0.32), 0, -4.35), Vector3(s * (10.05 + i * 0.32), 4.8, -4.35)], [0.13, 0.08, 0.15][i], YELLOW if i == 1 else GREY)
		for y: float in [0.5, 1.6, 2.7]:
			t("steel", [Vector3(s * (10.05 + i * 0.32), y, -4.35), Vector3(s * (10.05 + i * 0.32), y + 0.12, -4.35)], [0.17, 0.12, 0.19][i], DARK * 1.5)


# ================================================================ จุดใช้งาน
func _orb_stand(c: Vector3) -> void:
	plate(c, 1.72, 0.09, "hazard", LIGHT)
	plate(c, 1.6, 0.13, "steel_floor", GREY)
	plate(c, 1.15, 0.24, "steel", LIGHT)
	plate(c, 0.72, 0.34, "steel", DARK * 1.6)
	t("white", [c + Vector3(0, 0.25, 0), c + Vector3(0, 0.29, 0)], 0.95, ICE, 20, 1.1)
	for i in 3: # ขาจับลูกกลม
		var a := i * TAU / 3.0 + PI * 0.5
		var o := Vector3(cos(a), 0, sin(a))
		t("steel", [c + o * 0.95 + Vector3(0, 0.2, 0), c + o * 1.0 + Vector3(0, 0.75, 0), c + o * 0.72 + Vector3(0, 1.0, 0)], 0.07, GREY, 6)


func _rack(c: Vector3) -> void: # ตู้ชุด: หน้าเป็นภาพใน mothership_hall.gd
	b("steel", c + Vector3(0, 0.93, -0.02), Vector3(2.16, 1.86, 0.76), GREY)
	b("hazard", c + Vector3(0, 1.9, 0), Vector3(2.28, 0.12, 0.86), LIGHT)
	b("steel", c + Vector3(0, 0.05, 0.04), Vector3(2.3, 0.1, 0.9), DARK * 1.5)
	b("white", c + Vector3(0, 1.82, 0.4), Vector3(1.9, 0.04, 0.03), Color(1.0, 0.86, 0.6), 1.8)


func _console(c: Vector3) -> void: # จอ = ภาพใน mothership_hall.gd
	b("steel", c + Vector3(0, 0.38, 0), Vector3(1.35, 0.76, 0.6), GREY)
	b("hazard", c + Vector3(0, 0.08, 0.02), Vector3(1.4, 0.16, 0.62), LIGHT)
	b("steel", c + Vector3(0, 0.79, 0.06), Vector3(1.45, 0.07, 0.74), LIGHT)
	for i in 7:
		b("white", c + Vector3(-0.54 + i * 0.18, 0.84, 0.28), Vector3(0.1, 0.04, 0.08), [ICE, AMBER, YELLOW][i % 3], 1.0)
	b("steel", c + Vector3(0, 1.22, -0.12), Vector3(1.36, 0.78, 0.14), DARK)


func _pod(c: Vector3) -> void:
	plate(c + Vector3(0, 0, 0.25), 1.05, 0.03, "hazard", LIGHT)
	plate(c, 0.72, 0.24, "steel", LIGHT)
	t("white", [c + Vector3(0, 0.26, 0), c + Vector3(0, 1.95, 0)], 0.5, Color(0.12, 0.42, 0.55), 14, 0.35)
	b("white", c + Vector3(0, 1.05, 0.46), Vector3(0.5, 1.1, 0.14), Color(0.13, 0.2, 0.3)) # เบาะ
	b("white", c + Vector3(0, 1.5, 0.5), Vector3(0.36, 0.2, 0.14), Color(0.86, 0.86, 0.8))
	for y: float in [0.72, 0.98, 1.24]:
		b("white", c + Vector3(0, y, 0.54), Vector3(0.5, 0.02, 0.01), Color(0.3, 0.42, 0.55))
	for s: float in [-1.0, 1.0]:
		t("steel", [c + Vector3(s * 0.5, 0.2, 0.26), c + Vector3(s * 0.5, 2.0, 0.26)], 0.1, GREY, 8)
		for y: float in [0.65, 1.5]:
			t("white", [c + Vector3(s * 0.5, y, 0.26), c + Vector3(s * 0.5, y + 0.1, 0.26)], 0.13, YELLOW, 8)
	plate(c + Vector3(0, 1.95, 0), 0.68, 0.3, "steel", LIGHT)
	plate(c + Vector3(0, 2.25, 0), 0.4, 0.12, "steel", DARK * 1.4)
	b("white", c + Vector3(0, 2.1, 0.68), Vector3(0.28, 0.08, 0.03), Color(1.0, 0.3, 0.2), 1.0) # กากบาทพยาบาล
	b("white", c + Vector3(0, 2.1, 0.685), Vector3(0.08, 0.26, 0.03), Color(1.0, 0.3, 0.2), 1.0)
	b("white", c + Vector3(-0.2, 0.13, 0.7), Vector3(0.3, 0.06, 0.04), ICE, 1.5)


func _tank(c: Vector3) -> void:
	b("hazard", c + Vector3(0, 0.09, 0), Vector3(1.7, 0.18, 1.2), LIGHT)
	plate(c + Vector3(0, 0.18, 0), 0.62, 0.3, "steel", GREY)
	t("white", [c + Vector3(0, 0.46, 0), c + Vector3(0, 1.9, 0)], 0.48, Color(0.85, 0.36, 0.07), 12, 0.28)
	for i in 6:
		var a := i * TAU / 6.0
		var o := Vector3(cos(a) * 0.53, 0, sin(a) * 0.53)
		t("steel", [c + o + Vector3(0, 0.4, 0), c + o + Vector3(0, 1.95, 0)], 0.045, DARK * 1.5, 5)
	t("steel", [c + Vector3(0, 1.12, 0), c + Vector3(0, 1.22, 0)], 0.57, GREY, 12)
	plate(c + Vector3(0, 1.88, 0), 0.62, 0.28, "steel", LIGHT)
	for x: float in [-0.25, 0.25]:
		t("white", [c + Vector3(x, 2.1, 0), c + Vector3(x, 2.7, 0), c + Vector3(x * 1.6, 2.9, -0.8), c + Vector3(x * 1.6, 2.9, -2.6)], 0.1, YELLOW if x < 0 else DARK * 1.4, 7)


func _generator(c: Vector3) -> void:
	b("hazard", c + Vector3(0, 0.08, 0), Vector3(2.3, 0.16, 1.3), LIGHT)
	b("vent", c + Vector3(-0.3, 0.66, 0), Vector3(1.5, 1.0, 1.0), GREY * 1.1)
	b("steel", c + Vector3(-0.3, 1.2, 0), Vector3(1.6, 0.1, 1.1), LIGHT)
	b("steel", c + Vector3(-0.72, 1.42, 0), Vector3(0.6, 0.36, 0.5), GREY)
	b("white", c + Vector3(-0.78, 1.44, 0.26), Vector3(0.24, 0.08, 0.03), ICE, 1.4)
	b("white", c + Vector3(-0.56, 1.44, 0.26), Vector3(0.08, 0.08, 0.03), AMBER, 1.6)
	var o := c + Vector3(0.72, 0.72, 0)
	t("steel", [o + Vector3(0, 0, -0.45), o + Vector3(0, 0, 0.55)], 0.56, GREY, 16)
	_cap("steel", o + Vector3(0, 0, 0.5), 0.56, 16, DARK)
	t("white", [o + Vector3(0, 0, 0.5), o + Vector3(0, 0, 0.6)], 0.6, YELLOW, 16)
	_cap("white", o + Vector3(0, 0, 0.51), 0.5, 16, Color(0.8, 0.3, 0.07), 0.25)
	for i in 4:
		var a := i * TAU / 8.0
		var r := Vector3(cos(a), sin(a), 0) * 0.5
		t("white", [o - r + Vector3(0, 0, 0.56), o + r + Vector3(0, 0, 0.56)], 0.035, INK * 1.6, 4)
	t("steel", [c + Vector3(0.1, 1.2, -0.2), c + Vector3(0.1, 1.9, -0.2), c + Vector3(0.75, 1.9, -0.2), c + Vector3(0.75, 1.2, -0.2)], 0.09, GREY, 7)


func _table(c: Vector3) -> void:
	plate(c, 0.5, 0.07, "steel", DARK * 1.5)
	t("steel", [c, c + Vector3(0, 0.62, 0)], 0.15, GREY, 8)
	plate(c + Vector3(0, 0.6, 0), 0.92, 0.12, "white", YELLOW)
	plate(c + Vector3(0, 0.62, 0), 0.82, 0.115, "cloth", Color(0.2, 0.5, 0.38))
	for q: Array in [[-0.4, -0.1, 0.2], [-0.05, 0.25, -0.3], [0.4, 0.05, 0.1], [0.1, -0.35, 0.5]]: # ไพ่
		b("white", c + Vector3(q[0], 0.745, q[1]), Vector3(0.17, 0.012, 0.24), Color(0.92, 0.88, 0.78), 0.0, q[2])
	for q: Array in [[-0.12, -0.12, 0.4], [0.16, 0.02, 0.9]]: # ลูกเต๋า
		b("white", c + Vector3(q[0], 0.79, q[1]), Vector3.ONE * 0.12, Color(0.95, 0.94, 0.9), 0.05, q[2])
		b("white", c + Vector3(q[0], 0.851, q[1]), Vector3(0.035, 0.004, 0.035), Color(0.75, 0.12, 0.1), 0.0, q[2])
	for q: Array in [[-0.6, 0.12], [0.55, -0.3], [0.6, -0.22]]:
		t("white", [c + Vector3(q[0], 0.74, q[1]), c + Vector3(q[0], 0.8, q[1])], 0.06, YELLOW * 1.1, 8)
		disc_m("white", c + Vector3(q[0], 0.8, q[1]), 0.06, 8, YELLOW * 1.2)


func _sim(c: Vector3) -> void:
	plate(c, 1.0, 0.08, "hazard", LIGHT)
	plate(c, 0.9, 0.12, "steel_floor", GREY)
	plate(c, 0.62, 0.18, "steel", DARK * 1.5)
	t("white", [c + Vector3(0, 0.13, 0), c + Vector3(0, 0.16, 0)], 0.7, ICE, 20, 1.2)
	for i in 8:
		var a := TAU * i / 8.0
		b("white", c + Vector3(cos(a) * 0.8, 0.13, sin(a) * 0.8), Vector3(0.09, 0.05, 0.09), ICE, 2.0)


func _stores() -> void:
	_crate_at(Vector3(8.75, 0, -1.9), 0.72, 0.12)
	_crate_at(Vector3(9.45, 0, -1.85), 0.62, -0.2)
	_crate_at(Vector3(8.95, 0.63, -1.95), 0.6, 0.35)
	b("white", Vector3(9.42, 0.6, -1.75), Vector3(0.44, 0.1, 0.36), Color(0.85, 0.3, 0.16), 0.0, -0.2)
	_can(Vector3(9.95, 0, -2.6), YELLOW)
	_can(Vector3(10.2, 0, -2.2), GREY)
	_can(Vector3(-9.7, 0, 2.6), YELLOW)
	_can(Vector3(-10.0, 0, 2.3), GREY)
	_can(Vector3(-10.1, 0, 2.75), YELLOW)
	_crate_at(Vector3(10.2, 0, 2.5), 0.8, 0.2)
	_crate_at(Vector3(9.4, 0, 2.95), 0.55, -0.35)


func _crate_at(p: Vector3, s: float, turn: float) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(s, s * 0.88, s * 0.9) * U
	mi.mesh = m
	var a := StandardMaterial3D.new()
	a.albedo_texture = load(ART + "steel_crate.png")
	a.uv1_scale = Vector3(3, 2, 1)
	a.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	a.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mi.material_override = a
	mi.position = (p + Vector3(0, s * 0.44, 0)) * U
	mi.rotation.y = turn
	add_child(mi)


func _can(p: Vector3, tint: Color) -> void:
	t("white" if tint == YELLOW else "steel", [p, p + Vector3(0, 0.52, 0)], 0.16, tint, 9)
	disc_m("white", p + Vector3(0, 0.52, 0), 0.16, 9, tint * 0.8)
	t("white", [p + Vector3(0, 0.52, 0), p + Vector3(0, 0.62, 0)], 0.06, DARK * 1.6, 6)
	for y: float in [0.1, 0.38]:
		t("white", [p + Vector3(0, y, 0), p + Vector3(0, y + 0.05, 0)], 0.175, INK * 2.2, 9)


# ================================================================ ตัวช่วย (หน่วยเมตร)
func b(tex: String, at: Vector3, size: Vector3, tint: Color, glow := 0.0, turn := 0.0) -> void:
	box(tex, at * U, size * U, turn, tint, glow)


func t(tex: String, pts: Array, r: float, tint: Color, sides := 8, glow := 0.0) -> void:
	tube(tex, pts.map(func(p: Vector3) -> Vector3: return p * U), _same(pts.size(), r * U), sides, tint, glow)


func disc_m(tex: String, at: Vector3, r: float, sides: int, tint: Color, glow := 0.0) -> void:
	disc(tex, at * U, r * U, sides, tint, glow)


## แท่นกลมมีผิวบน
func plate(at: Vector3, r: float, tall: float, tex: String, tint: Color) -> void:
	t(tex, [at, at + Vector3(0, tall, 0)], r, tint * 0.85, 28)
	disc_m(tex, at + Vector3(0, tall, 0), r, 28, tint)


## หน้ากลมหันหากล้อง
func _cap(tex: String, at: Vector3, r: float, sides: int, tint: Color, glow := 0.0) -> void:
	for k in sides:
		var p := Vector3(cos(k * TAU / sides), sin(k * TAU / sides), 0) * r
		var q := Vector3(cos((k + 1) * TAU / sides), sin((k + 1) * TAU / sides), 0) * r
		tri(tex, at * U, (at + p) * U, (at + q) * U, Vector3.BACK, Vector3.BACK, Vector3.BACK, tint, glow)


## คานในระนาบผนังจาก p ถึง q หนา thick ลึก z0-z1
func beam(p: Vector2, q: Vector2, thick: float, z0: float, z1: float, tex: String, tint: Color) -> void:
	var d := (q - p).normalized()
	var n := Vector2(-d.y, d.x) * thick * 0.5
	p -= d * thick * 0.25
	q += d * thick * 0.25
	var c: Array[Vector2] = [p - n, q - n, q + n, p + n]
	var f := c.map(func(v: Vector2) -> Vector3: return Vector3(v.x, v.y, z1) * U)
	var k := c.map(func(v: Vector2) -> Vector3: return Vector3(v.x, v.y, z0) * U)
	quad(tex, f[0], f[1], f[2], f[3], tint)
	for i in 4:
		var j := (i + 1) % 4
		quad(tex, k[i], k[j], f[j], f[i], tint * 0.85)
