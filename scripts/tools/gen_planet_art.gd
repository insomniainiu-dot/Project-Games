extends "res://scripts/tools/gen_wreck_art.gd"
## วาดของบนดาวที่เดินได้ (Ashara / Palewick / Old Brume) เป็นภาพพิกเซล -> art/planet/*.png
##   godot --headless --path . --script res://scripts/tools/gen_planet_art.gd   แล้ว --headless --import
## ฉากที่เอาไปใช้: world/planet/ · ความโปร่งของพิกเซล: 255 = ผิวธรรมดา, LIT (204) = เรืองแสงเอง
## ground.png = ลายพื้น 5 แบบต่อกันแนวนอน ช่องละ 128: ทราย แผ่นแตก มอส แผ่นปู กรวด (R = เข้มอ่อน)

const PDIR := "res://art/planet/"
const TILE := 128
const GLASS := ["1a1210", "3d2414", "6e431d", "a36a2a", "cf953c", "ecc061", "fbe39a", "fff7d6"]
const STONE := ["19130f", "33261c", "54402e", "785e44", "9c7f5e", "bd9f79", "d9c09a", "f0dfbf"]
const ICE := ["0d1a2c", "1b3550", "2f5878", "4c82a0", "74abc0", "a3cfd8", "cfeaec", "f4fdfb"]
const SNOW := ["1c2536", "34445c", "546a84", "7e97ab", "a6bcc8", "c8d9de", "e4eff0", "fbfffd"]
const SLATE := ["0c0e16", "181c28", "282e3e", "3b4456", "515d70", "6d7b8c", "8f9ca9", "bac4cb"]
const BONE := ["221d1c", "443b36", "6c6055", "948777", "b8ab98", "d4c9b5", "e9e1d0", "faf6ea"]
const FROND := ["0a1712", "12291c", "1e4129", "315c33", "4c7a3c", "72994a", "a0b965", "d2d995"]
const TEAL := ["071719", "0d2b2e", "154548", "226465", "368883", "5aaea0", "92d2bd", "d2f2de"]
const PLUM := ["140d1c", "271833", "41284e", "5f3c6b", "805588", "a578a5", "c9a3c2", "ecd4e2"]
const CORAL := ["200d18", "431a2a", "6e2b3d", "9c4450", "c56765", "e09282", "f3bfa6", "ffe6cf"]
const ASHEN := ["1d1a26", "38334a", "5a5470", "817b94", "a9a3b6", "cbc7d1", "e6e3e6", "fcfaf6"]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PDIR))
	_grain.seed = 91
	_grain.frequency = 0.09
	_grain.fractal_octaves = 2
	var jobs := {
		"glass_a": _crystals.bind(84, 92, GLASS, [[40, 88, 13, 76, 0.1], [22, 90, 9, 46, -0.32], [60, 90, 10, 54, 0.38], [34, 91, 7, 26, -0.1]], 0.1),
		"glass_b": _crystals.bind(52, 44, GLASS, [[24, 41, 8, 34, 0.25], [13, 42, 6, 22, -0.4], [37, 42, 6, 20, 0.5]], 0.12),
		"column": _column.bind(118), "column_low": _column.bind(52), "arch": _ruin_arch, "obelisk": _obelisk, "palm": _palm, "reed": _reed.bind(FROND, "d9b26a"),
		"ice_a": _crystals.bind(70, 66, ICE, [[32, 63, 11, 52, -0.08], [18, 64, 8, 34, -0.36], [50, 64, 9, 38, 0.36]], 0.06),
		"ice_b": _crystals.bind(104, 140, ICE, [[50, 136, 17, 126, 0.06], [28, 137, 12, 80, -0.22], [76, 137, 13, 90, 0.26], [40, 138, 9, 40, -0.14], [64, 138, 8, 34, 0.12]], 0.06),
		"snowrock": _rock.bind(76, 48, SLATE, SNOW), "dome": _dome, "antenna": _antenna, "derrick": _derrick, "ore": _ore, "rib": _rib, "jaw": _jaw,
		"snow_tuft": _reed.bind(SNOW, "cfeaec"), "vent": _vent_rock, "moss": _moss.bind(TEAL, "7ff0d0"),
		"lantern_a": _mushroom.bind(92, 124, 40, 26, CORAL, ASHEN, "ffd98a"), "lantern_b": _mushroom.bind(48, 58, 20, 13, PLUM, ASHEN, "ffb0c8"), "coral": _coral, "reef_tuft": _moss.bind(CORAL, "ffc090"),
		"stormrock": _rock.bind(84, 70, PLUM, SLATE), "rod": _rod, "nest": _nest, "hull": _wreck_hull, "turbine": _turbine,
		"paletree": _pale_tree, "monolith": _monolith, "bloom": _moss.bind(ASHEN, "bfe4ff"), "raftlamp": _raft_lamp, "tanks": _tanks,
		"beacon": _beacon.bind(false), "beacon_on": _beacon.bind(true), "cache": _cache.bind(false), "cache_open": _cache.bind(true),
		"case_dates": _case_plant.bind(FROND, "ffb45a"), "case_glass": _case_shard.bind(GLASS), "case_ore": _case_shard.bind(ICE), "case_spore": _case_plant.bind(CORAL, "ffd98a"), "case_seed": _case_plant.bind(ASHEN, "9fe0ff"),
		"case_box": _case_box, "den": _den}
	for n: String in jobs:
		rng.seed = hash(n)
		(jobs[n] as Callable).call()
		_ink()
		img.save_png(ProjectSettings.globalize_path(PDIR + n + ".png"))
	rng.seed = 5
	_ground()
	img.save_png(ProjectSettings.globalize_path(PDIR + "ground.png"))
	print("planet art: ", jobs.size() + 1, " images")
	quit()


