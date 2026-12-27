class_name SteamVent
extends GPUParticles3D
## Periodic steam bursts from a leaking pipe.

@export var burst_time := Vector2(1.2, 2.5)   ## seconds venting (random min..max)
@export var pause_time := Vector2(1.5, 4.0)   ## seconds idle between bursts
@export var vent_light: OmniLight3D           ## optional faint light that brightens while venting
@export var vent_light_energy := 0.4

var _timer := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	emitting = false
	_timer = _rng.randf_range(0.3, pause_time.y)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		emitting = not emitting
		var range_v := burst_time if emitting else pause_time
		_timer = _rng.randf_range(range_v.x, range_v.y)
	if vent_light:
		var goal := vent_light_energy if emitting else 0.0
		vent_light.light_energy = move_toward(vent_light.light_energy, goal, delta * 2.0)
