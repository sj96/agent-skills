# Handoff — 4-acceptance
Agent: test-designer
Bước: 4-acceptance
Tạo bù: implementer 2026-12-03

## Quyết định
- Acceptance v2 (FROZEN 2026-12-02): 168 scenario TS-01…TS-168, checklist C-01…C-13; mọi scenario tự động hoá bằng `conformance.sh`, `guard-scope.test.sh`, `process-pipelines.sh` (không có spec Gauge).
- v2 chỉ khác v1 ở TS-18, TS-19 (đường dẫn sang vùng `spec` mà `implementer` không ghi được).
- Case mới hoặc đổi kỳ vọng chạy hai chiều FAIL → PASS (C-05).

## File đã ghi
- `docs/features/agent-consolidation/acceptance.md` — tạo (v2)
- `docs/features/agent-consolidation/acceptance-v1.md` — bản cũ do `restart` để lại

## Agent sau cần biết
- Ma trận R → TS → `acceptance.md:1. Độ phủ`; môi trường ENV-* → `acceptance.md:Môi trường chung`.
- Checklist → `acceptance.md:3. Checklist` (C-13: mọi bước sau khi `next` có hiệu lực phải có handoff).
- Hash đóng băng → `freeze.ini`; không sửa `acceptance.md`.

## Câu hỏi mở
- Không có
