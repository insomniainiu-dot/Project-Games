class_name CCBattleUI
extends CanvasLayer
## หน้าจอต่อสู้แบบช่องเช็ค: เลือกท่า (+ Focus ล็อกช่อง) แล้วดูช่องเช็คเปิดทีละช่อง
## ใช้:  ui.place = BattleStage.place_for(stage, tile);  var final: Dictionary = await ui.start(config)
## ฉาก ตัวละคร และเอฟเฟกต์อยู่ใน combat/scene/ (BattleStage) ไฟล์นี้คุมปุ่ม ข้อความ และจังหวะ

signal finished(final_state: Dictionary)

const GOLD := Color(0.95, 0.8, 0.45)
const OK_COLOR := Color(0.5, 0.95, 0.55)
const BAD_COLOR := Color(1.0, 0.45, 0.45)
const MUTED := Color(0.75, 0.72, 0.8)
const SLOT_DELAY := 0.28
const EVENT_DELAY := 0.55
const TILE := Vector2(76, 62) # ปุ่มคำสั่ง 1 ปุ่ม

var state := {}
var place := "desert:dunes" # ฉากหลัง ดู BattleStage.place_for
var scene: BattleStage
var _busy := false
var _focus_pick := 0
var _shown_hp := [0, 0]
var _move := {} # ท่าที่กำลังรอลงมือ {"unit", "skill", "perfect", "defense", "done"}

var _cards: Array = []
var _banner: Label
var _slots: HBoxContainer
var _tip: HoverTip # รายละเอียดเมื่อชี้
var _controls: HBoxContainer
var _log: RichTextLabel
var _error: Label
var _pops: Control
var _panel: PanelContainer # แถบคำสั่งล่าง (ซ่อนตอนกำลังออกท่า)
var _curtain: ColorRect
var _poisoned := [false, false] # ดาเมจต่อเนื่องเป็นพิษ (ไม่ใช่ไฟ)


func _init() -> void:
	layer = 7


func start(config: Dictionary) -> Dictionary:
	state = CCBattle.create_battle(config)
	# HP ที่แสดงเริ่มจากก่อนเหตุการณ์แรก (มอนสเตอร์อาจได้ตีก่อนตั้งแต่ตอนสร้าง) แล้วลดตามจังหวะ animation
	_shown_hp = [clampi(int(config.hero.get("hp", config.hero.stats.hp)), 1, int(config.hero.stats.hp)), int(config.monster.stats.hp)]
	if not is_inside_tree():
		await tree_entered
	_busy = true
	await _open()
	_refresh()
	await _play(state.log)
	_busy = false
	_refresh()
	var final: Dictionary = await finished
	return final


## จอมืดลง สร้างฉาก แล้วเปิดม่าน
func _open() -> void:
	_curtain = ColorRect.new()
	_curtain.color = Color(0.02, 0.015, 0.02)
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.modulate.a = 0.0
	add_child(_curtain)
	await create_tween().tween_property(_curtain, "modulate:a", 1.0, 0.22).finished
	_build()
	move_child(_curtain, -1)
	for i in 3: # ให้ฉากวาดเฟรมแรกเสร็จก่อนเปิดม่าน
		await get_tree().process_frame
	create_tween().tween_property(_curtain, "modulate:a", 0.0, 0.35)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _close() -> void:
	_clear(_controls)
	await create_tween().tween_property(_curtain, "modulate:a", 1.0, 0.25).finished
	finished.emit(state)


# ================================================================ การกระทำ
func _do(action: Dictionary) -> void:
	if _busy:
		return
	var from: int = state.log.size()
	var r := CCBattle.apply_action(state, action)
	_error.text = r.error
	if r.error != "":
		return
	state = r.state
	_focus_pick = 0
	_busy = true
	_refresh()
	await _play(state.log.slice(from))
	_busy = false
	_refresh()


