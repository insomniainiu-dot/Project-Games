class_name ShipyardWindow
extends CanvasLayer
## หน้าต่างอู่ Anvil Dock: ซ้าย = ยาน ซ่อม ชุดซ่อม โมดูล · ขวา = อัปเกรดชิ้นส่วน (ตอนนี้ → ถัดไป)
##   await window.open(state)

signal closed

var _state: GameState
var _panel: PanelContainer
var _left: VBoxContainer
var _rows: VBoxContainer
var _tip: HoverTip
var _wealth: HBoxContainer


func _init() -> void:
	layer = 6
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.01, 0.02, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiKit.panel(14, 0.95))
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mid)
	mid.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var title := UiKit.label(19, UiKit.GOLD, "ANVIL DOCK")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_wealth = HBoxContainer.new()
	_wealth.add_theme_constant_override("separation", 14)
	top.add_child(_wealth)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	box.add_child(body)
	_left = VBoxContainer.new()
	_left.custom_minimum_size = Vector2(290, 0)
	_left.add_theme_constant_override("separation", 7)
	body.add_child(_left)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 5)
	body.add_child(_rows)
	_tip = HoverTip.new()
	add_child(_tip)


func open(state: GameState) -> void:
	_state = state
	visible = true
	refresh()
	await closed
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


func _button(text: String, width := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 30)
	b.add_theme_font_size_override("font_size", 14)
	b.focus_mode = Control.FOCUS_NONE
	return b


func refresh() -> void:
	var s := _state.ship
	var p := _state.player
	UiKit.clear(_wealth)
	_wealth.add_child(UiKit.chip("gold", str(p.gold), 20, UiKit.GOLD))
	_wealth.add_child(UiKit.chip("salvage", str(s.scrap), 20, UiKit.GOLD))
	UiKit.clear(_rows)
	for part: String in SpaceData.PARTS:
		_rows.add_child(_part_row(part))
	UiKit.clear(_left)
	_build_ship(s, p)
	_panel.reset_size()


func _part_row(part: String) -> Control:
	var s := _state.ship
	var lv: int = s.levels[part]
	var d: Dictionary = SpaceData.PARTS[part]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.panel(5, 0.6, Color(0.7, 0.55, 0.32, 0.4)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	row.add_child(UiKit.picture("ship_" + part, 32))
	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(290, 0)
	mid.add_theme_constant_override("separation", 0)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mid)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(head)
	var name_label := UiKit.label(14, Color.WHITE, d.name)
	name_label.custom_minimum_size = Vector2(92, 0)
	head.add_child(name_label)
	for i in SpaceData.MAX_LEVEL:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(16, 6)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.color = UiKit.GOLD if i < lv else Color(0.3, 0.27, 0.27)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(pip)
	var now := SpaceData.effect_text(part, lv)
	if lv < SpaceData.MAX_LEVEL:
		now += "  →  " + SpaceData.effect_text(part, lv + 1)
	mid.add_child(UiKit.label(12, UiKit.MUTED, now))
	var why := s.why_not(part, _state.player.gold)
	var b := Button.new()
	b.custom_minimum_size = Vector2(128, 34)
	b.focus_mode = Control.FOCUS_NONE
	b.name = part
	if lv >= SpaceData.MAX_LEVEL:
		b.text = "MAX"
	else:
		var c := SpaceData.upgrade_cost(lv)
		var price := HBoxContainer.new()
		price.set_anchors_preset(Control.PRESET_FULL_RECT)
		price.alignment = BoxContainer.ALIGNMENT_CENTER
		price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for x: Array in [["gold", c.gold, _state.player.gold], ["salvage", c.scrap, s.scrap]]:
			var chip := UiKit.chip(x[0], str(x[1]), 18, Color.WHITE if x[2] >= x[1] else UiKit.BAD)
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			price.add_child(chip)
		b.add_child(price)
	b.disabled = why != ""
	b.pressed.connect(func() -> void:
		if s.upgrade(part, _state.player):
			_state.notify()
			refresh())
	_tip.attach(b, func() -> Array: return [("Upgrade " if lv > 0 else "Install ") + d.name, d.desc, why])
	_tip.attach(card, func() -> Array: return [d.name, d.desc])
	row.add_child(b)
	return card


