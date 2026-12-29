---
name: pixel-character-hd
description: สร้างตัวละครพิกเซลสูง 76 พิกเซลจากภาพออกแบบ (แบบ Onyx) ครบท่า 8 ทิศและท่าต่อสู้ ใช้เมื่อสั่งทำตัวละครใหม่ให้สวยหรือให้เหมือนภาพที่ ChatGPT เจน ทำ turnaround ให้ขยับ เขียน prompt ออกแบบตัวละคร หรือแก้ชุด/สี/ท่าของตัวละครชุด 76 พิกเซล รวมถึงท่าเดินของตัวละครหญิงที่ต้องหุบขา
---

# ตัวละครพิกเซล 76 พิกเซล จากภาพออกแบบ

หลักการ: **ให้ ChatGPT ออกแบบภาพนิ่ง แล้วตัดชิ้นจากภาพนั้นมาขยับ** ไม่วาดตัวใหม่ด้วยโค้ด และไม่ให้ ChatGPT ทำเฟรมเคลื่อนไหว (หน้าและชุดจะเปลี่ยนทุกเฟรม)

ตัวอย่างที่ผ่านแล้ว: Onyx (`examples/onyx/`) · Argent มีสคริปต์ท่าของตัวเอง ถ้าจะแก้ให้อ่าน [README ของ Argent](../../../characters/argent/hd76/README.md) · อยากได้ชุดเล็ก 38 พิกเซลที่เกมใช้อยู่ ให้ใช้ `pixel-character-v5`

รันคำสั่งทั้งหมดจากโฟลเดอร์โปรเจกต์ (โฟลเดอร์ที่มี `project.godot`) ใช้ Windows PowerShell อย่างเดียว ไม่ต้องลงอะไรเพิ่ม

## 1. ค่าที่ตกลงกันแล้ว

| เรื่อง | ค่า |
|---|---|
| ขนาดเฟรม | 192x160 พิกเซล พื้นรองเท้าอยู่แถว 127 (ใต้เท้าเว้น 32) |
| ความสูงตัว | 76 พิกเซล หัวรวมหมวกราว 40% |
| ขนาดในเกม | สูงเท่าตัวละครเดิม แต่ละเอียด 2 เท่า (ดูหัวข้อ 8) |
| เส้นขอบ | 1 พิกเซล สีเกือบดำ สคริปต์ลอกเส้นหนาของภาพออกแล้ววาดใหม่ |
| สี | ชั้นสีตายตัวราว 10 ชั้นต่อวัสดุ ไม่ไล่นุ่ม |
| ชุดสีดำ | ใช้เทาอมน้ำตาลกลาง ๆ ดำอมน้ำเงินจะกลายเป็นม่วงในฉาก |
| จุดเด่น | สีเรืองแสงสีเดียว ใช้ที่จุดเล็ก ๆ (เลนส์ อาวุธ) กับขอบชุดสีสว่าง |
| การเคลื่อนไหว | นุ่มและช้า หัว ชายเสื้อ และแขนตามหลังลำตัวเล็กน้อย |
| ท่าเดินของตัวละครหญิง | **หุบขาเสมอ** ใส่ `track 2` ใน `<ชื่อ>.txt` (ดูหัวข้อ 6) |

**สิ่งที่เคยโดนตีกลับ อย่าทำซ้ำ**
- ย่อเหลือ 38 พิกเซล → รายละเอียดหาย ไม่เหมือนภาพ
- วาดตัวใหม่ด้วยโค้ดโดยดูภาพเป็นแบบ → ไม่สวยเท่าภาพ ให้ตัดจากภาพตรง ๆ
- ย่อด้วยการเฉลี่ยสี → เบลอ สคริปต์ใช้ค่ากลาง (median) แทน
- ไฟเลนส์และปากหายหลังย่อ → กำหนดด้วย `dot` `bar` `mouth` · ปากยาวเกิน 2 พิกเซลดูเหมือนอ้าปาก
- ไฟบนอาวุธกะพริบระหว่างเดิน → กำหนดเส้นไฟด้วย `strip`
- ตัวละครหญิงเดินขาถ่าง (Argent) → ภาพออกแบบยืนแยกขา แล้วท่าเดินวางเท้าตามระยะยืน ให้แก้ที่ท่าเดินด้วย `track` ไม่ต้องแก้ภาพหรือโมเดล

