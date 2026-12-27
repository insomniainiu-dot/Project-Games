extends "res://scripts/tools/gen_lander_art.gd"
## วาดข้างในซากยานโดยสาร The Quiet Star เป็นภาพพิกเซล -> art/ship/wreck/*.png และแผ่นผิวพื้น art/ship/liner.png
##   godot --headless --path . --script res://scripts/tools/gen_wreck_art.gd   แล้ว --headless --import
## ฉากที่เอาไปประกอบ: world/wreck_hall.gd
## ความโปร่งของพิกเซล: 255 = ผิวธรรมดา, POW = ไฟที่ติดเมื่อมีไฟฟ้า, EMG = ไฟฉุกเฉิน/เรืองเอง ติดตลอด

const WDIR := "res://art/ship/wreck/"
const POW := 0.75
const EMG := 0.9
const W := 176 # ผนัง 1 ช่วง
const H := 216
const IVORY := ["12171a", "262e2f", "414b46", "636c61", "87897a", "aaa892", "c9c4aa", "e6dfc6"]
const WINE := ["14090f", "2b101a", "481a27", "6a2a33", "8c4040", "ab5f54", "c98a74", "e2b89c"]
const SEA := ["08131a", "10232b", "1b3840", "2b5257", "42706f", "649089", "93b3a4", "c6d6c3"]
const INKY := "0c0f12"
const FONT := {"Q": "01110100011000110001101011001001101", "U": "10001100011000110001100011000101110", "I": "01110001000010000100001000010001110",
	"E": "11111100001000011110100001000011111", "T": "11111001000010000100001000010000100", "S": "01111100001000001110000010000111110",
	"A": "01110100011000111111100011000110001", "R": "11110100011000111110101001001010001", "H": "10001100011000111111100011000110001"}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(WDIR))
	_grain.seed = 57
	_grain.frequency = 0.09
	_grain.fractal_octaves = 2
	var jobs := {"wall_airlock": _airlock, "wall_sign": _sign, "wall_window": _window, "wall_breach": _breach, "wall_bar": _bar, "wall_pods": _pods_wall,
		"wall_vault": _vault, "vault_in": _vault_in, "shutter": _shutter, "sofa": _sofa, "piano": _piano, "chandelier": _chandelier, "counter": _counter,
		"stool": _stool, "sleeper": _sleeper.bind(false), "sleeper_open": _sleeper.bind(true), "luggage": _luggage, "cart": _cart, "desk": _desk,
		"breaker": _breaker, "wild": _wild, "vine": _vine, "rubble": _rubble.bind(70, 26), "rubble2": _rubble.bind(38, 16), "girder": _girder, "core": _core,
		"f_chair": _f_chair, "f_cup": _f_cup, "f_book": _f_book, "f_bottle": _f_bottle, "f_case": _f_case}
	for n: String in jobs:
		rng.seed = hash(n)
		(jobs[n] as Callable).call()
		if not n.begins_with("wall") and not n in ["vault_in", "shutter"]:
			_ink()
		img.save_png(ProjectSettings.globalize_path(WDIR + n + ".png"))
		print("wreck art: ", n, " ", img.get_size())
	rng.seed = 404
	_liner()
	img.save_png(ProjectSettings.globalize_path(OUT + "liner.png"))
	_normals().save_png(ProjectSettings.globalize_path(OUT + "liner_n.png"))
	quit()


# ================================================================ แปรงเพิ่ม
func _glow(x: int, y: int, w: int, h: int, c: String, kind := POW) -> void:
	_rect(x, y, w, h, Color(Color(c), kind))


## ตัดเส้นขอบเข้มรอบชิ้น
func _ink() -> void:
	var src := img.duplicate() as Image
	for y in img.get_height():
		for x in img.get_width():
			if src.get_pixel(x, y).a < 0.95:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + d
				if _bare(src, q) and not _bare(src, Vector2i(x, y) - d) and not _bare(src, Vector2i(x, y) - d * 2): # ชิ้นบางคงสีเดิม
					img.set_pixel(x, y, Color(INKY))
					break



static func _bare(src: Image, q: Vector2i) -> bool:
	return q.x < 0 or q.y < 0 or q.x >= src.get_width() or q.y >= src.get_height() or src.get_pixelv(q).a < 0.1


## เนื้อผิวเก่า: ไล่โทนเป็นหย่อมคม
func _field(x: int, y: int, w: int, h: int, ramp: Array, tone: float, grad := 0.9) -> void:
	for j in h:
		for i in w:
			var t := tone + (0.5 - j / float(h)) * grad + (0.5 - i / float(w)) * grad * 0.5 + _noise(x + i, y + j) * 1.1
			_px(x + i, y + j, _c(ramp, clampi(roundi(t), 1, 7)))


## แผ่นบุผนัง: ร่องเข้มรอบแผ่น ขอบรับแสง และเส้นทองฝังที่หลุดหายเป็นช่วง
func _panel(x: int, y: int, w: int, h: int, ramp: Array, tone: float, inlay := true) -> void:
	_rect(x, y, w, h, _c(ramp, 0))
	_field(x + 1, y + 1, w - 2, h - 2, ramp, tone)
	_rect(x + 1, y + 1, w - 2, 1, _c(ramp, int(tone) + 2))
	_rect(x + 1, y + 1, 1, h - 2, _c(ramp, int(tone) + 1))
	_rect(x + 1, y + h - 2, w - 2, 1, _c(ramp, int(tone) - 2))
	_rect(x + w - 2, y + 1, 1, h - 2, _c(ramp, int(tone) - 1))
	if not inlay:
		return
	for i in range(4, w - 4):
		for q: int in [4, h - 5]:
			if _noise(x + i * 0.6, y + q) > -0.32:
				_px(x + i, y + q, _c(BRASS, 4 if (i + q) % 5 else 5))
				_px(x + i, y + q + 1, _c(ramp, int(tone) - 2))
	for j in range(4, h - 4):
		for q: int in [4, w - 5]:
			if _noise(x + q, y + j * 0.6) > -0.32:
				_px(x + q, y + j, _c(BRASS, 4))


func _sd(p: Vector2, c: Vector2, half: Vector2, top: float, bottom: float) -> float:
	var r := top if p.y < c.y else bottom
	var q := (p - c).abs() - half + Vector2(r, r)
	return minf(maxf(q.x, q.y), 0.0) + q.max(Vector2.ZERO).length() - r


