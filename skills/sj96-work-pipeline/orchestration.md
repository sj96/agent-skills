# Điều phối bằng agent

> Thuộc skill `sj96-work-pipeline` (khung chung ở `SKILL.md`). Đường dẫn `templates/`, `scripts/`, `pipelines/` tính từ thư mục skill.

Session chính là **điều phối viên**: chọn pipeline, giao việc cho agent theo vai trò, gộp kết quả, trình checkpoint, hỏi user, chạy `freeze`/`restart`/`merge-changelog`, làm Release. Agent làm phần việc của mình rồi trả báo cáo; **agent không hỏi user** (subagent không hỏi được) — câu hỏi đi qua điều phối viên. Điều phối viên không tự làm việc của một vai khi agent của vai đó có sẵn (trừ pipeline Thay đổi nhỏ).

## Agent

| Agent (skill `sj96-workflow-setup`, thư mục `agents/`) | Việc | Model (tầng) |
|---|---|---|
| `planner` | kế hoạch tổng `docs/work-plan.md`: hạng mục, thứ tự, phụ thuộc, song song, việc tiếp theo | mạnh |
| `analyst` | bước 1–3 (thiết kế base), 5 (break task); rà ngược khi fix loop / bắt đầu lại | mạnh |
| `test-designer` | bước 4 (acceptance, spec Gauge); pipeline Thiết kế test | mạnh |
| `implementer` | bước 6 — một task code hoặc một lỗi mỗi lần | theo session |
| `automation-engineer` | task automation (step implementation, khám phá app); pipeline Automation | nhanh |
| `doc-writer` | task tài liệu; pipeline Tài liệu | theo session |
| `verifier` | bước 7 — sau mỗi task và lượt chạy cuối; không sửa code | mạnh |
| `housekeeper` | pipeline Dọn dẹp (skill `sj96-housekeeping`) | nhanh |
| `reviewer` | cổng **kế hoạch** (`reviews/reviewer-plan.md`) và cổng **hoàn thành** (`reviews/reviewer-done.md`) | mạnh |
| `solution-architect` | bước 3 — kiến trúc tổng thể (mục 6.4), ADR; review kế hoạch | mạnh |
| `technical-consultant` | phương án công nghệ, rủi ro; review kế hoạch; pipeline Spike | mạnh |
| `qc-manager` | review chiến lược test + acceptance | mạnh |
| `tech-lead` | review task breakdown; review code task lớn/chạm module lõi | mạnh |
| `ui-ux-engineer` | 3.3–3.5 khi đổi UI (quan sát app thật); review trải nghiệm | mạnh |

Cột Model áp dụng cho Claude Code (và mức suy luận của Codex). Cursor: mọi agent `inherit` — model user chọn trong Cursor. OpenCode, Copilot: model của session, trừ khi user ghi vào `models.conf`.

## Giao việc theo pipeline

`∥` = chạy song song (giao trong cùng một lượt). `→` = chờ việc trước xong. ¹ khi `Đổi UI/UX: Có`. ² khi `Công nghệ mới: Có` hoặc mức ảnh hưởng Cao trở lên.

