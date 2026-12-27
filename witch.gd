class_name Witch
extends Node3D
## ตัวหมากผู้เล่นบนกระดาน: สไปรต์พิกเซลตามอาชีพ (ClassSprite3D) ยืนอยู่ในโลก 3D
## (ชื่อคลาสยังเป็น Witch เพื่อไม่ต้องแก้โค้ดที่เรียกใช้)
##   witch.set_job("Psion");  await witch.step_to(p)

enum Dir { DOWN, LEFT, RIGHT, UP }

const DIR_NAMES := ["down", "left", "right", "up"]

var facing: Dir = Dir.DOWN
var walking := false
var job := ""
var sprite: ClassSprite3D


func _init() -> void:
	set_job(GameData.START_JOB)


## เปลี่ยนภาพตามอาชีพ (เรียกซ้ำด้วยอาชีพเดิมได้ ไม่ทำอะไร)
func set_job(new_job: String) -> void:
	if new_job == job:
		return
	job = new_job
	if sprite != null:
		sprite.queue_free()
	sprite = ClassSprite3D.make(job.to_lower())
	add_child(sprite)
	DesertKit._contact(sprite, 0.62)


func _process(_delta: float) -> void:
	sprite.set_state(DIR_NAMES[facing], walking)


func face_toward(direction: Vector3) -> void:
	if absf(direction.x) > absf(direction.z):
		facing = Dir.RIGHT if direction.x > 0 else Dir.LEFT
	elif direction.z != 0:
		facing = Dir.DOWN if direction.z > 0 else Dir.UP


## เริ่ม/จบการเดิน (ใช้ร่วมกับ step_to)
func begin_walk() -> void:
	walking = true
	sprite.position = Vector3.ZERO


func end_walk(face_camera := true) -> void:
	walking = false
	if face_camera:
		facing = Dir.DOWN # หยุดแล้วหันหน้าเข้ากล้อง


## เดิน 1 ก้าวไปยังจุด p พร้อมเด้งเล็กน้อย (ใช้ await ได้)
func step_to(p: Vector3, step_time := 0.3) -> void:
	face_toward(p - position)
	var move := create_tween()
	move.tween_property(self, "position", p, step_time)
	var hop := create_tween()
	hop.tween_property(sprite, "position:y", 0.05, step_time * 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(sprite, "position:y", 0.0, step_time * 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await move.finished


## เดินไปตามจุดทีละจุด (ใช้ await ได้)
func move_along(points: Array[Vector3], step_time := 0.3) -> void:
	begin_walk()
	for p in points:
		await step_to(p, step_time)
	end_walk()