# Pipeline: UI từ thiết kế

Dùng khi dựng giao diện từ thiết kế **đã có** (Figma, ảnh, URL mẫu) — logic/API đã có hoặc thay đổi chủ yếu là giao diện.

| Không dùng khi | Dùng |
|---|---|
| cùng lúc thêm hành vi, API, dữ liệu mới | Feature (`Đổi UI/UX: Có`) |
| chưa có thiết kế, cần tạo thiết kế | Thiết kế UI/UX |
| màn đã có lệch so với thiết kế đã duyệt | Sửa lỗi |

Hồ sơ: `docs/features/ui-<slug>/` — cùng bộ file, cùng `pipeline-check` như Feature; `analysis.md` mục 2 ghi `Pipeline: UI từ thiết kế`, `Đổi UI/UX: Có`.

| # | Bước | Khác Feature ở đâu |
|---|---|---|
| 1 | Phân tích | **Nguồn**: Figma (file, frame, node id, phiên bản/ngày), ảnh, URL. **Trích** (ui-ux-engineer ∥ analyst): danh sách màn/thành phần; **token** (màu, chữ, khoảng cách, bo góc, bóng) → ánh xạ vào token có sẵn trong code, token mới ghi riêng; **trạng thái**: mặc định, hover/pressed/focus/disabled, **trống, đang tải, lỗi**, mất mạng, không có quyền; breakpoint; nội dung + i18n; tài sản (icon/ảnh, định dạng, kích thước). Thiết kế thiếu trạng thái/breakpoint → câu hỏi kèm phương án, không tự chế |
| 2 | Output | Màn/thành phần + trạng thái + breakpoint giao lần này |
| 3 | Cấu trúc + ảnh hưởng | Tìm component có sẵn bằng công cụ trước khi tạo mới; token qua biến/theme, không hardcode giá trị; nơi đặt file theo `docs/conventions.md`. Mức ảnh hưởng hệ thống không bắt buộc |
| 4 | Acceptance 🔒 | **So screenshot** với thiết kế theo **ngưỡng user chốt** (vd sai khác pixel ≤ 1%, lệch vị trí ≤ 2 px, ΔE màu ≤ 2) ở từng breakpoint (vd 360, 768, 1440) — snapshot test (vd Playwright `toHaveScreenshot`); mỗi trạng thái **trống / đang tải / lỗi** một scenario; **responsive**: không tràn ngang, không cắt chữ; **a11y**: axe 0 lỗi critical/serious, tương phản WCAG 2.2 AA, vùng chạm ≥ 44 pt/48 dp, thứ tự focus và nhãn cho screen reader; nội dung khớp từng chữ |
| 5 | Break task | Theo màn (lát cắt dọc: mỗi task một màn chạy được với đủ trạng thái); component dùng chung đứng trước màn dùng nó |
| — | **Checkpoint** | Bảng trích (token, trạng thái, breakpoint) + ngưỡng so screenshot + acceptance + task → user xác nhận → `freeze` |
| 6–8 | Triển khai, kiểm thử, release | Như Feature; ảnh baseline screenshot lấy từ thiết kế (export Figma) hoặc bản dựng đã được user duyệt — ghi nguồn; `CHANGELOG.md` `### Added`/`### Changed` |

Không làm: tự chế trạng thái/breakpoint thiết kế không có; hardcode màu/px thay vì token; nới ngưỡng so screenshot hoặc cập nhật ảnh baseline để PASS (chỉ khi thiết kế đổi và user quyết); thêm hành vi/API ngoài phạm vi (→ Feature).

**Review và kế hoạch tổng:** `Pipeline: UI từ thiết kế`. Trước checkpoint: `ui-ux-engineer`, `tech-lead`, `qc-manager` (+ `technical-consultant` khi thư viện UI mới) rồi `reviewer-plan`; trước khi báo xong: `reviewer-done` (khuyến nghị `ui-ux-engineer` review kết quả trên thiết bị/trình duyệt). Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng UI từ thiết kế của bảng "Giao việc theo pipeline".