## เล่นเหตุการณ์ทีละอัน (ช่องเช็คเปิดทีละช่อง → ลงมือ → HP ลดตอนโดน)
func _play(events: Array) -> void:
	_move = {}
	for e in events:
		match e.t:
			"check":
				if e.get("defense", false):
					_move.defense = e.skill
					scene.brace(e.unit, e.skill)
				else:
					await _settle()
					_move = {"unit": e.unit, "skill": e.skill, "perfect": e.perfect}
					scene.wind_up(e.unit, e.skill)
				await _show_check(e)
			"damage":
				await _show_damage(e)
			"item":
				_banner.text = event_text(e, _names())
				await scene.use_item(e.unit, e.item)
				if e.heal > 0:
					_set_hp(e.unit, mini(state.units[e.unit].max_hp, _shown_hp[e.unit] + e.heal))
					_pop(e.unit, "+%d" % e.heal, OK_COLOR)
				await _wait(EVENT_DELAY * 0.7)
			"intent":
				await _settle()
				_clear(_slots)
				_banner.text = event_text(e, _names())
				scene.wind_up(e.unit, e.skill)
				await _wait(EVENT_DELAY)
			"heal":
				_banner.text = event_text(e, _names())
				scene.sparkle(e.unit, BattleFx.BLOOD if e.cause == "drain" else BattleFx.HEAL)
				_set_hp(e.unit, e.hp)
				_pop(e.unit, "+%d" % e.amount, OK_COLOR)
				await _wait(EVENT_DELAY)
			"miss", "dodge":
				await _land("miss" if e.t == "miss" else "dodge")
				_banner.text = event_text(e, _names())
				_pop(e.unit if e.t == "dodge" else 1 - e.unit, "Dodge!" if e.t == "dodge" else "Miss", MUTED)
				await _wait(EVENT_DELAY)
			"barrier":
				await _land("block")
				scene.guard(e.unit)
				_banner.text = event_text(e, _names())
				_pop(e.unit, "Absorb %d" % e.amount, Color(0.6, 0.8, 1.0))
				await _wait(EVENT_DELAY * 0.7)
			"effect":
				await _show_effect(e)
			"guard":
				scene.guard(e.unit)
				_banner.text = event_text(e, _names())
				await _wait(EVENT_DELAY)
			"stunned":
				await _settle()
				_banner.text = event_text(e, _names())
				await _wait(EVENT_DELAY)
				scene.set_stunned(e.unit, false)
			"flee_failed":
				_banner.text = event_text(e, _names())
				await scene.flee(e.unit, false)
				_move = {}
			"round":
				await _settle()
				_banner.text = event_text(e, _names())
				await _wait(EVENT_DELAY * 0.6)
			"end":
				await _show_end(e.result)
		_append_log(e) # หลังเล่นจบ กันบันทึกเฉลยก่อน
	if state.result == "":
		await _settle()
		if CCBattle.phase(state) == "defend":
			scene.wind_up(CCBattle.MONSTER, state.pending.skill) # มอนสเตอร์เงื้อค้างรอให้เลือกวิธีรับ
	for i in 2: # โดรนหมดเวลา
		if state.units[i].get("drone", 0) <= 0:
			scene.set_drone(i, false)


## ลงมือตามท่าที่เช็คไว้ (ครั้งเดียวต่อท่า)
func _land(outcome: String) -> void:
	if _move.is_empty() or _move.get("done", false):
		return
	_move.done = true
	await scene.strike(_move.unit, _move.skill, outcome, _move.perfect)


## คนที่พุ่งออกไปกลับที่เดิม
func _settle() -> void:
	if not _move.is_empty():
		_move = {}
		await scene.recover()


