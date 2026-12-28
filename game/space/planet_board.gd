class_name PlanetBoard
## ผังช่องแบบกระดานแถว (skill octopath-stage-look) ของทุกพื้นที่บนดาว: ย้ายตำแหน่งช่องอย่างเดียว เลขช่อง เส้นเชื่อม และจุดของเคสเหมือนเดิม
##   PlanetTrack.build() เรียก PlanetBoard.apply(map, track) ให้เองเป็นขั้นสุดท้าย -> track.boards[พื้นที่], track.roads
## พิกัดเป็น "หน่วยของด่าน" (ตัวละครสูง 2.1 หน่วย, x ขวา, z เข้าหากล้อง) · เมตรในดาว = at + พิกัด * SCALE
##
## โครงเดียวกันทุกด่าน:  แถวหน้า (z 3) · ทางตัดผ่านคนให้เคสตรงกลาง ข้ามร่องที่ x = mid · แถวหลัง (z -7, สูง +1)
##   ปลายสองข้าง: บันไดขึ้นเนิน (z -1) แล้วข้ามร่องไปแถวหลัง
## ผังที่จัดเองอยู่ใน HAND ที่เหลือ _lay() จัดให้จากวงของ PlanetTrack · ความสูงพื้นและภาพ: world/planet/stage_area.gd

const SCALE := 1.104 / 2.1 # ตัวละครในเกมสูง 1.104 เมตร (40 พิกเซล)
const STEP := 2.5 # ช่องแถวหน้าห่างกัน
const STAND := {"s": Vector2(-1.25, -0.85), "c": Vector2(-1.1, -1.25), "giver": Vector2(1.15, -0.85), "den": Vector2(0.0, -2.0)} # ของ/คนยืนตรงไหนของช่อง

## tiles = เลขช่อง -> ตำแหน่ง · bends = จุดเลี้ยวระหว่างสองช่อง · spots = ของ/คนที่ยืนข้างช่อง
## mid = x ของทางข้ามกลาง · left/right = {stair, bridge, edge (ขอบเนิน)} · exits = ช่อง -> จุดที่ถนนออกจากด่าน
const HAND := {
	"brume.skimmer": {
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
		"mid": -1.8, "left": {"stair": -8.45, "bridge": -10.4, "edge": -7.1}, "right": {"stair": 9.5, "bridge": 10.0, "edge": 7.7},
		"exits": {133: [Vector2(-19.0, 3.0)], 155: [Vector2(20.0, -8.2)], 144: [Vector2(20.0, -11.6)]},
	},
}


static func to_map(at: Vector2, p: Vector2) -> Vector2:
	return at + p * SCALE


static func to_board(at: Vector2, p: Vector2) -> Vector2:
	return (p - at) / SCALE


## กลางด่านของพื้นที่นี้ (เมตร)
static func origin(planet: String, area: String) -> Vector2:
	return PlanetData.areas(planet)[area].at + Vector2(0, -2)


static func apply(map: PlanetMap, track: PlanetTrack) -> void:
	var shapes := {}
	for a: String in map.spots:
		if not HAND.has(map.id + "." + a):
			shapes[a] = _shape(a, map, track)
	var inside := {} # ช่องของด่าน -> พื้นที่
	for a: String in map.spots:
		var own: Array = HAND[map.id + "." + a].tiles.keys() if not shapes.has(a) else shapes[a].ring + shapes[a].chain
		for i: int in own:
			inside[i] = a
			track.cells[i].area = a
	var lanes := _lanes(track, inside, shapes)
	for a: String in map.spots:
		var b: Dictionary = _lay(a, map, track, shapes[a], lanes) if shapes.has(a) else HAND[map.id + "." + a].duplicate(true)
		b["at"] = origin(map.id, a)
		track.boards[a] = b
		for i: int in b.tiles:
			track.cells[i].pos = to_map(b.at, b.tiles[i])
			track.cells[i].area = a
		for s: String in b.spots:
			map.spots[a][s] = to_map(b.at, b.spots[s])
	map.start = track.cells[0].pos
	var home: Dictionary = track.boards[map._data.home]
	map.ship = to_map(home.at, Vector2(clampf(home.tiles[0].x, -4.0, 4.0), -12.6)) # ยานจอดบนชั้นหลัง ขึ้นยานที่ช่อง 0
	for l: Dictionary in lanes:
		_road(l, track, inside)
	_paths(track, inside)
	_field(map, track)


