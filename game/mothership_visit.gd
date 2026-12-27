class_name MothershipVisit
extends CanvasLayer
## ผู้เล่นเดินอยู่ในโถงยานแม่ ทับหน้ากระดาน: ภาพฉาก ป้ายไอคอนบนจุดใช้งาน และเมนูของแต่ละจุด
##   var v := MothershipVisit.new();  root.add_child(v);  await v.run(player, state, dialogs, services, spar, windows)
## ฉาก/การเดินอยู่ที่ world/mothership_hall.gd · ผลของแต่ละกิจกรรมอยู่ที่ game/home_services.gd

signal closed

const INFO := { # ไอคอน ชื่อสั้น รายละเอียดเมื่อชี้
	"gate": ["flee", "Leave", "Back to the board. (Esc)"],
	"rack": ["armor", "Suit rack", "Change your job or your equipment."],
	"orb": ["orb", "Memory orb", "Spend or refund passive points."],
	"pod": ["item_medkit", "Med pod", "Rest: full HP, and fatigue is gone."],
	"supply": ["bag", "Supplies", "One free item every day."],
	"sim": ["sim", "Simulator", "Fight a hologram. You can't be hurt, and nothing from your bag is used up.\nFirst win each day gives EXP."],
	"table": ["dice", "Dice table", "Bet Gold on two dice against the crew.\nThree rounds a day."],
}

var _player: PlayerStats
var _state: GameState
var _dialogs: Dialogs
var _services: HomeServices
var _spar: Callable # await _spar.call(player, monster_id) -> "win" / "lose" / "run"
var _windows := {} # "equip" / "passive" -> หน้าต่างที่มี open(player)
var _view := SubViewport.new()
var _screen: TextureRect
var _hall: MothershipHall
var _marks := {}
var _tip: HoverTip
var _hud: Hud
var _black: ColorRect
var _title: Label
var _keys: Label
var _leaving := false
var _skip := false
var _busy := true
var _fighting := false


func _init() -> void:
	layer = 3 # ทับ HUD กระดาน (2) แต่ใต้กล่องข้อความ (5)


func run(player: PlayerStats, state: GameState, dialogs: Dialogs, services: HomeServices, spar: Callable, windows := {}) -> void:
	_player = player
	_state = state
	_dialogs = dialogs
	_services = services
	_spar = spar
	_windows = windows
	_black = ColorRect.new()
	_black.color = Color(0.03, 0.025, 0.03)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.modulate.a = 0.0
	add_child(_black)
	await _fade(1.0)
	_build()
	for i in 4: # ให้ฉากวาดเสร็จก่อนเปิดม่าน
		await get_tree().process_frame
	await _fade(0.0)
	_busy = false
	await closed
	_busy = true
	await _take_off()
	await _fade(1.0)
	_state.changed.disconnect(_refresh)
	get_tree().root.disable_3d = false
	queue_free()


## ฉากออกเดินทาง: เดินขึ้นยานแล้วบินออก กดปุ่มใดก็ได้หรือคลิกเพื่อข้าม
func _take_off() -> void:
	_hud.visible = false
	_title.visible = false
	_keys.text = "Any key to skip"
	_hall.depart()
	_skip = false
	_leaving = true
	while not _hall.departed and not _skip:
		await get_tree().process_frame


func _fade(to: float) -> void:
	_black.mouse_filter = Control.MOUSE_FILTER_STOP if to > 0.0 else Control.MOUSE_FILTER_IGNORE
	await create_tween().tween_property(_black, "modulate:a", to, 0.3).finished


func _build() -> void:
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
	_hall = MothershipHall.new()
	_view.add_child(_hall)
	_hall.build(_player.job, GameData.STAGES[_player.stage].wild)
	_tip = HoverTip.new()
	_title = UiKit.label(19, UiKit.GOLD, "MOTHERSHIP")
	_title.position = Vector2(16, 12)
	add_child(_title)
	_keys = UiKit.label(13, UiKit.MUTED, "WASD walk   Shift run   E use   or click an icon")
	_keys.position = Vector2(16, 40)
	add_child(_keys)
	_build_marks()
	add_child(_tip)
	_hud = Hud.new()
	_hud.layer = 4
	add_child(_hud)
	_state.changed.connect(_refresh)
	_refresh()
	move_child(_black, -1)
	root.disable_3d = true


func _fit() -> void:
	_view.size = get_window().size.max(Vector2i(64, 64))


