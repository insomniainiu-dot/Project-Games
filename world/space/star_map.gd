class_name StarMap
extends Node3D
## แผนที่อวกาศที่ขับยานเองได้ (มองเฉียงจากบน): ดาว สถานี ศัตรูลาดตระเวน แถบอุกกาบาต ของลอย
## ไม่รู้เรื่องเงิน/เซฟ/ต่อสู้ แค่ขยับของแล้วบอกออกไป game/space/space_visit.gd เป็นคนจัดการต่อ
##   map.build(ship, enemies_seed);  ทุกเฟรม: map.steer(ทิศ, เร่ง, ยิง, delta)

signal met(foe: Dictionary, ambush: bool)   # ชนศัตรู (ambush = เรายิงโดนก่อน)
signal picked(kind: String, amount: int)    # เก็บของ: scrap / gold / kit
signal bumped(damage: int)                  # ชนหิน

const FOV := 20.0
const PITCH := 48.0
const DISTANCE := 29.0
const DOCK_RANGE := 1.7 # ห่างขอบสถานที่กี่เมตรถึงกดลงจอดได้
const FOES := 9
const SIGHT := 7.5
const BOLT_SPEED := 17.0

var ship: ShipState
var camera: Camera3D
var hero: Node3D
var speed_now := 0.0
var boost := 1.0 # 0..1
var foes: Array[Dictionary] = []
var goal := "" # บินไปเองจนถึงสถานที่นี้
var _vel := Vector2.ZERO
var _head := 0.0 # ทิศหัวยาน (เรเดียน, 0 = ขวา)
var _hull: MeshInstance3D
var _jets: Array[GPUParticles3D] = []
var _rocks: Array[Dictionary] = []
var _loot: Array[Dictionary] = []
var _bolts: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _look := Vector3.ZERO
var _shake := 0.0
var _cool := 0.0
var _hurt := 0.0 # กะพริบหลังชน
var _dist := DISTANCE
var _burnt := false # ใช้บูสต์หมด ต้องรอเต็มครึ่งก่อน
var _look_now := 0
var fx: BattleFx
var lanes: LaneView # เส้นทางของโหมดทอยเต๋า (null = ยังไม่เคยเปิด)
var sailing := false # กำลังแล่นตามเส้นทาง


# ================================================================ สร้าง
func build(state: ShipState, seed_value: int) -> void:
	ship = state
	_rng.seed = seed_value
	SpaceKit.environment(self, Color(1.0, 0.9, 0.76), Color("070a14"))
	_build_floor()
	fx = BattleFx.new()
	add_child(fx)
	for id: String in SpaceData.PLACES:
		_build_place(id)
	_build_rocks()
	_build_hero()
	for i in FOES:
		_add_foe()
	for i in 7:
		_drop("crate", _free_spot(6.0))
	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 8.0
	camera.far = 220.0
	var at := CameraAttributesPractical.new() # tilt-shift
	at.dof_blur_far_enabled = true
	at.dof_blur_near_enabled = true
	at.dof_blur_far_distance = DISTANCE + 5.0
	at.dof_blur_far_transition = 12.0
	at.dof_blur_near_distance = DISTANCE - 5.0
	at.dof_blur_near_transition = 5.0
	at.dof_blur_amount = 0.045
	camera.attributes = at
	add_child(camera)
	camera.current = true
	_look = hero.position
	_aim(1.0)
	SpaceKit.post_fx(self, 0.7)


