class_name StageSkimmer
extends StageKit
## ด่าน Fallen Skimmer (Old Brume) แบบ HD-2D ตามภาพต้นแบบของ skill octopath-stage-look
## ถนนหน้า 0 · แม่น้ำ · ชั้นหลัง +1 กับซากยาน · เนินซ้าย/ขวา +1.4/+1.5 · ผาไกล · สะพาน 3 แห่ง บันได 2 แห่ง
## ช่องเดินมาจาก PlanetBoard ("brume.skimmer") วาดโดย stage_tiles.gd

## สะพานแผ่นเหล็ก: x กลาง, z ต้น -> z ปลาย, ความสูงสองฝั่ง, ความโค้ง
const BRIDGES := [[-1.8, -1.9, -6.1, 0.08, 1.0, 0.55], [10.0, -2.0, -6.2, 1.5, 1.0, 0.25], [-10.4, -1.9, -6.2, 1.4, 1.0, 0.25]]
const STAIRS := [[9.5, 2.3, 1.5], [-8.45, 1.9, 1.4]] # x กลาง, กว้าง, สูง (หันหากล้อง ปลายบนที่ z = 0.95)
const WATER_Y := -0.7
const EDGE := 23.2 # นอกระยะนี้พื้นตกลงเมฆ ยกเว้นทางออก

var _roads: Array = [] # เส้นเดินทั้งหมด [a, b]
var _lanes: Array = [] # ทางออก [a, b] ความสูงไล่ลงไป 0


## เรียกก่อนวางช่อง: ความสูงพื้นขึ้นกับเส้นทาง
func survey(track: PlanetTrack) -> void:
	setup("brume.skimmer")
	var b: Dictionary = PlanetBoard.BOARDS[place]
	for i: int in b.tiles:
		for n: int in track.cells[i].links:
			if n < i and b.tiles.has(n):
				continue
			var line := track.path(i, n)
			for k in line.size() - 1:
				var seg := [PlanetBoard.to_board(place, line[k]), PlanetBoard.to_board(place, line[k + 1])]
				_roads.append(seg)
				if not b.tiles.has(n):
					_lanes.append(seg)
	for p: Array in [[153, 154], [154, 155], [142, 143], [143, 144]]:
		_lanes.append([b.tiles[p[0]], b.tiles[p[1]]])


func build() -> void:
	terrain(-27.0, 27.0, -26.0, 8.4, 0.2, _path, Color(1.0, 0.93, 0.9))
	water(Rect2(-23, -7.4, 46, 6.6), WATER_Y)
	cloud_shadow(Rect2(-29, -24, 58, 34), _lit)
	_build_stairs()
	_build_bridges()
	_build_wreck()
	_build_things()
	_build_grass()
	finish()


# ================================================================ รูปทรงพื้น
func _river(x: float) -> float:
	return -4.0 + 0.45 * sin(x * 0.33 + 0.9) - x * 0.03


static func _near(list: Array, p: Vector2) -> float:
	var best := 99.0
	for s: Array in list:
		best = minf(best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])))
	return sqrt(best)


