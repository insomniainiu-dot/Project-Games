class_name StageScatter
extends StageProps
## วางของตามกฎของด่านแถว: จับกลุ่ม ไม่ทับทางเดิน และไม่บังช่องที่อยู่ด้านหลัง (PlanetLand.limit) · ใช้ทั้งในด่าน (stage_area.gd) และข้างถนน (stage_road.gd)

## ชื่อของ -> [สูง, รัศมี] ที่ขนาด 1
const SIZE := {
	"crate": [0.9, 0.6], "jar": [1.1, 0.45], "barrel": [0.9, 0.4], "boulder": [1.0, 0.75], "snowrock": [1.1, 0.75], "banner": [2.3, 0.5], "bone": [0.3, 0.6],
	"brazier": [1.4, 0.5], "crystal": [1.5, 0.6], "spire": [2.6, 0.8], "column": [2.9, 0.6], "column_low": [1.4, 0.9], "obelisk": [3.2, 0.6], "ember": [0.6, 0.8],
	"rib": [2.0, 0.6], "palm": [5.0, 0.5], "bulb": [1.5, 0.5], "tank": [1.8, 0.9], "mast": [3.1, 0.3], "heater": [1.7, 0.5], "icespike": [2.2, 0.6],
	"pipe": [0.9, 1.4], "ore": [1.0, 0.8], "vent": [1.3, 0.9], "cell": [1.4, 0.5], "coral": [1.7, 0.8], "shroom": [1.6, 0.6], "nest": [0.7, 0.9], "monolith": [2.7, 0.6], "tree": [6.0, 0.6], "bush": [0.9, 0.7],
}
const SLACK := 0.35 # ยอดของสูงเกินเส้นสายตาได้เท่านี้ (บังแค่ขอบ)

var _used: Array = [] # [จุด, รัศมี]
var _shut: Array = [] # [จุด, รัศมี] ของ คน ช่อง บันได สะพาน


func _fits(x: float, z: float, tall: float, r: float, room := 1.15) -> bool:
	var gx := middle.x + x
	var gz := middle.y + z
	if land.path_far(gx, gz) < room + r * 0.8:
		return false
	var h := height(x, z)
	if h < -0.6 or maxf(absf(height(x + r * 0.7, z) - h), absf(height(x, z + r * 0.7) - h)) > 0.35:
		return false
	var top := h + tall - SLACK
	if top > land.limit(gx, gz) or top > land.limit(gx - r, gz) or top > land.limit(gx + r, gz):
		return false
	var p := Vector2(x, z)
	for u: Array in _shut:
		if p.distance_to(u[0]) < float(u[1]) + r:
			return false
	for u: Array in _used:
		if p.distance_to(u[0]) < (float(u[1]) + r) * 0.85:
			return false
	return true


## วางของ list = [[ชื่อ, จำนวน, เล็กสุด, ใหญ่สุด]] · pick() -> จุดสุ่ม · near = จับกลุ่มกับของที่วางไปแล้วบ่อยแค่ไหน
func scatter(list: Array, pick: Callable, near := 0.55) -> void:
	for q: Array in list:
		var left: int = q[1]
		var last := Vector2.INF
		for go in 60 * int(q[1]):
			if left <= 0:
				break
			var s := rng.randf_range(q[2], q[3])
			var size: Array = SIZE[q[0]]
			var p: Vector2 = pick.call()
			if last != Vector2.INF and rng.randf() < near:
				p = last + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.0, 2.0)
			if not _fits(p.x, p.y, float(size[0]) * s, float(size[1]) * s):
				continue
			put(q[0], p, s)
			last = p
			left -= 1


## แหล่งแสง: กระจายให้ห่างกัน อยู่ใกล้ทางเดิน
func spread(list: Array, pick: Callable) -> void:
	var lit: Array[Vector2] = []
	for q: Array in list:
		for i in int(q[1]):
			var best := Vector2.INF
			var most := -1e9
			var big := 1.0
			var size: Array = SIZE[q[0]]
			for go in 40:
				var s := rng.randf_range(q[2], q[3])
				var p: Vector2 = pick.call()
				if not _fits(p.x, p.y, float(size[0]) * s, float(size[1]) * s):
					continue
				var far := 9.0
				for o in lit:
					far = minf(far, p.distance_to(o))
				far -= land.path_far(middle.x + p.x, middle.y + p.y) * 0.8
				if far > most:
					most = far
					best = p
					big = s
			if best != Vector2.INF:
				lit.append(best)
				put(q[0], best, big)


func put(what: String, p: Vector2, s: float) -> void:
	_used.append([p, float(SIZE[what][1]) * s])
	match what:
		"crate":
			crate(p.x, p.y, s, rng.randf_range(-0.4, 0.4))
			if rng.randf() < 0.4:
				crate(p.x + s * 0.85, p.y + 0.25, s * 0.65, rng.randf_range(-0.6, 0.6))
		"barrel":
			barrel(p.x, p.y, look.bridge[0] in ["deck", "hull"])
		"tree":
			tree(p.x, p.y, 6.0 * s, 2.6 * s, leaf_tint())
		"bush":
			bush(p.x, p.y, 0.8 * s, leaf_tint())
		_:
			call(what, p.x, p.y, s)


func leaf_tint() -> Color:
	return Color(0.46, 0.58, 0.66) if look.leaf.is_empty() else look.leaf[rng.randi_range(0, look.leaf.size() - 1)]


## กอหญ้าในกรอบ (หลบทางเดิน ร่อง และหน้าผา ขึ้นหนาแถวขอบผา)
func turf(area: Rect2, count: int) -> void:
	var list: Array = []
	var d: Array = look.grass
	for i in count * 9:
		if list.size() >= count:
			break
		var x := rng.randf_range(area.position.x, area.end.x)
		var z := rng.randf_range(area.position.y, area.end.y)
		if fbm(x * 0.7 + 3.0, z * 0.7) + 0.3 < rng.randf_range(0.38, 0.78) or land.path_far(middle.x + x, middle.y + z) < 1.25:
			continue
		var h := height(x, z)
		if h < -0.6 or absf(height(x + 0.12, z) - h) + absf(height(x, z + 0.12) - h) > 0.22:
			continue
		var edge := maxf(absf(height(x + 0.6, z) - h), absf(height(x, z + 0.6) - h))
		if fbm(x * 0.7 + 3.0, z * 0.7) + (0.3 if edge > 0.4 else 0.0) < rng.randf_range(0.38, 0.78):
			continue
		var p := Vector2(x, z)
		if _shut.any(func(u: Array) -> bool: return p.distance_to(u[0]) < float(u[1]) * 0.8):
			continue
		var tint: Color = (d[1] as Color).lerp(d[2], clampf(fbm(x * 0.5, z * 0.5 + 8.0) * 1.5 - 0.25, 0.0, 1.0)) * rng.randf_range(0.8, 1.2)
		list.append([Vector3(x, h - 0.03, z), rng.randf_range(0.4, 0.72), rng.randi_range(4, 5) if rng.randf() < float(d[3]) else rng.randi_range(0, 3), tint])
	if not list.is_empty():
		grass(list)
