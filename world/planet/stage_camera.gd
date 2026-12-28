class_name StageCamera
## กล้องและแสงที่ล็อกไว้ของทุกด่านเดินทอยเต๋า (skill octopath-stage-look) แก้ที่นี่ที่เดียว ห้ามตั้งแยกในด่าน
## ระยะเป็น "หน่วยของด่าน" (ตัวละครสูง 2.1) · เมตร = คูณ PlanetBoard.SCALE

const PITCH := 25.0
const FOV := 22.5 # แนวตั้ง
const AWAY := 33.0
const LOOK := Vector3(4.0, 1.15, -5.4) # จากเท้าผู้เล่น · x กลับด้านเมื่อเดินไปทางซ้าย
const SUN_DIR := Vector3(0.62, -0.66, -0.26)
const SUN := Color("ffd3aa")
const SUN_ENERGY := 3.7
const AMBIENT := Color("6c6d90")
const AMBIENT_ENERGY := 1.7
const SHARP := 3.0 # คมในระยะนี้จากผู้เล่น
const BLUR := 0.11
const HAZE := {"ashara": Color(0.42, 0.31, 0.3), "palewick": Color(0.29, 0.34, 0.46), "brume": Color(0.36, 0.27, 0.38)} # สีไกลสุดของแต่ละดาว


static func place(camera: Camera3D, look: Vector3) -> void:
	var p := deg_to_rad(PITCH)
	camera.position = look + Vector3(0, sin(p), cos(p)) * AWAY * PlanetBoard.SCALE
	camera.rotation = Vector3(-p, 0, 0)
	camera.fov = FOV


## โหมดพัฒนา: ค่ากล้องไม่ตรง = ขึ้น error
static func check(camera: Camera3D, look: Vector3) -> bool:
	var ok := absf(camera.rotation_degrees.x + PITCH) < 0.01 and absf(camera.rotation_degrees.y) < 0.01 and absf(camera.fov - FOV) < 0.01 and absf(camera.position.distance_to(look) - AWAY * PlanetBoard.SCALE) < 0.01 and camera.keep_aspect == Camera3D.KEEP_HEIGHT
	if not ok:
		push_error("Stage camera is off: pitch %.2f fov %.2f away %.2f" % [camera.rotation_degrees.x, camera.fov, camera.position.distance_to(look) / PlanetBoard.SCALE])
	return ok
