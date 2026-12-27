class_name SpaceVisit
extends CanvasLayer
## ผู้เล่นขับยานอยู่ในอวกาศ ทับหน้ากระดาน: ควบคุมยาน ป้ายสถานที่ แผนที่ย่อ กิจกรรมของแต่ละที่ และการต่อสู้ยาน
##   var v := SpaceVisit.new();  root.add_child(v);  var stage: String = await v.run(state, dialogs)   # ด่านที่ลงจอด
## เดินทางได้สองแบบ (ShipState.travel): ขับเองอย่างอิสระ หรือทอยเต๋าเดินตามเส้นทาง (lane_trip.gd) สลับได้ด้วยปุ่ม Tab
## ภาพและการขยับอยู่ที่ world/space/star_map.gd · กติกายาน game/space/ship_state.gd · ตัวเลข space_data.gd

signal closed

const HINTS := {"fly": "WASD or hold mouse: fly    Shift: boost    Space: fire    E: dock    Esc: menu", "dice": "Space: roll    WASD: choose a way    E: dock    Esc: menu"}

var map: StarMap
var busy := true
var autosave := true # test ปิดไว้ ไม่ให้ทับเซฟจริง
var trip := LaneTrip.new()
var state: GameState
var _player: PlayerStats
var _ship: ShipState
var dialogs: Dialogs
var _view := SubViewport.new()
var _screen: TextureRect
var _black: ColorRect
var tip: HoverTip
var _marks := {}
var _hull: ProgressBar
var _hull_num: Label
var _boost: ProgressBar
var _chips: HBoxContainer
var _zone: Label
var _feed: Control
var _mini: Control
var _ui: Control
var _holding := false
var _stage := "" # ด่านที่เลือกลงจอด
var _yard: ShipyardWindow
var _fighting := false
var _t := 0.0
var _keys: Label
var _mode: Button


func _init() -> void:
	layer = 3


func run(game: GameState, boxes: Dialogs) -> String:
	state = game
	_player = state.player
	_ship = state.ship
	dialogs = boxes
	if not _ship.flying: # ออกจากด่านที่ยืนอยู่
		var from: Dictionary = SpaceData.PLACES[SpaceData.STAGE_PLACE[_player.stage]]
		_ship.pos = from.pos + Vector2(0, from.size * 0.5 + 2.4)
		_ship.flying = true
	_black = ColorRect.new()
	_black.color = Color(0.02, 0.02, 0.035)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.modulate.a = 0.0
	add_child(_black)
	await fade(1.0)
	_build()
	for i in 4:
		await get_tree().process_frame
	await fade(0.0)
	if _ship.travel == "":
		_ship.travel = ["dice", "fly"][await dialogs.choose("How do you want to travel?\nYou can change this any time with Tab.", ["Roll dice and follow the lanes", "Fly the ship yourself"])]
	_show_mode()
	if _ship.travel == "dice":
		await trip.begin()
	save()
	busy = false
	await closed
	busy = true
	await fade(1.0)
	_ship.flying = false
	state.changed.disconnect(_refresh)
	get_tree().root.disable_3d = false
	queue_free()
	return _stage


func fade(to: float) -> void:
	_black.mouse_filter = Control.MOUSE_FILTER_STOP if to > 0.0 else Control.MOUSE_FILTER_IGNORE
	await create_tween().tween_property(_black, "modulate:a", to, 0.35).finished


func save() -> void:
	if autosave:
		SaveGame.save(state)