## ช่องเจาะผนังมีกรอบหนา: ข้างในโปร่ง (คืนค่าพิกเซลในช่องผ่าน inner ถ้ามี)
func _hole(c: Vector2, half: Vector2, top: float, bottom: float, thick: float, ramp: Array, tone: int) -> void:
	for y in range(int(c.y - half.y - thick - 2), int(c.y + half.y + thick + 2)):
		for x in range(int(c.x - half.x - thick - 2), int(c.x + half.x + thick + 2)):
			var p := Vector2(x + 0.5, y + 0.5)
			var d := _sd(p, c, half, top, bottom)
			if d <= 0.0:
				_px(x, y, Color(0, 0, 0, 0))
			elif d < thick:
				var n := Vector2(_sd(p + Vector2(1, 0), c, half, top, bottom) - d, _sd(p + Vector2(0, 1), c, half, top, bottom) - d)
				var l := n.dot(SUN)
				var t := tone + (1 if l > 0.3 else 0 if l > -0.4 else -1) + roundi(_noise(x, y) * 0.8)
				if d < 1.0 or d > thick - 1.0:
					t = 0
				elif d < 2.2:
					t = tone + (2 if l < -0.2 else -1) # ขอบใน: หันเข้าช่อง รับแสงกลับข้าง
				elif d > thick - 2.2:
					t = tone + (2 if l > 0.1 else -1)
				elif absf(d - thick * 0.5) < 0.6 and thick > 7.0:
					t = tone - 2
				_px(x, y, _c(ramp, clampi(t, 0, 7)))


func _text(s: String, x: int, y: int, k: int, dead: Array) -> void:
	for i in s.length():
		if s[i] == " ":
			x += 4 * k
			continue
		var g: String = FONT[s[i]]
		for q in 35:
			if g[q] == "1":
				@warning_ignore("integer_division")
				var at := Vector2i(x + q % 5 * k, y + q / 5 * k)
				_rect(at.x + 1, at.y + 1, k, k, Color(INKY))
				if i in dead:
					_rect(at.x, at.y, k, k, _c(BRASS, 3))
					_px(at.x, at.y, _c(BRASS, 4))
				else:
					_glow(at.x, at.y, k, k, "ffe2b0")
		x += 6 * k


## ของที่อยู่หลังแผ่นผนังหลุด: ท่อและสายไฟมืด ๆ
func _guts(x: int, y: int) -> Color:
	var row := posmod(y * 3 + int(_noise(x * 0.25, y * 2.0) * 5.0), 17)
	if row < 4:
		return _c(DARK, 4 - row)
	if posmod(x + int(_noise(x, 9.0) * 6.0), 23) < 3:
		return _c(RUST, 2 + (1 if posmod(x, 23) == 0 else 0))
	return _c(DARK, 1 if _noise(x * 2.0, y * 2.0) > 0.0 else 0)


## แผ่นผนังหลุดเป็นรอยแหว่ง + คราบน้ำ + ราเขียวริมพื้น
func _decay(torn: int, x0 := 16, x1 := 160) -> void:
	for k in torn:
		var c := Vector2(rng.randi_range(x0, x1), rng.randi_range(44, 140))
		var r := rng.randf_range(7, 15)
		var off := rng.randf() * 90.0
		var inside := func(p: Vector2) -> bool:
			var v := (p - c) * Vector2(1.0, 0.72)
			return v.length() < r + _noise(off + v.angle() * 9.0, c.x) * 11.0
		for y in range(int(c.y - 40), int(c.y + 40)):
			for x in range(int(c.x - 30), int(c.x + 30)):
				if x < 0 or y < 0 or x >= W or y >= H or img.get_pixel(x, y).a < 0.95 or not inside.call(Vector2(x, y)):
					continue
				var c2 := _guts(x, y)
				if not inside.call(Vector2(x, y - 2)) or not inside.call(Vector2(x - 2, y)):
					c2 = Color(INKY)
				elif not inside.call(Vector2(x, y + 1)) or not inside.call(Vector2(x + 1, y)):
					c2 = _c(IVORY, 6)
				_px(x, y, c2)
	for k in 9:
		_streak(rng.randi_range(4, W - 6), [26, 34, 158][k % 3], rng.randi_range(8, 40))
	for y in range(120, H - 9):
		for x in W:
			var low := (y - 120) / 90.0
			if img.get_pixel(x, y).a > 0.95 and _noise(x * 1.5 + 400.0, y * 1.2) + low * 0.55 > 0.86:
				_px(x, y, _c(LEAF, 2 + roundi(_noise(x * 3.0, y * 3.0) + 0.4)))


# ================================================================ ผนัง
## โครงผนังห้องโถงเรือสำราญ: บัว แถบไฟ แผ่นบุสีงา ไม้บุล่าง เสาทอง
func _base(columns := 4) -> void:
	_new(W, H)
	_field(0, 0, W, H, IVORY, 3.4)
	_field(0, 0, W, 9, DARK, 2.6)
	_field(0, 10, W, 15, IVORY, 4.6, 1.6)
	for y: int in [9, 25]:
		_rect(0, y, W, 1, _c(BRASS, 6))
		_rect(0, y + 1, W, 1, _c(BRASS, 3))
		_rect(0, y + 2, W, 1, Color(INKY))
	for k in 8: # ลายพัดบนบัว
		var cx := k * 22 + 11
		for a in 5:
			var v := Vector2.from_angle(-PI * (0.14 + a * 0.18))
			for d in range(3, 11):
				_px(int(cx + v.x * d), int(24 + v.y * d), _c(BRASS, 5 if d > 7 else 4))
		_rect(cx - 2, 22, 5, 2, _c(BRASS, 6))
	for k in 6: # แถบไฟซ่อน
		if rng.randf() < 0.85:
			_glow(18 + k * 24, 29, 20, 2, "ffd79a")
	var step := 140.0 / columns
	for k in columns:
		_panel(int(18 + k * step), 35, int(step) - 2, 114, IVORY, 4.0)
	_rect(0, 151, W, 7, _c(BRASS, 1))
	_field(0, 152, W, 4, BRASS, 4.2, 2.5)
	_rect(0, 152, W, 1, _c(BRASS, 6))
	_field(0, 158, W, 47, HULL, 1.6)
	for k in 7:
		_panel(16 + k * 21, 162, 19, 40, HULL, 2.4, false)
	_field(0, 205, W, 11, DARK, 2.0)
	_rect(0, 205, W, 1, _c(BRASS, 5))
	_rect(0, 206, W, 1, Color(INKY))
	for s in 2: # เสาแบนริมช่วง ต่อกับช่วงข้าง ๆ เป็นเสาเดียว
		var x := 0 if s == 0 else W - 13
		_rect(x, 26, 13, 180, Color(INKY))
		for i in 12:
			var u := (i + (12 if s == 0 else 0)) / 24.0
			var t := 3.0 + 2.6 * sin(u * PI * 0.9 + 0.5) - (2.2 if i % 4 == 0 else 0.0)
			for y in range(28, 204):
				_px(x + i + s, y, _c(IVORY, clampi(roundi(t + _noise(x + i, y) * 0.8), 1, 7)))
		for y: int in [28, 146, 196]:
			_field(x, y, 13, 8, BRASS, 3.8, 2.4)
			_rect(x, y, 13, 1, _c(BRASS, 6))
			_rect(x, y + 8, 13, 1, Color(INKY))


func _sconce(x: int, y: int) -> void: # โคมติดผนังทรงพัด
	_quad(x - 3, y + 8, 7, 14, BRASS, 4)
	for j in 11:
		var w := 3 + (10 - j) * 0.75
		_rect(int(x - w), y + j - 1, int(w * 2) + 1, 1, _c(BRASS, 2))
		_glow(int(x - w + 1), y + j - 1, int(w * 2) - 1, 1, "fff0cc" if j < 4 else "ffcf8a")
	_rect(x - 11, y - 2, 23, 1, _c(BRASS, 6))


