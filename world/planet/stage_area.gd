class_name StageArea
extends StageScatter
## ด่านแถวหนึ่งพื้นที่: รูปทรงพื้น บันได สะพาน ของชิ้นใหญ่ด้านหลัง ของตกแต่ง และแหล่งแสง ตาม StageLook.PLACES และผังช่องของ PlanetBoard
##   var a := StageArea.new();  a.open("brume.reef", ผัง, land);  ...  a.build(ของที่ยืนในด่าน)
## ถนนหน้า 0 · ร่อง · ชั้นหลัง +1 · เนินซ้าย/ขวา · ผาไกล · สะพาน 3 บันได 2 (โครงเดียวกันทุกด่าน)

const BACK := 1.0 # ความสูงชั้นหลัง
const HALF_STAIR := 1.0

## ด่านที่จัดของเอง: ต้นไม้ [x, z, สูง, กว้าง, สีที่] พุ่ม [x, z, รัศมี] ของ [ชื่อ, x, z, ขนาด]
const HAND := {
	"brume.skimmer": {
		"trees": [[-17.0, -1.8, 6.0, 2.5, 0], [20.0, -18.4, 5.6, 2.5, 3], [-20.0, -12.0, 6.0, 2.6, 2], [21.0, -4.4, 5.0, 2.2, 0], [-19.5, -3.5, 5.5, 2.4, 0], [-15.6, -5.0, 6.0, 2.6, 3], [-13.4, -12.6, 6.0, 2.6, 2], [10.6, -14.2, 6.2, 2.6, 3], [14.6, -17.2, 6.4, 2.8, 2], [-9.0, -16.0, 6.0, 2.8, 3], [6.6, -17.2, 6.0, 2.8, 2], [-16.5, -14.5, 6.0, 2.8, 3], [1.0, -18.5, 6.0, 2.8, 3]],
		"bushes": [[-6.2, 0.4, 0.7], [-5.0, -1.1, 0.6], [3.9, -1.2, 0.6], [6.4, 0.7, 0.75], [6.9, -1.2, 0.6], [-5.3, -9.2, 0.7], [-7.8, -9.4, 0.8], [12.4, 1.9, 0.7], [-12.4, 5.1, 0.7], [5.0, 5.2, 0.5], [-4.6, 5.1, 0.5], [2.6, -9.0, 0.5], [-13.6, -8.8, 0.8], [14.4, 1.2, 0.9], [-14.6, 0.6, 0.8]],
		"things": [["crystal", 4.4, 0.4, 1.0], ["crystal", -10.7, 0.5, 1.25], ["crystal", 12.9, 0.3, 0.9], ["crystal", -6.4, -9.6, 1.1], ["crystal", -6.7, 1.7, 0.9], ["crystal", 7.4, 1.8, 0.95], ["crystal", 0.2, -8.5, 0.75],
			["shroom", 5.3, -1.3, 1.6], ["shroom", 6.1, -1.7, 1.0], ["shroom", 12.9, 5.2, 0.9], ["crate", 2.9, 1.2, 0.95], ["crate", 2.8, -9.0, 0.95], ["barrel", 3.7, -9.3, 1.0], ["barrel", -11.4, 2.0, 1.0]],
		"gems": 13, # ผลึกในร่อง แทนแม่น้ำ
	},
	"ashara.glass": {"gems": 9}, "palewick.shards": {"gems": 8}, "palewick.drill": {"gems": 8, "kind": "ore"}, "brume.nests": {"gems": 9}, "brume.reef": {"gems": 9, "kind": "shroom"}, "brume.garden": {"gems": 9, "kind": "bulb"}, "brume.raft": {"gems": 6}, "ashara.canyon": {"gems": 5, "kind": "ember"},
}

