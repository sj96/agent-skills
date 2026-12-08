# Handoff — verify-T20
Agent: verifier
Bước: verify-T20

## Quyết định
- T20 PASS: lint `--project .` RESULT: PASS; `agents-sync.sh --check` PASS.
- TS-41 (phần playbook) PASS: `roles/tech-lead.md:5`, `qc-manager.md:5`, `security-auditor.md:5` — "Ai làm: agent `reviewer` khi brief có `Lăng kính: <ID>`… không phải agent"; "Không thuộc lăng kính" trỏ agent `test-designer`/`automation-engineer`/`implementer`, lăng kính khác.
- BR-14: `tech-lead.md:28` không chạy lint/bộ test, đọc kết quả `verifier`, chỉ `verify` giai đoạn khi brief giao. R30: `tech-lead.md:26` review code khi `Review code: Có` ∥ `verifier`.
- TS-40 (phía playbook) PASS: `tech-lead.md:30`, `security-auditor.md:9` — `reviewer-done` ở phiên `reviewer` mới, brief "không phải phiên đã viết report.md". Bước 1–2 của TS-40 đọc `orchestration.md`, `pipelines/code-review.md`, `pipelines/security-audit.md` — chưa đổi (T12–T14), toàn TS chờ.
- Grep `planner|doc-writer|housekeeper|Không thuộc vai|chuyên gia` → 0.

## File đã ghi
- docs/features/agent-consolidation/handoff/verify-T20.md — tạo

## Agent sau cần biết
- S4: `qc-manager.md:9` cho lăng kính chạy `verify-tests`, `steps --grep` ngoài "xong khi" `verify:plan` (BR-14 câu cuối) — lệnh đọc, không phải lint/bộ test; có sẵn trước T20.
- S4 (câu 17): xem `handoff/verify-T19.md`.

## Câu hỏi mở
- Không có
