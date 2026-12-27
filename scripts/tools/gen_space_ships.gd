extends SceneTree
## วาดยานและสถานีของแผนที่อวกาศเป็นภาพพิกเซล -> res://art/space/
##   Godot --headless --path . --script res://scripts/tools/gen_space_ships.gd [-- ชื่อ ...]   แล้ว --headless --import
## แต่ละลำปั้นจากก้อน (กล่อง ทรงกระบอก ทรงรี) เป็นจุดสี แล้วถ่ายเป็นภาพพิกเซลหลายทิศ จึงหมุนได้ทุกทิศโดยลายไม่เพี้ยน
##   <ชื่อ>_map.png = 16 ทิศ (ทิศ i หันไป i * 22.5 องศา ตามเข็ม เริ่มจากขวา) มองลง 48 องศา · <ชื่อ>.png = ฉากต่อสู้ เอียงตัว 5 ท่า
## พิกัดยาน: +x หัวยาน, +y บน, +z ขวาลำ · ความโปร่ง 204 = เรืองแสง (ใช้กับ LanderKit.CARD_SHADER แบบเดียวกับภาพยานชุดเดิม)

const OUT := "res://art/space/"
const MAP_PITCH := 48.0
const ROLLS := [-24.0, -11.0, 0.0, 11.0, 24.0]
const RAMPS := {
	"cream": ["1d1814", "3b332a", "5f5346", "83755f", "a39378", "bfb092", "d6c9ab", "ebe0c6"],
	"hull": ["110d13", "231a20", "3a2c2c", "54433b", "70594a", "927659", "b89c74", "e2cda0"],
	"dark": ["0b0a10", "16151d", "24232d", "35343f", "4c4a54", "68656c", "8c8785", "b8b0a4"],
	"brass": ["1c120b", "33200f", "523515", "75501f", "9a7030", "bd954c", "dcbd78", "f3e0ae"],
	"rust": ["1c0c08", "35150c", "552312", "78351a", "9c4c26", "bd6a38", "d98f58", "efb986"],
	"red": ["16080b", "2e0f13", "4c181b", "6c2524", "8d3630", "aa4f41", "c67560", "e2a68c"],
	"steel": ["0d1116", "19212a", "283541", "3b4c59", "546873", "74888e", "9caaa9", "cbd2c8"],
	"flesh": ["120b18", "24142d", "3b2145", "57335d", "754b75", "95698c", "b58ea5", "d8bcc4"],
	"rock": ["100e14", "1e1b22", "302b33", "463f45", "5f5657", "7b706b", "9b8f84", "beb3a2"],
	"ice": ["101820", "1f2f3b", "35505c", "527480", "7598a0", "9bb9bb", "c0d5d0", "e6efe6"],
	"glass": ["07141c", "0c2632", "143f50", "1f5d70", "348090", "5aa6ae", "92cdcb", "d2f0e6"],
}
const LAMPS := {"warm": "ffc27a", "cold": "8fe3f2", "red": "ff6a4a", "violet": "d58cff", "engine": "ffb060", "blue": "8cc8ff"}

var _mat: PackedByteArray # 0 = ว่าง
var _n := Vector3i.ZERO
var _mid := Vector3.ZERO
var _names: Array = [""] # เลขวัสดุ -> ชื่อ
var _tones: Array = [0.0]
var _k := 1.0
var _surface: Array = [] # [ตำแหน่ง, ทิศผิว, วัสดุ]
var _grain := FastNoiseLite.new()


func _initialize() -> void:
	_grain.seed = 12
	_grain.frequency = 0.11
	_grain.fractal_octaves = 2
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var only := OS.get_cmdline_user_args()
	# ชื่อ: [ตัวปั้น, ย่อบนแผนที่, ภาพบนแผนที่, ภาพในฉากต่อสู้ (0 = ไม่มี), หันหน้าในฉากต่อสู้]
	var ships := {
		"ship1": [_ship.bind(1), 0.42, 72, 176, 158.0], "ship2": [_ship.bind(2), 0.44, 80, 184, 158.0], "ship3": [_ship.bind(3), 0.46, 88, 196, 158.0],
		"skiff": [_skiff, 0.42, 64, 144, 24.0], "needle": [_needle, 0.42, 64, 152, 24.0], "cutter": [_cutter, 0.42, 72, 168, 22.0],
		"leech": [_leech, 0.42, 72, 168, 20.0], "barge": [_barge, 0.42, 84, 196, 20.0], "regent": [_regent, 0.5, 140, 264, 18.0],
	}
	for n: String in ships:
		if not only.is_empty() and not only.has(n):
			continue
		var s: Array = ships[n]
		_clay(s[0], s[1])
		var sheet := Image.create_empty(s[2] * 16, s[2], false, Image.FORMAT_RGBA8)
		for i in 16:
			sheet.blit_rect(_photo(i * 22.5, MAP_PITCH, 0.0, s[2]), Rect2i(0, 0, s[2], s[2]), Vector2i(i * s[2], 0))
		_save(sheet, n + "_map")
		_clay(s[0], 1.0)
		sheet = Image.create_empty(s[3] * ROLLS.size(), s[3], false, Image.FORMAT_RGBA8)
		for i in ROLLS.size():
			sheet.blit_rect(_photo(s[4], 15.0, ROLLS[i], s[3]), Rect2i(0, 0, s[3], s[3]), Vector2i(i * s[3], 0))
		_save(sheet, n)
	var still := {"anvil": [_anvil, 200, 30.0], "night_flyer": [_night_flyer, 300, 24.0], "quiet_star": [_quiet_star, 220, 200.0], "bastion": [_bastion, 240, 40.0],
		"rock1": [_rock.bind(1, 15.0), 40, 0.0], "rock2": [_rock.bind(2, 11.0), 32, 0.0], "rock3": [_rock.bind(3, 20.0), 52, 0.0], "rock4": [_rock.bind(4, 7.0), 24, 0.0],
		"crate": [_crate, 28, 30.0], "scrap": [_scrap, 18, 30.0], "buoy": [_buoy, 30, 20.0]}
	for n: String in still:
		if not only.is_empty() and not only.has(n):
			continue
		_clay(still[n][0], 1.0)
		var spins := 8 if n.begins_with("rock") or n in ["crate", "scrap", "buoy"] else 1
		var px: int = still[n][1]
		var sheet := Image.create_empty(px * spins, px, false, Image.FORMAT_RGBA8)
		for i in spins:
			sheet.blit_rect(_photo(still[n][2] + i * 45.0, MAP_PITCH, i * 45.0 if n.begins_with("rock") else 0.0, px), Rect2i(0, 0, px, px), Vector2i(i * px, 0))
		_save(sheet, n)
	quit()