const SPAN := {"skeleton": 9.0, "shards": 6.0, "icicles": 6.5, "lanterns": 7.5, "geyser": 5.5, "stones": 6.0, "gate": 5.0, "cave": 5.5, "fall": 5.5, "derrick": 6.0, "rods": 5.0} # ครึ่งกว้างของของชิ้นใหญ่

var board: Dictionary
var left_end := 0.0
var right_end := 0.0
var bridges: Array = [] # [x, z ต้น, z ปลาย, สูงสองฝั่ง, ความโค้ง]
var stairs: Array = [] # [x, กว้าง, สูง]
var big_x := 0.0
## ค่าจากผังที่ใช้ทุกจุดของพื้น (ตัวเลขล้วน คำนวณหลาย thread ได้เร็ว)
var _hill_l := 0.0
var _hill_r := 0.0
var _edge_l := 0.0
var _edge_r := 0.0
var _end_l := 0.0
var _end_r := 0.0
var _gap_y := 0.0
var _nook := 2.6
var _back := PackedVector3Array() # [z, สูงขึ้น, ความชัน]
var _step := PackedVector3Array() # บันได [x, ครึ่งกว้าง, สูง]
var _sun := PackedFloat32Array() # แดดเพิ่ม [x, z, กว้าง, ลึก, แรง] ต่อจุด


func open(id: String, layout: Dictionary, ground: PlanetLand) -> void:
	board = layout
	land = ground
	look = StageLook.PLACES[id]
	setup(id, layout.at)
	scale = Vector3.ONE # PlanetLand ย่อให้แล้ว
	position = Vector3(middle.x, 0, middle.y)
	_hill_l = look.hill[0]
	_hill_r = look.hill[1]
	_edge_l = layout.left.edge
	_edge_r = layout.right.edge
	_end_l = layout.left.bridge
	_end_r = layout.right.bridge
	_gap_y = look.gap.y
	_nook = 0.0 if id == "brume.skimmer" else 2.6
	for c: Array in look.back:
		_back.append(Vector3(c[0], c[1], c[2]))
	left_end = layout.left.bridge - 12.0
	right_end = layout.right.bridge + 12.0
	bridges = [[layout.mid, -1.9, -6.1, 0.08, BACK, 0.55], [layout.right.bridge, -2.0, -6.2, _hill_r, BACK, 0.25], [layout.left.bridge, -1.9, -6.2, _hill_l, BACK, 0.25]]
	stairs = [[layout.right.stair, 2.2, _hill_r], [layout.left.stair, 2.0, _hill_l]]
	for s: Array in stairs:
		_step.append(Vector3(s[0], float(s[1]) * 0.5, s[2]))


# ================================================================ รูปทรงพื้น
func _gap_z(x: float) -> float:
	return -4.0 + 0.45 * sin(x * 0.33 + 0.9) - clampf(x, -14.0, 14.0) * 0.03


