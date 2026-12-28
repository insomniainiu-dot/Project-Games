class_name ShipStage
extends TextureRect
## ฉากสู้ยาน (2.5D): ท้องฟ้าอวกาศของเขตนั้น ยานเราขวา ศัตรูซ้าย + ท่ายิงและเอฟเฟกต์
## ไม่ยุ่งกับกติกา ShipBattleUI เป็นคนสั่งตาม state.log
##   st.build(1, "ship1", "skiff");  st.wind_up(0, "beam");  await st.strike(0, "beam", "hull", "hit");  await st.recover()

const HERO := 0
const FOE := 1
const PX := ShipKit.PX
const FOV := 16.0
const CAM := Vector3(0, 0.9, 20.0)
const LOOK := Vector3(0, -0.12, 0)

## จุดบนภาพ (พิกเซลจากกลางภาพ x ขวา y ขึ้น): guns = ปากกระบอก · engine = ไอพ่น · shield = เตาโล่ · hull = กลางลำ
const SPOTS := {
	"ship1": {"guns": Vector2(-50, -6), "engine": Vector2(50, -6), "hull": Vector2(0, 0)},
	"ship2": {"guns": Vector2(-46, -12), "engine": Vector2(50, -6), "hull": Vector2(0, 0)},
	"ship3": {"guns": Vector2(-58, -10), "engine": Vector2(56, -8), "hull": Vector2(0, 0)},
	"skiff": {"guns": Vector2(12, -13), "engine": Vector2(-42, 4), "shield": Vector2(0, 14), "hull": Vector2(0, 2)},
	"needle": {"guns": Vector2(40, -4), "engine": Vector2(-56, -3), "shield": Vector2(-7, 8), "hull": Vector2(8, -4)},
	"cutter": {"guns": Vector2(34, -12), "engine": Vector2(-62, 4), "shield": Vector2(-22, 10), "hull": Vector2(-4, -4)},
	"leech": {"guns": Vector2(46, -3), "engine": Vector2(-56, 7), "hull": Vector2(-2, 2)},
	"barge": {"guns": Vector2(58, 7), "engine": Vector2(-74, 2), "shield": Vector2(-22, -10), "hull": Vector2(14, -12)},
	"regent": {"guns": Vector2(96, 0), "engine": Vector2(-104, -10), "shield": Vector2(-54, 56), "hull": Vector2(-14, -8)},
}
const SHOTS := {"cannon": BattleFx.EMBER, "beam": BattleFx.PSI, "missile": BattleFx.EMBER, "main_gun": BattleFx.BLOOD}

var fx: BattleFx
var camera: Camera3D
var units: Array[Node3D] = []
var arts := ["", ""]
var weak := [false, false]
var _cards: Array[MeshInstance3D] = []
var _jets: Array[GPUParticles3D] = []
var _homes := [Vector3(2.45, 0, 0), Vector3(-2.45, 0, 0)]
var _was := [Vector3.ZERO, Vector3.ZERO]
var _roll := [0.0, 0.0]
var _spin := [0.0, 0.0] # หมุนควงตอนหลบ
var _view := SubViewport.new()
var _shake := 0.0
var _glow: Node3D
var _smoke := {}
var _t := 0.0
var _calm := [true, true] # ลอยขึ้นลงอยู่กับที่


