extends Node
## ฉากหลักของเกมกระดาน: ประกอบระบบต่าง ๆ เข้าด้วยกันเท่านั้น
## ตัวระบบอยู่ในไฟล์ของแต่ละส่วน:
##   view2d/ view2d_board.gd (ผังภาพของกระดาน + สไปรต์)
##   world/  hd2d_renderer.gd (แสดงฉาก view2d เป็น 2D-HD — ที่ใช้อยู่), board_view_3d.gd (ฉาก 3D รุ่นแรก)
##   board/  board.gd (ผังกระดาน), board_walker.gd (เดิน + เลือกทาง)
##   game/   game_state.gd, turn_manager.gd (ลำดับเทิร์น), tile_events.gd (เหตุการณ์บนช่อง), shops.gd
##   ui/     main_ui.gd (ปุ่ม/ลูกเต๋า/HUD/กล่องข้อความ)

## HD_2D = สไปรต์พิกเซลในฉาก 3D (ค่าปกติ), FLAT_2D = 2D ล้วน, DIORAMA_3D = ฉาก 3D รุ่นแรก
@export var look := HD2DRenderer.Look.HD_2D

var state := GameState.new()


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

	state.notify()
	await _offer_continue(ui, events, piece)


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
