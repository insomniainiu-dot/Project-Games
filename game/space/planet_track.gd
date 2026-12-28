class_name PlanetTrack
extends RefCounted
## ช่องเดินของดาว 1 ดวง (logic ล้วน): ทอยเต๋าแล้วเดินตามช่องพวกนี้ ผ่านยาน คนให้เคส จุดเป้าหมาย ลัง และรังทุกจุด
##   var t := PlanetTrack.new();  t.build(map)      -> เหมือนเดิมทุกครั้ง
##   t.cells[i] = {"pos": Vector2, "spot": "giver.flats" / "s.flats.0" / "c.flats.1" / "den.flats" / "ship" / "", "area", "links": [ช่องข้างเคียง]}
## การทอยและเดิน: planet_trip.gd · เหตุการณ์ของช่องว่าง: planet_events.gd · ภาพ: world/planet/stage_tiles.gd

const JOIN := 2.2 # ช่องที่ใกล้กันกว่านี้ใช้ช่องเดียวกัน (กลายเป็นทางแยก)
const FRONT := {"giver": Vector2(1.0, 0.85), "s": Vector2(1.0, 0.85), "c": Vector2(0, 1.0), "den": Vector2(0, 1.6)} # ช่องอยู่ตรงไหนของสิ่งนั้น (เยื้องข้าง คนไม่ยืนซ้อนกัน)

var map: PlanetMap
var cells: Array[Dictionary] = []
var spots := {} # ชื่อจุด -> เลขช่อง
var _paths := {} # Vector2i(ช่อง, ช่อง) -> เส้นที่เดินระหว่างสองช่อง
var boards := {} # พื้นที่ -> ผังแถว (PlanetBoard)
var roads: Array[Dictionary] = [] # ถนนระหว่างพื้นที่ {"line", "from", "to", "tips", "run"}


func build(layout: PlanetMap) -> void:
	map = layout
	for a: String in map.spots:
		for s: String in map.spots[a]:
			if s != "den":
				map._bump(map.spots[a][s], 0.35)
	map._build_grid()
	_add(map.start, "ship", map._data.home)
	var rings := {}
	for a: String in map.spots:
		rings[a] = _build_area(a)
	_join(0, _closest(rings[map._data.home], map.start))
	_join(0, spots["giver." + str(map._data.home)])
	for l: Array in map._data.links:
		_join(_closest(rings[l[0]], map._data.areas[l[1]].at), _closest(rings[l[1]], map._data.areas[l[0]].at))
	PlanetBoard.apply(map, self) # พื้นที่ที่แปลงเป็นด่านแถวแล้ว: ย้ายตำแหน่งช่อง


## วงรอบพื้นที่ผ่านทุกจุด แล้วมีทางตัดผ่านคนให้เคสตรงกลาง · คืนช่องบนวง
func _build_area(a: String) -> Array:
	var mid: Vector2 = map._data.areas[a].at
	var ring: Array = []
	for s: String in map.spots[a]:
		var kind := s.rstrip("0123456789")
		var id := "%s.%s" % [kind, a] + ("" if kind == s else "." + s.trim_prefix(kind))
		var c := _add(_stand(map.spots[a][s], FRONT[kind]), id, a)
		if kind != "giver":
			ring.append(c)
	ring.sort_custom(func(p: int, q: int) -> bool: return (cells[p].pos - mid).angle() < (cells[q].pos - mid).angle())
	for i in ring.size():
		_join(ring[i], ring[(i + 1) % ring.size()])
	var giver: int = spots["giver." + a]
	var near := _closest(ring, cells[giver].pos)
	_join(giver, near)
	var far: int = ring[(ring.find(near) + ring.size() / 2) % ring.size()]
	_join(giver, far)
	return ring


## จุดยืนหน้าของชิ้นนั้น (ติดขอบ = จุดว่างรอบ ๆ)
func _stand(at: Vector2, front: Vector2) -> Vector2:
	for i in 16:
		var p := at + front.rotated((ceili(i / 2.0) * (1 if i % 2 else -1)) * TAU / 16.0)
		if not map.solid(p):
			return p
	return at


func _add(pos: Vector2, spot: String, area: String) -> int:
	cells.append({"pos": pos, "spot": spot, "area": area, "links": []})
	if spot != "":
		spots[spot] = cells.size() - 1
	return cells.size() - 1


