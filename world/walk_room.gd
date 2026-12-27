class_name WalkRoom
extends ShipKit
## ห้องในยานที่ผู้เล่นเดินเองได้: เดิน/วิ่ง ไถลตามขอบ เดินไปจุดที่คลิกเอง
## ห้องจริง (world/mothership_hall.gd, world/wreck_hall.gd) สืบทอดแล้วบอก stations() กับ _solid()
## หน้าควบคุม ป้ายไอคอน และปุ่มอยู่ที่ game/room_visit.gd

const SPEED := 3.0
const RUN := 4.9
const BODY := 0.22 # รัศมีตัว
const LANE := -0.3 # แนวทางเดินโล่งกลางห้อง (เดินอัตโนมัติใช้แนวนี้)

var camera: Camera3D
var hero: ClassWalker3D
var goal := "" # กำลังเดินไปจุดนี้เอง
var pace := 1.0 # ตัวคูณความเร็ว (แผนที่ใหญ่เดินเร็วกว่าห้อง)
var _path: Array[Vector2] = []
var _stuck := 0.0


## จุดที่อยู่ใกล้พอจะใช้ได้ ("" = ไม่มี)
func nearest() -> String:
	var me := Vector2(hero.position.x, hero.position.z)
	var best := ""
	var least := 0.0
	var all := stations()
	for id: String in all:
		var d: float = me.distance_to(all[id].at) - float(all[id].reach)
		if d < least:
			least = d
			best = id
	return best


## เดินไปที่จุดนั้นเอง (ผ่านแนวโล่งกลางห้อง)
func walk_to(id: String) -> void:
	var to: Vector2 = stations()[id].stand
	goal = id
	_stuck = 0.0
	_path = [Vector2(hero.position.x, LANE), Vector2(to.x, LANE), to]


func stop() -> void:
	goal = ""
	_path.clear()
	hero.move("walk", false)


## v = ทิศจากปุ่ม (x = ขวา, y = เข้าหากล้อง) คืน true เมื่อเดินเองถึงที่หมายในเฟรมนี้
func step(v: Vector2, running: bool, delta: float) -> bool:
	if v != Vector2.ZERO:
		goal = ""
		_path.clear()
	elif goal != "":
		return _step_path(delta)
	if v != Vector2.ZERO:
		_push(v * (RUN if running else SPEED) * pace * delta)
		hero.face(v)
	hero.move("run" if running else "walk", v != Vector2.ZERO)
	return false


func _step_path(delta: float) -> bool:
	var me := Vector2(hero.position.x, hero.position.z)
	var left := RUN * pace * delta
	var to := _path[0]
	var before := me
	_push((to - me).limit_length(left))
	me = Vector2(hero.position.x, hero.position.z)
	if (to - before).length() > 0.02:
		hero.face(to - before)
	hero.move("run", true)
	_stuck = _stuck + delta if me.distance_to(before) < left * 0.2 else 0.0
	if me.distance_to(to) < 0.03:
		_path.remove_at(0)
		_stuck = 0.0
	if not _path.is_empty() and _stuck < 0.4:
		return false
	var id := goal
	var done := _path.is_empty()
	stop()
	var at: Vector2 = stations()[id].at
	if at.distance_to(me) > 0.05:
		hero.face(at - me)
	return done


func _push(by: Vector2) -> void:
	var p := Vector2(hero.position.x, hero.position.z)
	for d: Vector2 in [Vector2(by.x, 0), Vector2(0, by.y)]: # แยกแกน ให้ไถลไปตามขอบได้
		if not _solid(p + d):
			p += d
	hero.position.x = p.x
	hero.position.z = p.y



## จุดใช้งานของห้องนี้: {id: {pos = ป้ายลอย, at = จุดวัดระยะ, reach, stand = ที่ยืนเมื่อเดินไปเอง}}
func stations() -> Dictionary:
	return {}


## ตรงนี้เดินไม่ได้ไหม (x, z)
func _solid(_p: Vector2) -> bool:
	return false