func _build_ship(s: ShipState, p: PlayerStats) -> void:
	var sheet := SpaceKit.tex("ship%d" % s.look())
	var h := sheet.get_height()
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = Rect2(h * 2 + h * 0.14, h * 0.2, h * 0.76, h * 0.56)
	var pic := TextureRect.new()
	pic.texture = cut
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(290, 176)
	_left.add_child(pic)
	var bar := UiKit.bar(Color(0.36, 0.62, 0.38), 17)
	bar.max_value = s.max_hull()
	bar.value = s.hull
	UiKit.bar_text(bar).text = "Hull %d / %d" % [s.hull, s.max_hull()]
	_left.add_child(bar)
	var line := HBoxContainer.new()
	_left.add_child(line)
	var need := s.max_hull() - s.hull
	var fix := _button("Repair  (%d Gold)" % s.repair_cost() if need > 0 else "Hull is fine", 142)
	fix.disabled = need <= 0 or p.gold <= 0
	fix.pressed.connect(func() -> void:
		s.buy_repair(p)
		_state.notify()
		refresh())
	_tip.attach(fix, func() -> Array: return ["Repair", "Fixes as much of the hull as you can pay for."])
	line.add_child(fix)
	var kit := _button("Kit %d/%d  (%d Gold)" % [s.kits, SpaceData.KITS_MAX, SpaceData.KIT_PRICE], 142)
	kit.disabled = s.kits >= SpaceData.KITS_MAX or p.gold < SpaceData.KIT_PRICE
	kit.pressed.connect(func() -> void:
		p.gold -= SpaceData.KIT_PRICE
		s.kits += 1
		_state.notify()
		refresh())
	_tip.attach(kit, func() -> Array: return ["Repair kit", "Use it in a ship battle to restore %d%% hull." % roundi(SpaceData.KIT_HEAL * 100)])
	line.add_child(kit)
	# ---- โมดูล
	_left.add_child(UiKit.label(13, UiKit.GOLD, "Modules  (%d / %d fitted)" % [s.modules.size(), SpaceData.MODULE_SLOTS]))
	var grid := HFlowContainer.new()
	grid.custom_minimum_size = Vector2(290, 0)
	_left.add_child(grid)
	for id: String in s.modules + s.module_bag:
		var on := s.modules.has(id)
		var b := _button(SpaceData.MODULES[id].name)
		b.modulate = Color.WHITE if on else Color(0.72, 0.7, 0.74)
		b.text = ("● " if on else "○ ") + b.text
		b.pressed.connect(func() -> void:
			s.toggle_module(id)
			_state.notify()
			refresh())
		_tip.attach(b, func() -> Array: return [SpaceData.MODULES[id].name, SpaceData.MODULES[id].desc + ("\nClick to take it out." if on else "\nClick to fit it.")])
		grid.add_child(b)
	var stock := s.stock_module(_state.day)
	if stock != "":
		var m: Dictionary = SpaceData.MODULES[stock]
		var buy := _button("Buy %s  (%d Gold)" % [m.name, SpaceData.MODULE_PRICE])
		buy.disabled = p.gold < SpaceData.MODULE_PRICE
		buy.pressed.connect(func() -> void:
			p.gold -= SpaceData.MODULE_PRICE
			s.add_module(stock)
			_state.notify()
			refresh())
		_tip.attach(buy, func() -> Array: return [m.name, m.desc + "\nThe dock has a different module every day.", "Not enough Gold" if buy.disabled else ""])
		_left.add_child(buy)
	elif s.modules.is_empty() and s.module_bag.is_empty():
		_left.add_child(UiKit.label(12, UiKit.MUTED, "None yet."))
	var push := Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left.add_child(push)
	var out := _button("Leave dock")
	out.pressed.connect(func() -> void: closed.emit())
	_left.add_child(out)
