class_name Hud
extends CanvasLayer
## แถบสถานะผู้เล่น มุมขวาบน: ชื่อ HP EXP + ไอคอนสั้น ๆ รายละเอียดทั้งหมดขึ้นเมื่อเอาเมาส์ชี้

const WIDTH := 212.0

var _name: Label
var _level: Label
var _hp_bar: ProgressBar
var _hp_num: Label
var _xp_bar: ProgressBar
var _wealth: HBoxContainer
var _gear: HBoxContainer
var _extra: HBoxContainer
var _tip: HoverTip
var _p: PlayerStats


func _init() -> void:
	layer = 2
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.panel(8, 0.8))
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -WIDTH - 12
	panel.offset_right = -12
	panel.offset_top = 12
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(panel)
	_tip = HoverTip.new()
	_tip.beside = panel
	add_child(_tip)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)

	# ---- ชื่อ + หลอด (ชี้ = ค่าพลัง)
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 3)
	who.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_child(who)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_child(line)
	_name = UiKit.label(14, Color.WHITE)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_name)
	_level = UiKit.label(13, UiKit.GOLD)
	line.add_child(_level)
	_hp_bar = UiKit.bar(Color(0.76, 0.24, 0.27), 15)
	_hp_num = UiKit.bar_text(_hp_bar)
	who.add_child(_hp_bar)
	_xp_bar = UiKit.bar(Color(0.78, 0.62, 0.3), 4)
	who.add_child(_xp_bar)
	_tip.attach(who, _stats_tip)

	_wealth = _row(box, 10)
	_gear = _row(box, 8)
	_extra = _row(box, 10)


func _row(box: VBoxContainer, gap: int) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(r)
	return r


func refresh(p: PlayerStats, day: int) -> void:
	_p = p
	_name.text = p.name
	_level.text = "Lv %d" % p.level
	_hp_bar.max_value = p.max_hp()
	_hp_bar.value = p.hp
	_hp_num.text = "%d / %d" % [p.hp, p.max_hp()]
	_xp_bar.max_value = p.exp_needed()
	_xp_bar.value = p.xp
	for r: HBoxContainer in [_wealth, _gear, _extra]:
		UiKit.clear(r)

	# ---- เงิน วัน เมือง
	var towns := [p.freed_in(p.stage), GameData.stage_towns(p.stage).size()]
	_chip(_wealth, "gold", str(p.gold), ["Gold", "%d Gold" % p.gold])
	_chip(_wealth, "day", str(day), ["Day %d" % day, ""])
	_chip(_wealth, "town", "%d/%d" % towns, [GameData.STAGES[p.stage].title, "Towns freed: %d of %d" % towns])

	# ---- อุปกรณ์ gem ไอเทม
	_gear_chip("attack_" + GameData.weapon_type(p.weapon) if p.weapon != "" else "attack_melee", "Weapon", p.weapon)
	_gear_chip("armor", "Armor", p.armor)
	_gear_chip("accessory", "Accessory", p.accessory)
	_chip(_gear, "gem", str(p.gems.size()), ["Skill Gems", _gem_lines(p)], Color.WHITE if not p.gems.is_empty() else UiKit.MUTED)
	_chip(_gear, "bag", str(p.items.size()), ["Bag %d / %d" % [p.items.size(), GameData.MAX_ITEMS], _item_lines(p)])

	# ---- ฝ่าย + เรื่องที่ต้องรู้ (โชว์เมื่อมี)
	_chip(_extra, "karma", str(p.karma), ["Karma %d - %s" % [p.karma, "Syndicate" if p.syndicate else "Concord"], ""])
	_chip(_extra, "renown", str(p.renown), ["Renown %d" % p.renown, "Your standing with the Freeport Guild."])
	_chip(_extra, "scrip", str(p.scrip), ["Scrip %d" % p.scrip, "Guild currency."])
	if p.fatigue > 0:
		_chip(_extra, "fatigue", str(p.fatigue), ["Fatigue %d" % p.fatigue, "Start the next battle with less Focus."], UiKit.BAD)
	if not p.debts.is_empty():
		_chip(_extra, "debt", str(p.debts.size()), ["Debt", "\n".join(PackedStringArray(p.debts.map(func(d: Dictionary) -> String: return "%d Gold due in %d turns" % [d.amount, d.turns])))], UiKit.BAD)


func _chip(row: HBoxContainer, id: String, text: String, info: Array, color := Color.WHITE) -> void:
	var c := UiKit.chip(id, text, 18, color)
	_tip.attach(c, func() -> Array: return info)
	row.add_child(c)


## อุปกรณ์ 1 ช่อง: ไอคอนอย่างเดียว ขอบสีตามระดับ ว่าง = จาง
func _gear_chip(id: String, slot: String, item: String) -> void:
	var c := PanelContainer.new()
	var line := Color(0.5, 0.45, 0.42, 0.6)
	var info := [slot, "Empty"]
	if item != "":
		line = {"rare": Color(0.42, 0.62, 0.92), "epic": Color(0.72, 0.5, 0.92), "unique": UiKit.GOLD}.get(GameData.rarity(item), line)
		var body := PackedStringArray([slot])
		for part: String in [GameData.stat_text(item), GameData.weapon_attack_text(item), GameData.item_lines(item)]:
			if part != "":
				body.append(part)
		info = [GameData.display_name(item), "\n".join(body)]
	c.add_theme_stylebox_override("panel", UiKit.panel(2, 0.6, line))
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	var pic := UiKit.picture(id, 20)
	if item == "":
		pic.modulate = Color(0.45, 0.42, 0.46, 0.7)
	c.add_child(pic)
	_tip.attach(c, func() -> Array: return info)
	_gear.add_child(c)


func _stats_tip() -> Array:
	if _p == null:
		return ["", ""]
	var pts := _p.unspent_points()
	return ["%s - %s Lv %d" % [_p.name, _p.job, _p.level],
		"HP %d / %d\nEXP %d / %d\nATK %d   ARM %d\nTEC %d   SPD %d   LCK %d%s" % [_p.hp, _p.max_hp(), _p.xp, _p.exp_needed(),
			_p.stat("atk"), _p.stat("def"), _p.stat("mag"), _p.stat("spd"), _p.stat("lck"), "\nPassive points to spend: %d" % pts if pts > 0 else ""]]


static func _gem_lines(p: PlayerStats) -> String:
	if p.gems.is_empty():
		return "None"
	return "\n".join(PackedStringArray(p.gems.map(func(g: String) -> String: return GameData.gem_name(g) + ("" if p.gem_fits_weapon(g) else " (doesn't fit this weapon)"))))


## ไอเทมซ้ำรวมเป็นบรรทัดเดียว
static func _item_lines(p: PlayerStats) -> String:
	var lines := PackedStringArray()
	for it: String in p.items:
		var t := it if p.items.count(it) == 1 else "%s x%d" % [it, p.items.count(it)]
		if not lines.has(t):
			lines.append(t)
	return "\n".join(lines) if not lines.is_empty() else "Empty"
