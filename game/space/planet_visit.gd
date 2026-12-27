class_name PlanetVisit
extends RoomVisit
## ลงจากยานไปเดินสำรวจดาว: รับเคส ทำเป้าหมาย เปิดลัง สู้กับศัตรูที่เดินอยู่ แล้วกลับขึ้นยาน
##   var v := PlanetVisit.new();  root.add_child(v);  await v.run(state, dialogs, "palewick")
## ฉากอยู่ที่ world/planet/planet_ground.gd · ผัง planet_map.gd · กติกาเคส planet_cases.gd · ตัวเลข planet_data.gd

const NEAR := 15.0 # เห็นป้ายของจุดใช้งานในระยะนี้ (เมตร)
const MINI := 1.25 # แผนที่ย่อ: พิกเซลต่อเมตร

var planet := ""
var autosave := true # test ปิดไว้ ไม่ให้ทับเซฟจริง
var map := PlanetMap.new()
var ground: PlanetGround
var _state: GameState
var _ship: ShipState
var _p: PlayerStats
var _rng := RandomNumberGenerator.new()
var _objs := {} # จุดใช้งาน -> ภาพในฉาก
var _hp: ProgressBar
var _hp_num: Label
var _chips: HBoxContainer
var _tasks: VBoxContainer
var _mini: Control
var _mini_tex: ImageTexture
var _arrows: Control
var _banner: Label
var _area := ""
var _icons := {}
var _home := ""


func _init() -> void:
	super()
	layer = 4 # ทับแผนที่อวกาศ (3) แต่ใต้กล่องข้อความ (5)
	_exit = "ship"


func run(state: GameState, dialogs: Dialogs, id: String) -> void:
	_state = state
	_ship = state.ship
	_p = state.player
	_dialogs = dialogs
	planet = id
	_home = PlanetData.PLANETS[id].home
	_rng.randomize()
	PlanetCases.leave(_ship, planet) # เซฟไว้กลางทาง: คนที่พามาด้วยกลับไปที่เดิม
	await _enter(_build)
	_state.changed.connect(_refresh)
	await closed
	_busy = true
	await _fade(1.0)
	_state.changed.disconnect(_refresh)
	PlanetCases.leave(_ship, planet)
	if autosave:
		SaveGame.save(_state)
	queue_free()


# ================================================================ สร้างฉากและหน้าจอ
func _build() -> void:
	map.build(planet)
	ground = PlanetGround.new()
	_show(ground, (PlanetData.PLANETS[planet].name as String).to_upper())
	ground.build(map, _p.job, _ship.look())
	ground.met.connect(_on_met)
	ground.places["ship"] = _spot(map.ship, map.ship + Vector2(0.4, 2.5), 3.2, 3.4)
	for a: String in PlanetData.areas(planet):
		var s: Dictionary = map.spots[a]
		var c := PlanetData.case_data(_case(a))
		var giver := ground.person(c.face, s.giver)
		giver.face(Vector2(0.3, 1))
		ground.places["giver." + a] = _spot(s.giver, s.giver + Vector2(0, 0.95), 1.5, 1.9)
		map._bump(s.giver, 0.35)
		for i in PlanetData.CACHES:
			_add_cache(a, i)
		if a != _home:
			for i in int(PlanetData.PLANETS[planet].roam):
				if _ship.can_do(_foe_key(a, i), _state.day):
					_add_roamer(a, i)
		_set_case(a)
	_build_hud()
	_build_marks()
	_refresh()


func _case(area: String) -> String:
	return planet + "." + area


func _foe_key(area: String, i: int) -> String:
	return "%s.%s.foe%d" % [planet, area, i]


func _spot(at: Vector2, stand: Vector2, reach: float, tall: float) -> Dictionary:
	return {"at": at, "stand": stand, "reach": reach, "pos": Vector3(at.x, tall, at.y)}


