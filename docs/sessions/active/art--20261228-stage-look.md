# Claim: art/20261228-stage-look

| | |
|---|---|
| Lane | `art` (`world/planet/`, `art/stage/`) + แก้ข้าม lane ที่ `core` (`game/space/planet_*.gd`, `tests/planet_tests.gd`) |
| Branch | `art/20261228-stage-look` (แตกจาก `core/20261227-planets` ที่ยังไม่ merge) |
| Task | ไม่มีเลข |
| ใคร | Tone + AI session (Claude) |
| เริ่ม | 2026-12-28 |
| สถานะ | review (รอ Tone ดูภาพครบทุกด่าน) |

## เป้าหมาย
Tone อนุมัติหน้าตาด่านแรกแล้ว: ล็อกแสงและมุมกล้องแบบนี้กับทุกพื้นที่บนดาว 3 ดวง (15 พื้นที่) ของในฉากต้องเข้ากับพื้นที่และธีมเกม ดาวม่วง (Old Brume) ไม่มีแม่น้ำ และ Fallen Skimmer ไม่มีโครมไฟ ใช้คริสตัลเรืองแสงแทน

## ไฟล์หลัก
- `game/space/planet_board.gd`: ตำแหน่งช่องแบบแถวของทุกพื้นที่
- `world/planet/planet_land.gd`: พื้นต่อเนื่องทั้งดาว + เงาเมฆ · `stage_look.gd`: ตารางหน้าตาของ 15 พื้นที่ · `stage_props.gd`, `stage_scatter.gd`, `stage_area.gd`, `stage_road.gd`: ของในฉาก บันได สะพาน ถนน
- `art/stage/`: ลายพื้น (สร้างด้วย `scripts/tools/gen_stage_art.gd`) และพื้นที่คำนวณไว้แล้ว `land_*.res`
- ลบ `track_view.gd`, `stage_skimmer.gd` (ถูกแทนด้วยไฟล์ข้างบน)

## ต้องรู้
- **แก้ผังช่องหรือรูปพื้นเมื่อไร ต้องรัน `tools/bake_land.gd` ใหม่** `planet_tests` จะฟ้องถ้าลืม
- เลขช่อง เส้นเชื่อม และเคสเหมือนเดิม
- เกณฑ์พื้นที่เดินใน `planet_tests` ลดจาก 4000 เป็น 1200 ตร.ม. เพราะพื้นที่เดินเหลือแค่ด่านกับถนน (ตอนนี้ราว 1500–1600)
- ดูภาพ: `tools/stage_shot.gd -- <folder> <planet> all check`

## เหลือ
- รอ Tone ดูภาพ · ฉากต่อสู้ยังเป็นแบบเดิม (ยังใช้ `planet_kit.gd`) · กระดานหลักยังไม่ได้แปลง
- ต้องเข้า `Develop` พร้อมหรือหลัง `core/20261227-planets`

## Requests
- `docs`: เพิ่มกติกาหน้าตาด่านบนดาวใน `ART_DIRECTION.md` หลัง merge
