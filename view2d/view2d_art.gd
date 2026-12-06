class_name View2DArt
extends RefCounted
## ภาพพิกเซลที่วาดด้วยโค้ด (ช่องกระดาน ไอคอน ต้นไม้ บ้าน ตะเกียง ฯลฯ) ใช้จนกว่าจะมีไฟล์ภาพจริงใน assets/
## ทุกภาพขนาด 1x ขอบเข้ม 1 px แสงจากซ้ายบน ไม่มีเงาตกพื้นในภาพ (ART_DIRECTION ข้อ 3)
##   sprite.texture = View2DArt.tile("battle", Color.RED)
##   sprite.texture = View2DArt.prop("tree", 2)   # ชื่อ + แบบที่ (variant)

const TILE := 48          # กว้างช่อง (หน้าบน TILE x TILE-LIP)
const LIP := 8            # ขอบหน้าช่อง ให้ดูมีความหนา
const OUTLINE := Color(0.09, 0.08, 0.13)
const CLEAR := Color(0, 0, 0, 0)

## สีช่องของกระดานหลัก (แผนที่ 1/2 ใช้ TYPE_COLORS ของกระดานนั้น)
const TILE_COLORS := {
	"castle": Color("e8c46a"), "town": Color("e08a3c"), "shop": Color("3fb5b0"), "smithy": Color("b8683a"),
	"battle": Color("d0433f"), "item": Color("5bb85a"), "gold": Color("ecc43c"), "trap": Color("8b4a9c"),
	"event": Color("6f7fe0"), "empty": Color("8f98a3"),
}
const WOOD := Color("7a5236")
const STONE := Color("8d929b")
const FIRE := Color("ffb347")

static var _cache := {}


# ================================================================ ช่องกระดาน
static func tile(type: String, color: Color, width := TILE) -> Texture2D:
	var key := "tile_%s_%s_%d" % [type, color.to_html(), width]
	if _cache.has(key):
		return _cache[key]
	var top := width - LIP
	var img := _image(width, width)
	var stone := Color("a39d92")
	_rect(img, 0, 0, width, width, OUTLINE)
	_rect(img, 1, top, width - 2, LIP - 1, stone.darkened(0.5))
	for x in range(1, width - 1, 12): # รอยต่อหินที่ขอบหน้า
		_rect(img, x, top, 1, LIP - 1, stone.darkened(0.7))
	for y in range(1, top):
		for x in range(1, width - 1):
			img.set_pixel(x, y, stone.darkened(0.12 * _hash(x / 2, y / 2)))
	_rect(img, 1, 1, width - 2, 1, stone.lightened(0.35))
	_rect(img, 1, 1, 1, top - 1, stone.lightened(0.2))
	# หน้าช่องสีตามชนิด ขอบบนเข้ม (ดูบุ๋มลงไปในหิน)
	var face := color.lerp(Color("5a5560"), 0.3)
	for y in range(4, top - 3):
		for x in range(4, width - 4):
			img.set_pixel(x, y, face.darkened(0.14 * _hash(x / 2 + 31, y / 2)))
	_rect(img, 4, 4, width - 8, 1, face.darkened(0.45))
	_rect(img, 4, 4, 1, top - 7, face.darkened(0.35))
	var icon := _icon(type)
	if icon != null:
		img.blend_rect(icon, Rect2i(0, 0, 26, 26), Vector2i((width - 26) / 2, (top - 26) / 2))
	return _store(key, img)


## กรอบไฮไลต์รอบช่อง (ขาว ย้อมสีด้วย modulate)
static func frame(width := TILE) -> Texture2D:
	var key := "frame_%d" % width
	if _cache.has(key):
		return _cache[key]
	var s := width + 8
	var img := _image(s, s)
	_rect(img, 1, 0, s - 2, s, Color.WHITE)
	_rect(img, 0, 1, s, s - 2, Color.WHITE)
	_rect(img, 4, 4, s - 8, s - 8, CLEAR)
	return _store(key, img)


