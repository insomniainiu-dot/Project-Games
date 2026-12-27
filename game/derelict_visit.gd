class_name DerelictVisit
extends RefCounted
## เปิดฉากยาน (HD-2D) ทับเกมกระดาน แล้วรอจนผู้เล่นเดินออก airlock
##   (ยานแม่ย้ายไป game/mothership_visit.gd แล้ว โหมด "mothership" ในไฟล์นี้ไม่ได้ใช้ในเกม)
##   var salvaged: bool = await DerelictVisit.run(self, "derelict")
## on_console (async Callable) ถูกเรียกเมื่อผู้เล่นเดินถึงคอนโซลกลางห้อง (โหมด mothership)
## ฉากรันใน SubViewport ที่มี World3D ของตัวเอง -> แสง/Environment/ฟิสิกส์ ไม่ปนกับกระดาน
## ระหว่างนั้นปิดการเรนเดอร์ 3D ของกระดาน (disable_3d) ให้ประหยัด

const LEVEL := "res://scenes/levels/derelict_corridor.tscn"
## เหนือ HUD (2) แต่ใต้กล่องข้อความ (Dialogs = 5) เพื่อให้เมนูขึ้นทับฉากยานได้
const LAYER := 4


static func run(host: Node, mode := "derelict", on_console := Callable()) -> bool:
	var main_vp := host.get_viewport()
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	var box := SubViewportContainer.new()
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_STOP # กันคลิกทะลุไปปุ่มกระดาน
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.positional_shadow_atlas_size = 4096
	box.add_child(vp)
	layer.add_child(box)
	host.get_tree().root.add_child(layer)

	var level: Node = (load(LEVEL) as PackedScene).instantiate()
	level.mode = mode
	if on_console.is_valid():
		level.console_reached.connect(func():
			level.set_busy(true)
			await on_console.call()
			level.set_busy(false))
	vp.add_child(level)
	main_vp.disable_3d = true

	var salvaged: bool = await level.finished

	main_vp.disable_3d = false
	layer.queue_free()
	return salvaged
