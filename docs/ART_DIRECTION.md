# ART DIRECTION — งานภาพ 2D และเส้นทางสู่ 2D-HD

## 1. แผน 2 เฟส

| เฟส | ลุค | เทคนิค | สถานะ |
|---|---|---|---|
| **เฟส 1: 2D** (ตอนนี้ → เกมเล่นได้ครบ) | pixel art มุมบนเฉียง (top-down 3/4) | ฉาก `Node2D` ล้วน, `TileMapLayer`, `AnimatedSprite2D`, กล้อง 2D | เริ่มทำ (`view2d/`) |
| **เฟส 2: 2D-HD** (หลังเกมเพลย์นิ่ง) | สไปรต์ pixel ในฉาก 3D + แสงจริง, DoF tilt-shift, bloom, fog | สไปรต์เดิมเป็น billboard ใน 3D, กระดานเป็น mesh | มีแล็บอยู่แล้ว (`world/`, `tools/art_lab`, `tools/dock_lab`, skill `hd2d-cutout-character`) |

**หลักการ**: ทำ asset ครั้งเดียวใช้ได้ทั้ง 2 เฟส → เฟส 2 เปลี่ยนแค่ view layer ไม่ต้องวาดใหม่ (ข้อ 5)

> ฉากหลักตอนนี้ (`main.gd`) เป็น 3D แบบ HD-2D prototype — เก็บไว้เป็นงานวิจัยเฟส 2 · เฟส 1 ให้ทำ view 2D ใหม่ใน `view2d/` แล้วให้ `core` สลับ main scene เมื่อพร้อม (DECISIONS D-03)

## 2. สเปกเทคนิคเฟส 2D

| รายการ | ค่า |
|---|---|
| ความละเอียดตรรกะ (base) | **640×360** · scale แบบจำนวนเต็ม ×3 = 1080p, ×4 = 1440p, ×6 = 4K |
| Project settings (งาน `core`) | `stretch/mode = viewport`, `stretch/scale_mode = integer`, texture filter = Nearest |
| ช่องกระดาน | **48×48 px** (หน้าบน 48×40 + ขอบหน้า 8 px ให้ดูมีความหนา) |
| ตัวละคร | canvas **48×64** ต่อเฟรม, ตัวจริงสูงราว 52–60 px, **pivot ที่เท้ากลาง** (24, 62) · ต้นแบบ: `characters/scout_pixel/` (41×60) |
| ทิศ | 4 ทิศ: down / left / right / up (right อาจ flip จาก left ได้ถ้าไม่มีของถือข้างเดียว) |
| แอนิเมชันขั้นต่ำต่อตัวละคร | `idle_<dir>` (4–6 เฟรม), `walk_<dir>` (6–8 เฟรม), `hit`, `ko`, `cheer` · ระบบต่อสู้ใช้มุมข้าง: `battle_idle`, `attack`, `strike`, `guard`, `tech` |
| มอนสเตอร์ | ขนาด S 32×32 / M 48×48 / L 64×64 / บอส 96×96 หรือ 128×128 |
| ไอคอนไอเทม/สกิล | 16×16 (ในเมนู) และ 32×32 (หน้าต่างรายละเอียด) |
| ฟอนต์ | pixel font ที่ใช้เชิงพาณิชย์ได้ (ตรวจไลเซนส์) ขนาดฐาน 8 / 16 px · ต้องรองรับภาษาไทยในอนาคต |
| FPS แอนิเมชัน | 8–12 fps สำหรับสไปรต์ |

## 3. ทิศทางภาพ (Look)

- **ธีม**: Sci-Fi อวกาศชายแดน — สถานีอวกาศ, อาณานิคมบนดาวเคราะห์, ยานแม่, ซากยาน, เนบิวลา · อารมณ์ "ผจญภัยสนุก ๆ" ไม่หม่น ไม่ดาร์กเกิน (เกมปาร์ตี้)
- **รูปทรง**: ตัวละครสัดส่วน chibi-ish (หัว ~1/3 ของตัว) อ่านง่ายในขนาดเล็ก, silhouette ของแต่ละอาชีพต้องแยกออกจากกันได้ตอนเป็นเงาดำ
- **สีผู้เล่น** (ใช้กับขอบ/ธง/ป้าย/สีเกราะ): P1 ฟ้า `#3FA9F5` · P2 แดง `#F5524A` · P3 เขียว `#4CD97B` · P4 เหลือง `#F5C542`
- **สีฝ่าย**: Concord ฟ้าขาว `#9AD8FF` · Syndicate แดงม่วง `#C2386B` · Freeport ทอง `#E0A83A`
- **พาเลตหลัก**: จำกัด ~32 สี (ทำไฟล์ `assets/palette/main.png` + `.gpl` ใน lane `art`) โทนพื้นหลังเย็น (น้ำเงิน/ม่วงเข้ม) ของสำคัญ (ช่อง, ตัวละคร, ไอเทม) สีอุ่น/อิ่ม
- **สีช่อง** ต้องแยกออกได้แม้ตาบอดสี → ใช้ **สี + ไอคอน** คู่กันเสมอ ห้ามสื่อด้วยสีอย่างเดียว
- **แสงในสไปรต์**: แสงนุ่มจากซ้ายบน, ไม่วาดเงาตกพื้นติดตัวสไปรต์ (ใช้ blob shadow แยก) — เพราะเฟส 2D-HD ใช้แสงจริงของ engine
- **ส่วนที่เรืองแสง** (จอ, ไฟ, ใบมีดพลังงาน, ดวงตาหุ่นยนต์): วาดลงสไปรต์ปกติ + ทำ **mask แยก** `<name>_emit.png` (ขาว = เรือง) ไว้ใช้กับ glow ในเฟส 2

