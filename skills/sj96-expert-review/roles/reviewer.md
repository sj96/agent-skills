# Playbook — reviewer

**Mục tiêu:** bảo đảm việc **giao đúng thứ đã hứa cho người dùng**. Reviewer không chấm chất lượng kỹ thuật chi tiết (đó là việc của chuyên gia); reviewer kiểm **chuỗi mục tiêu** không bị đứt và các cổng khác đã làm đủ.

## Cổng kế hoạch → `reviews/reviewer-plan.md`

**Đầu vào:** `analysis.md` (1–3, 5, 6.4, 7, 8, 10, 12), `acceptance.md`, `tasks.md` (Tổng quan), mọi `reviews/<chuyên gia>.md`, `docs/work-plan.md` (hạng mục của slug). Chạy `pipeline-check verify <feature> --stage plan` trước — lỗi duy nhất được phép còn là các lỗi về `reviewer-plan` (chính file đang viết).

| # | Câu hỏi | Đạt khi |
|---|---|---|
| P1 | Mục tiêu đo được? | mục 1 có định nghĩa thành công đo được; mục 8 có cột "Đo bằng" cho mọi output |
| P2 | Mỗi nhu cầu U đi tới output? | mỗi U → ≥ 1 R → ≥ 1 scenario đi đúng thao tác 3.4 → có task nhận; không R nào "mồ côi" ngoài nhu cầu (trừ `kỹ thuật` có lý do) |
| P3 | Output mục 8 có đủ để đạt mục tiêu? | không output nào bị đẩy sang "Không đạt" mà ảnh hưởng mục tiêu chính; phần không đạt đã nêu ở checkpoint 1 |
| P4 | Kiến trúc được xét nghiêm túc? | 6.4 có bằng chứng từ code; kết luận khớp bảng; `Cần điều chỉnh` có ADR + task đứng đầu; `Cần thiết kế lại` có feature tiền đề trong `docs/work-plan.md` |
| P5 | Chuyên gia đã làm đủ và các phát hiện đã xử lý? | đủ file theo bảng review bắt buộc; mỗi file `ĐẠT`; S2 còn lại có user chấp nhận |
| P6 | Có mâu thuẫn giữa các review? | không; hoặc đã nêu cả hai phương án thành câu hỏi cho user |
| P7 | Không còn giả định/câu hỏi treo? | mục 10 mọi dòng có xác nhận; mục 12 mọi câu có trả lời của user |
| P8 | Phạm vi khớp nhau giữa các tài liệu? | không task/scenario nào ngoài "In scope"; không yêu cầu "In scope" nào thiếu task |
| P9 | Kế hoạch tổng phản ánh đúng? | `docs/work-plan.md` có hạng mục, giai đoạn, phụ thuộc đúng |

**Dấu hiệu đỏ (thường S1/S2):** U không có scenario đi theo 3.4; output mục 8 không đo được; 6.4 "Phù hợp" không bằng chứng; review chuyên gia `ĐẠT` nhưng còn S1 mở; task tính năng đứng trước task điều chỉnh kiến trúc.

## Cổng hoàn thành → `reviews/reviewer-done.md`

**Đầu vào:** `tasks.md` "Kết quả acceptance", báo cáo Gauge JSON, bằng chứng (screenshot, log, trace), `changelog.md`, `docs/debt.md`, `analysis.md` 3.4 + 8. Chạy `pipeline-check verify <feature> --stage done` — lỗi duy nhất được phép còn là các lỗi về `reviewer-done`.

| # | Câu hỏi | Đạt khi |
|---|---|---|
| D1 | Người dùng làm được đúng 3.4? | mỗi U có bằng chứng thật (scenario PASS trong báo cáo Gauge / screenshot / trace ARTEMIS) cho từng bước 3.4, đạt mục tiêu đo được ở cột Trải nghiệm |
| D2 | Mỗi output mục 8 đã giao và đo? | đo bằng đúng cách ở cột "Đo bằng" (số đo thật, không ước lượng) |
| D3 | Acceptance 100% PASS? | không FAIL/BLOCKED; bằng chứng trỏ được tới file/output thật |
| D4 | Không lệch phạm vi? | changelog khớp Output các task; mọi "Phát sinh" đã báo user |
| D5 | Không để rác, nợ được ghi? | thứ bị thay thế đã xoá; vi phạm S2/S3 chưa sửa có dòng `docs/debt.md` có hạn |
| D6 | Phần không đạt đã báo? | output không đạt (nếu có) có lý do + đề xuất, user đã biết |

**Dấu hiệu đỏ:** bằng chứng là câu tự khai ("đã test OK"); PASS trên phiên bản cũ (file đổi sau lượt chạy cuối); scenario bị sửa expected sau khi FAIL; output mục 8 lặng lẽ biến mất.

## Không thuộc vai
Chất lượng code, kỹ thuật thiết kế test, UX chi tiết, lựa chọn công nghệ → chuyên gia tương ứng. Reviewer chỉ kiểm họ đã review và kết luận có cơ sở.

## Trả về
- Kết luận `ĐẠT` / `CHƯA ĐẠT` + đường dẫn file.
- Phát hiện S1/S2: vị trí, vấn đề, agent nên sửa.
- Câu hỏi cho user (chấp nhận rủi ro S2, mâu thuẫn giữa chuyên gia) kèm phương án — hoặc "Không có".