func _show_damage(e: Dictionary) -> void:
	match e.cause:
		"hit":
			if _move.get("done", false) and not _move.get("absorbed", false) and _move.has("hit"):
				await scene.again(_move.unit, _move.skill)
			else:
				await _land("block" if _move.get("defense", "") == "block" else "hit")
			_move.hit = true
		"counter":
			await scene.counter(1 - e.unit)
		"drone":
			await scene.drone_shot(1 - e.unit)
		"burn":
			await scene.burn(e.unit, BattleFx.TOXIC if _poisoned[e.unit] else BattleFx.EMBER)
		"hp_cost":
			scene.sparkle(e.unit, BattleFx.BLOOD)
	_set_hp(e.unit, e.hp)
	var crit: bool = e.cause == "hit" and _move.get("crit", false)
	_pop(e.unit, "%d%s" % [e.amount, "!" if crit else ""], GOLD if crit else Color(1.0, 0.94, 0.88), 40 if crit else 30)
	_banner.text = "%s takes %d%s" % [_name(e.unit), e.amount, {"burn": " (over time)", "drone": " (drone)", "hp_cost": " (paid HP)"}.get(e.cause, "")]
	if e.hp <= 0:
		await _wait(0.25)
		await scene.fall(e.unit)
	else:
		await _wait(EVENT_DELAY)


func _show_effect(e: Dictionary) -> void:
	match e.effect:
		"crit":
			_move.crit = true # โชว์ตอนโดนจริง
			return
		"stun":
			scene.set_stunned(e.unit, true)
		"burn", "poison":
			_poisoned[e.unit] = e.effect == "poison"
			scene.burn(e.unit, BattleFx.TOXIC if e.effect == "poison" else BattleFx.EMBER)
		"drone":
			await _land("hit")
			scene.set_drone(e.unit, true)
		"steal":
			scene.sparkle(CCBattle.HERO, BattleFx.GOLD)
			_pop(CCBattle.HERO, "+%d Gold" % e.gold, GOLD, 24)
		"focus":
			await _land("block") # กันได้หมด: ท่าต้องถึงตัวก่อน
			scene.sparkle(e.unit, BattleFx.PSI)
			_pop(e.unit, "+1 Focus", Color(0.6, 0.8, 1.0), 24)
	_banner.text = event_text(e, _names())
	await _wait(EVENT_DELAY)


func _show_end(result: String) -> void:
	match result:
		"win":
			await scene.recover()
			scene.cheer(CCBattle.HERO)
			await _wait(0.5)
		"run":
			if scene.units[CCBattle.HERO].visible and _move.get("skill", "") == "flee":
				await scene.flee(CCBattle.HERO, true)


func _set_hp(unit: int, hp: int) -> void:
	_shown_hp[unit] = hp
	scene.units[unit].weak = hp > 0 and hp < state.units[unit].max_hp * 0.3
	_update_cards()


