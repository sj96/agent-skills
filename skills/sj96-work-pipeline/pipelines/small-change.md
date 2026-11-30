# Pipeline: Thay đổi nhỏ

Chỉ dùng khi **đủ cả 4 điều kiện** — thiếu 1 → Feature, Sửa lỗi hoặc Refactor:
1. Không đổi hành vi người dùng/hệ thống thấy được (logic, API, schema, dữ liệu, luồng, quyền).
2. Tối đa 2 file, không tạo/xoá file.
3. Tìm bằng công cụ (grep toàn repo, code index) cho thấy **không ai phụ thuộc** vào thứ bị sửa, hoặc thứ bị sửa là văn bản thuần (comment, tài liệu, chuỗi hiển thị đã có trong yêu cầu).
4. Không đụng file đóng băng (acceptance, spec/concept đang đóng băng, lint config, `conventions.md`).

Ví dụ hợp lệ: sửa chính tả trong tài liệu/chuỗi UI theo yêu cầu, đổi một giá trị cấu hình user đưa sẵn, thêm doc comment.
Ví dụ **không** hợp lệ: "chỉ sửa một dòng" điều kiện if, đổi tên hàm, nâng version dependency.

| # | Bước | Làm gì |
|---|---|---|
| 1 | Xác nhận điều kiện | Ghi 1 dòng vì sao đủ 4 điều kiện, kèm lệnh tìm phụ thuộc + kết quả |
| 2 | Sửa | Đúng phạm vi đã nói |
| 3 | Kiểm | `pipeline-check fix` rồi `pipeline-check lint` PASS |
| 4 | Ghi lại | `CHANGELOG.md` của project mục `## Unreleased` (một dòng: file, thay đổi, lý do/nguồn) |
| 5 | Báo user | Đã sửa gì, bằng chứng điều kiện 3, kết quả lint |

Không cần `analysis.md`, `acceptance.md`, `tasks.md`. Phát hiện giữa chừng là không đủ điều kiện → dừng, hoàn tác nếu cần, báo user và chuyển pipeline.
