# Claim: core/20261229-verify-profile

| | |
|---|---|
| Lane | `core` (ไฟล์นี้ไม่อยู่ในตาราง lane จึงถือเป็นของ `core` ตาม WORKFLOW ข้อ 2) |
| Branch | `core/20261229-verify-profile` |
| Task | ไม่มีเลข |
| ใคร | Lanna + AI session (Claude) |
| เริ่ม | 2026-12-29 |
| สถานะ | in-progress |

## เป้าหมาย
`make.ps1 -Do verify` ของสกิล `pixel-character-hd` เปิด Pixelorama 9 ตัวพร้อมกันด้วยโฟลเดอร์ตั้งค่าเดียวกัน ทำให้แย่งเขียนปุ่มลัด ค่าตั้ง และงานสำรองของคนที่รัน แก้ให้แต่ละตัวใช้โฟลเดอร์ชั่วคราวของตัวเอง

## ไฟล์ที่จะแตะ
- `.claude/skills/pixel-character-hd/scripts/make.ps1` (เฉพาะคำสั่ง `verify`)

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- ไม่มี วิธีเรียกและผลลัพธ์เหมือนเดิม

## Requests (ขอให้ lane อื่นทำ)
- ไม่มี
