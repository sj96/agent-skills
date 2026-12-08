# agent-skills

![version](https://img.shields.io/badge/version-0.0.4-blue) ![license](https://img.shields.io/badge/license-MIT-green)

Bộ **skill + agent theo vai trò** cho các coding agent: Claude Code, Cursor, Codex, OpenCode, GitHub Copilot (agent riêng), và mọi công cụ `npx skills` hỗ trợ (chế độ vai trò). Agent làm việc theo một quy trình có kiểm soát: phân tích từ góc nhìn người dùng → đánh giá kiến trúc → acceptance đóng băng → triển khai song song → kiểm thử → review mục tiêu. Các bước được kiểm bằng script, không dựa vào việc agent tự soát.

## Cài đặt

Cần Node.js ≥ 22.20 (cho `npx skills`). Windows: PowerShell 5.1+ (có sẵn) và Git for Windows (Claude Code dùng Git Bash để chạy hook).

**1. Cài skill** (cấp user, đủ bộ):

```sh
npx skills add sj96/agent-skills -g --all
```

Chỉ một số công cụ: `npx skills add sj96/agent-skills -g -a claude-code -a cursor -a codex -a opencode -a github-copilot`.

**2. Cài agent + hook.** `npx skills` chỉ chép skill. Agent theo vai trò, hook bảo vệ và hook báo cập nhật được cài bằng setup của skill `sj96-workflow-setup`. Không ghi `--targets` thì setup tự phát hiện công cụ có trên máy (`~/.claude`, `~/.cursor`, `~/.codex`, `~/.config/opencode`, `~/.copilot`) và sao lưu `.bak` cấu hình cũ ở lần đầu.

| Hệ điều hành | Lệnh |
|---|---|
| Windows | `powershell -ExecutionPolicy Bypass -File "$HOME\.claude\skills\sj96-workflow-setup\scripts\setup.ps1"` |
| macOS / Linux | `sh ~/.claude/skills/sj96-workflow-setup/scripts/setup.sh` |

Không có Claude Code thì skill nằm ở thư mục skill của công cụ bạn dùng (vd `~/.agents/skills/`, `~/.cursor/skills/`): thay đường dẫn tương ứng. Có thể nhờ agent: *"cài agent và hook của sj96-workflow-setup"*.

| Công cụ | Agent | Hook (khoá acceptance, báo cập nhật) |
|---|---|---|
| Claude Code | `~/.claude/agents/workflow/` (+ hook phạm vi từng agent) | có |
| Cursor | `~/.cursor/agents/` | khoá acceptance (báo cập nhật: `npx skills check`) |
| Codex | `~/.codex/agents/` | có |
| OpenCode | `~/.config/opencode/agents/` | không |
| GitHub Copilot | `~/.copilot/agents/` | không |
| Công cụ khác | không cài — chế độ vai trò: agent chính đọc file vai trò và giao cho subagent chung hoặc tự đóng từng vai | không |

**3. Khởi động lại** công cụ. Codex: duyệt (trust) hook mới một lần.

## Cập nhật

> **Đã cài bản tên cũ** (`work-pipeline`, `shi-work-pipeline`... chưa có tiền tố `sj96-`): gỡ các skill tên cũ (`npx skills remove -g`), cài lại bằng lệnh ở bước 1, rồi chạy lại setup. Setup tự thay link agent và hook trỏ vào tên cũ. Bản clone: `install.ps1` / `install.sh` tự gỡ các link cũ bị hỏng.

- **Thông báo tự động:** đầu mỗi phiên Claude Code/Codex, hook kiểm phiên bản trên GitHub (tối đa 1 lần/ngày, timeout 3 giây, lỗi mạng thì im lặng). Có bản mới thì agent báo kèm cách cập nhật. Tắt: `AGENT_SKILLS_NO_UPDATE_CHECK=1`.
- **Kiểm thủ công:** `npx skills check`.
- **Cập nhật:** `npx skills update`, rồi chạy lại setup (bước 2) để cập nhật agent và hook.
- Thay đổi từng phiên bản: [CHANGELOG.md](CHANGELOG.md).

## Gỡ

Chạy setup với `--uninstall` (gỡ agent + hook), rồi `npx skills remove -g` và chọn các skill của bộ.

## Có gì bên trong

**Skill** (`skills/` — chuẩn `npx skills`, mỗi skill một thư mục `skills/sj96-<tên>/SKILL.md`):

| Skill | Dùng khi |
|---|---|
| `sj96-work-pipeline` | Mọi việc không tầm thường: chọn pipeline — **triển khai** (feature, sửa lỗi, thay đổi nhỏ, refactor, nâng cấp, migration, hạ tầng, gỡ tính năng, hiệu năng, sửa dữ liệu, UI từ thiết kế, thiết kế UI/UX), **tài liệu/test** (tài liệu, thiết kế test, automation, spike, dọn dẹp), **báo cáo** (sự cố, release, phân tích, review, kiểm thử, audit bảo mật, lập kế hoạch); checkpoint, acceptance đóng băng, điều phối agent song song, chạy trên môi trường thật chỉ khi user duyệt từng lần |
| `sj96-project-init` | Lần đầu làm việc trong một project: quy ước + bộ lint chạy bằng 1 lệnh |
| `sj96-test-design` | Test scenario / test plan bằng kỹ thuật chuẩn; tag severity `s1–s3` × area `a1–a4` |
| `sj96-unit-testing` | Unit test truy vết quy tắc, coverage, mutation |
| `sj96-gauge-automation` | Automation specification-driven bằng Gauge + thư viện step dùng chung |
| `sj96-api-testing` · `sj96-web-automation` · `sj96-mobile-automation` | Lớp API / trình duyệt / thiết bị dưới Gauge |
| `sj96-doc-writing` | Tài liệu theo người đọc; đăng Confluence/Jira/Docs |
| `sj96-housekeeping` | Dọn thứ không còn dùng, có bằng chứng |
| `sj96-shared-knowledge` | Bài học dùng chung mọi project |
| `sj96-expert-review` | Quy trình + playbook review cho agent chuyên gia và reviewer |
| `sj96-workflow-setup` | Cài/cập nhật agent + hook; phiên bản |

**Agent** (`skills/sj96-workflow-setup/agents/`, sinh sẵn bản Cursor/Codex/OpenCode/Copilot trong `generated/`): mỗi agent chỉ được đọc/sửa các vùng được phép (Claude Code chặn bằng hook).

| Agent làm việc | `analyst`, `implementer`, `qc-engineer`, `verifier`, `reviewer` |
|---|---|
| Lăng kính review (playbook `sj96-expert-review`, do `reviewer` thực hiện) | `solution-architect`, `technical-consultant`, `qc-manager`, `tech-lead`, `ui-ux-engineer`, `security-auditor` |

Điều phối viên chạy `pipeline-check next` và giao theo dòng `NEXT`; `analyst` giữ `docs/work-plan.md` khi được giao kế hoạch tổng.

**Song song:** việc không phụ thuộc nhau giao cùng lúc; task sau `freeze` xếp đợt bằng `pipeline-check waves`; mỗi agent ghi `changelog/T<n>.md`, điều phối viên gộp bằng `pipeline-check merge-changelog`.

**Hook:**

- `guard-acceptance`: khoá acceptance/spec đã đóng băng.
- `guard-scope`: phạm vi từng agent (Claude Code).
- `update-check`: báo bản mới.

## Bắt đầu dùng

Trong một project, nói với agent: *"khởi tạo project"* (skill `sj96-project-init`), rồi giao việc như bình thường. Việc không tầm thường sẽ đi theo `sj96-work-pipeline`, có hai điểm dừng để bạn duyệt: sau khi chốt output, và sau acceptance + task list.

## Phiên bản

Bắt đầu từ `0.0.1`. Trước bản phát hành chính thức, mỗi lần cập nhật tăng patch (`0.0.x`). `1.0.0` là bản phát hành chính thức đầu tiên; sau đó theo [SemVer](https://semver.org/).

## Phát triển bộ skill

```sh
git clone https://github.com/sj96/agent-skills.git
cd agent-skills
powershell -ExecutionPolicy Bypass -File install.ps1        # Windows
sh install.sh                                               # macOS / Linux
sh skills/sj96-work-pipeline/tests/conformance.sh           # kiểm script sh và PowerShell cho cùng kết quả
```

Windows: thêm `C:\Program Files\Git\bin` vào PATH (không dùng `Git\usr\bin`) trước khi chạy `pipeline-check lint` bằng bản `.ps1`.

`install.*` link skill từ bản clone (sửa là có hiệu lực ngay), sinh lại agent cho Cursor/Codex/OpenCode/Copilot, rồi chạy cùng setup như người dùng. Luật làm việc trong repo nằm ở [AGENTS.md](AGENTS.md).

## License

[MIT](LICENSE)
