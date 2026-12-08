# agent-skills — Conventions

> **Version:** 1 · **Cập nhật:** 2026-12-01 · User xác nhận 2026-12-01
> Quy ước bắt buộc cho người và agent. Mỗi rule có ID, **Mức độ** và cách kiểm. `Kiểm bằng` = tên nhóm/luật lint trong `docs/pipeline.conf`, hoặc `review` nếu máy không kiểm được.
> **Mức độ** S1–S4 theo skill `sj96-project-init` → `standards/severity.md`: quyết định vi phạm có sẵn được xử lý thế nào (S1 sửa ngay · S2/S3 vào `docs/debt.md` có hạn · chỉ S4 được bỏ qua).
> Agent: chỉ đọc mục liên quan đến việc đang làm. Rule `lint` không cần tự soát — chạy `pipeline-check lint`.
> Mỗi rule ghi nguồn ở cuối cột Rule. Project có sẵn: knowledge của dự án (AGENTS.md, README, CHANGELOG, code, git log) đứng trước chuẩn mặc định của skill.
> File này được đóng băng cùng acceptance của mỗi feature; sửa cần user đồng ý (skill `sj96-project-init`, mục "Cập nhật về sau").

## 1. Stack
| Thành phần | Lựa chọn | Phiên bản |
|---|---|---|
| Ngôn ngữ | Markdown (skill, agent, template), POSIX sh, Windows PowerShell | PowerShell 5.1+ (nguồn: README#Cài đặt) |
| Framework | Đặc tả Agent Skills, phân phối qua `npx skills` | Node.js ≥ 22.20 cho `npx skills` (nguồn: README#Cài đặt) |
| Test | `skills/sj96-work-pipeline/tests/conformance.sh` (gồm `guard-scope.test.sh`, `process-pipelines.sh`) | sh của Git for Windows / macOS / Linux (nguồn: README#Phát triển bộ skill) |
| Build/package | Không build. Cài: `npx skills add sj96/agent-skills -g --all` + setup của `sj96-workflow-setup`; bản clone: `install.ps1` / `install.sh` | Phiên bản ở `skills/sj96-workflow-setup/VERSION` (nguồn: AGENTS.md#Bảo trì) |
| Rust | **Chưa chốt.** Sắp thêm Cargo workspace thay `pipeline-check`/`guard-*`/`agents-sync`/setup bằng binary; vị trí crate, naming, lint (`cargo fmt`/`clippy`/test) bổ sung vào file này **sau quyết định kiến trúc** | — (nguồn: user 2026-12-01) |

## 2. Kiến trúc

Repo phân phối một **bộ skill**: mỗi skill là một thư mục độc lập cài được riêng bằng `npx skills`; skill trỏ tới nhau bằng tên (`sj96-<tên>`), không bằng đường dẫn tuyệt đối. Script dùng chung nằm trong `sj96-work-pipeline/scripts/`; phần cài đặt (agent, hook) nằm trong `sj96-workflow-setup/`.

```
sj96-workflow-setup/agents/*.md + models.conf  ──agents-sync──▶  sj96-workflow-setup/generated/{cursor,codex,opencode,copilot}
sj96-work-pipeline/scope.conf ──agents-sync──▶ mục "## Phạm vi" trong agents/*.md
sj96-work-pipeline/scripts/{pipeline-check,guard-acceptance,agents-sync}.{sh,ps1}, guard-scope.sh
        ▲ được gọi bởi                    ▲ kiểm bởi
skill khác (SKILL.md, template)      sj96-work-pipeline/tests/*.sh
sj96-workflow-setup/scripts/setup.{sh,ps1}, install.{sh,ps1} → cài skill/agent/hook vào thư mục của công cụ
```

| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| ARCH-01 | Mỗi skill là `skills/sj96-<tên>/SKILL.md` (bố cục chuẩn `npx skills`); frontmatter chỉ gồm `name`, `description`, `license`, `compatibility`, `metadata`, `allowed-tools`; `name` = tên thư mục; `description` là YAML hợp lệ và không chứa `<` `>` (nguồn: AGENTS.md#Bảo trì; CHANGELOG 0.0.3) | S2 | conformance: skill-names / structure.each_dir_has |
| ARCH-02 | Agent viết một nguồn duy nhất ở `sj96-workflow-setup/agents/` + `models.conf`; bản Cursor/Codex/OpenCode/Copilot trong `generated/` chỉ sinh bằng `agents-sync`, không sửa tay (nguồn: AGENTS.md#Bảo trì) | S2 | agents: agents-sync --check |
| ARCH-03 | Script có hai bản `.sh` + `.ps1` cùng logic, cùng output; ngoại lệ: `guard-scope.sh` chỉ bản sh, file trong `tests/` chỉ bản sh (nguồn: AGENTS.md#Bảo trì; codebase 6 cặp + 4 file chỉ sh) | S2 | conformance: so output sh ↔ ps |
| ARCH-04 | Phạm vi đọc/sửa của agent khai báo trong `sj96-work-pipeline/scope.conf`; mục "## Phạm vi" của agent sinh từ đó (nguồn: AGENTS.md#Agent theo vai trò; header agents-sync.sh) | S2 | guard-scope / agents |
| ARCH-05 | Skill tham chiếu skill khác bằng tên `sj96-<tên>` hoặc đường dẫn tương đối trong bộ (`../sj96-<tên>/...`), không đường dẫn tuyệt đối của máy (nguồn: codebase — mọi SKILL.md; README#Cài đặt: skill nằm ở thư mục khác nhau theo công cụ) | S2 | review |

## 3. Cấu trúc thư mục

- **Loại dự án:** tooling (bộ skill + script + tài liệu).
- **Profile:** không áp profile S/M/L của `standards/folder-structure.md` — bố cục do `npx skills` quy định (một cấp `skills/sj96-<tên>/`). Không đặt `scale.*` trong `pipeline.conf` (xem Câu hỏi trong `docs/init-gap-report.md`).
- **Lịch sử nâng cấp:** 1 — 2026-12-01 — khởi tạo từ bố cục hiện có.

```
.
├── AGENTS.md, CLAUDE.md        luật cho agent làm việc trong repo (CLAUDE.md = @AGENTS.md)
├── README.md, CHANGELOG.md, LICENSE
├── install.ps1, install.sh     cài từ bản clone (link skill, sinh agent, chạy setup)
├── docs/                       pipeline.conf, conventions.md, debt.md, features/, knowledge/ (sj96-work-pipeline)
└── skills/
    ├── sj96-<tên>/SKILL.md     mỗi skill một thư mục; templates/, standards/, reference/... tuỳ skill
    ├── sj96-work-pipeline/     scripts/ (pipeline-check, guard-*, agents-sync), tests/, pipelines/, steps/, scope.conf
    ├── sj96-shared-knowledge/  index.md + lessons/ (lesson dùng chung S<n>)
    └── sj96-workflow-setup/    VERSION, agents/ (nguồn), generated/ (sinh), scripts/ (setup, update-check)
```

### Đặt code mới ở đâu
| Muốn thêm | Đặt ở | Ví dụ |
|---|---|---|
| Skill mới | `skills/sj96-<tên>/SKILL.md` (+ `templates/`, `standards/`... nếu cần) | `skills/sj96-doc-writing/SKILL.md` |
| Pipeline mới của work-pipeline | `skills/sj96-work-pipeline/pipelines/<tên>.md` + bảng chọn pipeline (SKILL.md) + ma trận `orchestration.md` + hợp đồng trong `tests/process-pipelines.sh` | `pipelines/migration.md` |
| Script công cụ | `skills/sj96-work-pipeline/scripts/<tên>.sh` + `<tên>.ps1` | `pipeline-check.sh/.ps1` |
| Script cài đặt / cập nhật | `skills/sj96-workflow-setup/scripts/` | `setup.sh/.ps1` |
| Test cho script/quy trình | `skills/sj96-work-pipeline/tests/conformance.sh` (section mới thêm vào `SECTIONS`) hoặc `guard-scope.test.sh` cho hook phạm vi | `section lintp setup_lint` |
| Agent theo vai trò | `skills/sj96-workflow-setup/agents/<tên>.md` + tầng model trong `models.conf`, rồi chạy `agents-sync` | `agents/reviewer.md` |
| Template tài liệu | `skills/<skill>/templates/<tên>.md` | `sj96-project-init/templates/debt.md` |
| Lesson dùng chung mọi project | `skills/sj96-shared-knowledge/lessons/S<n>-<slug>.md` + dòng trong `index.md` | `S3-stryker-windows-exit-code.md` |
| Lesson của chính repo này | `docs/knowledge/lessons/L<n>-<slug>.md` + dòng trong `docs/knowledge/index.md` | |
| Tài liệu một việc theo pipeline | `docs/features/<slug>/` | |
| Code Rust | **Chưa chốt** — chờ quyết định kiến trúc | |

| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| DIR-01 | Bắt buộc có: `CHANGELOG.md`, `skills/sj96-workflow-setup/VERSION`, `skills/sj96-work-pipeline/tests/conformance.sh`, `docs/features/`, `docs/knowledge/index.md` (nguồn: AGENTS.md#Bảo trì; skill sj96-project-init) | S3 | structure.required |
| DIR-02 | Không có file sao lưu/tạm `*.bak`, `*.orig`, `*.tmp` trong cây làm việc (nguồn: .gitignore) | S4 | structure.forbidden |
| DIR-03 | Mỗi thư mục trực tiếp trong `skills/` là một skill có `SKILL.md` (nguồn: AGENTS.md#Bảo trì; codebase 13/13) | S2 | structure.each_dir_has |
| DIR-04 | Thành phần mới đặt theo bảng "Đặt code mới ở đâu"; loại chưa có trong bảng → ghi "Phát sinh", đề xuất user bổ sung (nguồn: skill sj96-project-init) | S3 | review |

## 4. Naming convention

**Thuật ngữ nghiệp vụ** (một khái niệm = một từ):
| Khái niệm | Từ dùng | Không dùng |
|---|---|---|
| Tình huống kiểm thử | test scenario | test case (nguồn: AGENTS.md#Ngôn ngữ) |
| Loại việc trong work-pipeline | pipeline (Feature, Sửa lỗi, Nâng cấp...) | workflow, flow (nguồn: sj96-work-pipeline/SKILL.md) |
| Session chính giao việc | điều phối viên | orchestrator agent (nguồn: AGENTS.md#Agent theo vai trò) |
| Bài học | lesson (`S<n>` dùng chung, `L<n>` theo project) | note, tip (nguồn: sj96-shared-knowledge) |

| ID | Đối tượng | Quy ước | Ví dụ | Mức độ | Kiểm bằng |
|---|---|---|---|---|---|
| NAME-01 | Thư mục skill | `sj96-<kebab-case>`, `[a-z0-9-]` (nguồn: AGENTS.md#Bảo trì; codebase 13/13) | `sj96-work-pipeline` | S2 | conformance: skill-names |
| NAME-02 | File script | kebab-case, `.sh` / `.ps1`; file test sh thêm `.test` (nguồn: codebase 16/16 file) | `pipeline-check.ps1`, `guard-scope.test.sh` | S3 | structure.naming |
| NAME-03 | File Markdown trong skill | kebab-case; ngoại lệ `SKILL.md`, `README.md`, template `AGENTS.md`, lesson `S<n>-<slug>.md` / `L<n>-<slug>.md`, `<agent>.agent.md` (Copilot, sinh tự động) (nguồn: codebase 153/153 file .md) | `dependency-upgrade.md` | S3 | structure.naming |
| NAME-04 | Hàm trong `.sh` | lowercase snake_case hoặc một từ thường (nguồn: codebase 78/78 hàm) | `conf_values`, `finish` | S4 | review |
| NAME-05 | Hàm trong `.ps1` | Verb-Noun PascalCase (nguồn: codebase ~188/200 hàm; 12 helper ngắn như `Err`, `ConfVal` — xem câu hỏi Q4) | `Get-ConfValues` | S4 | review |
| NAME-06 | Slug pipeline mở rộng | tiền tố theo loại việc (`dep-`, `mig-`, `ops-`, `rm-`, `perf-`, `data-`, `ui-`, `ux-`, `inc-`, `rel-`, `req-`, `rv-`, `run-`...) (nguồn: CHANGELOG 0.0.2; tests/process-pipelines.sh) | `dep-axios-1-7` | S3 | pipelines |
| NAME-07 | Phiên bản | `x.y.z` trong `VERSION` = mục mới nhất `## [x.y.z]` của `CHANGELOG.md` (nguồn: AGENTS.md#Bảo trì; CHANGELOG header) | `0.0.4` | S2 | conformance: version |
| NAME-08 | Lesson | `S<n>` dùng chung (sj96-shared-knowledge), `L<n>` theo project; file `<ID>-<slug>.md`, tag có trong vocabulary (nguồn: sj96-shared-knowledge) | `S2-gauge-ts-windows-launcher.md` | S3 | docs / docs-shared |
| NAME-09 | Tên check trong conformance | kebab-case, in `✓ <tên>` / `✗ <tên>: <chi tiết>`; nhóm theo tiền tố (`process-`, `pipelines-`) (nguồn: codebase — output conformance) | `process-debt-owner` | S4 | review |

## 5. Coding rules
| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| CODE-01 | `.ps1` lưu UTF-8 **có BOM** — PowerShell 5.1 đọc file không BOM theo ANSI làm hỏng chuỗi tiếng Việt (nguồn: AGENTS.md#Bảo trì; codebase 6/6) | S2 | conformance: BOM |
| CODE-02 | `.sh` (và mọi file văn bản trừ `.bat`) checkout bằng LF, không CRLF (nguồn: .gitattributes; conformance eol) | S2 | conformance: eol |
| CODE-03 | Sửa logic script → sửa cả `.sh` lẫn `.ps1` trong cùng thay đổi, rồi chạy conformance (nguồn: AGENTS.md#Bảo trì) | S2 | conformance / review |
| CODE-04 | Script chỉ dùng công cụ có sẵn (sh + coreutils/awk/sed/grep; PowerShell 5.1), không cần cài thêm (nguồn: sj96-work-pipeline/SKILL.md "Hai bản cùng logic, không cần cài thêm gì") | S2 | review |
| CODE-05 | Regex dùng chung giữa sh và PowerShell viết dạng ERE (không `\d`, không lookahead) (nguồn: sj96-project-init/standards/lint-stacks.md) | S2 | review |
| CODE-06 | In chuỗi dữ liệu trong sh bằng `printf '%s\n'`, không `echo` với dữ liệu có `\` (dash diễn giải `\`) (nguồn: header agents-sync.sh) | S3 | review |
| CODE-07 | Lệnh trong `pipeline.conf` (của mọi project, kể cả template) chạy được qua cả `sh -c` và `cmd /c`; tránh cú pháp riêng như `$(...)` (nguồn: sj96-project-init/SKILL.md bước 3) | S3 | review |

### Comment & docs
Comment trong code và tài liệu viết tiếng Việt có dấu; thuật ngữ kỹ thuật, tên code giữ tiếng Anh.

| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| CMT-01 | Mỗi script mở đầu bằng khối comment: mục đích, cách gọi (dòng `#   sh <script> ...`), bản tương ứng `.sh`/`.ps1` (nguồn: codebase — header pipeline-check.sh, agents-sync.sh, conformance.sh, guard-scope.test.sh) | S3 | review |
| CMT-02 | Comment giải thích "tại sao"; kiểm/xử lý sinh ra từ một lỗi thật ghi `Lỗi đã gặp: <mô tả>` cạnh đoạn đó (nguồn: codebase — 27 chỗ "Lỗi đã gặp" trong tests/) | S4 | review |
| CMT-03 | Không comment nhắc lại code (nguồn: chuẩn mặc định `standards/comments-docs.md` CMT-05 — user duyệt) | S4 | review |

## 6. Testing rules
Tầng test hiện có: test tích hợp bằng sh trên fixture (`conformance.sh`, `guard-scope.test.sh`, `process-pipelines.sh`). Chưa có unit test/coverage/mutation (stack sh/PowerShell; Rust sẽ bổ sung sau quyết định kiến trúc). **Module lõi:** `skills/sj96-work-pipeline/scripts/` (pipeline-check, guard-*), `skills/sj96-workflow-setup/scripts/`.

| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| TEST-01 | Sau mọi lần sửa script chạy `sh skills/sj96-work-pipeline/tests/conformance.sh` — phải PASS (nguồn: AGENTS.md#Bảo trì) | S2 | conformance |
| TEST-02 | Mọi lỗi tìm thấy (kể cả khi review, trong script/công cụ) có test tự động trong `tests/conformance.sh` hoặc `tests/guard-scope.test.sh`; chạy hai chiều: FAIL trên bản lỗi, PASS trên bản sửa. Không tự động hoá được → nói lý do, ghi `docs/debt.md` (nguồn: AGENTS.md#Test; CHANGELOG 0.0.2–0.0.4) | S2 | review |
| TEST-03 | Hook phạm vi (`guard-scope.sh`) kiểm bằng `guard-scope.test.sh` trên tool call giả lập (nguồn: header guard-scope.test.sh) | S2 | guard-scope |
| TEST-04 | Tài liệu pipeline mở rộng giữ đúng hợp đồng chung (file, `Pipeline:`, tiền tố slug, ma trận giao việc, review bắt buộc, scope, template report) — hợp đồng ghi trong `process-pipelines.sh` (nguồn: CHANGELOG 0.0.2; header process-pipelines.sh) | S2 | pipelines |
| TEST-05 | conformance: section mới thêm tên vào `SECTIONS`; bước trong section không dùng trạng thái section khác (chạy song song) (nguồn: header conformance.sh) | S2 | review |
| TEST-06 | Test không đụng HOME/cấu hình thật của máy — dùng HOME giả (`GUARD_HOME`) và thư mục tạm (nguồn: codebase — check_setup, check_installer) | S1 (ghi đè cấu hình user) / S2 | review |
| TEST-07 | Không sửa/xoá test hay scenario vì nó chạy không PASS — chỉ khi requirement đổi hoặc user quyết định (nguồn: AGENTS.md#Test) | S2 | review |

## 7. Tài liệu
| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| DOC-01 | Tiếng Việt; thuật ngữ kỹ thuật, tên API/field/biến giữ tiếng Anh; nói "test scenario" (nguồn: AGENTS.md#Ngôn ngữ) | S3 | review |
| DOC-02 | Mọi thay đổi ghi `CHANGELOG.md` (Keep a Changelog): mục `## [x.y.z] — YYYY-MM-DD`, nhóm Added/Changed/Removed/Fixed, kèm lý do (yêu cầu/quyết định của user hoặc lesson) (nguồn: AGENTS.md#Bảo trì; CHANGELOG header) | S3 | review |
| DOC-03 | Thêm/đổi skill hoặc agent → cập nhật bảng trong `README.md#Có gì bên trong` (nguồn: README; process-pipelines kiểm README liệt kê 6 agent + lăng kính) | S3 | pipelines / review |
| DOC-04 | Lesson index hợp lệ (ID, tag trong vocabulary, file chi tiết active, ≤ 60 dòng) cho `docs/knowledge/` và `skills/sj96-shared-knowledge/` (nguồn: sj96-shared-knowledge) | S3 | docs / docs-shared |
| DOC-05 | Tài liệu việc theo pipeline nằm ở `docs/features/<slug>/`, kiểm bằng `pipeline-check verify` (nguồn: sj96-work-pipeline) | S3 | review |
| DOC-06 | Mỗi file tạo/sửa/xoá ghi vào `docs/features/<slug>/changelog.md`; việc không có `tasks.md` ghi `CHANGELOG.md` (nguồn: AGENTS.md#Vi phạm, changelog, xoá) | S3 | review |

## 8. Git
| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| GIT-01 | Commit/push/tag/release chỉ khi user yêu cầu (nguồn: AGENTS.md#Bảo trì) | S2 | hook / review |
| GIT-02 | Mỗi lần đẩy lên GitHub tăng patch `0.0.x`; lên `1.0.0` chỉ khi user yêu cầu release; sau đó SemVer (nguồn: AGENTS.md#Bảo trì; README#Phiên bản) | S3 | review |
| GIT-03 | Commit message: `agent-skills <x.y.z>: <tóm tắt tiếng Việt>` (nguồn: git log 4/4 commit) | S4 | review |