# ================================================================ หน้าจอ
func _build() -> void:
	var root := get_tree().root
	_view.own_world_3d = true
	_view.msaa_3d = root.msaa_3d
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_view.size = get_window().size.max(Vector2i(64, 64))
	get_window().size_changed.connect(func() -> void: _view.size = get_window().size.max(Vector2i(64, 64)))
	_screen = TextureRect.new()
	_screen.texture = _view.get_texture()
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	_screen.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_holding = e.pressed)
	add_child(_screen)
	map = StarMap.new()
	_view.add_child(map)
	map.build(_ship, randi())
	map.met.connect(_on_met)
	map.picked.connect(gain)
	map.bumped.connect(_on_bumped)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	tip = HoverTip.new()
	_build_panel()
	_build_mini()
	_build_marks()
	_feed = Control.new()
	_feed.set_anchors_preset(Control.PRESET_FULL_RECT)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(trip)
	trip.setup(self)
	_ui.add_child(_feed)
	_ui.add_child(tip)
	_yard = ShipyardWindow.new()
	add_child(_yard)
	state.changed.connect(_refresh)
	_refresh()
	move_child(_black, -1)
	root.disable_3d = true


func _build_panel() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.panel(8, 0.74))
	p.position = Vector2(12, 12)
	p.custom_minimum_size = Vector2(196, 0)
	_ui.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)
	_zone = UiKit.label(14, UiKit.GOLD)
	box.add_child(_zone)
	_hull = UiKit.bar(Color(0.36, 0.62, 0.38), 15)
	_hull_num = UiKit.bar_text(_hull)
	box.add_child(_hull)
	_boost = UiKit.bar(Color(0.95, 0.62, 0.25), 5)
	_boost.max_value = 1.0
	_boost.step = 0.0
	box.add_child(_boost)
	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", 10)
	box.add_child(_chips)
	tip.attach(p, _ship_tip)
	_keys = UiKit.label(12, UiKit.MUTED)
	var keys := _keys
	keys.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	keys.grow_horizontal = Control.GROW_DIRECTION_BOTH
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keys.offset_bottom = -8
	_ui.add_child(keys)
	_mode = Button.new()
	_mode.focus_mode = Control.FOCUS_NONE
	_mode.add_theme_constant_override("icon_max_width", 18)
	_mode.add_theme_font_size_override("font_size", 13)
	_mode.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_mode.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_mode.offset_left = 12
	_mode.offset_bottom = -12
	_mode.pressed.connect(switch_mode)
	_ui.add_child(_mode)


func _show_mode() -> void:
	var dice := _ship.travel == "dice"
	_keys.text = HINTS["dice" if dice else "fly"]
	_mode.text = "Tab  Fly yourself" if dice else "Tab  Roll dice"
	_mode.icon = UiKit.icon("travel" if dice else "dice")
	_boost.visible = not dice


## สลับระหว่างขับเองกับทอยเต๋า
func switch_mode() -> void:
	if busy:
		return
	hold()
	_ship.travel = "fly" if trip.on else "dice"
	_show_mode()
	if trip.on:
		trip.finish()
	else:
		await trip.begin()
	save()
	await release()


## สถานที่ที่ลงจอดได้ตอนนี้ ("" = ไม่มี)
func here() -> String:
	return trip.place() if trip.on else map.near()


func _ship_tip() -> Array:
	var s := _ship.stats()
	var body := "Hull %d / %d   Shield %d   Energy %d\nGold %d   Salvage %d   Repair kits %d" % [_ship.hull, s.hull, s.shield, s.energy, _player.gold, _ship.scrap, _ship.kits]
	if _ship.charge > 0:
		body += "\nNext battle starts with +%d Energy" % _ship.charge
	for m in _ship.modules:
		body += "\n%s: %s" % [SpaceData.MODULES[m].name, SpaceData.MODULES[m].desc]
	return ["Your ship", body + ("" if trip.on else "\nThe orange bar is boost.")]


func _refresh() -> void:
	_hull.max_value = _ship.max_hull()
	_hull.value = _ship.hull
	_hull_num.text = "%d / %d" % [_ship.hull, _ship.max_hull()]
	UiKit.clear(_chips)
	var all := [["gold", str(_player.gold)], ["salvage", str(_ship.scrap)], ["ship_kit", str(_ship.kits)]]
	if _ship.charge > 0:
		all.append(["energy_on", "+%d" % _ship.charge])
	for c: Array in all:
		var chip := UiKit.chip(c[0], c[1], 17)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_chips.add_child(chip)


