class_name ShipBattleUI
extends CanvasLayer
## หน้าจอสู้ยาน หน้าตาเดียวกับ CCBattleUI: การ์ดบนสองฝั่ง ช่องเช็คตรงกลาง แถบไอคอนล่าง รายละเอียดเมื่อชี้
## ที่เพิ่ม: ป้ายบอกท่าถัดไปของศัตรู · เป้าเล็งบนตัวยาน · แถวพลังงาน · เกจ Overdrive
##   var ui := ShipBattleUI.new();  add_child(ui);  var final: Dictionary = await ui.start(ship.battle_config(...), ship.look())

signal finished(final_state: Dictionary)

const SLOT_DELAY := 0.2
const EVENT_DELAY := 0.42
const TILE := Vector2(76, 62)
const OK_COLOR := CCBattleUI.OK_COLOR
const BAD_COLOR := CCBattleUI.BAD_COLOR
const GOLD := UiKit.GOLD
const MUTED := UiKit.MUTED
const BLUE := Color(0.6, 0.84, 1.0)

var state := {}
var scene: ShipStage
var _busy := false
var _pick := 0 # พลังงานที่จะเติมให้คำสั่งถัดไป
var _aim := "hull"
var _shown: Array = [{}, {}]
var _move := {} # ท่าที่กำลังรอลงมือ
var _cards: Array = []
var _banner: Label
var _slots: HBoxContainer
var _tip: HoverTip
var _controls: HBoxContainer
var _panel: PanelContainer
var _error: Label
var _pops: Control
var _curtain: ColorRect
var _log: RichTextLabel
var _marks := {} # ชิ้นส่วน -> ปุ่มเล็ง
var _intent: PanelContainer


func _init() -> void:
	layer = 7


func start(config: Dictionary, look := 1) -> Dictionary:
	state = ShipBattle.create(config)
	for i in 2:
		_shown[i] = {"hull": state.units[i].hull, "shield": state.units[i].shield}
	if not is_inside_tree():
		await tree_entered
	_busy = true
	await _open(look)
	_refresh()
	await _wait(0.7)
	await _play(state.log)
	_busy = false
	_refresh()
	var final: Dictionary = await finished
	return final


func _open(look: int) -> void:
	_curtain = ColorRect.new()
	_curtain.color = Color(0.02, 0.015, 0.02)
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.modulate.a = 0.0
	add_child(_curtain)
	await create_tween().tween_property(_curtain, "modulate:a", 1.0, 0.22).finished
	_build(look)
	move_child(_curtain, -1)
	for i in 3:
		await get_tree().process_frame
	create_tween().tween_property(_curtain, "modulate:a", 0.0, 0.35)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _close() -> void:
	UiKit.clear(_controls)
	await create_tween().tween_property(_curtain, "modulate:a", 1.0, 0.25).finished
	finished.emit(state)


func _foe() -> Dictionary:
	return SpaceData.ENEMIES[state.config.enemy]


# ================================================================ สั่ง / เล่นเหตุการณ์
func act(action: Dictionary) -> void:
	if _busy:
		return
	var from: int = state.log.size()
	var r := ShipBattle.apply(state, action)
	_error.text = r.error
	if r.error != "":
		return
	state = r.state
	_pick = 0
	_busy = true
	_refresh()
	await _play(state.log.slice(from))
	_busy = false
	if state.units[1].broken.has(_aim):
		_aim = "hull"
	_refresh()


