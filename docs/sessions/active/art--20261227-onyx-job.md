# Claim: art/20261227-onyx-job

| | |
|---|---|
| Lane | `art` + `core` + `combat` + `prog` + `events` + `ui` + `docs` |
| Branch | `art/20261227-onyx-job` |
| Task | ไม่มีเลข |
| ใคร | Lanna + AI session (Claude) |
| เริ่ม | 2026-12-27 |
| สถานะ | in-progress |

## เป้าหมาย
Onyx เป็นอาชีพที่ 6 ที่เล่นได้จริง (Lanna สั่ง): ค่าพลัง ท่าประจำอาชีพ แฉกบน Passive Tree ไม้ตายกัปตัน ที่ยืนในยานแม่ และภาพทั้งสามชุด

## ไฟล์ที่จะแตะ
- ใหม่: `characters/walk/onyx.png`, `characters/battle/onyx.png`, `characters/classes/onyx_sheet.png`, `ui/icons/overload_shot.png`
- ภาพ: `characters/classes/class_walker_3d.gd`, `characters/classes/class_sprite_3d.gd`, `world/mothership_hall.gd`, `scripts/tools/gen_ui_icons.gd`, `.claude/skills/pixel-character-hd/`
- cross-lane: `game_data.gd` (เพิ่ม entry), `player_stats.gd`, `combat/cc_balance.gd`, `combat/scene/battle_actor.gd`, `combat/scene/battle_stage.gd`, `combat/space/ship_battle.gd`, `combat/space/ship_stage.gd`, `game/passive_tree.gd`, `game/faction_shop.gd`, `game/home_services.gd`, `game/space/space_data.gd`, เทสต์ และเอกสาร
- `core/20261227-space-dice` ของ Tone ยังเปิดอยู่ ทับกันแค่ `tests/space_tests.gd` คนละจุด
