# ARCHITECTURE — โครงสร้างโค้ดและสัญญาระหว่างระบบ

Engine: **Godot 4.7.x, GDScript (typed)**, renderer Forward+ (D3D12 บน Windows)

## 1. สามชั้น (สำคัญที่สุด)

```
┌────────────── VIEW (ภาพ/เสียง/UI) ──────────────┐   lane: art, ui
│ view2d/ (ฉาก+สไปรต์)  world/ (แสดง 2D-HD)  ui/   │   อ่าน state, ฟัง signal, เล่นแอนิเมชัน
└───────────────▲──────────────────┬───────────────┘   ส่ง "คำสั่งของผู้เล่น" ลงไป
          signal/ผลลัพธ์            │ intent (เช่น roll, choose(index))
┌───────────────┴──────────────────▼───────────────┐
│ LOGIC (กติกา)  game/ board/(ส่วนกติกา) combat/    │   lane: board, combat, econ, events, prog, ai
  space/                   การต่อสู้ของยาน: ship_battle (กติกา pure), ship_ai, ship_stage (ฉาก), ship_battle_ui
│ pure เท่าที่ทำได้ · RNG ส่งเข้ามา · test ได้ headless │
└───────────────▲──────────────────────────────────┘
┌───────────────┴──────────────────────────────────┐
│ DATA  game_data.gd → game/data/*.gd, *_balance.gd │   ตัวเลข/ตาราง ไม่มี logic
└──────────────────────────────────────────────────┘
```

กฎ:
1. **Logic ไม่ import view** — ห้ามอ้าง `Sprite2D`, `MeshInstance3D`, `Camera*`, `Witch`, `Tween` ของภาพ ใน logic
2. **View ไม่ตัดสินกติกา** — view แค่แสดงผลและส่งการเลือกของผู้เล่น
3. เพราะเหตุนี้ **2D และ 2D-HD ต่างกันแค่ชั้น view** (ดู ART_DIRECTION ข้อ 5)
4. Engine ที่ดีอยู่แล้วให้ดูเป็นแบบอย่าง: `combat/cc_battle.gd` (pure, seed ได้, มี event log, replay ได้)

### สถานะตอนนี้ (หนี้เทคนิคที่รู้แล้ว)
- แยกแล้ว: `Board`, `StationBoard`, `SpaceBoard` มีแต่ผัง/กติกา · ภาพกระดานหลักที่ใช้อยู่คือ `StageView` (ด่านทะเลทราย `DesertWorld` / ด่านในยาน `ShipWorld`) · ภาพแผนที่ 1/2 คือ `View2DMap` ซึ่ง `HD2DRenderer` อ่านไปแสดงเป็น 2D-HD · อีกแบบของแผนที่ 1/2 (`MapView3D`) มีฟังก์ชันชุดเดียวกัน — เพิ่มฟังก์ชันที่เกมเรียกให้ฝั่งหนึ่งต้องเพิ่มอีกฝั่งด้วย · ที่เหลือ: ฟังก์ชันแปลงพิกัด 3D (`tile_pos`, `world_pos`) ยังอยู่ในไฟล์กระดาน และ `station_game.gd`/`space_game.gd` ยังรวมกติกากับ UI
- `TurnManager`, `TileEvents`, `BoardWalker` ใช้ interface "piece" แล้ว (ข้อ 4.3) · ภาพฟัง signal `TileEvents.town_freed`, `BoardWalker.choice_started / choice_ended`
- `GameState` มีผู้เล่นคนเดียว → `MatchState` หลายคน (งาน `core`)
- `game_data.gd` ใหญ่และทุก lane แตะ → แตกเป็น `game/data/<domain>_data.gd`

## 2. แผนผังโฟลเดอร์ (เป้าหมาย)

