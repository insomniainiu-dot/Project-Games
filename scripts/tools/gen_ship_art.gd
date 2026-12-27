extends SceneTree
## วาดภาพพิกเซลของฉากในยาน -> res://art/ship/*.png (ของใหม่ทั้งหมด ไม่ทับภาพชุดอื่น)
##   Godot --headless --path . --script res://scripts/tools/gen_ship_art.gd            ข้ามไฟล์ที่มีแล้ว
##   Godot --headless --path . --script res://scripts/tools/gen_ship_art.gd -- force   วาดใหม่ทั้งหมด
## ความโปร่งของพิกเซลใช้บอกชนิด: 255 = ผิวธรรมดา, 204 = เรืองแสง, 153 = ของเหลวเรืองแสงที่ไหลได้

const OUT := "res://art/ship/"
const LIT := 0.8
const FLUID := 0.6
# ไล่เฉดมืด -> สว่าง
const HULL := ["110d13", "231a20", "3a2c2c", "54433b", "70594a", "927659", "b89c74", "e2cda0"]
const DARK := ["0b0a10", "16151d", "24232d", "35343f", "4c4a54", "68656c", "8c8785", "b8b0a4"]
const BRASS := ["1c120b", "33200f", "523515", "75501f", "9a7030", "bd954c", "dcbd78", "f3e0ae"]
const CREAM := ["2a231c", "4a4034", "6d604f", "8f806a", "b0a086", "cbbd9f", "e0d5ba", "f3ecd8"]
const RUST := ["1c0c08", "35150c", "552312", "78351a", "9c4c26", "bd6a38", "d98f58", "efb986"]

var rng := RandomNumberGenerator.new()
var img: Image
var hgt: Image # ความสูงผิว ใช้ทำ normal map
var _grain := FastNoiseLite.new() # หย่อมสีในเนื้อวัสดุ


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var force := "force" in OS.get_cmdline_user_args()
	_grain.seed = 21
	_grain.frequency = 0.085
	_grain.fractal_octaves = 2
	var jobs := {"hull": _hull, "vista": _vista, "console": _console, "crates": _crates, "tank": _tank, "pylon": _pylon,
		"generator": _generator, "bench": _bench, "rail": _rail, "pipes": _pipes, "canisters": _canisters, "suits": _suits,
		"medpod": _medpod, "table": _table, "deck": _deck, "dash": _dash, "seat": _seat, "garden": _garden, "planter": _planter, "bunk": _bunk, "pump": _pump, "lantern": _lantern, "cargo": _cargo, "engine": _engine, "piston": _piston}
	for n: String in jobs:
		var f := ProjectSettings.globalize_path(OUT + n + ".png")
		if FileAccess.file_exists(f) and not force:
			continue
		rng.seed = hash(n)
		hgt = null
		(jobs[n] as Callable).call()
		if not n in ["hull", "deck", "vista"]:
			_painted()
		img.save_png(f)
		if hgt != null:
			_normals().save_png(ProjectSettings.globalize_path(OUT + n + "_n.png"))
		print("ship art: ", n, " ", img.get_size())
	quit()


# ================================================================ เครื่องมือวาด
func _new(w: int, h: int) -> void:
	img = Image.create(w, h, false, Image.FORMAT_RGBA8)


func _c(ramp: Array, tone: int, a := 1.0) -> Color:
	var c := Color(ramp[clampi(tone, 0, ramp.size() - 1)])
	c.a = a
	return c


func _px(x: int, y: int, c: Color, h := -1.0) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, c)
	if hgt != null and h >= 0.0:
		hgt.set_pixel(x, y, Color(h, h, h))


func _rect(x: int, y: int, w: int, h: int, c: Color, z := -1.0) -> void:
	for j in h:
		for i in w:
			_px(x + i, y + j, c, z)


## แผ่นโลหะ 1 แผ่นมีเส้นขอบ ขอบบนซ้ายรับแสง ขอบล่างขวาเป็นเงา
func _block(x: int, y: int, w: int, h: int, ramp: Array, tone: int, outline := true) -> void:
	if outline:
		_rect(x - 1, y - 1, w + 2, h + 2, _c(ramp, 0))
	for j in h:
		for i in w:
			var t := tone
			if j == 0 or i == 0:
				t += 2 if j == 0 else 1
			elif j >= h - maxi(1, h / 6) or i == w - 1:
				t -= 1
			_px(x + i, y + j, _c(ramp, t))


## ทรงกระบอกตั้ง: แสงจากซ้าย ไล่เป็นแถบแข็ง
func _tube(x: int, y: int, w: int, h: int, ramp: Array, tone: int, outline := true) -> void:
	if outline:
		_rect(x - 1, y, w + 2, h, _c(ramp, 0))
	for i in w:
		var u := (i + 0.5) / w
		var t := tone + (1 if u < 0.16 else 3 if u < 0.32 else 1 if u < 0.55 else 0 if u < 0.78 else -1)
		_rect(x + i, y, 1, h, _c(ramp, t))


func _disc(cx: float, cy: float, r: float, ramp: Array, tone: int) -> void:
	for y in range(int(cy - r - 1), int(cy + r + 2)):
		for x in range(int(cx - r - 1), int(cx + r + 2)):
			var p := Vector2(x + 0.5 - cx, y + 0.5 - cy)
			if p.length() > r + 0.4:
				continue
			var l := (-p.x - p.y) / r
			_px(x, y, _c(ramp, 0 if p.length() > r - 0.7 else tone + (2 if l > 0.75 else 1 if l > 0.1 else 0 if l > -0.7 else -1)))


func _lit(x: int, y: int, w: int, h: int, c: String) -> void:
	_rect(x, y, w, h, Color(Color(c), LIT))


func _normals() -> Image:
	var w := hgt.get_width()
	var h := hgt.get_height()
	var o := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var gx := hgt.get_pixel(mini(x + 1, w - 1), y).r - hgt.get_pixel(maxi(x - 1, 0), y).r
			var gy := hgt.get_pixel(x, mini(y + 1, h - 1)).r - hgt.get_pixel(x, maxi(y - 1, 0)).r
			var n := Vector3(-gx * 1.6, gy * 1.6, 1.0).normalized()
			o.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	return o