## ข้อความสั้นลอยขึ้นจากยาน
func toast(text: String, color := UiKit.GOLD) -> void:
	var l := UiKit.label(17, color, text)
	l.add_theme_constant_override("outline_size", 7)
	_feed.add_child(l)
	l.reset_size()
	l.position = at(map.hero.position) - Vector2(l.size.x * 0.5, 58 + 22 * ((_feed.get_child_count() - 1) % 4))
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 34, 1.2).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.8)
	tw.tween_callback(l.queue_free)


func at(p: Vector3) -> Vector2:
	return map.camera.unproject_position(p) / Vector2(_view.size) * _screen.size


# ---------------------------------------------------------------- ป้ายสถานที่
func _build_marks() -> void:
	for id: String in SpaceData.PLACES:
		var d: Dictionary = SpaceData.PLACES[id]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("normal", UiKit.panel(4, 0.66, Color(0.7, 0.55, 0.32, 0.55)))
		for s in ["hover", "pressed"]:
			b.add_theme_stylebox_override(s, UiKit.panel(4, 0.92, UiKit.GOLD))
		var row := UiKit.chip(d.icon, d.name, 22, UiKit.GOLD)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.position = Vector2(5, 4)
		b.add_child(row)
		b.pressed.connect(_clicked.bind(id))
		tip.attach(b, func() -> Array: return [d.name, d.desc + _place_note(id), "" if here() == id else ("%d steps away" % SpaceLanes.steps_to(trip.node, id) if trip.on else "Click to fly there")])
		_ui.add_child(b)
		_marks[id] = b


## สถานะของสถานที่วันนี้
func _place_note(id: String) -> String:
	var cases := "\nCases closed: %d / %d" % [PlanetCases.cleared(_ship, id), PlanetData.cases(id).size()] if PlanetData.has(id) else ""
	match SpaceData.PLACES[id].kind:
		"mine", "skim":
			return cases if _ship.can_do(id, state.day) else cases + ("\nDrilling is done for today." if id == "palewick" else "\nSkimming is done for today.")
		"wreck":
			return "" if _ship.can_do(id, state.day, SpaceData.WRECK_DAYS) else "\nSearched. Something new may drift in later."
		"fort":
			return "" if not _ship.beaten.has(SpaceData.BOSS) else "\nThe Red Regent has fallen here before."
	return cases


func _place_marks() -> void:
	var near := here()
	var size := _screen.size
	for id: String in _marks:
		var b: Button = _marks[id]
		var d: Dictionary = SpaceData.PLACES[id]
		var at := at(StarMap.flat(d.pos) + StarMap.away() * (d.size * 0.5) + Vector3(0, d.size * 0.42, -d.size * 0.3))
		var far := not Rect2(40, 60, size.x - 80, size.y - 100).has_point(at)
		var row: HBoxContainer = b.get_child(0)
		var text: Label = row.get_child(1)
		text.visible = not far or id == near or b.is_hovered()
		text.text = "E  " + d.name if id == near else d.name
		row.reset_size()
		b.size = row.get_combined_minimum_size() + Vector2(10, 8)
		at -= Vector2(b.size.x * 0.5, b.size.y)
		if far: # อยู่นอกจอ: เกาะขอบจอฝั่งที่อยู่
			var c := size * 0.5
			var way := at + b.size * 0.5 - c
			var k := minf((c.x - 36) / maxf(absf(way.x), 1.0), (c.y - 40) / maxf(absf(way.y), 1.0))
			at = c + way * minf(k, 1.0) - b.size * 0.5
		b.position = at.clamp(Vector2(6, 6), size - b.size - Vector2(6, 26)).round()
		b.modulate.a = 1.0 if id == near or b.is_hovered() else (0.6 if far else 0.9)
		b.visible = not busy or trip.asking
		b.z_index = 1 if id == near else 0
	var taken: Array[Rect2] = [_mini.get_rect().grow(4), Rect2(8, 8, 204, 94)] # ป้ายไม่ทับแผนที่ย่อ การ์ดยาน และกันเอง: เลื่อนลง
	for id: String in _marks:
		var b: Button = _marks[id]
		for r in taken:
			if b.get_rect().intersects(r):
				b.position.y = minf(r.end.y + 3, size.y - b.size.y - 26)
		taken.append(b.get_rect())