func _save(img: Image, n: String) -> void:
	img.save_png(ProjectSettings.globalize_path(OUT + n + ".png"))
	print("space art: ", n, " ", img.get_size())


# ================================================================ ปั้น
func _clay(shape: Callable, k: float) -> void:
	_k = k
	_n = Vector3i(260, 150, 260) if k > 0.6 else Vector3i(150, 90, 150)
	_mid = Vector3(_n) * 0.5
	_mat = PackedByteArray()
	_mat.resize(_n.x * _n.y * _n.z)
	_names = [""]
	_tones = [0.0]
	shape.call()
	_find_surface()


func _paint(ramp: String, tone: float) -> int:
	for i in _names.size():
		if _names[i] == ramp and _tones[i] == tone:
			return i
	_names.append(ramp)
	_tones.append(tone)
	return _names.size() - 1


## เติมก้อน: inside(p) บอกว่าจุดอยู่ในก้อนไหม · c, h = กลางและครึ่งขนาดของกรอบ · twin = ทำอีกข้างด้วย · ramp "" = เจาะออก
func _fill(c: Vector3, h: Vector3, ramp: String, tone: float, twin: bool, inside: Callable) -> void:
	var id := 0 if ramp == "" else _paint(ramp, tone)
	for side: float in ([1.0, -1.0] if twin else [1.0]):
		var cc := Vector3(c.x, c.y, c.z * side) * _k
		var hh := (h * _k).max(Vector3(0.5, 0.5, 0.5))
		var a := Vector3i((cc - hh + _mid).floor()).max(Vector3i.ZERO)
		var b := Vector3i((cc + hh + _mid).ceil()).min(_n)
		for x in range(a.x, b.x):
			for y in range(a.y, b.y):
				for z in range(a.z, b.z):
					var p := (Vector3(x, y, z) + Vector3(0.5, 0.5, 0.5) - _mid - cc) / hh # -1..1 ในกรอบ
					p.z *= side
					if inside.call(p):
						_mat[(x * _n.y + y) * _n.z + z] = id


func _box(c: Vector3, h: Vector3, ramp: String, tone := 0.0, twin := false) -> void:
	_fill(c, h, ramp, tone, twin, func(p: Vector3) -> bool: return absf(p.x) <= 1.0 and absf(p.y) <= 1.0 and absf(p.z) <= 1.0)


## กล่องที่ปลายหัวเรียว: nose = สัดส่วน (สูง กว้าง) ที่หัว, tail = ที่ท้าย · cut = ตัดมุมหน้าตัด
func _taper(c: Vector3, h: Vector3, nose: Vector2, tail: Vector2, ramp: String, tone := 0.0, twin := false, cut := 0.0, lean := 0.0) -> void:
	_fill(c, h, ramp, tone, twin, func(p: Vector3) -> bool:
		var s := tail.lerp(nose, p.x * 0.5 + 0.5)
		var y := absf(p.y - lean * p.x) / maxf(s.x, 0.02)
		var z := absf(p.z) / maxf(s.y, 0.02)
		return y <= 1.0 and z <= 1.0 and y + z <= 2.0 - cut)


func _ball(c: Vector3, h: Vector3, ramp: String, tone := 0.0, twin := false) -> void:
	_fill(c, h, ramp, tone, twin, func(p: Vector3) -> bool: return p.length_squared() <= 1.0)


## ทรงกระบอกตามแกน (0 = x, 1 = y, 2 = z) · hole = รูกลาง (สัดส่วนรัศมี)
func _tube(axis: int, c: Vector3, r: float, half: float, ramp: String, tone := 0.0, twin := false, hole := 0.0) -> void:
	var h := Vector3(r, r, r)
	h[axis] = half
	_fill(c, h, ramp, tone, twin, func(p: Vector3) -> bool:
		p[axis] = 0.0
		var d := p.length_squared()
		return d <= 1.0 and d >= hole * hole)


func _lamp(c: Vector3, h: Vector3, color: String, twin := false) -> void:
	_box(c, h, "*" + color, 0.0, twin)


