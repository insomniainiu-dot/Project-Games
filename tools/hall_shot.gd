extends SceneTree
## ถ่ายโถงยานแม่จากหลายจุดยืน แล้วบอก FPS (รันแบบมีหน้าต่าง ไม่แตะเซฟ)
##   Godot --path . --script res://tools/hall_shot.gd -- <โฟลเดอร์> [จุดใช้งาน,... | all] [depart]
## depart = ถ่ายตอนขึ้นยานบินออกด้วย (วินาทีที่ 2, 4, 6, 8)

func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await process_frame
	var h := MothershipHall.new()
	root.add_child(h)
	h.build("Vanguard", GameData.STAGES["ship"].wild)
	var what: PackedStringArray = (args[1] if args.size() > 1 else "all").split(",")
	if what[0] == "all":
		what = PackedStringArray(["start"] + MothershipHall.STATIONS.keys())
	for id in what:
		if id != "start":
			var s: Vector2 = MothershipHall.STATIONS[id].stand
			h.hero.position = Vector3(s.x, h.hero.position.y, s.y)
		h._follow(1.0)
		await create_timer(0.7).timeout
		var from := Engine.get_frames_drawn()
		var clock := Time.get_ticks_usec()
		await create_timer(0.5).timeout
		print(id, ": ", roundi((Engine.get_frames_drawn() - from) * 1e6 / (Time.get_ticks_usec() - clock)), " fps at ", root.size)
		root.get_texture().get_image().save_png(out.path_join("hall_%s.png" % id))
	if args.size() > 2:
		h.depart()
		for i in 4:
			await create_timer(2.0).timeout
			root.get_texture().get_image().save_png(out.path_join("hall_depart%d.png" % i))
	quit()
