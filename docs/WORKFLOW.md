# WORKFLOW — ทำงานหลาย session พร้อมกันโดยไม่ชนกัน

เป้าหมาย: หลาย AI session + หลายคน (Tone, Lanna, ฯลฯ) ทำงานพร้อมกัน แล้ว push/merge ได้โดย **ไม่เกิด conflict** หรือเกิดน้อยที่สุด
หลักคิด: **แบ่งความเป็นเจ้าของไฟล์ (lane) ให้ชัดตั้งแต่ต้น** ดีกว่ามาแก้ conflict ทีหลัง

---

## 1. Branch

| Branch | ใช้ทำอะไร | ใครเขียน |
|---|---|---|
| `Develop` | branch หลัก — ต้องเปิดเกมได้และ test ผ่านเสมอ | merge ผ่าน PR เท่านั้น |
| `Tone`, `Lanna`, … | branch ส่วนตัวของคน (มีอยู่แล้ว) | เจ้าของคนนั้น |
| `<lane>/<task>-<slug>` | งาน 1 ชิ้นของ 1 session | session นั้นคนเดียว |

ตัวอย่าง: `combat/T-071-rps-cards`, `board/T-080-multiplayer-turns`, `art/T-090-2d-board-view`, `docs/workflow-update`
- `<task>` = เลข T-### จาก `docs/Task_Tracker.xlsx` ถ้ายังไม่มีเลข ใช้วันที่ `20261206`
- **ห้ามตั้งเลข T-### ใหม่เอง** — เลขใหม่ให้หัวหน้าโปรเจกต์ (คน) ออกให้ใน Task_Tracker (ไฟล์ xlsx เป็น binary merge ไม่ได้ — **มีคนแก้ได้คนเดียว**)
- Branch อายุสั้น: เป้าหมาย merge ภายใน 1–3 วัน งานใหญ่ให้แตกเป็นหลาย PR

## 2. Lane (ความเป็นเจ้าของไฟล์)

**1 lane มี session ทำงานได้ทีละ 1 session เท่านั้น** — สอง session คนละ lane จะไม่แตะไฟล์เดียวกันโดยโครงสร้าง

| Lane | เป็นเจ้าของ (แก้ได้) | ห้ามแตะ |
|---|---|---|
| `core` | `project.godot`, `main.gd`, `main.tscn`, `game_data.gd`, `game/game_state.gd`, `game/save_game.gd`, `game/core/**`, `.gitignore`, `.gitattributes`, `.editorconfig`, `icon.svg` | logic ของระบบอื่น |
| `board` | `board/**`, `game/turn_manager.gd`, `game/match/**` (ผู้เล่นหลายคน, สัปดาห์, อันดับ, เงื่อนไขชนะ), `dice.gd`, `tests/board_*`, `tools/board_*` | |
| `combat` | `combat/**`, `dice_duel/**`, `battle.gd`, `tests/cc_tests.gd`, `tests/dd_tests.gd`, `tests/combat_*`, `tools/cc_simulate.gd`, `tools/dd_simulate.gd` | |
| `econ` | `game/shops.gd`, `game/item_db.gd`, `game/faction_shop.gd`, `game/overclock.gd`, `game/economy/**` (อาณานิคม, ลงทุน, ภาษี, ทรัพย์สินรวม), `tests/econ_*` | |
| `events` | `game/tile_events.gd`, `game/derelict_visit.gd`, `game/event_data.gd`, `game/event_runner.gd`, `game/events/**`, `tests/event_tests.gd`, `tests/events_*`, `tools/event_sim.gd`, `tools/faction_sim.gd` | |
| `prog` | `game/passive_tree.gd`, `player_stats.gd`, `game/progression/**` (อาชีพ, เลเวล, เปลี่ยนอาชีพ), `tests/passive_tests.gd`, `tests/prog_*` | |
| `ai` | `game/ai/**` (CPU บนกระดาน: ตัดสินใจเดิน/ซื้อ/ลงทุน/ขโมย), `tests/ai_*`, `tools/ai_*` | AI ในการต่อสู้เป็นของ `combat` |
| `ui` | `ui/**`, `hud.gd`, `dialogs.gd`, `equip_window.gd`, `tools/ui_smoke.gd`, `tests/ui_*` | |
| `art` | `world/**`, `view2d/**`, `scenes/**`, `scripts/**`, `shaders/**`, `art/**`, `characters/**`, `monsters/**`, `textures/**`, `assets/**`, `witch*`, `castle_sheet*`, `tools/art_lab.*`, `tools/dock_lab.*`, `.claude/skills/hd2d-cutout-character/**` | |
| `docs` | `CLAUDE.md`, `docs/**` (ยกเว้น `docs/sessions/**` ซึ่งทุก session เขียนไฟล์ของตัวเองได้) | |

