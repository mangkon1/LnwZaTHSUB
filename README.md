# LnwZaTHSUB — แพ็กภาษาไทยสำหรับ LnwZaTH

คลังข้อมูลนี้เก็บ **แพ็กภาษาไทย** สำหรับโปรแกรม LnwZaTH (ตัวเรียกเกม) และเครื่องมือแปล/ตรวจ/แพ็ก
ข้อความในคลังนี้มีเฉพาะ **คีย์ (ตาราง + แฮช) และข้อความไทย** ไม่มีข้อความต้นฉบับภาษาอังกฤษของตัวเกม

- ภาษาเมนู/UI: **ไทย** (`th-menu`) — คำสั้น ๆ ที่ใช้กันทั่วไป เข้าใจง่าย
- ภาษาซับ/บทพูด: **ไทย** (`th-sub-l1` + `th-story-l1`) — ใช้ระดับเดียว (L1) เป็นโทนต้นฉบับ คำหยาบเต็มที่ตามอารมณ์ตัวละคร (ไม่มี L2/L3 แล้ว)
- ซับ "ภาษาเดิม" (อังกฤษ/ฝรั่งเศส/เยอรมัน/สเปน/บราซิล/เม็กซิโก/อิตาลี/โปแลนด์/รัสเซีย/ญี่ปุ่น/เกาหลี/จีนตัวย่อ/จีนตัวเต็ม) เป็นของตัวเกมอยู่แล้ว ไม่ต้องโหลด

> สถานะตอนนี้แปลครบ **100% ของข้อความที่แปลได้** แล้ว: เมนู/UI **36,027** แถว, ซับ/บทพูด **321,042** แถว และซับเนื้อเรื่อง story000 **249,738** แถว (ทุกแถวมีอักษรไทย, nonThai=0; ดูตัวเลขล่าสุดใน `packs/index.json` และ `packs/*/pack.json`) ข้อมูลตั้งต้นแปลงจาก mod ภาษาไทย (GT6 Thai Mod v2.3) 558,502 แถว แล้วเติมส่วนที่เหลือด้วย translation memory, โมเดลแปลไทยท้องถิ่น และการแก้มือ รายการที่ไม่ใช่ข้อความแปล (control/markup token, ตัวเลข/ชื่อติดต่อ, handle บางส่วน) และคีย์ว่าง/ตั้งชื่อไม่ได้ (menu 861, sub 2,873, story 4,073 รายการ) คงไว้ตามเดิมและไม่นับใน coverage

## วิธีใช้ (ผู้เล่น)

1. เปิด LnwZaTH → ส่วน **ภาษา** เหนือปุ่ม PLAY
2. เลือก **ภาษาเมนู**: ไทย / อังกฤษ
3. เลือก **ภาษาซับ**: ตามภาษาในเกม / ไทย
4. กด **โหลดภาษา** — LnwZaTH จะดาวน์โหลดแพ็กที่ต้องใช้ (`th-menu`, `th-sub-l1`, `th-story-l1`) และมอด `th-mod` (ตัวโหลด + ฟอนต์ไทย + ตารางข้อความ) ตรวจขนาด + SHA-256 แล้วติดตั้งให้อัตโนมัติ — `th-mod` จะถูกวางไว้ที่ `<LnwZaTH>\mods\` พร้อมเล่นได้ทันที
5. กด **ลบแพ็กภาษา** เพื่อถอนคืนได้ทุกเมื่อ (ลบแพ็กและไฟล์ `th-mod` ที่ติดตั้งไว้ โดยไม่แตะไฟล์เกมหรือม็อดอื่น)

รายละเอียดสิ่งที่ติดตั้งและถอนคืนดู [docs/install-uninstall.md](docs/install-uninstall.md)

## โครงสร้างคลัง

```
packs/index.json                 รายการแพ็กทั้งหมด + ขนาด + sha256 (ต้นทางที่ LnwZaTH อ่าน)
packs/th-menu/                   แพ็กเมนู/UI ไทย
  overlay.tsv                    ตาราง<TAB>แฮช<TAB>ข้อความไทย
  pack.json                      manifest (ชื่อ, ภาษา, ระดับ, เวอร์ชัน, hash, coverage)