func _play(events: Array) -> void:
	_move = {}
	for e: Dictionary in events:
		var text := event_text(e, _names())
		match e.t:
			"start":
				_banner.text = text
				await _wait(EVENT_DELAY * 1.6)
			"round", "plan":
				_move = {}
			"check":
				if e.get("defense", false):
					_move.defense = e.skill
				else:
					_move = {"unit": e.unit, "skill": e.skill, "target": e.get("target", "hull")}
					scene.wind_up(e.unit, e.skill)
				await _show_check(e)
			"miss":
				_banner.text = text
				await _strike("miss")
				_pop(1 - e.unit, "Miss", MUTED)
				await _wait(EVENT_DELAY)
			"avoid":
				_banner.text = text
				if e.how == "flak":
					scene.flak(e.unit)
				await _strike("flak" if e.how == "flak" else "evade")
				_pop(e.unit, "Evaded!" if e.how == "evade" else "Shot down!", OK_COLOR)
				await _wait(EVENT_DELAY)
			"shield_hit":
				if _move.get("defense", "") == "flak":
					scene.flak(e.unit)
				await _strike("shield")
				scene.shield_flash(e.unit)
				_set_shown(e.unit, "shield", e.shield)
				_pop(e.unit, "-%d" % e.amount, BLUE, 26)
				_banner.text = text
				await _wait(EVENT_DELAY * 0.8)
			"hull_hit":
				await _strike("hull")
				_set_shown(e.unit, "hull", e.hull)
				_pop(e.unit, str(e.amount), Color(1.0, 0.94, 0.88), 34)
				_banner.text = text
				if e.hull <= 0:
					await _wait(0.2)
					await scene.fall(e.unit)
				else:
					await _wait(EVENT_DELAY)
			"shield_up":
				_set_shown(e.unit, "shield", e.shield)
				if e.amount >= 8:
					scene.shield_flash(e.unit)
			"repair":
				_banner.text = text
				scene.sparkle(e.unit, BattleFx.BLOOD if e.cause == "drain" else BattleFx.HEAL)
				_set_shown(e.unit, "hull", e.hull)
				_pop(e.unit, "+%d" % e.amount, OK_COLOR)
				await _wait(EVENT_DELAY)
			"break":
				_banner.text = text
				scene.break_part(e.part)
				_pop(1, "%s down!" % SpaceData.TARGETS[e.part].name, GOLD, 28)
				await _wait(EVENT_DELAY * 1.6)
			"captain":
				_banner.text = text
				_move = {"done": true}
				await scene.captain(e.job, _aim)
			"static":
				pass
			"stunned":
				_banner.text = text
				await scene.stunned()
				await _wait(EVENT_DELAY)
			"steal":
				_banner.text = text
				_pop(0, "+%d Gold" % e.gold, GOLD, 24)
				await _wait(EVENT_DELAY)
			"reroute":
				_banner.text = text
				scene.sparkle(0, BattleFx.PSI)
				await _wait(EVENT_DELAY)
			"charge":
				_banner.text = text
				scene.wind_up(1, "charge")
				await _wait(EVENT_DELAY * 2.0)
			"second":
				_banner.text = text
				scene.shield_flash(1)
				_pop(1, "Second wind!", BAD_COLOR, 30)
				await _wait(EVENT_DELAY * 2.0)
			"flee":
				_banner.text = text
				await scene.flee(e.ok)
		if text != "":
			_log.append_text(text + "\n")


## ลงมือครั้งเดียวต่อท่า (โดนทั้งโล่และตัวถัง = เห็นยิงครั้งเดียว)
func _strike(outcome: String) -> void:
	if _move.is_empty() or _move.get("done", false):
		return
	_move.done = true
	await scene.strike(_move.unit, _move.skill, _move.target, outcome)


func _show_check(e: Dictionary) -> void:
	UiKit.clear(_slots)
	_banner.text = "%s: %s  %d%%" % [_names()[e.unit], move_name(e), roundi(e.chance * 100)]
	var labels := []
	for i in e.slots.size():
		var l := _outlined(UiKit.label(36, Color(0.95, 0.92, 0.86), "◯"))
		_slots.add_child(l)
		labels.append(l)
	for i in e.slots.size():
		await _wait(SLOT_DELAY)
		labels[i].text = "●" if e.slots[i] == 1 else "✕"
		labels[i].add_theme_color_override("font_color", OK_COLOR if e.slots[i] == 1 else BAD_COLOR)
	if e.perfect:
		_slots.add_child(_outlined(UiKit.label(22, GOLD, "  PERFECT!")))
	await _wait(SLOT_DELAY)


func _set_shown(unit: int, key: String, value: int) -> void:
	_shown[unit][key] = value
	if key == "hull":
		scene.set_weak(unit, value > 0 and value < state.units[unit].max_hull * 0.3)
	_update_cards()


