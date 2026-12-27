# SHIP INTERIOR — กระดานในยาน + ฉาก Mothership

ธีมหลักของเกม (DECISIONS D-11, D-12): กระดานหลักคือ **ดาดฟ้าในยานอวกาศ 90 ช่อง** และช่องเริ่มต้นคือ **Mothership** ที่เดินเข้าไปข้างในได้
เอกสารนี้บอกผัง ไฟล์ที่เกี่ยวข้อง วิธีเปิดดู และค่าที่ปรับได้ · ชื่อที่ผู้เล่นเห็นดู [GLOSSARY.md](GLOSSARY.md)

> **ปรับแล้ว 2026-12-27:** กระดานหลักมี 2 ด่าน (`GameData.STAGES`: `desert` 90 ช่อง ผังเดิมด้านล่าง / `ship` 86 ช่อง) ภาพอยู่ที่ `world/stage_view.gd` และ
> Mothership ที่เดินได้คือ `game/mothership_visit.gd` + `world/mothership_hall.gd`

## 1. ผังกระดาน (`Board.layout()`)

```
                   C                    C = โรงจอด Mothership (9,-2) จุดเริ่ม
                   e                    e = หน้าโรงจอด (9,-1) ช่องว่าง
   o-o-o-o-S-o-+-o-+-o-o-+-o-o-o-o-o    วงรอบบน y=0   S = Smithy (4,0)
   |           |           |       |
   o           o           o       o    ทางเดินตั้ง x=6, x=12
   |           |           |       |
 T-+-o-o-o-o-o-+-o-o-o-o-o-+-o-o-o-+-T  แกนกลาง y=5   T = เมือง (-1,5) (18,5)
   |           |           |       |
   o           o           o       o
   |           |           |       |
   o-o-o-o-o-o-+-o-o-$-o-o-+-o-o-o-o    วงรอบล่าง y=10 $ = Shop (9,10)
```

| ส่วน | จำนวนช่อง |
|---|---|
| วงรอบนอก 18×11 | 54 |
| แกนกลางแนวนอน | 16 |
| ทางเดินตั้ง 2 เส้น | 16 |
| ทางขึ้นโรงจอด | 2 |
| เมืองสองข้าง | 2 |
| **รวม** | **90** |

- ตำแหน่ง S, $, T ข้างบนคือตำแหน่งตั้งต้น · เกมใหม่ทุกเกมสุ่มที่ร้านและบอสใหม่ (`BoardPlaces`, เซฟเก็บ `board_seed`)
- ผู้เล่นเห็นล่วงหน้าแค่จุดเริ่ม ร้าน และบอส · ช่องที่เหลือเป็น `mystery` สุ่มผลจาก `GameData.TILE_PATTERN` ตอนหยุด
- พิกัดใหม่ทุกอันต้องเป็นช่องที่มีใน `Board.layout()`
- ผังนี้เป็น logic ล้วน ไม่มีภาพ (ARCHITECTURE ข้อ 1)

## 2. ภาพของกระดาน

| ไฟล์ | หน้าที่ |
|---|---|
| `world/stage_view.gd` | หน้าช่อง, ป้ายเฉลยผล, บอส, ลูกศรเลือกทาง, หมากผู้เล่น |
| `world/desert_world.gd`, `world/ship_world.gd` | ฉากของแต่ละด่าน กล้อง แสง แผงร้านและซุ้มบอสที่ย้ายตามช่อง |
| `world/scenery.gd` | ดาดฟ้ารุ่นก่อน ใช้ใน `tools/art_lab` / `tools/dock_lab` เท่านั้น: ผนังลำยาน, Mothership ในโรงจอด, โมดูล ARMORY / CREW DECK, เครื่องจักร 6 ห้อง, ร้าน SUPPLY, ไฟพื้น, ไฟฉุกเฉินแดง, ลัง/ถัง, ฝุ่นลอย |
| `world/scene_lighting.gd` | แสงเพดาน, หมอก, กล้องตามผู้เล่น, tilt-shift, post-process |
| `world/mesh_factory.gd` | `ship_mat()` = วัสดุโลหะจาก `art/placeholder/` |

- ตำแหน่งของตกแต่งใน `scenery.gd` ใช้ **พิกัดกริดกระดาน** แล้วแปลงด้วย `Board.grid_to_world`

## 3. ฉากในยาน (`scenes/levels/derelict_corridor.tscn`)

> ซากยานบนแผนที่อวกาศไม่ใช้ฉากนี้แล้ว ใช้ `world/wreck_hall.gd` + `game/space/wreck_visit.gd` (ภาพจาก `scripts/tools/gen_wreck_art.gd`) · ฉากนี้เหลือใช้กับช่อง `derelict` ซึ่งยังไม่ได้วางบนกระดาน

ฉาก HD-2D ที่เดินได้อิสระ 8 ทิศ ใช้ได้ 2 โหมด:

