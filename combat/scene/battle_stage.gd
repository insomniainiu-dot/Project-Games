class_name BattleStage
extends TextureRect
## ฉากต่อสู้ 3D (HD-2D): ฉากหลังตามที่ที่ยืนอยู่ + ฮีโร่ขวา มอนสเตอร์ซ้าย + ท่าและเอฟเฟกต์ตามคำสั่งที่เลือก
## ไม่ยุ่งกับกติกาต่อสู้ CCBattleUI เป็นคนสั่งตามเหตุการณ์ใน state.log
##   var st := BattleStage.new();  add_child(st);  st.build("desert:dunes", "Psion", "Goblin", "rod")
##   st.preview("skill", "fireball")                    # ชี้ปุ่ม: ฮีโร่เงื้อท่าของคำสั่งนั้น
##   await st.strike(0, "fireball", "hit", true)        # ลงมือ (คืนตอนโดน) แล้ว  await st.recover()

const HERO := 0
const MONSTER := 1
const FOV := 16.0 # เลนส์แคบ กล้องไกล = ภาพแบนแบบ 2.5D
const CAM := Vector3(0, 5.46, 19.5)
const LOOK := Vector3(0, 0.62, 0)

## ลักษณะของแต่ละท่า:  how = melee (พุ่งเข้าไปตี) / shot (ยิงกระสุน) / orb (ลูกพลังพุ่งใส่) / above (ลงจากฟ้า) / hole / drone
## pose = ท่าของฮีโร่ถ้าเป็นสกิลประจำอาชีพ (ไม่ใช่ = ใช้ท่าตามแบบของ how) · heavy = แรงสั่นกล้อง
const LOOKS := {
	"attack": {"how": "melee", "colors": BattleFx.STEEL, "heavy": 0.6},
	"spell": {"how": "orb", "colors": BattleFx.PSI, "heavy": 0.5},
	"heavy_blow": {"how": "melee", "colors": BattleFx.EMBER, "heavy": 1.3},
	"fireball": {"how": "above", "colors": BattleFx.MIND, "heavy": 1.0},
	"twin_stab": {"how": "melee", "colors": BattleFx.STEEL, "heavy": 0.5, "twice": true},
	"charged_shot": {"how": "shot", "colors": BattleFx.EMBER, "heavy": 1.2, "charge": true},
	"overload_shot": {"how": "shot", "colors": BattleFx.PSI, "heavy": 1.1, "charge": true},
	"orbit_blade": {"how": "melee", "colors": BattleFx.PSI, "heavy": 0.9},
	"deploy_drone": {"how": "drone", "colors": BattleFx.PSI, "heavy": 0.0},
	"blood_siphon": {"how": "melee", "colors": BattleFx.BLOOD, "heavy": 0.7},
	"singularity": {"how": "hole", "colors": BattleFx.MIND, "heavy": 1.5},
	"ricochet": {"how": "shot", "colors": BattleFx.GOLD, "heavy": 0.5, "twice": true},
}
const ITEM_COLORS := {"heal": BattleFx.HEAL, "buff": BattleFx.GOLD, "damage": BattleFx.EMBER, "poison": BattleFx.TOXIC, "escape": BattleFx.DUST}

var fx: BattleFx
var units: Array[BattleActor] = []
var camera: Camera3D
var _view := SubViewport.new()
var _job := ""
var _weapon := "melee"
var _aura: OmniLight3D
var _drones := [null, null]
var _stars := [null, null]
var _charge: Node3D
var _shake := 0.0
var _cam := CAM
var _look := LOOK
var _cam_tw: Tween


## ฉากหลังตามด่านและช่องที่ยืน (in_town = ช่องเมืองที่บอสคุม)
static func place_for(stage: String, tile: Vector2i, in_town := false) -> String:
	if stage == "ship":
		return "ship:garden" if tile.x <= 3 else ("ship:engine" if tile.x >= 15 else "ship:bridge")
	return "desert:fort" if in_town else "desert:dunes"


