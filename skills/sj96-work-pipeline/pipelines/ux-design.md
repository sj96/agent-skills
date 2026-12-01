# Pipeline: Thiết kế UI/UX

Dùng khi **chưa có thiết kế** và output là thiết kế: luồng, màn hình, trạng thái, nội dung — để PO/user duyệt trước khi code.

| Không dùng khi | Dùng |
|---|---|
| đã có thiết kế, cần dựng giao diện | UI từ thiết kế |
| đánh giá UX của màn/PR đã có | Review (phạm vi UX, `ui-ux-engineer`) |
| thiết kế hệ thống/kiến trúc | Tài liệu (ADR) hoặc Spike |

Hồ sơ: `docs/features/ux-<slug>/` — cùng bộ file, cùng `pipeline-check` như Feature; `analysis.md` mục 2 ghi `Pipeline: Thiết kế UI/UX`, `Đổi UI/UX: Có`. **Đầu ra** ở `docs/design/<slug>/`: `spec.md` (template `templates/design-spec.md`: luồng, bảng trạng thái màn hình, token, nội dung, wireframe ASCII/ảnh) + `prototype/index.html` (HTML tĩnh bấm thử được, đủ trạng thái).

| # | Bước | Khác Feature ở đâu |
|---|---|---|
| 1 | Phân tích | Người dùng 3.1–3.5 quan sát thật (app hiện có qua ARTEMIS/trình duyệt, ticket, analytics, sản phẩm tương tự); mục 6 ghi `Không áp dụng — output là thiết kế, không viết code sản phẩm` |
| 2 | Output | Luồng + màn × trạng thái + nền tảng/kích thước màn; ai duyệt thiết kế |
| 3 | Cấu trúc base | Danh sách màn × trạng thái (mặc định, trống, đang tải, lỗi, mất mạng, không có quyền); token dùng lại từ design system/Figma có sẵn, token mới ghi lý do; wireframe phác luồng chính |
| 4 | Acceptance 🔒 | Scenario loại `review` từ góc nhìn **người dùng thử prototype** (vd "Chủ ví mở prototype ở 390×844, từ Home thấy số dư sau 1 thao tác; ở trạng thái lỗi thấy nút Thử lại"); checklist: mỗi màn đủ trạng thái trong spec, tương phản WCAG 2.2 AA, vùng chạm ≥ 44 pt/48 dp, prototype mở được không cần mạng, không lỗi console, link nội bộ hợp lệ; lint `docs`, `links` |
| 5 | Break task | Theo luồng/màn; mỗi task: phần `spec.md` + màn trong prototype |
| — | **Checkpoint** | Acceptance + task → user xác nhận → `freeze` |
| 6 | Thiết kế | `ui-ux-engineer` viết `docs/design/<slug>/spec.md` + `prototype/index.html` (HTML/CSS/JS tĩnh, không bước build, dữ liệu giả, không gọi API thật; trạng thái chọn bằng `#<trạng thái>` hoặc công tắc). `ui-ux-engineer` ghi changelog vào `changelog/T<n>.md` của task (như agent triển khai) |
| 7 | Kiểm | `pipeline-check lint`; `verifier` mở prototype trên trình duyệt ở từng kích thước, đi qua từng scenario review |
| 8 | Bàn giao | User/PO duyệt; `planner` thêm hạng mục UI từ thiết kế / Feature dùng `docs/design/<slug>/` làm nguồn |

Không làm: viết code sản phẩm; prototype gọi API/dữ liệu thật; tự chọn giữa các phương án UX ngang nhau (đưa phương án kèm khuyến nghị cho user); bỏ trạng thái lỗi/trống/đang tải.

**Review và kế hoạch tổng:** `Pipeline: Thiết kế UI/UX`. Trước checkpoint: `ui-ux-engineer` (phiên khác phiên đang thiết kế), `tech-lead` (khả thi khi triển khai: component có sẵn, dữ liệu, API) và `qc-manager` (kiểm thử được: trạng thái, lỗi, dữ liệu biên) — script bắt buộc cả ba — rồi `reviewer-plan`; trước khi báo xong: `reviewer-done`. Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Thiết kế UI/UX của bảng "Giao việc theo pipeline".