# ================================================================ แปรง
func _light_px(x: int, y: int, c: String) -> void:
	_px(x, y, Color(Color(c), LIT))


## แท่งผลึก: โคน (x, y) กว้าง w สูง l เอียง lean · หน้าซ้ายสว่าง หน้าขวาเข้ม
func _crystal(x: float, y: float, w: float, l: float, lean: float, ramp: Array, glow: float) -> void:
	var up := Vector2(sin(lean), -cos(lean))
	var side := Vector2(-up.y, up.x)
	var ridge := rng.randf_range(-0.35, -0.05)
	var steps := rng.randf_range(0, 40)
	for j in img.get_height():
		for i in img.get_width():
			var p := Vector2(i + 0.5 - x, j + 0.5 - y)
			var v := p.dot(up) / l
			var u := p.dot(side)
			if v < -0.03 or v > 1.0:
				continue
			var tip := 0.7 + 0.1 * signf(u - ridge * w) * -1.0
			var hw := w * 0.5 * (lerpf(0.82, 1.0, v / tip) if v < tip else (1.0 - v) / (1.0 - tip))
			if absf(u) > hw:
				continue
			var f := u / maxf(hw, 0.01)
			var t := 5.4 if f < ridge else (3.9 if f < 0.45 else 2.4)
			if v > tip:
				t += 1.1
			t += (0.35 - v) * -1.6 + _noise(i * 0.7 + steps, j * 2.2) * 1.5
			if absf(f - ridge) < 1.2 / maxf(hw, 1.0): # สันแสง
				t = 7.0
			if fposmod(v * l * 0.5 + u * 0.9 + steps, 13.0) < 1.0: # รอยร้าวข้างใน
				t -= 1.6
			var c := _c(ramp, clampi(roundi(t), 1, 7))
			if glow > 0.0 and t > 6.4 and rng.randf() < 0.75:
				c.a = LIT
			_px(i, j, c)


func _crystals(w: int, h: int, ramp: Array, all: Array, glow: float) -> void:
	_new(w, h)
	for i in range(all.size() - 1, -1, -1):
		var q: Array = all[i]
		_crystal(q[0], q[1], q[2], q[3], q[4], ramp, glow)
	for i in w / 3: # เศษที่โคน
		var x := rng.randi_range(6, w - 8)
		_rect(x, h - rng.randi_range(2, 5), rng.randi_range(1, 4), rng.randi_range(1, 3), _c(ramp, rng.randi_range(3, 6)))


## ก้อนหินเหลี่ยม มีของคลุมด้านบน (หิมะ/ฝุ่น)
func _rock(w: int, h: int, ramp: Array, cap: Array) -> void:
	_new(w, h)
	var lumps := [[0.5, 0.0, 0.62, 1.0, 3.6], [0.24, 0.0, 0.44, 0.62, 3.0], [0.78, 0.0, 0.42, 0.54, 3.2]]
	for q: Array in lumps:
		var cx: float = q[0] * w
		var hw: float = q[2] * w * 0.5
		var top: float = h - 2 - q[3] * (h - 5)
		var pts: Array = [Vector2(cx - hw, h - 2), Vector2(cx - hw * 0.94, lerpf(h, top, 0.45)), Vector2(cx - hw * 0.5, lerpf(h, top, 0.86)), Vector2(cx - hw * 0.08, top),
			Vector2(cx + hw * 0.42, lerpf(h, top, 0.9)), Vector2(cx + hw * 0.86, lerpf(h, top, 0.56)), Vector2(cx + hw, h - 2)]
		_form(pts, ramp, q[4], Vector2(-2.4, -1.8), 2.5)
		_seam(Vector2(cx - hw * 0.08, top + 3), Vector2(cx + hw * 0.1, h - 4), ramp, 3)
		_seam(Vector2(cx + hw * 0.42, lerpf(h, top, 0.85)), Vector2(cx + hw * 0.34, h - 6), ramp, 2)
	var src := img.duplicate() as Image
	for x in w: # คลุมเฉพาะผิวบน หนาบางไม่เท่ากัน
		for y in h:
			if src.get_pixel(x, y).a > 0.5:
				var thick := roundi(4.5 + _noise(x * 1.6, 7) * 9.0)
				for j in thick:
					_px(x, y + j, _c(cap, 7 if j == 0 else (6 if j < thick - 2 else 4)))
				break


func _reed(ramp: Array, tip: String) -> void:
	_new(30, 30)
	for i in 15:
		var x := 15.0 + rng.randf_range(-6, 6)
		var lean := (x - 15.0) * 0.09 + rng.randf_range(-0.25, 0.25)
		var l := rng.randi_range(12, 26)
		var t := rng.randi_range(3, 6)
		for k in l:
			var at := Vector2(x + lean * k + lean * k * k * 0.03, 29 - k)
			_px(int(at.x), int(at.y), _c(ramp, t + (1 if k > l - 4 else 0) - (1 if k < 4 else 0)))
		if rng.randf() < 0.3:
			_rect(int(x + lean * l + lean * l * l * 0.03), 28 - l, 2, 3, Color(tip))


func _moss(ramp: Array, dot: String) -> void:
	_new(40, 24)
	for i in 9:
		var r := rng.randf_range(3.0, 6.0)
		_disc(rng.randf_range(7, 33), 23 - r * rng.randf_range(0.5, 1.6), r, ramp, rng.randi_range(3, 4))
	for i in 7:
		var x := rng.randi_range(5, 34)
		var y := rng.randi_range(5, 16)
		if img.get_pixel(x, y).a > 0.5:
			for k in rng.randi_range(2, 6):
				_px(x, y - k, _c(ramp, 5))
				if k > 0:
					_light_px(x, y - k - 1, dot)
			_light_px(x + 1, y - 1, dot)