กติกาเพิ่ม:
- **ไฟล์ใหม่** ต้องสร้างในโฟลเดอร์ของ lane ตัวเองเท่านั้น ถ้าไม่รู้ว่าควรอยู่ lane ไหน → ถามคน ก่อนสร้าง
- ไฟล์ที่ไม่อยู่ในตารางนี้ = เป็นของ `core` จนกว่าจะมีการจัดสรรใหม่ (แก้ตารางนี้ผ่าน lane `docs`)
- ไฟล์ที่ root (`battle.gd`, `hud.gd`, ฯลฯ) เป็นของเก่า — lane เจ้าของย้ายเข้าโฟลเดอร์ตัวเองได้ (ใช้ `git mv` และย้าย `.uid` ไปด้วย)

## 3. การ Claim งาน (ทำก่อนแก้โค้ดทุกครั้ง)

### 3.1 เช็คว่า lane ว่างไหม

claim file อยู่บน branch ของแต่ละ session จึงต้องดูจากทุก branch ใน remote:

```powershell
git fetch --all --prune
git for-each-ref --format="%(refname:short)" refs/remotes/origin | ForEach-Object { $b = $_; git ls-tree --name-only $b docs/sessions/active/ | Where-Object { $_ -notlike "*.gitkeep" } | ForEach-Object { "$b -> $_" } }
```

ถ้ามีไฟล์ที่ขึ้นต้นด้วยชื่อ lane เดียวกับที่จะทำ (เช่น `combat--...md`) → **lane ไม่ว่าง** ห้ามเริ่ม ให้แจ้งคน / เลือก lane อื่น
(เช็คในเครื่องด้วย: `git worktree list` — worktree อื่นในเครื่องเดียวกันอาจยังไม่ push)

### 3.2 สร้าง worktree + branch

```powershell
git fetch origin
git worktree add ..\pg-<lane> -b <lane>/<task>-<slug> origin/Develop
```

ใน Claude desktop app: เปิด session แบบ worktree ได้เลย แล้วตั้งชื่อ branch ตามรูปแบบข้างบน
**อย่าให้สอง session ทำงานใน folder เดียวกัน** — แต่ละ session ต้องมี worktree ของตัวเอง

### 3.3 สร้าง claim file แล้ว push ทันที

ชื่อไฟล์ = ชื่อ branch แทน `/` ด้วย `--` เช่น `docs/sessions/active/combat--T-071-rps-cards.md`
คัดลอกจาก [sessions/_TEMPLATE.md](sessions/_TEMPLATE.md) แล้ว:

```powershell
git add docs/sessions/active/<file>.md
git commit -m "[combat] claim: T-071 rps cards"
git push -u origin <lane>/<task>-<slug>
```

push ทันทีเพื่อให้ session อื่นเห็นว่า lane นี้ถูกจองแล้ว

## 4. Commit / Push / PR

- ข้อความ commit: `[<lane>] <สิ่งที่ทำ>` เช่น `[econ] add colony investment levels`
- commit เล็ก ๆ บ่อย ๆ · push อย่างน้อยวันละครั้ง (กันงานหาย + ให้คนอื่นเห็นความคืบหน้า)
- ก่อนเปิด PR:
  ```powershell
  git fetch origin
  git rebase origin/Develop          # หรือ git pull --rebase origin Develop
  # รัน test ของ lane → ผ่าน
  git push --force-with-lease
  ```
  (force-with-lease ใช้ได้เฉพาะ branch งานของตัวเองเท่านั้น **ห้ามใช้กับ `Develop` หรือ branch ของคนอื่น**)
- PR เข้า `Develop` · หัวข้อ `[<lane>] ...` · คำอธิบายบอก: ทำอะไร, test ที่รัน, ไฟล์ cross-lane ที่แตะ (ถ้ามี), สิ่งที่ lane อื่นต้องทำต่อ
- merge แบบ **squash** ได้ (ประวัติสะอาด) · หลัง merge ลบ branch + ลบ claim file

## 5. ต้องแก้ไฟล์ของ lane อื่น ทำยังไง

เรียงจากดีที่สุด:
1. **ไม่ต้องแก้** — ใช้ signal / hook / ฟังก์ชัน public ที่มีอยู่ หรือเขียน adapter ไว้ในโฟลเดอร์ตัวเอง
2. **ขอ** — เขียนในส่วน `Requests` ของ claim file ตัวเอง: ต้องการอะไร จาก lane ไหน ทำไม · คน/ session ของ lane นั้นหยิบไปทำ
3. **แก้เล็กเอง (cross-lane edit)** — อนุญาตเฉพาะเมื่อ **lane นั้นไม่มี session ทำงานอยู่** และแก้ไม่เกิน ~10 บรรทัด (เช่นเพิ่ม signal, เพิ่ม hook 1 จุด):
   - แยกเป็น commit เดียวของมันเอง ข้อความ `[cross:<lane-เจ้าของ>] ...`
   - ระบุใน PR ให้ชัด
   - ห้ามเปลี่ยน behavior เดิมของ lane นั้น / ห้าม refactor

## 6. Hot files (ไฟล์ที่ทุกคนอยากแก้)