func _clicked(id: String) -> void:
	if busy:
		return
	if here() == id:
		use()
	elif trip.on:
		toast("%s: %d steps" % [SpaceData.PLACES[id].name, SpaceLanes.steps_to(trip.node, id)], UiKit.MUTED)
	else:
		map.goal = id
		toast("Autopilot: " + SpaceData.PLACES[id].name, UiKit.MUTED)


# ---------------------------------------------------------------- แผนที่ย่อ
func _build_mini() -> void:
	_mini = Control.new()
	_mini.custom_minimum_size = Vector2(186, 93)
	_mini.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_mini.offset_left = -198
	_mini.offset_right = -12
	_mini.offset_top = 12
	_mini.offset_bottom = 105
	_mini.draw.connect(_draw_mini)
	_mini.gui_input.connect(func(e: InputEvent) -> void: # คลิกใกล้สถานที่ = บินไป
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not busy:
			var best := ""
			for id: String in SpaceData.PLACES:
				var far := _on_mini(SpaceData.PLACES[id].pos).distance_to(e.position)
				if far < 14.0 and (best == "" or far < _on_mini(SpaceData.PLACES[best].pos).distance_to(e.position)):
					best = id
			if best != "":
				_clicked(best))
	tip.attach(_mini, func() -> Array: return ["Star map", "Enemies get stronger to the right.\nClick a place to go there or see how far it is."])
	_ui.add_child(_mini)


func _on_mini(p: Vector2) -> Vector2:
	return (p / SpaceData.HALF * 0.5 + Vector2(0.5, 0.5)) * _mini.size


func _draw_mini() -> void:
	_mini.draw_style_box(UiKit.panel(0, 0.7), Rect2(Vector2.ZERO, _mini.size))
	for x: float in [-4.0, 24.0]: # เส้นแบ่งเขต
		_mini.draw_dashed_line(_on_mini(Vector2(x, -SpaceData.HALF.y)), _on_mini(Vector2(x, SpaceData.HALF.y)), Color(0.8, 0.7, 0.6, 0.25), 1.0, 3.0)
	for id: String in SpaceData.PLACES:
		var d: Dictionary = SpaceData.PLACES[id]
		var c: Color = {"land": UiKit.GOLD, "fort": UiKit.BAD, "dock": Color(0.55, 0.85, 1.0)}.get(d.kind, UiKit.MUTED)
		_mini.draw_circle(_on_mini(d.pos), 3.6 if d.kind in ["land", "fort"] else 2.8, c)
		if map.goal == id:
			_mini.draw_arc(_on_mini(d.pos), 6.0, 0, TAU, 16, Color.WHITE, 1.0)
	if trip.on:
		for n in SpaceLanes.nodes():
			_mini.draw_rect(Rect2(_on_mini(n.pos), Vector2.ONE), Color(0.9, 0.82, 0.62, 0.7))
	for f in ([] if trip.on else map.foes):
		_mini.draw_rect(Rect2(_on_mini(StarMap.plane(f.node.position)) - Vector2.ONE, Vector2(2, 2) if not f.chase else Vector2(4, 4)), Color(1.0, 0.4, 0.3))
	var me := _on_mini(map.pos())
	var way := Vector2.from_angle(map.heading())
	_mini.draw_colored_polygon(PackedVector2Array([me + way * 6, me - way * 4 + way.orthogonal() * 4, me - way * 4 - way.orthogonal() * 4]), Color.WHITE)