## เส้นโค้งหนาไล่โทน (กิ่ง ก้าน ซี่โครง): จุดควบคุม 3 จุด ความหนาโคน -> ปลาย
func _limb(a: Vector2, b: Vector2, c: Vector2, w0: float, w1: float, ramp: Array, tone: float) -> void:
	var n := int(a.distance_to(b) + b.distance_to(c))
	for y in img.get_height():
		for x in img.get_width():
			var p := Vector2(x + 0.5, y + 0.5)
			var best := 1e9
			var at := 0.0
			var side := 0.0
			for i in range(0, n + 1, 2):
				var t := i / float(n)
				var q := a.lerp(b, t).lerp(b.lerp(c, t), t)
				var d := p.distance_squared_to(q)
				if d < best:
					best = d
					at = t
					side = (p - q).dot(SUN)
			var hw := lerpf(w0, w1, at) * 0.5
			if sqrt(best) <= hw:
				_px(x, y, _c(ramp, clampi(roundi(tone + side / maxf(hw, 1.0) * 2.4 + _noise(x, y * 1.5) * 1.1), 1, 7)))


# ================================================================ Ashara
func _column(h: int) -> void:
	_new(44, h + 4)
	var top := 4 if h > 60 else 10
	_tube(11, top + 8, 22, h - top - 16, STONE, 3)
	for x: int in [15, 20, 25, 30]: # ร่องเสา
		_rect(x, top + 10, 1, h - top - 20, _c(STONE, 2))
	for y in range(top + 26, h - 14, 24):
		_quad(9, y, 26, 6, STONE, 4.4)
	_quad(6, h - 9, 32, 10, STONE, 4.0)
	_quad(3, h - 2, 38, 5, STONE, 3.4)
	if h > 60:
		_quad(7, top + 2, 30, 8, STONE, 4.8)
		_quad(4, top - 3, 36, 6, STONE, 5.2)
		for i in 5: # แถบไฟโบราณยังเรืองอยู่
			_lit(20, 38 + i * 7, 4, 3, "ffb45a")
	else: # หัก
		for x in range(9, 35):
			var cut := int(top + 8 + 6 * absf(sin(x * 0.55)) + rng.randi_range(0, 2))
			for y in range(0, cut):
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	for i in 5:
		_streak(rng.randi_range(12, 31), rng.randi_range(top + 14, h - 16), rng.randi_range(4, 9))


func _ruin_arch() -> void:
	_new(170, 136)
	for s: int in [0, 1]:
		var x := 6 if s == 0 else 128
		var top := 26 if s == 0 else 38
		_quad(x, top, 36, 108 - top + 24, STONE, 3.6, Vector2(-1.6, -1.4), 2.0)
		for y in range(top + 14, 128, 15):
			_seam(Vector2(x + 1, y), Vector2(x + 35, y), STONE, 3)
			_seam(Vector2(x + (12 if (y / 15) % 2 else 24), y - 14), Vector2(x + (12 if (y / 15) % 2 else 24), y), STONE, 3)
		_quad(x - 4, 124, 44, 10, STONE, 4.2)
	_form([Vector2(2, 28), Vector2(8, 8), Vector2(60, 3), Vector2(112, 6), Vector2(128, 12), Vector2(134, 30), Vector2(118, 28), Vector2(96, 24), Vector2(52, 24), Vector2(36, 32)], STONE, 4.4, Vector2(-1.2, -2.2), 2.0)
	for x: int in [34, 60, 86, 110]:
		_seam(Vector2(x, 6), Vector2(x + 2, 25), STONE, 3)
	for i in 6:
		_lit(46 + i * 10, 13, 5, 3, "ffb45a" if i != 3 else "7a4a2a")
	_reach_vines(18, 34, 5)


func _reach_vines(x0: int, y0: int, n: int) -> void:
	for i in n:
		var x := x0 + rng.randi_range(-8, 16)
		for k in rng.randi_range(12, 34):
			_px(x + roundi(sin(k * 0.4 + i) * 1.4), y0 + k, _c(FROND, 4 if k % 3 else 5))


func _obelisk() -> void:
	_new(48, 122)
	_form([Vector2(15, 112), Vector2(18, 16), Vector2(24, 4), Vector2(30, 16), Vector2(33, 112)], STONE, 4.0, Vector2(-3.2, -1.2), 2.0)
	_seam(Vector2(25, 14), Vector2(26, 110), STONE, 4)
	for i in 6:
		var y := 26 + i * 13
		_lit(20, y, 3, 5, "ffcf7a")
		_lit(24, y + (3 if i % 2 else 0), 3, 2, "ffcf7a")
	_quad(8, 108, 32, 9, STONE, 3.8)
	_quad(3, 115, 42, 6, STONE, 3.2)


func _palm() -> void:
	_new(120, 134)
	_limb(Vector2(54, 131), Vector2(50, 84), Vector2(64, 44), 11, 6, HULL, 4.0)
	for i in 14: # ข้อลำต้น
		var y := 126 - i * 6
		var x := 0
		while x < 120 and img.get_pixel(x, y).a < 0.5:
			x += 1
		for k in 9:
			if x + k < 120 and img.get_pixel(x + k, y).a > 0.5:
				_px(x + k, y, _c(HULL, 2))
	for i in 11:
		var a := lerpf(-2.95, -0.2, i / 10.0) + rng.randf_range(-0.06, 0.06)
		var l := rng.randf_range(40, 54)
		var from := Vector2(64, 42)
		var mid := from + Vector2(cos(a), sin(a) - 0.25) * l * 0.62
		var to := from + Vector2(cos(a) * l * 1.05, sin(a) * l * 0.55 + 24.0 * absf(cos(a)))
		var tone := 5 if a < -1.5 else 3
		for k in 40:
			var t := k / 39.0
			var p := from.lerp(mid, t).lerp(mid.lerp(to, t), t)
			var leaf := sin(t * PI) * 9.0 + 2.0
			for j in int(leaf):
				_px(int(p.x + j * 0.25 * signf(cos(a))), int(p.y + j), _c(FROND, tone + (2 if j == 0 else 0 if j < leaf * 0.6 else -1) - (1 if k % 3 == 0 else 0)))
	for q: Vector2 in [Vector2(58, 48), Vector2(66, 51), Vector2(71, 47)]:
		_disc(q.x, q.y, 4.4, RUST, 4)


