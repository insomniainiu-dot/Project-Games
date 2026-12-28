class_name MothershipHall
extends LanderKit
## ห้องโถงบ้านในยานแม่ (HD-2D) เดินเองได้: เหล็กเทาแถบเหลืองดำ มุมกล้องและแสงเดียวกับด่านบนดาว (StageCamera)
## ชิ้นส่วน 3D ที่อยู่นิ่งอยู่ใน world/hall_set.gd
## ไฟล์นี้มีแค่ฉาก ตัวละคร การเดิน และกล้อง — เมนูกับกิจกรรมอยู่ที่ game/mothership_visit.gd
##   var h := MothershipHall.new();  viewport.add_child(h);  h.build("Psion", GameData.STAGES.desert.wild)

const CAM := Vector3(0, 7.62, 24.84) # กล้องของฉากบินออกเท่านั้น (มุมต่ำ เห็นฟ้า) · ตอนเดินใช้ StageCamera
const LOOK_Y := 1.85
const FOV := 16.0
const TURN_X := 5.0 # กล้องเลื่อนตามไปซ้ายขวาได้แค่นี้ ไม่ให้เห็นหลังผนังข้าง
const HAZE := Color(0.2, 0.21, 0.29)
const LAMP_COLOR := Color(1.0, 0.76, 0.48)
## แดดลงตรงไหนบ้าง (x, z บนพื้น): แนวเดินกลางห้อง ลานหน้าบันได ยาน โต๊ะ แท่นจำลอง
const SUNLIT: Array[Rect2] = [Rect2(-9.0, -1.4, 18.0, 2.3), Rect2(-2.9, -5.6, 5.6, 6.8), Rect2(-3.4, -13.0, 6.8, 5.4), Rect2(-7.0, 0.6, 3.0, 2.0), Rect2(3.6, 0.6, 3.4, 2.2)]
const MOOD := {
	"sun": StageCamera.SUN, "sun_energy": StageCamera.SUN_ENERGY, "lamps": 1.0,
	"fill": Color(0.8, 0.84, 1.0), "fill_energy": 0.06, "ambient": StageCamera.AMBIENT, "ambient_energy": StageCamera.AMBIENT_ENERGY,
	"hull": Color(0.96, 0.97, 1.0), "haze": HAZE, "haze_density": 0.006,
	"vista": [Color(0.12, 0.1, 0.17), Color(0.32, 0.22, 0.3), Color(0.72, 0.45, 0.36), Color(1.0, 0.82, 0.62)],
	"stone": Color(0.34, 0.35, 0.38), "far_stone": Color(0.08, 0.08, 0.1), "sand_light": Color(0.5, 0.5, 0.5), "sky_low": Color(0.85, 0.74, 0.62),
	"shadow_tint": Vector3(0.95, 0.97, 1.08), "light_tint": Vector3(1.04, 1.0, 0.95),
}
const AREA := Rect2(-9.5, -3.7, 19.0, 6.5) # พื้นที่เดิน (x, z)

## จุดที่ใช้งานได้: pos = ป้ายลอย, at = จุดวัดระยะ, stand = ที่ยืนเมื่อสั่งให้เดินไปเอง
const STATIONS := {
	"gate": {"pos": Vector3(0, 2.3, -6.0), "at": Vector2(0, -3.9), "reach": 1.0, "stand": Vector2(0, -3.3)},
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
	"Marksman": [Vector2(-4.25, 1.35), Vector2(-1, 0)], "Onyx": [Vector2(2.4, 1.3), Vector2(-0.6, 1)],
}
## สิ่งกีดขวาง: กล่อง (x, z, กว้าง, ลึก) และวงกลม (x, z, รัศมี)
const BOXES: Array[Rect2] = [Rect2(-9.8, -3.7, 2.4, 1.35), Rect2(-4.15, -3.7, 1.6, 0.55), Rect2(2.5, -3.7, 1.6, 0.7), Rect2(3.95, -3.7, 2.35, 1.35),
	Rect2(5.9, -3.7, 2.5, 1.55), Rect2(8.2, -3.7, 1.7, 2.35), Rect2(-6.45, 1.15, 1.75, 0.5)]
const ROUNDS: Array[Vector3] = [Vector3(-5.6, -2.75, 1.72), Vector3(5.7, 1.3, 0.95)]

var _crew := {}
var _orb: Node3D
var _holo: MeshInstance3D
var _foes: Array = []
var _foe := -1
var leaving := false # กำลังเล่นฉากออกเดินทาง (depart)
var departed := false
var _glow: OmniLight3D
var _near: MeshInstance3D # ชั้นหน้าสุดของภาพ ติดกล้อง
var _look := Vector3.ZERO
var _cut := 0.0 # 0 = กล้องที่ล็อกไว้, 1 = กล้องของฉากบินออก
var _checked := false