func _pop(unit: int, text: String, color: Color, font := 28) -> void:
	var l := _outlined(UiKit.label(font, color, text))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(260, 50)
	l.pivot_offset = l.size * 0.5
	_pops.add_child(l)
	var at := scene.on_screen(scene.head(unit)) - Vector2(130, 34)
	at.y = maxf(at.y, 96.0)
	l.position = at + Vector2(0, -18 * (_pops.get_child_count() % 3))
	l.scale = Vector2.ONE * 1.5
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.12)
	tw.parallel().tween_property(l, "position:y", l.position.y - 26, 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


# ================================================================ แถบคำสั่ง
func _refresh() -> void:
	_panel.modulate.a = 0.0 if _busy else 1.0
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE if _busy else Control.MOUSE_FILTER_STOP
	UiKit.clear(_controls)
	_update_cards()
	_refresh_marks()
	_refresh_intent()
	if _busy:
		return
	if state.result != "":
		_build_end()
		return
	UiKit.clear(_slots)
	var h: Dictionary = state.units[0]
	_pick = mini(_pick, h.energy)
	_controls.add_child(_energy_row(h))
	if ShipBattle.phase(state) == "defend":
		_build_defense()
		return
	_banner.text = "Your turn" + ("" if _aim == "hull" else "  -  aiming at: %s" % SpaceData.TARGETS[_aim].name)
	for w: String in ShipBattle.weapons(state):
		_controls.add_child(_weapon_tile(h, w))
	_controls.add_child(_captain_tile())
	var g := _tile("reroute", "Reroute", "+%d" % ShipBattle.REROUTE_ENERGY)
	g.pressed.connect(act.bind({"type": "reroute"}))
	_tip.attach(g, func() -> Array: return ["Reroute power", "+%d Energy and +%d shield.\nTake half damage from the next attack." % [ShipBattle.REROUTE_ENERGY, ceili(h.max_shield * ShipBattle.REROUTE_SHIELD)]])
	_controls.add_child(g)
	if h.kits > 0:
		var k := _tile("ship_kit", "", "x%d" % h.kits)
		k.disabled = h.hull >= h.max_hull
		_dim(k)
		k.pressed.connect(act.bind({"type": "repair"}))
		_tip.attach(k, func() -> Array: return ["Repair kit", "Restores %d hull." % ceili(h.max_hull * SpaceData.KIT_HEAL), "The hull is fine" if k.disabled else ""])
		_controls.add_child(k)
	var c := ShipBattle.flee_chance(state)
	var f := _tile("flee", "Escape", "", roundi(minf(1.0, c + _pick * 0.1 if c > 0.0 else 0.0) * 100))
	f.disabled = c <= 0.0
	_dim(f)
	f.pressed.connect(func() -> void: act({"type": "flee", "energy": _pick}))
	_tip.attach(f, func() -> Array: return ["Escape", "Fly away. If it fails, the enemy attacks.\nBreaking its engines makes this certain.", "You can't escape from this one" if f.disabled else ""])
	_controls.add_child(f)


func _weapon_tile(h: Dictionary, w: String) -> Button:
	var d: Dictionary = SpaceData.WEAPONS[w]
	var pct := roundi(ShipBattle.fire_chance(state, 0, w, _aim, _pick) * 100)
	var pv := ShipBattle.preview(state, w)
	var b := _tile("ship_" + w, d.name, "%d-%d" % pv, pct, d.cost)
	b.disabled = _pick + int(d.cost) > h.energy
	_dim(b)
	b.pressed.connect(func() -> void: act({"type": "fire", "weapon": w, "target": _aim, "energy": _pick}))
	var body := "%d checks, %d%% each\nDamage %d-%d right now\n%s\n%s" % [d.checks, pct, pv[0], pv[1], SpaceData.PARTS[w].desc, d.perfect]
	if d.cost > 0:
		body += "\nCosts %d Energy" % d.cost
	_tip.attach(b, func() -> Array: return [d.name, body, "Not enough Energy" if b.disabled else ""])
	return b


func _captain_tile() -> Button:
	var c: Dictionary = SpaceData.CAPTAIN.get(state.config.ship.job, SpaceData.CAPTAIN.Vanguard)
	var ready: bool = state.overdrive >= ShipBattle.OVERDRIVE_MAX
	var b := _tile("overdrive", c.name if ready else "Overdrive", "READY" if ready else "%d%%" % state.overdrive)
	b.disabled = not ready
	_dim(b)
	if ready:
		b.add_theme_stylebox_override("normal", UiKit.panel(3, 0.85, GOLD))
	b.pressed.connect(func() -> void: act({"type": "captain", "target": _aim}))
	_tip.attach(b, func() -> Array: return ["%s (captain skill)" % c.name, c.desc, "" if ready else "Fills when you hit, defend and get hit"])
	return b


func _energy_row(h: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	for i in h.max_energy:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(21, TILE.y)
		for s in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		var pic := UiKit.picture("energy_on" if i < _pick else "energy", 26 if i < _pick else 21)
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.add_child(pic)
		b.disabled = i >= h.energy
		pic.modulate = Color(0.32, 0.3, 0.36, 0.8) if b.disabled else Color.WHITE
		b.pressed.connect(func() -> void:
			_pick = i if _pick == i + 1 else i + 1
			_refresh())
		_tip.attach(b, func() -> Array: return ["Energy %d / %d" % [h.energy, h.max_energy], "Click to spend: +%d%% on every check, per bolt.\nBeams and torpedoes also run on Energy." % ShipBattle.ENERGY_BONUS])
		row.add_child(b)
	return row


func _threat(w: String) -> int:
	var d := ShipBattle.split(state.units[0], w, ShipBattle.raw_damage(state, 1, w, SpaceData.WEAPONS[w].checks))
	return d.shield + d.hull


func _build_defense() -> void:
	var w: String = state.pending
	var d: Dictionary = SpaceData.WEAPONS[w]
	_banner.text = "Incoming: %s - defend!" % d.name
	var pct := roundi(ShipBattle.fire_chance(state, 1, w) * 100)
	var t := _tile("ship_" + w, d.name, "max %d" % _threat(w), pct)
	for s in ["normal", "hover", "pressed"]:
		t.add_theme_stylebox_override(s, UiKit.panel(3, 0.8, Color(0.9, 0.34, 0.27)))
	t.mouse_default_cursor_shape = Control.CURSOR_HELP
	_tip.attach(t, func() -> Array: return ["Incoming: %s" % d.name, "%d checks, %d%% each\nUp to %d damage" % [d.checks, pct, _threat(w)]])
	_controls.add_child(t)
	_controls.add_child(UiKit.label(18, MUTED, "›"))
	for id: String in SpaceData.DEFENSES:
		var x: Dictionary = SpaceData.DEFENSES[id]
		var c := ShipBattle.defense_chance(state, id, w, _pick)
		var good: int = x.vs.get(w, -99)
		var b := _tile("ship_" + id, x.name, "good" if good >= 10 else ("weak" if good <= -10 else ""), roundi(c * 100) if c > 0.0 else -1)
		b.disabled = c <= 0.0
		_dim(b)
		b.pressed.connect(func() -> void: act({"type": "defend", "defense": id, "energy": _pick}))
		_tip.attach(b, func() -> Array: return [x.name, "%d check%s, %d%%%s\n%s" % [x.checks, "s" if x.checks > 1 else "", roundi(c * 100), " each" if x.checks > 1 else "", x.desc],
			"Can't stop this attack" if b.disabled else ""])
		_controls.add_child(b)


func _build_end() -> void:
	_banner.text = {"win": "Victory!", "lose": "Your ship is adrift...", "run": "You got away."}.get(state.result, "")
	UiKit.clear(_slots)
	if state.stolen > 0:
		_controls.add_child(UiKit.chip("gold", "+%d stolen" % state.stolen, 22, GOLD))
	var b := Button.new()
	b.text = "Continue"
	b.custom_minimum_size = Vector2(150, 34)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(_close)
	_controls.add_child(b)
	b.focus_mode = Control.FOCUS_ALL
	b.grab_focus.call_deferred()


# ================================================================ เป้าเล็ง + ท่าถัดไปของศัตรู
func _refresh_marks() -> void:
	for id: String in _marks:
		_marks[id].queue_free()
	_marks.clear()
	if _busy or ShipBattle.phase(state) != "act":
		return
	var f: Dictionary = state.units[1]
	for id: String in ["hull"] + f.parts.keys():
		var broken: bool = f.broken.has(id)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size = Vector2(30, 30)
		var on := id == _aim
		for s in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(s, UiKit.panel(2, 0.8 if on else 0.45, GOLD if on or s == "hover" else Color(0.8, 0.75, 0.7, 0.5)))
		var pic := UiKit.picture("ship_" + id, 24)
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
		b.add_child(pic)
		b.disabled = broken
		b.modulate = Color(0.5, 0.4, 0.4, 0.6) if broken else Color(1, 1, 1, 1.0 if on else 0.82)
		if id != "hull" and not broken: # แถบความทนของชิ้นส่วน
			var top: float = roundi(f.max_hull * SpaceData.TARGETS[id].hp)
			var bar := UiKit.bar(Color(0.92, 0.62, 0.3), 4)
			bar.max_value = top
			bar.value = f.parts[id]
			bar.position = Vector2(0, 32)
			bar.size = Vector2(30, 4)
			b.add_child(bar)
		b.pressed.connect(func() -> void:
			_aim = id
			_refresh())
		var t: Dictionary = SpaceData.TARGETS[id]
		_tip.attach(b, func() -> Array: return ["Aim: " + t.name, t.desc if id == "hull" else "%s\n%d left. -%d%% to hit, and the hull takes %d%%.\nOnly damage that gets through the shield counts." % [t.desc, f.parts[id], SpaceData.AIM_PENALTY, roundi(SpaceData.AIM_HULL_SHARE * 100)],
			"Already broken" if broken else ""])
		_pops.add_child(b)
		_marks[id] = b


func _refresh_intent() -> void:
	_intent.visible = not _busy and ShipBattle.phase(state) == "act"
	if not _intent.visible:
		return
	UiKit.clear(_intent)
	var w: String = state.next
	var text := "Stunned"
	var pic := "stun"
	if not state.stunned:
		pic = "ship_" + w
		text = "charging the main gun" if w == "charge" else "%s  max %d" % [SpaceData.WEAPONS[w].name, _threat(w)]
	_intent.add_child(UiKit.chip(pic, "Next: " + text, 20, BAD_COLOR if not state.stunned else MUTED))
	_intent.get_child(0).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intent.reset_size()


func _intent_tip() -> Array:
	var w: String = state.next
	if state.stunned:
		return ["Stunned", "The enemy loses its next turn."]
	if w == "charge":
		return ["Charging", "It skips this attack to charge its main gun.\nBreak its guns to stop the shot, or get your shield up."]
	return [SpaceData.WEAPONS[w].name, {"cannon": "Evading works best.", "beam": "Shields Up works best. Can't be shot down.", "missile": "Point Defense works best.",
		"main_gun": "A huge hit. Reroute power or spend Energy on your defense."}[w]]


func _process(_delta: float) -> void:
	if scene == null or scene.camera == null:
		return
	for id: String in _marks:
		_marks[id].position = (scene.on_screen(scene.spot(1, id)) - Vector2(15, 15)).round()
	if _intent.visible:
		var at := scene.on_screen(scene.head(1))
		_intent.position = Vector2(at.x - _intent.size.x * 0.5, maxf(at.y - 44, 92)).round()


# ================================================================ การ์ด
func _update_cards() -> void:
	for i in 2:
		var u: Dictionary = state.units[i]
		var c: Dictionary = _cards[i]
		c.title.text = u.name
		c.hull.max_value = u.max_hull
		c.hull.value = _shown[i].hull
		c.hull_num.text = "%d / %d" % [_shown[i].hull, u.max_hull]
		c.shield.visible = u.max_shield > 0
		c.shield.max_value = maxi(1, u.max_shield)
		c.shield.value = _shown[i].shield
		c.shield_num.text = "%d / %d" % [_shown[i].shield, u.max_shield]
		if i == 0:
			c.over.value = state.overdrive


func _card_tip(i: int) -> Array:
	var u: Dictionary = state.units[i]
	var p := PackedStringArray()
	for w: String in u.power:
		if u.power[w] > 0:
			p.append("%s %d" % [SpaceData.WEAPONS[w].name, u.power[w]])
	var body := "Power: %s\nPlating %d   Evade %d%%   Shield +%d a round" % [", ".join(p), u.armor, u.evade, u.regen]
	if i == 0:
		body += "\nOverdrive %d%%" % state.overdrive
	elif not u.broken.is_empty():
		body += "\nBroken: " + ", ".join(PackedStringArray(u.broken.map(func(x: String) -> String: return SpaceData.TARGETS[x].name)))
	return [u.name, body]


func _names() -> Array:
	return [state.units[0].name, state.units[1].name]


static func move_name(e: Dictionary) -> String:
	return SpaceData.DEFENSES[e.skill].name if e.get("defense", false) else SpaceData.WEAPONS[e.skill].name


static func event_text(e: Dictionary, names: Array) -> String:
	match e.t:
		"start":
			return "You got the first shot in! %s is stunned." % names[1] if e.ambush else "%s attacks!" % names[1]
		"round":
			return "-- Round %d --" % e.round
		"check":
			var marks := ""
			for r: int in e.slots:
				marks += "●" if r == 1 else "✕"
			return "%s: %s %s%s" % [names[e.unit], move_name(e), marks, " PERFECT" if e.perfect else ""]
		"miss":
			return "%s missed" % names[e.unit]
		"avoid":
			return "%s took no damage" % names[e.unit]
		"shield_hit":
			return "%s's shield takes %d (%d left)" % [names[e.unit], e.amount, e.shield]
		"hull_hit":
			return "%s takes %d hull damage (%d left)%s" % [names[e.unit], e.amount, e.hull, " from ramming" if e.cause == "ram" else ""]
		"repair":
			return "%s recovers %d hull%s" % [names[e.unit], e.amount, {"mites": " (Repair Mites)", "drain": " by feeding"}.get(e.cause, "")]
		"break":
			return "%s's %s destroyed! +1 Energy" % [names[1], SpaceData.TARGETS[e.part].name.to_lower()]
		"captain":
			return "Captain's order: %s!" % SpaceData.CAPTAIN[e.job].name
		"static":
			return "Their systems scream with static. Energy full!"
		"stunned":
			return "%s loses its turn" % names[1]
		"steal":
			return "Your crew stole %d Gold" % e.gold
		"reroute":
			return "Power rerouted: +%d Energy" % ShipBattle.REROUTE_ENERGY
		"charge":
			return "%s is charging its main gun!" % names[1]
		"second":
			return "%s restores its shield and gets angry!" % names[1]
		"flee":
			return "You got away." if e.ok else "Couldn't get away!"
		"end":
			return {"win": "Victory!", "lose": "Your ship is disabled.", "run": "The battle is over."}.get(e.result, "")
	return ""


# ================================================================ สร้าง UI
func _build(look: int) -> void:
	var block := ColorRect.new()
	block.color = Color.BLACK
	block.set_anchors_preset(Control.PRESET_FULL_RECT)
	block.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(block)
	scene = ShipStage.new()
	add_child(scene)
	scene.build(_foe().zone, "ship%d" % look, _foe().art)
	_tip = HoverTip.new()
	_pops = Control.new()
	_pops.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pops.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pops)
	_intent = PanelContainer.new()
	_intent.add_theme_stylebox_override("panel", UiKit.panel(5, 0.8, Color(0.85, 0.35, 0.28, 0.8)))
	_intent.visible = false
	_tip.attach(_intent, _intent_tip)
	add_child(_intent)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	add_child(margin)
	var main := VBoxContainer.new()
	main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(main)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 10)
	main.add_child(top)
	for i in 2:
		_cards.append(_make_card(i))
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_cards[1].root)
	top.add_child(mid)
	top.add_child(_cards[0].root)
	_banner = _outlined(UiKit.label(17, GOLD))
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_banner)
	_slots = HBoxContainer.new()
	_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	_slots.add_theme_constant_override("separation", 12)
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(_slots)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.add_child(space)
	_error = UiKit.label(14, BAD_COLOR)
	_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.add_child(_error)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiKit.panel(4, 0.5, Color(0.7, 0.55, 0.32, 0.35)))
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	main.add_child(_panel)
	_controls = HBoxContainer.new()
	_controls.alignment = BoxContainer.ALIGNMENT_CENTER
	_controls.add_theme_constant_override("separation", 4)
	_panel.add_child(_controls)
	_build_log()
	add_child(_tip)


