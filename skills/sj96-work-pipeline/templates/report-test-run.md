# Kiểm thử <build / phiên bản> — Báo cáo

<!-- Đặt tại docs/features/run-<slug>/report.md (pipeline Kiểm thử). verifier viết (+ automation-engineer cho phần tự động).
     verify --stage report kiểm: đủ mục ## dưới đây (đúng chữ), không còn <...>; Kết quả là bảng có cột PASS, FAIL, BLOCKED.
     Số liệu từ lượt chạy thật trên MỘT build; BLOCKED không phải PASS. Xoá comment này khi dùng. -->

## Build và môi trường
- **Build:** <phiên bản, commit, artifact — một build duy nhất cho cả lượt>
- **Môi trường:** <staging / URL / dữ liệu test>
- **Thiết bị / trình duyệt:** <Pixel 7 Android 14 (serial ...), Chrome 131>
- **Thời gian chạy:** <2026-12-01 09:00–11:30 +07:00>

## Phạm vi
- **Bộ scenario:** <`docs/features/<slug>/test-scenarios.md` TS-01..TS-80 · `specs/vi/**` tag `s1 | s2`>
- **Không chạy:** <scenario + lý do, hoặc "Không có">

## Kết quả
Theo Severity × Area (`sj96-test-design` mục 6).

| Severity | Area | Tổng | PASS | FAIL | BLOCKED |
|---|---|---|---|---|---|
| <s1> | <a1> | <12> | <12> | <0> | <0> |
| <s1> | <a2> | <8> | <7> | <1> | <0> |
| **Tổng** | | <80> | <76> | <2> | <2> |

- **Báo cáo gốc:** <`reports/json-report/result.json`, `reports/html-report/index.html`>

## Lỗi
Mỗi FAIL một dòng; lỗi mới → ticket hoặc hạng mục pipeline Sửa lỗi (planner thêm vào `docs/work-plan.md`).

| # | Scenario | Mức | Hiện tượng (output thật) | Ticket / hạng mục |
|---|---|---|---|---|
| 1 | <TS-14 · ts-14> | <S2> | <số dư hiển thị 0 khi API trả 200 — screenshot `reports/ts-14.png`> | <JIRA-130 / W9 `bug-balance-zero`> |

- **BLOCKED:** <scenario + cần gì (thiết bị, dữ liệu, quyền)>

## Đề xuất go/no-go
- **Đề xuất:** <Go | No-go | Go có điều kiện> — <lý do: FAIL S1/S2 còn mở, BLOCKED vùng a1, ...>
- **Rủi ro còn lại:** <phần chưa kiểm được và vì sao>
