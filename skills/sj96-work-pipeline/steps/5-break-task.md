# Bước 5 — Break task

> Thuộc skill `sj96-work-pipeline` (khung chung ở `SKILL.md`). Đường dẫn `templates/`, `scripts/`, `pipelines/` tính từ thư mục skill.

## 5. Break task

Ghi vào `tasks.md` theo `templates/task-breakdown.md`: bảng **Tổng quan** + mục **Chi tiết** cho từng task. Task phải đủ cụ thể để một agent khác làm được mà không cần hỏi lại, không cần đọc lại `analysis.md`.

**Mỗi task bắt buộc có** (script `verify --stage plan` kiểm đủ):

| Trường | Yêu cầu |
|---|---|
| Tên | động từ + đối tượng cụ thể ("Tạo API client lấy số dư ví"), không "Xử lý phần data" |
| Mục tiêu | kết quả đạt được, **đo được**, và vì sao cần |
| Scenario | TS-.. task này làm cho PASS, hoặc "nền tảng cho T<n>" |
| Input | task phụ thuộc + artifact cần có trước |
| Output | bảng **từng file**: thao tác (tạo/sửa/xoá), đường dẫn đúng conventions, nội dung cụ thể (hàm/class + signature, field, section tài liệu) |
| Cách làm | 3–7 bước chính |
| Done khi | checklist có **lệnh verify chạy được**, lint, scenario, rule `review` liên quan |
| Ngoài phạm vi | những gì task này không làm |
| Rủi ro / giả định | hoặc "Không có" |
| Kích thước | S (≤ 2 file, ≤ ~150 dòng) hoặc M (≤ 5 file); lớn hơn → tách |

**Nguyên tắc chia:**
- Ưu tiên **lát cắt dọc** (một luồng chạy được end-to-end, có scenario PASS) hơn chia theo tầng (làm hết data rồi mới UI) — để kiểm chứng sớm.
- Task nền (interface, model, cấu hình) đứng đầu, chỉ khi task sau thực sự cần.
- Mỗi task kết thúc ở trạng thái build + lint PASS; không task nào để project "gãy" chờ task sau.
- **Hai tầng test trong task:** task có logic mới/sửa logic → Output có file **unit test** + Done khi có lệnh test + coverage PASS (skill `sj96-unit-testing`); scenario acceptance tự động hoá → spec đã có từ bước 4 (đóng băng), task viết **step implementation** tới khi `gauge validate` hết lỗi và scenario PASS (skill `sj96-gauge-automation`).
- Mọi scenario có ít nhất 1 task nhận; mọi file trong Output nằm đúng chỗ theo `conventions.md`.
- Mỗi mục trong "Thứ sẽ bị thay thế / không còn dùng" của `analysis.md` có dòng `xoá` trong Output của một task — không để "xoá sau".
- Mỗi dòng bảng ảnh hưởng có cột Xử lý trỏ tới task cập nhật phụ thuộc (`T<n>`) hoặc scenario regression (`TS-<n>`) có thật — `verify --stage plan` kiểm.
- **Thay rồi mới xoá:** task xoá/đổi tên một thứ đứng **sau** task chuyển mọi chỗ đang dùng nó (code, hook, CI, cấu hình, cron) sang bản mới và verify bản mới chạy được (lesson S1).
- Output và Done khi là hợp đồng của task: lúc báo task `done`, đối chiếu từng dòng.

→ Review kế hoạch (chuyên gia ∥ → sửa → rủi ro S2 để lại thì xin user chấp nhận **trước** `reviewer-plan`) → `reviewer-plan` → chạy `verify --stage plan` đến khi PASS ([orchestration.md](../orchestration.md)).
→ **Checkpoint:** trình bày `acceptance.md` + task list cho user. User xác nhận → `freeze` → triển khai. Phản hồi của user làm đổi file kế hoạch → chủ file sửa → `reviewer` soát lại phần đổi (cập nhật `reviewer-plan`) → `verify --stage plan` → `freeze` (`reviewer-plan` cũ hơn file kế hoạch thì `freeze` FAIL).
