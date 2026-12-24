# tools/ — เครื่องมือแพ็กภาษา (PowerShell 5.1, ASCII)

| สคริปต์ | หน้าที่ |
|---|---|
| `lp-lib.ps1` | ฟังก์ชันร่วม: อ่าน/เขียน TSV, อ่าน PO, hash, สร้าง `packs\index.json` |
| `lp-export-ref.ps1` | สร้างชีทอ้างอิง `table / hash / อังกฤษ / ไทย` สำหรับนักแปล (output มีข้อความเกม ห้าม commit) |
| `lp-worklist.ps1` | ดึงคีย์ที่ยังไม่ได้แปลจากไฟล์ JSON อังกฤษที่ export ไว้ → `table / hash / อังกฤษ` (output มีข้อความเกม ห้าม commit) |
| `lp-check-keys.ps1` | ตรวจ TSV กับ PO: คีย์มีจริง, 3 คอลัมน์, ข้อความไทยไม่ว่าง, ตัวแปรตรง, msgstr บรรทัดเดียว |
| `lp-check-story.ps1` | ตรวจ TSV ของ story000 กับไฟล์ JSON อังกฤษในเครื่อง: คีย์มีจริง, ข้อความไทยช่องเดียวไม่ว่าง/มีอักษรไทย, โทเคน `~...~` (regex กว้าง `~[^~\s]{1,40}~`), `{...}`, `$name` ตรงกับต้นฉบับ |
| `lp-build-po.ps1` | สร้าง PO ใหม่ที่มีข้อความไทยใน `msgstr` (จาก overlay หรือ TSV; ไม่มีระดับ) |
| `lp-import-mod.ps1` | เรียก vicerpf: `lang import` → `mod check` → (ถ้าระบุ) `mod pack` ลงโฟลเดอร์เป้าหมายเท่านั้น |
| `lp-make-pack.ps1` | สร้าง `packs\<id>\overlay.tsv` + `pack.json` และอัปเดต `packs\index.json` |
| `lp-verify.ps1` | ตรวจทั้งคลัง: hash/ขนาด/จำนวนแถว/id/kind/level (0=menu/mod, 1=subtitle)/containsOriginalText/มีอักษรไทยในซับ และไฟล์/แฮชของแพ็ก `th-mod` (kind=mod) |

ตัวอย่างการเรียกดูใน `docs/pipeline.md` และหัวไฟล์ของแต่ละสคริปต์
ข้อควรระวัง: สคริปต์ทั้งหมดเป็น ASCII ล้วน (ไม่ใส่ BOM) — ถ้าแก้แล้วมีอักษรไทยต้องบันทึกเป็น UTF-8 with BOM
