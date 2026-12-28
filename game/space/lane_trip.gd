class_name LaneTrip
extends Control
## โหมดทอยเต๋าของแผนที่อวกาศ: ทอย เลือกทางที่ทางแยก เดินครบแต้มแล้วเจอเหตุการณ์ของช่องนั้น (ห้ามย้อนกลับ ยกเว้นก้าวแรก)
## ผ่านหน้าดาวหรืออู่ จะแวะจอดเลยก็ได้โดยทิ้งแต้มที่เหลือ
## เครื่องยนต์ Lv 3 ทอย 2 ลูกเลือกใช้ลูกเดียว · Lv 5 ใช้สองลูกรวมกันก็ได้ (กดเลขที่ต้องการบนคีย์บอร์ดได้)

signal _picked(choice: int)

const SPARE_LEVEL := 3 # เครื่องยนต์ Lv นี้ได้เต๋าลูกที่สอง
const SUM_LEVEL := 5
const STOP := -1 # ตัวเลือก "จอดที่นี่"
const KEYS := {KEY_W: Vector2.UP, KEY_UP: Vector2.UP, KEY_S: Vector2.DOWN, KEY_DOWN: Vector2.DOWN, KEY_A: Vector2.LEFT, KEY_LEFT: Vector2.LEFT, KEY_D: Vector2.RIGHT, KEY_RIGHT: Vector2.RIGHT}

var on := false
var node := 0
var last_kind := ""
var asking := false # รอผู้เล่นเลือกทาง (ป้ายสถานที่ยังโชว์)
var _visit: SpaceVisit
var _dice: Array[Dice] = []
var _roll: Button
var _count: Label
var _options := {} # ตัวเลือก -> {"button", "at": Vector2 (บนแผนที่), "way": Vector2}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func setup(visit: SpaceVisit) -> void:
	_visit = visit
	_build_dice()


func _build_dice() -> void:
	var corner := Control.new()
	corner.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(corner)
	for i in 2:
		var die := Dice.new()
		die.size_px = 52.0
		die.roll_duration = 0.7 + 0.2 * i
		die.position = Vector2(-44 - 64 * i, -92)
		corner.add_child(die)
		_dice.append(die)
	_roll = Button.new()
	_roll.text = "Roll"
	_roll.icon = UiKit.icon("dice")
	_roll.add_theme_constant_override("icon_max_width", 20)
	_roll.add_theme_font_size_override("font_size", 16)
	_roll.focus_mode = Control.FOCUS_NONE
	_roll.custom_minimum_size = Vector2(118, 36)
	_roll.pressed.connect(roll)
	corner.add_child(_roll)
	_roll.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_roll.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_roll.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_roll.offset_left = -130
	_roll.offset_right = -12
	_roll.offset_top = -48
	_roll.offset_bottom = -12
	_count = UiKit.label(30, Color.WHITE)
	_count.add_theme_constant_override("outline_size", 9)
	add_child(_count)


## เปิดโหมดนี้: ยานเข้าไปที่ทุ่นใกล้สุด
func begin() -> void:
	on = true
	visible = true
	_visit.map.set_lanes(true)
	node = SpaceLanes.nearest(_visit.map.pos())
	var line := PackedVector2Array([_visit.map.pos(), SpaceLanes.nodes()[node].pos])
	if SpaceLanes.length(line) > 0.1:
		await _visit.map.sail(line, true)


func finish() -> void:
	on = false
	visible = false
	_visit.map.set_lanes(false)


## สถานที่ที่จอดอยู่ ("" = กลางทาง)
func place() -> String:
	return "" if _visit.map.sailing else SpaceLanes.nodes()[node].place


## หลังถูกลากกลับอู่ ยานย้ายที่เอง: กลับเข้าเส้นทาง
func settle() -> void:
	var here: Vector2 = SpaceLanes.nodes()[node].pos
	if here.distance_to(_visit.map.pos()) > 0.2:
		node = SpaceLanes.nearest(_visit.map.pos())
		_visit.map.warp(SpaceLanes.nodes()[node].pos)


