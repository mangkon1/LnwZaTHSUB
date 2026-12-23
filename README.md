# LnwZaTHSUB — แพ็กภาษาไทยสำหรับ LnwZaTH

คลังข้อมูลนี้เก็บ **แพ็กภาษาไทย** สำหรับโปรแกรม LnwZaTH (ตัวเรียกเกม) และเครื่องมือแปล/ตรวจ/แพ็ก
ข้อความในคลังนี้มีเฉพาะ **คีย์ (ตาราง + แฮช) และข้อความไทย** ไม่มีข้อความต้นฉบับภาษาอังกฤษของตัวเกม

- ภาษาเมนู/UI: **ไทย** (`th-menu`) — คำสั้น ๆ ที่ใช้กันทั่วไป เข้าใจง่าย
- ภาษาซับ/บทพูด: **ไทย 3 ระดับ**
  - `th-sub-l1` ระดับ 1 = ต้นฉบับ (คำหยาบเต็มที่ ตามอารมณ์ตัวละคร)
  - `th-sub-l2` ระดับ 2 = คำปกติทั่วไป (มึง/กู/มัน/เวร ฯลฯ)
  - `th-sub-l3` ระดับ 3 = คำสุภาพ (ไม่ใช้คำหยาบ)
- ซับ "ภาษาเดิม" (อังกฤษ/ฝรั่งเศส/เยอรมัน/สเปน/บราซิล/เม็กซิโก/อิตาลี/โปแลนด์/รัสเซีย/ญี่ปุ่น/เกาหลี/จีนตัวย่อ/จีนตัวเต็ม) เป็นของตัวเกมอยู่แล้ว ไม่ต้องโหลด

> สถานะตอนนี้เป็น **ชุด checkpoint**: เมนู 1,009 ข้อความ, ซับบทพูด 4,993 บรรทัด (แปลแล้ว 180 ตาราง + 25 บรรทัด global; ระยะนี้แปลเฉพาะ **ระดับ 1 คำหยาบเต็มที่** ส่วนระดับ 2/3 ของบรรทัดใหม่จะแปลภายหลัง) และซับเนื้อเรื่อง (story000) 270 บรรทัด × 3 ระดับ (50 ตาราง) ดูตัวเลขล่าสุดใน `packs/index.json` และ `packs/*/pack.json` (`coverage`)

## วิธีใช้ (ผู้เล่น)

1. เปิด LnwZaTH → ส่วน **ภาษา** เหนือปุ่ม PLAY
2. เลือก **ภาษาเมนู**: ไทย / อังกฤษ
3. เลือก **ภาษาซับ**: ตามภาษาในเกม / ไทย ระดับ 1 / 2 / 3
4. กด **โหลดภาษา** — LnwZaTH จะดาวน์โหลดแพ็กที่ต้องใช้จากคลังนี้ ตรวจขนาด + SHA-256 แล้วติดตั้งให้
5. กด **ลบแพ็กภาษา** เพื่อถอนคืนได้ทุกเมื่อ

รายละเอียดสิ่งที่ติดตั้งและถอนคืนดู [docs/install-uninstall.md](docs/install-uninstall.md)

## โครงสร้างคลัง

```
packs/index.json                 รายการแพ็กทั้งหมด + ขนาด + sha256 (ต้นทางที่ LnwZaTH อ่าน)
packs/th-menu/                   แพ็กเมนู/UI ไทย
  overlay.tsv                    ตาราง<TAB>แฮช<TAB>ข้อความไทย
  pack.json                      manifest (ชื่อ, ภาษา, ระดับ, เวอร์ชัน, hash, coverage)
packs/th-sub-l1/ l2/ l3/         แพ็กซับไทย 3 ระดับ (ฟอร์แมตเดียวกัน)
packs/th-story-l1/ l2/ l3/       แพ็กซับเนื้อเรื่อง (story000) ไทย 3 ระดับ (ฟอร์แมตเดียวกัน)
translation/menu_ui.tsv          ไฟล์แปลเมนู/UI (ต้นทางของ th-menu)
translation/subtitles_th.tsv     ไฟล์แปลซับ (L1<TAB>L2<TAB>L3 ต่อบรรทัด)
translation/story_th.tsv         ไฟล์แปลซับเนื้อเรื่อง story000 (L1<TAB>L2<TAB>L3 ต่อบรรทัด)
translation/glossary_menu.tsv    ศัพท์เมนู (อังกฤษ→ไทย)
translation/glossary_subs.tsv    บันไดน้ำเสียงสำหรับซับ (L1/L2/L3)
tools/lp-*.ps1                   เครื่องมือ (PowerShell 5.1, ASCII)
docs/                            เอกสารกำกับ
```

## วิธีใช้ (นักแปล / ผู้ดูแล)

