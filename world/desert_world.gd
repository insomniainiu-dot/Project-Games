class_name DesertWorld
extends DesertKit
## โลกทะเลทรายรอบกระดานจริง: แสง, กล้อง, ป้อม Mothership, เมือง, ร้าน, โอเอซิส และของตกแต่ง
## ไม่ยุ่งกับกติกาเกม มีหน้าที่สร้างฉากและคุมกล้องอย่างเดียว
##   var world := DesertWorld.new(); add_child(world); world.build(board)
##   world.follow(witch)         # กล้องตามตัวละคร
##   world.set_choosing(true)    # ถอยกล้องขึ้นให้เห็นทางแยกตอนเลือกทิศ
## พิกัดของตกแต่งในไฟล์นี้เป็นพิกัดกริดกระดาน (1 ช่อง = Board.STEP)

# ---- โทนแสงเริ่มต้น: golden / crimson / dusk (ในเกมกด F8 เพื่อดูโทนอื่น)
static var mood_name := "golden"

var _cam: BoardCamera
var _board: Board
var _horizon: Node3D


func build(board: Board) -> void:
	_board = board
	setup_mood(mood_name, 42)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	_find_stands(board)
	_build_environment()
	_build_camera()
	_build_sand(26.0, 60.0, 46.0)
	_build_surroundings()
	_build_stands()
	_build_paving()
	_scatter()
	_build_cloud_shadows()
	_build_dust()
	_build_post_fx()


# ================================================================ กล้อง
func _build_camera() -> void:
	_cam = BoardCamera.new()
	add_child(_cam)
	_cam.setup(mood.lamps)


func follow(target: Node3D) -> void:
	_cam.follow(target)


func set_choosing(on: bool) -> void:
	_cam.set_choosing(on)


func _process(_delta: float) -> void:
	flicker()
	_horizon.position.x = _cam.camera.position.x * 0.8 # ของไกลมากเลื่อนตามช้า ๆ


# ================================================================ พื้น
## กระดานเป็นลานราบ รอบนอกเป็นเนินทราย แล้วลาดลงไปทางขอบฟ้าหลังป้อม
func _height(x: float, z: float) -> float:
	var d := Vector2(maxf(absf(x) - 14.5, 0.0), maxf(maxf(-z - 15.5, z - 8.5), 0.0)).length()
	var dune := _noise.get_noise_2d(x, z * 1.7) * 0.5 + 0.5
	var amp := 0.1 + smoothstep(0.0, 9.0, d) * 1.7 + smoothstep(20.0, 90.0, d) * 3.0
	return dune * amp - maxf(-z - 17.0, 0.0) * DROP - smoothstep(0.0, 5.0, d) * 0.5


static func _w(gx: float, gy: float) -> Vector3:
	return Board.grid_to_world(Vector2(gx, gy))


func _ground(gx: float, gy: float) -> Vector3:
	var p := _w(gx, gy)
	p.y = _height(p.x, p.z) - 0.03
	return p


## วางของโดยย่อให้ไม่บังช่องเดิน
func _put(n: String, gx: float, gy: float, flip := 1.0, grow := 1.0) -> MeshInstance3D:
	var tex: Texture2D = load("res://art/desert/%s.png" % n)
	var limit := _board.max_height(gx, gy, tex.get_width() * PIXEL * grow * 0.5)
	var p := _prop(n, _ground(gx, gy), flip, minf(grow, maxf(limit, 0.2) / (tex.get_height() * PIXEL)))
	p.visible = _standing or not _taken(gx, gy, tex.get_width() * PIXEL * grow * 0.4)
	return p


func _lantern(gx: float, gy: float) -> void:
	if _taken(gx, gy) and not _standing:
		return
	var l := _put("lantern", gx, gy)
	_light(l.position + Vector3(0, 0.8, 0.3), Color(1.0, 0.6, 0.28), 1.5, 3.2)


func _fire(gx: float, gy: float, energy := 2.6) -> void:
	if _taken(gx, gy) and not _standing:
		return
	_flame_light(_put("brazier", gx, gy), 0.6, energy, 4.0)


