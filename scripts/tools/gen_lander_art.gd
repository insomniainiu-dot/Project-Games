extends "res://scripts/tools/gen_ship_art.gd"
## วาดยานลงจอดใน hideout เป็นภาพพิกเซลแยกชิ้น (มองจากท้ายยานตรง ๆ) + กรอบหกเหลี่ยมของช่องจอด -> art/ship/lander/*.png
##   godot --headless --script res://scripts/tools/gen_lander_art.gd   แล้ว --headless --import
## ฉากที่เอาไปประกอบ: world/lander_kit.gd, world/ship_kit.gd (_build_gate, _build_hall)

const DIR := "res://art/ship/lander/"
const SUN := Vector2(-0.5, -0.86) # แสงในภาพมาจากบนซ้าย
const PXM := 1.0 / 0.0276 # พิกเซลต่อเมตร
const OPEN: Array[Vector2] = [Vector2(3.1, 0.0), Vector2(4.5, 1.5), Vector2(2.5, 3.75)] # = ShipKit.HEX


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_grain.seed = 33
	_grain.frequency = 0.09
	_grain.fractal_octaves = 2
	var jobs := {"body": _body, "roof": _roof, "bay": _bay, "ramp": _ramp, "hatch": _hatch, "wing": _wing, "tip": _tip, "flap": _flap,
		"fin": _fin, "rudder": _rudder, "vent": _vent, "dish": _dish, "cowl": _cowl, "nozzle": _nozzle, "leg": _leg, "hose": _hose,
		"arm_base": _arm_base, "arm_up": _arm_up, "arm_low": _arm_low, "gate": _arch.bind(0), "arch1": _arch.bind(1), "arch2": _arch.bind(2), "arch3": _arch.bind(3)}
	for n: String in jobs:
		rng.seed = hash(n)
		(jobs[n] as Callable).call()
		img.save_png(ProjectSettings.globalize_path(DIR + n + ".png"))
		print("lander art: ", n, " ", img.get_size())
	quit()


# ================================================================ แปรง
func _noise(x: float, y: float) -> float:
	return _grain.get_noise_2d(x * 1.1, y * 1.4)


## รูปทรงหลายเหลี่ยม: เส้นขอบเข้ม ขอบเอียงรับแสงตามทิศจริง เนื้อในไล่โทนตาม grad (ขวา, ล่าง) เป็นขั้น
func _form(pts: Array, ramp: Array, tone: float, grad := Vector2(-0.8, -1.4), bevel := 2.0) -> void:
	var poly := PackedVector2Array(pts)
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var turn := -1.0 if Geometry2D.is_polygon_clockwise(poly) else 1.0
	for y in range(floori(box.position.y), ceili(box.end.y)):
		for x in range(floori(box.position.x), ceili(box.end.x)):
			var c := Vector2(x + 0.5, y + 0.5)
			if not Geometry2D.is_point_in_polygon(c, poly):
				continue
			var d := 1e9
			var n := Vector2.UP
			for i in poly.size():
				var a := poly[i]
				var b := poly[(i + 1) % poly.size()]
				var q := Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c)
				if q < d:
					d = q
					n = (b - a).orthogonal().normalized() * turn
			var u := (c - box.position) / box.size - Vector2(0.5, 0.5)
			var t := tone + u.x * grad.x + u.y * grad.y + _noise(x, y) * 0.9
			if d < 1.0:
				_px(x, y, _c(ramp, 0))
				continue
			if d < 1.0 + bevel:
				var l := n.dot(SUN)
				t = tone + (2.0 if l > 0.3 else 0.8 if l > -0.2 else -1.2)
			_px(x, y, _c(ramp, clampi(roundi(t), 1, 7)))


func _quad(x: float, y: float, w: float, h: float, ramp: Array, tone: float, grad := Vector2(-0.6, -1.0), bevel := 1.0) -> void:
	_form([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)], ramp, tone, grad, bevel)