# ================================================================ Palewick
func _dome() -> void:
	_new(176, 104)
	for y in range(6, 92):
		for x in range(12, 164):
			var p := Vector2((x + 0.5 - 88) / 74.0, (y + 0.5 - 90) / 82.0)
			var r := p.length()
			if r > 1.0:
				continue
			var t := 4.0 - p.x * 2.4 - p.y * 1.6 - 1.4 + _noise(x, y) * 0.8
			var rib := absf(fposmod(asin(clampf(p.x / maxf(sqrt(1.0 - p.y * p.y), 0.01), -1.0, 1.0)) * 3.2, 1.0) - 0.5)
			if rib > 0.44:
				t -= 1.6
			if absf(fposmod(-p.y * 4.0, 1.0) - 0.5) > 0.46:
				t -= 1.2
			_px(x, y, _c(CREAM, clampi(roundi(t), 1, 7)))
			if r > 0.93 and p.y < -0.25: # หิมะบนยอด
				_px(x, y, _c(SNOW, 7 if r > 0.965 else 6))
	for q: Array in [[40, 48], [122, 48]]: # หน้าต่างไฟ
		_rect(q[0] - 2, q[1] - 2, 20, 16, _c(DARK, 1))
		_lit(q[0], q[1], 16, 12, "ffc672")
		_rect(q[0] + 7, q[1], 2, 12, _c(DARK, 2))
	_quad(68, 44, 40, 52, HULL, 4.0, Vector2(-1.6, -1.2), 2.0) # โถงประตู
	_quad(74, 52, 28, 44, DARK, 3.0)
	_lit(77, 56, 22, 4, "9fe8ff")
	_seam(Vector2(88, 62), Vector2(88, 94), DARK, 3)
	_quad(4, 90, 168, 10, SLATE, 4.0)
	for x in range(4, 172):
		for j in int(4 + _noise(x * 1.4, 3) * 6.0):
			_px(x, 100 - j, _c(SNOW, 6 if j else 5))
	_lit(86, 3, 4, 4, "ff7a5a")


func _antenna() -> void:
	_new(74, 150)
	for y in range(14, 146): # โครงถัก
		var hw := lerpf(3.0, 13.0, (y - 14) / 132.0)
		for s: float in [-1.0, 1.0]:
			_rect(int(37 + s * hw) - 1, y, 3, 1, _c(SLATE, 5 if s < 0.0 else 3))
		if y % 14 == 0:
			_rect(int(37 - hw), y, int(hw * 2.0), 2, _c(SLATE, 4))
		var k := (y % 14) / 14.0
		_px(int(37 - hw + hw * 2.0 * k), y, _c(SLATE, 4))
		_px(int(37 + hw - hw * 2.0 * k), y, _c(SLATE, 3))
	for y in range(18, 52): # จานรับ
		for x in range(26, 72):
			var p := Vector2((x - 48) / 20.0, (y - 34) / 15.0)
			if p.length() < 1.0:
				_px(x, y, _c(CREAM, clampi(roundi(4.0 + p.x * 2.0 + p.y * 1.4), 1, 7)))
	_limb(Vector2(48, 34), Vector2(58, 30), Vector2(66, 22), 3, 2, DARK, 4)
	_lit(65, 19, 4, 4, "ff7a5a")
	_lit(35, 8, 4, 5, "ff7a5a")
	_quad(20, 142, 36, 7, SNOW, 5.6)


func _derrick() -> void:
	_new(150, 176)
	for s: float in [-1.0, 1.0]:
		_limb(Vector2(75 + s * 54, 168), Vector2(75 + s * 32, 90), Vector2(75 + s * 9, 14), 8, 6, RUST if s < 0.0 else HULL, 4.2)
	for y: int in [40, 72, 104, 136]:
		var hw := lerpf(9, 54, (y - 14) / 154.0)
		_quad(75 - hw, y, hw * 2.0, 6, HULL, 4.0)
		_limb(Vector2(75 - hw, y + 2), Vector2(75, y + 16), Vector2(75 + hw * 1.15, y + 30), 3, 3, HULL, 3.4)
	_quad(58, 6, 34, 12, BRASS, 4.4)
	_tube(70, 18, 10, 128, SLATE, 4) # ก้านเจาะ
	for y in range(24, 144, 7):
		for i in 10:
			_px(70 + i, y + i / 3, _c(SLATE, 7 if i < 4 else 2))
	_form([Vector2(60, 142), Vector2(90, 142), Vector2(82, 162), Vector2(75, 174), Vector2(68, 162)], SLATE, 4.4, Vector2(-2.6, -0.6), 2.0)
	_quad(100, 118, 30, 24, CREAM, 4.0)
	_lit(104, 124, 14, 8, "ffc672")
	_hazard(16, 166, 40, 6)
	_hazard(94, 166, 40, 6)
	for x: int in [22, 122]:
		_quad(x - 14, 170, 32, 6, SNOW, 5.8)