func _solid(x: int, y: int, z: int) -> bool:
	return x >= 0 and y >= 0 and z >= 0 and x < _n.x and y < _n.y and z < _n.z and _mat[(x * _n.y + y) * _n.z + z] != 0


func _find_surface() -> void:
	_surface.clear()
	var i := -1
	var sx := _n.y * _n.z
	for x in _n.x:
		for y in _n.y:
			for z in _n.z:
				i += 1
				if _mat[i] == 0:
					continue
				if x > 0 and y > 0 and z > 0 and x < _n.x - 1 and y < _n.y - 1 and z < _n.z - 1 and _mat[i - 1] and _mat[i + 1] and _mat[i - _n.z] and _mat[i + _n.z] and _mat[i - sx] and _mat[i + sx]:
					continue
				var nrm := Vector3.ZERO # ผิวหันไปทางที่ว่าง
				for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1)]:
					for r in [1, 2]:
						nrm += Vector3(d) * (float(_solid(x - d.x * r, y - d.y * r, z - d.z * r)) - float(_solid(x + d.x * r, y + d.y * r, z + d.z * r)))
				_surface.append([Vector3(x, y, z) + Vector3(0.5, 0.5, 0.5) - _mid, nrm.normalized(), _mat[i], _seam(x - int(_mid.x), y - int(_mid.y), z - int(_mid.z))])


## ร่องแผ่นและคราบ (ค่าที่บวกกับเฉด)
func _seam(x: int, y: int, z: int) -> float:
	var t := _grain.get_noise_3d(x, y * 1.4, z) * 1.5
	var row := floori(z / 11.0)
	if posmod(x + row * 5, 17) == 0 or posmod(z, 11) == 0:
		t -= 1.1
	elif posmod(x + row * 5, 17) == 1:
		t += 0.5
	return t


# ================================================================ ถ่ายภาพ
func _photo(yaw: float, pitch: float, roll: float, size: int) -> Image:
	var turn := Basis(Vector3.UP, -deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(roll))
	var e := deg_to_rad(pitch)
	var up := Vector3(0, cos(e), -sin(e))
	var out := Vector3(0, sin(e), cos(e)) # เข้าหากล้อง
	var light := (up * 0.8 - Vector3.RIGHT * 0.55 + out * 0.5).normalized()
	var depth := PackedFloat32Array()
	depth.resize(size * size)
	depth.fill(-1e9)
	var tone := PackedFloat32Array()
	tone.resize(size * size)
	var mat := PackedByteArray()
	mat.resize(size * size)
	var half := size * 0.5
	var gap := 2.0 + 1.5 / sin(e) # พื้นราบที่มองเกือบขนานก็ลึกต่างกันต่อพิกเซลมาก ไม่ใช่รอยต่อชิ้น
	for s: Array in _surface:
		var nrm: Vector3 = turn * (s[1] as Vector3)
		if nrm.dot(out) < -0.35:
			continue
		var p: Vector3 = turn * (s[0] as Vector3)
		var sx := p.x + half
		var sy := half - p.dot(up)
		var d := p.dot(out)
		var t: float = 3.3 + nrm.dot(light) * 2.7 + (nrm.y - 0.3) * 0.5 + s[3]
		for ox: float in [-0.3, 0.3]:
			for oy: float in [-0.3, 0.3]:
				var x := int(sx + ox)
				var y := int(sy + oy)
				if x < 1 or y < 1 or x >= size - 1 or y >= size - 1:
					continue
				var i := y * size + x
				if d > depth[i]:
					depth[i] = d
					tone[i] = t
					mat[i] = s[2]
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	for y in range(1, size - 1):
		for x in range(1, size - 1):
			var i := y * size + x
			if mat[i] == 0:
				if mat[i - 1] or mat[i + 1] or mat[i - size] or mat[i + size]: # เส้นขอบนอก
					img.set_pixel(x, y, Color("0a0910"))
				continue
			var n: String = _names[mat[i]]
			if n.begins_with("*"):
				img.set_pixel(x, y, Color(Color(LAMPS[n.substr(1)]), 0.8))
				continue
			var t := tone[i] + float(_tones[mat[i]])
			var step := maxf(maxf(depth[i - 1], depth[i + 1]), maxf(depth[i - size], depth[i + size])) - depth[i]
			if step > gap and step < 1e8: # ชิ้นที่อยู่หลังชิ้นอื่น: เส้นเข้มคั่น
				t = minf(t - 2.2, 1.4)
			elif mat[i - size] == 0 or depth[i] - depth[i - size] > gap: # ขอบบนรับแสง
				t += 1.2
			t += 0.25 if (x + y) % 2 == 0 else -0.25
			img.set_pixel(x, y, Color(RAMPS[n][clampi(roundi(t), 0, 7)]))
	return img


