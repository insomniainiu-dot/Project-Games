class_name PlanetGround
extends PlanetKit
## แผนที่ดาวที่เดินได้ (HD-2D): ทุกพื้นที่เป็นด่านแถว (StageArea) บนพื้นผืนเดียว (PlanetLand) · คน ศัตรูที่เดินอยู่ ยานที่จอด และกล้องที่ตามผู้เล่น
## กล้องและแสงล็อกไว้ที่ StageCamera เหมือนกันทั้งดาวและทุกดาว · ผังมาจาก planet_map.gd + planet_track.gd + planet_board.gd · หน้าควบคุมอยู่ที่ planet_visit.gd
##   var g := PlanetGround.new();  viewport.add_child(g);  g.build(map, "Psion", 1, track)

const DROP_SEA := -5.5 # เมฆอยู่ต่ำจากเกาะเท่านี้
const WALK := 4.6 # เมตรต่อวินาทีตอนเดินตามแต้มเต๋า
const FOE_OFF := Vector2(-1.0, -0.75) * PlanetBoard.SCALE # ศัตรูยืนหลังช่อง ไม่ทับผู้เล่น
const CARD_GROW := 0.62 # ของในเคสย่อให้เข้ากับช่อง
const SHIP_WIDE := 7.6 # ยานที่จอดกว้างกี่หน่วยของด่าน
const NEAR := 46.0 # ด่านและข้างถนนที่ไกลกว่านี้ (หน่วยของด่าน) ไม่ต้องวาด

var map: PlanetMap
var track: PlanetTrack
var places := {} # จุดใช้งาน (ดู WalkRoom.stations) เติม/ลบโดย PlanetVisit
var foes: Array[Dictionary] = [] # {"id", "area", "cell" (ช่องของ PlanetTrack), "at", "node", "calm" (กี่ตาที่ไม่ไล่), "case"}
var land: PlanetLand
var areas := {} # พื้นที่ -> StageArea
var tiles: StageTiles
var follower: ClassWalker3D # คนที่เดินตามผู้เล่น
var peek := 0.0 # ช่วงเลือกทาง: กลางของช่องที่ลงได้ (เทียบผู้เล่น หน่วยของด่าน, 0 = ไม่ใช้)
var _trail: Array[Vector2] = []
var _air: GPUParticles3D
var _parts: Array = [] # [node, กรอบในหน่วยของด่าน] เปิดเฉพาะที่ใกล้
var _look := Vector3.ZERO # จุดที่กล้องมอง
var _side := 1.0 # กล้องนำหน้าไปทางไหน (-1 ซ้าย, 1 ขวา)
var _checked := false
var _glow: OmniLight3D # ไฟนวลตามผู้เล่น


func build(layout: PlanetMap, job: String, ship_look := 1, cells: PlanetTrack = null) -> void:
	map = layout
	track = cells
	if track == null: # ภาพทดลองที่ไม่ได้ส่งช่องมา: ผังต้องตรงกับในเกม
		track = PlanetTrack.new()
		track.build(map)
	setup_planet(map.id)
	_build_light()
	_lock_light()
	_build_camera()
	_build_land()
	if mood.has("sea"):
		_cloud_sea(Vector2(map.size) + Vector2(60, 60), DROP_SEA)
	_build_ship(ship_look)
	hero = person(job, map.start)
	_air = _weather()
	_build_post_fx(0.5)
	_follow(1.0)


# ================================================================ พื้นและด่าน
## ผืนพื้นกับผังของทุกด่าน (ยังไม่มีภาพ) · tools/bake_land.gd ใช้ด้วย
func lay_out(floating: bool) -> void:
	land = PlanetLand.new()
	add_child(land)
	var list: Array[StageArea] = []
	for a: String in track.boards:
		var s := StageArea.new()
		areas[a] = s
		land.add_child(s)
		s.open(map.id + "." + a, track.boards[a], land)
		list.append(s)
	land.survey(track, list, floating)
	for a: String in areas:
		var s: StageArea = areas[a]
		var keep: Array = []
		for i: int in s.board.tiles:
			keep.append([s.board.tiles[i], 1.15])
		for k: String in s.board.spots:
			keep.append([s.board.spots[k], 1.2])
		var ship := map.ship / PlanetBoard.SCALE - s.middle
		if a == map._data.home:
			keep.append([ship, SHIP_WIDE * 0.5])
		s.reserve(keep, ship.x if a == map._data.home else INF)


