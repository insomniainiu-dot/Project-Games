class_name MothershipHall
extends LanderKit
## ห้องโถงบ้านในยานแม่ (HD-2D) เดินเองได้: ประตูหกเหลี่ยมมียานจอดรอออก พื้นวงแหวน ลูกกลมลอย ห้องเครื่อง
## ไฟล์นี้มีแค่ฉาก ตัวละคร การเดิน และกล้อง — เมนูกับกิจกรรมอยู่ที่ game/mothership_visit.gd
##   var h := MothershipHall.new();  viewport.add_child(h);  h.build("Psion", GameData.STAGES.desert.wild)

const CAM := Vector3(0, 7.62, 24.84) # ไกลแต่เลนส์แคบ = ภาพแบนแบบ 2.5D
const LOOK_Y := 1.85
const FOV := 16.0
const SPEED := 3.0
const RUN := 4.9
const BODY := 0.22 # รัศมีตัว
const LANE := -0.3 # แนวทางเดินโล่งกลางห้อง (เดินอัตโนมัติใช้แนวนี้)
const AREA := Rect2(-9.5, -3.7, 19.0, 6.5) # พื้นที่เดิน (x, z)

## จุดที่ใช้งานได้: pos = ป้ายลอย, at = จุดวัดระยะ, stand = ที่ยืนเมื่อสั่งให้เดินไปเอง
const STATIONS := {
	"gate": {"pos": Vector3(0, 3.75, -6.0), "at": Vector2(0, -3.9), "reach": 1.0, "stand": Vector2(0, -3.3)},
	"rack": {"pos": Vector3(-8.6, 2.3, -2.6), "at": Vector2(-8.6, -2.3), "reach": 1.0, "stand": Vector2(-8.6, -1.75)},
	"orb": {"pos": Vector3(-5.6, 2.95, -2.75), "at": Vector2(-5.6, -1.3), "reach": 1.05, "stand": Vector2(-5.6, -0.72)},
	"pod": {"pos": Vector3(3.3, 2.7, -3.4), "at": Vector2(3.3, -2.9), "reach": 1.0, "stand": Vector2(3.3, -2.35)},
	"supply": {"pos": Vector3(9.1, 1.95, -1.6), "at": Vector2(9.0, -1.2), "reach": 1.0, "stand": Vector2(8.8, -0.75)},
	"sim": {"pos": Vector3(5.7, 2.2, 1.3), "at": Vector2(5.7, 1.3), "reach": 1.75, "stand": Vector2(4.35, 1.1)},
	"table": {"pos": Vector3(-5.6, 1.75, 1.45), "at": Vector2(-5.6, 0.95), "reach": 0.75, "stand": Vector2(-5.6, 0.72)},
}
## ที่ประจำของลูกเรือแต่ละอาชีพ (อาชีพที่ผู้เล่นใช้อยู่จะไม่ยืนซ้ำ): ตำแหน่ง x, z และทิศที่หัน
const CREW := {
	"Psion": [Vector2(-3.55, -1.45), Vector2(-1, -0.4)], "Vanguard": [Vector2(1.95, -3.35), Vector2(-0.5, 1)],
	"Engineer": [Vector2(6.6, -1.35), Vector2(0.4, -1)], "Infiltrator": [Vector2(-6.95, 1.35), Vector2(1, 0)],
	"Marksman": [Vector2(-4.25, 1.35), Vector2(-1, 0)],
}
## สิ่งกีดขวาง: กล่อง (x, z, กว้าง, ลึก) และวงกลม (x, z, รัศมี)
const BOXES: Array[Rect2] = [Rect2(-9.8, -3.7, 2.4, 1.35), Rect2(-4.15, -3.7, 1.6, 0.55), Rect2(2.5, -3.7, 1.6, 0.7), Rect2(3.95, -3.7, 2.35, 1.35),
	Rect2(5.9, -3.7, 2.5, 1.55), Rect2(8.2, -3.7, 1.7, 2.35), Rect2(-6.45, 1.15, 1.75, 0.5)]