# ================================================================ ผิวตัวยาน (แผนที่ช่องอยู่ใน tools/ship_lab.gd)
func _hull() -> void:
	_new(256, 256)
	hgt = Image.create(256, 256, false, Image.FORMAT_RGB8)
	_rect(0, 0, 256, 256, _c(HULL, 3), 0.5)
	for k in 4: # แบ่งเป็น 4 ช่อง 64x64 ให้ shader สลับช่องได้ ลายจึงไม่ซ้ำเป็นตาราง
		_split(Rect2i(k % 2 * 64, k / 2 * 64, 64, 64), 30, 3)                        # PANEL: แผ่นผนังใหญ่
		_split(Rect2i(128 + k % 2 * 64, 128 + k / 2 * 64, 64, 64), 40, 3, true)      # DECK: แผ่นพื้น
	_greeble(Rect2i(128, 0, 128, 64))                # GREEBLE: ลายเครื่องยนต์ถี่ ๆ
	_trim(Rect2i(128, 64, 128, 18))                  # TRIM: แถบขอบมีไฟเล็ก
	_ribs(Rect2i(128, 84, 32, 44))                   # RIB: ครีบตั้ง
	_conduit(Rect2i(160, 84, 96, 44))                # CONDUIT: ท่อนอน
	_grate(Rect2i(0, 128, 64, 64))                   # GRATE: ตะแกรงพื้น
	_step(Rect2i(0, 192, 64, 16))                    # STEP: ขอบขั้นบันได
	_mono(Rect2i(64, 128, 64, 128))                  # MONO: คอนกรีตโลหะเรียบ มีคราบไหล


func _split(r: Rect2i, big: int, tone: int, deck := false) -> void:
	if r.size.x > big or r.size.y > big or (r.size.x > 14 and r.size.y > 14 and rng.randf() < (0.2 if deck else 0.36)):
		var k := rng.randf_range(0.32, 0.68)
		if r.size.x > r.size.y * rng.randf_range(0.75, 1.3):
			var w := maxi(8, int(r.size.x * k) / 2 * 2)
			_split(Rect2i(r.position, Vector2i(w, r.size.y)), big, tone, deck)
			_split(Rect2i(r.position + Vector2i(w, 0), Vector2i(r.size.x - w, r.size.y)), big, tone, deck)
		else:
			var h := maxi(8, int(r.size.y * k) / 2 * 2)
			_split(Rect2i(r.position, Vector2i(r.size.x, h)), big, tone, deck)
			_split(Rect2i(r.position + Vector2i(0, h), Vector2i(r.size.x, r.size.y - h)), big, tone, deck)
		return
	_plate(r, tone + rng.randi_range(-1, 1) if not deck else tone + (-1 if rng.randf() < 0.35 else 0), deck)


## แผ่นโลหะ 1 แผ่น วาดแบบเดียวกับตัวละคร: เส้นขอบเข้ม ขอบบนซ้ายรับแสง เนื้อในไล่สีเป็นหย่อมคม ๆ มีรอยถลอกและสนิม
func _plate(r: Rect2i, tone: int, deck: bool) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var seed_at := rng.randf() * 900.0
	var rusty := rng.randf() < 0.16 and w > 9 and h > 9
	for j in h:
		for i in w:
			var n := _grain.get_noise_2d(x + i + seed_at, (y + j) * 1.25)
			var lean := (0.5 - i / float(w)) * 0.8 + (0.5 - j / float(h)) * 1.3 # แสงมาจากบนซ้าย
			var t := tone + roundi(clampf(lean * 1.15 + n * 0.55, -1.4, 1.4))
			var ramp := HULL
			if i == w - 1 or j == h - 1 or (i + j == 0) or (i == w - 2 and j == 0) or (i == 0 and j == h - 2):
				t = 0
			elif j == 0:
				t = tone + (3 if n > 0.12 else 2 if n > -0.3 else 1)
			elif i == 0:
				t = tone + (2 if n > -0.05 else 1)
			elif j == h - 2 or i == w - 2:
				t = mini(t, tone - 1)
			elif rusty and j > h * 0.45 and _grain.get_noise_2d((x + i) * 1.6, (y + j) * 0.9 + seed_at) + j / float(h) * 0.5 > 0.42:
				ramp = RUST
				t = 2 + roundi(n * 1.6 + 0.6)
			_px(x + i, y + j, _c(ramp, t), 0.2 if t == 0 else 0.75)
	if w < 10 or h < 10:
		return
	for q: Vector2i in [Vector2i(2, 2), Vector2i(w - 5, 2), Vector2i(2, h - 5), Vector2i(w - 5, h - 5)]: # หมุดหัวมน
		_rect(x + q.x, y + q.y, 2, 2, _c(HULL, tone - 2), 0.6)
		_px(x + q.x, y + q.y, _c(HULL, tone + 3), 0.9)
	if w > 14 and h > 14:
		match rng.randi_range(0, 6 if not deck else 4):
			0: # ฝาปิดฝังลงไป: ขอบบนเป็นเงา ขอบล่างรับแสง
				_sunk(Rect2i(x + 5, y + 5, w - 11, h - 11), tone)
			1: # ร่องระบาย
				for k in range(6, h - 6, 3):
					_rect(x + 6, y + k, w - 13, 1, _c(HULL, 0), 0.2)
					_rect(x + 6, y + k + 1, w - 13, 1, _c(HULL, tone + 2), 0.8)
			2: # รอยต่อย่อยในแผ่น
				var k := rng.randi_range(6, h - 7)
				_rect(x + 1, y + k, w - 3, 1, _c(HULL, tone - 2), 0.3)
				_rect(x + 1, y + k + 1, w - 3, 1, _c(HULL, tone + 2), 0.9)
			3: # แผ่นปะยึดหมุด
				var a := Rect2i(x + 5, y + 5, maxi(6, w / 2), maxi(6, h / 2))
				_rect(a.position.x, a.position.y, a.size.x, a.size.y, _c(HULL, 0), 0.4)
				_rect(a.position.x, a.position.y, a.size.x - 1, a.size.y - 1, _c(HULL, tone + 1), 0.9)
				_rect(a.position.x, a.position.y, a.size.x - 1, 1, _c(HULL, tone + 3), 0.9)
				_px(a.position.x + 1, a.position.y + 2, _c(HULL, tone - 1))
				_px(a.end.x - 3, a.position.y + 2, _c(HULL, tone - 1))
				_px(a.end.x - 3, a.end.y - 3, _c(HULL, tone - 1))
			4: # ตาข่ายกันลื่น
				for b in range(5, h - 6, 3):
					for a in range(5 + (b / 3 % 2) * 2, w - 7, 4):
						_px(x + a, y + b, _c(HULL, tone + 2))
						_px(x + a + 1, y + b, _c(HULL, tone + 1))
						_px(x + a + 1, y + b + 1, _c(HULL, tone - 2))
			5: # แถบทองแดง
				_rect(x + 4, y + h / 2 - 1, w - 9, 4, _c(HULL, 0), 0.3)
				_rect(x + 4, y + h / 2 - 1, w - 9, 3, _c(BRASS, 3), 0.9)
				_rect(x + 4, y + h / 2 - 1, w - 9, 1, _c(BRASS, 5), 0.9)
	for k in w * h / (260 if deck else 170): # รอยถลอก: เส้นสว่างสั้น ๆ มีเงาข้างใต้
		var sx := x + rng.randi_range(2, w - 6)
		var sy := y + rng.randi_range(2, h - 5)
		var long := rng.randi_range(1, 3)
		_rect(sx, sy, long, 1, _c(HULL, tone + 2))
		_rect(sx + 1, sy + 1, long, 1, _c(HULL, tone - 2))


