extends Node
## ฉากหลักของเกมกระดาน: ประกอบระบบต่าง ๆ เข้าด้วยกันเท่านั้น
## ตัวระบบอยู่ในไฟล์ของแต่ละส่วน:
##   world/  board_view_3d.gd (ดาดฟ้ายาน — ที่ใช้อยู่), scenery.gd, scene_lighting.gd, hd2d_renderer.gd (แสดงฉาก view2d เป็น 2D-HD)
##   view2d/ view2d_board.gd (ผังภาพ 2D ของกระดาน เปิดดูแยกได้ ยังเป็นภาพแฟนตาซี)
##   board/  board.gd (ผังกระดาน), board_walker.gd (เดิน + เลือกทาง)
##   game/   game_state.gd, turn_manager.gd (ลำดับเทิร์น), tile_events.gd (เหตุการณ์บนช่อง), shops.gd
##   ui/     main_ui.gd (ปุ่ม/ลูกเต๋า/HUD/กล่องข้อความ)

## DIORAMA_3D = ดาดฟ้ายานอวกาศ (ค่าปกติ), HD_2D / FLAT_2D = ภาพจาก view2d/ ธีมแฟนตาซีเดิม
@export var look := HD2DRenderer.Look.DIORAMA_3D

var state := GameState.new()
var _ui: MainUI
var _events: TileEvents


func _ready() -> void:
	randomize()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42 # ให้ของตกแต่งอยู่ที่เดิมทุกครั้ง

	# ---- กระดาน + ภาพ
	var board := Board.new()
	add_child(board)
	board.build()
	var view: Node
	if look == HD2DRenderer.Look.DIORAMA_3D:
		view = BoardView3D.new()
	else:
		view = View2DBoard.new()
	add_child(view)
	view.build(board, rng)
	if look == HD2DRenderer.Look.HD_2D:
		var hd := HD2DRenderer.new()
		add_child(hd)
		hd.attach(view, "evening")
	var piece: Node = view.make_piece()
	piece.place(state.player.tile)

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
	events.setup(state, board, piece, ui.dialogs, shops)
	events.town_freed.connect(view.remove_guard)
	var walker := BoardWalker.new()
	add_child(walker)
	walker.setup(board, ui)
	walker.choice_started.connect(view.show_choices)
	walker.choice_ended.connect(view.hide_choices)
	var turns := TurnManager.new()
	add_child(turns)
	turns.setup(state, walker, events, piece, ui)

	_ui = ui
	_events = events
	state.notify()
	await _offer_continue(ui, events, piece)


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
func _offer_continue(ui: MainUI, events: TileEvents, piece: Node) -> void:
	if not SaveGame.has_save():
		return
	ui.set_controls_enabled(false)
	var pick := await ui.dialogs.choose("Welcome back, Commander.", ["Continue (Day %d)" % SaveGame.saved_day(), "New Game"])
	if pick == 0:
		if SaveGame.load_into(state):
			piece.place(state.player.tile)
			events.refresh_town_guards()
		else:
			await ui.dialogs.message("The save file couldn't be read. Starting a new game.")
	ui.set_controls_enabled(true)
	state.notify()