const ROUNDS: Array[Vector3] = [Vector3(-5.6, -2.75, 1.72), Vector3(5.7, 1.3, 0.95)]

var camera: Camera3D
var hero: ClassWalker3D
var goal := "" # กำลังเดินไปจุดนี้เอง
var _path: Array[Vector2] = []
var _stuck := 0.0
var _crew := {}
var _orb: Node3D
var _holo: MeshInstance3D
var _foes: Array = []
var _foe := -1
var leaving := false # กำลังเล่นฉากออกเดินทาง (depart)
var departed := false
var _far_focus := 0.0


func build(job: String, foes: Array) -> void:
	_foes = foes
	setup_ship("amber")
	_build_environment()
	_build_camera()
	_build_floor()
	_build_gate()
	_build_hall(-5.8, 0.72)
	_build_lander()
	for s: float in [-1.0, 1.0]: # ต่อวิวให้เต็มช่องเวลาเดินไปริมห้อง
		_vista(Vector3(s * 320 * 0.155 * 0.72, -5.8, -70), true, 0.72)
	_build_sides()
	_build_council()
	_build_care()
	_build_engineering()
	_build_front()
	_build_overhead()
	_build_dust()
	hero = ClassWalker3D.make(job, mood.sun)
	hero.position = Vector3(0, 0.03, -1.7) # ห่างประตูพอที่จะไม่เผลอกดออก
	add_child(hero)
	_foot_shadow(hero)
	set_job(job)
	_build_post_fx()
	_follow(1.0)


## เปลี่ยนอาชีพ: ตัวที่เดินเปลี่ยนร่าง ลูกเรือสลับที่กัน
func set_job(job: String) -> void:
	hero.set_job(job)
	for j: String in _crew:
		_crew[j].queue_free()
	_crew.clear()
	for j: String in CREW:
		if j == job:
			continue
		var w := ClassWalker3D.make(j, mood.sun)
		var at: Vector2 = CREW[j][0]
		w.position = Vector3(at.x, 0.03, at.y)
		w.face(CREW[j][1])
		add_child(w)
		_foot_shadow(w)
		_crew[j] = w


## จุดใช้งานทั้งหมดตอนนี้ (รวมลูกเรือที่คุยได้ = "talk:<อาชีพ>")
func stations() -> Dictionary:
	var out := STATIONS.duplicate()
	for j: String in _crew:
		var at: Vector2 = CREW[j][0]
		var side := Vector2(0.85 if j == "Psion" else -0.9 if j == "Engineer" else 0.8 if j == "Marksman" else -0.8, 0.0)
		if j == "Vanguard":
			side = Vector2(-0.7, 0.4)
		out["talk:" + j] = {"pos": Vector3(at.x, 1.95, at.y), "at": at, "reach": 1.0, "stand": at + side}
	return out


## จุดที่อยู่ใกล้พอจะใช้ได้ ("" = ไม่มี)
func nearest() -> String:
	var me := Vector2(hero.position.x, hero.position.z)
	var best := ""
	var least := 0.0
	var all := stations()
	for id: String in all:
		var d: float = me.distance_to(all[id].at) - float(all[id].reach)
		if d < least:
			least = d
			best = id
	return best


## เดินไปที่จุดนั้นเอง (ผ่านแนวโล่งกลางห้อง)
func walk_to(id: String) -> void:
	var to: Vector2 = stations()[id].stand
	goal = id
	_stuck = 0.0
	_path = [Vector2(hero.position.x, LANE), Vector2(to.x, LANE), to]


func stop() -> void:
	goal = ""
	_path.clear()
	hero.move("walk", false)


