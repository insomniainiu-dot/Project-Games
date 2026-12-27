extends Node
## ฉากหลักของเกมกระดาน: ประกอบระบบต่าง ๆ เข้าด้วยกันเท่านั้น
## ตัวระบบอยู่ในไฟล์ของแต่ละส่วน:
##   world/  stage_view.gd (ภาพของกระดาน — ที่ใช้อยู่): desert_world.gd (ด่าน 1 ทะเลทราย), ship_world.gd (ด่าน 2 ในยาน), board_camera.gd,
##           desert_kit.gd / ship_kit.gd (ชิ้นส่วนฉาก) · hd2d_renderer.gd (แสดงฉาก view2d เป็น 2D-HD)
##   view2d/ view2d_board.gd (ผังภาพ 2D ของกระดาน เปิดดูแยกได้ ยังเป็นภาพแฟนตาซี)
##   board/  board.gd (ผังกระดานของแต่ละด่าน), board_walker.gd (เดิน + เลือกทาง)
##   game/   game_state.gd, turn_manager.gd (ลำดับเทิร์น), tile_events.gd (เหตุการณ์บนช่อง), shops.gd
##   ui/     main_ui.gd (ปุ่ม/ลูกเต๋า/HUD/กล่องข้อความ)
## ย้ายด่าน: ยืนที่จุดเริ่มของด่าน (ปราสาท / สะพานเดินเรือ) แล้วกดปุ่ม "Go to Stage ..."

const FADE := 0.45

## DIORAMA_3D = ทะเลทราย / ในยาน จาก StageView (ค่าปกติ), HD_2D / FLAT_2D = ภาพจาก view2d/ ธีมแฟนตาซีเดิม
@export var look := HD2DRenderer.Look.DIORAMA_3D

var state := GameState.new()
var _ui: MainUI
var _events: TileEvents
var _walker: BoardWalker
var _turns: TurnManager
var _board: Board
var _view: Node  # ภาพของกระดาน: StageView หรือ View2DBoard (ฟังก์ชันชุดเดียวกัน)
var _hd2d: HD2DRenderer # มีเฉพาะ look = HD_2D
var _piece: Node # ตัวหมากของผู้เล่น สร้างโดย _view (ARCHITECTURE 4.3)
var _curtain: ColorRect
var _curtain_text: Label


func _ready() -> void:
	randomize()
	_build_stage()

	# ---- UI
	var ui := MainUI.new()
	add_child(ui)
	ui.build()
	_build_curtain()
	state.changed.connect(func():
		var p := state.player
		ui.hud.refresh(p, state.day)
		_dress_piece()
		ui.set_passive_points(p.unspent_points())
		var home := p.tile == Board.start_tile(p.stage)
		ui.set_travel(GameData.STAGES[GameData.next_stage(p.stage)].title if home else ""))

	# ---- ระบบเกม
	var shops := Shops.new()
	add_child(shops)
	shops.setup(state, ui.dialogs, ui.equip_window)
	_events = TileEvents.new()
	add_child(_events)
	_events.setup(state, _board, _piece, ui.dialogs, shops)
	_events.passive_window = ui.passive_window
	_events.town_freed.connect(func(cell: Vector2i): _view.remove_guard(cell))
	_walker = BoardWalker.new()
	add_child(_walker)
	_walker.setup(_board, ui)
	_walker.choice_started.connect(func(cells: Array[Vector2i]): _view.show_choices(cells))
	_walker.choice_ended.connect(func(): _view.hide_choices())
	_turns = TurnManager.new()
	add_child(_turns)
	_turns.setup(state, _walker, _events, _piece, ui)
	ui.travel_requested.connect(func(): _turns.run_outside_turn(travel.bind(GameData.next_stage(state.player.stage))))

	_ui = ui
	state.notify()
	await _offer_continue(ui)


