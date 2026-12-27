class_name BattleShip
extends FlightKit
## ฉากต่อสู้ด่านในยาน:  "bridge" = หน้ากระจกสะพานเดินเรือ   "garden" = สวนกับห้องลูกเรือ   "engine" = ห้องเครื่อง
## "sim" = ห้องฝึกจำลองของ hideout (ชุดผิวเหล็กน้ำตาลแบบโถง hideout)
## ตัวละครยืนที่ z = 0 กล้องอยู่ฝั่ง +z

const COLD := Color(0.45, 0.78, 1.0)
const WARM := Color(1.0, 0.72, 0.46)

var _orb: Node3D


func build(place: String) -> void:
	haze = 0.6
	if place == "sim":
		setup_ship("amber", 9)
	else:
		setup_flight(ShipWorld.mood_name, 9)
	_build_environment()
	_build_floor(place)
	match place:
		"sim":
			_build_room(COLD)
			_build_council()
		"garden":
			_porthole_wall(MINT)
			_build_garden()
		"engine":
			_porthole_wall(EMBER)
			_build_engine()
		_:
			_build_bridge()
	_build_dust()
	_build_post_fx()


func _process(delta: float) -> void:
	flicker()
	_run_machines(delta)
	if _orb != null:
		_orb.position.y = float(_orb.get_meta("y")) + roundf(sin(Time.get_ticks_msec() * 0.0011) * 3.0) * PX


func _build_floor(place: String) -> void:
	_hull(Vector3(30, 0.5, 20), Vector3(0, -0.26, 2.0), DECK, 0.4)
	var glow: Color = {"sim": WARM, "engine": EMBER}.get(place, MINT)
	if place == "sim":
		_ring(Vector3(0, -0.01, 0.1), 3.7, 0.012, Color(0.3, 0.265, 0.23), 0.36)
	for z: float in [-2.1, 2.3]:
		_strip(Vector3(18, 0.02, 0.03), Vector3(0, 0.01, z), 0.7, glow)
	for x: float in [-5.2, 5.2]:
		_hull(Vector3(64 * PX, 0.05, 32 * PX), Vector3(x, 0.0, 0.9), GRATE, 0.4)
		_light(Vector3(x, 0.25, 0.9), EMBER if place == "sim" else glow, 0.6, 1.6)


# ================================================================ สะพานเดินเรือ
func _build_bridge() -> void:
	_windscreen(0.0, 6.6, 1.0, 5.2, -5.2, 15.0)
	_sky(Vector3(0, -10.8, -60), Vector2(84, 20))
	for i in 3:
		var x := (i - 1) * (96 * PX + 0.04)
		_ship_prop("dash", Vector3(x, 0.0, -4.4))
		_light(Vector3(x, 0.95, -3.8), MINT, 0.9, 2.0)
	for s: float in [-1.0, 1.0]:
		_ship_prop("seat", Vector3(s * 1.35, 0.0, -3.2), s)
		_ship_prop("dash", Vector3(s * 5.3, 0.0, -3.4), s)
		_light(Vector3(s * 5.3, 0.95, -2.8), MINT, 0.9, 2.2)
		_ship_prop("lantern", Vector3(s * 3.55, 0.0, -2.7))
		_light(Vector3(s * 3.55, 1.25, -2.4), MINT.lerp(LAMP, 0.4), 1.3, 3.0)
		_arch(Vector3(0, 0.4, -3.9), Vector2(8.6, 5.6), PI * 0.5 - s * PI * 0.5, PI * 0.5, 13, 0.42, 0.6, MONO)
	_ship_prop("cargo", Vector3(-7.2, 0.0, -2.0))
	_ship_prop("pump", Vector3(7.2, 0.0, -2.0))


# ================================================================ ผนังช่องหน้าต่างกลม ใช้ร่วมกันสองห้อง
func _porthole_wall(glow: Color) -> void:
	var z := -5.4
	var r := 1.1
	var eye := 3.3
	_sky(Vector3(0, -10.8, -60), Vector2(84, 20))
	_hull(Vector3(28, eye - r + 0.1, 0.5), Vector3(0, (eye - r - 0.1) * 0.5, z), PANEL)
	_hull(Vector3(28, 9.4 - eye - r, 0.5), Vector3(0, (9.4 + eye + r) * 0.5, z), PANEL)
	var eyes := [-7.2, -3.6, 0.0, 3.6, 7.2]
	var left := -14.0
	for x: float in eyes + [15.1]:
		_hull(Vector3(x - r - left, r * 2.0, 0.5), Vector3((x - r + left) * 0.5, eye, z), PANEL)
		left = x + r
	for x: float in eyes:
		_porthole(Vector3(x, eye, z + 0.2), r)
		_light(Vector3(x, 1.7, z + 1.4), LAMP.lerp(glow, 0.5), 1.1, 3.0)
	_hull(Vector3(28, 0.8, 0.3), Vector3(0, 1.45, z + 0.35), CONDUIT)
	_hull(Vector3(28, 0.7, 0.3), Vector3(0, 0.35, z + 0.35), RIB)
	for x: float in [-9.0, -5.4, -1.8, 1.8, 5.4, 9.0]:
		_hull(Vector3(0.4, 9, 0.7), Vector3(x, 4.4, z + 0.4), MONO)
		_strip(Vector3(0.04, 1.6, 0.02), Vector3(x, 1.4, z + 0.77), 1.4, glow)


