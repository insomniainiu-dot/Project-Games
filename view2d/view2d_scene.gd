class_name View2DScene
extends Node2D
## ฐานของฉาก 2D ทุกฉาก: เลเยอร์ พื้น / ทางดิน / ช่อง / ของตกแต่ง+ตัวละคร (เรียงตาม y) / FX, กล้อง และตัวช่วยวางของ
## มุมมอง top-down 3/4 ยังไม่ตัดสิน (O-02): ถ้าจะเปลี่ยนเป็น isometric แก้ที่ฟังก์ชันแปลงพิกัดของคลาสลูกกับภาพใน View2DArt

const PIXEL_SCALE := 2     # 1 พิกเซลภาพ = กี่พิกเซลจอ (ที่หน้าต่าง 1152x648)
const CAMERA_FOLLOW := 5.0
const DIRT := 4            # ขนาดเม็ดทางดิน (พิกเซล)
const MONSTER_SCALE := 0.5 # สไปรต์มอนสเตอร์เดิมวาดใหญ่ ~2 เท่าของตัวละคร

var ground: Node2D
var tiles: Node2D
var objects: Node2D        # ของที่ยืนบนพื้น เรียงหน้าหลังตาม y
var fx: Node2D
var camera: Camera2D
var dirt: TileMapLayer
var screen_to_world := func(p: Vector2) -> Vector2: return get_canvas_transform().affine_inverse() * p # HD2DRenderer เปลี่ยนเป็นของกล้อง 3D

var _monsters: Array[Sprite2D] = []
var _glows: Array[Sprite2D] = []
var _time := 0.0
var _focus := Vector2.ZERO
var _zoom := 0.0           # ขนาดพิกเซลจอปัจจุบัน (0 = ยังไม่ตั้ง)


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	ground = _layer()
	dirt = TileMapLayer.new()
	var atlas := TileSetAtlasSource.new()
	atlas.texture = View2DArt.dirt_atlas()
	atlas.texture_region_size = Vector2i(DIRT, DIRT)
	for i in 6:
		atlas.create_tile(Vector2i(i, 0))
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(DIRT, DIRT)
	tile_set.add_source(atlas, 0)
	dirt.tile_set = tile_set
	add_child(dirt)
	tiles = _layer()
	objects = _layer()
	objects.y_sort_enabled = true
	fx = _layer()
	camera = Camera2D.new()
	add_child(camera)


func _layer() -> Node2D:
	var n := Node2D.new()
	add_child(n)
	return n


func _process(delta: float) -> void:
	_time += delta
	for s in _monsters:
		s.frame = int(_time * 4.0) % s.hframes
	for i in _glows.size(): # ไฟวูบวาบ
		_glows[i].self_modulate.a = 0.88 + 0.12 * sin(_time * 7.0 + i * 2.1)


# ================================================================ กล้อง
func focus() -> Vector2:
	return _focus


## เลื่อนกล้องไปหา target · pixel_scale = ขนาดพิกเซล (ปัดให้ลงตัวกับพิกเซลจอจริงเสมอ ภาพจึงคม) · fit = ขนาดพื้นที่ที่ต้องเห็นทั้งหมด
func move_camera(target: Vector2, pixel_scale: int, delta: float, fit := Vector2.ZERO) -> void:
	var stretch := maxf(0.01, get_viewport().get_screen_transform().get_scale().x)
	var want := maxf(1.0, roundf(pixel_scale * stretch))
	if fit != Vector2.ZERO:
		var view := get_viewport_rect().size * stretch / fit
		want = minf(view.x, view.y)
	var k := 1.0 - exp(-delta * CAMERA_FOLLOW)
	if _zoom == 0.0: # เฟรมแรก: ไปถึงทันที
		_zoom = want
		_focus = target
	_zoom = lerpf(_zoom, want, k)
	if absf(_zoom - want) < 0.02:
		_zoom = want
	_focus = _focus.lerp(target, k)
	camera.zoom = Vector2.ONE * (_zoom / stretch)
	camera.position = (_focus * _zoom).round() / _zoom


# ================================================================ พื้น
func add_grass(area: Rect2, tint: Color, rng: RandomNumberGenerator) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://textures/grass.png")
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(Vector2.ZERO, area.size)
	s.centered = false
	s.position = area.position.round()
	s.modulate = tint
	ground.add_child(s)
	for i in int(area.get_area() / 26000.0): # หย่อมหญ้าเข้ม/อ่อน ไม่ให้พื้นเรียบซ้ำ
		var p := Sprite2D.new()
		p.texture = View2DArt.ellipse([48, 72, 104][i % 3], [26, 34, 46][i % 3])
		p.modulate = Color(0.05, 0.12, 0.1, 0.16) if i % 2 == 0 else Color(0.75, 0.85, 0.4, 0.07)
		p.position = Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y)).round()
		ground.add_child(p)


