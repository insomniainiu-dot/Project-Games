class_name PlanetBoard
## ผังช่องแบบกระดานแถว (skill octopath-stage-look) ของพื้นที่ที่แปลงแล้ว: ย้ายตำแหน่งช่องอย่างเดียว เลขช่อง เส้นเชื่อม และจุดของเคสเหมือนเดิม
##   PlanetTrack.build() เรียก PlanetBoard.apply(map, track) ให้เองเป็นขั้นสุดท้าย
## พิกัดในไฟล์นี้เป็น "หน่วยของด่าน" (ตัวละครสูง 2.1 หน่วย, x ขวา, z เข้าหากล้อง) · เมตรในดาว = at + พิกัด * SCALE
## ความสูงพื้น บันได สะพาน และภาพ: world/planet/stage_skimmer.gd

const SCALE := 1.104 / 2.1 # ตัวละครในเกมสูง 1.104 เมตร (40 พิกเซล)

## tiles = เลขช่อง -> ตำแหน่ง · bends = จุดเลี้ยวระหว่างสองช่อง (บันได สะพาน) · spots = ของ/คนที่ยืนข้างช่อง
## lanes = ทางออกจากด่าน: [ช่องสุดท้ายในด่าน, ช่องระหว่างทางที่เกลี่ยใหม่..., ช่องเดิมที่ไปต่อ]
const BOARDS := {
	"brume.skimmer": {
		"at": Vector2(-10, 28), "rect": Rect2(-18, -12.6, 36, 19),
		"tiles": {
			133: Vector2(-13.4, 3.0), 134: Vector2(-10.8, 3.3), 51: Vector2(-8.4, 3.9), 66: Vector2(-6.0, 3.5), 53: Vector2(-3.6, 2.9), 65: Vector2(-1.2, 3.1),
			64: Vector2(1.3, 3.6), 50: Vector2(3.8, 3.4), 63: Vector2(6.3, 3.0), 62: Vector2(8.9, 3.5),
			46: Vector2(0.7, 1.2), 67: Vector2(-1.7, 0.75), 68: Vector2(-1.8, -1.35), 69: Vector2(-1.8, -3.9),
			48: Vector2(-1.6, -6.9), 52: Vector2(5.8, -7.0), 49: Vector2(9.5, -0.9), 61: Vector2(12.0, -1.2), 60: Vector2(10.0, -4.0),
			59: Vector2(-4.0, -7.2), 58: Vector2(-6.4, -7.6), 57: Vector2(-8.8, -7.3), 47: Vector2(-9.9, -9.9), 56: Vector2(-11.3, -7.2), 55: Vector2(-10.4, -4.0), 54: Vector2(-8.6, -1.1),
			153: Vector2(8.3, -8.3), 154: Vector2(11.0, -8.5), 155: Vector2(14.2, -8.2), 142: Vector2(6.6, -9.9), 143: Vector2(9.4, -10.9), 144: Vector2(13.6, -11.2),
		},
		"bends": {
			Vector2i(54, 51): [Vector2(-8.5, 0.9), Vector2(-8.4, 2.6)], Vector2i(54, 55): [Vector2(-10.2, -2.0)], Vector2i(55, 56): [Vector2(-10.4, -6.0)],
			Vector2i(62, 49): [Vector2(9.5, 2.6), Vector2(9.5, 0.9)], Vector2i(61, 60): [Vector2(10.2, -2.1)], Vector2i(60, 52): [Vector2(10.0, -6.0)],
		},
		"spots": {
			"giver": Vector2(1.8, 0.35), "s0": Vector2(-11.2, -10.5), "s1": Vector2(-2.9, -8.4), "s2": Vector2(8.3, -1.7), "s3": Vector2(4.6, 1.9), "s4": Vector2(-7.0, 2.2),
			"c0": Vector2(4.7, -8.1), "c1": Vector2(-5.1, 1.7),
		},
		"lanes": [[133, 132, 131, 130, 129, 128], [155, 156, 157, 158, 159, 160, 161, 162], [144, 145, 146]],
	},
}