## แผ่นหินแตกและเศษหินริมทางเดิน (รวมเป็น MultiMesh ก้อนเดียว ไม่เปลืองเครื่อง)
func _build_paving() -> void:
	var xf: Array[Transform3D] = []
	for cell: Vector2i in _board.tile_types:
		for d in Board.DIRS:
			if _board.tile_types.has(cell + d):
				continue
			for i in 2:
				if _rng.randf() < 0.3:
					continue
				var side := Vector2(d.y, d.x) * (i - 0.5) * 0.52
				var g := Vector2(cell) + Vector2(d) * _rng.randf_range(0.68, 0.76) + side
				if _board.near_tile(g, 0.6):
					continue
				var b := Basis.from_euler(Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.12, 0.12), _rng.randf_range(-0.05, 0.05)))
				xf.append(Transform3D(b.scaled_local(Vector3(_rng.randf_range(0.42, 0.56), 0.16, _rng.randf_range(0.36, 0.52))), _w(g.x, g.y) + Vector3(0, _rng.randf_range(-0.01, 0.06), 0)))
	for i in 420:
		var g := Vector2(_rng.randf_range(-4.5, 21.5), _rng.randf_range(-3.5, 12.5))
		if _board.near_tile(g, 0.72):
			continue
		var s := _rng.randf_range(0.04, 0.17)
		var b := Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4)))
		xf.append(Transform3D(b.scaled_local(Vector3(s * 1.5, s, s * 1.2)), _ground(g.x, g.y) + Vector3(0, s * 0.35, 0)))
	var box := BoxMesh.new()
	var loose := _stone.duplicate() as ShaderMaterial
	loose.set_shader_parameter("loose", 1.0)
	_multi(box, loose, xf)


