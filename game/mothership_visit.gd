class_name MothershipVisit
extends RoomVisit
## ผู้เล่นเดินอยู่ในโถงยานแม่ ทับหน้ากระดาน: ภาพฉาก ป้ายไอคอนบนจุดใช้งาน และเมนูของแต่ละจุด
##   var v := MothershipVisit.new();  root.add_child(v);  await v.run(player, state, dialogs, services, spar, windows)
## run คืน true เมื่อผู้เล่นขึ้นยานออกไปแผนที่อวกาศ
## ฉาก/การเดินอยู่ที่ world/mothership_hall.gd · ผลของแต่ละกิจกรรมอยู่ที่ game/home_services.gd

const INFO := { # ไอคอน ชื่อสั้น รายละเอียดเมื่อชี้
	"gate": ["travel", "Take off", "Fly to the star map, or walk back out. (Esc)"],
	"rack": ["armor", "Suit rack", "Change your job or your equipment."],
	"orb": ["orb", "Memory orb", "Spend or refund passive points."],
	"pod": ["item_medkit", "Med pod", "Rest: full HP, and fatigue is gone."],
	"supply": ["bag", "Supplies", "One free item every day."],
	"sim": ["sim", "Simulator", "Fight a hologram. You can't be hurt, and nothing from your bag is used up.\nFirst win each day gives EXP."],
	"table": ["dice", "Dice table", "Bet Gold on two dice against the crew.\nThree rounds a day."],
}

var _player: PlayerStats
var _state: GameState
var _services: HomeServices
var _spar: Callable # await _spar.call(player, monster_id) -> "win" / "lose" / "run"
var _windows := {} # "equip" / "passive" -> หน้าต่างที่มี open(player)
var _hall: MothershipHall
var _hud: Hud
var flew := false # ออกด้วยยาน (ไปแผนที่อวกาศ)
var _leaving := false
var _skip := false


func run(player: PlayerStats, state: GameState, dialogs: Dialogs, services: HomeServices, spar: Callable, windows := {}) -> bool:
	_player = player
	_state = state
	_dialogs = dialogs
	_services = services
	_spar = spar
	_windows = windows
	await _enter(_build)
	await closed
	_busy = true
	if flew:
		await _take_off()
	await _fade(1.0)
	_state.changed.disconnect(_refresh)
	get_tree().root.disable_3d = false
	queue_free()
	return flew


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


func _build() -> void:
	_hall = MothershipHall.new()
	_show(_hall, "MOTHERSHIP")
	_hall.build(_player.job, GameData.STAGES[_player.stage].wild)
	_build_marks()
	_hud = Hud.new()
	_hud.layer = 4
	add_child(_hud)
	_state.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_hud.refresh(_player, _state.day)
	_hall.hero.weak = _player.hp < _player.max_hp() * 0.3
	_hall.hero.move("walk", false)


func _info(id: String) -> Array:
	if id.begins_with("talk:"):
		var who := id.get_slice(":", 1)
		return ["talk", who, "Talk to the %s." % who]
	return INFO[id]


func _input(event: InputEvent) -> void:
	if not _leaving or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		_skip = true
		get_viewport().set_input_as_handled()


func _use(id: String) -> void:
	if _busy:
		return
	_busy = true
	_hall.stop()
	_place_marks("")
	if id == "gate":
		var pick := await _dialogs.choose("The ship is fueled and ready.", ["Take off to the star map", "Walk back to the board", "Stay"])
		if pick < 2:
			flew = pick == 0
			closed.emit()
			return
		await get_tree().create_timer(0.12).timeout
		_busy = false
		return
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