## v = ทิศจากปุ่ม (x = ขวา, y = เข้าหากล้อง) คืน true เมื่อเดินเองถึงที่หมายในเฟรมนี้
func step(v: Vector2, running: bool, delta: float) -> bool:
	if v != Vector2.ZERO:
		goal = ""
		_path.clear()
	elif goal != "":
		return _step_path(delta)
	if v != Vector2.ZERO:
		_push(v * (RUN if running else SPEED) * delta)
		hero.face(v)
	hero.move("run" if running else "walk", v != Vector2.ZERO)
	return false


func _step_path(delta: float) -> bool:
	var me := Vector2(hero.position.x, hero.position.z)
	var left := RUN * delta
	var to := _path[0]
	var before := me
	_push((to - me).limit_length(left))
	me = Vector2(hero.position.x, hero.position.z)
	if (to - before).length() > 0.02:
		hero.face(to - before)
	hero.move("run", true)
	_stuck = _stuck + delta if me.distance_to(before) < left * 0.2 else 0.0
	if me.distance_to(to) < 0.03:
		_path.remove_at(0)
		_stuck = 0.0
	if not _path.is_empty() and _stuck < 0.4:
		return false
	var id := goal
	var done := _path.is_empty()
	stop()
	var at: Vector2 = stations()[id].at
	if at.distance_to(me) > 0.05:
		hero.face(at - me)
	return done


func _push(by: Vector2) -> void:
	var p := Vector2(hero.position.x, hero.position.z)
	for d: Vector2 in [Vector2(by.x, 0), Vector2(0, by.y)]: # แยกแกน ให้ไถลไปตามขอบได้
		if not _solid(p + d):
			p += d
	hero.position.x = p.x
	hero.position.z = p.y


func _solid(p: Vector2) -> bool:
	if not AREA.grow(-BODY).has_point(p):
		return true
	for b in BOXES:
		if b.grow(BODY).has_point(p):
			return true
	for r in ROUNDS:
		if p.distance_to(Vector2(r.x, r.y)) < r.z + BODY:
			return true
	for j: String in _crew:
		if p.distance_to(CREW[j][0]) < 0.3 + BODY:
			return true
	return false


func _process(delta: float) -> void:
	flicker()
	var now := Time.get_ticks_msec() * 0.001
	if _orb != null:
		_orb.position.y = float(_orb.get_meta("y")) + roundf(sin(now * 1.1) * 3.0) * PX
	_run_lander(now, delta)
	if hero != null:
		_follow(1.0 - exp(-delta * 4.0))
	if _holo != null and not _foes.is_empty() and int(now / 5.0) % _foes.size() != _foe:
		_foe = int(now / 5.0) % _foes.size()
		_show_foe(_foes[_foe])


func _follow(k: float) -> void:
	var to := Vector3(clampf(hero.position.x, -7.2, 7.2) * 0.86, 0, hero.position.z * 0.45) + CAM
	if leaving: # ก้มกล้องลงและเข้าใกล้ช่องประตู ให้เห็นยานบินออกไปจนลับ
		k *= 0.5
		to = CAM + Vector3(0, -0.8, -4.1)
		to += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.22 * _power
	camera.position = camera.position.lerp(to, k)


