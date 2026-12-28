class_name PlanetLand
extends Node3D
## พื้นผืนเดียวของทั้งดาวแบบ HD-2D: ด่านแถวทุกพื้นที่ + ถนนระหว่างด่าน (ไม่มีรอยต่อ ใช้กล้องและแสงชุดเดียวกันตลอด)
##   var l := PlanetLand.new();  l.survey(map, track, stages);  l.bake();  l.show_land()
## พิกัดเป็นหน่วยของด่าน (ตัวละครสูง 2.1) นับจากกลางดาว · รูปทรงของแต่ละด่าน: stage_area.gd · สีและลาย: stage_look.gd
## กฎกันบัง: พื้นทุกจุดสูงได้ไม่เกินเส้นสายตาที่กล้องมองลงไปหาช่องและถนนด้านหลัง (_limit)

const RES := 4.0 # จุดความสูงต่อหน่วย
const CHUNK := 16.0
const STEP := 4 # ตารางหยาบทุกกี่จุด (หาที่ที่ต้องละเอียด)
const LIT_RES := 2.0
const VOID := -14.0
const SIGHT := 0.44 # ของสูง h บังพื้นด้านหลังราว h / SIGHT (กล้องก้ม 25°)
const REACH := 14 # ถนนมีผลกับพื้นรอบ ๆ ไกลเท่านี้

var stages: Array[StageArea] = []
var sky := false # เกาะลอย: นอกด่านและถนนคือท้องฟ้า
var box := Rect2()
var _noise := FastNoiseLite.new()
var _size := Vector2i.ZERO # ตารางหยาบ 1 หน่วย
var _lane := PackedInt32Array() # เส้นถนนที่ใกล้สุดของแต่ละช่องตาราง (-1 = ไกล)
var _path := PackedInt32Array() # เส้นเดินที่ใกล้สุด (ถนน + ในด่าน)
var _limit := PackedFloat32Array() # ความสูงมากสุดที่ไม่บังช่องเดิน
var _broad := PackedFloat32Array() # เหมือน _limit แต่บานออกสองข้าง: ผาใกล้กล้องไม่ใหญ่บังครึ่งจอ
var _a := PackedVector2Array()
var _b := PackedVector2Array()
var _ya := PackedFloat32Array()
var _yb := PackedFloat32Array()
var _own := PackedByteArray() # ด่านที่ใกล้สุดของแต่ละช่องตาราง
var _heights := PackedFloat32Array() # [สูง, ความเป็นถนน] ต่อจุด
var _coarse := PackedFloat32Array()
var _busy := PackedByteArray()
var _cn := Vector2i.ZERO
var _tall := PackedByteArray() # _heights แบบ half float (ส่งเข้าการ์ดจอ)
var _lit := PackedByteArray()
var _chunks := PackedVector2Array() # [ต่ำสุด, สูงสุด] ของแต่ละก้อน
var _n := Vector2i.ZERO
var _ln := Vector2i.ZERO