# ================================================================ ยานผู้เล่น (ลำเดียวกับใน hideout) ใหญ่และติดของเพิ่มตามเลเวล
func _ship(tier: int) -> void:
	_taper(Vector3(-2, 0, 0), Vector3(36, 13, 18), Vector2(0.72, 0.7), Vector2(1, 1), "cream", 0.2, false, 0.35)
	_taper(Vector3(40, -2, 0), Vector3(14, 9, 13), Vector2(0.45, 0.4), Vector2(1, 1), "cream", 0.4, false, 0.4)
	_box(Vector3(-2, -11, 0), Vector3(30, 3, 14), "dark")
	_taper(Vector3(-8, 14, 0), Vector3(22, 5, 11), Vector2(0.4, 0.8), Vector2(1, 1), "hull", 0.3, false, 0.2)
	_taper(Vector3(27, 9, 0), Vector3(12, 6, 9), Vector2(0.25, 0.7), Vector2(1, 1), "glass", 0.6, false, 0.4)
	_box(Vector3(17, 11, 0), Vector3(1.5, 5, 10), "brass")
	for x in 3:
		_box(Vector3(-20 + x * 7, 19.5, 0), Vector3(2, 1, 8), "dark", -0.5)
	_box(Vector3(8, 1, 0), Vector3(9, 4, 19), "rust", 0.3)
	# ไอพ่นกลมสองข้าง
	_tube(0, Vector3(-14, 0, 32), 14, 22, "brass", -0.2, true)
	_tube(0, Vector3(-14, 0, 32), 14.8, 3, "dark", 0.6, true)
	_tube(0, Vector3(2, 0, 32), 14.8, 3, "hull", 0.8, true)
	_tube(0, Vector3(8, 0, 32), 12, 3, "dark", 0.0, true, 0.55)
	_tube(0, Vector3(-37, 0, 32), 11.5, 3, "dark", 0.2, true, 0.6)
	_tube(0, Vector3(-37, 0, 32), 6.8, 2.5, "*engine", 0.0, true)
	_box(Vector3(-14, 1, 20), Vector3(10, 4, 5), "hull", 0.0, true)
	# ปีกและหาง
	_taper(Vector3(-14, 3, 58), Vector3(13, 2, 14 + tier * 2), Vector2(1, 1), Vector2(1, 1), "cream", 0.0, true)
	_box(Vector3(-24, 3.6, 58), Vector3(3, 2, 13 + tier * 2), "rust", 0.3, true)
	_taper(Vector3(-16, -2, 73 + tier * 2), Vector3(12, 8, 1.8), Vector2(0.5, 1), Vector2(1, 1), "rust", 0.2, true)
	_lamp(Vector3(-3, 3, 72 + tier * 2), Vector3(1.5, 1.5, 1.5), "cold", true)
	_taper(Vector3(-32, 23, 11), Vector3(9, 11, 1.8), Vector2(0.25, 1), Vector2(1, 1), "rust", 0.1, true)
	_tube(0, Vector3(30, -8, 15), 2.2, 13, "dark", 1.0, true)
	_lamp(Vector3(10, 7, 16.5), Vector3(4, 1.4, 2.2), "warm", true)
	_tube(1, Vector3(-28, 26, 0), 1.2, 9, "dark")
	_lamp(Vector3(-28, 35, 0), Vector3(1.5, 1.5, 1.5), "red")
	if tier >= 2: # ท่อตอร์ปิโด แผ่นเกราะ ขอบทอง
		_tube(0, Vector3(2, -11, 47), 5.5, 14, "dark", 0.6, true)
		_tube(0, Vector3(17, -11, 47), 4, 2, "*red", 0.0, true)
		_box(Vector3(2, -5, 47), Vector3(5, 5, 2), "hull", 0.0, true)
		_box(Vector3(24, -1, 15), Vector3(13, 6, 3), "brass", 0.2, true)
		_box(Vector3(-12, 14.4, 32), Vector3(14, 2, 6), "cream", 0.5, true)
		_taper(Vector3(2, 23, 0), Vector3(10, 4, 6), Vector2(0.5, 0.7), Vector2(1, 1), "steel", 0.4, false, 0.3)
		_tube(0, Vector3(17, 23, 3), 1.6, 8, "dark", 0.8, true)
	if tier >= 3: # ปีกบน วงแหวนโล่ ปืนลำแสงกลางลำ
		_taper(Vector3(-20, 18, 44), Vector3(11, 1.8, 26), Vector2(1, 1), Vector2(1, 1), "steel", 0.3, true)
		_box(Vector3(-20, 9, 33), Vector3(5, 10, 2), "steel", 0.0, true)
		_box(Vector3(-11, 18.4, 44), Vector3(2, 2.2, 26), "brass", 0.4, true)
		_lamp(Vector3(-20, 18, 70), Vector3(5, 1.6, 1.4), "blue", true)
		_tube(0, Vector3(46, -9, 0), 4.5, 16, "steel", 0.5)
		_tube(0, Vector3(63, -9, 0), 3, 2, "*blue")
		_lamp(Vector3(-2, 1, 19), Vector3(20, 1, 1.6), "blue", true)