static func flat(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


static func plane(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


static func away() -> Vector3: # ทิศออกจากกล้อง
	var e := deg_to_rad(PITCH)
	return Vector3(0, -sin(e), -cos(e))


func _build_floor() -> void:
	for layer: Array in [[-22.0, 0.075, false], [-21.8, 0.09, true], [-13.0, 0.07, true]]:
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = SpaceData.HALF * 2.0 + Vector2(90, 90)
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = DesertKit._shader(SpaceKit.FLOOR_SHADER)
		m.set_shader_parameter("cell", layer[1])
		m.set_shader_parameter("only_stars", layer[2])
		for k: String in ["deep", "low", "cloud", "glow"]:
			var three := PackedVector3Array()
			for z in [1, 2, 3]:
				var c := Color(SpaceKit.ZONE_SKY[z][k]).srgb_to_linear()
				three.append(Vector3(c.r, c.g, c.b))
			m.set_shader_parameter(k, three)
		mi.material_override = m
		mi.position.y = layer[0]
		add_child(mi)


func _tilt(n: Node3D) -> void:
	n.rotation.x = -deg_to_rad(PITCH)


func _build_place(id: String) -> void:
	var d: Dictionary = SpaceData.PLACES[id]
	var body: MeshInstance3D
	if SpaceKit.PLANETS.has(id):
		body = SpaceKit.planet(id, d.size)
	else:
		body = SpaceKit.card(id)
	body.position = flat(d.pos) + away() * (float(d.size) * 0.5 + 1.0) # อยู่หลังยานเสมอ
	_tilt(body)
	add_child(body)
	var red: bool = d.kind == "fort"
	# วงรอบดาวเคราะห์อยู่ระนาบเดียวกับกลางดาว: ครึ่งหลังถูกดาวบัง
	_orbit(body.position if SpaceKit.PLANETS.has(id) else flat(d.pos, -0.4), d.size * 0.5 + 1.0, Color(1.0, 0.36, 0.26, 0.6) if red else Color(0.95, 0.78, 0.5, 0.42))


func _orbit(pos: Vector3, radius: float, color: Color) -> void:
	var mi := ring(radius, color, roundf(radius * 9.0))
	mi.position = pos
	add_child(mi)


## วงประบนระนาบแผนที่
static func ring(radius: float, color: Color, dashes: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * radius * 2.1
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(SpaceKit.ORBIT_SHADER)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("dashes", dashes)
	m.set_shader_parameter("color", color)
	mi.material_override = m
	return mi


func _build_hero() -> void:
	hero = Node3D.new()
	add_child(hero)
	for s in 2:
		var j := SpaceKit.jet(Color(1.0, 0.58, 0.22), Vector3.LEFT, 30, 0.42, 1.2, 3.2)
		add_child(j)
		_jets.append(j)
	refit()
	hero.position = flat(ship.pos)


## ยานเปลี่ยนรูปเมื่ออัปเกรด
func refit() -> void:
	if _hull != null and _look_now == ship.look():
		return
	_look_now = ship.look()
	if _hull != null:
		_hull.queue_free()
	_hull = SpaceKit.card("ship%d_map" % ship.look(), 16)
	_tilt(_hull)
	hero.add_child(_hull)


# ================================================================ หิน ของลอย ศัตรู
func _free_spot(clear: float) -> Vector2:
	for i in 60:
		var p := Vector2(_rng.randf_range(-SpaceData.HALF.x + 3, SpaceData.HALF.x - 3), _rng.randf_range(-SpaceData.HALF.y + 3, SpaceData.HALF.y - 3))
		var ok := p.distance_to(ship.pos) > clear + 5.0
		for id: String in SpaceData.PLACES:
			ok = ok and p.distance_to(SpaceData.PLACES[id].pos) > SpaceData.PLACES[id].size * 0.5 + clear
		if ok:
			return p
	return Vector2(0, 24)


func _build_rocks() -> void:
	# สองแถบอุกกาบาตกั้นระหว่างเขต เว้นช่องให้ลอดได้
	for belt: Array in [[-4.0, 34, 0.35], [25.5, 40, -0.3]]:
		for i in belt[1]:
			var z := _rng.randf_range(-SpaceData.HALF.y, SpaceData.HALF.y)
			_add_rock(Vector2(belt[0] + z * belt[2] + _rng.randfn(0.0, 2.2), z))
	for i in 16:
		_add_rock(_free_spot(2.0))


func _add_rock(p: Vector2) -> void:
	for id: String in SpaceData.PLACES:
		if p.distance_to(SpaceData.PLACES[id].pos) < SpaceData.PLACES[id].size * 0.5 + 2.4:
			return
	if p.distance_to(ship.pos) < 4.0:
		return
	var n := _rng.randi_range(1, 4)
	var mi := SpaceKit.card("rock%d" % n, 8)
	_tilt(mi)
	mi.position = flat(p)
	add_child(mi)
	_rocks.append({"node": mi, "r": [0.5, 0.38, 0.68, 0.26][n - 1], "hp": [2, 1, 3, 1][n - 1], "spin": _rng.randf_range(-1.4, 1.4), "turn": _rng.randf() * 8.0,
		"vel": Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 0.25)})


func _drop(kind: String, p: Vector2, amount := 0) -> void:
	var mi := SpaceKit.card(kind, 8)
	_tilt(mi)
	mi.position = flat(p)
	add_child(mi)
	_loot.append({"node": mi, "kind": kind, "amount": amount, "turn": _rng.randf() * 8.0})


func _add_foe() -> void:
	var p := _free_spot(5.0)
	var pool := SpaceData.enemies_in(SpaceData.zone_at(p))
	var id: String = pool[_rng.randi() % pool.size()]
	var mi := SpaceKit.card(SpaceData.ENEMIES[id].art + "_map", 16)
	_tilt(mi)
	mi.position = flat(p)
	add_child(mi)
	foes.append({"id": id, "node": mi, "home": p, "to": p, "head": _rng.randf() * TAU, "calm": 0.0, "chase": false, "speed": SpaceData.ENEMIES[id].speed})


func remove_foe(f: Dictionary, blast: bool) -> void:
	if blast:
		_boom(f.node.position, 1.0)
		for i in 3:
			_drop("scrap", plane(f.node.position) + Vector2(_rng.randf_range(-0.9, 0.9), _rng.randf_range(-0.9, 0.9)), 1)
	f.node.queue_free()
	foes.erase(f)


## หนีสำเร็จ / เพิ่งสู้เสร็จ: ศัตรูงงไปพักหนึ่ง
func calm(f: Dictionary, time := 5.0) -> void:
	f.calm = time
	f.chase = false


func _boom(at: Vector3, big: float) -> void:
	fx.burst("blast", at + Vector3(0, 0.6, 0.4), int(40 * big) * 2, 0.6, BattleFx.EMBER, 1.0, 2.0)
	fx.burst("smoke", at + Vector3(0, 0.5, 0.3), int(26 * big) * 2, 0.8, BattleFx.DUST)
	fx.light(at, Color(1.0, 0.6, 0.25), 6.0 * big, 0.5)
	_shake = maxf(_shake, 0.5 * big)


# ================================================================ ทุกเฟรม
func pos() -> Vector2:
	return plane(hero.position)


func heading() -> float:
	return _head


## สถานที่ที่ลงจอดได้ตอนนี้ ("" = ไม่มี)
func near() -> String:
	for id: String in SpaceData.PLACES:
		if pos().distance_to(SpaceData.PLACES[id].pos) < SpaceData.PLACES[id].size * 0.5 + DOCK_RANGE:
			return id
	return ""


func stop() -> void:
	_vel = Vector2.ZERO
	goal = ""


func warp(p: Vector2) -> void:
	stop()
	hero.position = flat(p)
	ship.pos = p
	_look = hero.position
	_aim(1.0)


func steer(dir: Vector2, want_boost: bool, fire: bool, delta: float) -> void:
	_cool -= delta
	_hurt -= delta
	if dir != Vector2.ZERO:
		goal = ""
	elif goal != "":
		var to: Vector2 = SpaceData.PLACES[goal].pos - pos()
		if near() == goal:
			goal = ""
		else:
			dir = (to.normalized() + _dodge(to.normalized())).limit_length(1.0)
	var going := dir.length() > 0.1
	if boost <= 0.0:
		_burnt = true
	elif boost > 0.45:
		_burnt = false
	var fast := want_boost and going and not _burnt
	boost = clampf(boost + (-0.42 if fast else 0.2) * delta, 0.0, 1.0)
	var top := ship.speed() * (1.75 if fast else 1.0)
	if going:
		_head = rotate_toward(_head, dir.angle(), (5.2 - 0.12 * speed_now) * delta)
		var push := Vector2.from_angle(_head) * maxf(0.25, cos(angle_difference(_head, dir.angle())))
		_vel = _vel.lerp(push * top * minf(dir.length(), 1.0), 1.0 - exp(-delta * 2.6))
	else:
		_vel = _vel.lerp(Vector2.ZERO, 1.0 - exp(-delta * 1.1))
	speed_now = _vel.length()
	var p := pos() + _vel * delta
	for a in 2: # ขอบแผนที่
		if absf(p[a]) > SpaceData.HALF[a]:
			p[a] = signf(p[a]) * SpaceData.HALF[a]
			_vel[a] = 0.0
	hero.position = flat(p, sin(Time.get_ticks_msec() * 0.0021) * 0.05)
	ship.pos = p
	_hit_rocks()
	SpaceKit.set_frame(_hull, posmod(roundi(_head / TAU * 16.0), 16))
	_hull.visible = _hurt <= 0.0 or fmod(_hurt, 0.16) < 0.09
	_run_jets(going, fast)
	if fire and _cool <= 0.0:
		_shoot()
	_run_bolts(delta)
	_run_loot(delta)
	_aim(1.0 - exp(-delta * 4.0))


## บินอัตโนมัติ: เบี่ยงออกจากหินข้างหน้า
func _dodge(way: Vector2) -> Vector2:
	var out := Vector2.ZERO
	for r in _rocks:
		var d := plane(r.node.position) - pos()
		if d.length() < 3.4 and d.dot(way) > 0.0:
			var side := way.orthogonal()
			out -= side * signf(d.dot(side) + 0.001) * (1.0 - d.length() / 3.4) * 1.6
	return out


# ---------------------------------------------------------------- โหมดทอยเต๋า
## เปิด/ปิดเส้นทาง: ระหว่างเปิด ศัตรูกับของลอยหายไป (ไปอยู่ในเหตุการณ์ของช่องแทน) และหินที่ขวางเส้นทางถูกเก็บ
func set_lanes(on: bool) -> void:
	stop()
	if on and lanes == null:
		lanes = LaneView.new()
		add_child(lanes)
	if lanes != null:
		lanes.visible = on
		lanes.aim_at([])
	for l: Dictionary in foes + _loot:
		l.node.visible = not on
	for r in _rocks:
		var p := plane(r.node.position)
		r.node.visible = not on or p.distance_to(SpaceLanes.nodes()[SpaceLanes.nearest(p)].pos) > 2.4


func on_lanes() -> bool:
	return lanes != null and lanes.visible


## แล่นตามเส้นไปจนสุด (last = ชะลอจอดที่ปลาย)
func sail(line: PackedVector2Array, last: bool) -> void:
	sailing = true
	var total := SpaceLanes.length(line)
	var far := 0.0
	var pace := _vel.length()
	while far < total:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		var top := 7.5 + 0.7 * float(ship.levels.engine)
		pace = move_toward(pace, minf(top, sqrt(2.0 * 11.0 * (total - far)) + 0.5) if last else top, 16.0 * delta)
		far += pace * delta
		var p := SpaceLanes.along(line, minf(far, total))
		var way := SpaceLanes.along(line, minf(far + 0.7, total)) - p
		if way.length() > 0.05:
			_head = rotate_toward(_head, way.angle(), 8.0 * delta)
		_vel = Vector2.from_angle(_head) * pace
		_pose(p, true, 1.0 - exp(-delta * 4.0))
	if last:
		_vel = Vector2.ZERO
	sailing = false


## ลอยนิ่งบนเส้นทาง
func coast(delta: float) -> void:
	_vel = Vector2.ZERO
	_pose(pos(), false, 1.0 - exp(-delta * 4.0))


func _pose(p: Vector2, going: bool, k: float) -> void:
	speed_now = _vel.length()
	hero.position = flat(p, sin(Time.get_ticks_msec() * 0.0021) * 0.05)
	ship.pos = p
	_hull.visible = true
	SpaceKit.set_frame(_hull, posmod(roundi(_head / TAU * 16.0), 16))
	_run_jets(going, going)
	_aim(k)


## ของที่ขยับเองแม้ยานหยุด (เรียกจาก _process ของ visit)
func live(delta: float, active: bool) -> void:
	for r in _rocks:
		r.turn += r.spin * delta
		SpaceKit.set_frame(r.node, posmod(int(r.turn), 8))
		if not on_lanes():
			r.node.position += flat(r.vel * delta)
	if on_lanes():
		return
	for l in _loot:
		l.turn += delta * 5.0
		SpaceKit.set_frame(l.node, posmod(int(l.turn), 8))
	for f in foes.duplicate():
		_run_foe(f, delta, active)


func _run_foe(f: Dictionary, delta: float, active: bool) -> void:
	var p := plane(f.node.position)
	var gap := p.distance_to(pos())
	f.calm = maxf(0.0, f.calm - delta)
	var safe := near() != ""
	f.chase = active and f.calm <= 0.0 and not safe and gap < (SIGHT if not f.chase else SIGHT * 1.7)
	var to: Vector2 = pos() if f.chase else f.to
	if not f.chase and p.distance_to(f.to) < 0.6:
		f.to = f.home + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.5, 6.0)
	for id: String in SpaceData.PLACES: # ไม่บินทับสถานที่
		var c: Vector2 = SpaceData.PLACES[id].pos
		if p.distance_to(c) < SpaceData.PLACES[id].size * 0.5 + 2.2:
			to = p + (p - c)
	f.head = rotate_toward(f.head, (to - p).angle(), (2.6 if f.chase else 1.4) * delta)
	p += Vector2.from_angle(f.head) * f.speed * (1.25 if f.chase else 0.45) * (0.4 if f.calm > 0.0 else 1.0) * delta
	f.node.position = flat(p, sin(Time.get_ticks_msec() * 0.002 + f.home.x) * 0.06)
	SpaceKit.set_frame(f.node, posmod(roundi(f.head / TAU * 16.0), 16))
	if active and f.calm <= 0.0 and gap < 1.25:
		met.emit(f, false)


func _hit_rocks() -> void:
	for r in _rocks:
		var d := pos() - plane(r.node.position)
		var reach: float = r.r + 0.62
		if d.length() >= reach:
			continue
		var n := d.normalized() if d.length() > 0.01 else Vector2.UP
		hero.position += flat(n * (reach - d.length()))
		ship.pos = pos()
		var force := -_vel.dot(n)
		if force > 0.0:
			_vel += n * force * 1.5
			r.vel -= n * force * 0.25
		if force > 3.0 and _hurt <= 0.0:
			_hurt = 0.8
			_shake = 0.7
			fx.burst("spark", hero.position + Vector3(0, 0.5, 0.4), 36, 0.3, BattleFx.EMBER)
			bumped.emit(ceili(force * 0.3))


func _run_jets(going: bool, fast: bool) -> void:
	var back := -Vector2.from_angle(_head)
	var side := back.orthogonal()
	for i in 2:
		var j := _jets[i]
		j.emitting = going
		j.position = hero.position + flat(back * 0.5 + side * (0.36 if i == 0 else -0.36)) + away() * 0.3
		var pm := j.process_material as ParticleProcessMaterial
		pm.direction = flat(back)
		pm.initial_velocity_max = 5.0 if fast else 1.6
		pm.scale_max = 1.9 if fast else 1.2


# ================================================================ ยิง / เก็บของ
func _shoot() -> void:
	_cool = 0.3
	var way := Vector2.from_angle(_head)
	for s: float in [-0.22, 0.22]:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(12, 3) * ShipKit.PX
		mi.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.72, 0.36) * 2.2
		mi.material_override = m
		mi.basis = Basis(Vector3.RIGHT, -PI * 0.5).rotated(Vector3.UP, -_head)
		mi.position = hero.position + flat(way * 0.9 + way.orthogonal() * s)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_bolts.append({"node": mi, "vel": way * BOLT_SPEED + _vel * 0.5, "life": 0.7})