func build(job: String, foes: Array) -> void:
	_foes = foes
	_setup(MOOD, "deck", 7)
	_build_environment()
	_build_camera()
	_lock_light()
	_build_roof()
	var things := HallSet.new()
	add_child(things)
	things.build()
	_build_lander()
	for s: float in [-1.0, 0.0, 1.0]: # วิวนอกยาน
		_vista(Vector3(s * 320 * 0.155 * 0.72, -5.8, -70), s != 0.0, 0.72)
	_build_points()
	_build_front_row()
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
	var unit := PlanetBoard.SCALE
	var to := Vector3(clampf(hero.position.x, -TURN_X, TURN_X), StageCamera.LOOK.y * unit, hero.position.z + StageCamera.LOOK.z * unit)
	if not leaving:
		_look = _look.lerp(to, k)
	StageCamera.place(camera, _look)
	if OS.is_debug_build() and not _checked:
		_checked = StageCamera.check(camera, _look)
	_glow.position = hero.position + Vector3(0.25, 1.5, 1.5) * unit
	var away := camera.position.distance_to(hero.position)
	var far := away + StageCamera.SHARP * unit
	if leaving: # ฉากบินออก: ลดกล้องลงให้เห็นฟ้านอกประตู ตามยานไปจนลับ
		_cut = minf(_cut + get_process_delta_time() / 2.2, 1.0)
		var c := smoothstep(0.0, 1.0, _cut)
		var low := CAM + Vector3(0, -0.8, -4.1) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.06 * _power
		camera.position = camera.position.lerp(low, c)
		camera.rotation.x = lerpf(camera.rotation.x, -atan2(CAM.y - LOOK_Y, CAM.z), c)
		camera.fov = lerpf(camera.fov, FOV, c)
		_near.visible = false
		away = camera.position.distance_to(hero.position)
		far = lerpf(far, camera.position.z - LANDER.z + 3.0, c) # ยานต้องคม
	env.fog_depth_begin = away + 2.5 * unit
	env.fog_depth_end = away + (30.0 + 200.0 * _cut) * unit
	var a := camera.attributes as CameraAttributesPractical
	a.dof_blur_near_distance = away - StageCamera.SHARP * unit
	a.dof_blur_far_distance = far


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


# ================================================================ กล้องและแสง (ค่าที่ล็อกไว้ของทุกด่าน: StageCamera)
func _build_camera() -> void:
	camera = Camera3D.new()
	camera.near = 4.0
	camera.far = 200.0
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
	for c in get_children():
		if c is DirectionalLight3D:
			if (c as DirectionalLight3D).shadow_enabled:
				c.basis = Basis.looking_at(StageCamera.SUN_DIR)
				c.light_color = StageCamera.SUN
				c.light_energy = StageCamera.SUN_ENERGY
				c.light_angular_distance = 1.4
			else:
				c.light_energy = 0.06
	env.ambient_light_color = StageCamera.AMBIENT
	env.ambient_light_energy = StageCamera.AMBIENT_ENERGY
	env.adjustment_contrast = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = HAZE
	env.fog_sky_affect = 0.0
	env.fog_density = 0.55
	_glow = OmniLight3D.new() # ไฟนวลตามผู้เล่น ให้หาตัวเจอแม้ยืนในเงา
	_glow.light_color = Color(1.0, 0.86, 0.7)
	_glow.light_specular = 0.0
	_glow.light_energy = 0.4
	_glow.omni_range = 3.0 * PlanetBoard.SCALE
	add_child(_glow)


## หลังคาที่มองไม่เห็น มีแต่เงา: เว้นช่องให้แดดลงตรง SUNLIT บนพื้น (ที่อื่นอยู่ในเงา ใช้ไฟของแต่ละจุด)
func _build_roof() -> void:
	var y := 7.0
	var shift := Vector2(StageCamera.SUN_DIR.x, StageCamera.SUN_DIR.z) / -StageCamera.SUN_DIR.y * y # พื้นตรงที่แดดผ่านจุดบนหลังคาตก
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := 0.25
	for j in 120:
		var from := -1
		for i in 161:
			var at := Vector2(-20.0 + i * cell, -20.0 + j * cell) # จุดบนพื้น
			var shut := i < 160 and not _sunlit(at + Vector2.ONE * cell * 0.5)
			if shut and from < 0:
				from = i
			elif not shut and from >= 0:
				var p := Vector2(-20.0 + from * cell, at.y) - shift
				var q := Vector2(at.x, at.y + cell) - shift
				for v: Vector2 in [p, Vector2(q.x, p.y), q, p, q, Vector2(p.x, q.y)]:
					st.add_vertex(Vector3(v.x, y, v.y))
				from = -1
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(mi)


