# GLOSSARY — ชื่อในเกม / คีย์ในโค้ด / แนวคิด

ธีม: **Sci-Fi อวกาศ** (DECISIONS D-11 แทน D-08 ที่เป็นแฟนตาซี)

กฎ: **คีย์ในโค้ดเดิมห้ามเปลี่ยน** (กันเซฟ/test/ข้อมูลพัง) — เปลี่ยนแค่ชื่อที่แสดง · ของใหม่ใช้คีย์ Sci-Fi ได้เลย
ชื่อในเกมต้องเป็นของเราเอง ห้ามใช้ชื่อเฉพาะของเกมต้นแบบ · เพิ่มชื่อใหม่ → แก้ไฟล์นี้ (lane `docs`) หรือเขียนใน Requests

> **สถานะ:** อาชีพ ท่า ไอเทม ฝ่าย และอีเวนต์ของกระดานหลักใช้ชื่อ Sci-Fi ในโค้ดแล้ว · ที่ยังแสดงชื่อเก่าคือเงิน ชื่อช่อง มอนสเตอร์ และเมือง — ดูตารางท้ายไฟล์

## ค่าพลัง
| คีย์โค้ด | แสดงในเกม | ความหมาย |
|---|---|---|
| `hp` | HP | พลังชีวิต |
| `atk` | ATK | พลังโจมตีอาวุธ |
| `def` | ARM | เกราะ |
| `mag` | TEC | เทคโนโลยี/พลังจิต (แทนเวท) |
| `spd` | SPD | ความเร็ว (ลำดับบุก, หลบ, หนี) |
| `lck` | LCK | โชค (คริติคอล) |
| Focus | Charge | แต้มเพิ่มโอกาสช่องเช็ค |

## เงินและทรัพย์สิน
| คีย์โค้ด | แสดงในเกม | หมายเหตุ |
|---|---|---|
| `gold` | Credits | เงินหลัก |
| `scrip` | Scrip | เงินกิลด์ Freeport |
| `net_worth` *(ใหม่)* | Net Worth | ทรัพย์สินรวม ใช้จัดอันดับ/ตัดสินผู้ชนะ |
| `ship.scrap` | Salvage | เศษเหล็กสำหรับอัปเกรดยาน |

## สถานที่และช่อง
| คีย์โค้ด | แสดงในเกม | แนวคิดในต้นแบบ |
|---|---|---|
| `castle` | Mothership | ปราสาทพระราชา (จุดเริ่ม, เปลี่ยนอาชีพ, ภารกิจ) |
| `town` | Colony | เมืองที่ปลดปล่อย/ลงทุน/เก็บภาษี |
| `shop` | Supply Depot | ร้านไอเทม |
| `smithy` | Fabricator | ร้านอาวุธ/ชุดเกราะ |
| `battle` | Hostile | ช่องเจอมอนสเตอร์ |
| `item` | Cargo | ช่องได้ไอเทม |
| `gold` (ช่อง) | Credit Cache | ช่องได้เงิน |
| `trap` | Hazard | ช่องลงโทษ |
| `event` | Anomaly | อีเวนต์ (ของเรา) |
| `medbay` | Med Bay | โบสถ์/จุดฟื้นฟูและเกิดใหม่ |
| `pod` | Locked Pod | หีบที่ต้องใช้กุญแจ |
| `warp` | Warp Gate | ช่องวาร์ป |
| `relay` | Signal Relay | ศาลเจ้า/บริจาคแลกพร |
| `derelict` | Derelict | ยานร้างให้เก็บของ (ของเรา) |
| `region` | Sector | ทวีป/ภูมิภาค |

คีย์ที่เคยเสนอช่วงธีมแฟนตาซี (`chapel`, `locked_chest`, `shrine`, `field_magic`, `dungeon_key`, `dungeon_lord`) **ยกเลิก** ยังไม่มีในโค้ด ให้ใช้คีย์ในตารางนี้

## ระบบ
| คีย์โค้ด | แสดงในเกม | แนวคิดในต้นแบบ |
|---|---|---|
| `week` / briefing | Cycle Briefing | การประกาศอันดับและภารกิจรายสัปดาห์ |
| `field_tech` | Field Tech | เวทที่ใช้บนกระดาน |
| `tech` (ในการต่อสู้) | Tech Attack / Tech Shield | เวทโจมตี/ป้องกัน |
| `plunder` | Plunder | บทลงโทษผู้แพ้ PvP |
| `prank` | Prank | การแกล้ง (เปลี่ยนชื่อ/ลายชุด) |
| `move_card` | Thruster Card | การ์ดกำหนดแต้มเดิน |
| `access_key` | Access Key | กุญแจเปิดหีบ |
| `ko` | Knocked Out → Respawn | ตาย/ฟื้นที่โบสถ์ |
| `null_sovereign` | Null Sovereign | ร่างวายร้ายของผู้เล่น |
| Overclock (`game/overclock.gd`) | Overclock | ตีบวกอุปกรณ์ |
| `karma`, `renown` | Karma, Renown | ระบบฝ่าย (ของเรา) |

## อาชีพ (ดู `class_passive_design.md`)
Vanguard · Marksman · Engineer · Psion · Infiltrator · Onyx · Argent (+ อาชีพขั้นสูงอาชีพละ 2)

## ฝ่าย (ดู `faction_event_design.md`)
Beacon Concord (ดี) · Freeport Guild (กลาง) · Redline Syndicate (ชั่ว)

## ชื่อที่ต้องเปลี่ยน (ยังเป็นแฟนตาซีในข้อมูล)
| ของเดิม (ชื่อแสดง) | ชื่อใหม่ที่เสนอ | lane |
|---|---|---|
| Gold (เงินและช่อง) | Credits / Credit Cache | `core`, `events`, `ui` |
| Castle · Town · Shop · Smithy | Mothership · Colony · Supply Depot · Fabricator | `core` (`TILE_TYPES`) + ข้อความใน `events`, `econ`, `ui` |
| Battle · Item · Trap · Event | Hostile · Cargo · Hazard · Anomaly | `core` (`TILE_TYPES`) |
| Skeleton | Scrap Drone | `core` (data) |
| Goblin | Void Scavenger | `core` (data) |
| Goblin Chief | Scavenger Boss | `core` (data) |
| Bone Lord | Rust Warlord | `core` (data) |
| Willowmere | Kepler Outpost | `core` (data) |
| Ashford | Cinder Station | `core` (data) |
| Witch (ชื่อผู้เล่นบน HUD และหมากผู้เล่น) | ตัวละครตามอาชีพ | `core`, `art` |

ชื่อของแผนที่ 1/2 (The Darkwood / The Deep Wilds) ทั้งไอเทม มอนสเตอร์ และช่อง ยังเป็นแฟนตาซี — รอคนตัดสินใน DECISIONS O-06 ก่อนเปลี่ยน

> ถ้าเปลี่ยนชื่อมอนสเตอร์ที่เป็นคีย์ dictionary (`MONSTERS["Goblin"]`) ต้องเปลี่ยนแบบมี migration ของเซฟ — ทางที่ปลอดภัยคือเพิ่ม field `name` ให้ใช้แสดง แล้วคงคีย์เดิมไว้
