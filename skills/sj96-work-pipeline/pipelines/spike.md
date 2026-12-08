# Pipeline: Nghiên cứu / spike

Dùng khi cần trả lời câu hỏi kỹ thuật trước khi làm: chọn thư viện/kiến trúc, thử khả năng của API/công cụ, ước lượng, POC.
Output: `docs/spikes/<yyyymmdd>-<slug>.md` — kết luận + bằng chứng, **điều phối viên** gộp. Mỗi agent ghi một file riêng trong `docs/spikes/<yyyymmdd>-<slug>/` — `option-<n>.md` (một phương án) hoặc `<vai>.md` (vd `solution-architect.md`) — để chạy song song không đè nhau. Code thử nghiệm để trong **thư mục tạm của hệ thống** (không branch — hook cấm `git checkout`; không ghi vào project), **không** đưa vào code chính; muốn dùng → mở Feature.

| # | Bước | Làm gì |
|---|---|---|
| 1 | Câu hỏi + timebox | Câu hỏi cụ thể cần trả lời, tiêu chí so sánh đo được, giới hạn thời gian/công sức → **checkpoint** |
| 2 | Tra trước | Knowledge (1 lần), tài liệu chính thức, code hiện có; ghi nguồn |
| 3 | Thử | Thí nghiệm nhỏ nhất đủ trả lời; ghi lệnh, phiên bản, kết quả thật (cả kết quả xấu) |
| 4 | Kết luận | Bảng phương án × tiêu chí; khuyến nghị có lý do; rủi ro còn lại; việc tiếp theo (Feature nào) → **checkpoint** |
| 5 | Dọn | Xoá thư mục tạm chứa code thử nghiệm; lesson nếu học được điều dùng lại được |

Hết timebox mà chưa có kết luận → dừng, báo user đã biết gì, còn thiếu gì, đề xuất gia hạn hoặc dừng.

**Agent:** `analyst` làm spike (so sánh phương án, nguồn, khuyến nghị — mỗi phương án một phiên ∥ ghi `option-<n>.md`); câu hỏi kiến trúc thêm file `solution-architect.md` (tên giữ, người viết `analyst`). Điều phối viên gộp bảng so sánh + kết luận vào `docs/spikes/<yyyymmdd>-<slug>.md`; kết luận đưa vào `docs/work-plan.md` qua `analyst` (hạng mục mới hoặc quyết định).

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Spike của bảng "Giao việc theo pipeline".