func height(x: float, z: float) -> float:
	var n := (fbm(x * 0.42 + 20.0, z * 0.42) - 0.5) * 2.0
	var m := (fbm(x * 0.8, z * 0.8 + 40.0) - 0.5) * 1.1
	var h := (fbm(x * 0.5 + 9.0, z * 0.5) - 0.5) * 0.12
	h += 1.5 * ss(-0.2, 0.25, x - 7.7 - n * 0.4) * ss(-0.2, 0.25, 1.35 - z + m * 0.15) # เนินขวา
	h += 1.4 * ss(-0.2, 0.25, -x - 7.1 - n * 0.3) * ss(-0.2, 0.25, 1.25 - z + m * 0.15) # เนินซ้าย
	h += 1.2 * ss(-0.25, 0.3, -x - 13.6 + n) * ss(-0.2, 0.25, -0.6 - z)
	h = lerpf(h, 1.0 + (h if absf(x) > 13.0 else 0.0) * 0.6, ss(-0.2, 0.25, -z - 5.55 + n * 0.15)) # ชั้นหลัง
	h += 2.2 * ss(-0.25, 0.3, -z - 13.4 + n * 0.8) + 1.9 * ss(-0.25, 0.3, -z - 16.6 - m) + 4.0 * ss(-0.3, 0.4, -z - 20.5 + n)
	h = lerpf(h, -2.7, ss(-0.25, 0.3, z - 5.7 - n * 0.45 - absf(x) * 0.03)) # ผาหน้าจอ
	h = lerpf(h, -1.7, ss(-0.28, 0.32, 1.45 + n * 0.18 - absf(z - _river(x))))
	for s: Array in STAIRS: # ไม่ให้หินแทงทะลุขั้นบันได
		if absf(x - float(s[0])) < float(s[1]) * 0.5 + 0.1 and z > 0.8 and z < 3.0:
			h = minf(h, float(s[2]) * clampf((2.65 - z) / 1.6, 0.0, 1.0) - 0.3 * ss(2.9, 2.5, z))
	var out := ss(0.0, 1.6, absf(x) - EDGE + m)
	h = lerpf(h, -14.0, maxf(out, ss(0.0, 1.0, z - 7.4)))
	if absf(x) > 11.0:
		var d := _near(_lanes, Vector2(x, z))
		var wide := 1.0 if x > 0.0 else 0.0 # ทางหลังขวากว้างกว่า ไม่ให้หินบังตัวละคร
		if d < 2.4 + wide and z < 5.4: # ทางออก: ไล่ระดับลงไปหาพื้นดาวเดิม
			var y := 1.0 - ss(11.6, 13.8, x) if x > 0.0 else 0.0
			h = lerpf(y + 0.03, h, ss(1.3 + wide, 2.3 + wide, d))
	return h


func floor_y(x: float, z: float) -> float:
	for b: Array in BRIDGES:
		if absf(x - float(b[0])) < 1.0 and z < b[1] and z > b[2]:
			return _bridge_y(b, z) + 0.03
	var y := height(x, z)
	for s: Array in STAIRS:
		if absf(x - float(s[0])) < float(s[1]) * 0.5 and z > 0.7 and z < 2.7:
			y = maxf(y, float(s[2]) * clampf((2.65 - z) / 1.6, 0.0, 1.0))
	return y


func _bridge_y(b: Array, z: float) -> float:
	var k := clampf((float(b[1]) - z) / (float(b[1]) - float(b[2])), 0.0, 1.0)
	return lerpf(b[3], b[4], k) + float(b[5]) * sin(k * PI)


func _path(x: float, z: float) -> float:
	return 1.0 - ss(0.85, 1.3, _near(_roads, Vector2(x, z)) + (fbm(x * 1.3, z * 1.3) - 0.5) * 1.1)


## แดดลงที่ถนน ทางขึ้นลง และซากยาน ที่เหลืออยู่ในเงา
func _lit(x: float, z: float) -> float:
	var g := func(cx: float, cz: float, wx: float, wz: float) -> float: return exp(-(x - cx) * (x - cx) / wx - (z - cz) * (z - cz) / wz)
	var v := fbm(x * 0.28 + 2.2, z * 0.32 + 7.1) * 0.9 + (fbm(x * 1.5, z * 1.5) - 0.5) * 0.16
	v += 0.34 * g.call(-1.0, 2.4, 60.0, 5.0) + 0.42 * g.call(1.4, -8.8, 30.0, 9.0) + 0.36 * g.call(10.0, 1.4, 6.0, 6.0) + 0.3 * g.call(-3.6, 2.6, 5.0, 4.0) + 0.22 * g.call(-9.5, 1.5, 8.0, 5.0) + 0.2 * g.call(-1.8, -3.5, 3.0, 9.0)
	return v - (0.2 if z > 5.6 else 0.0) - 0.12