## ร่องแผ่นต่อ: เส้นเข้มมีเส้นสว่างประกบ
func _seam(a: Vector2, b: Vector2, ramp: Array, tone: int) -> void:
	var n := ceili(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	var tall := absf(b.y - a.y) > absf(b.x - a.x)
	for i in n + 1:
		var p := a.lerp(b, i / float(maxi(n, 1)))
		if not Rect2i(Vector2i.ZERO, img.get_size()).has_point(Vector2i(p)) or img.get_pixelv(Vector2i(p)).a < 0.9:
			continue
		_px(int(p.x), int(p.y), _c(ramp, tone - 2))
		if rng.randf() < 0.8:
			_px(int(p.x) + (1 if tall else 0), int(p.y) + (0 if tall else 1), _c(ramp, tone + 1))


func _rivet(x: int, y: int, ramp: Array, tone: int) -> void:
	_px(x, y, _c(ramp, tone + 2))
	_px(x + 1, y + 1, _c(ramp, tone - 2))


## คราบสนิมไหลลง
func _streak(x: int, y: int, n: int) -> void:
	for j in n:
		if rng.randf() < 0.85 and img.get_pixel(clampi(x, 0, img.get_width() - 1), clampi(y + j, 0, img.get_height() - 1)).a > 0.9:
			_px(x, y + j, _c(RUST, 4 if j < n / 3 else 3))
			if j < n / 2 and rng.randf() < 0.5:
				_px(x + 1, y + j, _c(RUST, 3))


## ลายเตือนเอียง
func _hazard(x: int, y: int, w: int, h: int, step := 12) -> void:
	for j in h:
		for i in w:
			if posmod(i + j, step) < step / 2:
				_px(x + i, y + j, _c(BRASS, 5 if j == 0 else 3 if j == h - 1 else 4))
			else:
				_px(x + i, y + j, _c(DARK, 2 if j == 0 else 1))


# ================================================================ ตัวถัง
func _body() -> void: # 128x72 ล่างภาพ = ท้องยาน, ช่องประตู x 41..87 y 13..64 โปร่ง
	_new(128, 72)
	for s: int in [0, 1]:
		var m := func(x: float, w := 0.0) -> float: return x if s == 0 else 128.0 - x - w
		_quad(m.call(11, 8), 20, 8, 34, BRASS, 3.4, Vector2(-3.0, -0.6)) # ท่อข้างลำ
		for y: int in [24, 36, 48]:
			_quad(m.call(10, 10), y, 10, 4, DARK, 3.4)
	_form([Vector2(34, 1), Vector2(94, 1), Vector2(110, 19), Vector2(110, 52), Vector2(98, 71), Vector2(30, 71), Vector2(18, 52), Vector2(18, 19)], CREAM, 3.5, Vector2(-1.4, -2.4), 3.0)
	for s: int in [0, 1]:
		var m := func(x: float, w := 0.0) -> float: return x if s == 0 else 128.0 - x - w
		_seam(Vector2(m.call(19, 1), 20), Vector2(m.call(37, 1), 20), CREAM, 3)
		_seam(Vector2(m.call(19, 1), 52), Vector2(m.call(37, 1), 52), CREAM, 2)
		_seam(Vector2(m.call(29, 1), 20), Vector2(m.call(29, 1), 52), CREAM, 3)
		_quad(m.call(20, 17), 23, 17, 8, RUST, 4.2) # แถบสีสนิม
		_quad(m.call(20, 8), 34, 8, 15, DARK, 3.2)  # ช่องซ่อม
		for y: int in [37, 40, 43, 46]:
			_rect(int(m.call(22, 4)), y, 4, 1, _c(DARK, 1))
		_quad(m.call(27, 11), 54, 11, 10, HULL, 3.6)
		_lit(int(m.call(29, 3)), 57, 3, 2, "ffb45a")
		_rect(int(m.call(33, 3)), 57, 3, 4, _c(HULL, 1))
		_rivet(int(m.call(22, 1)), 21, CREAM, 3)
		_rivet(int(m.call(35, 1)), 22, CREAM, 3)
		_rivet(int(m.call(24, 1)), 51, CREAM, 3)
		for y: int in [34, 41, 48]: # ไฟบอกทางเย็น
			_rect(int(m.call(32, 4)), y - 1, 4, 6, _c(DARK, 0))
			_lit(int(m.call(33, 2)), y, 2, 4, "9fe0f0")
		_streak(int(m.call(25, 1)), 31, 7)
		_streak(int(m.call(36, 1)), 52, 9)
		_streak(int(m.call(21, 1)), 49, 8)
	# กรอบประตู
	_form([Vector2(41, 5), Vector2(87, 5), Vector2(92, 10), Vector2(92, 69), Vector2(36, 69), Vector2(36, 10)], DARK, 3.6, Vector2(-1.0, -1.6), 2.0)
	_hazard(42, 7, 44, 5)
	_quad(39, 64, 50, 5, BRASS, 3.4)
	for x: int in [43, 53, 63, 73, 83]:
		_rivet(x, 66, BRASS, 3)
	for y: int in [16, 28, 40, 52]:
		_rivet(38, y, DARK, 4)
		_rivet(88, y, DARK, 4)
	_rect(40, 13, 48, 51, _c(DARK, 0))
	_rect(41, 14, 46, 50, Color(0, 0, 0, 0))
	for k: Vector2i in [Vector2i(41, 14), Vector2i(86, 14), Vector2i(42, 14), Vector2i(85, 14), Vector2i(41, 15), Vector2i(86, 15)]: # มุมช่องมน
		_px(k.x, k.y, _c(DARK, 0))


func _roof() -> void: # หลังคาลาดไปข้างหน้า + ห้องนักบิน (อยู่หลังแผ่นท้าย)
	_new(84, 40)
	_form([Vector2(23, 22), Vector2(28, 5), Vector2(34, 1), Vector2(50, 1), Vector2(56, 5), Vector2(61, 22)], CREAM, 4.0, Vector2(-1.6, -1.2), 2.0)
	_quad(31, 7, 22, 6, DARK, 1.4)
	_lit(33, 9, 18, 2, "8fd8e8")
	_px(41, 9, _c(DARK, 1))
	_px(41, 10, _c(DARK, 1))
	_seam(Vector2(30, 16), Vector2(54, 16), CREAM, 4)
	_form([Vector2(12, 39), Vector2(17, 20), Vector2(67, 20), Vector2(72, 39)], CREAM, 4.4, Vector2(-1.0, 0.8), 2.0)
	_seam(Vector2(24, 21), Vector2(22, 38), CREAM, 4)
	_seam(Vector2(60, 21), Vector2(62, 38), CREAM, 4)
	_quad(26, 23, 32, 14, DARK, 2.0) # ช่องระบายใต้บาน
	for x in range(28, 57, 3):
		_rect(x, 25, 1, 10, _c(DARK, 1))
	_rivet(16, 34, CREAM, 4)
	_rivet(66, 34, CREAM, 4)
	_streak(20, 24, 8)
	_streak(65, 27, 9)


func _bay() -> void: # ข้างในห้องท้ายยาน (อยู่หลังช่องประตู)
	_new(60, 66)
	_rect(0, 0, 60, 66, _c(HULL, 1))
	_form([Vector2(0, 65), Vector2(13, 48), Vector2(47, 48), Vector2(60, 65)], HULL, 3.4, Vector2(0, 1.6), 0.0) # พื้น
	for k in 4:
		_seam(Vector2(12 - k * 4, 49 + k * 5), Vector2(48 + k * 4, 49 + k * 5), HULL, 3)
	for s: int in [0, 1]:
		var m := func(x: float, w := 0.0) -> float: return x if s == 0 else 60.0 - x - w
		_form([Vector2(m.call(0), 0), Vector2(m.call(13), 10), Vector2(m.call(13), 49), Vector2(m.call(0), 65)], HULL, 2.6, Vector2(1.6 if s == 0 else -1.6, -1.0), 0.0)
		for x: int in [3, 7, 11]:
			_seam(Vector2(m.call(x, 1), 4 + x * 0.6), Vector2(m.call(x, 1), 61 - x), HULL, 2)
		_form([Vector2(m.call(1), 20), Vector2(m.call(9), 22), Vector2(m.call(9), 42), Vector2(m.call(1), 44)], RUST, 3.8, Vector2(-0.6, -1.4), 1.0) # ที่นั่ง
		_form([Vector2(m.call(1), 42), Vector2(m.call(13), 40), Vector2(m.call(14), 44), Vector2(m.call(1), 48)], RUST, 4.4, Vector2.ZERO, 1.0)
	_quad(13, 9, 34, 40, HULL, 3.6, Vector2(-0.6, -1.8)) # ผนังหลัง
	_form([Vector2(0, 0), Vector2(60, 0), Vector2(47, 10), Vector2(13, 10)], DARK, 2.4, Vector2.ZERO, 0.0)
	_lit(17, 3, 26, 2, "ffd9a0")
	_quad(20, 15, 20, 34, DARK, 3.4) # ประตูห้องนักบิน
	_seam(Vector2(30, 17), Vector2(30, 47), DARK, 3)
	_lit(23, 20, 5, 3, "ffc070")
	_lit(33, 20, 5, 3, "ffc070")
	_lit(43, 24, 2, 3, "9fe0f0")
	_hazard(21, 44, 18, 3, 8)
	var mid := img # ต่อผนังออกข้าง เผื่อมองเฉียงจากริมห้อง
	_new(84, 66)
	for x in 84:
		for y in 66:
			_px(x, y, mid.get_pixel(clampi(x - 12, 0, 59), y))


func _ramp() -> void: # ทางลาด มองจากบน (บนภาพ = บานพับ)
	_new(48, 52)
	_quad(0, 0, 48, 52, DARK, 2.6, Vector2(-0.4, 1.6))
	for k in 6:
		_quad(6, 2 + k * 8, 36, 8, HULL, 3.4, Vector2(-0.6, -1.2))
		for x in range(9, 40, 5):
			_px(x + (k % 2) * 2, 5 + k * 8, _c(HULL, 5))
			_px(x + (k % 2) * 2 + 1, 6 + k * 8, _c(HULL, 1))
	for x: int in [0, 43]:
		_quad(x, 0, 5, 52, BRASS, 3.0)
		for y in range(4, 50, 8):
			_lit(x + 2, y, 1, 4, "ffcf8a")
	_hazard(6, 48, 36, 3, 8)


func _hatch() -> void: # ด้านนอกของทางลาด เห็นตอนปิดประตู
	_new(48, 52)
	_quad(0, 0, 48, 52, CREAM, 3.4, Vector2(-1.0, -2.0), 2.0)
	_quad(5, 5, 38, 16, CREAM, 3.8)
	_quad(5, 23, 38, 24, CREAM, 3.2)
	_quad(5, 12, 38, 5, RUST, 4.2)
	_quad(16, 28, 16, 13, DARK, 3.0)
	for y: int in [31, 34, 37]:
		_rect(18, y, 12, 1, _c(DARK, 1))
	_lit(8, 27, 3, 2, "ffb45a")
	for p: Vector2i in [Vector2i(3, 3), Vector2i(43, 3), Vector2i(3, 47), Vector2i(43, 47)]:
		_rivet(p.x, p.y, CREAM, 3)
	_streak(12, 40, 8)
	_streak(38, 18, 10)


# ================================================================ ปีก หาง เครื่องยนต์
func _wing() -> void: # ปีกซ้ายจนถึงบานพับปลายปีก (ฝั่งขวากลับด้านในฉากไม่ได้ แสงจะผิด จึงวาดทั้งสองข้างในแผ่นเดียว)
	_new(228, 34)
	for s: int in [0, 1]:
		var m := func(x: float) -> float: return x if s == 0 else 228.0 - x
		_form([Vector2(m.call(2), 13), Vector2(m.call(22), 3), Vector2(m.call(92), 1), Vector2(m.call(92), 15), Vector2(m.call(2), 19)], CREAM, 4.4, Vector2(0.0, 1.0), 2.0) # ผิวบน
		_form([Vector2(m.call(2), 17), Vector2(m.call(92), 13), Vector2(m.call(92), 25), Vector2(m.call(2), 23)], CREAM, 2.6, Vector2(0.0, -1.0), 1.0) # สันท้าย
		_seam(Vector2(m.call(30), 4), Vector2(m.call(26), 16), CREAM, 4)
		_seam(Vector2(m.call(62), 3), Vector2(m.call(61), 15), CREAM, 4)
		_form([Vector2(m.call(34), 5), Vector2(m.call(58), 4), Vector2(m.call(57), 9), Vector2(m.call(32), 10)], RUST, 4.2, Vector2.ZERO, 1.0)
		_rect(int(minf(m.call(68), m.call(82))), 6, 14, 5, _c(DARK, 0))
		_rect(int(minf(m.call(68), m.call(82))) + 1, 7, 12, 3, _c(DARK, 2))
		for x: int in [6, 24, 88]:
			_rivet(int(m.call(x)) - s, 14, CREAM, 4)
		_form([Vector2(m.call(26), 21), Vector2(m.call(56), 20), Vector2(m.call(52), 33), Vector2(m.call(30), 33)], DARK, 3.4, Vector2(-1.2, -1.0), 1.0) # ขายึดฝัก


func _tip() -> void: # ปลายปีก บานพับอยู่ซ้าย (4, 6)
	_new(44, 12)
	_form([Vector2(3, 1), Vector2(38, 2), Vector2(43, 5), Vector2(43, 8), Vector2(38, 10), Vector2(3, 11)], CREAM, 3.8, Vector2(-0.6, -2.0), 1.0)
	_quad(28, 2, 7, 9, RUST, 4.0)
	_disc(5, 6, 4.0, BRASS, 4)
	_lit(40, 5, 2, 3, "ff7a4a")


func _flap() -> void:
	_new(32, 10)
	_quad(0, 0, 32, 10, DARK, 4.0, Vector2(-0.8, -2.0))
	_rect(3, 3, 26, 1, _c(DARK, 2))
	_quad(12, 1, 8, 8, RUST, 3.8)


func _fin() -> void: # หางซ้ายเอียงออก (ขวาใช้ flip)
	_new(34, 42)
	_form([Vector2(2, 1), Vector2(13, 1), Vector2(32, 41), Vector2(16, 41)], CREAM, 3.6, Vector2(-1.8, -1.6), 2.0)
	_form([Vector2(2, 1), Vector2(13, 1), Vector2(17, 10), Vector2(5, 10)], RUST, 4.2, Vector2(-1.0, -1.0), 1.0)
	_seam(Vector2(9, 18), Vector2(20, 18), CREAM, 3)
	_seam(Vector2(13, 29), Vector2(25, 29), CREAM, 3)
	_rivet(16, 35, CREAM, 3)
	_streak(12, 12, 9)


func _rudder() -> void:
	_new(16, 26)
	_form([Vector2(0, 0), Vector2(5, 0), Vector2(15, 25), Vector2(9, 25)], DARK, 4.2, Vector2(-1.6, -1.0), 1.0)


func _vent() -> void:
	_new(30, 6)
	_quad(0, 0, 30, 6, DARK, 4.4, Vector2(-0.8, -2.0))
	_rect(12, 2, 6, 1, _c(DARK, 1))


func _dish() -> void:
	_new(30, 14)
	_form([Vector2(1, 3), Vector2(5, 1), Vector2(25, 1), Vector2(29, 3), Vector2(29, 10), Vector2(25, 13), Vector2(5, 13), Vector2(1, 10)], DARK, 4.4, Vector2(-1.4, -2.0), 1.0)
	for x in range(5, 26, 4):
		_rect(x, 3, 1, 8, _c(DARK, 2))
	_rect(3, 6, 24, 1, _c(DARK, 6))


## วงแหวนแบ่งกลีบ: โทนตามทิศของแต่ละมุม
func _annulus(c: Vector2, r0: float, r1: float, ramp: Array, tone: float, depth: float, parts := 0, off := 0.0) -> void:
	for y in range(int(c.y - r1 - 1), int(c.y + r1 + 2)):
		for x in range(int(c.x - r1 - 1), int(c.x + r1 + 2)):
			var p := Vector2(x + 0.5, y + 0.5) - c
			var d := p.length()
			if d > r1 or d < r0:
				continue
			var t := tone + p.normalized().dot(SUN) * depth + _noise(x, y) * 0.7
			if d > r1 - 1.0 or d < r0 + 1.0:
				_px(x, y, _c(ramp, 0))
				continue
			if d > r1 - 2.2:
				t += 1.0
			if parts > 0:
				var k := fposmod((p.angle() / TAU + off) * parts, 1.0) * TAU * d / parts
				if k < 1.0:
					t = 1.0
				elif k < 2.0:
					t += 1.0
			_px(x, y, _c(ramp, clampi(roundi(t), 1, 7)))


func _cowl() -> void: # ฝักเครื่องยนต์ กลางปากท่อ = (32, 38)
	_new(64, 68)
	_annulus(Vector2(32, 28), 0.0, 27.5, CREAM, 3.4, 1.8, 10, 0.05) # ลำฝักที่ทอดไปข้างหน้า
	_form([Vector2(22, 2), Vector2(42, 2), Vector2(44, 12), Vector2(20, 12)], DARK, 3.6, Vector2(-1.0, -1.0), 1.0)
	for x in range(24, 41, 4):
		_rect(x, 4, 2, 6, _c(DARK, 1))
	_annulus(Vector2(32, 38), 0.0, 29.0, CREAM, 3.6, 2.0, 12)
	_annulus(Vector2(32, 38), 21.0, 25.0, RUST, 3.8, 1.6)
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		_rivet(int(32 + cos(a) * 26.4), int(38 + sin(a) * 26.4), CREAM, 3)
	_annulus(Vector2(32, 38), 0.0, 21.5, DARK, 1.0, 0.0)
	_annulus(Vector2(32, 38), 16.0, 21.0, DARK, 1.6, -1.2, 24) # ผนังในท่อ แสงกลับด้าน
	for r: Vector2i in [Vector2i(8, 26), Vector2i(53, 52)]:
		_streak(r.x, r.y, 7)
	_lit(30, 64, 4, 1, "ffb45a")


func _nozzle() -> void: # กลีบปากท่อ 5 จังหวะ หุบ -> บาน (ช่องละ 48x48)
	_new(240, 48)
	for k in 5:
		var r := 11.0 + k * 1.5
		_annulus(Vector2(24 + k * 48, 24), r, 22.0, DARK, 3.8, 1.9, 12, 0.02)
		_annulus(Vector2(24 + k * 48, 24), r - 0.4, r + 2.4, BRASS, 4.2, -1.4)


func _leg() -> void: # ขาจอด ก้านกับเท้า
	_new(26, 40)
	_quad(9, 0, 8, 16, DARK, 3.4, Vector2(-2.4, 0))
	_quad(11, 14, 4, 18, BRASS, 4.4, Vector2(-2.4, 0), 0.0)
	_form([Vector2(3, 28), Vector2(6, 26), Vector2(12, 33), Vector2(10, 35)], DARK, 4.0, Vector2.ZERO, 0.0)
	_form([Vector2(23, 28), Vector2(20, 26), Vector2(14, 33), Vector2(16, 35)], DARK, 3.0, Vector2.ZERO, 0.0)
	_form([Vector2(5, 31), Vector2(21, 31), Vector2(25, 36), Vector2(25, 40), Vector2(1, 40), Vector2(1, 36)], DARK, 3.8, Vector2(-0.8, -1.8), 1.0)
	_hazard(5, 36, 16, 2, 6)


func _hose() -> void: # สายเติมเชื้อเพลิงห้อย จากซ้ายบน (ตัวยาน) ไปขวาล่าง (พื้น)
	_new(66, 42)
	var was := Vector2.ZERO
	for pass_ in 3: # เส้นขอบ เนื้อ แสง
		for i in 201:
			var u := i / 200.0
			var p := Vector2(4 + u * 56, 6 + (1.0 - pow(1.0 - u, 2.4)) * 30.0)
			var r := 3.0 if pass_ == 0 else 2.0
			if pass_ < 2:
				for y in range(int(p.y - r), int(p.y + r) + 1):
					for x in range(int(p.x - r), int(p.x + r) + 1):
						if Vector2(x + 0.5, y + 0.5).distance_to(p) <= r:
							_px(x, y, _c(RUST, 0 if pass_ == 0 else 2 if int(u * 40) % 4 == 0 else 3))
			elif was.distance_to(p) > 0.5:
				_px(int(p.x), int(p.y) - 1, _c(RUST, 5 if int(u * 40) % 4 != 0 else 3))
			was = p
	_quad(0, 1, 9, 10, BRASS, 4.2)
	_quad(56, 31, 10, 11, DARK, 3.6)
	_lit(60, 34, 2, 2, "9fe0f0")


# ================================================================ แขนกล
func _arm_base() -> void:
	_new(30, 20)
	_quad(7, 8, 16, 12, DARK, 3.4)
	_quad(0, 0, 30, 10, HULL, 3.8)
	_hazard(3, 3, 24, 4, 8)


func _arm_up() -> void: # หมุนรอบ (8, 7)
	_new(16, 42)
	_quad(4, 5, 8, 32, RUST, 4.0, Vector2(-2.0, -0.6))
	_rect(7, 12, 2, 18, _c(RUST, 1))
	_rect(8, 12, 1, 18, _c(BRASS, 5))
	_disc(8, 7, 6.5, DARK, 4)
	_disc(8, 7, 2.6, BRASS, 5)
	_disc(8, 36, 5.0, DARK, 3)


func _arm_low() -> void: # หมุนรอบ (7, 6) ปลาย = คีม
	_new(14, 36)
	_quad(4, 5, 6, 20, DARK, 4.4, Vector2(-2.0, -0.6))
	_disc(7, 6, 5.0, BRASS, 4)
	_disc(7, 6, 1.8, DARK, 2)
	_quad(2, 23, 10, 5, BRASS, 4.0)
	_quad(2, 27, 4, 8, DARK, 4.4)
	_quad(8, 27, 4, 8, DARK, 3.6)


# ================================================================ กรอบหกเหลี่ยม: 0 = ประตูหน้า, 1-3 = ซี่ทางเดินลึกเข้าไป
func _arch(kind: int) -> void:
	var thick := 33.0 if kind == 0 else 50.0
	var half := ceili(OPEN[1].x * PXM + thick * 1.05)
	var tall := ceili(OPEN[2].y * PXM + thick + 2.0)
	_new(half * 2, tall)
	var pts: Array[Vector2] = []
	for p in OPEN:
		pts.append(Vector2(half + p.x * PXM, tall - p.y * PXM))
	for i in range(2, -1, -1):
		pts.append(Vector2(half * 2 - pts[i].x, pts[i].y))
	var hole := PackedVector2Array(pts)
	var slot := 0.24 * PXM
	for y in tall:
		for x in half * 2:
			var c := Vector2(x + 0.5, y + 0.5)
			if Geometry2D.is_point_in_polygon(c, hole) or absf(c.x - half) < slot and y < tall * 0.5:
				continue
			var d := 1e9
			var e := 0
			var along := 0.0
			var size := 1.0
			var sector := 1e9
			for i in 5: # ด้านที่ 5 คือพื้น ไม่นับ
				var a := hole[i]
				var b := hole[i + 1]
				var n := (b - a).normalized()
				var q := (c - a).dot(n.orthogonal())
				q = absf(q)
				var near := Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c)
				if near < sector - 0.001:
					sector = near
					e = i
					along = (c - a).dot(n)
					size = a.distance_to(b)
					d = q
			var edge := hole[e + 1] - hole[e]
			var out := edge.orthogonal().normalized()
			if out.dot((hole[e] + hole[e + 1]) * 0.5 - Vector2(half, tall - 60)) < 0.0:
				out = -out
			d = maxf(d, sector * 0.93) if along >= 0.0 and along <= size else sector * 0.96 # มุมตัดเฉียง
			if d > thick:
				continue
			var lit := out.dot(SUN) # ขอบที่หันขึ้นบน/ซ้ายสว่างกว่า
			var spot := minf(along, size - along) # ห่างจากมุม
			var col := _gate_px(d, thick, along, spot, lit, x, y) if kind == 0 else _rib_px(kind, d, thick, along, spot, lit, x, y)
			if absf(c.x - half) < slot + 1.0 and y < tall * 0.5:
				col = _c(HULL, 0)
			_px(x, y, col)
	var knots: Array[Vector2] = []
	for i: int in [1, 2, 3, 4]:
		var way := (hole[i] - Vector2(half, tall - 62)).normalized()
		knots.append(hole[i] + way * (thick * (0.55 if kind == 0 else 0.4)))
	for p in knots: # แผ่นยึดมุม
		if kind == 0:
			_disc(p.x, p.y, 14.0, HULL, 3)
			_annulus(p, 7.0, 12.0, DARK, 3.4, 1.8, 6)
			_disc(p.x, p.y, 6.0, BRASS, 3)
			_lit(int(p.x) - 2, int(p.y) - 2, 4, 4, "ffd08a")
		elif kind == 1:
			_disc(p.x, p.y, 9.0, DARK, 3)
			_disc(p.x, p.y, 3.0, BRASS, 4)


