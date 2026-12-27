class_name Campaign
## ข้อมูลที่ส่งต่อข้ามแผนที่ (static var อยู่รอดตอนเปลี่ยนฉาก)
## แผนที่ 1 จบ -> Campaign.store(...) -> เปลี่ยนไปแผนที่ 2 -> แผนที่ 2 อ่าน Campaign.players
## ถ้าเปิดแผนที่ 2 ตรง ๆ (ไม่ผ่านแผนที่ 1) players จะว่าง แผนที่ 2 จะสร้างผู้เล่นใหม่เอง

static var players: Array = [] # [{name, color, stats: PlayerStats}]
static var first := 0          # ผู้เล่นที่ได้เล่นก่อนในแผนที่ถัดไป (ผู้ชนะแผนที่ก่อนหน้า)


static func store(list: Array, first_player: int) -> void:
	players.clear()
	for p in list:
		players.append({name = p.name, color = p.color, stats = p.stats})
	first = first_player