func _airlock() -> void:
	_base()
	_decay(2)
	var c := Vector2(88, 140)
	for y in range(62, 206):
		for x in range(10, 167):
			var p := Vector2(x + 0.5, y + 0.5) - c
			var d := p.length()
			var l := p.normalized().dot(SUN)
			var a := posmod(int(p.angle() / TAU * 48.0 + 48.0), 6)
			if d < 40: # บานประตู
				var t := 3.0 + l * d / 30.0 + _noise(x, y)
				if d > 38 or absf(d - 27) < 0.8 or absf(d - 11) < 0.7:
					t = 0
				elif absf(d - 26) < 0.9 or d > 36.6:
					t = 5.5 if l > 0 else 1.5
				elif d > 28 and a == 0:
					t -= 1.6
				_px(x, y, _c(STEEL, clampi(roundi(t), 0, 7)))
			elif d < 47: # แถบเตือน
				var t := 5 if l > 0.2 else 4 if l > -0.4 else 3
				_px(x, y, Color(INKY) if d > 46 else _c(BRASS, t) if posmod(int(p.angle() / TAU * 56.0 + 56.0), 2) == 0 else _c(DARK, t - 3))
			elif d < 66: # กรอบนอก
				var t := 3.2 + l * 1.6 + _noise(x, y) * 0.9
				if d > 65 or absf(d - 56) < 0.7:
					t = 0
				elif d > 63.4:
					t = 6 if l > 0 else 2
				_px(x, y, _c(DARK, clampi(roundi(t), 0, 7)))
	for k in 12: # หมุดใหญ่
		var v := Vector2.from_angle(TAU * k / 12.0 + 0.2) * 60.5
		if c.y + v.y < 200:
			_disc(c.x + v.x, c.y + v.y, 2.6, BRASS, 4)
	for k in 3: # พวงมาลัยหมุนเปิด
		var v := Vector2.from_angle(TAU * k / 3.0 + 0.5)
		for d in range(3, 20):
			_disc(c.x + v.x * d, c.y + v.y * d, 1.6, RUST, 4)
	for k in 40:
		var v := Vector2.from_angle(TAU * k / 40.0) * 19.0
		_disc(c.x + v.x, c.y + v.y, 1.9, RUST, 5)
	_disc(c.x, c.y, 5, BRASS, 4)
	for s: int in [-1, 1]: # ไฟแดงฉุกเฉิน
		_quad(88 + s * 40 - 8, 66, 16, 9, DARK, 3)
		_glow(88 + s * 40 - 5, 68, 10, 5, "ff5a3c", EMG)
		_glow(88 + s * 40 - 3, 69, 4, 2, "ffc0a0", EMG)
	_glow(74, 48, 28, 6, "ff6a48", EMG)
	_rect(73, 47, 30, 1, Color(INKY))
	_rect(80, 50, 16, 2, Color(INKY))


func _sign() -> void:
	_base()
	_decay(2, 126, 156)
	_panel(18, 40, 140, 46, SEA, 2.6)
	_text("THE", 72, 46, 1, [1])
	_text("QUIET", 30, 58, 2, [2])
	_text("STAR", 98, 58, 2, [])
	for a in 8: # ตราดาว
		var v := Vector2.from_angle(TAU * a / 8.0)
		for d in range(1, 20 if a % 2 == 0 else 9):
			_px(int(88 + v.x * d), int(117 + v.y * d), _c(BRASS, 6 if d < 9 else 5))
			_px(int(89 + v.x * d), int(118 + v.y * d), _c(BRASS, 3))
	_disc(88.5, 117.5, 5, BRASS, 5)
	_sconce(36, 104)
	_sconce(140, 104)


## ม่านขาดริมหน้าต่าง
func _drape(x: int, w: int, y0: int, y1: int, s: int) -> void:
	for i in w:
		var u := i / float(w)
		var fold := sin(i * 0.95 + _noise(i * 3.0, 4.0) * 3.0)
		var long := y1 - int((u if s > 0 else 1.0 - u) * 34.0) - int(absf(_noise(i * 5.0, 90.0)) * 30.0)
		for y in range(y0, long):
			if _noise(i * 2.6 + x, y * 0.8) > 0.52 and y > y0 + 40: # รอยขาด
				continue
			var t := 3.2 + fold * 1.7 + _noise(x + i, y * 0.4) * 0.8 - (y - y0) / 120.0
			_px(x + (i if s > 0 else w - 1 - i), y, _c(WINE, clampi(roundi(t), 0, 6)))


func _window() -> void:
	_base()
	var c := Vector2(88, 95)
	_hole(c, Vector2(58, 54), 50, 5, 8, BRASS, 4)
	for y in range(38, 150): # ซี่กรอบและรอยร้าว
		for x in range(28, 149):
			var p := Vector2(x + 0.5, y + 0.5)
			if _sd(p, c, Vector2(58, 54), 50, 5) > 0.0:
				continue
			var bar := minf(minf(absf(p.x - 69), absf(p.x - 107)), absf(p.y - 78))
			if bar < 2.6:
				_px(x, y, Color(INKY) if bar > 1.7 else _c(BRASS, 5 if p.x < 69 or p.y < 78 else 3))
			elif posmod(x + y * 2, 61) < 2 and _noise(x, y) > 0.15: # แสงวาบบนกระจก
				_px(x, y, _c(SEA, 5))
	for k in 7: # แตกเป็นแฉก
		var v := Vector2.from_angle(0.4 + k * 0.92)
		var p := Vector2(122, 112)
		for d in rng.randi_range(9, 24):
			p += v.rotated(_noise(d * 4.0, k * 30.0) * 1.2)
			if img.get_pixelv(Vector2i(p)).a < 0.1:
				_px(int(p.x), int(p.y), _c(IVORY, 6))
	_drape(24, 26, 34, 176, 1)
	_drape(126, 26, 34, 160, -1)
	_quad(20, 31, 136, 5, BRASS, 4)
	_decay(1, 20, 40)