| Pipeline | Phân tích (1–2) | Kiến trúc, acceptance, task (3–5) | Triển khai + kiểm (6–7) | Cổng xong |
|---|---|---|---|---|
| Feature | `analyst` ∥ `ui-ux-engineer`¹ ∥ `technical-consultant`² → `analyst` gộp | `solution-architect` (6.4) ∥ `test-designer` → `analyst` (base + break task) | theo task: `implementer` / `automation-engineer` / `doc-writer`; mỗi task xong → `verifier` ∥ `tech-lead` (task lớn/lõi) | `verifier` lượt cuối → `reviewer` |
| Sửa lỗi | `analyst` (tiếp nhận, root cause) ∥ `implementer` (unit test tái hiện) hoặc `test-designer` (scenario Gauge tái hiện) | `solution-architect`² ∥ `test-designer` (scenario lỗi + regression) → `analyst` (task) | `implementer` → `verifier` | `verifier` → `reviewer` |
| Refactor | `analyst` ∥ `technical-consultant`² | `solution-architect` ∥ `test-designer` (regression) → `analyst`; task "test cho hành vi hiện tại" đứng đầu | như Feature | như Feature |
| Automation | `analyst` ∥ `automation-engineer` (khám phá, `exploration-*.md`) | `test-designer` (spec, expected nguyên gốc) → `analyst` (task theo màn/endpoint) | `automation-engineer` theo task; mobile: một thiết bị — một agent | `verifier` → `reviewer` |
| Thiết kế test | `analyst` (khi chưa có `analysis.md`) | `test-designer` (bảng độ phủ → scenario; chia theo module ∥ khi lớn) | — | `qc-manager` |
| Tài liệu | `analyst` (người đọc, nguồn) | `doc-writer` (dàn ý) → `analyst` (task theo mục) | `doc-writer` theo mục ∥ → `verifier` (lint, scenario review) | `reviewer` (+ `solution-architect` cho ADR/kiến trúc) |
| Spike | `technical-consultant` (mỗi phương án một agent ∥ khi ≥ 3 phương án) ∥ `solution-architect` (câu hỏi kiến trúc) → điều phối viên gộp bảng so sánh | — | — | user |
| Dọn dẹp | `housekeeper` quét (chia theo nhóm ∥: code, dependency, asset, tài liệu/Gauge) | user duyệt danh sách → `tech-lead` review | `housekeeper` xoá theo nhóm, tuần tự (mỗi nhóm build + test) → `verifier` | `reviewer` |
| Thay đổi nhỏ | session chính làm trực tiếp, không agent | | | |

Review kế hoạch (mọi pipeline có acceptance): mọi chuyên gia bắt buộc **∥** → sửa S1/S2 theo chủ file **∥** → review lại **chỉ** vai có phát hiện → `reviewer` (`reviewer-plan`) → `verify --stage plan` → checkpoint. `planner` được gọi khi nhận việc (∥ với phân tích), sau mỗi checkpoint/cổng, khi bị chặn, khi xong.

## Song song

1. **Giao mọi việc sẵn sàng cùng lúc, không giới hạn số agent** — nhiều lời gọi agent trong **một** tin nhắn (Claude Code: nhiều tool call `Agent`; chạy nền khi điều phối viên còn việc khác). Không gọi từng agent rồi ngồi chờ khi việc kế tiếp không phụ thuộc nó.
2. **Chỉ chờ đúng thứ cần:** việc bắt đầu ngay khi phụ thuộc của nó xong, không chờ cả đợt/cả giai đoạn.
3. **Tài nguyên độc quyền chạy lần lượt:** một thiết bị mobile — một agent; tài khoản/dữ liệu test dùng chung không cô lập được — một agent. Còn lại không xếp hàng.
4. **Mỗi file một chủ khi chạy song song:**

| File | Ai ghi |
|---|---|
| `changelog/T<n>.md` | agent làm task T<n> — **không** ghi `changelog.md`; điều phối viên chạy `merge-changelog` trước lượt chạy cuối (`verify --stage done` báo nếu còn file chưa gộp) |
| `tasks.md` | `analyst` (bước 5); sau `freeze`: điều phối viên (trạng thái, lịch sử lỗi từ báo cáo agent) và `verifier` lượt cuối (Kết quả acceptance — chạy một mình) |
| `reviews/<vai>.md` | chuyên gia của vai đó |
| `docs/work-plan.md` | `planner` |
| file trong bảng Output của task | agent làm task đó; hai task chung file không chạy cùng lúc (`waves` xếp đợt sau) |

**Đồ thị trước triển khai (Feature; pipeline khác lấy phần tương ứng theo bảng trên):**