# ================================================================ ศัตรู
func _skiff() -> void: # เรือเก็บเศษเหล็ก ปะผุ ไม่สมมาตร
	_taper(Vector3(0, 0, 0), Vector3(30, 11, 14), Vector2(0.6, 0.6), Vector2(1, 1), "rust", 0.0, false, 0.3)
	_box(Vector3(6, 3, 8), Vector3(12, 9, 8), "hull", 0.4)
	_box(Vector3(-10, 6, -10), Vector3(11, 7, 6), "steel", -0.2)
	_taper(Vector3(32, -2, 0), Vector3(8, 6, 9), Vector2(0.3, 0.9), Vector2(1, 1), "dark", 0.4)
	_ball(Vector3(14, 13, -2), Vector3(9, 6, 7), "glass", 0.2)
	_tube(0, Vector3(-28, 0, 0), 11, 12, "dark", 0.4)
	_tube(0, Vector3(-41, 0, 0), 8, 2, "*engine")
	_box(Vector3(-4, -3, 26), Vector3(8, 1.8, 14), "rust", 0.5)
	_box(Vector3(-6, -3, -22), Vector3(6, 1.8, 10), "hull", 0.5)
	_tube(0, Vector3(8, -3, 38), 4, 18, "dark", 0.8)
	_tube(0, Vector3(27, -3, 38), 2.4, 4, "dark", 1.4)
	_tube(1, Vector3(-14, 24, 4), 1.3, 14, "dark", 0.6)
	_box(Vector3(-20, 32, 4), Vector3(7, 5, 1), "red", 0.6)
	_lamp(Vector3(22, 5, 9), Vector3(2, 2, 2), "warm", true)
	_box(Vector3(2, 13, 9), Vector3(6, 2, 5), "brass", -0.4)


func _needle() -> void: # โดรนเข็ม ตาเดียว
	_taper(Vector3(8, 0, 0), Vector3(48, 7, 7), Vector2(0.12, 0.12), Vector2(1, 1), "steel", 0.2, false, 0.4)
	_ball(Vector3(-22, 0, 0), Vector3(20, 13, 13), "dark", 0.8)
	_ball(Vector3(-10, 5, 0), Vector3(9, 8, 8), "*cold")
	_tube(0, Vector3(-14, 1, 0), 13.5, 2.5, "brass", 0.0)
	_tube(0, Vector3(-40, 0, 0), 6, 5, "dark", 0.2)
	_tube(0, Vector3(-46, 0, 0), 4, 2, "*blue")
	_taper(Vector3(-24, 4, 27), Vector3(12, 2, 19), Vector2(1, 0.3), Vector2(1, 1), "steel", 0.4, true)
	_box(Vector3(-26, 4, 46), Vector3(16, 3.4, 2), "dark", 0.8, true)
	_lamp(Vector3(-10, 4, 46), Vector3(2, 2, 2), "cold", true)
	_taper(Vector3(-28, -14, 0), Vector3(9, 12, 1.8), Vector2(0.3, 1), Vector2(1, 1), "steel", 0.0)
	_taper(Vector3(-30, 17, 0), Vector3(8, 10, 1.8), Vector2(0.2, 1), Vector2(1, 1), "steel", 0.5)


func _cutter() -> void: # เรือใบมีดของ Redline
	_taper(Vector3(12, 0, 0), Vector3(46, 10, 13), Vector2(0.15, 0.2), Vector2(1, 1), "red", 0.2, false, 0.45)
	_box(Vector3(-24, 3, 0), Vector3(18, 12, 15), "dark", 0.4)
	_taper(Vector3(-14, 16, 0), Vector3(16, 7, 8), Vector2(0.3, 0.6), Vector2(1, 1), "red", 0.6, false, 0.3)
	_taper(Vector3(4, 13, 0), Vector3(8, 4, 6), Vector2(0.2, 0.7), Vector2(1, 1), "glass", 0.4)
	_taper(Vector3(-4, -2, 34), Vector3(40, 6, 6), Vector2(0.2, 0.4), Vector2(1, 1), "red", 0.0, true, 0.3)
	_box(Vector3(-18, -1, 22), Vector3(11, 2.4, 10), "dark", 0.6, true)
	_box(Vector3(-2, 2.5, 34), Vector3(18, 2, 3), "brass", 0.2, true)
	_tube(0, Vector3(-46, -1, 34), 6, 5, "dark", 0.2, true)
	_tube(0, Vector3(-52, -1, 34), 4.2, 2, "*red", 0.0, true)
	_tube(0, Vector3(-44, 3, 0), 9, 5, "dark", 0.0)
	_tube(0, Vector3(-50, 3, 0), 6.5, 2, "*red")
	_taper(Vector3(-32, 25, 0), Vector3(12, 15, 1.8), Vector2(0.15, 1), Vector2(1, 1), "red", 0.4)
	_tube(0, Vector3(30, -7, 9), 2, 14, "dark", 1.0, true)
	_lamp(Vector3(16, 3, 9), Vector3(3, 1.4, 2.6), "red", true)
	_box(Vector3(22, 7, 0), Vector3(12, 1.6, 2), "cream", 0.3)


func _leech() -> void: # สัตว์อวกาศตัวเป็นปล้อง
	for i in 9:
		var r := 19.0 - i * 1.7
		_ball(Vector3(26 - i * 11, sin(i * 0.8) * 6.0, sin(i * 0.6) * 5.0), Vector3(12, r, r * 0.95), "flesh", 0.5 if i % 2 == 0 else -0.6)
		if i % 2 == 1:
			_ball(Vector3(26 - i * 11, sin(i * 0.8) * 6.0 + r * 0.5, r * 0.75), Vector3(3.2, 3.2, 3.2), "*violet", 0.0, true)
	_ball(Vector3(35, 0, 0), Vector3(11, 15, 15), "flesh", 1.0)
	_ball(Vector3(46, 0, 0), Vector3(7, 11, 11), "", 0.0)
	_ball(Vector3(39, 0, 0), Vector3(5, 9, 9), "*violet")
	for i in 7: # ฟันรอบปาก
		var a := TAU * i / 7.0
		_taper(Vector3(48, cos(a) * 12, sin(a) * 12), Vector3(8, 2.6, 2.6), Vector2(0.15, 0.15), Vector2(1, 1), "cream", 0.3)
	for s: float in [-1.0, 1.0]: # ครีบและหนวด
		_taper(Vector3(-6, 2, s * 30), Vector3(20, 1.8, 17), Vector2(1, 0.3), Vector2(1, 1), "flesh", 1.2)
		for i in 9:
			_ball(Vector3(10 - i * 8, -14 - sin(i * 0.7) * 6, s * (14 + i * 1.6)), Vector3(5.5, 3.4 - i * 0.2, 3.4 - i * 0.2), "flesh", -0.2)