func _sunk(a: Rect2i, tone: int) -> void:
	for j in a.size.y:
		for i in a.size.x:
			var n := _grain.get_noise_2d(a.position.x + i, a.position.y + j + 300.0)
			var t := tone - 1 + roundi(n * 0.8)
			if j == 0 or i == 0:
				t = 0
			elif j == a.size.y - 1 or i == a.size.x - 1:
				t = tone + 2
			elif j == 1 or i == 1:
				t = tone - 2
			_px(a.position.x + i, a.position.y + j, _c(HULL, t), 0.4)


## ระบายพื้นที่สีเรียบของชิ้นที่วาดเสร็จให้เป็นหย่อมสี (สว่างบน เข้มล่าง) และตัดเส้นขอบเข้มรอบชิ้นเหมือนตัวละคร
func _painted() -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src := img.duplicate() as Image
	var ramps: Array = [HULL, DARK, BRASS, CREAM, RUST, STEEL, COPPER, LEAF]
	for y in h:
		for x in w:
			var c := src.get_pixel(x, y)
			if c.a < 0.95:
				continue
			var edge := false
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + d
				edge = edge or q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or src.get_pixelv(q).a < 0.1
			for ramp: Array in ramps:
				var i: int = ramp.find(c.to_html(false))
				if i < 0:
					continue
				if edge and y < h - 1:
					img.set_pixel(x, y, Color(ramp[0]))
				elif i > 0:
					var n := _grain.get_noise_2d(x * 1.1, y * 1.3 + 77.0)
					var t := i + roundi(clampf(n * 0.75 + (0.45 - y / float(h)) * 0.9, -1.0, 1.0))
					img.set_pixel(x, y, Color(ramp[clampi(t, 1, 7)]))
				break


func _greeble(r: Rect2i) -> void:
	_rect(r.position.x, r.position.y, r.size.x, r.size.y, _c(HULL, 1), 0.2)
	for k in 330:
		var horiz := rng.randf() < 0.62
		var w := rng.randi_range(3, 16) if horiz else rng.randi_range(1, 4)
		var h := rng.randi_range(1, 3) if horiz else rng.randi_range(3, 13)
		var x := r.position.x + rng.randi_range(0, r.size.x - w)
		var y := r.position.y + rng.randi_range(0, r.size.y - h - 1)
		var t := rng.randi_range(2, 4)
		var z := rng.randf_range(0.4, 1.0)
		_rect(x, y, w, h, _c(HULL, t), z)
		_rect(x, y, w, 1, _c(HULL, t + 1), z)
		_rect(x, y + h, w, 1, _c(HULL, 0), 0.1)
	for k in 9:
		_lit(r.position.x + rng.randi_range(3, 122), r.position.y + rng.randi_range(3, 58), 2 if k % 3 else 4, 1, "ffb45a")


func _trim(r: Rect2i) -> void:
	var x := r.position.x
	var y := r.position.y
	_rect(x, y, 128, 18, _c(HULL, 3), 0.6)
	_rect(x, y, 128, 2, _c(HULL, 6), 1.0)
	_rect(x, y + 2, 128, 1, _c(HULL, 1), 0.3)
	_rect(x, y + 15, 128, 1, _c(HULL, 5), 0.9)
	_rect(x, y + 16, 128, 2, _c(HULL, 1), 0.2)
	for k in 8: # ลายบากเอียงเรียงต่อกัน
		for j in 9:
			_rect(x + k * 16 + 2 + j / 2, y + 5 + j, 5, 1, _c(BRASS, 4 if j else 5), 0.9)
			_px(x + k * 16 + 7 + j / 2, y + 5 + j, _c(HULL, 1), 0.3)
		_rect(x + k * 16 + 13, y + 8, 2, 3, _c(HULL, 1), 0.2)
		if k % 4 == 1:
			_lit(x + k * 16 + 13, y + 8, 2, 3, "ffb45a")


func _ribs(r: Rect2i) -> void:
	for k in 4:
		_tube(r.position.x + k * 8 + 1, r.position.y, 7, r.size.y, HULL, 2)
		for j in r.size.y:
			for i in 8:
				hgt.set_pixel(r.position.x + k * 8 + i, r.position.y + j, Color.WHITE * (0.2 if i == 0 else 0.5 + 0.5 * sin(PI * i / 8.0)))
	for y: int in [6, 28]:
		_rect(r.position.x, r.position.y + y, 32, 3, _c(HULL, 5), 1.0)
		_rect(r.position.x, r.position.y + y + 3, 32, 1, _c(HULL, 0), 0.2)


func _conduit(r: Rect2i) -> void:
	var y := r.position.y
	for q: Array in [[9, HULL, 3], [5, BRASS, 2], [12, HULL, 2], [4, DARK, 3], [8, RUST, 2], [6, HULL, 3]]:
		var h: int = q[0]
		for j in h:
			var u := (j + 0.5) / h
			var t: int = int(q[2]) + (1 if u < 0.15 else 2 if u < 0.35 else 0 if u < 0.65 else -1 if u < 0.88 else -3)
			_rect(r.position.x, y + j, r.size.x, 1, _c(q[1], t), 0.3 + 0.7 * sin(PI * u))
		for k in 3: # ข้อต่อ
			var x := r.position.x + (k * 32 + h * 5) % 92
			_rect(x, y, 4, h - 1, _c(q[1], int(q[2]) + 2), 1.0)
			_rect(x + 4, y, 1, h, _c(q[1], 0), 0.2)
		y += h