```text
nhận việc ─┬─ planner
           ├─ analyst (1–2) ─────────────┐
           ├─ ui-ux-engineer¹ (3.3–3.5) ─┼─→ analyst gộp → checkpoint 1
           └─ technical-consultant² ─────┘
checkpoint 1 ─┬─ solution-architect (6.4) ──┬─→ analyst (base + break task)
              └─ test-designer (acceptance) ┘     6.4 = Cần thiết kế lại → dừng nhánh, planner thêm refactor tiền đề
break task ─→ chuyên gia ∥ → sửa ∥ → reviewer-plan → verify --stage plan → checkpoint 2 → freeze
```

**Vòng triển khai (sau `freeze`, tự chạy tới khi xong):**

```text
lặp:
  pipeline-check waves <feature>        → "Giao ngay: T…" (đợt 1 trừ task đang chạy)
  đặt các task đó `doing` trong tasks.md → giao tất cả trong một lượt
  mỗi khi một agent trả về:
    ghi trạng thái + lịch sử lỗi vào tasks.md
    verifier (task đó) ∥ tech-lead (task lớn/lõi) ∥ chạy lại waves → giao ngay task mới sẵn sàng
    verifier FAIL → giao lại agent đã làm kèm nguyên báo cáo lỗi (task giữ `doing`)
    verifier PASS → `done`  (task phụ thuộc chỉ bắt đầu sau `done`)
    agent báo "dừng fix loop" → `blocked (…)`, analyst rà ngược; task khác vẫn chạy
hết task → merge-changelog → verifier lượt cuối → reviewer-done → verify --stage done → Release
```

`waves` dựa vào cột `Phụ thuộc` và bảng Output (đường dẫn trong backtick) của từng task: task `blocked` và mọi task phụ thuộc nó được liệt kê riêng, không chặn phần còn lại. Task chung file với task đang chạy → đợt sau (không chạy cùng lúc).

Kiểm sau một task khi task khác đang chạy: `verifier` chỉ tính lỗi lint/unit test thuộc file của task đó (bảng Output); lỗi ở file của task khác ghi "ngoài task" — lượt chạy cuối bắt tất cả.

**Chỉ quay về user khi:** agent có câu hỏi; BLOCKED (môi trường, thiết bị, quyền) mà không còn task nào chạy được; vi phạm S1; phát sinh làm tăng phạm vi; lỗi thiết kế hoặc scenario không thể đạt; chọn thiết bị khi có nhiều thiết bị; xong.

## Review kế hoạch bắt buộc

Theo `analysis.md` mục 2 (`Pipeline`, `Đổi UI/UX`, `Công nghệ mới`) và mức ảnh hưởng mục 7; script tính danh sách và kiểm:

| Điều kiện | Chuyên gia |
|---|---|
| Pipeline Feature, Refactor | `solution-architect`, `tech-lead`, `qc-manager` |
| Pipeline Sửa lỗi | `tech-lead`, `qc-manager` (+ `solution-architect` khi mức ảnh hưởng Cao trở lên) |
| Pipeline Automation | `tech-lead`, `qc-manager` |
| Pipeline Thiết kế test | `qc-manager` |
| Pipeline Dọn dẹp | `tech-lead` |
| `Đổi UI/UX: Có` | + `ui-ux-engineer` |
| `Công nghệ mới: Có` hoặc mức ảnh hưởng Cao trở lên | + `technical-consultant` |
| Mọi pipeline có acceptance | + `reviewer` (`reviewer-plan`, rồi `reviewer-done` trước khi báo xong) |

File review theo `templates/review.md`; review là sản phẩm quy trình, không ghi changelog của feature. S2 chỉ được để lại khi user chấp nhận (`Chấp nhận — user đồng ý <ngày>`); S1 luôn phải xử lý.

## Phạm vi (đọc gì, sửa gì)

`scope.conf` cạnh file này là nguồn duy nhất: project chia thành vùng (`analysis`, `plan`, `acceptance`, `spec`, `automation`, `code`, `docs`, `locked`, `secret`...), mỗi agent có danh sách vùng được đọc và được sửa. Claude Code: hook `scripts/guard-scope.sh` trong frontmatter từng agent chặn trước khi tool chạy (Read/Grep/Edit/Write/Bash/PowerShell — kể cả lệnh shell ghi file, `pipeline-check freeze|restart|cleanup`, `git commit|push|reset|checkout|clean`). Công cụ khác: bảng phạm vi nằm trong thân agent (mục "Phạm vi", do `agents-sync` sinh), agent tự tuân thủ — điều phối viên so file agent báo đã đổi với vùng được sửa.

