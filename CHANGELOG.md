# Changelog — agent-skills

Định dạng: [Keep a Changelog](https://keepachangelog.com/), phiên bản theo [SemVer](https://semver.org/).
Phiên bản hiện tại nằm ở `skills/sj96-workflow-setup/VERSION` — mục mới nhất dưới đây phải trùng (conformance kiểm).

**Quy ước phiên bản:** bắt đầu từ `0.0.1`. Trước khi user yêu cầu release: mỗi lần đẩy thay đổi lên GitHub tăng **patch** (`0.0.x`).
Chỉ khi user yêu cầu release mới lên `1.0.0`; sau đó theo SemVer (sửa lỗi → patch, thêm tính năng tương thích → minor, phá tương thích → major).
Mỗi mục ghi **Added** (tạo), **Changed** (sửa), **Removed** (xoá), kèm lý do (yêu cầu của user hoặc lesson).

## [0.0.10] — 2026-12-08

### Added
- **`reference/pipeline-chooser.md`** — bảng chọn pipeline tách khỏi `sj96-work-pipeline/SKILL.md` (conformance/process-pipelines đối chiếu tại đây).
- **`agents/_guard-scope-hook.inc`** — hook `guard-scope` dùng chung; `agents-sync` gắn vào frontmatter 5 agent.

### Changed
- **`sj96-work-pipeline/SKILL.md`** — rút gọn mục chọn pipeline; trỏ chooser + orchestration.
- **`sj96-test-design`** — quy tắc spec/tag trỏ `sj96-gauge-automation` (lint là nguồn ép buộc).
- **`conformance.sh`** — sửa awk `flow-conf-matrix` (Windows); Dọn dẹp checkpoint đọc pipeline-chooser.

### Fixed
- **`agents-sync` + `_guard-scope-hook.inc`** — file hook kết thúc bằng newline (tránh dính `---` frontmatter, body rỗng).
- **`orchestration.md`** — ma trận `Automation`/`Kiểm thử`/`Audit bảo mật` khớp `flow.conf`.
- **`conformance.sh`** — fixture `agents*` copy `_guard-scope-hook.inc`; kỳ vọng lỗi hook nguồn bỏ (hook gắn bởi sync).

Nguồn: hoàn tất việc còn lại sau rà soát skill/agent 2026-12-08.

## [0.0.9] — 2026-12-08

### Added
- **`agents/_shared.md`** — luật chung brief/handoff/BR-14–15/Tạo file; 5 agent chỉ giữ phần phán đoán theo vai.

### Changed
- **Rút gọn agent + `AGENTS.md`** — bỏ lặp luật đã có trong `pipeline-check`, hook, `conformance.sh`; trỏ skill/orchestration.
- **`agents-sync`** — bỏ qua `agents/_*.md` (fragment, không phải agent).
- **Conformance** — kiểm `_shared.md`; đếm agent bỏ `_*.md`; Claude workflow link không tính fragment.

Nguồn: user yêu cầu rà soát skill/agent gọn, luật máy hoá 2026-12-08.

## [0.0.8] — 2026-12-08

### Changed
- **Model Claude Code theo agent** — chỉ `analyst` giữ `opus` + `effort: high`; `reviewer` `sonnet` + high; `qc-engineer`, `verifier`, `implementer` `sonnet` + medium (tránh inherit model đắt của session điều phối). Ghi trong `agents/models.conf`.

Nguồn: user yêu cầu tối ưu tốc độ/tài nguyên 2026-12-08.

## [0.0.7] — 2026-12-08

### Added
- **Agent `qc-engineer`** — gộp vai thiết kế test + automation Gauge; file nguồn `agents/qc-engineer.md` + bản sinh 4 công cụ.

### Changed
- **`pipeline-check lint --scope task|full`** — mặc định `task` bỏ `lint.conformance`; lượt cuối verifier / bảo trì repo dùng `--scope full`.
- **Bộ agent làm việc 6 → 5** — `analyst`, `implementer`, `qc-engineer`, `verifier`, `reviewer`; `flow.conf`, `scope.conf`, `orchestration.md`, pipelines/steps/templates, `pipeline-check` (enum Agent, waves, next).
- **Conformance / setup** — fixture nâng cấp 15→**5** agent; `guard-scope.test.sh`, `process-pipelines.sh`; expert-review/housekeeping/test-design trỏ `qc-engineer`; bước `lint_task` xác nhận `--scope task` không chạy conformance.

### Removed
- **Agent `test-designer`, `automation-engineer`** — nguồn, generated, và giao việc ma trận (setup in `removed agent …` khi nâng cấp).

Nguồn: feature W6 `docs/features/qc-agent` (user đồng ý + freeze 2026-12-08).

## [0.0.6] — 2026-12-07

### Added
- **`verify --stage plan`** — khi ≥4 task `implementer`/`automation-engineer` chưa `done`, bắt buộc mục `## Đợt triển khai (waves)` trong `tasks.md` (so N đợt với `waves` nếu mọi task còn `todo`); `Test-WavesSnapshot` (ps1).
- **Conformance** — bước `plan_waves_snap` (thiếu/sai snapshot → FAIL).
- **Orchestration** — mẫu giao batch `implementer` sau freeze; tech-lead T4 đối chiếu snapshot.

### Changed
- **Template `task-breakdown.md`**, **`steps/5-break-task.md`**, **`reference/pipeline-check.md`** — hướng dẫn waves và snapshot.
- **Lượt implementer** — bước 5, orchestration, tech-lead T1/T4, `implementer.md`: task ∥ ~1 file, tách sh/ps1, conformance ngoài Done khi.
- **1 implementer = 1 việc nhỏ; tối ưu = nhiều implementer ∥** — orchestration §Song song, template, `agents-sync` (generated implementer).
- **`waves`** — dòng `BATCH: <n> implementer`; orchestration checklist “vì sao chỉ 1 implementer”; conformance expect `BATCH`.

Nguồn: feature W5 `parallel-waves-planning` (user 2026-12-07).

## [0.0.5] — 2026-12-07

### Added
- **`flow.conf`** — 24 pipeline, lệnh `pipeline-check next`, template `handoff.md`, `checkpoints.md`; field mục 2 `analysis.md` cho cổng `field:`.
- **Test** setup nâng cấp 15→6 agent và rollback trên HOME giả (TS-03…TS-07).

### Changed
- **Gộp 15 → 6 agent thực thi** (`analyst`, `test-designer`, `implementer`, `automation-engineer`, `verifier`, `reviewer`); review giữ 6 ID lăng kính (playbook `roles/<ID>.md`).
- **`orchestration.md`**, 15 `pipelines/*.md`, skill agent, `scope.conf`, `pipeline-check` — điều phối theo `next`, ma trận khớp `flow.conf`.

### Removed
- **9 agent nguồn** (`planner`, `technical-consultant`, `doc-writer`, `housekeeper`, `ui-ux-engineer`, `solution-architect`, `tech-lead`, `qc-manager`, `security-auditor`) và bản sinh `generated/` tương ứng.

**Cần làm sau khi cập nhật:** chạy lại `sj96-workflow-setup` (`setup.sh` / `setup.ps1`) trên mỗi công cụ; cập nhật dòng **Agent** trong `AGENTS.md` của project nếu còn liệt kê 15 vai cũ.

Nguồn: user feature W3 agent-consolidation (2026-12-01, 2026-12-02).

## [0.0.4] — 2026-12-01

### Changed
- **Thiết kế UI/UX: review độc lập.** Người thiết kế là `ui-ux-engineer`, nên review bắt buộc thêm `tech-lead` (khả thi khi triển khai) và `qc-manager` (kiểm thử được). Nguồn: user chọn "Thêm cả hai" (2026-12-01).
  - `pipeline-check` (sh + ps) bắt buộc đủ ba vai.
  - Cập nhật `orchestration.md`, `pipelines/ux-design.md`, reference.
  - Test `pipes_reviews` và kiểm tài liệu `pipelines-orchestration` kiểm hai chiều: trước khi sửa 3 ✗, sau khi sửa PASS.
- `orchestration.md` hàng Thiết kế UI/UX: `ui-ux-engineer` tự ghi `changelog/T<n>.md` (khớp quyền đã thêm ở 0.0.2).
- **User xác nhận hai quy tắc agent tài liệu đề xuất ở 0.0.2** (giữ nguyên, nay có nguồn — user đồng ý 2026-12-01):
  - Kiểm thử: test FAIL được chạy lại tối đa 2 lần để nhận diện flaky; flaky vẫn ghi là FAIL.
  - Nâng cấp: chế độ gấp bật khi CVSS ≥ 9.0, khi CVE đang bị khai thác, hoặc khi user nói "gấp".

## [0.0.3] — 2026-12-01

### Fixed
- **`npx skills` bỏ qua skill `sj96-work-pipeline` ở bản 0.0.2.** `description` trong frontmatter có `báo cáo: sự cố…`; chuỗi `: ` trong plain scalar làm YAML báo lỗi "Nested mappings are not allowed", nên ai cài 0.0.2 thiếu đúng skill trung tâm. Đã đổi thành `báo cáo — sự cố…`.
- **Test:** kiểm `skill-names` trong conformance thêm luật YAML cho `description` không nháy: không có `: ` hay ` #`, không kết thúc bằng `:`, không mở đầu bằng ký tự chỉ thị YAML. Đã kiểm hai chiều: bản 0.0.2 → FAIL đúng skill này; bản sửa → PASS. Kiểm thêm bằng `npx skills add . --list` thấy đủ 13 skill.

## [0.0.2] — 2026-12-01

Rà soát lỗi logic toàn bộ bộ skill và sửa mọi lỗi S1–S3 tìm được (khoảng 70 lỗi). Nguồn: user yêu cầu "rà soát xem còn các lỗi nào về mặt logic", rồi quyết định: hook shell **vá từng lỗ**, sửa **S1 + S2 + S3**, quy trình **theo đề xuất của reviewer**. Mỗi lỗi có test tự động, đã kiểm hai chiều (chạy test mới trên code cũ → FAIL; sau khi sửa → PASS).

### Added — 15 pipeline mới cho `sj96-work-pipeline`
Nguồn: user nhận xét "work-pipeline vẫn còn thiếu nhiều pipe thông thường cho nhiều loại task khác nhau" và chọn 15 loại việc. User quyết định:
- Thiết kế UI/UX xuất ra spec Markdown + wireframe và HTML prototype.
- Thêm agent `security-auditor`.
- Thao tác trên môi trường thật do điều phối viên chạy sau khi user duyệt **từng lần**.
- Việc báo cáo dùng hồ sơ nhẹ, có script kiểm.

**Loại A — có triển khai** (đi đủ 8 bước, acceptance đóng băng):

| Pipeline | Slug | File |
|---|---|---|
| Nâng cấp | `dep-` | `dependency-upgrade.md` |
| Migration | `mig-` | `migration.md` |
| Hạ tầng | `ops-` | `infra.md` |
| Gỡ tính năng | `rm-` | `deprecation.md` |
| Hiệu năng | `perf-` | `performance.md` |
| Sửa dữ liệu | `data-` | `data-fix.md` |
| UI từ thiết kế | `ui-` | `ui-from-design.md` |
| Thiết kế UI/UX | `ux-` | `ux-design.md` |

**Loại B — báo cáo:**

| Pipeline | Slug | File |
|---|---|---|
| Sự cố | `inc-` | `incident.md` |
| Release | `rel-` | `release.md` |
| Phân tích | `req-` | `requirement-analysis.md` |
| Review | `rv-` | `code-review.md` |
| Kiểm thử | `run-` | `test-run.md` |
| Audit bảo mật | `sec-` | `security-audit.md` |
| Lập kế hoạch | `plan-` | `planning.md` |

**Tài liệu:**
- Ma trận giao việc thêm 8 hàng loại A và một bảng mới cho loại B.
- Bảng review bắt buộc thêm các dòng mới; bảng chủ file thêm `report.md`, `prod-runs.md`, `docs/design/`.
- 8 template mới: `report-{incident,release,code-review,test-run,security-audit,planning}.md`, `prod-runs.md`, `design-spec.md`.

**`pipeline-check` (sh + ps):**
- Nhận đủ 23 giá trị `Pipeline:`.
- Kiểm hai chiều tiền tố slug ↔ Pipeline cho loại mới.
- Review bắt buộc theo loại; mức ảnh hưởng hệ thống bắt buộc cho Nâng cấp, Migration, Hạ tầng, Gỡ tính năng, Sửa dữ liệu.
- **`prod-runs.md`** (Migration, Hạ tầng, Sửa dữ liệu, Release): mỗi lần chạy trên môi trường thật một dòng, có `user duyệt <ngày>: "<nguyên văn>"`, kết quả và đối soát.
- Lệnh mới **`verify --stage report`** cho loại B: analysis mục 1–3, report đủ mục bắt buộc và không rỗng, kiểm bảng theo loại, `reviewer-done` mới hơn report (Release: mới hơn cả `prod-runs.md`), có hạng mục work-plan. Dùng sai stage thì báo lỗi.

**Quyền (`scope.conf`) và agent:**
- Vùng mới: `prodrun` (chỉ điều phối viên ghi), `report`, `design`.
- Agent thứ 15 `security-auditor` kèm playbook OWASP; 6 agent cũ được giao thêm việc.
- `ui-ux-engineer` ghi được `design` và `changelog/T<n>.md`.
- `refactor.md` không còn ôm việc nâng dependency, đã chuyển sang pipeline Nâng cấp.

**Test:**
- Section `pipes` trong conformance với 8 bước.
- Bộ kiểm tài liệu `tests/process-pipelines.sh` (6 kiểm).
- guard-scope tăng lên 132 case.
- Đã kiểm hai chiều: trên code/tài liệu cũ, các kiểm mới FAIL (95 kỳ vọng script, 6/6 kiểm tài liệu, 19 + 1 case guard-scope); sau khi viết đều PASS.

### Fixed — hook bảo vệ (`guard-acceptance.sh|.ps1`, `guard-scope.sh`)
- **S1:**
  - Đường dẫn project có dấu cách, `( ) & '`: Edit/Write tuyệt đối không còn lọt qua.
  - Đường dẫn tiếng Việt: bản sh không còn hỏng (`cygpath` chạy với UTF-8), guard-scope không còn chặn nhầm implementer.
  - Bản ps1 hiểu đường dẫn Git Bash `/c/...`, `/cygdrive/...`, `/mnt/...`.
  - TAB được tách như dấu cách.
  - Chuỗi `pipeline-check` ở bất kỳ đâu (kể cả comment) không còn miễn kiểm: chỉ miễn khi lệnh thật sự gọi script.
  - Theo dõi được `cd` trong chuỗi lệnh, `$(...)`, backtick, `xargs`, `find -exec/-delete`, glob, biến, và thao tác cả thư mục chứa file bảo vệ.
  - Lệnh "chỉ đọc" mà ghi được file nay bị nhận ra: `sed -Ei`/`--in-place=`/lệnh `w`, `sort -o`, `uniq in out`, `awk` ghi file.
  - JSON tool call hỏng: trước làm bộ đọc awk **treo vô hạn** hoặc cho qua; nay chặn ngay (cả sh, ps1, guard-scope).
- **S2:**
  - So đường dẫn không phân biệt hoa/thường trên Windows; `/tmp` và `%TEMP%` quy về cùng một dạng.
  - Spec đóng băng được tìm theo project của file đích, không theo cwd (đúng cả khi project lồng nhau).
  - guard-scope nhận ra `sh -c`/`bash -c`, `[IO.File]::...`, `Copy-Item -Destination`, `cp -t`, `dd of=`, `python -c`, redirect sau lệnh gauge.
  - Option toàn cục của git (`git -C . commit`, `git -c k=v push`) không còn vượt được lệnh cấm.
- **S3:**
  - `>` hoặc `|` trong ngoặc không còn bị chặn nhầm; thêm `markdownlint` vào danh sách lệnh chỉ đọc.
  - `grep -r` hoặc `rg` không ghi đường dẫn được tính là đọc cả thư mục làm việc.
  - Điều kiện "đã hoàn thành" (`done_at` có giá trị) thống nhất giữa hai bản.
- **Hạn chế còn lại:** ghi trong comment đầu file (không phân tích nội dung script được chạy, `-EncodedCommand`...). Lớp chốt cuối là hash ở `freeze`/`verify done`.

### Fixed — `pipeline-check` (sh + ps)
- **S1 — báo cáo Gauge:** scenario data table có một dòng FAIL mà `verify done` vẫn PASS (sh lấy mục đầu, ps lấy mục cuối). Nay mọi mục mang tag `ts-<n>` đều phải `passed`.
- **S2 — freeze và restart:**
  - `freeze` không còn đóng băng lại acceptance đã bị sửa, kể cả khi dòng trạng thái được đổi về DRAFT: phải `restart`.
  - `freeze` không còn hợp thức hoá spec/concept đã bị sửa (phải `restart`) hay lint config đã bị sửa (phải dùng `--lint-only --reason`).
  - `restart` bản ps với đường dẫn tương đối không còn xoá bản acceptance vừa lưu trữ.
  - Bỏ UTF-8 BOM ở mọi file đầu vào (sh).
- **S2/S3 — `merge-changelog`:**
  - Không còn mất dòng có BOM; tên fragment có dấu cách vẫn xử lý đúng.
  - Dòng gộp được chèn vào trong bảng (trước đây nối vào cuối file, rơi ra ngoài bảng); không có bảng thì tự tạo.
  - Nhận đuôi `.MD`; sắp theo số task (T2 trước T10); thư mục feature không tồn tại → lỗi.
- **S2/S3 — `waves`:**
  - Trạng thái chỉ nhận `todo|doing|done|blocked (...)`, không phân biệt hoa thường; phụ thuộc `t1` hay dạng khoảng `T1–T3` được nhận ra hoặc báo lỗi, không còn bị bỏ qua.
  - Heading `###` không phải task thì reset task hiện tại.
  - File của task lấy từ cột `Đường dẫn` (trước đây lấy backtick đầu tiên của dòng); chuẩn hoá `./`.
  - Báo ID trùng, thiếu cột; cảnh báo (WARN) khi task không có Output.
- **S3 — parser:**
  - Heading trong code fence không còn cắt section.
  - Placeholder không còn bắt nhầm `< 0`, `<br>`, autolink.
  - `|` trong backtick và `\|` không bị tách cột.
  - Kiểm work-plan khớp nguyên slug, không khớp chuỗi con.
  - Đường dẫn có dấu cách trong `freeze.ini` được đọc đúng.
  - Changelog đổi tên chỉ khác hoa/thường được xử lý đúng trên hệ thống file không phân biệt hoa/thường.
  - Version `v08` không còn lỗi bát phân.
- **Concept dùng chung:** concept mà spec gọi tới, kể cả gián tiếp (vd `specs/concepts/...`), giờ được đóng băng cùng spec.

### Fixed — cài đặt, đồng bộ (`setup`, `install`, `update-check`, `agents-sync`)
- **S1 — không còn làm mất cấu hình của user:**
  - JSON cấu hình mà PowerShell 5.1 không đọc được (khoá chỉ khác hoa/thường, comment, dấu phẩy thừa) trước bị ghi thành rỗng. Nay dùng bộ đọc/ghi JSON riêng giống nhau ở sh và ps; JSON không hợp lệ thì **không ghi gì**, báo lỗi, exit 1.
  - BOM không còn làm mất khoá; file rỗng được cài hook thật.
  - `.bak` được tạo trước mỗi lần ghi đè (trước đây chỉ ở lần cài đầu).
- **S1 — chỉ đụng thứ của mình:**
  - Khi gỡ hoặc cài lại, chỉ xoá đúng hook có lệnh trỏ tới script của bộ skill; nhóm hook của user có chuỗi `update-check` giữ nguyên.
  - Setup chỉ coi file agent là của mình khi dòng header đúng vị trí và đúng tên, nên file user tự sửa không còn bị ghi đè hay xoá.
  - Link `~/.claude/agents/workflow` của user (vd tới dotfiles) không còn bị thay.
- **S2:**
  - `install.ps1 -Targets claude,codex` tách đúng danh sách; target lạ thì dừng trước khi làm gì.
  - `agents-sync` dùng `printf` thay `echo`, nên chạy bằng dash vẫn đúng.
  - Description trong bản sinh cho Cursor/OpenCode/Copilot ghi trong nháy kép YAML (42 file `generated/` đổi theo).
  - Description nhiều dòng được gộp, không còn bị cắt.
- **S3:**
  - `--targets` có khoảng trắng được chuẩn hoá.
  - Bản ps chạy được khi đường dẫn có `[ ]` (`-LiteralPath`, junction qua `mklink /J`).
  - `VERSION` có BOM được đọc đúng.
  - Gỡ không còn để lại `"hooks": {...: []}` hay `hooks.json` rỗng do setup tạo.
  - `install.*` hiện dòng ERROR của agents-sync khi lỗi.
- `install.*` hỗ trợ `GUARD_HOME` (HOME giả để test).

### Fixed — quy trình (tài liệu, `scope.conf`, agent)
- **S2:**
  - Pipeline Dọn dẹp nay đi đủ cổng: analyst → test-designer → tech-lead → reviewer-plan → freeze → housekeeper xoá → reviewer-done. Trước đây không qua được `verify`.
  - Thứ tự lập kế hoạch: solution-architect ∥ analyst (bước 3: bảng ảnh hưởng) → test-designer → analyst (task). Trước đây test-designer viết acceptance trước khi có bảng ảnh hưởng.
- **S3 — ai làm, ai ghi:**
  - Có vòng reviewer soát lại sau phản hồi ở checkpoint 2; rủi ro S2 được hỏi user trước `reviewer-plan`.
  - `verifier` biết lỗi duy nhất được phép còn khi chạy `verify done` là thiếu `reviewer-done`.
  - Spike có vùng ghi `docs/spikes/**` cho technical-consultant và solution-architect; mỗi phương án một file.
  - File kế hoạch (analysis, acceptance, spec/concept, ADR, reviews) không ghi changelog của feature.
  - `docs/debt.md` và `tasks.md` (sau freeze) chỉ điều phối viên ghi; agent trả mục "Debt:" trong báo cáo.
  - Pipeline Tài liệu cần `reviewer-plan`, và test-designer viết acceptance.
  - Pipeline Thiết kế test luôn có hồ sơ `docs/features/test-<slug>/`.
  - Thư mục và tag spec theo `<tính năng>`, không theo slug.
  - Test tái hiện lỗi thuộc T1, chạy sau khi analyst có luồng lỗi.
  - Automation bước 8 giao cho test-designer.
- **S3 — khoá luật:** `AGENTS.md`, `CLAUDE.md`, `.cursor/rules/**`, `.github/copilot-instructions.md` vào vùng `locked` (doc-writer không sửa được luật chung).

### Changed — test
- Conformance có thêm khoảng 60 bước và các kiểm nền: `process` (14 kiểm tĩnh tài liệu), `setup` và `installer` cho từng bản ps/sh. Section mới: `frz`, `gpaths`. `guard-scope.test.sh` tăng từ 54 lên 110 case, mỗi case chạy qua `timeout 10`.
- Thời gian chạy: khoảng 110 s, trước là 41 s. Số test nhiều gấp khoảng 2,5 lần, và máy đã bão hoà do tạo tiến trình (PowerShell/Git Bash).

## [0.0.1] — 2026-11-30

Bản đầu tiên phát hành trên GitHub (`sj96/agent-skills`): 13 skill, 14 agent theo vai trò, hook bảo vệ và hook báo cập nhật,
cài qua `npx skills`. Chi tiết từng đợt phát triển trước khi đánh phiên bản ở các mục bên dưới.

### 2026-12-01 — Mọi lỗi tìm thấy đều có test tự động

Nguồn: user yêu cầu "luôn thêm các test tự động cho bất kỳ một lỗi nào được tìm thấy nếu chưa có".

#### Added
- **Quy tắc** trong `AGENTS.md` (mục Test), `steps/6-8-trien-khai-release.md`, agent `implementer`: mọi lỗi tìm thấy — kể cả phát hiện ngoài lề, khi review, trong script/công cụ — chưa có test tự động thì thêm ngay trong lần sửa; test phải FAIL trên bản lỗi và PASS trên bản sửa; không tự động hoá được → nói lý do + ghi `docs/debt.md`. Agent `verifier` báo kèm mỗi lỗi: test nào bắt được hoặc "chưa có — cần thêm".
- **Test bù cho các lỗi đã sửa trước đó mà chưa có test** (đã kiểm hai chiều: chép bộ skill, cài lại lỗi cũ → các test này FAIL; bản hiện tại → PASS):
  - `unc` — dò project tới `/` ghép thành `//docs/pipeline.conf` (`pipeline-check.sh`, `guard-acceptance.sh`); kiểm bằng trace `sh -x`, không đo thời gian.
  - `install_targets` (sh ↔ ps) — target lạ trong `--targets` của `guard-acceptance` phải bị bỏ qua (lỗi `continue` trong `switch` của bản ps).
  - `setup` — trước đây setup không có test nào: tự phát hiện công cụ, hook chỉ cho công cụ có hook, link agent cũ đã hỏng / link của bộ skill tên cũ được thay, file agent của user giữ nguyên khi cài và gỡ, thư mục của user cùng tên không bị đụng, chạy lại không đổi gì. Chạy bản của nền tảng đang dùng (ps1 trên Windows, sh nơi khác).

#### Fixed
- **Thiếu `.gitattributes`:** clone trên Windows có `core.autocrlf=true` sẽ đổi `.sh` sang CRLF và sh chạy hỏng. Thêm `.gitattributes` (`* text=auto eol=lf`, `.bat` giữ CRLF). Test `eol` trong conformance: thuộc tính git `eol=lf` cho script và không file `.sh` nào có CRLF (đã kiểm: bỏ `.gitattributes` → FAIL).
- `setup.sh` / `setup.ps1`: thông báo target không hợp lệ liệt kê thiếu `opencode`, `copilot` (lỗi tìm thấy khi viết test `setup`; test kiểm luôn).

### 2026-12-01 — Tăng tốc kiểm thử: conformance song song, hook và pipeline-check nhanh hơn

Nguồn: user yêu cầu "thời gian run tests/conformance.sh quá chậm. cần giảm thời gian kiểm thử và nghiệm thu. tối ưu hoá với xử lý song song".
Kết quả đo trên Windows + Git Bash, 16 nhân: `conformance.sh` 228 s → khoảng 40 s; output của cả 97 bước (sh + ps) giống hệt bản trước (đã so từng file).

#### Changed
- **`tests/conformance.sh` chạy song song:** chia thành section (`main`, `plan1`, `plan2`, `lintp`, `par`, `tests`, `gauge`, `gguard`, `guard`, `agents`, `install`, `update`). Mỗi cặp (section, bản sh|ps) là một worker riêng với thư mục fixture riêng; tiến trình chính chờ, gom output, rồi so sh ↔ ps và kiểm kỳ vọng như cũ. Section cần trạng thái đầu thì có hàm chuẩn bị riêng (`setup_login`, `setup_lint`, `setup_gfrozen`), không dùng trạng thái của section khác. Kiểm tên skill/phiên bản và `guard-scope.test.sh` chạy nền cùng lúc. `expect`/so output dùng chuỗi trong shell thay cho `grep`/`diff` (đỡ 300+ lần fork). Worker không ghi output → báo lỗi kèm log của worker.
- **`tests/guard-scope.test.sh`:** 54 case chạy song song (24 s → 5 s); `wait` trước chỗ sửa fixture giữa chừng.
- **`pipeline-check.sh`, `guard-acceptance.sh`, `guard-scope.sh`, `agents-sync.sh`:** 18 chương trình awk gán bằng chuỗi nháy đơn thay cho `$(cat <<'AWK' …)`, để không phải fork `cat` mỗi lần nạp script (giá trị từng biến đã so khớp với bản cũ). `find_project` và `frozen_specs` dùng `${d%/*}` thay `dirname`. Một lần `pipeline-check verify` 0,85 s → 0,45 s.

#### Fixed
- **Hook `guard-acceptance.sh` và `pipeline-check.sh` chậm 3–5 s mỗi lần trên Git Bash** khi thư mục không nằm trong project có `docs/pipeline.conf`: lúc dò ngược lên tới `/`, script ghép thành `//docs/pipeline.conf`, mà Windows hiểu đó là đường dẫn mạng UNC và chờ tới khi hết hạn. Đổi sang `${d%/}/docs/...`. Hook: 3,2 s → 0,5 s mỗi tool call; `pipeline-check lint` ngoài project: 2,7 s → 0,16 s. Bản `.ps1` không bị.

### 2026-11-30 — Phân việc đúng vai, chuẩn `npx skills` cho nhiều công cụ, chạy song song

Nguồn: user yêu cầu "review lại pipeline và agent, đảm bảo các agent sẽ được phân việc đúng theo vai trò. tuân thủ theo chuẩn của `npx skills` để cài đặt theo tiêu chuẩn cho nhiều loại agents. khả năng xử lý song song của agent quá kém". User quyết định: chuyển sang `skills/` ở gốc; chế độ vai trò + nghiên cứu thêm công cụ có agent riêng; đồ thị phụ thuộc + đợt; số agent song song theo số việc sẵn sàng (không giới hạn).

#### Changed
- **Bố cục chuẩn `npx skills`:** toàn bộ skill chuyển từ `.claude/skills/<tên>/` sang `skills/sj96-<tên>/` ở gốc repo (thư mục `.claude/skills` cũ đã xoá). Cập nhật mọi đường dẫn trong script (`agents-sync`, `update-check` — URL `VERSION` trên GitHub, `install.*`, conformance), `AGENTS.md`, README.
- `install.ps1` / `install.sh`: link skill từ `skills/`; gỡ link hỏng trỏ vào `skills/` hoặc `.claude/skills/` cũ.
- `setup.sh` / `setup.ps1`: không ghi `--targets` thì tự phát hiện công cụ có trên máy; thêm đích `opencode`, `copilot`; hook chỉ cài cho công cụ có hook (Claude Code, Cursor, Codex).
- **`orchestration.md` viết lại:** ma trận giao việc pipeline × bước → agent cho mọi pipeline (Feature, Sửa lỗi, Refactor, Automation, Thiết kế test, Tài liệu, Spike, Dọn dẹp, Thay đổi nhỏ); đồ thị song song trước triển khai (`analyst` ∥ `ui-ux-engineer` ∥ `technical-consultant`; `solution-architect` 6.4 ∥ `test-designer`; review chuyên gia ∥, review lại chỉ vai có phát hiện); vòng triển khai theo `waves`; bảng "mỗi file một chủ"; bảng gọi agent theo công cụ; **chế độ vai trò** cho công cụ không có agent riêng. Bỏ giới hạn "tối đa 3 agent cùng lúc" — giao mọi việc sẵn sàng; chỉ tài nguyên độc quyền (thiết bị mobile, dữ liệu test không cô lập) chạy lần lượt. Thêm hàng Pipeline Dọn dẹp (`tech-lead`) vào bảng review bắt buộc (khớp script).
- `scope.conf`: vùng `changelog` gồm `docs/features/*/changelog/**`; `implementer`, `automation-engineer`, `doc-writer` **không còn quyền sửa `tasks.md`** (điều phối viên ghi trạng thái + lịch sử lỗi từ báo cáo) — tránh ghi đè khi chạy song song.
- Agent `implementer`, `automation-engineer`, `doc-writer`: ghi changelog vào `changelog/T<n>.md`, trả trạng thái/lịch sử lỗi về điều phối viên; `automation-engineer` chỉ dùng thiết bị được giao. `verifier`: sau một task chỉ tính lỗi ở file của task đó khi task khác đang chạy song song.
- `steps/6-8-trien-khai-release.md`, `reference/pipeline-check.md`, `templates/changelog.md`, `SKILL.md`, `AGENTS.md`: thứ tự/song song theo `waves`, changelog theo task + `merge-changelog`. Mỗi file trong `pipelines/` trỏ tới hàng tương ứng của ma trận giao việc.
- `sj96-workflow-setup/SKILL.md`, README: bảng cài đặt cho 5 công cụ có agent riêng + chế độ vai trò; đường dẫn `sj96-workflow-setup`, `skills/`.

#### Added
- **`pipeline-check waves <feature>`** (sh + ps1): xếp task chưa xong thành đợt chạy song song theo cột `Phụ thuộc` và đường dẫn trong bảng Output (hai task chung file không cùng đợt); task `doing` giữ file ở đợt 1, task `blocked` và task chờ nó liệt kê riêng; in "Giao ngay"; phụ thuộc vòng hoặc task không có trong bảng → FAIL.
- **`pipeline-check merge-changelog <feature>`** (sh + ps1): gộp `changelog/<task>.md` vào `changelog.md`, xoá file đã gộp. `verify --stage done` FAIL nếu còn file chưa gộp.
- Agent sinh sẵn cho **OpenCode** (`generated/opencode/<tên>.md`, `mode: subagent`) và **GitHub Copilot** (`generated/copilot/<tên>.agent.md`); `models.conf` thêm khoá `opencode.*`, `copilot.*` (trống = model của session). Nguồn định dạng: [OpenCode agents](https://opencode.ai/docs/agents/), [Copilot custom agents](https://docs.github.com/en/copilot/reference/custom-agents-configuration). Gemini CLI không làm vì đã được thay bằng Antigravity CLI.
- Frontmatter mọi `SKILL.md`: `license: MIT`; `compatibility` cho skill cần công cụ ngoài. Conformance kiểm tên skill = thư mục, tiền tố `sj96-`, chỉ dùng khoá frontmatter của đặc tả Agent Skills, description không có `<` `>`.
- Conformance: bước `waves` (đợt, file chung, `doing`/`blocked`, phụ thuộc vòng), `merge` (gộp, tạo `changelog.md`, xoá thư mục), lỗi changelog chưa gộp trong `verify done`. `guard-scope.test.sh`: 54 case (thêm ghi `changelog/T1.md`, chặn `implementer` sửa `tasks.md`).

### 2026-11-30 — Tối ưu token, sửa mâu thuẫn trong bộ skill

Nguồn: user đồng ý đề xuất sau review ("đồng ý theo đề xuất của bạn"), làm theo thứ tự: sửa mâu thuẫn → giảm token → rút gọn AGENTS.md. Hai điểm cần chốt được chọn như đã nêu cho user:
- Slug hồ sơ giữ theo việc, thêm field `Tính năng:`.
- Thêm Pipeline `Dọn dẹp`.

#### Changed
- **`sj96-work-pipeline/SKILL.md` tách nhỏ** (53 KB / 395 dòng → 10 KB / 82 dòng). Phần lõi còn lại: luật cao nhất, chọn pipeline, cách gọi script, khung 8 bước có link. Nội dung chuyển nguyên văn sang:
  - `orchestration.md`;
  - `steps/1-2-phan-tich.md`, `steps/3-cau-truc-base.md`, `steps/4-acceptance.md`, `steps/5-break-task.md`, `steps/6-8-trien-khai-release.md`;
  - `reference/pipeline-check.md`, `reference/restart-fixloop.md`.
- **Agent không nạp sẵn skill thừa:**
  - Chỉ `analyst`, `planner` còn nạp lõi `sj96-work-pipeline`.
  - `automation-engineer` chỉ nạp gauge (skill kênh đọc khi cần).
  - Agent review chỉ nạp `sj96-expert-review`; `verifier` không nạp gì.
  - Mỗi agent có dòng **Đọc trước** trỏ đúng file bước của mình.
- **Thân 6 agent review rút gọn**: vai, việc và nơi ghi, trỏ playbook, "Không làm", "Trả về". Checklist chỉ còn ở playbook nên không lệch nhau. `technical-consultant` ghi bảng so sánh vào `reviews/technical-consultant.md`.
- **`AGENTS.md`** 19,9 KB → 5,6 KB: giữ mọi luật, bỏ phần chép lại từ skill, bỏ bảng agent và bảng skill trùng với description.
- **Description rút gọn / chỉnh kích hoạt:**
  - `sj96-gauge-automation` 787 → 361 ký tự, bỏ `<n>`;
  - `sj96-expert-review` 637 → 304;
  - `sj96-work-pipeline` 639 → 364;
  - `sj96-test-design` thêm từ khoá "test case" và Severity × Area;
  - `sj96-unit-testing` bỏ kích hoạt "khi viết/sửa code có logic" (quá rộng);
  - `sj96-shared-knowledge` thêm "lesson".
- **`analysis.md` mục 2:**
  - Field **`Tính năng:`** (= thư mục spec = tag Gauge; Feature phải trùng slug hồ sơ), sửa mâu thuẫn "một slug một tính năng" với hồ sơ `bug-*`/`auto-*`.
  - Pipeline thêm **`Dọn dẹp`**: bắt buộc mức ảnh hưởng hệ thống, review `tech-lead`.
  - `pipeline-check` (sh + ps1) kiểm cả hai; conformance thêm 2 kỳ vọng.
  - Bảng U đổi cột "Ưu tiên P0" thành "Mức cần".
- **Spike nhất quán:** giao `technical-consultant` (+ `solution-architect` khi là câu hỏi kiến trúc); không còn ghi "session chính tự làm".

#### Fixed
- Template acceptance đánh số mục cũ (3.1/3.3/3.4 → 4.1/4.3/4.4).
- "bảng con mục 5" → mục 7.
- `pipelines/test-design.md` còn chữ "ưu tiên".
- `sj96-api-testing`: bằng chứng là `json-report`, không phải `html-report`.
- Checkpoint của Sửa lỗi trong bảng chọn pipeline lệch file pipeline.
- Agent trỏ `templates/...` không rõ thuộc skill nào.
- `--tags "ts-<n> & <slug>"` → `<tính năng>`.

### 2026-11-30 — Vá lỗ hổng quyền của agent, tăng tốc guard-scope

Nguồn: user — "kiểm tra và tối ưu lại bộ skill, agents hiện tại" → "sửa lỗi lỗ hổng". Review lớp agent (đọc toàn bộ agent, scope.conf, playbook) tìm thấy các lỗ hổng dưới đây.

#### Fixed
- **`doc-writer` không ghi được ADR**, dù pipeline Tài liệu giao ADR: thêm quyền ghi `architecture`.
- **`test-designer` không ghi được test scenario / test plan độc lập** (`docs/tests/**` rơi vào vùng `docs`): thêm vùng `tests` (`docs/tests/**`), `test-designer` ghi được; `implementer`, `automation-engineer`, `doc-writer` đọc được.
- **Agent không có quyền sửa code vẫn sửa được code qua `pipeline-check fix`** (format/import toàn project; hook trước đây cho mọi lệnh `pipeline-check` đi qua):
  - `guard-scope` chặn `fix` với agent không có quyền sửa `code` hoặc `automation`.
  - `verifier` chỉ chạy `lint`; còn lỗi format/import là FAIL, trả về implementer.
- **`housekeeper` được dặn chạy `cleanup`**, nhưng lệnh này bị chặn với mọi agent: bỏ khỏi thân agent (`cleanup` là việc của điều phối viên ở bước Release).
- **`automation-engineer` không đọc được vùng `code`** (OpenAPI, `package.json`, test id trong source): thêm quyền đọc.
- **`sj96-test-design` bảo ghi quyết định scenario hiện có vào `analysis.md`**, nhưng `test-designer` không có quyền này: `test-designer` trả bảng đề xuất về điều phối viên, `analyst` ghi.
- **Cursor dùng `inherit` cho cả 14 agent** (`cursor.fast` đã bị đổi lại thành `composer-2.5`), đúng yêu cầu của user.
- **`AGENTS.md`:** dấu vết thay thế "sj96-housekeeping" trong luật phân mức vi phạm.

#### Changed
- **`guard-scope.sh` nhanh gấp đôi** (~0,7 → ~0,35 giây mỗi lần agent gọi tool trên Windows):
  - một lượt awk lấy mọi field của tool call;
  - tìm gốc project bằng phép cắt chuỗi của shell;
  - tìm file duyệt xoá bằng glob;
  - bỏ `cygpath` không cần.
- **`tests/guard-scope.test.sh`:** 43 → 52 case.

### 2026-11-30 — Tiền tố `sj96-` cho toàn bộ skill

Nguồn:
- user — "sử dụng prefix `shi@` cho toàn bộ các skill để tránh nhầm lẫn với các skill khác". `@` không hợp lệ trong tên skill: đặc tả Agent Skills chỉ cho phép chữ thường, số và `-`, và tên phải trùng thư mục.
- user chọn `shi-`, rồi đổi lại — "sử dụng prefix `sj96-` thay cho `shi-`" (2026-11-30).

#### Changed
- **Đổi tên 13 skill sang `sj96-<tên>`** (thư mục + `name`), ví dụ `sj96-work-pipeline`, `sj96-test-design`, `sj96-workflow-setup`.
- **Cập nhật mọi tham chiếu:** tài liệu, `skills:` của agent, đường dẫn script, đường dẫn hook `guard-scope` trong agent, URL kiểm cập nhật, conformance.
- **Giữ nguyên:**
  - tên vùng `housekeeping` và thư mục `docs/housekeeping/`;
  - slug `housekeeping-<ngày>`;
  - file `pipelines/test-design.md`;
  - tên agent.
- **`setup`:** nhận link agent trỏ vào `workflow-setup` của bất kỳ tên nào (cũ, `shi-`, `sj96-`) là của mình, nên thay được.
- **`install.ps1` / `install.sh`:** gỡ link skill hỏng trỏ vào repo (tên cũ).
- **README:** thêm hướng dẫn cho người đã cài bản tên cũ.

#### Added
- Conformance bước `skill-names`: mọi skill có tiền tố `sj96-`, `name` trùng thư mục và đúng đặc tả.

### 2026-11-30 — Đóng gói phát hành, báo cập nhật, playbook chuyên gia, severity/area cho test scenario

Nguồn: user — "hoàn thiện bộ skill để có thể đẩy lên github và user có thể cài skill thông qua `npx skills`. bổ sung cách thông báo cập nhật. phiên bản bắt đầu từ `0.0.1`, khi nào tôi yêu cầu release thì mới được đẩy lên `1.0.0`. các agent chuyên gia chưa có hướng dẫn rõ ràng. test design cần thêm tag severity (s1, s2, s3) và area of impact (a1, a2, a3, a4)".

User quyết định 2026-11-30:
- Severity theo hậu quả khi FAIL; Area theo độ rộng ảnh hưởng.
- Bỏ "Ưu tiên", thay bằng Severity + Area.
- Hook đầu phiên tự kiểm cập nhật.
- Repo `sj96/agent-skills`, giấy phép MIT.
- Có skill `expert-review` riêng; có skill `workflow-setup` để cài agent + hook.

#### Added
- **Skill `workflow-setup`:**
  - `agents/` chứa nguồn 14 agent, chuyển từ `.claude/agents`, kèm `models.conf`.
  - `generated/cursor`, `generated/codex` là bản sinh bởi agents-sync.
  - `VERSION` = `0.0.1`; `source.conf` ghi repo + nhánh.
  - `scripts/setup.sh|.ps1` cài agent (link/junction cho Claude, copy cho Cursor/Codex, không đụng file của user, xoá agent đã bỏ), hook guard-acceptance và hook báo cập nhật; có `--uninstall` và `--targets`.
- **`update-check.sh|.ps1`:**
  - Chạy ở hook SessionStart (`startup`) của Claude Code và Codex.
  - So `VERSION` đang cài với GitHub, tối đa 1 lần/ngày, timeout 3 giây; lỗi mạng hoặc dữ liệu lạ thì im lặng.
  - Có bản mới thì in thông báo để agent báo user, kèm `npx skills update` + chạy lại setup.
  - Tắt bằng `AGENT_SKILLS_NO_UPDATE_CHECK=1`. Cursor không có hook đầu phiên nên hướng dẫn dùng `npx skills check`.
- **Skill `expert-review`:**
  - Quy trình review chung: brief, chạy máy trước, đọc có mục đích, checklist, hiệu chỉnh S1–S4, mẫu phát hiện tốt/kém, luật.
  - Playbook cho `reviewer`, `solution-architect`, `technical-consultant`, `qc-manager`, `tech-lead`, `ui-ux-engineer`: đầu vào phải đọc, checklist có tiêu chí "Đạt khi", dấu hiệu đỏ, việc không thuộc vai, mục trả về.
- **Test scenario:**
  - Field **Severity** `s1|s2|s3` + **Area** `a1|a2|a3|a4`, thay cho Ưu tiên.
  - `pipeline-check` (sh + ps1) kiểm giá trị; còn dùng "Ưu tiên" thì báo lỗi.
  - Scenario Gauge phải có tag `sN`/`aN` khớp Severity/Area.
  - Lint spec: mỗi scenario đúng 1 tag severity và 1 tag area.
  - `test-design` mục 6 có bảng định nghĩa và bộ chạy smoke / regression nhanh / đầy đủ suy từ s × a.
- **Phát hành:** `README.md` (cài, cập nhật, gỡ, thành phần, phát triển), `LICENSE` (MIT), `.gitignore`.
- **Conformance:**
  - Bước `sev`; bước `update_check` (bản mới, cache trong ngày, `--force`, bằng nhau, dữ liệu lạ, mất file, tắt); bước `update_hook` (đăng ký/gỡ hook, giữ hook khác).
  - Kiểm `VERSION` khớp mục mới nhất của CHANGELOG.
  - Kiểm BOM cho mọi `.ps1`.

#### Changed
- **agents-sync (sh + ps1):** nguồn và đầu ra chuyển vào `workflow-setup`; nhận ra file đã sinh qua tiền tố "Sinh bởi agents-sync", nên bản cũ vẫn được thay.
- **Hook guard-scope trong agent:** tìm `.claude/skills` của project trước, rồi mới đến `~/.claude/skills`; thông báo lỗi trỏ tới cách cài.
- **`install.ps1` / `install.sh`:** chỉ link skill từ bản clone + agents-sync, rồi gọi `setup`.
- **`guard-acceptance`:** bộ cài hook (sh) nhận `MARK` để `update-check` dùng lại.
- **CHANGELOG:** chuyển sang dạng mục theo phiên bản `[0.0.1]`.
- **Tài liệu:**
  - `AGENTS.md`: quy ước phiên bản/phát hành, Severity/Area, cách cài, bảng skill.
  - Agent chuyên gia preload `expert-review`.
  - `work-pipeline/SKILL.md`, `gauge-automation`, các template test, spec mẫu: tag `s/a` thay `p0/p1`.

#### Fixed
- `guard-acceptance.ps1`: `continue` trong `switch` không bỏ qua được target không hợp lệ, nên hook bị ghi vào file của target trước. Tìm ra khi viết `update-check.ps1`, nơi gặp đúng lỗi này.

#### Removed
- `.claude/agents/`, `.cursor/agents/`, `.codex/agents/` ở gốc repo: thay bằng `workflow-setup/agents` và `generated/`.

### 2026-11-29 — Kiến trúc trước tính năng; kế hoạch tổng; reviewer và chuyên gia

Nguồn: user — "khi phát triển cần kiểm tra kiến trúc tổng thể có đáp ứng được thay đổi… không cố nhồi nhét vào một kiến trúc thiếu sự ổn định; cần một agent review công việc và đảm bảo mục tiêu được hoàn thành; thiếu điều phối và plan cho toàn bộ công việc; tạo agent chuyên gia: technical consultant, solution architect, QC manager, tech lead, ui/ux engineer". User quyết định 2026-11-29:
- Kiến trúc không đáp ứng thì xử lý theo mức.
- Session chính điều phối, có thêm subagent `planner`.
- Cổng reviewer bắt buộc bằng script ở cả kế hoạch lẫn hoàn thành.
- Gọi chuyên gia theo loại việc và mức tác động.

#### Added
- **Agent mới:**
  - `planner`: giữ kế hoạch tổng `docs/work-plan.md`.
  - `reviewer`: cổng `reviewer-plan` (trước checkpoint 2) và cổng `reviewer-done` (trước khi báo xong).
  - `solution-architect`: đánh giá mục 6.4, viết ADR.
  - `technical-consultant`, `qc-manager`, `tech-lead`, `ui-ux-engineer`.
  - Tất cả dùng model opus, có hook phạm vi, có bản sinh cho Cursor và Codex.
- **`analysis.md` mục 2:** thêm `Pipeline`, `Đổi UI/UX`, `Công nghệ mới`. Slug `bug-*`/`refactor-*` phải khớp đúng loại pipeline.
- **`analysis.md` mục 6.4 Độ phù hợp kiến trúc:**
  - Bảng 6 tiêu chí: Đáp ứng `Có | Một phần | Không`, mỗi dòng có căn cứ.
  - Kết luận `Phù hợp | Cần điều chỉnh | Cần thiết kế lại`. Script không cho kết luận `Phù hợp` khi còn tiêu chí chưa đáp ứng.
  - `Cần điều chỉnh`: ADR phải tồn tại, task điều chỉnh có trong tasks.md và đứng đầu bảng Tổng quan.
  - `Cần thiết kế lại`: feature tiền đề phải có `done_at` thì mới qua.
  - Bắt buộc với Feature và Refactor; pipeline khác được ghi `Không áp dụng`.
- **Cổng review trong `pipeline-check` (sh + ps1):**
  - `verify --stage plan` và `freeze` kiểm đủ review chuyên gia theo bảng quy tắc, kèm `reviewer-plan`. Mỗi review phải `ĐẠT`; S1 phải "Đã xử lý"; S2 phải "Đã xử lý" hoặc "Chấp nhận — user đồng ý …".
  - `reviewer-plan` phải mới hơn analysis, acceptance, tasks và mọi review chuyên gia.
  - Feature phải có hạng mục trong `docs/work-plan.md`.
  - `verify --stage done` kiểm `reviewer-done` `ĐẠT` và mới hơn mọi file đã đổi.
- **Template:** `review.md`, `work-plan.md`.
- **`scope.conf`:**
  - Vùng mới: `reviews`, `architecture`, `workplan`.
  - Quyền của 7 agent mới.
  - Agent triển khai được đọc thêm `reviews` và `architecture`.
- **Conformance:**
  - Bước `arch` (11 kỳ vọng) và `gates` (8 kỳ vọng).
  - Fixture có mục 2, mục 6.4, review, kế hoạch tổng.
  - Thêm kiểm `reviewer-done` cũ hơn file đã đổi, cho cả login lẫn Gauge.

#### Changed
- `work-pipeline/SKILL.md`:
  - Bước 3: đánh giá kiến trúc tổng thể.
  - Mục "Điều phối bằng agent": thêm 7 agent; luồng có `planner`, `solution-architect`, review kế hoạch song song, `reviewer` ở 2 cổng, `tech-lead` review code; thêm bảng review bắt buộc.
  - Bảng lệnh `verify`.
- `pipelines/*`: ghi loại pipeline và cổng review của từng loại.
- Agent `analyst`: ghi mục 2; thiết kế theo kết luận 6.4; task điều chỉnh đặt đầu.
- `AGENTS.md`: luật "kiến trúc trước, tính năng sau", bảng agent, kế hoạch tổng + cổng review.
- Template `AGENTS.md` của `project-init`.

### 2026-11-29 — Phạm vi của agent: vùng được đọc / được sửa

Nguồn: user — "chưa có ranh giới rõ ràng trong việc nội dung nào agent được phép tương tác, cái nào được phép sửa"; user quyết định 2026-11-29: hook chặn + luật trong agent, đọc theo vùng, vùng khai báo trong pipeline.conf, housekeeper chỉ xoá đường dẫn trong danh sách đã duyệt.

#### Added
- `work-pipeline/scope.conf`: vùng (`secret`, `locked`, `core`, `approval`, `analysis`, `plan`, `acceptance`, `changelog`, `exploration`, `spec`, `automation`, `reports`, `debt`, `knowledge`, `housekeeping`, `release`, `docs`, còn lại `code`) + quyền đọc/sửa + quyền với hệ thống ngoài của từng agent. Project đổi đường dẫn vùng bằng `zone.*` trong `docs/pipeline.conf`; `@frozen` = lint config đóng băng.
- `work-pipeline/scripts/guard-scope.sh` (chỉ bản sh — hook frontmatter của Claude Code chạy bằng sh, đã thử trên Windows/Git Bash): chặn Read/Grep ngoài vùng đọc, Edit/Write/NotebookEdit ngoài vùng sửa; lệnh shell: redirect, `rm/mv/cp/touch/tee`, `sed -i`, `--fix/--write`, cmdlet ghi của PowerShell, script inline có ghi file; `pipeline-check freeze|restart|cleanup`, `git commit|push|reset|checkout|clean|stash...`; file bí mật; ghi ra ngoài project (trừ thư mục tạm). Thiếu script → hook chặn (không lọt). `--explain` cho biết file thuộc vùng nào. `tests/guard-scope.test.sh` (43 case, conformance gọi).
- Frontmatter 7 agent: hook `PreToolUse` gọi `guard-scope.sh --agent <tên>`. `agents-sync` (sh + ps1) kiểm hook có mặt, sinh mục **Phạm vi** cuối thân mỗi agent từ `scope.conf` (ghi lại vào nguồn và vào bản Cursor/Codex). Conformance: fixture có `scope.conf`, mục phạm vi cũ được thay, 11 lỗi.
- Đã thử thật bằng Claude Code: `implementer` ghi `docs/…` bị chặn kèm lý do, ghi vùng `code` được phép.

#### Changed
- `guard-acceptance.sh`: `GUARD_LIB=1` để guard-scope nạp lại bộ đọc JSON (không đổi hành vi hook).
- `work-pipeline/SKILL.md` (mục Phạm vi trong "Điều phối bằng agent"), `housekeeping` (file `-approved.txt` do điều phối viên ghi; danh sách bỏ qua là lint config), `project-init` (khai báo `zone.*` theo cây thư mục thật) + template `pipeline.conf`, `AGENTS.md`.

### 2026-11-29 — Nâng cấp từ skill sang agent theo vai trò

Nguồn: user — "tôi muốn nâng cấp từ skill sang agent"; user quyết định 2026-11-29: agent theo vai trò (skill giữ làm tri thức/luật, session chính điều phối), hỗ trợ cả 3 công cụ, tự chạy giữa các checkpoint, model theo vai trò.

#### Added
- `.claude/agents/` (nguồn duy nhất, định dạng Claude Code): `analyst`, `test-designer`, `implementer`, `verifier`, `automation-engineer`, `doc-writer`, `housekeeper` — mỗi agent preload skill liên quan, không gọi agent khác, không hỏi user (trả câu hỏi kèm phương án về điều phối viên), báo cáo theo mục cố định. Model: `opus` (phân tích, thiết kế test, kiểm chứng), `sonnet` (automation, dọn dẹp), `inherit` (triển khai, tài liệu).
- `.claude/agents/models.conf`: model theo tầng (strong/default/fast) cho Cursor (`model`) và Codex (`model`, `model_reasoning_effort`). Cursor: mọi tầng `inherit` — dùng model user chọn trong Cursor, bộ skill không tự chọn model (user yêu cầu 2026-11-29).
- `work-pipeline/scripts/agents-sync.sh` + `.ps1` (cùng output từng byte): sinh `.cursor/agents/<tên>.md` và `.codex/agents/<tên>.toml` từ nguồn; kiểm name = tên file, description là một dòng YAML an toàn, model hợp lệ, skill tồn tại, thân không rỗng / không chứa `'''`; xoá file sinh ra mồ côi (chỉ file có dòng "Sinh bởi agents-sync"); `--check` cho CI. Conformance: bước `agents` (sinh, so byte, file mồ côi, file viết tay được giữ, 6 lỗi).
- `.cursor/agents/`, `.codex/agents/`: bản sinh (không sửa tay).
- `work-pipeline/SKILL.md` mục **Điều phối bằng agent**: bảng agent ↔ bước, luồng (checkpoint 1 và 2 giữ nguyên; sau freeze tự chạy, task không chung file chạy song song tối đa 3, verifier sau mỗi task, fix loop → analyst rà ngược), khi nào quay về user, brief, ghi changelog khi chạy song song, cách gọi theo từng công cụ.

#### Changed
- `install.ps1` / `install.sh`: chạy `agents-sync`, link `.claude/agents` → `~/.claude/agents/workflow` (Claude quét đệ quy), copy bản sinh vào `~/.cursor/agents` và `~/.codex/agents` (không đụng file không do agents-sync sinh); `--uninstall` gỡ tương ứng. Đã thử với HOME giả: cài, chạy lại (ok), gỡ, file lạ được giữ.
- `AGENTS.md`: mục **Agent theo vai trò** (Codex chỉ giao việc khi AGENTS.md yêu cầu); mục Skill thêm cách cài agent. Template `project-init/templates/AGENTS.md` thêm dòng Agent.

### 2026-11-29 — Test scenario tách 4 phần; không tự giả định

Nguồn: user — "test scenario cần phân biệt 4 thứ: chuẩn bị môi trường kiểm thử, dữ liệu kiểm thử, các bước thực hiện, dọn dẹp sau các step"; "không tự đưa ra giả định không được nêu trong nguồn, cần hỏi và gợi ý câu trả lời để tôi làm rõ".

#### Added
- Field scenario (acceptance, test-scenarios): **Chuẩn bị môi trường**, **Dữ liệu kiểm thử**, **Dọn dẹp** (thay Precondition, Test data); scenario `gauge` vẫn bắt buộc Chuẩn bị môi trường + Dọn dẹp. `test-design` mục 5: bảng ghi gì / không ghi gì cho từng phần, cách 4 phần ánh xạ vào Gauge (env + hook, step dữ liệu, bước, teardown/AfterScenario).
- `analysis.md` mục 10 Giả định: bảng `# | Giả định | Xác nhận` (nguồn hoặc `user ... YYYY-MM-DD`); mục 12 Câu hỏi mở thêm cột **Đề xuất trả lời** (2–4 phương án, khuyến nghị đứng đầu).
- `pipeline-check` (`.ps1` + `.sh`): field scenario mới; giả định thiếu xác nhận / xác nhận không chỉ ra nguồn / gạch đầu dòng tự do ở mục 10 → lỗi; câu hỏi thiếu đề xuất hoặc chưa có trả lời của user → lỗi. Conformance: fixture theo định dạng mới + 7 kỳ vọng.

#### Changed
- `work-pipeline/SKILL.md` bước 1 (không tự giả định — gom câu hỏi, dừng hỏi user kèm phương án gợi ý) và bước 4 (4 phần của scenario); `test-design` (expected không có nguồn → hỏi user); template `acceptance.md`, `test-scenarios.md`, `feature-analysis.md`; `AGENTS.md`.

### 2026-11-29 — Trải nghiệm thực tế của người dùng (hiện tại / mong muốn)

Nguồn: user — "thiếu mô tả hành động thực tế hay trải nghiệm thực sự của người dùng".

#### Added
- `analysis.md` mục 3.3 **Trải nghiệm hiện tại**: `Quan sát bằng` (ARTEMIS, trình duyệt, log, ticket, user kể — có bằng chứng) + bảng từng thao tác thật: U · # · Người dùng làm · Thấy / nhận được · Trải nghiệm (vướng ở đâu, mất bao lâu); chưa có tính năng → cách người dùng đang làm thay.
- Mục 3.4 **Trải nghiệm mong muốn**: cùng dạng bảng, cột trải nghiệm ghi mục tiêu đo được (số bước, thời gian chờ, điều người dùng hiểu).
- `pipeline-check` (`.ps1` + `.sh`): 3.3 có `Quan sát bằng` + ít nhất một bước; mỗi bước đủ thao tác + điều thấy (3.4 thêm trải nghiệm mong muốn); U tham chiếu có trong 3.2; mỗi U có bước ở 3.4; mục bắt đầu bằng `Không áp dụng` được miễn. Conformance: thêm 5 kỳ vọng lỗi + trường hợp miễn.

#### Changed
- "Hành trình người dùng" (3.3 cũ) thay bằng 3.3/3.4; "Khi mọi thứ không suôn sẻ" thành 3.5.
- `work-pipeline/SKILL.md` bước 1a; `test-design` (bước scenario = thao tác thật ở 3.4, 3.3 là nguồn regression/so sánh); pipeline `bugfix` (3.3 = thao tác dẫn tới lỗi), `refactor` (3.3 = 3.4 từng thao tác), `docs`, `automation`; `AGENTS.md`.

### 2026-11-29 — Mức độ ảnh hưởng hệ thống cho sửa lỗi và refactor

Nguồn: user — "trong coding khi sửa lỗi, refactor cần bổ sung mức độ ảnh hưởng đối với system".

#### Added
- `analysis.md` mục 7, bảng con **Mức độ ảnh hưởng hệ thống**: 7 khía cạnh (Phạm vi hệ thống, Người dùng, Dữ liệu, Tiền / bảo mật, Tương thích, Hiệu năng, Vận hành & rollback), mỗi khía cạnh mức Thấp / Trung bình / Cao / Nghiêm trọng + căn cứ; bảng dấu hiệu từng mức; **Mức tổng**, **Biện pháp**.
- `pipeline-check` (`.ps1` + `.sh`): feature `bug-*` / `refactor-*` thiếu bảng → FAIL; với mọi feature có bảng: đủ 7 khía cạnh, mức hợp lệ, có căn cứ, Mức tổng = mức cao nhất, từ mức Cao phải có Biện pháp. Conformance: bước `system_impact` (thiếu bảng, mức sai, thiếu căn cứ, thiếu khía cạnh, mức tổng sai, thiếu biện pháp, bảng đúng → PASS).

#### Changed
- Pipeline `bugfix`: bước 3 đánh giá mức ảnh hưởng của bản sửa; mức Cao trở lên thêm scenario thử rollback + regression từng consumer, biện pháp thành task; hotfix mức Nghiêm trọng không được gộp checkpoint.
- Pipeline `refactor`, `work-pipeline/SKILL.md` bước 3, `AGENTS.md`.

### 2026-11-29 — Đầu vào phân tích việc có code: yêu cầu + code base hiện tại

Nguồn: user — "đối với coding, input đầu vào của phân tích sẽ mô tả yêu cầu + code base hiện tại".

#### Added
- `analysis.md` mục 6.0 **Code base hiện tại**: Phiên bản (repo · branch · commit), Điểm vào, Đã đọc (file/symbol + công cụ), Test hiện có, Lịch sử.
- 6.1 Kiến trúc / 6.2 Hệ thống / 6.3 Logic: mỗi mục hai field **Hiện tại** (rút từ code, có `file:symbol`) và **Theo yêu cầu**.
- `pipeline-check` (`.ps1` + `.sh`): kiểm 6.0 có `Phiên bản`, `Đã đọc`; 6.1–6.3 có `Hiện tại`, `Theo yêu cầu`; mục bắt đầu bằng `Không áp dụng` được miễn (việc không có code). Conformance: thêm kỳ vọng thiếu field + trường hợp miễn.

#### Changed
- `work-pipeline/SKILL.md` bước 1: code base hiện tại là nguồn đầu vào bắt buộc của việc có code (điểm vào → lần theo luồng bằng code index/grep → test hiện có → git log), không phân tích khi chưa đọc code; bước 3: quy ước lấy từ `conventions.md`, hiện trạng lấy từ code base đã đọc.
- Pipeline `bugfix`, `refactor`, `automation`; `AGENTS.md` mục "Phân tích requirement".

### 2026-11-29 — Phân tích requirement theo góc nhìn người dùng và theo tầng

Nguồn: user — "pipeline thiếu phân tích requirement theo User POV"; "việc coding cần phân tích requirement từ kiến trúc > system > logic > mức độ ảnh hưởng > output đạt được".

#### Added
- `analysis.md` (template): mục **3. Góc nhìn người dùng** (3.1 người dùng, 3.2 nhu cầu `U<n>` — câu chuyện người dùng + thành công khi, 3.3 hành trình, 3.4 khi không suôn sẻ), mục **6. Phân tích theo tầng** (6.1 Kiến trúc, 6.2 Hệ thống, 6.3 Logic), mục **8. Output đạt được** (output, người dùng nhận gì, đo bằng, trong phạm vi, giới hạn); bảng yêu cầu thêm cột **Nhu cầu** (U-id hoặc `kỹ thuật`).
- `pipeline-check` (`.ps1` + `.sh`), `verify --stage plan` / `freeze`: U-id đủ câu chuyện + tiêu chí thành công, không trùng; mọi U có ít nhất một R; mọi R gắn U có thật hoặc `kỹ thuật`; 6.1–6.3 có và không trống; mục 8 có output và cách đo.
- `tests/conformance.sh`: bước `user_bad` (8 lỗi kỳ vọng + 2 trường hợp hợp lệ).

#### Changed
- Đánh số lại `analysis.md`: 3 Góc nhìn người dùng · 4 Luồng nghiệp vụ · 5 Yêu cầu · 6 Phân tích theo tầng · 7 Ảnh hưởng · 8 Output đạt được · 9 Mâu thuẫn · 10 Giả định · 11 Lesson · 12 Câu hỏi mở · 13 Lần làm trước; script, fixture và mọi tham chiếu "mục 5"/"mục 10" cập nhật theo.
- `work-pipeline/SKILL.md` bước 1: phân tích theo thứ tự người dùng → luồng + yêu cầu → kiến trúc → hệ thống → logic → ảnh hưởng → output; bước 2 checkpoint trình bày nhu cầu U, điểm chính các tầng, ảnh hưởng sơ bộ, output đạt được và phần không đạt; bước 3 biến mục 6 thành thiết kế.
- Pipeline `bugfix` (ai bị lỗi ảnh hưởng, lỗi ở tầng nào, sửa xong người dùng nhận lại gì), `refactor` (trải nghiệm người dùng không đổi, dev được gì), `automation` (người chạy/đọc suite), `docs` (người đọc là người dùng; mục 6 không áp dụng).
- `test-design`: mỗi nhu cầu U có scenario đi đúng hành trình người dùng, mỗi dòng "khi không suôn sẻ" là scenario edge/error.
- `AGENTS.md`: mục "Phân tích requirement".

### 2026-11-29 — Rà soát đụng độ và ràng buộc yếu của bộ skill

Nguồn: rà soát toàn bộ skill (user yêu cầu) → 7 đụng độ (A), 7 ràng buộc yếu (B), 7 chỗ thiếu thông tin (C); user quyết định A3, A7, B4, B7, C1, C4, C5, C6, phần còn lại theo đề xuất.

#### Added
- `work-pipeline/pipelines/`: `bugfix.md` (gồm hotfix), `small-change.md`, `refactor.md`, `docs.md`, `test-design.md`, `automation.md`, `spike.md` + bảng "Chọn pipeline theo loại việc" trong `SKILL.md` (C1: pipeline cho từng loại việc).
- `pipeline-check` (`.ps1` + `.sh`):
  - acceptance nhận scenario `Cách verify: gauge \`<spec>\`` (chỉ giữ truy vết), `freeze` đóng băng spec + concept cùng thư mục (`spec = <rel> <sha>` trong `freeze.ini`), `verify --stage done` báo spec/concept bị sửa/xoá (A1).
  - `verify --stage done` đối chiếu báo cáo JSON của Gauge (`e2e.report`, mặc định `reports/json-report/result.json`): mỗi scenario `gauge` phải `passed`, báo cáo phải mới hơn mọi file đã đổi (B2).
  - lint: spec phải mang tag trùng tên thư mục tính năng (A6, B3).
  - `steps --unused`: step/concept không spec nào dùng, bỏ qua thư viện `core_*` (B5).
  - acceptance v2+ bắt buộc `analysis.md` mục `## 10. Lần làm trước` (Yêu cầu ban đầu, Ví dụ sai, Vì sao sai, Điều chỉnh) (C6).
- `guard-acceptance` (`.ps1` + `.sh`): chặn sửa spec/concept đang đóng băng cùng acceptance của feature chưa xong; `gauge`/`npx gauge` coi là lệnh chỉ đọc (A1).
- Thư viện core: `CORE_VERSION`, in `[core <version>] FAKE_SEED=...` đầu lượt chạy (C4).
- `project-init`: bản khởi tạo tối thiểu cho việc không có code (C2); template `pipeline.conf` thêm `lint.links`, `e2e.report`; conventions thêm NAME-09 (slug), TEST-10 (thư viện core).
- `tests/conformance.sh`: 11 bước mới (acceptance trỏ spec, freeze spec, hook chặn/cho phép, báo cáo Gauge thiếu/failed/cũ/PASS, `--unused`, tag tính năng, luật changelog mới, mục 10).
- Kiểm chứng thật: thư viện core sau đổi tên 105 unit test PASS, `bien-json.spec` 9/9 ba lần, chạy riêng `ts-02` PASS; luồng acceptance → freeze → Gauge 1.6.18 thật → `verify --stage done` đọc báo cáo JSON thật PASS ở cả sh và ps; hook chặn sửa spec đóng băng (cwd tuyệt đối và tương đối), cho `gauge run`.

#### Changed
- Luật changelog: Vì sao của user phải là `user yêu cầu|quyết định|đồng ý` (chữ "user" đơn lẻ không còn được tính); sửa/xoá `.spec`/`.cpt`/`test-scenarios.md` nhận thêm `TS-` (B1).
- Thư viện core: `variable_steps.ts` → `core_variable_steps.ts`, `json_steps.ts` → `core_json_steps.ts`, `text_parameter_parser.ts` → `core_text_parameter_parser.ts`; là hợp đồng chung mọi project, không sửa tại project; step implementation automation dùng TypeScript ở mọi project (C4).
- `bien-json.spec`: biến `:SP_/:ST_` ghi ở context step, scenario chạy riêng được; tag `thu-vien-step` (A7, B6).
- Template API: bỏ step kiểm tra riêng từng field, dùng `lưu body phản hồi` + `kiểm tra JSON`; slug `so-du` (A7, A6). Template mobile/web: slug `dang-nhap`, ghi chép khám phá ở `docs/features/<slug>/exploration-<kênh>.md` (A6, C7).
- Mobile: toạ độ dự phòng theo % màn hình (`xPct`, `yPct` 0–100), `locate.ts` kiểm giá trị 0–100 (A3).
- `work-pipeline/SKILL.md`: điều kiện tiên quyết cho việc không có repo / monorepo (C2); tra knowledge 1 lần + 1 lần mỗi lỗi mới (A4); scenario Gauge trong acceptance chỉ trỏ spec, bằng chứng là báo cáo Gauge, ARTEMIS cho làm tay/thăm dò (A1, A5); lượt chạy cuối theo phạm vi task + phần bị ảnh hưởng (C5); cột Commit chỉ điền khi user yêu cầu commit (B7); restart với yêu cầu ban đầu + ví dụ sai, áp dụng cả khi phát hiện expected sai ngoài feature (C6).
- `gauge-automation/SKILL.md`: spec viết ở bước 4 và đóng băng; spec API dùng thẳng step JSON, spec web/mobile gói qua concept (A2); một slug cho docs/thư mục/tag, chạy một scenario `--tags "ts-01 & <slug>"` (A6, B3); lint không kiểm dữ liệu kiểm tra trong spec — bảng là quy ước viết (B4); cấp biến và chạy song song (B6); spec ở repo automation riêng (C3); thư viện core không đụng độ (C4).
- `test-design`, `unit-testing` (tên test nhận mã quy tắc thư viện), `shared-knowledge` (thời điểm tra), `housekeeping` (`steps --unused`), `lint-stacks.md`, `web-automation` (tag `mobile-web` đi kèm `web`), `AGENTS.md`, template `acceptance.md`, `feature-analysis.md` (mục 10), `changelog.md`, `task-breakdown.md`.

#### Phát hiện khi kiểm chứng
- Hook bản sh không chặn khi client gửi `cwd` tương đối — đã chuẩn hoá `cwd` thành tuyệt đối.
- `pipeline-check.ps1` ném lỗi với đường dẫn spec còn placeholder (`<nhóm>`) — đã coi là "không tồn tại" như bản sh.

### 2026-11-29 — Thư viện step Gauge: điều kiện một cột, kiểu ngày giờ, array theo mẫu

#### Added
- Cột `kiểu`: `date`, `datetime` (kèm định dạng `datetime|dd/MM/yyyy HH:mm`), `timestamp`, `epoch`; đọc ISO, `yyyy-MM-dd HH:mm`, `dd/MM/yyyy HH:mm`, `dd-MM-yyyy`, `+3d`, `now`, epoch; ngày không tồn tại báo lỗi (user: thêm loại dữ liệu datetime).
- Lấy một phần của biến bằng JSON path: `:SC_resp[$.data.id]`, `:SC_resp[$.items[*].sku]` — dùng trong ô giá trị khi tạo JSON, điều kiện, tham số step (user: tạo JSON lấy giá trị là variable).
- Step `tạo JSON array <biến> gồm <n> phần tử theo mẫu <bảng>` và `... theo mẫu JSON <json/file/biến>`; token sinh lại cho từng phần tử; token `:index`, `:stt` (user: tạo array số lượng theo template).
- Điều kiện ghép `and` / `or`; phép `is null`, `not null`, `is date`, `is datetime`; so sánh lớn/nhỏ nhận mọi dạng ngày giờ trên.

#### Changed
- Kiểm tra JSON/giá trị: bảng `json path | điều kiện` và `giá trị | điều kiện` thay cho hai cột phép so sánh + giá trị; step một dòng `kiểm tra JSON <nguồn> tại <path> <điều kiện>`, `kiểm tra giá trị <thực tế> <điều kiện>`; điều kiện viết dạng `> 1`, `= 'abc'`, `length >= 2`, `contains 'abc'`...; chuỗi trong nháy so đúng kiểu chuỗi (user: expression một cột).
- `:ipv4` / `:ipv6` → `:ip` = `:ip[v4]`, `:ip[v6]` (user: gộp ip).
- `core.test.ts` 105 unit test; `bien-json.spec` 9 scenario; `fake-data.md`, `gauge-automation/SKILL.md` theo cú pháp mới.

#### Removed
- Cột `phép so sánh` / `mong đợi` và step `kiểm tra giá trị <thực tế> <phép> <mong đợi>` (thay bằng cột/tham số `điều kiện`); token `:ipv4`, `:ipv6`.

### 2026-11-29 — Thư viện step Gauge: biến, dữ liệu ngẫu nhiên, JSON

#### Added
- `gauge-automation/templates/core/`: `variables.ts` (biến `:ST_/:SP_/:SC_` trên DataStore suite/spec/scenario, không phân biệt hoa thường), `fake.ts` (token `:<loại>[<tuỳ chọn>|<định dạng>]_<độ dài>`: chuỗi, chuỗi số, số có định dạng vi/en/vnd, số tiền, pick, uuid v4/v7, ulid, nanoid, hex, tên/họ/tên tiếng Anh/bỏ dấu, username, email, phone +84/84/space/dash, giới tính, CCCD, MST có chữ số kiểm tra, thẻ test đúng Luhn, địa chỉ, công ty, chữ, url/ip/mac/màu, mật khẩu, OTP, ngày/giờ có định dạng, lệch, khoảng ngẫu nhiên, ngày sinh theo tuổi; seed `FAKE_SEED`), `json.ts` (JSON path đọc/ghi/xoá, kiểu theo cột), `expression.ts` (phép so sánh ghép được: không, độ dài, số lượng, mọi, bất kỳ), `table.ts` (cột tiếng Việt/Anh), `variable_steps.ts`, `json_steps.ts`, `text_parameter_parser.ts`, `core.test.ts` (68 unit test), `bien-json.spec` (spec tự kiểm) (user: step dùng data store làm biến, prefix theo cấp, biến fake/random, step JSON với path/type/value, step dùng bảng, kiểm tra JSON với path + expression; thêm định dạng, date có format, tên, uuid, ulid).
- `gauge-automation/fake-data.md`: tra cứu biến, token, định dạng ngày, phép so sánh, bẫy viết spec.
- `api-testing/templates/wallet_steps.ts`: step `lưu body phản hồi vào <biến>`, `lưu mã trạng thái phản hồi vào <biến>`.
- Kiểm chứng: 68 unit test PASS (chạy lặp); `bien-json.spec` 6/6 PASS ba lần liên tiếp; scenario sai báo đủ mọi dòng; lint spec (sh + ps1) không lỗi; chạy chung spec web 9/9 PASS.

#### Changed
- `gauge-automation/SKILL.md`: mục "Thư viện step dùng chung", cấu trúc project, mô tả skill; `AGENTS.md`, `lint-stacks.md` (dependency `jsonpath-plus`).
- `web-automation/templates/web_login_steps.ts`, `mobile-automation/templates/login_steps.ts`: tham số qua `resolveText()` để dùng biến/token.

#### Phát hiện khi kiểm chứng (đã xử lý trong thư viện / tài liệu)
- gauge-ts mặc định đổi tham số `"0912345678"` thành số 912345678 (mất 0 đầu), `"1.50"` thành 1.5 → `text_parameter_parser.ts` giữ nguyên chữ.
- Gauge bỏ ký tự `\` trong tham số và ô bảng (`\.`, `\\.` đều thành `.`) → regex trong spec viết `[0-9]`, `[.]`; `|` trong ô bảng viết `\|`.

### 2026-11-28 — Cấu trúc thư mục spec, bảo trì scenario, động từ thao tác, skill web

#### Added
- `.claude/skills/web-automation/` (`SKILL.md`, `templates/browser.ts`, `routes.ts`, `accounts.ts`, `login_page.ts`, `web_common_steps.ts`, `web_login_steps.ts`, `dang-nhap-web.cpt`, `email-web.spec`, `exploration-notes.md`) — Gauge + Playwright (thư viện), locator role/label trước, test id dự phòng, context sạch mỗi scenario, screenshot + trace khi fail (user: thiếu skill test web).
- `pipeline-check lint` (`.ps1` + `.sh`): thư mục spec tối đa `specs.depth` cấp (mặc định 3: `<nhóm>/<tính năng>/<nội dung>.spec`), tên thư mục/file `[a-z0-9-]`, không tên chung chung (`test`, `misc`, `temp`...) (user: tối đa 3 cấp, đọc đường dẫn biết tính năng và nội dung).
- `pipeline-check lint` changelog: dòng `sửa`/`xoá` file `.spec`/`.cpt`/`test-scenarios.md` phải có R-/BR- hoặc `user` ở cột Vì sao (user: không sửa scenario chỉ vì chạy không PASS).
- `gauge-automation/SKILL.md`: mục "Động từ = thao tác người dùng thấy được", "Cấu trúc thư mục spec", "Bảo trì scenario khi tính năng mới/cập nhật".
- `work-pipeline/templates/feature-analysis.md`: bảng "Scenario hiện có bị ảnh hưởng" (giữ / cập nhật / loại bỏ / gộp-tách + lý do); `conventions.md` rule TEST-09.
- `tests/conformance.sh`: kỳ vọng thư mục quá sâu, tên sai quy tắc, tên chung chung, sửa spec với lý do "test fail" — PASS cả sh và PowerShell.
- Kiểm chứng thật (Gauge 1.6.18 + gauge-ts 0.5.1 + Playwright 1.65.1, Edge đã cài, app giả lập): spec web 3/3 PASS ba lần liên tiếp; scenario sai FAIL đúng, lưu screenshot + trace, đường dẫn trong báo cáo HTML.

#### Changed
- Động từ mặc định: bỏ `gửi` đứng một mình, thay bằng `gửi request` / `gửi yêu cầu` (user: dùng động từ thao tác như `nhập`; `gửi` chỉ khi có điểm đến).
- Template: concept `gửi số điện thoại <phone>` → `nhập số điện thoại <phone> và bấm tiếp tục`; step API `xem số dư ví ...` → `gửi request xem số dư ví ...`, `... khi chưa đăng nhập` → `... không kèm token`; spec template ghi vị trí đặt theo cấu trúc 3 cấp.
- Thuật ngữ: chỉ dùng "test scenario" — `test-design/templates/test-cases.md` → `test-scenarios.md`, sửa toàn bộ skill, `AGENTS.md`, conformance (user: không dùng test case).
- `test-design`, `work-pipeline`, `api-testing`, `mobile-automation`, `unit-testing`, `doc-writing`, `project-init` (`lint-stacks.md`, `pipeline.conf` thêm `specs.depth`, `e2e.web`; TEST-08), template test plan (dòng E2E web), `AGENTS.md` (quy tắc spec, bảo trì scenario, bảng skill): cập nhật theo các quy tắc trên.

### 2026-11-28 — Quy tắc viết spec Gauge, kho step/concept

#### Added
- `pipeline-check lint` (`.ps1` + `.sh`) với `specs.dir`: step trong spec/concept và step implementation (`specs.impl`) mở đầu bằng động từ viết thường (danh sách mặc định + `specs.verb`); tên scenario không chứa ID; đúng 1 tag `ts-<n>`/scenario, không trùng; tag `[a-z0-9-]`; concept không trùng tên; chuỗi ≥ 3 step lặp (`specs.chain`) ở ≥ 2 nơi → yêu cầu gom thành concept (user: step bắt đầu bằng hành động, chữ thường; chuỗi step → concept; ID thành tag; tag lowercase không dấu).
- Lệnh `pipeline-check steps [--grep <từ>]` — danh mục step implementation + concept kèm `file:dòng` (user: step + concept là knowledge để AI dùng lại).
- `api-testing/templates/wallet.cpt`, `mobile-automation/templates/login.cpt`.
- `tests/conformance.sh`: fixture Gauge mới (12 kỳ vọng quy tắc spec), bước `steps` — 28 bước PASS cả sh và PowerShell.
- Kiểm chứng thật (Gauge 1.6.44 + gauge-ts 0.5.1): `gauge validate` không lỗi với spec + concept + step mới; spec API chạy qua concept 3/3 PASS; `--tags "p0 & api"` lọc đúng; template qua `pipeline-check lint`.

#### Changed
- `verify-tests`: tìm scenario theo tag `ts-<n>` thay vì theo tên.
- `gauge-automation/SKILL.md`: viết lại — bảng quy tắc spec, mục "Step implementation + concept = kho tri thức", tag chuẩn, một step một hành động.
- Template spec/step/screen object (`wallet.*`, `login.*`, `example_screen.ts`, `example.cpt`) theo quy tắc mới; screen object tách `enterPhone` / `tapContinue`.
- `test-design`, `work-pipeline`, `lint-stacks.md`, template `pipeline.conf` (`specs.impl`), template `conventions.md` (TEST-08), `AGENTS.md`: cập nhật theo quy tắc mới.

### 2026-11-28 — Hai tầng test: unit test + Gauge specification-driven

#### Added
- `.claude/skills/gauge-automation/` (`SKILL.md`, `templates/example.cpt`, `templates/gauge-win-launcher.bat`) — Gauge cho mọi automation; spec mức nghiệp vụ là nguồn duy nhất (user: Gauge, specification-driven, spec là nguồn duy nhất, ngôn ngữ step tuỳ dự án).
- `.claude/skills/unit-testing/SKILL.md` — unit test bắt buộc theo task, tên test truy vết ID quy tắc, ngưỡng coverage trong lint, mutation testing module lõi (user: chọn cả 4 ràng buộc).
- `api-testing/templates/wallet.spec`, `wallet_steps.ts`; `mobile-automation/templates/session.ts`, `login.spec`, `login_steps.ts`.
- `pipeline-check` (`.ps1` + `.sh`): `verify-tests` kiểm case `Tự động hoá: gauge \`spec\`` trỏ đúng scenario có step; `lint` với `specs.dir` kiểm mọi scenario mang TS-id, không trùng; lệnh `run <nhóm>` (mutation, e2e); khoá `<lệnh>.pass` (PASS theo chuỗi output khi exit code không tin được).
- `shared-knowledge`: lesson S2 (Gauge ts plugin trên Windows cần launcher trung gian), S3 (Stryker Windows exit code sai).
- `tests/conformance.sh`: bước `tests_gauge_bad`, `run_mutation`, kỳ vọng spec trong `lint` — 27 bước, PASS cả sh và PowerShell.
- Kiểm chứng thật: Gauge 1.6.44 + gauge-ts 0.5.1 chạy spec API với mock (3/3 PASS, case sai FAIL đúng); `gauge validate` spec mobile không lỗi; hook theo tag `mobile` không chạy khi chạy spec API; Vitest coverage threshold FAIL đúng; Stryker 10.1 báo mutant sống sót và điểm đúng.

#### Changed
- `mobile-automation`: từ WDIO + Mocha thành lớp thiết bị dưới Gauge (WebdriverIO standalone `remote()`, phiên mở theo tag `mobile`, chụp màn hình thiết bị khi scenario fail); `locate.ts` dùng phiên thay vì biến toàn cục.
- `api-testing`: thành lớp API dưới Gauge; step lưu response trong DataStore của scenario.
- `test-design`: case tự động hoá viết thẳng thành scenario Gauge, `test-cases.md` chỉ trỏ tới; template thêm biến thể case `gauge`.
- `work-pipeline/SKILL.md`: hai tầng test trong task, `run e2e` / `run mutation`, bảng lệnh mới.
- `project-init`: `lint-stacks.md` thêm mục "Unit test, coverage, mutation" (9 stack) và "Gauge"; template `pipeline.conf` thêm `lint.coverage`, `lint.specs`, `specs.dir`, `mutation.*`, `e2e.*`; template `conventions.md` thêm TEST-04..08 và danh sách module lõi.
- `AGENTS.md`: mục "Test: hai tầng", bảng skill.

#### Removed
- `mobile-automation/templates/example.spec.ts`, `wdio.shared.conf.ts` — test runner WDIO/Mocha thay bằng Gauge.
- `api-testing/templates/example.api.spec.ts` — test runner Vitest cho API thay bằng Gauge.

### 2026-11-28 — Skill doc-writing

#### Added
- `.claude/skills/doc-writing/SKILL.md` — viết theo người đọc (dòng "Dành cho: ... — để ..."), văn phong theo vai trò người đọc, Markdown trong repo là nguồn duy nhất, đăng sang Confluence/Jira/Word-PDF/Google Docs/trang web (user: 4 loại tài liệu, 5 nơi giao, văn phong tuỳ người đọc).
- `templates/outlines.md` — khung 9 loại: đặc tả tính năng, design doc, ADR, runbook/setup, báo cáo test, postmortem, báo cáo tiến độ, hướng dẫn người dùng, SOP.
- `templates/publish.md` — sổ theo dõi bản đăng để cập nhật đúng trang, không tạo trùng.

#### Changed
- `AGENTS.md`: thêm `doc-writing` vào bảng skill.

### 2026-11-28 — Skill api-testing

#### Added
- `.claude/skills/api-testing/SKILL.md` — test API bằng code TS mặc định (theo project nếu đã có công cụ khác); nguồn OpenAPI / Postman collection / Confluence-Jira; ma trận case mỗi endpoint; luồng nhiều bước tự tạo + dọn dữ liệu; checklist bảo mật cơ bản (lỗ hổng = S1); hiệu năng/tải luôn hỏi user trước (user: TS + tuỳ dự án; 3 nguồn spec; đủ 4 phạm vi).
- `templates/api_client.ts` (fetch, chặn host ngoài `API_ALLOWED_HOSTS`, che dữ liệu nhạy cảm, đo thời gian), `templates/schema.ts` (contract theo OpenAPI 3.0/3.1 bằng swagger-parser + Ajv), `templates/example.api.spec.ts` (Vitest).
- Kiểm chứng: type-check sạch; chạy thật với mock API + OpenAPI 3.0 — 5/5 test PASS, validator bắt sai contract, chặn host production.

#### Changed
- `AGENTS.md`: thêm `api-testing` vào bảng skill.

### 2026-11-28 — Skill mobile-automation

#### Added
- `.claude/skills/mobile-automation/SKILL.md` — Appium + WebdriverIO (TS) cho Android/iOS, local + device farm/CI; quy trình khám phá ARTEMIS → viết → chạy thật, PASS 3 lần liên tiếp; flaky = S2 (user: framework WDIO/TS, mọi nền tảng, vị trí test tuỳ dự án, tự chạy thật).
- `templates/locate.ts` — tìm/chạm phần tử: locator động theo thứ tự ưu tiên, toạ độ tỉ lệ làm dự phòng (rule ARTEMIS của user).
- `templates/example_screen.ts`, `templates/example.spec.ts`, `templates/wdio.shared.conf.ts`, `templates/exploration-notes.md`.
- Kiểm chứng: 4 file TS type-check sạch với WebdriverIO 10.1 + TypeScript 7; chưa chạy trên thiết bị.

#### Changed
- `AGENTS.md`: thêm `mobile-automation` vào bảng skill.

### 2026-11-28 — Skill test-design

#### Added
- `.claude/skills/test-design/` (`SKILL.md`, `templates/test-cases.md`, `templates/test-plan.md`) — thiết kế test bằng EP, BVA, DT, ST, PW, EG, UC; Markdown trong repo; chi tiết từng bước; test plan gọn theo rủi ro (user: định dạng Markdown, đủ 4 nhóm kỹ thuật, chi tiết từng bước, test plan AI làm được và user dễ đọc).
- Lệnh `pipeline-check verify-tests <file> [--analysis ...]` (`.ps1` + `.sh`): kiểm tài liệu test case — độ phủ, field bắt buộc gồm Kỹ thuật (mã hợp lệ), bước, placeholder.
- `tests/conformance.sh`: bước `tests_good`, `tests_bad`, `tests_noanalysis`.

#### Changed
- `pipeline-check.sh`: tên file trong thông báo lỗi của phần kiểm scenario lấy theo file thật (`acceptance.md` hoặc file test case).
- `work-pipeline/SKILL.md` bước 4: sinh scenario theo skill `test-design`.
- `AGENTS.md`: thêm `test-design` vào bảng skill.

### 2026-11-28 — Mức độ vi phạm và sổ nợ kỹ thuật

#### Added
- `.claude/skills/project-init/standards/severity.md` — thang S1–S4, xử lý theo mức, chỉ S4 được bỏ qua (user: vi phạm phải xác định mức trước rồi mới phân cấp xử lý).
- `.claude/skills/project-init/templates/debt.md` — sổ nợ kỹ thuật `docs/debt.md`.
- `pipeline-check lint` (`.ps1` + `.sh`): kiểm cột Mức độ của mọi rule trong `conventions.md`; kiểm `docs/debt.md` (S1 chưa done → FAIL, S2/S3 thiếu xử lý/hạn → FAIL, quá hạn → WARN, ID/mức/trạng thái hợp lệ).
- `tests/conformance.sh`: 10 kỳ vọng mới cho mức độ + sổ nợ.

#### Changed
- `project-init/templates/conventions.md`: cột Mức độ cho mọi bảng rule, mức mặc định theo loại rule.
- `project-init/SKILL.md`: vi phạm có sẵn phân mức rồi xử lý (thay cho "vi phạm có sẵn → baseline"); baseline chỉ cho S4, hoặc kèm dòng debt với S2/S3; `docs/debt.md` trong kết quả init.
- `project-init/templates/gap-report.md`: bảng vi phạm có sẵn theo mức.
- `work-pipeline/SKILL.md`: phát hiện khi review ghi mức; vi phạm có sẵn gặp trên đường đi xử lý theo mức; Release cập nhật sổ nợ; mục "Bỏ qua vi phạm có rủi ro".
- `housekeeping/SKILL.md`, `templates/report.md`: mỗi mục có mức độ, S1 báo ngay, S1–S3 chưa xử lý vào sổ nợ.
- `AGENTS.md`: mục "Vi phạm: phân mức rồi mới xử lý".

### 2026-11-28 — Phân tích ảnh hưởng, bù đắp project có sẵn

#### Added
- `.claude/skills/project-init/templates/gap-report.md` — báo cáo thiếu sót khi init project có sẵn (user: bù thiếu sót dựa trên knowledge dự án, không dùng rule cứng).
- Kiểm bảng ảnh hưởng trong `pipeline-check verify` (cả `.ps1` và `.sh`): mỗi dòng có bằng chứng tìm phụ thuộc và cột Xử lý trỏ tới task/scenario có thật (user: xác định ảnh hưởng của thay đổi lên phần còn lại).
- `tests/conformance.sh`: bước `impact_bad` (5 kiểu lỗi bảng ảnh hưởng).

#### Changed
- `work-pipeline/templates/feature-analysis.md` mục 5: bảng ảnh hưởng (Thay đổi | Phụ thuộc | Bằng chứng | Xử lý), dòng "Hiện trạng vùng có sẵn".
- `work-pipeline/SKILL.md`: phân tích ảnh hưởng bằng công cụ ở bước 3, mỗi phụ thuộc có task/regression ở bước 5, dừng khi định sửa thứ chưa có trong bảng ở bước 6, regression toàn project ở bước 7, mục "Làm hỏng phần khác vì chỉ nhìn vào thay đổi"; ghi "Hiện trạng" khi chạm vùng cũ.
- `project-init/SKILL.md`: mục "Project có sẵn — bù đắp dựa trên knowledge của dự án" (thứ tự nguồn knowledge, gap report, ngay / khi chạm tới / không làm, baseline); mỗi rule ghi nguồn.
- `project-init/templates/conventions.md`: quy ước ghi nguồn cho rule.
- `AGENTS.md`: tóm tắt hai quy tắc trên.

### 2026-11-28 — Script đa nền tảng, changelog, lint theo stack, dọn dẹp

#### Added
- `.claude/skills/work-pipeline/scripts/pipeline-check.ps1`, `pipeline-check.sh` — hai bản cùng logic (PowerShell 5.1+ / POSIX sh + awk), không cần cài thêm gì. Lý do: user yêu cầu skill chạy được trên nhiều OS mà không phụ thuộc Python.
- `.claude/skills/work-pipeline/scripts/guard-acceptance.ps1`, `guard-acceptance.sh` — hook chặn sửa acceptance, kèm trình cài/gỡ hook cho Claude Code, Cursor, Codex (gộp vào cấu hình có sẵn, giữ hook khác).
- `.claude/skills/work-pipeline/tests/conformance.sh` — chạy cùng kịch bản với cả hai bản, so output; 21 bước, PASS trên PowerShell 5.1, dash, gawk `--posix`.
- Lệnh `pipeline-check fix` + nhóm `fix.*` trong `pipeline.conf` — format và import do công cụ xử lý, không tốn token (user yêu cầu).
- `.claude/skills/work-pipeline/templates/changelog.md` + kiểm changelog trong `verify --stage done` (khớp kế hoạch task, khớp ổ đĩa, có nguồn truy ngược) (user yêu cầu).
- `.claude/skills/project-init/standards/lint-stacks.md` — bộ lint dựng sẵn cho 14 stack, gồm nhóm `unused` và bảng khả năng tự sửa import (user yêu cầu: lint theo dự án, stack không cố định).
- `.claude/skills/project-init/templates/pipeline.conf` — thay cho `pipeline.json`.
- `.claude/skills/housekeeping/` (`SKILL.md`, `templates/report.md`) — dọn định kỳ thứ không còn dùng, xoá cần 2 bằng chứng (user yêu cầu).
- `install.sh` — cài skill + hook cho macOS/Linux.
- `.claude/skills/shared-knowledge/lessons/S1-thay-script-hook.md` + dòng S1 trong `index.md` — bài học từ sự cố hook.
- `CHANGELOG.md` (file này).

#### Changed
- Cấu hình project `docs/pipeline.json` → `docs/pipeline.conf` (dạng `key = value`); trạng thái đóng băng `freeze.json` → `freeze.ini`. Lý do: đọc/ghi được bằng sh + awk, không cần parser JSON.
- `work-pipeline/SKILL.md`: cách gọi script theo shell; changelog ở bước Triển khai/Release; `fix` trước `lint`; mục "Thứ sẽ bị thay thế / không còn dùng"; quy tắc "thay rồi mới xoá" (lesson S1); luật an toàn khi xoá.
- `work-pipeline/templates/task-breakdown.md`: mỗi task có Mục tiêu, Scenario, Input, bảng Output (tạo/sửa/xoá theo file), Cách làm, Done khi, Ngoài phạm vi, Rủi ro, Kích thước (user: break task quá sơ sài).
- `work-pipeline/templates/feature-analysis.md`: thêm "Thứ sẽ bị thay thế / không còn dùng".
- `project-init/SKILL.md`: nhận diện stack, nhóm `fix.*` và `unused`, lệnh chạy được cả `sh -c` lẫn `cmd /c`, tạo `CHANGELOG.md` cho project.
- `project-init/standards/comments-docs.md`: comment mặc định tiếng Việt (user yêu cầu); kiểm comment nhắc lại code hiểu được tiếng Việt.
- `project-init/standards/folder-structure.md`: profile S/M/L theo quy mô + ngưỡng nâng cấp (user yêu cầu).
- `install.ps1`: gọi guard bản PowerShell thay vì Python.
- `AGENTS.md`: công cụ thay token, changelog và dọn dẹp, bảo trì script hai bản, skill `housekeeping`.
- Hook trong `~/.claude/settings.json`, `~/.cursor/hooks.json`, `~/.codex/hooks.json`: entry Python → entry PowerShell.

#### Removed
- `.claude/skills/work-pipeline/scripts/pipeline_check.py`, `guard_acceptance.py` — thay bằng bản `.ps1`/`.sh`. **Sự cố:** xoá trước khi đổi hook → hook gọi file không tồn tại, exit 2, chặn mọi thao tác ghi tới khi cài hook mới (lesson S1).
- `.claude/skills/project-init/templates/pipeline.json` — thay bằng `pipeline.conf`.
- `.claude/skills/work-pipeline/scripts/__pycache__/` — bytecode của script Python cũ, sót lại vì lệnh xoá đầu tiên bị hook chặn.

### 2026-11-28 — Khởi tạo bộ skill

#### Added
- `work-pipeline`: quy trình 8 bước (phân tích → output → cấu trúc base → acceptance đóng băng → break task → triển khai → kiểm thử → release), fix loop 2 lần rồi rà soát lại từ đầu, bắt đầu lại khi scenario không thể đạt.
- `shared-knowledge`: bài học 2 cấp (dùng chung / theo project), index 1 dòng/lesson, graduate khi gặp ≥ 3 lần.
- `project-init`: quy ước (`conventions.md`), naming theo Google Style, cấu trúc thư mục dễ tìm, comment & docs, lint thực thi quy ước, AGENTS.md của project.
- `AGENTS.md`, `CLAUDE.md` (`@AGENTS.md`), `install.ps1` — một thư mục skill duy nhất (`.claude/skills`) dùng chung cho Claude Code, Cursor, Codex.
