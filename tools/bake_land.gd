extends SceneTree
## คำนวณผิวพื้นของทุกดาวเก็บเป็น art/stage/land_<ดาว>.res (เปิดดาวเร็วขึ้น 3-5 วินาที) · รันทุกครั้งที่แก้ผังด่าน ถนน หรือรูปทรงพื้น
##   Godot --headless --path . --script res://tools/bake_land.gd
## tests/planet_tests.gd เทียบไฟล์กับสูตรปัจจุบันให้ ถ้าลืมรันจะไม่ผ่าน

func _initialize() -> void:
	for id: String in PlanetData.PLANETS:
		var map := PlanetMap.new()
		map.build(id)
		var track := PlanetTrack.new()
		track.build(map)
		var ground := PlanetGround.new()
		ground.map = map
		ground.track = track
		ground.lay_out(PlanetLook.MOODS[id].has("sea"))
		ground.land.bake()
		ground.land.save(id, track)
		print(PlanetLand.file(id), " ", FileAccess.get_file_as_bytes(PlanetLand.file(id)).size() / 1024, " KB")
		ground.free()
	quit()