func build(zone: int, hero_art: String, foe_art: String) -> void:
	arts = [hero_art, foe_art]
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.own_world_3d = true
	_view.msaa_3d = get_viewport().msaa_3d
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_fit()
	get_window().size_changed.connect(_fit)
	texture = _view.get_texture()
	get_tree().root.disable_3d = true
	var sky: Dictionary = SpaceKit.ZONE_SKY[zone]
	SpaceKit.environment(_view, Color(sky.sun), Color(sky.deep))
	_backdrop(sky)
	fx = BattleFx.new()
	_view.add_child(fx)
	if foe_art == "regent":
		_homes = [Vector3(3.1, -0.45, 0), Vector3(-1.75, 0.1, 0)]
	elif foe_art == "barge":
		_homes = [Vector3(2.8, -0.2, 0), Vector3(-2.3, 0, 0)]
	for i in 2:
		var u := Node3D.new()
		u.position = _homes[i] + Vector3(7.0 if i == HERO else -7.0, 0, 0) # บินเข้าฉาก
		_view.add_child(u)
		var c := SpaceKit.card(arts[i], 5)
		u.add_child(c)
		units.append(u)
		_cards.append(c)
		_was[i] = u.position
		if arts[i] == "leech":
			_jets.append(null)
			continue
		var hot: Color = [Color(1.0, 0.58, 0.22), Color(0.4, 0.75, 1.0) if foe_art == "needle" else Color(1.0, 0.36, 0.2)][i]
		var j := SpaceKit.jet(hot, Vector3(1 if i == HERO else -1, 0, 0), 34, 0.4, 2.6, 2.2)
		j.position = _off(i, "engine") + Vector3(0, 0, -0.1)
		j.local_coords = true
		u.add_child(j)
		_jets.append(j)
	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 6.0
	camera.far = 200.0
	_view.add_child(camera)
	camera.current = true
	_aim()
	SpaceKit.post_fx(_view, 0.8)


func _backdrop(sky: Dictionary) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(64, 36)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = DesertKit._shader(SpaceKit.SKY_SHADER)
	for k: String in ["deep", "low", "cloud", "glow"]:
		m.set_shader_parameter(k, Color(sky[k]))
	mi.material_override = m
	mi.position = Vector3(0, 0, -60)
	_view.add_child(mi)
	var p := SpaceKit.planet(sky.planet, 13.0)
	p.position = Vector3(5.5, -8.6, -14)
	_view.add_child(p)
	for i in 5: # หินลอยไกล ๆ
		var r := SpaceKit.card("rock%d" % (i % 4 + 1), 8, Color(0.55, 0.55, 0.66))
		r.position = Vector3(-9 + i * 4.6, 2.4 + sin(i * 2.3) * 1.6, -9 - i * 1.5)
		_view.add_child(r)
		var tw := r.create_tween().set_loops()
		tw.tween_method(func(v: float) -> void: SpaceKit.set_frame(r, int(v) % 8), 0.0, 8.0, 7.0 + i)
	var dust := SpaceKit.jet(Color(0.75, 0.8, 0.95), Vector3(-1, 0.02, 0), 26, 2.4, 9.0, 1.3) # ฝุ่นวิ่งสวน = กำลังบิน
	var pm := dust.process_material as ParticleProcessMaterial
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1, 4.5, 2)
	pm.spread = 0.0
	dust.position = Vector3(9, 0, -2)
	dust.preprocess = 2.4
	_view.add_child(dust)


func _exit_tree() -> void:
	get_tree().root.disable_3d = false


func _fit() -> void:
	_view.size = get_window().size.max(Vector2i(64, 64))


func _aim() -> void:
	var s := _shake * _shake * 0.12
	camera.position = CAM + Vector3(sin(_t * 0.5) * 0.12 + randf_range(-s, s), cos(_t * 0.37) * 0.06 + randf_range(-s, s), 0)
	camera.look_at(LOOK)


func _process(delta: float) -> void:
	if camera == null:
		return
	_t += delta
	_shake = maxf(0.0, _shake - delta * 3.0)
	_aim()
	for i in 2:
		var u := units[i]
		if _calm[i]:
			var bob := Vector3(sin(_t * 0.7 + i * 2.0) * 0.05, sin(_t * 1.25 + i * 1.7) * 0.075, 0)
			u.position = u.position.lerp(_homes[i] + bob, 1.0 - exp(-delta * 5.0))
		var v: Vector3 = (u.position - _was[i]) / maxf(delta, 0.001)
		_was[i] = u.position
		var lean := clampf(v.y * 0.9, -2.0, 2.0) + sin(_t * 0.8 + i * 3.0) * 0.62
		_roll[i] = lerpf(_roll[i], lean, 1.0 - exp(-delta * 9.0))
		SpaceKit.set_frame(_cards[i], clampi(roundi(2.0 + _roll[i]), 0, 4))


# ================================================================ ตำแหน่ง
func _off(who: int, part: String) -> Vector3:
	var s: Dictionary = SPOTS[arts[who]]
	var p: Vector2 = s.get(part, s.hull)
	return Vector3(p.x * PX, p.y * PX, 0.35)


