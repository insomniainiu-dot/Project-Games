extends SceneTree
## วาด texture พิกเซลของด่าน HD-2D (art/stage/): ภาพสี + normal map (_n) ต่อลายได้ 24 พิกเซลต่อหน่วยของด่าน
##   Godot --headless --path . --script res://scripts/tools/gen_stage_art.gd

const OUT := "res://art/stage/"
const S := 96

var _r := RandomNumberGenerator.new()


func _initialize() -> void:
	_stones("rock", 40, 10.5, [Color("4e4038"), Color("6e5a4c"), Color("86705c"), Color("9a8068"), Color("ad9276")], 1.2, 3)
	_stones("cobble", 60, 7.0, [Color("4a3b34"), Color("6a5444"), Color("7e6450"), Color("90745a"), Color("a28466")], 0.9, 5)
	_soil()
	_hull()
	_plank()
	_crate()
	_leaf()
	_tuft()
	quit()


func _save(img: Image, n: String) -> void:
	img.save_png(ProjectSettings.globalize_path(OUT + n + ".png"))


## ความสูง (0-1) -> normal map: R = ลาดไปขวา, G = ลาดลงล่าง
func _normal(h: PackedFloat32Array, power: float, n: String) -> void:
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		for x in S:
			var dx := h[y * S + (x + S - 1) % S] - h[y * S + (x + 1) % S]
			var dy := h[((y + S - 1) % S) * S + x] - h[((y + 1) % S) * S + x]
			var v := Vector3(dx * power, dy * power, 1.0).normalized()
			img.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	_save(img, n + "_n")


func _grain(x: int, y: int, k: int) -> float:
	return fposmod(sin(float(posmod(x, S)) * 12.9898 + float(posmod(y, S)) * 78.233 + k * 37.7) * 43758.5453, 1.0)


## หินก้อนกลมเรียงกัน (voronoi ต่อลายได้)
func _stones(n: String, count: int, size: float, ramp: Array, bump: float, seed_value: int) -> void:
	_r.seed = seed_value
	var pts: Array[Vector2] = []
	var tries := 0
	while tries < 6000: # กระจายให้ห่างพอกัน
		tries += 1
		var p := Vector2(_r.randf() * S, _r.randf() * S)
		if pts.all(func(q: Vector2) -> bool:
			var d := (p - q).abs()
			return Vector2(minf(d.x, S - d.x), minf(d.y, S - d.y) * 1.25).length() > size):
			pts.append(p)
	var tone: Array[float] = []
	for p in pts:
		tone.append(_r.randf())
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var h := PackedFloat32Array()
	h.resize(S * S)
	for y in S:
		for x in S:
			var a := 1e9
			var b := 1e9
			var own := 0
			var wob := Vector2(_grain(x / 3, y / 3, 1) - 0.5, _grain(x / 3, y / 3, 2) - 0.5) * 1.6
			for i in pts.size():
				var d := (Vector2(x, y) + wob - pts[i])
				d.x = absf(d.x)
				d.y = absf(d.y)
				var l := Vector2(minf(d.x, S - d.x), minf(d.y, S - d.y) * 1.25).length()
				if l < a:
					b = a
					a = l
					own = i
				elif l < b:
					b = l
			var gap := b - a # 0 = ร่อง
			var k := smoothstep(0.3, size * 0.42, gap)
			h[y * S + x] = k
			var v := 0.16 + k * 0.42 + (tone[own] - 0.5) * 0.34 + (_grain(x, y, 3) - 0.5) * 0.12 + (_grain(x / 2, y / 2, 4) - 0.5) * 0.12
			var c: Color = ramp[clampi(int(v * ramp.size() + 0.6), 0, ramp.size() - 1)]
			if gap < 0.9:
				c = (ramp[0] as Color).darkened(0.28)
			img.set_pixel(x, y, c)
	_save(img, n)
	_normal(h, bump * 1.6, n)


func _soil() -> void:
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var h := PackedFloat32Array()
	h.resize(S * S)
	var ramp := [Color("2f2733"), Color("3d3239"), Color("4b3e40"), Color("5b4b49")]
	for y in S:
		for x in S:
			var v := _grain(x / 6, y / 4, 5) * 0.35 + _grain(x / 3, y / 2, 6) * 0.35 + _grain(x, y, 7) * 0.3
			h[y * S + x] = v
			img.set_pixel(x, y, ramp[clampi(int(v * 4.6 - 0.4), 0, 3)])
	_save(img, "soil")
	_normal(h, 0.7, "soil")