func survey(track: PlanetTrack, list: Array[StageArea], floating: bool) -> void:
	stages = list
	sky = floating
	scale = Vector3.ONE * PlanetBoard.SCALE
	_noise.seed = 5
	_noise.frequency = 1.0
	_noise.fractal_octaves = 3
	for s in stages:
		box = Rect2(s.middle + Vector2(-34, -31), Vector2(68, 44)) if box.size == Vector2.ZERO else box.merge(Rect2(s.middle + Vector2(-34, -31), Vector2(68, 44)))
	var walk: Array = [] # [ต้น, ปลาย] เส้นเดินในด่าน
	for r: Dictionary in track.roads:
		var line := PackedVector2Array()
		for p: Vector2 in r.line:
			line.append(p / PlanetBoard.SCALE)
			box = box.merge(Rect2(p / PlanetBoard.SCALE - Vector2(26, 30), Vector2(52, 41)))
		_add_lane(line, _level(track, r.tips[0]), _level(track, r.tips[1]) if r.to != "" else 0.0)
	var lanes := _a.size()
	for i in track.cells.size():
		for n: int in track.cells[i].links:
			if n > i and track.cells[i].area != "" and track.cells[i].area == track.cells[n].area:
				var line := track.path(i, n)
				for k in line.size() - 1:
					walk.append([line[k] / PlanetBoard.SCALE, line[k + 1] / PlanetBoard.SCALE])
	for w: Array in walk:
		_a.append(w[0])
		_b.append(w[1])
		_ya.append(0.0)
		_yb.append(0.0)
	box = Rect2(box.position.floor(), (box.size / CHUNK).ceil() * CHUNK)
	_size = Vector2i(box.size) + Vector2i.ONE
	_lane.resize(_size.x * _size.y)
	_lane.fill(-1)
	_path.resize(_lane.size())
	_path.fill(-1)
	var far := PackedFloat32Array()
	far.resize(_lane.size())
	far.fill(1e9)
	var far2 := far.duplicate()
	for i in _a.size():
		var r := REACH if i < lanes else 3
		var lo := Vector2i((_a[i].min(_b[i]) - box.position - Vector2.ONE * r).floor()).clamp(Vector2i.ZERO, _size - Vector2i.ONE)
		var hi := Vector2i((_a[i].max(_b[i]) - box.position + Vector2.ONE * r).ceil()).clamp(Vector2i.ZERO, _size - Vector2i.ONE)
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var p := box.position + Vector2(x, y)
				var d := p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, _a[i], _b[i]))
				var k := y * _size.x + x
				if i < lanes and d < far[k]:
					far[k] = d
					_lane[k] = i
				if d < far2[k]:
					far2[k] = d
					_path[k] = i
	_own.resize(_lane.size())
	for y in _size.y:
		for x in _size.x:
			var p := box.position + Vector2(x, y)
			var best := 0
			var least := 1e9
			for i in stages.size():
				var d := ((p - stages[i].middle) * Vector2(1.0, 1.3)).length()
				if d < least:
					least = d
					best = i
			_own[y * _size.x + x] = best
	_build_limit(track, lanes)


func _level(track: PlanetTrack, cell: int) -> float:
	for s in stages:
		if s.board.tiles.has(cell):
			var p: Vector2 = s.board.tiles[cell]
			return s.floor_shape(p.x, p.y)
	return 0.0


## ถนนไล่ระดับจากช่องของด่านลงมาหาพื้นถนนใน 7 หน่วย
func _add_lane(line: PackedVector2Array, y0: float, y1: float) -> void:
	var total := SpaceLanes.length(line)
	var n := ceili(total / 2.0)
	for i in n:
		var s0 := total * i / n
		var s1 := total * (i + 1) / n
		_a.append(SpaceLanes.along(line, s0))
		_b.append(SpaceLanes.along(line, s1))
		_ya.append(y0 * (1.0 - smoothstep(1.0, 7.0, s0)) + y1 * (1.0 - smoothstep(1.0, 7.0, total - s0)))
		_yb.append(y0 * (1.0 - smoothstep(1.0, 7.0, s1)) + y1 * (1.0 - smoothstep(1.0, 7.0, total - s1)))


func floor_y(x: float, z: float) -> float:
	var s := stages[_own[_index(x, z)]]
	return maxf(at(x, z), s._walkway(x - s.middle.x, z - s.middle.y))


func on_stairs(x: float, z: float) -> bool:
	var s := stages[_own[_index(x, z)]]
	return s.on_stairs(x - s.middle.x, z - s.middle.y)