func _breach() -> void:
	_base()
	_decay(2, 14, 40)
	var c := Vector2(92, 100)
	var rim := func(p: Vector2) -> float:
		var v := (p - c) / Vector2(1.18, 1.0)
		var a := v.angle()
		return v.length() - 56.0 - 9.0 * sin(a * 3.0 + 0.7) - 6.0 * sin(a * 7.0 + 2.0) - _noise(a * 30.0, 12.0) * 13.0
	for y in range(8, 205):
		for x in range(4, 174):
			var p := Vector2(x + 0.5, y + 0.5)
			var d: float = rim.call(p)
			if d > 13.0:
				continue
			var up: float = rim.call(p + Vector2(0, 2)) - d # > 0 = ขอบล่างของรู
			if d < 0.0:
				_px(x, y, Color(0, 0, 0, 0))
			elif d < 2.2: # ขอบโลหะบิด รับแสงดาว
				_px(x, y, _c(STEEL, 6 if up > 0.2 else 4))
			elif d < 8.0 + _noise(x * 2.0, y * 2.0) * 4.0:
				_px(x, y, _guts(x, y))
			elif d < 10.5 + _noise(x * 2.0, y * 2.0) * 4.0:
				_px(x, y, _c(IVORY, 6) if up < 0.0 else Color(INKY))
	for k in 9: # เศษโครงยื่นเข้ามาในรู
		var a := rng.randf() * TAU
		var v := Vector2.from_angle(a)
		var p := c + v * Vector2(76, 68)
		for d in rng.randi_range(14, 26):
			var q := p - v.rotated(_noise(d * 2.0, k * 9.0) * 0.8) * d
			_rect(int(q.x), int(q.y), 3 if d < 14 else 2, 2, _c(DARK, 3 if k % 2 else 2))
			_px(int(q.x), int(q.y), _c(STEEL, 5))
	for k in 6: # สายไฟห้อย
		var x := 48 + k * 17 + rng.randi_range(-4, 4)
		var y0 := 36 + rng.randi_range(0, 8)
		var n := rng.randi_range(22, 66)
		for d in n:
			var q := Vector2i(x + int(sin(d * 0.09 + k) * 3.0), y0 + d)
			_rect(q.x, q.y, 2, 1, _c([RUST, DARK, SEA][k % 3], 3))
			_px(q.x, q.y, _c([RUST, DARK, SEA][k % 3], 5))
		_glow(x + int(sin(n * 0.09 + k) * 3.0), y0 + n, 2, 2, "aee8ff", POW)


func _bottle(x: int, y: int, k: int) -> void:
	var ramp: Array = [LEAF, RUST, SEA, IVORY, WINE][k % 5]
	var h := 9 + k * 7 % 5
	_rect(x, y - h, 5, h, Color(INKY))
	_rect(x + 1, y - h + 3, 3, h - 3, _c(ramp, 4))
	_rect(x + 1, y - h + 3, 1, h - 4, _c(ramp, 6))
	_rect(x + 2, y - h - 1, 1, 4, _c(ramp, 3))
	if k % 3 == 0:
		_rect(x + 1, y - 4, 3, 2, _c(IVORY, 6))


func _bar() -> void:
	_base()
	_decay(1, 14, 30)
	_quad(24, 40, 128, 112, HULL, 3)
	for k in 3: # สามช่อง หลังขวดเป็นกระจกเรืองแสง
		var x := 29 + k * 40
		_rect(x, 46, 38, 100, Color(INKY))
		for y in range(47, 145):
			for i in 36:
				var glow := 1.0 - absf(i - 17.5) / 20.0 - absf(y - 96) / 90.0 + _noise(x + i, y) * 0.2
				_px(x + 1 + i, y, _c(SEA, 2 if glow > 0.45 else 1))
		_glow(x + 4, 48, 30, 2, "ffd08a")
		for s in 3:
			var y := 76 + s * 32
			var b := 0
			var at := x + 3
			while at < x + 32:
				if rng.randf() < 0.72:
					_bottle(at, y, rng.randi_range(0, 14))
				at += 6 + b % 2
				b += 1
			_rect(x, y, 38, 3, _c(BRASS, 3))
			_rect(x, y, 38, 1, _c(BRASS, 6))
			_rect(x, y + 3, 38, 1, Color(INKY))
	_quad(20, 34, 136, 7, BRASS, 4)
	_quad(66, 28, 44, 12, HULL, 4)
	_rect(72, 32, 32, 3, _c(BRASS, 5))
	_streak(60, 40, 40)
	_streak(131, 60, 30)


func _pods_wall() -> void:
	_base(3)
	_decay(2, 60, 160)
	for s: int in [0, 1]: # ภาพกัปตันกับนาฬิกาที่หยุดเดิน
		_quad(24 + s * 94, 46, 34, 42, BRASS, 4)
		_rect(28 + s * 94, 50, 26, 34, Color(INKY))
	_field(29, 51, 24, 32, SEA, 2.4)
	_form([Vector2(32, 83), Vector2(35, 72), Vector2(47, 72), Vector2(50, 83)], WINE, 3)
	_disc(41, 65, 5.5, COPPER, 4)
	_rect(35, 58, 12, 3, _c(IVORY, 6))
	_rect(36, 61, 11, 1, Color(INKY))
	_field(123, 51, 24, 32, HULL, 2)
	_disc(135, 66, 10, IVORY, 5)
	_rect(135, 59, 1, 8, Color(INKY))
	_rect(135, 66, 6, 1, Color(INKY))
	_sconce(88, 62)


func _vault() -> void:
	_base(2)
	var c := Vector2(88, 145)
	_hole(c, Vector2(42, 60), 26, 2, 22, STEEL, 3)
	for y in range(60, 206): # แถบเตือนบนกรอบ และกันกรอบล้นลงพื้น
		for x in range(20, 157):
			var d := _sd(Vector2(x + 0.5, y + 0.5), c, Vector2(42, 60), 26, 2)
			if d > 5.0 and d < 11.0 and y < 204:
				_px(x, y, _c(BRASS, 4 if x < 88 else 3) if posmod(x + y, 12) < 6 else _c(DARK, 1))
			elif absf(d - 5.0) < 1.0 or absf(d - 11.5) < 0.8:
				_px(x, y, Color(INKY))
	for q: Vector2 in [Vector2(38, 90), Vector2(138, 90), Vector2(30, 130), Vector2(146, 130), Vector2(30, 180), Vector2(146, 180), Vector2(62, 68), Vector2(114, 68)]:
		_disc(q.x, q.y, 3.2, BRASS, 4)
	_quad(68, 44, 40, 14, DARK, 3)
	_glow(72, 47, 32, 8, "ff5a3c", EMG)
	_glow(76, 48, 10, 3, "ffc4a8", EMG)
	_rect(87, 47, 2, 8, Color(INKY))
	_field(0, 205, W, 11, DARK, 2.2)
	_rect(0, 205, W, 1, _c(BRASS, 5))
	_decay(1, 14, 26)
	for s: int in [-1, 1]:
		_glow(88 + s * 66 - 1, 60, 3, 40, "9fe6e0")


func _vault_in() -> void:
	_new(104, 136)
	for y in 136:
		for x in 104:
			var u := absf(x - 51.5) / 52.0
			var t := 2.6 - u * 2.0 + _noise(x, y) * 0.8 - (1.0 if posmod(int(absf(x - 51.5) + y * 0.0), 13) == 0 else 0.0)
			_px(x, y, _c(STEEL, clampi(roundi(t), 0, 4)))
	for k in 5:
		_rect(0, 14 + k * 24, 104, 2, Color(INKY))
		_rect(0, 16 + k * 24, 104, 1, _c(STEEL, 4))
	for s: int in [-1, 1]:
		for k in 4:
			_glow(51 + s * 34 - 1, 20 + k * 24, 3, 14, "6fd6d8")
	_field(0, 124, 104, 12, DARK, 2)
	_quad(34, 104, 36, 24, DARK, 3)
	_quad(30, 98, 44, 8, STEEL, 4)
	_glow(38, 112, 28, 2, "8ff0ec", EMG)
	_glow(38, 118, 12, 2, "ffb45a", EMG)


