# GLOSSARY — ชื่อในเกม / คีย์ในโค้ด / แนวคิด

ธีม: **แฟนตาซี Dungeon Crawler** (DECISIONS D-08 แทน D-01 ที่เป็น Sci-Fi)

กฎ: **คีย์ในโค้ดเดิมห้ามเปลี่ยน** (กันเซฟ/test/ข้อมูลพัง) — เปลี่ยนแค่ชื่อที่แสดง · ของใหม่ใช้คีย์แฟนตาซีได้เลย
ชื่อในเกมต้องเป็นของเราเอง ห้ามใช้ชื่อเฉพาะของเกมต้นแบบ · เพิ่มชื่อใหม่ → แก้ไฟล์นี้ (lane `docs`) หรือเขียนใน Requests

> **สถานะ:** เอกสารทุกไฟล์ใช้ชื่อแฟนตาซีแล้ว แต่ **โค้ดยังแสดงชื่อ Sci-Fi อยู่** จนกว่าจะทำงานเปลี่ยนชื่อ — ตารางเทียบอยู่ท้ายไฟล์

## ค่าพลัง
| คีย์โค้ด | แสดงในเกม | ความหมาย |
|---|---|---|
| `hp` | HP | พลังชีวิต |
| `atk` | ATK | พลังโจมตีอาวุธ |
| `def` | DEF | พลังป้องกัน |
| `mag` | MAG | พลังเวท |
| `spd` | SPD | ความเร็ว (ลำดับบุก, หลบ, หนี) |
| `lck` | LCK | โชค (คริติคอล) |
| Focus | Focus | แต้มเพิ่มโอกาสช่องเช็ค |

## เงินและทรัพย์สิน
| คีย์โค้ด | แสดงในเกม | หมายเหตุ |
|---|---|---|
| `gold` | Gold | เงินหลัก |
| `scrip` | Scrip | ตั๋วเงินของ Wayfarers' Guild |
| `net_worth` *(ใหม่)* | Net Worth | ทรัพย์สินรวม ใช้จัดอันดับ/ตัดสินผู้ชนะ |

## สถานที่และช่อง
| คีย์โค้ด | แสดงในเกม | แนวคิดในต้นแบบ |
|---|---|---|
| `castle` | Castle | ปราสาทปากทางดันเจี้ยน (จุดเริ่ม, เปลี่ยนอาชีพ, ภารกิจ) |
| `town` | Town | เมืองที่ปลดปล่อย/ลงทุน/เก็บภาษี |
| `shop` | Shop | ร้านไอเทม |
| `smithy` | Smithy | ร้านอาวุธ/ชุดเกราะ |
| `battle` | Battle | ช่องเจอมอนสเตอร์ |
| `item` | Item | ช่องได้ไอเทม |
| `gold` (ช่อง) | Gold | ช่องได้เงิน |
| `trap` | Trap | ช่องลงโทษ |
| `event` | Event | อีเวนต์ (ของเรา) |
| `chapel` *(ใหม่)* | Chapel | โบสถ์/จุดฟื้นฟูและเกิดใหม่ |
| `locked_chest` *(ใหม่)* | Locked Chest | หีบที่ต้องใช้กุญแจ |
| `warp` | Fairy Ring | ช่องวาร์ป |
| `shrine` *(ใหม่)* | Shrine | ศาลเจ้า/บริจาคแลกพร |
| `region` | Dungeon Floor | ทวีป/ภูมิภาค |

คีย์ใหม่ที่เคยเสนอไว้ในธีมเดิมและยังไม่มีในโค้ด เปลี่ยนเป็น: `medbay` → `chapel`, `pod` → `locked_chest`, `relay` → `shrine`, `field_tech` → `field_magic`, `access_key` → `dungeon_key`, `null_sovereign` → `dungeon_lord`

## ระบบ
| คีย์โค้ด | แสดงในเกม | แนวคิดในต้นแบบ |
|---|---|---|
| `week` / briefing | Royal Council | การประกาศอันดับและภารกิจรายสัปดาห์ |
| `field_magic` | Field Magic | เวทที่ใช้บนกระดาน |
| `magic` (ในการต่อสู้) | Magic / Ward | เวทโจมตี/ป้องกัน |
| `plunder` | Plunder | บทลงโทษผู้แพ้ PvP |
| `prank` | Prank | การแกล้ง (เปลี่ยนชื่อ/ลายชุด) |
| `move_card` | Stride Card | การ์ดกำหนดแต้มเดิน |
| `dungeon_key` | Dungeon Key | กุญแจเปิดหีบ |
| `ko` | Knocked Out → Respawn | ตาย/ฟื้นที่โบสถ์ |
| `dungeon_lord` | Dungeon Lord | ร่างวายร้ายของผู้เล่น |
| Overclock (`game/overclock.gd`) | Enchant | ตีบวกอุปกรณ์ |
| `karma`, `renown` | Karma, Renown | ระบบฝ่าย (ของเรา) |

## อาชีพ (ดู `class_passive_design.md`)
| คีย์ใน `JOBS` (คงเดิม) | แสดงในเกม | อาชีพขั้นสูง |
|---|---|---|
| `Vanguard` | Knight | Bulwark / Berserker |
| `Marksman` | Ranger | Deadeye / Stormbow |
| `Engineer` | Artificer | Golemancer / Runewarden |
| `Psion` | Sorcerer | Pyromancer / Mindweaver |
| `Infiltrator` | Rogue | Phantom / Treasure Hunter |