func spot(who: int, part := "hull") -> Vector3:
	return units[who].position + _off(who, part)


## จุดบนหน้าจอ (สำหรับปุ่มเล็งและตัวเลขลอย)
func on_screen(p: Vector3) -> Vector2:
	return camera.unproject_position(p) / Vector2(_view.size) * size


func head(who: int) -> Vector3:
	return units[who].position + Vector3(0, 34 * PX if arts[who] != "regent" else 60 * PX, 0.3)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


# ================================================================ ท่า
func wind_up(who: int, skill: String) -> void:
	_drop_glow()
	if skill in ["beam", "main_gun", "charge"]:
		_glow = fx.keep("orb", spot(who, "guns"), 22 if skill == "beam" else 36, BattleFx.PSI if skill == "beam" else BattleFx.BLOOD)


func _drop_glow() -> void:
	if is_instance_valid(_glow):
		_glow.queue_free()
	_glow = null


func _kick(who: int, power: float) -> void: # แรงถีบ/แรงกระแทก: ดันถอยแล้วลอยกลับเอง
	units[who].position.x += (0.16 if who == HERO else -0.16) * power


func _flash(who: int) -> void:
	var m := _cards[who].material_override as ShaderMaterial
	m.set_shader_parameter("tint", Color(2.4, 2.2, 2.0))
	await _wait(0.07)
	m.set_shader_parameter("tint", _tint(who))


func _tint(who: int) -> Color:
	return Color(0.82, 0.7, 0.68) if weak[who] else Color.WHITE


func set_weak(who: int, on: bool) -> void:
	if weak[who] == on:
		return
	weak[who] = on
	(_cards[who].material_override as ShaderMaterial).set_shader_parameter("tint", _tint(who))
	_burn(who, "weak", "hull", on)


## ควันไฟค้างจากชิ้นส่วนที่พัง
func _burn(who: int, key: String, part: String, on := true) -> void:
	var id := "%d:%s" % [who, key]
	if not on:
		if _smoke.has(id):
			_smoke[id].queue_free()
			_smoke.erase(id)
		return
	if _smoke.has(id):
		return
	var j := SpaceKit.jet(Color(0.95, 0.45, 0.16), Vector3(1 if who == HERO else -1, 0.7, 0), 18, 1.0, 1.1, 2.6)
	j.local_coords = false
	j.position = _off(who, part)
	units[who].add_child(j)
	_smoke[id] = j


## ยิง (คืนตอนโดน) · outcome = "hull" / "shield" / "miss" / "evade" / "flak"
func strike(who: int, skill: String, part := "hull", outcome := "hull") -> void:
	_drop_glow()
	var to := 1 - who
	var a := spot(who, "guns")
	var b := spot(to, part)
	var side := -1.0 if who == HERO else 1.0
	if outcome in ["miss", "evade"]:
		b += Vector3(side * 3.0, 0.5 if randf() < 0.5 else -0.6, 0)
		if outcome == "evade":
			dodge(to)
	match skill:
		"cannon":
			for i in 6:
				var j := Vector3(0, randf_range(-0.12, 0.12), 0)
				fx.tracer(a + j, b + j * 1.5, 1.6, 0.16, BattleFx.EMBER)
				fx.burst("spark", a + j, 16, 0.12, BattleFx.EMBER)
				if outcome in ["hull", "shield"]:
					fx.burst("spark", b + Vector3(randf_range(-0.3, 0.3), randf_range(-0.25, 0.25), 0), 20, 0.2, BattleFx.EMBER if outcome == "hull" else BattleFx.PSI)
				_kick(who, 0.25)
				_shake = maxf(_shake, 0.35)
				if outcome == "flak":
					fx.burst("spark", a.lerp(b, randf_range(0.5, 0.75)) + j, 18, 0.18, BattleFx.GOLD)
				await _wait(0.065)
		"beam":
			fx.light(a, BattleFx.PSI[1], 5.0, 0.5)
			for i in 4:
				fx.tracer(a, b, 5.0 - i, 0.2, BattleFx.PSI)
				if outcome in ["hull", "shield"]:
					fx.burst("spark", b, 34, 0.2, BattleFx.PSI)
				_shake = maxf(_shake, 0.4)
				await _wait(0.07)
		"missile":
			for i in 4:
				_torpedo(a + Vector3(0, -0.1 * i, 0), b + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3), 0), (0.9 if i % 2 == 0 else -0.9), outcome)
				await _wait(0.1)
			await _wait(0.42)
		_: # ปืนใหญ่
			fx.light(a, Color(1.0, 0.5, 0.3), 9.0, 0.7, 7.0)
			fx.burst("blast", a, 46, 0.4, BattleFx.EMBER)
			_kick(who, 3.0)
			for i in 5:
				fx.tracer(a, b, 11.0 - i * 1.6, 0.26, BattleFx.EMBER)
				_shake = 1.2
				await _wait(0.06)
			if outcome in ["hull", "shield"]:
				fx.burst("blast", b, 84, 0.6, BattleFx.EMBER)
	if outcome == "hull":
		_kick(to, 1.6)
		_flash(to)
		fx.burst("blast", b, 40, 0.45, BattleFx.EMBER)
		fx.light(b, Color(1.0, 0.6, 0.3), 5.0, 0.4)
		_shake = maxf(_shake, 0.8)


