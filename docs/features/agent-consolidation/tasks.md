# Gộp agent 15 → 6, review theo rủi ro, `next` + bàn giao — Task breakdown

> Output feature: bộ skill (agent, `scope.conf`, `pipeline-check`, tài liệu quy trình, test) · Người dùng output: điều phối viên, user duyệt checkpoint, người cài bộ skill, người bảo trì · DoD: xem [acceptance.md](acceptance.md)
> Phân tích: [analysis.md](analysis.md) · Freeze: `freeze.ini` (do script tạo — không sửa tay)
> Agent của task: cột `Agent` (R24) và `Review code` (R30, câu 11) ghi sẵn ở bảng Tổng quan dù template mới có ở T6 — `pipeline-check` đọc cột theo tên (`col()`), bản cũ bỏ qua cột lạ. Repo này: `skills/**` là vùng `code` → `implementer` làm mọi task sửa bộ skill; `CHANGELOG.md` (vùng `release`) và `docs/conventions.md` (vùng `locked`) do **điều phối viên** làm (T26, T27 — `reviews/tech-lead.md` #2). `Review code: Có` = task đổi logic script/hook/quyền (`pipeline-check`, `agents-sync`, `scope.conf`), viết lại tài liệu lõi điều phối (`orchestration.md`) hoặc xoá.
> Kích thước tính trên file viết tay; file trong `generated/` chỉ sinh bằng `agents-sync` (ARCH-02) nên liệt kê trong Output (để changelog/`waves` đối chiếu) nhưng không tính vào S/M.

## Cấu trúc base
```
skills/sj96-work-pipeline/
├── flow.conf                    MỚI — <pipeline> | <nhóm> | <ID bước> | <người làm ∈ 6 agent> | <khi> | <chờ> | <output> | <template> |
│                                <handoff> | <xong khi> (BR-16); Feature (T4), 13 pipeline nhóm A (T28), nhóm C + loại B (T29)
├── scope.conf                   6 khối agent (T3 hợp nhất, T23 xoá 9 khối cũ); zone.handoff, zone.initgap trước zone.docs
├── orchestration.md             ma trận 6 agent + lăng kính, giao theo `next`, hàng Khởi tạo (T12)
├── scripts/pipeline-check.{sh,ps1}   lệnh `next` (T5–T7: bộ máy duyệt flow.conf + tập cổng/kiểu kiểm; T28–T29: cổng; T32–T35: dòng dữ liệu của
│                                     từng pipeline); verify kiểm handoff (+ `Ghi hộ:`), WARN reviews/ lạ, cột Agent,
│                                     Review code; check_system_impact chọn bảng theo cột (T1)
├── scripts/agents-sync.{sh,ps1}      sinh thêm mục "Output theo vai" từ flow.conf (T4)
├── templates/handoff.md         MỚI — Agent:, Bước:, [Tạo bù:], [Ghi hộ:], 4 mục, ≤ 30 dòng (T4)
├── templates/checkpoints.md     MỚI — Checkpoint | Kết quả | Ngày | Ghi chú; chỉ điều phối viên ghi (T30, R32)
└── tests/                       conformance.sh, guard-scope.test.sh, process-pipelines.sh
skills/sj96-workflow-setup/agents/   analyst, test-designer, implementer, automation-engineer, verifier, reviewer (+ models.conf)
skills/sj96-expert-review/roles/     6 playbook lăng kính + reviewer (giữ ID = tên vai cũ)
```
Thứ tự: sửa lỗi phát sinh `check_system_impact` trước (T1); công cụ (`scope.conf`, `flow.conf`, `next`, handoff, `flow.conf` đủ 24 pipeline T28, T29, T32–T35) → thân agent → tài liệu → check tên vai cũ (T25, bằng chứng xoá) → **xoá 9 agent sau cùng** (T23, BR-8, lesson S1) → test nâng cấp/rollback → phát hành.

## Tổng quan
| # | Task | Output chính | Scenario | Phụ thuộc | Agent | Review code | Kích thước | Trạng thái |
|---|---|---|---|---|---|---|---|---|
| T1 | Sửa check_system_impact chọn bảng có cột Khía cạnh | `pipeline-check.sh`, `.ps1`, `conformance.sh` | TS-121, TS-122, TS-123, TS-124 | — | implementer | Có | M | done |
| T2 | Đổi thông báo kế hoạch tổng sang analyst | `pipeline-check.sh`, `.ps1`, `conformance.sh` | TS-23, TS-24, TS-25, TS-26, TS-27 | T1 | implementer | Không | S | done |
| T3 | Hợp nhất quyền 6 agent trong scope.conf | `scope.conf`, `guard-scope.test.sh`, `process-pipelines.sh` | TS-10, TS-11, TS-12, TS-13, TS-14, TS-15, TS-16, TS-17, TS-18, TS-19, TS-20, TS-22, TS-35, TS-93, TS-94, TS-95, TS-110, TS-111, TS-116, TS-117, TS-118, TS-119, TS-120, TS-156 | — | implementer | Có | M | done |
| T4 | Tạo flow.conf, template handoff và mục Output theo vai | `flow.conf`, `templates/handoff.md`, `agents-sync.sh`, `.ps1`, `conformance.sh` | TS-86, TS-99, TS-100, TS-101, TS-102, TS-103 | T2, T3 | implementer | Có | M | done |
| T5 | Thêm lệnh next đọc flow.conf cho Feature tới checkpoint 2 | `pipeline-check.sh`, `.ps1`, `conformance.sh`, `reference/pipeline-check.md`, `SKILL.md` | TS-54, TS-55, TS-56, TS-57, TS-58, TS-59, TS-60, TS-61, TS-62, TS-63, TS-64, TS-74, TS-75, TS-77, TS-78, TS-79, TS-85, TS-153, TS-154, TS-165, TS-168 | T4 | implementer | Có | M | done |
| T6 | Mở rộng next cho vòng triển khai, cột Agent và Review code | `pipeline-check.sh`, `.ps1`, `conformance.sh`, `task-breakdown.md`, `steps/5-break-task.md` | TS-65, TS-66, TS-67, TS-68, TS-69, TS-70, TS-71, TS-72, TS-82, TS-83, TS-84, TS-151, TS-152, TS-162, TS-163 | T5 | implementer | Có | M | done |
| T7 | Kiểm handoff, tạo bù, ghi hộ và cảnh báo reviews lạ | `pipeline-check.sh`, `.ps1`, `conformance.sh` | TS-76, TS-80, TS-81, TS-87, TS-88, TS-89, TS-90, TS-91, TS-92, TS-125, TS-126, TS-127, TS-155 | T6 | implementer | Có | M | done |
| T8 | Viết lại thân agent analyst theo việc gộp | `agents/analyst.md`, `conformance.sh` | TS-30, TS-32, TS-44, TS-104 | T35 | implementer | Không | S | done |
| T9 | Viết lại thân agent implementer theo việc gộp | `agents/implementer.md`, `conformance.sh` | TS-31, TS-45, TS-106 | T8 | implementer | Không | S | done |
| T10 | Viết lại reviewer với tham số lăng kính | `agents/reviewer.md`, `sj96-expert-review/SKILL.md`, `roles/reviewer.md` | TS-40, TS-41, TS-42, TS-109 | T4 | implementer | Không | M | done |
| T11 | Thêm đầu vào, bàn giao, tạo file cho 3 agent còn lại | `test-designer.md`, `automation-engineer.md`, `verifier.md`, `conformance.sh` | TS-52, TS-97, TS-98, TS-105, TS-107, TS-108 | T9, T10 | implementer | Không | M | done |
| T12 | Viết lại orchestration theo 6 agent và next | `orchestration.md`, `SKILL.md`, `conformance.sh`, `process-pipelines.sh` | TS-29, TS-34, TS-38, TS-39, TS-43, TS-46, TS-47, TS-48, TS-49, TS-112, TS-113, TS-114, TS-115, TS-164 | T11 | implementer | Có | M | done |
| T13 | Đổi người làm trong 5 pipeline đợt 1 | `bugfix`, `code-review`, `data-fix`, `dependency-upgrade`, `incident` | TS-40 | T12 | implementer | Không | M | done |
| T14 | Đổi người làm trong 5 pipeline đợt 2 | `infra`, `planning`, `release`, `requirement-analysis`, `security-audit` | TS-40, TS-46 | T12 | implementer | Không | M | done |
| T15 | Đổi người làm trong 5 pipeline đợt 3 | `spike`, `test-design`, `test-run`, `ui-from-design`, `ux-design` | TS-30, TS-47, TS-48 | T12 | implementer | Không | M | done |
| T16 | Cập nhật các bước quy trình cho analyst và handoff | `steps/1-2`, `3`, `4`, `6-8`, `templates/changelog.md` | TS-96 | T7 | implementer | Không | M | done |
| T17 | Cập nhật template phân tích, review, kế hoạch tổng | `feature-analysis`, `design-spec`, `review`, `work-plan`, `report-test-run` | TS-29 | T12 | implementer | Không | M | done |
| T18 | Cập nhật template báo cáo loại B | `report-code-review`, `report-security-audit`, `report-incident`, `report-release`, `report-planning` | TS-34, TS-40 | T12 | implementer | Không | M | done |
| T19 | Ghi người làm phần sản xuất trong 3 playbook | `roles/solution-architect.md`, `technical-consultant.md`, `ui-ux-engineer.md` | TS-41, TS-44 | T10 | implementer | Không | S | done |
| T20 | Đổi tên vai làm việc trong 3 playbook còn lại | `roles/tech-lead.md`, `qc-manager.md`, `security-auditor.md` | TS-40, TS-41 | T10 | implementer | Không | S | done |
| T21 | Cập nhật skill dọn dẹp và khởi tạo project | `sj96-housekeeping/SKILL.md`, `sj96-project-init/SKILL.md`, `templates/AGENTS.md` | TS-32, TS-115, TS-116 | T3 | implementer | Không | M | done |
| T22 | Đổi README và setup sang 6 agent | `README.md`, `sj96-workflow-setup/SKILL.md`, `process-pipelines.sh` | TS-36 | T12 | implementer | Không | M | done |
| T23 | Xoá 9 agent cũ, khối quyền và bản sinh | `agents/` (9 xoá), `generated/` (36 xoá), `scope.conf`, `guard-scope.test.sh`, `conformance.sh` | TS-01, TS-02, TS-08, TS-21, TS-53 | T8, T9, T10, T11, T12, T13, T14, T15, T16, T17, T18, T19, T20, T21, T22, T25 | implementer | Có | M | done |
| T24 | Thêm test nâng cấp và rollback setup | `conformance.sh` | TS-03, TS-04, TS-05, TS-06, TS-07, TS-09 | T23 | implementer | Không | S | done |
| T25 | Thêm check tên vai cũ chỉ còn ở lăng kính | `conformance.sh` | TS-28, TS-33 | T12, T13, T14, T15, T16, T17, T18, T19, T20, T21, T22 | implementer | Không | S | done |
| T26 | Tăng VERSION và ghi CHANGELOG bản gộp agent | `VERSION`, `CHANGELOG.md` | TS-37, TS-50 | T24 | điều phối viên | Không | S | done |
| T27 | Sửa ví dụ agent trong conventions.md | `docs/conventions.md` | TS-51 | T23 | điều phối viên | Không | S | done |
| T28 | Thêm cổng và kiểu kiểm cho pipeline nhóm A | `pipeline-check.sh`, `.ps1`, `conformance.sh` | TS-166 | T31 | implementer | Có | M | done |
| T29 | Thêm cổng loại B, khai báo pipeline và luật làm trực tiếp | `flow.conf`, `pipeline-check.sh`, `.ps1`, `conformance.sh` | TS-143, TS-150 | T33 | implementer | Có | M | done |
| T30 | Thêm checkpoints.md cho checkpoint giữa chừng | `templates/checkpoints.md`, `pipeline-check.sh`, `.ps1`, `conformance.sh` | TS-157, TS-158 | T3, T7 | implementer | Có | M | done |
| T31 | Thêm field lựa chọn ở mục 2 và luật chọn unit test hay Gauge | `pipeline-check.sh`, `.ps1`, `conformance.sh`, `feature-analysis.md`, `steps/1-2-phan-tich.md` | TS-159, TS-160, TS-161 | T16, T30 | implementer | Có | M | done |
| T32 | Ghi dãy bước 7 pipeline nhóm A đợt 1 vào flow.conf | `flow.conf`, `conformance.sh` | TS-128, TS-129, TS-130, TS-131, TS-132, TS-133, TS-134 | T28 | implementer | Không | M | done |
| T33 | Ghi dãy bước 6 pipeline nhóm A đợt 2 vào flow.conf | `flow.conf`, `conformance.sh` | TS-135, TS-136, TS-137, TS-138, TS-139, TS-140 | T32 | implementer | Không | M | done |
| T34 | Ghi dãy bước Thiết kế test, Spike, Sự cố, Release, Phân tích | `flow.conf`, `conformance.sh` | TS-141, TS-142, TS-144, TS-145, TS-146 | T29 | implementer | Không | M | done |
| T35 | Ghi dãy bước Review, Kiểm thử, Audit, Lập kế hoạch | `flow.conf`, `conformance.sh` | TS-73, TS-147, TS-148, TS-149, TS-167 | T34 | implementer | Không | M | done |

Trạng thái: `todo` · `doing` · `done` · `blocked (<lý do>)` · Phụ thuộc: `T<n>` cách nhau bằng dấu phẩy, không có thì `—` · Kích thước: `S` (≤ 2 file, ≤ ~150 dòng) · `M` (≤ 5 file).

Cột `Agent`: `implementer` · `automation-engineer` · `điều phối viên` (R24) · Cột `Review code`: `Có` · `Không` (R30).

Đợt (`sh skills/sj96-work-pipeline/scripts/pipeline-check.sh waves docs/features/agent-consolidation`, 2026-12-02 — `RESULT: PASS (23 đợt, 35 task chưa xong)`): 1 T1, T3 · 2 T2, T21 · 3 T4 · 4 T5, T10 · 5 T6, T19, T20 · 6 T7 · 7 T16, T30 · 8 T31 · 9 T28 · 10 T32 · 11 T33 · 12 T29 · 13 T34 · 14 T35 · 15 T8 · 16 T9 · 17 T11 · 18 T12 · 19 T13, T14, T15, T17, T18, T22 · 20 T25 · 21 T23 · 22 T24, T27 · 23 T26. Điều phối viên chạy lại sau mỗi task xong.
Giao ngay: T1, T3

Checklist `acceptance.md` mục 3: C-01…C-04 — mọi task (Done khi) và lượt chạy cuối; C-05 — T1…T7, T11, T12, T22…T25, T28…T35 (case mới chạy hai chiều, ghi `changelog/T<n>.md`; `reviews/qc-manager.md` #6); C-06 — T23 đứng sau mọi task thay chỗ dùng và sau T25 (check tên cũ là bằng chứng thứ hai trước khi xoá); C-07 — T3, T4, T8…T11, T23, T32…T35 (`generated/` chỉ qua `agents-sync`); C-08 — T1, T2, T5…T7, T28…T35; C-09, C-10 — điều phối viên (review kế hoạch, `docs/work-plan.md`); C-11 — T5…T7, T28…T35; C-12 — T4; C-13 — mọi task ghi `handoff/T<n>.md` sau khi T7 xong (task trước T7 không tạo bù — R19b chỉ tạo bù handoff của bước; bước thiếu handoff do agent kế tiếp tạo bù theo `next`).

## Chi tiết task

### T1 — Sửa check_system_impact chọn bảng có cột Khía cạnh
- **Agent:** implementer
- **Mục tiêu:** `verify` không còn báo "thiếu khía cạnh …" khi mục "Mức độ ảnh hưởng hệ thống" điền đúng thứ tự template (bảng thang mức trước bảng khía cạnh); vẫn báo khi thiếu khía cạnh thật. Sửa lỗi phát sinh R28 (câu 9 = A).
- **Scenario:** TS-121, TS-122, TS-123, TS-124
- **Input:** analysis mục 9 (dòng template), `pipeline-check.sh` `table()` dòng 133–143 và `check_system_impact` (dòng ~394); bản `.ps1` tương ứng.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `system-impact-table-order`: fixture theo thứ tự template, fixture bảng khía cạnh trước, fixture thiếu 1 khía cạnh; chạy cả sh và ps1 (viết **trước**, chạy FAIL trên bản cũ) |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | `check_system_impact`: duyệt các bảng trong mục, chọn bảng đầu tiên có cột `Khía cạnh` (thêm hàm phụ lấy bảng theo cột, không đổi `table()`) |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | cùng logic, cùng thông báo; giữ UTF-8 BOM |

- **Cách làm:**
  1. Viết case `system-impact-table-order`, chạy trên bản hiện tại → ghi output FAIL.
  2. Sửa bản sh, rồi bản ps1 cùng logic.
  3. Chạy lại case → PASS cả sh và ps1; chạy `conformance.sh` toàn bộ.
- **Done khi:**
  - [ ] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS, case `system-impact-table-order` FAIL trên bản cũ / PASS trên bản sửa (ghi lệnh + output vào `changelog/T1.md`)
  - [ ] `sh skills/sj96-work-pipeline/scripts/pipeline-check.sh lint` PASS
  - [ ] rule CODE-01, CODE-03, TEST-02 đã soát
- **Ngoài phạm vi:** không đổi template `feature-analysis.md` (T17 chỉ đổi chữ khác); không đổi `table()`.
- **Rủi ro / giả định:** hàm khác cũng dùng `table()` lấy bảng đầu tiên trong mục có nhiều bảng — chỉ sửa `check_system_impact` (câu 9), ghi phát hiện khác vào báo cáo.

### T2 — Đổi thông báo kế hoạch tổng sang analyst
- **Agent:** implementer
- **Mục tiêu:** `check_workplan` nói "agent analyst cập nhật" (R6); danh sách review bắt buộc (`need_reviews`/`rv()`) giữ nguyên, hồ sơ cũ qua `verify` như trước (U4).
- **Scenario:** TS-23, TS-24, TS-25, TS-26, TS-27
- **Input:** T1 (cùng file); `pipeline-check.sh` dòng 889, 892, 901; `.ps1` dòng 491, 496, 499.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | comment + 2 thông báo `check_workplan`: `agent planner` → `agent analyst` |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | cùng 2 thông báo + comment; giữ BOM |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | kỳ vọng `pipes_report_bad` → `… — agent analyst cập nhật`; `gates` có chạy `--stage done` thì giữ, không thì thêm case `gates-legacy-reviews-done` (TS-25, user (A)) |

- **Cách làm:**
  1. Đổi kỳ vọng test trước → FAIL trên bản cũ.
  2. Sửa thông báo hai bản.
  3. `git diff 2c38f07` vùng `need_reviews`/`rv()` (sh 640–659, ps1 429–446) phải rỗng (TS-26).
- **Done khi:**
  - [ ] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (`pipes_report_bad`, `pipes_reviews`, `gates`)
  - [ ] diff `need_reviews`/`rv()` so với `2c38f07` rỗng
  - [ ] `pipeline-check lint` PASS
- **Ngoài phạm vi:** không đổi ID lăng kính, không đổi tên file review.
- **Rủi ro / giả định:** Không có

### T3 — Hợp nhất quyền 6 agent trong scope.conf
- **Agent:** implementer
- **Mục tiêu:** `analyst`, `implementer`, `reviewer` có quyền hợp nhất theo analysis 6.2; `test-designer`, `automation-engineer` đọc `*` (R27); vùng `handoff`, `initgap`, `checkpoints` đứng trước `zone.docs`; 6 agent ghi `handoff`, `analyst` ghi `initgap`, không agent nào ghi `checkpoints` (R32). 9 khối cũ **giữ** tới T23.
- **Scenario:** TS-10, TS-11, TS-12, TS-13, TS-14, TS-15, TS-16, TS-17, TS-18, TS-19, TS-20, TS-22, TS-35, TS-93, TS-94, TS-95, TS-110, TS-111, TS-116, TS-117, TS-118, TS-119, TS-120, TS-156
- **Input:** analysis 6.2 (bảng quyền), R7, R14, R18, R21, R27, BR-15; mục 7 "Scenario hiện có" dòng `guard-scope.test.sh`.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scope.conf` | `zone.handoff = docs/features/*/handoff/**`, `zone.initgap = docs/init-gap-report.md`, `zone.checkpoints = docs/features/*/checkpoints.md` (+ `desc.*`; `checkpoints` không có trong `write` của agent nào — chỉ điều phối viên, như `prodrun`, R32) trước `zone.docs`; `agent.analyst.write` + `architecture, workplan, spike, housekeeping, handoff, initgap`; `agent.implementer.read = *`, `.write` + `docs, architecture, report, design, @approved, handoff`; `agent.reviewer.write = reviews, report, handoff`; `test-designer`/`automation-engineer` `read = *`, + `handoff`; `verifier` + `handoff`; `external` theo 6.2 |
| sửa | `skills/sj96-work-pipeline/tests/guard-scope.test.sh` | case mới `analyst-write-merged-zones`, `analyst-no-reviews`, `reviewer-no-authored-zones`, `reviewer-write-reviews-report`, `implementer-write-docs`, `test-designer-no-report-design`, `implementer-no-analysis-plan`, `implementer-approved-protected`, `handoff-zone`, `cp-create-output`, `initgap-zone`, `checkpoints-zone` (6 agent ghi `docs/features/a/checkpoints.md` → 2 — TS-156), `read-all-but-secret`; đổi agent 28 case cũ theo bảng gộp (TS-22); đảo 2 case `implementer` report/design; case `cp -t` → `test-designer`; `@approved` → `implementer`; 2 case `grep -rn`/`rg` → agent giả `narrow` qua `GUARD_SCOPE` trỏ bản sao `scope.conf` có `agent.narrow.read` hẹp (TS-120, user (A)) |
| sửa | `skills/sj96-work-pipeline/tests/process-pipelines.sh` | `pipelines-scope`: người ghi `report` = `analyst implementer verifier reviewer`; `design` = `implementer`; quét cục bộ/`reviews`/`external` = `reviewer`; `handoff`, `initgap`, `checkpoints` đứng trước `zone.docs` |
| sửa | `skills/sj96-workflow-setup/agents/analyst.md` | mục "Phạm vi" (sinh bởi `agents-sync`) |
| sửa | `skills/sj96-workflow-setup/agents/implementer.md` | mục "Phạm vi" (sinh) |
| sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | mục "Phạm vi" (sinh) |
| sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | mục "Phạm vi" (sinh) |
| sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | mục "Phạm vi" (sinh) |
| sửa | `skills/sj96-workflow-setup/agents/verifier.md` | mục "Phạm vi" (sinh) |
| sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | sinh |

- **Cách làm:**
  1. Viết/đổi case `guard-scope.test.sh` trước; chạy → case mới FAIL trên bản cũ.
  2. Sửa `scope.conf` (vùng mới đúng thứ tự, quyền theo 6.2).
  3. `sh skills/sj96-work-pipeline/scripts/agents-sync.sh` để sinh lại mục "Phạm vi" + `generated/`.
  4. Sửa `process-pipelines.sh` `pipelines-scope`; chạy 3 bộ test.
- **Done khi:**
  - [ ] `sh skills/sj96-work-pipeline/tests/guard-scope.test.sh` PASS (case mới FAIL trên bản cũ — ghi `changelog/T3.md`)
  - [ ] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (gồm `pipelines-*`)
  - [ ] `sh skills/sj96-work-pipeline/scripts/agents-sync.sh --check` PASS; `pipeline-check lint` PASS
  - [ ] rule ARCH-04, TEST-03, TEST-06 đã soát
- **Ngoài phạm vi:** không xoá 9 khối cũ (T23); không sửa thân agent ngoài mục sinh.
- **Rủi ro / giả định:** `GUARD_SCOPE` (biến có sẵn, `guard-scope.sh` dòng 29) dùng cho agent giả `narrow` — chỉ trong test. **Bộ skill đã cài link thẳng vào working tree** (`~/.claude/agents/workflow`, `~/.claude/skills/sj96-work-pipeline` → repo — `reviews/technical-consultant.md` #2): sửa `scope.conf` đổi ngay quyền của chính các agent đang làm W3; `scope.conf` hỏng giữa chừng → `guard-scope` fail-closed chặn mọi agent. Cách giảm: sửa `scope.conf` trong một lần Edit trọn vẹn rồi chạy `guard-scope.test.sh` ngay; không xoá khối agent cũ (T23 mới xoá) khi đợt sau còn dùng; hook chặn hết → trả về, điều phối viên tự sửa `scope.conf` (vùng ngoài agent) theo báo cáo.

### T4 — Tạo flow.conf, template handoff và mục Output theo vai
- **Agent:** implementer
- **Mục tiêu:** một nguồn "bước → agent → output → thứ tự → cổng chờ → xong khi" (`flow.conf`, BR-16, khai báo `pipeline.<…>` + dòng bước 11 cột, có `<sau>` cho cổng cuối dãy) chỉ có dòng của 6 agent; ở task này chỉ có dãy **Feature** (23 pipeline còn lại: T28, T29); `agents-sync` sinh mục "Output theo vai" trong thân 6 agent và 4 bản sinh; template handoff có `Agent:`, `Bước:`, `Tạo bù:`, `Ghi hộ:` (tuỳ chọn), 4 mục.
- **Scenario:** TS-86, TS-99, TS-100, TS-101, TS-102, TS-103
- **Input:** T2, T3; analysis BR-9, BR-11, BR-16, R16, R18, R26; user (A) TS-102.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| tạo | `skills/sj96-work-pipeline/flow.conf` | header giải thích khai báo `pipeline.<…>` + 11 cột (gồm `<sau>`) + tập cổng và kiểu kiểm hợp lệ (BR-16); dãy Feature theo BR-9 (`1-2-phan-tich` ∥ `so-phuong-an` khi `Công nghệ mới=Có`, `3-cau-truc-base`, `4-acceptance`, `5-break-task`, `review-plan`, `T<n>`, `verify-T<n>`, `review-T<n>` khi `Review code=Có`, `final`, `review-done`); người làm ∈ 6 agent, template trỏ file có thật |
| tạo | `skills/sj96-work-pipeline/templates/handoff.md` | `Agent:`, `Bước:`, comment `Tạo bù:` và `Ghi hộ: điều phối viên <ngày> (host chặn)`; `## Quyết định`, `## File đã ghi`, `## Agent sau cần biết` (trỏ `file:mục` để agent sau dùng Grep/Read có offset), `## Câu hỏi mở`; ≤ 30 dòng |
| sửa | `skills/sj96-work-pipeline/scripts/agents-sync.sh` | đọc `flow.conf`, gom theo người làm, ghi mục giữa `<!-- flow:begin -->`/`<!-- flow:end -->`; `--check` bắt lệch |
| sửa | `skills/sj96-work-pipeline/scripts/agents-sync.ps1` | cùng output từng byte; giữ BOM |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | fixture agents-sync thêm `flow.conf` + kỳ vọng mục; case `process-flow-conf` (agent ∈ 6, có ở hàng ma trận, template tồn tại, không dòng `user`/`điều phối viên`); case `handoff-template` |
| sửa | `skills/sj96-workflow-setup/agents/analyst.md` | mục "Output theo vai" (sinh) |
| sửa | `skills/sj96-workflow-setup/agents/implementer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/verifier.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | sinh |

- **Cách làm:**
  1. Viết case fixture agents-sync + `process-flow-conf` + `handoff-template` → FAIL.
  2. Tạo `flow.conf` (đối chiếu ma trận hiện hành + BR-1) và `templates/handoff.md`.
  3. Sửa `agents-sync.sh`, rồi `.ps1`; so output hai bản trên fixture.
  4. Chạy `agents-sync.sh`; chạy test.
- **Done khi:**
  - [ ] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (case mới FAIL trên bản cũ)
  - [ ] `sh skills/sj96-work-pipeline/scripts/agents-sync.sh --check` PASS; sh = ps1 từng byte (TS-101)
  - [ ] `pipeline-check lint` PASS; rule ARCH-02, ARCH-03, CODE-01, CODE-06 đã soát
- **Ngoài phạm vi:** `next` chưa đọc `flow.conf` (T5); dòng của 23 pipeline ngoài Feature (T29, T32–T35); 9 agent cũ không có dòng trong `flow.conf`.
- **Rủi ro / giả định:** hàng ma trận `orchestration.md` còn tên cũ tới T12 → `process-flow-conf` đối chiếu ma trận (hai chiều) chạy đủ từ T12; trước đó chỉ kiểm agent ∈ 6 + template + cổng/kiểu kiểm thuộc tập hợp lệ (ghi trong case). Mục "Output theo vai" sinh vào thân agent đang chạy W3 (link working tree — xem T3): chỉ thêm mục giữa marker, không đổi phần thân khác.

### T5 — Thêm lệnh next đọc flow.conf cho Feature tới checkpoint 2
- **Agent:** implementer
- **Mục tiêu:** `pipeline-check next <feature>` (sh = ps1, chỉ đọc, < 5 giây) là **bộ máy chung** duyệt các dòng của pipeline trong `flow.conf` (thứ tự, nhóm ∥, `khi`, cổng `chờ`, kiểu `xong khi` — BR-9, BR-16), không rẽ nhánh theo tên pipeline; in dòng `NEXT`/`WARN`/`RESULT` đúng BR-9 dòng 1–9 cho Feature + hồ sơ lỗi; checkpoint 1 qua khi `Trạng thái` chứa `Đã xác nhận` hoặc `Checkpoint 1 đã duyệt`, hoặc đã có `acceptance.md`/`tasks.md` (câu 12); review còn S1/S2 → chủ file lấy từ cột Vị trí, tra `flow.conf` (user (A) TS-62); có trong tài liệu lệnh.
- **Scenario:** TS-54, TS-55, TS-56, TS-57, TS-58, TS-59, TS-60, TS-61, TS-62, TS-63, TS-64, TS-74, TS-75, TS-77, TS-78, TS-79, TS-85, TS-153, TS-154, TS-165, TS-168
- **Input:** T4 (`flow.conf`); analysis BR-9 (dòng 3 theo câu 12), BR-9b, BR-10, BR-16, R15 (nhiều hồ sơ một lần gọi), R17.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | usage + dispatcher `next`; code `next` đặt giữa marker `# next:begin` / `# next:end` (không chứa tên `Pipeline` nào — TS-165); hàm `cmd_next` (bộ máy duyệt `flow.conf`) + hàm kiểu kiểm `file`, `verify:<phần>`, `review:<lăng kính>`, `handoff` và cổng `cau-hoi`, `checkpoint-1`, `freeze` (dùng `pipe_of`, `need_reviews`, lỗi `verify` theo stage, `freeze.ini`); suy `Pipeline` từ tiền tố slug khi chưa có `analysis.md`; cột `<chờ>`, `<sau>` (BR-16); in `NEXT … · đầu vào: … · output: … · xong khi: …`, tiền tố `∥`, `RESULT next: <n> việc` / `RESULT next: FAIL <lý do>` exit 1; nhận nhiều hồ sơ — mỗi hồ sơ một khối `== <đường dẫn>`, một hồ sơ thì giữ output như cũ (R15, TS-168) |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | cùng output từng byte; giữ BOM |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `next` fixture `next-01`…`next-09`, `next-07a/b/c`, `next-err-1`, `next-missing`, `next-cp1-legacy` (`Checkpoint 1 đã duyệt`), `next-cp1-inferred` (`Draft` + có `acceptance.md`); fixture ở dạng dữ liệu (thư mục hồ sơ + file kỳ vọng — dùng lại ở W2.2); so sh ↔ ps1 bằng **một** lần gọi mỗi bản cho mọi fixture `next` (nhiều hồ sơ — `reviews/technical-consultant.md` #4), chỉ fixture cần exit/lỗi riêng mới gọi riêng; `next-multi` (gọi nhiều hồ sơ = ghép các lần gọi riêng; một hồ sơ lỗi → khối `== …` + một dòng `FAIL <lý do>`, khối khác vẫn in, `RESULT next: FAIL <lỗi>/<k> hồ sơ lỗi · <n> việc` exit 1 — R15, TS-168); `next-readonly` (không file đổi), `next-time` (ghi số); `process-next-documented`; `process-next-no-pipeline-branch` (grep 24 tên `Pipeline` giữa marker `next:begin`/`next:end` của sh và ps1 → 0; FAIL trên bản có nhánh `PIPE == "Sửa lỗi"` cố ý — TS-165) |
| sửa | `skills/sj96-work-pipeline/reference/pipeline-check.md` | dòng bảng lệnh `next` + dạng dòng BR-10 |
| sửa | `skills/sj96-work-pipeline/SKILL.md` | danh sách lệnh có `next` |

- **Cách làm:**
  1. Dựng fixture + kỳ vọng cho từng dòng BR-9 1–9 (Feature), checkpoint 1 kiểu cũ, lỗi → FAIL (lệnh chưa có).
  2. Viết `cmd_next` bản sh (chỉ đọc; không gọi `lint`/test).
  3. Port sang ps1; so byte trên mọi fixture.
  4. Đo thời gian trên hồ sơ `docs/features/agent-consolidation`; ghi tài liệu lệnh.
- **Done khi:**
  - [ ] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (case `next`, `next-readonly`, `next-time`, `process-next-documented`)
  - [ ] `sh skills/sj96-work-pipeline/scripts/pipeline-check.sh next docs/features/agent-consolidation` < 5 giây (ghi số vào `changelog/T5.md`); ghi thời gian chạy cả bộ `conformance.sh` trước/sau task
  - [ ] `pipeline-check lint` PASS; rule CODE-03, CODE-04, CODE-05 đã soát
- **Ngoài phạm vi:** vòng triển khai (T6), handoff/tạo bù/ghi hộ/WARN reviews (T7), dòng và cổng của 23 pipeline khác (T28, T29, T32–T35 — gồm loại B, TS-73).
- **Rủi ro / giả định:** chạy `verify` trong `next` có thể chậm trên hồ sơ lớn — dùng lại hàm kiểm trong cùng tiến trình, không gọi lại script. Hồ sơ này (~294 KB) là hồ sơ đo `next-time`.

### T6 — Mở rộng next cho vòng triển khai, cột Agent và Review code
- **Agent:** implementer
- **Mục tiêu:** BR-9 dòng 10–15 chạy đúng (task theo `waves`, verifier sau handoff task, merge-changelog, lượt cuối, reviewer-done, release); `tasks.md` có cột `Agent` tuỳ chọn ∈ {`implementer`, `automation-engineer`, `điều phối viên`} (task `điều phối viên` → `NEXT điều phối viên · task T<n>`, không giao agent); thiếu cột → suy theo vùng Output (vùng không agent nào ghi → `điều phối viên`) + `WARN` (câu 8 = A, R24); cột `Review code` ∈ {`Có`, `Không`} — task `Có` đã bàn giao → thêm dòng `∥ reviewer` lăng kính `tech-lead` cạnh `verifier`, thiếu cột → `WARN` (câu 11, R30); `verify --stage plan` kiểm giá trị hai cột; `waves` không đổi kết quả với `tasks.md` cũ.
- **Scenario:** TS-65, TS-66, TS-67, TS-68, TS-69, TS-70, TS-71, TS-72, TS-82, TS-83, TS-84, TS-151, TS-152, TS-162, TS-163
- **Input:** T5; analysis R17, R24, R30, BR-9 dòng 10–11.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | kiểu kiểm `tasks` + cổng `merge-changelog`, `release` (dòng 10–15; `release` ghi ở cột `<sau>` của `review-done`, qua khi `checkpoints.md` có dòng `release | điều phối viên xong` → `RESULT next: 0 việc`); `check_tasks` kiểm cột `Agent` ∈ {`implementer`, `automation-engineer`, `điều phối viên`} và `Review code` ∈ {`Có`, `Không`} khi có; suy agent theo vùng Output (đọc `zone.*`) |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | cùng logic; giữ BOM |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | fixture `next-10a/b/c`, `next-10-coordinator` (task `Agent: điều phối viên`), `next-11` (`Review code: Không`), `next-11-review` (`Review code: Có` → 2 dòng ∥), `next-11b`, `next-11-nocol` (WARN), `next-12`…`next-15`; case `tasks-agent-column`, `tasks-review-code-column`; `waves` giữ kỳ vọng |
| sửa | `skills/sj96-work-pipeline/templates/task-breakdown.md` | thêm cột `Agent`, `Review code` vào bảng Tổng quan + chú thích giá trị và tiêu chí `Review code: Có` (task lớn có logic, chạm module lõi, hoặc xoá) |
| sửa | `skills/sj96-work-pipeline/steps/5-break-task.md` | trường Agent và Review code của task (analyst điền) |

- **Cách làm:**
  1. Fixture + kỳ vọng → FAIL.
  2. Sửa sh, port ps1, so byte.
  3. Sửa template + bước 5; chạy `waves` trên fixture cũ.
- **Done khi:**
  - [ ] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (`next`, `tasks-agent-column`, `tasks-review-code-column`, `waves`; case mới FAIL trên bản cũ — ghi `changelog/T6.md`)
  - [ ] `sh skills/sj96-work-pipeline/scripts/pipeline-check.sh verify docs/features/agent-consolidation --stage plan` không báo lỗi cột `Agent`/`Review code` của chính hồ sơ này
  - [ ] `pipeline-check lint` PASS
- **Ngoài phạm vi:** handoff (T7).
- **Rủi ro / giả định:** Không có

### T7 — Kiểm handoff, tạo bù, ghi hộ và cảnh báo reviews lạ
- **Agent:** implementer
- **Mục tiêu:** `verify` kiểm `handoff/*.md` có mặt (≤ 30 dòng, `Agent:`/`Bước:`, 4 mục, `Agent:` = chủ bước theo `flow.conf`/cột `Agent` của task, `Tạo bù:` ∈ 6 agent, `Ghi hộ:` đúng dạng `điều phối viên <yyyy-mm-dd> (host chặn)` — câu 13, BR-15); thiếu handoff của bước đã xong không lỗi, `next` thêm `· tạo bù: handoff/<bước>.md` vào dòng của bước kế tiếp (R19b, 6.4 (v)); file lạ trong `reviews/` → `WARN` ở `next` và `verify`.
- **Scenario:** TS-76, TS-80, TS-81, TS-87, TS-88, TS-89, TS-90, TS-91, TS-92, TS-125, TS-126, TS-127, TS-155
- **Input:** T6; analysis R19, R19b, R22, R23, BR-11, BR-12, BR-13, BR-15.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | `check_handoff` trong `verify`; `cmd_next` gắn `tạo bù`; WARN `reviews/` lạ |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | cùng logic; giữ BOM |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `handoff-checks` (30/31 dòng, thiếu mục, thiếu `Agent:`, sai chủ, `Tạo bù:` hợp lệ/không, `Ghi hộ:` đúng dạng/sai dạng), `reviews-unknown-file`, fixture `next-old` (tạo bù); TS-125 (ghi đè cùng file) kiểm theo đúng cách `acceptance.md` ghi cho TS-125 (`reviews/tech-lead.md` #3); fixture cũ giữ kỳ vọng (TS-92) |

- **Cách làm:**
  1. Case mới → FAIL.
  2. Sửa sh, port ps1, so byte.
  3. Chạy toàn bộ conformance (fixture không có `handoff/` không đổi kết quả).
- **Done khi:**
  - [ ] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (case mới FAIL trên bản cũ)
  - [ ] `pipeline-check lint` PASS
- **Ngoài phạm vi:** thân agent ghi handoff (T8–T11); dòng `flow.conf` của pipeline ngoài Feature (T32–T35).
- **Rủi ro / giả định:** Không có

### T8 — Viết lại thân agent analyst theo việc gộp
- **Agent:** implementer
- **Mục tiêu:** `agents/analyst.md` nêu đủ việc nhận từ `planner`, `technical-consultant`, `solution-architect` (6.4 + ADR cùng lượt bước 3), quan sát 3.3–3.5, trích token, quét dọn dẹp, spike; mục Đầu vào (dòng `NEXT` + handoff), Bàn giao, Tạo file output (Write, hoặc `cp` template rồi Edit khi Write bị chặn; bị chặn cả hai → trả nguyên văn kèm lý do để điều phối viên ghi hộ — BR-15), Không làm (không chạy bộ test/lint đầy đủ, trả về khi brief ngoài vai hoặc không có dòng `NEXT`); chỉ phiên được giao kế hoạch tổng ghi `docs/work-plan.md` (BR-5); việc của `analyst` trong mọi pipeline theo BR-9c…BR-9e (quét dọn dẹp, spike, loại B).
- **Scenario:** TS-30, TS-32, TS-44, TS-104
- **Input:** T35 (mục "Output theo vai" đủ 24 pipeline); analysis BR-1, BR-5, BR-9c…BR-9e, BR-14, BR-15, R2, R20.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-workflow-setup/agents/analyst.md` | description, `skills:` (giữ 2 skill nạp sẵn), mục Việc/Đầu vào/Bàn giao/Tạo file output/Không làm/Trả về; trỏ `docs/spikes/`, `report-<nhóm>` |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | `process-spike`: `pwrites analyst spike`, `analyst.md` trỏ `docs/spikes/`; `process-consistency`: `analyst.md` có `report-<nhóm>` |
| sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | sinh |

- **Cách làm:**
  1. Đổi kỳ vọng 2 check → FAIL.
  2. Viết lại thân (gọn, trỏ file bước/pipeline thay vì chép).
  3. `agents-sync.sh`; chạy conformance.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (`process-spike`, `process-consistency`)
  - [x] `agents-sync.sh --check` PASS; `pipeline-check lint` PASS (các case T8 ✓; conformance tổng còn lỗi ngoài T8 — `process-flow-conf-gate-names`)
  - [ ] TS-104 chạy ở lượt cuối (ENV-7) — ghi chú cho verifier
- **Trạng thái:** done
- **Ngoài phạm vi:** không đổi `model:`/tầng (câu 5 = A).
- **Rủi ro / giả định:** thân dài làm tăng token mỗi lời gọi — giữ ≤ ~90 dòng, trỏ file. **Agent đang chạy W3 đổi ngay** (link working tree — `reviews/technical-consultant.md` #2): từ khi sửa xong, phiên `analyst` mới đòi brief có dòng `NEXT` → từ T7 điều phối viên trích dòng `NEXT` vào mọi brief; mở phiên mới sau T8–T11 để nạp thân mới; không xoá agent cũ (T23) khi đợt sau còn dùng.

### T9 — Viết lại thân agent implementer theo việc gộp
- **Agent:** implementer
- **Mục tiêu:** `agents/implementer.md` nêu việc nhận từ `doc-writer` (tài liệu, dàn ý, runbook, postmortem, release notes), `housekeeper` (xoá theo `@approved`), `ui-ux-engineer` phần sản xuất (spec + prototype), tái hiện unit test của Sửa lỗi; Đầu vào/Bàn giao/Tạo file output (gồm đường lui ghi hộ — BR-15)/Không làm.
- **Scenario:** TS-31, TS-45, TS-106
- **Input:** T8 (cùng `conformance.sh`); analysis BR-1, R3, R20.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-workflow-setup/agents/implementer.md` | description + mục Việc (code/tài liệu/xoá đã duyệt/thiết kế), Đầu vào, Bàn giao, Tạo file output, Không làm; `skills:` giữ |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | `process-tasks-owner`: `implementer` không có quyền `plan` |
| sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | sinh |

- **Cách làm:**
  1. Đổi kỳ vọng `process-tasks-owner` → chạy.
  2. Viết thân; `agents-sync.sh`; chạy conformance.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (`process-tasks-owner` ✓)
  - [x] `agents-sync.sh --check` PASS; `pipeline-check lint` PASS (case T9 ✓)
- **Trạng thái:** done
- **Ngoài phạm vi:** không đổi tầng model (`inherit`).
- **Rủi ro / giả định:** chính `implementer` đang làm W3 nạp thân mới ngay khi sửa (link working tree): thân mới đòi dòng `NEXT` trong brief → điều phối viên trích dòng `NEXT` từ T7; mở phiên mới sau T8–T11; không xoá agent cũ khi đợt sau còn dùng (T23 sau cùng).

### T10 — Viết lại reviewer với tham số lăng kính
- **Agent:** implementer
- **Mục tiêu:** `reviewer` nhận `Lăng kính:` / `Cổng:` qua brief, đọc đúng `roles/<ID>.md`, ghi `reviews/<ID>.md`; một phiên nhiều lăng kính khi mức < Cao, `reviewer-plan` cuối phiên (câu 2 = A); cổng xong Review/Audit ở phiên mới (câu 1 = A); review code task `Review code: Có` (lăng kính `tech-lead`, `handoff/review-T<n>.md`); mâu thuẫn giữa lăng kính → nêu cả hai; tạo file output gồm đường lui ghi hộ (BR-15).
- **Scenario:** TS-40, TS-41, TS-42, TS-109
- **Input:** T4; analysis BR-2, BR-3, BR-4, BR-6, R4, R5, R11.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | description, mục Việc (lăng kính, cổng, report Review/Audit, quét cục bộ), Đầu vào, Bàn giao, Tạo file output, Không làm |
| sửa | `skills/sj96-expert-review/SKILL.md` | description; bảng "Lăng kính" (ID giữ); bỏ "đúng một playbook", bỏ "trừ `solution-architect` ghi 6.4"; nhiều lăng kính một phiên |
| sửa | `skills/sj96-expert-review/roles/reviewer.md` | tham số lăng kính, thứ tự lăng kính → `reviewer-plan` |
| sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh |

- **Cách làm:**
  1. Viết 3 file theo BR-2…BR-6.
  2. `agents-sync.sh`; đọc lại theo bước TS-40…TS-42.
- **Done khi:**
  - [ ] review theo bước TS-40, TS-41, TS-42 (ghi kết quả vào `changelog/T10.md`)
  - [ ] `agents-sync.sh --check` PASS; `pipeline-check lint` PASS
- **Ngoài phạm vi:** 6 playbook lăng kính (T19, T20).
- **Rủi ro / giả định:** `reviewer` đang review W3 nạp thân mới ngay (link working tree): review lại kế hoạch/code W3 sau T10 dùng thân mới — mở phiên mới, brief có dòng `NEXT` và `Lăng kính:`; không xoá 6 agent chuyên gia cũ (T23) khi lượt review W3 còn dùng.

### T11 — Thêm đầu vào, bàn giao, tạo file cho 3 agent còn lại
- **Agent:** implementer
- **Mục tiêu:** `test-designer`, `automation-engineer`, `verifier` có Đầu vào/Bàn giao/Tạo file output (gồm đường lui ghi hộ — BR-15)/Không làm; chỉ `verifier` chạy bộ test/lint đầy đủ (BR-14); check cho cả 6 agent; frontmatter tầng model + skill nạp sẵn của 3 agent gộp đúng câu 5 = A (TS-52).
- **Scenario:** TS-52, TS-97, TS-98, TS-105, TS-107, TS-108
- **Input:** T9, T10; analysis R20, BR-14, BR-15.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | Đầu vào, Bàn giao, Tạo file output, Không làm |
| sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | như trên |
| sửa | `skills/sj96-workflow-setup/agents/verifier.md` | như trên + "chỉ verifier chạy bộ test/lint đầy đủ" |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `process-agent-handoff-sections` (6 agent) |
| sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | sinh |

- **Cách làm:**
  1. Case `process-agent-handoff-sections` → FAIL.
  2. Sửa 3 thân; `agents-sync.sh`; chạy conformance; đọc frontmatter (TS-52).
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (`process-agent-handoff-sections` ✓)
  - [x] `agents-sync.sh --check` PASS; `pipeline-check lint` PASS (case T11 ✓)
  - [ ] TS-105, TS-107, TS-108 chạy ở lượt cuối (ENV-7)
- **Trạng thái:** done
- **Ngoài phạm vi:** việc chính của 3 agent không đổi.
- **Rủi ro / giả định:** `test-designer`, `verifier` đang làm W3 nạp thân mới ngay (link working tree): thân mới đòi dòng `NEXT` → điều phối viên trích dòng `NEXT`; mở phiên mới sau T11 để nạp thân mới.

### T12 — Viết lại orchestration theo 6 agent và next
- **Trạng thái:** done
- **Agent:** implementer
- **Mục tiêu:** `orchestration.md`: bảng Agent 6 dòng; ma trận + bảng chủ file chỉ giao cho 6 agent (lăng kính ghi `reviewer` · lăng kính `<ID>`); đồ thị Feature 5 lời gọi tới checkpoint 2; review theo rủi ro; review code theo cột `Review code` (R30); một chủ `docs/work-plan.md`; giao theo `next` cho mọi pipeline, brief trích dòng `NEXT`, cấm agent ngoài 6, không chép hộ output (trừ đường lui ghi hộ khi host chặn cả Write lẫn `cp` + Edit — BR-15); hàng Khởi tạo (điều phối viên); điều phối viên ghi thêm một dòng cuối `checkpoints.md` ngay sau mỗi checkpoint giữa chừng user duyệt và sau mỗi cổng mình làm (`chay-that`, `build`, `dang`, `changelog-project`, `don`), không sửa dòng cũ (R32, câu 16, 20 — TS-164); thiếu lựa chọn → giao `analyst` theo dòng `NEXT` (R31); chế độ vai trò 6 file; ma trận khớp `flow.conf` hai chiều.
- **Scenario:** TS-29, TS-34, TS-38, TS-39, TS-43, TS-46, TS-47, TS-48, TS-49, TS-112, TS-113, TS-114, TS-115, TS-164
- **Input:** T5, T11; analysis BR-1…BR-5, BR-14, R5, R10, R21.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/orchestration.md` | toàn bộ mục Agent, Giao việc theo pipeline, Review kế hoạch bắt buộc (ghi "lăng kính"), Song song (chủ file), đồ thị, Giao việc (brief), Theo công cụ, hàng Khởi tạo |
| sửa | `skills/sj96-work-pipeline/SKILL.md` | dòng 77: `planner` → `analyst`; điều phối dùng `next` |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `process-matrix-owners`, `process-orchestration-next`; `process-flow-conf` đối chiếu **hai chiều**: tập agent làm việc của mỗi hàng ma trận = tập agent của pipeline đó trong `flow.conf` (lăng kính tính riêng — `reviews/solution-architect.md` #3) |
| sửa | `skills/sj96-work-pipeline/tests/process-pipelines.sh` | `pipelines-orchestration` cột người viết report loại B: Sự cố `analyst implementer`, Release `verifier implementer`, Review `reviewer`, Audit `reviewer`, Lập kế hoạch `analyst` |

- **Cách làm:**
  1. Case mới + kỳ vọng `pipelines-orchestration` → FAIL.
  2. Viết lại `orchestration.md` theo BR-1 (đối chiếu `flow.conf`).
  3. Đếm lời gọi trên đồ thị (TS-43); chạy test.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (gồm `pipelines-*`, `process-acceptance-order`, `process-cleanup-gates`)
  - [x] review theo bước TS-38, TS-39, TS-43, TS-46…TS-49, TS-112, TS-113
  - [x] `pipeline-check lint` PASS
- **Ngoài phạm vi:** file pipeline (T13–T15).
- **Rủi ro / giả định:** điều phối viên đang dùng chính `orchestration.md` này để điều phối W3 (link working tree): luật giao việc đổi ngay khi sửa xong — từ T12, điều phối viên giao theo bản mới (theo `next`, 6 agent); task còn lại của W3 vẫn dùng agent cũ cho tới T23 thì chấp nhận được vì 9 agent cũ còn file và khối quyền.

### T13 — Đổi người làm trong 5 pipeline đợt 1
- **Trạng thái:** done
- **Agent:** implementer
- **Mục tiêu:** 5 file pipeline giao việc cho 6 agent theo BR-1; review bắt buộc ghi là lăng kính; Review: `reviewer` viết `report.md`, cổng xong phiên mới.
- **Scenario:** TS-40
- **Input:** T12.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/pipelines/bugfix.md` | `planner` → `analyst`; lăng kính |
| sửa | `skills/sj96-work-pipeline/pipelines/code-review.md` | `tech-lead` (người làm) → `reviewer` lăng kính `tech-lead`; vai khác = lăng kính; cổng phiên mới |
| sửa | `skills/sj96-work-pipeline/pipelines/data-fix.md` | `planner` → `analyst`; lăng kính |
| sửa | `skills/sj96-work-pipeline/pipelines/dependency-upgrade.md` | `planner`/`technical-consultant` (phân tích) → `analyst`; lăng kính |
| sửa | `skills/sj96-work-pipeline/pipelines/incident.md` | `planner` → `analyst`, `doc-writer` → `implementer` |

- **Cách làm:**
  1. Sửa từng file theo BR-1.
  2. Chạy `process-pipelines.sh` + conformance.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (`pipelines-files`)
  - [x] `pipeline-check lint` PASS
- **Ngoài phạm vi:** 6 pipeline chỉ có lăng kính không đổi.
- **Rủi ro / giả định:** Không có

### T14 — Đổi người làm trong 5 pipeline đợt 2
- **Trạng thái:** done
- **Agent:** implementer
- **Mục tiêu:** như T13 cho 5 file; Audit bảo mật do `reviewer` (lăng kính `security-auditor`), cổng phiên mới; Lập kế hoạch toàn bộ `analyst`.
- **Scenario:** TS-40, TS-46
- **Input:** T12.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/pipelines/infra.md` | `doc-writer` (runbook) → `implementer`; lăng kính |
| sửa | `skills/sj96-work-pipeline/pipelines/planning.md` | `planner` → `analyst` (cả 7 bước) |
| sửa | `skills/sj96-work-pipeline/pipelines/release.md` | `planner` → `analyst`, `doc-writer` → `implementer` |
| sửa | `skills/sj96-work-pipeline/pipelines/requirement-analysis.md` | 6.4 → `analyst`; `planner` → `analyst`; khuyến nghị lăng kính |
| sửa | `skills/sj96-work-pipeline/pipelines/security-audit.md` | `security-auditor` (người làm) → `reviewer` lăng kính `security-auditor`; `planner` → `analyst` |

- **Cách làm:**
  1. Sửa theo BR-1.
  2. Chạy test.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS
  - [x] `pipeline-check lint` PASS
- **Ngoài phạm vi:** Không có thay đổi quy trình ngoài người làm.
- **Rủi ro / giả định:** Không có

### T15 — Đổi người làm trong 5 pipeline đợt 3
- **Trạng thái:** done
- **Agent:** implementer
- **Mục tiêu:** Spike do `analyst` (mỗi phương án một phiên; câu hỏi kiến trúc `solution-architect.md`); Thiết kế test cổng lăng kính `qc-manager`; UI từ thiết kế trích token → `analyst`; Thiết kế UI/UX bước 3 → `analyst`, bước 6 → `implementer`, review lăng kính `ui-ux-engineer` (khác agent).
- **Scenario:** TS-30, TS-47, TS-48
- **Input:** T12.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/pipelines/spike.md` | `technical-consultant`/`solution-architect` → `analyst` |
| sửa | `skills/sj96-work-pipeline/pipelines/test-design.md` | `qc-manager` = lăng kính do `reviewer` ghi |
| sửa | `skills/sj96-work-pipeline/pipelines/test-run.md` | `planner` → `analyst` |
| sửa | `skills/sj96-work-pipeline/pipelines/ui-from-design.md` | trích → `analyst`; lăng kính |
| sửa | `skills/sj96-work-pipeline/pipelines/ux-design.md` | bước 3 `analyst`, bước 6 `implementer`, `planner` → `analyst`; bỏ "phiên khác phiên thiết kế" (khác agent) |

- **Cách làm:**
  1. Sửa theo BR-1.
  2. Chạy test (`process-spike`, `process-test-design-files`).
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS
  - [x] `pipeline-check lint` PASS
- **Ngoài phạm vi:** Không có
- **Rủi ro / giả định:** Không có

### T16 — Cập nhật các bước quy trình cho analyst và handoff
- **Agent:** implementer
- **Mục tiêu:** bước 3: `analyst` làm 6.4 + ảnh hưởng một lượt; mọi bước nói "chạy `next`, ghi handoff, tạo file bằng `cp` template + Edit"; `6-8` + template changelog: `handoff/` thuộc ngoại lệ changelog như file kế hoạch.
- **Scenario:** TS-96
- **Input:** T7; analysis BR-11, BR-15.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/steps/1-2-phan-tich.md` | cuối bước: handoff `1-2-phan-tich` |
| sửa | `skills/sj96-work-pipeline/steps/3-cau-truc-base.md` | thứ tự trong bộ agent → `analyst` một lượt; "agent `solution-architect`" → `analyst`; handoff |
| sửa | `skills/sj96-work-pipeline/steps/4-acceptance.md` | handoff `4-acceptance` |
| sửa | `skills/sj96-work-pipeline/steps/6-8-trien-khai-release.md` | dòng 9: tác giả + `handoff/` vào ngoại lệ; vòng triển khai dùng `next` |
| sửa | `skills/sj96-work-pipeline/templates/changelog.md` | ngoại lệ thêm `handoff/` |

- **Cách làm:**
  1. Sửa 5 file.
  2. Chạy conformance (`process-changelog-plan-files` giữ).
- **Done khi:**
  - [ ] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS
  - [ ] `pipeline-check lint` PASS
- **Ngoài phạm vi:** `AGENTS.md` (vùng `locked`) giữ nguyên — chuỗi "file kế hoạch" đã có.
- **Rủi ro / giả định:** Không có

### T17 — Cập nhật template phân tích, review, kế hoạch tổng
- **Trạng thái:** done
- **Agent:** implementer
- **Mục tiêu:** template dùng tên agent mới; ID lăng kính ghi rõ là lăng kính.
- **Scenario:** TS-29
- **Input:** T12.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/templates/feature-analysis.md` | comment mục 2 "→ lăng kính …"; 6.4 "Agent `analyst`"; `planner` → `analyst` |
| sửa | `skills/sj96-work-pipeline/templates/design-spec.md` | người viết `implementer` |
| sửa | `skills/sj96-work-pipeline/templates/review.md` | "Vai" → lăng kính (giữ ID); do `reviewer` viết |
| sửa | `skills/sj96-work-pipeline/templates/work-plan.md` | `planner` → `analyst` |
| sửa | `skills/sj96-work-pipeline/templates/report-test-run.md` | `planner` → `analyst` |

- **Cách làm:**
  1. Sửa 5 file.
  2. Chạy test.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS
  - [x] `pipeline-check lint` PASS
- **Ngoài phạm vi:** thứ tự bảng mức ảnh hưởng (T1 sửa script, template giữ).
- **Rủi ro / giả định:** Không có

### T18 — Cập nhật template báo cáo loại B
- **Trạng thái:** done
- **Agent:** implementer
- **Mục tiêu:** comment người viết của 5 template report theo BR-1.
- **Scenario:** TS-34, TS-40
- **Input:** T12.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/templates/report-code-review.md` | `reviewer` viết; lăng kính; cột phụ trách |
| sửa | `skills/sj96-work-pipeline/templates/report-security-audit.md` | `reviewer` (lăng kính `security-auditor`); `planner` → `analyst` |
| sửa | `skills/sj96-work-pipeline/templates/report-incident.md` | `analyst` điều tra, `implementer` postmortem |
| sửa | `skills/sj96-work-pipeline/templates/report-release.md` | `implementer` release notes |
| sửa | `skills/sj96-work-pipeline/templates/report-planning.md` | `analyst` toàn bộ |

- **Cách làm:**
  1. Sửa 5 file (giữ mục `##` bắt buộc của `pipelines-templates`).
  2. Chạy test.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (`pipelines-templates`)
  - [x] `pipeline-check lint` PASS
- **Ngoài phạm vi:** Không có
- **Rủi ro / giả định:** Không có

### T19 — Ghi người làm phần sản xuất trong 3 playbook
- **Agent:** implementer
- **Mục tiêu:** "Việc 1" (6.4/ADR, so phương án, quan sát) của 3 playbook ghi người làm `analyst`; "Việc 2" là lăng kính của `reviewer`.
- **Scenario:** TS-41, TS-44
- **Input:** T10.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-expert-review/roles/solution-architect.md` | Việc 1 → `analyst`; `planner` → `analyst` |
| sửa | `skills/sj96-expert-review/roles/technical-consultant.md` | Việc 1 → `analyst` |
| sửa | `skills/sj96-expert-review/roles/ui-ux-engineer.md` | Việc 1 → `analyst`; thiết kế → `implementer` |

- **Cách làm:**
  1. Sửa 3 file.
  2. Đọc lại theo TS-41.
- **Done khi:**
  - [ ] review theo bước TS-41
  - [ ] `pipeline-check lint` PASS
- **Ngoài phạm vi:** checklist "Đạt khi" giữ.
- **Rủi ro / giả định:** Không có

### T20 — Đổi tên vai làm việc trong 3 playbook còn lại
- **Agent:** implementer
- **Mục tiêu:** `tech-lead`, `qc-manager`, `security-auditor` là lăng kính; người làm Review/Audit là `reviewer`; `planner` → `analyst`.
- **Scenario:** TS-40, TS-41
- **Input:** T10.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-expert-review/roles/tech-lead.md` | Review (gộp `report.md`) do `reviewer`; tên vai làm việc |
| sửa | `skills/sj96-expert-review/roles/qc-manager.md` | tên vai làm việc |
| sửa | `skills/sj96-expert-review/roles/security-auditor.md` | Audit do `reviewer`; `planner` → `analyst` |

- **Cách làm:**
  1. Sửa 3 file.
  2. Đọc lại theo TS-40, TS-41.
- **Done khi:**
  - [ ] review theo bước TS-40, TS-41
  - [ ] `pipeline-check lint` PASS
- **Ngoài phạm vi:** Không có
- **Rủi ro / giả định:** Không có

### T21 — Cập nhật skill dọn dẹp và khởi tạo project
- **Agent:** implementer
- **Mục tiêu:** dọn dẹp: `analyst` quét, `implementer` xoá; khởi tạo project: điều phối viên làm, `analyst` viết `docs/init-gap-report.md` (câu 7 = A); template `AGENTS.md` liệt kê 6 agent.
- **Scenario:** TS-32, TS-115, TS-116
- **Input:** T3 (vùng `initgap`).
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-housekeeping/SKILL.md` | `housekeeper` → `analyst` (quét) / `implementer` (xoá) |
| sửa | `skills/sj96-project-init/SKILL.md` | ai chạy khởi tạo; `analyst` viết gap report |
| sửa | `skills/sj96-project-init/templates/AGENTS.md` | dòng 6: 6 agent + lăng kính |

- **Cách làm:**
  1. Sửa 3 file.
  2. Chạy conformance (`process-cleanup-gates`, `process-consistency`).
- **Done khi:**
  - [ ] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS
  - [ ] `pipeline-check lint` PASS
- **Ngoài phạm vi:** không sửa `AGENTS.md` của project người dùng (câu 4 = A).
- **Rủi ro / giả định:** Không có

### T22 — Đổi README và setup sang 6 agent
- **Trạng thái:** done
- **Agent:** implementer
- **Mục tiêu:** README bảng Agent + dòng Song song, `sj96-workflow-setup/SKILL.md` "6 agent"; `pipelines-agents` kiểm 6 agent, playbook lăng kính còn, README liệt kê lăng kính.
- **Scenario:** TS-36
- **Input:** T12 (`process-pipelines.sh`).
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `README.md` | bảng Agent (6 agent + lăng kính), dòng 79 |
| sửa | `skills/sj96-workflow-setup/SKILL.md` | description + bảng: `6 agent` |
| sửa | `skills/sj96-work-pipeline/tests/process-pipelines.sh` | `pipelines-agents`: `6 agent`, `roles/security-auditor.md` còn, README có lăng kính; bỏ kiểm `agents/security-auditor.md` |

- **Cách làm:**
  1. Đổi kỳ vọng `pipelines-agents` → FAIL.
  2. Sửa README + SKILL.md; chạy test.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (`pipelines-agents`)
  - [x] `pipeline-check lint` PASS
- **Ngoài phạm vi:** `CHANGELOG.md` (T26).
- **Rủi ro / giả định:** tài liệu nói 6 agent trong lúc 9 file cũ còn (tới T23) — chấp nhận trong cùng đợt phát hành.

### T23 — Xoá 9 agent cũ, khối quyền và bản sinh
- **Trạng thái:** done
- **Agent:** implementer
- **Mục tiêu:** sau khi mọi chỗ dùng đã chuyển (T8…T22) và check tên vai cũ PASS (T25), xoá 9 file nguồn, 9 khối `agent.*`, 36 file sinh; test chứng minh còn đúng 6 agent, tên cũ bị chặn, hook đúng tên, fixture setup không dựa vào `planner.md`.
- **Scenario:** TS-01, TS-02, TS-08, TS-21, TS-53
- **Input:** T8, T9, T10, T11, T12, T13, T14, T15, T16, T17, T18, T19, T20, T21, T22, T25 (case `process-no-old-agent-names` là bằng chứng thứ hai của luật xoá).
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scope.conf` | xoá 9 khối `agent.<tên>.*` |
| sửa | `skills/sj96-work-pipeline/tests/guard-scope.test.sh` | case `removed-agents-blocked` (9 tên → 2 `không có trong scope.conf`); vòng `prodrun` dùng 6 agent |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | `process-agent-set`, `agents-sync-orphan`, `process-agent-hook-name`; `check_setup` case 1, 4, 8 đổi fixture `planner.md` → `reviewer.md` |
| xoá | `skills/sj96-workflow-setup/agents/planner.md` | agent cũ |
| xoá | `skills/sj96-workflow-setup/agents/technical-consultant.md` | agent cũ |
| xoá | `skills/sj96-workflow-setup/agents/doc-writer.md` | agent cũ |
| xoá | `skills/sj96-workflow-setup/agents/housekeeper.md` | agent cũ |
| xoá | `skills/sj96-workflow-setup/agents/ui-ux-engineer.md` | agent cũ |
| xoá | `skills/sj96-workflow-setup/agents/solution-architect.md` | agent cũ |
| xoá | `skills/sj96-workflow-setup/agents/tech-lead.md` | agent cũ |
| xoá | `skills/sj96-workflow-setup/agents/qc-manager.md` | agent cũ |
| xoá | `skills/sj96-workflow-setup/agents/security-auditor.md` | agent cũ |
| xoá | `skills/sj96-workflow-setup/generated/cursor/planner.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/codex/planner.toml` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/opencode/planner.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/copilot/planner.agent.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/cursor/technical-consultant.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/codex/technical-consultant.toml` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/opencode/technical-consultant.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/copilot/technical-consultant.agent.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/cursor/doc-writer.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/codex/doc-writer.toml` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/opencode/doc-writer.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/copilot/doc-writer.agent.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/cursor/housekeeper.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/codex/housekeeper.toml` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/opencode/housekeeper.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/copilot/housekeeper.agent.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/cursor/ui-ux-engineer.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/codex/ui-ux-engineer.toml` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/opencode/ui-ux-engineer.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/copilot/ui-ux-engineer.agent.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/cursor/solution-architect.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/codex/solution-architect.toml` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/opencode/solution-architect.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/copilot/solution-architect.agent.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/cursor/tech-lead.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/codex/tech-lead.toml` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/opencode/tech-lead.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/copilot/tech-lead.agent.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/cursor/qc-manager.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/codex/qc-manager.toml` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/opencode/qc-manager.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/copilot/qc-manager.agent.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/cursor/security-auditor.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/codex/security-auditor.toml` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/opencode/security-auditor.md` | `agents-sync` xoá |
| xoá | `skills/sj96-workflow-setup/generated/copilot/security-auditor.agent.md` | `agents-sync` xoá |

- **Cách làm:**
  1. Bằng chứng xoá (luật xoá 2 bằng chứng — quy trình/review giữ, không do hook; 9 file nằm ở `skills/**` = vùng `code` mà `implementer` ghi được nên **không cần** `*-approved.txt`, analysis 4.3 #5, câu 21): case `process-no-old-agent-names` (T25) PASS → không còn chỗ giao việc cho 9 tên ngoài ngữ cảnh lăng kính; `agents-sync --check` sạch. Ghi output cả hai vào `changelog/T23.md`.
  2. Viết case mới → FAIL trên bản còn 15 agent.
  3. Xoá 9 file nguồn + 9 khối `scope.conf`; `agents-sync.sh` (xoá 36 file sinh).
  4. Đổi fixture `check_setup`; chạy 3 bộ test.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS; `sh skills/sj96-work-pipeline/tests/guard-scope.test.sh` PASS (case mới FAIL trên bản cũ)
  - [x] `agents-sync.sh --check` PASS; `pipeline-check lint` PASS
  - [x] C-06: changelog dòng xoá đứng sau mọi dòng sửa chỗ gọi
- **Ngoài phạm vi:** không xoá playbook `roles/<ID>.md`.
- **Rủi ro / giả định:** máy người dùng chưa chạy lại setup còn agent cũ (CHANGELOG T26 hướng dẫn). **Xoá agent đang có thể được gọi trong W3** (link working tree): Claude Code mất ngay 9 agent và khối quyền của chúng → chỉ chạy T23 khi không còn phiên agent cũ nào đang làm và không task/review nào còn lại của W3 cần agent cũ (mọi task trước đã `done`, review lại dùng `reviewer` + lăng kính); sau T23 mở phiên mới.

### T24 — Thêm test nâng cấp và rollback setup
- **Trạng thái:** done
- **Agent:** implementer
- **Mục tiêu:** chứng minh trên HOME giả (sh + ps): cài bộ 15 (fixture `2c38f07`) → cài bộ 6 gỡ 9 agent ở 4 công cụ copy, file user giữ; cài lại bộ 15 → 15 agent trở lại; case setup cũ giữ kết quả.
- **Scenario:** TS-03, TS-04, TS-05, TS-06, TS-07, TS-09
- **Input:** T23.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `setup-upgrade-15-to-6`, `-ps`, `setup-rollback-6-to-15`, `-ps`, `setup-upgrade-keeps-user-file`; fixture 15 agent dựng từ `git archive 2c38f07` hoặc file sinh tĩnh (ghi trong case) |

- **Cách làm:**
  1. Dựng fixture bản cũ trong thư mục tạm (`GUARD_HOME`), không chạm HOME thật (TEST-06).
  2. Viết 5 case; chạy hai bản setup.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS
  - [x] `pipeline-check lint` PASS; rule TEST-06 đã soát (GUARD_HOME, fixture `git archive 2c38f07 skills`)
- **Ngoài phạm vi:** không đổi `setup.*`.
- **Rủi ro / giả định:** `git archive` cần repo có commit `2c38f07` — không có thì dùng fixture tĩnh.

### T25 — Thêm check tên vai cũ chỉ còn ở lăng kính
- **Trạng thái:** done
- **Agent:** implementer
- **Mục tiêu:** case `process-no-old-agent-names`: 9 tên trong `skills/`, `README.md` chỉ ở danh sách cho phép (ngữ cảnh lăng kính, user (A) TS-28); 6 check quy trình cũ giữ nguyên (TS-33). Chạy **trước** T23 làm bằng chứng thứ hai của luật xoá (`reviews/tech-lead.md` #1).
- **Scenario:** TS-28, TS-33
- **Input:** T12…T22 (mọi chỗ nhắc tên đã đổi).
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `process-no-old-agent-names` với danh sách cho phép |

- **Cách làm:**
  1. Viết case; chạy trên `2c38f07` → FAIL; trên bản sau T12…T22 → PASS.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (hai chiều, ghi `changelog/T25.md`)
  - [x] `pipeline-check lint` PASS
- **Ngoài phạm vi:** xoá 9 agent (T23).
- **Rủi ro / giả định:** lúc chạy T25, 9 file `agents/<tên cũ>.md`, 36 bản sinh và 9 khối `agent.<tên cũ>.*` trong `scope.conf` vẫn còn (T23 xoá sau) → case loại trừ đúng các đường dẫn/khối đó (chúng do `process-agent-set` của T23 kiểm), ghi danh sách loại trừ trong case.

### T26 — Tăng VERSION và ghi CHANGELOG bản gộp agent
- **Agent:** điều phối viên (`CHANGELOG.md` vùng `release`; cột `Agent` = `điều phối viên` để `next` không giao `implementer` — R24, `reviews/tech-lead.md` #2)
- **Mục tiêu:** mục CHANGELOG mới (Changed/Removed/Added, lý do: user 2026-12-01, 2026-12-02; "Cần làm sau khi cập nhật": chạy lại setup, cập nhật dòng Agent trong `AGENTS.md` project); VERSION = mục mới.
- **Scenario:** TS-37, TS-50
- **Input:** T24 (sau T23, T25).
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-workflow-setup/VERSION` | patch tiếp theo (`0.0.5`) |
| sửa | `CHANGELOG.md` | mục `## [0.0.5] — <ngày>` |

- **Cách làm:**
  1. Điều phối viên sửa VERSION và ghi mục `CHANGELOG.md` từ `changelog.md` đã gộp.
  2. Chạy case `version`.
- **Done khi:**
  - [ ] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (`version`)
  - [ ] review TS-50 (mục "Cần làm sau khi cập nhật")
- **Ngoài phạm vi:** commit/push/tag (chỉ khi user yêu cầu).
- **Rủi ro / giả định:** Không có

### T27 — Sửa ví dụ agent trong conventions.md
- **Agent:** điều phối viên (vùng `locked`, câu 3 = A — user đồng ý 2026-12-02)
- **Mục tiêu:** ví dụ `agents/security-auditor.md` → `agents/reviewer.md`; nguồn DOC-03 → "README liệt kê agent"; `freeze --lint-only` nếu đã đóng băng.
- **Scenario:** TS-51
- **Input:** T23.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `docs/conventions.md` | dòng 67, dòng 141 |

- **Cách làm:**
  1. Sửa 2 dòng.
  2. `grep -n security-auditor docs/conventions.md` → chỉ còn ngữ cảnh lăng kính hoặc không còn.
- **Done khi:**
  - [ ] review TS-51
  - [ ] `pipeline-check lint` PASS
- **Ngoài phạm vi:** quy ước khác.
- **Rủi ro / giả định:** Không có

### T28 — Thêm cổng và kiểu kiểm cho pipeline nhóm A
- **Agent:** implementer
- **Mục tiêu:** (tách từ T28 cũ — `reviews/tech-lead.md` #5) bộ máy `next` có đủ cổng mà 13 pipeline nhóm A khác Feature cần — `chay-that` (dòng `chay-that | điều phối viên xong` trong `checkpoints.md` **và** `prod-runs.md` hợp lệ, câu 16), `duyet-xoa` (`docs/housekeeping/<yyyymmdd>-approved.txt` từ slug), `gop`, `dang` — và suy `Pipeline` từ tiền tố slug nhóm A (`bug-`, `refactor-`, `dep-`, `mig-`, `ops-`, `rm-`, `perf-`, `data-`, `ui-`, `ux-`, `doc-`, `auto-`, `housekeeping-`); không nêu tên pipeline nào giữa marker `next:begin`/`next:end` (TS-165). Chưa ghi dòng `flow.conf` thật (T32, T33).
- **Scenario:** TS-166; nền tảng cho T32, T33
- **Input:** T31 (cổng `field:`, `checkpoint:` đã có); analysis BR-9c, BR-16, R29, R32.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | cổng `chay-that`, `duyet-xoa`, `gop`, `dang`; bảng tiền tố slug → `Pipeline` (ngoài marker, dùng lại `pipe_lists`) |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | cùng logic, cùng output từng byte; giữ BOM |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | fixture cổng dùng `flow.conf` fixture riêng: `next-gate-chay-that` (đủ/thiếu `checkpoints.md`/`prod-runs.md`), `next-gate-duyet-xoa`, `next-gate-gop`, `next-gate-dang`; gom vào lần gọi nhiều hồ sơ của T5 |

- **Cách làm:**
  1. Fixture cổng + kỳ vọng → FAIL trên bản T31.
  2. Sửa sh, port ps1; so byte.
  3. Chạy conformance; ghi thời gian chạy cả bộ.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (case mới FAIL trên bản cũ — ghi `changelog/T28.md` kèm thời gian chạy cả bộ)
  - [x] `pipeline-check lint` PASS; rule ARCH-03, CODE-03 đã soát
- **Ngoài phạm vi:** dòng `flow.conf` của pipeline (T32, T33); cổng loại B (T29).
- **Rủi ro / giả định:** Không có

### T32 — Ghi dãy bước 7 pipeline nhóm A đợt 1 vào flow.conf
- **Agent:** implementer
- **Mục tiêu:** `next` in đúng bước cho Sửa lỗi (tái hiện theo `Kiểm bằng`), Refactor, Nâng cấp, Migration, Hạ tầng, Gỡ tính năng, Hiệu năng theo BR-9c — chỉ thêm dòng `flow.conf` (khai báo `pipeline.<…>` + dòng bước, cột `<sau>` cho `release`); người làm task khi thiếu cột `Agent` theo R24 (vùng), không theo pipeline.
- **Scenario:** TS-128, TS-129, TS-130, TS-131, TS-132, TS-133, TS-134
- **Input:** T28; analysis BR-9c, BR-16, R24, R29, R31.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/flow.conf` | dãy dòng của 7 pipeline theo BR-9c + `pipelines/<pipeline>.md` (người làm theo BR-1) |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | fixture dữ liệu `next-pipe-<pipeline>` 7 thư mục (bước đầu + bước đặc thù: tái hiện `unit test`/`Gauge`/thiếu field, `so-phuong-an` ∥, chạy thật); gom vào lần gọi nhiều hồ sơ |
| sửa | `skills/sj96-workflow-setup/agents/analyst.md` | mục "Output theo vai" (sinh) |
| sửa | `skills/sj96-workflow-setup/agents/implementer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/verifier.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | sinh |

- **Cách làm:**
  1. 7 fixture + kỳ vọng → FAIL (chưa có dòng).
  2. Thêm dòng `flow.conf` theo từng file pipeline.
  3. `agents-sync.sh`; chạy conformance.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (7 fixture FAIL trên bản T28 — ghi `changelog/T32.md`)
  - [x] `agents-sync.sh --check` PASS; `pipeline-check lint` PASS
- **Ngoài phạm vi:** sửa code `next` (dữ liệu thiếu cổng → trả về, không thêm nhánh); 6 pipeline đợt 2 (T33).
- **Rủi ro / giả định:** mục "Output theo vai" sinh lại trong thân agent đang chạy W3 (link working tree — xem T3).

### T33 — Ghi dãy bước 6 pipeline nhóm A đợt 2 vào flow.conf
- **Agent:** implementer
- **Mục tiêu:** như T32 cho Sửa dữ liệu, UI từ thiết kế (2 việc ∥: `verifier` ∥ một `reviewer` lăng kính `ui-ux-engineer` + `tech-lead` khi `Review code: Có` — câu 17), Thiết kế UI/UX, Tài liệu (`3-dan-y`, `checkpoint:dan-y`, `<sau>`: `dang`), Automation (`kham-pha` theo `Khám phá`, `nguon-spec` theo `Nguồn scenario` — câu 18), Dọn dẹp (quét ∥ 4 nhóm → `gop` → `1-2-phan-tich` → `duyet-xoa` — câu 19).
- **Scenario:** TS-135, TS-136, TS-137, TS-138, TS-139, TS-140
- **Input:** T32; analysis BR-9c, BR-16, R29, R31, R32.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/flow.conf` | dãy dòng của 6 pipeline theo BR-9c |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | fixture dữ liệu `next-pipe-<pipeline>` 6 thư mục; gom vào lần gọi nhiều hồ sơ |
| sửa | `skills/sj96-workflow-setup/agents/analyst.md` | mục "Output theo vai" (sinh) |
| sửa | `skills/sj96-workflow-setup/agents/implementer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/verifier.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | sinh |

- **Cách làm:**
  1. 6 fixture + kỳ vọng → FAIL.
  2. Thêm dòng `flow.conf`.
  3. `agents-sync.sh`; chạy conformance.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (6 fixture FAIL trên bản T32 — ghi `changelog/T33.md`)
  - [x] `agents-sync.sh --check` PASS; `pipeline-check lint` PASS
- **Ngoài phạm vi:** sửa code `next`; nhóm không acceptance và loại B (T29, T34, T35).
- **Rủi ro / giả định:** như T32.

### T29 — Thêm cổng loại B, khai báo pipeline và luật làm trực tiếp
- **Agent:** implementer
- **Mục tiêu:** (tách từ T29 cũ — `reviews/tech-lead.md` #5) bộ máy `next` có cổng `build`, `go-no-go`, `giam-nhe`, `don`, `changelog-project` và kiểu kiểm `verify-tests:<file>`, `section:<file>#<mục>`, `prodruns`, `verify:report`; `flow.conf` có khai báo `pipeline.<Pipeline> = <file pipeline>` cho cả 24 pipeline; pipeline có khai báo mà không có dòng bước → `NEXT điều phối viên · làm trực tiếp theo <file>` (luật chung BR-16, Thay đổi nhỏ); suy `Pipeline` từ tiền tố `inc-`, `rel-`, `req-`, `rv-`, `run-`, `sec-`, `plan-`, `test-`.
- **Scenario:** TS-143, TS-150
- **Input:** T33; analysis BR-9d, BR-9e, BR-16, R29.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/flow.conf` | 24 dòng khai báo `pipeline.<…> = <file>` (không phải dòng bước — mục "Output theo vai" không đổi) |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | cổng + kiểu kiểm trên; luật "không dòng bước → làm trực tiếp"; đọc khai báo |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | cùng logic, cùng output từng byte; giữ BOM |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | fixture `next-pipe-thay-doi-nho`; fixture cổng loại B (`flow.conf` fixture riêng); case `process-flow-conf-all-pipelines` (mỗi giá trị `pipe_lists` + Thay đổi nhỏ có khai báo) |

- **Cách làm:**
  1. Fixture + case → FAIL trên bản T33.
  2. Thêm khai báo; sửa sh, port ps1; so byte.
  3. Chạy conformance; ghi thời gian chạy cả bộ.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (case mới FAIL trên bản cũ — ghi `changelog/T29.md` kèm thời gian chạy cả bộ)
  - [x] `pipeline-check lint` PASS; rule ARCH-03, ARCH-04, CODE-03 đã soát
- **Ngoài phạm vi:** dòng bước của 9 pipeline còn lại (T34, T35).
- **Rủi ro / giả định:** Không có

### T34 — Ghi dãy bước Thiết kế test, Spike, Sự cố, Release, Phân tích
- **Agent:** implementer
- **Mục tiêu:** `next` in đúng bước theo BR-9d, BR-9e cho 5 pipeline, chỉ bằng dòng `flow.conf` — cổng cuối dãy ghi ở cột `<sau>` (Thiết kế test: `checkpoint:duyet`, `changelog-project`; Spike: `don`; Sự cố: `checkpoint:dong`); field `File đích`, `Thư mục spike`; checkpoint giữa chừng qua `checkpoints.md`.
- **Scenario:** TS-141, TS-142, TS-144, TS-145, TS-146
- **Input:** T29; analysis BR-9d, BR-9e, BR-16, R31, R32.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/flow.conf` | dãy dòng của 5 pipeline |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | fixture dữ liệu `next-pipe-<pipeline>` 5 thư mục; gom vào lần gọi nhiều hồ sơ |
| sửa | `skills/sj96-workflow-setup/agents/analyst.md` | mục "Output theo vai" (sinh) |
| sửa | `skills/sj96-workflow-setup/agents/implementer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/verifier.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | sinh |

- **Cách làm:**
  1. 5 fixture + kỳ vọng → FAIL.
  2. Thêm dòng `flow.conf`.
  3. `agents-sync.sh`; chạy conformance.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (5 fixture FAIL trên bản T29 — ghi `changelog/T34.md`)
  - [x] `agents-sync.sh --check` PASS; `pipeline-check lint` PASS
- **Ngoài phạm vi:** sửa code `next`; 4 pipeline còn lại (T35).
- **Rủi ro / giả định:** Spike nhiều phương án: một dòng kèm ghi chú (số phương án không có trong hồ sơ). Mục "Output theo vai" sinh lại trong thân agent đang chạy W3 (xem T3).

### T35 — Ghi dãy bước Review, Kiểm thử, Audit, Lập kế hoạch
- **Agent:** implementer
- **Mục tiêu:** `next` in đúng bước theo BR-9e cho Review (field `Lăng kính`; `reviewer-done` phiên mới; `<sau>`: `checkpoint:xac-nhan-comment`, `dang`), Kiểm thử, Audit bảo mật, Lập kế hoạch (TS-73) chỉ bằng dòng `flow.conf`; case tĩnh `process-flow-conf-gate-names` (trong mỗi pipeline tên checkpoint ≠ tên cổng điều phối viên, không trùng nhau; cùng tên ở pipeline khác hợp lệ; FAIL trên fixture `flow.conf` có `checkpoint:dang` + `dang` — TS-167); đo lại `next-time` với `flow.conf` đủ 24 pipeline.
- **Scenario:** TS-73, TS-147, TS-148, TS-149, TS-167
- **Input:** T34; analysis BR-9e, BR-16, R29, R31, R32.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/flow.conf` | dãy dòng của 4 pipeline |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | fixture dữ liệu `next-pipe-<pipeline>` 4 thư mục (TS-73 theo BR-9e); case `process-flow-conf-gate-names`; gom vào lần gọi nhiều hồ sơ |
| sửa | `skills/sj96-workflow-setup/agents/analyst.md` | mục "Output theo vai" (sinh) |
| sửa | `skills/sj96-workflow-setup/agents/implementer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/agents/verifier.md` | mục sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | sinh |
| sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | sinh |

- **Cách làm:**
  1. 4 fixture + case → FAIL.
  2. Thêm dòng `flow.conf`.
  3. `agents-sync.sh`; chạy conformance; đo `next-time`.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (case mới FAIL trên bản T34 — ghi `changelog/T35.md` kèm thời gian chạy cả bộ)
  - [x] `agents-sync.sh --check` PASS
  - [x] `sh skills/sj96-work-pipeline/scripts/pipeline-check.sh next docs/features/agent-consolidation` < 5 giây (ghi số)
  - [x] `pipeline-check lint` PASS
- **Ngoài phạm vi:** sửa code `next`.
- **Rủi ro / giả định:** Mục "Output theo vai" sinh lại trong thân agent đang chạy W3 (xem T3).

### T30 — Thêm checkpoints.md cho checkpoint giữa chừng
- **Agent:** implementer
- **Mục tiêu:** checkpoint giữa chừng có chỗ ghi máy đọc được (R32, câu 15): template `templates/checkpoints.md`; `verify` (mọi stage) kiểm định dạng khi file có mặt (cột `Checkpoint | Kết quả | Ngày | Ghi chú`, `Kết quả` ∈ {`user duyệt`, `user không duyệt`, `điều phối viên xong`}, ngày `yyyy-mm-dd`, tên là cổng `checkpoint:<tên>` hoặc cổng điều phối viên `chay-that`, `build`, `dang`, `changelog-project`, `don`, `release` của pipeline trong `flow.conf` — câu 16); `next` coi cổng qua khi **dòng cuối file** có tên đó là `user duyệt`/`điều phối viên xong` (câu 20: chỉ ghi thêm ở cuối), chưa qua → `NEXT điều phối viên · trình checkpoint <tên> → user duyệt → ghi checkpoints.md`.
- **Scenario:** TS-157, TS-158
- **Input:** T3 (vùng `checkpoints` chỉ điều phối viên ghi), T7 (bộ máy `next` + `verify` handoff); analysis R32, BR-16.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| tạo | `skills/sj96-work-pipeline/templates/checkpoints.md` | tiêu đề, ghi chú "chỉ điều phối viên ghi, ngay sau khi user duyệt"; bảng `\| Checkpoint \| Kết quả \| Ngày \| Ghi chú \|` + một dòng ví dụ comment |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | hàm `check_checkpoints` trong `verify`; cổng `checkpoint:<tên>` của `next` đọc `checkpoints.md` |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | cùng logic, cùng thông báo từng byte; giữ BOM |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `checkpoints-file` (không file → không lỗi; dòng đúng; cột thiếu, `Kết quả` lạ, ngày sai, tên không có trong `flow.conf` → lỗi), fixture `next-checkpoint` (không dòng / `user duyệt` / `user duyệt` rồi `user không duyệt` ở dòng cuối → chưa qua / ngược lại → qua; cổng `build` có dòng `điều phối viên xong` → qua); so sh ↔ ps1 |

- **Cách làm:**
  1. Case + fixture → FAIL trên bản T7.
  2. Tạo template; sửa sh, port ps1; so byte.
  3. Chạy conformance.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (case mới FAIL trên bản cũ — ghi `changelog/T30.md`)
  - [x] `pipeline-check lint` PASS; rule ARCH-03, CODE-03 đã soát
- **Ngoài phạm vi:** checkpoint 1 (giữ luật câu 12), checkpoint 2 (`freeze.ini`), chạy thật (`prod-runs.md`); hướng dẫn điều phối viên ghi file (T12).
- **Rủi ro / giả định:** tên checkpoint phụ thuộc cổng có trong `flow.conf` — tới T28/T29 mới đủ; case dùng `flow.conf` fixture riêng.

### T31 — Thêm field lựa chọn ở mục 2 và luật chọn unit test hay Gauge
- **Agent:** implementer
- **Mục tiêu:** (R31, câu 14, 18) `analysis.md` mục 2 có 6 field tuỳ chọn `Kiểm bằng`, `Thư mục spike`, `File đích`, `Lăng kính`, `Khám phá`, `Nguồn scenario` (∈ {`acceptance`, `test-scenarios`}); `verify` kiểm giá trị khi có (`Kiểm bằng` ∈ {`unit test`, `Gauge`}; `Lăng kính` ⊂ 6 ID; `Khám phá` ∈ {`cùng phân tích`, `cùng bước 3`}; `Thư mục spike` dạng `docs/spikes/<yyyymmdd>-<slug>/`), không bắt buộc khi thiếu; `next` có cổng `field:<tên>` → `NEXT analyst · phân tích chọn và ghi field <tên> ở analysis.md mục 2`; `steps/1-2-phan-tich.md` ghi luật: tầng code → unit test, UI/UX + chức năng người dùng thấy → Gauge (áp cho tái hiện Sửa lỗi và cột `Agent` của task test).
- **Scenario:** TS-159, TS-160, TS-161
- **Input:** T30; analysis R31, BR-16.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | `check_scope_fields` kiểm giá trị 6 field; cổng `field:<tên>` trong `next` |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | cùng logic, cùng thông báo; giữ BOM |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `scope-choice-fields` (giá trị hợp lệ/lạ/thiếu), fixture `next-field-missing` (thiếu `Kiểm bằng` → `NEXT analyst`); so sh ↔ ps1 |
| sửa | `skills/sj96-work-pipeline/templates/feature-analysis.md` | comment mục 2: 6 field, pipeline dùng, giá trị hợp lệ |
| sửa | `skills/sj96-work-pipeline/steps/1-2-phan-tich.md` | mục "Lựa chọn cách kiểm và dữ liệu cho `next`": luật unit test/Gauge, khi nào điền field nào |

- **Cách làm:**
  1. Case + fixture → FAIL trên bản T30.
  2. Sửa sh, port ps1; so byte.
  3. Sửa template + bước 1–2 (đọc lại theo TS-161); chạy conformance.
- **Done khi:**
  - [x] `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (case mới FAIL trên bản cũ — ghi `changelog/T31.md`)
  - [ ] review theo bước TS-161
  - [x] `pipeline-check lint` PASS; rule ARCH-03, CODE-03 đã soát
- **Ngoài phạm vi:** dùng field trong dãy bước của từng pipeline (T32–T35).
- **Rủi ro / giả định:** `feature-analysis.md` và `steps/1-2-phan-tich.md` cũng do T17, T16 sửa — T31 phụ thuộc T16 (`reviews/tech-lead.md` #4), T17 đứng sau T31 qua chuỗi T12; mỗi task chỉ sửa đúng phần của mình.

## Phát sinh

## Lịch sử lỗi & rà soát

## Kết quả acceptance
**Lượt chạy:** 2026-12-07 · **Tổng:** 181

| ID | Kết quả | Bằng chứng |
|---|---|---|
| C-01 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| C-02 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| C-03 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| C-04 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| C-05 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| C-06 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| C-07 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| C-08 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| C-09 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| C-10 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| C-11 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| C-12 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| C-13 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-01 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-02 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-03 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-04 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-05 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-06 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-07 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-08 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-09 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-10 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-11 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-12 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-13 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-14 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-15 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-16 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-17 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-18 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-19 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-20 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-21 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-22 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-23 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-24 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-25 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-26 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-27 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-28 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-29 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-30 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-31 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-32 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-33 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-34 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-35 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-36 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-37 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-38 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-39 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-40 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-41 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-42 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-43 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-44 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-45 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-46 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-47 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-48 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-49 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-50 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-51 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-52 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-53 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-54 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-55 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-56 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-57 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-58 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-59 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-60 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-61 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-62 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-63 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-64 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-65 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-66 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-67 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-68 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-69 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-70 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-71 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-72 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-73 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-74 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-75 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-76 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-77 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-78 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-79 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-80 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-81 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-82 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-83 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-84 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-85 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-86 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-87 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-88 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-89 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-90 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-91 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-92 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-93 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-94 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-95 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-96 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-97 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-98 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-99 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-100 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-101 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-102 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-103 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-104 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-105 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-106 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-107 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-108 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-109 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-110 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-111 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-112 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-113 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-114 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-115 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-116 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-117 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-118 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-119 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-120 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-121 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-122 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-123 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-124 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-125 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-126 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-127 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-128 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-129 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-130 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-131 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-132 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-133 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-134 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-135 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-136 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-137 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-138 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-139 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-140 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-141 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-142 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-143 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-144 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-145 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-146 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-147 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-148 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-149 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-150 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-151 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-152 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-153 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-154 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-155 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-156 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-157 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-158 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-159 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-160 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-161 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-162 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-163 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-164 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-165 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-166 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-167 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
| TS-168 | PASS | conformance.sh PASS 2026-12-07; verify --stage plan PASS; verify --stage done (lượt cuối) |