# ================================================================ ฉากออกเดินทาง: เดินขึ้นยาน ปิดประตู เร่งเครื่อง บินออก
## เริ่มฉาก (ราว 9 วินาที) เสร็จแล้ว departed = true · จะปิดห้องกลางคันเมื่อไรก็ได้
func depart() -> void:
	leaving = true
	stop()
	for j: String in _crew: # ลูกเรือหันมาส่ง
		var at: Vector2 = CREW[j][0]
		_crew[j].face(Vector2(-at.x, LANDER.z - at.y))
	var t := create_tween()
	var from := Vector2(hero.position.x, hero.position.z)
	var foot := _on_ship(Vector3(0, 0, _ramp_foot() + 0.08))
	var path: Array[Vector2] = [Vector2(0, -3.3), foot]
	if absf(from.x) > 0.6: # ไปตามแนวโล่งกลางห้องก่อน
		path.push_front(Vector2(0, LANE))
		path.push_front(Vector2(from.x, LANE))
	for to in path:
		if from.distance_to(to) > 0.05:
			t.tween_callback(_head_to.bind(to - from, "run"))
			t.tween_method(_walk_on, from, to, from.distance_to(to) / (RUN * (1.0 if absf(to.x) + absf(from.x) < 0.1 else 1.5)))
		from = to
	var inside := _on_ship(Vector3(0, 0, -0.75))
	t.tween_callback(_head_to.bind(inside - from, "walk"))
	t.tween_method(_walk_on, from, inside, 1.05)
	t.tween_callback(hero.move.bind("walk", false))
	t.tween_method(_fold_ramp, 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE) # ทางลาดพับขึ้นปิดท้าย
	t.parallel().tween_property(self, "_stow", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(_hoses, "position:y", -0.95, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(hero.hide)
	t.tween_method(_turn_table, 0.0, TABLE_TURN, 0.85).set_trans(Tween.TRANS_SINE) # แท่นหมุนปลดล็อก
	t.parallel().tween_property(self, "_tilt", 1.0, 0.6).set_trans(Tween.TRANS_SINE) # ปากไอพ่นก้มลงพื้น
	t.tween_method(_throttle, 0.0, 1.0, 0.8)
	t.parallel().tween_property(_ship, "position:y", LANDER.y + LIFT, 0.8).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "_tilt", 0.0, 0.55).set_trans(Tween.TRANS_SINE) # หันกลับไปข้างหลัง เก็บขา
	t.parallel().tween_method(_raise_legs, 0.0, 1.0, 0.5)
	t.tween_method(_fly, 0.0, 1.0, 2.5)
	t.tween_callback(func() -> void: departed = true)


## จุดบนยาน (พิกัดยาน) -> ตำแหน่งในห้อง (x, z)
func _on_ship(p: Vector3) -> Vector2:
	var w := _ship.transform * p
	return Vector2(w.x, w.z)


static func _ramp_foot() -> float:
	return HINGE.z + RAMP_LEN * cos(deg_to_rad(RAMP_DOWN))


func _head_to(way: Vector2, how: String) -> void:
	hero.face(way)
	hero.move(how, true)


func _walk_on(p: Vector2) -> void:
	hero.position = Vector3(p.x, 0.03 + _ground(p), p.y)


## ความสูงพื้น: โถง -> บันได -> ทางเดิน -> ทางลาดท้ายยาน
func _ground(p: Vector2) -> float:
	var z := (_ship.transform.affine_inverse() * Vector3(p.x, 0, p.y)).z
	if z < _ramp_foot():
		return HALL_Y + HINGE.y * clampf((_ramp_foot() - z) / (_ramp_foot() - HINGE.z), 0.0, 1.0) + 0.04
	return HALL_Y * ceilf(clampf((-4.32 - p.y) / 1.2, 0.0, 1.0) * 4.0) / 4.0


# ================================================================ กล้อง
func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 10.0
	camera.far = 200.0
	var focus := (CAM - Vector3(0, LOOK_Y, 0)).length()
	var at := CameraAttributesPractical.new()
	at.dof_blur_far_enabled = true
	_far_focus = focus + 9.5
	at.dof_blur_far_distance = _far_focus # ยานที่จอดในช่องต้องคม
	at.dof_blur_far_transition = 16.0
	at.dof_blur_near_enabled = true
	at.dof_blur_near_distance = focus - 3.6
	at.dof_blur_near_transition = 2.6
	at.dof_blur_amount = 0.11
	camera.attributes = at
	add_child(camera)
	camera.look_at_from_position(CAM, Vector3(0, LOOK_Y, 0))
	camera.current = true
	ready.connect(_front_row, CONNECT_ONE_SHOT)


## ราวของเบลอหน้าเลนส์ (ต้องรอให้กล้องอยู่ในฉากก่อน)
func _front_row() -> void:
	var row := []
	for i in 9: # ราวเบลอหน้าเลนส์
		row.append(["res://art/ship/pylon.png" if i % 4 == 0 else "res://art/ship/canisters.png", -0.5 + i * 0.25, 1.13 if i % 4 == 0 else 1.05, 16.4, 0.95])
	foreground(camera, get_viewport().get_visible_rect().size, row)

# ================================================================ พื้น ผนัง เหนือหัว
func _build_floor() -> void:
	_hull(Vector3(30, 0.5, 22), Vector3(0, -0.25, 3.0), DECK, 0.55)
	_ring(Vector3(0, -0.01, -0.9), 3.1, 0.03, Color(0.4, 0.345, 0.29), 0.36)
	for p: Vector3 in [Vector3(-2.2, 0.0, 3.2), Vector3(2.6, 0.0, 3.2), Vector3(8.6, 0.0, 1.2), Vector3(-8.6, 0.0, 0.4)]: # ตะแกรงมีไฟใต้พื้น
		_hull(Vector3(64 * PX, 0.05, 32 * PX), p, GRATE, 0.5)
		_light(p + Vector3(0, 0.25, 0), Color(1.0, 0.45, 0.16), 0.55, 1.5)
	for s: float in [-1.0, 1.0]: # ไฟเส้นนำทาง
		_strip(Vector3(5.6, 0.02, 0.03), Vector3(s * 6.2, 0.01, 0.42), 0.55)
		_strip(Vector3(0.03, 0.02, 1.2), Vector3(s * 1.25, 0.01, -3.55), 0.8)


func _build_sides() -> void:
	_hull(Vector3(30, 0.6, 24), Vector3(0, 9.2, 5.0), MONO) # เพดาน กันแดดรั่ว
	for s: float in [-1.0, 1.0]:
		_hull(Vector3(4.0, 10, 0.1), Vector3(s * 13.3, 4.5, WALL_Z + 1.9), PANEL) # เสาแบนปิดริมห้อง (เดิมเป็นกำแพงลึก ดูเป็น 3D)
		_hull(Vector3(0.34, 10, 0.14), Vector3(s * 11.4, 4.5, WALL_Z + 1.95), RIB)
		_hull(Vector3(5.6, 1.25, 0.3), Vector3(s * 8.5, 1.45, WALL_Z + 0.2), CONDUIT)
		_hull(Vector3(5.8, 0.7, 0.24), Vector3(s * 8.5, 0.35, WALL_Z + 0.2), RIB)
		_hull(Vector3(5.7, 0.3, 1.7), Vector3(s * 8.55, 2.5, WALL_Z + 0.95), DECK) # ชั้นลอย
		_hull(Vector3(5.75, 18 * PX, 0.14), Vector3(s * 8.55, 2.42, WALL_Z + 1.84), TRIM)
		_strip(Vector3(5.5, 0.025, 0.03), Vector3(s * 8.55, 2.14, WALL_Z + 1.8), 1.3)
		for i in 3:
			_ship_prop("rail", Vector3(s * (6.85 + i * 80 * PX), 2.65, WALL_Z + 1.72))
		_hull(Vector3(4.6, 1.5, 0.3), Vector3(s * 8.9, 3.9, WALL_Z + 0.1), GREEBLE)
		_light(Vector3(s * 7.4, 1.5, WALL_Z + 1.3), Color(1.0, 0.6, 0.3), 1.1, 2.6)
		_light(Vector3(s * 8.4, 3.6, WALL_Z + 1.2), Color(1.0, 0.66, 0.36), 1.3, 3.0)
		var b := _hull(Vector3(0.95, 11, 0.1), Vector3(s * 5.15, 4.2, WALL_Z + 1.35), MONO) # ค้ำยันเอียงเข้าหาประตู
		b.rotation_degrees.z = s * 11.0
		var e := _hull(Vector3(0.3, 11, 0.1), Vector3(s * 5.72, 4.2, WALL_Z + 1.4), RIB)
		e.rotation_degrees.z = s * 11.0
		var l := _strip(Vector3(0.035, 3.2, 0.02), Vector3(s * 5.05, 2.6, WALL_Z + 1.42), 1.8)
		l.rotation_degrees.z = s * 11.0
		_banner_on_wall(Vector3(s * 7.2, 4.95, WALL_Z + 0.55))
		_ship_prop("pipes", Vector3(s * 10.6, 0.0, -4.1), s)


func _build_overhead() -> void:
	for s: float in [-1.0, 1.0]:
		var b := _hull(Vector3(7.0, 0.8, 0.1), Vector3(s * 7.4, 5.55, -2.6), MONO)
		b.rotation_degrees.z = s * -16.0
		var t := _hull(Vector3(7.0, 18 * PX, 0.16), Vector3(s * 7.32, 5.1, -2.6), TRIM)
		t.rotation_degrees.z = s * -16.0
	_cable(Vector3(-9.5, 5.3, -3.4), Vector3(-3.2, 5.6, -3.4), 0.75, 0.05)
	_cable(Vector3(2.4, 5.7, -3.3), Vector3(9.4, 5.2, -3.3), 0.85, 0.05)
	_cable(Vector3(3.6, 5.6, -3.1), Vector3(9.0, 5.4, -3.1), 0.45, 0.035)
	_beam(Vector3(8.8, 0.0, -1.0), 6.0, 0.35, 1.0, mood.sun, 0.14, -9.0)
	_beam(Vector3(-8.4, 0.0, -1.2), 6.0, 0.35, 1.0, mood.sun, 0.12, 9.0)


# ================================================================ ซ้าย: ตู้ชุด + วงแหวนลูกกลมลอย (แสงเย็น)
func _build_council() -> void:
	var c := Vector3(-5.6, 0.0, -2.75)
	for i in 3:
		_ring(c, 1.75 - i * 0.35, 0.1 * (i + 1), Color(0.42, 0.4, 0.38), 0.2)
	_orb = _make_orb(c + Vector3(0, 1.85, 0))
	_light(c + Vector3(0, 1.5, 0.9), COLD, 3.0, 4.2)
	_beam(c + Vector3(0, 0.3, -0.1), 5.6, 0.75, 1.9, COLD, 0.3)
	_ship_prop("console", Vector3(-3.35, 0.0, -3.5))
	_light(Vector3(-3.35, 0.9, -3.0), COLD, 0.8, 1.6)
	_ship_prop("suits", Vector3(-8.6, 0.0, -2.7))
	_light(Vector3(-8.6, 1.4, -2.0), Color(1.0, 0.8, 0.55), 1.3, 2.4)


# ================================================================ ขวา: ตู้รักษา ถังอำพัน เครื่องปั่นไฟ เสบียง (แสงร้อน)
func _build_care() -> void:
	_ship_prop("medpod", Vector3(3.3, 0.0, -3.4))
	_light(Vector3(3.3, 1.2, -2.7), COLD, 1.8, 2.6)
	_ring(Vector3(3.3, -0.01, -3.0), 0.95, 0.04, Color(0.42, 0.4, 0.38), 0.2)


func _build_engineering() -> void:
	var c := Vector3(5.15, 0.0, -3.2)
	_hull(Vector3(2.1, 0.24, 1.4), c + Vector3(0, 0.08, 0), MONO)
	_hull(Vector3(2.15, 0.1, 1.46), c + Vector3(0, 0.16, 0), TRIM)
	_ship_prop("tank", c + Vector3(0, 0.22, 0.2))
	var l := _light(c + Vector3(0, 0.9, 1.3), HOT, 2.4, 4.0)
	l.set_meta("e", l.light_energy)
	_flames.append(l)
	_ship_prop("generator", Vector3(7.15, 0.0, -2.45))
	_light(Vector3(7.15, 0.5, -1.85), HOT, 0.9, 2.0)
	_cable(c + Vector3(0.7, 0.45, 0.35), Vector3(6.3, 0.3, -2.3), 0.22, 0.09)
	_ship_prop("crates", Vector3(9.1, 0.0, -1.65))
	_light(Vector3(9.0, 1.2, -1.0), WARM, 1.1, 2.2)


# ================================================================ หน้าห้อง: โต๊ะลูกเต๋า + แท่นจำลองการต่อสู้
func _build_front() -> void:
	_ship_prop("table", Vector3(-5.6, 0.0, 1.5))
	_light(Vector3(-5.6, 1.5, 1.7), WARM, 1.5, 2.6)
	_ship_prop("canisters", Vector3(-9.0, 0.0, 2.2))
	_ship_prop("crates", Vector3(9.8, 0.0, 2.3), -1.0)
	var c := Vector3(5.7, 0.0, 1.3)
	_ring(c, 1.0, 0.1, Color(0.4, 0.42, 0.44), 0.2)
	_ring(c, 0.72, 0.15, Color(0.3, 0.34, 0.38), 0.16)
	for i in 8: # ไฟรอบแท่น
		var a := TAU * i / 8.0
		_strip(Vector3(0.09, 0.03, 0.09), c + Vector3(cos(a) * 0.86, 0.11, sin(a) * 0.86), 2.4, COLD)
	_light(c + Vector3(0, 0.9, 0.4), COLD, 2.2, 2.8)
	_holo = MeshInstance3D.new()
	var m := ShaderMaterial.new()
	m.shader = _shader(HOLO_SHADER)
	_holo.material_override = m
	_holo.position = c + Vector3(0, 0.2, 0)
	_no_shadow(_holo)
	add_child(_holo)


## ภาพโฮโลแกรมของมอนสเตอร์ (ท่ายืนจากชีตต่อสู้)
func _show_foe(id: String) -> void:
	var tex: Texture2D = load("res://monsters/battle/%s" % (GameData.MONSTERS[id].sprite as String).get_file())
	var frame := Vector2(tex.get_width() / 12.0, tex.get_height() / 8.0)
	var q := QuadMesh.new()
	q.size = frame * PX * 0.9
	q.center_offset = Vector3(0, (frame.y * 0.5 - BattleActor.MON_FEET) * PX * 0.9, 0)
	_holo.mesh = q
	(_holo.material_override as ShaderMaterial).set_shader_parameter("tex", tex)
	(_holo.material_override as ShaderMaterial).set_shader_parameter("frame_px", frame)


const HOLO_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec2 frame_px = vec2(96.0, 60.0);
void vertex() {
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(right, vec3(0.0, 1.0, 0.0)));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	float slow = floor(TIME * 7.0);
	vec2 p = floor(UV * frame_px);
	p.x += step(0.94, fract(sin(slow * 12.9 + floor(p.y / 6.0) * 4.1) * 43758.5)) * 2.0; // สัญญาณสะดุดเป็นแถบ
	vec4 c = texelFetch(tex, ivec2(vec2(mod(slow, 8.0), 0.0) * frame_px + clamp(p, vec2(0.0), frame_px - 1.0)), 0);
	if (c.a < 0.5) discard;
	float l = dot(c.rgb, vec3(0.35, 0.5, 0.15));
	float scan = mod(p.y + slow, 3.0) < 1.0 ? 0.55 : 1.0;
	l = floor(clamp(sqrt(l) * 1.25, 0.0, 1.0) * 6.0) / 6.0;
	ALBEDO = mix(vec3(0.01, 0.06, 0.13), vec3(0.42, 0.92, 1.0), l * l) * (0.8 + 0.5 * scan);
	ALPHA = 0.62 + 0.3 * scan;
}
"""
