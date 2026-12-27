class_name BattlePlanet
extends PlanetKit
## ฉากต่อสู้บนดาว: พื้นและของของพื้นที่ที่ยืนอยู่ ("palewick.shards") จัดเป็นเวทีเดียวกับฉากทะเลทราย
## ตัวละครยืนที่ z = 0 กล้องอยู่ฝั่ง +z


func build(place: String) -> void:
	var part := place.split(".")
	setup_planet(part[0], hash(place))
	var area: String = part[1] if PlanetLook.AREAS[part[0]].has(part[1]) else PlanetData.PLANETS[part[0]].home
	_build_light()
	mood = mood.duplicate()
	mood.sun = (mood.sun as Color) * (PlanetLook.AREAS[planet][area].light as Color)
	sun.light_color = mood.sun
	_stage_floor(PlanetLook.AREAS[planet].keys().find(area))
	var list: Array = []
	var kinds: Array = PlanetData.areas(planet)[area].scenery
	for row: Array in [[-2.6, 5.4, 9.0, 6], [-4.8, 0.0, 10.0, 11], [-7.8, 0.0, 14.0, 16], [-11.5, 0.0, 18.0, 20]]: # แถวหลังแน่นขึ้น กลางเวทีโล่ง
		for i in int(row[3]):
			var x := lerpf(-row[2], row[2], (i + 0.5) / float(row[3])) + _rng.randf_range(-0.6, 0.6)
			if absf(x) < float(row[1]):
				continue
			var k: Array = kinds[_rng.randi_range(0, kinds.size() - 1)]
			if float(k[2]) == 0.0 and row[0] < -3.0:
				k = kinds[0]
			list.append(_thing(k, Vector2(x, float(row[0]) + _rng.randf_range(-0.7, 0.4)), 1.0))
	for i in 46: # หญ้าและของเล็กรอบเท้า
		var k: Array = kinds[_rng.randi_range(0, kinds.size() - 1)]
		var p := Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-3.6, 2.6))
		if float(k[2]) == 0.0 and absf(p.y) > 0.6 and (p.y < -1.6 or absf(absf(p.x) - 1.95) > 1.0): # ไม่บังตัวละคร
			list.append(_thing(k, p, 0.9))
	_scatter(list)
	_weather(160, Vector3(12, 3, 7)).position = Vector3(0, 2, -2)
	_build_post_fx()


func _thing(k: Array, p: Vector2, grow: float) -> Dictionary:
	return {"kind": k[0], "at": p, "grow": _rng.randf_range(k[3], k[4]) * grow, "flip": 1.0 if _rng.randf() < 0.5 else -1.0}


func _process(_delta: float) -> void:
	flicker()


## พื้นเรียบทั้งเวที แล้วลาดขึ้นเป็นสันด้านหลัง
func _stage_floor(index: int) -> void:
	var n := Vector2i(80, 60)
	var origin := Vector2(-40, -44)
	var ids := Image.create(n.x, n.y, false, Image.FORMAT_RGB8)
	ids.fill(Color8(index, 0, 0))
	var tall := Image.create(n.x, n.y, false, Image.FORMAT_RF)
	for y in n.y:
		for x in n.x:
			var z := origin.y + y
			tall.set_pixel(x, y, Color(smoothstep(-9.0, -26.0, z) * 5.0 * (1.0 + 0.4 * sin(x * 0.7) * sin(x * 0.23 + 1.0)), 0, 0))
	var tex := ImageTexture.create_from_image(ids)
	var m := _ground_mat(tex, ImageTexture.create_from_image(tall), origin)
	m.set_shader_parameter("path_map", tex)
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(n) - Vector2.ONE
	q.subdivide_width = n.x - 2
	q.subdivide_depth = n.y - 2
	q.center_offset = Vector3(origin.x + (n.x - 1) * 0.5, 0, origin.y + (n.y - 1) * 0.5)
	mi.mesh = q
	mi.material_override = m
	add_child(mi)


## ภาพของสองชิ้นที่เบลออยู่หน้าเลนส์: ของเด่นของพื้นที่นั้น
static func near_props(place: String) -> Array:
	var part := place.split(".")
	var kinds: Array = PlanetData.areas(part[0])[part[1]].scenery
	return [PlanetLook.art(kinds[0][0]), PlanetLook.art(kinds[1][0])]
