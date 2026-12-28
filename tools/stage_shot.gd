extends SceneTree
## ถ่ายด่านแถว HD-2D มุมเดียวกับภาพต้นแบบ แล้ววัดตำแหน่งช่องบนจอและ FPS (รันแบบมีหน้าต่าง ไม่แตะเซฟ)
##   Godot --path . --script res://tools/stage_shot.gd -- <โฟลเดอร์> [เลขช่องที่ยืน,...]

## ตำแหน่งจอในตารางของ skill (ซ้าย, บน เป็น %)
const WANT := {51: Vector2(5, 83), 66: Vector2(18, 81), 53: Vector2(30, 79), 65: Vector2(42, 79), 64: Vector2(55, 82), 50: Vector2(67, 81), 63: Vector2(79, 79), 62: Vector2(93, 81),
	67: Vector2(40, 69), 68: Vector2(40, 61), 69: Vector2(41, 46), 48: Vector2(42, 38), 52: Vector2(71, 37), 49: Vector2(91, 52)}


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
	var map := PlanetMap.new()
	map.build("brume")
	var track := PlanetTrack.new()
	track.build(map)
	var t := Time.get_ticks_msec()
	var g := PlanetGround.new()
	root.add_child(g)
	g.build(map, "Vanguard", 1, track)
	print("built in ", Time.get_ticks_msec() - t, " ms")
	g.add_foe("Gale Stalker", "skimmer", 49, track.cells[49].pos + Vector2(0, -0.08))
	g.person("Psion", map.spots.skimmer.giver)
	g.person("Engineer", PlanetBoard.to_map("brume.skimmer", Vector2(4.6, -8.2)))
	g.tiles.show_kinds({46: "event", 52: "loot", 49: "fight", 53: "loot"})
	var cells: Array = Array(args[1].split(",")).map(func(s: String) -> int: return int(s)) if args.size() > 1 else [53]
	for c: int in cells:
		g.hero.position = g.stand(track.cells[c].pos)
		g._follow(1.0)
		if c == 53:
			g.track_view.aim_at([63, 69], 53, [65, 64, 50, 46, 67, 68])
		else:
			g.track_view.aim_at([])
		await create_timer(1.2).timeout
		if c == 53:
			var worst := 0.0
			for i: int in WANT:
				var p := g.camera.unproject_position(g.stage.to_global(g.tiles.spot(i))) / root.get_visible_rect().size * 100.0
				worst = maxf(worst, maxf(absf(p.x - WANT[i].x), absf(p.y - WANT[i].y)))
				if maxf(absf(p.x - WANT[i].x), absf(p.y - WANT[i].y)) > 1.0:
					print("tile ", i, " at ", p.snapped(Vector2.ONE * 0.1), " want ", WANT[i])
			print("tiles off by at most %.1f%% of the screen" % worst)
		var from := Engine.get_frames_drawn()
		var clock := Time.get_ticks_usec()
		await create_timer(1.5).timeout
		print("tile ", c, ": ", roundi((Engine.get_frames_drawn() - from) * 1e6 / (Time.get_ticks_usec() - clock)), " fps at ", root.size)
		root.get_texture().get_image().save_png(out.path_join("stage_%d.png" % c))
	quit()
