extends SceneTree
## Unit test ของดาวที่เดินสำรวจได้ (ข้อมูล ผัง เคส เซฟ):  Godot --headless --path . --script res://tests/planet_tests.gd

var _passed := 0
var _failed := 0


func _init() -> void:
	_data()
	for id: String in PlanetData.PLANETS:
		_map(id)
	_cases()
	_repair()
	_save()
	print("\nPlanet tests: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		print("  FAIL %s" % what)


func _data() -> void:
	print("- data")
	for place: String in SpaceData.PLACES: # ดาวทุกดวงบนแผนที่อวกาศลงไปเดินได้
		check(not SpaceKit.PLANETS.has(place) or PlanetData.has(place), "%s is a planet you can land on" % place)
	for id: String in PlanetData.PLANETS:
		var d: Dictionary = PlanetData.PLANETS[id]
		check(d.areas.size() >= 5 and d.areas.has(d.home), "%s has five areas" % id)
		check(d.half.x * d.half.y * 4.0 > 15000.0, "%s is a large map" % id)
		var kinds := {}
		for a: String in d.areas:
			var c: Dictionary = d.areas[a].case
			kinds[c.kind] = true
			check(PlanetData.KINDS.has(c.kind) and ResourceLoader.exists("res://ui/icons/%s.png" % PlanetData.KINDS[c.kind].icon), "%s.%s has a known kind of case" % [id, a])
			check(c.n >= 1 and c.n <= PlanetMap.SPOTS and c.gold > 0 and c.exp > 0, "%s.%s: numbers make sense" % [id, a])
			check(GameData.JOBS.has(c.face), "%s.%s: the client has a face" % [id, a])
			if c.has("foe") or c.has("guard"):
				check(GameData.MONSTERS.has(c.get("foe", c.get("guard"))), "%s.%s: the monster exists" % [id, a])
			if c.has("item"):
				check(GameData.ITEMS.has(c.item), "%s.%s: the item exists" % [id, a])
			if c.kind == "repair":
				check(c.names.size() == c.n and c.ask.count("%s") == 1, "%s.%s: every machine has a name" % [id, a])
			for q: Array in d.areas[a].scenery + d.areas[a].get("big", []):
				check(PlanetLook.art(q[0]) != "", "%s.%s: art for %s" % [id, a, q[0]])
			check(PlanetLook.AREAS[id].has(a), "%s.%s has its own colours" % [id, a])
		check(kinds.size() == PlanetData.KINDS.size(), "%s has every kind of case" % id)
		for l: Array in d.links:
			check(d.areas.has(l[0]) and d.areas.has(l[1]), "%s: links join real areas" % id)
		for f: String in d.foes:
			check(GameData.MONSTERS.has(f), "%s: %s exists" % [id, f])


func _map(id: String) -> void:
	print("- map: ", id)
	var t := Time.get_ticks_msec()
	var m := PlanetMap.new()
	m.build(id)
	print("  built in %d ms, %d things" % [Time.get_ticks_msec() - t, m.props.size()])
	var again := PlanetMap.new()
	again.build(id)
	check(again.spots == m.spots and again.props == m.props, "%s looks the same every visit" % id)
	check(not m.solid(m.start), "%s: you can stand where you land" % id)
	for a: String in m.spots:
		var seen: Array[Vector2] = []
		for s: String in m.spots[a]:
			var at: Vector2 = m.spots[a][s]
			check(not m.solid(at), "%s.%s %s is on open ground" % [id, a, s])
			check(m.area_at(at) == a, "%s.%s %s is inside its area" % [id, a, s])
			var way := m.path(m.start, at)
			check(not way.is_empty() and way[-1].distance_to(at) < 0.6, "%s.%s %s can be reached on foot" % [id, a, s])
			var ok := true
			var from := m.start
			for p in way:
				ok = ok and m._clear(from, p)
				from = p
			check(ok, "%s.%s %s: the way there is clear" % [id, a, s])
			for other in seen:
				check(other.distance_to(at) > 1.8, "%s.%s %s is not on top of something else" % [id, a, s])
			seen.append(at)
	var track := PlanetTrack.new()
	track.build(m)
	var twin := PlanetTrack.new()
	twin.build(again)
	check(twin.cells == track.cells, "%s: the track is the same every visit" % id)
	check(track.steps_from(0).size() == track.cells.size(), "%s: every tile can be reached" % id)
	print("  %d tiles, farthest %d" % [track.cells.size(), track.steps_from(0).values().max()])
	check(track.cells.size() > 90, "%s: a long track" % id)
	check(track.spots.size() == 1 + m.spots.values().reduce(func(n: int, s: Dictionary) -> int: return n + s.size(), 0), "%s: every spot has a tile" % id)
	for i in track.cells.size():
		var c: Dictionary = track.cells[i]
		if m.solid(c.pos) or c.links.is_empty():
			check(false, "%s: tile %d (%s) is open and leads on" % [id, i, c.spot])
		for n: int in c.links:
			var line := track.path(i, n)
			var clear := line[0].distance_to(c.pos) < 0.1 and line[-1].distance_to(track.cells[n].pos) < 0.1
			for k in range(1, line.size()):
				clear = clear and m._clear(line[k - 1], line[k])
			check(clear and SpaceLanes.length(line) < PlanetData.GAP * 3.0, "%s: tiles %d and %d join cleanly (%.1f m)" % [id, i, n, SpaceLanes.length(line)])
	var open := 0
	for v in m.field:
		open += 1 if v < -0.35 else 0
	# ด่านแถว: เดินตามช่องอย่างเดียว พื้นที่จึงเล็กกว่าดาวแบบเดินอิสระเดิม
	check(open > 1200, "%s: %d square metres to walk on" % [id, open])
	_land(id, m, track)


## ผิวพื้นที่ commit ไว้ต้องตรงกับผังและสูตรปัจจุบัน (ไม่ตรง: รัน tools/bake_land.gd) และช่องต้องไม่ถูกพื้นบัง
func _land(id: String, m: PlanetMap, track: PlanetTrack) -> void:
	var g := PlanetGround.new()
	g.map = m
	g.track = track
	g.lay_out(PlanetLook.MOODS[id].has("sea"))
	var l := g.land
	check(track.boards.size() == m.spots.size() and g.areas.size() == m.spots.size(), "%s: every area is a stage" % id)
	var d: Resource = load(PlanetLand.file(id))
	var same: bool = d.get_meta("stamp") == l.stamp(track)
	check(same, "%s: the baked land matches the layout (run tools/bake_land.gd)" % id)
	if same:
		var img := Image.create_from_data(d.get_meta("size").x, d.get_meta("size").y, false, Image.FORMAT_RGH, d.get_meta("tall"))
		var off := 0
		for i in 600:
			var x := (i * 7919) % img.get_width()
			var y := (i * 104729) % img.get_height()
			var p := l.box.position + Vector2(x, y) / PlanetLand.RES
			off += 1 if absf(img.get_pixel(x, y).r - l.at(p.x, p.y)) > 0.35 else 0
		check(off < 12, "%s: the baked land matches the formula (%d of 600 off, run tools/bake_land.gd)" % [id, off])
	for i in track.cells.size():
		var p: Vector2 = track.cells[i].pos / PlanetBoard.SCALE
		var y := l.floor_y(p.x, p.y)
		for k in range(1, 20): # ไล่ไปหากล้องตามเส้นสายตา 25 องศา
			if l.at(p.x, p.y + k) > y + 0.4 + k * tan(deg_to_rad(StageCamera.PITCH)):
				check(false, "%s: the ground hides tile %d" % [id, i])
				break
	g.free()


func _cases() -> void:
	print("- cases")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for planet: String in PlanetData.PLANETS:
		var ship := ShipState.new()
		var p := PlayerStats.new()
		var bonus := {}
		for id: String in PlanetData.cases(planet):
			var d := PlanetData.case_data(id)
			check(PlanetCases.status(ship, id, 1) == "new" and PlanetCases.mark(ship, id, 0, 1) == "", "%s: nothing counts before you take the case" % id)
			PlanetCases.start(ship, id)
			check(PlanetCases.status(ship, id, 1) == "active" and PlanetCases.finish(ship, p, id, 1, rng).is_empty(), "%s: no reward yet" % id)
			for i: int in PlanetCases.order(ship, id):
				check(PlanetCases.goal_text(ship, id, 1) != "", "%s: tells you what to do" % id)
				check(PlanetCases.mark(ship, id, i, 1) == "ok" and PlanetCases.mark(ship, id, i, 1) == "", "%s: each goal counts once" % id)
			check(PlanetCases.status(ship, id, 1) == "ready", "%s can be completed" % id)
			var gold := p.gold
			var got := PlanetCases.finish(ship, p, id, 1, rng)
			check(got.gold == d.gold and p.gold >= gold + d.gold and got.scrap > 0, "%s pays" % id)
			check((got.gear != "") == d.get("gear", false), "%s: gear only from the big ones" % id)
			check(PlanetCases.status(ship, id, 1 + PlanetData.CASE_DAYS - 1) == "done" and PlanetCases.status(ship, id, 1 + PlanetData.CASE_DAYS) == "new", "%s comes back later" % id)
			if not got.bonus.is_empty():
				bonus = got.bonus
				check(PlanetCases.cleared(ship, planet) == PlanetData.cases(planet).size(), "%s: the bonus waits for the last case" % planet)
		check(bonus.get("module", "") != "", "%s: finishing everything gives a ship module" % planet)
		var first: String = PlanetData.cases(planet).keys()[0]
		PlanetCases.start(ship, first)
		for i: int in PlanetCases.order(ship, first):
			PlanetCases.mark(ship, first, i, 9)
		var second := PlanetCases.finish(ship, p, first, 9, rng)
		check(second.gold < PlanetData.case_data(first).gold and second.bonus.is_empty(), "%s: a repeat pays less" % first)


func _repair() -> void:
	print("- repair order")
	var ship := ShipState.new()
	var id := "ashara.glass"
	PlanetCases.start(ship, id)
	var order := PlanetCases.order(ship, id)
	check(PlanetCases.mark(ship, id, order[0], 1) == "ok", "the first one is right")
	check(PlanetCases.mark(ship, id, order[2], 1) == "wrong" and PlanetCases.got(ship, id).is_empty(), "a wrong one resets the line")
	var d := PlanetData.case_data(id)
	check(PlanetCases.ask_text(ship, id).contains("%s, %s" % [d.names[order[0]], d.names[order[1]]]), "the client tells you the order")


func _save() -> void:
	print("- save")
	var ship := ShipState.new()
	PlanetCases.start(ship, "ashara.flats")
	PlanetCases.mark(ship, "ashara.flats", 2, 1)
	PlanetCases.start(ship, "ashara.oasis")
	PlanetCases.mark(ship, "ashara.oasis", 0, 1)
	var data: Dictionary = JSON.parse_string(JSON.stringify(ship.to_dict()))
	data.cases["nowhere.at_all"] = {"on": true}
	data.cases["ashara.quarter"] = {"on": true, "got": [0, 0, 99], "times": -3}
	var back := ShipState.new()
	back.from_dict(data)
	check(PlanetCases.got(back, "ashara.flats") == [2] and PlanetCases.mark(back, "ashara.flats", 2, 1) == "", "progress survives a save")
	check(not back.cases.has("nowhere.at_all") and PlanetCases.got(back, "ashara.quarter") == [0], "broken entries are dropped")
	PlanetCases.leave(back, "ashara")
	check(PlanetCases.got(back, "ashara.oasis").is_empty() and PlanetCases.got(back, "ashara.flats") == [2], "the person you were leading goes back when you take off")
	var old := ship.to_dict()
	old.erase("cases")
	back.from_dict(old)
	check(back.cases.is_empty(), "older saves start with no cases")