# ================================================================ อ่านรูปร่างจากกราฟเดิม
## ring = ช่องบนวง (เรียงตามมุมเดิม) · chain = ช่องทางตัดจากวงถึงวง (ไม่รวมปลาย) · ends = [ปลายแรก, ปลายหลัง] · extra = ทางลัดในพื้นที่ [[ช่อง...], ต้น, ปลาย]
static func _shape(a: String, map: PlanetMap, track: PlanetTrack) -> Dictionary:
	var mid: Vector2 = map._data.areas[a].at
	var giver: int = track.spots["giver." + a]
	var stops: Array = []
	for s: String in map.spots[a]:
		if s != "giver":
			var kind := s.rstrip("0123456789")
			stops.append(track.spots["%s.%s" % [kind, a] + ("" if kind == s else "." + s.trim_prefix(kind))])
	stops.sort_custom(func(p: int, q: int) -> bool: return (track.cells[p].pos - mid).angle() < (track.cells[q].pos - mid).angle())
	var ring: Array = []
	for i in stops.size():
		for c: int in _walk(track, stops[i], [stops[(i + 1) % stops.size()]], [giver], a).slice(0, -1):
			if not ring.has(c):
				ring.append(c)
	var arms: Array = []
	for n: int in track.cells[giver].links:
		arms.append([n] if ring.has(n) else _walk(track, n, ring, [giver], a))
	var best := [0, 1]
	var far := -1
	for i in arms.size():
		for k in i:
			var gap: int = absi(ring.find(arms[i][-1]) - ring.find(arms[k][-1]))
			gap = mini(gap, ring.size() - gap)
			if gap > far:
				far = gap
				best = [k, i]
	var one: Array = arms[best[0]].duplicate()
	one.reverse()
	var all: Array = one + [giver] + arms[best[1]]
	return {"ring": ring, "chain": all.slice(1, -1), "ends": [all[0], all[-1]], "giver": giver, "extra": []}


## ทางสั้นสุดจากช่อง from ถึงช่องใดใน goals โดยไม่ผ่าน shut (อยู่ในพื้นที่เดียว)
static func _walk(track: PlanetTrack, from: int, goals: Array, shut: Array, area: String) -> Array:
	var back := {from: -1}
	var line := [from]
	while not line.is_empty():
		var c: int = line.pop_front()
		if goals.has(c) and c != from:
			var out: Array = []
			while c >= 0:
				out.push_front(c)
				c = back[c]
			return out
		for n: int in track.cells[c].links:
			if not back.has(n) and not shut.has(n) and (area == "" or track.cells[n].area == area):
				back[n] = c
				line.append(n)
	return [from]


## ช่องนอกด่านจับเป็นก้อน: ถนนระหว่างพื้นที่ {"cells", "tips": [ช่องของด่านที่ต่ออยู่]} · ก้อนที่อยู่ในพื้นที่เดียว = ทางลัด (ใส่ใน shapes)
static func _lanes(track: PlanetTrack, inside: Dictionary, shapes: Dictionary) -> Array:
	var seen := {}
	var out: Array = []
	for i in track.cells.size():
		if inside.has(i) or seen.has(i):
			continue
		var cells: Array = []
		var tips: Array = []
		var line := [i]
		seen[i] = true
		while not line.is_empty():
			var c: int = line.pop_front()
			cells.append(c)
			for n: int in track.cells[c].links:
				if inside.has(n):
					tips.append(n)
				elif not seen.has(n):
					seen[n] = true
					line.append(n)
		var a: String = inside[tips[0]]
		if tips.all(func(t: int) -> bool: return inside[t] == a):
			var way := _walk(track, cells[0], tips, [], "")
			var first: int = way[-1]
			var rest: Array = tips.filter(func(t: int) -> bool: return t != first)
			var run: Array = _between(track, first, rest[0], cells)
			shapes[a].extra.append([run, first, rest[0]])
			for c: int in cells:
				inside[c] = a
		else:
			out.append({"cells": cells, "tips": tips})
	return out


