class_name UiKit
## ของใช้ร่วมของ UI แบบไอคอน: รูปไอคอน กล่องโปร่ง ชิปไอคอน+ตัวเลข หลอดเลือด
## รูปไอคอนวาดด้วย scripts/tools/gen_ui_icons.gd (ui/icons/<ชื่อ>.png)

const GOLD := Color(0.95, 0.8, 0.45)
const MUTED := Color(0.75, 0.72, 0.8)
const BAD := Color(1.0, 0.5, 0.45)
const GOOD := Color(0.55, 0.92, 0.58)
const LINE := Color(0.7, 0.55, 0.32, 0.9)


static func icon(id: String) -> Texture2D:
	var path := "res://ui/icons/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else load("res://ui/icons/item.png")


## ไอคอนของไอเทมใช้แล้วหมด ("Big Medkit" → item_big_medkit, ไม่มีรูป = ถุง)
static func item_icon(item_name: String) -> String:
	return "item_" + item_name.to_lower().replace(" ", "_")


static func panel(pad := 6, alpha := 0.78, line := LINE) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.055, 0.06, alpha)
	sb.border_color = line
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(pad)
	return sb


static func label(size: int, color: Color, text := "") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.04))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func picture(id: String, px: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = icon(id)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR # รูปขยายไว้ 4 เท่าแล้ว ย่อแบบนี้ขอบพิกเซลเท่ากันทุกขนาดจอ
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## ไอคอน + ตัวเลขสั้น ๆ (ชี้ได้)
static func chip(id: String, text := "", px := 18, color := Color.WHITE) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(picture(id, px))
	if text != "":
		row.add_child(label(13, color, text))
	return row


## หลอดบาง ๆ มีตัวเลขทับ
static func bar(color: Color, height: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(0, height)
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(2)
	b.add_theme_stylebox_override("fill", fill)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.02, 0.02, 0.02, 0.8)
	back.set_corner_radius_all(2)
	b.add_theme_stylebox_override("background", back)
	return b


static func bar_text(b: ProgressBar) -> Label:
	var l := label(12, Color.WHITE)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	return l


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
