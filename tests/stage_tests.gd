extends SceneTree
## Unit test ของระบบ 2 ด่าน (ผังช่อง / ย้ายด่าน / เซฟ):  Godot --headless --path . --script res://tests/stage_tests.gd

var _passed := 0
var _failed := 0


func _init() -> void:
	_layouts()
	_towns_and_monsters()
	_player()
	_save()
	_build()
	_places()
	_hall()
	print("\nStage tests: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		print("  FAIL %s" % what)


func _around(cells: Array, c: Vector2i) -> Array:
	return Board.DIRS.map(func(d): return c + d).filter(func(n): return cells.has(n))


func _layouts() -> void:
	print("- layouts")
	check(Board.layout() == Board.layout("desert"), "the default layout is the desert")
	check(Board.layout("desert").size() == 90, "desert has 90 tiles")
	check(Board.layout("ship").size() == 86, "ship has 86 tiles")
	for id: String in GameData.STAGES:
		var st: Dictionary = GameData.STAGES[id]
		var cells := Board.layout(id)
		var seen := {}
		for c in cells:
			seen[c] = true
		check(seen.size() == cells.size(), "%s: no tile is listed twice" % id)
		check(cells.has(Board.start_tile(id)) and st.special[Board.start_tile(id)] == "castle", "%s: starts on its castle tile" % id)
		for c in st.special:
			check(cells.has(c), "%s: special tile %s (%s) is on the board" % [id, c, st.special[c]])
		var kinds: Array = st.special.values()
		for k in ["castle", "shop", "smithy"]:
			check(kinds.count(k) == 1, "%s: has one %s" % [id, k])
		# เดินถึงกันหมด
		var open: Array = [cells[0]]
		var reached := {cells[0]: true}
		while not open.is_empty():
			for n in _around(cells, open.pop_back()):
				if not reached.has(n):
					reached[n] = true
					open.append(n)
		check(reached.size() == cells.size(), "%s: every tile can be reached" % id)
		var ends := cells.filter(func(c): return _around(cells, c).size() < 2)
		for c in ends:
			check(st.special.get(c, "") in ["castle", "town"], "%s: dead end %s is the start or a town" % [id, c])
		check(GameData.STAGES.has(GameData.next_stage(id)) and GameData.next_stage(id) != id, "%s: leads to another stage" % id)


func _towns_and_monsters() -> void:
	print("- towns and monsters")
	var total := 0
	for id: String in GameData.STAGES:
		var towns := GameData.stage_towns(id)
		total += towns.size()
		var marked: Array = GameData.STAGES[id].special.keys().filter(func(c): return GameData.STAGES[id].special[c] == "town")
		check(towns.size() == 2 and marked.all(func(c): return towns.has(c)) and marked.size() == 2, "%s: town tiles match GameData.TOWNS" % id)
		for m in GameData.STAGES[id].wild + towns.map(func(c): return GameData.TOWNS[c].guard):
			check(GameData.MONSTERS.has(m), "%s: monster %s exists" % [id, m])
			var tex: Texture2D = load(GameData.MONSTERS[m].sprite)
			check(tex != null and tex.get_width() % int(GameData.MONSTERS[m].frames) == 0 and tex.get_height() % 2 == 0, "%s: sheet divides into frames" % m)
	check(total == GameData.TOWNS.size(), "every town belongs to one stage")


func _player() -> void:
	print("- player")
	var p := PlayerStats.new()
	check(p.stage == "desert" and p.tile == Board.start_tile("desert"), "a new game starts in the desert")
	p.remember_step(Vector2i(3, 0))
	p.came_from = Vector2i(3, 0)
	p.go_to_start("ship")
	check(p.stage == "ship" and p.tile == Board.start_tile("ship"), "travel puts the player on the other start tile")
	check(p.trail.is_empty() and p.came_from == Board.NO_TILE, "travel clears the way back")
	check(p.step_back(3).is_empty(), "an event can't push the player back into the other stage")
	p.towns.append(Vector2i(-1, 5))
	check(p.freed_in("desert") == 1 and p.freed_in("ship") == 0, "freed towns are counted per stage")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 8:
		check(GameData.SHIP_WILD_MONSTERS.has(EventRunner._fight_request(p, {}, rng).monster), "event fights on the ship use ship monsters")


func _save() -> void:
	print("- save")
	var s := GameState.new()
	s.player.go_to_start("ship")
	s.player.tile = Vector2i(5, 3)
	s.player.towns.append(Vector2i(19, 3))
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(s)))
	var s2 := GameState.new()
	check(SaveGame.apply(s2, data) and s2.player.stage == "ship" and s2.player.tile == Vector2i(5, 3) and s2.player.towns == s.player.towns, "stage, tile and towns round-trip")
	# เซฟ v3 (ก่อนมีด่าน)
	var old := GameState.new()
	old.player.tile = Vector2i(12, 7)
	var v3: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(old)))
	v3.version = 3
	v3.player.erase("stage")
	check(SaveGame.apply(s2, v3) and s2.player.stage == "desert" and s2.player.tile == Vector2i(12, 7), "a v3 save opens in the desert on the same tile")
	data.player.stage = "moon"
	check(SaveGame.apply(s2, data) and s2.player.stage == "desert", "an unknown stage falls back to the desert")
	data.player.stage = "ship"
	data.player.tile = [12, 7]
	check(SaveGame.apply(s2, data) and s2.player.tile == Board.start_tile("ship"), "a tile that isn't on the board sends the player to the start")


