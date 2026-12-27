extends SceneTree
## วาดพื้นทรายและเนื้อหินของฉากทะเลทราย -> res://art/desert/sand.png, rock.png
##   Godot --headless --path . --script res://scripts/tools/gen_ground_art.gd
## ภาพเก็บเป็น "ขั้นความสว่าง" 0-1 ในช่องแดง (ฉากย้อมสีตามโทนเอง) ช่องเขียว = 1 ตรงที่เป็นกรวด · ต่อขอบได้สนิททุกด้าน

const N := 256
var rng := RandomNumberGenerator.new()
var img: Image


func _initialize() -> void:
	rng.seed = 31
	_sand()
	img.save_png(ProjectSettings.globalize_path("res://art/desert/sand.png"))
	_rock()
	img.save_png(ProjectSettings.globalize_path("res://art/desert/rock.png"))
	print("ground art done")
	quit()


## noise ที่ต่อขอบได้: cells = จำนวนช่องต่อภาพ
func _n(x: float, y: float, cx: int, cy: int, s: int) -> float:
	var p := Vector2(x / N * cx, y / N * cy)
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector2(3, 3) - 2.0 * f)
	var h := func(a: int, b: int) -> float: return float(hash(Vector3i(posmod(a, cx), posmod(b, cy), s)) % 10007) / 10007.0
	return lerpf(lerpf(h.call(int(i.x), int(i.y)), h.call(int(i.x) + 1, int(i.y)), f.x), lerpf(h.call(int(i.x), int(i.y) + 1), h.call(int(i.x) + 1, int(i.y) + 1), f.x), f.y)


func _put(x: int, y: int, t: float, stone := 0.0) -> void:
	img.set_pixel(posmod(x, N), posmod(y, N), Color(clampf(t, 0.0, 1.0), stone, 0))


func _get_t(x: int, y: int) -> float:
	return img.get_pixel(posmod(x, N), posmod(y, N)).r


func _sand() -> void:
	img = Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var v := _n(x, y, 9, 14, 1) * 0.6 + _n(x, y, 26, 40, 2) * 0.4
			_put(x, y, 0.44 + roundf((v - 0.5) * 5.0) * 0.07)
	# ริ้วทราย: ลากเป็นเส้นขาด ๆ สันสว่าง ใต้สันเป็นเงา
	for k in 22:
		for x in N:
			var y := (k + 0.5) * N / 22.0 + (_n(x, k * 11, 6, 22, 3) - 0.5) * 17.0 + (_n(x, k * 11, 19, 22, 4) - 0.5) * 4.0
			var ink := _n(x, k * 11, 10, 22, 5)
			if ink < 0.4:
				continue
			_put(x, int(y), 0.8 if ink > 0.62 else 0.66)
			_put(x, int(y) + 1, 0.3 if ink > 0.55 else 0.37)
			if ink > 0.68:
				_put(x, int(y) - 1, 0.62)
				_put(x, int(y) + 2, 0.36)
	for i in 420: # เม็ดทรายหยาบ
		_put(rng.randi() % N, rng.randi() % N, 0.72 if i % 3 else 0.24)
	for i in 74: # กรวด มีเส้นขอบ แสงบนซ้าย และเงาตกขวา
		var c := Vector2i(rng.randi() % N, rng.randi() % N)
		var r := Vector2(rng.randf_range(1.4, 4.2), rng.randf_range(1.1, 2.7))
		if i % 9 == 0:
			r *= 1.6
		for y in range(-int(r.y) - 2, int(r.y) + 3):
			for x in range(-int(r.x) - 2, int(r.x) + 5):
				var d := Vector2(x, y) / r
				if (Vector2(x - 2.0, y - 1.0) / r).length() < 1.1 and d.length() > 1.0:
					_put(c.x + x, c.y + y, 0.2)
				if d.length() <= 1.0:
					var l := -d.x * 0.6 - d.y * 0.9
					_put(c.x + x, c.y + y, 0.1 if d.length() > 0.8 and l < 0.1 else 0.86 if l > 0.55 else 0.6 if l > 0.0 else 0.38, 1.0)
	for i in 7: # รอยแยกแห้ง
		var p := Vector2(rng.randf() * N, rng.randf() * N)
		var a := rng.randf() * TAU
		for s in rng.randi_range(9, 24):
			a += rng.randf_range(-0.7, 0.7)
			p += Vector2(cos(a), sin(a) * 0.6) * 1.2
			_put(int(p.x), int(p.y), 0.12)
			_put(int(p.x), int(p.y) + 1, 0.7)


## เนื้อหิน: หน้าหินสกัดเป็นเหลี่ยมหย่อม ๆ มีรอยแตกและรอยบิ่น
func _rock() -> void:
	img = Image.create(N, N, false, Image.FORMAT_RGB8)
	var seeds: Array[Vector3] = []
	for i in 210:
		seeds.append(Vector3(rng.randf() * N, rng.randf() * N, rng.randf()))
	for y in N:
		for x in N:
			var best := 1e9
			var second := 1e9
			var tone := 0.0
			var wob := Vector2(_n(x, y, 30, 30, 7) - 0.5, _n(x, y, 30, 30, 8) - 0.5) * 9.0
			for s in seeds:
				var d := Vector2(absf(x + wob.x - s.x), absf(y + wob.y - s.y) * 1.25)
				d = Vector2(minf(d.x, N - d.x), minf(d.y, N * 1.25 - d.y))
				var l := d.length_squared()
				if l < best:
					second = best
					best = l
					tone = s.z
				elif l < second:
					second = l
			var t := 0.38 + tone * 0.26 + roundf((_n(x, y, 22, 22, 9) - 0.5) * 3.0) * 0.07
			_put(x, y, t)
	var src := img.duplicate() as Image
	for y in N: # สันระหว่างเหลี่ยม: ด้านบนสว่าง ด้านล่างเข้ม
		for x in N:
			var t := src.get_pixel(x, y).r
			var up := src.get_pixel(x, posmod(y - 1, N)).r
			if t - up > 0.09:
				_put(x, y, t + 0.2)
			elif up - t > 0.09:
				_put(x, y, t - 0.13)
	for i in 26:
		var p := Vector2(rng.randf() * N, rng.randf() * N)
		var a := rng.randf_range(0.2, 1.3) * (1.0 if i % 2 else -1.0)
		for s in rng.randi_range(6, 20):
			a += rng.randf_range(-0.6, 0.6)
			p += Vector2(cos(a), sin(a))
			_put(int(p.x), int(p.y), 0.08)
			_put(int(p.x) + 1, int(p.y) + 1, 0.76)
	for i in 160:
		var x := rng.randi() % N
		var y := rng.randi() % N
		_put(x, y, 0.85)
		_put(x + 1, y, 0.72)
		_put(x + 1, y + 1, 0.2)