func _shutter() -> void:
	_new(96, 128)
	for y in 128:
		var j := y % 14
		for x in 96:
			var t := 4.6 - j * 0.24 + _noise(x, y) * 1.1
			_px(x, y, _c(STEEL, 0 if j == 13 else 6 if j == 0 else clampi(roundi(t), 1, 6)))
	for k in 9:
		for x: int in [6, 88]:
			_rivet(x, k * 14 + 6, STEEL, 3)
	_hazard(0, 114, 96, 12)
	for k in 7:
		_streak(rng.randi_range(4, 90), rng.randi_range(0, 60), rng.randi_range(10, 34))
	for k in 3: # รอยข่วนจากข้างใน... ของคนที่พยายามเปิด
		for d in 22:
			_px(40 + k * 5 + d / 3, 62 + d, _c(STEEL, 7 if d % 5 else 2))


# ================================================================ ของในห้อง
func _soft(pts: Array, ramp: Array, tone: float) -> void: # เบาะผ้ามน ๆ
	_form(pts, ramp, tone, Vector2(-0.5, -2.2), 2.0)


func _sofa() -> void:
	_new(92, 42)
	for x: int in [9, 78]:
		_quad(x, 35, 5, 7, BRASS, 4)
	_soft([Vector2(8, 10), Vector2(14, 3), Vector2(46, 1), Vector2(78, 3), Vector2(84, 10), Vector2(84, 30), Vector2(8, 30)], SEA, 3)
	for k in 6: # กระดุมบุนวม
		for r in 2:
			var q := Vector2i(17 + k * 11 + r * 5, 9 + r * 7)
			_rect(q.x, q.y, 2, 2, _c(SEA, 0))
			_px(q.x - 1, q.y - 1, _c(SEA, 5))
			_px(q.x + 2, q.y + 2, _c(SEA, 2))
	for k in 3:
		_soft([Vector2(12 + k * 23, 21), Vector2(34 + k * 23, 21), Vector2(35 + k * 23, 31), Vector2(12 + k * 23, 31)], SEA, 4)
	_soft([Vector2(9, 30), Vector2(83, 30), Vector2(83, 37), Vector2(9, 37)], SEA, 2)
	for x: int in [2, 78]:
		_soft([Vector2(x, 16), Vector2(x + 3, 12), Vector2(x + 10, 12), Vector2(x + 13, 16), Vector2(x + 12, 37), Vector2(x + 1, 37)], SEA, 4)
	_rect(9, 36, 74, 1, _c(BRASS, 5))
	for k in 16: # เบาะขาด ไส้ทะลัก
		_rect(62 + rng.randi_range(-6, 6), 25 + rng.randi_range(-2, 4), 3, 2, _c(IVORY, rng.randi_range(4, 7)))


func _piano() -> void:
	_new(96, 70)
	for q: Vector2 in [Vector2(12, 48), Vector2(52, 50), Vector2(82, 44)]:
		_quad(q.x, q.y, 5, 66 - q.y, DARK, 3)
		_disc(q.x + 2.5, 67, 2.5, BRASS, 4)
	_rect(68, 3, 1, 32, _c(BRASS, 5)) # ไม้ค้ำฝา
	_form([Vector2(14, 30), Vector2(40, 6), Vector2(74, 1), Vector2(92, 12), Vector2(90, 30)], DARK, 3, Vector2(2.4, -2.0), 2)
	for k in 4: # เงาสะท้อนแล็กเกอร์
		for d in 14:
			_px(48 + k * 9 + d, 22 - d, _c(STEEL, 5 if k % 2 else 4))
	_rect(18, 31, 70, 3, _c(BRASS, 4))
	for k in 17:
		_rect(20 + k * 4, 30, 1, 4, _c(BRASS, 6))
	_form([Vector2(4, 34), Vector2(90, 32), Vector2(93, 38), Vector2(92, 48), Vector2(60, 53), Vector2(4, 51)], DARK, 2.6, Vector2(-1.6, -2.2), 2)
	_quad(2, 40, 50, 9, HULL, 3)
	_rect(4, 42, 46, 5, _c(IVORY, 6))
	for k in 15:
		_rect(4 + k * 3, 42, 1, 5, _c(IVORY, 3))
		if k % 7 not in [2, 6]:
			_rect(6 + k * 3, 42, 2, 3, Color(INKY))
	_rect(25, 42, 5, 5, _c(DARK, 0)) # คีย์หายไป
	_rect(58, 40, 26, 1, _c(BRASS, 5))


func _ell(c: Vector2, r: Vector2, tilt: float, ramp: Array, thick: int) -> void:
	for k in 220:
		var a := TAU * k / 220.0
		var p := c + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(tilt)
		var t := 5 if sin(a) > 0.2 else 3
		_rect(int(p.x), int(p.y), 2, thick, _c(ramp, t))
		_px(int(p.x), int(p.y), _c(ramp, t + 1))
		_px(int(p.x), int(p.y) + thick, _c(ramp, 1))


func _chandelier() -> void: # โคมระย้าที่ร่วงลงมา เอียงพิงพื้น
	_new(120, 62)
	var tilt := -0.2
	for q: Array in [[Vector2(64, 14), Vector2(17, 5)], [Vector2(62, 26), Vector2(34, 8)], [Vector2(59, 41), Vector2(50, 12)]]:
		var c: Vector2 = q[0]
		var r: Vector2 = q[1]
		_ell(c, r, tilt, BRASS, 3)
		for k in int(r.x * 0.9): # คริสตัลห้อย
			var a := TAU * k / int(r.x * 0.9)
			var p := c + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(tilt)
			if sin(a) < -0.3 or rng.randf() < 0.22:
				continue
			var h := rng.randi_range(4, 9)
			_rect(int(p.x), int(p.y) + 4, 2, h, _c(SEA, 5))
			_rect(int(p.x), int(p.y) + 4, 1, h, _c(IVORY, 7))
			_px(int(p.x), int(p.y) + 4 + h, _c(SEA, 3))
			if k % 6 == 0:
				_glow(int(p.x), int(p.y) + 1, 2, 3, "ffe0a8")
	for d in 40: # แกนกลาง
		_rect(66 - d / 8, 4 + d, 4, 1, _c(BRASS, 4))
		_px(66 - d / 8, 4 + d, _c(BRASS, 6))
	for d in 34: # โซ่ขาดกองข้าง
		var p := Vector2(70 + d * 1.25, 5 + d * 1.35 + sin(d * 0.5) * 2.0)
		_rect(int(p.x), int(p.y), 2 if d % 4 < 2 else 3, 2, _c(BRASS, 3 if d % 4 < 2 else 5))
	for k in 26: # เศษแก้วบนพื้น
		_rect(rng.randi_range(4, 114), rng.randi_range(55, 60), rng.randi_range(1, 3), 1, _c(SEA if k % 2 else IVORY, 6))


