# Claim: art/20261229-argent-battle-anim

| | |
|---|---|
| Lane | `art` |
| Branch | `art/20261229-argent-battle-anim` |
| Task | ไม่มีเลข |
| ใคร | Lanna + AI session (Claude) |
| เริ่ม | 2026-12-29 |
| สถานะ | ท่าผ่านครบแล้ว รอ commit และเปิด PR |

## เป้าหมาย
แก้ท่าของ Argent ในฉากต่อสู้ 5 ท่า: attack, run, death, cast, skill และท่าเดิน 8 ทิศนอกฉากต่อสู้

## ไฟล์ที่จะแตะ
- `characters/argent/hd76/battle.cs`, `argent_battle_sheet.png`, `argent_battle.pxo`
- `characters/battle/argent.png`
- ท่าเดิน: `characters/argent/hd76/anim.cs`, `side.cs`, `turn.cs`, `build.ps1`, `argent_8dir_sheet.png`, `8dir/*.pxo`, `characters/walk/argent.png`, `characters/classes/argent_sheet.png`
- สกิล: `.claude/skills/pixel-character-hd/SKILL.md`, `scripts/cutout.cs` (คำสั่งใหม่ `track` = เดินหุบขา ตัวละครหญิงใช้ทุกตัว ถ้าไม่ใส่ได้ภาพเหมือนเดิมทุกพิกเซล)

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- ไม่มี จำนวนเฟรม ลำดับ และจังหวะโดน (attack 8, skill 7, cast 8) เท่าเดิม

## บันทึกความคืบหน้า
- 2026-12-29: แก้คีย์เฟรมทั้ง 5 ท่า ท่าอื่นและชีตเดิน 8 ทิศเหมือนเดิมทุกพิกเซล
- 2026-12-29: ท่า attack ทำใหม่อีกรอบ (ชูดาบตั้งข้างหน้าตอนเงื้อ เก็บเท้าทีละข้าง) Lanna เลือกแบบนี้แล้ว
- 2026-12-29: ท่าเดิน 8 ทิศทำใหม่ (เพิ่มข้อเท้า/สะโพก หุบขาให้แคบลง) Lanna เลือกแล้ว เปลี่ยนเฉพาะเฟรมเดิน และเฟรมเดินของหมากกระดาน ลองเดินครบ 8 ทิศในโถงยานแม่แล้ว
- 2026-12-29: ท่า death, cast, skill ปรับอีกรอบ (ล้มหนักขึ้น ร่ายแยกจังหวะรวมพลังกับปล่อย ตัวตามดาบในสกิล) Lanna เลือกแล้ว ท่าอื่นเหมือนเดิมทุกพิกเซล ดูในฉากต่อสู้จริงแล้ว
- เทสต์: cc 780 ผ่าน, stage 119 ผ่าน, `ui_smoke` ผ่าน (Godot 4.8 ยังไม่ได้ลองบน 4.7)

## เหลือ / ส่งต่อ
- Lanna เลือกครบทุกท่าแล้ว เหลือ commit และเปิด PR เข้า `Develop`