func _grate(r: Rect2i) -> void:
	_rect(r.position.x, r.position.y, 64, 64, Color("000000"), 0.0)
	for j in 64:
		for i in 64:
			var bar := i % 6 < 2 or j % 16 < 2
			var edge := i < 3 or j < 3 or i > 60 or j > 60
			if bar or edge:
				_px(r.position.x + i, r.position.y + j, _c(HULL, 5 if (j % 16 == 0 or i % 6 == 0) else 3), 0.9)
			else:
				_px(r.position.x + i, r.position.y + j, Color(Color("4c1d0b"), LIT), 0.0)


func _step(r: Rect2i) -> void:
	_rect(r.position.x, r.position.y, 64, 16, _c(HULL, 2), 0.5)
	_rect(r.position.x, r.position.y, 64, 2, _c(HULL, 6), 1.0)
	_rect(r.position.x, r.position.y + 2, 64, 1, _c(HULL, 1), 0.3)
	for k in 8:
		_rect(r.position.x + k * 8 + 1, r.position.y + 5, 6, 7, _c(HULL, 3), 0.8)
		_rect(r.position.x + k * 8 + 1, r.position.y + 5, 6, 1, _c(HULL, 4), 0.8)


func _mono(r: Rect2i) -> void:
	for j in r.size.y:
		for i in r.size.x:
			_px(r.position.x + i, r.position.y + j, _c(HULL, 3 + roundi(_grain.get_noise_2d(i * 1.2, j * 0.45 + 500.0) * 0.85)), 0.7)
	for k in 46: # คราบน้ำมันไหลลง
		var x := r.position.x + rng.randi_range(0, 63)
		var y := r.position.y + rng.randi_range(0, 100)
		for d in rng.randi_range(5, 34):
			_px(x, mini(y + d, r.end.y - 1), _c(HULL, 2 if k % 3 else 4))
	for y: int in [0, 42, 86]:
		_rect(r.position.x, r.position.y + y, 64, 1, _c(HULL, 1), 0.1)
		_rect(r.position.x, r.position.y + y + 1, 64, 1, _c(HULL, 5), 0.8)
	for q: Vector3i in [Vector3i(20, 0, 42), Vector3i(48, 42, 44), Vector3i(10, 86, 42), Vector3i(38, 86, 42)]:
		_rect(r.position.x + q.x, r.position.y + q.y, 1, q.z, _c(HULL, 1), 0.1)
		_rect(r.position.x + q.x + 1, r.position.y + q.y + 1, 1, q.z - 1, _c(HULL, 4), 0.8)
	for q: Vector2i in [Vector2i(6, 8), Vector2i(34, 20), Vector2i(20, 60), Vector2i(54, 100)]:
		_rect(r.position.x + q.x, r.position.y + q.y, 5, 2, _c(HULL, 0), 0.0)


# ================================================================ วิวนอกยาน (ภาพเทา ฉากเอาไปย้อมสีตามโทน)
func _vista() -> void:
	_new(320, 120)
	var n := FastNoiseLite.new()
	n.seed = 4
	n.frequency = 0.02
	for y in 120:
		for x in 320:
			var t := 0.52 + 0.3 * smoothstep(0.0, 74.0, float(y)) # ฟ้าสว่างใกล้ขอบฟ้า
			t += n.get_noise_2d(x * 0.8, y * 5.0) * 0.12
			t = roundf(t * 14.0) / 14.0
			_px(x, y, Color(t, t, t))
	for y in 120: # ดวงอาทิตย์
		for x in 320:
			var d := Vector2(x + 0.5 - 184.0, y + 0.5 - 60.0).length()
			if d < 11.0:
				_px(x, y, Color.WHITE)
			elif d < 15.0 and (x + y) % 2 == 0:
				_px(x, y, Color(0.93, 0.93, 0.93))
	for a in 1400: # วงแหวนโบราณครึ่งจมทราย
		var u := a / 1400.0 * TAU
		for w in 7:
			var p := Vector2(136.0 + cos(u) * (27.0 - w * 0.8), 82.0 + sin(u) * (31.0 - w * 0.85))
			if p.y < 84.0:
				var g := 0.4 if w < 2 else 0.34
				_px(int(p.x), int(p.y), Color(g, g, g))
	for q: Array in [[60, 34, 0.46], [84, 20, 0.5], [97, 27, 0.46], [206, 16, 0.5], [214, 28, 0.45], [232, 22, 0.48], [250, 40, 0.42], [272, 28, 0.46]]: # เมืองแท่ง
		var hh: int = q[1]
		var g: float = q[2]
		_rect(int(q[0]), 80 - hh, 14, hh + 6, Color(g, g, g))
		_rect(int(q[0]) + 14, 80 - int(hh * 0.62), 7, hh, Color(g + 0.03, g + 0.03, g + 0.03))
		_rect(int(q[0]), 80 - hh, 2, hh, Color(g + 0.12, g + 0.12, g + 0.12))
	for layer in 4: # เนินทรายซ้อนชั้น
		for x in 320:
			var top := 76.0 + layer * 9.0 + n.get_noise_2d(x * (1.6 - layer * 0.25), layer * 90.0) * (9.0 + layer * 5.0)
			for y in range(int(top), 120):
				var g := 0.66 - layer * 0.1 + (0.16 if y - top < 2.0 else 0.0) - (0.05 if fmod(y + n.get_noise_2d(x, 50) * 12.0, 5.0) < 1.0 else 0.0)
				_px(x, y, Color(g, g, g))


# ================================================================ ของตกแต่ง
func _console() -> void:
	_new(58, 50)
	_block(8, 38, 42, 10, DARK, 2)                     # ฐาน
	_block(5, 27, 48, 11, HULL, 3)                     # แท่นเอียง
	for k in 9:
		_rect(8 + k * 5, 30, 3, 2, _c(BRASS, 5 if k % 3 else 6))
	for q: Array in [[9, "ffb45a"], [24, "8fd8e8"], [39, "ffb45a"], [44, "e05a30"]]:
		_lit(q[0], 34, 3, 1, q[1])
	_block(9, 5, 40, 20, DARK, 2)                      # จอ
	_rect(11, 7, 36, 16, Color(Color("123038"), LIT))
	for y in range(8, 23, 2):
		_rect(11, y, 36, 1, Color(Color("173c46"), LIT))
	for k in 34: # เส้นภูมิประเทศ
		var y := 17 + int(sin(k * 0.33) * 3.0 + sin(k * 0.9) * 1.5)
		_lit(12 + k, y, 1, 1, "8fd8e8")
		_lit(12 + k, y + 1, 1, 1, "3d8496")
	_lit(36, 9, 7, 1, "ffb45a")
	_lit(36, 11, 4, 1, "ffb45a")
	_rect(27, 25, 4, 2, _c(DARK, 1))
	_block(13, 1, 2, 4, HULL, 4)
	_block(42, 0, 2, 5, HULL, 4)
	_rect(8, 47, 42, 1, _c(DARK, 0))