func _gate_px(d: float, thick: float, along: float, spot: float, lit: float, x: int, y: int) -> Color:
	var n := _noise(x, y)
	if d < 1.0 or d > thick - 1.0:
		return _c(HULL, 0)
	if d < 4.0: # ริมในรับแดดจากข้างหลัง
		return _c(BRASS, clampi(roundi(5.4 - d * 0.5 + n), 2, 7))
	if d < 6.0:
		return _c(HULL, 0 if d < 5.0 else 1)
	if d < 8.0:
		return _c(HULL, 5 if lit < 0.0 else 4)
	if d < 19.0: # แถบลายเตือน
		if spot > 16.0:
			var k := fposmod(along + d * 0.55, 24.0)
			if k < 11.0 and d > 9.5 and d < 17.5:
				return _c(BRASS, 2 if k < 1.0 or k > 10.0 or d > 16.5 else 5 if d < 11.0 else 4)
			if k > 15.0 and k < 17.0 and d > 12.0 and d < 15.0:
				return _c(HULL, 1)
		return _c(HULL, clampi(roundi(2.6 + n + lit * 0.5), 1, 4))
	if d < 20.0:
		return _c(HULL, 1)
	if d < 21.5:
		return _c(HULL, clampi(roundi(4.6 + lit), 3, 6))
	var t := 2.7 + n * 1.2 + lit * 0.8 - (d - 21.0) * 0.06 # ชั้นนอก แบ่งแผ่น
	var p := fposmod(along, 34.0)
	if p < 1.0:
		return _c(HULL, 1)
	if p < 2.0:
		t += 1.4
	if absf(d - 27.0) < 1.0 and absf(p - 6.0) < 1.0:
		t = 5.0
	return _c(HULL, clampi(roundi(t), 1, 6))


