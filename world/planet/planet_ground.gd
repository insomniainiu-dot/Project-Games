class_name PlanetGround
extends PlanetKit
## แผนที่ดาวที่เดินได้ (HD-2D): สร้างพื้น หน้าผา ของตกแต่ง ยานที่จอด คน ศัตรูที่เดินอยู่ และกล้องที่ตามผู้เล่น
## ผังมาจาก game/space/planet_map.gd · หน้าควบคุม เคส และรางวัลอยู่ที่ game/space/planet_visit.gd
##   var g := PlanetGround.new();  viewport.add_child(g);  g.build(map, "Psion", 1)

const PITCH := 40.0
const FOV := 22.0
const AWAY := 29.0 # กล้องห่างจากผู้เล่น
const CLIFF := 4.2 # ความสูงหน้าผาฝั่งไกล
const DROP_SEA := -5.5 # เมฆอยู่ต่ำจากเกาะเท่านี้
const WALK := 7.0 # เมตรต่อวินาทีตอนเดินตามแต้มเต๋า
const FOE_OFF := Vector2(-1.0, -0.75) # ศัตรูยืนหลังช่อง ไม่ทับผู้เล่น
const SHIP_GROW := 1.35

var map: PlanetMap
var places := {} # จุดใช้งาน (ดู WalkRoom.stations) เติม/ลบโดย PlanetVisit
var foes: Array[Dictionary] = [] # {"id", "area", "cell" (ช่องของ PlanetTrack), "at", "node", "calm" (กี่ตาที่ไม่ไล่), "case"}
var track_view: TrackView
var follower: ClassWalker3D # คนที่เดินตามผู้เล่น
var _trail: Array[Vector2] = []
var _air: GPUParticles3D
var _heights := PackedFloat32Array()
var _tone := Color.WHITE


func build(layout: PlanetMap, job: String, ship_look := 1, track: PlanetTrack = null) -> void:
	map = layout
	setup_planet(map.id)
	_build_light()
	_build_camera()
	_build_ground()
	var list: Array = []
	for p in map.props:
		var q := p.duplicate()
		if not p.walk:
			q["y"] = height(p.at) - 0.12
		list.append(q)
	_scatter(list)
	_build_pools()
	_build_ship(ship_look)
	if track != null:
		track_view = TrackView.new()
		add_child(track_view)
		track_view.build(track)
	hero = person(job, map.start)
	_air = _weather()
	_build_post_fx(0.5)
	_tone = _area_light(map.start)
	_follow(1.0)


func stations() -> Dictionary:
	return places


func at() -> Vector2:
	return Vector2(hero.position.x, hero.position.z)


## เดินตามเส้นจนสุด
func travel(line: PackedVector2Array) -> void:
	var i := 1
	while i < line.size():
		await get_tree().process_frame
		var left := WALK * get_process_delta_time()
		while left > 0.0 and i < line.size():
			var me := at()
			var to := (line[i] - me).limit_length(left)
			if to.length() > 0.001:
				hero.face(to)
			hero.position += Vector3(to.x, 0, to.y)
			left -= maxf(to.length(), 0.001)
			if at().distance_to(line[i]) < 0.01:
				i += 1
		hero.move("run", true)


# ================================================================ พื้น
func height(p: Vector2) -> float:
	var g := (p - map.origin).clamp(Vector2.ZERO, Vector2(map.size) - Vector2(1.001, 1.001))
	var c := Vector2i(g)
	var f := g - Vector2(c)
	var i := c.y * map.size.x + c.x
	return lerpf(lerpf(_heights[i], _heights[i + 1], f.x), lerpf(_heights[i + map.size.x], _heights[i + map.size.x + 1], f.x), f.y)


