---
name: sj96-workflow-setup
description: Cài, cập nhật, gỡ phần mà `npx skills` không cài cho bộ agent-skills — 5 agent làm việc (Claude Code, Cursor, Codex, OpenCode, GitHub Copilot; công cụ khác dùng chế độ vai trò) + playbook lăng kính review, hook guard-acceptance (khoá acceptance/spec đã đóng băng), hook báo bản mới đầu phiên; xem phiên bản đang dùng và cách cập nhật. Dùng ngay sau `npx skills add sj96/agent-skills`, sau mỗi lần `npx skills update`, khi đầu phiên có thông báo "[agent-skills] Có bản mới", khi agent báo "guard-scope chưa cài", hoặc khi user hỏi cài/gỡ/cập nhật bộ skill.
license: MIT
compatibility: Cài agent gốc cho Claude Code, Cursor, Codex, OpenCode, GitHub Copilot CLI; công cụ khác dùng chế độ vai trò. Cần sh hoặc PowerShell 5.1+.
---

# sj96-workflow-setup

`npx skills` chỉ chép **skill**. Agent theo vai trò, hook bảo vệ và hook báo cập nhật nằm trong skill này và được cài bằng `setup`.

## Cài lần đầu

1. Cài toàn bộ skill ở cấp user (agent và hook cần đủ bộ, đặc biệt `sj96-work-pipeline`):
   ```
   npx skills add sj96/agent-skills -g --all
   ```
   Chỉ một số công cụ: `-a claude-code -a cursor -a codex -a opencode -a github-copilot`. Cài cấp project (bỏ `-g`) vẫn được, nhưng agent và hook luôn cài ở cấp user.
2. Chạy setup — **hỏi user trước** vì nó ghi vào thư mục cấu hình của từng công cụ (cấu hình cũ được sao lưu `.bak` lần đầu). Không ghi `--targets` thì setup tự phát hiện công cụ có trên máy (`~/.claude`, `~/.cursor`, `~/.codex`, `~/.config/opencode`, `~/.copilot`):

   | Shell | Lệnh |
   |---|---|
   | Windows (PowerShell) | `powershell -ExecutionPolicy Bypass -File <skill>/scripts/setup.ps1` |
   | macOS / Linux | `sh <skill>/scripts/setup.sh` |

   `<skill>` = thư mục chứa file này (cài `-g` cho Claude Code: `~/.claude/skills/sj96-workflow-setup`). Chỉ một số công cụ: thêm `--targets claude,codex,opencode,copilot` (tên: `claude`, `cursor`, `codex`, `opencode`, `copilot`).
3. Khởi động lại công cụ để nạp agent và hook. Codex: hook mới phải được user duyệt (trust) một lần trong giao diện Codex.

## setup cài gì

| Thành phần | Claude Code | Cursor | Codex | OpenCode | GitHub Copilot |
|---|---|---|---|---|---|
| 5 agent (`agents/`) | link `~/.claude/agents/workflow` → `agents/` | copy `generated/cursor/*.md` → `~/.cursor/agents` | copy `generated/codex/*.toml` → `~/.codex/agents` | copy `generated/opencode/*.md` → `~/.config/opencode/agents` (`mode: subagent`) | copy `generated/copilot/*.agent.md` → `~/.copilot/agents` |
| Hook guard-acceptance (`sj96-work-pipeline`) | `PreToolUse` | `preToolUse` | `PreToolUse` | — | — |
| Hook báo cập nhật (`scripts/update-check`) | `SessionStart` (`startup`) | — (dùng `npx skills check`) | `SessionStart` (`startup`) | — | — |
| Hook phạm vi agent (`guard-scope`) | nằm sẵn trong frontmatter từng agent | — (luật trong thân agent) | — | — | — |

Công cụ khác (`npx skills` hỗ trợ ~80): không có gì để cài — dùng **chế độ vai trò** (`sj96-work-pipeline/orchestration.md` mục "Theo công cụ"): agent chính đọc `agents/<vai>.md` làm brief cho subagent chung, hoặc tự đóng từng vai. Không có hook → luật acceptance/phạm vi do agent tự tuân thủ; báo user điều này một lần.
Model: `agents/models.conf` + `model`/`effort` trong frontmatter từng `agents/<tên>.md` (Claude Code). Cursor luôn `inherit`; Codex/OpenCode/Copilot map tầng strong/fast/default. Claude: mặc định chỉ `analyst` dùng opus; còn lại sonnet (xem comment đầu `models.conf`).

File agent do user tự viết trong các thư mục trên không bị ghi đè hay xoá — setup chỉ đụng file có dòng `Sinh bởi agents-sync`.

## Cập nhật

- **Thông báo:** đầu mỗi phiên (Claude Code, Codex), hook `update-check` so `VERSION` đang cài với `VERSION` trên GitHub — tối đa 1 lần gọi mạng/ngày, timeout 3 giây, lỗi mạng thì im lặng. Có bản mới → agent nhận dòng `[agent-skills] Có bản mới ...` và **phải báo user** kèm cách cập nhật; không tự cập nhật.
- **Cập nhật** (khi user đồng ý):
  ```
  npx skills update
  ```
  rồi chạy lại setup (bước 2 ở trên) để cập nhật agent và hook. Bản clone: `git pull` rồi `install.ps1` / `install.sh`.
- Kiểm thủ công: `npx skills check`, hoặc `update-check.sh --force` / `update-check.ps1 --force`.
- Tắt thông báo: đặt biến môi trường `AGENT_SKILLS_NO_UPDATE_CHECK=1`.
- Phiên bản đang dùng: file `VERSION` cạnh file này. Thay đổi từng bản: `CHANGELOG.md` của repo `sj96/agent-skills`.

## Gỡ

`setup.ps1 --uninstall` / `setup.sh --uninstall` (gỡ agent + hook), rồi `npx skills remove -g` và chọn các skill của bộ (gỡ skill).

## Sự cố thường gặp

| Triệu chứng | Cách xử lý |
|---|---|
| Agent báo "guard-scope chưa cài" | Thiếu skill `sj96-work-pipeline` ở `~/.claude/skills` hoặc trong project → cài đủ bộ (`--all`), chạy lại setup |
| Không thấy agent trong Claude Code | Chạy setup, khởi động lại Claude Code; kiểm `~/.claude/agents/workflow` trỏ đúng thư mục `agents/` |
| `setup.sh` báo dùng `setup.ps1` | Đang ở Git Bash trên Windows (symlink thành bản copy) → dùng `setup.ps1` |
| Hook Codex không chạy | Duyệt hook trong Codex; kiểm `[features] hooks` không bị tắt trong `~/.codex/config.toml` |

## Dành cho người bảo trì bộ skill

- Nguồn agent: `agents/<tên>.md` + `agents/_shared.md` (luật chung) + `agents/_guard-scope-hook.inc` (hook Claude Code, `agents-sync` gắn vào frontmatter) + `agents/models.conf`. Sửa xong chạy `agents-sync` (skill `sj96-work-pipeline`, `scripts/agents-sync.sh|.ps1`) để sinh `generated/` và mục "Phạm vi" — không sửa tay `generated/`.
- `VERSION` + mục đầu `CHANGELOG.md` phải trùng (conformance kiểm). Trước khi user yêu cầu release: mỗi lần đẩy lên GitHub tăng patch `0.0.x`; `1.0.0` chỉ khi user yêu cầu release.
- `source.conf`: repo + nhánh dùng cho kiểm cập nhật.