# ================================================================ บันได สะพาน
func _build_stairs() -> void:
	for s: Array in STAIRS:
		var steps := 6
		var rise := float(s[2]) / steps
		for i in steps:
			box("plank", Vector3(s[0], rise * (i + 1) - 0.27, 2.5 - i * 0.3), Vector3(s[1], 0.54, 0.42), 0, Color(1.15, 1.05, 1.0))
		for e: float in [-1.0, 1.0]:
			for i in 4:
				box("rock", Vector3(float(s[0]) + e * (float(s[1]) * 0.5 + 0.15), 0.1 + i * rise * 1.5, 2.45 - i * 0.46), Vector3(0.34, 0.74, 0.54), rng.randf_range(-0.08, 0.08), Color.WHITE)


func _build_bridges() -> void:
	var t := Color(0.72, 0.52, 0.43)
	for b: Array in BRIDGES:
		var n := 14
		var rows: Array = [[], [], [], []]
		for i in n:
			var z := lerpf(b[1], b[2], i / float(n - 1))
			var y := _bridge_y(b, z)
			for e in 2:
				var x := float(b[0]) + (0.95 if e else -0.95)
				rows[e].append(Vector3(x, y, z))
				rows[e + 2].append(Vector3(x, y + 0.5, z))
		for i in n - 1:
			quad("hull", rows[0][i], rows[1][i], rows[1][i + 1], rows[0][i + 1], t)
			if i % 3 == 1:
				for e in 2:
					tube("hull", [rows[e][i], rows[e + 2][i]], [0.07, 0.06], 6, Color.WHITE)
		for e in 2:
			tube("hull", rows[e], _same(n, 0.12), 6, t * 0.8)
			tube("hull", rows[e + 2], _same(n, 0.055), 6, t * 1.2)


static func _same(n: int, v: float) -> Array:
	var a: Array = []
	a.resize(n)
	a.fill(v)
	return a


