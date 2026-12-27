# ROADMAP — ลำดับงาน

เป้าแรก: **ระบบเกมเพลย์หลักแบบต้นแบบเล่นได้ครบ 4 คนบนจอเดียว ในภาพ 2D-HD** ก่อนจะลงทุนกับออนไลน์
แต่ละ milestone แตกงานตาม lane เพื่อให้หลาย session ทำพร้อมกันได้ (WORKFLOW ข้อ 9)
เลข T-### ให้หัวหน้าโปรเจกต์ออกใน `docs/Task_Tracker.xlsx` — ตารางนี้ใช้ชื่องานไปก่อน

## M0 — รากฐาน (ทำก่อน เพราะทุก lane ต้องใช้)
| งาน | Lane | ขึ้นกับ |
|---|---|---|
| แตก `game_data.gd` → `game/data/<domain>_data.gd` (คงคีย์เดิม) | core | – |
| `MatchState` ผู้เล่น N คน (ให้ `GameState.player` ยังใช้ได้) + save/load | core | – |
| ✅ แยก `Board` (logic, ไม่ extends Node3D) ออกจาก view | board | – |
| `TileEvents.register()` registry | events | – |
| Controller interface (Human/CPU) สำหรับการตัดสินใจ | core | MatchState |
| ✅ Piece interface (`move_to / play / set_facing / place`) ให้ `Witch` | art | – |

## ฉากยาน (เสร็จแล้ว ดู SHIP_INTERIOR.md)
| งาน | Lane |
|---|---|
| ✅ กระดานหลัก 90 ช่องบนดาดฟ้ายาน + เซฟ v3 ย้ายพิกัดจากกระดานเก่า | board + core |
| ✅ ฉาก Mothership ที่เดินได้ แทนเมนูปราสาท (`DerelictVisit`) | art + events |
| ภาพจริงแทน `art/placeholder/` และชุดนักบินใน `player_sheet.png` | art |
| วางช่อง `derelict` (ยานร้างให้เก็บของ) บนกระดาน — โค้ดพร้อมแล้ว ยังไม่อยู่ใน `SPECIAL_TILES` | events + board |
| ตัดสินธีมของแผนที่ 1/2 (DECISIONS O-06) | คน |

## M1 — เล่นได้หลายคนบนจอเดียว
| งาน | Lane | ขึ้นกับ |
|---|---|---|
| ✅ ฉากกระดาน 2D-HD (`view2d/` + `HD2DRenderer`): ช่อง, หมาก 4 สี, กล้องตามผู้เล่น (ภาพวาดด้วยโค้ด รอภาพจริง) | art | BoardLayout, Piece |
| ลำดับเทิร์นหลายคน, หน้าจอ "ตาของ P2" | board | MatchState |
| วัน/สัปดาห์, Cycle Briefing, อันดับ Net Worth, จบเกมครบ N สัปดาห์ | board + econ (net worth) | MatchState |
| หน้าเริ่มเกม: จำนวนผู้เล่น/CPU, สัปดาห์, อาชีพ | ui | MatchState |
| HUD 4 ผู้เล่น (Credits, HP, อันดับ) | ui | MatchState |
| Knocked Out → Respawn ที่ Med Bay + ช่อง `medbay` | events + board | registry |

## M2 — ปฏิสัมพันธ์ระหว่างผู้เล่น (หัวใจของแนวเกมนี้)
| งาน | Lane | ขึ้นกับ |
|---|---|---|
| **ตัดสินว่าจะเพิ่มการทายใจใน check combat ไหม** (DECISIONS O-01) | คน | – |
| เพิ่มการทายใจ บุก/รับ ใน check combat (ถ้าเลือกเพิ่ม) | combat | O-01 |
| PvP: เจอผู้เล่นระหว่างทาง/บนช่อง → ท้าสู้ | board + combat | M1 |
| Plunder (ขโมย Credits/ไอเทม/อุปกรณ์/อาณานิคม, Prank) | combat + econ | PvP |
| ซ่อนการเลือกฝ่ายรับใน hot-seat | ui | PvP |

## M3 — เศรษฐกิจอาณานิคม
| งาน | Lane |
|---|---|
| เลเวลอาณานิคม + ลงทุน + มูลค่า | econ |
| แย่งอาณานิคมของผู้เล่นอื่น | econ + combat |
| โบนัสครองภูมิภาค | econ |
| แผนที่จริงหลายภูมิภาค (Sector) + มอนสเตอร์ตามภูมิภาค | board + core(data) |
| ช่องใหม่: `pod`, `warp`, `relay` + Access Key, Thruster Card | events + econ |

## M4 — ความลึก
| งาน | Lane |
|---|---|
| เปลี่ยนอาชีพที่ Mothership + Job Level + ความสามารถบนกระดาน | prog |
| Field Tech | prog + events |
| สถานะผิดปกติบนกระดาน | events |
| ผู้เล่น CPU 3 ระดับ (เดิน/ซื้อ/ลงทุน/ท้าสู้/Plunder) | ai |
| Simulation ทั้งเกม (CPU 4 ตัว × 1,000 เกม) วัดสมดุลตาม GDD ข้อ 5 | ai + board |
| Catch-up mechanics | board + econ |

## M5 — เนื้อหาและความสวย
| งาน | Lane |
|---|---|
| ภาพตัวละคร 5 อาชีพ × 4 สีผู้เล่น, มอนสเตอร์, ช่อง, UI (เปลี่ยนของแฟนตาซีที่เหลือทั้งหมด) | art |
| ฉากต่อสู้ 2D-HD + เอฟเฟกต์ (hitstop, cut-in) | art + combat(cue) |
| Null Sovereign + บอสสุดท้าย + โหมด Story | events + board + combat |
| เสียง/เพลง (ต้นฉบับหรือไลเซนส์ถูกต้อง) | art |
| ตั้งชื่อเกม + เปลี่ยน `config/name` | คน + core |

## M6 — อนาคต
- **2D-HD ขั้นต่อไป**: ภาพจริงแทนภาพที่วาดด้วยโค้ด, พื้นต่างระดับ/หน้าผา, `CutoutCharacter` ในฉากต่อสู้
- **Online**: ต่อยอดจาก logic ที่ deterministic + seed RNG + action log (แบบ replay ของ `dd_replay.gd`)
- ระบบแปลภาษา (ไทย/อังกฤษ)