func _build_log() -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(30, 30)
	_style_tile(b)
	var pic := UiKit.picture("log", 20)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(pic)
	b.position = Vector2(10, 94)
	add_child(b)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.panel(8, 0.88))
	box.position = Vector2(46, 94)
	box.custom_minimum_size = Vector2(290, 160)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.visible = false
	add_child(box)
	_log = RichTextLabel.new()
	_log.scroll_following = true
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log.add_theme_font_size_override("normal_font_size", 12)
	_log.add_theme_color_override("default_color", Color(0.86, 0.82, 0.78))
	box.add_child(_log)
	b.mouse_entered.connect(func() -> void: box.visible = true)
	b.mouse_exited.connect(func() -> void: box.visible = b.button_pressed)
	b.toggled.connect(func(on: bool) -> void: box.visible = on)


func _make_card(i: int) -> Dictionary:
	var root := PanelContainer.new()
	root.add_theme_stylebox_override("panel", UiKit.panel(6))
	root.custom_minimum_size = Vector2(200, 0)
	root.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)
	var title := UiKit.label(14, Color.WHITE)
	box.add_child(title)
	var shield := UiKit.bar(Color(0.3, 0.55, 0.78), 13)
	box.add_child(shield)
	var hull := UiKit.bar(Color(0.36, 0.62, 0.38) if i == 0 else Color(0.76, 0.28, 0.23), 15)
	box.add_child(hull)
	var out := {"root": root, "title": title, "hull": hull, "hull_num": UiKit.bar_text(hull), "shield": shield, "shield_num": UiKit.bar_text(shield)}
	if i == 0:
		out.over = UiKit.bar(Color(0.95, 0.66, 0.25), 5)
		out.over.max_value = ShipBattle.OVERDRIVE_MAX
		box.add_child(out.over)
	_tip.attach(root, _card_tip.bind(i))
	return out


