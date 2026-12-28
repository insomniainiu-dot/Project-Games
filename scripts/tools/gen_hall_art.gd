extends SceneTree
## วาดลายเหล็กเทาแถบเหลืองดำของโถงยานแม่ (world/hall_set.gd): ต่อลายได้ 24 พิกเซลต่อหน่วยแบบเดียวกับ art/stage/ ชุดอื่น
##   Godot --headless --path . --script res://scripts/tools/gen_hall_art.gd   แล้ว --headless --import
## ภาพหน้าตู้ชุดกับหน้าจอ ตัดจากภาพเดิมใน art/ship/ แล้วเปลี่ยนชุดสี

const OUT := "res://art/stage/"
const S := 96
const STEEL := [Color("26282b"), Color("474b4d"), Color("585d5e"), Color("6a706f"), Color("7f8582"), Color("a3a89f")]
const GOLD := [Color("6b4b0c"), Color("b5821a"), Color("dba62a"), Color("f0c04a")]
const OLD := {
	"P": [["110d13", "231a20", "3a2c2c", "54433b", "70594a", "927659", "b89c74", "e2cda0"], ["0b0a10", "16151d", "24232d", "35343f", "4c4a54", "68656c", "8c8785", "b8b0a4"]],
	"A": [["1c120b", "33200f", "523515", "75501f", "9a7030", "bd954c", "dcbd78", "f3e0ae"], ["1c0c08", "35150c", "552312", "78351a", "9c4c26", "bd6a38", "d98f58", "efb986"]],
}
const NEW := {"P": ["0c0d0e", "1a1c1d", "2b2e2e", "404443", "5a5f5c", "7a7f79", "a2a69c", "d2d3c5"], "A": ["1d1403", "432e06", "77530a", "ab7a10", "d9a21c", "f2c444", "fbdf85", "fff5cf"]}


func _initialize() -> void:
	_sheet("steel", 1.0, _wall)
	_sheet("steel_floor", 0.9, _floor)
	_sheet("hazard", 0.5, _hazard)
	_sheet("vent", 1.4, _vent)
	_crate()
	_crop("suits", "steel_suits", Rect2i(0, 0, 78, 66))
	_crop("console", "steel_screen", Rect2i(4, 3, 45, 23))
	quit()


## at คืน [ความสูงผิว, สี]
func _sheet(n: String, bump: float, at: Callable) -> void:
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var nrm := Image.create(S, S, false, Image.FORMAT_RGB8)
	var h := PackedFloat32Array()
	h.resize(S * S)
	for y in S:
		for x in S:
			var v: Array = at.call(x, y)
			h[y * S + x] = v[0]
			img.set_pixel(x, y, v[1])
	for y in S:
		for x in S:
			var dx := h[y * S + (x + S - 1) % S] - h[y * S + (x + 1) % S]
			var dy := h[((y + S - 1) % S) * S + x] - h[((y + 1) % S) * S + x]
			var v := Vector3(dx * bump, dy * bump, 1.0).normalized()
			nrm.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	img.save_png(ProjectSettings.globalize_path(OUT + n + ".png"))
	nrm.save_png(ProjectSettings.globalize_path(OUT + n + "_n.png"))


func _grain(x: int, y: int, k: int) -> float:
	return fposmod(sin(float(posmod(x, S)) * 12.9898 + float(posmod(y, S)) * 78.233 + k * 37.7) * 43758.5453, 1.0)


## สีของแผ่นหนึ่งแผ่น: ขอบบนสว่าง ขอบล่างมืด เนื้อเรียบมีรอยขีดนิดเดียว
func _plate(px: int, py: int, w: int, hh: int, tone: int, x: int, y: int) -> Array:
	if px == 0 or py == 0:
		return [0.0, STEEL[0]]
	var t := tone
	if py == 1:
		t += 1
	elif py == hh - 1 or px == w - 1:
		t -= 1
	elif _grain(x / 7, y, 3) > 0.94:
		t += 1
	elif _grain(x / 5, y / 3, 4) > 0.86:
		t -= 1
	var bolt := (px in [4, 5, w - 5, w - 4]) and (py in [4, 5, hh - 5, hh - 4])
	if bolt:
		return [1.0, STEEL[5 if px in [4, w - 5] and py in [4, hh - 5] else 1]]
	return [0.7, STEEL[clampi(t, 1, 5)]]


