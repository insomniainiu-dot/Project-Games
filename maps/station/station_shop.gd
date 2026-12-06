class_name StationShop
extends Node
## ร้านค้าธีมป่า: ร้านในหมู่บ้าน (แผนที่ 1) และรถเข็นพ่อค้าเร่ (แผนที่ 2)
## ซื้ออาวุธ / ชุดเกราะ / อุปกรณ์เสริม / ของใช้ ขายอุปกรณ์สำรอง และเปลี่ยนอุปกรณ์ได้
## ข้อมูลไอเทม (ราคา/ค่าพลัง) อยู่ใน GameData.ITEMS
##   await shop.visit(player_stats, "armory")

const SHOPS := {
	"armory": {
		"title": "HUNTER'S LODGE",
		"greet": "\"Good steel for dark woods. Point it at bandits, not at me.\"",
		"stock": ["Thorn Dagger", "Hunter's Knife", "Yew Longbow", "Woodcutter's Axe", "Hide Jerkin", "Bark Mail", "Ironwood Plate", "Root Talisman", "Healing Moss"],
	},
	"supply": {
		"title": "HERBALIST",
		"greet": "\"Fresh from the bog... mostly harmless.\"",
		"stock": ["Thorn Dagger", "Wisp Lantern", "Hide Jerkin", "Swift Boots", "Owl Feather", "Heartwood Amulet", "Healing Moss", "Elder Moss", "Smoke Pouch"],
	},
	"workshop": {
		"title": "WOODWRIGHT",
		"greet": "\"Carved it myself. Mostly safe.\"",
		"stock": ["Thorn Dagger", "Hunter's Knife", "Wisp Lantern", "Hide Jerkin", "Swift Boots", "Owl Feather", "Healing Moss"],
	},
	"blackmarket": {
		"title": "SMUGGLER'S DEN",
		"greet": "\"You didn't see me. You didn't see these prices either.\"",
		"stock": ["Yew Longbow", "Woodcutter's Axe", "Bark Mail", "Root Talisman", "Heartwood Amulet", "Elder Moss", "Smoke Pouch"],
	},
	# ---- แผนที่ 2: รถเข็นพ่อค้าเร่ (ย้ายที่ไปเรื่อย ๆ ทุกรอบ)
	"caravan": {
		"title": "WANDERING CARAVAN",
		"greet": "\"Blades from twelve kingdoms! No refunds past the marsh.\"",
		"stock": ["Hunter's Knife", "Yew Longbow", "Moonsteel Sword", "Witchwood Staff", "Grave Maul", "Woodcutter's Axe", "Sap Tonic"],
	},
	"hauler": {
		"title": "TINKER'S CART",
		"greet": "\"Armor, mostly. Some of it used to be a tree.\"",
		"stock": ["Bark Mail", "Shadow Shroud", "Ironwood Plate", "Treant Plate", "Root Talisman", "Stone Heart", "Sap Tonic"],
	},
	"bazaar": {
		"title": "HEDGE-WITCH STALL",
		"greet": "\"Trinkets, tonics, and things that hum. Look but don't lick.\"",
		"stock": ["Sap Tonic", "Moonflower Elixir", "Smoke Pouch", "Swift Boots", "Owl Feather", "Raven Charm", "Heartwood Amulet"],
	},
}

var _dialogs: Dialogs
var _equip_window: EquipWindow


func setup(dialogs: Dialogs, equip_window: EquipWindow) -> void:
	_dialogs = dialogs
	_equip_window = equip_window


func visit(player: PlayerStats, shop_id: String) -> void:
	var info: Dictionary = SHOPS[shop_id]
	var text: String = info.greet
	while true:
		var pick := await _dialogs.choose("%s - %s\n%s\nGold %d   HP %d/%d" % [info.title, player.name, text, player.gold, player.hp, player.max_hp()], ["Buy", "Sell gear", "Equip", "Leave"])
		match pick:
			0:
				await _buy(player, info)
			1:
				await _sell(player)
			2:
				await _equip_window.open(player)
			_:
				return
		text = "\"Anything else?\""


func _buy(player: PlayerStats, info: Dictionary) -> void:
	var stock: Array = info.stock
	while true:
		var labels: Array = []
		for it in stock:
			var d: Dictionary = GameData.ITEMS[it]
			var detail: String = d.desc if d.type == "use" else "[%s] %s" % [GameData.SLOT_NAMES[d.type], GameData.stat_text(it)]
			labels.append("%s  %dG   %s%s" % [it, d.price, detail, "   (owned)" if player.owns(it) else ""])
		labels.append("Back")
		var pick := await _dialogs.choose("%s - Gold %d   Bag %d/%d   Gear %d/%d" % [info.title, player.gold, player.items.size(), GameData.MAX_ITEMS, player.gear.size(), GameData.MAX_GEAR], labels)
		if pick >= stock.size():
			return
		var item: String = stock[pick]
		var data: Dictionary = GameData.ITEMS[item]
		var price: int = data.price
		if player.gold < price:
			await _dialogs.message("Not enough Gold! (%s costs %dG, you have %dG)" % [item, price, player.gold])
			continue
		if data.type == "use":
			if not player.add_item(item):
				await _dialogs.message("Your bag is full!")
				continue
			player.gold -= price
			await _dialogs.message("Bought %s." % item)
			continue
		if player.gear.size() >= GameData.MAX_GEAR:
			await _dialogs.message("Your gear bag is full! Sell something first.")
			continue
		var confirm := await _dialogs.choose("Buy %s for %dG?\n%s\nIf equipped: %s" % [item, price, data.desc, _compare_text(player, item)], ["Buy", "Cancel"])
		if confirm != 0:
			continue
		player.gold -= price
		player.add_gear(item)
		var eq := await _dialogs.choose("You bought %s! Equip it now?" % item, ["Equip now", "Keep in gear bag"])
		if eq == 0:
			var old := player.equip(item)
			await _dialogs.message("Equipped %s.%s" % [item, " (%s went to your gear bag)" % old if old != "" else ""])


func _sell(player: PlayerStats) -> void:
	while true:
		if player.gear.is_empty():
			await _dialogs.message("You have no spare gear to sell.\n(Unequip something in the Equip window first.)")
			return
		var labels: Array = []
		for it in player.gear:
			labels.append("%s  -> %dG   %s" % [it, GameData.sell_price(it), GameData.stat_text(it)])
		labels.append("Back")
		var pick := await _dialogs.choose("Sell which gear? (half price)  Gold %d" % player.gold, labels)
		if pick >= player.gear.size():
			return
		var item: String = player.gear[pick]
		var value := GameData.sell_price(item)
		if await _dialogs.choose("Sell %s for %dG?" % [item, value], ["Sell", "Cancel"]) != 0:
			continue
		player.gear.remove_at(pick)
		player.gold += value


## เทียบค่าพลังถ้าสวม item เช่น "ATK 11->16, SPD 6->7"
func _compare_text(player: PlayerStats, item: String) -> String:
	var parts := PackedStringArray()
	for k in GameData.STAT_KEYS:
		var cur := player.stat(k)
		var nv := player.preview_stat(k, item)
		if nv != cur:
			parts.append("%s %d->%d" % [str(k).to_upper(), cur, nv])
	return ", ".join(parts) if not parts.is_empty() else "no stat change"