func _crate(x: int, y: int, w: int, h: int, ramp: Array, tone: int) -> void:
	_block(x, y, w, h, ramp, tone)
	_rect(x + 2, y + 4, w - 4, h - 8, _c(ramp, tone - 1))
	_rect(x + 2, y + 4, w - 4, 1, _c(ramp, tone - 2))
	for k: int in [3, w - 6]:
		_rect(x + k, y, 3, h, _c(ramp, tone + 1))
		_rect(x + k + 3, y + 1, 1, h - 1, _c(ramp, tone - 2))
	_rect(x + w / 2 - 3, y + 1, 6, 3, _c(DARK, 1))
	_rect(x + w / 2 - 2, y + 1, 4, 1, _c(BRASS, 5))


func _crates() -> void:
	_new(66, 56)
	_crate(4, 31, 32, 22, HULL, 4)
	_crate(39, 35, 23, 18, RUST, 3)
	_crate(12, 9, 26, 20, CREAM, 3)
	_rect(17, 18, 8, 5, _c(RUST, 4))
	_rect(18, 19, 2, 3, _c(CREAM, 6))
	_rect(22, 19, 2, 3, _c(CREAM, 6))
	_lit(50, 41, 2, 2, "ffb45a")
	for x in range(40, 60, 1): # ผ้าคลุมพาด
		var d := 5 + int(2.0 * sin(x * 0.7)) + (3 if x > 54 else 0)
		_rect(x, 33, 1, d, _c(CREAM, 5 if x % 5 < 2 else 3))
		_px(x, 33 + d, _c(CREAM, 0))


func _tank() -> void:
	_new(56, 104)
	_block(4, 90, 48, 12, DARK, 3)
	_block(8, 82, 40, 8, HULL, 4)
	_rect(8, 24, 40, 58, _c(DARK, 0))
	for y in range(24, 82): # ของเหลวอำพัน
		for x in range(10, 46):
			var u := (x - 10) / 36.0
			_px(x, y, Color(Color("b4561c") if u > 0.8 or u < 0.06 else Color("e07a2a") if u > 0.5 else Color("f09a3c"), FLUID))
	for y in range(26, 80): # เงาสะท้อนกระจก
		_px(14, y, Color(Color("ffe2a8"), LIT))
		if y < 60:
			_px(16, y, Color(Color("ffc878"), LIT))
	for x: int in [9, 27, 45]: # โครงโลหะ
		_rect(x, 24, 2, 58, _c(HULL, 5))
		_rect(x + 2, 24, 1, 58, _c(HULL, 1))
	_rect(9, 52, 38, 2, _c(HULL, 5))
	_rect(9, 54, 38, 1, _c(HULL, 0))
	_block(8, 14, 40, 10, HULL, 4)
	_block(14, 7, 28, 7, DARK, 3)
	_tube(18, 0, 7, 7, BRASS, 3)
	_tube(31, 0, 7, 7, HULL, 3)
	for k in 5:
		_rect(12 + k * 7, 85, 4, 2, _c(HULL, 1))
	_lit(12, 95, 6, 2, "ffb45a")
	_lit(22, 95, 2, 2, "e05a30")
	_rect(38, 94, 10, 4, _c(BRASS, 5))
	_rect(38, 98, 10, 1, _c(DARK, 0))


func _pylon() -> void:
	_new(18, 60)
	_block(3, 52, 12, 6, DARK, 3)
	_tube(7, 20, 4, 32, HULL, 3)
	for y: int in [28, 42]:
		_rect(6, y, 6, 2, _c(BRASS, 5))
	_block(4, 3, 10, 17, DARK, 2)
	_lit(6, 5, 6, 13, "ffc068")
	_lit(7, 6, 3, 11, "fff0c0")
	_rect(6, 11, 6, 1, _c(DARK, 1))
	_block(5, 0, 8, 3, HULL, 5)


func _generator() -> void:
	_new(104, 74)
	_block(4, 62, 96, 10, DARK, 2)
	_block(8, 26, 60, 36, HULL, 3)
	for k in 8: # ครีบระบายความร้อน
		_tube(12 + k * 6, 31, 4, 24, DARK, 3)
	_lit(12, 58, 46, 1, "e0702a")
	_disc(80, 42, 18.5, HULL, 4)                       # กังหัน
	_disc(80, 42, 13.0, DARK, 2)
	for k in 10:
		var a := TAU * k / 10.0
		for r in range(4, 12):
			_px(int(80 + cos(a) * r), int(42 + sin(a) * r), _c(BRASS, 4 if sin(a) < 0.2 else 2))
	_disc(80, 42, 3.6, BRASS, 4)
	_block(14, 12, 22, 13, HULL, 4)
	_tube(42, 4, 8, 22, BRASS, 2)
	_tube(54, 9, 6, 17, HULL, 3)
	for y: int in [8, 18]:
		_rect(41, y, 10, 2, _c(BRASS, 5))
	_rect(50, 5, 26, 4, _c(HULL, 0))
	_rect(50, 5, 26, 1, _c(HULL, 5))
	_rect(50, 6, 26, 2, _c(HULL, 3))
	_tube(73, 5, 6, 19, HULL, 3)
	_lit(18, 16, 5, 2, "8fd8e8")
	_lit(26, 16, 2, 2, "ffb45a")
	_rect(17, 20, 16, 1, _c(HULL, 1))


func _bench() -> void:
	_new(70, 22)
	_block(2, 4, 66, 6, CREAM, 3)
	_rect(2, 10, 66, 2, _c(CREAM, 1))
	for x: int in [9, 54]:
		_block(x, 12, 7, 8, DARK, 3)
	_rect(6, 6, 56, 1, _c(CREAM, 2))


func _rail() -> void:
	_new(80, 30)
	_rect(0, 3, 80, 4, _c(HULL, 0))
	_rect(0, 3, 80, 1, _c(BRASS, 6))
	_rect(0, 4, 80, 2, _c(BRASS, 3))
	_rect(0, 15, 80, 2, _c(HULL, 2))
	_rect(0, 14, 80, 1, _c(HULL, 5))
	for x: int in [3, 23, 43, 63]:
		_block(x, 1, 4, 28, HULL, 4)
	for x: int in [13, 33, 53, 73]:
		_rect(x, 7, 1, 7, _c(HULL, 3))
		_rect(x, 17, 1, 11, _c(HULL, 3))