func _build_limit(track: PlanetTrack, lanes: int) -> void:
	_limit.resize(_lane.size())
	_limit.fill(99.0)
	var mark := func(p: Vector2, y: float) -> void:
		var c := Vector2i((p - box.position).round())
		for dx in range(-1, 2):
			var k := c.y * _size.x + clampi(c.x + dx, 0, _size.x - 1)
			_limit[k] = minf(_limit[k], y + 0.12)
	for i in lanes:
		for t: float in [0.0, 0.5]:
			mark.call(_a[i].lerp(_b[i], t), lerpf(_ya[i], _yb[i], t))
	for s in stages:
		for i: int in s.board.tiles:
			var p: Vector2 = s.board.tiles[i]
			mark.call(s.middle + p, s.floor_shape(p.x, p.y))
	_broad = _limit.duplicate()
	for y in range(1, _size.y):
		for x in _size.x:
			var k := y * _size.x + x
			_broad[k] = minf(_broad[k], minf(_broad[k - _size.x], minf(_broad[k - _size.x - (1 if x > 0 else 0)], _broad[k - _size.x + (1 if x < _size.x - 1 else 0)])) + SIGHT * 0.4)
	for y in range(1, _size.y):
		for x in _size.x:
			var k := y * _size.x + x
			var v := _limit[k - _size.x]
			if y % 2 == 0: # แนวสายตาบานออกเล็กน้อย
				v = minf(v, minf(_limit[k - _size.x - (1 if x > 0 else 0)], _limit[k - _size.x + (1 if x < _size.x - 1 else 0)]))
			_limit[k] = minf(_limit[k], v + SIGHT)


func _index(x: float, z: float) -> int:
	return clampi(roundi(z - box.position.y), 0, _size.y - 1) * _size.x + clampi(roundi(x - box.position.x), 0, _size.x - 1)


## สูงได้อีกเท่าไรตรงนี้โดยไม่บังช่องเดินด้านหลัง
func limit(x: float, z: float) -> float:
	var g := (Vector2(x, z) - box.position).clamp(Vector2.ZERO, Vector2(_size) - Vector2(1.001, 1.001))
	var c := Vector2i(g)
	var f := g - Vector2(c)
	var i := c.y * _size.x + c.x
	return lerpf(lerpf(_limit[i], _limit[i + 1], f.x), lerpf(_limit[i + _size.x], _limit[i + _size.x + 1], f.x), f.y)


func fbm(x: float, z: float) -> float: # 0-1
	return clampf(_noise.get_noise_2d(x, z) * 0.9 + 0.5, 0.0, 1.0)


## ระยะถึงเส้นเดินที่ใกล้สุด (3 = ไกลกว่านั้น)
func path_far(x: float, z: float) -> float:
	var s := _path[_index(x, z)]
	var p := Vector2(x, z)
	return 3.5 if s < 0 else minf(3.5, p.distance_to(Geometry2D.get_closest_point_to_segment(p, _a[s], _b[s])))


func lane_far(x: float, z: float) -> float:
	var s := _lane[_index(x, z)]
	var p := Vector2(x, z)
	return 99.0 if s < 0 else p.distance_to(Geometry2D.get_closest_point_to_segment(p, _a[s], _b[s]))


func road(x: float, z: float) -> float:
	if _path[_index(x, z)] < 0:
		return 0.0
	return 1.0 - smoothstep(0.85, 1.3, path_far(x, z) + (fbm(x * 1.3, z * 1.3) - 0.5) * 1.1)


func at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var s := _lane[_index(x, z)]
	var d := 99.0
	var y := 0.0
	var north := 0.0
	if s >= 0:
		var q := Geometry2D.get_closest_point_to_segment(p, _a[s], _b[s])
		d = p.distance_to(q)
		y = lerpf(_ya[s], _yb[s], _a[s].distance_to(q) / maxf(_a[s].distance_to(_b[s]), 0.01))
		north = (q.y - z) / maxf(d, 0.01)
	var near := stages[_own[_index(x, z)]]
	var l := p - near.middle
	var in_x := maxf(l.x - near.right_end, near.left_end - l.x)
	if sky: # เกาะขอบเว้าแหว่ง มุมมน
		in_x += (fbm(z * 0.13 + 3.0, near.middle.x * 0.1) - 0.5) * 7.0 + 0.05 * pow(maxf(0.0, absf(l.y + 5.0) - 5.0), 2.0)
	var w := (1.0 - smoothstep(0.0, 2.0 if sky else 5.0, in_x)) * (1.0 - smoothstep(6.4, 7.6 if sky else 9.0, l.y)) * smoothstep(-31.0, -26.0, l.y)
	var h := 0.0
	if w < 1.0:
		h = _wild(x, z, d, y, north)
	if w > 0.0:
		h = lerpf(h, near.shape(l.x, l.y), w)
	if d < 2.7:
		h = lerpf(y + 0.03 + (fbm(x * 0.5 + 9.0, z * 0.5) - 0.5) * 0.12, h, smoothstep(1.35, 2.5, d + (fbm(x * 0.7, z * 0.7 + 60.0) - 0.5) * 0.7))
	h = minf(h, _broad[_index(x, z)] + lerpf(0.7, 3.0, w))
	var most := limit(x, z)
	return minf(h, lerpf(most * 0.5, most, w)) # นอกด่านเตี้ยกว่าเส้นสายตา ไม่เห็นเป็นแผ่นยืด