## ไอคอน 26x26 ของช่อง (null = ช่องธรรมดา)
static func _icon(type: String) -> Image:
	var img := _image(26, 26)
	var white := Color("f4ecd8")
	var gold := Color("ffd95a")
	var steel := Color("cfd8e3")
	match type:
		"battle": # ดาบไขว้
			for flip in [false, true]:
				for pair in [[Vector2(6, 5), Vector2(17, 16), 2, steel], [Vector2(14, 19), Vector2(20, 13), 1, gold], [Vector2(18, 17), Vector2(21, 20), 2, WOOD]]:
					var a: Vector2 = pair[0]
					var b: Vector2 = pair[1]
					if flip:
						a.x = 25 - a.x
						b.x = 25 - b.x
					_line(img, a, b, pair[2], pair[3])
		"gold": # เหรียญ
			_ball(img, 13, 13, 8, 8, gold)
			_rect(img, 12, 8, 3, 10, gold.darkened(0.4))
		"item": # ขวดยา
			_ball(img, 13, 16, 7, 6, Color("ef5d7a"))
			_rect(img, 11, 6, 4, 5, white)
			_rect(img, 10, 4, 6, 3, WOOD)
		"trap", "hazard": # หนาม
			for i in 3:
				for y in 11:
					_rect(img, 5 + i * 6 - y / 4 + 2, 8 + y, 1 + y / 2, 1, steel.darkened(0.03 * y))
			_rect(img, 3, 19, 20, 3, WOOD)
		"event": # เครื่องหมายคำถาม
			for r in [[9, 4, 9, 3], [7, 6, 4, 4], [16, 6, 4, 6], [13, 11, 5, 3], [11, 13, 4, 4], [11, 19, 4, 4]]:
				_rect(img, r[0], r[1], r[2], r[3], white)
		"town", "colony": # บ้าน
			_rect(img, 7, 13, 12, 8, white)
			for y in 8:
				_rect(img, 12 - y, 5 + y, 2 + y * 2, 1, Color("c8503c"))
			_rect(img, 11, 16, 4, 5, WOOD)
		"shop": # ถุงเงิน
			_ball(img, 13, 16, 8, 6, Color("b98a52"))
			_rect(img, 9, 5, 8, 3, Color("b98a52"))
			_rect(img, 9, 9, 8, 2, gold)
			_rect(img, 12, 13, 3, 6, gold)
		"smithy": # ทั่ง
			_rect(img, 4, 8, 18, 4, steel)
			_rect(img, 10, 12, 6, 5, steel.darkened(0.3))
			_rect(img, 7, 17, 12, 4, steel.darkened(0.15))
		"castle", "citadel": # มงกุฎ
			var c := gold if type == "castle" else Color("c78bff")
			_rect(img, 5, 15, 16, 5, c)
			for x in [5, 12, 19]:
				_rect(img, x, 7, 2, 8, c)
			_rect(img, 8, 12, 10, 3, c)
			_rect(img, 12, 16, 2, 2, Color("e0433f"))
		"chest": # หีบ
			_rect(img, 4, 8, 18, 12, WOOD.lightened(0.15))
			_rect(img, 4, 12, 18, 2, gold)
			_rect(img, 11, 11, 4, 5, gold)
			_rect(img, 4, 8, 2, 12, gold.darkened(0.25))
			_rect(img, 20, 8, 2, 12, gold.darkened(0.25))
		"weapon": # ดาบตั้ง
			_rect(img, 12, 3, 3, 13, steel)
			_rect(img, 8, 16, 11, 2, gold)
			_rect(img, 12, 18, 3, 5, WOOD)
		"armor": # โล่
			for y in 17:
				var half := 8 if y < 9 else 8 - (y - 8)
				_rect(img, 13 - half, 4 + y, half * 2, 1, steel)
			_rect(img, 12, 5, 2, 14, Color("4a86d8"))
			_rect(img, 7, 9, 12, 2, Color("4a86d8"))
		"warp": # วงเวทซ้อนกัน
			_ball(img, 13, 13, 9, 9, Color("7dffe0"))
			_disc(img, 13, 13, 6, Color("1d5c5a"))
			_disc(img, 13, 13, 3, Color("d8fff6"))
		"goal": # ลูกแก้ว Waystone
			for y in 18:
				var half := mini(y, 17 - y) / 2 + 1
				_rect(img, 13 - half, 4 + y, half * 2, 1, Color("8fe3ff").darkened(0.018 * y))
		"start": # ธง
			_rect(img, 7, 4, 2, 18, WOOD.lightened(0.2))
			_rect(img, 9, 4, 11, 8, Color("5fb0ff"))
		_:
			return null
	_add_outline(img)
	return img


