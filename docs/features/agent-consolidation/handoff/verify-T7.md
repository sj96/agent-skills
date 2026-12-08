# Handoff — verify-T7
Agent: verifier
Bước: verify-T7

## Quyết định
- T7 (+ P1, P2) PASS. Lệnh chạy tuần tự, không có agent khác: `pipeline-check.sh lint --project .` chạy 224 s, không fix, ra `RESULT: PASS` (gồm conformance cả sh và ps, guard-scope, pipelines, agents). `agents-sync.sh --check` ra `RESULT: PASS (0 file thay đổi)`. Không gặp D6/D7/D8.
- `verify docs/features/agent-consolidation --stage plan` cho `RESULT: PASS` ở cả sh và ps1. Bản trước T7 (scratchpad `t7old`) trên cùng hồ sơ cho FAIL 2: `reviewer-plan.md cũ hơn acceptance.md` và `cũ hơn tasks.md`. Như vậy P1 đã được kiểm theo cả hai chiều trên hồ sơ thật.
- `next` (sh và ps1 giống nhau, chỉ khác CRLF; 1,3 s) in ra: `NEXT implementer · task T7 … · tạo bù: handoff/1-2-phan-tich.md, handoff/3-cau-truc-base.md, handoff/4-acceptance.md, handoff/5-break-task.md, handoff/review-plan.md`, rồi `RESULT next: 1 việc`. Bản cũ không có phần tạo bù.
- Chiều FAIL do verifier tự kiểm, trên bản sao hồ sơ ở scratchpad `vt7/fx`. Bản mới báo 8 lỗi và sh = ps1: Agent không phải chủ (4-acceptance, T3), 31 dòng, `Tạo bù: ai-do`, `Ghi hộ` thiếu `(host chặn)`, thiếu `Agent:`, thiếu `## Câu hỏi mở`, tên `foo.md` lạ. Bản 30 dòng có `Tạo bù`/`Ghi hộ` đúng dạng thì không lỗi. `reviews/technical-consultant-options.md` gây WARN ở verify (vẫn PASS) và ở next. Bản cũ không bắt được lỗi handoff nào.
- (a) Tên handoff không khớp bước thì báo lỗi: khớp BR-11 (tên theo cột output của BR-9). (b) Không tạo bù handoff của vòng task: khớp R19b và acceptance C-13 (chỉ áp cho bước làm sau khi có hiệu lực), nhưng lệch ghi chú C-13 trong `tasks.md:73` ("task trước T7: tạo bù theo R19b"), xem mục dưới.

## File đã ghi
- docs/features/agent-consolidation/handoff/verify-T7.md — tạo

## Agent sau cần biết
- S3 (cần quyết định): chưa có handoff cho các task đã xong T1–T4, T10, T21, và `next` theo (b) sẽ không giao tạo bù. Đầu vào của task phụ thuộc, vd T30 cần T3, khi đó chỉ còn `tasks.md mục`. Có hai cách: điều phối viên đưa việc tạo bù vào brief, hoặc sửa ghi chú C-13 ở `tasks.md`. Test tự động: không cần (đây là quyết định quy trình).
- Rủi ro P1 (S3, chấp nhận được): sau freeze, nếu sửa `tasks.md`/`analysis.md`/file lăng kính thì không còn bị đòi review lại kế hoạch. Không TS/BR nào yêu cầu kiểm này. Analysis đổi sau freeze phải đi qua restart, còn reviewer-done soát ở cuối. P1 cũng cần cho P2, vì `tech-lead.md` được ghi thêm mục Review code. Trước freeze vẫn bắt được (`gates`, `plan_frozen`).
- S3 (ngoài task): dòng `verify` trong `reference/pipeline-check.md:7` chưa nêu kiểm handoff, WARN reviews/ và ngoại lệ P1 sau freeze, và chưa task nào nhận việc này.
- S3 (ngoài task, guard-scope): ở lệnh dạng `cd <dir> && rm a.md`, đường dẫn tương đối được tính từ gốc project, không tính từ `<dir>`, nên lệnh bị chặn sai (vùng `docs`). Test bắt lỗi: chưa có — cần thêm case vào `guard-scope.test.sh`.
- S4: không kiểm giá trị `Bước:` có khớp tên file hay không. Acceptance không yêu cầu.
- `handoff/T7.md` còn ghi "còn 6 lỗi do T20", nay đã hết (verify PASS).

## Câu hỏi mở
- (b)/C-13: điều phối viên quyết tạo bù handoff T1–T4, T10, T21 hay sửa ghi chú.
