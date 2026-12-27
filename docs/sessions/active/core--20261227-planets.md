# Claim: core/20261227-planets

| | |
|---|---|
| Lane | `core` (`game/space/`) + `art` (`world/planet/`, `art/planet/`) + `docs` |
| Branch | `core/20261227-planets` (แตกจาก `core/20261227-space-dice` ที่ยังไม่ merge แล้วรวม `Develop` ล่าสุด) |
| Task | ไม่มีเลข |
| ใคร | Tone + AI session (Claude) |
| เริ่ม | 2026-12-27 |
| สถานะ | in-progress |

## เป้าหมาย
ลงไปเดินบนดาวได้ทุกดวง (Ashara, Palewick, Old Brume): ดาวละ 1 แผนที่ขนาดใหญ่ 5 พื้นที่ที่หน้าตาต่างกัน แต่ละพื้นที่มีเคส (ภารกิจ) ให้ทำ

## ไฟล์ที่จะแตะ
- ใหม่: `game/space/planet_*.gd`, `world/planet/**`, `art/planet/**`, `scripts/tools/gen_planet_art.gd`, `tests/planet_tests.gd`, `tools/planet_shot.gd`
- แก้: `game/space/space_visit.gd` (เมนูของดาว), `game/space/ship_state.gd` (เซฟเคส), `world/walk_room.gd` (ความเร็วเดิน), `combat/scene/battle_stage.gd` (ฉากหลังตอนสู้บนดาว), เอกสาร
- ไม่แตะ: ภาพยาน (`gen_ship_art.gd`, `gen_space_ships.gd`, `gen_board_tiles.gd`) — อีก session กำลังทำ
