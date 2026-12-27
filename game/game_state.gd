class_name GameState
extends RefCounted
## สถานะของเกมทั้งเกม (ผู้เล่น + วัน) ที่ระบบต่าง ๆ ใช้ร่วมกัน
## แก้ค่าแล้วเรียก notify() ให้ HUD (และอะไรก็ตามที่ฟัง changed) อัปเดตตาม
## ภายหลังใช้เป็นจุดเดียวสำหรับเซฟ/โหลด และขยายเป็นหลายผู้เล่นได้

signal changed

var player := PlayerStats.new()
var day := 1
var board_seed := 0 ## ตำแหน่งร้านและบอสของเกมนี้ (BoardPlaces) สุ่มตอนเริ่มเกมใหม่ · 0 = ตำแหน่งตั้งต้น
var ship := ShipState.new() ## ยานของผู้เล่น: อัปเกรดและแผนที่อวกาศ


func notify() -> void:
	changed.emit()