## 2. ขอภาพจาก ChatGPT

ทำสองรอบ อย่ารวมในครั้งเดียว ส่วนใน `[ ]` เปลี่ยนตามตัวละคร

**รอบที่ 1 เลือกแบบ**

```text
Design a pixel art character for a sci-fi board RPG with a 2D-HD look.
Character: [woman, scout, calm, short dark hair].
Outfit: [black tactical coat with thin white trim, helmet with triple-lens goggles, dark visor].
Weapon: [compact energy pistol], held in her right hand.
Show 4 different designs side by side, full body, front view, standing, arms slightly away from the body.
Chibi-heroic proportions: the head including helmet is 40% of the total height, short legs, almost no neck, chunky boots.
Clean pixel clusters, flat cel shading with 4-5 tones per material, dark outline, light from the upper left.
Muted palette: black, warm gray, off-white, and one glowing accent color [cyan] used only in small spots.
Plain light gray background (#F2F2F2). No text, no shadows on the ground, no gradients, no blur.
Original design, not based on any existing character.
```

**รอบที่ 2 หมุนรอบตัว** (ในแชตเดิม หลังเลือกแบบแล้ว)

```text
Use design number [2] exactly: same face, outfit, colors and proportions.
Make one wide turnaround sheet with 6 separate items in a single row, left to right:
1) front view, 2) three-quarter front view turned to the viewer's right, 3) side view facing right,
4) three-quarter back view turned to the viewer's right, 5) back view, 6) the weapon alone, side view, pointing right.
All five figures have the same height, with feet on the same line and heads on the same line.
Neutral standing pose, legs slightly apart. Arms hang down and slightly away from the body so the background shows between arm and body.
The weapon is always in the character's own right hand, pointing down.
In the side view the near arm hangs straight down over the body.
Wide empty gaps between all items. Nothing overlaps.
Plain light gray background (#F2F2F2), no text, no labels, no ground shadow, no gradients, no blur. Wide image, as large as possible.
```

ตรวจภาพก่อนไปต่อ ถ้าข้อไหนไม่ผ่านให้ขอเจนใหม่ ถูกกว่ามาแก้ทีหลัง
- ครบ 5 มุม + อาวุธ และแต่ละชิ้นไม่แตะกัน
- ภาพที่ 2-4 หันขวา อาวุธอยู่มือขวาของตัวละครทุกมุม (มุมหน้าเห็นอยู่ซ้ายของภาพ มุมหลังเห็นอยู่ขวา)
- แขนห่างจากตัวพอให้ตัดได้ ชุดเหมือนกันทุกมุม
- สีชุดไม่ใกล้กับพื้นหลังเทาอ่อน

## 3. เตรียมภาพ

เก็บงานที่ `characters/<ชื่อ>/` และสร้างไฟล์ว่าง `.gdignore` ในนั้น Godot จะได้ไม่ import · `-Name` ใช้ตัวเล็กไม่เว้นวรรค

```powershell
powershell -ExecutionPolicy Bypass -File .claude/skills/pixel-character-hd/scripts/make.ps1 -Do prepare -Name nova -Dir characters/nova -Image "C:\path\turnaround.png"
```

