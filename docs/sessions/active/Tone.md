# Claim: Tone (รวมฉากยานเข้า Develop + เปลี่ยนธีมเอกสารกลับเป็น Sci-Fi)

| | |
|---|---|
| Lane | `core` + `board` + `events` + `art` + `docs` |
| Branch | งานจาก `Tone` merge เข้า `Develop` โดยตรง (เจ้าของงานสั่ง ไม่ผ่าน PR) |
| Task | ไม่มีเลข |
| ใคร | Tone + AI session (Claude) |
| เริ่ม | 2026-12-27 |
| สถานะ | ready-for-review |

## เป้าหมาย
รวมงานฉากยาน (กระดาน 90 ช่อง + Mothership ที่เดินได้) เข้ากับโครงใหม่ของ `Develop` โดยยึดงานฉากยานเป็นหลัก และแก้เอกสารให้ตรงธีม (DECISIONS D-11, D-12)

## ไฟล์ที่แตะ
- ใหม่: `art/`, `scenes/`, `scripts/`, `shaders/`, `game/derelict_visit.gd`, `docs/SHIP_INTERIOR.md`
- แก้: `board/board.gd`, `game_data.gd`, `game/save_game.gd`, `game/tile_events.gd`, `main.gd`, `project.godot`, `ui/main_ui.gd`, `world/**`, `view2d/view2d_board.gd`, `tools/view_smoke.gd`, `tools/art_lab.gd`
- เอกสาร: `CLAUDE.md`, `docs/*.md`, `combat/README.md`, `.claude/skills/hd2d-cutout-character/SKILL.md`

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- `Board.layout()` เป็น 90 ช่อง · `CASTLE_TILE` = (9,-2) · เมือง = (-1,5), (18,5)
- `Board` ยังเป็น logic ล้วนตามที่ `Develop` แยกไว้ — ภาพช่องในยานย้ายไปอยู่ใน `BoardView3D`
- `main.gd`: ค่าปกติของ `look` เป็น `DIORAMA_3D` · แผนที่ 1/2 ไม่เปลี่ยน
- ใหม่: `TileEvents.visit_mothership()`, `DerelictVisit.run()`, `MainUI.controls_enabled()`, `Scenery.load_materials()`
- `SaveGame.VERSION` = 3 (โหลด v1–v2 ได้)

## Requests (ขอให้ lane อื่นทำ)
- [ ] คน: ตัดสินธีมของแผนที่ 1/2 (DECISIONS O-06)
- [ ] `core`, `events`, `econ`, `ui`: เปลี่ยนชื่อที่แสดงในเกมที่ยังเป็นแฟนตาซี ตามตารางใน `docs/GLOSSARY.md`
- [ ] `art`: วาดภาพ 2D ของกระดานหลัก (`view2d/view2d_board.gd`) ใหม่เป็นธีมยาน

## บันทึกความคืบหน้า
- 2026-12-27: รวมเสร็จ · test 4 ชุดผ่าน 1,631 ข้อ · เปิดเกมจริงถ่ายรูปกระดานหลัก (ยานและ 2D-HD) และแผนที่ 1/2 แล้ว
