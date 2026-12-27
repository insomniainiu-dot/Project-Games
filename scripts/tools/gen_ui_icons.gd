extends SceneTree
## วาดไอคอนพิกเซลของ UI (ท่าต่อสู้ ไอเทม สถานะ ค่าพลัง เมนู) → ui/icons/<ชื่อ>.png  (วาด 24x24 ขยาย 4 เท่า)
## Run: godot --headless --path . --script res://scripts/tools/gen_ui_icons.gd   แล้วรัน --import
## ใช้: UiKit.icon("fireball")
##   L = เส้น x0,y0,x1,y1,หนา · C = วงกลม x,y,r · O = วงแหวน x,y,r,หนา · P = รูปหลายเหลี่ยม · B = กล่อง x,y,w,h · A = ส่วนโค้ง x,y,r,หนา,องศาเริ่ม,จบ

const OUT := "res://ui/icons/"
const N := 24
const COLORS := {
	"steel": Color(0.71, 0.73, 0.78), "dark": Color(0.33, 0.31, 0.36), "gold": Color(0.92, 0.71, 0.32), "red": Color(0.82, 0.29, 0.22),
	"blue": Color(0.4, 0.61, 0.87), "violet": Color(0.67, 0.49, 0.88), "green": Color(0.52, 0.73, 0.42), "bone": Color(0.92, 0.86, 0.73),
	"brown": Color(0.56, 0.38, 0.25), "orange": Color(0.95, 0.55, 0.22), "cyan": Color(0.52, 0.86, 0.9), "white": Color(1.0, 0.98, 0.92), "grey": Color(0.6, 0.57, 0.58),
}
const INK := Color(0.09, 0.06, 0.08)
const ICONS := {
	# ---- ท่าโจมตี
	"attack_melee": [["L", 8, 16, 19, 5, 3.2, "steel"], ["L", 5, 13, 11, 19, 2.6, "gold"], ["L", 4, 20, 7, 17, 3, "brown"]],
	"attack_bow": [["P", [2, 9, 8, 9, 6, 17, 2, 17], "brown"], ["B", 5, 8, 13, 5, "steel"], ["B", 17, 9, 5, 2, "dark"], ["P", [10, 13, 14, 13, 13, 19, 9, 19], "dark"], ["B", 9, 5, 5, 2, "cyan"]],
	"attack_rod": [["L", 4, 21, 15, 9, 2.8, "brown"], ["C", 16.5, 7.5, 4.6, "cyan"], ["C", 16, 7, 1.8, "white"]],
	"attack_heavy": [["L", 4, 21, 13, 11, 3, "brown"], ["P", [7, 8, 14, 2, 22, 11, 15, 17], "steel"], ["L", 11, 5, 18, 14, 2, "gold"]],
	"spell": [["L", 3, 21, 9, 15, 2.4, "blue"], ["L", 2, 14, 7, 11, 1.8, "blue"], ["L", 10, 22, 13, 17, 1.8, "blue"], ["C", 14.5, 9.5, 6, "blue"], ["C", 14.5, 9.5, 2.8, "white"]],
	"heavy_blow": [["B", 10, 1, 4, 9, "brown"], ["B", 4, 8, 16, 8, "steel"], ["B", 7, 8, 2, 8, "gold"], ["B", 15, 8, 2, 8, "gold"], ["L", 3, 21, 7, 18, 2, "orange"], ["L", 12, 23, 12, 18, 2, "orange"], ["L", 21, 21, 17, 18, 2, "orange"]],
	"fireball": [["P", [14, 1, 5, 13, 11, 13, 8, 23, 19, 10, 13, 10, 18, 1], "violet"], ["L", 13, 5, 10, 11, 1.4, "white"]],
	"twin_stab": [["L", 7, 11, 14, 3, 2.8, "steel"], ["L", 3, 15, 6, 12, 3, "brown"], ["L", 4, 10, 8, 14, 2, "gold"], ["L", 14, 17, 21, 9, 2.8, "steel"], ["L", 10, 21, 13, 18, 3, "brown"], ["L", 11, 16, 15, 20, 2, "gold"]],
	"charged_shot": [["L", 2, 8, 7, 8, 1.8, "orange"], ["L", 1, 12, 7, 12, 1.8, "orange"], ["L", 2, 16, 7, 16, 1.8, "orange"], ["P", [9, 7, 16, 7, 22, 12, 16, 17, 9, 17], "gold"], ["B", 9, 7, 3, 10, "brown"]],
	"deploy_drone": [["L", 5, 8, 19, 8, 2, "dark"], ["B", 2, 5, 7, 2, "steel"], ["B", 15, 5, 7, 2, "steel"], ["L", 8, 17, 6, 21, 2, "dark"], ["L", 16, 17, 18, 21, 2, "dark"], ["C", 12, 13, 5, "steel"], ["C", 12, 13, 2.2, "cyan"]],
	"blood_siphon": [["P", [12, 1, 18, 12, 6, 12], "red"], ["C", 12, 15.5, 6.3, "red"], ["C", 9.8, 15, 1.6, "white"]],
	"singularity": [["A", 12, 12, 10, 2.4, 200, 330, "violet"], ["A", 12, 12, 10, 2.4, 20, 150, "blue"], ["O", 12, 12, 6.4, 2.2, "violet"], ["C", 12, 12, 4, "dark"]],
	"ricochet": [["B", 7, 2, 9, 3, "steel"], ["L", 3, 21, 11, 7, 2.4, "gold"], ["L", 11, 7, 17, 18, 2.4, "gold"], ["P", [13, 18, 21, 15, 20, 23], "orange"]],
	# ---- ป้องกัน / หนี
	"guard": [["P", [4, 3, 20, 3, 20, 13, 12, 22, 4, 13], "steel"], ["P", [12, 6, 16, 11, 12, 16, 8, 11], "blue"]],
	"block": [["P", [4, 3, 20, 3, 20, 13, 12, 22, 4, 13], "blue"], ["B", 10, 4, 4, 15, "bone"], ["B", 5, 8, 14, 3, "bone"]],
	"dodge": [["L", 11, 5, 5, 12, 3, "green"], ["L", 5, 12, 11, 19, 3, "green"], ["L", 19, 5, 13, 12, 3, "green"], ["L", 13, 12, 19, 19, 3, "green"]],
	"counter": [["L", 6, 18, 19, 4, 2.8, "steel"], ["L", 18, 18, 5, 4, 2.8, "steel"], ["L", 3, 15, 9, 21, 2.4, "orange"], ["L", 21, 15, 15, 21, 2.4, "orange"]],
	"flee": [["B", 12, 2, 10, 20, "brown"], ["B", 15, 5, 5, 17, "dark"], ["L", 2, 12, 9, 12, 3.4, "bone"], ["P", [8, 6, 15, 12, 8, 18], "bone"]],
	# ---- ไอเทม
	"item_medkit": [["B", 8, 3, 8, 4, "dark"], ["B", 3, 7, 18, 13, "bone"], ["B", 10, 9, 4, 9, "red"], ["B", 7, 12, 10, 3, "red"]],
	"item_big_medkit": [["B", 7, 2, 10, 4, "dark"], ["B", 1, 6, 22, 16, "red"], ["B", 10, 8, 4, 12, "white"], ["B", 6, 12, 12, 4, "white"]],
	"item_stim_shot": [["L", 15, 9, 21, 3, 1.6, "steel"], ["L", 7, 17, 15, 9, 5.4, "cyan"], ["L", 3, 21, 7, 17, 2, "steel"], ["L", 2, 17, 7, 22, 2.2, "steel"]],
	"item_armor_gel": [["B", 8, 2, 8, 4, "steel"], ["B", 5, 6, 14, 16, "blue"], ["P", [8, 10, 16, 10, 16, 15, 12, 19, 8, 15], "bone"]],
	"item_plasma_grenade": [["B", 9, 3, 6, 5, "steel"], ["A", 17, 7, 3.6, 1.6, 180, 400, "gold"], ["C", 12, 15, 7.2, "green"], ["B", 6, 14, 12, 3, "orange"]],
	"item_toxin_dart": [["L", 6, 18, 20, 4, 2.4, "steel"], ["C", 11, 13, 4, "green"], ["L", 2, 17, 7, 18, 2, "red"], ["L", 6, 17, 7, 22, 2, "red"]],
	"item_smoke_bomb": [["C", 8, 15, 6, "grey"], ["C", 16, 15, 6, "steel"], ["C", 12, 8, 5.6, "bone"]],
	"item": [["P", [6, 8, 18, 8, 21, 21, 3, 21], "brown"], ["B", 8, 5, 8, 3, "gold"], ["C", 12, 15, 2.4, "gold"]],
	# ---- สถานะ / ค่าพลัง
	"focus": [["P", [12, 1, 20, 12, 12, 23, 4, 12], "blue"], ["P", [12, 6, 16, 12, 12, 14, 8, 12], "white"]],
	"focus_on": [["P", [12, 1, 20, 12, 12, 23, 4, 12], "gold"], ["P", [12, 6, 16, 12, 12, 14, 8, 12], "white"]],
	"stun": [["P", [12, 1, 15, 9, 23, 9, 17, 14, 19, 22, 12, 17, 5, 22, 7, 14, 1, 9, 9, 9], "gold"]],
	"burn": [["P", [13, 1, 19, 12, 5, 13, 9, 8], "orange"], ["C", 12, 15.5, 6.8, "orange"], ["C", 12, 17.5, 3.6, "gold"]],
	"barrier": [["P", [12, 1, 22, 7, 22, 17, 12, 23, 2, 17, 2, 7], "cyan"], ["P", [12, 6, 17, 9, 17, 15, 12, 18, 7, 15, 7, 9], "blue"]],
	"hp": [["C", 7.5, 9, 5.2, "red"], ["C", 16.5, 9, 5.2, "red"], ["P", [2.6, 11, 21.4, 11, 12, 22], "red"], ["C", 7, 8, 1.6, "white"]],
	"armor": [["P", [3, 4, 8, 3, 12, 6, 16, 3, 21, 4, 20, 11, 18, 11, 18, 21, 6, 21, 6, 11, 4, 11], "steel"], ["B", 11, 8, 2, 13, "gold"]],
	"accessory": [["O", 12, 15, 7, 2.8, "gold"], ["P", [12, 1, 16, 5, 12, 10, 8, 5], "cyan"]],
	"gem": [["P", [7, 4, 17, 4, 22, 10, 12, 22, 2, 10], "violet"], ["P", [8, 6, 13, 6, 11, 10, 6, 10], "white"]],
	"spd": [["L", 4, 5, 10, 12, 3, "green"], ["L", 10, 12, 4, 19, 3, "green"], ["L", 13, 5, 19, 12, 3, "green"], ["L", 19, 12, 13, 19, 3, "green"]],
	"lck": [["C", 8, 8, 4.4, "green"], ["C", 16, 8, 4.4, "green"], ["C", 8, 15, 4.4, "green"], ["C", 16, 15, 4.4, "green"], ["L", 12, 12, 14, 23, 2, "brown"]],
	# ---- กระดาน
	"gold": [["C", 12, 12, 9.6, "gold"], ["O", 12, 12, 7.4, 1.4, "brown"], ["B", 11, 7, 3, 10, "white"]],
	"day": [["C", 12, 12, 5.6, "gold"], ["L", 12, 1, 12, 4, 2.2, "orange"], ["L", 12, 20, 12, 23, 2.2, "orange"], ["L", 1, 12, 4, 12, 2.2, "orange"], ["L", 20, 12, 23, 12, 2.2, "orange"], ["L", 4, 4, 6, 6, 2.2, "orange"], ["L", 18, 18, 20, 20, 2.2, "orange"], ["L", 4, 20, 6, 18, 2.2, "orange"], ["L", 18, 6, 20, 4, 2.2, "orange"]],
	"town": [["B", 5, 11, 14, 11, "bone"], ["P", [12, 1, 23, 12, 1, 12], "red"], ["B", 10, 15, 4, 7, "brown"]],
	"karma": [["B", 11, 3, 2, 17, "gold"], ["B", 7, 20, 10, 2, "gold"], ["L", 4, 6, 20, 6, 2, "gold"], ["P", [1, 13, 9, 13, 7, 17, 3, 17], "steel"], ["P", [15, 13, 23, 13, 21, 17, 17, 17], "steel"], ["L", 5, 7, 5, 12, 1.2, "bone"], ["L", 19, 7, 19, 12, 1.2, "bone"]],
	"renown": [["P", [7, 1, 11, 1, 13, 10, 9, 10], "red"], ["P", [13, 1, 17, 1, 15, 10, 11, 10], "blue"], ["C", 12, 15.5, 6.6, "gold"], ["C", 12, 15.5, 3, "white"]],
	"scrip": [["B", 2, 6, 20, 13, "green"], ["C", 12, 12.5, 3.6, "bone"], ["B", 4, 8, 2, 2, "bone"], ["B", 18, 15, 2, 2, "bone"]],
	"fatigue": [["B", 2, 7, 18, 11, "dark"], ["B", 20, 10, 3, 5, "steel"], ["B", 4, 9, 5, 7, "red"]],
	"debt": [["C", 10, 11, 8.4, "gold"], ["B", 5, 10, 10, 3, "brown"], ["P", [14, 14, 23, 14, 18.5, 23], "red"]],
	"dice": [["P", [12, 1, 22, 6, 12, 11, 2, 6], "white"], ["P", [2, 7, 11.5, 12, 11.5, 23, 2, 18], "bone"], ["P", [22, 7, 12.5, 12, 12.5, 23, 22, 18], "steel"], ["C", 12, 6, 1.7, "red"], ["C", 5.5, 12, 1.3, "dark"], ["C", 8, 18, 1.3, "dark"], ["C", 17, 15.5, 1.4, "dark"]],
	"bag": [["A", 12, 7, 4.6, 2, 180, 360, "brown"], ["P", [5, 7, 19, 7, 22, 21, 2, 21], "brown"], ["B", 7, 13, 10, 6, "gold"]],
	"passive": [["L", 12, 19, 5, 11, 2, "gold"], ["L", 12, 19, 19, 11, 2, "gold"], ["L", 12, 19, 12, 5, 2, "gold"], ["C", 12, 4.5, 3.4, "cyan"], ["C", 4.5, 11, 3.4, "violet"], ["C", 19.5, 11, 3.4, "green"], ["C", 12, 19.5, 3.6, "bone"]],
	"travel": [["P", [15, 2, 22, 2, 22, 9, 12, 18, 6, 12], "steel"], ["C", 16, 8, 2.4, "cyan"], ["P", [6, 12, 9, 9, 3, 10], "red"], ["P", [12, 18, 15, 15, 14, 21], "red"], ["L", 3, 21, 8, 16, 3, "orange"]],
	"talk": [["B", 2, 3, 20, 13, "bone"], ["P", [6, 15, 13, 15, 6, 22], "bone"], ["B", 6, 8, 2, 3, "brown"], ["B", 11, 8, 2, 3, "brown"], ["B", 16, 8, 2, 3, "brown"]],
	"orb": [["C", 12, 10, 8.4, "blue"], ["L", 5, 8, 18, 7, 1.6, "white"], ["L", 5, 12, 19, 12, 1.6, "cyan"], ["B", 6, 20, 12, 3, "steel"]],
	"sim": [["O", 12, 17, 6.5, 2, "cyan"], ["C", 12, 6, 3.4, "cyan"], ["P", [7, 10, 17, 10, 15, 18, 9, 18], "blue"]],
	"log": [["P", [4, 2, 16, 2, 20, 6, 20, 22, 4, 22], "bone"], ["B", 7, 8, 10, 2, "brown"], ["B", 7, 12, 10, 2, "brown"], ["B", 7, 16, 7, 2, "brown"]],
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for id: String in ICONS:
		var img := _draw(ICONS[id])
		img.resize(N * 4, N * 4, Image.INTERPOLATE_NEAREST)
		img.save_png(OUT + id + ".png")
	print("icons ", ICONS.size())
	quit()


func _draw(ops: Array) -> Image:
	var part := PackedInt32Array() # พิกเซลนี้เป็นของชิ้นไหน (0 = ว่าง)
	part.resize(N * N)
	for i in ops.size():
		for y in N:
			for x in N:
				if _inside(ops[i], Vector2(x + 0.5, y + 0.5)):
					part[y * N + x] = i + 1
	var img := Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var me := _at(part, x, y)
			if me == 0:
				if _at(part, x - 1, y) + _at(part, x + 1, y) + _at(part, x, y - 1) + _at(part, x, y + 1) > 0:
					img.set_pixel(x, y, INK)
				continue
			var c: Color = COLORS[ops[me - 1][-1]]
			if _at(part, x, y + 1) != me or _at(part, x + 1, y) != me: # แสงมาจากซ้ายบน
				c = c.darkened(0.34).lerp(Color(0.3, 0.2, 0.42), 0.12)
			elif _at(part, x, y - 1) != me or _at(part, x - 1, y) != me:
				c = c.lightened(0.3)
			img.set_pixel(x, y, Color(c, 1.0))
	return img


func _at(part: PackedInt32Array, x: int, y: int) -> int:
	return part[y * N + x] if x >= 0 and y >= 0 and x < N and y < N else 0


func _inside(op: Array, p: Vector2) -> bool:
	match op[0]:
		"L":
			return p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(op[1], op[2]), Vector2(op[3], op[4]))) <= op[5] * 0.5
		"C":
			return p.distance_to(Vector2(op[1], op[2])) <= op[3]
		"O":
			return absf(p.distance_to(Vector2(op[1], op[2])) - op[3]) <= op[4] * 0.5
		"A":
			var d := p - Vector2(op[1], op[2])
			var a := fposmod(rad_to_deg(d.angle()) - op[5], 360.0)
			return absf(d.length() - op[3]) <= op[4] * 0.5 and a <= op[6] - op[5]
		"B":
			return Rect2(op[1], op[2], op[3], op[4]).has_point(p)
		"P":
			var pts := PackedVector2Array()
			for i in range(0, op[1].size(), 2):
				pts.append(Vector2(op[1][i], op[1][i + 1]))
			return Geometry2D.is_point_in_polygon(p, pts)
	return false