## ตัวเลข/คำลอยขึ้นเหนือหัว
func _pop(unit: int, text: String, color: Color, font := 28) -> void:
	var l := _label(font, color, text)
	_outlined(l)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(240, 50)
	l.pivot_offset = l.size * 0.5
	_pops.add_child(l)
	var at := scene.on_screen(scene.units[unit].head()) - Vector2(120, 34)
	at.y = maxf(at.y, 84.0) # ไม่ให้ไปอยู่หลังการ์ด
	l.position = at
	l.scale = Vector2.ONE * 1.5
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.12)
	tw.parallel().tween_property(l, "position:y", at.y - 26, 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


func _show_check(e: Dictionary) -> void:
	_clear(_slots)
	var what := move_name(e)
	_banner.text = "%s: %s  %d%%%s" % [_name(e.unit), what,
		roundi(e.chance * 100), "  (Focus x%d)" % e.focus if e.get("focus", 0) > 0 else ""]
	var labels := []
	for i in e.slots.size():
		var l := _outlined(_label(38, Color(0.95, 0.92, 0.86), "◯"))
		_slots.add_child(l)
		labels.append(l)
	for i in e.slots.size():
		await _wait(SLOT_DELAY)
		var r: int = e.slots[i]
		labels[i].text = "●" if r == 1 else "✕"
		labels[i].add_theme_color_override("font_color", OK_COLOR if r == 1 else BAD_COLOR)
	if e.perfect and e.skill != "flee":
		_slots.add_child(_outlined(_label(24, GOLD, "  PERFECT!")))
	await _wait(SLOT_DELAY)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


# ================================================================ แสดงผล
func _refresh() -> void:
	_panel.modulate.a = 0.0 if _busy else 1.0
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE if _busy else Control.MOUSE_FILTER_STOP
	_update_cards()
	_clear(_controls)
	if _busy:
		_controls.add_child(_label(18, MUTED, "..."))
		return
	if state.result != "":
		_build_end()
		return
	var hero: Dictionary = state.units[0]
	var mon: Dictionary = state.units[1]
	_focus_pick = mini(_focus_pick, hero.focus)
	_controls.add_child(_focus_row(hero))
	if CCBattle.phase(state) == "defend":
		_build_defense(hero, mon)
		return
	_banner.text = "Your turn"
	for skill in CCBattle.skills_for(hero):
		_controls.add_child(_skill_tile(hero, mon, skill))
	var g := _tile("guard", "Guard", "½ dmg")
	g.pressed.connect(_do.bind({"type": "guard"}))
	_preview(g, "guard")
	_tip.attach(g, func() -> Array: return ["Guard", "Take half damage from the next hit.\nGain %d Focus." % CCBalance.FOCUS_ON_GUARD])
	_controls.add_child(g)
	_add_item_buttons("attack")
	_controls.add_child(_flee_button(hero, false))


## ปุ่มท่า: ไอคอน + ชื่อ + โอกาสต่อช่องกับดาเมจ (รายละเอียดทั้งหมดขึ้นตอนชี้)
func _skill_tile(hero: Dictionary, mon: Dictionary, skill: String) -> Button:
	var d := CCBattle.action_def(hero, skill)
	var cost: int = d.get("cost", 0)
	var n := CCBattle.slots_for(state, CCBattle.HERO, skill)
	var lo := CCBattle.damage_for(hero, mon, skill, 1, n)
	var hi := CCBattle.damage_for(hero, mon, skill, n, n) * (2 if d.perfect.has("double") else 1)
	var pct := roundi(CCBattle.action_chance(hero, skill, _focus_pick) * 100)
	var unique: bool = hero.get("granted", []).has(skill)
	var short := "%d-%d" % [lo, hi]
	var body := "%d checks on %s, %d%% each" % [n, GameData.stat_label(d.check), pct]
	if d.kind == "drone":
		short = "%d x%d" % [CCBattle.drone_damage(hero), CCBattle.drone_turns(hero, false)]
		body += "\nDrone: %d damage a turn for %d turns" % [CCBattle.drone_damage(hero), CCBattle.drone_turns(hero, false)]
	else:
		body += "\nDamage %d-%d%s" % [lo, hi, " (tech)" if d.kind == "magic" else ""]
	if d.get("drain", 0.0) > 0.0:
		body += "\nHeals %d%% of the damage" % roundi(d.drain * 100)
	if not d.perfect.is_empty():
		body += "\nAll checks pass: " + ", ".join(PackedStringArray(d.perfect.map(func(x: String) -> String: return CCBalance.PERFECT_TEXT[x])))
	var costs := PackedStringArray()
	if cost > 0:
		costs.append("%d Focus" % cost)
	if d.get("hp_cost", 0.0) > 0.0:
		costs.append("%d HP" % ceili(hero.max_hp * d.hp_cost))
	if not costs.is_empty():
		body += "\nCosts " + " + ".join(costs)
	var b := _tile("attack_" + _hero_weapon() if skill == "attack" else skill, d.name, short, pct, cost)
	b.disabled = _focus_pick + cost > hero.focus
	_dim(b)
	var warn := "Not enough Focus" if b.disabled else ""
	b.pressed.connect(_do.bind({"type": "skill", "skill": skill, "focus": _focus_pick}))
	_preview(b, "skill", skill)
	var title := "%s%s" % ["★ " if unique else "", d.name]
	_tip.attach(b, func() -> Array: return [title, body, warn])
	return b


func _hero_weapon() -> String:
	return _weapon_type(state.config.hero.get("attack_def", {}).get("name", ""))


## ปุ่มไอเทมที่ใช้ได้ในเทิร์นนี้ (turn = "attack" / "defense")
func _add_item_buttons(turn: String) -> void:
	var seen := {}
	for it: String in state.items:
		if CCBattle.item_usable(it, turn) and not seen.has(it):
			seen[it] = true
			var ib := _tile(UiKit.item_icon(it), "", "x%d" % state.items.count(it))
			ib.pressed.connect(_do.bind({"type": "item", "item": it}))
			_preview(ib, "item", it)
			var desc: String = GameData.ITEMS[it].desc.get_slice(" (Battle", 0)
			var warn := "Uses your defense: the hit lands in full" if turn == "defense" and not GameData.ITEMS[it].get("escape", false) else ""
			_tip.attach(ib, func() -> Array: return [it, desc, warn])
			_controls.add_child(ib)


func _flee_button(hero: Dictionary, defending: bool) -> Button:
	var pct := roundi(CCBattle.chance(hero.stats.spd, _focus_pick) * 100)
	var fb := _tile("flee", "Flee", "", pct)
	fb.pressed.connect(_do.bind({"type": "flee", "focus": _focus_pick}))
	_preview(fb, "flee")
	_tip.attach(fb, func() -> Array: return ["Flee", "1 check on SPD, %d%%" % pct, "If it fails, the hit lands in full" if defending else ""])
	return fb


## ชี้ปุ่มแล้วฮีโร่เงื้อท่าของคำสั่งนั้น (กดไม่ได้ = ไม่โชว์)
func _preview(b: Button, kind: String, id := "") -> void:
	if b.disabled:
		return
	b.mouse_entered.connect(func() -> void:
		if not _busy:
			scene.preview(kind, id))
	b.mouse_exited.connect(func() -> void:
		if not _busy:
			scene.preview(""))


## ผลึก Focus: กดเพื่อเลือกว่าจะใช้กี่ก้อนกับคำสั่งนี้ (กดก้อนเดิมซ้ำ = ยกเลิก)
func _focus_row(hero: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	for i in CCBalance.FOCUS_MAX:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(26, TILE.y)
		for s in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		var pic := UiKit.picture("focus_on" if i < _focus_pick else "focus", 28 if i < _focus_pick else 22)
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.add_child(pic)
		b.disabled = i >= hero.focus
		pic.modulate = Color(0.32, 0.3, 0.36, 0.8) if b.disabled else Color.WHITE
		b.pressed.connect(func() -> void:
			_focus_pick = i if _focus_pick == i + 1 else i + 1
			_refresh())
		_tip.attach(b, func() -> Array: return ["Focus %d / %d" % [hero.focus, CCBalance.FOCUS_MAX],
			"Click to spend: +%d%% on every check, per crystal." % roundi(CCBalance.FOCUS_CHANCE_BONUS)])
		row.add_child(b)
	return row


## เทิร์นป้องกัน: มอนสเตอร์ประกาศท่าแล้ว ผู้เล่นเลือกวิธีรับ
func _build_defense(hero: Dictionary, mon: Dictionary) -> void:
	var skill: String = state.pending.skill
	var d := CCBattle.action_def(mon, skill)
	_banner.text = "%s readies %s - defend!" % [mon.name, d.name]
	var pct := roundi(CCBattle.action_chance(mon, skill) * 100)
	var most := CCBattle.damage_for(mon, hero, skill, d.slots)
	# ท่าที่กำลังจะโดน (ดูอย่างเดียว)
	var threat := _tile("attack_melee" if skill == "attack" else skill, d.name, "max %d" % most, pct)
	threat.add_theme_stylebox_override("normal", UiKit.panel(3, 0.7, Color(0.85, 0.3, 0.25)))
	threat.add_theme_stylebox_override("hover", UiKit.panel(3, 0.9, Color(0.95, 0.4, 0.3)))
	threat.add_theme_stylebox_override("pressed", UiKit.panel(3, 0.9, Color(0.95, 0.4, 0.3)))
	threat.mouse_default_cursor_shape = Control.CURSOR_HELP
	_tip.attach(threat, func() -> Array: return ["Incoming: %s" % d.name, "%d checks, %d%% each\nUp to %d damage%s" % [d.slots, pct, most, " (tech)" if d.kind == "magic" else ""]])
	_controls.add_child(threat)
	_controls.add_child(UiKit.label(18, MUTED, "›"))
	for defense: String in CCBalance.DEFENSES:
		var dd: Dictionary = CCBalance.DEFENSES[defense]
		var e := CCAi.exchange(state, CCBattle.MONSTER, skill, 0, defense, _focus_pick)
		var chance := roundi(CCBattle.defense_chance(hero, defense, skill, _focus_pick, mon) * 100)
		var b := _tile(defense, dd.name, "~%d dmg" % roundi(e.taken), chance)
		var body := "%d check%s on %s, %d%%%s\nExpected damage ~%d" % [dd.slots, "s" if dd.slots > 1 else "", GameData.stat_label(CCBattle.defense_stat(defense, skill, mon)),
			chance, " each" if dd.slots > 1 else "", roundi(e.taken)]
		if e.counter > 0:
			body += ", hit back ~%d" % roundi(e.counter)
		body += "\n" + CCBalance.DEFENSE_TEXT[defense]
		b.disabled = not CCBattle.can_defend_with(hero, defense)
		_dim(b)
		var warn := "A Juggernaut can't do this" if b.disabled else ""
		b.pressed.connect(_do.bind({"type": "defend", "defense": defense, "focus": _focus_pick}))
		_preview(b, defense)
		_tip.attach(b, func() -> Array: return [dd.name, body, warn])
		_controls.add_child(b)
	_add_item_buttons("defense") # ไอเทมหรือหนี = สละการป้องกัน
	_controls.add_child(_flee_button(hero, true))


func _build_end() -> void:
	var titles := {"win": "Victory!", "lose": "Defeat...", "run": "You got away."}
	_banner.text = titles.get(state.result, "")
	_clear(_slots)
	if state.stolen_gold > 0:
		_controls.add_child(UiKit.chip("gold", "+%d stolen" % state.stolen_gold, 22, GOLD))
	var b := Button.new()
	b.text = "Continue"
	b.custom_minimum_size = Vector2(150, 34)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(_close)
	_controls.add_child(b)
	b.focus_mode = Control.FOCUS_ALL # กด Enter ไปต่อได้
	b.grab_focus.call_deferred()


func _update_cards() -> void:
	for i in 2:
		var u: Dictionary = state.units[i]
		var c: Dictionary = _cards[i]
		c.title.text = u.name
		c.hp.max_value = u.max_hp
		c.hp.value = _shown_hp[i]
		c.num.text = "%d / %d" % [_shown_hp[i], u.max_hp]
		if _busy:
			continue # ระหว่าง animation ยังไม่โชว์สถานะใหม่ (กันสปอยล์ผล)
		_clear(c.tags)
		for s: Array in _statuses(u):
			c.tags.add_child(UiKit.chip(s[0], s[1], 18))
		for chip in c.tags.get_children():
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE # ชี้ที่การ์ดทั้งใบ


## สถานะที่ติดอยู่: [ไอคอน, ตัวเลข, คำอธิบาย]
func _statuses(u: Dictionary) -> Array:
	var out := []
	if u.guarding:
		out.append(["guard", "", "Guarding: half damage"])
	if u.stunned:
		out.append(["stun", "", "Stunned: loses the next turn"])
	if u.burn > 0:
		out.append(["burn", str(u.burn), "Burn / poison: %d more turns" % u.burn])
	if u.get("drone", 0) > 0:
		out.append(["deploy_drone", str(u.drone), "Drone: %d more turns" % u.drone])
	if u.get("barrier", 0) > 0:
		out.append(["barrier", str(u.barrier), "Barrier: absorbs %d damage" % u.barrier])
	return out


func _card_tip(i: int) -> Array:
	var u: Dictionary = state.units[i]
	var body := "ATK %d   ARM %d   TEC %d\nSPD %d   LCK %d (crit %d%%)" % [u.stats.atk, u.stats.def, u.stats.mag, u.stats.spd,
		u.stats.get("lck", 0), roundi(CCBattle.crit_chance(u) * 100)]
	if not _busy:
		for s: Array in _statuses(u):
			body += "\n" + s[2]
	return ["%s%s" % [u.name, " - %s" % u.job if u.job != "" else ""], body]


func _append_log(e: Dictionary) -> void:
	var t := event_text(e, _names())
	if t != "":
		_log.append_text(t + "\n")


func _names() -> Array:
	return [state.units[0].name, state.units[1].name]


func _name(i: int) -> String:
	return state.units[i].name


## ชื่อท่า/วิธีป้องกันใน event (Attack ใช้ชื่อตามอาวุธที่ engine บันทึกไว้)
static func move_name(e: Dictionary) -> String:
	if e.get("defense", false):
		return CCBalance.DEFENSES[e.skill].name
	return e.get("name", CCBalance.ACTIONS[e.skill].name)


static func event_text(e: Dictionary, names: Array) -> String:
	match e.t:
		"start":
			return "%s vs %s" % [e.hero, e.monster]
		"round":
			return "-- Round %d --" % e.round
		"check":
			var marks := ""
			for r in e.slots:
				marks += "●" if r == 1 else "✕"
			var what := move_name(e)
			return "%s: %s %s%s%s" % [names[e.unit], what, marks, " PERFECT" if e.perfect and e.skill != "flee" else "",
				" (Second Chance re-rolled slot %d)" % (e.rerolled + 1) if e.get("rerolled", -1) >= 0 else ""]
		"heal":
			return "%s recovers %d HP (%s)" % [names[e.unit], e.amount, {"regen": "Auto-Repair", "guard": "Adrenal Surge", "drain": "Blood Siphon"}.get(e.cause, e.cause)]
		"barrier":
			return "Barrier absorbs %d (%d left)" % [e.amount, e.left]
		"intent":
			return "%s prepares %s!" % [names[e.unit], move_name(e)]
		"miss":
			return "%s missed!" % names[e.unit]
		"dodge":
			return "%s dodged!" % names[e.unit]
		"damage":
			var why: String = {"burn": " - over time", "counter": " - counter!", "item": " - item", "drone": " - drone", "hp_cost": " - paid HP"}.get(e.cause, "")
			return "%s takes %d (%d HP left)%s" % [names[e.unit], e.amount, e.hp, why]
		"effect":
			match e.effect:
				"focus":
					return "%s blocked perfectly: +1 Focus" % names[e.unit]
				"crit":
					return "CRITICAL HIT by %s!" % names[e.unit]
				"stun":
					return "%s is stunned!" % names[e.unit]
				"burn":
					return "%s is burning!" % names[e.unit]
				"poison":
					return "%s is poisoned!" % names[e.unit]
				"drone":
					return "%s deploys a drone! (%d dmg x %d turns)" % [names[e.unit], e.damage, e.turns]
				"steal":
					return "Stole %d Gold!" % e.gold
		"stunned":
			return "%s is stunned and loses the turn" % names[e.unit]
		"guard":
			return "%s guards" % names[e.unit]
		"item":
			var extra := " (+%d HP)" % e.heal if e.heal > 0 else ""
			for k in e.get("buff", {}):
				extra += " (%s +%d)" % [GameData.stat_label(k), e.buff[k]]
			return "%s used %s%s" % [names[e.unit], e.item, extra]
		"flee_failed":
			return "%s couldn't escape!" % names[e.unit]
		"end":
			return {"win": "Victory!", "lose": "Defeated...", "run": "Escaped."}.get(e.result, "")
	return ""


# ================================================================ สร้าง UI
## ฉากเต็มจอ · บน = การ์ดเล็กสองฝั่ง + ข้อความกับช่องเช็ค · ล่าง = แถบไอคอนคำสั่ง · รายละเอียดขึ้นเมื่อชี้ (HoverTip)
func _build() -> void:
	var block := ColorRect.new() # กันคลิกทะลุไปกระดาน
	block.color = Color.BLACK
	block.set_anchors_preset(Control.PRESET_FULL_RECT)
	block.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(block)
	scene = BattleStage.new()
	add_child(scene)
	var gear: Dictionary = state.config.hero.get("attack_def", {})
	scene.build(place, state.units[0].job, state.units[1].name, _weapon_type(gear.get("name", "")))
	_pops = Control.new()
	_pops.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pops.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pops)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	add_child(margin)
	var main := VBoxContainer.new()
	main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(main)
	_tip = HoverTip.new()

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 10)
	main.add_child(top)
	for i in 2:
		_cards.append(_make_card(i))
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_cards[CCBattle.MONSTER].root)
	top.add_child(mid)
	top.add_child(_cards[CCBattle.HERO].root)
	_banner = _label(17, GOLD)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_outlined(_banner)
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
	_error = _label(14, BAD_COLOR)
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