# ================================================================ ซากยาน Marigold (ของชิ้นใหญ่ด้านหลัง)
func _build_wreck() -> void:
	var cream := Color(0.8, 0.68, 0.58)
	var rust := Color(0.95, 0.46, 0.27)
	var dark := Color(0.36, 0.32, 0.36)
	var a := Vector3(-7.2, 2.0, -15.2)
	var b := Vector3(1.6, 3.2, -10.0)
	var ax := (b - a).normalized()
	var c: Array = []
	var r: Array = []
	for i in 16:
		var k := i / 15.0
		c.append(a.lerp(b, k))
		r.append(1.3 + 1.0 * sin(pow(k, 0.8) * 1.9))
	tube("hull", c, r, 28, cream)
	var s1 := ax.cross(Vector3.UP).normalized()
	var s2 := s1.cross(ax)
	var hoop := func(o: Vector3, ra: float, thick: float, tint: Color) -> void:
		var pts: Array = []
		for i in 33:
			var t := i * TAU / 32.0
			pts.append(o + s1 * cos(t) * ra + s2 * sin(t) * ra)
		tube("hull", pts, _same(33, thick), 6, tint)
	for i: int in [5, 9]:
		hoop.call(c[i], float(r[i]) + 0.03, 0.13, dark)
	tube("hull", [c[11], c[12]], [float(r[11]) + 0.05, float(r[12]) + 0.05], 28, rust)
	var rm: float = r[15]
	hoop.call(b + ax * 0.1, rm + 0.06, 0.3, rust * 0.85)
	for i in 3:
		hoop.call(b - ax * (0.3 + i * 0.4), rm * (0.92 - i * 0.04), 0.12, dark)
	var back := b - ax * 1.5 # ในเครื่องยนต์ยังร้อน
	for i in 28:
		var t0 := i * TAU / 28.0
		var t1 := (i + 1) * TAU / 28.0
		tri("white", back, back + (s1 * cos(t0) + s2 * sin(t0)) * rm, back + (s1 * cos(t1) + s2 * sin(t1)) * rm, ax, ax, ax, Color(1.0, 0.4, 0.12), 1.3)
	var hub := b - ax * 0.45
	for i in 11:
		if i == 3:
			continue
		var t := i * TAU / 11.0
		var d := s1 * cos(t) + s2 * sin(t)
		var e := s1 * -sin(t) + s2 * cos(t)
		quad("hull", hub + d * 0.4 - e * 0.12, hub + d * rm * 0.93 - e * 0.36, hub + d * rm * 0.93 + e * 0.36 - ax * 0.4, hub + d * 0.4 + e * 0.12 - ax * 0.15, dark)
	tube("hull", [hub - ax * 0.4, hub, hub + ax * 0.35, hub + ax * 0.6], [0.5, 0.52, 0.36, 0.02], 10, rust)
	lamp(b + ax * 0.9, Color(1.0, 0.5, 0.2), 1.1, 3.6)
	var side := (s1 * (1.0 if s1.z > 0.0 else -1.0) * 0.92 + s2 * 0.4).normalized()
	for i in 5: # หน้าต่าง
		var o: Vector3 = (c[6 + i / 2] as Vector3) + ax * ((i % 2) * 0.33) + side * (float(r[7]) + 0.08)
		var up := (s2 - side * s2.dot(side)).normalized()
		quad("white", o - ax * 0.12 - up * 0.14, o + ax * 0.12 - up * 0.14, o + ax * 0.12 + up * 0.14, o - ax * 0.12 + up * 0.14, Color(0.3, 0.9, 1.0), 0.2 if i == 2 else 0.9)
	var fin: Vector3 = (c[7] as Vector3) + s2 * (float(r[7]) - 0.1)
	_slab(fin, fin + ax * 2.4, fin + ax * 0.7 + Vector3(-0.5, 1.9, 0), fin - ax * 0.2 + Vector3(-0.6, 1.7, 0), rust)
	var wing := Vector3(-5.6, 1.05, -9.9)
	_slab(wing, wing + Vector3(2.9, 0.1, 0.6), wing + Vector3(2.4, 1.3, -0.7), wing + Vector3(0.4, 1.6, -1.0), cream)
	for q: Array in [[4.6, -11.4, 1.9, 0.6], [5.6, -11.9, 2.5, 0.5], [7.0, -12.2, 2.1, 0.4]]: # โครงซี่ที่หลุดออกมา
		var o := Vector3(q[0], height(q[0], q[1]) - 0.3, q[1])
		var pts: Array = []
		var rad: Array = []
		for i in 12:
			var t := i / 11.0 * 1.9
			pts.append(o + Vector3(float(q[3]) * (1.0 - cos(t)) * float(q[2]), sin(t) * float(q[2]), 0))
			rad.append(0.15 * (1.0 - i * 0.06))
		tube("hull", pts, rad, 6, dark * 1.6)


