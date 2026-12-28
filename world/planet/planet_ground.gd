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
var stage: StageKit # พื้นที่ที่แปลงเป็นด่านแถว HD-2D แล้ว (null = ไม่มี)
var tiles: StageTiles
var _in := 0.0 # 0 = ดาวแบบเดิม, 1 = อยู่ในด่าน (กล้องและแสงของ StageCamera)
var _look := Vector3.ZERO # จุดที่กล้องมอง
var _side := 1.0 # กล้องนำหน้าไปทางไหน (-1 ซ้าย, 1 ขวา)
var peek := 0.0 # ช่วงเลือกทาง: กลางของช่องที่ลงได้ (เทียบผู้เล่น หน่วยของด่าน, 0 = ไม่ใช้)
var _fill: DirectionalLight3D
var _checked := false
var _glow: OmniLight3D # ไฟนวลตามผู้เล่น


func build(layout: PlanetMap, job: String, ship_look := 1, track: PlanetTrack = null) -> void:
	map = layout
	if track == null: # ภาพทดลองที่ไม่ได้ส่งช่องมา: ผังต้องตรงกับในเกม
		track = PlanetTrack.new()
		track.build(map)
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
	if PlanetBoard.has(map.id + ".skimmer"):
		_build_stage(track)
	track_view = TrackView.new()
	add_child(track_view)
	track_view.build(track, stage.place if stage != null else "", tiles)
	hero = person(job, map.start)
	_air = _weather()
	_build_post_fx(0.5)
	_tone = _area_light(map.start)
	_follow(1.0)


# ================================================================ ด่านแถว HD-2D
func _build_stage(track: PlanetTrack) -> void:
	var s := StageSkimmer.new()
	stage = s
	add_child(s)
	s.survey(track)
	tiles = StageTiles.new()
	s.add_child(tiles)
	tiles.build(s, track)
	s.build()
	for c in get_children():
		if c is DirectionalLight3D and c != sun:
			_fill = c
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.86, 0.7)
	_glow.light_specular = 0.0
	_glow.omni_range = 2.6 * PlanetBoard.SCALE
	add_child(_glow)
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.36, 0.27, 0.38)
	env.fog_sky_affect = 0.0


## ช่วงเลือกทาง: เลื่อนกล้อง (ไม่ซูม) ให้เห็นช่องที่ลงได้ ([] = กลับไปตามผู้เล่น)
func look_over(ends: Array) -> void:
	peek = 0.0
	if ends.is_empty():
		return
	var mid := 0.0
	for p: Vector2 in ends:
		mid += (p.x - hero.position.x) / PlanetBoard.SCALE / ends.size()
	if absf(mid) > 0.5:
		peek = mid


## ความสูงที่เท้าเหยียบ (นอกด่านพื้นราบ)
func floor_at(p: Vector2) -> float:
	if stage == null:
		return 0.0
	var q := PlanetBoard.to_board(stage.place, p)
	if not Rect2(-23, -13, 46, 19.4).has_point(q):
		return 0.0
	var y := stage.floor_y(q.x, q.y)
	for i: int in PlanetBoard.BOARDS[stage.place].tiles:
		if q.distance_squared_to(PlanetBoard.BOARDS[stage.place].tiles[i]) < 0.6:
			y += StageTiles.TOP
			break
	return y * PlanetBoard.SCALE


func stand(p: Vector2) -> Vector3:
	return Vector3(p.x, floor_at(p) + 0.03, p.y)


## ของในเคสและลัง: วางตามระดับพื้น ในด่านแถวย่อให้เข้ากับช่อง
func card(kind: String, p: Vector2, grow := 1.0) -> MeshInstance3D:
	var mi := super(kind, p, grow * (0.62 if _inside(p) > 0.9 else 1.0))
	mi.position.y = floor_at(p) + 0.02
	return mi


## ศัตรูยืนหลังช่อง (ในด่านแถวระยะสั้นกว่า)
func foe_off(p: Vector2) -> Vector2:
	return FOE_OFF * (PlanetBoard.SCALE if _inside(p) > 0.9 else 1.0)


func _inside(p: Vector2) -> float:
	if stage == null:
		return 0.0
	var q := PlanetBoard.to_board(stage.place, p)
	var far := maxf(maxf(-14.0 - q.x, q.x - 14.6), maxf(-13.0 - q.y, q.y - 7.0))
	return 1.0 - smoothstep(0.0, 9.0, far)


func stations() -> Dictionary:
	return places


func at() -> Vector2:
	return Vector2(hero.position.x, hero.position.z)


## เดินตามเส้นจนสุด
func travel(line: PackedVector2Array) -> void:
	var i := 1
	while i < line.size():
		await get_tree().process_frame
		var left := WALK * lerpf(1.0, 0.62, _in) * get_process_delta_time()
		while left > 0.0 and i < line.size():
			var me := at()
			var to := (line[i] - me).limit_length(left)
			if to.length() > 0.001:
				hero.face(to)
			hero.position += Vector3(to.x, 0, to.y)
			hero.position.y = floor_at(at()) + 0.03
			if absf(to.x) > absf(to.y):
				_side = signf(to.x)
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
	var stage_rect := Rect2()
	if PlanetBoard.has(map.id + ".skimmer"):
		stage_rect = Rect2(PlanetBoard.to_map(map.id + ".skimmer", Vector2(-23.0, -26)), Vector2(46.0, 33) * PlanetBoard.SCALE)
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
			if stage_rect.has_point(p): # ด่านแถววางพื้นของตัวเองทับตรงนี้
				up = -14.0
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
	w.position = stand(p)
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
	node.position = stand(at_)
	foes.append(f)
	return f