func _build() -> void:
	print("- board")
	for id: String in GameData.STAGES:
		var b := Board.new()
		b.build(id)
		check(b.stage == id and b.tile_types.size() == Board.layout(id).size(), "%s: board builds" % id)
		var count := {}
		for c in b.tile_types:
			count[b.tile_types[c]] = int(count.get(b.tile_types[c], 0)) + 1
		var special: Dictionary = GameData.STAGES[id].special
		check(b.tile_types.keys().all(func(c): return b.type_of(c) == special.get(c, "mystery")), "%s: only special tiles are known in advance %s" % [id, count])
		check(count.town == 2 and count.shop == 1 and count.smithy == 1, "%s: shops and boss towns are shown" % id)
		var shown: Array = special.values() + GameData.TILE_PATTERN + ["boss"]
		check(shown.all(func(t): return StageView.TILE_ART.has(t)), "%s: every tile face has art" % id)
		b.free()


## ร้านและบอสสุ่มที่ทุกเกม (board/board_places.gd)
func _places() -> void:
	print("- random shops and bosses")
	for id: String in GameData.STAGES:
		var start := BoardPlaces.pick(id, 0)
		check(start.special == GameData.STAGES[id].special and start.towns.keys() == GameData.stage_towns(id), "%s: seed 0 keeps the default places" % id)
		check(str(BoardPlaces.pick(id, 77)) == str(BoardPlaces.pick(id, 77)), "%s: the same seed gives the same places" % id)
		var cells := {}
		for c in Board.layout(id):
			cells[c] = true
		var bad := 0
		var fell_back := 0
		var used := {}
		for s in range(1, 201):
			var p := BoardPlaces.pick(id, s)
			var kinds: Array = p.special.values()
			var spots: Array = p.special.keys().filter(func(c): return p.special[c] in ["shop", "smithy", "town"])
			fell_back += int(p.special == GameData.STAGES[id].special)
			var ok := kinds.count("shop") == 1 and kinds.count("smithy") == 1 and kinds.count("town") == 2 and kinds.count("castle") == 1
			var ids: Array = p.towns.values()
			ids.sort()
			var want: Array = GameData.stage_towns(id)
			want.sort()
			ok = ok and ids == want and p.towns.keys().all(func(c): return p.special[c] == "town")
			for c in spots:
				used[c] = true
				ok = ok and cells.has(c) and BoardPlaces.sites(id, p.special[c]).has(c)
				var steps := BoardPlaces._steps(cells, c)
				ok = ok and steps[Board.start_tile(id)] >= (BoardPlaces.BOSS_FROM_START if p.special[c] == "town" else BoardPlaces.SHOP_FROM_START)
				ok = ok and spots.all(func(o): return o == c or steps[o] >= BoardPlaces.APART)
			bad += int(not ok)
		check(bad == 0 and fell_back < 3, "%s: 200 games all have fair places (%d bad, %d default, %d different tiles)" % [id, bad, fell_back, used.size()])
		check(used.size() >= 14, "%s: places vary between games" % id)
	var s := GameState.new()
	s.board_seed = 2147483647
	var t := GameState.new()
	check(SaveGame.apply(t, JSON.parse_string(JSON.stringify(SaveGame.to_dict(s)))) and t.board_seed == s.board_seed, "the places survive a save")
	var old := SaveGame.to_dict(s)
	old.erase("board_seed")
	check(SaveGame.apply(t, old) and t.board_seed == 0, "an older save keeps the default places")


