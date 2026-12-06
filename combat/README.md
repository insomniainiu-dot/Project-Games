# ระบบต่อสู้แบบช่องเช็ค (check combat)

ระบบต่อสู้ที่ใช้ทั้งเกมตอนนี้ (1 ต่อ 1 ไม่มีตำแหน่งยืน): กระดานหลักเรียกจาก `game/tile_events.gd`, แผนที่ 1/2 เรียกจาก `maps/map_battle.gd`
Dice Duel ยังเก็บไว้ครบที่ `res://dice_duel/` — สลับกลับได้ที่ `COMBAT_SYSTEM` ใน `game/tile_events.gd`

> ชื่อในไฟล์นี้เป็นธีมแฟนตาซีตาม `docs/GLOSSARY.md` (D-08) — โค้ดยังแสดงชื่อ Sci-Fi เดิมอยู่ (เช่น Medkit, Breach Strike) จนกว่าจะเปลี่ยนชื่อ ตารางเทียบอยู่ใน GLOSSARY

## กติกาย่อ
- แต่ละท่ามี **ช่องเช็ค** หลายช่อง แต่ละช่องผ่านด้วยโอกาส = 40% + สเตตัส × 2.5% (20–95%)
- ดาเมจ = พลังเต็ม × (ช่องที่ผ่าน ÷ จำนวนช่อง) − การป้องกัน, ผ่านครบได้ **Perfect** bonus
- **Focus** (เริ่ม 2 สูงสุด 3): แต้มละ **+15% ทุกช่อง** ของท่าหรือการป้องกันครั้งนั้น (เพดาน 100%) / สกิลอาชีพต้องจ่ายเพิ่ม 1 / Guard ได้คืน 1
- ลดดาเมจพื้นฐานอัตโนมัติ: กายภาพลด DEF÷2, เวทลด MAG÷3
- SPD สูงกว่าเล่นก่อนทุกรอบ (เท่ากัน = ผู้เล่น)

## เทิร์นป้องกัน
มอนสเตอร์ประกาศท่าก่อน (เห็นจำนวนช่อง, % และดาเมจสูงสุด) แล้วผู้เล่นเลือกวิธีรับ + Focus
มอนสเตอร์ก็ป้องกันการโจมตีของผู้เล่นด้วย (สุ่มตาม `cc_defense` ใน `GameData.MONSTERS`)

| วิธีรับ | ช่อง | เช็ค | ผล |
|---|---|---|---|
| Block | 2 | DEF (เจอเวทใช้ MAG) | ผ่านช่องละ −30% ดาเมจ, Perfect ได้ Focus +1 |
| Dodge | 1 | SPD −20% | ผ่าน = ไม่โดนเลย, พลาด = โดน ×1.5 |
| Counter | 2 | ATK | โดนเต็ม แต่ตีสวน ATK×0.8 ตามช่องที่ผ่าน, Perfect โดนแค่ครึ่ง (ต้องรอดก่อนถึงจะสวน) |

ถ้าการโจมตีพลาดทุกช่อง ไม่ต้องทอยป้องกันและได้ Focus ที่ใช้ป้องกันคืน

ในเทิร์นป้องกันยังเลือกได้อีก 2 อย่าง (สละการป้องกัน):
- **ใช้ไอเทมฮีล/เสริมพลัง** — ได้ผลก่อนโดน แล้วรับการโจมตีเต็ม ๆ
- **หนี** (เช็ค SPD 1 ช่อง + Focus) — สำเร็จ = ออกจากการต่อสู้ก่อนโดน, พลาด = รับเต็ม ๆ

