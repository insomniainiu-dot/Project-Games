extends SceneTree
## ถ่ายภาพดาวที่ลงไปเดินได้ (รันแบบมีหน้าต่าง ไม่แตะเซฟ)
##   Godot --path . --script res://tools/planet_shot.gd -- <โฟลเดอร์> <ดาว> [พื้นที่,พื้นที่ | battle | visit]
##   ไม่ใส่พื้นที่ = ทุกพื้นที่ · battle = ฉากต่อสู้ของทุกพื้นที่ · visit = หน้าเล่นจริงพร้อม HUD


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var id: String = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	var pick: PackedStringArray = args[2].split(",") if args.size() > 2 else PackedStringArray(PlanetData.areas(id).keys())
	root.size = Vector2i(1920, 1080)
	await process_frame
	if pick[0] == "battle":
		for a: String in PlanetData.areas(id):
			var st := BattleStage.new()
			root.add_child(st)
			st.build("planet:%s.%s" % [id, a], "Psion", PlanetData.PLANETS[id].foes[0], "rod")
			await _shot(out, "%s_%s_battle" % [id, a])
			st.queue_free()
			await process_frame
		quit()
		return
	if pick[0] == "visit":
		await _visit(out, id)
		quit()
		return
	var map := PlanetMap.new()
	map.build(id)
	var t := Time.get_ticks_msec()
	var g := PlanetGround.new()
	root.add_child(g)
	g.build(map, "Vanguard", 1)
	print("built in ", Time.get_ticks_msec() - t, " ms")
	for a in pick:
		var s: Dictionary = map.spots[a]
		var p: Vector2 = map.start if a == PlanetData.PLANETS[id].home else s.giver + Vector2(1.2, 1.2)
		g.hero.position = Vector3(p.x, 0.03, p.y)
		g._follow(1.0)
		g._tone = g._area_light(p)
		await _shot(out, "%s_%s" % [id, a])
	quit()


## หน้าเล่นจริง: รับเคสของสามพื้นที่แรก แล้วยืนใกล้เป้าหมาย
func _visit(out: String, id: String) -> void:
	var state := GameState.new()
	var d := Dialogs.new()
	root.add_child(d)
	var v := PlanetVisit.new()
	v.autosave = false
	var areas := PlanetData.areas(id).keys()
	for a: String in areas.slice(0, 4):
		PlanetCases.start(state.ship, id + "." + a)
	root.add_child(v)
	v.run(state, d, id)
	await create_timer(2.0).timeout
	await _shot(out, id + "_visit_ship")
	for a: String in areas.slice(1, 4): # กลางตาที่ทางแยก: ป้ายเลือกทางและวงช่องที่หยุดได้
		v.trip.node = v.track.spots["giver." + a]
		var p: Vector2 = v.track.cells[v.trip.node].pos
		v.ground.hero.position = Vector3(p.x, 0.03, p.y)
		v._begin()
		v.trip._dice[0].value = 4 # หน้าเต๋าตรงกับแต้มที่กำหนด
		v.trip._dice[0].queue_redraw()
		v.trip.turn(4)
		await _shot(out, "%s_visit_%s" % [id, a])
		v.trip._picked.emit(v.trip._options.keys()[0])
		for i in 600:
			if v.trip.asking:
				v.trip._picked.emit(v.trip._options.keys()[0])
			if not v._busy or d.is_open() or v._fighting:
				break
			await process_frame
		if v._fighting or d.is_open():
			break
	v._use("giver." + areas[4])
	await _shot(out, id + "_visit_talk")
	d.visible = false # สู้จริง: เปิดหน้าต่อสู้จากศัตรูตัวแรก
	if not v._fighting:
		v._battle(v.ground.foes[0])
	await create_timer(1.5).timeout
	await _shot(out, id + "_visit_fight")


func _shot(out: String, name: String) -> void:
	await create_timer(1.6).timeout
	await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name, " fps ", Engine.get_frames_per_second())