func _build_land() -> void:
	lay_out(mood.has("sea"))
	land.ready_made(map.id, track)
	land.show_land()
	tiles = StageTiles.new()
	land.add_child(tiles)
	tiles.build(land, track)
	for s: StageArea in areas.values():
		s.build()
		_parts.append([s, Rect2(s.middle + Vector2(s.left_end, -20), Vector2(s.right_end - s.left_end, 30))])
	for r: Dictionary in track.roads:
		_build_road(r)


## ข้างถนนแบ่งครึ่ง: ของของด่านต้นทาง แล้วของด่านปลายทาง (ตัดช่วงที่อยู่ในด่านออก)
func _build_road(r: Dictionary) -> void:
	var line := PackedVector2Array()
	for p: Vector2 in r.line:
		line.append(p / PlanetBoard.SCALE)
	var total := SpaceLanes.length(line)
	var ends: Array = [[r.from, 4.0, total * 0.5], [r.to if r.to != "" else r.from, total * 0.5, total - (4.0 if r.to != "" else 1.0)]]
	for e: Array in ends:
		if float(e[2]) - float(e[1]) < 4.0:
			continue
		var part := PackedVector2Array()
		var box := Rect2(SpaceLanes.along(line, e[1]), Vector2.ZERO)
		for i in 9:
			part.append(SpaceLanes.along(line, lerpf(e[1], e[2], i / 8.0)))
			box = box.expand(part[-1])
		var s := StageRoad.new()
		land.add_child(s)
		s.build(map.id + "." + str(e[0]), part, land)
		_parts.append([s, box.grow(7.0)])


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


## ความสูงที่เท้าเหยียบ (เมตร)
func floor_at(p: Vector2) -> float:
	var q := p / PlanetBoard.SCALE
	return (land.floor_y(q.x, q.y) + (StageTiles.TOP if tiles.over(q) else 0.0)) * PlanetBoard.SCALE


func stand(p: Vector2) -> Vector3:
	return Vector3(p.x, floor_at(p) + 0.03, p.y)


## ของในเคสและลัง: วางตามระดับพื้น
func card(kind: String, p: Vector2, grow := 1.0) -> MeshInstance3D:
	var mi := super(kind, p, grow * CARD_GROW)
	mi.position.y = floor_at(p) + 0.02
	return mi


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
			hero.position.y = floor_at(at()) + 0.03
			if absf(to.x) > absf(to.y):
				_side = signf(to.x)
			left -= maxf(to.length(), 0.001)
			if at().distance_to(line[i]) < 0.01:
				i += 1
		hero.move("run", true)


## ยานของผู้เล่นจอดบนชั้นหลังของพื้นที่ลงจอด
func _build_ship(ship_look: int) -> void:
	var s := SpaceKit.card("ship%d" % ship_look, 5)
	SpaceKit.set_frame(s, 3) # มุมข้าง ปีกแนบลำ
	var size: Vector2 = (s.mesh as QuadMesh).size
	var grow := SHIP_WIDE * PlanetBoard.SCALE / size.x
	s.scale = Vector3.ONE * grow
	var y := land.floor_y(map.ship.x / PlanetBoard.SCALE, map.ship.y / PlanetBoard.SCALE) * PlanetBoard.SCALE
	s.position = Vector3(map.ship.x, y + size.y * 0.22 * grow, map.ship.y)
	s.rotation.x = -deg_to_rad(StageCamera.PITCH) * 0.5
	add_child(s)
	var shade := Node3D.new()
	shade.position = Vector3(map.ship.x, y + 0.02, map.ship.y - 0.1)
	shade.scale = Vector3(1, 1, 2.0)
	add_child(shade)
	_contact(shade, SHIP_WIDE * PlanetBoard.SCALE * 0.8)
	_light(Vector3(map.ship.x, y + 0.9, map.ship.y + 1.0), Color(1.0, 0.78, 0.5), 1.6, 2.8)


