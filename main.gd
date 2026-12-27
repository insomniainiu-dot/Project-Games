extends Node3D
## ฉากหลักของเกมกระดานแบบ HD-2D: ประกอบระบบต่าง ๆ เข้าด้วยกันเท่านั้น
## ตัวระบบอยู่ในไฟล์ของแต่ละส่วน:
##   world/  scene_lighting.gd (แสง/กล้อง), scenery.gd (ของตกแต่ง), mesh_factory.gd
##   board/  board.gd (ผังกระดาน), board_walker.gd (เดิน + เลือกทาง)
##   game/   game_state.gd, turn_manager.gd (ลำดับเทิร์น), tile_events.gd (เหตุการณ์บนช่อง), shops.gd
##   ui/     main_ui.gd (ปุ่ม/ลูกเต๋า/HUD/กล่องข้อความ)

var state := GameState.new()
var _ui: MainUI
var _events: TileEvents


func _ready() -> void:
	randomize()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42 # ให้ของตกแต่งอยู่ที่เดิมทุกครั้ง (Board ใช้ก่อน แล้ว Scenery ใช้ต่อ)

	# ---- โลก 3D
	var lighting := SceneLighting.new()
	add_child(lighting)
	lighting.build()
	var board := Board.new()
	add_child(board)
	board.build(rng)
	var scenery := Scenery.new()
	add_child(scenery)
	scenery.build(board, rng)

	var witch := Witch.new()
	add_child(witch)
	witch.position = Board.tile_pos(state.player.tile)
	lighting.follow(witch)

	# ---- UI
	var ui := MainUI.new()
	add_child(ui)
	ui.build()
	state.changed.connect(func():
		ui.hud.refresh(state.player, state.day)
		ui.set_passive_points(state.player.unspent_points()))

	# ---- ระบบเกม
	var shops := Shops.new()
	add_child(shops)
	shops.setup(state, ui.dialogs, ui.equip_window)
	var events := TileEvents.new()
	add_child(events)
	events.setup(state, board, witch, ui.dialogs, shops)
	var walker := BoardWalker.new()
	add_child(walker)
	walker.setup(board, ui)
	var turns := TurnManager.new()
	add_child(turns)
	turns.setup(state, walker, events, witch, ui)

	_ui = ui
	_events = events
	state.notify()
	await _offer_continue(ui, events, witch)


## DEBUG: F9 = เข้า Mothership (ฉากยานของช่องปราสาท) ทันที ใช้ได้ตอนรอทอยเท่านั้น
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		if _ui == null or not _ui.controls_enabled():
			return
		get_viewport().set_input_as_handled()
		_ui.set_controls_enabled(false)
		await _events.visit_mothership(state.player)
		_ui.set_controls_enabled(true)
		state.notify()


## มีเซฟอยู่: ถาม Continue / New Game (New Game ลบเซฟเดิมตอนจบวันแรกเอง เพราะเซฟทับ)
func _offer_continue(ui: MainUI, events: TileEvents, witch: Witch) -> void:
	if not SaveGame.has_save():
		return
	ui.set_controls_enabled(false)
	var pick := await ui.dialogs.choose("Welcome back, Commander.", ["Continue (Day %d)" % SaveGame.saved_day(), "New Game"])
	if pick == 0:
		if SaveGame.load_into(state):
			witch.position = Board.tile_pos(state.player.tile)
			events.refresh_town_guards()
		else:
			await ui.dialogs.message("The save file couldn't be read. Starting a new game.")
	ui.set_controls_enabled(true)
	state.notify()
