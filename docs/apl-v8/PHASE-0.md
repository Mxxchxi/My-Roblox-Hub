# APL V8.0 — Phase 0 Audit & Backup

## ขอบเขตและจุดอ้างอิง

- Repository `Mxxchxi/My-Roblox-Hub` branch `apl-v8-rebuild` สร้างจาก `9ef7a867a7028532d9a4e55d483d4c2c0e5274f5` (main ณ เวลาตรวจ)
- Source เดิม `Games/AnimePixelLegends.lua` V7.9.83, Git blob `209677b44d5a8ee75d5a6440ae2aea91e97dd6b2`
- สำเนา byte-for-byte อยู่ที่ `docs/apl-v8/backup/AnimePixelLegends.v7.9.83.lua.txt` เพื่อเก็บอ้างอิงเท่านั้น ไม่เป็น entry point
- Source ปฏิบัติการก่อนและหลัง Phase 0 มี 9,374 บรรทัดเท่าเดิม ไฟล์สำรองเพิ่ม 9,374 บรรทัด ไม่ใช่ V8 executable
- ยังไม่มี V8 runtime, migration หรือ build ที่ใช้งานได้จริง Phase 1 ยังไม่เริ่ม
- ไม่แตะ main, Loader, Dashboard, Firebase Rules หรือข้อมูล Firebase

การอ้างบรรทัดด้านล่างหมายถึง Source V7.9.83 ที่ commit ต้นทาง ข้อสรุปมาจากการอ่านโค้ด ไม่ได้ยืนยันการทำงานใน Roblox

## โครงสร้างปัจจุบันและความเสี่ยง

ไฟล์เดียวสร้าง UI และสถานะร่วมตั้งแต่เริ่มโหลด อ่านไฟล์และบันทึก Preferences ที่ L28–146, L945–1000 ส่วน UI และ layout กระจายอยู่ที่ L169–920 และ L2106–2353 งานเบื้องหลังหลักอยู่ใน `task.defer` และ `while gui.Parent` L9166–9374 ซึ่งเรียก scheduler, navigation, sync และการสังเกต UI ร่วมกัน

- มี lock และ request ร่วมที่ `ui.nav` L1266–1395, `ui.request` และ input guard L1253–1265 การถอดต้องรักษาการเป็นเจ้าของหน้าจอและ Manual pause
- มี UI signal connections, hotkey และ descendant listener หลายจุด การหยุดต้องปลด connection และป้องกัน worker จากรุ่นเก่าทำงานต่อ
- การอ่าน descendants ใน scanner และการสแกนตาม tick อาจมีภาระสูงเมื่อเปิดหลายบัญชี ควรจำกัดขอบเขตและใช้ snapshot ที่มีอายุชัดเจน
- `rewardPress` L5065 ใช้ `firesignal(obj.Activated,nil,1)` ซึ่งไม่ใช่ API ปกติที่ Roblox เปิดให้สคริปต์ทั่วไป การส่งสำเร็จไม่ยืนยันว่าเกมเปิดเมนู ต้องใช้เฉพาะ interface ที่เกมอนุญาต หากไม่มีให้แสดงขั้นตอนยืนยันด้วยมือ
- `playOpener` L5524, `rushPress` L5493, `playTarget` L5612, `raidStep` L7575 และ `ui.playTick` L8267 แยกการเปิดเมนูจากการยืนยันปลายทางใน V8 ให้ชัด ไม่มีหลักฐานว่าการเพิ่ม retry จะทำให้ PLAY เปิดได้
- Graphics ใช้ SavedQualityLevel และ FPS ใช้ setfpscap ที่ L1002–1042 การรองรับ FPS ขึ้นกับ runtime ต้องรายงาน unsupported เมื่อไม่มี API ที่อนุญาต

## Dependency ของ 25 ฟังก์ชันที่เก็บ

