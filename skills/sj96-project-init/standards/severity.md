# Mức độ vi phạm và cách xử lý (chuẩn mặc định)

Áp dụng cho mọi vi phạm: lỗi lint, rule `review` trong `conventions.md`, phát hiện khi review code, vi phạm có sẵn trong project cũ, phát hiện của `sj96-housekeeping`. **Xác định mức trước, rồi mới chọn cách xử lý.** Chỉ được bỏ qua vi phạm **không rủi ro** (S4).

## Thang mức độ

| Mức | Tên | Tiêu chí — chỉ cần thoả 1 | Ví dụ |
|---|---|---|---|
| **S1** | Nghiêm trọng | Lộ/hỏng dữ liệu, mất tiền, bảo mật, crash, sai nghiệp vụ cốt lõi, vi phạm pháp lý/compliance | secret/token hardcode, SQL/command injection, bỏ qua kiểm tra quyền, log PII/số thẻ, ghi đè dữ liệu người dùng, crash ở luồng chính |
| **S2** | Cao | Khả năng cao gây bug hoặc sự cố khó điều tra; phá kiến trúc làm lan lỗi | nuốt exception, không xử lý lỗi mạng/timeout, race condition, null không kiểm, lỗi kiểu, import vòng, feature import chéo feature, test hỏng/bị skip, dependency có lỗ hổng đã công bố |
| **S3** | Trung bình | Không gây lỗi ngay nhưng làm chậm/sai khi phát triển tiếp | public API thiếu doc, code chết, hàm quá dài/phức tạp, đặt tên sai chuẩn ở API dùng chung, luồng quan trọng chưa có test, TODO không có ticket, thư mục/tên file sai cấu trúc |
| **S4** | Thấp / không rủi ro | Chỉ là hình thức, **không** đổi hành vi, không ảnh hưởng người đọc hiểu sai | format, thứ tự import, kiểu dấu nháy, khoảng trắng, tên biến cục bộ chưa đúng style, comment chưa đúng mẫu |

Nghi ngờ giữa hai mức → chọn mức **cao hơn**. Một rule có thể có mức khác nhau theo vị trí (vd: naming ở biến cục bộ = S4, ở public API = S3) — ghi rõ trong `conventions.md`.

## Xử lý theo mức

| Mức | Vi phạm **mới** (code đang viết) | Vi phạm **có sẵn** (project cũ, phát hiện khi quét) |
|---|---|---|
| **S1** | Chặn — sửa trước khi báo xong task | **Dừng, báo user ngay.** Sửa bằng task riêng, ưu tiên trước mọi việc khác. Không baseline, không trì hoãn. Ghi vào `docs/debt.md` chỉ để theo dõi tới khi `done`. |
| **S2** | Chặn | Ghi `docs/debt.md`: task/ticket + hạn. Sửa theo kế hoạch; feature chạm vùng đó thì sửa trong feature. Baseline của công cụ chỉ được dùng **kèm** dòng debt (để lint không chặn việc khác), không phải để bỏ qua. |
| **S3** | Chặn | Ghi `docs/debt.md`: task/ticket + hạn; sửa khi feature chạm tới vùng đó hoặc trong đợt `sj96-housekeeping`. Baseline chỉ kèm dòng debt. |
| **S4** | `pipeline-check fix` tự sửa; phần còn lại chặn ở code mới | **Được bỏ qua**: baseline/ignore của công cụ, ghi lý do "S4 — không rủi ro" trong `conventions.md` hoặc gap report. Có `fix` an toàn → chạy, commit riêng. |

"Chặn" = lint/verify FAIL, chưa được báo hoàn thành.

## Sổ nợ kỹ thuật `docs/debt.md`

Mọi vi phạm S1–S3 chưa sửa ngay nằm ở đây — không có vi phạm rủi ro nào bị "bỏ qua im lặng". `pipeline-check lint` kiểm sổ này:
- S1 chưa `done` → **FAIL**.
- S2/S3 chưa `done` phải có Xử lý (task/ticket) và Hạn (`YYYY-MM-DD`); quá hạn → WARN.
- Mức chỉ được là S1–S4; ID dạng `D<n>`, không trùng.

Template: skill `sj96-project-init` → `templates/debt.md`.

## Gán mức cho rule và công cụ

- **`conventions.md`:** mỗi rule có cột **Mức độ** (S1–S4); `pipeline-check lint` kiểm cột này.
- **Lỗi từ linter:** mức theo rule trong `conventions.md` mà linter đó thực thi (cột Kiểm bằng). Mặc định theo loại công cụ khi chưa map: security scanner/secret scan = S1; type checker, architecture, test = S2; code linter (bug pattern) = S2, (complexity/docs/unused) = S3; formatter, import order = S4.
- **Phát hiện khi review** (rule `review`, đọc code): ghi mức ngay trong nhận xét; S1–S3 phải sửa trước khi báo xong.
