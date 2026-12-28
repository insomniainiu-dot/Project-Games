# Claim: core/20261227-planets

| | |
|---|---|
| Lane | `core` (`game/space/`) + `art` (`world/planet/`, `art/planet/`) + `docs` |
| Branch | `core/20261227-planets` (แตกจาก `core/20261227-space-dice` ที่ยังไม่ merge แล้วรวม `Develop` ล่าสุด) |
| Task | ไม่มีเลข |
| ใคร | Tone + AI session (Claude) |
| เริ่ม | 2026-12-27 |
| สถานะ | review (รอ Tone ลองเล่น) |

## เป้าหมาย
ลงไปเดินบนดาวได้ทุกดวง (Ashara, Palewick, Old Brume): ดาวละ 1 แผนที่ขนาดใหญ่ 5 พื้นที่ที่หน้าตาต่างกัน แต่ละพื้นที่มีเคส (ภารกิจ) ให้ทำ

## ไฟล์ที่จะแตะ
- ใหม่: `game/space/planet_*.gd`, `world/planet/**`, `art/planet/**`, `scripts/tools/gen_planet_art.gd`, `tests/planet_tests.gd`, `tools/planet_shot.gd`
- แก้: `game/space/space_visit.gd` (เมนูของดาว), `game/space/ship_state.gd` (เซฟเคส), `game/space/lane_trip.gd` (แยกส่วนเต๋าที่ใช้ร่วม), `combat/scene/battle_stage.gd` (ฉากหลังตอนสู้บนดาว), เอกสาร
- ไม่แตะ: ภาพยาน (`gen_ship_art.gd`, `gen_space_ships.gd`, `gen_board_tiles.gd`) — อีก session กำลังทำ

## ทำแล้ว
- 3 ดาว × 5 พื้นที่ × 15 เคส เดินได้จริง ศัตรู ลัง พักที่ยาน แผนที่ย่อ ฉากต่อสู้ของแต่ละพื้นที่ บันทึกลงเซฟ (เซฟเก่าใช้ได้)
- test: `planet_tests`, `planet_play_tests` (เล่นครบทุกเคสอัตโนมัติ) · sim: `tools/planet_simulate.gd` · ภาพ: `tools/planet_shot.gd`

- 2026-12-28 เปลี่ยนจากเดินอิสระเป็นทอยเต๋าตามที่ Tone สั่ง (D-16): `planet_track.gd`, `planet_trip.gd`, `planet_events.gd`, `world/planet/track_view.gd`

## กระทบ lane อื่น
- `art`: `MonsterSprite3D` ใช้ค่า `tint` ของมอนสเตอร์แล้ว (เดิมไม่ใช้) · `DesertKit._build_post_fx(vignette)` มีค่าตั้งต้นเท่าเดิม
- `core`: `game_data.gd` เพิ่มมอนสเตอร์ 6 ตัว (ย้อมสีจากสไปรต์เดิม)

## เหลือ
- branch นี้อยู่บน `core/20261227-space-dice` ที่ยังไม่เข้า `Develop` ต้องเข้าพร้อมกันหรือหลังกัน
