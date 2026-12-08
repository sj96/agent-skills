# Pipeline: Gỡ tính năng

Dùng khi gỡ một tính năng/API/endpoint/màn hình **đang có hoặc có thể có người dùng** theo quyết định sản phẩm.

| Không dùng khi | Dùng |
|---|---|
| code/file/dependency chết — công cụ `unused` + tìm tham chiếu chứng minh không ai dùng | Dọn dẹp |
| thay bằng bản mới | Feature (bản mới) → Gỡ tính năng (bản cũ) khi bản mới đã chạy |
| tắt tạm do sự cố | Sự cố (giảm nhẹ) |

Hồ sơ: `docs/features/rm-<slug>/` — cùng bộ file, cùng `pipeline-check` như Feature; `analysis.md` mục 2 ghi `Pipeline: Gỡ tính năng`.

| # | Bước | Khác Feature ở đâu |
|---|---|---|
| 1 | Phân tích | **Ai đang dùng — số đo**: log/analytics N ngày gần nhất theo consumer, phiên bản app, đối tác (số request, số người dùng); quyết định gỡ có nguồn (user/PO + ngày); 3.3 người dùng đang dùng thế nào, 3.4 sau khi gỡ họ làm gì (đường thay thế, thông báo họ thấy) |
| 2 | Output | Lịch gỡ (ngày thông báo, ngày tắt, ngày xoá) + đường thay thế cho từng nhóm người dùng |
| 3 | Cấu trúc + ảnh hưởng | Giai đoạn: **thông báo** (header `Deprecation` + `Sunset` cho API, banner/thông báo trong app, changelog API) → **tắt bằng flag** (API trả `410 Gone` có thông điệp + link thay thế; UI ẩn/chuyển hướng) → **theo dõi** lượng dùng về 0 trong N ngày (user chốt) → **xoá** code + cấu hình + test (2 bằng chứng như Dọn dẹp). Dữ liệu liên quan: giữ / lưu trữ / xoá theo chính sách lưu trữ — không có nguồn → hỏi user. Phiên bản app cũ còn chạy, deeplink, đối tác. **Mức ảnh hưởng hệ thống** bắt buộc |
| 4 | Acceptance 🔒 | Lời gọi cũ nhận thông báo/`410` đúng nội dung; đường thay thế chạy được; regression mọi consumer còn lại; bật lại flag → tính năng chạy lại (rollback trước khi xoá); sau xoá: build + test PASS, `unused` + tìm tham chiếu sạch |
| 5 | Break task | Thông báo → tắt bằng flag → (chờ theo dõi) → xoá; thay chỗ dùng trước khi xoá; xoá theo nhóm nhỏ |
| — | **Checkpoint** | Kế hoạch + lịch gỡ + acceptance → user xác nhận → `freeze` |
| 6–8 | Triển khai, kiểm thử, release | Như Feature; giai đoạn chờ theo dõi: hạng mục `Chờ` trong `docs/work-plan.md` có ngày; `CHANGELOG.md` `### Deprecated` (thông báo), `### Removed` (xoá) |

Không làm: xoá thẳng khi lượng dùng còn > 0 mà chưa qua giai đoạn tắt bằng flag; xoá dữ liệu người dùng không có chính sách lưu trữ hoặc câu duyệt của user; tự quyết ngày tắt/xoá; gỡ tính năng mà không có đường thay thế và không báo người dùng.

**Review và kế hoạch tổng:** `Pipeline: Gỡ tính năng`. Trước checkpoint: `reviewer` · lăng kính `solution-architect`, `tech-lead`, `qc-manager` (+ `ui-ux-engineer` khi đổi UI; + `technical-consultant` khi mức Cao) rồi `reviewer-plan`; trước khi báo xong: `reviewer-done`. Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Gỡ tính năng của bảng "Giao việc theo pipeline".