# ================================================================ บังคับยาน
func _process(delta: float) -> void:
	if map == null or map.camera == null:
		return
	if not _fighting:
		get_tree().root.disable_3d = true
	_t += delta
	map.live(delta, not busy)
	_mode.visible = not busy
	if trip.on:
		if not map.sailing:
			map.coast(delta)
		_zone.text = SpaceData.ZONES[SpaceData.zone_at(map.pos())]
		_mini.queue_redraw()
	_place_marks()
	if busy or trip.on:
		_holding = false
		return
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v == Vector2.ZERO:
		v = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if v == Vector2.ZERO and _holding:
		var to := _screen.get_local_mouse_position() - at(map.hero.position)
		to.y /= sin(deg_to_rad(StarMap.PITCH))
		if to.length() > 24.0:
			v = to.normalized() * clampf(to.length() / 130.0, 0.35, 1.0)
	var fire := Input.is_physical_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	map.steer(v, Input.is_key_pressed(KEY_SHIFT), fire, delta)
	_boost.value = map.boost
	_zone.text = SpaceData.ZONES[SpaceData.zone_at(map.pos())]
	_mini.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if busy or map == null:
		return
	var k := event as InputEventKey
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_menu()
	elif k != null and k.pressed and not k.echo and k.physical_keycode == KEY_TAB:
		get_viewport().set_input_as_handled()
		switch_mode()
	elif k != null and k.pressed and not k.echo and k.physical_keycode in [KEY_E, KEY_ENTER, KEY_SPACE]:
		get_viewport().set_input_as_handled() # ไม่ให้ Space ไปทอยเต๋าข้างหลัง
		if k.physical_keycode != KEY_SPACE:
			use()
		elif trip.on:
			trip.roll()


func hold() -> void:
	busy = true
	map.stop()


func release() -> void:
	if trip.on:
		trip.settle()
	state.notify()
	await get_tree().create_timer(0.15).timeout
	busy = false


func _menu() -> void:
	hold()
	if trip.on:
		var swap := await dialogs.choose("Ship's computer", ["Keep going", "Fly the ship yourself"]) == 1
		await release()
		if swap:
			switch_mode()
		return
	var home: String = SpaceData.STAGE_PLACE[_player.stage]
	var pick := await dialogs.choose("Ship's computer", ["Keep flying", "Autopilot to %s" % SpaceData.PLACES[home].name, "Autopilot to Anvil Dock"])
	await release()
	if pick > 0:
		_clicked(home if pick == 1 else "anvil")


# ================================================================ เก็บของ / ชน / ต่อสู้
func gain(kind: String, amount: int) -> void:
	match kind:
		"scrap":
			toast("+%d Salvage" % _ship.add_scrap(amount))
		"gold":
			var g := roundi(amount * _player.gold_mult())
			_player.gold += g
			toast("+%d Gold" % g)
		"kit":
			if _ship.kits < SpaceData.KITS_MAX:
				_ship.kits += 1
				toast("+1 Repair kit", UiKit.GOOD)
			else:
				toast("+%d Salvage" % _ship.add_scrap(4))
	_refresh()


func _on_bumped(damage: int) -> void: # ชนหินไม่ทำให้ยานพัง เหลืออย่างน้อย 1
	var lost := mini(damage, _ship.hull - 1)
	if lost > 0:
		_ship.hull -= lost
		toast("-%d hull" % lost, UiKit.BAD)
		_refresh()


func _on_met(foe: Dictionary, ambush: bool) -> void:
	if busy:
		return
	hold()
	var result := await fight(foe.id, ambush)
	if result == "win":
		map.remove_foe(foe, true)
	elif result == "run":
		map.calm(foe)
	else:
		map.calm(foe, 2.0)
	save()
	await release()


