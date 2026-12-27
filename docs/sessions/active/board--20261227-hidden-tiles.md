# Claim: board/20261227-hidden-tiles

| | |
|---|---|
| Lane | `board` + `events` + `core` + `combat` + `art` + `docs` |
| Branch | `board/20261227-hidden-tiles` |
| Task | ไม่มีเลข |
| ใคร | Tone + AI session (Claude) |
| เริ่ม | 2026-12-27 |
| สถานะ | ready-for-review |

## เป้าหมาย
ซ่อนผลของช่องเดิน ให้เห็นล่วงหน้าแค่ร้านกับบอส สุ่มตำแหน่งร้านและบอสทุกเกมใหม่ และลบโค้ดเก่าที่ไม่ได้ใช้ (Tone สั่ง)

## ไฟล์ที่จะแตะ
- ใหม่: `board/board_places.gd`
- แก้: `board/board.gd`, `game/tile_events.gd`, `game/game_state.gd`, `game/save_game.gd`, `game_data.gd`, `main.gd`, `combat/scene/battle_stage.gd`, `world/**`, `view2d/view2d_piece.gd`, `art/*/tiles*.png`, `tests/`, `tools/view_smoke.gd`, เอกสาร
- ลบ: `dice_duel/`, `battle.gd`, `view2d/view2d_board.gd`, `world/board_view_3d.gd`, ภาพแม่มด/ปราสาทชุดเก่า, เดโม scout

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- `Board.build(stage, board_seed := 0)` · ใหม่ `Board.towns` (ช่อง -> รหัสเมือง), `Board.town_cell(id)`
- `Board.type_of()` คืน `"mystery"` สำหรับช่องที่ซ่อน · ผลจริงสุ่มใน `TileEvents.land()`
- `PlayerStats.towns` ยังเก็บรหัสเมือง (key ใน `GameData.TOWNS`) ซึ่งอาจไม่ใช่ช่องที่เมืองอยู่แล้ว
- signal ใหม่: `TileEvents.tile_revealed(cell, type)`, `tile_hidden(cell)`
- `GameState.board_seed` เก็บในเซฟ · เซฟที่ไม่มีค่านี้ใช้ตำแหน่งตั้งต้น
- `main.gd` ไม่มี `look` แล้ว กระดานหลักมีภาพแบบเดียว (`StageView`)

## Requests (ขอให้ lane อื่นทำ)
- [ ] `docs`: เพิ่มโฟลเดอร์สกิล `pixel-character-v5`, `monster-sprites`, `character-weapons` ให้ lane `art` ในตาราง lane ของ `docs/WORKFLOW.md`
- [ ] คน: D-12 ใน `docs/DECISIONS.md` ยังเขียนว่าใช้ `BoardView3D` ด่านเดียว รอเจ้าของยืนยัน

## บันทึกความคืบหน้า
- 2026-12-27: เสร็จ เทสต์ผ่าน 1,585 ข้อ และเล่นอัตโนมัติทั้ง 2 ด่าน

## เหลือ / ส่งต่อ
- แผนที่ 1/2 ยังเก็บไว้ รอ O-06
- ไฟล์ `source/` และ `.pxo` ของงานภาพยังไม่อยู่ใน git ต้องคุยเรื่อง Git LFS (O-05)