func _add_cache(area: String, i: int) -> void:
	var at: Vector2 = map.spots[area]["c%d" % i]
	var open := not _ship.can_do("%s.%s.c%d" % [planet, area, i], _state.day)
	var id := "cache.%s.%d" % [area, i]
	_objs[id] = ground.card("cache_open" if open else "cache", at)
	map._bump(at, 0.4)
	if not open:
		ground.places[id] = _spot(at, at + Vector2(0, 0.85), 1.25, 1.2)


func _add_roamer(area: String, i: int) -> void:
	var d: Dictionary = PlanetData.areas(planet)[area]
	var keep: Array[Vector2] = [map.spots[area].giver]
	for f in ground.foes:
		keep.append(f.home)
	var at := map._free(d.at, 0.4, 0.85, keep, 7.0, _rng.randf() * TAU, d.r)
	var kinds: Array = PlanetData.PLANETS[planet].foes
	var f := ground.add_foe(kinds[_rng.randi_range(0, kinds.size() - 1)], area, at)
	f["key"] = _foe_key(area, i)


## วางของ คน และศัตรูของเคสในพื้นที่นี้ให้ตรงกับสถานะตอนนี้ (เรียกซ้ำได้)
func _set_case(area: String) -> void:
	var id := _case(area)
	var d := PlanetData.case_data(id)
	for f: Dictionary in ground.foes.duplicate():
		if f.area == area and int(f.case) >= 0:
			ground.remove_foe(f)
	for k: String in _objs.keys():
		if k.begins_with("obj.%s." % area) or k == "who." + area:
			if _objs[k] == ground.follower:
				continue
			_objs[k].queue_free()
			_objs.erase(k)
			ground.places.erase(k)
	var on := PlanetCases.status(_ship, id, _state.day) == "active"
	var got := PlanetCases.got(_ship, id)
	var s: Dictionary = map.spots[area]
	match d.kind:
		"collect":
			for i in (int(d.n) if on else 0):
				if not got.has(i):
					_add_obj(area, i, d.prop)
		"repair": # เสาตั้งอยู่ตลอด กดได้เฉพาะตอนทำเคส
			for i in int(d.n):
				_add_obj(area, i, "beacon_on" if got.has(i) or (not on and int(_ship.cases.get(id, {}).get("times", 0)) > 0) else "beacon")
				if not on or got.has(i):
					ground.places.erase("obj.%s.%d" % [area, i])
		"hunt":
			for i in (int(d.n) if on else 0):
				if not got.has(i):
					ground.add_foe(d.foe, area, s["s%d" % i], i)
		"boss":
			if on:
				ground.add_foe(d.foe, area, s.den, 0, true)
		"escort":
			if on:
				var who := ground.person(d.who_face, s.s2)
				who.face(Vector2(0, 1))
				who.weak = true
				_objs["who." + area] = who
				ground.places["who." + area] = _spot(s.s2, s.s2 + Vector2(0, 0.95), 1.5, 1.9)
				ground.add_foe(d.guard, area, s.s2 + Vector2(1.7, 0.7), 0, true)


func _add_obj(area: String, i: int, kind: String) -> void:
	var id := "obj.%s.%d" % [area, i]
	var at: Vector2 = map.spots[area]["s%d" % i]
	_objs[id] = ground.card(kind, at)
	ground.places[id] = _spot(at, at + Vector2(0, 0.85), 1.25, 2.2 if kind.begins_with("beacon") else 1.0)