func _ore() -> void:
	_new(80, 46)
	for i in 26:
		var x := rng.randf_range(12, 68)
		var pile := 1.0 - absf(x - 40) / 34.0
		var y := 40.0 - rng.randf_range(0, 28) * pile
		var r := rng.randf_range(4, 8)
		var pts: Array = []
		for k in 6:
			pts.append(Vector2(x, y) + Vector2.from_angle(k * TAU / 6.0 + rng.randf() * 0.5) * r)
		_form(pts, ICE if i % 3 == 0 else SLATE, 3.8, Vector2(-2.0, -2.0), 1.0)


func _rib() -> void:
	_new(110, 168)
	_limb(Vector2(88, 166), Vector2(110, 40), Vector2(14, 8), 17, 5, BONE, 4.4)
	for i in 5: # รอยร้าว
		var y := 50 + i * 22
		for x in range(70, 100):
			if img.get_pixel(x, y).a > 0.5 and rng.randf() < 0.6:
				_px(x, y + int(_noise(x * 2.0, y) * 4.0), _c(BONE, 2))
	for x in range(0, 110): # หิมะเกาะบนหลัง
		for y in 168:
			if img.get_pixel(x, y).a > 0.5:
				for j in 4:
					_px(x, y + j, _c(SNOW, 7 if j < 2 else 5))
				break
	for i in 9:
		_disc(72 + i * 4, 165 - (3 if i % 2 else 0), 6, SNOW, 4)


func _jaw() -> void:
	_new(176, 116)
	_form([Vector2(8, 82), Vector2(18, 44), Vector2(52, 20), Vector2(98, 12), Vector2(140, 26), Vector2(166, 58), Vector2(168, 84), Vector2(130, 88), Vector2(70, 92)], BONE, 4.6, Vector2(-1.8, -2.8), 3.0)
	_form([Vector2(112, 36), Vector2(134, 38), Vector2(142, 54), Vector2(128, 66), Vector2(110, 58)], DARK, 1.6, Vector2.ZERO, 2.0) # เบ้าตา
	_lit(123, 48, 4, 4, "9fe8ff")
	_form([Vector2(30, 52), Vector2(42, 46), Vector2(44, 56), Vector2(34, 62)], DARK, 1.8, Vector2.ZERO, 1.0)
	for i in 9: # ฟัน
		var x := 16 + i * 12
		_form([Vector2(x, 82), Vector2(x + 9, 83), Vector2(x + 5, 104 + (i % 3) * 3)], BONE, 5.4, Vector2(-1.6, -1.0), 1.0)
	for q: Array in [[Vector2(60, 24), Vector2(74, 62)], [Vector2(98, 16), Vector2(92, 48)], [Vector2(150, 40), Vector2(146, 78)]]:
		_seam(q[0], q[1], BONE, 4)
	for x in 176:
		for y in 116:
			if img.get_pixel(x, y).a > 0.5:
				if y < 62:
					for j in int(5 + _noise(x * 1.3, 2) * 6):
						_px(x, y + j, _c(SNOW, 7 if j < 2 else 5))
				break
	for x in range(4, 172):
		for j in int(9 + _noise(x * 0.9, 9) * 14.0):
			_px(x, 115 - j, _c(SNOW, 6 if j > 3 else 5))


func _vent_rock() -> void:
	_new(74, 52)
	_form([Vector2(4, 50), Vector2(16, 26), Vector2(26, 10), Vector2(36, 14), Vector2(48, 9), Vector2(58, 24), Vector2(70, 50)], SLATE, 3.4, Vector2(-3.0, -1.6), 2.5)
	_form([Vector2(27, 12), Vector2(37, 9), Vector2(47, 12), Vector2(43, 17), Vector2(31, 17)], DARK, 1.4, Vector2.ZERO, 1.0)
	for q: Array in [[34, 18, 22], [40, 17, 16], [28, 18, 12]]: # น้ำแร่เรืองแสงไหล
		var x: int = q[0]
		for k in int(q[2]):
			_light_px(x + roundi(sin(k * 0.35) * 2.0), int(q[1]) + k, "58e6c8" if k % 4 else "c0fff0")
			_px(x + 1 + roundi(sin(k * 0.35) * 2.0), int(q[1]) + k, _c(TEAL, 4))
	for i in 10:
		_disc(rng.randf_range(8, 66), 48, rng.randf_range(2, 4), TEAL, 4)


# ================================================================ Old Brume
## เห็ดโคม: หมวกครึ่งวงรี ครีบเรืองข้างใต้
func _mushroom(w: int, h: int, r: int, cap_h: int, cap: Array, stem: Array, glow: String) -> void:
	_new(w, h)
	var c := Vector2(w * 0.5, h * 0.36)
	_limb(Vector2(w * 0.46, h - 2), Vector2(w * 0.56, h * 0.7), Vector2(c.x, c.y), r * 0.42, r * 0.28, stem, 4.2)
	for y in range(int(c.y), int(c.y + r * 0.3)): # ครีบใต้หมวก
		var hw := r * (1.0 - (y - c.y) / (r * 0.3)) * 0.92
		for x in range(int(c.x - hw), int(c.x + hw)):
			_px(x, y, Color(Color(glow).darkened(0.0 if x % 3 else 0.35), LIT))
	for y in range(int(c.y - cap_h), int(c.y + 3)):
		for x in range(int(c.x - r), int(c.x + r) + 1):
			var p := Vector2((x + 0.5 - c.x) / r, (y + 0.5 - c.y - 2) / cap_h)
			if p.length() < 1.0:
				_px(x, y, _c(cap, clampi(roundi(3.8 - p.x * 1.8 - p.y * 2.2 - 0.8 + _noise(x, y) * 1.0), 1, 7)))
	for i in int(r * 0.35): # จุดเรืองบนหมวก
		var p := c + Vector2(rng.randf_range(-0.75, 0.75) * r, rng.randf_range(-0.7, -0.05) * cap_h)
		if img.get_pixelv(Vector2i(p)).a > 0.5:
			_lit(int(p.x), int(p.y), 2, 2, glow)
	for i in 6:
		_disc(w * 0.46 + rng.randf_range(-r * 0.4, r * 0.4), h - 3, rng.randf_range(2, 4), stem, 3)


