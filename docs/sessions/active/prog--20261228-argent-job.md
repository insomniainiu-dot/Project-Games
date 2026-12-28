# Claim: prog/20261228-argent-job

| | |
|---|---|
| Lane | `prog` + `core` + `combat` + `econ` + `events` + `art` + `docs` |
| Branch | `prog/20261228-argent-job` |
| Task | ไม่มีเลข |
| ใคร | Lanna + AI session (Claude) |
| เริ่ม | 2026-12-28 |
| สถานะ | in-progress |

## เป้าหมาย
Argent เป็นอาชีพที่ 7 ที่เล่นได้จริง (Lanna สั่ง): ค่าพลัง ท่าประจำอาชีพ แฉกบน Passive Tree ไม้ตายกัปตัน ที่ยืนในยานแม่ และภาพทั้งสามชุด

## ไฟล์ที่จะแตะ
- ใหม่: `characters/argent/hd76/` (มี `.gdignore`), `characters/walk/argent.png`, `characters/battle/argent.png`, `characters/classes/argent_sheet.png`, `ui/icons/orbit_blade.png`
- `prog`: `game/passive_tree.gd`, `player_stats.gd` (คอมเมนต์), `tests/passive_tests.gd`
- cross-lane: `game_data.gd` (เพิ่ม entry), `combat/cc_balance.gd`, `combat/cc_battle.gd`, `combat/scene/battle_actor.gd`, `combat/scene/battle_stage.gd`, `combat/space/ship_battle.gd`, `combat/space/ship_stage.gd`, `combat/README.md`, `game/faction_shop.gd`, `game/home_services.gd`, `game/space/space_data.gd`, `world/mothership_hall.gd`, `characters/classes/*.gd`, `scripts/tools/gen_ui_icons.gd`, เทสต์ และเอกสาร
- `art/20261228-hideout-look` ของ Tone ยังเปิดอยู่ ทับกันที่ `world/mothership_hall.gd` ฝั่งนี้เพิ่มแค่บรรทัดเดียวใน `CREW`

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- mod ใหม่ `skill_mult.<ท่า>` คูณดาเมจของท่านั้น (`cc_battle.gd`)