func _build_ground() -> void:
	var sky := mood.has("sea")
	var w := map.size.x
	var h := map.size.y
	_heights.resize(w * h)
	var index := Image.create(w, h, false, Image.FORMAT_RGB8)
	var rough := FastNoiseLite.new()
	rough.seed = 12
	rough.frequency = 0.11
	var links: Array = PlanetData.PLANETS[map.id].links
	var areas := PlanetData.areas(map.id)
	for y in h:
		for x in w:
			var i := y * w + x
			var d := map.field[i]
			var p := map.origin + Vector2(x, y)
			var up := 0.0
			if d > 0.0:
				var n := rough.get_noise_2d(x, y)
				if sky:
					up = -smoothstep(0.0, 2.2, d) * (4.0 + n * 3.0) - maxf(d - 2.0, 0.0) * 2.0
				else: # ผาสูงเฉพาะฝั่งไกลจากกล้อง ฝั่งใกล้เป็นคันดินเตี้ย ไม่บังผู้เล่น
					var back := map.field[maxi(y - 6, 0) * w + x]
					var front := map.field[mini(y + 6, h - 1) * w + x]
					var far := clampf((back - front) / 9.0 + 0.62, 0.0, 1.0) if back > 0.0 else 0.0
					up = smoothstep(0.1, 2.4, d) * lerpf(0.35, CLIFF, far * far) * (1.0 + n * 0.55) + smoothstep(3.0, 14.0, d) * (1.6 + n * 1.8) * far
			_heights[i] = up
			var worn := 0.0
			if d < 0.6:
				for l: Array in links:
					var road := p.distance_to(Geometry2D.get_closest_point_to_segment(p, areas[l[0]].at, areas[l[1]].at)) + rough.get_noise_2d(y, x) * 1.5
					worn = maxf(worn, 1.0 - smoothstep(0.4, 2.4, road))
			var z := map.zone[i]
			index.set_pixel(x, y, Color8((6 if sky else _near_area(p)) if z == PlanetMap.LINK else z, roundi(worn * 255.0), 0))
	var tall := Image.create_from_data(w, h, false, Image.FORMAT_RF, _heights.to_byte_array())
	var tex := ImageTexture.create_from_image(index)
	var m := _ground_mat(tex, ImageTexture.create_from_image(tall), map.origin)
	m.set_shader_parameter("path_map", tex)
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(w - 1, h - 1)
	q.subdivide_width = w - 2
	q.subdivide_depth = h - 2
	mi.mesh = q
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-w * 0.5, -40, -h * 0.5), Vector3(w, 60, h))
	add_child(mi)
	if sky:
		_cloud_sea(Vector2(w, h) + Vector2(60, 60), DROP_SEA)


func _near_area(p: Vector2) -> int:
	var best := 0
	var least := 1e9
	var all: Array = PlanetData.areas(map.id).values()
	for i in all.size():
		var d := p.distance_to(all[i].at) - float(all[i].r)
		if d < least:
			least = d
			best = i
	return best


func _build_pools() -> void:
	var hot := map.id == "palewick"
	for a: Dictionary in PlanetData.areas(map.id).values():
		for q: Array in a.get("pools", []):
			_pool(a.at + q[0], q[1], Color(0.42, 0.86, 0.78) if hot else Color(0.36, 0.62, 0.56), Color(0.06, 0.36, 0.42) if hot else Color(0.07, 0.25, 0.33))


func _build_ship(ship_look: int) -> void:
	var s := SpaceKit.card("ship%d" % ship_look, 5)
	SpaceKit.set_frame(s, 3) # มุมข้าง ปีกแนบลำ
	s.scale = Vector3.ONE * SHIP_GROW
	s.position = Vector3(map.ship.x, (s.mesh as QuadMesh).size.y * 0.2 * SHIP_GROW, map.ship.y)
	s.rotation.x = -deg_to_rad(PITCH) * 0.5
	add_child(s)
	var shade := Node3D.new()
	shade.position = Vector3(map.ship.x, 0.0, map.ship.y - 0.1)
	shade.scale = Vector3(1, 1, 2.6)
	add_child(shade)
	_contact(shade, 4.6)
	_light(Vector3(map.ship.x, 1.4, map.ship.y + 1.6), Color(1.0, 0.78, 0.5), 1.6, 4.5)


# ================================================================ คนและศัตรู
func person(job: String, p: Vector2) -> ClassWalker3D:
	var w := ClassWalker3D.make(job, mood.sun)
	w.position = Vector3(p.x, 0.03, p.y)
	add_child(w)
	_foot_shadow(w)
	return w