## พื้นของด่าน (ไม่รวมบันไดและสะพาน)
func shape(x: float, z: float) -> float:
	var gx := middle.x + x
	var gz := middle.y + z
	var n := (fbm(gx * 0.42 + 20.0, gz * 0.42) - 0.5) * 2.0
	var m := (fbm(gx * 0.8, gz * 0.8 + 40.0) - 0.5) * 1.1
	var h := (fbm(gx * 0.5 + 9.0, gz * 0.5) - 0.5) * 0.12
	h += _hill_r * ss(-0.2, 0.25, x - _edge_r - n * 0.4) * ss(-0.2, 0.25, 1.35 - z + m * 0.15)
	h += _hill_l * ss(-0.2, 0.25, _edge_l - x - n * 0.3) * ss(-0.2, 0.25, 1.25 - z + m * 0.15)
	h += 1.2 * ss(-0.25, 0.3, _end_l - 3.4 - x + n) * ss(-0.2, 0.25, -0.6 - z)
	h = lerpf(h, BACK + (h if x > _end_r + 3.0 or x < _end_l - 3.0 else 0.0) * 0.6, ss(-0.2, 0.25, -z - 5.55 + n * 0.15))
	var nook := _nook * exp(-pow((x - big_x) / 7.0, 4.0)) # ผาหลังเว้าให้ของชิ้นใหญ่ยืน
	for i in _back.size():
		var c := _back[i]
		h += c.y * ss(-c.z, c.z, c.x - nook - z + n * 0.8)
		nook *= 0.4
	h = lerpf(h, -2.7, ss(-0.25, 0.3, z - 5.7 - n * 0.45 - minf(absf(x), 12.0) * 0.03)) # ผาหน้าจอ
	h = lerpf(h, _gap_y, ss(-0.28, 0.32, 1.45 + n * 0.18 - absf(z - _gap_z(x))))
	if z > 0.8 and z < 3.0: # ไม่ให้หินแทงทะลุขั้นบันได
		for i in 2:
			var s := _step[i]
			if absf(x - s.x) < s.y + 0.1:
				h = minf(h, s.z * clampf((2.65 - z) / 1.6, 0.0, 1.0) - 0.3 * ss(2.9, 2.5, z))
	if land.sky:
		h = lerpf(h, PlanetLand.VOID, ss(0.0, 1.0, z - 7.4))
	return h


## บันไดหรือสะพานตรงนี้สูงเท่าไร (-99 = ไม่มี)
func _walkway(x: float, z: float) -> float:
	for b: Array in bridges:
		if absf(x - float(b[0])) < 1.0 and z < b[1] and z > b[2]:
			return _bridge_y(b, z) + 0.03
	for s: Array in stairs:
		if absf(x - float(s[0])) < float(s[1]) * 0.5 and z > 0.7 and z < 2.7:
			return float(s[2]) * clampf((2.65 - z) / 1.6, 0.0, 1.0)
	return -99.0


func floor_shape(x: float, z: float) -> float:
	return maxf(shape(x, z), _walkway(x, z))


func floor_y(x: float, z: float) -> float:
	return maxf(height(x, z), _walkway(x, z))


func on_stairs(x: float, z: float) -> bool:
	return stairs.any(func(s: Array) -> bool: return absf(x - float(s[0])) < 1.2 and z > 0.6 and z < 2.75)


func _bridge_y(b: Array, z: float) -> float:
	var k := clampf((float(b[1]) - z) / (float(b[1]) - float(b[2])), 0.0, 1.0)
	return lerpf(b[3], b[4], k) + float(b[5]) * sin(k * PI)


## แดดเพิ่มที่ถนนหน้า ทางขึ้นลง และของชิ้นใหญ่
func lit(x: float, z: float) -> float:
	if z < -24.0 or z > 9.0:
		return 0.0
	var v := 0.0
	for i in range(0, _sun.size(), 5):
		var dx := x - _sun[i]
		var dz := z - _sun[i + 1]
		v += _sun[i + 4] * exp(-dx * dx / _sun[i + 2] - dz * dz / _sun[i + 3])
	return v - (0.2 if z > 5.6 else 0.0) - 0.18 * ss(-11.5, -14.0, z) # หน้าจอและผาหลังมืดกว่า