## พื้นนอกด่าน: คันดินด้านใต้ถนน ผาด้านเหนือ
func _wild(x: float, z: float, d: float, y: float, north: float) -> float:
	var n := (fbm(x * 0.4 + 20.0, z * 0.4) - 0.5) * 2.0
	if sky:
		return lerpf(y, VOID, smoothstep(1.9, 3.1, d + n * 0.5))
	var wide := fbm(x * 0.06 + 4.0, z * 0.06)
	var far := 2.6 + wide * 4.5 + n * 0.7
	if d > REACH - 1.0:
		return far
	var o := d - 2.3 + n * 0.7
	var up := smoothstep(-0.55, 0.5, north)
	var h := y + lerpf(-1.3, 1.5 + wide * 1.6, up) * smoothstep(0.0, 0.5, o)
	h += up * (1.5 + n * 0.5) * smoothstep(3.0, 3.6, o + n) + lerpf(0.4, 2.0, up) * smoothstep(7.0, 7.8, o - n)
	return lerpf(h, far, smoothstep(REACH - 5.0, REACH - 1.0, d))


# ================================================================ ผิวพื้นที่คำนวณไว้แล้ว
## ลายเซ็นของผัง ถนน และหน้าตาด่าน: ไม่ตรงกับไฟล์ที่ commit ไว้ = คำนวณสด (ช้า 3-5 วินาที) · หลังแก้รูปทรงพื้นให้รัน tools/bake_land.gd
func stamp(track: PlanetTrack) -> int:
	return hash([var_to_str(track.boards), var_to_str(track.roads), stages.map(func(s: StageArea) -> Array: return [s.big_x, s.look.gap, s.look.hill, s.look.back])])


static func file(planet: String) -> String:
	return "res://art/stage/land_%s.res" % planet


## ใช้ผิวที่คำนวณไว้ (true) หรือคำนวณสด (false)
func ready_made(planet: String, track: PlanetTrack) -> bool:
	if ResourceLoader.exists(file(planet)):
		var d: Resource = load(file(planet))
		if d.get_meta("stamp", 0) == stamp(track):
			_n = d.get_meta("size")
			_ln = d.get_meta("lit_size")
			_tall = d.get_meta("tall")
			_lit = d.get_meta("lit")
			_chunks = d.get_meta("chunks")
			return true
	push_warning("land of %s is not baked: run tools/bake_land.gd" % planet)
	bake()
	return false


func save(planet: String, track: PlanetTrack) -> void:
	var d := Resource.new()
	d.set_meta("stamp", stamp(track))
	d.set_meta("size", _n)
	d.set_meta("lit_size", _ln)
	d.set_meta("tall", _tall)
	d.set_meta("lit", _lit)
	d.set_meta("chunks", _chunks)
	ResourceSaver.save(d, file(planet), ResourceSaver.FLAG_COMPRESS)