func _build_garden() -> void:
	for q: Array in [[0.0, -3.3], [-4.9, -3.6], [4.9, -3.6]]:
		var c := Vector3(q[0], 0.0, q[1])
		_hoop(c + Vector3(0, 0.05, 0), 0.95, 0.5, 0.12, 20, STEP_TEX)
		_ship_prop("garden", c + Vector3(0, 0.06, 0), 1.0 if q[0] <= 0.0 else -1.0)
		_light(c + Vector3(0, 1.2, 0.9), MINT, 2.2, 3.8)
		_beam(c + Vector3(0, 0.3, -0.1), 5.6, 0.6, 1.4, MINT, 0.14)
	for s: float in [-1.0, 1.0]:
		_ship_prop("planter", Vector3(s * 2.45, 0.0, -2.9), s)
		_light(Vector3(s * 2.45, 0.8, -2.4), PINK, 0.8, 2.0)
	_ship_prop("bunk", Vector3(-7.4, 0.0, -2.9))
	_light(Vector3(-7.4, 1.0, -2.2), LAMP, 1.0, 2.4)
	_ship_prop("planter", Vector3(6.9, 0.0, -2.0))


func _build_engine() -> void:
	for q: Array in [[-0.75, 1.75, 1.25, 0.6], [1.12, 2.3, 0.7, -1.07], [1.75, 1.0, 0.72, 1.04]]:
		_gear(Vector3(q[0], q[1], -4.3), q[2], q[3], Color(1.6, 1.05, 0.75) if q[2] < 1.0 else Color(1.1, 1.15, 1.2))
	_hot(Vector3(0.2, 1.4, -3.2), 2.4, 4.4)
	for s: float in [-1.0, 1.0]:
		_pistons(Vector3(s * 3.9, 0.0, -3.5))
		_ship_prop("pump", Vector3(s * 6.2, 0.0, -3.0), s)
		_hot(Vector3(s * 6.2, 0.7, -2.4), 1.3, 2.8)
		_cable(Vector3(s * 2.9, 0.5, -3.0), Vector3(s * 5.6, 0.35, -2.8), 0.22, 0.09)
	_ship_prop("cargo", Vector3(-7.4, 0.0, -1.9), -1.0)
	_ship_prop("pump", Vector3(7.7, 0.0, -1.9))


func _hot(at: Vector3, energy: float, radius: float) -> void:
	var l := _light(at, EMBER, energy, radius)
	l.set_meta("e", l.light_energy)
	_flames.append(l)


# ================================================================ ห้องฝึกจำลอง (hideout)
## ผนังทึบมีท่อ เสา ชั้นลอย
func _build_room(glow: Color) -> void:
	_hull(Vector3(26, 9, 0.5), Vector3(0, 4.4, -5.4), PANEL)
	_hull(Vector3(26, 0.7, 0.3), Vector3(0, 0.35, -5.05), RIB)
	_hull(Vector3(26, 1.25, 0.3), Vector3(0, 1.5, -5.05), CONDUIT)
	_hull(Vector3(26, 0.3, 1.2), Vector3(0, 2.75, -4.7), DECK)
	_hull(Vector3(26, 18 * PX, 0.14), Vector3(0, 2.66, -4.1), TRIM)
	_strip(Vector3(24, 0.03, 0.03), Vector3(0, 2.38, -4.1), 1.6, glow)
	for i in range(-4, 5):
		_hull(Vector3(0.5, 9, 0.7), Vector3(i * 2.6 + 1.3, 4.4, -5.0), MONO)
		if absi(i) != 1 or i == 1:
			_ship_prop("rail", Vector3(i * 80 * PX, 2.9, -4.16))
	for x: float in [-6.2, -2.0, 2.0, 6.2]:
		_light(Vector3(x, 1.7, -4.2), WARM, 1.0, 2.6)
		_light(Vector3(x, 3.9, -4.4), glow, 1.3, 3.0)
	for s: float in [-1.0, 1.0]:
		_banner_on_wall(Vector3(s * 3.9, 5.0, -4.6))


func _build_council() -> void:
	var c := Vector3(0, 0, -3.1)
	for i in 3:
		_ring(c, 1.9 - i * 0.38, 0.12 * (i + 1), Color(0.42, 0.4, 0.38), 0.2)
	_ship_prop("bench", c + Vector3(0, 0.36, 0.2))
	_orb = _make_orb(c + Vector3(0, 2.2, 0))
	_light(c + Vector3(0, 1.9, 0.9), COLD, 3.2, 5.0)
	_beam(c + Vector3(0, 0.3, -0.1), 6.0, 0.8, 2.1, COLD, 0.3)
	for s: float in [-1.0, 1.0]:
		_ship_prop("suits", Vector3(s * 4.6, 0.0, -3.4), s)
		_light(Vector3(s * 4.6, 1.4, -2.7), WARM, 1.1, 2.6)
		_ship_prop("console", Vector3(s * 2.9, 0.0, -3.0), s)
		_light(Vector3(s * 2.9, 0.9, -2.5), COLD, 0.8, 1.8)
	_ship_prop("canisters", Vector3(-6.4, 0.0, -2.2))
	_ship_prop("bench", Vector3(6.7, 0.0, -2.2))