func _coral() -> void:
	_new(84, 76)
	for i in 9:
		var a := lerpf(-2.7, -0.45, i / 8.0)
		var to := Vector2(42, 72) + Vector2(cos(a) * 36, sin(a) * rng.randf_range(44, 64))
		var mid := Vector2(42 + cos(a) * 24, 60 + sin(a) * 16)
		_limb(Vector2(42, 73), mid, to, 8, 4, CORAL, 4.2)
		_disc(to.x, to.y, 3.6, CORAL, 5)
		_lit(int(to.x) - 1, int(to.y) - 1, 2, 2, "ffe0a0")


func _rod() -> void:
	_new(60, 156)
	_rock_base(30, 154, 26, 34, PLUM)
	_tube(27, 26, 6, 102, BRASS, 4)
	for y in range(40, 118, 13):
		_quad(22, y, 16, 5, SLATE, 4.6)
	for i in 3:
		_limb(Vector2(30, 34), Vector2(30 + (i - 1) * 16, 30), Vector2(30 + (i - 1) * 20, 8), 3, 2, BRASS, 5.0)
		_lit(29 + (i - 1) * 20, 5, 3, 4, "cfc0ff")
	_reach_wire(30, 60)


func _reach_wire(x: int, y: int) -> void:
	for k in 60:
		_px(x + 4 + int(k * 0.35), y + int(k * 1.1), _c(DARK, 3))


func _rock_base(cx: float, y: float, hw: float, h: float, ramp: Array) -> void:
	_form([Vector2(cx - hw, y), Vector2(cx - hw * 0.7, y - h * 0.6), Vector2(cx - hw * 0.2, y - h), Vector2(cx + hw * 0.35, y - h * 0.85), Vector2(cx + hw * 0.8, y - h * 0.5), Vector2(cx + hw, y)], ramp, 3.4, Vector2(-2.6, -1.6), 2.0)


func _nest() -> void:
	_new(112, 62)
	for i in 70:
		var a := rng.randf_range(0, TAU)
		var c := Vector2(56 + cos(a) * 38, 40 + sin(a) * 13)
		var d := Vector2.from_angle(a + PI * 0.5 + rng.randf_range(-0.5, 0.5)) * rng.randf_range(8, 18)
		_limb(c - d * Vector2(1, 0.45), c + Vector2(0, -2), c + d * Vector2(1, 0.45), 3, 2, HULL if i % 3 else PLUM, rng.randf_range(2.6, 5.0))
	for q: Array in [[42, 32, 9.0], [58, 28, 10.0], [72, 33, 8.5]]:
		_disc(q[0], q[1], q[2], TEAL, 4)
		for k in 6:
			_light_px(int(q[0]) + rng.randi_range(-5, 5), int(q[1]) + rng.randi_range(-6, 4), "a8ffe8")
	for i in 26:
		var x := rng.randf_range(18, 94)
		_limb(Vector2(x - 9, 50 + rng.randf_range(-3, 5)), Vector2(x, 46), Vector2(x + 9, 50 + rng.randf_range(-3, 5)), 3, 2, HULL, rng.randf_range(2.6, 4.6))


func _wreck_hull() -> void:
	_new(236, 124)
	_form([Vector2(6, 118), Vector2(16, 62), Vector2(54, 26), Vector2(120, 12), Vector2(182, 28), Vector2(206, 44), Vector2(196, 64), Vector2(222, 76), Vector2(212, 94), Vector2(228, 118)], CREAM, 3.6, Vector2(-1.8, -2.8), 3.0)
	for x: int in [48, 86, 124, 162]:
		_seam(Vector2(x, 14), Vector2(x + 8, 116), CREAM, 3)
	_seam(Vector2(18, 66), Vector2(200, 62), CREAM, 3)
	_quad(24, 74, 166, 12, RUST, 4.2)
	_form([Vector2(134, 30), Vector2(164, 26), Vector2(182, 44), Vector2(168, 68), Vector2(150, 62), Vector2(138, 72), Vector2(128, 50)], DARK, 1.6, Vector2(-0.6, -0.8), 2.0) # รูโหว่
	for i in 5:
		_limb(Vector2(138 + i * 9, 32), Vector2(140 + i * 8, 48), Vector2(136 + i * 10, 62), 2, 2, HULL, 4)
	for i in 4:
		_rect(44 + i * 20, 42, 12, 10, _c(DARK, 1))
		if i in [1, 3]:
			_lit(46 + i * 20, 44, 8, 6, "ffc672")
	for i in 14:
		_streak(rng.randi_range(20, 200), rng.randi_range(40, 96), rng.randi_range(8, 20))
	for i in 16:
		_disc(rng.randf_range(14, 222), 118, rng.randf_range(3, 6), PLUM, 3)


func _turbine() -> void:
	_new(92, 92)
	_rock_base(46, 90, 40, 18, PLUM)
	_annulus(Vector2(46, 44), 30, 41, CREAM, 4.0, 1.0)
	for y in range(12, 78):
		for x in range(12, 82):
			var p := Vector2(x + 0.5 - 46, y + 0.5 - 44)
			if p.length() < 30.0:
				var a := fposmod(p.angle() + p.length() * 0.03, TAU / 9.0) / (TAU / 9.0)
				_px(x, y, _c(DARK, 1 if a > 0.72 else int(5.0 - a * 4.0)))
	_disc(46, 44, 9, BRASS, 4)
	for i in 4:
		_streak(24 + i * 13, 66, 10)


