# Claim: art/20261227-character-skills

| | |
|---|---|
| Lane | `art` |
| Branch | `art/20261227-character-skills` |
| Task | ไม่มีเลข |
| ใคร | Tone + AI session (Claude) |
| เริ่ม | 2026-12-27 |
| สถานะ | ready-for-review |

## เป้าหมาย
เพิ่มสกิลของ Claude สำหรับทำตัวละคร มอนสเตอร์ และอาวุธ ให้ทีมใช้วิธีเดียวกัน

## ไฟล์ที่จะแตะ
- ใหม่: `.claude/skills/pixel-character-v5/`, `.claude/skills/monster-sprites/`, `.claude/skills/character-weapons/`
- ลบ claim file ของงานที่ merge แล้ว: `art--20261227-dune-hd2d.md`

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- ไม่มี

## Requests (ขอให้ lane อื่นทำ)
- [ ] `docs`: เพิ่มโฟลเดอร์สกิลใหม่ 3 ตัวให้ lane `art` ในตาราง lane ของ `docs/WORKFLOW.md`
- [ ] คน: D-12 ใน `docs/DECISIONS.md` และบรรทัดงานภาพใน `CLAUDE.md` ยังเขียนว่าใช้ `BoardView3D` ด่านเดียว รอเจ้าของยืนยัน (ยกมาจาก claim เดิม)

## บันทึกความคืบหน้า
- 2026-12-27: เขียนสกิลและตรวจกับโค้ดในโปรเจกต์แล้ว

## เหลือ / ส่งต่อ
- ไฟล์ `source/` และ `.pxo` ที่สกิลอ้างถึงยังไม่อยู่ใน git ต้องคุยเรื่อง Git LFS
- `MapBattle` (แผนที่ 1/2) ยังยืมฉากสวนในยาน ยังไม่มีฉากป่า
