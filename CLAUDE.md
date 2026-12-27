# CLAUDE.md — อ่านไฟล์นี้ก่อนทำงานทุกครั้ง

ไฟล์นี้คือ "สัญญากลาง" ของโปรเจกต์ ทั้งคนและ AI (Claude / AI ตัวอื่น) ต้องยึดตามนี้ให้ตรงกัน
ถ้าข้อความในไฟล์อื่นขัดกับไฟล์นี้ → ยึดไฟล์นี้ แล้วแจ้งให้แก้ไฟล์ที่ขัด

## 1. โปรเจกต์นี้คืออะไร (สรุป 5 บรรทัด)

- **เกมกระดาน RPG แบบปาร์ตี้ 1–4 คน** ธีม **Sci-Fi อวกาศ** ทำด้วย **Godot 4.7 (GDScript)**
- **ระบบเกมเพลย์** ยึดโครงสร้างแนวเดียวกับ *Dokapon Kingdom: Connect* เป็นต้นแบบ (ทอยเต๋าเดินกระดาน → ต่อสู้มอนสเตอร์/ผู้เล่น → ยึดอาณานิคมเก็บภาษี → ขโมย/แกล้งกัน → จัดอันดับทรัพย์สิน)
- **ลอกแค่กลไก (mechanics) ห้ามลอกเนื้อหา**: ชื่อ ตัวละคร ภาพ เพลง แผนที่ บทพูด ต้องเป็นของเราเองทั้งหมด (ดู [docs/GDD.md](docs/GDD.md) ข้อ 1.3)
- **งานภาพ**: **2D-HD** (สไปรต์พิกเซล 2D ในฉาก 3D ที่มีแสงเงาจริง) · กระดานหลัก = **2 ด่าน ทะเลทราย / ในยาน** (`StageView`) + ฉากในยาน Mothership ที่เดินได้ (ดู [docs/SHIP_INTERIOR.md](docs/SHIP_INTERIOR.md)) · แผนที่ 1/2 แสดงผ่าน `HD2DRenderer` — logic ต้องไม่ผูกกับภาพ (ดู [docs/ART_DIRECTION.md](docs/ART_DIRECTION.md))
- ทำงานหลาย session/หลายคนพร้อมกัน แบ่งเป็น **Lane** แต่ละ lane เป็นเจ้าของไฟล์ของตัวเอง (ดู [docs/WORKFLOW.md](docs/WORKFLOW.md))

## 2. ลำดับการอ่านเอกสาร