func _barge() -> void: # เรือปิดล้อม ปืนใหญ่กลางลำ
	_taper(Vector3(-6, -4, 0), Vector3(58, 13, 24), Vector2(0.8, 0.75), Vector2(1, 1), "hull", 0.0, false, 0.2)
	_box(Vector3(-6, -14, 0), Vector3(48, 4, 19), "dark", 0.0)
	for i in 3:
		_box(Vector3(-40 + i * 21, 14, 14), Vector3(9, 8, 9), ["rust", "steel", "brass"][i], 0.1, true)
	_box(Vector3(-18, 12, 0), Vector3(36, 5, 5), "dark", 0.5)
	_tube(0, Vector3(38, 13, 0), 7, 26, "dark", 0.9)
	_tube(0, Vector3(62, 13, 0), 9, 6, "steel", 0.4, false, 0.5)
	_tube(0, Vector3(60, 13, 0), 4.5, 6, "*red")
	_box(Vector3(18, 14, 0), Vector3(10, 11, 12), "red", 0.1)
	_taper(Vector3(-52, 24, 0), Vector3(9, 14, 13), Vector2(0.7, 0.8), Vector2(1, 1), "hull", 0.5)
	_lamp(Vector3(-43, 31, 0), Vector3(1.6, 2, 9), "warm")
	for y: float in [-9.0, 5.0]:
		_tube(0, Vector3(-66, y, 13), 7, 5, "dark", 0.2, true)
		_tube(0, Vector3(-72, y, 13), 4.8, 2, "*engine", 0.0, true)
	_box(Vector3(6, -4, 27), Vector3(22, 7, 4), "rust", 0.4, true)
	for i in 4:
		_lamp(Vector3(-8 + i * 9, -4, 31), Vector3(1.8, 1.8, 1), "red", true)


func _regent() -> void: # เรือธงของบอส
	_taper(Vector3(10, 0, 0), Vector3(96, 17, 34), Vector2(0.18, 0.12), Vector2(1, 1), "red", 0.0, false, 0.4)
	_taper(Vector3(-6, 13, 0), Vector3(70, 8, 22), Vector2(0.3, 0.2), Vector2(1, 1), "dark", 0.7, false, 0.2)
	_taper(Vector3(-22, 24, 0), Vector3(48, 7, 15), Vector2(0.35, 0.3), Vector2(1, 1), "red", 0.5, false, 0.2)
	_box(Vector3(10, 4, 0), Vector3(60, 2.4, 29), "brass", 0.2)
	_taper(Vector3(-56, 42, 0), Vector3(14, 18, 13), Vector2(0.8, 0.7), Vector2(1, 1), "red", 0.6, false, 0.2)
	_box(Vector3(-54, 60, 0), Vector3(13, 5, 20), "dark", 0.8)
	_lamp(Vector3(-40.5, 60, 0), Vector3(1.6, 2, 16), "warm")
	_tube(1, Vector3(-60, 72, 0), 1.6, 10, "dark", 0.8)
	_lamp(Vector3(-60, 82, 0), Vector3(2, 2, 2), "red")
	_tube(0, Vector3(78, 9, 0), 6.5, 30, "dark", 1.0) # ปืนใหญ่
	_tube(0, Vector3(108, 9, 0), 8.5, 6, "brass", 0.4, false, 0.55)
	_tube(0, Vector3(105, 9, 0), 4.6, 6, "*red")
	for i in 3: # ป้อมปืน
		_tube(1, Vector3(-34 + i * 30, 23 - i * 4, 22 - i * 5), 7, 5, "steel", 0.2, true)
		_tube(0, Vector3(-22 + i * 30, 26 - i * 4, 22 - i * 5), 1.8, 10, "dark", 1.0, true)
	_taper(Vector3(-30, -4, 52), Vector3(50, 7, 12), Vector2(0.15, 0.2), Vector2(1, 1), "red", 0.2, true, 0.3)
	_box(Vector3(-46, -2, 38), Vector3(18, 4, 10), "dark", 0.6, true)
	_box(Vector3(-34, 4, 52), Vector3(24, 2, 4), "brass", 0.2, true)
	for q: Array in [[0, 13.0, 14.0], [30, 8.0, -2.0], [52, 6.0, -4.0]]:
		_tube(0, Vector3(-88, q[2] - 6.0, q[0]), q[1], 6, "dark", 0.2, q[0] != 0)
		_tube(0, Vector3(-95, q[2] - 6.0, q[0]), q[1] * 0.7, 2, "*red", 0.0, q[0] != 0)
	for i in 9:
		_lamp(Vector3(-60 + i * 14, -1, 34 - maxf(0, i - 1) * 3.4), Vector3(2.4, 1.3, 1.6), "warm", true)
	_taper(Vector3(-74, 34, 24), Vector3(16, 20, 2), Vector2(0.1, 1), Vector2(1, 1), "red", 0.4, true)