| # | ฟังก์ชัน | จุดอ้างอิง V7.9.83 | Dependency / แนวทาง V8 |
|---|---|---|---|
| 1 | Raid | `ui.solo`, L7515, L7575 | Navigation, HUD, Main Mode, difficulty, Settings; คงชื่อบอสทั้งสามและตรวจ Start/HUD |
| 2 | Story | `ui.story`, L5674–5890 | World/Stage, navigation, Settings และผล HUD |
| 3 | Infinity | `ui.modes`, `ui.mainQueue`, L6587 | Main Mode และ HUD; ห้ามเลือกพร้อม Raid/Story |
| 4 | Boss Rush | `rush.queue` L6142, `entryFailed` | navigation, cooldown, resume main; 65 นาทีปกติ และ 5 นาทีเมื่อเข้าไม่ได้ |
| 5 | World Boss | `ui.world` L6276, `w.queue` L6514 | scheduler และ navigation; side mode ไม่เขียนทับ Main Mode |
| 6 | Back to Battle | `ui.solo.recoverPlay` L6120, `ui.modes[8]` | HUD และ navigation ownership; ทำเฉพาะเมื่อยืนยันหน้าปัจจุบัน |
| 7 | Battle Speed | `ui.applyBattleDefaults` L5394 | HUD, Auto state; 2x เริ่มต้น ใช้ 3x เมื่อรองรับและยืนยันได้ |
| 8 | Summon | `selectSummon` L2063, `launchTick` L1874, L2014 | Settings, ราคา Blue Gems, ผลสุ่ม, readPity; x1/10/50 และ banner; ไม่ใช้ Robux/Paid Gems |
| 9 | Auto Resume | `startLaunch` L2039, `rememberStart` L1715, L945 | การตั้งค่าที่บันทึก, readiness, pending purchase; ไม่ replay คำสั่งซื้อค้าง |
| 10 | Auto Rewards | `rewards.queue/tick` L8941–8982 | Navigation, Daily/Quests/Achievements, shared reward helpers; ไม่รวม Codes |
| 11 | Auto VIP EXP | `finishRewards` L8810, reward VIP phase | ใช้คิว Rewards ร่วมกัน ตรวจ free claim และผลจริง |
| 12 | Auto Craft | `navigateFood` L5022, `food.tick` L8983 | BAG/KITCHEN, stock, recipe, pending confirmation, Settings |
| 13 | Auto Eat | `food.tick` L8983, `food.due` L4943 | อาหารจริง, quantity, timer ร่วม; แยกคำสั่งจากผลยืนยัน |
| 14 | Guild Quests | `ui.guild.init` L7723, `g.queue/tick` L7757/8008 | shared guild panel, navigation, free claim; ไม่เปิด Guild Boss |
| 15 | Guild Board | `g.tick` L8008, guild flags L356 | กรอง free และลำดับเดิม ใช้คิวเดียวกับ Guild Quests |
| 16 | Pixelmas Claim | `ui.event` L293, `e.queue/tick` L6998/7364 | แยก claim ออกจาก event raid/quests และ guard เดิม |
| 17 | Inventory Scanner | `loadout.scanInventory` L3061, `ui.idleInventory` L4512 | visible BAG, inspectStack, image cache, unknown vs zero; แยกจาก loadout |
| 18 | Gear Scanner | `readGear` L2785, `sampleGear` L4168, `observeGear` L3878 | full snapshot สองครั้ง, identity/multiset, pending, drop ledger; ห้ามลบเมื่ออ่านไม่ครบ |
| 19 | Firebase Sync | `ui.syncVault` L4522–4849, `checkpoint` L4208 | auth, pending, snapshot, timestamps, mode receipt, history และ image fields |
| 20 | Graphics/FPS | `ui.client` L213, L1002–1053 | ค่าที่ตรวจสอบแล้ว, runtime capability; 1/10 และ 30 เป็นค่าเริ่มต้น |
| 21 | Manual Mode | `ui.manual` L2144–2344 | input/modal detection, close cleanup, 300s + 300s, idle 3s; UI ปกติและย่อใช้ state เดียว |
| 22 | Save Settings | `decode` L35, `savePreferences` L945 | per-user file, session fallback, migration, timers; แยก dev namespace |
| 23 | Navigation/Recovery | `ui.nav` L1266, `overButton` L1510 | owner/lease, manual pause, confirmed state; ไม่เพิ่มการส่ง input หรือ retry โดยไร้หลักฐาน |
| 24 | Log | `renderLog/log` L921–944, copy/clear L1072–1085 | bounded history, UI lifecycle, redact credentials |
| 25 | Minimize/Restore | `navigate` L2120, hotkey L2344, `ui.manual.fit` L565 | Left Alt, shared manual state, no duplicate UI |

