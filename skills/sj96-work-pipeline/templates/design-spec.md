# <Tên màn hình / luồng> — Thiết kế UI/UX

<!-- Đặt tại docs/design/<slug>/spec.md (pipeline Thiết kế UI/UX, hồ sơ docs/features/ux-<slug>/). Agent ui-ux-engineer viết.
     Đi kèm prototype HTML tĩnh docs/design/<slug>/prototype/index.html — bấm thử được, đủ mọi trạng thái trong mục 3.
     Mỗi khẳng định có nguồn (U-/R- trong analysis.md, Figma, quan sát app thật, guideline nền tảng). Xoá comment này khi dùng. -->

> Nguồn: <analysis.md docs/features/ux-<slug>/ · Figma <link> · quan sát app thật (ARTEMIS trace / screenshot)>
> Nền tảng: <web / Android / iOS — kích thước màn: 360×800, 390×844, 1440×900>

## 1. Người dùng và mục tiêu
| U | Người dùng | Muốn làm được | Thành công khi (đo được) |
|---|---|---|---|
| <U1> | <chủ ví, dùng điện thoại> | <xem số dư trước khi chuyển tiền> | <thấy số dư trong ≤ 1 thao tác, ≤ 2 giây> |

## 2. Luồng
Mỗi bước là một thao tác thật trên prototype (cùng mức chi tiết với analysis mục 3.4).

| # | Màn hình | Người dùng làm | Thấy / nhận được | Đi tới |
|---|---|---|---|---|
| 1 | <Home> | <mở app> | <số dư + giờ cập nhật ở đầu màn> | <—> |

## 3. Trạng thái màn hình
Mọi màn trong mục 2 có đủ các trạng thái dưới (không áp dụng → ghi lý do). Prototype có công tắc/URL `#<trạng thái>` để xem từng trạng thái.

| Màn hình | Trạng thái | Hiển thị | Người dùng làm tiếp được gì | Prototype |
|---|---|---|---|---|
| <Home> | mặc định | <số dư, nút Chuyển tiền> | <bấm Chuyển tiền> | <`index.html#home`> |
| <Home> | trống | <"Chưa có ví — Tạo ví"> | <bấm Tạo ví> | <`#home-empty`> |
| <Home> | đang tải | <skeleton số dư, không nhảy layout> | <chờ; nút Chuyển tiền tắt> | <`#home-loading`> |
| <Home> | lỗi / mất mạng | <"Không tải được số dư — Thử lại", giữ số dư cũ có giờ> | <bấm Thử lại> | <`#home-error`> |
| <Home> | không có quyền | <thông báo + cách xin quyền> | <—> | <`#home-forbidden`> |

## 4. Token
Dùng token có sẵn của design system/Figma; token mới ghi lý do.

| Nhóm | Token | Giá trị | Dùng ở | Nguồn |
|---|---|---|---|---|
| màu | <`color.text.primary`> | <#1A1A1A> | <số dư> | <Figma Styles / mới — lý do> |
| chữ | <`font.title.lg`> | <24/32, 600> | <số dư> | |
| khoảng cách | <`space.4`> | <16px> | <lề màn> | |

## 5. Nội dung
| Vị trí | Nội dung | Ghi chú (độ dài tối đa, ngôn ngữ, định dạng số/ngày) |
|---|---|---|
| <Home — lỗi số dư> | <"Không tải được số dư. Thử lại"> | <≤ 40 ký tự; vi/en> |

## 6. Responsive và accessibility
| Hạng mục | Yêu cầu | Kiểm bằng |
|---|---|---|
| Kích thước | <360 / 390 / 768 / 1440 px không tràn ngang, không cắt chữ> | <prototype ở từng kích thước> |
| Tương phản | <chữ ≥ 4.5:1, chữ lớn ≥ 3:1 (WCAG 2.2 AA)> | <công cụ đo tương phản> |
| Vùng chạm | <≥ 44×44 pt (iOS) / 48×48 dp (Android)> | <đo trên prototype> |
| Bàn phím / screen reader | <thứ tự focus theo luồng, nhãn cho icon, thông báo lỗi được đọc> | <Tab qua prototype; nhãn `aria-*`> |

## 7. Wireframe
<ASCII hoặc ảnh `docs/design/<slug>/wireframe-<màn>.png` — mỗi màn của mục 2>

```text
┌──────────────────────────┐
│ Số dư         12:05 ⟳    │
│ 1.250.000 đ              │
│ [ Chuyển tiền ]          │
└──────────────────────────┘
```

## 8. Quyết định và câu hỏi
| # | Điểm | Phương án đã chọn | Ai quyết, ngày |
|---|---|---|---|
| 1 | <vị trí số dư> | <đầu màn Home> | <user 2026-12-01 / Figma frame Home/v3> |
