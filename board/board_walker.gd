class_name BoardWalker
extends Node
## เดินตัวละครบนกระดานตามจำนวนก้าว ถ้าเจอทางแยกให้ผู้เล่นเลือกทิศ
## ตำแหน่งบนกระดานเก็บใน PlayerStats (tile / came_from) ไม่ได้เก็บที่นี่
## ไม่รู้จักภาพ: piece ใช้ผ่าน interface ใน ARCHITECTURE 4.3, ลูกศรเลือกทางให้ view ฟัง signal แล้ววาดเอง
##   await walker.walk(player, piece, 7)

signal choice_started(cells: Array[Vector2i])
signal choice_ended

const STEP_TIME := 0.3

var _board: Board
var _ui: MainUI


func setup(board: Board, ui: MainUI) -> void:
	_board = board
	_ui = ui


## ย้ายด่าน: เดินบนกระดานใหม่
func set_board(board: Board) -> void:
	_board = board


func walk(player: PlayerStats, piece: Node, steps: int) -> void:
	var first_step := true
	for i in steps:
		_ui.set_steps_text("Steps left: %d" % (steps - i))
		var options := _board.neighbors(player.tile)
		# ห้ามเดินย้อนกลับ ยกเว้นก้าวแรก หรือเจอทางตัน
		if not first_step and options.size() > 1:
			options.erase(player.came_from - player.tile)
		var dir: Vector2i
		if options.size() == 1:
			dir = options[0]
		else:
			piece.play("idle")
			dir = await _ask_direction(player.tile, options)
		first_step = false
		piece.play("walk")
		player.remember_step(player.tile) # ใช้ตอนอีเวนต์สั่ง "ถอย N"
		player.came_from = player.tile
		player.tile += dir
		await piece.move_to(player.tile, STEP_TIME)
	piece.play("idle")
	piece.set_facing(Board.DOWN) # หยุดแล้วหันหน้าเข้าหาผู้เล่น
	_ui.set_steps_text("Steps left: 0")


func _ask_direction(from: Vector2i, options: Array[Vector2i]) -> Vector2i:
	_ui.append_steps_text("  - Choose a way! (Arrow keys / buttons)")
	var cells: Array[Vector2i] = []
	for d in options:
		cells.append(from + d)
	choice_started.emit(cells)
	var chosen: Vector2i = await _ui.choose_direction(options)
	choice_ended.emit()
	return chosen