func _closest(from: Array, p: Vector2) -> int:
	var best: int = from[0]
	for i: int in from:
		if cells[i].pos.distance_to(p) < cells[best].pos.distance_to(p):
			best = i
	return best


## ปูช่องจาก a ไป b ตามทางที่เดินได้จริง
func _join(a: int, b: int) -> void:
	var line := _line(cells[a].pos, cells[b].pos)
	var total := SpaceLanes.length(line)
	var count := maxi(1, roundi(total / PlanetData.GAP))
	var before := a
	for i in range(1, count + 1):
		var here := b
		if i < count:
			var p := SpaceLanes.along(line, total * i / count)
			here = -1
			for k in cells.size():
				if cells[k].pos.distance_to(p) < JOIN and (here < 0 or cells[k].pos.distance_to(p) < cells[here].pos.distance_to(p)):
					here = k
			if here < 0:
				here = _add(p, "", map.area_at(p))
		if here == before:
			continue
		if not cells[before].links.has(here):
			cells[before].links.append(here)
			cells[here].links.append(before)
			var part := _line(cells[before].pos, cells[here].pos)
			_paths[Vector2i(before, here)] = part
			var back := part.duplicate()
			back.reverse()
			_paths[Vector2i(here, before)] = back
		before = here
		if here == b:
			return


func _line(a: Vector2, b: Vector2) -> PackedVector2Array:
	var line := PackedVector2Array([a])
	if map._clear(a, b):
		line.append(b)
		return line
	var shut: Array[Vector2i] = [] # ของชิ้นเล็กคั่นระหว่างจุดของตาราง: ปิดจุดนั้นแล้วหาทางอ้อม
	for go in 8:
		line = PackedVector2Array([a])
		line.append_array(PackedVector2Array(map.path(a, b)))
		var bad := range(1, line.size()).filter(func(k: int) -> bool: return not map._clear(line[k - 1], line[k]))
		if bad.is_empty():
			break
		var c := map._cell(line[bad[0]])
		if not map._grid.is_point_solid(c):
			map._grid.set_point_solid(c)
			shut.append(c)
	for c in shut:
		map._grid.set_point_solid(c, false)
	return line


func path(a: int, b: int) -> PackedVector2Array:
	return _paths[Vector2i(a, b)]


## ทางที่ไปต่อได้: ห้ามย้อนกลับ ยกเว้นก้าวแรก (from = -1) หรือทางตัน
func onward(cell: int, from: int) -> Array:
	var out: Array = cells[cell].links.filter(func(i: int) -> bool: return i != from)
	return out if not out.is_empty() else cells[cell].links


## ช่องที่หยุดได้เมื่อเดินครบ steps
func ends(cell: int, from: int, steps: int) -> Array:
	var now := {Vector2i(cell, from): true}
	for i in steps:
		var next := {}
		for k: Vector2i in now:
			for n: int in onward(k.x, k.y):
				next[Vector2i(n, k.x)] = true
		now = next
	var out := {}
	for k: Vector2i in now:
		out[k.x] = true
	return out.keys()


## ช่องที่อาจเดินผ่านเมื่อเดินครบ steps (รวมช่องที่หยุด)
func through(cell: int, from: int, steps: int) -> Array:
	var now := {Vector2i(cell, from): true}
	var out := {}
	for i in steps:
		var next := {}
		for k: Vector2i in now:
			for n: int in onward(k.x, k.y):
				next[Vector2i(n, k.x)] = true
				out[n] = true
		now = next
	return out.keys()


## ระยะ (ช่อง) จากช่องนี้ไปทุกช่อง · wall = ช่องที่ห้ามผ่าน
func steps_from(cell: int, wall := -1) -> Dictionary:
	var far := {cell: 0}
	var line := [cell]
	while not line.is_empty():
		var n: int = line.pop_front()
		for next: int in cells[n].links:
			if next != wall and not far.has(next):
				far[next] = far[n] + 1
				line.append(next)
	return far


## ช่องถัดไปบนทางสั้นสุดจาก a ไป b
func toward(a: int, b: int) -> int:
	var far := steps_from(b)
	var best: int = a
	for n: int in cells[a].links:
		if far[n] < far[best]:
			best = n
	return best
