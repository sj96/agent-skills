# <Tên project> — Init gap report

> Project có sẵn, khởi tạo sj96-work-pipeline ngày <YYYY-MM-DD>. Bù thiếu sót dựa trên knowledge của dự án (skill `sj96-project-init`, mục "Project có sẵn").
> Trạng thái: chờ user duyệt | đã duyệt <ngày>

## Nguồn knowledge đã dùng
| Nguồn | Đường dẫn / lệnh | Rút ra được gì |
|---|---|---|
| README / CONTRIBUTING / ADR / wiki | | |
| Cấu hình đang chạy (lint, CI, build) | | |
| Mẫu code (tầng: số file đọc) | | |
| git log (lệnh lọc đã dùng) | | |
| Test có sẵn | | |

## Hạng mục
| Hạng mục | Hiện có (nguồn) | Thiếu | Bù bằng | Khi nào |
|---|---|---|---|---|
| Conventions | | | | Ngay |
| Lint / pipeline.conf | | | | Ngay |
| Test | | | | Khi chạm tới |
| Cấu trúc thư mục | | | | Không làm / user quyết |
| Tài liệu feature có sẵn | | | | Khi chạm tới |
| README feature | | | | Khi chạm tới |
| Knowledge (lesson project) | | | | |
| CHANGELOG.md | | | | Ngay |
| AGENTS.md | | | | Ngay |

## Không nhất quán / mâu thuẫn — cần user quyết
| # | Điểm | Thực trạng (đếm) | Nguồn A nói | Nguồn B nói | Đề xuất |
|---|---|---|---|---|---|

## Ứng viên lesson (chưa đủ bằng chứng để thành L-id)
| # | Dấu hiệu | Bằng chứng hiện có | Cần thêm gì |
|---|---|---|---|

## Vi phạm có sẵn — phân mức rồi mới xử lý
Mức theo `standards/severity.md`; không chắc → mức cao hơn. Chỉ S4 được bỏ qua.

| Rule | Mức | Số vi phạm | Vùng | Xử lý |
|---|---|---|---|---|
| | S1 | | | dừng, báo user, task sửa ngay (D-id trong debt.md) |
| | S2 / S3 | | | debt.md D-id: task/ticket + hạn; baseline công cụ kèm D-id |
| | S4 | | | bỏ qua: baseline/ignore, lý do "không rủi ro" / `fix` an toàn |
