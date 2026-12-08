# Pipeline: Lập kế hoạch

Dùng khi chia một epic/mục tiêu lớn thành hạng mục có pipeline, **ước lượng có căn cứ**, phụ thuộc, rủi ro — để user/quản lý quyết định phạm vi, thứ tự, mốc.

| Không dùng khi | Dùng |
|---|---|
| một việc đã rõ | vào thẳng pipeline của việc đó (`analyst` chỉ thêm hạng mục vào `docs/work-plan.md`) |
| phân tích sâu một tính năng | Phân tích |
| câu hỏi kỹ thuật chặn ước lượng | Spike — hạng mục đứng trước |

Hồ sơ nhẹ (loại B): `docs/features/plan-<slug>/` — `analysis.md` mục 1–3 (`Pipeline: Lập kế hoạch`; mục 3 = ai đọc kế hoạch, quyết định gì: phạm vi, thứ tự, mốc), `report.md` (template `templates/report-planning.md`), `reviews/reviewer-done.md`; hạng mục trong `docs/work-plan.md`. Không acceptance, không `freeze`. Kiểm: `pipeline-check verify <feature> --stage report`.

| # | Bước | Làm gì | Ai |
|---|---|---|---|
| 1 | Nguồn + người đọc | Epic, roadmap, mô tả; mục 1–3 của `analysis.md` | `analyst` |
| 2 | Chia hạng mục | Mỗi hạng mục giao được giá trị riêng cho người dùng; gán pipeline theo bảng chọn pipeline; ngoài phạm vi ghi rõ | `analyst` |
| 3 | Ước lượng | **3 điểm** (O lạc quan / M khả dĩ / P bi quan, E = (O + 4M + P) / 6) hoặc **lịch sử** (hồ sơ tương tự trong `docs/features/`, `CHANGELOG.md`, số task); cột `Căn cứ` bắt buộc, không bịa số; chưa đủ thông tin → khoảng rộng + câu hỏi, hoặc hạng mục Spike trước | `analyst` |
| 4 | Phụ thuộc | Thứ tự, việc chạy song song được (không chung file/thiết bị), phụ thuộc ngoài (team khác, đối tác, quyết định của user), feature tiền đề khi kiến trúc phải thiết kế lại | `analyst` |
| 5 | Rủi ro | Mức S1–S4, khả năng, ảnh hưởng tới hạng mục nào, biện pháp | `analyst` |
| 6 | Báo cáo + duyệt | `report.md` (Hạng mục, Ước lượng, Phụ thuộc, Rủi ro) → **checkpoint: user duyệt** phạm vi, thứ tự | `analyst` |
| 7 | Kế hoạch tổng | Cập nhật `docs/work-plan.md`: hạng mục `W<n>` trạng thái `Chờ`, phụ thuộc, việc tiếp theo (brief có "kế hoạch tổng") | `analyst` |
| 8 | Cổng | `reviewer-done` ĐẠT → `verify --stage report` | `reviewer` |

Không làm: cam kết ngày thay user; ước lượng không có căn cứ; tự mở hồ sơ triển khai cho hạng mục; cắt phạm vi khi user chưa quyết.

**Review:** `reviewer-done` (mỗi hạng mục có pipeline, mỗi ước lượng có căn cứ, phụ thuộc không vòng, rủi ro có biện pháp). Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Lập kế hoạch của bảng "Pipeline báo cáo (loại B)".