func _pale_tree() -> void:
	_new(126, 150)
	_limb(Vector2(62, 148), Vector2(54, 100), Vector2(66, 66), 13, 7, ASHEN, 4.0)
	for q: Array in [[Vector2(22, 38), 5], [Vector2(48, 20), 5], [Vector2(82, 16), 5], [Vector2(106, 40), 4], [Vector2(94, 66), 4]]:
		_limb(Vector2(64, 76), Vector2(64, 50), q[0], 6, 3, ASHEN, float(q[1]) - 0.6)
	for i in 80: # พวงใบซีดห้อยลง
		var a := rng.randf_range(-PI, 0.35)
		var p := Vector2(64 + cos(a) * rng.randf_range(20, 52), 46 + sin(a) * rng.randf_range(12, 36))
		_disc(p.x, p.y, rng.randf_range(3, 6.5), ASHEN, 4 if p.x > 70 else 5)
	for i in 26:
		var x := rng.randi_range(14, 112)
		var y := rng.randi_range(38, 62)
		for k in rng.randi_range(8, 26):
			_px(x, y + k, _c(ASHEN, 5 if k % 4 else 6))
		_light_px(x, y + 26, "a8e0ff")
		_light_px(x, y + 27, "e0f8ff")


func _monolith() -> void:
	_new(58, 130)
	_form([Vector2(8, 128), Vector2(12, 20), Vector2(24, 4), Vector2(46, 12), Vector2(50, 128)], SLATE, 3.8, Vector2(-3.0, -1.4), 2.5)
	for i in 5: # วงอักขระ
		var y := 26 + i * 18
		for k in 16:
			var a := k * TAU / 16.0
			if (k + i) % 5 != 0:
				_light_px(int(30 + cos(a) * 6.0), int(y + sin(a) * 6.0), "a8e0ff")
		_lit(29, y - 1, 2, 3, "e0f8ff")
	for x in range(6, 52):
		for j in int(6 + _noise(x * 1.8, 1) * 9.0):
			_px(x, 129 - j, _c(TEAL, 4 if j > 2 else 3))


func _raft_lamp() -> void:
	_new(34, 110)
	_quad(8, 100, 18, 8, SLATE, 4.0)
	_tube(14, 26, 6, 76, SLATE, 4)
	_quad(7, 8, 20, 20, BRASS, 4.0)
	_lit(10, 11, 14, 14, "ffd98a")
	_rect(16, 11, 2, 14, _c(BRASS, 2))
	_quad(4, 4, 26, 5, BRASS, 5.0)
	for i in 3:
		_px(17, 3 - i, _c(BRASS, 5))


func _tanks() -> void:
	_new(98, 78)
	for i in 3:
		var x := 6 + i * 30
		_tube(x, 14 + (i % 2) * 6, 26, 56 - (i % 2) * 6, CREAM if i != 1 else RUST, 4)
		_quad(x - 1, 8 + (i % 2) * 6, 28, 8, SLATE, 4.4)
		_quad(x - 1, 40, 28, 5, SLATE, 4.0)
		_lit(x + 10, 50, 4, 10, "ffd98a" if i != 1 else "ff7a5a")
	_quad(2, 68, 94, 8, SLATE, 3.6)


# ================================================================ ของในเคส
func _beacon(on: bool) -> void:
	_new(44, 76)
	_quad(6, 66, 32, 8, SLATE, 3.8)
	_form([Vector2(12, 66), Vector2(16, 28), Vector2(28, 28), Vector2(32, 66)], HULL, 4.0, Vector2(-2.0, -1.0), 2.0)
	_quad(11, 20, 22, 9, BRASS, 4.4)
	_quad(17, 42, 10, 12, DARK, 2.4)
	if on:
		for r in [9]:
			for y in range(1, 20):
				for x in range(12, 32):
					if Vector2(x + 0.5 - 22, y + 0.5 - 11).length() < r:
						_light_px(x, y, "eafff8" if Vector2(x - 20, y - 8).length() < 4.0 else "7ff0d0")
		_lit(19, 44, 6, 8, "7ff0d0")
	else:
		_disc(22, 11, 9, SLATE, 3)
		_lit(20, 47, 4, 2, "ff6a4a")


func _cache(open: bool) -> void:
	_new(52, 44)
	_quad(4, 20, 44, 22, SLATE, 4.0, Vector2(-1.4, -1.0), 2.0)
	_hazard(6, 32, 40, 4)
	if open:
		_quad(6, 4, 40, 10, SLATE, 3.0)
		_quad(7, 14, 38, 8, DARK, 1.6)
	else:
		_quad(3, 12, 46, 11, HULL, 4.4, Vector2(-1.4, -1.0), 2.0)
		_quad(21, 17, 10, 10, BRASS, 5.0)
		_lit(24, 20, 4, 4, "7ff0d0")


func _case_box() -> void:
	_new(40, 34)
	_quad(3, 8, 34, 24, RUST, 4.2, Vector2(-1.6, -1.0), 2.0)
	_quad(2, 4, 36, 7, BRASS, 4.6)
	_rect(17, 14, 6, 14, _c(CREAM, 6))
	_rect(13, 18, 14, 6, _c(CREAM, 6))
	_lit(6, 26, 4, 3, "7ff0d0")


func _case_shard(ramp: Array) -> void:
	_crystals(38, 40, ramp, [[18, 37, 9, 32, 0.12], [9, 38, 6, 18, -0.4], [28, 38, 6, 20, 0.45]], 0.5)
	for i in 6:
		_light_px(rng.randi_range(12, 24), rng.randi_range(8, 30), ramp[7])