func _refresh() -> void:
	_hud.refresh(_player, _state.day)
	_hall.hero.weak = _player.hp < _player.max_hp() * 0.3
	_hall.hero.move("walk", false)


# ================================================================ ป้ายไอคอนเหนือจุดใช้งาน
func _build_marks() -> void:
	for id: String in _marks:
		_marks[id].queue_free()
	_marks.clear()
	for id: String in _hall.stations():
		var who := id.get_slice(":", 1) if id.begins_with("talk:") else ""
		var info: Array = INFO[id] if who == "" else ["talk", who, "Talk to the %s." % who]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("normal", UiKit.panel(4, 0.62, Color(0.7, 0.55, 0.32, 0.5)))
		for s in ["hover", "pressed"]:
			b.add_theme_stylebox_override(s, UiKit.panel(4, 0.92, UiKit.GOLD))
		var row := UiKit.chip(info[0], info[1], 22 if who == "" else 17, UiKit.GOLD)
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
	var all := _hall.stations()
	for id: String in _marks:
		var b: Button = _marks[id]
		var on := id == near
		var text: Label = b.get_meta("text")
		text.visible = on
		text.text = "E  " + str(b.get_meta("name"))
		var row: Control = b.get_child(0)
		row.reset_size()
		b.size = row.get_combined_minimum_size() + Vector2(10, 8)
		var at := _hall.camera.unproject_position(all[id].pos) / Vector2(_view.size) * _screen.size
		b.position = (at - Vector2(b.size.x * 0.5, b.size.y) + Vector2(0, 0.0 if on else bob)).round()
		b.visible = not _busy and at.x > -40.0 and at.x < _screen.size.x + 40.0
		b.modulate.a = 1.0 if on or b.is_hovered() else 0.78
		b.z_index = 1 if on else 0


func _clicked(id: String) -> void:
	if _busy:
		return
	if _hall.nearest() == id:
		_use(id)
	else:
		_hall.walk_to(id)


# ================================================================ เดิน / กดใช้
func _process(delta: float) -> void:
	if _hall == null:
		return
	if not _fighting: # ฉากต่อสู้คืนค่านี้ตอนปิด: กระดานยังถูกบังอยู่ ไม่ต้องวาด
		get_tree().root.disable_3d = true
	if _busy:
		_place_marks("")
		return
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v == Vector2.ZERO:
		v = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var going := _hall.goal
	var arrived := _hall.step(v, Input.is_key_pressed(KEY_SHIFT), delta)
	_place_marks(_hall.nearest())
	if arrived:
		_use(going)


func _input(event: InputEvent) -> void:
	if not _leaving or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		_skip = true
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _busy or _hall == null:
		return
	var k := event as InputEventKey
	var use := event.is_action_pressed("ui_accept") or (k != null and k.pressed and not k.echo and k.physical_keycode == KEY_E)
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
	elif use:
		get_viewport().set_input_as_handled() # ไม่ให้ Space ไปทอยเต๋าข้างหลัง
		var id := _hall.nearest()
		if id != "":
			_use(id)


func _use(id: String) -> void:
	if _busy:
		return
	if id == "gate":
		closed.emit()
		return
	_busy = true
	_hall.stop()
	_place_marks("")
	if id.begins_with("talk:"):
		var who := id.get_slice(":", 1)
		await _dialogs.message("%s\n\"%s\"" % [who, _services.line_of(who, _player)])
	else:
		await call("_use_" + id)
	_state.notify()
	await get_tree().create_timer(0.12).timeout # กันปุ่มที่เพิ่งกดปิดกล่องข้อความมาเปิดซ้ำ
	_busy = false


# ================================================================ แต่ละจุด
func _use_pod() -> void:
	if _player.hp >= _player.max_hp() and _player.fatigue == 0:
		await _dialogs.message("The pod scans you. You're in perfect shape.")
		return
	await _services.rest(_player)


func _use_rack() -> void:
	var opts := ["Change Job"]
	if _windows.has("equip"):
		opts.append("Equipment")
	opts.append("Back")
	match opts[await _dialogs.choose("Suit rack", opts)]:
		"Change Job":
			var before := _player.job
			await _services.change_job(_player)
			if _player.job != before:
				_hall.set_job(_player.job)
				_build_marks()
		"Equipment":
			await _windows.equip.open(_player)