func _build_hud() -> void:
	_title.position = Vector2(18, 10)
	_keys.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_keys.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_keys.offset_bottom = -8
	_keys.text = "WASD walk    Shift run    E use    Esc take off    Click the map to walk there"
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.panel(8, 0.74))
	p.position = Vector2(12, 38)
	p.custom_minimum_size = Vector2(212, 0)
	add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)
	_hp = UiKit.bar(Color(0.7, 0.28, 0.27), 15)
	_hp_num = UiKit.bar_text(_hp)
	box.add_child(_hp)
	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", 10)
	box.add_child(_chips)
	_tasks = VBoxContainer.new()
	_tasks.add_theme_constant_override("separation", 5)
	box.add_child(_tasks)
	_build_mini()
	_arrows = Control.new() # ลูกศรชี้เป้าหมาย
	_arrows.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arrows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrows.draw.connect(_draw_arrows)
	add_child(_arrows)
	move_child(_arrows, _screen.get_index() + 1)
	_banner = UiKit.label(30, UiKit.GOLD)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = 84
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_constant_override("outline_size", 9)
	_banner.modulate.a = 0.0
	add_child(_banner)


func _refresh() -> void:
	if _hp == null:
		return
	_hp.max_value = _p.max_hp()
	_hp.value = _p.hp
	_hp_num.text = "%d / %d" % [_p.hp, _p.max_hp()]
	ground.hero.weak = _p.hp < _p.max_hp() * 0.3
	UiKit.clear(_chips)
	for c: Array in [["gold", str(_p.gold)], ["salvage", str(_ship.scrap)], ["log", "Cases %d / %d" % [PlanetCases.cleared(_ship, planet), PlanetData.cases(planet).size()]]]:
		_chips.add_child(UiKit.chip(c[0], c[1], 17))
	UiKit.clear(_tasks)
	for a: String in PlanetData.areas(planet):
		var id := _case(a)
		var st := PlanetCases.status(_ship, id, _state.day)
		if st in ["active", "ready"]:
			var d := PlanetData.case_data(id)
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 0)
			box.add_child(UiKit.label(13, UiKit.GOLD, d.title))
			var l := UiKit.label(13, UiKit.GOOD if st == "ready" else Color(0.93, 0.9, 0.84), PlanetCases.goal_text(_ship, id, _state.day))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 210
			box.add_child(l)
			_tasks.add_child(box)


# ---------------------------------------------------------------- เป้าหมายของเคสที่ทำอยู่
## [{"at": Vector2, "icon": ชื่อไอคอน, "case": พื้นที่}]
func _targets() -> Array:
	var out: Array = []
	for a: String in PlanetData.areas(planet):
		var id := _case(a)
		var d := PlanetData.case_data(id)
		match PlanetCases.status(_ship, id, _state.day):
			"ready":
				out.append({"at": map.spots[a].giver, "icon": "renown", "case": a})
			"active":
				var icon: String = PlanetData.KINDS[d.kind].icon
				if d.kind in ["hunt", "boss"]:
					for f in ground.foes:
						if f.area == a and int(f.case) >= 0:
							out.append({"at": f.at, "icon": icon, "case": a})
				else:
					for k: String in ground.places:
						if k.begins_with("obj.%s." % a) or k == "who." + a:
							out.append({"at": ground.places[k].at, "icon": icon, "case": a})
	return out


