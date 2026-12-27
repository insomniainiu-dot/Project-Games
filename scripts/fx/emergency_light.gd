class_name EmergencyLight
extends Light3D
## Slow pulsing light (red emergency beacon by default).
## Optionally drives the emission of a lamp mesh so housing + light stay in sync.
## Also usable as a subtle "screen hum" (set min/max close, short period).

@export var color := Color(1.0, 0.12, 0.08):
	set(v):
		color = v
		light_color = v
@export var period := 2.8               ## seconds per full pulse
@export var min_energy := 0.05
@export var max_energy := 2.6
@export_range(0.2, 8.0) var sharpness := 2.0   ## >1 = short bright peak, long dark tail
@export_range(0.0, 1.0) var phase := 0.0       ## offset so several lights don't sync
@export var lamp_mesh: MeshInstance3D         ## emissive housing (optional)
@export var lamp_max_emission := 6.0

var _t := 0.0
var _mat: StandardMaterial3D


func _ready() -> void:
	light_color = color
	_t = phase * period
	if lamp_mesh:
		var m: Material = lamp_mesh.get_active_material(0)
		if m is StandardMaterial3D:
			_mat = (m as StandardMaterial3D).duplicate()
			lamp_mesh.material_override = _mat


func _process(delta: float) -> void:
	_t += delta
	var s := 0.5 + 0.5 * sin(_t / maxf(period, 0.01) * TAU)
	var k := pow(s, sharpness)
	light_energy = lerpf(min_energy, max_energy, k)
	if _mat:
		_mat.emission = color
		_mat.emission_energy_multiplier = lerpf(0.2, lamp_max_emission, k)