# ================================================================ คำนวณ
func bake() -> void:
	_n = Vector2i(box.size * RES) + Vector2i.ONE
	_ln = Vector2i(box.size * LIT_RES)
	_heights.resize(_n.x * _n.y * 2)
	_lit.resize(_ln.x * _ln.y)
	_cn = (_n - Vector2i.ONE) / STEP + Vector2i.ONE
	var rough: Array = []
	rough.resize(_cn.y)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(j: int) -> void: rough[j] = _coarse_row(j), _cn.y, -1, true))
	for r: PackedFloat32Array in rough:
		_coarse.append_array(r)
	_find_busy()
	var rows: Array = []
	rows.resize(_n.y)
	var lits: Array = []
	lits.resize(_ln.y)
	var one := WorkerThreadPool.add_group_task(func(j: int) -> void: rows[j] = _bake_row(j), _n.y, -1, true)
	var two := WorkerThreadPool.add_group_task(func(j: int) -> void: lits[j] = _bake_lit(j), _ln.y, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(one)
	WorkerThreadPool.wait_for_group_task_completion(two)
	_heights = PackedFloat32Array()
	for r: PackedFloat32Array in rows:
		_heights.append_array(r)
	_lit = PackedByteArray()
	for r: PackedByteArray in lits:
		_lit.append_array(r)
	var side := int(CHUNK * RES)
	for y in int(box.size.y / CHUNK):
		for x in int(box.size.x / CHUNK):
			var low := 1e9
			var high := -1e9
			for j in range(0, side + 1, 2):
				for i in range(0, side + 1, 2):
					var h := _heights[((y * side + j) * _n.x + x * side + i) * 2]
					low = minf(low, h)
					high = maxf(high, h)
			_chunks.append(Vector2(low, high))
	var half := Image.create_from_data(_n.x, _n.y, false, Image.FORMAT_RGF, _heights.to_byte_array())
	half.convert(Image.FORMAT_RGH) # ครึ่งขนาด ละเอียดพอ
	_tall = half.get_data()


func _bake_row(j: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_n.x * 2)
	var z := box.position.y + j / RES
	var row := mini(j / STEP, _cn.y - 2)
	var v := j / float(STEP) - row
	for c in _cn.x - 1:
		var k := row * _cn.x + c
		var busy := _busy[k] == 1
		for i in range(c * STEP, (c + 1) * STEP + (1 if c == _cn.x - 2 else 0)):
			if busy:
				var x := box.position.x + i / RES
				out[i * 2] = at(x, z)
				out[i * 2 + 1] = road(x, z)
			else:
				var u := i / float(STEP) - c
				out[i * 2] = lerpf(lerpf(_coarse[k], _coarse[k + 1], u), lerpf(_coarse[k + _cn.x], _coarse[k + _cn.x + 1], u), v)
	return out


func _coarse_row(j: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_cn.x)
	for i in _cn.x:
		out[i] = at(box.position.x + i * STEP / RES, box.position.y + j * STEP / RES)
	return out


## ช่องหยาบที่พื้นเปลี่ยนเร็วหรือมีทางเดิน ต้องคำนวณละเอียด ที่เหลือไล่ระดับเอา
func _find_busy() -> void:
	_busy.resize(_coarse.size())
	for y in _cn.y - 1:
		for x in _cn.x - 1:
			var k := y * _cn.x + x
			var low := 1e9
			var high := -1e9
			for q: int in [k, k + 1, k + _cn.x, k + _cn.x + 1, maxi(k - 1, 0), maxi(k - _cn.x, 0)]:
				low = minf(low, _coarse[q])
				high = maxf(high, _coarse[q])
			_busy[k] = 1 if high - low > 0.3 or _path[_index(box.position.x + x * STEP / RES, box.position.y + y * STEP / RES)] >= 0 else 0


## แดดลงที่ถนน ทางขึ้นลง และของชิ้นใหญ่ ที่เหลืออยู่ในเงา
func _bake_lit(j: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(_ln.x)
	var z := box.position.y + (j + 0.5) / LIT_RES
	for i in _ln.x:
		var x := box.position.x + (i + 0.5) / LIT_RES
		if sky and _coarse[clampi(roundi((z - box.position.y) * RES / STEP), 0, _cn.y - 1) * _cn.x + clampi(roundi((x - box.position.x) * RES / STEP), 0, _cn.x - 1)] < VOID + 0.5:
			continue
		var v := fbm(x * 0.28 + 2.2, z * 0.32 + 7.1) * 0.9 + (fbm(x * 1.5, z * 1.5) - 0.5) * 0.16 - 0.12
		var d := lane_far(x, z)
		if d < 9.0:
			v += 0.4 * exp(-d * d / 7.0)
		var near := stages[_own[_index(x, z)]]
		v += near.lit(x - near.middle.x, z - near.middle.y)
		out[i] = clampi(int(v * 255.0), 0, 255)
	return out


# ================================================================ ภาพ
func show_land(sun_block := true) -> void:
	var tall := ImageTexture.create_from_image(Image.create_from_data(_n.x, _n.y, false, Image.FORMAT_RGH, _tall))
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(LAND_SHADER)
	m.set_shader_parameter("land", tall)
	m.set_shader_parameter("unit", PlanetBoard.SCALE)
	m.set_shader_parameter("origin", box.position)
	m.set_shader_parameter("land_size", Vector2(_n))
	m.set_shader_parameter("own_map", ImageTexture.create_from_image(Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_R8, _own)))
	m.set_shader_parameter("own_size", Vector2(_size))
	var names: Array[String] = []
	var kind := PackedInt32Array()
	var tint := PackedVector3Array()
	for s in stages:
		for k: String in ["wall", "road", "soil"]:
			var tex: String = s.look[k]
			if not names.has(tex):
				names.append(tex)
			kind.append(names.find(tex))
			var c := (s.look[k + "_tint"] as Color)
			tint.append(Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("tint", tint)
	var colour: Array[Image] = []
	var bumps: Array[Image] = []
	for t in names:
		for q: Array in [[colour, ".png"], [bumps, "_n.png"]]:
			var img := (load(StageKit.ART + t + q[1]) as Texture2D).get_image()
			if img != null and not img.is_empty():
				img = img.duplicate()
				img.convert(Image.FORMAT_RGBA8)
				img.generate_mipmaps()
				(q[0] as Array[Image]).append(img)
	if colour.size() == names.size() and bumps.size() == names.size():
		for q: Array in [["paint", colour], ["bumps", bumps]]:
			var arr := Texture2DArray.new()
			arr.create_from_images(q[1])
			m.set_shader_parameter(q[0], arr)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * CHUNK
	plane.subdivide_width = 79
	plane.subdivide_depth = 79
	for y in int(box.size.y / CHUNK):
		for x in int(box.size.x / CHUNK):
			var mid := box.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * CHUNK
			var low := _chunks[y * int(box.size.x / CHUNK) + x].x
			var high := _chunks[y * int(box.size.x / CHUNK) + x].y
			if high < VOID + 1.0: # ฟ้าล้วน
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = plane
			mi.material_override = m
			mi.position = Vector3(mid.x, 0, mid.y)
			mi.custom_aabb = AABB(Vector3(-CHUNK * 0.5 - 0.5, low - 0.5, -CHUNK * 0.5 - 0.5), Vector3(CHUNK + 1.0, high - low + 1.0, CHUNK + 1.0))
			add_child(mi)
	if sun_block:
		_cloud_shadow()


## แผ่นเมฆนอกจอที่บังแดดเป็นหย่อม
func _cloud_shadow(high := 15.0) -> void:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = box.size
	q.subdivide_width = int(box.size.x / 6.0) # แผ่นใหญ่ชิ้นเดียวเงาหายเป็นบางพื้นที่
	q.subdivide_depth = int(box.size.y / 6.0)
	mi.mesh = q
	var d := StageCamera.SUN_DIR
	var c := box.get_center()
	mi.position = Vector3(c.x + d.x / d.y * high, high, c.y + d.z / d.y * high)
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(CLOUD_SHADER)
	m.set_shader_parameter("mask", ImageTexture.create_from_image(Image.create_from_data(_ln.x, _ln.y, false, Image.FORMAT_R8, _lit)))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(mi)


const LAND_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert;
uniform sampler2D land : filter_linear, repeat_disable; // R = สูง, G = ถนน
uniform vec2 origin;
uniform vec2 land_size;
uniform sampler2D own_map : filter_nearest, repeat_disable; // R = ด่านที่ใกล้สุด
uniform vec2 own_size;
uniform float unit = 0.5257; // PlanetBoard.SCALE
uniform sampler2DArray paint : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2DArray bumps : filter_nearest_mipmap, repeat_enable;
uniform int kind[15]; // ด่านละ 3: ผา ถนน ดิน
uniform vec3 tint[15];
varying float road;
""" + StageKit.PROJECT + PlanetKit.EVEN_NOISE + """
float tall(vec2 p) { return textureLod(land, ((p - origin) * 4.0 + 0.5) / land_size, 0.0).r; }
void vertex() {
	vec2 p = VERTEX.xz + NODE_POSITION_WORLD.xz / unit;
	vec2 t = textureLod(land, ((p - origin) * 4.0 + 0.5) / land_size, 0.0).rg;
	road = t.g;
	float gx = tall(p + vec2(0.2, 0.0)) - tall(p - vec2(0.2, 0.0));
	float gz = tall(p + vec2(0.0, 0.2)) - tall(p - vec2(0.0, 0.2));
	float sl = min(1.0, (abs(gx) + abs(gz)) * 1.2); // หน้าผาไม่เรียบเป็นแผ่น
	VERTEX.y = t.r + (vnoise(p * 2.6) - 0.5) * 0.06;
	vec2 wob = vec2(vnoise(vec2(p.y * 1.1 + t.r * 1.6, p.x * 0.7)), vnoise(vec2(p.x * 1.1 + t.r * 1.6, p.y * 0.7 + 30.0))) - 0.5;
	VERTEX.xz += wob * 0.8 * sl;
	NORMAL = normalize(vec3(-gx, 0.4, -gz));
	lp = vec3(p.x + wob.x * 0.8 * sl, VERTEX.y, p.y + wob.y * 0.8 * sl);
	ln = NORMAL;
}
void fragment() {
	vec2 uv; vec3 u; vec3 v;
	vec3 n = normalize(ln);
	vec2 q = floor(lp.xz * 24.0) / 24.0;
	// รอยต่อดินแดน: ขอบหยักแล้วแตกเป็นเม็ดพิกเซล
	vec2 jag = (vec2(vnoise(q * 0.35), vnoise(q * 0.35 + 31.0)) - 0.5) * 9.0 + (vec2(hash(q * 3.1), hash(q * 5.7 + 2.0)) - 0.5) * 2.5;
	int own = clamp(int(textureLod(own_map, (q + jag - origin + 0.5) / own_size, 0.0).r * 255.0 + 0.5), 0, 4) * 3;
	bool wall = n.y < 0.74 + (vnoise(q * 1.9) - 0.5) * 0.2;
	if (!wall) n = normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.6));
	side(wall ? normalize(vec3(n.x, 0.0, n.z) + 0.0001) : vec3(0.0, 1.0, 0.0), uv, u, v);
	int use = own + 2;
	float shade = 1.0;
	if (wall) {
		use = own;
		shade = 0.86 + 0.28 * vnoise(floor(uv * 96.0) / 96.0 * 3.0);
	} else if (road + (hash(q * 7.1) - 0.5) * 0.25 + (vnoise(q * 3.1) - 0.5) * 0.5 > 0.5) {
		use = own + 1;
	} else {
		shade = 0.88 + 0.26 * vnoise(q * 0.7);
	}
	vec3 at = vec3(uv, float(kind[use]));
	vec3 b = texture(bumps, at).rgb * 2.0 - 1.0;
	n = normalize(n + (u * b.x + v * b.y) * 1.1);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = min(texture(paint, at).rgb * tint[use] * shade, vec3(1.0));
	ROUGHNESS = 1.0;
}
"""

const CLOUD_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D mask : filter_linear, repeat_disable;
void fragment() {
	if (texture(mask, UV).r > 0.5) discard;
	ALBEDO = vec3(0.0);
}
"""