## ช่องในก้อนที่คั่นระหว่างช่อง a กับ b
static func _between(track: PlanetTrack, a: int, b: int, cells: Array) -> Array:
	var shut: Array = range(track.cells.size()).filter(func(i: int) -> bool: return not cells.has(i) and i != a and i != b)
	return _walk(track, a, [b], shut + (track.cells[a].links as Array).filter(func(n: int) -> bool: return n == b), "").slice(1, -1)


# ================================================================ จัดแถว
static func _lay(area: String, map: PlanetMap, track: PlanetTrack, s: Dictionary, lanes: Array) -> Dictionary:
	var mid: Vector2 = map._data.areas[area].at
	var out_at := {} # ช่องที่มีถนนออก -> ทิศไปพื้นที่ปลายทาง
	for l: Dictionary in lanes:
		for t: int in l.tips:
			if track.cells[t].area == area:
				for u: int in l.tips:
					if track.cells[u].area != area:
						out_at[t] = (PlanetData.areas(map.id)[track.cells[u].area].at - mid).normalized()
	var best := {}
	var least := 1e9
	for flip in 2:
		var front: int = s.ends[flip]
		var back: int = s.ends[1 - flip]
		var chain: Array = s.chain.duplicate()
		if flip:
			chain.reverse()
		var n: int = s.ring.size()
		var from: int = s.ring.find(front)
		var arcs: Array = [[], []] # จากช่องหน้าไปช่องหลัง สองทาง
		for side in 2:
			var i: int = from
			while true:
				i = (i + (1 if side else -1) + n) % n
				if s.ring[i] == back:
					break
				arcs[side].append(s.ring[i])
		for swap in 2:
			var left: Array = arcs[swap]
			var right: Array = arcs[1 - swap]
			for lb in [1, 2]:
				for rb in [1, 2]:
					for lf in range(1, left.size() - lb):
						if absi(lf - (left.size() - lb - lf)) > 5:
							continue
						for rf in range(1, right.size() - rb):
							if absi(rf - (right.size() - rb - rf)) > 5:
								continue
							for cross in 3: # 0 = ช่องสุดท้ายอยู่บนสะพาน, 1 = ไม่มีช่องบนสะพาน, 2 = ช่องสุดท้ายอยู่ฝั่งหลังแล้ว
								for lean: float in [-1.0, 1.0]:
									if cross == 0 and chain.size() < 2 or cross == 2 and chain.size() < 2:
										continue
									var b := _place(front, back, chain, left, right, lf, lb, rf, rb, cross, lean, s.extra)
									if b.is_empty():
										continue
									var cost := _cost(b, s, track, mid, out_at, least)
									if cost < least:
										least = cost
										best = b
	if best.is_empty():
		push_error("no row layout for %s: %s" % [area, s])
	best["cost"] = least
	var spots := {}
	for name: String in map.spots[area]:
		var kind := name.rstrip("0123456789")
		var cell: int = track.spots["%s.%s" % [kind, area] + ("" if kind == name else "." + name.trim_prefix(kind))]
		var p: Vector2 = best.tiles[cell]
		var off: Vector2 = STAND[kind]
		match best.rows[cell]:
			"bridge": # ของวางบนฝั่ง ไม่ลอยเหนือร่อง
				spots[name] = Vector2(p.x + (1.7 if p.x < best.mid else -1.7), -6.9 if absf(p.x - best.mid) > 1.0 else -1.6)
				continue
			"mound":
				off.x = absf(off.x) * signf(p.x)
			"chain":
				if kind != "giver":
					off.x = absf(off.x) * signf(p.x - best.mid if absf(p.x - best.mid) > 0.1 else 1.0)
				elif best.lean > 0.0: # คนให้เคสยืนฝั่งที่ทางไม่ผ่าน
					off.x = -off.x
		spots[name] = p + off
	best["spots"] = spots
	return best


