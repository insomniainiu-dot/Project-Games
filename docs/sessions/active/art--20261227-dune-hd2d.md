# Claim: art/20261227-dune-hd2d

| | |
|---|---|
| Lane | `art` (แตะ `board`, `events`, `combat`, `core`, `ui`, `maps`) |
| Branch | `art/20261227-dune-hd2d` |
| Task | ไม่มีเลข |
| ใคร | Tone + AI session (Claude) |
| เริ่ม | 2026-12-27 |
| สถานะ | ready-for-review |

## เป้าหมาย
รื้อภาพทั้งเกมเป็นโทนทะเลทรายสีหม่น พิกเซล 2.5D: 2 ด่าน (ทะเลทราย / ในยาน), ฉากต่อสู้, โถงยานแม่ที่เดินได้พร้อมฉากบินออก, ตัวละคร 5 อาชีพ และ UI แบบไอคอน

## ไฟล์ที่จะแตะ
- `world/**`, `characters/**`, `monsters/**`, `art/**`, `scripts/tools/**`
- cross-lane: `board/`, `game/`, `game_data.gd`, `main.gd` (ระบบ 2 ด่าน) · `combat/` (ฉากต่อสู้) · `ui/` (ปุ่มไอคอน) · `maps/map_battle.gd` (ใช้หน้าต่อสู้ใหม่)

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- `Board.build(stage)`, `Board.layout(stage)`, `Board.start_tile(stage)` · ไม่ใส่ = `desert` · ผังของ `desert` เท่าเดิม 90 ช่อง
- `StageView` = ภาพกระดานหลัก (แทน `BoardView3D`) ฟังก์ชันชุดเดียวกับ `View2DBoard`
- ย้ายด่าน: `TileEvents.set_board(board, piece)`, `BoardWalker.set_board(board)`, `TurnManager.set_piece(piece)`
- `Witch.set_job()`, `Witch.set_tint()` · `Witch.sprite` เป็น `ClassSprite3D` (ไม่มี `modulate`)
- `CCBattleUI.start(config)` ไม่รับ `portraits` แล้ว · ตั้งฉากด้วย `ui.place` ก่อนเรียก · `CCBridge.portraits()` ถูกเอาออก
- มอนสเตอร์ใน `GameData.MONSTERS` ใส่ `feet` ได้ (ไม่ใส่ = 0)

## Requests (ขอให้ lane อื่นทำ)
- [ ] คน: D-12 ใน `docs/DECISIONS.md` และบรรทัดงานภาพใน `CLAUDE.md` ยังเขียนว่าใช้ `BoardView3D` ด่านเดียว — ยังไม่ได้แก้ รอเจ้าของยืนยัน
- [ ] `art`: ฉากต่อสู้ของแผนที่ 1/2 ยังยืมสวนในยาน (`MapBattle.PLACE`) ยังไม่มีฉากป่า

## บันทึกความคืบหน้า
- 2026-12-27: รวมกับ `Develop` (7e87559) แล้ว · test 5 ชุดผ่าน 1,738 ข้อ · เล่นอัตโนมัติทั้ง 2 ด่าน โถงยาน ฉากบินออก และแผนที่ 1/2

## เหลือ / ส่งต่อ
- ไฟล์ต้นฉบับ `.pxo` และภาพร่างรุ่นเก่ายังไม่อยู่ใน git (ขนาดใหญ่ ต้องคุยเรื่อง Git LFS ตาม WORKFLOW ข้อ 7)