# ================================================================ สถานที่
func _anvil() -> void: # อู่ลอยฟ้า: วงแหวนกับหอกลาง
	_tube(1, Vector3(0, 0, 0), 78, 5, "steel", 0.2, false, 0.8)
	_tube(1, Vector3(0, 6, 0), 74, 2, "brass", 0.2, false, 0.9)
	for i in 12:
		var a := TAU * i / 12.0
		_box(Vector3(cos(a) * 70, 7, sin(a) * 70), Vector3(6, 5, 6), "hull" if i % 3 else "rust", 0.3)
		_lamp(Vector3(cos(a) * 70, 13, sin(a) * 70), Vector3(2, 1.6, 2), "warm" if i % 2 else "cold")
	_box(Vector3(0, 0, 0), Vector3(72, 3, 5), "dark", 0.7)
	_box(Vector3(0, 0, 0), Vector3(5, 3, 72), "dark", 0.7)
	_tube(1, Vector3(0, 0, 0), 24, 9, "hull", 0.2)
	_tube(1, Vector3(0, 12, 0), 19, 6, "cream", 0.0)
	_tube(1, Vector3(0, 28, 0), 11, 14, "steel", 0.2)
	_tube(1, Vector3(0, 44, 0), 15, 4, "brass", 0.0)
	_ball(Vector3(0, 50, 0), Vector3(10, 8, 10), "glass", 0.8)
	_tube(1, Vector3(0, 60, 0), 1.4, 10, "dark")
	_lamp(Vector3(0, 70, 0), Vector3(2, 2, 2), "red")
	for i in 10:
		var a := TAU * i / 10.0
		_lamp(Vector3(cos(a) * 18.6, 12, sin(a) * 18.6), Vector3(1.8, 2, 1.8), "warm")
	for s: float in [-1.0, 1.0]: # เครน
		_box(Vector3(s * 40, 20, 30), Vector3(2.4, 18, 2.4), "rust", 0.4)
		_box(Vector3(s * 40 - s * 10, 37, 30), Vector3(18, 2.2, 2.2), "rust", 0.8)
		_box(Vector3(s * 24, 29, 30), Vector3(1, 7, 1), "dark")


func _night_flyer() -> void: # เรือเดินสมุทรยักษ์แห่งอวกาศ (ด่าน 2)
	_taper(Vector3(6, 0, 0), Vector3(118, 17, 26), Vector2(0.4, 0.2), Vector2(0.9, 0.8), "steel", -0.2, false, 0.45)
	_taper(Vector3(-6, 17, 0), Vector3(88, 5, 20), Vector2(0.8, 0.5), Vector2(1, 1), "cream", 0.0, false, 0.2)
	_taper(Vector3(-14, 26, 0), Vector3(62, 5, 14), Vector2(0.8, 0.6), Vector2(1, 1), "steel", 0.4, false, 0.2)
	_taper(Vector3(30, 35, 0), Vector3(14, 7, 12), Vector2(0.6, 0.8), Vector2(1, 1), "brass", 0.0, false, 0.2)
	_lamp(Vector3(44, 36, 0), Vector3(1.5, 2.4, 8), "cold")
	for i in 3:
		_tube(1, Vector3(-44 + i * 24, 38, 0), 6.5, 11, "rust" if i == 1 else "steel", 0.3)
		_tube(1, Vector3(-44 + i * 24, 49, 0), 7.2, 2, "brass", 0.0)
	for i in 17:
		_lamp(Vector3(-78 + i * 10, 17, 20.5 - maxf(0, i - 6) * 0.95), Vector3(2.6, 1.5, 1.6), "warm" if i % 4 else "cold", true)
		if i < 13:
			_lamp(Vector3(-70 + i * 10, 4, 22.0 - maxf(0, i - 5) * 1.6), Vector3(1.6, 1.6, 1.6), "warm", true)
	_box(Vector3(0, 9, 0), Vector3(100, 1.6, 24), "brass", 0.2)
	for z: float in [16.0, 0.0]:
		_tube(0, Vector3(-112, 0, z), 9, 8, "dark", 0.3, z != 0.0)
		_tube(0, Vector3(-120, 0, z), 6, 2, "*blue", 0.0, z != 0.0)
	_taper(Vector3(-60, 4, 44), Vector3(28, 2.4, 22), Vector2(1, 0.4), Vector2(1, 1), "steel", 0.3, true)
	_lamp(Vector3(-82, 5, 62), Vector3(3, 2, 2), "cold", true)
	_taper(Vector3(-92, 36, 0), Vector3(18, 22, 2.4), Vector2(0.2, 1), Vector2(1, 1), "steel", 0.5)