| ไฟล์ | ปัญหา | กติกา |
|---|---|---|
| `game_data.gd` | ข้อมูลทุกระบบอยู่ไฟล์เดียว | เจ้าของคือ `core` · lane อื่น **เพิ่ม entry ใหม่ต่อท้าย section ของตัวเอง** ได้ใน commit `[cross:core]` แต่ห้ามแก้/ลบ entry เดิม · แผนระยะยาว: แตกเป็น `game/data/<domain>_data.gd` ให้แต่ละ lane เป็นเจ้าของ (งาน `core`) |
| `game/tile_events.gd` | ทุกช่องบนกระดานวิ่งผ่านที่นี่ | เจ้าของคือ `events` · ระบบใหม่ให้ลงทะเบียน handler ผ่านจุดเดียว (ดู ARCHITECTURE ข้อ 4) แทนการเพิ่ม `match` ยาว ๆ |
| `main.gd` / `main.tscn` | ประกอบทุกระบบ | เจ้าของคือ `core` · ขอเพิ่มระบบผ่าน Requests |
| `project.godot` | Godot editor เขียนทับเองบ่อย | เจ้าของคือ `core` · lane อื่นห้าม commit การเปลี่ยนแปลงไฟล์นี้ (ถ้า editor แก้เอง ให้ `git restore project.godot` ก่อน commit) · autoload/input map ใหม่ → Requests |
| `docs/Task_Tracker.xlsx` | binary merge ไม่ได้ | คนแก้คนเดียว (หัวหน้าโปรเจกต์) |

## 7. ข้อควรระวังเฉพาะ Godot

- **สร้างฉาก/UI ด้วยโค้ดเป็นหลัก** (โปรเจกต์ทำแบบนี้อยู่แล้ว) — `.tscn` merge ยาก ถ้าจำเป็นต้องมี `.tscn` ให้เล็กและมีเจ้าของคนเดียว
- **อย่าเปิด Godot editor ค้างไว้ตอน rebase/pull** — editor จะเขียนไฟล์ทับ
- เปิด editor แล้วมันแก้ `.tscn` / `.import` / `project.godot` ของ lane อื่นเอง → `git restore` ไฟล์พวกนั้นก่อน commit
- `.gd.uid` ต้อง commit คู่กับ `.gd` เสมอ (ทั้งตอนสร้าง ย้าย ลบ)
- `class_name` ใหม่ → รัน `--import` หนึ่งครั้งก่อนรัน test จาก command line
- ไฟล์ภาพ: commit `.png` + `.png.import` คู่กัน · ไฟล์ใหญ่ (>10MB) / ไฟล์ต้นฉบับ (`.psd`, `.aseprite`, `.pxo`) คุยกันก่อนเรื่อง Git LFS
- ชื่อ `class_name` ต้องไม่ซ้ำทั้งโปรเจกต์ — ใช้ prefix ของระบบ (`CC`, `DD`, `Econ`, `Match`, `View2D` …)
- ID ข้อมูล (คีย์ไอเทม, event id, tile type) ต้องไม่ซ้ำ — ก่อนเพิ่ม ให้ Grep ทั้งโปรเจกต์

## 8. ลำดับ merge เมื่อมีหลาย PR พร้อมกัน

1. `core` (เปลี่ยนสัญญา/โครง) → 2. lane logic (`board`, `combat`, `econ`, `events`, `prog`, `ai`) → 3. `ui`, `art` → 4. `docs`
PR ที่ merge ทีหลังต้อง rebase บน `Develop` ล่าสุดแล้วรัน test ใหม่

## 9. แผนจัด session ตัวอย่าง (ทำพร้อมกันได้ไม่ชน)

| Session | Lane | งาน |
|---|---|---|
| A | `core` | แตก `game_data.gd` → `game/data/*`, เพิ่ม `MatchState` รองรับผู้เล่น N คน |
| B | `combat` | ระบบต่อสู้ PvP + บทลงโทษผู้แพ้ (Plunder) |
| C | `art` | ภาพของกระดานในยาน (`world/`) และแผนที่ 1/2 (`view2d/`) |
| D | `econ` | อาณานิคม: ลงทุน/เลเวล/มูลค่า |
| E | `docs` | อัปเดต GDD ตามที่ตกลงใหม่ |

ถ้างานต้องรอ lane อื่น (เช่น B ต้องใช้ผู้เล่นหลายคนจาก A) → ทำส่วนที่ไม่ขึ้นกับกันก่อน แล้วใช้ **สัญญา (interface) ที่ตกลงใน ARCHITECTURE** เขียนล่วงหน้าได้ เช่นรับ `Array[PlayerStats]` แทนการรอโค้ดจริง

## 10. เมื่อเกิด conflict

- conflict ในไฟล์ **ของ lane ตัวเอง** → แก้เองได้
- conflict ในไฟล์ **lane อื่น** → ห้ามเดา · เอา version ของ `Develop` (`git checkout --theirs` ระหว่าง rebase = ฝั่ง Develop) แล้วทำการเปลี่ยนแปลงของตัวเองใหม่ หรือหยุดถามคน
- ห้าม `git push --force` ไปที่ `Develop` และห้าม `git reset --hard` ทิ้งงานคนอื่น