## แผนถอด 16 ฟังก์ชัน

| ฟังก์ชัน | Dependency ที่พบ | การจัดการใน V8 |
|---|---|---|
| Element Rush | `ui.modes[5]` L455, shared play targeting | ถอด mode/card และ UI; เปลี่ยน index เป็น named mode |
| DPS Dummy | `ui.modes[7]` L457 | ถอด mode/เส้นทาง navigation และปุ่ม |
| Pity Monitor | `pityMeter` L281, `updateMeter` L1825, `readPity` L1445 | ถอดจอ/monitor และการ sync Pity; เก็บ readPity, cap, result confirmation ที่จำเป็นต่อความปลอดภัย Summon L1834, L2014 |
| Discord Secret Alert | webhook UI/listener L2356–2415, `readResults` | ถอด webhook, connection, network; เก็บการอ่านผลที่ Summon ใช้ |
| Auto Codes | `codes` L438, reward queue L8941, L8822 | ถอด polling, UI และ codes ใน Settings โดยไม่กระทบ Rewards |
| Guild Boss | `ui.guild.boss` L356, `g.tick` L8008 | ถอด flag, button, boss branch และการเลือก tab; คง Quests/Board และ interval |
| Pixelmas Raid | `ui.event` L293, event start L371, `e.tick` L7364 | ถอด start/auto/transfer ของ raid; เก็บเฉพาะ free claim |
| Pixelmas Quests | `ui.event.quests`, `questToggle`, `toggleQuest` L6657 | ถอด quest polling/handlers; claim ไม่รับหรือทำ quest |
| Crests | `ui.crest` L300, L5245–5388, scheduler L9212 | ถอด tab, run/tick/stop, connection และการกันคิว |
| Level Up Review | `ui.up` L383, `u.tick` L4158, L9343 | ถอด scope, UI, encode/decode และ scheduler; ไม่ดำเนินการใช้ scroll |
| Awaken Review | `ui.up` shared กับ Level Up, L3916–4166 | ถอดทั้ง review subsystem เมื่อแยกจาก inventory แล้ว |
| Equipped Team | `inspectEquipment` L2670, `loadout.scan/finishTeam/worn` L3508–3822, sync L4555–4575 | ถอดการสแกน active team และ dirty lt/lg, diagnostics ที่เกี่ยวข้อง; เก็บ gear bag scanner และ schema เดิมใน DB |
| Pet / Beast | `loadout.scan` และ stage lp/lb L3680–3698, sync L4636 | ถอด active animal scanning, payload และ queue; ไม่ถอดจำนวน Pet Egg/Beast Egg ใน Inventory |
| Trade Metadata | `loadout.tradeCard/tradePayload` L2732–2784, L4624–4626 | ถอด trade capture ใน scanner, dirty tv, restore/send; ไม่ลบข้อมูลเดิมหรือ UI Dashboard |
| Overview | tab/layout L623, L800, summary L9350 | ถอดหน้าจอและ update text; ย้ายสถานะที่จำเป็นไปหน้าเฉพาะ |
| Theme Selector | `styles` L170, `styleIndex` L177/L1060, layout L687 | ใช้ dark palette เดียวและถอด selector/handlers; migration ยอมรับ skin เดิมแต่ไม่เปลี่ยน settings อื่น |

รายการที่ใช้ร่วมกันต้องแยกก่อนถอด ห้ามลบทั้ง `loadout` หรือ `ui.event` โดยไม่ตรวจ caller ทั้งหมด รวมทั้งการ restore pending และ payload เดิม

## โครงสร้างที่เสนอ

