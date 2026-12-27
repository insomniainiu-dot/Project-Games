# Claim: core/20261227-star-map

| | |
|---|---|
| Lane | `core` + `combat` + `events` + `ui` + `art` + `docs` |
| Branch | `core/20261227-star-map` |
| Task | ไม่มีเลข |
| ใคร | Tone + AI session (Claude) |
| เริ่ม | 2026-12-27 |
| สถานะ | ready-for-review |

## เป้าหมาย
แผนที่อวกาศที่ขับยานเองไปดาวต่าง ๆ อัปเกรดยาน สู้ยาน และซากยาน The Quiet Star ที่เดินสำรวจได้ (Tone สั่ง)

## ไฟล์ที่จะแตะ
- ใหม่: `game/space/`, `game/room_visit.gd`, `combat/space/`, `world/space/`, `world/walk_room.gd`, `world/wreck_hall.gd`, `art/space/`, `art/ship/wreck/`, `art/ship/liner*.png`, `scripts/tools/gen_space_ships.gd`, `scripts/tools/gen_wreck_art.gd`, `tests/space_tests.gd`, `tools/space_simulate.gd`, ไอคอนใน `ui/icons/`
- แก้: `main.gd`, `game/game_state.gd`, `game/save_game.gd`, `game/mothership_visit.gd`, `game/tile_events.gd`, `combat/scene/battle_fx.gd`, `ui/main_ui.gd`, `world/mothership_hall.gd`, `world/lander_kit.gd`, `scripts/tools/gen_ui_icons.gd`, `tools/view_smoke.gd`, เอกสาร

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- `GameState.ship` (`ShipState`) เก็บในเซฟเป็นคีย์ `"ship"` ที่ไม่บังคับ · เซฟเก่าได้ยานใหม่ · VERSION ยังเป็น 4
- `main.fly()` เปิดแผนที่อวกาศแล้วค่อย `travel(stage)` · `TileEvents.fly` เป็น Callable ที่ชี้มาที่นี่
- `MothershipVisit.run()` คืน `bool` (true = ขึ้นยานออกไป)
- `MainUI.set_travel(on: bool)` แทนการรับชื่อด่าน
- ห้องที่เดินเองได้สืบทอด `WalkRoom` (ฉาก) และ `RoomVisit` (หน้าควบคุม)

## Requests (ขอให้ lane อื่นทำ)
- [ ] `docs`: ใส่ `game/space/**`, `game/room_visit.gd`, `game/mothership_visit.gd`, `tests/space_tests.gd`, `tools/space_simulate.gd` ในตาราง lane ของ `docs/WORKFLOW.md`

## บันทึกความคืบหน้า
- 2026-12-27: เสร็จ เทสต์ผ่าน 1,877 ข้อ และเล่นอัตโนมัติในเกมจริง

## เหลือ / ส่งต่อ
- ฉากซากยานเก่า (`scenes/levels/derelict_corridor.tscn`) เหลือใช้กับช่อง `derelict` ที่ยังไม่ได้วางบนกระดาน
- แผนที่ 1/2 ยังไม่เป็นดาวให้ลงจอด รอ O-06
