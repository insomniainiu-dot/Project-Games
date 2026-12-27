class_name RoomVisit
extends CanvasLayer
## หน้าควบคุมของห้องที่เดินเองได้ (WalkRoom) ทับหน้าอื่น: จอภาพ ม่านดำ ป้ายไอคอนเหนือจุดใช้งาน ปุ่มเดิน/ใช้
## สืบทอดแล้วบอก _info(id) กับ _use(id):  game/mothership_visit.gd (โถงยานแม่), game/space/wreck_visit.gd (ซากยาน)
##   await _enter(สร้างห้อง)  ->  ใน callback เรียก _show(room, ชื่อ) แล้ว _build_marks()  ->  await closed  ->  await _fade(1)

signal closed

var _dialogs: Dialogs
var _room: WalkRoom
var _view := SubViewport.new()
var _screen: TextureRect
var _marks := {}
var _tip := HoverTip.new()
var _black := ColorRect.new()
var _title: Label
var _keys: Label
var _exit := "gate" # จุดทางออก (Esc)
var _busy := true
var _fighting := false # มีหน้าอื่นบังอยู่ (ฉากต่อสู้)


func _init() -> void:
	layer = 3 # ทับ HUD กระดาน (2) แต่ใต้กล่องข้อความ (5)


## ไอคอน ชื่อสั้น รายละเอียดเมื่อชี้
func _info(_id: String) -> Array:
	return ["travel", "", ""]


func _use(_id: String) -> void:
	pass


## ปิดม่าน สร้างห้อง แล้วเปิดม่าน
func _enter(build: Callable) -> void:
	_black.color = Color(0.03, 0.025, 0.03)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.modulate.a = 0.0
	add_child(_black)
	await _fade(1.0)
	build.call()
	move_child(_black, -1)
	for i in 4: # ให้ฉากวาดเสร็จก่อนเปิดม่าน
		await get_tree().process_frame
	await _fade(0.0)
	_busy = false


func _fade(to: float) -> void:
	_black.mouse_filter = Control.MOUSE_FILTER_STOP if to > 0.0 else Control.MOUSE_FILTER_IGNORE
	await create_tween().tween_property(_black, "modulate:a", to, 0.3).finished


func _show(room: WalkRoom, title: String) -> void:
	_room = room
	var root := get_tree().root
	_view.own_world_3d = true
	_view.msaa_3d = root.msaa_3d
	_view.screen_space_aa = root.screen_space_aa
	_view.positional_shadow_atlas_size = 2048
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_fit()
	get_window().size_changed.connect(_fit)
	_screen = TextureRect.new()
	_screen.texture = _view.get_texture()
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP # กันคลิกทะลุไปปุ่มกระดาน
	add_child(_screen)
	_view.add_child(room)
	_title = UiKit.label(19, UiKit.GOLD, title)
	_title.position = Vector2(16, 12)
	add_child(_title)
	_keys = UiKit.label(13, UiKit.MUTED, "WASD walk   Shift run   E use   or click an icon")
	_keys.position = Vector2(16, 40)
	add_child(_keys)
	add_child(_tip)
	root.disable_3d = true


func _fit() -> void:
	_view.size = get_window().size.max(Vector2i(64, 64))


# ================================================================ ป้ายไอคอนเหนือจุดใช้งาน
func _build_marks() -> void:
	for id: String in _marks:
		_marks[id].queue_free()
	_marks.clear()
	for id: String in _room.stations():
		var info := _info(id)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("normal", UiKit.panel(4, 0.62, Color(0.7, 0.55, 0.32, 0.5)))
		for s in ["hover", "pressed"]:
			b.add_theme_stylebox_override(s, UiKit.panel(4, 0.92, UiKit.GOLD))
		var row := UiKit.chip(info[0], info[1], 17 if info[0] == "talk" else 22, UiKit.GOLD)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.position = Vector2(5, 4)
		b.add_child(row)
		b.set_meta("text", row.get_child(1))
		b.set_meta("name", info[1])
		b.pressed.connect(_clicked.bind(id))
		_tip.attach(b, func() -> Array: return [info[1], info[2]])
		add_child(b)
		move_child(b, _screen.get_index() + 1)
		_marks[id] = b


func _place_marks(near: String) -> void:
	var bob := roundf(sin(Time.get_ticks_msec() * 0.004) * 2.0)
	var all := _room.stations()
	for id: String in _marks:
		var b: Button = _marks[id]
		if not all.has(id): # จุดที่ใช้ไปแล้ว
			b.visible = false
			continue
		var on := id == near
		var text: Label = b.get_meta("text")
		text.visible = on
		text.text = "E  " + str(b.get_meta("name"))
		var row: Control = b.get_child(0)
		row.reset_size()
		b.size = row.get_combined_minimum_size() + Vector2(10, 8)
		var at := _room.camera.unproject_position(all[id].pos) / Vector2(_view.size) * _screen.size
		b.position = (at - Vector2(b.size.x * 0.5, b.size.y) + Vector2(0, 0.0 if on else bob)).round()
		b.visible = not _busy and at.x > -40.0 and at.x < _screen.size.x + 40.0
		b.modulate.a = 1.0 if on or b.is_hovered() else 0.78
		b.z_index = 1 if on else 0


func _clicked(id: String) -> void:
	if _busy:
		return
	if _room.nearest() == id:
		_use(id)
	else:
		_room.walk_to(id)


# ================================================================ เดิน / กดใช้
func _process(delta: float) -> void:
	if _room == null:
		return
	if not _fighting: # ฉากต่อสู้คืนค่านี้ตอนปิด: กระดานยังถูกบังอยู่ ไม่ต้องวาด
		get_tree().root.disable_3d = true
	if _busy:
		_place_marks("")
		return
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v == Vector2.ZERO:
		v = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var going := _room.goal
	var arrived := _room.step(v, Input.is_key_pressed(KEY_SHIFT), delta)
	_place_marks(_room.nearest())
	if arrived:
		_use(going)


func _unhandled_input(event: InputEvent) -> void:
	if _busy or _room == null:
		return
	var k := event as InputEventKey
	var use := event.is_action_pressed("ui_accept") or (k != null and k.pressed and not k.echo and k.physical_keycode == KEY_E)
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_use(_exit)
	elif use:
		get_viewport().set_input_as_handled() # ไม่ให้ Space ไปทอยเต๋าข้างหลัง
		var id := _room.nearest()
		if id != "":
			_use(id)