## ฝ่าย (ดู `faction_event_design.md`)
| คีย์โค้ด (คงเดิม) | แสดงในเกม | |
|---|---|---|
| `concord` | Lantern Order | ดี |
| `freeport` | Wayfarers' Guild | กลาง |
| `syndicate` | Black Ledger | ชั่ว |

## ชื่อที่ต้องเปลี่ยน (ยังเป็น Sci-Fi ในข้อมูล)

### ท่าและสถานะ — lane `combat`
| แสดงอยู่ตอนนี้ | ชื่อใหม่ |
|---|---|
| Tech Attack | Spell |
| Breach Strike (`heavy_blow`) | Heavy Blow |
| Charged Shot | Piercing Shot |
| Deploy Drone (`deploy_drone`) | Summon Golem |
| Mind Spike (`fireball`) | Fireball |
| Twin Shiv (`twin_stab`) | Twin Stab |
| Plasma Burn / Corrosion / EMP Stun | Burn / Poison / Stun |
| ARM / TEC (`GameData.STAT_LABELS`, lane `core`) | DEF / MAG |

### โหนด Passive Tree — lane `prog`
(โหนดที่ไม่อยู่ในตารางใช้ชื่อเดิม · node id ในโค้ดคงเดิม)

| แสดงอยู่ตอนนี้ | ชื่อใหม่ | แสดงอยู่ตอนนี้ | ชื่อใหม่ |
|---|---|---|---|
| แขน Assault / Precision | Valor / Hunt | แขน Machine / Psi | Craft / Arcane |
| Reinforced Plating | Iron Skin | Adrenal Surge | Second Wind |
| Breacher | Executioner | Overclocked Drones | Lasting Golems |
| Auto-Repair | Mending Runes | Kinetic Barrier | Warding Rune |
| Full Automation | Golem Master | Plasma Feed | Kindling |
| Psi Shield | Mana Shield | Point Blank | Riposte |
| Smart Rounds | Rune Arrows | Neural Link | Golem Bond |
| Toxic Mind | Venomcraft | | |

### ไอเทม — lane `core` (data)
| ของใช้ | ชื่อใหม่ | อาวุธ | ชื่อใหม่ | เกราะ / เครื่องประดับ | ชื่อใหม่ |
|---|---|---|---|---|---|
| Medkit | Healing Potion | Service Baton | Squire's Mace | Flight Suit | Traveler's Garb |
| Big Medkit | Greater Potion | Training Carbine | Training Bow | Kevlar Vest | Leather Vest |
| Stim Shot | Battle Elixir | Utility Rod | Tinker's Rod | Psi Weave | Mage Robe |
| Armor Gel | Iron Tonic | Focus Rod | Apprentice Wand | Mesh Armor | Chainmail |
| Plasma Grenade | Fire Flask | Combat Knife | Dirk | Exo Frame | Knight Plate |
| Toxin Dart | Poison Dart | Ion Rod | Storm Rod | Reactive Plating | Thornmail |
| Smoke Bomb | (คงเดิม) | Plasma Blade | Flame Sword | Phase Cloak | Ghost Cloak |
| Sedative Dart | Calming Draught | Pulse Rifle | Swift Bow | Overclock Rig | Runebound Vestment |
| Phase Stabilizer | Binding Rune | Solar Lance | Sunfire Staff | Lucky Chip | Lucky Charm |
| | | Gravity Hammer | Giant's Hammer | Servo Bracer | Power Ring |
| | | Voidreaver | Gravecleaver | Med Implant | Life Pendant |
| | | Siphon Edge | Bloodthirst Blade | Neuro Earpiece | Sage Earring |
| | | Singularity Rod | Abyss Scepter | Beacon Relic | Lantern Relic |
| | | Ricochet Repeater | Ricochet Crossbow | Drone Uplink | Golem Sigil |
| | | Warden's Bulwark | (คงเดิม) | Lazarus Chip | Phoenix Charm |
| | | | | Gambler's Die | (คงเดิม) |

> `Lucky Charm`, `Power Ring`, `Life Pendant`, `Sage Earring` ยังมีอยู่ใน `ITEMS` เป็นของรุ่นเก่า (ค่าพลังไม่เหมือนตัวปัจจุบันทุกชิ้น) — ให้ `core` จัดการของเก่าก่อนใช้ชื่อซ้ำ

### มอนสเตอร์
| แสดงอยู่ตอนนี้ | ชื่อใหม่ | lane |
|---|---|---|
| Dust Stalker | Cave Stalker | `core` (data) |
| Rockhide Grazer | Rockhide Bear | `core` (data) |

ชื่อที่ **เข้าธีมอยู่แล้ว ไม่ต้องเปลี่ยน**: Skeleton, Goblin, Goblin Chief, Bone Lord, เมือง Willowmere / Ashford และไอเทม/มอนสเตอร์ของแผนที่ The Darkwood / The Deep Wilds (แผนเดิมที่จะเปลี่ยนเป็น Scrap Drone, Kepler Outpost ฯลฯ ยกเลิก)

ชื่ออีเวนต์ 20 อัน: ดูตารางใน `faction_event_design.md` ข้อ 5.5 (lane `events`)

> ชื่ออาชีพ ไอเทม และมอนสเตอร์เป็นคีย์ dictionary ด้วย (`MONSTERS["Goblin"]`, `ITEMS["Medkit"]`) ถ้าเปลี่ยนคีย์ต้องมี migration ของเซฟ — ทางที่ปลอดภัยคือเพิ่ม field `name` ให้ใช้แสดง แล้วคงคีย์เดิมไว้
