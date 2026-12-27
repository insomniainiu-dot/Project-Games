class_name BattleDesert
extends DesertKit
## ฉากต่อสู้ด่านทะเลทราย:  "dunes" = ลานซากเมืองกลางเนินทราย   "fort" = หน้าป้อม (สู้กับผู้คุมเมือง)
## ตัวละครยืนที่ z = 0 กล้องอยู่ฝั่ง +z


func build(place: String) -> void:
	setup_mood(DesertWorld.mood_name, 23)
	_build_environment()
	_build_sand(9.0)
	_build_paving()
	if place == "fort":
		_build_citadel(Vector3(0, 0, -7.6))
		for s: float in [-1.0, 1.0]:
			_prop("tree", Vector3(s * 5.6, 0.0, -2.6), s, 1.15)
	else:
		_build_ruins()
	_build_horizon()
	_build_nature()
	_build_dust()
	_build_post_fx()


func _process(_delta: float) -> void:
	flicker()


func _build_paving() -> void:
	for gx in range(-10, 11):
		for gz in range(-4, 4):
			var p := Vector3(gx * 0.72 + (0.36 if gz % 2 else 0.0) + _rng.randf_range(-0.04, 0.04), 0, gz * 0.62)
			if _rng.randf() < 0.1 + maxf(0.0, Vector2(p.x * 0.6, p.z * 1.3).length() - 1.9) * 0.34:
				continue
			var flag := _box(Vector3(_rng.randf_range(0.6, 0.7), 0.2, _rng.randf_range(0.5, 0.6)), Vector3(p.x, _rng.randf_range(-0.09, -0.06), p.z), _stone)
			flag.rotation_degrees = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-4, 4), _rng.randf_range(-1, 1))


func _build_ruins() -> void:
	for w: Array in [[-4.9, -3.4, 5, 1.9], [4.7, -3.8, 5, 1.5], [-7.2, -1.4, 3, 1.1], [7.0, -1.6, 3, 1.2]]:
		for i in int(w[2]):
			var h := float(w[3]) * _rng.randf_range(0.35, 1.0)
			var b := _wall(Vector3(0.62, h + 0.4, 0.55), Vector3(float(w[0]) + i * 0.6 - 1.2, h * 0.5 - 0.2, float(w[1])), BRICK, 0.0215)
			b.rotation_degrees = Vector3(0, _rng.randf_range(-3, 3), _rng.randf_range(-2, 2))
	for q: Array in [[-2.7, -4.2, 2.7], [2.3, -4.6, 1.7], [6.3, -4.6, 3.1]]: # เสาหัก
		var p := Vector3(q[0], 0, q[1])
		var h: float = q[2]
		_wall(Vector3(0.75, 0.36, 0.75), p + Vector3(0, 0.1, 0), RELIEF_SMALL, 0.0215)
		_wall(Vector3(0.52, h, 0.52), p + Vector3(0, h * 0.5, 0), BRICK, 0.0215)
		_wall(Vector3(0.66, 0.3, 0.66), p + Vector3(0, h * 0.72, 0), RELIEF_SMALL, 0.0215)
	var fallen := _wall(Vector3(0.5, 1.2, 0.5), Vector3(0.4, 0.16, -3.4), BRICK, 0.0215)
	fallen.rotation_degrees = Vector3(6, 20, 84)
	for x: float in [-3.7, 3.6]:
		_flame_light(_prop("brazier", Vector3(x, 0.0, -2.5)), 0.6, 2.6, 4.2)
	_prop("tree", Vector3(-6.0, 0.0, -2.8), -1.0, 1.2)
	_prop("bone", Vector3(1.6, 0.0, -2.2), 1.0, 0.9)
	_prop("boulder", Vector3(5.6, 0.0, -2.2), 1.0, 1.0)
	_prop("spire", Vector3(-9.0, -0.3, -7.0), 1.0, 2.4)
	_prop("spire", Vector3(9.6, -0.3, -7.6), -1.0, 2.8)


func _build_nature() -> void:
	for i in 60:
		var p := Vector3(_rng.randf_range(-8, 8), 0, _rng.randf_range(-5, 3.0))
		if absf(p.z) < 0.7 or _noise.get_noise_2d(p.x * 9.0, p.z * 9.0) < -0.1:
			continue
		_prop("grass" if _rng.randf() < 0.8 else "shrub", Vector3(p.x, _height(p.x, p.z) - 0.02, p.z), 1.0 if _rng.randf() < 0.5 else -1.0, _rng.randf_range(0.6, 1.0))
	for i in 80:
		var p := Vector3(_rng.randf_range(-8, 8), 0.03, _rng.randf_range(-4.5, 3.4))
		if absf(p.z) < 0.5:
			continue
		var s := _rng.randf_range(0.04, 0.15)
		_box(Vector3(s * 1.5, s, s * 1.2), p, _stone).rotation_degrees = Vector3(_rng.randf_range(-20, 20), _rng.randf_range(0, 180), _rng.randf_range(-20, 20))