# ================================================================ ของตกแต่ง
## ภาพของตกแต่ง เท้า/ฐานอยู่กลางล่างของภาพ
static func prop(kind: String, variant := 0) -> Texture2D:
	var key := "prop_%s_%d" % [kind, variant]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var img: Image
	match kind:
		"tree":
			img = _image(52, 66)
			_rect(img, 23, 44, 7, 21, WOOD.darkened(0.25))
			_rect(img, 23, 44, 2, 21, WOOD)
			var leaf: Color = [Color("3f6b3c"), Color("35604a"), Color("4d7439"), Color("2f5540")][variant % 4]
			for b in [[26, 40, 21, 13], [15, 30, 13, 12], [37, 31, 13, 12], [26, 18, 16, 15]]:
				_leaves(img, b[0] + rng.randi_range(-1, 1), b[1] + rng.randi_range(-2, 2), b[2], b[3], leaf)
		"pine":
			img = _image(44, 72)
			_rect(img, 20, 58, 5, 13, WOOD.darkened(0.25))
			var leaf: Color = [Color("2c5246"), Color("36604a"), Color("c5d8e6")][variant % 3]
			for k in 3:
				for y in 24:
					var half := int(3 + y * (0.45 + 0.17 * k))
					for x in range(22 - half, 22 + half):
						if y < 22 or (x / 2) % 2 == 0:
							img.set_pixel(clampi(x, 0, 43), 2 + k * 17 + y, leaf.darkened(0.4 * y / 24.0 + (0.18 if x > 24 else 0.0)))
		"dead_tree":
			img = _image(48, 62)
			var bark := Color("6b6068") if variant % 2 == 0 else Color("54434a")
			_line(img, Vector2(24, 61), Vector2(24, 26), 4, bark)
			for b in [[24, 36, 10, 20], [24, 30, 38, 14], [24, 27, 20, 6], [14, 25, 6, 24], [32, 21, 42, 22], [24, 42, 36, 34]]:
				_line(img, Vector2(b[0], b[1]), Vector2(b[2] + rng.randi_range(-2, 2), b[3] + rng.randi_range(-2, 2)), 2, bark.lightened(0.05))
		"bush":
			img = _image(32, 22)
			_leaves(img, 16, 12, 13, 8, [Color("3d6a3d"), Color("4a7340"), Color("35603f")][variant % 3])
			if variant >= 3: # มีดอก
				for i in 6:
					_rect(img, rng.randi_range(6, 24), rng.randi_range(6, 15), 2, 2, [Color("f29ab8"), Color("f7e08a"), Color("c99af0")][variant % 3])
		"rock":
			img = _image(24, 16)
			_ball(img, 12, 9, 9 - variant % 3, 6 - variant % 2, STONE)
		"tuft":
			img = _image(14, 12)
			for i in 6:
				var x := 2 + i * 2
				_line(img, Vector2(x, 11), Vector2(x + rng.randi_range(-2, 2), rng.randi_range(2, 7)), 1, Color("5d8a48").darkened(rng.randf() * 0.35))
			return _store(key, img) # หญ้าไม่ต้องมีขอบ
		"mushroom":
			img = _image(18, 18)
			_rect(img, 8, 9, 3, 8, Color("e0d8c4"))
			_ball(img, 9, 8, 7, 5, Color("58d8c4"))
			_rect(img, 5, 6, 2, 2, Color("d8fff4"))
			_rect(img, 11, 7, 2, 2, Color("d8fff4"))
		"lantern":
			img = _image(16, 40)
			_rect(img, 7, 12, 3, 28, WOOD)
			_rect(img, 4, 2, 9, 2, WOOD.darkened(0.3))
			_rect(img, 5, 4, 7, 8, FIRE)
			_rect(img, 7, 6, 3, 4, Color("fff2c4"))
		"hut", "house":
			img = _house(variant)
		"well":
			img = _image(40, 48)
			_rect(img, 8, 14, 3, 22, WOOD)
			_rect(img, 29, 14, 3, 22, WOOD)
			for y in 12:
				_rect(img, 18 - y - 2, 3 + y, 8 + y * 2, 1, Color("8e4638").darkened(0.12 * (y % 3)))
			_ball(img, 20, 36, 15, 9, STONE)
			_ball(img, 20, 32, 11, 5, Color("2d5266"))
		"barrel":
			img = _image(18, 22)
			_rect(img, 3, 3, 12, 18, WOOD.lightened(0.1))
			_rect(img, 3, 7, 12, 2, STONE)
			_rect(img, 3, 15, 12, 2, STONE)
			_rect(img, 12, 3, 3, 18, WOOD.darkened(0.25))
		"anvil":
			img = _image(24, 22)
			_rect(img, 7, 13, 10, 8, WOOD)
			_rect(img, 2, 6, 19, 5, Color("9aa3b0"))
			_rect(img, 8, 11, 8, 2, Color("6a7280"))
		"shrine":
			img = _image(58, 66)
			for x in [6, 43]:
				_rect(img, x, 14, 9, 51, STONE)
				_rect(img, x + 6, 14, 3, 51, STONE.darkened(0.3))
			_rect(img, 1, 5, 56, 9, STONE.lightened(0.12))
			_rect(img, 4, 18, 50, 4, STONE.darkened(0.15))
			_ball(img, 29, 40, 8, 8, Color("7fdcff"))
		"tent":
			img = _image(50, 38)
			for y in 34:
				var half := 2 + int(y * 0.66)
				_rect(img, 25 - half, 3 + y, half * 2, 1, Color("c8ab7a").darkened(0.1 if y % 8 == 0 else 0.0))
				_rect(img, 25, 3 + y, half, 1, Color("a3865a"))
			for y in 20:
				_rect(img, 25 - y / 3, 17 + y, (y / 3) * 2 + 1, 1, OUTLINE)
		"campfire":
			img = _image(28, 30)
			_line(img, Vector2(5, 26), Vector2(22, 22), 3, WOOD)
			_line(img, Vector2(5, 22), Vector2(22, 26), 3, WOOD.lightened(0.1))
			_ball(img, 14, 17, 6, 7, Color("ff7a2e"))
			_line(img, Vector2(14, 14), Vector2(13 + variant * 2, 4), 3, Color("ff7a2e"))
			_ball(img, 14, 19, 3, 4, Color("ffe28a"))
		"stone":
			img = _image(20, 44)
			_rect(img, 4, 6, 12, 37, STONE)
			_rect(img, 6, 3, 8, 3, STONE)
			_rect(img, 12, 6, 4, 37, STONE.darkened(0.3))
			if variant == 1: # เสารูนม่วง
				_rect(img, 7, 14, 3, 12, Color("c78bff"))
		"hay":
			img = _image(30, 26)
			_ball(img, 15, 14, 13, 10, Color("d8b45a"))
			_rect(img, 3, 13, 24, 2, Color("8e6a34"))
		"cart":
			img = _image(52, 44)
			_ball(img, 26, 17, 20, 13, Color.WHITE)
			_rect(img, 5, 20, 42, 10, WOOD)
			_rect(img, 5, 20, 42, 2, WOOD.lightened(0.25))
			for x in [14, 38]:
				_ball(img, x, 35, 7, 7, WOOD.darkened(0.2))
				_disc(img, x, 35, 2, Color("d8c49a"))
		_:
			push_error("View2DArt: no prop '%s'" % kind)
			img = _image(8, 8)
	_add_outline(img)
	return _store(key, img)


