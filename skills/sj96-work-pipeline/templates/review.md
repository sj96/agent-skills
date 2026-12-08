# Review — <vai> — <slug>

<!-- Đặt tại docs/features/<slug>/reviews/<ID>.md. Lăng kính (ID giữ tên cũ): solution-architect | tech-lead | qc-manager | ui-ux-engineer |
     technical-consultant — do agent reviewer viết theo roles/<ID>.md; reviewer-plan / reviewer-done (cổng).
     Review lại sau khi xử lý phát hiện: cập nhật Trạng thái + Kết luận, không tạo file mới.
     pipeline-check verify kiểm: Kết luận ĐẠT; S1 "Đã xử lý"; S2 "Đã xử lý" hoặc "Chấp nhận — user đồng ý <ngày> ...";
     reviewer-plan mới hơn analysis/acceptance/tasks và mọi review chuyên gia; reviewer-done mới hơn mọi file đã đổi. -->

- **Giai đoạn:** <kế hoạch | hoàn thành>
- **Đã review:** <analysis.md (mục ...), acceptance.md v1, tasks.md, ADR ..., code `src/...` — đúng phiên bản nào>
- **Kết luận:** <ĐẠT | CHƯA ĐẠT>

## Tóm tắt
<2–4 câu: điểm mạnh, rủi ro lớn nhất, điều kiện để ĐẠT (nếu CHƯA ĐẠT)>

## Phát hiện
Mức theo `sj96-project-init/standards/severity.md`. Không có phát hiện → 1 dòng "—" ở cột Phát hiện, Mức S4, Trạng thái "—".

| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |
|---|---|---|---|---|---|
| 1 | <S1–S4> | <file:mục/dòng> | <sai/thiếu gì, bằng chứng> | <sửa thế nào, ai làm> | <Mở | Đã xử lý (<commit/file>) | Chấp nhận — user đồng ý <YYYY-MM-DD> (<lý do>)> |

## Đề xuất thêm (không chặn)
- <cải tiến không bắt buộc, việc nên đưa vào kế hoạch tổng sau>