### ของเก่าธีมแฟนตาซีที่ต้องเปลี่ยน (lane `art` + `core`/`events` สำหรับชื่อ)
`witch.gd` / `witch_sheet*.png` (หมากผู้เล่น), `castle_sheet.png`, เท็กซ์เจอร์ `grass / wood / roof` ใน `textures/`, ของตกแต่งใน `world/scenery.gd` (บ้าน ตะเกียง ต้นไม้ บ่อน้ำ), ชื่อมอนสเตอร์ `Skeleton / Goblin / Goblin Chief / Bone Lord`, ชื่อเมือง `Willowmere / Ashford` → ดูชื่อใหม่ใน GLOSSARY

## 4. ไฟล์และการตั้งชื่อ

```
assets/
  palette/                 main.png, main.gpl
  characters/<class_id>/   <class_id>_sheet.png (+ .png.import), <class_id>_emit.png, <class_id>.tres (SpriteFrames)
  monsters/<monster_id>/   ...
  tiles/                   tile_<type>.png  (battle, gold, item, trap, event, town, shop, smithy, castle, medbay, warp, pod, relay, empty)
  props/                   prop_<name>.png
  ui/                      ui_<widget>_<state>.png, icons/icon_<item_id>.png
  fx/                      fx_<name>_sheet.png
  fonts/                   (พร้อมไฟล์ไลเซนส์)
  source/                  ไฟล์ต้นฉบับ .aseprite/.pxo/.psd (คุยเรื่อง Git LFS ก่อน)
```
- ชื่อไฟล์ **อังกฤษ snake_case** ตรงกับคีย์ในข้อมูล (`class_id`, `monster_id`, `item_id`) เพื่อโหลดอัตโนมัติได้
- เก็บภาพขนาด 1× เท่านั้น ไม่ export ขยาย · import filter = Nearest, mipmaps ปิด
- โฟลเดอร์ `characters/`, `monsters/`, `textures/` เดิมยังใช้ได้ — ของใหม่ให้ลง `assets/` แล้วค่อยย้ายของเดิมตามมา

## 5. การออกแบบเพื่อยกระดับเป็น 2D-HD ภายหลัง

| สิ่งที่ทำในเฟส 1 | ทำไม / ใช้ในเฟส 2 อย่างไร |
|---|---|
| view อยู่ใน `view2d/` เท่านั้น, logic ไม่รู้จักภาพ | เฟส 2 เขียน `view3d/` (หรือใช้ `world/`) ใหม่ที่ implement interface เดียวกัน (ARCHITECTURE 4.3) |
| หมากบนกระดานผ่าน interface `move_to / play / set_facing` | `Witch` (3D billboard) และ `CutoutCharacter` มีรูปแบบนี้อยู่แล้ว |
| pivot ที่เท้า, ขนาดสม่ำเสมอ | billboard วางบนพื้น 3D ได้ตรงทันที (`PIXEL` scale คงที่) |
| ไม่มีเงา/แสงอบติดสไปรต์ + มี `_emit` mask | แสง/เงา/glow มาจาก engine ในเฟส 2 |
| ช่องกระดานเป็นเลเยอร์แยก: พื้น / ช่อง / ของตกแต่ง / ตัวละคร / FX | เฟส 2 แปลงพื้นเป็น mesh, ของตกแต่งเป็น billboard หรือ mesh ทีละเลเยอร์ |
| UI อยู่ใน `CanvasLayer` แยกจากฉาก | ใช้ซ้ำได้ทั้งหมด |
| ตัวละครในฉากต่อสู้ใช้ `CutoutRig` (เป็น `Node2D` อยู่แล้ว) ได้ทันทีในเฟส 1 | เฟส 2 ใส่ rig เดิมลง SubViewport → billboard (`CutoutCharacter`) |

## 6. เกณฑ์ตรวจงานภาพ (Definition of Done)
- ถ่าย screenshot จากเกมจริง (ไม่ใช่แค่ไฟล์ภาพ) ที่ 640×360 และ ×3 แล้วเปิดดู
- อ่านออกว่าเป็นใคร/ช่องอะไรในขนาดจริง · silhouette ไม่ซ้ำกัน · ไม่มีขอบเบลอ (filter ผิด)
- ไม่มีเนื้อหาของเกมอื่น (ภาพ, ลาย, โลโก้, ดีไซน์ตัวละคร) — ใช้ภาพอ้างอิงเพื่อศึกษา "เทคนิค" เท่านั้น
- ไม่มีของแฟนตาซีหลุดเข้ามาในธีม (ยกเว้นตั้งใจ)