รับ `.png` `.jpg` `.webp` (webp ต้องมีตัวถอดรหัสใน Windows) ได้ผลเป็น
- `design.png` ภาพที่ปรับขนาดแล้ว (หัวแถว 40 พื้นรองเท้าแถว 644)
- `nova.txt` ข้อมูลตัวละคร **เป็นแค่ค่าเดา** ยกแนวตัดของ Onyx มาวางบนภาพใหม่ ต้องแก้ทุกครั้ง
- `trace/trace_<มุม>.png` ภาพขยาย 3 เท่า มีเลขพิกัดและแนวตัดปัจจุบัน

ถ้าขึ้น `found N separate figures` แปลว่าชิ้นในภาพติดกันหรือพื้นหลังไม่เรียบ ให้ขอภาพใหม่

## 4. แก้แนวตัดใน `<ชื่อ>.txt`

ขั้นนี้ตัดสินว่าออกมาสวยไหม เปิดภาพ trace ทีละมุม แก้ตัวเลข แล้วรันซ้ำจนแนวตรง:

```powershell
powershell -ExecutionPolicy Bypass -File .claude/skills/pixel-character-hd/scripts/make.ps1 -Do trace -Name nova -Dir characters/nova
```

พิกัดเป็นพิกเซลของ `design.png` · มุมใช้ชื่อ `S SE E NE N` · R/L คือขวา/ซ้าย**ของตัวละคร**

| คำสั่ง | ความหมาย |
|---|---|
| `view <มุม> x= cx= neck= split= shR= shL= footR= footL= hand=` | ช่วง x ของภาพ · แกนกลางตัว · กลางคอ · เส้นแบ่งขาซ้ายขวา · ไหล่ · เท้า · ปลายมือ (ต้องมีใน S E N) |
| `poly <มุม> weapon_arm` | แขนที่ถืออาวุธ รวมอาวุธ |
| `poly <มุม> arm` | แขนอีกข้าง (มุม E ไม่ต้องมี) |
| `poly <มุม> legs` | ขา ลากตามชายเสื้อ ให้ชายเสื้ออยู่กับลำตัว |
| `poly E near_leg` / `poly E hold` | ขาข้างใกล้ / บริเวณอาวุธที่ต้องตัดออกเพื่อให้ได้แขนเปล่า |
| `fill E #สี <จุด> [box=x0,y0,x1,y1]` | ระบายลำตัวส่วนที่แขนเคยบัง ใช้สีเดียวกับชุดบริเวณนั้น |
| `dot` / `bar` / `mouth` / `strip` | จุดไฟ `x,y` / แถบไฟ `x0,x1,y` / ปาก `x0,x1,y` / เส้นไฟบนอาวุธในมือ `x0,y0,x1,y1` |
| `weapon box=x0,x1,y0,y1 grip= tip= light=x0,x1,y` | ภาพอาวุธเดี่ยว · จุดที่มือจับ · ปากกระบอก · แถบไฟ |

ลบบรรทัด `dot` `bar` `mouth` `strip` และ `light=` ที่ตัวละครไม่มีออก

**สี**
- `tones` คือชั้นสีของวัสดุหลักจากเข้มไปสว่าง · `cuts` คือความสว่างในภาพ (0-255) ที่เริ่มชั้นถัดไป ต้องน้อยกว่าจำนวนสี 1 ตัว
- วัสดุที่มีสีจริง (แดง เขียว ผมทอง) เพิ่ม `ramp` ไม่อย่างนั้นจะกลายเป็นเทาหรือสีผิว:

```text
ramp hue=340,20 chroma=30 tones=#1d1214,#2c1719,#3d1d1f,#512527,#672e2f,#7f3a39,#994c49,#b56a63,#cf9288,#e6bdb2
```

  `hue` เป็นองศา 0-360 ข้ามศูนย์ได้ · `chroma` คือความสดขั้นต่ำ · ระวังช่วงสีไปทับสีผิว (ราว 15-30)
- ไฟที่ไม่ใช่สีฟ้า: แก้ `color glow` `glow_dark` `glow_hot` และเพิ่ม `glow_hue <h0>,<h1>,<chroma>`