func _pipes() -> void:
	_new(48, 130)
	for q: Array in [[2, 9, HULL, 3], [13, 5, BRASS, 2], [21, 12, DARK, 3], [36, 7, RUST, 2]]:
		_tube(q[0], 0, q[1], 130, q[2], q[3])
		for y in range(int(q[0]) * 3 % 26 + 6, 128, 34):
			_block(int(q[0]) - 1, y, int(q[1]) + 2, 4, q[2], int(q[3]) + 1)
	_block(19, 58, 16, 18, HULL, 4)
	_disc(27, 67, 5.5, CREAM, 5)
	_rect(27, 63, 1, 4, _c(DARK, 0))
	_rect(28, 66, 3, 1, _c(RUST, 4))
	_lit(21, 73, 3, 1, "ffb45a")


func _canisters() -> void:
	_new(48, 40)
	for q: Array in [[3, 12, 12, BRASS, 2], [31, 10, 13, HULL, 3], [16, 16, 13, RUST, 3]]:
		var x: int = q[0]
		var y: int = q[1]
		_tube(x, y, q[2], 38 - y, q[3], q[4])
		_rect(x, y - 1, q[2], 1, _c(q[3], int(q[4]) + 3))
		_block(x + int(q[2]) / 2 - 2, y - 5, 4, 3, DARK, 4)
		for k: int in [4, 16]:
			_rect(x - 1, y + k, int(q[2]) + 2, 2, _c(q[3], int(q[4]) + 2))
			_rect(x - 1, y + k + 2, int(q[2]) + 2, 1, _c(q[3], 0))
		_rect(x, 38, q[2], 1, _c(q[3], 0))
	_rect(20, 27, 5, 4, _c(CREAM, 5))


func _suits() -> void: # ตู้เก็บชุด 3 ช่อง
	_new(78, 66)
	_block(2, 4, 74, 60, HULL, 3)
	for k in 3:
		var x := 6 + k * 24
		_rect(x, 9, 20, 50, _c(DARK, 0))
		_rect(x + 1, 10, 18, 48, _c(DARK, 1))
		_lit(x + 3, 10, 14, 1, "ffd9a0")
		if k == 1:
			_rect(x + 9, 13, 2, 6, _c(DARK, 4)) # ช่องว่าง เหลือแต่ตะขอ
			continue
		_disc(x + 10, 19, 5.5, HULL, 3)
		_rect(x + 7, 18, 7, 2, _c(BRASS, 5))
		_block(x + 5, 26, 10, 14, CREAM if k == 0 else DARK, 3)
		_rect(x + 3, 27, 2, 11, _c(CREAM if k == 0 else DARK, 2))
		_rect(x + 15, 27, 2, 11, _c(CREAM if k == 0 else DARK, 1))
		_rect(x + 5, 34, 10, 2, _c(BRASS, 4))
		_block(x + 5, 41, 4, 15, DARK, 3)
		_block(x + 11, 41, 4, 15, DARK, 2)
	_rect(2, 1, 74, 3, _c(HULL, 5))
	_rect(2, 61, 74, 3, _c(HULL, 1))


func _medpod() -> void: # ตู้รักษาแบบยืน กระจกฟ้าเรืองแสง
	_new(56, 92)
	_block(4, 80, 48, 10, DARK, 3)
	_block(9, 74, 38, 6, HULL, 4)
	_tube(6, 14, 7, 62, HULL, 3)
	_tube(43, 14, 7, 62, HULL, 3)
	_rect(13, 16, 30, 58, _c(DARK, 0))
	for y in range(18, 73): # ข้างในมีแสง ไล่จากบนลงล่างเป็นขั้น
		for x in range(15, 41):
			var u := absf(x - 27.5) / 13.0
			var t := (y - 18) / 55.0
			var c := "9fe6ee" if u < 0.3 and t < 0.5 else "5fb4c4" if u < 0.62 else "2f7488"
			if t > 0.72 and c == "5fb4c4":
				c = "3f8fa2"
			_px(x, y, Color(Color(c), LIT))
	for k in 5: # ฟองลอย
		_lit(20 + (k * 7) % 17, 24 + k * 9, 2, 2, "dff8f8")
	_block(20, 34, 15, 26, DARK, 3) # เบาะหลังกับหมอน
	_block(22, 28, 11, 6, CREAM, 4)
	for y: int in [40, 48, 56]:
		_rect(20, y, 15, 1, _c(DARK, 1))
	for y in range(20, 70): # เงาสะท้อนกระจก
		if y % 17 < 11:
			_lit(17, y, 1, 1, "e8ffff")
	_block(8, 6, 40, 11, CREAM, 3)
	_rect(25, 8, 6, 7, _c(RUST, 4))
	_rect(26, 7, 4, 9, _c(RUST, 5))
	_rect(23, 10, 10, 3, _c(RUST, 5))
	_block(16, 1, 24, 5, DARK, 3)
	for y: int in [30, 52]:
		_rect(5, y, 9, 3, _c(BRASS, 5))
		_rect(42, y, 9, 3, _c(BRASS, 5))
	_lit(10, 84, 8, 2, "8fd8e8")
	_lit(21, 84, 2, 2, "ffb45a")
	_rect(36, 83, 11, 4, _c(DARK, 1))


func _table() -> void: # โต๊ะลูกเต๋า
	_new(72, 36)
	_tube(30, 14, 12, 17, DARK, 3)
	_block(20, 30, 32, 5, DARK, 3)
	for y in range(1, 18): # หน้าโต๊ะกลมมองเฉียง
		for x in range(2, 70):
			var d := Vector2((x + 0.5 - 36.0) / 33.0, (y + 0.5 - 9.0) / 8.0).length()
			if d < 1.0:
				_px(x, y, _c(BRASS, 5 if y < 5 else 3) if d > 0.86 else _c(["10201c", "1b352e", "28493f", "386153"], 1 if d > 0.78 else (2 if (x + y * 3) % 13 else 3)))
	for x in range(3, 69): # ขอบหนา
		var e := sqrt(maxf(0.0, 1.0 - pow((x + 0.5 - 36.0) / 33.0, 2.0)))
		var y0 := int(9.0 + e * 8.0)
		_rect(x, y0, 1, 3, _c(BRASS, 3 if x < 40 else 2))
		_px(x, y0 + 3, _c(BRASS, 0))
	for q: Array in [[27, 6, 2], [38, 8, 1]]: # ลูกเต๋า
		_block(q[0], q[1], 6, 6, CREAM, 5)
		_rect(int(q[0]) + 2, int(q[1]) + 2, 2, 2, _c(RUST, 4))
	for q: Vector2i in [Vector2i(16, 8), Vector2i(18, 11), Vector2i(52, 9), Vector2i(54, 12), Vector2i(50, 12)]: # เหรียญ
		_rect(q.x, q.y, 3, 2, _c(BRASS, 6))
		_rect(q.x, q.y + 2, 3, 1, _c(BRASS, 2))