static func has(place: String) -> bool:
	return BOARDS.has(place)


static func to_map(place: String, p: Vector2) -> Vector2:
	return BOARDS[place].at + p * SCALE


static func to_board(place: String, p: Vector2) -> Vector2:
	return (p - BOARDS[place].at) / SCALE


static func apply(map: PlanetMap, track: PlanetTrack) -> void:
	for a: String in map.spots:
		var place := map.id + "." + a
		if BOARDS.has(place):
			_apply(place, a, map, track)


static func _apply(place: String, area: String, map: PlanetMap, track: PlanetTrack) -> void:
	var b: Dictionary = BOARDS[place]
	for i: int in b.tiles:
		track.cells[i].pos = to_map(place, b.tiles[i])
	for s: String in b.spots:
		map.spots[area][s] = to_map(place, b.spots[s])
	var roads: Array = [] # ทางออก: พื้นต้องตามไปด้วย
	for lane: Array in b.lanes:
		var from: Vector2 = track.cells[lane[0]].pos
		var to: Vector2 = track.cells[lane[-1]].pos
		for k in range(1, lane.size() - 1):
			track.cells[lane[k]].pos = from.lerp(to, k / float(lane.size() - 1))
		roads.append([from, to])
	for key: Vector2i in track._paths: # เส้นเดินของช่องที่ย้าย
		if key.x > key.y:
			continue
		var moved: bool = b.tiles.has(key.x) or b.tiles.has(key.y) or b.lanes.any(func(l: Array) -> bool: return l.has(key.x) and l.has(key.y))
		if not moved:
			continue
		var line := PackedVector2Array([track.cells[key.x].pos])
		var bend: Array = b.bends.get(key, [])
		if b.bends.has(Vector2i(key.y, key.x)):
			bend = b.bends[Vector2i(key.y, key.x)].duplicate()
			bend.reverse()
		for p: Vector2 in bend:
			line.append(to_map(place, p))
		line.append(track.cells[key.y].pos)
		track._paths[key] = line
		var back := line.duplicate()
		back.reverse()
		track._paths[Vector2i(key.y, key.x)] = back
	_carve(b, area, map, roads)


## พื้นเดิมของพื้นที่นี้หายไป เหลือตัวด่านกับทางออก · ของที่ขวางถูกเอาออก
static func _carve(b: Dictionary, area: String, map: PlanetMap, roads: Array) -> void:
	var d: Dictionary = map._data.areas[area]
	var rect := Rect2(b.at + b.rect.position * SCALE, b.rect.size * SCALE)
	var i := 0
	for y in map.size.y:
		for x in map.size.x:
			var p := map.origin + Vector2(x, y)
			var road := 1e9
			for r: Array in roads:
				road = minf(road, p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[0], r[1])) - float(map._data.neck))
			var f := map.field[i]
			f = maxf(f, float(d.r) + 5.0 - p.distance_to(d.at)) # ลบวงเดิม
			if road < 1.5 and road < f:
				map.zone[i] = PlanetMap.LINK
			f = minf(f, road)
			if rect.has_point(p):
				f = -4.0
				map.zone[i] = map._data.areas.keys().find(area)
			map.field[i] = f
			i += 1
	var clear := func(p: Vector2, r: float) -> bool: # พ้นจากด่านและทางออก
		return not rect.grow(r + 0.6).has_point(p) and roads.all(func(l: Array) -> bool: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[0], l[1])) > r + 0.9)
	map.props = map.props.filter(func(q: Dictionary) -> bool: return q.area != area and clear.call(q.at, 0.9))
	for k: Vector2i in map._bumps:
		map._bumps[k] = map._bumps[k].filter(func(q: Array) -> bool: return clear.call(q[0], q[1]))