| โหมด | ใช้ตอนไหน | สิ่งที่ทำได้ |
|---|---|---|
| `mothership` | หยุดที่ช่อง `castle` | เดินไปคอนโซลกลางห้อง → เมนูพัก / เปลี่ยนอาชีพ / รีเซ็ต Passive · ออกทาง airlock ฝั่งตะวันตก หรือกด Esc = กลับกระดาน |
| `derelict` | ช่อง `derelict` (โค้ดพร้อม **ยังไม่ได้วางบนกระดาน**) | เก็บ data core ที่คอนโซล แล้วกลับออก airlock เพื่อรับรางวัล |

การเชื่อมกับเกมกระดาน:
1. `TileEvents.visit_mothership()` เรียก `DerelictVisit.run(host, mode, on_console)`
2. `DerelictVisit` เปิดฉากใน `SubViewport` ที่มีโลก 3D ของตัวเอง แสงและฟิสิกส์จึงไม่ปนกับกระดาน และหยุดวาดกระดานระหว่างนั้น
3. ฉากส่ง signal `console_reached` (เปิดเมนู) และ `finished(salvaged)` (ออกจากฉาก)
4. ฉากอยู่ที่ `CanvasLayer` 4 ใต้กล่องข้อความ (5) เมนูจึงขึ้นทับฉากได้

| โฟลเดอร์ | มีอะไร |
|---|---|
| `scenes/levels/` | ฉากหลัก + `derelict_blockout.tscn` (โครงห้อง) |
| `scenes/player/`, `scripts/player/` | นักบิน (`DerelictPlayer`) + `SheetSprite` สร้างแอนิเมชันจากสไปรต์ชีต |
| `scripts/camera/` | `FollowCamera` + tilt-shift |
| `scripts/fx/`, `shaders/` | ไฟฉุกเฉิน, ไฟกะพริบ, ไอน้ำ, post-process |
| `art/materials/`, `art/placeholder/` | วัสดุและเท็กซ์เจอร์ชั่วคราว (32 px = 1 เมตร) |

> เป็นคนละ pipeline กับตัวละคร cutout (`world/cutout/`) — อย่าผสมกัน

### เปลี่ยนภาพชั่วคราวเป็นภาพจริง
วางไฟล์ชื่อเดิมทับใน `art/placeholder/` ได้เลย · `player_sheet.png` เป็นเฟรม 32×56, 5 แถว (S, SE, E, NE, N — ฝั่งตะวันตกกลับด้านเอง), 5 คอลัมน์แรก (ยืน, เดิน 1–4)
`scripts/tools/gen_placeholders.gd` สร้างภาพชั่วคราวใหม่ โดยข้ามไฟล์ที่มีอยู่ · ใส่ `-- force` = **เขียนทับภาพทั้งหมด** อย่าใช้หลังวางภาพจริงแล้ว

## 4. เปิดดู / ตรวจงาน

```powershell
& $env:GODOT --path .                                                              # เล่นจริง · กด F9 ตอนรอทอย = เข้า Mothership ทันที (debug)
& $env:GODOT --path . --script res://tools/view_smoke.gd -- C:\tmp\shots main     # เดินกระดานอัตโนมัติ + ถ่ายรูป รวมฉาก Mothership
& $env:GODOT --path . res://scenes/levels/derelict_corridor.tscn -- shot=C:\tmp\a.png mode=mothership   # ถ่ายเฉพาะฉากในยาน
& $env:GODOT --path . res://tools/art_lab.tscn                                     # แล็บปรับแสง
```

รันแบบมีหน้าต่าง ไม่ใช่ `--headless` ไม่งั้นไม่ได้รูป

## 5. ค่าที่ปรับบ่อย

| อยากปรับ | ที่ไหน |
|---|---|
| ความสว่าง/สี/หมอกของกระดาน | `SceneLighting._build_environment()` |
| สีแผงไฟของช่อง | `GameData.TILE_TYPES[...].color` |
| ขนาดลำยาน | `Scenery.HULL_*` |
| ความเร็วเดินในยาน | `DerelictPlayer.speed` |
| มุม/ระยะกล้องในยาน | `FollowCamera` (`pitch_deg`, `distance`, `fov_deg`) |
| ความมืดขอบจอ, grain ในยาน | `shaders/post_horror.gdshader` |

## 6. เซฟ

`SaveGame.VERSION = 3` · เซฟเก่า (v1–v2, กระดาน 30 ช่อง) โหลดได้: เมืองที่ยึดไว้ย้ายไปพิกัดใหม่ และผู้เล่นกลับไปโรงจอด (`SaveGame._migrate_board`)
ถ้าเปลี่ยนพิกัดเมืองอีก ต้องเพิ่มเวอร์ชันเซฟและตัวย้ายพิกัดด้วย

## 7. ยังเหลือ
- ภาพทั้งหมดใน `art/placeholder/` เป็นของชั่วคราว
- ผู้คุมเมืองยังเป็นสไปรต์ Goblin / Skeleton และข้อความในเกมบางส่วนยังพูดถึง castle / Gold / kingdom (ตารางใน GLOSSARY)
- แผนที่ 1/2 ยังเป็นป่าแฟนตาซี (DECISIONS O-06)
