extends SceneTree
## เล่นทุกเคสของทุกดาวในหน้าจริง (PlanetVisit) แบบอัตโนมัติ: ฉากต่อสู้ใช้ผลที่กำหนดไว้ ไม่แตะเซฟ
##   Godot --headless --path . --script res://tests/planet_play_tests.gd

var _pass := 0
var _fail := 0
var _rng := RandomNumberGenerator.new()
var _turns := 0
var _asked := 0


class AutoDialogs extends Dialogs:
	var said: Array[String] = []
	var answers: Array[int] = [] # คำตอบที่เตรียมไว้ (หมด = ข้อแรก)

	func message(text: String) -> void:
		said.append(text)

	func choose(text: String, options: Array) -> int:
		said.append(text)
		assert(options.size() > 1)
		return answers.pop_front() if not answers.is_empty() else 0


class FastVisit extends PlanetVisit:
	var result := "win"
	var fights: Array[String] = []

	func _duel(foe: String, place: String, scale: Dictionary) -> Dictionary:
		fights.append("%s@%s" % [foe, place])
		var s := CCBattle.create_battle(CCBridge.config(_p, foe, 1, {"scale": scale}))
		s.result = result
		if result == "lose":
			s.units[CCBattle.HERO].hp = 0
		return s


func check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		printerr("  FAIL: ", what)


func _initialize() -> void:
	_run()


func _run() -> void:
	Engine.time_scale = 12.0
	for id: String in PlanetData.PLANETS:
		await _planet(id)
	await _from_space()
	print("%d turns, %d choices" % [_turns, _asked])
	print("\n%d passed, %d failed" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)


## จากแผนที่อวกาศ: เลือกลงสำรวจ แล้วขึ้นบินกลับมาที่เดิม
func _from_space() -> void:
	print("- from the star map")
	var state := GameState.new()
	var d := AutoDialogs.new()
	var s := SpaceVisit.new()
	s.autosave = false
	state.ship.travel = "fly"
	state.ship.flying = true
	state.ship.pos = SpaceData.PLACES.palewick.pos + Vector2(0, 4)
	root.add_child(d)
	root.add_child(s)
	s.run(state, d)
	for i in 400:
		if not s.busy:
			break
		await process_frame
	for id: String in ["palewick", "brume", "ashara"]:
		check(s._place_note(id).contains("0 / 5"), id + " shows its cases on the star map")
		s.busy = true
		s.call("_use_" + SpaceData.PLACES[id].kind, id)
		var v: PlanetVisit = null
		for i in 400:
			for c in root.get_children():
				if c is PlanetVisit and not c.is_queued_for_deletion():
					v = c
			if v != null and not v._busy:
				break
			await process_frame
		check(v != null and v.planet == id and not s._ui.visible, "you can land on " + id)
		if v == null:
			continue
		v._use("ship")
		for i in 400:
			if s._ui.visible:
				break
			await process_frame
		check(s._ui.visible and s._stage == "", "taking off from %s brings back the star map" % id)
		await process_frame
	s.queue_free()
	d.queue_free()
	await process_frame


func _press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		root.push_input(e)
	await process_frame


func _ready_again(v: PlanetVisit) -> void:
	for i in 600:
		if not v._busy:
			return
		await process_frame
	check(false, "the visit never gave control back")


## ทอยไปเรื่อย ๆ จนถึงช่องนี้ เลือกทางที่ใกล้สุด แวะเมื่อถึง (เหมือนผู้เล่น)
func _ride(v: PlanetVisit, cell: int, done: Callable) -> void:
	for turn in 90:
		if done.call():
			return
		if v.trip.node == cell and not v._busy and v.here() != "": # เริ่มตาบนช่องเป้าหมายอยู่แล้ว: กด E
			v._use(v.here())
			await _ready_again(v)
			if done.call():
				return
		var steps := _rng.randi_range(1, 6)
		var from := v.trip.node
		v._begin()
		v.trip.turn(steps)
		for i in 4000:
			if v.trip.asking:
				var best := -9
				for o: int in v.trip._options:
					if o == LaneTrip.STOP:
						if v.trip.node == cell:
							best = o
							break
					elif best == -9 or v.track.steps_from(cell)[o] < v.track.steps_from(cell)[best]:
						best = o
				_asked += 1
				v.trip._picked.emit(best)
			if not v._busy:
				break
			await process_frame
		check(not v._busy, "the turn ends")
		_turns += 1
	check(false, "never got to %s" % v.track.cells[cell].spot)


func _go(v: PlanetVisit, id: String) -> void:
	check(v.ground.places.has(id), "there is a spot " + id)
	if v.ground.places.has(id):
		var st := _mark(v, id)
		await _ride(v, v.cell_of(id), func() -> bool: return _mark(v, id) != st)


## สถานะของจุดนี้เอง (ของชิ้นอื่นที่เก็บได้ระหว่างทางไม่นับ)
func _mark(v: PlanetVisit, id: String) -> String:
	if id.begins_with("giver."):
		return PlanetCases.status(v._ship, v.planet + "." + id.get_slice(".", 1), 1)
	return str(v.ground.places.has(id))