## แผ่นเหล็กตัวยาน: รอยต่อแผ่น หมุด สนิม
func _hull() -> void:
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var h := PackedFloat32Array()
	h.resize(S * S)
	var paint := [Color("8d8078"), Color("a89a8c"), Color("bfb09e"), Color("d2c4b0")]
	var rust := [Color("5a2a1c"), Color("8a3a1c"), Color("b8501e"), Color("d8702a")]
	for y in S:
		for x in S:
			var row := y / 32
			var px := posmod(x + row * 20, 48)
			var py := y % 32
			var seam := px < 1 or py < 1
			var v := _grain((x + row * 20) / 48, row, 8) * 0.4 + _grain(x / 4, y / 2, 9) * 0.3 + _grain(x, y, 10) * 0.3
			var bad := _grain(x / 12, y / 8, 11) * 0.4 + _grain(x / 5, y / 7, 12) * 0.35 + _grain(x / 2, y / 3, 13) * 0.25 + (0.12 if py < 5 or px < 4 else 0.0)
			var c: Color = (rust if bad > 0.62 else paint)[clampi(int(v * 4.4 - 0.2), 0, 3)]
			h[y * S + x] = 0.0 if seam else 0.8 - (0.12 if bad > 0.62 else 0.0)
			if seam:
				c = Color("3a2c2c")
			elif px % 9 == 4 and (py == 3 or py == 28):
				c = c.lightened(0.18)
				h[y * S + x] = 1.0
			img.set_pixel(x, y, c)
	_save(img, "hull")
	_normal(h, 1.0, "hull")


## แผ่นไม้/คอนกรีตของบันได
func _plank() -> void:
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var h := PackedFloat32Array()
	h.resize(S * S)
	var ramp := [Color("5b4640"), Color("75594a"), Color("8e6d56"), Color("a38064")]
	for y in S:
		for x in S:
			var row := y / 12
			var v := _grain(row, (x + row * 31) / 32, 14) * 0.4 + _grain(x / 9, y, 15) * 0.4 + _grain(x, y, 16) * 0.2
			var seam := y % 12 == 0 or posmod(x + row * 31, 48) == 0
			h[y * S + x] = 0.0 if seam else 0.7 + v * 0.3
			img.set_pixel(x, y, Color("372a2c") if seam else ramp[clampi(int(v * 4.4 - 0.2), 0, 3)])
	_save(img, "plank")
	_normal(h, 0.9, "plank")


## ลังหนึ่งหน้า 24 x 24
func _crate() -> void:
	var img := Image.create(24, 24, false, Image.FORMAT_RGB8)
	for y in 24:
		for x in 24:
			var e := mini(mini(x, y), mini(23 - x, 23 - y))
			var c := Color("34566a").darkened(_grain(x / 2, y / 2, 17) * 0.2)
			if e == 0:
				c = Color("1b2530")
			elif e < 3:
				c = Color("5d8a98").darkened(_grain(x, y, 18) * 0.2)
			elif e == 3:
				c = Color("20323f")
			if x > 6 and x < 17 and y > 8 and y < 15:
				c = Color("e06a24") if x % 3 != 1 or y == 9 or y == 14 else Color("4a2018")
			img.set_pixel(x, y, c)
	_save(img, "crate")


## กลุ่มใบไม้ 16 x 16 สี่แบบ (ขาวเทา ย้อมสีทีหลัง)
func _leaf() -> void:
	_r.seed = 9
	var img := Image.create(64, 16, false, Image.FORMAT_RGBA8)
	for f in 4:
		for i in 11:
			var c := Vector2(_r.randf_range(3, 12), _r.randf_range(3, 12))
			var t := _r.randf_range(0.55, 1.0)
			var d := Vector2.from_angle(_r.randf() * TAU)
			for k in range(-2, 3):
				var p := (c + d * k).round()
				for q: Vector2 in [Vector2.ZERO, Vector2(1, 0) if absf(d.y) > absf(d.x) else Vector2(0, 1)]:
					var a := p + q
					if Rect2(0, 0, 16, 16).has_point(a) and not (absi(k) == 2 and q != Vector2.ZERO):
						var g := t * (1.0 if q == Vector2.ZERO else 0.8)
						img.set_pixel(f * 16 + int(a.x), int(a.y), Color(g, g, g))
	_save(img, "leaf")


## กอหญ้า 16 x 16 หกแบบ: สี่แบบแรกย้อมสีได้ แบบที่ 5-6 มีดอกฟ้าขาว
func _tuft() -> void:
	_r.seed = 21
	var img := Image.create(96, 16, false, Image.FORMAT_RGBA8)
	for f in 6:
		for i in 9:
			var x := 1.5 + i * 1.6 + _r.randf_range(-0.6, 0.6)
			var tall := _r.randi_range(6, 14) - int(absf(i - 4.0))
			var lean := (i - 4.0) * 0.09 + _r.randf_range(-0.1, 0.1)
			for y in tall:
				var g := 0.42 + 0.58 * y / 13.0
				var px := clampi(int(x + lean * y), 0, 15)
				img.set_pixel(f * 16 + px, 15 - y, Color(g, g, g))
				if y > 3 and _r.randf() < 0.38: # ใบแตกข้าง
					img.set_pixel(f * 16 + clampi(px + (1 if _r.randf() < 0.5 else -1), 0, 15), 15 - y, Color(g * 1.05, g * 1.05, g * 1.05).clamp())
			if f > 3 and i % 3 == 1: # ดอก: อัลฟา 0.8 = สีของตัวเอง
				var c := Vector2i(clampi(int(x + lean * tall), 1, 14), clampi(15 - tall, 1, 14))
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					img.set_pixel(f * 16 + c.x + q.x, c.y + q.y, Color(0.55, 0.85, 0.9, 0.8) if q != Vector2i.ZERO else Color(0.95, 1.0, 0.98, 0.8))
	_save(img, "tuft")
