# S5 — Gauge bỏ dấu `\` trong tham số và ô bảng

- **Trạng thái:** active
- **Gặp:** 1 lần · lần cuối 2026-11-29
- **Bước sai gốc:** Kiểm thử
- **Nguyên nhân:** Gauge 1.6 xử lý escape trong tham số `"..."` và ô bảng: `\.` và cả `\\.` đều thành `.`, `\d` thành `d`; phải viết `\\\\` mới ra một `\`. Regex `^qa\.[a-z]+@example\.com$` thành `^qa.[a-z]+@example.com$` — vẫn PASS nên lỗi bị che (kiểm tra lỏng hơn dự định).
- **Cách phòng:** Regex trong spec không dùng `\`: `[0-9]` thay `\d`, `[.]` thay `\.`, `[ ]` thay `\s`. Dấu `|` trong ô bảng viết `\|` (Gauge xử lý đúng). Kiểm regex mới bằng một giá trị phải KHÔNG khớp.
- **Nguồn:** workflow (repo bộ skill) — kiểm chứng thư viện step core, 2026-11-29