static func _place(front: int, back: int, chain: Array, left: Array, right: Array, lf: int, lb: int, rf: int, rb: int, cross: int, lean: float, extra: Array) -> Dictionary:
	var pre: Array = chain.duplicate()
	var on := -1
	var post := -1
	if cross == 2:
		post = pre.pop_back()
	elif cross == 0:
		on = pre.pop_back()
	var tiles := {}
	var rows := {}
	var bends := {}
	var fx := lean * maxf(0.0, pre.size() - 2.0) * 2.6 # ช่องหน้าเยื้องจากสะพาน ทางตัดจะได้ไม่เบียด
	tiles[front] = Vector2(fx, 3.1)
	rows[front] = "front"
	for i in pre.size():
		var t := i / maxf(1.0, pre.size() - 1.0) if pre.size() > 1 else 0.6
		tiles[pre[i]] = Vector2(lerpf(fx, 0.0, t), lerpf(0.9, -1.35, t))
		rows[pre[i]] = "chain"
	if on >= 0:
		tiles[on] = Vector2(0, -3.95)
		rows[on] = "bridge"
	if post >= 0:
		tiles[post] = Vector2(0, -6.9)
		rows[post] = "back"
	tiles[back] = Vector2(0, -7.0 if post < 0 else -9.3)
	rows[back] = "back"
	var last: int = on if on >= 0 else pre[-1] if not pre.is_empty() else front
	var next: int = post if post >= 0 else back
	if on >= 0:
		bends[Vector2i(pre[-1] if not pre.is_empty() else front, on)] = [Vector2(0, -1.8)]
		bends[Vector2i(on, next)] = [Vector2(0, -6.0)]
	else:
		bends[Vector2i(last, next)] = [Vector2(0, -1.8), Vector2(0, -6.0)]
	var sides: Array = []
	for d: Array in [[left, lf, lb, -1.0], [right, rf, rb, 1.0]]:
		var list: Array = d[0]
		var dir: float = d[3]
		var many: int = list.size() - int(d[1]) - int(d[2])
		var reach := maxf(fx * dir + int(d[1]) * STEP, maxf(fx * dir + 4.2, 4.4)) # บันไดอยู่ปลายแถวหน้า พ้นทางตัด
		reach = maxf(reach, many * 2.15 - 0.9)
		var gap: float = (reach - fx * dir) / int(d[1])
		if gap > 4.6:
			return {}
		for i in int(d[1]):
			tiles[list[i]] = Vector2(fx + dir * gap * (i + 1), 3.2 + 0.42 * sin((i + 1) * 1.35 + dir))
			rows[list[i]] = "front"
		var stair := dir * (reach + 0.35)
		var bridge := dir * (reach + 0.9)
		var foot: int = list[int(d[1]) - 1]
		var hill: int = list[int(d[1])]
		tiles[foot] = Vector2(tiles[foot].x, 3.55)
		tiles[hill] = Vector2(stair + dir * 0.1, -0.95)
		rows[hill] = "mound"
		bends[Vector2i(foot, hill)] = [Vector2(stair, 2.6), Vector2(stair, 0.9)]
		var up := hill
		if int(d[2]) == 2:
			up = list[int(d[1]) + 1]
			tiles[up] = Vector2(bridge, -4.05)
			rows[up] = "bridge"
			bends[Vector2i(hill, up)] = [Vector2(bridge, -2.1)]
		var wide := minf(2.7, (reach + 1.4) / many)
		for i in many:
			var c: int = list[list.size() - 1 - i]
			tiles[c] = Vector2(dir * wide * (i + 1), -7.2 + 0.4 * sin(i * 1.7 + dir))
			rows[c] = "back"
		var land: int = list[list.size() - many]
		bends[Vector2i(up, land)] = [Vector2(bridge, -6.1)] if int(d[2]) == 2 else [Vector2(bridge, -2.1), Vector2(bridge, -6.1)]
		sides.append({"stair": stair, "bridge": bridge, "edge": stair - dir * 1.75})
	for e: Array in extra: # ทางลัด: หน้าร่อง ระหว่างสองปลาย
		for i in e[0].size():
			var k: float = (i + 1.0) / (e[0].size() + 1.0)
			var p: Vector2 = tiles[e[1]].lerp(tiles[e[2]], k)
			if p.y > -5.0:
				p.y = clampf(p.y, -1.4, 0.95)
			tiles[e[0][i]] = p
			rows[e[0][i]] = "chain"
	var shift: float = (sides[0].stair + sides[1].stair) * -0.5
	for i: int in tiles:
		tiles[i] += Vector2(shift, 0)
	for k: Vector2i in bends:
		bends[k] = bends[k].map(func(p: Vector2) -> Vector2: return p + Vector2(shift, 0))
	for q: Dictionary in sides:
		for k: String in q:
			q[k] += shift
	return {"tiles": tiles, "rows": rows, "bends": bends, "mid": shift, "left": sides[0], "right": sides[1], "lean": lean, "exits": {}}


