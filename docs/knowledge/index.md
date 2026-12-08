# Lessons index — agent-skills

Chỉ chứa lesson `active`. 1 dòng/lesson, tự đủ dùng. Chi tiết: `lessons/<ID>-<slug>.md`. Quy ước: skill `sj96-shared-knowledge`.
Lesson của riêng repo này dùng ID `L<n>`. Lesson áp dụng cho mọi project (công cụ, framework, quy trình) ghi vào `skills/sj96-shared-knowledge/` với ID `S<n>`.

**Tag vocabulary:** <!-- thêm tag ở đây trước khi dùng -->
`#script` `#powershell` `#sh` `#encoding` `#eol` `#yaml` `#npx-skills` `#hook` `#install` `#test` `#env` `#build` `#agent`

| ID | Tags | Quy tắc | Dấu hiệu nhận biết |
|---|---|---|---|
| L1 | #agent #test | Subagent Claude Code có thể bị Write từ chối khi ghi file `.md` dạng báo cáo ("Subagents should return findings as text") — brief luôn dặn: bị chặn thì trả toàn văn, điều phối viên chép vào đúng đường dẫn (user đồng ý 2026-12-02) | Agent báo "Write từ chối ... return findings as text"; file kế hoạch (`analysis.md`) không có trên đĩa sau khi agent xong |