func _counter() -> void:
	_new(136, 50)
	_quad(6, 14, 124, 34, HULL, 3)
	for k in 6:
		_panel(9 + k * 20, 18, 18, 25, HULL, 3.4, false)
		_rect(13 + k * 20, 22, 10, 1, _c(BRASS, 5))
		_rect(13 + k * 20, 38, 10, 1, _c(BRASS, 4))
		_rect(17 + k * 20, 23, 2, 15, _c(BRASS, 3))
	_quad(4, 44, 128, 5, BRASS, 4)
	_quad(1, 9, 134, 6, IVORY, 5)
	_bottle(20, 10, 1)
	_bottle(28, 10, 5)
	for x: int in [48, 58, 96]: # แก้วทรงสูง
		_rect(x, 2, 5, 4, _c(SEA, 5))
		_rect(x, 2, 1, 4, _c(IVORY, 7))
		_rect(x + 2, 6, 1, 3, _c(SEA, 5))
		_rect(x + 1, 8, 3, 1, _c(SEA, 6))
	_rect(108, 7, 9, 2, _c(SEA, 5)) # แก้วล้ม
	_streak(74, 15, 28)


func _stool() -> void:
	_new(20, 32)
	_soft([Vector2(2, 3), Vector2(5, 1), Vector2(15, 1), Vector2(18, 3), Vector2(18, 8), Vector2(2, 8)], WINE, 4)
	_rect(2, 8, 16, 2, _c(BRASS, 5))
	_tube(8, 10, 4, 18, BRASS, 3, false)
	_quad(3, 27, 14, 4, BRASS, 4)
	_rect(5, 20, 10, 1, _c(BRASS, 5))


func _sleeper(open: bool) -> void:
	_new(52, 96)
	_quad(6, 85, 40, 10, DARK, 3)
	_glow(11, 89, 8, 2, "7ad0c8", EMG)
	_glow(36, 89, 3, 2, "ff7a50" if open else "7ad0c8", EMG)
	var c := Vector2(26, 45)
	for y in 92:
		for x in 52:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := _sd(p, c, Vector2(22, 43), 21, 12)
			if d > 0.0:
				continue
			var l := (p - c).normalized().dot(SUN)
			if d > -7.0:
				var t := 4.4 + l * 1.7 + _noise(x, y) * 0.8
				_px(x, y, _c(IVORY, 0 if d < -6.0 else clampi(roundi(t), 1, 7)))
			elif d > -9.0:
				_px(x, y, _c(BRASS, 5 if l < 0 else 3))
			elif open: # ว่างเปล่า เห็นเบาะ
				var t := 2.6 + (0.5 - x / 52.0) * 2.0 + _noise(x, y)
				_px(x, y, _c(WINE, 0 if d > -11.0 else clampi(roundi(t) - (1 if y % 9 == 0 else 0), 0, 5)))
			else: # กระจกฝ้าน้ำแข็ง
				var frost := _noise(x * 1.6, y * 1.6) + clampf(-(d + 9.0) * -0.02, -0.2, 0.0) + absf(y - 45) / 90.0
				var c2 := "2d5f68" if frost > 0.5 else "1d454f" if frost > 0.22 else "122c36"
				_px(x, y, Color(Color(c2), EMG))
	if open:
		_soft([Vector2(17, 16), Vector2(35, 16), Vector2(36, 26), Vector2(16, 26)], IVORY, 5)
		_form([Vector2(15, 60), Vector2(30, 57), Vector2(37, 70), Vector2(34, 82), Vector2(18, 80)], SEA, 4) # ผ้าห่มตกค้าง
	else:
		for y in range(16, 78): # เงาคนข้างใน กับแสงบนกระจก
			var w := 5 if y < 30 else 9 if y < 62 else 6
			if y > 19 and y != 30:
				for x in range(26 - w, 26 + w):
					if _noise(x * 2.0, y * 2.0) < 0.3:
						_px(x, y, Color(Color("0e222b"), EMG))
			if y % 19 < 13:
				_glow(14, y, 2, 1, "8fd0cc", EMG)
	for y: int in [34, 58]:
		_quad(1, y, 7, 5, BRASS, 4)
		_quad(44, y, 7, 5, BRASS, 4)


func _suitcase(x: int, y: int, w: int, h: int, ramp: Array, tone: int) -> void:
	_quad(x, y, w, h, ramp, tone)
	_rect(x + 1, y + h / 3, w - 2, 1, _c(ramp, 0))
	_rect(x + 1, y + h / 3 + 1, w - 2, 1, _c(ramp, tone + 2))
	for a: int in [x + 5, x + w - 8]:
		_rect(a, y + 1, 3, h - 2, _c(ramp, tone - 2))
		_rect(a, y + h / 3 - 1, 3, 3, _c(BRASS, 6))
	for q: Vector2i in [Vector2i(x, y), Vector2i(x + w - 3, y), Vector2i(x, y + h - 3), Vector2i(x + w - 3, y + h - 3)]:
		_rect(q.x, q.y, 3, 3, _c(BRASS, 4))
		_px(q.x, q.y, _c(BRASS, 6))


func _luggage() -> void:
	_new(100, 58)
	_suitcase(4, 32, 52, 25, HULL, 4)
	_suitcase(58, 39, 38, 18, WINE, 4)
	_suitcase(10, 16, 38, 16, SEA, 4)
	_suitcase(62, 25, 28, 14, COPPER, 4)
	_quad(16, 4, 24, 12, IVORY, 5) # กล่องหมวก
	_rect(16, 9, 24, 2, _c(WINE, 4))
	_rect(26, 1, 5, 3, _c(WINE, 5))
	_rect(74, 21, 6, 1, _c(BRASS, 5))
	for q: Vector2i in [Vector2i(30, 44), Vector2i(80, 47), Vector2i(20, 24)]: # ป้ายท่าเรือ
		_rect(q.x, q.y, 7, 5, _c(IVORY, 6))
		_rect(q.x + 1, q.y + 1, 5, 1, _c(WINE, 4))
	_form([Vector2(44, 33), Vector2(58, 34), Vector2(63, 57), Vector2(48, 57)], WINE, 3) # ผ้าทะลักออกมา


func _cart() -> void: # รถเข็นกระเป๋าทองเหลือง
	_new(54, 88)
	for x: int in [6, 44]:
		_tube(x, 18, 3, 58, BRASS, 3, false)
	for k in 90:
		var v := Vector2.from_angle(-PI * k / 89.0) * 19.5
		_rect(int(26 + v.x), int(20 + v.y), 3, 3, _c(BRASS, 5 if v.x < 0 else 3))
		_px(int(26 + v.x), int(20 + v.y), _c(BRASS, 7 if v.x < 4 else 5))
	_disc(27, 3, 2.6, BRASS, 5)
	_rect(9, 22, 36, 1, _c(BRASS, 5))
	_soft([Vector2(16, 23), Vector2(26, 21), Vector2(36, 24), Vector2(38, 58), Vector2(30, 61), Vector2(15, 57)], HULL, 4) # เสื้อโค้ตแขวนค้าง
	_rect(26, 25, 1, 32, _c(HULL, 1))
	for k in 3:
		_px(28, 30 + k * 8, _c(BRASS, 6))
	_quad(3, 74, 48, 6, WINE, 4)
	_rect(3, 79, 48, 2, _c(BRASS, 5))
	_suitcase(9, 62, 26, 12, SEA, 4)
	for x: int in [10, 43]:
		_disc(x, 84, 3.4, DARK, 3)