func build(place: String, job: String, monster_id: String, weapon := "melee") -> void:
	_job = job
	_weapon = weapon
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.own_world_3d = true
	_view.msaa_3d = get_viewport().msaa_3d
	_view.screen_space_aa = get_viewport().screen_space_aa
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_fit()
	get_window().size_changed.connect(_fit)
	texture = _view.get_texture()
	get_tree().root.disable_3d = true # ไม่ต้องวาดกระดานที่ถูกบังอยู่

	var part := place.split(":")
	var world: DesertKit
	match part[0]:
		"ship":
			world = BattleShip.new()
		"planet":
			world = BattlePlanet.new()
		_:
			world = BattleDesert.new()
	_view.add_child(world)
	world.build(part[1])
	fx = BattleFx.new()
	_view.add_child(fx)
	var rim: Color = world.mood.sun
	for i in 2:
		var a := BattleActor.hero(job, rim) if i == HERO else BattleActor.monster(monster_id, rim)
		a.home = Vector3(1.95, 0.02, 0.0) if i == HERO else Vector3(-1.95, 0.02, 0.0)
		a.position = a.home
		_view.add_child(a)
		a.play("stance")
		units.append(a)
		_foot(a)
	_aura = OmniLight3D.new() # แสงตามสีของคำสั่งที่ชี้อยู่
	_aura.omni_range = 2.8
	_aura.light_energy = 0.0
	_aura.light_volumetric_fog_energy = 0.0
	_aura.position = units[HERO].home + Vector3(-0.3, 0.8, 0.8)
	_view.add_child(_aura)
	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 9.0 # ตัดฝุ่นที่ลอยมาติดหน้ากล้อง
	camera.far = 400.0
	var at := CameraAttributesPractical.new()
	at.dof_blur_far_enabled = true
	at.dof_blur_far_transition = 12.0
	at.dof_blur_near_enabled = true
	at.dof_blur_near_transition = 2.6
	at.dof_blur_amount = 0.15
	camera.attributes = at
	_view.add_child(camera)
	camera.current = true
	_aim()
	var near_props := ["res://art/ship/generator.png", "res://art/ship/cargo.png"] if part[0] == "ship" else ["res://art/desert/boulder.png", "res://art/desert/tree.png"]
	if part[0] == "planet":
		near_props = BattlePlanet.near_props(part[1])
	var near_by := 12.4 if part[0] == "ship" else 10.0 # ทะเลทราย: ต้องอยู่หน้าเนินทรายที่ขอบล่างจอ
	world.foreground(camera, Vector2(_view.size), [[near_props[0], 0.03, 1.07, near_by, 0.66], [near_props[1], 0.97, 1.05, near_by, 0.66]])


func _exit_tree() -> void:
	get_tree().root.disable_3d = false


func _fit() -> void:
	_view.size = get_window().size.max(Vector2i(64, 64))


func _foot(a: BattleActor) -> void:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(maxf(0.62, a.height * 0.52), 0.36)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(ShipKit.FOOT_SHADER)
	mi.material_override = m
	mi.position = Vector3(0, 0.012, 0.03)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(mi)


func _process(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 3.2)
	_aim()
	for i in 2:
		var now := Time.get_ticks_msec() * 0.001
		if is_instance_valid(_drones[i]):
			_drones[i].position = _drone_spot(i) + Vector3(0, roundf(sin(now * 3.0) * 2.0) * ShipKit.PX, 0)
		if is_instance_valid(_stars[i]):
			_stars[i].position = units[i].head()


# ================================================================ กล้อง
func _aim() -> void:
	var s := _shake * _shake * 0.07
	var off := Vector3(randf_range(-s, s), randf_range(-s, s), 0)
	camera.look_at_from_position(_cam + off, _look + off, Vector3.UP)
	var far := (_cam - _look).length() # โฟกัสที่ตัวละครเสมอ ไม่ว่าซูมเท่าไร
	var at := camera.attributes as CameraAttributesPractical
	at.dof_blur_far_distance = far + 2.4
	at.dof_blur_near_distance = far - 3.2


## เข้าใกล้จุด x (zoom < 1 = ใกล้ขึ้น)
func focus(x: float, zoom: float, time: float) -> void:
	if _cam_tw != null:
		_cam_tw.kill()
	_cam_tw = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var look := LOOK + Vector3(x, 0, 0)
	_cam_tw.tween_property(self, "_look", look, time)
	_cam_tw.tween_property(self, "_cam", LOOK + (CAM - LOOK) * zoom + Vector3(x * 0.85, 0, 0), time)