static func _cost(b: Dictionary, s: Dictionary, track: PlanetTrack, mid: Vector2, out_at: Dictionary, least: float) -> float:
	var cost := 0.0
	var wide: float = b.right.stair
	for i: int in b.tiles:
		var p: Vector2 = b.tiles[i]
		var was: Vector2 = (track.cells[i].pos - mid) / 13.0
		cost += (was - Vector2(p.x / wide, (p.y + 2.0) / 5.5)).length() * 10.0 / b.tiles.size()
		var spot: String = track.cells[i].spot
		if spot != "" and b.rows[i] == "bridge":
			cost += 7.0 if i == s.giver else 1.6
		if spot.begins_with("den") and b.rows[i] != "back":
			cost += 6.0
		if spot == "ship" and b.rows[i] != "back":
			cost += 1.5
	if cost >= least:
		return cost
	var all := PackedVector2Array(b.tiles.values())
	for i in all.size():
		for k in i:
			var d := all[i].distance_squared_to(all[k])
			if d < 1.75 * 1.75:
				cost += (1.9 - sqrt(d)) * 30.0
		if cost >= least:
			return cost
	if s.giver in b.rows and b.rows[s.giver] == "back":
		cost += 1.0
	for i: int in out_at:
		var to: Vector2 = out_at[i]
		var p: Vector2 = b.tiles[i]
		if b.rows[i] == "bridge":
			cost += 7.0
		elif b.rows[i] == "back":
			cost += 9.0 * maxf(0.0, to.y - 0.15) + 1.5 * maxf(0.0, -to.x * p.x / wide)
		else:
			cost += 12.0 * maxf(0.0, -to.y - 0.15) + 2.5 * maxf(0.0, -to.x * p.x / wide)
			if b.rows[i] == "front" and absf(p.x) < wide - 1.0:
				cost += 1.0
	for e: Array in s.extra:
		if b.rows[e[1]] == "back" or b.rows[e[2]] == "back":
			cost += 20.0
	if b.rows.values().count("bridge") < 3:
		cost += 0.4
	return cost


