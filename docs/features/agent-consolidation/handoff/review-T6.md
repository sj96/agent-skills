# Handoff — review-T6
Agent: reviewer
Bước: review-T6

## Quyết định
- Review code T6 (lăng kính tech-lead): CHƯA ĐẠT — #1 S2 mở, cần user quyết.
- #1 S2: task `Review code: Có` đã `done` mà chưa có review code thì `next` không in dòng reviewer/WARN; `tasks:tech-lead` chỉ đếm Trạng thái; `verify --stage done` không kiểm. Đã xảy ra với T1, T3–T7 của hồ sơ này.

## File đã ghi
- docs/features/agent-consolidation/reviews/tech-lead.md — sửa (thêm mục "Review code T6")

## Agent sau cần biết
- Vị trí + 2 phương án → `reviews/tech-lead.md:### Phát hiện T6` (sh `:2476`, `:2531`; ps1 `:2844`, `:2731`).

## Câu hỏi mở
- User: (A) implementer thêm dòng reviewer/WARN cho task done thiếu mục "Review code T<n>" (khuyến nghị) hay (B) chấp nhận rủi ro, ghi docs/debt.md — điều phối viên hỏi.