## ทางดินจาก a ไป b (a == b = ลานดินกลม) ขอบหยักแบบพิกเซล
func add_dirt(a: Vector2, b: Vector2, radius: float) -> void:
	var r := radius + DIRT * 2.0
	var lo := Vector2i(((a.min(b) - Vector2(r, r)) / DIRT).floor())
	var hi := Vector2i(((a.max(b) + Vector2(r, r)) / DIRT).ceil())
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * DIRT
			var h := View2DArt._hash(x, y)
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) + (h - 0.5) * 5.0
			var cell := Vector2i(x, y)
			if d < radius:
				dirt.set_cell(cell, 0, Vector2i(int(h * 4.0), 0))
			elif d < radius + DIRT and dirt.get_cell_source_id(cell) == -1:
				dirt.set_cell(cell, 0, Vector2i(4 + int(h * 2.0), 0))


# ================================================================ วางของ
## ช่องกระดาน: pos = กึ่งกลางหน้าบนของช่อง
## flat = แผ่นราบบนผิวช่อง (กรอบไฮไลต์) ไม่ใช่ตัวช่อง
func add_tile(pos: Vector2, texture: Texture2D, flat := false) -> Sprite2D:
	var s := Sprite2D.new()
	if flat:
		s.set_meta("flat", true)
	s.texture = texture
	s.position = pos + Vector2(0, View2DArt.LIP / 2.0)
	tiles.add_child(s)
	return s


## ของตกแต่งยืนบนพื้น: pos = ฐานของภาพ
func add_prop(kind: String, pos: Vector2, variant := 0, tint := Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = View2DArt.prop(kind, variant)
	s.centered = false
	var size := s.texture.get_size()
	s.offset = Vector2(-floorf(size.x / 2.0), -size.y)
	s.position = pos.round()
	s.modulate = tint
	s.set_meta("prop", true)
	objects.add_child(s)
	return s


func add_lantern(pos: Vector2) -> void:
	add_prop("lantern", pos)
	add_glow(pos + Vector2(0, -32), Color(1.0, 0.68, 0.36, 0.5), 110.0)


## lift = จุดไฟอยู่สูงจากพื้นกี่พิกเซล (ใช้ในโหมด 2D-HD)
func add_glow(pos: Vector2, color: Color, size: float, lift := 24.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.set_meta("glow", true)
	s.set_meta("lift", lift)
	s.texture = View2DArt.glow()
	s.scale = Vector2.ONE * size / 64.0
	s.position = pos
	s.modulate = color
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fx.add_child(s)
	_glows.append(s)
	return s


func add_label(text: String, pos: Vector2, color: Color, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 36) # วาดใหญ่แล้วย่อ ให้ตัวหนังสือคมตอนกล้องซูม
	l.add_theme_constant_override("outline_size", 14)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_color_override("font_color", color)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.scale = Vector2.ONE * 0.25
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(800, 52)
	l.position = pos - Vector2(100, 6)
	(parent if parent != null else fx).add_child(l)
	return l


## มอนสเตอร์ยืนบนกระดาน (ขยับเองใน _process) คืน node ที่ซ่อน/แสดงได้
func add_monster(monster_id: String, pos: Vector2) -> Node2D:
	var m: Dictionary = GameData.MONSTERS[monster_id]
	var root := Node2D.new()
	root.position = pos
	var s := Sprite2D.new()
	s.texture = load(m.sprite)
	s.hframes = m.frames
	s.vframes = 2
	s.scale = Vector2.ONE * MONSTER_SCALE * float(m.scale)
	s.modulate = m.tint
	var h := s.texture.get_height() / 2.0
	s.offset.y = -h / 2.0
	var shadow := Sprite2D.new()
	shadow.texture = View2DArt.ellipse(30, 10)
	shadow.scale = Vector2.ONE * float(m.scale)
	shadow.modulate = Color(0, 0, 0, 0.4)
	shadow.set_meta("flat", true)
	root.add_child(shadow)
	root.add_child(s)
	objects.add_child(root)
	_monsters.append(s)
	root.tree_exiting.connect(func(): _monsters.erase(s))
	return root


## ลูกศรเด้งที่จุด pos ซึ่งสูงจากพื้น lift พิกเซล
func add_arrow(pos: Vector2, lift: float) -> Node2D:
	var root := Node2D.new()
	root.set_meta("lift", lift)
	root.position = pos
	var s := Sprite2D.new()
	s.texture = View2DArt.arrow()
	root.add_child(s)
	fx.add_child(root)
	var bob := s.create_tween().set_loops()
	bob.tween_property(s, "position:y", -6.0, 0.4).set_trans(Tween.TRANS_SINE)
	bob.tween_property(s, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	return root
