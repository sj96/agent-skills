# <Tên project> — Sổ nợ kỹ thuật

> Mọi vi phạm S1–S3 chưa sửa ngay nằm ở đây (mức độ: skill `sj96-project-init` → `standards/severity.md`). S4 không ghi ở đây.
> S1 phải `done` ngay — `pipeline-check lint` FAIL nếu còn S1 chưa xong. S2/S3 cần Xử lý (task/ticket) + Hạn; quá hạn → WARN.
> Trạng thái: `open` · `doing` · `done`. Dòng `done` giữ lại để truy vết (ghi commit/feature đã sửa ở cột Xử lý).

| ID | Mức | Rule | Vị trí | Mô tả | Xử lý | Hạn | Trạng thái |
|---|---|---|---|---|---|---|---|
| D1 | S2 | CODE-01 | `src/core/http/client.ts:42` | nuốt exception khi timeout | T3 của feature `payment-retry` | 2026-12-15 | open |