## แผ่นเหล็กมีความหนา
func _slab(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	var n := (b - a).cross(c - a).normalized() * 0.07
	quad("hull", a + n, b + n, c + n, d + n, tint)
	quad("hull", b - n, a - n, d - n, c - n, tint)
	for e: Array in [[a, b], [b, c], [c, d], [d, a]]:
		quad("hull", e[0] - n, e[1] - n, e[1] + n, e[0] + n, tint * 0.8)


# ================================================================ ของ พืช
func _build_things() -> void:
	var vi := Color(0.62, 0.2, 0.44)
	var pl := Color(0.3, 0.18, 0.46)
	var te := Color(0.12, 0.34, 0.38)
	for t: Array in [[-12.6, -1.4, 6.0, 2.5, vi], [20.0, -18.4, 5.6, 2.5, pl], [-20.0, -12.0, 6.0, 2.6, te], [21.0, -4.4, 5.0, 2.2, vi], [-19.5, -3.5, 5.5, 2.4, vi], [-15.6, -5.0, 6.0, 2.6, pl], [-13.4, -12.6, 6.0, 2.6, te], [10.6, -14.2, 6.2, 2.6, pl], [14.6, -17.2, 6.4, 2.8, te], [-9.0, -16.0, 6.0, 2.8, pl], [6.6, -17.2, 6.0, 2.8, te], [-16.5, -14.5, 6.0, 2.8, pl], [1.0, -18.5, 6.0, 2.8, pl]]:
		tree(t[0], t[1], t[2], t[3], t[4])
	for c: Array in [[-6.2, 0.4, 0.7], [-5.0, -1.1, 0.6], [3.9, -1.2, 0.6], [6.4, 0.7, 0.75], [6.9, -1.2, 0.6], [-5.3, -9.2, 0.7], [-7.8, -9.4, 0.8], [12.4, 1.9, 0.7], [-12.4, 5.1, 0.7], [5.0, 5.2, 0.5], [-4.6, 5.1, 0.5], [2.6, -9.0, 0.5], [-13.6, -8.8, 0.8], [14.4, 1.2, 0.9], [-14.6, 0.6, 0.8]]:
		bush(c[0], c[1], c[2], [vi, vi * 0.85, te, pl][rng.randi_range(0, 3)])
	crystal(4.4, 0.4, 1.0)
	crystal(-10.7, 0.5, 1.25)
	crystal(12.9, 0.3, 0.9)
	crystal(-6.4, -9.6, 1.1)
	crystal(-0.1, -1.3, 0.6, false)
	shroom(5.3, -1.3, 1.6, 0.75)
	shroom(6.1, -1.7, 1.0, 0.5)
	shroom(12.9, 5.2, 0.9, 0.5)
	lamp_post(-6.6, 1.9)
	lamp_post(7.3, 1.9)
	lamp_post(0.1, -8.4)
	crate(2.9, 1.2, 0.95, 0.25)
	crate(3.8, 1.5, 0.62, -0.3)
	crate(2.8, -9.0, 0.95, -0.35)
	barrel(3.7, -9.3)
	barrel(-11.4, 2.0)
	for f: Array in [[-10.9, 8.6, -0.6, 1.3, Color(0.2, 0.1, 0.26)], [-7.6, 9.4, -1.7, 1.0, Color(0.16, 0.08, 0.22)], [11.2, 8.8, -0.9, 1.3, Color(0.1, 0.17, 0.22)], [16.5, 8.4, -0.6, 1.2, Color(0.16, 0.08, 0.22)], [3.0, 9.6, -2.5, 0.9, Color(0.12, 0.08, 0.18)]]: # ชั้นหน้า: ใบไม้มืดเบลอที่ขอบล่าง
		lobe(Vector3(f[0], f[2], f[1]), f[3], float(f[3]) * 0.75, 90, f[4], 0.75)


func _build_grass() -> void:
	var list: Array = []
	for i in 36000:
		if list.size() >= 3500:
			break
		var x := rng.randf_range(-22.5, 22.5)
		var z := rng.randf_range(-16, 6.6)
		var h := height(x, z)
		if h < WATER_Y + 0.15 or _path(x, z) > 0.2 or STAIRS.any(func(s: Array) -> bool: return absf(x - float(s[0])) < 1.6 and z > 0.6 and z < 3.0):
			continue
		if absf(height(x + 0.12, z) - h) + absf(height(x, z + 0.12) - h) > 0.22:
			continue
		var edge := maxf(absf(height(x + 0.6, z) - h), absf(height(x, z + 0.6) - h))
		if fbm(x * 0.7 + 3.0, z * 0.7) + (0.3 if edge > 0.4 else 0.0) < rng.randf_range(0.38, 0.78):
			continue
		var tint := Color(0.42, 0.24, 0.5).lerp(Color(0.8, 0.38, 0.6), clampf(fbm(x * 0.5, z * 0.5 + 8.0) * 1.5 - 0.25, 0.0, 1.0)) * rng.randf_range(0.8, 1.2)
		list.append([Vector3(x, h - 0.03, z), rng.randf_range(0.4, 0.72), rng.randi_range(4, 5) if rng.randf() < 0.07 else rng.randi_range(0, 3), tint])
	grass(list)
