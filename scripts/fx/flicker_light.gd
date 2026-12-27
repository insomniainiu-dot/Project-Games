class_name FlickerLight
extends Light3D
## Faulty fluorescent tube: steady most of the time, then a random burst of
## rapid on/off stutters, sometimes a longer blackout.

@export var color := Color(0.78, 1.0, 0.93):
	set(v):
		color = v
		light_color = v
@export var on_energy := 1.6
@export var off_energy := 0.0
@export var steady_time := Vector2(1.5, 5.0)     ## random seconds between bursts (min, max)
@export var burst_time := Vector2(0.15, 0.7)     ## random burst length
@export var stutter_rate := 22.0                 ## toggles per second inside a burst
@export_range(0.0, 1.0) var blackout_chance := 0.2
@export var blackout_time := Vector2(0.4, 1.6)
@export var tube_mesh: MeshInstance3D            ## emissive tube (optional)
@export var tube_max_emission := 5.0

enum State { STEADY, BURST, BLACKOUT }
var _state := State.STEADY
var _timer := 0.0
var _toggle := 0.0
var _on := true
var _mat: StandardMaterial3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	light_color = color
	_timer = _rng.randf_range(steady_time.x, steady_time.y)
	if tube_mesh:
		var m: Material = tube_mesh.get_active_material(0)
		if m is StandardMaterial3D:
			_mat = (m as StandardMaterial3D).duplicate()
			tube_mesh.material_override = _mat
	_apply(true)


func _process(delta: float) -> void:
	_timer -= delta
	match _state:
		State.STEADY:
			if _timer <= 0.0:
				_state = State.BURST
				_timer = _rng.randf_range(burst_time.x, burst_time.y)
		State.BURST:
			_toggle -= delta
			if _toggle <= 0.0:
				_toggle = _rng.randf_range(0.3, 1.0) / maxf(stutter_rate, 0.1)
				_on = not _on
				_apply(_on)
			if _timer <= 0.0:
				if _rng.randf() < blackout_chance:
					_state = State.BLACKOUT
					_timer = _rng.randf_range(blackout_time.x, blackout_time.y)
					_apply(false)
				else:
					_end_burst()
		State.BLACKOUT:
			if _timer <= 0.0:
				_end_burst()


func _end_burst() -> void:
	_state = State.STEADY
	_timer = _rng.randf_range(steady_time.x, steady_time.y)
	_on = true
	_apply(true)


func _apply(on: bool) -> void:
	# slight random dimming when "on" during a burst sells the failing ballast
	var e := on_energy if on else off_energy
	if on and _state == State.BURST:
		e *= _rng.randf_range(0.4, 1.0)
	light_energy = e
	if _mat:
		_mat.emission = color
		_mat.emission_energy_multiplier = tube_max_emission * (e / maxf(on_energy, 0.001))