func _run_bolts(delta: float) -> void:
	for b in _bolts.duplicate():
		b.life -= delta
		b.node.position += flat(b.vel * delta)
		var p := plane(b.node.position)
		var hit: bool = b.life <= 0.0
		for r in _rocks.duplicate():
			if not hit and p.distance_to(plane(r.node.position)) < r.r + 0.15:
				hit = true
				_crack(r)
		for f in foes.duplicate():
			if not hit and p.distance_to(plane(f.node.position)) < 0.85:
				hit = true
				fx.burst("spark", f.node.position + Vector3(0, 0.4, 0.4), 34, 0.3, BattleFx.EMBER)
				_drop_bolt(b)
				met.emit(f, true)
				return
		if hit:
			_drop_bolt(b)


func _drop_bolt(b: Dictionary) -> void:
	b.node.queue_free()
	_bolts.erase(b)


func _crack(r: Dictionary) -> void:
	r.hp -= 1
	var at: Vector3 = r.node.position
	fx.burst("spark", at + Vector3(0, 0.4, 0.3), 28, 0.25, BattleFx.EMBER)
	if r.hp > 0:
		return
	fx.burst("smoke", at + Vector3(0, 0.4, 0.3), 40, 0.6, BattleFx.DUST)
	_shake = maxf(_shake, 0.25)
	if _rng.randf() < 0.45:
		_drop("scrap", plane(at), 1 if r.r < 0.6 else 2)
	r.node.queue_free()
	_rocks.erase(r)