func _wall(x: int, y: int) -> Array:
	var row := y / 32
	var px := posmod(x + row * 24, 48)
	var py := y % 32
	var id := posmod((x + row * 24) / 48, 2) + row * 2
	var v := _plate(px, py, 48, 32, 3 if id % 3 != 1 else 2, x, y)
	if id == 2 and py > 9 and py < 24 and px > 11 and px < 37: # ฝาปิด
		var e := mini(mini(px - 10, 37 - px), mini(py - 9, 24 - py))
		return [0.3 if e == 1 else 0.9, STEEL[0] if e == 1 else STEEL[4] if e == 2 else STEEL[3]]
	if id == 5 and py in [14, 15, 16] and px > 6 and px < 42: # แถบเหลืองสึก
		return [0.75, GOLD[2 if py < 16 else 1] if _grain(x / 3, y, 6) < 0.82 else STEEL[3]]
	return v


func _floor(x: int, y: int) -> Array:
	var px := x % 48
	var py := y % 48
	var id := x / 48 + y / 48 * 2
	var v := _plate(px, py, 48, 48, 2 if id in [1, 2] else 3, x, y)
	if id in [0, 3] and px > 8 and px < 40 and py > 8 and py < 40: # ลายกันลื่น
		var s := (py / 4) % 2
		var a := posmod(px + s * 3, 6)
		var b := py % 4
		if (s == 0 and a == b) or (s == 1 and a == 3 - b):
			return [1.0, STEEL[4]]
	return v


func _hazard(x: int, y: int) -> Array:
	var on := posmod(x + y, 16) < 8
	var worn := _grain(x / 3, y / 2, 9) > 0.88
	if on:
		return [0.8, STEEL[3] if worn else GOLD[2 if _grain(x, y, 10) < 0.8 else 1]]
	return [0.7, STEEL[2] if worn else Color("1d1e21")]


func _vent(x: int, y: int) -> Array:
	var k := x % 8
	if y % 48 < 4:
		return [0.9, STEEL[4] if y % 48 == 0 else STEEL[2]]
	return [[0.1, 0.5, 0.9, 1.0, 1.0, 0.9, 0.5, 0.1][k], STEEL[[0, 2, 4, 4, 3, 3, 2, 1][k]]]


func _crate() -> void:
	var img := Image.create(24, 24, false, Image.FORMAT_RGB8)
	for y in 24:
		for x in 24:
			var e := mini(mini(x, y), mini(23 - x, 23 - y))
			var c: Color = STEEL[3] if _grain(x / 3, y / 2, 17) < 0.75 else STEEL[2]
			if e == 0 or e == 3:
				c = STEEL[0]
			elif e < 3:
				c = STEEL[5] if y < 3 else STEEL[4]
			if x > 4 and x < 19 and y > 13 and y < 18:
				c = GOLD[2] if posmod(x + y, 6) < 3 else Color("1d1e21")
			img.set_pixel(x, y, c)
	img.save_png(ProjectSettings.globalize_path(OUT + "steel_crate.png"))


func _crop(from: String, to: String, r: Rect2i) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://art/ship/%s.png" % from)).get_region(r)
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.95:
				continue
			for set_id: String in OLD:
				for ramp: Array in OLD[set_id]:
					var i := ramp.find(c.to_html(false))
					if i >= 0:
						img.set_pixel(x, y, Color(NEW[set_id][i]))
	img.save_png(ProjectSettings.globalize_path("res://art/ship/%s.png" % to))