func _desk() -> void: # โต๊ะพนักงานต้อนรับ
	_new(92, 56)
	_quad(4, 24, 84, 31, HULL, 3)
	for k in 4:
		_panel(8 + k * 20, 28, 17, 22, HULL, 3.4, false)
	_disc(46, 39, 7, BRASS, 4)
	for a in 4:
		var v := Vector2.from_angle(TAU * a / 4.0)
		for d in range(1, 6):
			_px(int(46 + v.x * d), int(39 + v.y * d), _c(BRASS, 7))
	_quad(1, 19, 90, 6, IVORY, 5)
	_quad(52, 1, 28, 18, DARK, 3)
	_rect(55, 4, 22, 11, _c(SEA, 1))
	for k in 4:
		_glow(57, 5 + k * 2 + k / 2, [16, 11, 18, 7][k], 1, "9fe8c8")
	_disc(20, 17, 4, BRASS, 5) # กระดิ่ง
	_rect(15, 18, 11, 1, _c(BRASS, 3))
	_form([Vector2(30, 17), Vector2(44, 15), Vector2(47, 19), Vector2(31, 20)], IVORY, 6) # สมุดผู้โดยสาร
	_rect(38, 16, 1, 3, _c(IVORY, 2))


func _breaker() -> void:
	_new(56, 78)
	_quad(4, 4, 34, 72, STEEL, 3)
	_rect(8, 9, 26, 60, _c(DARK, 0))
	for r in 3:
		for k in 3:
			_quad(10 + k * 8, 11 + r * 11, 6, 9, IVORY if (r + k) % 3 else RUST, 4)
			_glow(12 + k * 8, 13 + r * 11, 2, 2, "8ff0b0")
	_quad(11, 46, 20, 20, DARK, 3) # ช่องใส่แบตเตอรี่ว่างอยู่
	_rect(14, 49, 14, 14, Color(INKY))
	_rect(15, 50, 2, 12, _c(COPPER, 5))
	_rect(25, 50, 2, 12, _c(COPPER, 5))
	_glow(19, 54, 4, 4, "8ff0ec")
	_form([Vector2(38, 6), Vector2(53, 11), Vector2(53, 74), Vector2(38, 70)], STEEL, 4) # บานเปิดค้าง
	_hazard(41, 30, 9, 8, 6)
	_glow(17, 0, 8, 4, "ff5a3c", EMG)
	for k in 3:
		_streak(8 + k * 12, 60, 14)
	for k in 4: # สายไฟหลุด
		for d in 14:
			_px(6 + k * 3 + int(sin(d * 0.4 + k) * 2.0), 64 + d, _c([RUST, SEA][k % 2], 5))


func _wild() -> void: # กระถางที่ต้นไม้โตเองมาสี่สิบปี
	_new(112, 118)
	_form([Vector2(34, 92), Vector2(78, 92), Vector2(74, 117), Vector2(38, 117)], IVORY, 4)
	_rect(36, 97, 40, 2, _c(BRASS, 5))
	for d in 12:
		_px(60 + int(sin(d * 0.8) * 2.0), 99 + d, Color(INKY))
	var arms := [[Vector2(-31, -54), 19], [Vector2(-12, -70), 20], [Vector2(12, -66), 21], [Vector2(31, -47), 19], [Vector2(-36, -26), 15], [Vector2(36, -22), 15]]
	for q: Array in arms: # กิ่งโค้ง
		for d in 100:
			var u := d / 100.0
			var p := Vector2(56, 94) + (q[0] as Vector2) * u + Vector2(0, -18.0 * sin(u * PI))
			var w := 5 if u < 0.5 else 4
			_rect(int(p.x), int(p.y), w, 2, _c(HULL, 3))
			_px(int(p.x), int(p.y), _c(HULL, 5))
	for q: Array in arms:
		var p := Vector2(56, 94) + (q[0] as Vector2)
		_leaves(int(p.x), int(p.y) + 5, int(q[1]), int(q[1]) - 4, 90)
		_leaves(int(p.x), int(p.y), int(q[1]) - 3, int(q[1]) - 6, 70)
	_leaves(56, 90, 26, 6, 90)
	for k in 7: # เถาเลื้อยลงข้างกระถาง
		for d in rng.randi_range(8, 24):
			_rect(32 + k * 8 + int(sin(d * 0.5 + k) * 2.0), 92 + d, 2, 1, _c(LEAF, 3 + d % 3))
	for k in 22: # ดอกเรืองแสงอ่อน
		var q: Array = arms[k % 6]
		var p := Vector2(56, 94) + (q[0] as Vector2) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(q[1]) * 0.8
		if Rect2(2, 2, 106, 112).has_point(p) and img.get_pixelv(Vector2i(p)).a > 0.9:
			_glow(int(p.x), int(p.y), 2, 2, "8fcfae", EMG)
			_glow(int(p.x), int(p.y), 1, 1, "e4f6d0", EMG)


func _vine() -> void: # เถาห้อยจากเพดาน
	_new(60, 104)
	for k in 9:
		var x := 6 + k * 6
		var n := rng.randi_range(36, 100)
		for d in n:
			var at := Vector2i(x + int(sin(d * 0.12 + k * 2.0) * 2.4), d)
			_rect(at.x, at.y, 1, 1, _c(LEAF, 2))
			if d % 4 == k % 4:
				_rect(at.x - 2, at.y, 3, 2, _c(LEAF, 3 + rng.randi_range(0, 2)))
			elif d % 5 == 1:
				_rect(at.x + 1, at.y, 3, 2, _c(LEAF, 3 + rng.randi_range(-1, 1)))
	_leaves(30, 5, 28, 5, 90)


func _rubble(w: int, h: int) -> void:
	_new(w, h)
	for k in w / 5:
		var x := rng.randf_range(4, w - 12)
		var tall := (h - 5) * (1.0 - absf(x + 5 - w * 0.5) / (w * 0.55))
		var y := h - rng.randf_range(3, maxf(tall, 4))
		var s := rng.randf_range(4, 9)
		var ramp: Array = [IVORY, DARK, IVORY, STEEL, HULL][k % 5]
		_form([Vector2(x, y + s * 0.4), Vector2(x + s * 0.7, y - s * 0.3), Vector2(x + s * 1.5, y + s * 0.2), Vector2(x + s * 1.2, minf(y + s, h)), Vector2(x + s * 0.2, minf(y + s, h))], ramp, 4)
	for k in w / 3:
		_rect(rng.randi_range(1, w - 4), h - rng.randi_range(1, 3), rng.randi_range(1, 3), 1, _c(IVORY, rng.randi_range(3, 6)))


