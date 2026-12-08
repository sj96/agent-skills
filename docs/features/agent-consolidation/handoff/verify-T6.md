# Handoff — verify-T6
Agent: verifier
Bước: verify-T6

## Quyết định
- T6 PASS. `pipeline-check.sh lint --project .` chạy tuần tự (185 s, không fix, không agent khác): `RESULT: PASS` (gồm conformance, guard-scope, pipelines, agents). `agents-sync.sh --check`: `RESULT: PASS (0 file thay đổi)`. Không gặp FAIL giả (D6/D7/D8).
- `next docs/features/agent-consolidation`: sh = ps1 (khác nhau chỉ ở CRLF): `∥ NEXT implementer · task T1`, `∥ NEXT implementer · task T3`, `RESULT next: 2 việc` — đúng `waves` vì cột Trạng thái mọi task vẫn `todo`.
- Chiều FAIL do verifier tự chạy: conformance mới chạy trên bản trước T6 (scratchpad `t6old`, cây sao `v6/oldtree`) cho FAIL (38). Đối chứng là bản hiện tại trên cùng cây sao: FAIL (8). 8 lỗi này do cây sao thiếu file ở gốc repo (BOM install.ps1, version, AGENTS/README, installer, next_time), không do T6. 30 lỗi còn lại thuộc T6: mọi fixture `next-10a…next-12` (TS-65…69, 83, 151, 152, 162), `tasks_agent_column` (TS-82), `tasks_review_code_column` (TS-152), `process-tasks-template-columns` (TS-163), cùng 2 kỳ vọng `expect_not` (đầu vào sai, `<n>` chưa thế). `next-13/14/15` (TS-70…72) và `waves` (TS-84) không FAIL trên bản cũ vì đã có từ T5 hoặc không đổi.
- (a) Đưa `T<n>`/`verify-T<n>`/`review-T<n>` vào nhóm 6 và `final` vào 7, `review-done` vào 8 là khớp R17 ("verify task ∥ task mới"), BR-16 (cùng số nhóm = ∥) và TS-68. BR-9 dòng 10/11 vẫn được giữ: dòng 10 chỉ nhận task `todo` sẵn sàng, dòng 11 chỉ nhận task `doing` đã có handoff.
- (b) Dòng `review-T<n>` đã ghi cả hai output: `next` in `output: reviews/tech-lead.md, handoff/review-T1.md` (hai cột `<output>`, `<handoff>`), khớp `agents/reviewer.md:32` và `roles/tech-lead.md:24`.

## File đã ghi
- docs/features/agent-consolidation/handoff/verify-T6.md — tạo

## Agent sau cần biết
- S3 (cần quyết định): ô output chỉ ghi `reviews/tech-lead.md`, nên brief từ `next` có thể làm reviewer ghi đè review kế hoạch. Hai task `Review code: Có` cùng đợt còn có thể cùng ghi một file. Đề xuất đổi ô output trong `flow.conf` thành `reviews/tech-lead.md mục Review code T<n>` (định dạng cho phép, `<n>` được thế), rồi chạy `agents-sync` và sửa kỳ vọng `next-11r 02`/`next-11rn 02` (`tests/conformance.sh:3232,3236`). Không nên dùng tên `reviews/tech-lead-T<n>.md` vì T7 sẽ WARN file lạ (TS-80). Test bắt lỗi này: chưa có, cần thêm `expect` có chữ `mục Review code T1`.
- (c) Lỗi `reviewer-plan.md cũ hơn acceptance.md` không do T6 mà do lỗi có sẵn từ `2c38f07`: `cmd_freeze` ghi lại `acceptance.md` (DRAFT→FROZEN, `pipeline-check.sh:~1292`, `cat > "$acc"`) sau khi reviewer-plan đã xong, nên mtime của acceptance luôn mới hơn và luật `-nt` ở `pipeline-check.sh:928` báo lỗi. Bằng chứng: acceptance.md 13:02:48.566, freeze.ini 13:02:48.887, reviewer-plan.md 13:02:20; hash acceptance khớp freeze.ini. Vì vậy hồ sơ nào đã freeze cũng FAIL `verify --stage plan`. Mức S3 (FAIL giả, ngoài task). `next` xử lý đúng: `verify:plan` coi như xong khi đã freeze. Test bắt lỗi này: chưa có, cần thêm (freeze xong chạy `verify --stage plan` thì không được có "cũ hơn acceptance.md"). Không dựng lại được trên bản sao hồ sơ vì guard-acceptance chặn, và không lách.
- S4: task `Agent: điều phối viên` chuyển `doing` sẽ không có handoff, nên `next` chỉ WARN "chưa có handoff" tới khi đặt `done` (không giao verifier).

## Câu hỏi mở
- (b): chọn đề xuất "mục Review code T<n>" trong ô output (khuyến nghị) hay giữ nguyên — điều phối viên/user quyết.
