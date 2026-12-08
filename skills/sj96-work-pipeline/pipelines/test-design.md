# Pipeline: Thiết kế test

Dùng khi output là **test scenario** hoặc **test plan** (cho feature, module, bộ regression, epic). Chi tiết kỹ thuật: skill `sj96-test-design`.
Output: `docs/features/<slug>/test-scenarios.md`, `docs/tests/<module>/test-scenarios.md` hoặc `docs/tests/<phạm vi>/test-plan.md`; scenario tự động hoá viết thẳng thành spec Gauge (skill `sj96-gauge-automation`).
Không dùng `acceptance.md`: chính tài liệu test là output, cổng chất lượng là `verify-tests` + user duyệt.
Hồ sơ làm việc: **luôn** mở `docs/features/test-<slug>/` (kể cả khi output nằm ở `docs/tests/`) — chứa `reviews/` (vd `reviews/qc-manager.md`, vùng `reviews` mà `qc-manager` ghi được) và `analysis.md` khi cần.

| # | Bước | Làm gì | Gate |
|---|---|---|---|
| 1 | Test basis | Yêu cầu (analysis/Jira/Figma), mục "Lesson áp dụng" hoặc tra knowledge 1 lần, debt, bug cũ; scenario hiện có của vùng (giữ/cập nhật/loại bỏ/gộp-tách) | |
| 2 | Người dùng output | Ai chạy (QA tay, agent automation), ai duyệt | |
| 3 | Điều cần kiểm + kỹ thuật | Bảng độ phủ (mục 1) + phân tích kỹ thuật (mục 2) | **Checkpoint**: bảng độ phủ đủ chưa |
| 4 | Viết scenario | Chi tiết từng bước; scenario tự động hoá → spec Gauge ngay (`specs/<nhóm>/<tính năng>/...`, tag `ts-<n>` + tag tính năng). Chia theo module ∥ khi lớn: mỗi `qc-engineer` một file module + một dải TS-id riêng do điều phối viên cấp (vd module A `TS-01`–`TS-39`, module B `TS-40`–`TS-79`) — không chung file, không trùng ID | |
| 5 | Kiểm | `pipeline-check verify-tests <file> --analysis <analysis.md>` + `pipeline-check lint` (quy tắc spec) PASS | máy |
| 6 | Duyệt | Trình bày số scenario theo Severity × Area/kỹ thuật/kênh, phần chưa phủ và lý do | **Checkpoint**: user duyệt |
| 7 | Ghi lại | Không có `tasks.md` (không T-id) nên không dùng changelog của feature: điều phối viên ghi `CHANGELOG.md` của project từ báo cáo của `qc-engineer` — mỗi file tạo/sửa/xoá một dòng (scenario sửa/xoá: Vì sao = R-/BR-/TS- hoặc `user quyết định <ngày>`) | |

Test plan: theo `sj96-test-design/templates/test-plan.md`, cùng hai checkpoint (rủi ro → chiến lược; bản cuối).

**Review:** một phiên `reviewer` · lăng kính `qc-manager` review bảng độ phủ và bộ scenario trước checkpoint chốt, ghi `docs/features/test-<slug>/reviews/qc-manager.md`; hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Thiết kế test của bảng "Giao việc theo pipeline".