## แผ่นหลายเหลี่ยม: ขอบมืด ใต้ขอบบนรับแสง ก้นเป็นเงา
func _poly(pts: PackedVector2Array, ramp: Array, tone: int) -> void:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	var inside := func(x: int, y: int) -> bool: return Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts)
	for y in range(int(box.position.y), int(box.end.y) + 1):
		for x in range(int(box.position.x), int(box.end.x) + 1):
			if not inside.call(x, y):
				continue
			var t := tone
			if not inside.call(x, y - 1) or not inside.call(x, y + 1) or not inside.call(x - 1, y) or not inside.call(x + 1, y):
				t = 0
			elif not inside.call(x, y - 2):
				t += 2
			elif not inside.call(x, y + 2) or not inside.call(x, y + 3):
				t -= 1
			_px(x, y, _c(ramp, t))


## เหมือน _poly แต่วาดซ้าย-ขวาสมมาตรรอบกลางภาพ (จุดให้มาเป็นฝั่งซ้าย)
func _pair(pts: Array[Vector2], ramp: Array, tone: int) -> void:
	var w := float(img.get_width())
	_poly(PackedVector2Array(pts), ramp, tone)
	_poly(PackedVector2Array(pts.map(func(p: Vector2) -> Vector2: return Vector2(w - p.x, p.y))), ramp, tone - 1)


# ================================================================ ด่านในยานที่กำลังบิน (world/flight_kit.gd): เหล็กเขียวน้ำเงิน ทองแดง ต้นไม้
const STEEL := ["0b1014", "141d23", "203039", "2f454f", "456069", "61808a", "8ba9ac", "c0d2cd"]
const COPPER := ["1a0f0c", "341a13", "5a2c1d", "864629", "ae673d", "cd8f5e", "e5b98d", "f5dfc3"]
const LEAF := ["0b1711", "15291c", "21412a", "33603a", "4d824a", "74a45e", "a5c67e", "d6e6ac"]


func _deck() -> void: # แผนที่ผิวเดียวกับ hull แต่คนละแผ่น คนละสี
	_hull()
	for y in 256:
		for x in 256:
			var c := img.get_pixel(x, y)
			if c.a < 0.95: # ไฟเล็กบนผิว: เขียวมิ้นต์
				img.set_pixel(x, y, Color(0.5 * c.v, 0.95 * c.v, 0.86 * c.v, c.a))
				continue
			for ramp: Array in [[HULL, STEEL], [BRASS, COPPER], [RUST, COPPER]]:
				var i: int = ramp[0].find(c.to_html(false))
				if i >= 0:
					img.set_pixel(x, y, Color(ramp[1][i]))
					break


func _dash() -> void: # แผงบังคับหน้ากระจก
	_new(96, 34)
	_block(2, 12, 92, 21, STEEL, 2)
	_block(0, 6, 96, 9, STEEL, 4)
	for i in 4: # จอ
		var x := 5 + i * 23
		_block(x, 1, 17, 12, STEEL, 1)
		_rect(x + 1, 2, 15, 9, Color(Color("0d3a40"), LIT))
		for k in 13:
			var v := int(4.0 + 2.6 * sin(k * (0.6 + i * 0.35) + i * 2.0))
			_lit(x + 2 + k, 2 + v, 1, 1, "7dffe0" if i % 2 == 0 else "ffb27a")
		_lit(x + 2, 9, 5 + i * 2, 1, "2c8f88")
	for x in range(5, 92, 4): # ปุ่มกับคันโยก
		_rect(x, 17, 2, 2, _c(COPPER, 5 if x % 3 else 3))
	for x in range(8, 90, 11):
		_lit(x, 21, 3, 1, ["7dffe0", "ff7a5a", "ffd28a"][x % 3])
	for x: int in [14, 47, 80]:
		_rect(x, 24, 2, 6, _c(COPPER, 4))
		_disc(x + 1, 24, 2.2, COPPER, 5)


func _seat() -> void: # เก้าอี้นักบินมองจากหลัง
	_new(36, 48)
	_tube(14, 34, 8, 9, STEEL, 2)
	_block(7, 43, 22, 4, STEEL, 3)
	_block(3, 24, 5, 12, STEEL, 3)
	_block(28, 24, 5, 12, STEEL, 3)
	_lit(4, 25, 3, 1, "7dffe0")
	_lit(29, 25, 3, 1, "7dffe0")
	_block(7, 9, 22, 27, COPPER, 2)
	for x: int in [12, 18, 23]:
		_rect(x, 11, 1, 23, _c(COPPER, 1))
	_block(11, 1, 14, 10, COPPER, 3)
	_rect(9, 33, 18, 3, _c(STEEL, 1))


func _leaves(cx: int, cy: int, w: int, h: int, n: int) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf())
		var x := int(cx + cos(a) * d * w)
		var y := int(cy + sin(a) * d * h)
		var t := clampi(3 + int((cy - y) * 2.4 / maxi(h, 1)) + rng.randi_range(-1, 1), 1, 6)
		_rect(x - 1, y, 4, 2, _c(LEAF, t))
		_rect(x, y - 1, 2, 1, _c(LEAF, t + 1))
		_px(x - 2, y + 1, _c(LEAF, t - 1))


