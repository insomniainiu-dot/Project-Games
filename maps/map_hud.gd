class_name MapHud
extends CanvasLayer
## HUD ของแผนที่ 1/2: ข้อความทุกส่วนมีพื้นหลังทึบแสงบางส่วน อ่านออกไม่ว่าฉากข้างหลังเป็นอะไร
## เรียงเป็นคอลัมน์ซ้าย (ชื่อด่าน / เทิร์น+ปุ่ม / ผู้เล่น / คำแนะนำ) ให้แคบพอไม่บังตัวละครกลางจอ

const MARGIN := 14.0
const HELP := "Space: roll / move    Arrows / Tab / mouse: pick tile    E: equipment    P: passive    Wheel: zoom    M: map view"

var turn_label: Label
var dice_label: Label
var info_label: Label
var message_label: Label
var banner: Label
var standings: RichTextLabel
var roll_button: Button
var equip_button: Button
var passive_button: Button
var dice: Array[Dice] = []

var _info_panel: PanelContainer


## เรียกหลัง add_child แล้ว
func build(title: String, legend_rows: PackedStringArray) -> void:
	var screen := get_viewport().get_visible_rect().size

	var column := VBoxContainer.new()
	column.position = Vector2(MARGIN, MARGIN)
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	column.add_child(_panel(_label(title, 18)))

	var turn_box := VBoxContainer.new()
	turn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 18)
	turn_label = _label("", 26)
	top.add_child(turn_label)
	dice_label = _label("", 20)
	dice_label.custom_minimum_size.x = 160 # กันกรอบยืดหดตามข้อความลูกเต๋า
	top.add_child(dice_label)
	turn_box.add_child(top)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	roll_button = _button("Roll Dice", 130)
	row.add_child(roll_button)
	equip_button = _button("Equip", 84)
	row.add_child(equip_button)
	passive_button = _button("Passive", 140)
	row.add_child(passive_button)
	turn_box.add_child(row)
	column.add_child(_panel(turn_box))

	standings = _rich_text(16)
	column.add_child(_panel(standings))

	info_label = _label("", 16)
	_info_panel = _panel(info_label)
	column.add_child(_info_panel)

	# คำอธิบายสีช่อง มุมขวาบน
	var legend := _rich_text(16)
	legend.text = "\n".join(legend_rows)
	var legend_panel := _panel(legend)
	add_child(legend_panel)
	legend_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	legend_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	var help_panel := _panel(_label(HELP, 15))
	add_child(help_panel)
	help_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	help_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN

	for i in 2:
		var die := Dice.new()
		die.position = Vector2(screen.x - 170 + i * 100, screen.y - 80)
		die.roll_duration = 0.8 + i * 0.25
		add_child(die)
		dice.append(die)

	message_label = _centered(28, 400) # ใต้ตัวละคร ไม่บังหน้า
	banner = _centered(30, 372)


func _process(_delta: float) -> void:
	if _info_panel:
		_info_panel.visible = info_label.text != ""


## ปุ่ม Passive บอกแต้มที่ยังไม่ได้ใช้ (เรืองทองเมื่อมีแต้ม)
func set_passive_points(n: int) -> void:
	passive_button.text = "Passive +%d" % n if n > 0 else "Passive"
	passive_button.modulate = Color(1.6, 1.4, 0.7) if n > 0 else Color.WHITE


static func _style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.1, 0.78)
	sb.border_color = Color(0.85, 0.68, 0.35, 0.7)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _panel(content: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style())
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE # คลิกทะลุไปเลือกช่องได้เหมือนเดิม
	p.add_child(content)
	return p


## ข้อความกลางจอ กรอบพอดีตัวอักษร ซ่อนไว้ก่อน
func _centered(font_size: int, top: float) -> Label:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.offset_top = top
	var l := _label("", font_size)
	l.add_theme_stylebox_override("normal", _style())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	l.visible = false
	row.add_child(l)
	return l


func _button(text: String, width: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 42)
	b.add_theme_font_size_override("font_size", 21)
	b.focus_mode = Control.FOCUS_NONE
	# ปุ่มปกติของ Godot กลืนกับกรอบมืด จึงใส่สีเอง
	var colors := {
		"normal": Color(0.36, 0.26, 0.16),
		"hover": Color(0.5, 0.36, 0.2),
		"pressed": Color(0.26, 0.18, 0.11),
		"disabled": Color(0.18, 0.16, 0.18),
	}
	for state: String in colors:
		var sb := StyleBoxFlat.new()
		sb.bg_color = colors[state]
		sb.set_corner_radius_all(6)
		b.add_theme_stylebox_override(state, sb)
	return b


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _rich_text(font_size: int) -> RichTextLabel:
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.scroll_active = false
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.add_theme_font_size_override("normal_font_size", font_size)
	t.add_theme_constant_override("outline_size", 4)
	t.add_theme_color_override("font_outline_color", Color.BLACK)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
