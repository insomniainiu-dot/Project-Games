# Claim: core/20261227-space-dice

| | |
|---|---|
| Lane | `core` + `art` + `docs` |
| Branch | `core/20261227-space-dice` |
| Task | ไม่มีเลข |
| ใคร | Tone + AI session (Claude) |
| เริ่ม | 2026-12-27 |
| สถานะ | ready-for-review · Tone ให้เก็บทั้งสองโหมด (2026-12-27) |

## เป้าหมาย
แผนที่อวกาศแบบทอยลูกเต๋าแล้วเดินตามช่อง ให้เลือกเล่นคู่กับแบบขับเอง (Tone ให้เก็บทั้งสองแบบ)

## ไฟล์ที่จะแตะ
- ใหม่: `game/space/space_lanes.gd`, `game/space/lane_trip.gd`, `game/space/lane_events.gd`, `world/space/lane_view.gd`, `art/space/buoy.png`
- แก้: `game/space/space_visit.gd`, `game/space/ship_state.gd`, `world/space/star_map.gd`, `scripts/tools/gen_space_ships.gd`, `tests/space_tests.gd`, เอกสาร

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- `ShipState.travel` ("fly" / "dice" / "" = ยังไม่เคยเลือก) เก็บในเซฟแบบไม่บังคับ · VERSION ยังเป็น 4
- `SpaceVisit`: `state`, `dialogs`, `tip`, `fight()`, `hold()`, `release()`, `save()`, `gain()`, `at()`, `fade()` เปิดให้ `lane_trip` / `lane_events` ใช้
