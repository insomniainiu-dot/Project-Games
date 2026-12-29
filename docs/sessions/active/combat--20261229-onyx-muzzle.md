# Claim: combat/20261229-onyx-muzzle

| | |
|---|---|
| Lane | `combat` |
| Branch | `combat/20261229-onyx-muzzle` |
| Task | ไม่มีเลข |
| ใคร | Lanna + AI session (Claude) |
| เริ่ม | 2026-12-29 |
| สถานะ | in-progress |

## เป้าหมาย
ให้ลำแสง Overload Shot ของ Onyx ออกจากปลายปืนพอดีตอนคุกเข่ายิง (เดิมสูงกว่าราว 11 พิกเซล)

## ไฟล์ที่จะแตะ
- `combat/scene/battle_actor.gd`
- cross-lane: `characters/onyx/sniper_hd76/README.md` (`art`) บรรทัดที่บอกว่าจุดปล่อยยังไม่ตรง

## สัญญา/Interface ที่เพิ่มหรือเปลี่ยน
- ไม่มี `muzzle()` เรียกเหมือนเดิม ท่าที่ไม่มีในตาราง `HERO_GUN` ใช้จุดเดิม