func remove_foe(f: Dictionary) -> void:
	foes.erase(f)
	(f.node as Node3D).queue_free()


## ศัตรูเดินไปช่องอื่น
func move_foe(f: Dictionary, cell: int, line: PackedVector2Array) -> void:
	f.cell = cell
	var off := foe_off(line[-1])
	f.at = line[-1] + off
	var tw := create_tween()
	for p in line:
		tw.tween_property(f.node, "position", stand(p + off), 0.5 / line.size())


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
	follower.position = stand(p + by)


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
	_in = _inside(at())
	var old := hero.position.clamp(Vector3(-map.half.x + 4.0, 0, -map.half.y + 2.0), Vector3(map.half.x - 4.0, 1, map.half.y - 2.0)) + Vector3(0, 0.9, 0)
	var ahead := Vector3(StageCamera.LOOK.x * (_side if peek == 0.0 else clampf(peek / StageCamera.LOOK.x, -1.0, 1.0)), StageCamera.LOOK.y, StageCamera.LOOK.z) * PlanetBoard.SCALE
	var to := old.lerp(hero.position - Vector3(0, 0.03 + StageTiles.TOP * PlanetBoard.SCALE, 0) + ahead, _in)
	var slow := k * lerpf(1.0, 0.45, _in) if k < 1.0 else 1.0 # ขึ้นเนินหรือข้ามสะพาน กล้องตามช้า ๆ
	_look = Vector3(lerpf(_look.x, to.x, slow), lerpf(_look.y, to.y, slow), lerpf(_look.z, to.z, slow))
	if _in >= 1.0:
		StageCamera.place(camera, _look)
		if OS.is_debug_build() and not _checked:
			_checked = StageCamera.check(camera, _look)
	else:
		_checked = false
		var p := deg_to_rad(lerpf(PITCH, StageCamera.PITCH, _in))
		camera.fov = lerpf(FOV, StageCamera.FOV, _in)
		camera.rotation = Vector3(-p, 0, 0)
		camera.position = _look + Vector3(0, sin(p), cos(p)) * lerpf(AWAY, StageCamera.AWAY * PlanetBoard.SCALE, _in)
	_air.position = Vector3(camera.position.x, 2.5, lerpf(old.z + 1.0, hero.position.z - 2.0, _in))


## แสง หมอก และเลนส์: ผสมจากของดาวไปเป็นของด่านแถวตามที่ผู้เล่นเดินเข้า
func _stage_light() -> void:
	if stage == null:
		return
	var k := _in
	var unit := PlanetBoard.SCALE
	var old := Basis.from_euler((mood.sun_rot as Vector3) * PI / 180.0).get_rotation_quaternion()
	var new := Basis.looking_at(StageCamera.SUN_DIR).get_rotation_quaternion()
	sun.quaternion = old.slerp(new, k)
	sun.light_color = sun.light_color.lerp(StageCamera.SUN, k)
	sun.light_energy = lerpf(mood.sun_energy, StageCamera.SUN_ENERGY, k)
	sun.light_angular_distance = lerpf(0.5, 1.4, k)
	env.ambient_light_color = env.ambient_light_color.lerp(StageCamera.AMBIENT, k)
	env.ambient_light_energy = lerpf(mood.ambient_energy, StageCamera.AMBIENT_ENERGY, k)
	env.adjustment_contrast = lerpf(1.1, 1.0, k)
	_fill.light_energy = lerpf(mood.fill_energy, 0.06, k)
	_glow.position = hero.position + Vector3(0.25, 1.5, 1.5) * unit
	_glow.light_energy = 0.2 * k
	_glow.visible = k > 0.01
	(hero.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3.ONE * lerpf(1.0, 0.66, k)) # ชุดขาวไม่จ้าจนรายละเอียดหาย
	var away := camera.position.distance_to(hero.position)
	env.fog_enabled = k > 0.01
	env.fog_density = 0.7 * k
	env.fog_depth_begin = away + 2.5 * unit
	env.fog_depth_end = away + 30.0 * unit
	var a := camera.attributes as CameraAttributesPractical
	a.dof_blur_near_distance = lerpf(AWAY - 6.0, away - StageCamera.SHARP * unit, k)
	a.dof_blur_near_transition = lerpf(3.0, 5.0 * unit, k)
	a.dof_blur_far_distance = lerpf(AWAY + 9.0, away + StageCamera.SHARP * unit, k)
	a.dof_blur_far_transition = lerpf(12.0, 12.0 * unit, k)
	a.dof_blur_amount = lerpf(0.07, StageCamera.BLUR, k)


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
	_stage_light()