- Agent bị chặn → trả về điều phối viên (file nào, vì sao). Điều phối viên giao cho agent có quyền, tự làm phần thuộc quyền điều phối, hoặc hỏi user — **không** nới `scope.conf` để cho qua; đổi phạm vi là quyết định của user.
- Không agent nào sửa: `locked` (quy ước, `pipeline.conf`, lint config đóng băng, `freeze.ini`, acceptance cũ), `core`, `approval`, `secret`, `CHANGELOG.md` gốc, `docs/knowledge/` — điều phối viên làm (lint config/quy ước: khi user đồng ý).
- Đường dẫn vùng theo project: `zone.*` trong `docs/pipeline.conf` (skill `sj96-project-init`). Xem file thuộc vùng nào: `sh scripts/guard-scope.sh --agent <tên> --explain <file>...`.

## Giao việc (brief)

Agent chỉ biết những gì được giao: pipeline, đường dẫn project + feature, task ID / scenario, việc cụ thể, ràng buộc đã chốt với user, câu trả lời user liên quan, **task đang chạy song song và file của chúng** (không đụng). Không dán lại nội dung file — trỏ đường dẫn.

## Theo công cụ

| Công cụ | Agent cài ở (skill `sj96-workflow-setup`) | Gọi agent |
|---|---|---|
| Claude Code | `~/.claude/agents/workflow/` + hook `guard-scope` | tool `Agent` với `subagent_type: <tên>`; nhiều lời gọi trong một tin nhắn để chạy song song |
| Cursor | `~/.cursor/agents/` | "dùng agent `<tên>` để …" |
| Codex | `~/.codex/agents/*.toml` | "dùng agent `<tên>` để …" |
| OpenCode | `~/.config/opencode/agents/` (`mode: subagent`) | `@<tên>` hoặc để session chính giao qua tool task |
| GitHub Copilot (CLI, IDE) | `~/.copilot/agents/*.agent.md` | chọn agent `<tên>` / "dùng agent `<tên>` để …" |
| Công cụ khác (`npx skills` hỗ trợ ~80) | không cài — **chế độ vai trò** | xem dưới |

Công cụ không chạy được nhiều agent cùng lúc: giữ nguyên thứ tự theo `waves`, chạy lần lượt từng task của đợt; quy tắc file một chủ (`changelog/T<n>.md` + `merge-changelog`) vẫn áp dụng để hồ sơ giống nhau giữa các công cụ.

**Chế độ vai trò** (agent chưa cài, hoặc công cụ không có agent theo tên):
- Công cụ có subagent chung: giao cho subagent chung, brief = thân file `sj96-workflow-setup/agents/<vai>.md` (gồm mục Phạm vi — là luật) + brief việc như trên. Song song như agent có tên.
- Công cụ không có subagent: session chính tự đóng từng vai — trước mỗi việc đọc file vai, mở đầu bằng "Vai: `<tên>`", chỉ sửa vùng của vai, trả báo cáo theo mục "Trả về" của vai rồi mới chuyển vai. Review chuyên gia vẫn ghi `reviews/<vai>.md`; cổng `verify` không đổi.
- Báo user một lần: cài agent bằng skill `sj96-workflow-setup` nếu công cụ hỗ trợ.

Agent chuyên gia và `reviewer` làm theo skill `sj96-expert-review` (playbook từng vai). Sửa agent: chỉ sửa `sj96-workflow-setup/agents/<tên>.md` (+ `models.conf`), rồi chạy `scripts/agents-sync` (sh/ps1) để sinh lại bản Cursor/Codex/OpenCode/Copilot; `agents-sync --check` FAIL nghĩa là bản sinh đã lệch.