- `apl-v8/src/core/` lifecycle, config, scheduler, manual, log
- `apl-v8/src/navigation/` UI state, ownership, safe stop; adapter สำหรับวิธีที่เกมอนุญาตเท่านั้น
- `apl-v8/src/play/` raid, story, infinity, boss_rush, world_boss, back_to_battle, battle_settings
- `apl-v8/src/summon/` selection, price/pity safety, confirmed result, resume
- `apl-v8/src/rewards/` daily, quests, achievements, vip
- `apl-v8/src/food/` craft, eat
- `apl-v8/src/guild/` quests, board
- `apl-v8/src/events/` pixelmas_claim
- `apl-v8/src/data/` inventory, gear, snapshot, firebase, drop ledger
- `apl-v8/src/ui/` sidebar, pages, minimized, log, dark palette
- `apl-v8/build.py`, `apl-v8/tests/`, `apl-v8/dist/` สำหรับ build/test แยก

Loader ปัจจุบันดาวน์โหลดไฟล์จาก registry แล้ว compile ด้วย loadstring (L97–112, L148–179 ของ Loader) จึงเสนอ build แบบ offline รวมโมดูลเป็น Lua ไฟล์เดียวสำหรับ development ไม่พึ่ง filesystem require ในเกมและไม่แก้ Loader Production ให้ตรวจ dependency graph และ cycle ตอน build ก่อนประกาศรูปแบบสุดท้ายใน Phase 1

Core เป็นเจ้าของ scheduler เดียวและ lifecycle token แต่ละ module มี start/stop/tick ที่ไม่สร้าง loop เอง Core ยกเลิก token และ disconnect connections เมื่อ stop หรือ rejoin Navigation มีเจ้าของเดียว การส่งคำสั่งและการสังเกตผลเป็นคนละสถานะ งานเสริมต้องคืนสิทธิ์ให้ Main Mode เมื่อไม่พร้อม ใช้ state ที่มีเจ้าของชัดเจนและส่ง dependency ผ่าน constructor/context

## Migration Settings

1. เก็บไฟล์ `AnimePixelLegends_<UserId>_settings_v1.txt` เดิมแบบ read-only ใช้ decoder รองรับรูปแบบเก่า L35–146 รวม banner/size, main, boss/difficulty, story/world, food, rewards/VIP, rush, guild, event claim, graphics/FPS, manual/UI ที่ยังเกี่ยวข้อง
2. สร้าง schema v2 แยก namespace เช่น `APL_v8_dev_<UserId>_settings_v2.json` และชื่อเฉพาะ production ในอนาคต ตรวจประเภทและช่วงค่า ไม่คัดลอก vault pairing, pending, webhook, token, codes, theme, upgrade หรือคำสั่งค้าง
3. ตรวจ round-trip และเขียนไฟล์ใหม่แบบ atomic/มีสำรองเมื่อ runtime รองรับ ยืนยันอ่านกลับก่อน mark migrated ห้ามเขียนทับต้นฉบับ ถ้าอ่านไม่ได้ให้ใช้ default เฉพาะฟิลด์ที่ไม่มี/ไม่ถูกต้อง
4. ย้ายเวลานัดหมายเป็น absolute timestamp ที่ตรวจสอบแล้ว ไม่รีเซ็ต cooldown เมื่อ rejoin และไม่เริ่มการใช้ทรัพยากรเพียงเพราะพบค่า pending เก่า
5. V7 มีตัวแปร `saved.autoReward` แต่ initializer `rewards.on=true` และ `ui.rush.on=true` จึงต้องทดสอบการคงค่า OFF ที่ผู้ใช้เคยเลือกอย่างชัดเจน ไม่ถือว่าค่า runtime เดิมสะท้อนเจตนาผู้ใช้เสมอไป
6. ค่าเริ่มต้นใหม่ใช้เฉพาะเมื่อไม่มีค่าที่ valid ตามข้อกำหนดโครงการ ตรวจ food interval 290 นาที L514, rewards 18000s L8817–8820, Guild 7200s L356, Rush 65 นาที L471, retry 300s L5900–5920, item/sync 900s L4522–4544, manual 300s/3s L2149–2192, 2316–2338 ก่อน migration