func _garden() -> void: # ตู้กระจกปลูกต้นไม้
	_new(64, 78)
	_block(2, 66, 60, 11, STEEL, 3)
	_block(6, 1, 52, 7, STEEL, 3)
	for y in range(8, 66):
		for x in range(8, 56):
			var u := absf(x - 31.5) / 24.0
			_px(x, y, Color(Color("12322c" if u > 0.8 else "1b4a3f" if y > 24 else "2b6a58"), 1.0))
	_rect(29, 34, 5, 28, _c(COPPER, 2)) # ลำต้น
	_rect(29, 34, 2, 28, _c(COPPER, 4))
	_rect(24, 40, 6, 2, _c(COPPER, 2))
	_rect(33, 36, 7, 2, _c(COPPER, 2))
	_leaves(31, 26, 19, 11, 150)
	_leaves(19, 39, 7, 4, 26)
	_leaves(43, 35, 7, 5, 30)
	_rect(9, 60, 46, 6, _c(COPPER, 1))
	_leaves(31, 60, 21, 2, 46)
	for q: Vector2i in [Vector2i(20, 22), Vector2i(38, 28), Vector2i(29, 17), Vector2i(45, 34), Vector2i(17, 38)]: # ผล
		_lit(q.x, q.y, 2, 2, "ffb27a")
	for x: int in [7, 55]:
		_rect(x, 8, 2, 58, _c(STEEL, 6))
	for y in range(11, 60): # เงาสะท้อน
		if y % 19 < 12:
			_px(12, y, Color("bfe9dc"))
			_px(14, y - 1, Color("5fa796"))
	_lit(12, 7, 40, 2, "c8ffe9")
	_lit(8, 71, 9, 2, "7dffe0")
	_lit(20, 71, 2, 2, "ff7a5a")
	_rect(36, 70, 20, 4, _c(STEEL, 1))


func _planter() -> void: # กระบะผัก
	_new(56, 26)
	_block(1, 15, 54, 10, STEEL, 3)
	_rect(3, 17, 50, 2, _c(COPPER, 4))
	_lit(6, 21, 6, 1, "7dffe0")
	_lit(44, 21, 6, 1, "7dffe0")
	_rect(3, 13, 50, 3, _c(COPPER, 1))
	for i in 5:
		_leaves(8 + i * 10, 9 + i % 2, 4, 5, 24)
	for x: int in [9, 30, 48]:
		_lit(x, 8, 2, 2, "ff9a72")


func _bunk() -> void: # เตียงสองชั้น
	_new(74, 58)
	_block(1, 1, 72, 56, STEEL, 3)
	for k in 2:
		var y := 5 + k * 26
		_rect(5, y, 64, 21, _c(STEEL, 1))
		_rect(5, y, 64, 1, _c(STEEL, 0))
		_lit(9, y + 2, 14, 1, "ffd9a0")
		_block(7, y + 12, 60, 7, STEEL, 4)
		_block(8, y + 9, 13, 5, CREAM, 5)
		_block(22, y + 10, 44, 6, COPPER, 3 - k)
		for x in range(26, 64, 7):
			_rect(x, y + 11, 1, 5, _c(COPPER, 2 - k))
	_rect(64, 3, 2, 52, _c(COPPER, 5))
	_rect(70, 3, 2, 52, _c(COPPER, 4))
	for y in range(8, 54, 6):
		_rect(64, y, 8, 1, _c(COPPER, 5))


func _pump() -> void: # ปั๊มทองแดงมีเกจ
	_new(50, 52)
	_block(3, 44, 44, 7, STEEL, 2)
	_tube(8, 16, 18, 28, COPPER, 3)
	for y: int in [20, 30, 40]:
		_rect(7, y, 20, 2, _c(COPPER, 1))
		_rect(7, y, 20, 1, _c(COPPER, 6))
	_block(6, 11, 22, 6, STEEL, 4)
	_tube(32, 24, 12, 20, STEEL, 3)
	_rect(26, 28, 7, 4, _c(COPPER, 4))
	_rect(26, 31, 7, 1, _c(COPPER, 1))
	_tube(14, 2, 5, 10, COPPER, 3)
	_rect(14, 2, 24, 5, _c(COPPER, 4))
	_rect(14, 2, 24, 1, _c(COPPER, 6))
	_rect(14, 6, 24, 1, _c(COPPER, 1))
	_tube(34, 2, 5, 22, COPPER, 3)
	_disc(38, 32, 5.6, CREAM, 4)
	_rect(38, 28, 1, 4, _c(RUST, 3))
	_rect(39, 31, 2, 1, _c(RUST, 3))
	_disc(17, 26, 4.0, STEEL, 1)
	_lit(15, 24, 4, 4, "ff8a4a")
	_lit(6, 47, 7, 1, "ff8a4a")


func _lantern() -> void: # เสาไฟดาดฟ้าทรงโค้ง
	_new(14, 50)
	_block(3, 45, 8, 4, STEEL, 3)
	_tube(6, 14, 3, 31, COPPER, 3)
	_rect(4, 12, 6, 2, _c(STEEL, 4))
	_disc(7, 7, 5.6, STEEL, 2)
	for y in range(3, 12):
		for x in range(3, 12):
			if Vector2(x + 0.5 - 7, y + 0.5 - 7).length() < 4.0:
				_px(x, y, Color(Color("f4fff4" if Vector2(x + 0.5 - 6, y + 0.5 - 6).length() < 2.0 else "a8f5dc"), LIT))
	_rect(4, 1, 6, 1, _c(STEEL, 5))


func _cargo() -> void: # แคปซูลสินค้ารัดตาข่าย
	_new(66, 44)
	for q: Array in [[2, 20, 30], [34, 20, 30], [16, 2, 32]]:
		var x: int = q[0]
		var y: int = q[1]
		var w: int = q[2]
		_block(x, y + 3, w, 18, STEEL, 4)
		_rect(x + 2, y + 1, w - 4, 2, _c(STEEL, 5))
		_rect(x, y + 11, w, 3, _c(COPPER, 3))
		_rect(x, y + 11, w, 1, _c(COPPER, 5))
		for k in range(x + 4, x + w - 2, 7):
			_rect(k, y + 4, 1, 16, _c(STEEL, 2))
		_lit(x + w - 7, y + 6, 4, 2, "7dffe0")
	_rect(0, 42, 66, 2, _c(STEEL, 1))


func _engine() -> void: # เสื้อสูบ 4 สูบ (ก้านสูบเป็นอีกภาพ ชักขึ้นลงอยู่ข้างหลัง)
	_new(74, 30)
	_block(1, 8, 72, 21, STEEL, 2)
	_rect(3, 20, 68, 2, _c(COPPER, 4))
	_rect(3, 22, 68, 1, _c(COPPER, 1))
	for i in 4:
		var x := 3 + i * 18
		_block(x, 2, 14, 9, COPPER, 3)
		_rect(x + 3, 13, 8, 5, _c(STEEL, 0))
		_lit(x + 4, 14, 6, 3, "ff8a4a")
		_rect(x + 6, 24, 2, 3, _c(STEEL, 5))


func _piston() -> void:
	_new(14, 24)
	_block(0, 0, 14, 7, COPPER, 4)
	_rect(1, 4, 12, 1, _c(COPPER, 2))
	_tube(4, 7, 6, 17, STEEL, 4)
