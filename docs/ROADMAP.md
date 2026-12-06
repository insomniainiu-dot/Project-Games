# ROADMAP — ลำดับงาน

เป้าแรก: **ระบบเกมเพลย์หลักแบบต้นแบบเล่นได้ครบ 4 คนบนจอเดียว ในภาพ 2D** ก่อนจะลงทุนกับภาพ 2D-HD หรือออนไลน์
แต่ละ milestone แตกงานตาม lane เพื่อให้หลาย session ทำพร้อมกันได้ (WORKFLOW ข้อ 9)
เลข T-### ให้หัวหน้าโปรเจกต์ออกใน `docs/Task_Tracker.xlsx` — ตารางนี้ใช้ชื่องานไปก่อน

## M0 — รากฐาน (ทำก่อน เพราะทุก lane ต้องใช้)
| งาน | Lane | ขึ้นกับ |
|---|---|---|
| แตก `game_data.gd` → `game/data/<domain>_data.gd` (คงคีย์เดิม) | core | – |
| `MatchState` ผู้เล่น N คน (ให้ `GameState.player` ยังใช้ได้) + save/load | core | – |
| แยก `Board` เป็น `BoardLayout` (logic, ไม่ extends Node3D) + view | board | – |
| `TileEvents.register()` registry | events | – |
| Controller interface (Human/CPU) สำหรับการตัดสินใจ | core | MatchState |
| Piece interface (`move_to / play / set_facing`) ให้ `Witch` | art | – |

## M1 — เล่นได้หลายคนบนจอ 2D
| งาน | Lane | ขึ้นกับ |
|---|---|---|
| ฉากกระดาน 2D (`view2d/`): ช่อง, หมาก 4 สี, กล้องตามผู้เล่น | art | BoardLayout, Piece |
| project settings 2D pixel (640×360 integer) + main scene 2D | core | view2d |
| ลำดับเทิร์นหลายคน, หน้าจอ "ตาของ P2" | board | MatchState |
| วัน/สัปดาห์, Cycle Briefing, อันดับ Net Worth, จบเกมครบ N สัปดาห์ | board + econ (net worth) | MatchState |
| หน้าเริ่มเกม: จำนวนผู้เล่น/CPU, สัปดาห์, อาชีพ | ui | MatchState |
| HUD 4 ผู้เล่น (Credits, HP, อันดับ) | ui | MatchState |
| Knocked Out → Respawn ที่ Med Bay + ช่อง `medbay` | events + board | registry |

## M2 — ปฏิสัมพันธ์ระหว่างผู้เล่น (หัวใจของแนวเกมนี้)
| งาน | Lane | ขึ้นกับ |
|---|---|---|
| **ตัดสินระบบต่อสู้** (DECISIONS O-01) | คน | – |
| ระบบต่อสู้แบบทายใจ บุก/รับ (ถ้าเลือกตามต้นแบบ) | combat | O-01 |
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
| ภาพตัวละคร 5 อาชีพ × 4 สีผู้เล่น, มอนสเตอร์, ช่อง, UI (เปลี่ยนของแฟนตาซีทั้งหมด) | art |
| ฉากต่อสู้ 2D + เอฟเฟกต์ (hitstop, cut-in) | art + combat(cue) |
| Null Sovereign + บอสสุดท้าย + โหมด Story | events + board + combat |
| เสียง/เพลง (ต้นฉบับหรือไลเซนส์ถูกต้อง) | art |
| ตั้งชื่อเกม + เปลี่ยน `config/name` | คน + core |

## M6 — อนาคต
- **2D-HD**: view 3D จากแล็บ `world/` + `CutoutCharacter`, ใช้ asset เดิม (ART_DIRECTION ข้อ 5)
- **Online**: ต่อยอดจาก logic ที่ deterministic + seed RNG + action log (แบบ replay ของ `dd_replay.gd`)
- ระบบแปลภาษา (ไทย/อังกฤษ)