func _use_orb() -> void:
	var opts: Array = []
	if _windows.has("passive"):
		var pts := _player.unspent_points()
		opts.append("Open Passive Tree" + (" (%d to spend)" % pts if pts > 0 else ""))
	var reset_at := opts.size()
	opts.append(HomeServices.reset_label(_player))
	opts.append("Back")
	var pick := await _dialogs.choose("The orb shows every path your %s could take." % _player.job, opts)
	if pick == reset_at:
		await _services.reset_tree(_player)
	elif pick < reset_at:
		await _windows.passive.open(_player)


func _use_supply() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var got := HomeServices.claim_supplies(_player, _state.day, rng)
	_state.notify()
	await _dialogs.message(got if got != "" else "You already took today's supplies. Come back tomorrow.")


func _use_sim() -> void:
	var foes: Array = GameData.STAGES[_player.stage].wild
	var first := HomeServices.used_today(_player, "spar", _state.day) == 0
	var opts: Array = foes.map(func(id: String) -> String:
		return id + ("  (+%d EXP)" % maxi(1, roundi(GameData.MONSTERS[id].exp * HomeServices.SPAR_EXP)) if first else ""))
	opts.append("Back")
	var pick := await _dialogs.choose("Simulator: choose a hologram.\nYou start at full HP and lose nothing.", opts)
	if pick >= foes.size():
		return
	_fighting = true
	_hud.visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var result: String = await _spar.call(_player, foes[pick])
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_hud.visible = true
	_fighting = false
	if result != "win":
		await _dialogs.message("Simulation over. The hologram fades, and so do your bruises.")
		return
	var gain := HomeServices.spar_reward(_player, _state.day, foes[pick])
	if gain == 0:
		await _dialogs.message("Simulation won. (You already earned today's EXP.)")
		return
	var ups := _player.gain_exp(gain)
	_state.notify()
	await _dialogs.message("Simulation won! Got %d EXP.%s" % [gain, "\nLEVEL UP! Now Lv %d." % _player.level if ups > 0 else ""])


func _use_table() -> void:
	var dealer := "Infiltrator" if _player.job != "Infiltrator" else "Marksman"
	while true:
		var left := HomeServices.BETS_PER_DAY - HomeServices.used_today(_player, "dice", _state.day)
		if left <= 0:
			await _dialogs.message("%s\n\"That's enough for today. Come back tomorrow.\"" % dealer)
			return
		var bets: Array = HomeServices.BETS.filter(func(b: int) -> bool: return _player.gold >= b)
		if bets.is_empty():
			await _dialogs.message("%s\n\"No Gold, no game.\"" % dealer)
			return
		var opts: Array = bets.map(func(b: int) -> String: return "Bet %d Gold" % b)
		opts.append("Leave")
		var pick := await _dialogs.choose("%s\n\"High total takes it. %d round%s left today.\"" % [dealer, left, "" if left == 1 else "s"], opts)
		if pick >= bets.size():
			return
		var roll := await _roll_dice(dealer)
		var change := HomeServices.settle_bet(_player, _state.day, bets[pick], roll.x, roll.y)
		_state.notify()
		await _dialogs.message("You %d  -  %s %d\n%s" % [roll.x, dealer, roll.y,
			"You win %d Gold!" % change if change > 0 else ("You lose %d Gold." % -change if change < 0 else "A tie. You keep your Gold.")])


## ทอยฝ่ายละ 2 ลูกให้เห็นบนจอ คืน (แต้มเรา, แต้มเจ้ามือ)
func _roll_dice(dealer: String) -> Vector2i:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.panel(10, 0.85))
	box.custom_minimum_size = Vector2(380, 130)
	box.size = box.custom_minimum_size
	box.position = (_screen.size * Vector2(0.5, 0.42) - box.size * 0.5).round()
	add_child(box)
	var total := [0, 0]
	var waiting := [4]
	for i in 4:
		@warning_ignore("integer_division")
		var side := i / 2
		if i % 2 == 0:
			var l := UiKit.label(15, UiKit.GOLD, "You" if side == 0 else dealer)
			l.position = box.position + Vector2(30 + side * 185, 8)
			add_child(l)
			box.tree_exiting.connect(l.queue_free)
		var die := Dice.new()
		die.size_px = 58.0
		die.position = box.position + Vector2(62 + side * 185 + (i % 2) * 74, 78)
		die.roll_duration = 0.7 + i * 0.18
		die.rolled.connect(func(value: int) -> void:
			total[side] += value
			waiting[0] -= 1)
		add_child(die)
		box.tree_exiting.connect(die.queue_free)
		die.roll()
	while waiting[0] > 0:
		await get_tree().process_frame
	await get_tree().create_timer(0.7).timeout
	box.queue_free()
	return Vector2i(total[0], total[1])
