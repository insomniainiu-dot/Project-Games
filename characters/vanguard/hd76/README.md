# Vanguard ชุด 76 พิกเซล: วิธีสร้างและแก้ท่า

Vanguard มีสคริปต์ท่าของตัวเอง เพราะถือโล่และหัวใหญ่กว่าสัดส่วนที่ `make.ps1` รองรับ จึง**ไม่ใช้** `make.ps1 -Do build`
กฎภาพและจังหวะที่ใช้ร่วมกับตัวละครอื่นอยู่ใน [สกิล pixel-character-hd](../../../.claude/skills/pixel-character-hd/SKILL.md)

## ไฟล์

| ไฟล์ | หน้าที่ |
|---|---|
| `chosen_c.png` | แบบ C ที่เลือก ใช้เทียบทุกครั้งที่แก้ ห้ามเปลี่ยนดีไซน์เอง |
| `design.png` | ภาพ 5 มุมที่อนุมัติ ทุกชิ้นส่วนตัดจากภาพนี้ |
| `vanguard.cs` | ชิ้นส่วน สี ท่ายืน และท่าเดิน 8 ทิศ |
| `battle.cs` | ท่าต่อสู้ 12 ท่าและเอฟเฟกต์ |
| `field.cs` | ท่าวิ่ง โจมตี เลือดน้อย และล้ม 8 ทิศ |
| `sheets.cs` `build.ps1` | รวมเป็นชีตของเกม |
| `preview_in_game_scene.png` | ภาพจากฉากสู้ในเกม |

## สร้างใหม่และใส่เข้าเกม

รันจากโฟลเดอร์ที่มี `project.godot` คำสั่งนี้**เขียนทับชีตของ Vanguard ทั้ง 3 ไฟล์ในเกม**

```powershell
powershell -ExecutionPolicy Bypass -File characters/vanguard/hd76/build.ps1
```

| ชีต | ขนาด |
|---|---|
| `characters/walk/vanguard.png` | 6912×2560 (576 เฟรม) |
| `characters/battle/vanguard.png` | 2304×1920 (134 เฟรม) |
| `characters/classes/vanguard_sheet.png` | 1204×344 (56 เฟรม) |

## กฎของตัวนี้
- โล่อยู่แขนซ้ายเสมอทุกทิศ และแถบส้มบนโล่ห้ามกลับด้าน
- เฟรมที่โดนเป้า: โจมตี 8, ท่าไม้ตาย 7, ร่าย 8 ต้องตรงกับ `combat/scene/battle_stage.gd`
- ยังไม่มีไฟล์ `.pxo` ถ้าแต่งชีตด้วยมือ การรัน `build.ps1` จะทับงานนั้น