# ================================================================ คนและศัตรู
func person(job: String, p: Vector2) -> ClassWalker3D:
	var w := ClassWalker3D.make(job, mood.sun)
	w.position = stand(p)
	add_child(w)
	_foot_shadow(w)
	(w.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3.ONE * 0.66) # ชุดขาวไม่จ้าจนรายละเอียดหาย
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
	var off := FOE_OFF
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


# ================================================================ กล้องและแสงที่ล็อกไว้ (StageCamera)
func _build_camera() -> void:
	camera = Camera3D.new()
	camera.near = 4.0
	camera.far = 90.0
	var a := CameraAttributesPractical.new()
	a.dof_blur_near_enabled = true
	a.dof_blur_far_enabled = true
	a.dof_blur_near_transition = 5.0 * PlanetBoard.SCALE
	a.dof_blur_far_transition = 12.0 * PlanetBoard.SCALE
	a.dof_blur_amount = StageCamera.BLUR
	camera.attributes = a
	add_child(camera)
	camera.current = true


func _lock_light() -> void:
	sun.basis = Basis.looking_at(StageCamera.SUN_DIR)
	sun.light_color = StageCamera.SUN
	sun.light_energy = StageCamera.SUN_ENERGY
	sun.light_angular_distance = 1.4
	for c in get_children():
		if c is DirectionalLight3D and c != sun:
			c.light_energy = 0.06
	env.ambient_light_color = StageCamera.AMBIENT
	env.ambient_light_energy = StageCamera.AMBIENT_ENERGY
	env.adjustment_contrast = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = StageCamera.HAZE[map.id]
	env.fog_sky_affect = 0.0
	env.fog_density = 0.7
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.86, 0.7)
	_glow.light_specular = 0.0
	_glow.light_energy = 0.2
	_glow.omni_range = 2.6 * PlanetBoard.SCALE
	add_child(_glow)


func _follow(k: float) -> void:
	var unit := PlanetBoard.SCALE
	var ahead := Vector3(StageCamera.LOOK.x * (_side if peek == 0.0 else clampf(peek / StageCamera.LOOK.x, -1.0, 1.0)), StageCamera.LOOK.y, StageCamera.LOOK.z) * unit
	var to := hero.position - Vector3(0, 0.03 + StageTiles.TOP * unit, 0) + ahead
	_look = _look.lerp(to, k * 0.45 if k < 1.0 else 1.0) # ขึ้นเนินหรือข้ามสะพาน กล้องตามช้า ๆ
	StageCamera.place(camera, _look)
	if OS.is_debug_build() and not _checked:
		_checked = StageCamera.check(camera, _look)
	_air.position = Vector3(camera.position.x, _look.y + 2.0, hero.position.z - 2.0)
	_glow.position = hero.position + Vector3(0.25, 1.5, 1.5) * unit
	var away := camera.position.distance_to(hero.position)
	env.fog_depth_begin = away + 2.5 * unit
	env.fog_depth_end = away + 30.0 * unit
	var a := camera.attributes as CameraAttributesPractical
	a.dof_blur_near_distance = away - StageCamera.SHARP * unit
	a.dof_blur_far_distance = away + StageCamera.SHARP * unit
	var me := Vector2(_look.x, _look.z) / unit
	for p: Array in _parts:
		(p[0] as Node3D).visible = (p[1] as Rect2).grow(NEAR - 22.0).has_point(me)


func _process(delta: float) -> void:
	flicker()
	if hero == null or _air == null:
		return
	_follow(1.0 - exp(-delta * 5.0))
	for m in _cards:
		m.set_shader_parameter("hero", hero.position)