# ================================================================ สร้าง
func build() -> void:
	_build_stairs()
	_build_bridges()
	if look.gap.has("fill"):
		var f: Array = look.gap.fill
		water(Rect2(left_end - 2.0, -7.4, right_end - left_end + 4.0, 6.6), f[4], f[0], f[1], f[2], f[3])
	call("big_" + str(look.big), big_x)
	_used.append([Vector2(big_x, -13.0), 3.4])
	var hand: Dictionary = HAND.get(place, {})
	for t: Array in hand.get("trees", []):
		if land.lane_far(middle.x + t[0], middle.y + t[1]) > 1.8:
			tree(t[0], t[1], t[2], t[3], look.leaf[t[4]])
	for b: Array in hand.get("bushes", []):
		bush(b[0], b[1], b[2], look.leaf[rng.randi_range(0, 3)])
	for t: Array in hand.get("things", []):
		put(t[0], Vector2(t[1], t[2]), t[3])
	_fill_gap(int(hand.get("gems", 0)), hand.get("kind", "crystal"))
	var wide := Vector2(board.left.bridge - 6.0, board.right.bridge + 6.0)
	var any := func() -> Vector2: return Vector2(rng.randf_range(wide.x, wide.y), rng.randf_range(-13.0, 5.0))
	var far := func() -> Vector2: return Vector2(rng.randf_range(wide.x - 4.0, wide.y + 4.0), rng.randf_range(-19.0, -8.0))
	spread(look.glow, any)
	scatter(look.things, any)
	scatter([["tree", look.trees, 0.8, 1.05]], far, 0.3)
	scatter([["bush", look.bushes, 0.7, 1.1]], any, 0.4)
	_front()
	turf(Rect2(left_end + 1.0, -16.0, right_end - left_end - 2.0, 22.6), look.grass[0])
	finish()


## เรียกหลัง PlanetLand.survey ก่อน bake: ของชิ้นใหญ่ยืนตรงที่ถนนด้านหลังไม่ผ่าน (มียานจอด = ล้อมยาน)
## keep = จุดในหน่วยของด่านที่ต้องเว้นว่าง [[จุด, รัศมี]] (ช่อง ของในเคส คน ยานจอด)
func reserve(keep: Array, ship := INF) -> void:
	_shut = keep
	_pick_big(ship)
	for q: Array in [[board.mid + 0.8, 2.4, 60.0, 5.0, 0.34], [big_x + 1.0, -8.8, 30.0, 9.0, 0.42], [big_x, -13.0, 34.0, 8.0, 0.4], [board.right.stair + 0.5, 1.4, 6.0, 6.0, 0.36], [board.mid - 1.8, 2.6, 5.0, 4.0, 0.3], [board.left.stair - 1.0, 1.5, 8.0, 5.0, 0.22], [board.mid, -3.5, 3.0, 9.0, 0.2]]:
		_sun.append_array(PackedFloat32Array(q))


func _pick_big(ship: float) -> void:
	if place == "brume.skimmer":
		return
	if ship != INF:
		big_x = ship
		return
	var least := 1e9
	for i in range(-12, 13):
		var x := i * 1.0
		var cost := absf(x - 1.0) * 0.25
		for k in 9:
			var dx: float = SPAN[look.big] * (k / 4.0 - 1.0)
			for z: float in [-15.0, -12.8, -11.4]:
				var d := land.lane_far(middle.x + x + dx, middle.y + z)
				cost += 3.0 * maxf(0.0, 2.2 - d)
		for u: Array in _shut:
			cost += 4.0 * maxf(0.0, float(u[1]) + 3.0 - Vector2(x, -12.8).distance_to(u[0]))
		if cost < least:
			least = cost
			big_x = x


func _fill_gap(many: int, what: String) -> void:
	for i in many * 12:
		if many <= 0:
			break
		var x := rng.randf_range(board.left.bridge - 6.0, board.right.bridge + 6.0)
		var z := _gap_z(x) + rng.randf_range(-0.8, 0.7)
		if height(x, z) > float(look.gap.y) + 0.3 or bridges.any(func(b: Array) -> bool: return absf(x - float(b[0])) < 1.7):
			continue
		if _used.any(func(u: Array) -> bool: return Vector2(x, z).distance_to(u[0]) < 1.5):
			continue
		put(what, Vector2(x, z), rng.randf_range(0.7, 1.15))
		many -= 1