## จุดในฉาก → ตำแหน่งบนจอ (หน่วยของ UI)
func on_screen(p: Vector3) -> Vector2:
	return camera.unproject_position(p) / Vector2(_view.size) * size


# ================================================================ เลือกคำสั่ง
func _look_of(skill: String) -> Dictionary:
	var l: Dictionary = LOOKS.get(skill, LOOKS.attack).duplicate()
	if skill == "attack": # โจมตีธรรมดาตามอาวุธที่ถือ
		match _weapon:
			"bow":
				l.how = "shot"
				l.colors = BattleFx.EMBER
			"rod":
				l.how = "orb"
				l.colors = BattleFx.PSI
			"heavy":
				l.heavy = 0.9
	return l


func _pose_of(skill: String) -> String:
	if CCBalance.JOB_SKILL.get(_job, "") == skill:
		return "skill"
	match _look_of(skill).how:
		"melee":
			return "attack"
		"shot":
			return "attack" if _job in ["Marksman", "Onyx"] else "cast"
		"orb":
			return "attack" if skill == "attack" and _job == "Psion" else "cast"
	return "cast"


func _monster_pose(skill: String, l: Dictionary) -> String:
	return "skill" if skill == "heavy_blow" else ("attack" if l.how == "melee" else "cast")


## ชี้ปุ่ม: ฮีโร่เงื้อท่าของคำสั่งนั้นพร้อมแสงสีของท่า  kind = skill / guard / block / dodge / counter / item / flee / "" (เลิกชี้)
func preview(kind: String, id := "") -> void:
	var h := units[HERO]
	var color := Color.BLACK
	match kind:
		"skill":
			h.hold(_pose_of(id), 5)
			color = _look_of(id).colors[1]
		"guard", "block":
			h.hold("guard", 4)
			color = BattleFx.PSI[1]
		"dodge":
			h.hold("dodge", 1)
			color = BattleFx.STEEL[1]
		"counter":
			h.hold("attack", 4)
			color = BattleFx.EMBER[1]
		"item":
			h.hold("item", 6)
			color = ITEM_COLORS[_item_kind(id)][1]
		"flee":
			h.hold("run", 2)
			color = BattleFx.DUST[0]
		_:
			h.play("stance")
	if color != Color.BLACK:
		_aura.light_color = color
	create_tween().tween_property(_aura, "light_energy", 0.0 if color == Color.BLACK else 1.8, 0.15)


## ระหว่างเปิดช่องเช็ค: คนลงมือเงื้อท่า กล้องขยับไปหา
func wind_up(who: int, skill: String) -> void:
	preview_off()
	var a := units[who]
	if skill == "flee":
		a.hold("run", 2)
		return
	var l: Dictionary = _look_of(skill) if who == HERO else LOOKS.get(skill, LOOKS.attack)
	a.hold(_pose_of(skill) if who == HERO else _monster_pose(skill, l), 5)
	focus(a.home.x * 0.35, 0.76, 0.45)
	_drop_charge()
	if l.how != "melee" or l.get("charge", false):
		_charge = fx.keep("orb", a.muzzle(true), 16, l.colors)
	fx.light(a.chest(), l.colors[1], 2.2, 0.9)


func preview_off() -> void:
	create_tween().tween_property(_aura, "light_energy", 0.0, 0.1)


## ฝ่ายรับเตรียมตัว (block / dodge / counter)
func brace(who: int, defense: String) -> void:
	var a := units[who]
	match defense:
		"block":
			a.play("guard")
			fx.burst("shield", a.chest(), _shield_px(a), 0.7, BattleFx.PSI, a.ahead, 1.2)
		"dodge":
			a.hold("dodge", 1)
		"counter":
			a.hold("attack", 4)


func _drop_charge() -> void:
	if is_instance_valid(_charge):
		_charge.queue_free()
	_charge = null


