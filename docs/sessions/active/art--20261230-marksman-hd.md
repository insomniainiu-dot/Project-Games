# Claim: art/20261230-marksman-hd

| | |
|---|---|
| Lane | `art` (เฉพาะ `characters/`) |
| Branch | `art/20261230-marksman-hd` |
| Task | ไม่มีเลข |
| ใคร | Lanna + AI session (Claude) |
| เริ่ม | 2026-12-30 |
| สถานะ | ready-for-review |

## เป้าหมาย
เปลี่ยนภาพ Marksman เป็นชุดละเอียด 76 พิกเซล: มือปืนใส่ฮู้ด หน้ากากตาสีฟ้า ถือปืนลูกโม่ ทั้งท่าเดิน 8 ทิศ ท่าต่อสู้ และหมากกระดาน

## ไฟล์ที่จะแตะ
- `characters/walk/marksman.png` `characters/battle/marksman.png` `characters/classes/marksman_sheet.png`
- ใหม่: `characters/marksman/hd76/` ภาพออกแบบและโค้ดที่ใช้สร้างท่า
- cross-lane `combat`: เพิ่ม 1 บรรทัดใน `HERO_GUN` ที่ `combat/scene/battle_actor.gd` (จุดปล่อยกระสุนให้ตรงปลายปืน) แยก commit

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- ไม่มี ชีตใหญ่กว่าเดิม 2 เท่า เกมคิดความละเอียดเองจากขนาดชีต กติกาและดาเมจไม่เปลี่ยน

## Requests (ขอให้ lane อื่นทำ)
- [ ] `core`: อาวุธเริ่มต้นของ Marksman ยังชื่อ "Training Carbine" (ปืนยาว) แต่ภาพใหม่ถือปืนลูกโม่ ให้คนตัดสินใจว่าจะเปลี่ยนชื่อไหม

## ต้องรู้
- ไฟล์ท่าชุดเก่าของ Marksman ใน `art/pixellab_src/` ห้ามส่งออกทับชีตชุดใหม่
- `art/20261228-stage-look` ของ Tone ยังมีใบจองใน lane `art` แต่ไม่ได้จองไฟล์ใน `characters/`

## เหลือ / ส่งต่อ
- ยังไม่ได้เปิดดูใน Godot 4.7 (ทดสอบด้วย 4.8 ในสำเนา)
- ยังไม่มีไฟล์ `.pxo` ของชุดใหม่
- ลบใบจองนี้หลัง merge
