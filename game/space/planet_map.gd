class_name PlanetMap
extends RefCounted
## ผังของดาว 1 ดวง (logic ล้วน ไม่มีภาพ): ตรงไหนเดินได้ ของตั้งตรงไหน จุดของเคสอยู่ไหน และหาทางเดิน
##   var m := PlanetMap.new();  m.build("ashara")   -> ผังเดิมทุกครั้ง (สุ่มจาก "seed" ของดาว)
## พิกัด Vector2 = (x, z) เมตร กลางแผนที่ = (0, 0)

const EDGE := 22 # ขอบนอกที่คำนวณเผื่อไว้ให้ภาพ (เมตร)
const BODY := 0.24
const BUCKET := 4.0
const SPOTS := 5 # จุดเป้าหมายต่อพื้นที่

var id := ""
var half := Vector2.ZERO
var size := Vector2i.ZERO # ขนาดตาราง (ช่องละ 1 เมตร รวม EDGE)
var origin := Vector2.ZERO # พิกัดของช่อง (0, 0)
var field := PackedFloat32Array() # ระยะถึงขอบทางเดิน: < 0 = เดินได้
var zone := PackedByteArray() # พื้นที่ที่ใกล้สุดของแต่ละช่อง (ลำดับใน areas) · LINK = สะพาน/ทางเชื่อม
var props: Array[Dictionary] = [] # {"kind", "at", "grow", "flip", "area", "walk" (อยู่ในที่เดินได้)}
var spots := {} # พื้นที่ -> {"giver": Vector2, "s0".., "c0".., "den"}
var ship := Vector2.ZERO # ยานจอด
var start := Vector2.ZERO # ผู้เล่นยืนตอนลงจากยาน

const LINK := 200

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _bumps := {} # Vector2i -> [[Vector2, รัศมี], ...]
var _grid := AStarGrid2D.new()
var _data: Dictionary


func build(planet: String) -> void:
	id = planet
	_data = PlanetData.PLANETS[planet]
	half = _data.half
	_rng.seed = hash(planet) + int(_data.seed)
	_noise.seed = int(_data.seed)
	_noise.frequency = 0.055
	_noise.fractal_octaves = 2
	size = Vector2i(half * 2.0) + Vector2i(EDGE, EDGE) * 2 + Vector2i.ONE
	origin = -half - Vector2(EDGE, EDGE)
	_build_field()
	_build_spots()
	_build_props()
	_build_grid()


# ================================================================ พื้นที่เดินได้
func _build_field() -> void:
	field.resize(size.x * size.y)
	zone.resize(size.x * size.y)
	var at := PackedVector2Array()
	var rad := PackedFloat32Array()
	var pos := {}
	for a: String in _data.areas:
		pos[a] = _data.areas[a].at
		at.append(_data.areas[a].at)
		rad.append(_data.areas[a].r)
	var from := PackedVector2Array()
	var to := PackedVector2Array()
	for l: Array in _data.links:
		from.append(pos[l[0]])
		to.append(pos[l[1]])
	var neck: float = _data.neck
	var i := 0
	for y in size.y:
		for x in size.x:
			var p := origin + Vector2(x, y)
			var n := _noise.get_noise_2d(p.x, p.y)
			var q := p + Vector2(n, _noise.get_noise_2d(p.y + 300.0, p.x)) * 5.0 # ขอบและทางคดเคี้ยว
			var best := 1e9
			var own := 0
			for k in at.size():
				var d := q.distance_to(at[k]) - rad[k]
				if d < best:
					best = d
					own = k
			var road := 1e9
			for k in from.size():
				road = minf(road, q.distance_to(Geometry2D.get_closest_point_to_segment(q, from[k], to[k])) - neck)
			zone[i] = LINK if road < best and best > 0.0 and road < 1.5 else own
			field[i] = minf(best, road)
			i += 1


func _cell(p: Vector2) -> Vector2i:
	return Vector2i((p - origin).round()).clamp(Vector2i.ZERO, size - Vector2i.ONE)


