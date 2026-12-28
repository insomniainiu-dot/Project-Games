class_name PlanetTrip
extends LaneTrip
## ทอยเต๋าเดินบนดาว: กติกาเดียวกับแผนที่อวกาศ (ห้ามย้อนกลับ ยกเว้นก้าวแรก) · ผ่านคนให้เคส ของ หรือลัง จะแวะก็ได้โดยทิ้งแต้มที่เหลือ
## ศัตรูขวางช่อง: ต้องสู้ทันทีและจบตา · จบตาแล้วศัตรูที่เห็นผู้เล่นขยับเข้าหา 1 ช่อง
## ใช้ปุ่ม เต๋า และป้ายเลือกทางของ LaneTrip · ผังช่องอยู่ที่ planet_track.gd

var track: PlanetTrack
var _land_on: PlanetVisit


func open(visit: PlanetVisit) -> void:
	_land_on = visit
	track = visit.track
	node = track.spots.ship
	_build_dice()
	on = true
	visible = true


func dice_count() -> int:
	return 1


func _process(_delta: float) -> void:
	if not on:
		return
	_roll.visible = not _land_on._busy
	_dice[0].visible = true
	_dice[1].visible = false
	var hero := _land_on.on_screen(_land_on.ground.at(), 0.9)
	_count.reset_size()
	_count.position = (hero - Vector2(_count.size.x * 0.5, 92)).round()
	for id: int in _options:
		var o: Dictionary = _options[id]
		var b: Button = o.button
		var p := _land_on.on_screen(o.at, 0.0)
		p = hero + (p - hero).normalized() * maxf((p - hero).length(), 84.0)
		b.position = (p - b.size * 0.5).clamp(Vector2(6, 6), size - b.size - Vector2(6, 26)).round()


func track_pos() -> Vector2:
	return track.cells[node].pos


# ================================================================ หนึ่งตา
func roll() -> void:
	if not on or _land_on._busy:
		return
	_land_on._begin()
	_dice[0].roll()
	while _dice[0].is_rolling:
		await get_tree().process_frame
	await turn(_dice[0].value)


## เดินตามแต้ม แล้วจัดการช่องที่หยุด (test เรียกตรงนี้ด้วยแต้มที่กำหนดเอง)
func turn(steps: int) -> void:
	var chose := await _walk(steps)
	if not chose.fought:
		await _land_on.land(chose.stopped)
	if _land_on.leaving:
		return
	await _land_on.foes_turn()
	await _land_on._end()


## คืน {"stopped": เลือกแวะเอง, "fought": เจอศัตรูขวาง}
func _walk(steps: int) -> Dictionary:
	var ground := _land_on.ground
	var from := -1
	while steps > 0:
		_count.text = str(steps)
		ground.track_view.aim_at(track.ends(node, from, steps), node, track.through(node, from, steps))
		var ways := track.onward(node, from)
		var next: int = ways[0]
		var stop_here: bool = from != -1 and _land_on.worth(_land_on.here())
		if ways.size() > 1 or stop_here:
			ground.hero.move("walk", false)
			ground.look_over(track.ends(node, from, steps).map(func(c: int) -> Vector2: return track.cells[c].pos))
			next = await _ask_way(ways, stop_here)
			ground.look_over([])
			if next == STOP:
				_clear()
				return {"stopped": true, "fought": false}
		steps -= 1
		await ground.travel(track.path(node, next))
		from = node
		node = next
		var foe := _land_on.foe_at(node)
		if not foe.is_empty():
			_clear()
			await _land_on._battle(foe)
			return {"stopped": false, "fought": true}
	_clear()
	return {"stopped": false, "fought": false}


func _clear() -> void:
	_count.text = ""
	_land_on.ground.track_view.aim_at([])
	_land_on.ground.hero.move("walk", false)


## ป้ายที่ทางแยก: ไปทางนี้แล้วเจออะไรก่อน อีกกี่ช่อง
func _ask_way(ways: Array, stop_here: bool) -> int:
	for n: int in ways:
		var to := _land_on.ahead(n, node)
		var b := _button(to.icon, str(to.steps) if to.steps > 0 else "", 22)
		_land_on._tip.attach(b, func() -> Array: return ["To " + to.name, "%d steps away." % to.steps])
		var line := track.path(node, n)
		var at := SpaceLanes.along(line, minf(2.6, SpaceLanes.length(line)))
		_options[n] = {"button": b, "at": at, "way": (at - track_pos()).normalized()}
	if stop_here:
		var info := _land_on._info(_land_on.here())
		var b := _button(info[0], "E  " + info[1], 22)
		_land_on._tip.attach(b, func() -> Array: return [info[1], str(info[2]) + "\nStopping ends this move."])
		_options[STOP] = {"button": b, "at": track_pos() + Vector2(0, 2.4)}
	return await _ask()


func reveal(kind: String) -> void:
	await _pop(PlanetEvents.KINDS[kind].icon, PlanetEvents.title(kind, _land_on.planet), _land_on.on_screen(_land_on.ground.at(), 0.9))