static func _house(variant: int) -> Image:
	var img := _image(76, 80)
	var roof: Color = [Color("9c4a3c"), Color("c9a55c"), Color("cfe0ee"), Color("7c7a80"), Color("5d8a5a"), Color("6e3f3a")][variant % 6]
	_rect(img, 10, 42, 56, 37, Color("cbb892"))
	for x in [10, 36, 62]:
		_rect(img, x, 42, 4, 37, WOOD)
	_rect(img, 10, 58, 56, 2, WOOD)
	_rect(img, 28, 56, 14, 23, WOOD.darkened(0.3))
	_rect(img, 39, 67, 2, 2, Color("ffd95a"))
	for x in [16, 48]:
		_rect(img, x, 48, 11, 9, WOOD.darkened(0.4))
		_rect(img, x + 1, 49, 9, 7, FIRE)
		_rect(img, x + 5, 49, 1, 7, WOOD.darkened(0.4))
	for y in 42:
		var half := 14 + int(y * 0.54)
		for x in range(38 - half, 38 + half):
			var c := roof.darkened(0.3 * y / 42.0)
			if y % 6 == 5 or (x + (y / 6) * 4) % 8 == 0:
				c = c.darkened(0.28)
			img.set_pixel(x, 4 + y, c)
	return img


# ================================================================ พื้น / แสง
## แผ่นสีดิน 4x4 เรียงแนวนอน 6 แบบ (0-3 ดิน, 4-5 ขอบดินเข้ม) ใช้กับ TileMapLayer
static func dirt_atlas() -> Texture2D:
	if _cache.has("dirt"):
		return _cache.dirt
	var img := _image(24, 4)
	for x in 24:
		for y in 4:
			var base: Color = [Color("8a6d4a"), Color("846746"), Color("917350"), Color("7d6242"), Color("4f4a30"), Color("584f33")][x / 4]
			img.set_pixel(x, y, base.darkened(0.1 * _hash(x, y)))
	return _store("dirt", img, false)