func _rib_px(kind: int, d: float, thick: float, along: float, spot: float, lit: float, x: int, y: int) -> Color:
	var n := _noise(x + kind * 91, y)
	var ramp: Array = HULL
	if d < 1.0:
		return _c(ramp, 0)
	if d < 3.0:
		return _c(BRASS, clampi(roundi(4.8 + n - (d - 1.0)), 2, 6))
	if d < 4.0:
		return _c(ramp, 0)
	var t := 3.0 + n * 1.1 + lit * 0.7 - d * 0.03
	var wide := 40.0 if kind == 1 else 26.0 if kind == 2 else 54.0
	var p := fposmod(along + 7.0, wide)
	if d < 16.0: # คานใน
		if p < 1.0:
			t = 1.0
		elif p < 2.0 or d < 5.0:
			t += 1.3
		elif d > 14.6:
			t = 1.0
		elif kind == 1 and p > 12.0 and p < 28.0 and d > 7.0 and d < 12.0: # ช่องเจาะ
			t = 1.0 if d < 8.0 or p < 13.0 else 2.0
			if p > 18.0 and p < 21.0 and d > 9.0 and d < 11.0:
				return Color(Color("ffb45a"), LIT)
		elif kind == 2 and fposmod(p, 6.0) < 2.0 and d > 6.0 and d < 13.0:
			t = 1.2
		elif kind == 3 and d > 6.0 and d < 11.0 and fposmod(along + d, 14.0) < 6.0:
			return _c(RUST, clampi(roundi(3.4 + n), 2, 5))
		return _c(ramp, clampi(roundi(t), 1, 6))
	if d < 24.0: # ท่อเลียบกรอบ
		var u := (d - 16.0) / 8.0
		if u < 0.12 or u > 0.9:
			return _c(BRASS, 0)
		if fposmod(along, 30.0) < 4.0:
			return _c(DARK, 4 if u < 0.4 else 2)
		return _c(BRASS, clampi(roundi(3.6 - absf(u - 0.35) * 4.0 + n * 0.6), 1, 5))
	t -= 0.9
	if fposmod(along, 22.0) < 1.0 or absf(d - 37.0) < 0.6:
		t = 0.0
	return _c(ramp, clampi(roundi(t), 0, 4))