## ระยะถึงขอบทางเดินที่จุดนี้ (< 0 = เดินได้) ไล่ระหว่างช่อง
func dist(p: Vector2) -> float:
	var g := (p - origin).clamp(Vector2.ZERO, Vector2(size) - Vector2(1.001, 1.001))
	var c := Vector2i(g)
	var f := g - Vector2(c)
	var i := c.y * size.x + c.x
	return lerpf(lerpf(field[i], field[i + 1], f.x), lerpf(field[i + size.x], field[i + size.x + 1], f.x), f.y)


## พื้นที่ของจุดนี้ ("" = อยู่บนทางเชื่อม)
func area_at(p: Vector2) -> String:
	var c := _cell(p)
	var z := zone[c.y * size.x + c.x]
	return "" if z == LINK else _data.areas.keys()[z]


func solid(p: Vector2) -> bool:
	return dist(p) > -0.35 or _hits(p, BODY)


func _hits(p: Vector2, r: float) -> bool:
	for b: Array in _bumps.get(Vector2i((p / BUCKET).floor()), []):
		if p.distance_to(b[0]) < float(b[1]) + r:
			return true
	return false


func _bump(at: Vector2, r: float) -> void:
	var lo := Vector2i(((at - Vector2.ONE * (r + 1.0)) / BUCKET).floor())
	var hi := Vector2i(((at + Vector2.ONE * (r + 1.0)) / BUCKET).floor())
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			_bumps.get_or_add(Vector2i(x, y), []).append([at, r])


# ================================================================ จุดสำคัญ
func _build_spots() -> void:
	var home: Dictionary = _data.areas[_data.home]
	ship = home.at + Vector2(-2.5, 3.0)
	start = ship + Vector2(0.4, 2.6)
	_bump(ship, 1.9)
	for a: String in _data.areas:
		var d: Dictionary = _data.areas[a]
		var out := {}
		for q: Array in d.get("pools", []):
			_bump(d.at + q[0], q[1])
		for q: Array in d.get("big", []):
			if float(q[2]) > 0.0:
				_bump(d.at + q[1], q[2])
				if q[0] == "den": # ที่ยืนของจ่าฝูง: หน้ารัง
					out["den"] = d.at + q[1] + Vector2(0, float(q[2]) + 1.4)
		if d.case.kind == "boss" and not out.has("den"):
			out["den"] = d.at + Vector2(0, -5.0)
		var used: Array[Vector2] = [start, ship]
		if out.has("den"):
			used.append(out.den)
		out["giver"] = _free(d.at, 0.0, 0.32, used, 4.0)
		used.append(out.giver)
		var turn := _rng.randf() * TAU
		for i in SPOTS: # กระจายรอบพื้นที่ คนละมุมกัน
			out["s%d" % i] = _free(d.at, 0.55, 0.86, used, 5.0, turn + i * TAU / SPOTS, float(d.r))
			used.append(out["s%d" % i])
		for i in PlanetData.CACHES:
			out["c%d" % i] = _free(d.at, 0.45, 0.95, used, 3.6, turn + (i + 0.5) * TAU / PlanetData.CACHES, float(d.r))
			used.append(out["c%d" % i])
		spots[a] = out


## จุดว่างในพื้นที่ ห่างจุดอื่น apart เมตร (angle < 0 = ทิศไหนก็ได้)
func _free(at: Vector2, near: float, far: float, used: Array[Vector2], apart: float, angle := -1.0, r := 15.0) -> Vector2:
	for i in 400:
		var loose := i / 400.0
		var a := _rng.randf() * TAU if angle < 0.0 else angle + _rng.randf_range(-0.4, 0.4) * (1.0 + loose * 4.0)
		var p := at + Vector2.from_angle(a) * r * _rng.randf_range(near, far)
		if dist(p) < -1.6 and not _hits(p, 1.3) and used.all(func(u: Vector2) -> bool: return u.distance_to(p) > apart * (1.0 - loose * 0.6)):
			return p
	return at