## 5. ดูภาพนิ่งและท่าเดินก่อน แล้วให้ผู้สั่งงานเลือก

```powershell
powershell -ExecutionPolicy Bypass -File .claude/skills/pixel-character-hd/scripts/make.ps1 -Do look -Name nova -Dir characters/nova
```

- เปิด `preview_8dir.png` (แถวละทิศ S SE E NE N NW W SW) และ `preview_battle.png` แล้วเทียบกับ `design.png`
- `look` ไม่สร้าง GIF ถ้าภาพนิ่งใช้ได้แล้วให้รัน `build` (หัวข้อ 7) แล้วส่ง GIF ของ idle/walk ให้ดู ได้คำว่าผ่านแล้วค่อยไล่แก้ท่าต่อสู้
- ถ้าไม่เหมือนภาพ ให้แก้แนวตัดหรือชั้นสีก่อน อย่าเพิ่งไปแก้ท่า

อาการที่เจอบ่อย
| เห็น | แก้ที่ |
|---|---|
| เศษแขนค้างข้างลำตัว หรือแขนแหว่ง | `weapon_arm` `arm` |
| ชายเสื้อขาดหรือก้าวไปกับขา | `legs` |
| มุมข้างมีรูที่ลำตัว | `fill E` |
| แขนหลุดจากไหล่ตอนยกอาวุธ | `shR` `shL` `hand` |
| อาวุธลอยจากมือ | `grip` |
| ชุดมืดเป็นก้อน | ลดเลขใน `cuts` |
| เดินขาถ่าง หรือขาซ้อนกันจนเหมือนขาเดียว | เพิ่มหรือลด `track` (หัวข้อ 6) |

## 6. ท่า

จำนวนเฟรมและลำดับเหมือนชุดเดิมทุกท่า (ตารางในหัวข้อ 3 ของ `pixel-character-v5`) ห้ามเปลี่ยน
จังหวะโดนนับจาก 0: `attack` `cast` เฟรม 8 · `skill` เฟรม 7

ท่ามาตรฐานออกแบบให้คนถือปืนสั้นมือเดียว ถ้าอาวุธเป็นแบบอื่น ใส่ `fx none` เพื่อปิดลำแสงของ attack/skill แล้วเขียนท่าใหม่ใน `<ชื่อ>.txt`:

```text
pose attack 0 ST; 2 hip=-1.5,2.2 lean=0 R=50,8,96,4,104; 8! hip=0,2 R=86,2,93,0,90; 13 ST
```

เลขหน้าคือเฟรม · `!` = เข้าท่านั้นแบบทันที · `ST` = ท่ายืนพร้อมสู้ · ค่าที่ไม่ใส่ใช้ค่าก่อนหน้า · แก้ได้: attack skill cast guard dodge hit item win death

| คีย์ | ความหมาย |
|---|---|
| `hip` `lean` `head` | สะโพก x,y (y บวก = ย่อลง) · เอนตัวเป็นองศา · หัวเอียง,เลื่อน |
| `R` | แขนขวา: ยกต้นแขน,กางออก,ยกปลายแขน,กางออก,มุมอาวุธ (0 = ชี้ลง, 90 = ชี้หน้า) |
| `L` | แขนซ้าย: สี่ค่าแรกเหมือน `R` |
| `mR` `mL` | 1 = แขนห้อยตามภาพเดิม · 0 = แขนที่จัดท่า |
| `fR` `fL` | เท้า x,ยกสูง,เอียง |
| `rot` | หมุนทั้งตัว (ล้ม) |

สูตรท่าโจมตี: เงื้อช้า → ออกแรงเร็ว 1-2 เฟรม → ค้างให้ตาอ่านทัน → กลับท่ายืน

### เฟรมที่เกมค้างหรือเริ่มเล่น

ฉากต่อสู้ไม่ได้เล่นท่าจาก 0 เสมอ (`combat/scene/battle_stage.gd`) ดู GIF อย่างเดียวจึงไม่พอ