```
main.gd / main.tscn        ประกอบระบบ (core)
game_data.gd               ข้อมูลกลาง (กำลังแตกออก) (core)
game/
  core/                    MatchState, PlayerState, RNG, signal bus (core)
  data/                    ตารางข้อมูลแยกตามระบบ (แต่ละ lane เป็นเจ้าของไฟล์ของตัวเอง)
  match/                   ลำดับเทิร์นหลายคน, สัปดาห์, อันดับ, จบเกม (board)
  economy/                 อาณานิคม, ลงทุน, net worth (econ)
  events/                  handler ของช่องใหม่ ๆ (events)
  progression/             อาชีพ, job level, เปลี่ยนอาชีพ (prog)
  ai/                      CPU บนกระดาน (ai)
  space/                   แผนที่อวกาศ: ข้อมูล+ตัวเลขสมดุล (space_data), ยานของผู้เล่น (ship_state, เซฟใน GameState.ship), หน้าควบคุม (space_visit), อู่ (shipyard_window), สำรวจซากยาน (wreck_visit), โหมดทอยเต๋า: ผังช่อง (space_lanes) + ทอย/เดิน (lane_trip) + เหตุการณ์ (lane_events)
                           ดาวที่ลงเดินได้: planet_data (พื้นที่ เคส ตัวเลข), planet_map (ผัง+หาทาง pure), planet_track (ช่องเดิน pure), planet_trip (ทอยเต๋า), planet_events (เหตุการณ์ของช่อง), planet_cases (กติกาเคส pure), planet_visit (หน้าเล่น)
  room_visit.gd            หน้าควบคุมของห้องที่เดินเองได้ ใช้ร่วมกันโดย mothership_visit และ space/wreck_visit (events)
  *.gd                     ไฟล์เดิม (เจ้าของตาม WORKFLOW ข้อ 2)
board/                     ผังกระดาน + การเดิน (board)
combat/                    การต่อสู้ (combat)
ui/                        หน้าจอ (ui)
view2d/                    ฉากและสไปรต์ 2D ต้นทางของทุกโหมด (art)
world/                     ภาพกระดานหลัก (stage_view, desert_*, ship_*), ห้องที่เดินเองได้ (walk_room → โถงยานแม่ mothership_hall + lander_kit, ซากยาน wreck_hall), ฉากบินออก (flight_kit), แผนที่อวกาศ (space/star_map, space/space_kit, space/lane_view), ดาดฟ้ารุ่นก่อนสำหรับแล็บ (scenery), แสงและ shader กลาง (scene_lighting) + ตัวแสดงผล 2D-HD (hd2d_renderer) (art)
  planet/                  ฉากบนดาว: planet_look (สี/ภาพ), planet_kit (พื้น ของตกแต่ง น้ำ แสง), planet_ground (แผนที่ที่เดินได้) · ฉากต่อสู้ใช้ combat/scene/battle_planet
scenes/ scripts/ shaders/ ฉากในยานที่เดินได้: Mothership / ยานร้าง (art) — ดู SHIP_INTERIOR.md
art/                       เท็กซ์เจอร์ placeholder + วัสดุของยาน (art)
characters/ monsters/ textures/ assets/   ไฟล์ภาพ (art)
tests/                     test headless (lane ตามระบบ)
tools/                     simulation, แล็บ, smoke test
docs/                      เอกสาร (docs) · docs/sessions/ (ทุก session)
```

## 3. ข้อมูลผู้เล่นและ state

- `PlayerStats` (`player_stats.gd`) = ข้อมูลตัวละคร 1 คน (ค่าพลัง, ไอเทม, อุปกรณ์, gold, towns, karma …)
- `GameState` (`game/game_state.gd`) = state ของเกม + signal `changed` + `notify()`
- เป้าหมาย `MatchState`:
  ```gdscript
  class_name MatchState
  var players: Array[PlayerStats]
  var current: int            # index ผู้เล่นที่กำลังเล่น
  var day: int
  var week: int
  var weeks_total: int
  var colonies: Dictionary    # Vector2i -> {owner:int(-1=ไม่มี), level:int, guard:String}
  var rng: RandomNumberGenerator
  signal changed
  ```
  ระหว่างทาง ให้ `GameState.player` ชี้ไปที่ `players[current]` เพื่อไม่ทำให้โค้ดเดิมพัง
- Save: `SaveGame` เขียน JSON ทั้ง `MatchState` · ทุก field ใหม่ต้องมีค่า default ตอนโหลดเซฟเก่า

## 4. สัญญา (Interface) ระหว่าง lane

เปลี่ยนสัญญาเหล่านี้ = ต้องเขียนในส่วน "สัญญา/Interface" ของ claim file และแจ้งใน PR

### 4.1 การต่อสู้ (`combat` ⇄ `events`/`board`)
- เรียกผ่าน bridge เท่านั้น: `CCBridge` — lane อื่นห้ามเรียก `CCBattle` ตรง
- ผลลัพธ์การต่อสู้ (Dictionary) อย่างน้อยต้องมี:
  `{ "winner": "a"|"b"|"draw"|"fled", "hp_a": int, "hp_b": int, "exp": int, "gold": int, "drops": Array, "log": Array }`
- PvP ใช้รูปแบบเดียวกัน (`a`, `b` เป็นผู้เล่นทั้งคู่) → บทลงโทษ Plunder ทำโดย lane `combat` แล้วคืนผลเป็น `{ "plunder": {"type": String, ...} }`
- ยานใช้คู่ของตัวเอง: `ShipState.battle_config()` → `ShipBattleUI.start()` → `ShipState.apply_result()` (ไม่ผ่าน `CCBridge` เพราะเป็นค่าของยาน ไม่ใช่ตัวละคร)