# ================================================================ ของที่ตั้งอยู่
func _build_props() -> void:
	var keep: Array[Vector2] = [start]
	for a: String in spots:
		keep.append_array(spots[a].values())
	for a: String in _data.areas:
		var d: Dictionary = _data.areas[a]
		for q: Array in d.get("big", []):
			_add(q[0], d.at + q[1], q[3], a, 1.0)
		for q: Array in d.scenery:
			var r: float = q[2]
			for i in int(q[1]):
				for tries in 14:
					var p: Vector2 = d.at + Vector2.from_angle(_rng.randf() * TAU) * float(d.r) * sqrt(_rng.randf()) * 1.12
					var grow := _rng.randf_range(q[3], q[4])
					var wide := r * grow
					if r == 0.0:
						if dist(p) > -0.2 or _hits(p, 0.1):
							continue
					elif dist(p) > -0.6 or area_at(p) != a or _hits(p, wide + 0.75) or _on_road(p, wide) or keep.any(func(u: Vector2) -> bool: return u.distance_to(p) < wide + 1.5):
						continue
					elif keep.any(func(u: Vector2) -> bool: return absf(u.x - p.x) < wide + 0.6 and p.y > u.y and p.y < u.y + 2.6): # ไม่ตั้งบังจุดสำคัญจากกล้อง
						continue
					_add(q[0], p, grow, a, 1.0 if _rng.randf() < 0.5 else -1.0)
					if r > 0.0:
						_bump(p, wide)
					break
			if r > 0.0 and not _data.get("sky", false): # ของชนิดเดียวกันบนหน้าผารอบ ๆ (เดินไปไม่ถึง)
				for i in int(q[1]) * 2:
					var p: Vector2 = d.at + Vector2.from_angle(_rng.randf() * TAU) * float(d.r) * _rng.randf_range(1.0, 1.75)
					if dist(p) > 2.2 and dist(p + Vector2(0, -7)) > 1.0: # ฝั่งใต้ของทางเดินปล่อยโล่ง ไม่บังผู้เล่น
						_add(q[0], p, _rng.randf_range(q[3], q[4]) * 1.1, a, 1.0 if _rng.randf() < 0.5 else -1.0, false)


func _add(kind: String, at: Vector2, grow: float, area: String, flip: float, walk := true) -> void:
	props.append({"kind": kind, "at": at, "grow": grow, "flip": flip, "area": area, "walk": walk})


## ทางโล่งจากกลางพื้นที่ออกไปหาทางเชื่อม ไม่ให้ของตั้งขวาง
func _on_road(p: Vector2, r: float) -> bool:
	for l: Array in _data.links:
		var a: Vector2 = _data.areas[l[0]].at
		var b: Vector2 = _data.areas[l[1]].at
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < r + 1.7:
			return true
	return false


# ================================================================ หาทางเดิน
func _build_grid() -> void:
	_grid.region = Rect2i(Vector2i.ZERO, size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for y in size.y:
		for x in size.x:
			var p := origin + Vector2(x, y)
			if field[y * size.x + x] > -0.7 or _hits(p, BODY + 0.12):
				_grid.set_point_solid(Vector2i(x, y))


func _open_cell(p: Vector2) -> Vector2i:
	var c := _cell(p)
	if not _grid.is_point_solid(c) and _clear(p, origin + Vector2(c)):
		return c
	var best := Vector2i(-1, -1)
	for r in range(1, 5):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var q := c + Vector2i(x, y)
				if _grid.is_in_boundsv(q) and not _grid.is_point_solid(q) and _clear(p, origin + Vector2(q)) and (best.x < 0 or (q - c).length_squared() < (best - c).length_squared()):
					best = q
		if best.x >= 0:
			return best
	return c


## จุดเลี้ยวจาก a ไป b (ว่าง = ไปไม่ได้) จุดสุดท้าย = b
func path(a: Vector2, b: Vector2) -> Array[Vector2]:
	var ids := _grid.get_id_path(_open_cell(a), _open_cell(b))
	var out: Array[Vector2] = []
	if ids.is_empty():
		return out
	var last := a
	var i := 0
	while i < ids.size(): # ตัดมุม: ข้ามไปจุดไกลสุดที่เดินตรงถึง
		var k := mini(i + 14, ids.size() - 1)
		while k > i and not _clear(last, origin + Vector2(ids[k])):
			k -= 1
		last = origin + Vector2(ids[k])
		out.append(last)
		i = k + 1
	if not solid(b):
		out.append(b)
	return out


func _clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.2)
	for i in range(1, n + 1):
		if solid(a.lerp(b, i / float(n))):
			return false
	return true
