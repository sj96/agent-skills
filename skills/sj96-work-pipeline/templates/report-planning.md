# Kế hoạch — <epic / mục tiêu> — Báo cáo

<!-- Đặt tại docs/features/plan-<slug>/report.md (pipeline Lập kế hoạch). analyst toàn bộ: hạng mục, ước lượng, phụ thuộc, rủi ro,
     báo cáo và cập nhật docs/work-plan.md (brief có "kế hoạch tổng"). verify --stage report kiểm: đủ mục ## dưới đây (đúng chữ), không còn <...>;
     Ước lượng là bảng có cột Căn cứ không rỗng. Xoá comment này khi dùng. -->

- **Nguồn:** <epic JIRA-100, roadmap Q1, mô tả của user ngày ...>
- **Mục tiêu:** <người dùng nhận được gì khi xong toàn bộ>

## Hạng mục
Mỗi hạng mục giao được giá trị riêng; pipeline theo bảng chọn pipeline của `sj96-work-pipeline`.

| ID | Hạng mục | Pipeline | Slug đề xuất | Người dùng nhận được | Ngoài phạm vi |
|---|---|---|---|---|---|
| <W1> | <xem số dư ở màn chính> | <Feature> | <`so-du`> | <thấy số dư trong 2 giây> | <đa tiền tệ> |

## Ước lượng
Ước lượng 3 điểm (O lạc quan / M khả dĩ / P bi quan, E = (O + 4M + P) / 6) hoặc theo lịch sử việc tương tự. Cột Căn cứ bắt buộc.

| ID | O | M | P | E | Đơn vị | Căn cứ |
|---|---|---|---|---|---|---|
| <W1> | <2> | <3> | <6> | <3.3> | <ngày công> | <tương tự `lich-su-gd` (3.5 ngày, CHANGELOG 0.4.0); 4 task S/M dự kiến> |

- **Tổng:** <E tổng; độ lệch chuẩn mỗi hạng mục ≈ (P − O) / 6>

## Phụ thuộc
| Hạng mục | Phụ thuộc vào | Loại | Song song được với |
|---|---|---|---|
| <W1> | <W2 (refactor ví — 6.4 Cần thiết kế lại)> | <kỹ thuật / dữ liệu / team ngoài / quyết định của user> | <W3> |

- **Thứ tự đề xuất:** <W2 → (W1 ∥ W3) → W4>

## Rủi ro
| # | Rủi ro | Mức | Khả năng | Ảnh hưởng tới | Biện pháp |
|---|---|---|---|---|---|
| 1 | <API đối tác chưa có sandbox> | <S2> | <Cao> | <W3 trễ khoảng 1 tuần> | <spike tuần 1; mock theo OpenAPI> |
