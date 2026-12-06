# Claim: Phonlawat (เปลี่ยนธีมเอกสาร + เปลี่ยนภาพเป็น 2D-HD)

| | |
|---|---|
| Lane | `docs` + `art` (view2d, world) |
| Branch | `Phonlawat` |
| Task | ไม่มีเลข |
| ใคร | AI session (Claude) ตามคำสั่งเจ้าของ branch |
| เริ่ม | 2026-12-06 |
| สถานะ | ready-for-review |

## เป้าหมาย
เปลี่ยนธีมในไฟล์ `.md` จาก Sci-Fi เป็นแฟนตาซี Dungeon Crawler (DECISIONS D-08)
เปลี่ยนภาพเกมเป็น 2D-HD ทั้งกระดานหลักและแผนที่ 1/2 จากสไปรต์พิกเซลชุดเดียวกับโหมด 2D (D-09)

## ไฟล์ที่จะแตะ
- `CLAUDE.md`, `docs/*.md`
- cross-lane: `combat/README.md`, `.claude/skills/hd2d-cutout-character/SKILL.md` — เป็น `.md` ที่พูดถึงธีม

- ภาพ 2D: `view2d/**`, `world/hd2d_renderer.gd`, `world/board_view_3d.gd`, `world/map_view_3d.gd`, `witch.gd`, `tools/view_smoke.gd`
- cross-lane ของงาน 2D (เจ้าของ branch สั่ง): `core` (`main.gd`, `main.tscn`, `maps/**`), `board` (`board/**`, `game/turn_manager.gd`), `events` (`game/tile_events.gd`)

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- piece: `Witch` และ `View2DPiece` มี `move_to / play / set_facing / place` · `TileEvents`, `TurnManager`, `BoardWalker` รับ `Node` แทน `Witch`
- signal ใหม่: `TileEvents.town_freed(cell)`, `BoardWalker.choice_started(cells)`, `choice_ended`
- `Board.build()` ไม่รับ rng แล้ว และ `Board / StationBoard / SpaceBoard` เป็น `Node` ไม่สร้าง mesh
- คีย์ที่ยังไม่มีในโค้ด เปลี่ยนชื่อในแผน: `medbay` → `chapel`, `pod` → `locked_chest`, `relay` → `shrine`, `field_tech` → `field_magic`, `access_key` → `dungeon_key`, `null_sovereign` → `dungeon_lord`, `MatchState.colonies` → `towns`

## Requests (ขอให้ lane อื่นทำ)
- [x] `core`: `game_data.gd` เพิ่ม `},` ปิด `"Rockhide Grazer"` ที่หายตอน merge (แก้แล้วใน branch นี้ เจ้าของ branch อนุมัติ)
- [x] `art`: `witch.gd` ลบ `_idle_time = 0.0` (ตัวแปรถูกลบไปแล้ว) (แก้แล้ว)
- [x] `core` (`maps/`): `station_game.gd:102`, `space_game.gd:154` อาชีพ `"Fighter"` → `"Vanguard"` (แก้แล้ว)
- [ ] `core`, `combat`, `events`, `prog`: เปลี่ยนชื่อที่แสดงในเกมตามตารางใน `docs/GLOSSARY.md`

## บันทึกความคืบหน้า
- 2026-12-07: แผนที่ 1/2 มีปุ่ม Passive (P) · cross-lane `ui`: `PassiveWindow.can_reset` ซ่อนคำแนะนำเรื่องปราสาท
- 2026-12-07: เจ้าของ branch สั่งรวมระบบต่อสู้เป็นแบบที่แสดง stats (D-10) → แผนที่ 1/2 ใช้ `maps/map_battle.gd` · cross-lane: `core` (`game_data.gd` เติม `battle` / `weapon_type` / `cc_actions` / `cc_defense`), `combat` (README, คอมเมนต์ `battle.gd`)
- 2026-12-06: ข้อความบนจอของแผนที่ 1/2 มีพื้นหลังแล้ว · HUD ของสองแผนที่ใช้ `maps/map_hud.gd` (`MapHud`) ร่วมกัน
- 2026-12-06: เจ้าของ branch สั่งเปลี่ยนเป็น 2D-HD → เพิ่ม `HD2DRenderer` เป็นค่าปกติทั้ง 3 ฉาก · สลับโหมดด้วย `look`
- 2026-12-06: เกมเปิดเป็น 2D แล้วทั้ง 3 ฉาก · test ผ่าน 1,631 ข้อ · มุมมองยังเป็น top-down 3/4 ตามสเปก (O-02 ยังเปิด)
- 2026-12-06: แก้เอกสารครบ · แก้ error หลัง merge 3 จุด (cross-lane: `core`, `art`) · ยังไม่ได้เปลี่ยนชื่อที่แสดงในโค้ด