## ปุ่มไอคอนของแถบคำสั่ง (title ว่าง = ปุ่มแคบ) · pct = โอกาสต่อช่อง · cost = พลังงานที่ใช้
func _tile(pic: String, title: String, short: String, pct := -1, cost := 0) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = TILE if title != "" else Vector2(44, TILE.y)
	_style_tile(b)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", -1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	box.add_child(UiKit.picture(pic, 30))
	if title != "":
		var l := UiKit.label(11, Color(0.93, 0.9, 0.86), title)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		box.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	if pct >= 0:
		row.add_child(UiKit.label(11, OK_COLOR if pct >= 80 else (GOLD if pct >= 55 else BAD_COLOR), "%d%%" % pct))
	if short != "":
		row.add_child(UiKit.label(11, {"good": OK_COLOR, "weak": BAD_COLOR, "READY": GOLD}.get(short, MUTED), short))
	for i in cost:
		var gem := UiKit.picture("energy", 13)
		gem.position = Vector2(b.custom_minimum_size.x - 15 - i * 10, 2)
		gem.size = Vector2(13, 13)
		b.add_child(gem)
	return b


func _style_tile(b: Button) -> void:
	b.add_theme_stylebox_override("normal", UiKit.panel(3, 0.7, Color(0.7, 0.55, 0.32, 0.45)))
	b.add_theme_stylebox_override("hover", UiKit.panel(3, 0.92, GOLD))
	b.add_theme_stylebox_override("pressed", UiKit.panel(3, 1.0, GOLD))
	b.add_theme_stylebox_override("hover_pressed", UiKit.panel(3, 1.0, GOLD))
	b.add_theme_stylebox_override("disabled", UiKit.panel(3, 0.55, Color(0.4, 0.36, 0.34, 0.4)))


func _dim(b: Button) -> void:
	b.modulate = Color(0.6, 0.58, 0.62, 0.75) if b.disabled else Color.WHITE


func _outlined(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0.09, 0.05, 0.05))
	l.add_theme_constant_override("outline_size", 9)
	return l
