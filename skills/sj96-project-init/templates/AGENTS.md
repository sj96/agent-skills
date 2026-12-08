# <Tên project> — Agent rules

Áp dụng cho mọi coding agent (Claude Code, Cursor, Codex). Ngắn gọn có chủ đích — chi tiết ở các file được trỏ tới, chỉ đọc mục liên quan.

- **Quy trình:** mọi task không tầm thường theo skill `sj96-work-pipeline`.
- **Agent:** session chính điều phối, giao việc cho 5 agent theo vai trò (`analyst`, `implementer`, `qc-engineer`, `verifier`, `reviewer`) theo `sj96-work-pipeline/orchestration.md`; `reviewer` review theo lăng kính (`solution-architect`, `tech-lead`, `qc-manager`, `ui-ux-engineer`, `technical-consultant`, `security-auditor`), không review thứ chính nó viết; agent không hỏi user trực tiếp — câu hỏi kèm phương án trả về session chính. Kế hoạch tổng ở `docs/work-plan.md`; kiến trúc đánh giá trước khi thiết kế (`analysis.md` 6.4).
- **Quy ước:** `docs/conventions.md` — kiến trúc, thư mục, naming, coding/testing rule. Đặt code mới theo bảng "Đặt code mới ở đâu", không tự khám phá để đoán.
- **Kiểm tra máy:** `pipeline-check lint` phải PASS. Không tự soát lại những gì lint đã kiểm; không sửa/nới luật lint hoặc conventions khi chưa có user đồng ý.
- **Knowledge:** lesson theo project ở `docs/knowledge/index.md` (grep theo tag, skill `sj96-shared-knowledge`).

## Điểm đặc thù của project
<3–7 dòng: điều agent dễ làm sai nhất ở project này, vd: "mọi API call qua `src/core/http`", "không sửa file generated trong `gen/`">
