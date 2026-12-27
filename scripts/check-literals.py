#!/usr/bin/env python3
"""tDesKit – chặn lỗi vỡ chữ kiểu "â¸" (FPC 3.2.2).

Chữ có dấu / ký hiệu (·, …, ▸, °) viết thẳng trong mã Pascal mà gặp kiểu UTF8String / UnicodeString – ví dụ ghép với
TJSONObject.Get(...) (trả về TJSONStringType = UTF8String) hay đưa vào TJSONObject.Add('k', '…') – thì trình biên dịch tự đổi
chuỗi đó theo bảng mã Latin-1 lúc biên dịch → hiện "Ã­t mÃ¢y", "â¸". Ghép với `string` thường thì đúng.
Cách viết đúng: gán kết quả JSON vào biến `string` trước rồi mới ghép, hoặc dùng _('…') / hằng `string`.
Không dùng {$codepage utf8}: thử thực tế còn làm hỏng cả phép ghép với `string`.

Chạy: python3 scripts/check-literals.py (CI chạy cùng bước Bản dịch). Bỏ qua một dòng: thêm {literal-ok} cuối dòng.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
LIT = re.compile(r"'(?:[^']|'')*'")
RISKY = re.compile(r"\.Get\(|\.AsString\b|\.AsUnicodeString\b|\bUTF8String\b|\bUnicodeString\b|\bWideString\b|"
                   r"\bUTF8Decode\b|\bTJSONStringType\b|\bJSONStr\b|\.Strings\[|\.Add\(\s*'[^']*'\s*,")

bad = []
for f in sorted((ROOT / 'src').glob('*.pas')) + sorted(ROOT.glob('*.lpr')):
    # tkit_*.pas: lõi chung chép Y NGUYÊN từ tFolderAudit (bản gốc) – không sửa ở đây, kiểm / sửa ở bản gốc
    if f.name.startswith('tkit_'):
        continue
    for no, line in enumerate(f.read_text(encoding='utf-8').splitlines(), 1):
        code = line.split('//', 1)[0]
        if '{literal-ok}' in line:
            continue
        # chuỗi trong _('…') đi qua bảng dịch (trả về string lúc chạy) – an toàn
        plain = [m.group(0) for m in LIT.finditer(code)
                 if any(ord(c) > 127 for c in m.group(0)) and not code[:m.start()].rstrip().endswith('_(')]
        if plain and RISKY.search(code):
            bad.append(f'{f.relative_to(ROOT)}:{no}: {line.strip()}')

if bad:
    print('Chữ có dấu viết thẳng gặp UTF8String / JSON trên cùng dòng – dễ vỡ chữ (xem đầu scripts/check-literals.py):')
    print('\n'.join('  ' + b for b in bad))
    sys.exit(1)
print('check-literals OK')