## ชั้นหน้า: ของมืดเบลอที่ขอบล่างของจอ
func _front() -> void:
	for q: Array in [[board.left.stair - 2.4, 8.6, 1.3], [board.left.stair + 1.2, 9.4, 1.0], [board.right.stair + 1.8, 8.8, 1.3], [board.right.stair + 7.0, 8.4, 1.2], [board.mid + 5.0, 9.6, 0.9]]:
		var x: float = q[0]
		var z: float = q[1]
		if land.lane_far(middle.x + x, middle.y + z) < 2.6:
			continue
		var y := -0.7 - (z - 8.4) * 1.2 if land.sky else minf(height(x, z) + 0.1, land.limit(middle.x + x, middle.y + z) - 1.0)
		if look.leaf.is_empty():
			tube(look.wall, [Vector3(x, y - 1.6, z), Vector3(x, y, z), Vector3(x + 0.1, y + 0.6, z), Vector3(x + 0.1, y + 0.75, z)], [float(q[2]) * 1.1, float(q[2]), float(q[2]) * 0.6, 0.05], 7, (look.wall_tint as Color) * 0.3)
		else:
			lobe(Vector3(x, y, z), q[2], float(q[2]) * 0.75, 90, (look.leaf[0] as Color) * 0.34, 0.75)


# ================================================================ บันได สะพาน
func _build_stairs() -> void:
	for s: Array in stairs:
		var steps := 6
		var rise := float(s[2]) / steps
		for i in steps:
			box(look.step[0], Vector3(s[0], rise * (i + 1) - 0.27, 2.5 - i * 0.3), Vector3(s[1], 0.54, 0.42), 0, look.step[1])
		for e: float in [-1.0, 1.0]:
			for i in 4:
				box(look.wall if look.wall != "strata" else "rock", Vector3(float(s[0]) + e * (float(s[1]) * 0.5 + 0.15), 0.1 + i * rise * 1.5, 2.45 - i * 0.46), Vector3(0.34, 0.74, 0.54), rng.randf_range(-0.08, 0.08), look.wall_tint)


func _build_bridges() -> void:
	var tex: String = look.bridge[0]
	var t: Color = look.bridge[1]
	var rail: String = look.bridge[2]
	for b: Array in bridges:
		var n := 14
		var rows: Array = [[], [], [], []]
		for i in n:
			var z := lerpf(b[1], b[2], i / float(n - 1))
			var y := _bridge_y(b, z)
			for e in 2:
				var x := float(b[0]) + (0.95 if e else -0.95)
				rows[e].append(Vector3(x, y, z))
				rows[e + 2].append(Vector3(x, y + 0.5 - (0.16 * absf(sin(i * PI / 3.0)) if rail == "rope" else 0.0), z))
		for i in n - 1:
			quad(tex, rows[0][i], rows[1][i], rows[1][i + 1], rows[0][i + 1], t * (1.0 if i % 2 else 0.9))
			for e in 2: # ความหนา
				var a: Vector3 = rows[e][i]
				var c: Vector3 = rows[e][i + 1]
				quad(tex, a, c, c - Vector3(0, 0.22, 0), a - Vector3(0, 0.22, 0), t * 0.7)
			if i % 3 == 1 and rail != "wall" and rail != "none":
				for e in 2:
					tube("plank" if rail == "rope" else "hull", [rows[e][i], rows[e + 2][i] + Vector3(0, 0.12 if rail == "rope" else 0.0, 0)], [0.08, 0.07], 6, t * 1.1)
		for e in 2:
			match rail:
				"tube":
					tube("hull", rows[e], _same(n, 0.12), 6, t * 0.8)
					tube("hull", rows[e + 2], _same(n, 0.055), 6, t * 1.2)
				"rope":
					tube("cloth", rows[e + 2], _same(n, 0.045), 5, Color(0.9, 0.78, 0.6))
				"wall":
					for i in range(0, n - 1, 2):
						var p: Vector3 = (rows[e][i] as Vector3).lerp(rows[e][i + 1], 0.5)
						box(tex, p + Vector3(0, 0.16, 0), Vector3(0.3, 0.42, 0.56), rng.randf_range(-0.05, 0.05), t * 1.05)
