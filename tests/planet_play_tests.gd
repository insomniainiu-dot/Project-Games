extends SceneTree
## เล่นทุกเคสของทุกดาวในหน้าจริง (PlanetVisit) แบบอัตโนมัติ: ฉากต่อสู้ใช้ผลที่กำหนดไว้ ไม่แตะเซฟ
##   Godot --headless --path . --script res://tests/planet_play_tests.gd

var _pass := 0
var _fail := 0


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


func _ready_again(v: PlanetVisit) -> void:
	for i in 600:
		if not v._busy:
			return
		await process_frame
	check(false, "the visit never gave control back")


func _go(v: PlanetVisit, id: String) -> void:
	check(v.ground.places.has(id), "there is a spot " + id)
	if not v.ground.places.has(id):
		return
	var at: Vector2 = v.ground.places[id].stand
	v.ground.hero.position = Vector3(at.x, 0.03, at.y)
	check(v._room.nearest() == id, "standing at %s picks it (got %s)" % [id, v._room.nearest()])
	v._use(id)
	await _ready_again(v)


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
	for f: Dictionary in g.foes: # ศัตรูที่เดินอยู่ไม่เข้ามากวนระหว่าง test
		f.calm = 1e9
	var gold := state.player.gold
	# เดินเองจากยานไปหาคนให้เคสของพื้นที่แรก
	var home: String = PlanetData.PLANETS[id].home
	v._clicked("giver." + home)
	for i in 900:
		if d.said.size() > 0:
			break
		await process_frame
	await _ready_again(v)
	check(PlanetCases.status(state.ship, id + "." + home, 1) == "active", "walking to the giver starts the case")
	for a: String in PlanetData.areas(id):
		await _case(v, state, id, a, home)
	check(PlanetCases.cleared(state.ship, id) == 5, "every case can be finished")
	check(state.player.gold > gold and state.player.level > 1, "cases pay")
	check(d.said.any(func(t: String) -> bool: return t.contains("EVERY CASE CLOSED")), "finishing the planet pays the bonus")
	await _go(v, "cache.%s.0" % home)
	check(not g.places.has("cache.%s.0" % home) and not state.ship.can_do("%s.%s.c0" % [id, home], 1), "a cache opens once a day")
	# แพ้
	v.result = "lose"
	var before := state.player.gold
	var foe: Dictionary = g.foes[0]
	v._on_met(foe)
	await _ready_again(v)
	check(state.player.gold < before and state.player.hp > 0 and g.at().distance_to(v.map.start) < 0.1, "losing sends you back to the ship")
	check(not state.player.hp <= 0 and g.foes.has(foe), "the winner stays")
	# หนี
	v.result = "run"
	v._on_met(foe)
	await _ready_again(v)
	check(foe.calm > 0.0 and foe.calm <= PlanetData.CALM, "a foe you ran from lets you go")
	# พัก แล้วขึ้นบิน
	state.player.hp = 1
	d.answers = [1]
	await _go(v, "ship")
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
	if a != home:
		await _go(v, "giver." + a)
	check(PlanetCases.status(state.ship, id, 1) == "active", id + " starts")
	check(v._targets().size() >= 1, id + " shows where to go")
	match c.kind:
		"collect":
			for i in int(c.n):
				await _go(v, "obj.%s.%d" % [a, i])
		"repair":
			var order := PlanetCases.order(state.ship, id)
			await _go(v, "obj.%s.%d" % [a, order[1]]) # ผิดลำดับก่อน
			check(PlanetCases.got(state.ship, id).is_empty(), id + ": a wrong start resets")
			for i: int in order:
				await _go(v, "obj.%s.%d" % [a, i])
		"hunt", "boss":
			for f: Dictionary in v.ground.foes.duplicate():
				if f.area == a and int(f.case) >= 0:
					check(f.id == c.foe, id + " uses its own foe")
					v._on_met(f)
					await _ready_again(v)
		"escort":
			await _go(v, "who." + a) # ตัวที่เฝ้าเข้ามาก่อน
			check(v.fights[-1].begins_with(c.guard), id + " has a guard")
			await _go(v, "who." + a)
			check(v.ground.follower != null, id + ": they follow you")
	check(PlanetCases.status(state.ship, id, 1) == "ready", id + " is ready to hand in")
	await _go(v, "giver." + a)
	check(PlanetCases.status(state.ship, id, 1) == "done" and v.ground.follower == null, id + " is closed")