## ไอคอนที่วาดเองต้องถือไว้ ไม่งั้นภาพถูกทิ้งก่อนวาดจริง
func _icon(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = UiKit.icon(id)
	return _icons[id]


func _draw_arrows() -> void:
	if _busy:
		return
	var size := _arrows.size
	var c := size * 0.5
	var me := ground.at()
	var near := {} # เคส -> เป้าหมายที่ใกล้สุด: นอกจอชี้แค่จุดนั้น
	for t: Dictionary in _targets():
		if not near.has(t.case) or me.distance_to(t.at) < me.distance_to(near[t.case]):
			near[t.case] = t.at
	for t: Dictionary in _targets():
		var p := ground.camera.unproject_position(Vector3(t.at.x, 1.0, t.at.y)) / Vector2(_view.size) * size
		var tex := _icon(t.icon)
		if Rect2(Vector2.ZERO, size).grow(-24).has_point(p):
			if t.icon == "skull": # ศัตรูเป้าหมาย: ป้ายเหนือหัว
				_arrows.draw_texture_rect(tex, Rect2(p + Vector2(-11, -118 + roundf(sin(Time.get_ticks_msec() * 0.005) * 3.0)), Vector2(22, 22)), false)
			continue
		if near[t.case] != t.at:
			continue
		var way := p - c
		var k := minf((c.x - 30) / maxf(absf(way.x), 1.0), (c.y - 44) / maxf(absf(way.y), 1.0))
		var at := (c + way * k).round()
		for r in [_mini.get_rect().grow(20), Rect2(0, 0, 250, 40 + _tasks.get_parent_control().size.y + 26)]: # ไม่ทับแผนที่ย่อและการ์ด
			if (r as Rect2).has_point(at):
				at.y = r.end.y
		var dir := way.normalized()
		var side := dir.orthogonal() * 6.0
		_arrows.draw_circle(at, 15.0, Color(0.06, 0.05, 0.07, 0.75))
		_arrows.draw_colored_polygon(PackedVector2Array([at + dir * 24.0, at + dir * 15.0 + side, at + dir * 15.0 - side]), UiKit.GOLD)
		_arrows.draw_texture_rect(tex, Rect2(at - Vector2(10, 10), Vector2(20, 20)), false)
		_arrows.draw_string(ThemeDB.fallback_font, at + Vector2(-16, 28), "%dm" % roundi(me.distance_to(t.at)), HORIZONTAL_ALIGNMENT_CENTER, 32, 11, UiKit.MUTED)


# ---------------------------------------------------------------- แผนที่ย่อ
func _build_mini() -> void:
	var img := Image.create(int(map.half.x) * 2, int(map.half.y) * 2, false, Image.FORMAT_RGBA8)
	var looks: Array = PlanetLook.AREAS[planet].values()
	for y in img.get_height():
		for x in img.get_width():
			var p := Vector2(x, y) - map.half
			var d := map.dist(p)
			if d < 0.0:
				var a := map.area_at(p)
				var c: Color = Color(0.5, 0.46, 0.44) if a == "" else looks[PlanetLook.AREAS[planet].keys().find(a)].map
				img.set_pixel(x, y, (c * 0.8 if d < -1.0 else c * 1.15).clamp())
	for q: Dictionary in PlanetData.areas(planet).values():
		for w: Array in q.get("pools", []):
			var m: Vector2 = q.at + w[0] + map.half
			var r := int(w[1])
			for y in range(-r, r + 1):
				for x in range(-r, r + 1):
					if x * x + y * y <= r * r:
						img.set_pixelv(Vector2i(m) + Vector2i(x, y), Color(0.25, 0.6, 0.75))
	_mini_tex = ImageTexture.create_from_image(img)
	_mini = Control.new()
	var size := Vector2(img.get_size()) * MINI + Vector2(8, 8)
	_mini.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_mini.offset_left = -size.x - 12
	_mini.offset_right = -12
	_mini.offset_top = 12
	_mini.offset_bottom = 12 + size.y
	_mini.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mini.draw.connect(_draw_mini)
	_mini.gui_input.connect(func(e: InputEvent) -> void: # คลิก = เดินไปเอง
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not _busy:
			ground.go((e.position - Vector2(4, 4)) / MINI - map.half))
	_tip.attach(_mini, _mini_info)
	add_child(_mini)


func _mini_info() -> Array:
	var p := (_mini.get_local_mouse_position() - Vector2(4, 4)) / MINI - map.half
	var a := map.area_at(p)
	if a == "" or map.dist(p) > 0.0:
		return ["Map", "Click to walk there."]
	var d: Dictionary = PlanetData.areas(planet)[a]
	var word: String = {"new": "waiting for you", "active": "in progress", "ready": "ready to hand in", "done": "closed"}[PlanetCases.status(_ship, _case(a), _state.day)]
	return [d.name, "%s\nCase: %s (%s)" % [d.desc, d.case.title, word], "Click to walk there"]


func _on_mini(p: Vector2) -> Vector2:
	return (p + map.half) * MINI + Vector2(4, 4)


func _draw_mini() -> void:
	_mini.draw_style_box(UiKit.panel(0, 0.72), Rect2(Vector2.ZERO, _mini.size))
	_mini.draw_texture_rect(_mini_tex, Rect2(Vector2(4, 4), _mini.size - Vector2(8, 8)), false)
	_mini.draw_texture_rect(_icon("ship"), Rect2(_on_mini(map.ship) - Vector2(8, 8), Vector2(16, 16)), false)
	for a: String in PlanetData.areas(planet):
		var at := _on_mini(map.spots[a].giver)
		match PlanetCases.status(_ship, _case(a), _state.day):
			"new":
				_mini.draw_circle(at, 4.5, Color(0.08, 0.06, 0.08))
				_mini.draw_circle(at, 3.2, UiKit.GOLD)
			"done":
				_mini.draw_circle(at, 2.4, Color(0.08, 0.06, 0.08, 0.7))
	for f in ground.foes:
		if int(f.case) < 0 and ground.at().distance_to(f.at) < 24.0:
			_mini.draw_rect(Rect2(_on_mini(f.at) - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1.0, 0.35, 0.3))
	for t: Dictionary in _targets():
		_mini.draw_circle(_on_mini(t.at), 6.5, Color(0.08, 0.06, 0.08, 0.8))
		_mini.draw_texture_rect(_icon(t.icon), Rect2(_on_mini(t.at) - Vector2(6, 6), Vector2(12, 12)), false)
	_mini.draw_circle(_on_mini(ground.at()), 4.0, Color(0.05, 0.05, 0.05))
	_mini.draw_circle(_on_mini(ground.at()), 2.8, Color.WHITE)


# ================================================================ ป้ายและการเดิน
func _info(id: String) -> Array:
	var q := id.split(".")
	match q[0]:
		"ship":
			return ["ship", "Your ship", "Rest, or take off. (Esc)"]
		"giver":
			var d := PlanetData.case_data(_case(q[1]))
			var st := PlanetCases.status(_ship, _case(q[1]), _state.day)
			return [{"new": "log", "active": "talk", "ready": "renown", "done": "talk"}[st], d.giver, {"new": "Has a case for you: %s" % d.title, "active": "Waiting for you to finish: %s" % d.title, "ready": "The case is done. Collect your reward.", "done": "Nothing new today."}[st]]
		"cache":
			return ["bag", "Supply cache", "Open it. It fills up again tomorrow."]
		"who":
			return ["talk", PlanetData.case_data(_case(q[1])).who, "This is who you came for."]
	var c := PlanetData.case_data(_case(q[1]))
	if c.kind == "repair":
		return ["energy", c.names[int(q[2])], "Switch it on. The order matters."]
	return ["bag", c.what, "Pick it up."]


func _place_marks(near: String) -> void:
	super(near)
	var me := ground.at()
	for id: String in _marks:
		if ground.places.has(id) and me.distance_to(ground.places[id].at) > NEAR:
			_marks[id].visible = false


func _process(delta: float) -> void:
	super(delta)
	if ground == null or _mini == null or ground.hero == null:
		return
	ground.live(delta, not _busy)
	_mini.queue_redraw()
	_arrows.queue_redraw()
	var a := map.area_at(ground.at())
	if a != "" and a != _area and not _busy:
		_area = a
		_banner.text = PlanetData.areas(planet)[a].name
		var tw := create_tween()
		tw.tween_property(_banner, "modulate:a", 1.0, 0.4)
		tw.tween_interval(1.4)
		tw.tween_property(_banner, "modulate:a", 0.0, 0.7)


# ================================================================ ใช้งาน
func _use(id: String) -> void:
	if _busy:
		return
	_begin()
	var q := id.split(".")
	match q[0]:
		"ship":
			if await _use_ship():
				closed.emit()
				return
		"giver":
			await _use_giver(q[1])
		"cache":
			await _use_cache(id, q[1], int(q[2]))
		"who":
			await _use_who(q[1])
		"obj":
			await _use_obj(q[1], int(q[2]))
	await _end()


func _begin() -> void:
	_busy = true
	ground.stop()
	_place_marks("")


## จบการใช้งาน: วาดป้ายใหม่ เซฟ แล้วคืนการควบคุม
func _end() -> void:
	_build_marks()
	_state.notify()
	if autosave:
		SaveGame.save(_state)
	await get_tree().create_timer(0.12).timeout # กันปุ่มที่เพิ่งกดปิดกล่องข้อความมาเปิดซ้ำ
	_busy = false


## คืน true = ขึ้นบิน
func _use_ship() -> bool:
	var key := planet + ".rest"
	var can := _ship.can_do(key, _state.day)
	var opts := ["Take off", "Stay here"]
	if can and _p.hp < _p.max_hp():
		opts.insert(1, "Rest in the cabin  (+%d%% HP, once a day)" % roundi(PlanetData.REST_HEAL * 100))
	var text := "Your ship\nThe engines are still warm."
	if ground.follower != null:
		text += "\n(If you take off now, the one following you goes back.)"
	var pick := await _dialogs.choose(text, opts)
	if opts.size() == 3 and pick == 1:
		_ship.done[key] = _state.day
		await _dialogs.message("You sleep for a few hours. +%d HP." % _p.heal(roundi(_p.max_hp() * PlanetData.REST_HEAL)))
		return false
	return pick == 0


func _use_giver(area: String) -> void:
	var id := _case(area)
	var d := PlanetData.case_data(id)
	var head := "%s\n" % (d.giver as String).to_upper()
	match PlanetCases.status(_ship, id, _state.day):
		"new":
			var k: float = 1.0 if int(_ship.cases.get(id, {}).get("times", 0)) == 0 else PlanetData.REPEAT
			var pay := "Reward: %d Gold, %d Salvage, %d EXP" % [roundi(d.gold * k), roundi(d.scrap * k), roundi(d.exp * k)]
			if k == 1.0 and d.has("item"):
				pay += ", " + d.item
			if k == 1.0 and d.get("gear", false):
				pay += ", gear"
			if d.kind == "boss":
				pay += "\nWarning: this one is much stronger than the rest."
			if await _dialogs.choose("%s%s\n\n%s\n%s" % [head, PlanetCases.ask_text(_ship, id), d.title, pay], ["Take the case", "Not now"]) == 0:
				PlanetCases.start(_ship, id)
				_set_case(area)
		"active":
			await _dialogs.message("%s%s\n\n%s" % [head, PlanetCases.ask_text(_ship, id), PlanetCases.goal_text(_ship, id, _state.day)])
		"ready":
			await _hand_in(area)
		_:
			await _dialogs.message("%s%s" % [head, d.done])


func _hand_in(area: String) -> void:
	var id := _case(area)
	var d := PlanetData.case_data(id)
	if d.kind == "escort":
		if ground.follower == null: # คนที่พามายังตามไม่ถึง (ไม่ควรเกิด)
			return
		ground.follower = null
	var got := PlanetCases.finish(_ship, _p, id, _state.day, _rng)
	var text := "%s\n%s\n\nCASE CLOSED: %s\nGot %d Gold, %d Salvage and %d EXP." % [(d.giver as String).to_upper(), d.done, d.title, got.gold, got.scrap, got.exp]
	if got.item != "":
		text += "\nGot %s." % got.item
	if got.ups > 0:
		text += "\nLEVEL UP! Now Lv %d." % _p.level
	_state.notify()
	await _dialogs.message(text)
	if got.gear != "":
		await _offer_gear(got.gear)
	if not got.bonus.is_empty():
		var b: Dictionary = got.bonus
		var more := "%s: EVERY CASE CLOSED\nThe whole world knows your name. Got %d Gold and %d Salvage." % [(PlanetData.PLANETS[planet].name as String).to_upper(), b.gold, b.scrap]
		if b.module != "":
			more += "\nThey fit a gift to your ship: %s\n%s" % [SpaceData.MODULES[b.module].name, SpaceData.MODULES[b.module].desc]
		await _dialogs.message(more)
	_set_case(area)


func _offer_gear(item: String) -> void:
	var info := "%s\n%s" % [GameData.display_name(item), GameData.stat_text(item)]
	for extra: String in [GameData.weapon_attack_text(item), GameData.item_lines(item)]:
		if extra != "":
			info += "\n" + extra
	if not _p.add_gear(item):
		await _dialogs.message(info + "\n\nYour gear bag is full... you had to leave it behind.")
	elif await _dialogs.choose(info + "\n\nEquip it now?", ["Equip now", "Keep in gear bag"]) == 0:
		_p.equip(item)


func _use_cache(id: String, area: String, i: int) -> void:
	_ship.done["%s.%s.c%d" % [planet, area, i]] = _state.day
	ground.places.erase(id)
	ground.set_card(_objs[id], "cache_open")
	var gold := roundi(_rng.randi_range(PlanetData.CACHE_GOLD.x, PlanetData.CACHE_GOLD.y) * _p.gold_mult())
	_p.gold += gold
	var text := "You pry the cache open. Got %d Gold and %d Salvage." % [gold, _ship.add_scrap(_rng.randi_range(PlanetData.CACHE_SCRAP.x, PlanetData.CACHE_SCRAP.y))]
	if _rng.randf() < PlanetData.CACHE_ITEM.chance and _p.add_item(PlanetData.CACHE_ITEM.item):
		text += "\nThere's a %s at the bottom." % PlanetData.CACHE_ITEM.item
	await _dialogs.message(text)


func _use_obj(area: String, i: int) -> void:
	var id := _case(area)
	var d := PlanetData.case_data(id)
	var key := "obj.%s.%d" % [area, i]
	match PlanetCases.mark(_ship, id, i, _state.day):
		"ok":
			if d.kind == "repair":
				ground.set_card(_objs[key], "beacon_on")
			else:
				_objs[key].queue_free()
				_objs.erase(key)
			ground.places.erase(key)
			if PlanetCases.status(_ship, id, _state.day) == "ready":
				await _dialogs.message("%s\nThat was the last one. Go back to %s." % [d.title, d.giver])
			else:
				_toast(("%s is on" % d.names[i]) if d.kind == "repair" else "%s  %d / %d" % [d.what, PlanetCases.got(_ship, id).size(), d.n])
		"wrong":
			_set_case(area)
			await _dialogs.message("%s flickers, and every light goes out.\nWrong order. Start again.\n\n%s" % [d.names[i], PlanetCases.goal_text(_ship, id, _state.day)])


func _use_who(area: String) -> void:
	var d := PlanetData.case_data(_case(area))
	for f in ground.foes:
		if f.area == area and int(f.case) >= 0: # ตัวที่เฝ้าอยู่ยังไม่ล้ม
			await _dialogs.message("%s\n\"Behind you!\"" % (d.who as String).to_upper())
			await _battle(f)
			return
	PlanetCases.mark(_ship, _case(area), 0, _state.day)
	ground.places.erase("who." + area)
	var who: ClassWalker3D = _objs["who." + area]
	_objs.erase("who." + area)
	who.weak = false
	ground.follow_me(who)
	await _dialogs.message("%s\n\"You came for me? ...Okay. I can walk. Lead the way.\"" % (d.who as String).to_upper())


func _toast(text: String) -> void:
	var l := UiKit.label(18, UiKit.GOLD, text)
	l.add_theme_constant_override("outline_size", 7)
	add_child(l)
	l.reset_size()
	l.position = ground.camera.unproject_position(ground.hero.position + Vector3(0, 2.0, 0)) / Vector2(_view.size) * _screen.size - Vector2(l.size.x * 0.5, 20)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 34, 1.3).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.9)
	tw.tween_callback(l.queue_free)


