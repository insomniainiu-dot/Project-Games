# Claim: art/20261229-onyx-sniper

| | |
|---|---|
| Lane | `art` (เฉพาะ `characters/`) |
| Branch | `art/20261229-onyx-sniper` |
| Task | ไม่มีเลข |
| ใคร | Lanna + AI session (Claude) |
| เริ่ม | 2026-12-29 |
| สถานะ | ready-for-review |

## เป้าหมาย
เปลี่ยนภาพ Onyx จากชุดหมวกกับปืนพก เป็นชุดฮู้ด แว่นมองกลางคืน และปืนสไนเปอร์ ทั้งท่าเดิน 8 ทิศ ท่าต่อสู้ และหมากกระดาน

## ไฟล์ที่จะแตะ
- `characters/walk/onyx.png` `characters/battle/onyx.png` `characters/classes/onyx_sheet.png`
- ใหม่: `characters/onyx/sniper_hd76/` ภาพออกแบบและโค้ดที่ใช้สร้างท่า
- cross-lane: ไม่มี

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- ไม่มี ไม่ได้แก้โค้ดเกม ขนาดชีตเท่าเดิม

## Requests (ขอให้ lane อื่นทำ)
- [ ] `combat`: ท่า `skill` ของ Onyx คุกเข่ายิง ลำแสงจึงออกสูงกว่าปลายปืนราว 11 พิกเซล อยากให้ `muzzle()` ใน `combat/scene/battle_actor.gd` ตั้งจุดปล่อยตามท่าได้

## ต้องรู้
- `characters/onyx/hd76/` คือต้นฉบับชุดเก่า (หมวกกับปืนพก) เก็บไว้ ไม่ได้แก้ ห้ามส่งออกทับชีตชุดใหม่
- `art/20261228-stage-look` ของ Tone ยังมีใบจองใน lane `art` แต่ไม่ได้จองไฟล์ใน `characters/`

## เหลือ / ส่งต่อ
- ยังไม่มีไฟล์ `.pxo` ของชุดใหม่
- ลบใบจองนี้หลัง merge
