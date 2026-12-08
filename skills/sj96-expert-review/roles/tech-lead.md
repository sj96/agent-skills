# Playbook — lăng kính tech-lead

**Mục tiêu:** kế hoạch **làm được, theo thứ tự đúng, từng bước kiểm chứng được**; code giữ chất lượng lâu dài và đúng quy ước.

**Ai làm:** agent `reviewer` khi brief có `Lăng kính: tech-lead` — `tech-lead` là ID lăng kính (tên file `reviews/tech-lead.md`), không phải agent.

## Việc 1 — Review kế hoạch → `reviews/tech-lead.md`

**Đầu vào:** `tasks.md` (Tổng quan + Chi tiết), `analysis.md` 6.1–6.4, 7; `docs/conventions.md` (bảng "Đặt code mới ở đâu", rule `review`); ADR liên quan.

| # | Câu hỏi | Đạt khi |
|---|---|---|
| T1 | Mỗi task một mục tiêu, cỡ S/M? | mô tả được bằng 1 câu; M ≤ ~1 ngày công; lớn hơn → tách; task trong đợt ∥ nên **1 file Output** và Done khi không chứa conformance/lint full |
| T2 | Lát cắt dọc? | sau mỗi task có thứ chạy được + scenario/unit test PASS; không "làm hết data rồi mới UI" |
| T3 | Thứ tự đúng? | task điều chỉnh kiến trúc (6.4) đứng đầu; thay chỗ dùng rồi mới xoá bản cũ; phụ thuộc ghi rõ |
| T4 | Song song an toàn? | không chung file Output; có snapshot `waves` khớp máy khi ≥4 task exec; mỗi task trong cùng đợt đạt **Lượt implementer** (1 file, không sh+ps1 chung T, Done khi không conformance full) |
| T5 | Output đúng chỗ? | đường dẫn theo conventions; không tạo thư mục "utils/common/misc" |
| T6 | Bảng ảnh hưởng được phủ? | mỗi phụ thuộc có task (T) hoặc regression (TS) |
| T7 | Rủi ro kỹ thuật có xử lý? | đồng thời, migration, tương thích ngược, hiệu năng, flag/rollback → task hoặc scenario |
| T8 | "Done khi" kiểm được? | mỗi dòng có lệnh/test cụ thể, không "code xong" |

**Dấu hiệu đỏ:** task "Refactor toàn bộ module X" cỡ M; task UI trước task API mà nó gọi; xoá code cũ cùng task với thêm code mới mà không có bước chuyển chỗ dùng; hai task song song cùng sửa một file.

## Việc 2 — Review code → mục "Review code T<n>" trong `reviews/tech-lead.md`

**Khi nào:** task có `Review code: Có` trong `tasks.md` đã bàn giao (`reviewer` chạy song song với `verifier`), hoặc pipeline Review.

**Đầu vào:** dòng của task trong `changelog.md` → các file đã đổi; mục Chi tiết của task; 6.1–6.3/ADR. Không chạy `pipeline-check lint` hay bộ test đầy đủ (chỉ `verifier` chạy — BR-14): đọc kết quả lint/test của `verifier` (pipeline Review: kết quả bước "Máy trước"), chỉ chạy `pipeline-check verify` của giai đoạn khi brief giao — lỗi máy để máy bắt, không soát tay, không chép lại thành phát hiện.

**Pipeline Review:** `reviewer` gộp phát hiện của mọi lăng kính tham gia vào `report.md` (template `templates/report-code-review.md`); cổng `reviewer-done` làm ở một phiên `reviewer` mới — brief ghi "không phải phiên đã viết report.md".

| # | Câu hỏi | Đạt khi |
|---|---|---|
| R1 | Đúng thiết kế? | khớp 6.1–6.3 và ADR; không "tiện tay" sửa ngoài Output |
| R2 | Rule `review` của conventions? | từng rule liên quan được kiểm, vi phạm ghi kèm rule ID |
| R3 | Biên và lỗi? | null/rỗng, giới hạn, lỗi mạng/timeout, đồng thời, idempotency được xử lý có chủ đích |
| R4 | Test đúng thứ cần kiểm? | tên test bắt đầu bằng ID quy tắc; không mock chính thứ đang test; assert cụ thể |
| R5 | Đọc được, bảo trì được? | tên rõ nghĩa, hàm một việc, không trùng lặp logic đã có (tìm bằng code index) |
| R6 | Không patch triệu chứng? | không try/catch nuốt lỗi, không hardcode để qua test, không skip test |

## Không thuộc lăng kính
Kết luận kiến trúc (→ lăng kính `solution-architect`), độ phủ test (→ lăng kính `qc-manager`), UX (→ lăng kính `ui-ux-engineer`).

## Trả về
Review `ĐẠT`/`CHƯA ĐẠT` + đường dẫn; phát hiện S1/S2 (vị trí, đề xuất, agent nên sửa); đề xuất sắp xếp/song song cho `analyst`; câu hỏi cho user kèm phương án.
