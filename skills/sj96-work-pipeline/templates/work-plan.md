# Kế hoạch tổng — <tên project>

<!-- Đặt tại docs/work-plan.md. Agent analyst lập và cập nhật — chỉ phiên được giao "kế hoạch tổng" trong brief (điều phối viên gọi khi nhận việc mới,
     qua mỗi checkpoint, khi bị chặn và khi xong). verify --stage plan kiểm: file tồn tại và có dòng bảng chứa nguyên slug của feature (vd `so-du`; `so-du-v2` không tính). -->

- **Cập nhật:** <YYYY-MM-DD> — <việc gì vừa đổi>
- **Mục tiêu hiện tại:** <đợt này giao được gì cho người dùng>

## Hạng mục
Giai đoạn theo bước của pipeline (vd: `1. Phân tích`, `Review kế hoạch`, `6. Triển khai T3/5`, `Release`). Trạng thái: Chờ | Đang làm | Chờ user | Bị chặn | Xong | Huỷ.

| ID | Hạng mục | Pipeline | Slug | Giai đoạn | Phụ thuộc | Agent đang làm | Cổng review | Trạng thái | Việc tiếp theo |
|---|---|---|---|---|---|---|---|---|---|
| W1 | <xem số dư ở màn chính> | <Feature> | `<so-du>` | <5. Break task> | <—> | <analyst> | <lăng kính solution-architect ĐẠT · lăng kính tech-lead CHƯA · qc — · reviewer-plan —> | <Đang làm> | <tech-lead review tasks.md> |

## Thứ tự và phụ thuộc
- <W2 (refactor-ví) phải xong trước W1 — mục 6.4 của W1: Cần thiết kế lại>
- <W3 chạy song song W1: không chung file>

## Bị chặn / chờ user
| Hạng mục | Chờ gì | Hỏi ai | Từ ngày |
|---|---|---|---|
| <W1> | <chọn thiết bị test> | <user> | <YYYY-MM-DD> |

## Quyết định của user
- <YYYY-MM-DD: user quyết định ... (W1)>

## Lịch sử
- <YYYY-MM-DD: W2 xong (refactor-vi), W1 mở khoá>
