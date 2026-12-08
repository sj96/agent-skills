# Pipeline: Automation

Dùng khi tự động hoá test scenario **đã có** (trong `test-scenarios.md`, Jira, tài liệu QA) hoặc sửa suite Gauge hỏng/flaky — không kèm thay đổi sản phẩm. Viết test cho feature mới thì nằm trong pipeline Feature (bước 4), không dùng pipeline này.
Hồ sơ: `docs/features/auto-<tính năng>/`, `analysis.md` mục 2 ghi `Tính năng: <tính năng>` (= thư mục spec = tag) — cùng bộ file, cùng `pipeline-check` như Feature. Skill: `sj96-gauge-automation` + lớp `sj96-api-testing` / `sj96-web-automation` / `sj96-mobile-automation`.

| # | Bước | Khác Feature ở đâu |
|---|---|---|
| 1 | Phân tích | Người dùng (mục 3): ai chạy suite (QA, dev, CI), ai đọc kết quả, họ cần gì (chạy một lệnh, báo cáo đọc được, thời gian chạy tối đa); 3.3 = hôm nay họ kiểm các scenario này thế nào (làm tay bao nhiêu bước, mất bao lâu); 3.4 = chạy lệnh nào, đọc kết quả ở đâu; R-id = scenario nguồn cần tự động hoá (ID gốc); mục 6.0 đọc code base gồm app (màn hình/API cần test) và suite Gauge hiện có (`pipeline-check steps`, thư viện core, spec của vùng); 6.1–6.3 Hiện tại → Theo yêu cầu: kiến trúc suite (lớp api/web/mobile, thư viện core), hệ thống (môi trường, thiết bị — nhiều thiết bị → hỏi user, dữ liệu test, tài khoản), logic (dữ liệu sinh, chờ, dọn) |
| 2 | Output | Suite chạy ở đâu (local, CI, farm), ai chạy, báo cáo cho ai → **checkpoint** |
| 3 | Cấu trúc + khám phá | Thư mục `specs/<nhóm>/<tính năng>/`, thư viện core có chưa; khám phá app (ARTEMIS / claude-in-chrome / OpenAPI) ghi `docs/features/<slug>/exploration-<kênh>.md`; tra `pipeline-check steps --grep` để dùng lại step |
| 4 | Acceptance 🔒 | Mỗi scenario nguồn = 1 scenario `Cách verify: gauge` trỏ spec; viết spec ngay, expected lấy **nguyên** từ scenario nguồn (sai/mơ hồ → hỏi user, không tự sửa) |
| 5 | Break task | Theo màn/endpoint; task đầu dựng nền (session, client, page/screen object) nếu chưa có |
| — | **Checkpoint** | Danh sách scenario + kết quả khám phá → user xác nhận → `freeze` |
| 6 | Viết step implementation | Locator động trước, toạ độ % dự phòng (mobile); không sửa spec đã đóng băng |
| 7 | Chạy thật | PASS 3 lần liên tiếp; báo cáo JSON Gauge cho `verify --stage done` |
| 8 | Release | `CHANGELOG.md` (điều phối viên); `qc-engineer` cập nhật scenario nguồn trỏ sang spec (`Tự động hoá: gauge ...` trong `test-scenarios.md`, Vì sao = TS-id nguồn). Nguồn là `acceptance.md` đã đóng băng của feature khác → **không sửa**: truy vết scenario nguồn → spec đã nằm ở `acceptance.md` của hồ sơ automation (field Nguồn + Cách verify) |

**Sửa suite hỏng/flaky:** R-id = scenario đang FAIL/flaky; tìm gốc (app đổi, locator, dữ liệu, thời gian chờ, môi trường). App đổi hành vi theo yêu cầu mới → cập nhật spec theo R-/BR- mới hoặc quyết định của user; app đổi mà không có yêu cầu → đó là bug của app, báo user, không sửa spec cho khớp.

**Review và kế hoạch tổng:** `analysis.md` mục 2 ghi `Pipeline: Automation`, mục 6.4 được ghi `Không áp dụng — <lý do>` khi không đổi kiến trúc app. Trước checkpoint: `reviewer` · lăng kính `tech-lead`, `qc-manager` rồi `reviewer-plan`; trước khi báo xong: `reviewer-done`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Automation của bảng "Giao việc theo pipeline".