func _girder() -> void: # คานเพดานที่ร่วงลงมาพาด
	_new(110, 76)
	var a := Vector2(6, 70)
	var b := Vector2(98, 6)
	var v := (b - a).normalized()
	var n := v.orthogonal() * 6.0
	_form([a - n, b - n, b + n, a + n], DARK, 3.4, Vector2(-0.4, -1.0), 2)
	for k in 8:
		var p := a + v * (10 + k * 13)
		_disc(p.x, p.y, 3.4, DARK, 1)
		_rivet(int(p.x + v.x * 6), int(p.y + v.y * 6), DARK, 3)
	for k in 5: # ปลายฉีก
		_form([b + n * (k * 0.4 - 0.8), b + n * (k * 0.4 - 0.5), b + v * rng.randf_range(5, 13) + n * (k * 0.4 - 0.7)], STEEL, 5, Vector2.ZERO, 1)
	for k in 5:
		_streak(int(lerpf(a.x, b.x, 0.15 + k * 0.18)), int(lerpf(a.y, b.y, 0.15 + k * 0.18)) - 4, 12)


func _core() -> void:
	_new(24, 34)
	_quad(5, 2, 14, 5, BRASS, 5)
	_quad(5, 27, 14, 5, BRASS, 5)
	_rect(6, 7, 12, 20, _c(DARK, 0))
	for y in range(7, 27):
		for x in range(7, 17):
			var d := absf(x - 11.5) / 5.0 + absf(y - 17) / 18.0
			_px(x, y, Color(Color("e8fffb" if d < 0.35 else "8ff0ec" if d < 0.75 else "3f9fae"), EMG))
	for y: int in [12, 21]:
		_rect(5, y, 14, 2, _c(BRASS, 5))


# ================================================================ ของลอยกลางอากาศ
func _f_chair() -> void:
	_new(30, 32)
	_soft([Vector2(4, 8), Vector2(9, 3), Vector2(18, 16), Vector2(13, 20)], WINE, 4)
	_soft([Vector2(12, 19), Vector2(18, 15), Vector2(27, 19), Vector2(22, 24)], WINE, 5)
	for q: Array in [[Vector2(13, 21), Vector2(6, 29)], [Vector2(21, 24), Vector2(17, 31)], [Vector2(26, 20), Vector2(28, 28)], [Vector2(3, 9), Vector2(12, 21)]]:
		for d in 12:
			var p: Vector2 = (q[0] as Vector2).lerp(q[1], d / 11.0)
			_rect(int(p.x), int(p.y), 2, 2, _c(BRASS, 5 if d % 3 else 6))


func _f_cup() -> void:
	_new(13, 11)
	_form([Vector2(1, 2), Vector2(9, 0), Vector2(9, 8), Vector2(3, 9)], IVORY, 5)
	_rect(9, 3, 3, 1, _c(IVORY, 6))
	_rect(11, 3, 1, 4, _c(IVORY, 5))
	_rect(4, 4, 4, 1, _c(WINE, 4))


func _f_book() -> void:
	_new(18, 14)
	_form([Vector2(1, 4), Vector2(9, 7), Vector2(9, 13), Vector2(1, 10)], WINE, 4)
	_form([Vector2(9, 7), Vector2(17, 2), Vector2(17, 8), Vector2(9, 13)], IVORY, 6)
	_rect(3, 5, 5, 1, _c(BRASS, 6))


func _f_bottle() -> void:
	_new(18, 14)
	_form([Vector2(1, 9), Vector2(8, 3), Vector2(12, 7), Vector2(5, 13)], LEAF, 4)
	for d in 6:
		_rect(10 + d, 5 - d / 2, 2, 2, _c(LEAF, 3))
	_rect(5, 7, 3, 2, _c(IVORY, 6))


func _f_case() -> void:
	_new(30, 26)
	_form([Vector2(2, 9), Vector2(24, 3), Vector2(28, 17), Vector2(6, 24)], COPPER, 4)
	for d in 22:
		_px(4 + d, 14 - int(d * 0.27), _c(COPPER, 1))
		_px(4 + d, 15 - int(d * 0.27), _c(COPPER, 6))
	_rect(11, 3, 6, 1, _c(BRASS, 5))
	for q: Vector2i in [Vector2i(9, 11), Vector2i(20, 8)]:
		_rect(q.x, q.y, 2, 3, _c(BRASS, 6))


# ================================================================ แผ่นผิวพื้น/ขอบ (ผังช่องเดียวกับ art/ship/hull.png)
func _liner() -> void:
	_hull()
	for y in 256:
		for x in 256:
			var c := img.get_pixel(x, y)
			if c.a < 0.95:
				img.set_pixel(x, y, _c(IVORY, 3))
				continue
			var i: int = HULL.find(c.to_html(false))
			if i >= 0:
				img.set_pixel(x, y, _c(IVORY, maxi(i - 1, 0)))
	for by in 8: # พื้นกระเบื้องข้าวหลามตัดสลับสี เก่าและแตก
		for bx in 8:
			var o := Vector2i(128 + bx * 16, 128 + by * 16)
			var dark := (bx + by) % 2 == 0
			var ramp: Array = SEA if dark else IVORY
			var tone := (2.1 if dark else 3.2) + rng.randf_range(-0.5, 0.5)
			var gone := rng.randf() < 0.07
			for j in 16:
				for i in 16:
					var t := tone + _noise(o.x + i, o.y + j) * 1.3 + (0.5 - j / 16.0) * 0.5
					if i == 15 or j == 15:
						t = 0
					elif j == 0:
						t = tone + 1.3
					elif i == 0:
						t = tone + 0.7
					var c := _c(ramp, clampi(roundi(t), 0, 6))
					if gone and i < 15 and j < 15:
						c = _c(DARK, 0 if j < 2 or i < 2 else 2 if _noise(i * 3.0 + o.x, j * 3.0) > 0.1 else 1)
					_px(o.x + i, o.y + j, c, 0.2 if gone or i == 15 or j == 15 else 0.7)
			if not gone and rng.randf() < 0.3: # รอยร้าว
				var p := Vector2(rng.randi_range(1, 14), 0)
				for d in 15:
					_px(o.x + int(clampf(p.x, 0, 14)), o.y + d, _c(ramp, 0), 0.3)
					p.x += rng.randf_range(-1.4, 1.4)
	for j in 48: # พรมทางเดิน (ช่อง 0,208 ขนาด 64x48)
		for i in 64:
			var e := mini(j, 47 - j)
			var ramp: Array = WINE
			var t := 3.0 + _noise(i, j + 700.0) * 1.2
			if e < 2:
				ramp = SEA
				t = 2
			elif e == 4 or e == 9:
				ramp = BRASS
				t = 4
			elif e > 4 and e < 9:
				ramp = SEA
				t = 3 + (1 if posmod(i + e, 8) < 4 else 0)
			else:
				var d := absf(posmod(i, 32) - 15.5) + absf(j - 23.5) * 1.5
				if absf(d - 13) < 1.0:
					ramp = BRASS
					t = 4
				elif d < 6:
					ramp = SEA
					t = 4
			if _noise(i * 1.7 + 50.0, j * 1.7) > 0.5: # ขนพรมสึก
				ramp = HULL
				t = 2.4
			_px(i, 208 + j, _c(ramp, clampi(roundi(t), 0, 6)), 0.6)
