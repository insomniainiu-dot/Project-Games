extends SceneTree
## เปิดฉากหลัก + แผนที่ 1/2 จริง เล่นไปหลายเทิร์นแบบอัตโนมัติ แล้วถ่าย screenshot (รันแบบมีหน้าต่าง ไม่ใช่ --headless)
##   Godot --path . --script res://tools/view_smoke.gd -- <โฟลเดอร์เก็บรูป> [flat | hd2d | diorama]
##   (ไม่ใส่ = ค่าปกติของแต่ละฉาก: กระดานหลัก = ดาดฟ้ายาน, แผนที่ 1/2 = 2D-HD)
##   ใส่ main หรือ maps เพิ่ม = ตรวจเฉพาะกระดานหลัก / เฉพาะแผนที่ 1/2 (รันพร้อมกันสองหน้าต่างได้)
## ไม่แตะเซฟของผู้เล่น: ฉากหลักทดสอบแค่การเดิน ไม่จบวัน

var _out := "user://view_smoke"
var _look := -1 # HD2DRenderer.Look หรือ -1 = ใช้ค่าปกติของฉาก


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.has("flat"):
		_look = HD2DRenderer.Look.FLAT_2D
	elif args.has("hd2d"):
		_look = HD2DRenderer.Look.HD_2D
	elif args.has("diorama"):
		_look = HD2DRenderer.Look.DIORAMA_3D
	DirAccess.make_dir_recursive_absolute(_out)
	_run()


func _shot(name: String, wait := 1.2) -> void:
	await create_timer(wait).timeout
	await process_frame
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png(_out.path_join(name + ".png"))
	print("shot: ", name, "  fps ", Engine.get_frames_per_second())


func _open(path: String) -> Node:
	var t := Time.get_ticks_msec()
	var scene: Node = load(path).instantiate()
	if _look >= 0 and "look" in scene: # กระดานหลักมีภาพแบบเดียว
		scene.look = _look
	root.add_child(scene)
	print("%s ready in %d ms" % [path, Time.get_ticks_msec() - t])
	return scene


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if not args.has("maps"):
		await _main_board()
	if not args.has("main"):
		await _map("res://maps/station/station_map.tscn", "map1")
		await _map("res://maps/space/space_map.tscn", "map2")
	print("VIEW SMOKE DONE")
	quit()


func _find(node: Node, type: Variant) -> Node:
	for c in node.get_children():
		if is_instance_of(c, type):
			return c
	return null


func _main_board() -> void:
	var main := _open("res://main.tscn")
	var ui: MainUI = _find(main, MainUI)
	if ui.dialogs.is_open(): # มีเซฟเดิม: เลือก New Game ในหน่วยความจำ ไม่เขียนทับไฟล์
		(ui.dialogs._buttons.get_child(1) as Button).pressed.emit()
	await _shot("main_start")
	var walker: BoardWalker = _find(main, BoardWalker)
	var events: TileEvents = _find(main, TileEvents)
	var player: PlayerStats = main.state.player
	for leg: Array in [[Board.LEFT, 6], [Board.DOWN, 5], [Board.RIGHT, 5]]:
		walker.walk(player, events._piece, leg[1])
		var shot := false
		while ui._steps_label.text != "Steps left: 0":
			await process_frame
			if not ui._choices.is_empty():
				if not shot:
					await _shot("main_choose_%s" % leg[1], 0.6)
					shot = true
				ui._pick(leg[0] if ui._choices.has(leg[0]) else ui._choices[0])
		ui.set_steps_text("")
		print("walked to ", player.tile, " ", (_find(main, Board) as Board).type_of(player.tile))
	await _shot("main_walked")
	var town: Vector2i = (_find(main, Board) as Board).towns.keys()[1]
	events._piece.place(town)
	await _shot("main_town")
	events.town_freed.emit(town)
	await _shot("main_town_freed", 0.5)
	events.visit_mothership(player) # ฉากในยานของช่องปราสาท (ถ่ายรูปแล้วปิดเอง ไม่ต้องเดินออก)
	await _shot("main_mothership", 2.0)
	for c in root.get_children():
		if c is CanvasLayer and c.layer == DerelictVisit.LAYER:
			c.queue_free()
	root.disable_3d = false
	main.queue_free()
	await process_frame


func _map(path: String, prefix: String) -> void:
	var game := _open(path)
	await _shot(prefix + "_start")
	game._roll()
	while game.phase != game.Phase.CHOOSING:
		await process_frame
	await _shot(prefix + "_choose")
	if game.look != HD2DRenderer.Look.DIORAMA_3D: # ชี้เมาส์ตรงช่องที่เลือกต้องได้ช่องนั้น
		var tile: Vector2 = game.view.tile_pos(game.option_list[0])
		var at: Vector2 = game.view.get_canvas_transform() * tile
		if game.look == HD2DRenderer.Look.HD_2D:
			at = root.get_camera_3d().unproject_position(HD2DRenderer.to_3d(tile, HD2DRenderer.TILE_H))
		print("pick ok: ", game.view.pick(at, game.option_list) == 0)
	game._confirm()
	await _shot(prefix + "_walk", 0.5)
	# รอจนเดินจบ แล้วกดปุ่มแรกของกล่องข้อความไปเรื่อย ๆ จนถึงตาคนถัดไป (เจอการต่อสู้ก็พอ)
	var t0 := Time.get_ticks_msec()
	while game.current == 0 and Time.get_ticks_msec() - t0 < 12000:
		await process_frame
		if game.get_children().any(func(c): return c is CCBattleUI):
			print(prefix, ": reached a battle")
			break
		if game.dialogs.is_open():
			(game.dialogs._buttons.get_child(0) as Button).pressed.emit()
	print(prefix, ": turn now ", game.current)
	if game.get_children().any(func(c): return c is CCBattleUI):
		await _shot(prefix + "_battle")
		for c in game.get_children().filter(func(n): return n is CCBattleUI):
			c.hide()
	await game.view.warp_piece(game.players[1].piece, 1, game.board.links[game.board.start_tile][0])
	if prefix == "map2":
		var id: int = game.board.nodes.terra
		game.view.set_owner_color(id, game.PLAYER_COLORS[0])
		game.view.place_piece(game.players[game.current].piece, game.current, id)
		await _shot("map2_village", 2.0)
		game.view.place_piece(game.players[game.current].piece, game.current, game.board.citadel_tile)
		await _shot("map2_throne", 2.5)
		await game._move_merchants()
		game.view.place_piece(game.players[game.current].piece, game.current, game.merchants[0].tile)
		await _shot("map2_merchant", 2.5)
	else:
		game.view.place_piece(game.players[game.current].piece, game.current, game.board.enemy_spots[0].tile)
		await _shot("map1_boss", 2.0)
		game.view.place_piece(game.players[game.current].piece, game.current, game.board.goals[0])
		await _shot("map1_goal", 2.0)
	game.view.overview = true
	await _shot(prefix + "_overview", 2.5)
	game.queue_free()
	await process_frame
