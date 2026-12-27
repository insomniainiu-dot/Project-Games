class_name SpaceLanes
## เส้นทางเดินยานของโหมดทอยเต๋า: ทุ่นนำทางเรียงเป็นช่อง ๆ เชื่อมสถานที่บนแผนที่อวกาศ (คำนวณครั้งเดียว เหมือนกันทุกเกม)
##   SpaceLanes.nodes()[i] = {"pos": Vector2, "place": "anvil" หรือ "", "links": [เลขช่องข้างเคียง]}
## ภาพ: world/space/lane_view.gd · การทอยและเดิน: game/space/lane_trip.gd · เหตุการณ์บนช่อง: game/space/lane_events.gd

const GAP := 3.6 # ระยะห่างของช่อง (เมตร)
const JOIN := 2.4 # ช่องของสองเส้นทางที่ใกล้กันกว่านี้ใช้ทุ่นเดียวกัน (กลายเป็นทางแยก)
## [จาก, ไป, ความโค้ง (เมตร, + = เบี่ยงไปทางขวาของทิศที่ไป)]
const LANES := [
	["ashara", "anvil", 2.5], ["ashara", "palewick", 3.0], ["anvil", "palewick", 1.5], ["anvil", "night_flyer", 3.0], ["palewick", "brume", 3.0],
	["night_flyer", "brume", -3.0], ["night_flyer", "quiet_star", 3.5], ["brume", "quiet_star", 2.0], ["brume", "bastion", 2.0], ["quiet_star", "bastion", -2.5],
]

static var _nodes: Array[Dictionary] = []
static var _paths := {} # Vector2i(ช่อง, ช่อง) -> เส้นที่ยานบินระหว่างสองช่อง


static func nodes() -> Array[Dictionary]:
	if _nodes.is_empty():
		_build()
	return _nodes


## จุดจอดหน้าสถานที่
static func dock(id: String) -> Vector2:
	return SpaceData.PLACES[id].pos + Vector2(0, SpaceData.PLACES[id].size * 0.5 + 1.6)


static func path(a: int, b: int) -> PackedVector2Array:
	nodes()
	return _paths[Vector2i(a, b)]


static func nearest(p: Vector2) -> int:
	var best := 0
	for i in nodes().size():
		if _nodes[i].pos.distance_to(p) < _nodes[best].pos.distance_to(p):
			best = i
	return best


static func place_node(id: String) -> int:
	return SpaceData.PLACES.keys().find(id)


## ทางที่ไปต่อได้: ห้ามย้อนกลับ ยกเว้นก้าวแรก (from = -1)
static func onward(node: int, from: int) -> Array:
	return nodes()[node].links.filter(func(i: int) -> bool: return i != from)


## ช่องที่หยุดได้เมื่อเดินครบ steps
static func ends(node: int, from: int, steps: int) -> Array:
	var now := {Vector2i(node, from): true}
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


## สถานที่แรกที่เจอเมื่อออกจาก node ไปทาง next และต้องเดินกี่ช่อง
static func ahead(node: int, next: int) -> Dictionary:
	var seen := {node: true, next: true}
	var line := [[next, 1]]
	while not line.is_empty():
		var at: Array = line.pop_front()
		if _nodes[at[0]].place != "":
			return {"place": _nodes[at[0]].place, "steps": at[1]}
		for n: int in _nodes[at[0]].links:
			if not seen.has(n):
				seen[n] = true
				line.append([n, at[1] + 1])
	return {}


## จำนวนช่องที่สั้นที่สุดไปถึงสถานที่
static func steps_to(node: int, id: String) -> int:
	var goal := place_node(id)
	var far := {node: 0}
	var line := [node]
	while not line.is_empty():
		var n: int = line.pop_front()
		if n == goal:
			return far[n]
		for next: int in nodes()[n].links:
			if not far.has(next):
				far[next] = far[n] + 1
				line.append(next)
	return -1


# ================================================================ สร้าง
static func _build() -> void:
	for id: String in SpaceData.PLACES:
		_nodes.append({"pos": dock(id), "place": id, "links": []})
	for l: Array in LANES:
		var line := _curve(dock(l[0]), dock(l[1]), l[2])
		var total := length(line)
		var count := maxi(2, roundi(total / GAP))
		var before := place_node(l[0])
		for i in range(1, count + 1):
			var here := place_node(l[1])
			if i < count:
				var spot := along(line, total * i / count)
				here = nearest(spot)
				if here == before or _nodes[here].pos.distance_to(spot) > JOIN:
					here = _nodes.size()
					_nodes.append({"pos": spot, "place": "", "links": []})
			if _nodes[before].links.has(here): # เส้นทางเดิมมีช่วงนี้แล้ว
				before = here
				continue
			_nodes[before].links.append(here)
			_nodes[here].links.append(before)
			var part := PackedVector2Array()
			for k in 9:
				part.append(along(line, total * (i - 1 + k / 8.0) / count))
			var slip: Array[Vector2] = [_nodes[before].pos - part[0], _nodes[here].pos - part[8]]
			for k in 9: # ปลายเส้นตรงกับทุ่นพอดี แม้ใช้ทุ่นร่วมกับเส้นอื่น
				part[k] += slip[0].lerp(slip[1], k / 8.0)
			_paths[Vector2i(before, here)] = part
			var back := part.duplicate()
			back.reverse()
			_paths[Vector2i(here, before)] = back
			before = here


## เส้นโค้งที่อ้อมดาวและสถานี
static func _curve(a: Vector2, b: Vector2, bend: float) -> PackedVector2Array:
	var mid := (a + b) * 0.5 + (b - a).normalized().orthogonal() * -bend
	var pts := PackedVector2Array()
	for i in 61:
		var t := i / 60.0
		pts.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	for pass_ in 40:
		for i in range(1, 60):
			var p := (pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) / 4.0
			for id: String in SpaceData.PLACES:
				# ดาวถูกมองเฉียง จึงกินที่บนระนาบแผนที่เป็นวงรี
				var r := Vector2(1.0, 1.0 / sin(deg_to_rad(StarMap.PITCH))) * float(SpaceData.PLACES[id].size) * 0.5 + Vector2(1.0, 0.3)
				var d: Vector2 = (p - SpaceData.PLACES[id].pos) / r
				if d.length() < 1.0:
					p = SpaceData.PLACES[id].pos + d.normalized() * r
			pts[i] = p
	return pts


## ความยาวของเส้น
static func length(line: PackedVector2Array) -> float:
	var sum := 0.0
	for i in range(1, line.size()):
		sum += line[i - 1].distance_to(line[i])
	return sum


## จุดที่ห่างจากต้นเส้น far เมตร
static func along(line: PackedVector2Array, far: float) -> Vector2:
	for i in range(1, line.size()):
		var d := line[i - 1].distance_to(line[i])
		if far <= d and d > 0.0:
			return line[i - 1].lerp(line[i], far / d)
		far -= d
	return line[-1]