func _multi(mesh: Mesh, material: Material, xf: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material
	_into.add_child(mi)


# ================================================================ สถานที่
func _build_surroundings() -> void:
	# ปราสาท = ป้อมที่ Mothership จอดอยู่ข้างใน ประตูตรงกับช่องปราสาท
	_build_citadel(_w(Board.CASTLE_TILE.x, Board.CASTLE_TILE.y) + Vector3(0, 0, -5.3))
	_label(_w(9, -2) + Vector3(0, 3.98, -4.3), "MOTHERSHIP", 34)

	# ร้านอาวุธ (หลังช่อง Smithy) และที่พักลูกเรือ
	_house(4.0, -2.3, 2.4, 1.7, "ARMORY" if _board.type_of(Vector2i(4, 0)) == "smithy" else "")
	_fire(5.6, -1.5, 3.2)
	_put("crates", 2.3, -1.6)
	_house(14.2, -2.3, 2.2, 1.6, "CREW")
	_put("jars", 15.9, -1.6)
	_lantern(12.6, -1.4)

	# โอเอซิสหน้าป้อม
	_pool(9.0, 2.5, Vector2(2.1, 1.25))
	_put("condenser", 7.4, 3.9)
	_light(_w(7.5, 4.0) + Vector3(0, 0.6, 0.4), Color(0.35, 0.75, 1.0), 0.9, 2.0)
	_put("jars", 8.4, 4.05)
	_put("boulder", 10.7, 3.9, -1.0)
	_put("tree", 10.0, 4.0, 1.0, 0.9)

	# ซากเมืองเก่า
	_ruin(1.2, 3.7, 4, 1.3)
	_ruin(1.0, 2.0, 2, 0.55)
	_column(4.7, 3.8, 1.35)
	_fire(3.3, 3.1)
	_put("tree", 3.9, 4.0, -1.0, 0.9)
	_put("boulder", 2.2, 2.3)

	# คาราวานพักของ
	_put("crates", 13.5, 3.9)
	_put("crates", 14.5, 3.4, -1.0)
	_put("jars", 15.4, 4.0)
	_put("bone", 14.6, 1.9)
	_fire(15.9, 2.9)
	_put("shrub", 13.2, 2.4)

	# ค่ายนักเดินทาง
	_put("tent", 2.3, 9.0)
	_light(_w(2.5, 9.1) + Vector3(0, 0.7, 0.4), Color(1.0, 0.6, 0.3), 1.4, 2.6)
	_fire(4.3, 8.3)
	_put("crates", 1.0, 7.4, -1.0)
	_put("jars", 4.9, 9.1)

	# ตลาด Supply (หลังช่อง Shop)
	_put("tent", 8.4, 9.1, -1.0)
	_light(_w(8.2, 9.2) + Vector3(0, 0.7, 0.4), Color(1.0, 0.62, 0.32), 1.6, 2.8)
	_put("crates", 10.1, 9.05)
	_put("jars", 10.9, 9.2, -1.0)
	if _board.type_of(Vector2i(9, 10)) == "shop":
		_label(_w(8.4, 9.1) + Vector3(0, 1.95, 0.05), "SUPPLY", 26)
		_bunting(_w(6.8, 9.0) + Vector3(0, 1.75, 0), _w(11.2, 9.0) + Vector3(0, 1.75, 0))

	# ลานกระดูกและหินผา
	_put("spire", 15.8, 9.0, 1.0, 1.2)
	_put("spire", 13.4, 8.9, -1.0, 1.0)
	_put("tree", 14.6, 9.0, 1.0, 1.1)
	_put("bone", 14.2, 7.4, -1.0, 1.1)
	_put("boulder", 15.4, 7.0)

	# เมืองสองข้าง
	_town(-1.0, GameData.TOWNS.keys()[0])
	_town(1.0, GameData.TOWNS.keys()[1])

	# โคมตามทางแยก (วางฝั่งบนของทาง จะไม่บังช่อง)
	for g: Vector2 in [Vector2(5.15, 4.25), Vector2(12.85, 4.25), Vector2(5.15, 9.25), Vector2(12.85, 9.25), Vector2(-0.85, -0.8), Vector2(17.85, -0.8), Vector2(7.9, -0.9), Vector2(10.1, -0.9), Vector2(1.0, 4.25), Vector2(16.0, 4.25), Vector2(16.05, 9.25)]:
		_lantern(g.x, g.y)

	# หินผาและซากรอบนอก
	for q: Array in [["spire", -3.4, -2.6, 2.2], ["spire", -5.4, 0.6, 2.8], ["spire", 20.8, -2.4, 2.4], ["spire", 22.8, 0.8, 3.0], ["spire", -5.6, 8.6, 2.0], ["spire", 22.6, 8.8, 2.2],
			["boulder", -2.4, 1.0, 1.2], ["boulder", 19.6, 1.2, 1.2], ["boulder", -2.6, 9.4, 1.1], ["boulder", 19.8, 9.8, 1.2], ["boulder", 6.4, 12.0, 0.8], ["boulder", 13.6, 12.2, 0.8],
			["tree", -1.9, -1.6, 1.2], ["tree", 19.2, -1.4, 1.2], ["tree", -3.4, 7.6, 1.3], ["tree", 20.4, 7.4, 1.3], ["bone", 2.6, 11.7, 0.9], ["bone", 17.2, 12.0, 0.9]]:
		_put(q[0], q[1], q[2], 1.0 if _rng.randf() < 0.5 else -1.0, q[3])
	_ruin(-3.4, -0.6, 3, 1.4)
	_ruin(19.4, 10.9, 4, 0.7)
	_ruin(-3.2, 11.0, 4, 0.7)

	# ขอบฟ้า: วงแหวนโบราณ เมืองแท่งหิน (เลื่อนตามกล้องเล็กน้อย ให้ดูไกลมาก)
	_horizon = Node3D.new()
	_horizon.position.z = -10.0
	add_child(_horizon)
	_into = _horizon
	_build_horizon()
	_into = self


## บ้านหินมีประตูไม้ หน้าต่างไฟ ชายคาลายสลัก
func _house(gx: float, gy: float, w: float, h: float, title := "") -> void:
	var p := _w(gx, gy)
	var d := 1.5
	_wall(Vector3(w, h, d), p + Vector3(0, h * 0.5, 0), BRICK, PIXEL)
	_wall(Vector3(w + 0.16, 0.3, d + 0.16), p + Vector3(0, h - 0.05, 0), RELIEF_SMALL, PIXEL)
	_wall(Vector3(w * 0.55, 0.55, d * 0.6), p + Vector3(-w * 0.12, h + 0.3, -0.2), BRICK, PIXEL)
	_wall(Vector3(w + 0.1, 0.22, d + 0.1), p + Vector3(0, 0.05, 0), RELIEF_SMALL, PIXEL)
	var front := p.z + d * 0.5
	_wall(Vector3(66 * 0.0115, 117 * 0.0115, 0.1), Vector3(p.x, 117 * 0.00575, front + 0.03), DOOR, 0.0115, true)
	for s: float in [-1.0, 1.0]:
		_wall(Vector3(17 * PIXEL, 27 * PIXEL, 0.08), Vector3(p.x + s * w * 0.34, h * 0.56, front + 0.02), WINDOW, PIXEL, true)
	_light(Vector3(p.x, 0.9, front + 0.7), Color(1.0, 0.62, 0.3), 1.7, 3.0)
	if title != "":
		_label(Vector3(p.x, h + 0.02, front + 0.16), title, 24)


func _town(side: float, cell: Vector2i) -> void:
	var x := float(cell.x)
	_house(x + side * 2.3, 3.5, 2.2, 1.7)
	_house(x + side * 4.5, 4.4, 2.0, 2.2)
	_house(x + side * 4.0, 1.6, 2.4, 2.6)
	_put("tent", x + side * 3.3, 7.4, side)
	_put("jars", x + side * 1.5, 4.3, side)
	_put("crates", x + side * 1.7, 6.6, side)
	_fire(x + side * 1.6, 5.4)
	_lantern(x + side * 1.35, 3.95) # เยื้องหลังผู้คุมเมือง
	_banner(_w(x + side * 1.05 - 0.35, 3.9))
	var a := _w(x + side * 0.9, 3.9) + Vector3(0, 2.7, 0)
	var b := _w(x + side * 5.4, 5.2) + Vector3(0, 2.4, 0)
	_bunting(a if side > 0.0 else b, b if side > 0.0 else a)
	if _board.towns.has(cell): # หมู่บ้านนี้มีบอสคุมในเกมนี้
		_label(_w(x + side * 0.2, 4.35) + Vector3(0, 2.15, 0), String(GameData.TOWNS[_board.towns[cell]].name).to_upper(), 30)


# ================================================================ ร้านและเมืองที่สุ่มที่ได้
var _standing := false # กำลังวางของของแผงร้านเอง


func _build_stands() -> void:
	_standing = true
	for cell: Vector2i in _board.tile_types:
		var type := _board.type_of(cell)
		if type in ["shop", "smithy", "town"] and not BoardPlaces.has_own_scenery("desert", cell, type):
			var at := BoardPlaces.stand("desert", cell)
			match type:
				"shop": _shop_tent(at.x, at.y)
				"smithy": _forge(at.x, at.y)
				"town": _town_gate(at.x, at.y, GameData.TOWNS[_board.towns[cell]].name)
	_standing = false


func _shop_tent(gx: float, gy: float) -> void:
	var tent := _put("tent", gx - 0.1, gy, -1.0, 0.8)
	_put("jars", gx + 1.0, gy + 0.2, -1.0)
	_light(_w(gx, gy) + Vector3(0, 0.7, 0.5), Color(1.0, 0.62, 0.32), 1.6, 2.8)
	_label(tent.position + Vector3(0, (tent.mesh as QuadMesh).size.y + 0.02, 0.05), "SUPPLY", 26)


## เตาหลอมก่อหิน ช่องไฟกลางเตา ปล่องควัน
func _forge(gx: float, gy: float) -> void:
	var p := _w(gx, gy)
	_wall(Vector3(1.5, 1.1, 0.5), p + Vector3(-0.1, 0.55, 0), BRICK, PIXEL)
	_wall(Vector3(1.66, 0.24, 0.62), p + Vector3(-0.1, 1.1, 0), RELIEF_SMALL, PIXEL)
	if _board.max_height(gx, gy, 0.8) > 1.8: # ปล่องไม่บังช่องแถวบน
		_wall(Vector3(0.55, 0.62, 0.4), p + Vector3(-0.4, 1.5, -0.05), BRICK, PIXEL)
	_wall(Vector3(17 * PIXEL, 27 * PIXEL, 0.08), p + Vector3(-0.1, 0.52, 0.24), WINDOW, PIXEL, true)
	_light(p + Vector3(-0.1, 0.6, 0.8), Color(1.0, 0.5, 0.2), 2.0, 2.8)
	_put("crates", gx + 0.95, gy + 0.1)
	_label(p + Vector3(0.3, 1.42, 0.3), "ARMORY", 26)


## ซุ้มประตูเมืองหลังบอส
func _town_gate(gx: float, gy: float, title: String) -> void:
	var p := _w(gx, gy)
	for s: float in [-1.0, 1.0]:
		_wall(Vector3(0.42, 1.75, 0.42), p + Vector3(s * 0.95, 0.87, 0), BRICK, PIXEL)
		_wall(Vector3(0.56, 0.3, 0.56), p + Vector3(s * 0.95, 0.12, 0), RELIEF_SMALL, PIXEL)
		_light(p + Vector3(s * 0.95, 1.0, 0.6), Color(1.0, 0.6, 0.28), 1.2, 2.2)
	_wall(Vector3(2.5, 0.36, 0.5), p + Vector3(0, 1.9, 0), RELIEF_SMALL, PIXEL)
	_label(p + Vector3(0, 1.92, 0.3), title.to_upper(), 28)


func _ruin(gx: float, gy: float, n: int, h: float) -> void:
	for i in n:
		var x := gx + i * 0.55
		if _taken(x, gy):
			continue
		var hh := minf(h * _rng.randf_range(0.4, 1.0), _board.max_height(x, gy, 0.3))
		var b := _wall(Vector3(0.62, hh + 0.4, 0.5), _w(x, gy) + Vector3(0, hh * 0.5 - 0.2, 0), BRICK, PIXEL)
		b.rotation_degrees = Vector3(0, _rng.randf_range(-3, 3), _rng.randf_range(-2, 2))


func _column(gx: float, gy: float, h: float) -> void:
	if _taken(gx, gy):
		return
	var p := _w(gx, gy)
	_wall(Vector3(0.75, 0.36, 0.75), p + Vector3(0, 0.1, 0), RELIEF_SMALL, PIXEL)
	_wall(Vector3(0.5, h, 0.5), p + Vector3(0, h * 0.5, 0), BRICK, PIXEL)
	_wall(Vector3(0.64, 0.3, 0.64), p + Vector3(0, h * 0.74, 0), RELIEF_SMALL, PIXEL)


## แอ่งน้ำ: ลึกตรงกลาง ระลอกพิกเซล ประกายแดด
func _pool(gx: float, gy: float, half: Vector2) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = half * 2.0
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = _shader(WATER_SHADER)
	m.set_shader_parameter("sky", mood.sky_low)
	m.set_shader_parameter("sand", mood.sand_dark)
	m.set_shader_parameter("half_size", half)
	mi.material_override = m
	mi.position = _w(gx, gy) + Vector3(0, 0.115, 0)
	_no_shadow(mi)
	_into.add_child(mi)
	for i in 26: # หินขอบแอ่ง
		var a := TAU * i / 26.0
		var p := _w(gx, gy) + Vector3(cos(a) * half.x * 0.92, 0.1, sin(a) * half.y * 0.92)
		var s := _rng.randf_range(0.12, 0.24)
		var b := _box(Vector3(s * 1.5, s, s * 1.2), p, _stone)
		b.rotation_degrees = Vector3(_rng.randf_range(-12, 12), _rng.randf_range(0, 180), _rng.randf_range(-12, 12))
	for i in 16:
		var a := _rng.randf() * TAU
		var g := Vector2(gx + cos(a) * half.x * 1.05, gy + sin(a) * half.y * 1.08)
		var tuft := _put("grass", g.x, g.y, 1.0 if i % 2 else -1.0, _rng.randf_range(0.7, 1.1))
		(tuft.material_override as ShaderMaterial).set_shader_parameter("tint", Color(0.42, 0.78, 0.36)) # หญ้าสดริมน้ำ


## หญ้าแห้งและพุ่มไม้เป็นกระจุก
func _scatter() -> void:
	var groups := {}
	for i in 420:
		var g := Vector2(_rng.randf_range(-5.5, 22.5), _rng.randf_range(-3.6, 13.0))
		if _board.near_tile(g, 0.78) or _taken(g.x, g.y, 0.0) or absf(g.x - 9.0) < 2.2 and absf(g.y - 2.5) < 1.5:
			continue
		if _noise.get_noise_2d(g.x * 9.0, g.y * 9.0) < -0.05:
			continue
		var n := "grass" if _rng.randf() < 0.86 else "shrub"
		var grow := _rng.randf_range(0.6, 1.1)
		if _board.max_height(g.x, g.y, 0.2) < 0.36 * grow:
			continue
		var key := "%s%d" % [n, i % 2]
		if not groups.has(key):
			groups[key] = [] as Array[Transform3D]
		groups[key].append(Transform3D(Basis.from_scale(Vector3.ONE * grow), _ground(g.x, g.y)))
	for key: String in groups:
		var sample := _prop(key.left(-1), Vector3.ZERO, 1.0 if key.ends_with("0") else -1.0)
		_multi(sample.mesh, sample.material_override, groups[key])
		sample.queue_free()


## เงาเมฆฝุ่นลอยช้า ๆ ผ่านกระดาน (แผ่นลอยที่เห็นแค่เงา) ทำให้แสงไม่แบน
func _build_cloud_shadows() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(110, 110)
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = _shader(CLOUD_SHADER)
	mi.material_override = m
	mi.position = Vector3(0, 15, -20)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(mi)


const DOOR := Rect2(95, 126, 66, 117)
const WINDOW := Rect2(84, 40, 17, 27)

const WATER_SHADER := """
shader_type spatial;
render_mode specular_schlick_ggx, depth_draw_always;
uniform vec3 sky : source_color;
uniform vec3 sand : source_color;
uniform vec2 half_size;
varying vec3 lp;
varying vec3 wp;
""" + NOISE + """
void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = floor(lp.xz * 46.0) / 46.0;
	float r = length(q / half_size) + (vnoise(q * 3.0) - 0.5) * 0.12;
	if (r > 0.97) discard;
	float t = floor(TIME * 7.0) / 7.0;
	float w = vnoise(q * vec2(5.0, 12.0) + vec2(t * 0.35, t * 0.2)) * 0.6 + vnoise(q * vec2(11.0, 26.0) - vec2(t * 0.5, 0.0)) * 0.4;
	vec3 deep = mix(vec3(0.02, 0.16, 0.2), vec3(0.08, 0.42, 0.42), smoothstep(0.3, 0.95, r));
	vec3 c = mix(deep, sky, floor(smoothstep(0.35, 0.8, w) * 4.0) / 4.0 * 0.55); // สะท้อนท้องฟ้าเป็นแถบ
	c = mix(c, sand, smoothstep(0.86, 0.97, r) * 0.7);
	ALBEDO = c;
	EMISSION = sky * step(0.78, w) * step(0.6, hash(q * 31.0 + floor(TIME * 3.0))) * 1.6 + c * 0.08; // ประกาย
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
}
"""

const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 wp;
""" + NOISE + """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 0.085 + vec2(TIME * 0.035, TIME * 0.012);
	float n = vnoise(p) * 0.6 + vnoise(p * 2.3 + 4.0) * 0.28 + vnoise(p * 5.1) * 0.12;
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	if (n < 0.65) discard;
	ALBEDO = vec3(0.0);
}
"""