# ================================================================ ต่อสู้
func _on_met(f: Dictionary) -> void:
	if _busy:
		return
	_begin()
	await _battle(f)
	await _end()


func _battle(f: Dictionary) -> void:
	var foe: String = f.id
	var drift := _p.karma_per_battle() # กติกาเดียวกับการต่อสู้บนกระดาน (tile_events.gd)
	if drift != 0:
		var side := _p.add_karma(drift)
		if side != "":
			await _dialogs.message("The mark on your gear pulls at you... Karma %+d.\nYou are now with the %s!" % [drift, EventData.FACTION_NAMES[side]])
	await _fade(1.0)
	var boss: bool = int(f.case) >= 0 and PlanetData.case_data(_case(f.area)).kind == "boss"
	var final := await _duel(foe, _case(f.area), PlanetData.fight_scale(planet, _p.level, boss))
	CCBridge.apply_result(_p, final)
	_p.fatigue = 0
	_p.ally_turns = 0
	_refresh()
	if final.result == "lose":
		await _lost()
		return
	await _fade(0.0)
	if final.result != "win":
		f.calm = PlanetData.CALM
		await _dialogs.message("You got away from the %s." % foe)
		return
	var m: Dictionary = GameData.MONSTERS[foe]
	var gold := roundi(m.gold * _p.gold_mult())
	_p.gold += gold
	var ups := _p.gain_exp(int(m.exp))
	var text := "Victory! Got %d EXP and %d Gold." % [m.exp, gold]
	if ups > 0:
		text += "\nLEVEL UP! Now Lv %d." % _p.level
	if f.has("key"):
		_ship.done[f.key] = _state.day
	var area: String = f.area
	var goal: int = f.case
	ground.remove_foe(f)
	var d := PlanetData.case_data(_case(area))
	if goal >= 0 and d.kind != "escort" and PlanetCases.mark(_ship, _case(area), goal, _state.day) == "ok" and PlanetCases.status(_ship, _case(area), _state.day) == "ready":
		text += "\n\n%s: go back to %s." % [d.title, d.giver]
	elif goal >= 0 and d.kind == "escort":
		text += "\n\n%s is safe now. Talk to them." % d.who
	_state.notify()
	await _dialogs.message(text)


