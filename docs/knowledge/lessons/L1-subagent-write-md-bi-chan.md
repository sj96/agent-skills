# L1 — Subagent bị Write từ chối ghi file `.md` báo cáo → trả toàn văn, điều phối viên chép

- **Trạng thái:** active
- **Gặp:** 2 lần · lần cuối 2026-12-02
- **Bước sai gốc:** Phân tích
- **Nguyên nhân:** Claude Code chặn subagent `analyst` ghi `docs/features/<slug>/analysis.md` với thông báo "Subagents should return findings as text"; cùng phiên, `planner`, agent project-init và `technical-consultant` ghi `.md` bình thường — điều kiện chặn chưa xác định (có thể theo tên/loại file).
- **Cách phòng:** brief mọi agent ghi file `.md`: "bị chặn thì không tìm đường khác, trả toàn văn bọc ````markdown"; điều phối viên chép nguyên văn vào đúng đường dẫn rồi chạy `verify`. W3 (`agent-consolidation`) cân nhắc đưa câu này vào `orchestration.md`.
- **Nguồn:** agent-skills — docs/features/rust-toolkit/analysis.md, docs/features/agent-consolidation/analysis.md (phiên 2026-12-01/02)