## สู้ยาน 1 ครั้ง เขียนผลกลับ แสดงรางวัล · คืน "win" / "lose" / "run"
func fight(enemy: String, ambush := false) -> String:
	_fighting = true
	_ui.visible = false
	var ui := ShipBattleUI.new()
	add_child(ui)
	var final: Dictionary = await ui.start(_ship.battle_config(_player, enemy, randi(), ambush), _ship.look())
	_fighting = false
	ui.queue_free()
	await get_tree().process_frame
	_ui.visible = true
	var got := _ship.apply_result(_player, final)
	match final.result:
		"win":
			var ups := _player.gain_exp(got.exp)
			var text := "Victory! Got %d EXP, %d Gold and %d Salvage." % [got.exp, got.gold, got.scrap]
			if ups > 0:
				text += "\nLEVEL UP! Now Lv %d." % _player.level
			if got.module != "":
				text += "\nYou pulled a module from the wreck: %s\n%s" % [SpaceData.MODULES[got.module].name, SpaceData.MODULES[got.module].desc]
			state.notify()
			await dialogs.message(text)
		"lose":
			var dock: Dictionary = SpaceData.PLACES.anvil
			map.warp(dock.pos + Vector2(0, dock.size * 0.5 + 1.2))
			state.notify()
			await dialogs.message("A tug from Anvil Dock drags your ship home.\nIt cost you %d Gold and %d Salvage, and the hull is only half fixed." % [got.lost_gold, got.lost_scrap])
	return final.result


# ================================================================ สถานที่
func use() -> void:
	var id := here() if map != null else ""
	if busy or id == "":
		return
	hold()
	await call("_use_" + SpaceData.PLACES[id].kind, id)
	map.refit()
	save()
	if _stage != "":
		closed.emit()
		return
	await release()


func _use_land(id: String) -> void:
	var d: Dictionary = SpaceData.PLACES[id]
	var text := "%s\n%s" % [d.name.to_upper(), d.desc]
	if not PlanetData.has(id):
		if await dialogs.choose(text, ["Land here", "Keep flying"]) == 0:
			_stage = d.stage
		return
	match await dialogs.choose(text, [_explore_text(id), "Go to the desert board", "Keep flying"]):
		0:
			await _explore(id)
		1:
			_stage = d.stage


func _explore_text(id: String) -> String:
	return "Land and explore  (cases %d / %d)" % [PlanetCases.cleared(_ship, id), PlanetData.cases(id).size()]


## ลงไปเดินบนดาว (planet_visit.gd) แล้วกลับมาที่แผนที่อวกาศ
func _explore(id: String) -> void:
	_fighting = true
	_ui.visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var visit := PlanetVisit.new()
	visit.autosave = autosave
	get_tree().root.add_child(visit)
	await visit.run(state, dialogs, id)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_ui.visible = true
	_fighting = false


## ดาวที่มีทั้งงานในยานและพื้นผิวให้เดิน: คืน true = เลือกงานในยาน
func _ask_orbit(id: String, job: String) -> bool:
	var d: Dictionary = SpaceData.PLACES[id]
	match await dialogs.choose("%s\n%s" % [d.name.to_upper(), d.desc], [_explore_text(id), job, "Keep flying"]):
		0:
			await _explore(id)
		1:
			return true
	return false


func _use_dock(_id: String) -> void:
	await _yard.open(state)


## เจาะแร่: ยิ่งลึกยิ่งได้มาก แต่ถ้ำอาจถล่ม
func _use_mine(id: String) -> void:
	if not await _ask_orbit(id, "Drill for Salvage"):
		return
	if not _ship.can_do(id, state.day):
		await dialogs.message("The drill is still cooling down. Come back tomorrow.")
		return
	var haul := 0
	var depth := 0
	while depth < SpaceData.MINE_GAIN.size():
		var opts := ["Drill deeper  (+%d Salvage, %d%% cave-in)" % [SpaceData.MINE_GAIN[depth], roundi(SpaceData.MINE_RISK[depth] * 100)]]
		opts.append("Leave with %d Salvage" % haul if depth > 0 else "Not today")
		var pick := await dialogs.choose("PALEWICK MINE - depth %d\nIn the hold: %d Salvage" % [depth, haul], opts)
		if pick == 1:
			break
		_ship.done[id] = state.day
		if randf() < SpaceData.MINE_RISK[depth]:
			@warning_ignore("integer_division")
			haul = haul / 2
			var hurt := mini(ceili(_ship.max_hull() * 0.1), _ship.hull - 1)
			_ship.hull -= hurt
			await dialogs.message("The ice cracks and the shaft caves in!\nYou lost half the haul and %d hull." % hurt)
			break
		haul += SpaceData.MINE_GAIN[depth]
		depth += 1
	if haul > 0:
		await dialogs.message("You bring up %d Salvage." % _ship.add_scrap(haul))