func dice_count() -> int:
	return 2 if _visit.state.ship.levels.engine >= SPARE_LEVEL else 1


func _process(_delta: float) -> void:
	if not on:
		return
	_roll.visible = not _visit.busy
	for i in 2:
		_dice[i].visible = i < dice_count()
	var hero := _visit.at(_visit.map.hero.position)
	_count.reset_size()
	_count.position = (hero - Vector2(_count.size.x * 0.5, 74)).round()
	for id: int in _options:
		var o: Dictionary = _options[id]
		if o.has("at"):
			var b: Button = o.button
			var p := _visit.at(StarMap.flat(o.at))
			p = hero + (p - hero).normalized() * maxf((p - hero).length(), 74.0)
			b.position = (p - b.size * 0.5).clamp(Vector2(6, 6), size - b.size - Vector2(6, 26)).round()


func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if not on or not asking or k == null or not k.pressed or k.echo:
		return
	var code := k.physical_keycode if k.physical_keycode != 0 else k.keycode
	if code in [KEY_E, KEY_ENTER, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		if _options.has(STOP) and code != KEY_SPACE:
			_picked.emit(STOP)
	elif code >= KEY_0 and code <= KEY_9:
		for id: int in _options:
			if _options[id].get("digit", -1) == code - KEY_0:
				get_viewport().set_input_as_handled()
				_picked.emit(id)
				return
	elif KEYS.has(code):
		get_viewport().set_input_as_handled()
		var best := -9
		for id: int in _options:
			if _options[id].has("way") and _options[id].way.dot(KEYS[code]) > 0.35 and (best == -9 or _options[id].way.dot(KEYS[code]) > _options[best].way.dot(KEYS[code])):
				best = id
		if best != -9:
			_picked.emit(best)


# ================================================================ หนึ่งตา
func roll() -> void:
	if not on or _visit.busy:
		return
	_visit.hold()
	var steps := await _throw()
	await walk(steps)
	if place() == "":
		await _land()
	_visit.save()
	await _visit.release()
	if place() != "":
		_visit.use()


## ทอยแล้วให้เลือกแต้มเมื่อมีสองลูก
func _throw() -> int:
	var n := dice_count()
	for i in n:
		_dice[i].roll()
	while _dice[0].is_rolling or _dice[1].is_rolling:
		await get_tree().process_frame
	var a := _dice[0].value
	if n == 1:
		return a
	var b := _dice[1].value
	var picks: Array[int] = [a]
	if b != a:
		picks.append(b)
	if _visit.state.ship.levels.engine >= SUM_LEVEL:
		picks.append(a + b)
	picks.sort()
	if picks.size() == 1:
		return a
	for i in picks.size():
		var button := _button("dice", str(picks[i]), 24)
		button.position = Vector2(size.x - 160 - 62 * (picks.size() - i), size.y - 108)
		button.mouse_entered.connect(func() -> void: _visit.map.lanes.aim_at(SpaceLanes.ends(node, -1, picks[i])))
		_visit.tip.attach(button, func() -> Array: return ["Move %d" % picks[i], "The gold rings show where you can stop.\nOr press %d." % (picks[i] if picks[i] < 10 else 0)])
		_options[i] = {"button": button, "digit": picks[i] if picks[i] < 10 else 0}
	return picks[await _ask()]


## เดินทีละช่อง คืนเมื่อครบแต้มหรือเลือกจอด
func walk(steps: int) -> void:
	var map := _visit.map
	var from := -1
	while steps > 0:
		_count.text = str(steps)
		map.lanes.aim_at(SpaceLanes.ends(node, from, steps))
		var ways := SpaceLanes.onward(node, from)
		var next: int = ways[0]
		var stop_here: bool = from != -1 and SpaceLanes.nodes()[node].place != ""
		if ways.size() > 1 or stop_here:
			next = await _ask_way(ways, stop_here)
			if next == STOP:
				break
		steps -= 1
		# ชะลอเฉพาะตอนต้องหยุด: ครบแต้ม หรือข้างหน้ามีให้เลือก
		var halt: bool = steps == 0 or SpaceLanes.nodes()[next].place != "" or SpaceLanes.onward(next, node).size() > 1
		await map.sail(SpaceLanes.path(node, next), halt)
		from = node
		node = next
	_count.text = ""
	map.lanes.aim_at([])


func _ask_way(ways: Array, stop_here: bool) -> int:
	for n: int in ways:
		var line := SpaceLanes.path(node, n)
		var to := SpaceLanes.ahead(node, n)
		var d: Dictionary = SpaceData.PLACES[to.place]
		var b := _button(d.icon, str(to.steps), 22)
		_visit.tip.attach(b, func() -> Array: return ["To " + d.name, "%d steps away.\n%s" % [to.steps, d.desc]])
		var at := SpaceLanes.along(line, 2.9)
		_options[n] = {"button": b, "at": at, "way": (at - SpaceLanes.nodes()[node].pos).normalized()}
	if stop_here:
		var d: Dictionary = SpaceData.PLACES[SpaceLanes.nodes()[node].place]
		var b := _button(d.icon, "E  Dock here", 22)
		_visit.tip.attach(b, func() -> Array: return [d.name, d.desc + "\nDocking ends this move."])
		_options[STOP] = {"button": b, "at": SpaceLanes.nodes()[node].pos + Vector2(0, 3.0)}
	return await _ask()


func _ask() -> int:
	asking = true
	var choice: int = await _picked
	asking = false
	for id: int in _options:
		_options[id].button.queue_free()
	_options.clear()
	return choice


func _button(pic: String, text: String, px: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", UiKit.panel(4, 0.8, UiKit.GOLD))
	for s in ["hover", "pressed"]:
		b.add_theme_stylebox_override(s, UiKit.panel(4, 0.96, Color.WHITE))
	var row := UiKit.chip(pic, text, px, UiKit.GOLD)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(6, 4)
	b.add_child(row)
	add_child(b)
	b.size = row.get_combined_minimum_size() + Vector2(12, 8)
	b.pressed.connect(func() -> void:
		for id: int in _options:
			if _options[id].button == b:
				_picked.emit(id)
				return)
	return b


# ================================================================ เหตุการณ์ของช่อง
func _land() -> void:
	var zone := SpaceData.zone_at(SpaceLanes.nodes()[node].pos)
	last_kind = LaneEvents.pick(zone, last_kind, randf())
	await _reveal(last_kind)
	await LaneEvents.play(last_kind, _visit, zone)
	settle()


func _reveal(kind: String) -> void:
	var d: Dictionary = LaneEvents.KINDS[kind]
	await _pop(d.icon, d.name, _visit.at(_visit.map.hero.position))


## ไอคอนของเหตุการณ์เด้งขึ้นเหนือยาน (หรือตัวผู้เล่น)
func _pop(icon: String, text: String, over: Vector2) -> void:
	var box := UiKit.chip(icon, text, 34, UiKit.GOLD)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.reset_size()
	box.pivot_offset = box.size * 0.5
	box.position = (over - Vector2(box.size.x * 0.5, 96)).round()
	box.scale = Vector2.ONE * 0.2
	var tw := box.create_tween()
	tw.tween_property(box, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.55)
	await tw.finished
	box.queue_free()


## รูหนอน: โผล่ที่ช่องกลางทางช่องไหนก็ได้
func jump() -> void:
	var all := range(SpaceLanes.nodes().size()).filter(func(i: int) -> bool: return SpaceLanes.nodes()[i].place == "" and i != node)
	await _visit.fade(1.0)
	node = all.pick_random()
	_visit.map.warp(SpaceLanes.nodes()[node].pos)
	await _visit.fade(0.0)
	_visit.toast(SpaceData.ZONES[SpaceData.zone_at(_visit.map.pos())], UiKit.MUTED)