## Firebase และความเข้ากันได้

- Schema ปัจจุบันอ่านจาก L4680–4818 และ `Dashboard/database.rules.json` การเชื่อมใช้ pairing ในไฟล์ `..._vault.txt` และ pending ใน `..._vault_pending.json` L4208–4278 ห้ามนำ pairing ไปใช้ dev
- `/apl/accounts/<name>/seen`, `items/<item>={v,t}`, `gear` เป็น JSON string และ `/apl/history/<name>/<slot>` เป็นข้อมูลหลัก ส่วน `__gd__<uid>`, `__pm__<uid>`, `__lt__`, `__lg__`, `__lp__`, `__lb__`, `__tv__` เป็น extension ที่ใช้อยู่ ตรวจ schema ของแต่ละชนิดก่อนเปลี่ยน
- Rules ปัจจุบันมี sender/reader UID, validation, จำกัด gear string 32000 และปฏิเสธ field อื่น ต้องคงกฎเดิม ไม่สรุปว่า deployed rules ตรงไฟล์โดยไม่มีสิทธิ์ตรวจจริง
- V8 ส่งเฉพาะข้อมูลที่เก็บไว้ เช่น inventory, gear, main mode และ history ที่เกี่ยวข้อง ไม่ PATCH ค่า null/[] เพื่อเคลียร์ lt/lg/lp/lb/tv หรือข้อมูลเก่าที่หยุดดูแล Dashboard ต้องแสดงข้อมูลเดิมพร้อมเวลาที่เก่าได้ ต้องตรวจพฤติกรรม stale ใน Dashboard รุ่นปัจจุบันก่อน deploy จริง
- Dev เริ่มด้วย sink ในเครื่องหรือ mock เท่านั้น ไม่มี production credentials และไม่มี network writes หากจะทดสอบ Firebase ให้ใช้โครงการ/บัญชีทดสอบที่ได้รับอนุญาตและตรวจปลายทางก่อน ไม่เปิดกฎสาธารณะ
- เก็บ pending และแยก last scan, last successful scan, last successful sync การยอมรับ HTTP 200 ไม่ยืนยันความถูกต้องของข้อมูลเกม

## การทดสอบและเกณฑ์ Phase ต่อไป

- Phase 1 ทดสอบ config/migration ด้วย fixtures ทั้งค่าเก่า/ใหม่/เสีย/partial, lifecycle start-stop-rejoin, timer, Manual pause/extend และ UI minimize
- Phase 2 ทดสอบ navigation ownership และสถานะ UI ด้วย mock จากนั้นใช้วิธีที่เกมอนุญาตใน runtime จริง หาก PLAY ไม่มี API ให้ระบุ BLOCKED และให้ผู้ใช้ยืนยันเอง ห้ามใช้ input ที่ไม่ได้รับอนุญาต
- Phase 3 ทดสอบราคา Blue Gems, pity cap, no funds, unknown result และไม่ส่งซ้ำก่อนยืนยัน
- Phase 4 ทดสอบเฉพาะ free claims, food stock และ guild board; ยืนยันว่าโมดูลที่ถอดไม่มี timer/connection
- Phase 5 ทดสอบ snapshot แบบครบ/ไม่ครบ, เกียร์ชื่อซ้ำ, รูปจริง, การเปลี่ยน/ลบ, auth/pending และ schema กับ mock หรือปลายทางทดสอบที่แยกไว้
- Phase 6 ตรวจหลายบัญชี, จำนวน connection/worker หลัง stop/restart, CPU/RAM เทียบ baseline และ Dashboard เดิมแบบ read-only ก่อนพิจารณา Production

Phase 0 ตรวจได้เฉพาะ source identity, backup และโครงสร้างเชิงสถิต ยังไม่ได้ทดสอบ Roblox, Firebase จริง, CPU/RAM, Dashboard live หรือวิธีเปิดเมนูที่เกมอนุญาต ให้จัดแต่ละผลเป็น PASS/FAIL/INCONCLUSIVE/BLOCKED ตามหลักฐานก่อนอนุมัติ Production