# ================================================================ ลงมือ
## เล่นท่าจนถึงจังหวะโดน  outcome = "hit" / "miss" / "dodge" / "block"  (จบแล้วเรียก recover)
func strike(who: int, skill: String, outcome: String, perfect := false) -> void:
	var a := units[who]
	var b := units[1 - who]
	var l := _look_of(skill) if who == HERO else (LOOKS.get(skill, LOOKS.attack) as Dictionary)
	var pose := _pose_of(skill) if who == HERO else _monster_pose(skill, l)
	var goal := b.chest()
	if outcome == "miss":
		goal += Vector3(a.ahead * 0.9, 0.5, 0)
	if l.how != "melee" and not l.get("charge", false):
		_drop_charge()
	focus(-a.ahead * -0.35, 0.8, 0.25)
	match l.how:
		"melee":
			await a.dash_to(b.home.x - a.ahead * a.gap(b, pose))
			a.play(pose, 4 if pose == "attack" else 3)
			if outcome == "dodge":
				b.sidestep()
			if l.get("twice", false) and a.is_hero and pose == "skill":
				await a.until(4)
				_slash(b, a.ahead, l, 48)
			await a.until(8 if pose != "skill" or l.get("twice", false) or not a.is_hero else 7)
			_slash(b, a.ahead, l, 72 if l.heavy > 0.8 else 62)
		"shot":
			a.play(pose, 5)
			await a.until(8)
			_drop_charge()
			if outcome == "dodge":
				b.sidestep()
			fx.tracer(a.muzzle(), goal, 3.5 if l.get("charge", false) else 1.6, 0.26, l.colors)
			fx.burst("spark", a.muzzle(), 26, 0.2, l.colors)
			fx.light(a.muzzle(), l.colors[1], 5.0, 0.25)
			if l.get("twice", false):
				var wall := Vector3(goal.x + a.ahead * 0.9, 2.1, goal.z)
				fx.tracer(goal, wall, 1.4, 0.3, l.colors)
				fx.tracer(wall, goal, 1.4, 0.4, l.colors)
			await _wait(0.07)
		"orb":
			a.play(pose, 5)
			await a.until(8)
			if outcome == "dodge":
				_later(0.12, b.sidestep)
			await fx.fly("orb", a.muzzle(), goal, 20, 0.3, l.colors)
		"above":
			a.play(pose, 5)
			fx.burst("ring", b.position + Vector3(0, 0.1, 0.4), 70, 0.6, l.colors)
			await a.until(8)
			if outcome == "dodge":
				b.sidestep()
			fx.burst("bolt", Vector3(goal.x, 1.6, goal.z), 112, 0.42, l.colors, 1.0, 2.2)
			fx.light(goal, l.colors[1], 7.0, 0.5)
			await _wait(0.1)
		"hole":
			a.play(pose, 5)
			await a.until(8)
			fx.burst("hole", goal, 84, 1.15, l.colors, 1.0, 1.9)
			fx.light(goal, l.colors[1], 4.0, 1.2)
			if outcome == "dodge":
				b.sidestep()
			await _wait(0.85)
		"drone":
			a.play("skill" if _pose_of(skill) == "skill" else "item", 4)
			await a.until(8)
			return
	if outcome == "miss" or outcome == "dodge":
		if outcome == "miss" and l.how != "melee":
			fx.burst("smoke", goal, 30, 0.5, BattleFx.DUST)
		return
	_impact(b, l, outcome == "block", perfect)


func _slash(b: BattleActor, dir: float, l: Dictionary, px: int) -> void:
	fx.burst("slash", b.chest() + Vector3(-dir * 0.2, 0.05, 0.1), px, 0.3, l.colors, dir)