| ลำดับ | ไฟล์ | อ่านเมื่อ |
|---|---|---|
| 1 | `CLAUDE.md` (ไฟล์นี้) | ทุกครั้ง |
| 2 | [docs/WORKFLOW.md](docs/WORKFLOW.md) | ทุกครั้งก่อนแก้โค้ด — lane, branch, การ claim งาน, การ push ไม่ให้ชน |
| 3 | [docs/GDD.md](docs/GDD.md) | งานเกมเพลย์ทุกอย่าง — core loop, ระบบทั้งหมด, เทียบกับต้นแบบ |
| 4 | [docs/ROADMAP.md](docs/ROADMAP.md) | เลือกงานถัดไป — milestone และสถานะแต่ละระบบ |
| 5 | [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | งานโค้ด — ชั้น data/logic/view, สัญญาระหว่าง lane, coding standard, test |
| 6 | [docs/ART_DIRECTION.md](docs/ART_DIRECTION.md) | งานภาพ/UI/ฉาก — ขนาดสไปรต์, พาเลต, กติกา 2D-HD |
| 7 | [docs/GLOSSARY.md](docs/GLOSSARY.md) | ตั้งชื่ออะไรก็ตาม — ชื่อที่ผู้เล่นเห็น vs คีย์ในโค้ด |
| – | [docs/SHIP_INTERIOR.md](docs/SHIP_INTERIOR.md) | งานกระดานหลัก/ฉากยาน — ผัง 90 ช่อง, ฉาก Mothership, ค่าที่ปรับได้, เซฟ v3 |
| 8 | [docs/DECISIONS.md](docs/DECISIONS.md) | ก่อนเสนอเปลี่ยนแนวทางใหญ่ — สิ่งที่ตัดสินใจไปแล้ว + เรื่องที่ยังเปิดอยู่ |
| – | [docs/CHARACTER_START.md](docs/CHARACTER_START.md) | **ก่อนออกแบบหรือวาดตัวละครทุกครั้ง** — พาอ่าน ART_DIRECTION และ CHARACTER_PROPORTIONS ตามลำดับ แล้วเลือกสกิล |
| – | `docs/class_passive_design.md`, `docs/faction_event_design.md` | สเปกละเอียดของระบบอาชีพ/Passive และฝ่าย/อีเวนต์ |
| – | `combat/README.md` | กติกาการต่อสู้ปัจจุบัน |
| – | `.claude/skills/hd2d-cutout-character/SKILL.md` | งานตัวละคร cutout / ฉาก HD-2D |

## 3. กฎเหล็ก (ห้ามฝ่า)

1. **ทำงานใน lane ของตัวเองเท่านั้น** — 1 session = 1 lane = 1 branch = 1 worktree ไฟล์นอก lane แก้ไม่ได้ ยกเว้นตามกฎ cross-lane ใน WORKFLOW ข้อ 5
2. **ก่อนเริ่มงาน ต้อง claim** — สร้างไฟล์ `docs/sessions/active/<branch-ที่แทน-/-ด้วย-->.md` แล้ว commit เป็น commit แรกของ branch (WORKFLOW ข้อ 3)
3. **ห้าม push ตรงเข้า `Develop`** — ทำบน branch `<lane>/<task>-<slug>` แล้วเปิด PR เข้า `Develop` (`Develop` คือ branch หลักของโปรเจกต์)
4. **Logic ห้ามรู้จักภาพ** — โค้ดใน `game/`, `combat/` (ยกเว้น `*_ui.gd`), ข้อมูลเกม ห้าม `extends Node2D/Node3D`, ห้ามอ้าง Sprite/Mesh/Camera ส่งผลออกทาง signal / return value เท่านั้น
5. **ตัวเลขสมดุลอยู่ในไฟล์ balance/data เท่านั้น** ห้าม hard-code ตัวเลขเกมใน UI หรือ logic
6. **สุ่มผ่าน RNG ที่ seed ได้** (`RandomNumberGenerator` ที่ส่งเข้ามา) ห้ามใช้ `randi()`/`randf()` แบบ global ใน logic — จำเป็นต่อ replay, test และ multiplayer ในอนาคต
7. **ชื่อที่ผู้เล่นเห็นต้องเป็นธีม Sci-Fi** และไม่ใช้ชื่อ/คำเฉพาะของเกมต้นแบบ (เช่นห้ามใช้ชื่อ Dokapon, ชื่อตัวละคร, ชื่อร่างวายร้ายของเกมนั้น) ดู GLOSSARY
8. **ทุก `.gd` ต้อง commit คู่กับ `.gd.uid`** และห้าม commit `.godot/`
9. **รัน test ของ lane ตัวเองให้ผ่านก่อนเปิด PR** (คำสั่งในข้อ 5)
10. **ห้ามแก้ `project.godot`, `main.gd`, `main.tscn`, `game_data.gd` นอก lane `core`** ถ้าจำเป็นต้องเพิ่มข้อมูล ให้ทำตาม WORKFLOW ข้อ 6 (hot files)

## 4. Lane (สรุป — รายละเอียดเต็มใน WORKFLOW ข้อ 2)

| Lane | ทำอะไร | โฟลเดอร์หลัก |
|---|---|---|
| `core` | โครงเกม, state, save, ข้อมูลกลาง, ตั้งค่าโปรเจกต์ | `main.*`, `project.godot`, `game_data.gd`, `game/game_state.gd`, `game/save_game.gd`, `game/core/` |
| `board` | กระดาน, การเดิน, เทิร์น, ผู้เล่นหลายคน, สัปดาห์/อันดับ | `board/`, `game/turn_manager.gd`, `game/match/`, `dice.gd` |
| `combat` | การต่อสู้ PvE/PvP, AI ในการต่อสู้ | `combat/` |
| `econ` | ร้าน, ไอเทม, อุปกรณ์, อาณานิคม/ภาษี/ลงทุน | `game/shops.gd`, `game/item_db.gd`, `game/faction_shop.gd`, `game/overclock.gd`, `game/economy/` |
| `events` | ช่องบนกระดาน, อีเวนต์, ฝ่าย Karma | `game/tile_events.gd`, `game/derelict_visit.gd`, `game/event_*.gd`, `game/events/` |
| `prog` | อาชีพ, เลเวล, Passive Tree, ค่าพลัง | `game/passive_tree.gd`, `player_stats.gd`, `game/progression/` |
| `ai` | ผู้เล่น CPU บนกระดาน | `game/ai/` |
| `ui` | หน้าจอ, HUD, เมนู, หน้าต่าง | `ui/`, `hud.gd`, `dialogs.gd`, `equip_window.gd` |
| `art` | ภาพ, ฉาก, view layer 2D/2D-HD, ตัวละคร, VFX | `world/`, `view2d/`, `scenes/`, `scripts/`, `shaders/`, `art/`, `characters/`, `monsters/`, `textures/`, `assets/`, ไฟล์ภาพที่ root |
| `docs` | เอกสาร | `docs/` (ยกเว้น `docs/sessions/`), `CLAUDE.md` |

ไฟล์ test/tool ของแต่ละระบบเป็นของ lane เดียวกับระบบนั้น (เช่น `tests/cc_tests.gd` → `combat`)

## 5. คำสั่งที่ใช้บ่อย

ตั้ง path ของ Godot ไว้ใน env var `GODOT` ของเครื่องตัวเอง (แต่ละเครื่องไม่เหมือนกัน — ห้าม hard-code path ส่วนตัวลงในไฟล์ที่ commit)

```powershell
$env:GODOT = "C:\path\to\Godot_v4.7.2-stable_win64.exe"
& $env:GODOT --headless --path . --import                                  # ครั้งแรก / หลังเพิ่ม class_name ใหม่
& $env:GODOT --headless --path . --script res://tests/cc_tests.gd          # combat
& $env:GODOT --headless --path . --script res://tests/stage_tests.gd       # ด่าน ช่อง ร้าน/บอส เซฟ
& $env:GODOT --headless --path . --script res://tests/space_tests.gd       # แผนที่อวกาศ ยาน สู้ยาน
& $env:GODOT --headless --path . --script res://tests/planet_tests.gd      # ดาวที่ลงเดินได้: ผัง เคส เซฟ
& $env:GODOT --headless --path . --script res://tests/planet_play_tests.gd # เล่นครบทุกเคสในหน้าจริงแบบอัตโนมัติ
& $env:GODOT --headless --path . --script res://tests/event_tests.gd       # events
& $env:GODOT --headless --path . --script res://tests/passive_tests.gd     # progression
& $env:GODOT --headless --path . --script res://tools/ui_smoke.gd          # ui smoke
```

exit code 0 = ผ่าน · test ใหม่ให้ตั้งชื่อ `tests/<lane>_<topic>_tests.gd`

## 6. ภาษาและการตั้งชื่อ

- เอกสาร/คอมเมนต์: **ภาษาไทย** ได้ (ตามที่ทำอยู่) · ชื่อตัวแปร/ฟังก์ชัน/คีย์ข้อมูล: **อังกฤษ snake_case**, class: **PascalCase**
- ข้อความที่แสดงในเกม: **อังกฤษ** ไปก่อน (รอระบบแปลภาษา) — เขียนผ่านค่าคงที่/ตาราง ไม่กระจายตามโค้ด
- คีย์ในโค้ด (คีย์เก่าจากธีมแฟนตาซี เช่น `gold`, `mag`, `def`, `castle`, `town` และคีย์ Sci-Fi เช่น `Vanguard`, `syndicate`) — **ห้ามเปลี่ยนคีย์เอง** เปลี่ยนแค่ชื่อที่แสดง ตาม GLOSSARY

## 7. เมื่อจบงาน

1. รัน test lane ตัวเอง → ผ่าน
2. อัปเดตสถานะใน claim file (ทำอะไรไป, เหลืออะไร, กระทบ lane ไหน)
3. ถ้าเปลี่ยนกติกาเกม → อัปเดต GDD/README ของระบบนั้น **ใน PR เดียวกัน** (ถ้าเป็นไฟล์ของ lane อื่น ให้เขียนเป็นคำขอในส่วน "Requests" ของ claim file)
4. `git pull --rebase origin Develop` → แก้ conflict → test อีกรอบ → push → เปิด PR
5. PR merge แล้ว → ลบ claim file ใน commit ถัดไป (หรือคนที่ merge ลบให้)
