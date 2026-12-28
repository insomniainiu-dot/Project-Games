# Claim: art/20261228-stage-look

| | |
|---|---|
| Lane | `art` (`world/planet/`, `art/stage/`) + แก้ข้าม lane ที่ `core` (`game/space/planet_*.gd`) |
| Branch | `art/20261228-stage-look` (แตกจาก `core/20261227-planets` ที่ยังไม่ merge) |
| Task | ไม่มีเลข |
| ใคร | Tone + AI session (Claude) |
| เริ่ม | 2026-12-28 |
| สถานะ | review (รอ Tone ดูภาพด่านแรกก่อนทำด่านอื่น) |

## เป้าหมาย
ลองทำด่าน Fallen Skimmer (Old Brume) ให้หน้าตาตาม skill `octopath-stage-look` เป็นด่านแรก

## ไฟล์ที่แตะ
- ใหม่: `game/space/planet_board.gd` (ตำแหน่งช่อง), `world/planet/stage_*.gd`, `art/stage/**`, `scripts/tools/gen_stage_art.gd`, `tools/stage_shot.gd`
- แก้: `world/planet/planet_ground.gd`, `world/planet/track_view.gd`, `game/space/planet_track.gd`, `planet_trip.gd`, `planet_visit.gd`

## ทำแล้ว
- ย้ายแค่ตำแหน่งช่องในพื้นที่ `brume.skimmer` เลขช่อง เส้นเชื่อม และเคสเหมือนเดิม เซฟเดิมใช้ได้
- กล้อง แสง และระยะชัดผสมไปเป็นของด่านเมื่อเดินเข้า และกลับเป็นของดาวเมื่อเดินออก
- test: `planet_tests`, `planet_play_tests`, `space_tests`, `stage_tests` ผ่าน · ภาพ: `tools/stage_shot.gd`

## เหลือ
- รอ Tone อนุมัติหน้าตาก่อนแปลงพื้นที่อื่น · ฉากต่อสู้ยังเป็นแบบเดิม
- ต้องเข้า `Develop` พร้อมหรือหลัง `core/20261227-planets`
- skill อยู่ในเครื่องของ Tone ยังไม่ได้อยู่ใน repo และยังไม่ได้เพิ่มกฎลง `CLAUDE.md`