ต้องมี: Windows PowerShell 5.1, ไฟล์ PO ของตัวเกม (ส่งออกด้วยเครื่องมือที่แยกต่างหาก), Vicerpf, ตัวเกมที่ติดตั้งแล้ว

```powershell
# 1) ดึงข้อความอังกฤษของคีย์ที่ต้องการออกมาเป็นชีทอ้างอิง (เก็บไว้ในเครื่อง อย่า commit)
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-export-ref.ps1 `
  -Po american.po -Tsv translation\subtitles_th.tsv -Out ref\subtitles_th.ref.tsv

# 2) แปลใน translation\*.tsv (ซับ: คอลัมน์ L1, L2, L3)

# 3) ตรวจคีย์/คอลัมน์/ตัวแปร এমন
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-check-keys.ps1 `
  -Po american.po -Tsv translation\menu_ui.tsv -Kind menu
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-check-keys.ps1 `
  -Po american.po -Tsv translation\subtitles_th.tsv -Kind subtitle

# 4) สร้าง PO ไทย (สำเนา) → import เป็น mod → ตรวจ mod (→ แพ็ก mod ถ้าต้องการ)
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-build-po.ps1 `
  -BasePo american.po -Overlay packs\th-menu\overlay.tsv -OutPo out\american_th_menu.po
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-import-mod.ps1 `
  -GameDir "<โฟลเดอร์เกม>" -Exe "<โฟลเดอร์เกม>\<ไฟล์ exe>" -Vicerpf "<path>\vicerpf.exe" `
  -Po out\american_th_menu.po -ModDir D:\tmp\lp-test\mod-menu

# 5) สร้างแพ็ก + อัปเดตดัชนี + ตรวจทั้งคลัง
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-make-pack.ps1 -Kind menu -Id th-menu `
  -Name 'Thai menu / UI' -Source translation\menu_ui.tsv -Version 0.2.0 -TotalStrings 36888
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-make-pack.ps1 -Kind subtitle -Id th-sub-l1 -Level 1 `
  -Name 'Thai subtitles L1 (original)' -Source translation\subtitles_th.tsv -Version 0.9.0 -TotalStrings 323915
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-make-pack.ps1 -Kind subtitle -Id th-story-l1 -Level 1 `
  -Name 'Thai story subtitles L1 (original)' -Source translation\story_th.tsv -Version 0.2.0 -TotalStrings 253811
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-verify.ps1

# 6) commit + push (raw.githubusercontent.com ให้บริการไฟล์จาก branch main)
```

ขั้นตอนเต็มและแผนแบ่งรอบแปลดู [docs/pipeline.md](docs/pipeline.md) · ฟอร์แมตไฟล์ดู [docs/manifest.md](docs/manifest.md)

## ข้อจำกัดที่ต้องรู้

- **ฟอนต์ไทยในเกม**: คลังฟอนต์ของตัวเกม (6 ชุด) ไม่มีอักษรไทย แต่ทดสอบแล้วว่าเพิ่ม glyph ไทยเข้าไปในฟอนต์เดิมได้ (Private Use Area + ฟอนต์ SIL OFL) และเกมแสดงข้อความไทยได้จริงในเมนูหยุดเกม — ไฟล์ฟอนต์/ archive ที่ build แล้วไม่เก็บในคลังนี้ (ดู [docs/fonts-and-limits.md](docs/fonts-and-limits.md))
- **mod loader**: การแก้ข้อความในเกมต้องประกอบ `data.rpf` ใหม่ (~481 MB) และใช้ mod loader ของเครื่องมือ Vicerpf — คลังนี้ไม่เก็บไฟล์นั้น
- **ข้อความเต็ม**: ข้อความซับทั้งเกมมี ~323,915 ข้อความ (1,114 ตาราง) + global 36,888 ป้าย + story000 อีก ~253,811 ข้อความ; ตอนนี้แปลแล้ว 4,993 ข้อความ (180 ตาราง + global 25) + story000 270 ข้อความ (50 ตาราง) ยังต้องแปลต่อเป็นรอบ ๆ (Launcher เลือกแพ็ก `th-sub-*` และ `th-story-*` ตามระดับซับที่เลือกให้อัตโนมัติแล้ว) — ระยะนี้แปลเพิ่มเฉพาะระดับ 1 (`th-sub-l1`) ส่วนระดับ 2/3 ของบรรทัดใหม่จะตามมาทีหลัง
- **ลิขสิทธิ์**: คลังนี้ไม่เก็บข้อความอังกฤษต้นฉบับ เก็บเฉพาะคำแปลที่ผูกกับคีย์แฮช ดู [docs/legal.md](docs/legal.md)

English version: [README.en.md](README.en.md)