func _case_plant(ramp: Array, glow: String) -> void:
	_new(38, 42)
	for i in 5:
		var a := lerpf(-2.6, -0.5, i / 4.0)
		var to := Vector2(19, 38) + Vector2(cos(a) * 13, sin(a) * (22.0 if i % 2 else 28.0))
		_limb(Vector2(19, 40), Vector2(19 + cos(a) * 9, 34 + sin(a) * 4), to, 3, 2, ramp, 4.4)
		_disc(to.x, to.y, 4.2, ramp, 4)
		for y in range(-2, 2):
			for x in range(-2, 2):
				_light_px(int(to.x) + x, int(to.y) + y, glow)


func _den() -> void:
	_new(150, 92)
	_form([Vector2(3, 90), Vector2(10, 48), Vector2(34, 18), Vector2(72, 5), Vector2(112, 14), Vector2(138, 42), Vector2(147, 90)], SLATE, 3.6, Vector2(-2.4, -2.2), 3.0)
	_form([Vector2(44, 90), Vector2(46, 58), Vector2(60, 40), Vector2(82, 38), Vector2(98, 54), Vector2(104, 90)], DARK, 1.2, Vector2(0, -0.8), 2.0)
	for q: Array in [[62, 62], [82, 62]]:
		_lit(q[0], q[1], 5, 3, "ff7a4a")
	for i in 7:
		_disc(rng.randf_range(40, 108), 88, rng.randf_range(2, 4), BONE, 5)
	for q: Array in [[Vector2(28, 26), Vector2(24, 86)], [Vector2(118, 20), Vector2(124, 84)]]:
		_seam(q[0], q[1], SLATE, 3)


# ================================================================ ลายพื้น (ต่อขอบได้)
func _wrap_noise(x: float, y: float, f: float, off: float) -> float: # noise บนทอรัส: ซ้ายต่อขวา บนต่อล่าง
	var a := x / TILE * TAU
	var b := y / TILE * TAU
	var r := TILE * f / TAU
	return _grain.get_noise_3d(cos(a) * r + off + sin(b) * r * 0.7, sin(a) * r - off, cos(b) * r + sin(b) * r * 0.7)


## ระยะสั้นสุดเมื่อลายวนซ้ำ
func _wrap(d: Vector2) -> Vector2:
	return Vector2(wrapf(d.x, -TILE * 0.5, TILE * 0.5), wrapf(d.y, -TILE * 0.5, TILE * 0.5))


func _ground() -> void:
	img = Image.create(TILE * 5, TILE, false, Image.FORMAT_RGBA8)
	var seeds: Array[Vector2] = []
	for i in 400:
		var p := Vector2(rng.randf() * TILE, rng.randf() * TILE) # ห่างกันพอ แผ่นไม่แตกเป็นเศษ
		if seeds.all(func(s: Vector2) -> bool: return _wrap(s - p).length() > 17.0):
			seeds.append(p)
	for y in TILE:
		for x in TILE:
			var n := _wrap_noise(x, y, 1.0, 0.0)
			var fine := _wrap_noise(x, y, 4.0, 40.0)
			var tones: Array[float] = []
			var wave := sin((y + n * 26.0) / TILE * TAU * 9.0) # ทราย: ริ้วลม
			tones.append(0.5 + wave * 0.13 + fine * 0.3)
			var near := 1e9 # แผ่นแตก: เซลล์โวโรนอย วัดระยะตั้งฉากถึงรอยต่อ
			var own := 0
			for i in seeds.size():
				var l := _wrap(seeds[i] - Vector2(x, y)).length()
				if l < near:
					near = l
					own = i
			var me := _wrap(seeds[own] - Vector2(x, y))
			var crack := 1e9
			for i in seeds.size():
				if i != own:
					var to := _wrap(seeds[i] - Vector2(x, y))
					crack = minf(crack, (me + to).dot((to - me).normalized()) * 0.5)
			tones.append(0.1 if crack < 0.8 else (0.86 if crack < 1.9 else 0.5 + (own % 5 - 2) * 0.05 + fine * 0.2))
			tones.append(0.44 + n * 0.5 + (0.24 if rng.randf() < 0.14 else 0.0) - (0.24 if rng.randf() < 0.12 else 0.0) + fine * 0.3) # มอส
			var brick := Vector2i(posmod(x + (32 if (y / 32) % 2 else 0), 64), y % 32) # แผ่นปู
			var slab := 0.14 if brick.x == 0 or brick.y == 0 else (0.8 if brick.x == 1 or brick.y == 1 else 0.52 + fine * 0.26)
			tones.append(slab + (0.0 if brick.x < 4 else n * 0.14))
			tones.append(0.44 + fine * 0.4) # กรวด (เติมก้อนทีหลัง)
			for k in 5:
				var t := clampf(floorf(tones[k] * 9.0 + rng.randf() * 0.5) / 8.0, 0.0, 1.0)
				img.set_pixel(k * TILE + x, y, Color(t, t, t))
	for i in 150:
		var c := Vector2i(rng.randi_range(0, TILE - 1), rng.randi_range(0, TILE - 1))
		var r := rng.randf_range(1.2, 4.2)
		for dy in range(-5, 6):
			for dx in range(-5, 6):
				var l := Vector2(dx, dy * 1.4).length()
				if l <= r:
					var t := 0.12 if l > r - 0.9 and dy > 0 else (0.9 if dx + dy < -r * 0.5 else 0.62)
					img.set_pixel(4 * TILE + posmod(c.x + dx, TILE), posmod(c.y + dy, TILE), Color(t, t, t))