## ไอเทม (ตั้งค่าที่ `GameData.ITEMS` คีย์ `battle`)
| ไอเทม | เทิร์น | ผล |
|---|---|---|
| Fire Flask | บุก | ดาเมจ 12 โดนแน่นอน |
| Poison Dart | บุก | พิษ 4 ดาเมจ × 3 ตา |
| Healing Potion / Greater Potion | ป้องกัน | ฮีล 20 / 60 |
| Battle Elixir | ป้องกัน | ATK, MAG +4 ตลอดการต่อสู้ |
| Iron Tonic | ป้องกัน | DEF +5 ตลอดการต่อสู้ |
| Smoke Bomb | ทั้งสอง | หนีแน่นอน |
หนี (Flee) ใช้ได้ทั้งเทิร์นบุกและเทิร์นป้องกัน · ไอเทมใหม่ทั้งหมดขายที่ร้าน Shop

| ท่า | ช่อง | เช็ค | Perfect |
|---|---|---|---|
| Attack | 3 | ATK | Critical ×1.5 |
| Spell | 2 | MAG | ไม่สนการลดเวท |
| Heavy Blow (Knight) | 4 | ATK | ศัตรูมึน ข้ามตา |
| Piercing Shot (Ranger) | 4 | ATK | ไม่สน DEF (ไม่โดนลดดาเมจ) |
| Summon Golem (Artificer) | 2 | MAG | โกเลมอยู่ 5 ตา แทน 3 ตา |
| Fireball (Sorcerer) | 3 | MAG | ไม่สนการลด MAG + ติดไฟ 2 ตา |
| Twin Stab (Rogue) | 2 | SPD | ตี 2 ครั้ง + ขโมยทอง |

- **Summon Golem**: ไม่ตีตรง ๆ และมอนสเตอร์ป้องกันไม่ได้ ผ่าน ≥1 ช่อง = เรียกโกเลม โจมตีเองทุกต้นตาของผู้เล่น (ดาเมจ MAG × 0.6 ไม่สนการป้องกัน, มึนก็ยังโจมตี) เรียกซ้ำ = รีเซ็ตจำนวนตา ไม่ซ้อน
- คีย์ท่าในโค้ด (`heavy_blow` / `fireball` / `twin_stab`) ตรงกับชื่อธีมแฟนตาซีแล้ว แต่ชื่อที่แสดงยังเป็น Breach Strike / Mind Spike / Twin Shiv / Tech Attack — ต้องเปลี่ยน
- ตอนนี้ผู้เล่นยังเห็น MAG เป็น TEC และ DEF เป็น ARM (`GameData.STAT_LABELS`) — เป้าหมายคือแสดง MAG / DEF ตรงกับคีย์ `mag` / `def`
| Guard / Item / Flee | – | – | Guard รับครึ่งเดียว, Healing Potion ฮีล, Smoke Bomb หนีแน่นอน |

## Passive Tree ในการต่อสู้
ผลพิเศษจาก Passive Tree ของผู้เล่นมาใน config `hero.mods` (สร้างโดย `CCBridge.hero_config`) แล้ว engine อ่านผ่าน `CCBattle.mod(unit, key)`
รายการ mod และคำอธิบายอยู่ที่ `game/passive_tree.gd` — เช่น Warding Rune (เกราะดูดดาเมจ), Second Chance (ทอยช่องแรกที่พลาดใหม่), Ambush (รอบแรก Attack +1 ช่อง)
ตารางใน README นี้คือค่าพื้นฐานก่อนคิด Passive · simulation ยังไม่ได้ลงต้นให้ฮีโร่ (รอ T-065)

ตัวเลขทั้งหมดอยู่ใน `cc_balance.gd`, ท่าของมอนสเตอร์อยู่ใน `cc_actions` ของ `GameData.MONSTERS`

## รัน test / simulation
```
Godot --headless --path . --script res://tests/cc_tests.gd
Godot --headless --path . --script res://tools/cc_simulate.gd            # อาชีพ × เลเวล 1/3/5 × มอนสเตอร์
```

## ไฟล์
`cc_balance.gd` ตัวเลข • `cc_battle.gd` engine (pure, seed ได้, event log, replay) • `cc_ai.gd` AI ฮีโร่ (simulation) •
`cc_bridge.gd` แปลงข้อมูลบอร์ด • `cc_battle_ui.gd` หน้าจอต่อสู้