func _use_skim(id: String) -> void:
	if not await _ask_orbit(id, "Skim the clouds"):
		return
	if not _ship.can_do(id, state.day):
		await dialogs.message("Your tanks are still venting. Come back tomorrow.")
		return
	match await dialogs.choose("OLD BRUME\nSkim the clouds for fuel. Your next battle starts with more Energy.",
			["Skim the top  (+1 Energy)", "Dive deep  (+3 Energy, 40% lightning)", "Leave"]):
		0:
			_ship.charge = maxi(_ship.charge, 1)
			await dialogs.message("A clean pass. Next battle: +1 starting Energy.")
		1:
			if randf() < 0.4:
				var hurt := mini(ceili(_ship.max_hull() * 0.14), _ship.hull - 1)
				_ship.hull -= hurt
				_ship.charge = maxi(_ship.charge, 1)
				await dialogs.message("Lightning rakes the hull for %d damage!\nYou got away with +1 starting Energy." % hurt)
			else:
				_ship.charge = maxi(_ship.charge, 3)
				await dialogs.message("The tanks are glowing. Next battle: +3 starting Energy.")
		_:
			return
	_ship.done[id] = state.day


func _use_wreck(id: String) -> void:
	if not _ship.can_do(id, state.day, SpaceData.WRECK_DAYS):
		await dialogs.message("You already searched this wreck. Come back in %d day(s)." % (SpaceData.WRECK_DAYS - state.day + int(_ship.done[id])))
		return
	if await dialogs.choose("THE QUIET STAR\nHer beacon has been blinking for forty years. Nobody ever answered.", ["Board her", "Leave"]) != 0:
		return
	_fighting = true
	_ui.visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var wreck := WreckVisit.new()
	get_tree().root.add_child(wreck)
	var got: Dictionary = await wreck.run(state, dialogs)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_ui.visible = true
	_fighting = false
	if got.took: # ยังไม่ได้หยิบอะไรเลย = กลับมาใหม่ได้
		_ship.done[id] = state.day
	if not got.core:
		await dialogs.message("You leave the wreck without the data core.")
		return
	var text := "Your computer reads the data core. Got %d Salvage." % _ship.add_scrap(randi_range(12, 18))
	var left := _ship.missing_modules()
	if not left.is_empty():
		var m: String = left.pick_random()
		_ship.add_module(m)
		text += "\nIts ship module still works: %s\n%s" % [SpaceData.MODULES[m].name, SpaceData.MODULES[m].desc]
	await dialogs.message(text)


func _use_fort(id: String) -> void:
	var again := _ship.beaten.has(SpaceData.BOSS)
	if again and not _ship.can_do(id, state.day, SpaceData.WRECK_DAYS):
		await dialogs.message("The Bastion is dark. The Regent's crew is still putting the flagship back together.")
		return
	var text := "REDLINE BASTION\nThe guns turn toward you. The Red Regent's flagship leaves its berth."
	if not again:
		text += "\n(A boss. You can't escape from this fight.)"
	if await dialogs.choose(text, ["Fight the Red Regent", "Turn back"]) != 0:
		return
	if await fight(SpaceData.BOSS) == "win":
		_ship.done[id] = state.day
		if not again:
			await dialogs.message("The Red Regent has fallen. This sector is yours, Commander!")