| ท่า | เกมทำอะไร |
|---|---|
| attack cast skill | ค้างเฟรม 5 ตอนชี้ปุ่มและระหว่างเช็ค เฟรมนี้ต้องดูออกว่ากำลังเงื้อ |
| attack | เริ่มที่ 4 หลังวิ่งเข้าหา · เริ่มที่ 6 ตอนตีซ้ำหรือสวนกลับ |
| skill | ระยะประชิดเริ่มที่ 3 · ระยะไกลเริ่มที่ 5 · ปล่อยโดรนเริ่มที่ 4 |
| cast | เริ่มที่ 5 |
| run | วนระหว่างวิ่งเข้าหา · ค้างเฟรม 2 ตอนเตรียมหนี |
| guard dodge item | ค้างเฟรม 4 · 1 · 6 ตอนชี้ปุ่ม |

### ท่าดูแข็งหรือเบา แก้ตรงไหน

บทเรียนจากการแก้ท่าของ Argent

| เห็น | แก้ |
|---|---|
| เงื้อแล้วดูค้าง | ให้สะโพก ตัว และหัวขยับต่อทีละนิดตลอดช่วงเงื้อ |
| ฟันแล้วเท้าไม่ขยับ | ก้าวเท้าหน้าตอนฟัน แล้วเก็บเท้าทีละข้าง |
| อาวุธแรงแต่ตัวเบา | เอนหลังตอนเงื้อ ย่อลึกตอนโดน เหวี่ยงแขนอีกข้างไปข้างหลัง |
| ร่ายแล้วตอนรวมพลังเหมือนตอนปล่อย | ยืดตัวตอนรวมพลัง ย่อและก้าวตอนปล่อย |
| ล้มแล้วดูลอย | ผงะ → เข่าทรุด → หงายเร็ว → นอนนิ่ง ห้ามให้ตัวยกกลับขึ้นกลางทาง |
| มือบังหน้า | ลดมุมแขนที่ยก |

ก่อนให้เลือก ส่ง GIF ที่มีแบบเดิมกับแบบใหม่อยู่ข้างกันที่ความเร็วจริง และแก้ในสำเนาก่อน ค่อยใส่ไฟล์เกมเมื่อเลือกแล้ว

### ท่าเดินหุบขา (ตัวละครหญิงใช้ทุกตัว)

เพิ่มบรรทัดนี้ใน `<ชื่อ>.txt` ถ้าไม่ใส่ เท้าจะห่างเท่าตอนยืน:

```text
track 2
```

- ตัวเลขคือจำนวนพิกเซลเกมที่ดึงเท้าแต่ละข้างเข้ากลางตัว ใช้ได้ 0-3 มีผลเฉพาะท่าเดิน
- มุมเฉียง (SE NE NW SW) สคริปต์ดึงขาข้างไกลเข้าเพิ่มอีก 1 พิกเซลและทำให้เข้มลงหนึ่งขั้น จะได้แยกออกจากขาข้างใกล้ · มุมข้าง (E W) ไม่เปลี่ยน
- ค่านี้ขยับเท้าไปด้านข้างอย่างเดียว ความยาวก้าวและความเร็วเดินคงเดิม ห้ามแก้ความถ่างด้วยการลดความยาวก้าว เพราะเท้าจะไถลบนพื้น
- เริ่มที่ 2 แล้วดู GIF: มุมหน้าและหลังรองเท้าควรเกือบชิดกัน มุมเฉียงขาซ้อนกันตอนไขว้ได้ไม่เกินราว 4 จาก 12 เฟรม ถ้าซ้อนมากกว่านั้นลดเป็น 1
- ท่ายืนยังแยกขาตามภาพออกแบบ พอหยุดเดินเท้าจะขยับออก 2-3 พิกเซล ถือว่าปกติ
- ตัวละครที่มีโค้ดท่าเดินของตัวเอง (Argent) ไม่อ่าน `track` ให้แก้ `TRACK` ใน `characters/argent/hd76/turn.cs`
- ตัวละครอื่นไม่ต้องใส่ ยกเว้นผู้สั่งงานขอ