func _planet(id: String) -> void:
	print("- ", id)
	var state := GameState.new()
	var d := AutoDialogs.new()
	var v := FastVisit.new()
	v.autosave = false
	root.add_child(d)
	root.add_child(v)
	var over := [false]
	var go := func() -> void:
		await v.run(state, d, id)
		over[0] = true
	go.call()
	await process_frame
	await _ready_again(v)
	var g := v.ground
	var gold := state.player.gold
	var home: String = PlanetData.PLANETS[id].home
	# ปุ่มจริง: Space ทอย แล้วกด WASD เลือกทาง
	var was := v.trip.node
	await _press(KEY_SPACE)
	check(v._busy and v.trip._dice[0].is_rolling, "Space rolls the die")
	while v.trip._dice[0].is_rolling:
		await process_frame
	for i in 5:
		if v.trip._count.text != "":
			break
		await process_frame
	check(v.trip._count.text == str(v.trip._dice[0].value), "the steps match the die: %s and %d" % [v.trip._count.text, v.trip._dice[0].value])
	var keys: Array = [KEY_W, KEY_D, KEY_S, KEY_A]
	for i in 3000:
		if not v._busy:
			break
		if v.trip.asking:
			await _press(keys[i % 4])
		await process_frame
	check(not v._busy and (v.trip.node != was or v.trip._dice[0].value % 2 == 0), "the roll moves you (%d)" % v.trip._dice[0].value)
	check(g.at().distance_to(v.track.cells[v.trip.node].pos) < 0.1, "you stand on your tile")
	if PlanetCases.status(state.ship, id + "." + home, 1) == "new": # การทอยครั้งแรกอาจพาไปถึงแล้ว
		await _go(v, "giver." + home)
	check(PlanetCases.status(state.ship, id + "." + home, 1) == "active", "stopping at the giver starts the case")
	for a: String in PlanetData.areas(id):
		await _case(v, state, id, a, home)
	check(PlanetCases.cleared(state.ship, id) == 5, "every case can be finished")
	check(state.player.gold > gold and state.player.level > 1, "cases pay")
	check(d.said.any(func(t: String) -> bool: return t.contains("EVERY CASE CLOSED")), "finishing the planet pays the bonus")
	if g.places.has("cache.%s.0" % home): # อาจเปิดไปแล้วตอนเดินผ่าน
		await _go(v, "cache.%s.0" % home)
	check(not g.places.has("cache.%s.0" % home) and not state.ship.can_do("%s.%s.c0" % [id, home], 1), "a cache opens once a day")
	# แพ้
	v.result = "lose"
	var before := state.player.gold
	var foe: Dictionary = g.add_foe(PlanetData.PLANETS[id].foes[0], home, v.track.spots["den." + home] if v.track.spots.has("den." + home) else v.track.spots["c.%s.1" % home], Vector2.ZERO)
	v._begin()
	await v._battle(foe)
	await v._end()
	await _ready_again(v)
	check(state.player.gold < before and state.player.hp > 0 and g.at().distance_to(v.map.start) < 0.1, "losing sends you back to the ship")
	check(not state.player.hp <= 0 and g.foes.has(foe), "the winner stays")
	# หนี
	v.result = "run"
	v._begin()
	await v._battle(foe)
	await v._end()
	await _ready_again(v)
	check(foe.calm > 0, "a foe you ran from lets you go")
	# พัก แล้วขึ้นบิน
	v.trip.node = v.track.spots.ship
	state.player.hp = 1
	d.answers = [1]
	v._use("ship")
	await _ready_again(v)
	check(state.player.hp > 1, "you can rest at the ship")
	v._use("ship")
	for i in 300:
		if over[0]:
			break
		await process_frame
	check(over[0], "taking off ends the visit")
	d.queue_free()
	await process_frame


func _case(v: FastVisit, state: GameState, planet: String, a: String, home: String) -> void:
	var id := planet + "." + a
	var c := PlanetData.case_data(id)
	if a != home and PlanetCases.status(state.ship, id, 1) == "new":
		await _go(v, "giver." + a)
	check(PlanetCases.status(state.ship, id, 1) == "active", id + " starts")
	check(v._targets().size() >= 1, id + " shows where to go")
	match c.kind:
		"collect":
			for i in int(c.n):
				if v.ground.places.has("obj.%s.%d" % [a, i]): # อาจเก็บไปแล้วระหว่างทาง
					await _go(v, "obj.%s.%d" % [a, i])
		"repair":
			var order := PlanetCases.order(state.ship, id)
			v.trip.node = v.cell_of("obj.%s.%d" % [a, order[1]]) # ผิดลำดับก่อน
			v._use(v.here())
			await _ready_again(v)
			check(PlanetCases.got(state.ship, id).is_empty(), id + ": a wrong start resets")
			for i: int in order:
				await _go(v, "obj.%s.%d" % [a, i])
		"hunt", "boss":
			for f: Dictionary in v.ground.foes.duplicate():
				if f.area == a and int(f.case) >= 0:
					check(f.id == c.foe, id + " uses its own foe")
					await _ride(v, f.cell, func() -> bool: return not v.ground.foes.has(f))
		"escort":
			await _ride(v, v.cell_of("who." + a), func() -> bool: return v.ground.foes.all(func(f: Dictionary) -> bool: return f.area != a or int(f.case) < 0)) # ตัวที่เฝ้าขวางก่อน
			check(v.fights.any(func(s: String) -> bool: return s.begins_with(c.guard)), id + " has a guard")
			await _go(v, "who." + a)
			check(v.ground.follower != null, id + ": they follow you")
	check(PlanetCases.status(state.ship, id, 1) == "ready", id + " is ready to hand in")
	await _go(v, "giver." + a)
	check(PlanetCases.status(state.ship, id, 1) == "done" and v.ground.follower == null, id + " is closed")