### 4.2 ผลของช่อง (`events` เป็นศูนย์กลาง)
- เป้าหมาย: registry — `TileEvents.register(tile_type: String, handler: Callable)` โดย handler เป็น `func(player: PlayerStats, cell: Vector2i) -> void` (coroutine ได้)
- ระบบใหม่ (เช่น `medbay`, `warp`, `pod`) ลงทะเบียน handler จากไฟล์ใน lane ตัวเอง → ไม่ต้องแก้ `match` ใน `tile_events.gd`
- ก่อนมี registry: ขอผ่าน Requests ให้ `events` เพิ่ม hook

### 4.3 ตัวหมาก (piece) บนกระดาน (`board`/`events` ⇄ `art`)
logic เห็นหมากผ่าน interface นี้เท่านั้น (duck typing):
```gdscript
func move_to(cell: Vector2i, duration: float) -> void   # await ได้
func play(anim: String) -> void                          # "idle", "walk", "hit", "ko", "cheer"
func set_facing(dir: Vector2i) -> void
func place(cell: Vector2i) -> void                       # ย้ายไปช่องนั้นทันที
```
`Witch` (3D) และ `View2DPiece` (2D) มีครบทั้ง 4 ฟังก์ชัน · `play` ตอนนี้รองรับ "walk" กับ "idle"

### 4.4 UI (`ui` ⇄ logic)
- ข้อความ/ตัวเลือก: `await dialogs.message(text)`, `await dialogs.choose(title, options) -> int` (มีอยู่แล้ว) — logic ใช้แค่ 2 ฟังก์ชันนี้ + หน้าต่างเฉพาะที่ส่งผ่าน `setup()`
- ผู้เล่น CPU: logic ต้องถามการตัดสินใจผ่าน "controller" ของผู้เล่น (`HumanController` เรียก dialogs, `CpuController` ของ lane `ai` คืนคำตอบทันที) — ห้าม logic เรียก dialogs ตรงเมื่อเป็นคำถามที่ CPU ต้องตอบ

### 4.5 ข้อมูล (DATA)
- คีย์ข้อมูลเป็นอังกฤษ ไม่เปลี่ยนชื่อคีย์เดิม (ดู GLOSSARY) · ชื่อที่แสดงอยู่ใน field `name`/`label`
- อ้างอิงข้ามตารางด้วยคีย์ String ไม่ใช่ index

## 5. Coding standard

- **Typed GDScript** ทุกที่: `var x: int`, `func f(a: String) -> void`, `for k: String in arr`
- ไฟล์ละ 1 `class_name` · prefix ตามระบบ (`CC*`, `DD*`, `Econ*`, `Match*`, `View2D*`)
- คอมเมนต์หัวไฟล์ `##` บอกหน้าที่ + ตัวอย่างการใช้ (แบบใน `board.gd`)
- ตัวเลขเกมอยู่ใน `*_balance.gd` / data — ห้าม magic number ใน logic/UI
- สุ่ม: รับ `RandomNumberGenerator` จากภายนอก
- async: ใช้ `await` + signal ไม่ใช้ `yield`/timer ลอย ๆ ใน logic
- ห้าม `get_node("../../...")` ข้ามระบบ — ส่ง dependency ผ่าน `setup(...)` (แบบใน `main.gd`)
- ข้อความในเกม: อังกฤษ · คอมเมนต์: ไทยได้
- ไฟล์ยาวเกิน ~600 บรรทัด → พิจารณาแตก

## 6. Test

- ทุก engine ที่เป็น pure logic ต้องมี test headless ใน `tests/` (exit 0 = ผ่าน) — ดูแบบอย่าง `tests/cc_tests.gd`
- ระบบที่มีตัวเลขสมดุล ต้องมี simulation ใน `tools/` (แบบ `cc_simulate.gd`)
- ตั้ง seed ทุก test ให้ผลซ้ำได้
- ก่อน PR: รัน test ของ lane ตัวเอง · ถ้าแตะสัญญาข้อ 4 → รัน test ทั้งหมด
- ฉากกระดาน: `tools/view_smoke.gd` เปิดฉากหลัก + แผนที่ 1/2 เดินจริงแล้วถ่ายรูป (ไม่ใส่โหมด = ค่าปกติของแต่ละฉาก · ใส่ `flat` / `hd2d` / `diorama` เพื่อบังคับโหมดของแผนที่ 1/2 · ใส่ `main` / `maps` เพื่อตรวจเฉพาะบางฉาก)
- งานภาพ: ใช้ screenshot loop (`-- shot=<path>`) ตาม skill `hd2d-cutout-character` แล้วเปิดดูรูปจริง