## at = ที่ยืน (ปกติหลังช่อง cell)
func add_foe(id: String, area: String, cell: int, at_: Vector2, case_goal := -1) -> Dictionary:
	var d: Dictionary = GameData.MONSTERS[id]
	var node := MonsterSprite3D.make(d, mood.sun)
	node.scale = Vector3.ONE * float(d.scale)
	add_child(node)
	_foot_shadow(node)
	var f := {"id": id, "area": area, "cell": cell, "at": at_, "node": node, "calm": 0, "case": case_goal}
	node.position = Vector3(at_.x, 0.03, at_.y)
	foes.append(f)
	return f


func remove_foe(f: Dictionary) -> void:
	foes.erase(f)
	(f.node as Node3D).queue_free()


## ศัตรูเดินไปช่องอื่น
func move_foe(f: Dictionary, cell: int, line: PackedVector2Array) -> void:
	f.cell = cell
	f.at = line[-1] + FOE_OFF
	var tw := create_tween()
	for p in line:
		tw.tween_property(f.node, "position", Vector3(p.x + FOE_OFF.x, 0.03, p.y + FOE_OFF.y), 0.5 / line.size())


func live(delta: float) -> void:
	if follower != null:
		_lead(delta)


## คนที่พามาด้วยเดินตามรอยเท้าผู้เล่น
func _lead(delta: float) -> void:
	var me := at()
	if _trail.is_empty() or _trail[-1].distance_to(me) > 0.25:
		_trail.append(me)
	var p := Vector2(follower.position.x, follower.position.z)
	while _trail.size() > 1 and p.distance_to(_trail[0]) < 0.2:
		_trail.pop_front()
	var far := p.distance_to(me)
	if far < 1.0:
		follower.move("walk", false)
		return
	if far > 12.0: # ตามไม่ทัน (โหลดเซฟ/เดินอ้อม): ไปโผล่ข้างหลัง
		p = _trail[0]
	var by := (_trail[0] - p).limit_length((WALK if far > 2.2 else SPEED) * delta)
	if by.length() > 0.001:
		follower.face(by)
	follower.move("run" if far > 2.2 else "walk", true)
	follower.position = Vector3(p.x + by.x, 0.03, p.y + by.y)


func follow_me(who: ClassWalker3D) -> void:
	follower = who
	_trail.clear()


# ================================================================ กล้องและแสงตามพื้นที่
func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 8.0
	camera.far = 120.0
	camera.rotation_degrees = Vector3(-PITCH, 0, 0)
	var a := CameraAttributesPractical.new()
	a.dof_blur_near_enabled = true
	a.dof_blur_near_distance = AWAY - 6.0
	a.dof_blur_near_transition = 3.0
	a.dof_blur_far_enabled = true
	a.dof_blur_far_distance = AWAY + 9.0
	a.dof_blur_far_transition = 12.0
	a.dof_blur_amount = 0.07
	camera.attributes = a
	add_child(camera)
	camera.current = true


func _follow(k: float) -> void:
	var look := hero.position.clamp(Vector3(-map.half.x + 4.0, 0, -map.half.y + 2.0), Vector3(map.half.x - 4.0, 1, map.half.y - 2.0))
	var p := deg_to_rad(PITCH)
	camera.position = camera.position.lerp(look + Vector3(0, 0.9, 0) + Vector3(0, sin(p), cos(p)) * AWAY, k)
	_air.position = Vector3(camera.position.x, 2.5, look.z + 1.0)


func _area_light(p: Vector2) -> Color:
	var a := map.area_at(p)
	return PlanetLook.AREAS[map.id][a].light if a != "" else _tone


func _process(delta: float) -> void:
	flicker()
	if hero == null or _air == null:
		return
	_follow(1.0 - exp(-delta * 5.0))
	for m in _cards:
		m.set_shader_parameter("hero", hero.position)
	_tone = _tone.lerp(_area_light(at()), 1.0 - exp(-delta * 0.9))
	sun.light_color = (mood.sun as Color) * _tone
	env.ambient_light_color = (mood.ambient as Color) * _tone