func _torpedo(a: Vector3, b: Vector3, arc: float, outcome: String) -> void:
	var stop := outcome == "flak"
	var end := a.lerp(b, randf_range(0.5, 0.7)) + Vector3(0, arc * 0.7, 0) if stop else b
	for i in 5: # ควันตามหลัง
		var k := i / 5.0
		get_tree().create_timer(0.08 * i).timeout.connect(func() -> void:
			if is_inside_tree():
				fx.burst("smoke", a.lerp(end, k) + Vector3(0, sin(k * PI) * arc, -0.05), 18, 0.5, BattleFx.DUST))
	await fx.fly("orb", a, end, 14, 0.42, BattleFx.EMBER, arc)
	if stop:
		fx.burst("blast", end, 26, 0.3, BattleFx.GOLD)
	elif outcome in ["hull", "shield"]:
		fx.burst("blast", end, 36, 0.4, BattleFx.EMBER)
		_shake = maxf(_shake, 0.6)


func shield_flash(who: int) -> void:
	var px: int = {"regent": 262, "barge": 190}.get(arts[who], 158)
	var mi := fx.burst("shield", units[who].position + Vector3(0, 0, 0.5), px, 0.5, BattleFx.PSI, 1.0, 1.3)
	(mi.material_override as ShaderMaterial).set_shader_parameter("oval", Vector2(1.0, 1.9)) # โล่แนบลำยาน
	_kick(who, 0.7)


