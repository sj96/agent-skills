# Pipeline: Kiểm thử

Dùng khi chạy bộ test **có sẵn** trên **một build** (regression, smoke, hỗ trợ UAT) và báo cáo kết quả — không viết scenario mới, không sửa code.

| Không dùng khi | Dùng |
|---|---|
| viết scenario/test plan mới | Thiết kế test |
| tự động hoá scenario, sửa suite hỏng | Automation |
| kiểm trong một hồ sơ đang triển khai | bước 7 của hồ sơ đó |
| regression trước khi phát hành | mục Regression của Release (có thể dùng lại report `run-`) |

Hồ sơ nhẹ (loại B): `docs/features/run-<slug>/` (vd `run-2.4.0-rc1`) — `analysis.md` mục 1–3 (`Pipeline: Kiểm thử`; mục 3 = ai đọc: QA lead, PO — quyết định go/no-go), `report.md` (template `templates/report-test-run.md`), `reviews/reviewer-done.md`; hạng mục trong `docs/work-plan.md`. Không acceptance, không `freeze`. Kiểm: `pipeline-check verify <feature> --stage report`.

| # | Bước | Làm gì | Ai |
|---|---|---|---|
| 1 | Chốt lượt chạy | **Một build** (phiên bản, commit, artifact), môi trường, thiết bị/trình duyệt (nhiều thiết bị → hỏi user), bộ scenario (file, tag, severity) → **checkpoint** | điều phối viên |
| 2 | Chạy | Scenario thủ công + Gauge theo tag; mỗi thiết bị một agent; FAIL chạy lại tối đa 2 lần để phân loại flaky — flaky vẫn ghi FAIL kèm ghi chú; mỗi kết quả có bằng chứng (output, screenshot, báo cáo JSON) | `verifier` ∥ `qc-engineer` |
| 3 | Thống kê | Bảng Severity × Area với cột `PASS`, `FAIL`, `BLOCKED` (`sj96-test-design` mục 6); BLOCKED ghi cần gì | `verifier` |
| 4 | Lỗi | Mỗi FAIL: scenario, output thật, mức S1–S4 → ticket (điều phối viên tạo khi user đồng ý) hoặc hạng mục pipeline Sửa lỗi (`analyst` thêm vào `docs/work-plan.md`) | `verifier`, `analyst` |
| 5 | Đề xuất | Go / No-go / Go có điều kiện, lý do, rủi ro còn lại → `report.md` | `verifier` |
| 6 | Cổng | `reviewer-done` ĐẠT → `verify --stage report` → báo user | `reviewer` |

Không làm: đổi build giữa lượt (build mới = lượt mới); sửa code/scenario/spec để PASS; tính BLOCKED là PASS; chạy test tải hoặc phá dữ liệu môi trường dùng chung; tạo ticket ngoài khi user chưa đồng ý.

**Review:** `reviewer-done` (số liệu khớp báo cáo gốc, mỗi FAIL có hạng mục/ticket, đề xuất khớp số liệu). Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Kiểm thử của bảng "Pipeline báo cáo (loại B)".
