# Sự cố — <tiêu đề ngắn> — Postmortem

<!-- Đặt tại docs/features/inc-<slug>/report.md (pipeline Sự cố). analyst điều tra (Timeline, Root cause), implementer viết phần postmortem còn lại.
     verify --stage report kiểm: đủ 6 mục ## dưới đây (đúng chữ), mỗi mục không rỗng, không còn <...>; Action items là bảng có cột Hạng mục.
     Không đổ lỗi cá nhân: mô tả hệ thống/quy trình đã để lỗi xảy ra; người ghi theo vai trò. Xoá comment này khi dùng. -->

- **Mức:** <S1–S4 theo sj96-project-init/standards/severity.md>
- **Trạng thái:** <Đang xử lý | Đã giảm nhẹ | Đã khắc phục gốc>
- **Ticket:** <JIRA-123 / kênh sự cố>

## Tóm tắt
<3–5 dòng: chuyện gì, ai bị ảnh hưởng, bao lâu, đã giảm nhẹ/khắc phục chưa>

## Ảnh hưởng
| Khía cạnh | Số liệu | Nguồn |
|---|---|---|
| Người dùng | <~1 200 người không đăng nhập được> | <dashboard `auth-errors`, 10:02–10:47> |
| Giao dịch / dữ liệu | <0 giao dịch mất; 37 đơn trùng> | <truy vấn `SELECT count(*) ...`> |
| Thời gian | <phát hiện 10:05, giảm nhẹ 10:31, khắc phục gốc 14:20 (+07:00)> | <timeline> |

## Timeline
Giờ có múi giờ; sự kiện quan sát được (log, alert, thao tác); người ghi theo vai trò.

| Thời điểm | Sự kiện | Ai (vai trò) | Bằng chứng |
|---|---|---|---|
| <2026-12-01 10:02 +07:00> | <deploy v2.3.1 lên prod> | <CI> | <pipeline #881> |
| <10:05> | <alert tỉ lệ 5xx `/login` trên 5%> | <giám sát> | <alert ID> |

## Root cause
- **Nguyên nhân gốc:** <cơ chế gây lỗi, có bằng chứng: dòng code / log / dữ liệu — `src/auth/session.ts:88`, log `...`>
- **Yếu tố góp phần:** <thiếu test/alert/review nào đã để lỗi lọt>
- **Giả thuyết đã loại:** <giả thuyết → cách kiểm → kết quả>

## Giảm nhẹ
| Thời điểm | Biện pháp | User duyệt | Kết quả |
|---|---|---|---|
| <10:31> | <rollback v2.3.0 / tắt flag `new-login`> | <user duyệt 2026-12-01: "rollback đi"> | <5xx về 0.1% sau 3 phút> |

## Action items
Mỗi hạng mục có người phụ trách (vai trò) + hạn; sửa gốc → hạng mục pipeline Sửa lỗi; nợ kỹ thuật → báo điều phối viên (điều phối viên ghi `docs/debt.md`).

| # | Hạng mục | Loại | Phụ trách | Hạn | Ticket / hạng mục work-plan |
|---|---|---|---|---|---|
| 1 | <sửa gốc: kiểm null session khi token hết hạn> | <Sửa lỗi> | <dev team auth> | <2026-12-05> | <W7 `bug-session-null`> |
| 2 | <alert khi 5xx `/login` trên 2% trong 2 phút> | <phòng ngừa> | <ops> | <2026-12-08> | <JIRA-124> |