func dodge(who: int) -> void:
	_calm[who] = false
	var u := units[who]
	var up := 1.0 if u.position.y < 0.2 else -1.0
	var tw := create_tween()
	tw.tween_property(u, "position", _homes[who] + Vector3(0.3 if who == HERO else -0.3, up * 1.05, 0), 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(0.25)
	tw.tween_callback(func() -> void: _calm[who] = true)


## ป้อมป้องกันยิงสกัดรัว ๆ จากลำตัว
func flak(who: int) -> void:
	for i in 5:
		var a := spot(who, "hull")
		var b := a + Vector3((-1.0 if who == HERO else 1.0) * randf_range(1.2, 2.0), randf_range(-0.9, 1.0), 0)
		fx.tracer(a, b, 1.0, 0.14, BattleFx.GOLD)
		fx.burst("spark", b, 16, 0.16, BattleFx.GOLD)
		await _wait(0.05)


func sparkle(who: int, colors: Array) -> void:
	fx.burst("motes", units[who].position + Vector3(0, 0.1, 0.5), 90, 0.9, colors)


func break_part(part: String) -> void:
	var p := spot(FOE, part)
	fx.burst("blast", p, 60, 0.6, BattleFx.EMBER)
	fx.burst("spark", p, 70, 0.5, BattleFx.GOLD)
	fx.light(p, Color(1.0, 0.6, 0.3), 8.0, 0.6)
	_shake = 1.1
	_burn(FOE, part, part)
	if part == "engine" and _jets[FOE] != null:
		_jets[FOE].emitting = false


func stunned() -> void:
	for i in 4:
		fx.burst("bolt", units[FOE].position + Vector3(randf_range(-1.0, 1.0), randf_range(-0.1, 0.5), 0.5), 44, 0.35, BattleFx.MIND)
		await _wait(0.09)


## ไม้ตายกัปตัน (ดาเมจแสดงต่อเองใน UI)
func captain(job: String, part: String) -> void:
	fx.burst("ring", units[HERO].position + Vector3(0, 0, 0.5), 120, 0.5, BattleFx.GOLD)
	fx.light(units[HERO].position, Color(1.0, 0.8, 0.4), 7.0, 0.6)
	await _wait(0.35)
	match job:
		"Vanguard":
			_calm[HERO] = false
			var u := units[HERO]
			var tw := create_tween()
			tw.tween_property(u, "position:x", _homes[HERO].x + 0.9, 0.25)
			tw.tween_property(u, "position", _homes[FOE] + Vector3(1.5, 0, 0.3), 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
			await tw.finished
			fx.burst("blast", spot(FOE), 90, 0.6, BattleFx.EMBER)
			_shake = 1.5
			_kick(FOE, 4.0)
			_calm[HERO] = true
		"Marksman":
			for i in 3:
				fx.tracer(spot(HERO, "guns"), spot(FOE, part), 6.0 - i * 2.0, 0.3, BattleFx.GOLD)
				await _wait(0.05)
			fx.burst("spark", spot(FOE, part), 80, 0.4, BattleFx.GOLD)
			_shake = 1.0
		"Engineer":
			sparkle(HERO, BattleFx.HEAL)
			await _wait(0.4)
		"Psion":
			fx.burst("hole", units[FOE].position + Vector3(0, 0, 0.6), 130, 0.9, BattleFx.MIND)
			await _wait(0.55)
			await stunned()
		"Onyx":
			fx.burst("ring", spot(FOE), 110, 0.4, BattleFx.PSI)
			await _wait(0.2)
			fx.tracer(spot(HERO, "guns"), spot(FOE), 6.0, 0.35, BattleFx.PSI)
			fx.burst("spark", spot(FOE), 90, 0.45, BattleFx.PSI)
			_shake = 1.1
		"Argent":
			fx.tracer(spot(HERO, "guns"), spot(FOE, part), 5.0, 0.3, BattleFx.PSI)
			await _wait(0.15)
			fx.burst("slash", spot(FOE, part), 96, 0.35, BattleFx.PSI)
			_shake = 0.7
			await _wait(0.3)
			fx.burst("slash", spot(FOE), 130, 0.4, BattleFx.PSI, -1.0)
			fx.burst("spark", spot(FOE), 80, 0.4, BattleFx.PSI)
			_shake = 1.1
		_:
			await fx.fly("orb", spot(HERO), spot(FOE), 16, 0.5, BattleFx.GOLD, 0.8)
			fx.burst("smoke", spot(FOE), 60, 0.6, BattleFx.DUST)
			await _wait(0.35)


func fall(who: int) -> void:
	_calm[who] = false
	var u := units[who]
	create_tween().tween_property(u, "position", u.position + Vector3(0.7 if who == HERO else -0.7, -0.9, 0), 1.3)
	for i in 7:
		var r := 1.5 if arts[who] in ["regent", "barge"] else 0.8
		var p := u.position + Vector3(randf_range(-r, r), randf_range(-0.4, 0.4), 0.4)
		fx.burst("blast", p, 34 + i * 4, 0.4, BattleFx.EMBER)
		fx.light(p, Color(1.0, 0.6, 0.3), 4.0, 0.3)
		_shake = maxf(_shake, 0.7)
		await _wait(0.13)
	fx.burst("blast", u.position + Vector3(0, 0, 0.5), 170, 0.9, BattleFx.EMBER)
	fx.burst("ring", u.position + Vector3(0, 0, 0.5), 260, 0.8, BattleFx.GOLD)
	fx.light(u.position, Color(1.0, 0.75, 0.45), 14.0, 0.8, 9.0)
	_shake = 1.7
	u.visible = false
	await _wait(0.8)


func flee(ok: bool) -> void:
	_calm[HERO] = false
	var u := units[HERO]
	var tw := create_tween()
	tw.tween_property(u, "position:x", u.position.x + (8.0 if ok else 1.3), 0.7 if ok else 0.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await tw.finished
	_calm[HERO] = not ok