## วงแสงนุ่ม (ใช้กับ blend add)
static func glow() -> Texture2D:
	if _cache.has("glow"):
		return _cache.glow
	var img := _image(64, 64)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, floorf(a * a * 12.0) / 12.0))
	return _store("glow", img)


## วงรีทึบ (เงาใต้เท้า / หย่อมหญ้า / วงสีผู้เล่น) ขอบพิกเซล · hollow = เป็นวงแหวน
static func ellipse(w: int, h: int, hollow := false) -> Texture2D:
	var key := "ellipse_%d_%d_%s" % [w, h, hollow]
	if _cache.has(key):
		return _cache[key]
	var img := _image(w, h)
	for y in h:
		for x in w:
			var d := Vector2((x + 0.5) / w * 2.0 - 1.0, (y + 0.5) / h * 2.0 - 1.0)
			var inner := Vector2(d.x * w / (w - 4.0), d.y * h / (h - 4.0))
			if d.length() <= 1.0 and not (hollow and inner.length() < 1.0):
				img.set_pixel(x, y, Color.WHITE)
	return _store(key, img)


## ลูกศรชี้ลง
static func arrow() -> Texture2D:
	if _cache.has("arrow"):
		return _cache.arrow
	var img := _image(22, 22)
	_rect(img, 8, 2, 6, 8, Color("ffd95a"))
	for y in 10:
		_rect(img, 2 + y, 10 + y, 18 - y * 2, 1, Color("ffd95a"))
	_add_outline(img)
	return _store("arrow", img)


## ส่วนที่เรืองแสงของภาพของตกแต่ง (หน้าต่าง ตะเกียง ลูกแก้ว เห็ด รูน) ใช้ในโหมด 2D-HD · null = ไม่มี
static func emission(texture: Texture2D) -> Texture2D:
	var src := texture.get_image()
	var img := _image(src.get_width(), src.get_height())
	img.fill(Color.BLACK)
	var found := false
	for y in src.get_height():
		for x in src.get_width():
			var c := src.get_pixel(x, y)
			if c.a > 0.5 and ((c.r > 0.97 and c.g > 0.4) or c.b > 0.95 or (c.b > 0.65 and c.b - c.r > 0.25)):
				img.set_pixel(x, y, c)
				found = true
	return ImageTexture.create_from_image(img) if found else null


# ================================================================ ตัวช่วยวาด
static func _image(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)


static func _store(key: String, img: Image, mipmaps := true) -> Texture2D:
	if mipmaps: # ให้มุมมองทั้งแผนที่ (ย่อมาก) ไม่แตกเป็นจุด
		img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h), c)


static func _disc(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			if x * x + y * y <= r * r + r * 0.5:
				_put(img, cx + x, cy + y, c)


## ก้อนกลมลงเงา 3 ระดับ (แสงซ้ายบน)
static func _ball(img: Image, cx: int, cy: int, rx: int, ry: int, c: Color) -> void:
	for y in range(-ry, ry + 1):
		for x in range(-rx, rx + 1):
			var p := Vector2(float(x) / (rx + 0.3), float(y) / (ry + 0.3))
			if p.length() <= 1.0:
				var l := -(p.x + p.y)
				_put(img, cx + x, cy + y, c.lightened(0.25) if l > 0.6 else (c.darkened(0.3) if l < -0.55 else c))


## พุ่มใบไม้: ขอบหยัก + จุดใบสว่าง/เข้ม
static func _leaves(img: Image, cx: int, cy: int, rx: int, ry: int, c: Color) -> void:
	for y in range(-ry, ry + 1):
		for x in range(-rx, rx + 1):
			var p := Vector2(float(x) / rx, float(y) / ry)
			var h := _hash((cx + x) / 2, (cy + y) / 2)
			if p.length() > 0.88 + h * 0.14:
				continue
			var l := -(p.x * 0.6 + p.y) + (h - 0.5) * 0.9
			_put(img, cx + x, cy + y, c.lightened(0.2) if l > 0.55 else (c.darkened(0.32) if l < -0.35 else c))


static func _line(img: Image, a: Vector2, b: Vector2, w: int, c: Color) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n).round()
		for dx in w:
			for dy in w:
				_put(img, int(p.x) + dx, int(p.y) + dy, c)


static func _put(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


## ขอบเข้ม 1 px รอบส่วนที่ทึบ
static func _add_outline(img: Image) -> void:
	var src := img.duplicate() as Image
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var q := Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and src.get_pixelv(q).a > 0.0:
					img.set_pixel(x, y, OUTLINE)
					break


static func _hash(x: int, y: int) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