# ================================================================ ด่าน
## สร้างกระดานและภาพของด่านที่ผู้เล่นอยู่ (ทิ้งของเดิม)
func _build_stage() -> void:
	for old: Node in [_hd2d, _view, _board]:
		if old != null:
			remove_child(old)
			old.queue_free()
	_hd2d = null
	var rng := RandomNumberGenerator.new()
	rng.seed = 42 # ให้ของตกแต่งอยู่ที่เดิมทุกครั้ง
	_board = Board.new()
	add_child(_board)
	_board.build(state.player.stage)
	_view = StageView.new() if look == HD2DRenderer.Look.DIORAMA_3D else View2DBoard.new()
	add_child(_view)
	_view.build(_board, rng)
	if look == HD2DRenderer.Look.HD_2D:
		_hd2d = HD2DRenderer.new()
		add_child(_hd2d)
		_hd2d.attach(_view, "evening")
	_piece = _view.make_piece()
	_dress_piece()
	_piece.place(state.player.tile)
	if _events != null: # ย้ายด่าน: ระบบเกมหันมาใช้กระดานและตัวหมากชุดใหม่
		_events.set_board(_board, _piece)
		_walker.set_board(_board)
		_turns.set_piece(_piece)
		_events.refresh_town_guards()


## ตัวหมากใส่ชุดตามอาชีพ (ตัวหมาก 2D ยังมีภาพเดียว)
func _dress_piece() -> void:
	if _piece is Witch:
		_piece.set_job(state.player.job)


## ย้ายไปจุดเริ่มของอีกด่าน (จอมืดลง ขึ้นชื่อด่าน แล้วสว่างขึ้น) — ไม่กินวัน
func travel(stage: String) -> void:
	state.player.go_to_start(stage)
	await _rebuild_behind_curtain()
	state.notify()


func _rebuild_behind_curtain() -> void:
	_curtain_text.text = GameData.STAGES[state.player.stage].title
	_curtain.visible = true
	await create_tween().tween_property(_curtain, "modulate:a", 1.0, FADE).finished
	await get_tree().process_frame # ให้ชื่อด่านขึ้นจอก่อนเครื่องเริ่มสร้างฉาก
	_build_stage()
	await get_tree().create_timer(0.5).timeout
	await create_tween().tween_property(_curtain, "modulate:a", 0.0, FADE).finished
	_curtain.visible = false


func _build_curtain() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4 # ทับ HUD แต่อยู่ใต้กล่องข้อความ
	add_child(layer)
	_curtain = ColorRect.new()
	_curtain.color = Color(0.03, 0.025, 0.03)
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.modulate.a = 0.0
	_curtain.visible = false
	layer.add_child(_curtain)
	_curtain_text = Label.new()
	_curtain_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_curtain_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_curtain_text.add_theme_font_size_override("font_size", 40)
	_curtain_text.add_theme_color_override("font_color", Color(1.0, 0.86, 0.6))
	_curtain.add_child(_curtain_text)


# ================================================================ ปุ่ม debug / เซฟ
## DEBUG (ใช้ได้ตอนรอทอยเท่านั้น): F7 = ย้ายด่านทันทีจากช่องไหนก็ได้ · F8 = เปลี่ยนโทนแสงของด่านนี้
## F9 = เข้า Mothership (ฉากยานของช่องปราสาท)
func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or _ui == null:
		return
	match k.keycode:
		KEY_F7:
			_turns.run_outside_turn(travel.bind(GameData.next_stage(state.player.stage)))
		KEY_F8:
			if state.player.stage == "ship":
				ShipWorld.mood_name = _after(ShipWorld.FLIGHT_MOODS.keys(), ShipWorld.mood_name)
			else:
				DesertWorld.mood_name = _after(DesertKit.MOODS.keys(), DesertWorld.mood_name)
			_turns.run_outside_turn(_rebuild_behind_curtain)
		KEY_F9:
			get_viewport().set_input_as_handled()
			_turns.run_outside_turn(_events.visit_mothership.bind(state.player))


static func _after(list: Array, current: String) -> String:
	return list[(list.find(current) + 1) % list.size()]


## มีเซฟอยู่: ถาม Continue / New Game (New Game ลบเซฟเดิมตอนจบวันแรกเอง เพราะเซฟทับ)
func _offer_continue(ui: MainUI) -> void:
	if not SaveGame.has_save():
		return
	ui.set_controls_enabled(false)
	var pick := await ui.dialogs.choose("Welcome back, Commander.", ["Continue (Day %d)" % SaveGame.saved_day(), "New Game"])
	if pick == 0:
		if SaveGame.load_into(state):
			if state.player.stage != _board.stage:
				await _rebuild_behind_curtain()
			_piece.place(state.player.tile)
			_events.refresh_town_guards()
		else:
			await ui.dialogs.message("The save file couldn't be read. Starting a new game.")
	ui.set_controls_enabled(true)
	state.notify()
