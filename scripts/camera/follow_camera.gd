class_name FollowCamera
extends Camera3D
## HD-2D follow camera: narrow FOV perspective, pitched down, smooth follow.
## Also drives CameraAttributesPractical DoF so the focus plane stays on the
## target -> tilt-shift look (blur near + far).

@export var target: Node3D
@export_range(5.0, 60.0) var fov_deg := 25.0
@export_range(10.0, 80.0) var pitch_deg := 40.0
@export var distance := 22.0            ## metres from look point
@export var look_height := 1.0          ## aim point above target origin
@export var smooth := 5.0               ## higher = snappier follow

@export_group("Depth of field (tilt-shift)")
@export var dof_enabled := true
@export var dof_near_margin := 5.0      ## blur things this far in front of focus
@export var dof_near_transition := 3.0
@export var dof_far_margin := 2.5       ## blur things this far behind focus
@export var dof_far_transition := 5.0
@export_range(0.0, 1.0) var dof_amount := 0.1


func _ready() -> void:
	top_level = true
	if attributes == null:
		attributes = CameraAttributesPractical.new()
	_apply_lens()
	if target:
		global_position = _goal()


func _process(delta: float) -> void:
	_apply_lens()
	if target:
		global_position = global_position.lerp(_goal(), 1.0 - exp(-smooth * delta))
	_update_dof()


func _apply_lens() -> void:
	fov = fov_deg
	rotation_degrees = Vector3(-pitch_deg, 0.0, 0.0)


func _goal() -> Vector3:
	var p := deg_to_rad(pitch_deg)
	var look := target.global_position + Vector3.UP * look_height
	return look + Vector3(0.0, sin(p), cos(p)) * distance


func _update_dof() -> void:
	var attr := attributes as CameraAttributesPractical
	if attr == null:
		return
	attr.dof_blur_near_enabled = dof_enabled
	attr.dof_blur_far_enabled = dof_enabled
	attr.dof_blur_amount = dof_amount
	attr.dof_blur_near_distance = maxf(distance - dof_near_margin, 0.1)
	attr.dof_blur_near_transition = dof_near_transition
	attr.dof_blur_far_distance = distance + dof_far_margin
	attr.dof_blur_far_transition = dof_far_transition