## เปิดหน้าต่อสู้ทับฉากดาว (test เขียนทับฟังก์ชันนี้)
func _duel(foe: String, place: String, scale: Dictionary) -> Dictionary:
	_fighting = true
	visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var ui := CCBattleUI.new()
	ui.place = "planet:" + place
	get_tree().root.add_child(ui)
	var final: Dictionary = await ui.start(CCBridge.config(_p, foe, _rng.randi(), {"scale": scale}))
	ui.queue_free()
	await get_tree().process_frame
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	visible = true
	_fighting = false
	return final


## แพ้: ถูกพากลับยาน เสียเงินบางส่วน คนที่พามาด้วยกลับไปที่เดิม
func _lost() -> void:
	var lost := roundi(_p.gold * PlanetData.LOSE_GOLD)
	_p.gold -= lost
	_p.hp = maxi(1, roundi(_p.max_hp() * PlanetData.LOSE_HP))
	if ground.follower != null:
		ground.follower.queue_free()
		ground.follower = null
	PlanetCases.leave(_ship, planet)
	for a: String in PlanetData.areas(planet):
		if PlanetData.case_data(_case(a)).kind == "escort":
			_set_case(a)
	for g in ground.foes:
		g.calm = PlanetData.CALM
	ground.hero.position = Vector3(map.start.x, 0.03, map.start.y)
	ground._follow(1.0)
	_state.notify()
	await _fade(0.0)
	await _dialogs.message("Someone carried you back to your ship.\nYou lost %d Gold. Your cases are still open." % lost)
