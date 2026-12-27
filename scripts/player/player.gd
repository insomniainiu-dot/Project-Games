class_name DerelictPlayer
extends CharacterBody3D
## 8-direction walker for the HD-2D derelict level.
## Movement is relative to the active camera's yaw (camera only pitches today).

@export var speed := 3.2            ## m/s
@export var accel := 18.0           ## m/s^2 when pressing a direction
@export var decel := 24.0           ## m/s^2 when releasing
@export var gravity := 20.0

@onready var sprite: SheetSprite = $Sprite

var facing := 0                     ## dir8, 0 = facing camera
var input_enabled := true           ## false while a menu is open


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if input_enabled:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	var dir := Vector3.ZERO
	if input != Vector2.ZERO:
		var right := Vector3.RIGHT
		var back := Vector3.BACK          # +Z = toward camera = screen "down"
		var cam := get_viewport().get_camera_3d()
		if cam:
			right = Vector3(cam.global_basis.x.x, 0, cam.global_basis.x.z).normalized()
			back = Vector3(cam.global_basis.z.x, 0, cam.global_basis.z.z).normalized()
		dir = right * input.x + back * input.y
		facing = SheetSprite.dir8_from_screen(input)

	var hv := Vector3(velocity.x, 0, velocity.z)
	var rate := accel if dir != Vector3.ZERO else decel
	hv = hv.move_toward(dir * speed, rate * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravity * delta

	move_and_slide()
	sprite.show_state(hv.length() > 0.25, facing)