func _quiet_star() -> void: # เรือโดยสารร้าง หักกลางลำ
	_taper(Vector3(-44, 0, 0), Vector3(44, 15, 20), Vector2(1, 1), Vector2(0.8, 0.8), "dark", 0.6, false, 0.4)
	_taper(Vector3(-46, 15, 0), Vector3(34, 5, 14), Vector2(1, 1), Vector2(0.8, 0.8), "cream", -1.0, false, 0.2)
	_taper(Vector3(52, -6, 10), Vector3(36, 13, 18), Vector2(0.3, 0.25), Vector2(1, 1), "dark", 0.7, false, 0.4)
	_taper(Vector3(48, 7, 10), Vector3(24, 4, 12), Vector2(0.5, 0.5), Vector2(1, 1), "cream", -0.8)
	for q: Array in [[4, 6, -4, 5], [10, -6, 9, 4], [6, 3, 14, 3], [14, 12, -10, 3], [2, -10, 2, 4]]:
		_box(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.6, q[3]), "rust", -0.4)
	_ball(Vector3(2, 2, 0), Vector3(12, 14, 16), "", 0.0)
	_ball(Vector3(-20, 14, 16), Vector3(11, 9, 9), "", 0.0)
	_box(Vector3(-20, 6, 8), Vector3(9, 1.6, 9), "rust", 0.2)
	_lamp(Vector3(-44, 22, 0), Vector3(2.4, 2.4, 2.4), "red")
	_lamp(Vector3(-62, 3, 18), Vector3(2, 1.6, 2), "red", true)
	_tube(0, Vector3(-90, 0, 9), 7, 5, "dark", 0.0, true)
	_taper(Vector3(-68, 26, 0), Vector3(12, 14, 2), Vector2(0.2, 1), Vector2(1, 1), "dark", 0.8)


func _bastion() -> void: # ป้อมโจรสลัดบนดาวเคราะห์น้อย
	_ball(Vector3(0, -14, 0), Vector3(84, 34, 72), "rock", -0.2)
	for q: Array in [[-50, -8, 32, 28], [44, -14, 40, 30], [30, -10, -46, 26], [-34, -16, -44, 30]]:
		_ball(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.7, q[3]), "rock", 0.3)
	_tube(1, Vector3(0, 18, 0), 46, 7, "dark", 0.7)
	_tube(1, Vector3(0, 25, 0), 42, 2, "red", 0.3)
	_box(Vector3(0, 34, 0), Vector3(20, 14, 20), "red", 0.1)
	_taper(Vector3(0, 60, 0), Vector3(12, 16, 12), Vector2(1, 0.8), Vector2(1, 0.8), "dark", 0.8)
	_box(Vector3(0, 78, 0), Vector3(16, 4, 16), "red", 0.5)
	_lamp(Vector3(0, 70, 11), Vector3(8, 2.4, 1.6), "red")
	_lamp(Vector3(12, 70, 0), Vector3(1.6, 2.4, 8), "red")
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var c := Vector3(cos(a) * 40, 32, sin(a) * 40)
		_tube(1, c, 7, 12, "dark", 0.8)
		_tube(1, c + Vector3(0, 13, 0), 8.4, 2.4, "red", 0.4)
		_tube(0, c + Vector3(12, 8, 0), 2, 12, "dark", 1.2)
		_lamp(c + Vector3(0, 17, 0), Vector3(2, 2, 2), "warm")
	_box(Vector3(0, 26, 46), Vector3(14, 11, 6), "dark", 0.4)
	_lamp(Vector3(0, 25, 52), Vector3(9, 8, 1.2), "warm")
	_box(Vector3(0, 25, 53), Vector3(1.2, 9, 1.2), "dark")


func _rock(n: int, r: float) -> void:
	var g := FastNoiseLite.new()
	g.seed = n * 7
	g.frequency = 0.9 / r
	_fill(Vector3.ZERO, Vector3.ONE * r * 1.35, "rock", 0.0, false, func(p: Vector3) -> bool:
		return p.length() * 1.35 <= 0.92 + g.get_noise_3dv(p * r * 1.35) * 0.75)
	if n % 2 == 1:
		_ball(Vector3(r * 0.4, r * 0.55, r * 0.3), Vector3.ONE * r * 0.22, "*warm" if n == 3 else "ice", 0.5)


func _crate() -> void:
	_box(Vector3.ZERO, Vector3(8, 6, 7), "brass", 0.0)
	_box(Vector3.ZERO, Vector3(8.6, 1.4, 7.6), "dark", 0.6)
	_box(Vector3.ZERO, Vector3(1.6, 6.6, 7.6), "dark", 0.6)
	_lamp(Vector3(0, 7, 0), Vector3(1.4, 1, 1.4), "cold")


func _scrap() -> void:
	_box(Vector3.ZERO, Vector3(5, 1.6, 4), "steel", 0.8)
	_box(Vector3(1, 1, 0), Vector3(1.6, 4, 1.6), "rust", 0.6)
	_lamp(Vector3(-3, 2, 1), Vector3(1.4, 1.2, 1.4), "cold")


func _buoy() -> void: # ทุ่นนำทาง: ไฟบนเสา แผงรับแสงสองข้าง
	_tube(1, Vector3(0, -2, 0), 4.2, 2.6, "steel")
	_tube(1, Vector3(0, -5.5, 0), 2.6, 1.6, "dark")
	_tube(1, Vector3(0, 0.6, 0), 4.8, 0.6, "brass", 0.1)
	_box(Vector3(0, -2, 8.2), Vector3(2.4, 0.6, 3.4), "glass", 0.0, true)
	_box(Vector3(0, -2, 5), Vector3(0.6, 0.6, 1.4), "dark", 0.0, true)
	_tube(1, Vector3(0, 4, 0), 0.9, 3.0, "dark")
	_lamp(Vector3(0, 7.6, 0), Vector3(1.6, 1.6, 1.6), "warm")