## จังหวะโดน: ประกาย แสงวาบ กล้องสั่น เป้าสะดุ้ง
func _impact(b: BattleActor, l: Dictionary, blocked: bool, perfect: bool) -> void:
	var big: float = l.heavy * (1.25 if perfect else 1.0)
	fx.burst("spark", b.chest(), 34 + int(big * 10) * 2, 0.34, l.colors)
	fx.light(b.chest(), l.colors[1], 3.5 + big * 3.0, 0.35)
	if l.heavy > 0.8:
		fx.burst("ring", b.position + Vector3(0, 0.08, 0.4), 90, 0.5, l.colors)
		fx.burst("blast", b.chest() + Vector3(0, 0, -0.05), 48, 0.5, l.colors)
	_shake = 0.55 + big * 0.6
	if blocked:
		fx.burst("shield", b.chest() + Vector3(0, 0, -0.08), _shield_px(b), 0.4, BattleFx.PSI, b.ahead, 1.5)
		b.flinch(0.6)
	else:
		b.play("hit")
		b.flinch(1.0 + big * 0.5)


## หมัดที่สอง (Perfect ของ Twin Shiv / Ricochet)
func again(who: int, skill: String) -> void:
	var a := units[who]
	var b := units[1 - who]
	var l := _look_of(skill) if who == HERO else (LOOKS.get(skill, LOOKS.attack) as Dictionary)
	a.play("attack", 6)
	await a.until(8)
	if l.how == "melee":
		_slash(b, a.ahead, l, 62)
	else:
		fx.tracer(a.muzzle(), b.chest(), 1.6, 0.26, l.colors)
	_impact(b, l, false, true)


## ตีสวน: ฝ่ายรับฟันกลับทันที
func counter(who: int) -> void:
	var a := units[who]
	var b := units[1 - who]
	if absf(a.position.x - b.position.x) > 2.0:
		await a.dash_to(b.position.x - a.ahead * (1.0 if a.is_hero else a.gap(b, "attack")), 0.16)
	a.play("attack", 6)
	await a.until(8)
	var l := {"colors": BattleFx.EMBER, "heavy": 0.7}
	_slash(b, a.ahead, l, 62)
	fx.burst("spark", b.chest(), 44, 0.34, l.colors)
	fx.light(b.chest(), l.colors[1], 5.0, 0.35)
	_shake = 0.9
	b.play("hit")
	b.flash(Color(1.0, 0.95, 0.9))


## ทุกคนกลับที่เดิม กล้องกลับมุมปกติ
func recover() -> void:
	_drop_charge()
	focus(0.0, 1.0, 0.4)
	for a in units:
		if a.position.distance_to(a.home) > 0.3 and a.visible and a.anim != "death":
			a.go_home()
		elif a.anim in ["guard", "run"] or a._frozen >= 0:
			a.play("stance")
	if units.any(func(a): return a.position.distance_to(a.home) > 0.3):
		await _wait(0.3)
	for a in units:
		if a.anim == "run":
			a.play("stance")


# ================================================================ เหตุการณ์อื่น
func guard(who: int) -> void:
	var a := units[who]
	a.play("guard")
	fx.burst("shield", a.chest(), _shield_px(a), 0.9, BattleFx.PSI, a.ahead, 1.3)
	fx.light(a.chest(), BattleFx.PSI[1], 3.0, 0.7)


## โล่ใหญ่พอคลุมตัว
func _shield_px(a: BattleActor) -> int:
	return clampi(int(a.height / ShipKit.PX * 1.25), 50, 110)


func _item_kind(item: String) -> String:
	var d: Dictionary = GameData.ITEMS[item]
	for k: String in ["damage", "poison", "escape", "heal"]:
		if d.has(k):
			return k
	return "buff"


## ใช้ไอเทม: ชูของ / ขว้าง (คืนตอนของออกฤทธิ์)
func use_item(who: int, item: String) -> void:
	var a := units[who]
	var b := units[1 - who]
	var kind := _item_kind(item)
	var c: Array = ITEM_COLORS[kind]
	preview_off()
	a.play("item", 3)
	await a.until(6)
	match kind:
		"damage":
			await fx.fly("orb", a.head(), b.chest(), 12, 0.42, c, 0.9)
			fx.burst("blast", b.chest(), 84, 0.6, c, 1.0, 2.0)
			fx.burst("ring", b.position + Vector3(0, 0.08, 0.4), 100, 0.5, c)
			fx.light(b.chest(), c[1], 9.0, 0.5)
			_shake = 1.4
			b.play("hit")
			b.flinch(1.6)
		"poison":
			await fx.fly("orb", a.head(), b.chest(), 10, 0.3, c, 0.2)
			fx.burst("smoke", b.chest(), 44, 0.7, c)
			b.play("hit")
			b.flash(c[1])
		"escape":
			fx.burst("smoke", a.chest(), 96, 1.0, c)
			await _wait(0.25)
			a.visible = false
			await _wait(0.5)
		_:
			sparkle(who, c)
			await _wait(0.25)


