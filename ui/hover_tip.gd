class_name HoverTip
extends PanelContainer
## กรอบรายละเอียดที่ขึ้นเมื่อเอาเมาส์ชี้ (วางเหนือ/ใต้สิ่งที่ชี้ ไม่ล้นจอ)
##   tip.attach(control, func(): return ["หัวข้อ", "รายละเอียด", "คำเตือน (ไม่ใส่ก็ได้)"])

const WRAP := 54 # ตัวอักษรต่อบรรทัด

var beside: Control # ใส่ = กรอบขึ้นด้านซ้ายของแผงนี้แทน (ไม่บังไอคอนแถวอื่น)

var _title: Label
var _body: Label
var _warn: Label
var _owner_id := 0


func _init() -> void:
	add_theme_stylebox_override("panel", UiKit.panel(9, 0.94))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 20
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_title = UiKit.label(15, UiKit.GOLD)
	_body = UiKit.label(13, Color(0.93, 0.9, 0.86))
	_warn = UiKit.label(13, UiKit.BAD)
	for l: Label in [_title, _body, _warn]:
		box.add_child(l)


func attach(c: Control, info: Callable) -> void:
	var id := c.get_instance_id()
	c.mouse_entered.connect(func() -> void: open(c, info.call()))
	c.mouse_exited.connect(func() -> void: close(id))
	c.tree_exiting.connect(func() -> void: close(id))


func open(c: Control, info: Array) -> void:
	_owner_id = c.get_instance_id()
	_title.text = info[0]
	_body.text = wrap_text(info[1]) if info.size() > 1 else ""
	_warn.text = wrap_text(info[2]) if info.size() > 2 else ""
	_body.visible = _body.text != ""
	_warn.visible = _warn.text != ""
	visible = true
	size = get_combined_minimum_size()
	var at := c.get_global_rect()
	var screen := get_viewport_rect().size
	var y := at.position.y - size.y - 8
	if y < 6:
		y = at.end.y + 8
	if beside != null:
		global_position = Vector2(beside.get_global_rect().position.x - size.x - 6, clampf(at.position.y - 6, 6, maxf(6, screen.y - size.y - 6)))
		return
	global_position = Vector2(clampf(at.get_center().x - size.x * 0.5, 8, maxf(8, screen.x - size.x - 8)), minf(y, screen.y - size.y - 6))


func close(id: int) -> void:
	if id == _owner_id:
		_owner_id = 0
		visible = false


## ตัดบรรทัดตามคำ
static func wrap_text(text: String) -> String:
	var out := PackedStringArray()
	for line in text.split("\n"):
		var now := ""
		for word in line.split(" "):
			if now != "" and now.length() + word.length() + 1 > WRAP:
				out.append(now)
				now = word
			else:
				now = word if now == "" else now + " " + word
		out.append(now)
	return "\n".join(out)