# ================================================================ ถนนระหว่างด่าน
## ทางออกที่เป็นไปได้ของช่องนี้ (จุดเลี้ยวในหน่วยของด่าน จุดสุดท้ายพ้นด่านแล้ว)
static func _ways_out(b: Dictionary, cell: int) -> Array:
	if b.exits.has(cell):
		return [b.exits[cell]]
	var p: Vector2 = b.tiles[cell]
	var side := signf(p.x - (b.left.stair + b.right.stair) * 0.5)
	var end: float = (b.right.bridge if side > 0.0 else b.left.bridge) + side * 7.0
	match b.rows[cell]:
		"front":
			var foot := absf(p.x - (b.right.stair if side > 0.0 else b.left.stair)) < 1.0
			return [[Vector2(p.x, 5.2), Vector2(p.x, 9.0)]] + ([[Vector2(end, p.y)]] if foot else [])
		"back":
			return [[Vector2(p.x, -9.0), Vector2(p.x, -14.0)], [Vector2(p.x + side * 1.6, -9.6), Vector2(end, -9.8)]]
	return [[Vector2(end, p.y - 0.4)]]


static func _road(l: Dictionary, track: PlanetTrack, inside: Dictionary) -> void:
	var a: int = l.tips[0]
	var b := -1
	for t: int in l.tips:
		if inside[t] != inside[a] and b < 0:
			b = t
	var run := _between(track, a, b, l.cells)
	var best := PackedVector2Array()
	var least := 1e9
	for one: Array in _ways_out(track.boards[inside[a]], a):
		for two: Array in _ways_out(track.boards[inside[b]], b):
			var line := PackedVector2Array([track.cells[a].pos])
			for p: Vector2 in one:
				line.append(to_map(track.boards[inside[a]].at, p))
			for i in range(two.size() - 1, -1, -1):
				line.append(to_map(track.boards[inside[b]].at, two[i]))
			line.append(track.cells[b].pos)
			var cost := SpaceLanes.length(line) + _bump_cost(line, track)
			if cost < least:
				least = cost
				best = line
	best = _round(best)
	_spread(run, best, track)
	track.roads.append({"line": best, "from": inside[a], "to": inside[b], "tips": [a, b], "run": [a] + run + [b]})
	for t: int in l.tips: # ทางที่แยกจากถนนไปอีกช่องของด่านเดียวกัน
		if t == a or t == b:
			continue
		var part := _walk(track, t, run, range(track.cells.size()).filter(func(i: int) -> bool: return not l.cells.has(i) and i != t), "")
		var fork: int = part[-1]
		var way: Array = _ways_out(track.boards[inside[t]], t)
		way.sort_custom(func(p: Array, q: Array) -> bool: return to_map(track.boards[inside[t]].at, p[-1]).distance_to(track.cells[fork].pos) < to_map(track.boards[inside[t]].at, q[-1]).distance_to(track.cells[fork].pos))
		var line := PackedVector2Array([track.cells[t].pos])
		for p: Vector2 in way[0]:
			line.append(to_map(track.boards[inside[t]].at, p))
		line.append(track.cells[fork].pos)
		line = _round(line)
		_spread(part.slice(1, -1), line, track)
		track.roads.append({"line": line, "from": inside[t], "to": "", "tips": [t, fork], "run": part})


## ถนนที่ผ่านกลางด่านอื่น = แพงมาก
static func _bump_cost(line: PackedVector2Array, track: PlanetTrack) -> float:
	var cost := 0.0
	for k in range(1, line.size() - 2):
		for a: String in track.boards:
			var b: Dictionary = track.boards[a]
			for i in 21:
				var p := to_board(b.at, line[k].lerp(line[k + 1], i / 20.0))
				if p.x > b.left.bridge - 5.0 and p.x < b.right.bridge + 5.0 and p.y > -12.5 and p.y < 7.5:
					cost += 6.0
	return cost


