extends SceneTree
## ถ่ายด่านแถว HD-2D ด้วยกล้องที่ล็อกไว้ แล้วบอก FPS และช่องที่ถูกบัง (รันแบบมีหน้าต่าง ไม่แตะเซฟ)
##   Godot --path . --script res://tools/stage_shot.gd -- <โฟลเดอร์> <ดาว> [พื้นที่,...|all|เลขช่อง,...] [check]
## ภาพของแต่ละพื้นที่ยืนที่ช่องแถวหน้าทางซ้ายของทางข้ามกลาง (Fallen Skimmer = ช่อง 53 ตามภาพต้นแบบ) · check = ตรวจช่องที่มองไม่เห็นของทั้งดาว

func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var id: String = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await process_frame
	var t := Time.get_ticks_msec()
	var map := PlanetMap.new()
	map.build(id)
	var track := PlanetTrack.new()
	track.build(map)
	print("layout in ", Time.get_ticks_msec() - t, " ms")
	t = Time.get_ticks_msec()
	var g := PlanetGround.new()
	root.add_child(g)
	g.build(map, "Vanguard", 1, track)
	print("built in ", Time.get_ticks_msec() - t, " ms")
	var kinds := {}
	for s: String in track.spots:
		kinds[track.spots[s]] = {"giver": "event", "c": "loot", "den": "fight", "s": "fight"}.get(s.get_slice(".", 0), "plain")
	g.tiles.show_kinds(kinds)
	var foes: Array = PlanetData.PLANETS[id].foes
	for a: String in g.areas:
		g.person("Psion", map.spots[a].giver)
		var free: Array = (g.areas[a].board.tiles as Dictionary).keys().filter(func(i: int) -> bool: return track.cells[i].spot == "" and g.areas[a].board.tiles[i].y > 2.0 and g.areas[a].board.tiles[i].x > 2.0)
		if not free.is_empty():
			g.add_foe(foes[0], a, free[0], track.cells[free[0]].pos + PlanetGround.FOE_OFF)
	var what: PackedStringArray = (args[2] if args.size() > 2 else "all").split(",")
	if what[0] == "all":
		what = PackedStringArray(g.areas.keys())
	for w in what:
		var c := int(w) if w.is_valid_int() else _front(g.areas[w], w)
		g.hero.position = g.stand(track.cells[c].pos)
		g._side = 1.0
		g._follow(1.0)
		var near: Array = track.ends(c, -1, 2)
		g.tiles.aim(c, track.through(c, -1, 2), near)
		await create_timer(0.7).timeout
		var from := Engine.get_frames_drawn()
		var clock := Time.get_ticks_usec()
		await create_timer(0.6).timeout
		print(w, " (tile ", c, "): ", roundi((Engine.get_frames_drawn() - from) * 1e6 / (Time.get_ticks_usec() - clock)), " fps at ", root.size)
		root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [id, w]))
	if args.size() > 3:
		await _check(g, track)
	quit()


func _front(a: StageArea, name: String) -> int:
	if name == "skimmer":
		return 53
	var best := -1
	var least := 1e9
	for i: int in a.board.tiles:
		var p: Vector2 = a.board.tiles[i]
		var d := absf(p.x - a.board.mid + 1.8) + absf(p.y - 3.1) * 4.0
		if d < least:
			least = d
			best = i
	return best


## วาดทุกช่องเป็นสีล้วน แล้วดูว่าเหลือให้เห็นกี่ส่วนเมื่อยืนที่ช่องนั้น
func _check(g: PlanetGround, track: PlanetTrack) -> void:
	g.hero.visible = false
	g.tiles.aim(-1, [], [])
	var pale := StandardMaterial3D.new()
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pale.disable_fog = true
	pale.albedo_color = Color(0, 40, 0)
	var bad: Array = []
	for i in track.cells.size():
		var mi: MeshInstance3D = g.tiles._plates[i]
		var old := mi.material_override
		g.hero.position = g.stand(track.cells[i].pos)
		g._follow(1.0)
		var seen: Array[float] = []
		for on_top in [true, false]:
			var m := pale.duplicate() as StandardMaterial3D
			m.no_depth_test = on_top
			mi.material_override = m
			await process_frame
			await process_frame
			await process_frame
			var img := root.get_texture().get_image()
			var p := g.camera.unproject_position(mi.global_position)
			var n := 0
			for y in range(-26, 27, 2):
				for x in range(-46, 47, 2):
					var q := Vector2i(p) + Vector2i(x, y)
					if Rect2i(Vector2i.ZERO, img.get_size()).has_point(q):
						var k := img.get_pixelv(q)
						if k.g > 0.75 and k.g > k.r + 0.12 and k.g > k.b + 0.12:
							n += 1
			seen.append(n)
		mi.material_override = old
		if seen[1] < seen[0] * 0.72:
			bad.append([i, track.cells[i].area, roundi(seen[1] / maxf(seen[0], 1.0) * 100.0)])
	print("tiles hidden more than 28%%: %d of %d %s" % [bad.size(), track.cells.size(), bad])
