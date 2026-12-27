extends Node3D
## Ship level root (HD-2D). Two modes:
##   "derelict"   - salvage the data core at the island console, then leave.
##   "mothership" - home base (replaces the board's castle): the island console
##                  opens the castle services; the airlock returns to the board.
## Emits `console_reached` when the player walks up to the island console
## (re-arms after they step away) and `finished(salvaged)` on leaving.
## The board game (DerelictVisit) listens to both. Standalone: leaving reloads.
##
## Debug screenshot (run windowed, not --headless):
##   godot --path . res://scenes/levels/derelict_corridor.tscn -- shot=C:/tmp/a.png pos=-6,0 frames=150 mode=mothership

signal console_reached
signal finished(salvaged: bool)

@export_enum("derelict", "mothership") var mode := "derelict"
@export var core_spin_speed := 1.5

@onready var player: DerelictPlayer = $Player
@onready var salvage_zone: Area3D = $Objectives/SalvageZone
@onready var exit_zone: Area3D = $Objectives/ExitZone
@onready var data_core: Node3D = $Objectives/DataCore
@onready var hint: Label = $HUD/Hint

var salvaged := false
var busy := false             ## a board menu is open -> freeze player + Esc
var _done := false
var _shot := ""
var _frames := 150


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			_shot = a.substr(5)
		elif a.begins_with("frames="):
			_frames = a.substr(7).to_int()
		elif a.begins_with("mode="):
			mode = a.substr(5)
		elif a.begins_with("pos="):
			var p := a.substr(4).split(",")
			if p.size() >= 2:
				player.global_position = Vector3(p[0].to_float(), 0.0, p[1].to_float())
	salvage_zone.body_entered.connect(_on_console)
	exit_zone.body_entered.connect(_on_exit)
	data_core.visible = mode == "derelict"
	_idle_hint()
	if _shot != "":
		_take_shot()


func _process(delta: float) -> void:
	if data_core.visible:
		data_core.rotate_y(core_spin_speed * delta)
	if not busy and Input.is_action_just_pressed("ui_cancel"):
		_leave()


## Host calls this around its menu so the player can't walk/leave meanwhile.
func set_busy(on: bool) -> void:
	busy = on
	player.input_enabled = not on
	if on:
		hint.text = ""
	else:
		_idle_hint()


func _idle_hint() -> void:
	if mode == "mothership":
		hint.text = "MOTHERSHIP  -  Command console: rest / change job / reset.   Airlock (west) = back to the board   [Esc]"
	elif salvaged:
		hint.text = "Data core recovered. Return to the airlock (west)."
	else:
		hint.text = "Salvage the control room console.   [WASD] move   [Esc] leave"


func _on_console(body: Node3D) -> void:
	if not body is DerelictPlayer or busy:
		return
	if mode == "derelict":
		if not salvaged:
			salvaged = true
			data_core.visible = false
			_idle_hint()
		return
	if console_reached.get_connections().is_empty():
		hint.text = "(Console: castle services open here when played from the board.)"
		return
	console_reached.emit()


func _on_exit(body: Node3D) -> void:
	if body is DerelictPlayer and not busy:
		_leave()


func _leave() -> void:
	if _done:
		return
	_done = true
	if finished.get_connections().is_empty():
		get_tree().reload_current_scene.call_deferred()   # standalone run
		return
	finished.emit(salvaged)


func _take_shot() -> void:
	for i in _frames:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(_shot)
	print("shot saved: ", _shot, " err=", err)
	get_tree().quit()