func _sunlit(p: Vector2) -> bool:
	for r in SUNLIT:
		if r.has_point(p):
			return fposmod(p.x + p.y * 0.35, 1.9) > 0.3 # คานช่องแสง
	return false


# ================================================================ ของที่ขยับและไฟของแต่ละจุด (ชิ้นส่วนนิ่งอยู่ใน hall_set.gd)
func _build_points() -> void:
	var c := Vector3(-5.6, 0.0, -2.75)
	_orb = _make_orb(c + Vector3(0, 1.85, 0))
	_light(c + Vector3(0, 1.5, 1.0), COLD, 2.0, 3.6)
	_beam(c + Vector3(0, 0.3, -0.1), 5.6, 0.75, 1.7, COLD, 0.16)
	_picture("steel_suits", Vector3(-8.6, 0.04, -2.73))
	_light(Vector3(-8.6, 1.5, -2.0), Color(1.0, 0.8, 0.55), 1.3, 2.4)
	_picture("steel_screen", Vector3(-3.35, 0.9, -3.53))
	_light(Vector3(-3.35, 1.1, -2.9), COLD, 0.9, 1.7)
	_light(Vector3(3.3, 1.2, -2.5), COLD, 1.6, 2.6)
	for q: Array in [[Vector3(5.15, 1.1, -2.1), 1.7, 3.2], [Vector3(7.8, 0.8, -2.0), 1.2, 2.2]]:
		var l := _light(q[0], HOT, q[1], q[2])
		l.set_meta("e", l.light_energy)
		_flames.append(l)
	_light(Vector3(9.0, 1.3, -0.9), WARM, 1.1, 2.4)
	_light(Vector3(-5.6, 1.6, 1.8), WARM, 1.2, 2.4)
	_light(Vector3(5.7, 0.9, 1.7), COLD, 1.7, 2.6)
	for s: float in [-1.0, 1.0]:
		_light(Vector3(s * 4.35, 1.95, -4.3), LAMP_COLOR, 1.5, 3.0) # โคมข้างบันได
		_light(Vector3(s * 8.3, 1.7, WALL_Z + 1.3), LAMP_COLOR, 1.0, 2.8)
		_light(Vector3(s * 7.4, 3.5, WALL_Z + 1.0), LAMP_COLOR, 0.8, 2.6)
		_banner_on_wall(Vector3(s * 7.2, 5.1, WALL_Z + 0.5))
		_light(Vector3(s * 4.6, 2.2, -10.0), LAMP_COLOR, 1.6, 4.0)
	_holo = MeshInstance3D.new()
	var m := ShaderMaterial.new()
	m.shader = _shader(HOLO_SHADER)
	_holo.material_override = m
	_holo.position = Vector3(5.7, 0.2, 1.3)
	_no_shadow(_holo)
	add_child(_holo)


## ภาพพิกเซลแปะหน้าของที่เป็นกล่อง 3D
func _picture(n: String, pos: Vector3) -> void:
	_no_shadow(_ship_prop(n, pos, 1.0, 1.0))


## ท่อกับสายไฟมืดเบลอที่มุมล่างของจอ (ชั้นหน้าสุด) ติดกับกล้อง: วาดขอบฟุ้งในเชดเดอร์ เพราะเบลอใกล้ของกล้องกินขอบไม่พอ
func _build_front_row() -> void:
	_near = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	var m := ShaderMaterial.new()
	m.shader = _shader(FRONT_SHADER)
	m.render_priority = 100
	q.material = m
	_near.mesh = q
	_near.position.z = -5.0
	_near.extra_cull_margin = 100.0
	_no_shadow(_near)
	camera.add_child(_near)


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

const FRONT_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
float pipe(vec2 p, vec2 a, vec2 b, float r) { // ท่อจาก a ถึง b ขอบฟุ้ง
	vec2 d = b - a;
	float l = length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
	return 1.0 - smoothstep(r * 0.55, r * 1.45, l);
}
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	vec2 p = (SCREEN_UV * 2.0 - 1.0) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, -1.0); // y ขึ้น
	vec2 c = vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float a = pipe(p, vec2(-c.x - 0.1, -0.74), vec2(-c.x + 0.5, -1.12), 0.09);
	a = max(a, pipe(p, vec2(-c.x + 0.02, -0.35), vec2(-c.x + 0.06, -1.1), 0.05));
	a = max(a, pipe(p, vec2(c.x + 0.1, -0.7), vec2(c.x - 0.55, -1.14), 0.1));
	a = max(a, pipe(p, vec2(c.x + 0.1, -0.5), vec2(c.x - 0.18, -1.1), 0.045));
	ALBEDO = vec3(0.012, 0.011, 0.018);
	ALPHA = a * 0.93;
}
"""
