class_name View2DPiece
extends Node2D
## ตัวหมากผู้เล่นแบบ 2D: position = จุดที่เท้ายืน (พิกเซล)
## มีฟังก์ชันชุดเดียวกับ Witch (3D) ให้ logic ใช้แทนกันได้ (ARCHITECTURE 4.3):
##   move_to(cell, duration) / play(anim) / set_facing(dir) / place(cell)
## ชีต: 10 คอลัมน์ x 4 แถว (ลง/ซ้าย/ขวา/ขึ้น) คอลัมน์ 0-3 หายใจ, 4-5 กระพริบตา, 6-9 เดิน

const SHEET := "res://characters/scout_pixel/scout_sheet.png"
const COLS := 10
const ROWS := 4
const FEET_PAD := 2       # พิกเซลว่างใต้เท้าในเฟรม
const WALK_FPS := 8.0
const BREATH_FPS := 1.5
const BLINK_TIME := 0.2
const HOP := 6.0          # ความสูงกระโดดต่อช่อง (พิกเซล)

var cell_to_pos: Callable = View2DBoard.cell_pos # แปลงช่อง -> ตำแหน่งบนฉาก (เปลี่ยนได้)
var sprite: Sprite2D
var walking := false

var _dir := Vector2i.DOWN
var _time := 0.0
var _blink_wait := 3.0


## ring = วงสีผู้เล่นใต้เท้า (โปร่งใส = ไม่มี)
func _init(tint := Color.WHITE, ring := Color.TRANSPARENT) -> void:
	var shadow := Sprite2D.new()
	shadow.texture = View2DArt.ellipse(26, 10)
	shadow.modulate = Color(0, 0, 0, 0.4)
	shadow.set_meta("flat", true)
	add_child(shadow)
	if ring.a > 0.0:
		var r := Sprite2D.new()
		r.texture = View2DArt.ellipse(34, 16, true)
		r.modulate = ring
		r.set_meta("flat", true)
		add_child(r)
	sprite = Sprite2D.new()
	sprite.texture = load(SHEET)
	sprite.hframes = COLS
	sprite.vframes = ROWS
	sprite.modulate = tint
	sprite.centered = false
	var size := sprite.texture.get_size() / Vector2(COLS, ROWS)
	sprite.offset = Vector2(-floorf(size.x / 2.0), FEET_PAD - size.y)
	add_child(sprite)


func _process(delta: float) -> void:
	_time += delta
	var row := 0
	match _dir:
		Vector2i.LEFT: row = 1
		Vector2i.RIGHT: row = 2
		Vector2i.UP: row = 3
	var col := 6 + int(_time * WALK_FPS) % 4
	if not walking:
		col = int(_time * BREATH_FPS) % 4
		_blink_wait -= delta
		if _blink_wait < 0.0:
			col = 5
			if _blink_wait < -BLINK_TIME:
				_blink_wait = randf_range(2.0, 5.0)
	sprite.frame = row * COLS + col


# ================================================================ interface ที่ logic ใช้
func place(cell: Vector2i) -> void:
	position = cell_to_pos.call(cell)


func move_to(cell: Vector2i, duration: float) -> void:
	await step_to(cell_to_pos.call(cell), duration)


func play(anim: String) -> void:
	walking = anim == "walk"


func set_facing(dir: Vector2i) -> void:
	_dir = dir


# ================================================================ ใช้โดย view
func facing() -> Vector2:
	return Vector2(_dir)


## เดิน 1 ก้าวไปยังจุด p (พิกเซล)
func step_to(p: Vector2, duration: float) -> void:
	var d := p - position
	if absf(d.x) > absf(d.y):
		_dir = Vector2i.RIGHT if d.x > 0 else Vector2i.LEFT
	elif d.y != 0.0:
		_dir = Vector2i.DOWN if d.y > 0 else Vector2i.UP
	var move := create_tween()
	move.tween_property(self, "position", p, duration)
	var hop := create_tween()
	hop.tween_property(sprite, "position:y", -HOP, duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(sprite, "position:y", 0.0, duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await move.finished