## ประกายลอยขึ้นรอบตัว (ฮีล / บัฟ / ได้ Focus / ขโมยทอง)
func sparkle(who: int, colors: Array) -> void:
	var a := units[who]
	fx.burst("motes", a.chest() + Vector3(0, 0.1, 0.1), 60, 0.95, colors)
	fx.light(a.chest(), colors[1], 3.0, 0.8)
	a.flash(colors[1], 0.4)


## ไฟไหม้ / พิษ ประจำตา
func burn(who: int, colors: Array) -> void:
	var a := units[who]
	fx.burst("flame", a.position + Vector3(0, 0.62, 0.32), 48, 0.75, colors, 1.0, 2.0)
	fx.light(a.chest(), colors[1], 4.0, 0.6)
	await _wait(0.2)
	a.play("hit")
	a.flash(colors[1])


func _drone_spot(who: int) -> Vector3:
	var a := units[who]
	return a.home + Vector3(-a.ahead * 0.62, a.height + 0.42, 0.1)


func set_drone(who: int, on: bool) -> void:
	if on == is_instance_valid(_drones[who]):
		return
	if on:
		_drones[who] = fx.drone(units[who].chest())
		fx.burst("spark", _drone_spot(who), 30, 0.35, BattleFx.PSI)
		fx.light(_drone_spot(who), BattleFx.PSI[1], 3.0, 0.5)
	else:
		fx.burst("smoke", _drones[who].position, 26, 0.5, BattleFx.DUST)
		_drones[who].queue_free()
		_drones[who] = null


func drone_shot(who: int) -> void:
	set_drone(who, true)
	var b := units[1 - who]
	var from := _drone_spot(who) + Vector3(0, -0.1, 0.1)
	fx.tracer(from, b.chest(), 1.4, 0.24, BattleFx.PSI)
	fx.light(from, BattleFx.PSI[1], 3.0, 0.2)
	await _wait(0.1)
	fx.burst("spark", b.chest(), 36, 0.3, BattleFx.PSI)
	b.play("hit")
	b.flinch(0.6)
	_shake = 0.5


func set_stunned(who: int, on: bool) -> void:
	if on and not is_instance_valid(_stars[who]):
		_stars[who] = fx.keep("stars", units[who].head(), 34, BattleFx.GOLD)
	elif not on and is_instance_valid(_stars[who]):
		_stars[who].queue_free()
		_stars[who] = null


## วิ่งหนี: พ้น = ออกนอกจอ / ไม่พ้น = สะดุดกลับมา
func flee(who: int, escaped: bool) -> void:
	var a := units[who]
	preview_off()
	var out := -a.ahead
	a.ahead *= -1.0
	a.play("run")
	a._mat.set_shader_parameter("mirror", 1.0)
	fx.burst("smoke", a.position + Vector3(0, 0.25, 0.3), 30, 0.5, BattleFx.DUST)
	await create_tween().tween_property(a, "position:x", a.home.x + out * (4.4 if escaped else 0.9), 0.7 if escaped else 0.3).finished
	a.ahead *= -1.0
	a._mat.set_shader_parameter("mirror", 0.0)
	if not escaped:
		a.play("hit")
		await a.go_home(0.25)


func fall(who: int) -> void:
	set_stunned(who, false)
	set_drone(who, false)
	focus(units[who].home.x * 0.5, 0.82, 0.5)
	await units[who].fall()


func cheer(who: int) -> void:
	set_drone(who, false)
	units[who].weak = false
	units[who].position = units[who].home
	units[who].play("win")
	focus(units[who].home.x * 0.6, 0.74, 0.8)
	fx.burst("motes", units[who].chest(), 66, 1.4, BattleFx.GOLD)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _later(t: float, what: Callable) -> void:
	await _wait(t)
	what.call()