func _run_loot(delta: float) -> void:
	for l in _loot.duplicate():
		var d := pos() - plane(l.node.position)
		if d.length() < 2.4: # ดูดเข้าหายาน
			l.node.position += flat(d.normalized() * (3.2 - d.length()) * 4.0 * delta)
		if d.length() > 0.7:
			continue
		var at: Vector3 = l.node.position
		fx.burst("motes", at + Vector3(0, 0.6, 0.4), 40, 0.7, BattleFx.GOLD if l.kind == "crate" else BattleFx.PSI)
		l.node.queue_free()
		_loot.erase(l)
		if l.kind == "scrap":
			picked.emit("scrap", l.amount)
		else:
			var roll := _rng.randf()
			if roll < 0.5:
				picked.emit("scrap", _rng.randi_range(2, 5))
			elif roll < 0.85:
				picked.emit("gold", _rng.randi_range(10, 25))
			else:
				picked.emit("kit", 1)


# ================================================================ กล้อง
func _aim(k: float) -> void:
	_shake = maxf(0.0, _shake - get_process_delta_time() * 1.8)
	var want := hero.position + flat(_vel * 0.28)
	want.y = 0.0
	_look = _look.lerp(want, k)
	_dist = lerpf(_dist, DISTANCE + speed_now * 0.3, k * 0.5)
	var e := deg_to_rad(PITCH)
	var s := _shake * _shake * 0.3
	camera.position = _look + Vector3(0, sin(e), cos(e)) * _dist + Vector3(randf_range(-s, s), randf_range(-s, s), 0)
	camera.rotation = Vector3(-e, 0, 0)