## มุมโค้งมน
static func _round(line: PackedVector2Array) -> PackedVector2Array:
	for go in 2:
		var out := PackedVector2Array([line[0]])
		for i in range(1, line.size() - 1):
			var cut_a := minf(0.3, 2.4 / maxf(line[i].distance_to(line[i - 1]), 0.1))
			var cut_b := minf(0.3, 2.4 / maxf(line[i].distance_to(line[i + 1]), 0.1))
			out.append(line[i].lerp(line[i - 1], cut_a))
			out.append(line[i].lerp(line[i + 1], cut_b))
		out.append(line[-1])
		line = out
	return line


static func _spread(run: Array, line: PackedVector2Array, track: PlanetTrack) -> void:
	var total := SpaceLanes.length(line)
	for i in run.size():
		track.cells[run[i]].pos = SpaceLanes.along(line, total * (i + 1.0) / (run.size() + 1.0))
		track.cells[run[i]].area = ""


## เส้นเดินของทุกคู่ช่อง
static func _paths(track: PlanetTrack, inside: Dictionary) -> void:
	for key: Vector2i in track._paths:
		if key.x > key.y:
			continue
		var line := PackedVector2Array([track.cells[key.x].pos])
		if inside.has(key.x) and inside.get(key.x) == inside.get(key.y):
			var b: Dictionary = track.boards[inside[key.x]]
			var back := Vector2i(key.y, key.x)
			var bend: Array = b.bends.get(key, []).duplicate()
			if b.bends.has(back):
				bend = b.bends[back].duplicate()
				bend.reverse()
			for p: Vector2 in bend:
				line.append(to_map(b.at, p))
		else:
			for r: Dictionary in track.roads:
				var i: int = r.run.find(key.x)
				var k: int = r.run.find(key.y)
				if i >= 0 and k >= 0 and absi(i - k) == 1:
					var total := SpaceLanes.length(r.line)
					var n: int = r.run.size() - 1
					for j in range(1, 6):
						line.append(SpaceLanes.along(r.line, total * lerpf(i, k, j / 6.0) / n))
		line.append(track.cells[key.y].pos)
		track._paths[key] = line
		var rev := line.duplicate()
		rev.reverse()
		track._paths[Vector2i(key.y, key.x)] = rev


# ================================================================ พื้นที่เดินได้ (แผนที่ย่อ)
static func _field(map: PlanetMap, track: PlanetTrack) -> void:
	map.props.clear()
	map._bumps.clear()
	var names: Array = map._data.areas.keys()
	map.field.fill(12.0)
	for a: String in track.boards:
		var b: Dictionary = track.boards[a]
		var lo := to_map(b.at, Vector2(b.left.bridge - 5.0, -13.0))
		var hi := to_map(b.at, Vector2(b.right.bridge + 5.0, 8.0))
		_stamp(map, Rect2(lo, hi - lo).grow(6.0), func(p: Vector2) -> float:
			var q := (p - (lo + hi) * 0.5).abs() - (hi - lo) * 0.5
			return maxf(q.x, q.y) + map._noise.get_noise_2d(p.x * 3.0, p.y * 3.0) * 1.2, names.find(a))
	for r: Dictionary in track.roads:
		for k in r.line.size() - 1:
			var s: Vector2 = r.line[k]
			var e: Vector2 = r.line[k + 1]
			_stamp(map, Rect2(s, Vector2.ZERO).expand(e).grow(8.0), func(p: Vector2) -> float:
				return p.distance_to(Geometry2D.get_closest_point_to_segment(p, s, e)) - 1.9, PlanetMap.LINK)


static func _stamp(map: PlanetMap, box: Rect2, far: Callable, zone: int) -> void:
	var lo := map._cell(box.position)
	var hi := map._cell(box.end)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var i := y * map.size.x + x
			var d: float = far.call(map.origin + Vector2(x, y))
			if d < map.field[i]:
				map.field[i] = d
				map.zone[i] = zone