# ================================================================ โถงยานแม่ (game/home_services.gd, world/mothership_hall.gd)
func _hall() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var p := PlayerStats.new()
	p.items.clear()
	check(HomeServices.claim_supplies(p, 3, rng) != "" and p.items.size() == 1, "hall: supplies give one item")
	check(HomeServices.claim_supplies(p, 3, rng) == "" and p.items.size() == 1, "hall: only once a day")
	check(HomeServices.claim_supplies(p, 4, rng) != "", "hall: again the next day")
	while p.items.size() < GameData.MAX_ITEMS:
		p.items.append("Medkit")
	var gold := p.gold
	check(HomeServices.claim_supplies(p, 5, rng) != "" and p.gold > gold and p.items.size() == GameData.MAX_ITEMS, "hall: full bag gives Gold instead")
	gold = p.gold
	check(HomeServices.settle_bet(p, 5, 25, 9, 4) == 25 and HomeServices.settle_bet(p, 5, 25, 4, 9) == -25 and HomeServices.settle_bet(p, 5, 25, 7, 7) == 0 and p.gold == gold, "hall: win, lose and tie")
	check(HomeServices.used_today(p, "dice", 5) == 3 and HomeServices.used_today(p, "dice", 6) == 0, "hall: bets are counted per day")
	check(HomeServices.spar_reward(p, 5, "Goblin") == 8 and HomeServices.spar_reward(p, 5, "Goblin") == 0 and HomeServices.spar_reward(p, 6, "Goblin") == 8, "hall: simulator EXP once a day")
	var q := PlayerStats.new()
	q.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(q.hall == p.hall and HomeServices.used_today(q, "dice", 5) == 3, "hall: daily limits survive a save")
	var old := p.to_dict()
	old.erase("hall")
	q.from_dict(old)
	check(q.hall.is_empty(), "hall: old saves load")
	for id: String in GameData.JOBS:
		check(MothershipHall.CREW.has(id) and HomeServices.TALK.has(id) and ResourceLoader.exists("res://characters/walk/%s.png" % id.to_lower()), "hall: %s has a place, lines and a sprite" % id)
	var hall := MothershipHall.new() # ที่ยืนของทุกจุดต้องไม่ทับของ และอยู่ในระยะใช้งาน
	for id: String in MothershipHall.STATIONS:
		var s: Dictionary = MothershipHall.STATIONS[id]
		check(not hall._solid(s.stand) and not hall._solid(Vector2(s.stand.x, MothershipHall.LANE)) and s.at.distance_to(s.stand) < s.reach, "hall: %s can be reached" % id)
		check(MothershipVisit.INFO.has(id) and ResourceLoader.exists("res://ui/icons/%s.png" % MothershipVisit.INFO[id][0]), "hall: %s has an icon" % id)
	hall.free()