## 7. สร้างชุดเต็มและตรวจ

```powershell
powershell -ExecutionPolicy Bypass -File .claude/skills/pixel-character-hd/scripts/make.ps1 -Do build -Name nova -Dir characters/nova
```

```powershell
powershell -ExecutionPolicy Bypass -File .claude/skills/pixel-character-hd/scripts/make.ps1 -Do verify -Name nova -Dir characters/nova -Pixelorama "C:\path\Pixelorama.exe"
```

`build` ได้ `<ชื่อ>_8dir_sheet.png` (6912x2560), `<ชื่อ>_battle_sheet.png` (2304x1920), `<ชื่อ>_battle.pxo`, `8dir/<ชื่อ>_<ทิศ>.pxo` 8 ไฟล์ และ `gif/`
`verify` เปิด `.pxo` ด้วย Pixelorama แล้วเทียบกับชีต

- ต้องไม่มีบรรทัด `EDGE` (ภาพชนขอบเฟรม)
- บรรทัด `sole` = เท้าไม่แตะพื้น ปกติมีแค่ตอนลอยตัวใน dodge 2-4 และ win 3-5
- `verify` ทุกบรรทัดต้อง `diff=0`
- ดูครบ 8 ทิศว่าอาวุธอยู่มือขวาตลอด รวมถึงทิศที่กลับด้าน (NW W SW)
- ถ้าแก้ `.pxo` ด้วยมือแล้ว อย่ารัน `build` ทับ งานที่แก้จะหาย และชีต `.png` ต้อง export ทับเอง

## 8. ใส่เข้าเกม

ส่งภาพให้ Tone ดูก่อน และยังไม่ต้องแตะไฟล์เกมจนกว่าจะตกลงว่าเป็นอาชีพใหม่หรือแทนอาชีพเดิม
1. คัดลอกชีตไป `characters/walk/<job>.png` และ `characters/battle/<job>.png`
2. ไม่ต้องบอกเกมว่าละเอียดกี่เท่า `battle_actor.gd`, `class_walker_3d.gd` และ `class_sprite_3d.gd` คิดเองจากขนาดชีต
3. ภาพหมากกระดาน: `make.ps1 -Do board` ตัดจากชีตเดินที่ build แล้ว ได้ `<ชื่อ>_sheet.png` (เฟรม 86x86) ย้ายไป `characters/classes/<job>_sheet.png`
   อาชีพใหม่ต้องเพิ่มข้อมูลด้วย ใช้ Onyx เป็นตัวอย่าง: ค้นคำว่า `Onyx` กับ `overload_shot` ในไฟล์ `.gd` ทั้งโปรเจกต์ (ไฟล์นอก lane แยก commit)
4. รัน `--headless --import` หนึ่งครั้ง แล้วดูในฉากจริง เพราะแสงเปลี่ยนสี

**ขึ้น git:** ชีตสองไฟล์, `.pxo`, `design.png`, `<ชื่อ>.txt`, ภาพ preview · **ไม่ขึ้น:** `gif/`, `trace/`

## 9. ข้อจำกัด

- ทดสอบกับ Onyx และภาพ Onyx ที่ย่อขนาดกับเปลี่ยนสีเสื้อเท่านั้น ยังไม่เคยใช้กับตัวละครอื่น
- หัวถูกตัดที่แถว 283 เสมอ ภาพต้องมีหัวราว 40% ของความสูง ผมยาวเลยไหล่จะขาดที่คอ
- ไม่มีกระพริบตา เพราะ Onyx ใส่กระจกหน้า ตัวที่เห็นตาต้องเพิ่มใน `scripts/cutout.cs`
- อาวุธสองมือหรืออาวุธยาวยังไม่รองรับ