## บันทึกการต่อสู้: พับเป็นไอคอนใต้การ์ดมอนสเตอร์ ชี้เพื่อดู กดเพื่อเปิดค้าง
func _build_log() -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(30, 30)
	_style_tile(b)
	var pic := UiKit.picture("log", 20)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(pic)
	b.position = Vector2(10, 84)
	add_child(b)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.panel(8, 0.88))
	box.position = Vector2(46, 84)
	box.custom_minimum_size = Vector2(250, 150)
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


## ชนิดอาวุธจากชื่อท่า Attack (ท่าพื้นฐานของอาวุธแต่ละชนิดชื่อไม่ซ้ำกัน)
static func _weapon_type(attack_name: String) -> String:
	for k: String in CCBalance.WEAPON_TYPES:
		if CCBalance.WEAPON_TYPES[k].attack.name == attack_name:
			return k
	return CCBalance.DEFAULT_WEAPON_TYPE


func _make_card(i: int) -> Dictionary:
	var root := PanelContainer.new()
	root.add_theme_stylebox_override("panel", UiKit.panel(6))
	root.custom_minimum_size = Vector2(196, 0)
	root.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)
	var title := UiKit.label(14, Color.WHITE)
	box.add_child(title)
	var hp := UiKit.bar(Color(0.36, 0.62, 0.38) if i == 0 else Color(0.76, 0.28, 0.23), 15)
	box.add_child(hp)
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 8)
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tags)
	_tip.attach(root, _card_tip.bind(i))
	return {"root": root, "title": title, "hp": hp, "num": UiKit.bar_text(hp), "tags": tags}


## ปุ่มไอคอนของแถบคำสั่ง (name ว่าง = ปุ่มแคบสำหรับไอเทม) · pct = โอกาสต่อช่อง · cost = Focus ที่ใช้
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
		row.add_child(UiKit.label(11, MUTED, short))
	for i in cost: # ผลึกมุมขวาบน = ท่านี้กิน Focus
		var gem := UiKit.picture("focus", 13)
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


## ปุ่มที่กดไม่ได้จางทั้งใบ
func _dim(b: Button) -> void:
	b.modulate = Color(0.6, 0.58, 0.62, 0.75) if b.disabled else Color.WHITE


func _label(size: int, color: Color, text := "") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## ขอบเข้มให้อ่านออกบนฉากสว่าง
func _outlined(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0.09, 0.05, 0.05))
	l.add_theme_constant_override("outline_size", 9)
	return l


func _clear(node: Node) -> void:
	UiKit.clear(node)