packs/th-sub-l1/                 แพ็กซับไทย (L1 เท่านั้น)
packs/th-story-l1/               แพ็กซับเนื้อเรื่อง (story000) ไทย (L1 เท่านั้น)
packs/th-mod/                    มอดภาษาไทยสำหรับในเกม (loader + ฟอนต์ไทย + gta6_thai_strings.tsv)
translation/menu_ui.tsv          ไฟล์แปลเมนู/UI (ต้นทางของ th-menu)
translation/subtitles_th.tsv     ไฟล์แปลซับ (ตาราง<TAB>แฮช<TAB>ไทย)
translation/story_th.tsv         ไฟล์แปลซับเนื้อเรื่อง story000 (ตาราง<TAB>แฮช<TAB>ไทย)
translation/glossary_menu.tsv    ศัพท์เมนู (อังกฤษ→ไทย)
translation/glossary_subs.tsv    ศัพท์ซับ (อังกฤษ→ไทย + หมายเหตุ)
tools/lp-*.ps1                   เครื่องมือ (PowerShell 5.1, ASCII)
docs/                            เอกสารกำกับ
```

## วิธีใช้ (นักแปล / ผู้ดูแล)

ต้องมี: Windows PowerShell 5.1, ไฟล์ PO ของตัวเกม (ส่งออกด้วยเครื่องมือที่แยกต่างหาก), Vicerpf, ตัวเกมที่ติดตั้งแล้ว

```powershell
# 1) ดึงข้อความอังกฤษของคีย์ที่ต้องการออกมาเป็นชีทอ้างอิง (เก็บไว้ในเครื่อง อย่า commit)
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-export-ref.ps1 `
  -Po american.po -Tsv translation\subtitles_th.tsv -Out ref\subtitles_th.ref.tsv

# 2) แปลใน translation\*.tsv (ทุกไฟล์มี 3 คอลัมน์: ตาราง, แฮช, ข้อความไทย; L1 เท่านั้น)

# 3) ตรวจคีย์/คอลัมน์/ตัวแปร
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-check-keys.ps1 `
  -Po american.po -Tsv translation\menu_ui.tsv -Kind menu
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-check-keys.ps1 `
  -Po american.po -Tsv translation\subtitles_th.tsv -Kind subtitle

# 4) สร้าง PO ไทย (สำเนา) → import เป็น mod → ตรวจ mod (→ แพ็ก mod ถ้าต้องการ)
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-build-po.ps1 `
  -BasePo american.po -Overlay packs\th-menu\overlay.tsv -OutPo out\american_th_menu.po
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-build-po.ps1 `
  -BasePo american.po -Source translation\subtitles_th.tsv -OutPo out\american_th_sub.po
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-import-mod.ps1 `
  -GameDir "<โฟลเดอร์เกม>" -Exe "<โฟลเดอร์เกม>\<ไฟล์ exe>" -Vicerpf "<path>\vicerpf.exe" `
  -Po out\american_th_menu.po -ModDir D:\tmp\lp-test\mod-menu

# 5) สร้างแพ็ก + อัปเดตดัชนี + ตรวจทั้งคลัง
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-make-pack.ps1 -Kind menu -Id th-menu `
  -Name 'Thai menu / UI' -Source translation\menu_ui.tsv -Version 0.4.0 -TotalStrings 36888
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-make-pack.ps1 -Kind subtitle -Id th-sub-l1 `
  -Name 'Thai subtitles' -Source translation\subtitles_th.tsv -Version 0.12.0 -TotalStrings 323915
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-make-pack.ps1 -Kind subtitle -Id th-story-l1 `
  -Name 'Thai story subtitles' -Source translation\story_th.tsv -Version 0.4.0 -TotalStrings 253811
powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-verify.ps1

# 6) commit + push (raw.githubusercontent.com ให้บริการไฟล์จาก branch main)
```

ขั้นตอนเต็มและแผนแบ่งรอบแปลดู [docs/pipeline.md](docs/pipeline.md) · ฟอร์แมตไฟล์ดู [docs/manifest.md](docs/manifest.md)

## ข้อจำกัดที่ต้องรู้

- **ฟอนต์ไทยในเกม**: คลังฟอนต์ของตัวเกม (6 ชุด) ไม่มีอักษรไทย แต่ทดสอบแล้วว่าเพิ่ม glyph ไทยเข้าไปในฟอนต์เดิมได้ (Private Use Area + ฟอนต์ SIL OFL) และเกมแสดงข้อความไทยได้จริงในเมนูหยุดเกม — ไฟล์ฟอนต์/ archive ที่ build แล้วไม่เก็บในคลังนี้ (ดู [docs/fonts-and-limits.md](docs/fonts-and-limits.md))
- **mod loader**: ไม่ต้องแก้ `data.rpf` ของเกมแล้ว — LnwZaTH ติดตั้ง `th-mod` (loader + ฟอนต์ไทย + `gta6_thai_strings.tsv` ที่สร้างจาก `translation/*.tsv`) ลง `<LnwZaTH>\mods\` อัตโนมัติเมื่อกด **โหลดภาษา**; เกมจะเห็นเมนู/UI/ซับไทยทันทีโดยไฟล์เกมไม่ถูกแก้
- **ข้อความเต็ม**: ครอบคลุมข้อความที่แปลได้ทั้งหมดแล้ว — เมนู/UI 36,027, ซับ/บทพูด 321,042 (รวม global) และ story000 249,738; ไม่มีข้อความบรรยายเหลืออยู่ รายการคงเหลือเป็น markup/control token, ข้อมูลติดต่อ/ชื่อผู้ใช้ และคีย์ว่างหรือตั้งชื่อไม่ได้ซึ่งไม่ใช่ข้อความแปล (ดู [docs/pipeline.md](docs/pipeline.md))
- **ลิขสิทธิ์**: คลังนี้ไม่เก็บข้อความอังกฤษต้นฉบับ เก็บเฉพาะคำแปลที่ผูกกับคีย์แฮช ดู [docs/legal.md](docs/legal.md)

English version: [README.en.md](README.en.md)
