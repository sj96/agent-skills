# Pipeline: Nghiên cứu / spike

Dùng khi cần trả lời câu hỏi kỹ thuật trước khi làm: chọn thư viện/kiến trúc, thử khả năng của API/công cụ, ước lượng, POC.
Output: `docs/spikes/<yyyymmdd>-<slug>.md` — kết luận + bằng chứng. Code thử nghiệm để ở thư mục nháp/branch riêng, **không** đưa vào code chính; muốn dùng → mở Feature.

| # | Bước | Làm gì |
|---|---|---|
| 1 | Câu hỏi + timebox | Câu hỏi cụ thể cần trả lời, tiêu chí so sánh đo được, giới hạn thời gian/công sức → **checkpoint** |
| 2 | Tra trước | Knowledge (1 lần), tài liệu chính thức, code hiện có; ghi nguồn |
| 3 | Thử | Thí nghiệm nhỏ nhất đủ trả lời; ghi lệnh, phiên bản, kết quả thật (cả kết quả xấu) |
| 4 | Kết luận | Bảng phương án × tiêu chí; khuyến nghị có lý do; rủi ro còn lại; việc tiếp theo (Feature nào) → **checkpoint** |
| 5 | Dọn | Xoá/không merge code thử nghiệm; lesson nếu học được điều dùng lại được |

Hết timebox mà chưa có kết luận → dừng, báo user đã biết gì, còn thiếu gì, đề xuất gia hạn hoặc dừng.

**Agent:** `technical-consultant` làm spike (so sánh phương án, nguồn, khuyến nghị); câu hỏi kiến trúc thêm `solution-architect`. Kết luận spike đưa vào `docs/work-plan.md` (hạng mục mới hoặc quyết định).

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Spike của bảng "Giao việc theo pipeline".
