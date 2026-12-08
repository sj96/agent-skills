# Changelog — agent-consolidation

> `pipeline-check verify --stage done` đối chiếu bảng với Output của từng task và file trên đĩa.

| Ngày | Task | Thao tác | Đường dẫn | Thay đổi | Vì sao | Commit |
|---|---|---|---|---|---|---|
| 2026-12-02 | T1 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | section `plan1`: thêm `sys_impact_fixture` + 3 bước `system-impact-table-order-{template,aspect-first,missing}` (bảng thang mức trước / bảng khía cạnh trước / thiếu `Hiệu năng`), chạy sh và ps1 | R28, TS-121, TS-122, TS-123, TS-124, TEST-02 | |
| 2026-12-02 | T1 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | thêm hàm `table_with(f, s, e, name)` (bảng đầu tiên có cột `name`); `check_system_impact` dùng `table_with(..., "Khía cạnh")` thay `table()`; `table()` giữ nguyên | R28, TS-121, TS-123, TS-124 | |
| 2026-12-02 | T1 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | thêm `Get-TableWith`; `Test-SystemImpact` dùng `Get-TableWith ... 'Khía cạnh'`; cùng thông báo; giữ UTF-8 BOM | R28, TS-122, TS-123, TS-124, CODE-01, CODE-03 | |
| 2026-12-02 | T1 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | bước `system-impact-table-order-missing`: `expect "RESULT: FAIL (1 lỗi)"` thay `"RESULT: FAIL"` — bắt dòng in trùng / khía cạnh thừa | TS-124 (đúng 1 dòng); verifier S3 | |
| 2026-12-02 | T2 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | `pipes_report_bad`: kỳ vọng `… — agent analyst cập nhật` + `expect_not "agent planner"`; thêm bước `gates-legacy-reviews-done` (section `main`, sau `done`): hồ sơ có file review vai cũ + `reviewer-done` bản 0.0.4 qua `verify --stage done` — đủ → PASS, CHƯA ĐẠT / thiếu → báo như cũ (`gates` không chạy `--stage done`) | R6, U4, TS-25, TS-27 | |
| 2026-12-02 | T2 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | `check_workplan`: comment + 2 thông báo `agent planner` → `agent analyst`; `need_reviews`/`rv()` không đổi | R6, TS-26, TS-27 | |
| 2026-12-02 | T2 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | `Test-WorkPlan`: comment + 2 thông báo `agent planner` → `agent analyst`; `Set-NeedReviews` không đổi; giữ UTF-8 BOM | R6, TS-26, TS-27 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-work-pipeline/tests/guard-scope.test.sh` | agent giả `narrow` (bản sao `scope.conf` + khối đọc hẹp, qua `GUARD_SCOPE` chỉ khi agent = `narrow`) thay `test-designer`/`implementer` ở các case "đọc theo vùng" (Read/Grep/cat/glob/đường dẫn tiếng Việt/`grep -rn`/`rg`); đổi agent 9 tên cũ theo bảng gộp; đảo `implementer` ghi `report.md`/`docs/design/` → 0; `cp -t` → `test-designer`; case `@approved` → `implementer` trên vùng `spec` (giữ ý định "chỉ danh sách mới nhất"); case mới `analyst-write-merged-zones`, `analyst-no-reviews`, `reviewer-no-authored-zones`, `reviewer-write-reviews-report`, `implementer-write-docs`, `test-designer-no-report-design`, `implementer-no-analysis-plan`, `implementer-approved-protected`, `handoff-zone`, `cp-create-output`, `initgap-zone`, `checkpoints-zone`, `read-all-but-secret` (132 → 193 case; case `@approved` theo TS-18/TS-19 v2 sau restart 2026-12-02) | R7, R14, R18, R21, R27, R32, BR-15, TS-10…TS-20, TS-22, TS-93, TS-94, TS-110, TS-111, TS-116…TS-120, TS-156 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-work-pipeline/scope.conf` | `zone.handoff`, `zone.initgap`, `zone.checkpoints` (+ `desc.*`) trước `zone.docs`; `analyst` ghi thêm `architecture, workplan, spike, housekeeping, handoff, initgap` + external theo 6.2; `test-designer`, `implementer`, `automation-engineer` `read = *`; `implementer` ghi thêm `docs, architecture, report, design, @approved, handoff` + external 6.2; `reviewer` ghi `reviews, report, handoff` + external 6.2 (quét cục bộ); `test-designer`, `automation-engineer`, `verifier` + `handoff`; không agent nào ghi `checkpoints`; 9 khối cũ giữ (T23 xoá); ghi một lần (Write trọn file) | R7, R14, R18, R21, R27, R32, BR-15, TS-10…TS-20, TS-93…TS-95, TS-110, TS-111, TS-116…TS-119, TS-156 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-work-pipeline/tests/process-pipelines.sh` | `pipelines-scope`: vùng `handoff`, `initgap`, `checkpoints` trước `zone.docs` + đường dẫn + `desc`; không agent nào ghi `prodrun`/`checkpoints`; `report` = `analyst implementer verifier reviewer`; `design` = `implementer`; 6 agent ghi `handoff` + đọc `*`; `analyst` ghi `initgap`; `reviewer` ghi `reviews` + external có quét cục bộ (bỏ kiểm khối `security-auditor`) | R7, R18, R21, R32, TS-35, TS-95 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/agents/analyst.md` | mục "Phạm vi" sinh lại bằng `agents-sync` | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/agents/implementer.md` | mục "Phạm vi" sinh lại | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | mục "Phạm vi" sinh lại | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | mục "Phạm vi" sinh lại | R27, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | mục "Phạm vi" sinh lại | R27, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/agents/verifier.md` | mục "Phạm vi" sinh lại | R18, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | sinh bởi `agents-sync` | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | sinh | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | sinh | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | sinh | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | sinh | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | sinh | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | sinh | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | sinh | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh | R7, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | sinh | R27, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | sinh | R27, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | sinh | R27, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | sinh | R27, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | sinh | R27, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | sinh | R27, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | sinh | R27, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | sinh | R27, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | sinh | R18, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | sinh | R18, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | sinh | R18, ARCH-04 | |
| 2026-12-02 | T3 | sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | sinh | R18, ARCH-04 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | `check_process` #16 `process-flow-conf` (`flowchk`: 11 cột, người làm ∈ 6 agent, pipeline đã khai báo, cổng chờ/sau + kiểu kiểm thuộc tập BR-16, template tồn tại, handoff = `handoff/<ID>.md`; chiều FAIL trên bản sao: `planner`, `cho-tay` ở chờ, ở sau, template không có; mục "Output theo vai" của 6 agent khớp `flow.conf` hai chiều — ma trận `orchestration.md` để T12) và #17 `process-handoff-template` (dòng/mục bắt buộc, ≤ 30 dòng, chiều FAIL: thiếu mục, 31 dòng); step `agents_flow` (fixture `flow.conf` 2 dòng `analyst` gồm Sửa lỗi + 1 dòng `test-designer`, agent không có dòng không có mục, 4 bản sinh, checksum sh = ps, `--check` bắt (a)(b)(c), ERROR sai cột / người làm không có agent) | R16, R18, R23, R26, BR-11, BR-16, TS-86, TS-99, TS-100, TS-101, TS-102, TS-103 | |
| 2026-12-02 | T4 | tạo | `skills/sj96-work-pipeline/flow.conf` | header (khai báo `pipeline.<…>`, 11 cột gồm `<sau>`, tập cổng, tập kiểu kiểm); `pipeline.Feature = SKILL.md`; dãy Feature theo BR-9: `1-2-phan-tich` ∥ `so-phuong-an` (khi `Công nghệ mới=Có`), `3-cau-truc-base` (chờ `cau-hoi, checkpoint-1`), `4-acceptance`, `5-break-task`, `review-plan`, `T<n>` (`implementer` / `automation-engineer` theo `Agent=`, chờ `freeze`), `verify-T<n>` ∥ `review-T<n>` (khi `Review code=Có`), `final` (chờ `merge-changelog`), `review-done` (sau `release`) | R16, R29, BR-9, BR-16, TS-102, TS-103 | |
| 2026-12-02 | T4 | tạo | `skills/sj96-work-pipeline/templates/handoff.md` | `Agent:`, `Bước:`, ghi chú `Tạo bù: <agent> <yyyy-mm-dd>` và `Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)`; `## Quyết định`, `## File đã ghi`, `## Agent sau cần biết` (trỏ `file:mục`), `## Câu hỏi mở`; 19 dòng | R18, R19b, BR-11, BR-15, TS-86 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-work-pipeline/scripts/agents-sync.sh` | đọc `flow.conf` (awk `FLOWBLK`): kiểm 11 cột + người làm có file nguồn (ERROR, chưa ghi gì); gom dòng theo người làm thành mục "Output theo vai" giữa `<!-- flow:begin -->`/`<!-- flow:end -->` trước mục Phạm vi; bỏ mục cũ khi sinh lại; `--check` bắt lệch | R26, BR-16, TS-99, TS-100 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-work-pipeline/scripts/agents-sync.ps1` | cùng logic, cùng output từng byte (`Get-FlowBlock`, lỗi theo thứ tự dòng); giữ UTF-8 BOM | R26, ARCH-03, CODE-01, TS-101 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/agents/analyst.md` | mục "Output theo vai" (sinh bởi `agents-sync`, 4 dòng Feature) | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/agents/implementer.md` | mục sinh (`T<n>`) | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | mục sinh (`review-plan`, `review-T<n>`, `review-done`) | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | mục sinh (`4-acceptance`) | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | mục sinh (`T<n>`) | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/agents/verifier.md` | mục sinh (`verify-T<n>`, `final`) | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | sinh bởi `agents-sync` | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T4 | sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | sinh | R26, ARCH-02 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | lệnh `next <feature> [<feature>...]` (vùng `# next:begin`…`# next:end`: đọc flow.conf, cổng chờ/sau, kiểu kiểm, nhiều hồ sơ, dòng `NEXT`/`RESULT next:`); tách `verify_run` (dùng chung verify + next), `slug_pipe`; usage + dispatcher | R15, R16, R29, BR-9, BR-10, BR-16, TS-54…TS-64, TS-74, TS-75, TS-77…TS-79, TS-85, TS-153, TS-154, TS-165, TS-168 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | như bản sh (BOM giữ): `Invoke-Next` + hàm `*-Nx*` trong vùng marker; tách `Invoke-VerifyChecks`, `Reset-VerifyState`, `Get-SlugPipe`; sửa lỗi PS 5.1 ném "Illegal characters in path" khi `Test-Path` gặp handoff mẫu `handoff/verify-T<n>.md` (bắt bởi fixture `next-13`, sh ↔ ps lệch trước khi sửa) | R15, R16, R29, BR-10, TS-70, TS-77, TS-168 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-work-pipeline/flow.conf` | header: kiểu kiểm `verify:done-pre-review`, `tasks[:<lăng kính>]`, nghĩa từng phần `verify:<phần>`, kế hoạch đã freeze coi như xong; `review-T<n>` xong khi `tasks:tech-lead`; `final` xong khi `verify:done-pre-review`; `verify-T<n>` chờ `freeze` | BR-9, BR-16, R29; Phát sinh: quyết định điều phối viên 2026-12-02 (final theo verify done trừ reviewer-done; lăng kính review code nằm trong dữ liệu); Phát sinh: cổng freeze ở verify-T<n> vì 2 dòng T<n> bị `khi Agent=…` loại khi tasks.md không có cột Agent | |
| 2026-12-02 | T5 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | section `next` (19 fixture một lần gọi/bản: `next_all`, `next_single`, `next_readonly`, `next_time`); `flowchk` nhận `done-pre-review` + kiểm lăng kính `tasks:` (bản sao hỏng `lens`); `process-next-documented`, `process-next-no-pipeline-branch` (chỉ bắt chuỗi hằng tên Pipeline) | TS-54…TS-64, TS-70, TS-74, TS-75, TS-77…TS-79, TS-85, TS-153, TS-154, TS-165, TS-168 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-work-pipeline/reference/pipeline-check.md` | dòng bảng lệnh `next`: cổng, kiểu kiểm, dạng output, trường hợp FAIL | R15, TS-85 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-work-pipeline/SKILL.md` | danh sách lệnh thêm `next` | R15, TS-85 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | sinh bằng `agents-sync`: khối flow (`review-T<n>` xong khi `tasks:tech-lead`) | BR-16; Phát sinh: flow.conf đổi → agents-sync (file Output của T10, chỉ khối marker flow) | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/agents/verifier.md` | sinh bằng `agents-sync`: khối flow (`final` xong khi `verify:done-pre-review`) | BR-16; Phát sinh: flow.conf đổi → agents-sync | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh bằng `agents-sync` | BR-16; Phát sinh: flow.conf đổi → agents-sync | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | sinh bằng `agents-sync` | BR-16; Phát sinh: flow.conf đổi → agents-sync | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh bằng `agents-sync` | BR-16; Phát sinh: flow.conf đổi → agents-sync | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | sinh bằng `agents-sync` | BR-16; Phát sinh: flow.conf đổi → agents-sync | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh bằng `agents-sync` | BR-16; Phát sinh: flow.conf đổi → agents-sync | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | sinh bằng `agents-sync` | BR-16; Phát sinh: flow.conf đổi → agents-sync | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh bằng `agents-sync` | BR-16; Phát sinh: flow.conf đổi → agents-sync | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | sinh bằng `agents-sync` | BR-16; Phát sinh: flow.conf đổi → agents-sync | |
| 2026-12-02 | T5 | tạo | `docs/features/agent-consolidation/handoff/T5.md` | handoff của task | Phát sinh: C-13 handoff sau T7 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | mức ≥ Cao: dòng ∥ mỗi lăng kính chỉ output `reviews/<lăng kính>.md` (bỏ `handoff/review-plan.md`; handoff do dòng cổng kế hoạch ghi) | R17, TS-61; Phát sinh: verify-T5 #2, quyết định điều phối viên (docs/work-plan.md) | |
| 2026-12-02 | T5 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | như bản sh (BOM giữ) | R17, TS-61; Phát sinh: verify-T5 #2 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-work-pipeline/flow.conf` | dòng `review-T<n>`: output `reviews/tech-lead.md`, template `templates/review.md` (không để `-`) | R16; Phát sinh: verify-T5 #3 (S4) | |
| 2026-12-02 | T5 | sửa | `skills/sj96-work-pipeline/reference/pipeline-check.md` | dòng ∥ mức ≥ Cao không ghi handoff | R17; Phát sinh: verify-T5 #2 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | `nbranch` so nguyên từ (`grep -w`, bỏ `\ `) + bản sao `case … Refactor)`/`Sửa\ lỗi)` (sh), `switch … Refactor` (ps1); kỳ vọng `next-07b` không handoff; fixture `next-16` (Review code: Có, T1 todo → verify-T ∥ review-T output `reviews/tech-lead.md`) | R16, R17, R29, TS-61, TS-165; Phát sinh: verify-T5 #1–#3 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | sinh bằng `agents-sync`: khối flow `review-T<n>` → `reviews/tech-lead.md` | R16; Phát sinh: verify-T5 #3 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh bằng `agents-sync` | R16; Phát sinh: verify-T5 #3 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh bằng `agents-sync` | R16; Phát sinh: verify-T5 #3 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh bằng `agents-sync` | R16; Phát sinh: verify-T5 #3 | |
| 2026-12-02 | T5 | sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh bằng `agents-sync` | R16; Phát sinh: verify-T5 #3 | |
| 2026-12-03 | T6 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | `next`: vòng task theo từng task (`NXTASK` + `nx_tasks`, `nx_istask` trong vùng marker): dòng `T<n>` = task `todo` giao ngay theo `waves`, mỗi task một dòng đúng agent của cột `Agent`; task không khớp dòng nào (`điều phối viên`) → `NEXT điều phối viên · task T<n>`; thiếu cột `Agent` → suy theo vùng Output (`zone.*` của scope.conf + pipeline.conf, `@frozen`) + WARN; dòng `<x>-T<n>` = task `doing` có `handoff/T<n>.md` (verifier `kiểm task T<n>`, reviewer `lăng kính tech-lead · review code T<n>` khi `Review code: Có`; thiếu cột → WARN); đầu vào `handoff/T<n>.md`, output thế `<n>`; không có việc giao → WARN chờ; `nx_fin` chỉ đếm/tiền tố dòng NEXT. `WAVES` in thêm dòng `NXT` khi `NXW` (next dùng lại, `waves` không đổi). `check_tasks`: lỗi giá trị cột `Agent` ∉ {implementer, automation-engineer, điều phối viên}, `Review code` ∉ {Có, Không} khi có cột | R17, R24, R30, BR-9 dòng 10–12, TS-65…TS-69, TS-82, TS-83, TS-151, TS-152, TS-162; S3 verify-T5 (đầu vào `review-T<n>` sai + `<n>` chưa thế) | |
| 2026-12-03 | T6 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | như bản sh (giữ BOM): `Invoke-NxTasks`, `Test-NxTaskRow`, `Get-NxZones`, `ConvertTo-NxGlobRx`, `Get-NxInferAgent`, `Complete-Nx` chỉ đếm NEXT; tách `Get-WavesData` khỏi `Invoke-Waves` (output `waves` giữ nguyên — so với bản trước T6: `waves`, `waves_strict` giống từng byte); `Test-Tasks` kiểm cột `Agent`/`Review code` | R24, R30, TS-84, C-11 | |
| 2026-12-03 | T6 | sửa | `skills/sj96-work-pipeline/flow.conf` | `verify-T<n>`, `review-T<n>` chuyển sang nhóm 6 (cùng vòng task với `T<n>` — kiểm task cũ ∥ task mới); `final` → 7, `review-done` → 8; header: nghĩa `T<n>`/`<x>-T<n>` và `<khi>` theo từng task | R17, TS-68; Phát sinh: file ngoài bảng Output của T6 — nhóm là dữ liệu của `next`; `agents-sync --check` PASS (0 file đổi) | |
| 2026-12-03 | T6 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | section `next`: helper `nx_tmd`; fixture `next-10a/b/c/d`, `next-11`, `next-11r`, `next-11rn`, `next-11b`, `next-11w`, `next-12` (tên theo acceptance; bỏ `next-16` — thay bằng `next-11r`/`next-11rn` với kỳ vọng đúng BR-9 dòng 11); bước `tasks_agent_column`, `tasks_review_code_column`; process `tasks-template-columns` | TS-65…TS-69, TS-82, TS-83, TS-151, TS-152, TS-162, TS-163; S3 verify-T5 | |
| 2026-12-03 | T6 | sửa | `skills/sj96-work-pipeline/templates/task-breakdown.md` | bảng Tổng quan thêm cột `Agent`, `Review code` + chú thích giá trị và tiêu chí `Review code: Có` | R24, R30, TS-163 | |
| 2026-12-03 | T6 | sửa | `skills/sj96-work-pipeline/steps/5-break-task.md` | trường `Agent`, `Review code` (analyst điền) | R24, R30, TS-163 | |
| 2026-12-03 | T6 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | `NXTASK`: task `done` khớp `<khi>` của dòng xong khi `tasks:<lăng kính>` theo giá trị có thật (`khiq` — không suy, không WARN) mà `reviews/<lăng kính>.md` chưa có tiêu đề đúng tên mục lấy từ ô output của flow.conf (`secof` + `lensdone`; T10 ≠ T1; không hằng số trong vùng next — TS-165) → vẫn in dòng `NEXT reviewer` của `review-T<n>` và vòng task chưa xong; `cmd_next`: `== <hồ sơ>`, `FAIL <lý do>`, `RESULT next: FAIL <lý do>` in bằng `printf '%s\n'`; `reviews_unknown`: so từng tên lăng kính bằng vòng lặp (tên có dấu cách là file lạ như ps1) | R30, CODE-06, ARCH-03; Phát sinh: review code T5 #1 (S3), T6 #1 (S2, điều phối viên chọn A), T7 #1 (S4) | |
| 2026-12-03 | T6 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | như bản sh (giữ BOM): `Get-NxSec`, `Test-NxLensDone`, `$khiq`, nhánh task `done` trong `Invoke-NxTasks` | R30, C-11; Phát sinh: review code T6 #1 | |
| 2026-12-03 | T6 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | section `next`: bước `next_review_done` (fixture `next-12r` có mục `Review code T10` mồi, `next-12rd`, `next-12rw`), `next_printf` (bản sh chạy bằng `dash` khi có, đường dẫn `khong\features\a`, `khong\new`), `reviews-unknown-space` (`reviews/qc-manager tech-lead.md`) | TEST-02; Phát sinh: review code T5 #1, T6 #1, T7 #1 | |
| 2026-12-03 | T7 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | `check_handoff` (awk `HANDOFF`) gọi trong `verify_run` (plan, done), `check_report`, `cmd_freeze`: mỗi `handoff/*.md` có mặt ≤ 30 dòng, có `Agent:`/`Bước:`, đủ 4 mục, `Agent:` = chủ bước theo `flow.conf` (task `T<n>`: cột `Agent` của tasks.md, thiếu cột → một trong các dòng `T<n>`), `Tạo bù: <1 trong 6 agent> <yyyy-mm-dd>`, `Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)`, bỏ dòng trong comment HTML, tên không khớp bước → lỗi; không có `handoff/` → không kiểm. `reviews_unknown`: file lạ trong `reviews/` → WARN ở `verify` và `next` (in trước, không đổi dòng NEXT). `next`: handoff thiếu của bước đã xong (trừ vòng task) → `· tạo bù: handoff/<bước>.md, …` gắn vào dòng NEXT đầu tiên của một trong 6 agent (`nx_fin`); `nx_owner` xét cả cột handoff | R19, R19b, R22, R23, BR-11, BR-12, BR-13, BR-15, 6.4 (v); TS-76, TS-80, TS-81, TS-87…TS-92, TS-125…TS-127, TS-155 | |
| 2026-12-03 | T7 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | `check_gates` (plan): đã freeze và hash acceptance khớp `freeze.ini` → `verify` không so mtime reviewer-plan; lệnh `freeze` (`GATES_STRICT=1`) chỉ bỏ `acceptance.md` (vẫn so analysis/tasks/lăng kính) | Phát sinh: P1 (S3, lỗi có sẵn từ 2c38f07 — `cmd_freeze` ghi lại acceptance.md nên mọi hồ sơ đã freeze FAIL "cũ hơn acceptance.md"), điều phối viên quyết 2026-12-03 (docs/work-plan.md) | |
| 2026-12-03 | T7 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | như bản sh, giữ BOM: `Test-Handoff`, `Get-ReviewsUnknown`, `Get-DirNames` (thứ tự glob của sh), `$AgentsSix`, `$Lenses`; `Invoke-VerifyChecks`, `Test-Report`, `Invoke-Freeze` gọi kiểm handoff; `Complete-Nx` gắn tạo bù + WARN; `Get-NxOne` gom `NxTb`; `Get-NxOwner` xét cột handoff; `Test-NxTaskId`; `Test-Gates` P1 (`$script:GatesStrict`) | R19, R19b, R22, BR-12, BR-13, BR-15; Phát sinh: P1 | |
| 2026-12-03 | T7 | sửa | `skills/sj96-work-pipeline/flow.conf` | dòng `review-T<n>`: output `reviews/tech-lead.md mục Review code T<n>`; header cột output: `<file> mục <tên>` = ghi thêm/sửa đúng mục, không ghi đè cả file | Phát sinh: P2 (S3 của verify-T6 — review code ghi đè review kế hoạch), điều phối viên quyết 2026-12-03 | |
| 2026-12-03 | T7 | sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | mục "Output theo vai" sinh lại bằng `agents-sync` (dòng `review-T<n>`) | Phát sinh: P2 | |
| 2026-12-03 | T7 | sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh (`agents-sync`) | Phát sinh: P2 | |
| 2026-12-03 | T7 | sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh (`agents-sync`) | Phát sinh: P2 | |
| 2026-12-03 | T7 | sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh (`agents-sync`) | Phát sinh: P2 | |
| 2026-12-03 | T7 | sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh (`agents-sync`) | Phát sinh: P2 | |
| 2026-12-03 | T7 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | `nx_ho` ghi handoff hợp lệ (chủ bước, 4 mục) qua `hf_file`; fixture `hf_build`: `next-old`, `next-rx`, `next-hc`, `next-rerun-a`, `next-rerun-b` (ngoài NXFIXTURES — `next_all` giữ kỳ vọng); bước `next_handoff` (TS-76, TS-125), `reviews-unknown-file` (TS-80), `handoff-checks` (TS-87…TS-91, TS-126, TS-127, TS-155, template giữ comment, task T<n>, bước lạ), `reviews-unknown-verify` (TS-81), `plan_frozen` (P1); `gates`: thêm kỳ vọng `cũ hơn tasks.md` (P1 trước freeze) + `expect_not handoff` (TS-92); kỳ vọng `next-11r 02`/`next-11rn 02` → `reviews/tech-lead.md mục Review code T1` + kỳ vọng mới (P2) | TS-76, TS-80, TS-81, TS-87…TS-92, TS-125…TS-127, TS-155; Phát sinh: P1, P2 | |
| 2026-12-07 | T8 | sửa | `skills/sj96-workflow-setup/agents/analyst.md` | description; mục Đầu vào/Bàn giao/Tạo file output/Việc (gộp planner, so phương án/spike, 6.4+ADR, quan sát 3.3–3.5, quét report-<nhóm>, work-plan BR-5); Không làm BR-14 | R2, BR-1, BR-5, BR-9c…BR-9e, BR-14, BR-15, TS-30, TS-32, TS-44 | |
| 2026-12-07 | T8 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | `process-spike`: `pwrites analyst spike`, `analyst.md` trỏ `docs/spikes/`; `process-consistency`: `analyst.md` có `report-<nhóm>` | TS-30, TS-32, TS-44 | |
| 2026-12-07 | T8 | sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | sinh (`agents-sync`) | T8 | |
| 2026-12-07 | T8 | sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | sinh (`agents-sync`) | T8 | |
| 2026-12-07 | T8 | sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | sinh (`agents-sync`) | T8 | |
| 2026-12-07 | T8 | sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | sinh (`agents-sync`) | T8 | |
| 2026-12-07 | T9 | sửa | `skills/sj96-workflow-setup/agents/implementer.md` | description; Việc gộp doc-writer, housekeeper xoá @approved, ui-ux spec/prototype; Đầu vào/Bàn giao/Tạo file output/Không làm BR-14/BR-15 | R3, BR-1, BR-15, TS-31, TS-45 | |
| 2026-12-07 | T9 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | `process-tasks-owner`: `implementer` không có quyền `plan` | TS-31 | |
| 2026-12-07 | T9 | sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | sinh (`agents-sync`) | T9 | |
| 2026-12-07 | T9 | sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | sinh (`agents-sync`) | T9 | |
| 2026-12-07 | T9 | sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | sinh (`agents-sync`) | T9 | |
| 2026-12-07 | T9 | sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | sinh (`agents-sync`) | T9 | |
| 2026-12-02 | T10 | sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | description (lăng kính + cổng, report Review/Audit, review code task); thêm mục Đầu vào (dòng `NEXT`, `Lăng kính:`/`Cổng:`, thiếu → trả về), Việc (lăng kính → `reviews/<ID>.md`, nhiều lăng kính một phiên, `reviewer-plan` cuối phiên, `reviewer-done` Review/Audit ở phiên mới, review code task `tech-lead`, pipeline Review, Audit + quét cục bộ, mâu thuẫn → cả hai phương án), Tạo file output (`cp` + Edit, đường lui `Ghi hộ:`), Bàn giao, Không làm; frontmatter model/skills/hooks giữ | R4, R5, R11, R20, R23, BR-2, BR-3, BR-4, BR-6, BR-15, TS-40, TS-41, TS-42, TS-109; câu hỏi 1, 2 (A) user đồng ý 2026-12-02 | |
| 2026-12-02 | T10 | sửa | `skills/sj96-expert-review/SKILL.md` | description; mục "Lăng kính, cổng và playbook": bỏ "đúng một playbook", bảng "Vai (agent)" → bảng "Lăng kính" (6 ID giữ) + bảng "Cổng"; bỏ 6.4/ADR khỏi `solution-architect`, `docs/design/` khỏi `ui-ux-engineer` (chỉ review); mục mới "Nhiều lăng kính trong một phiên"; quy trình chung theo lăng kính/cổng; Luật: bỏ "trừ `solution-architect` ghi mục 6.4", "Ở trong lăng kính", mâu thuẫn giữa lăng kính → cả hai phương án + câu hỏi user | R4, R5, BR-2, BR-3, BR-4, BR-6, TS-41, TS-42; analysis 6.3 "chỗ code hiện tại mâu thuẫn" | |
| 2026-12-02 | T10 | sửa | `skills/sj96-expert-review/roles/reviewer.md` | playbook của cổng: tham số brief `Cổng:` + `Lăng kính:`, thứ tự mọi lăng kính trước → `reviewer-plan` cuối; `reviewer-done` Review/Audit ở phiên mới; "chuyên gia" → "lăng kính" (P5, dấu hiệu đỏ, Không thuộc vai, Trả về) | R4, R5, R11, BR-3, BR-4, TS-40, TS-41; câu hỏi 1, 2 (A) | |
| 2026-12-02 | T10 | sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh bằng `agents-sync.sh` | ARCH-02, R4 | |
| 2026-12-02 | T10 | sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh bằng `agents-sync.sh` | ARCH-02, R4 | |
| 2026-12-02 | T10 | sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh bằng `agents-sync.sh` | ARCH-02, R4 | |
| 2026-12-02 | T10 | sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh bằng `agents-sync.sh` | ARCH-02, R4 | |
| 2026-12-02 | T10 | sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | Việc "Review code task" + Không làm: bỏ cho reviewer chạy `lint`; chỉ chạy `pipeline-check verify` của giai đoạn, đọc kết quả lint/test do verifier ghi | BR-14; verifier S3 (T10) | |
| 2026-12-02 | T10 | sửa | `skills/sj96-expert-review/SKILL.md` | Quy trình chung bước 2: bỏ "`pipeline-check lint` khi review code" → đọc kết quả lint/test do verifier ghi | BR-14; verifier S3 (T10) | |
| 2026-12-02 | T10 | sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | sinh lại bằng `agents-sync.sh` | ARCH-02, BR-14 | |
| 2026-12-02 | T10 | sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | sinh lại bằng `agents-sync.sh` | ARCH-02, BR-14 | |
| 2026-12-02 | T10 | sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | sinh lại bằng `agents-sync.sh` | ARCH-02, BR-14 | |
| 2026-12-02 | T10 | sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | sinh lại bằng `agents-sync.sh` | ARCH-02, BR-14 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | Đầu vào, Bàn giao, Tạo file output, Không làm BR-14 | R20, BR-14, BR-15, TS-97, TS-98 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | như trên | R20, BR-14, BR-15, TS-97 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/agents/verifier.md` | như trên + chỉ verifier chạy bộ test/lint đầy đủ | R20, BR-14, BR-15, TS-98 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | Tạo file output `cp <template>`; Không làm bộ test/lint đầy đủ BR-14 (phục vụ case 6 agent) | Phát sinh: BR-14 bổ sung handoff case 6 agent (TS-97, TS-98) | |
| 2026-12-07 | T11 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `process-agent-handoff-sections` (6 agent) | TS-97, TS-98 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | sinh (`agents-sync`) | T11 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | sinh (`agents-sync`) | T11 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | sinh (`agents-sync`) | T11 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | sinh (`agents-sync`) | T11 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | sinh (`agents-sync`) | T11 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | sinh (`agents-sync`) | T11 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | sinh (`agents-sync`) | T11 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | sinh (`agents-sync`) | T11 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | sinh (`agents-sync`) | T11 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | sinh (`agents-sync`) | T11 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | sinh (`agents-sync`) | T11 | |
| 2026-12-07 | T11 | sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | sinh (`agents-sync`) | T11 | |
| 2026-12-03 | T16 | sửa | `skills/sj96-work-pipeline/steps/1-2-phan-tich.md` | thêm đoạn "Người làm và bàn giao": nhận việc theo dòng `NEXT`, tạo `analysis.md` bằng `cp` template + Edit, ghi `handoff/1-2-phan-tich.md` (≤ 30 dòng, `Agent: analyst`) | R18, R19, R23, BR-11, BR-15 | |
| 2026-12-03 | T16 | sửa | `skills/sj96-work-pipeline/steps/3-cau-truc-base.md` | "Thứ tự trong bộ agent" (`solution-architect` ∥ `analyst`) → `analyst` làm một lượt 6.4 + ảnh hưởng; "agent `solution-architect`" → `analyst`; tạo file theo `next`/`cp` + Edit; đoạn "Bàn giao" ghi `handoff/3-cau-truc-base.md` | R18, R19, R23, BR-1, BR-11, BR-15 | |
| 2026-12-03 | T16 | sửa | `skills/sj96-work-pipeline/steps/4-acceptance.md` | người làm `test-designer` theo dòng `NEXT`, đọc `handoff/3-cau-truc-base.md`, tạo `acceptance.md` bằng `cp` template + Edit, ghi `handoff/4-acceptance.md` | R18, R19, R23, BR-11, BR-15 | |
| 2026-12-03 | T16 | sửa | `skills/sj96-work-pipeline/steps/6-8-trien-khai-release.md` | mục 6: giao việc theo `pipeline-check next` (T<n>, verify-T<n>, review-T<n>), `cp` + Edit, handoff mỗi việc, tạo bù; ngoại lệ changelog thêm `handoff/`, tác giả file kế hoạch → `analyst`, `test-designer`, `reviewer` | R18, R19, R19b, BR-11, BR-15; TS-96 | |
| 2026-12-03 | T16 | sửa | `skills/sj96-work-pipeline/templates/changelog.md` | ngoại lệ "file kế hoạch" thêm `handoff/` | R18; TS-96 | |
| 2026-12-02 | T19 | sửa | `skills/sj96-expert-review/roles/solution-architect.md` | thêm dòng "Ai làm phần nào"; Việc 1 (6.4 + ADR) ghi người làm `analyst`; Việc 2 = lăng kính của `reviewer`; `planner` → `docs/work-plan.md` (`analyst`); "Không thuộc vai" → "Không thuộc lăng kính"; Trả về tách theo Việc 1/Việc 2; checklist "Đạt khi" giữ | R2, R4, BR-1, BR-2, TS-41, TS-44 | |
| 2026-12-02 | T19 | sửa | `skills/sj96-expert-review/roles/technical-consultant.md` | thêm dòng "Ai làm phần nào"; Việc 1 (so phương án, spike) ghi người làm `analyst`; Việc 2 = lăng kính của `reviewer`; "báo solution-architect" → "đưa vào đánh giá 6.4"; "Không thuộc vai" → "Không thuộc lăng kính"; Trả về tách theo Việc; checklist giữ | R2, R4, BR-1, BR-2, TS-41, TS-44 | |
| 2026-12-02 | T19 | sửa | `skills/sj96-expert-review/roles/ui-ux-engineer.md` | thêm dòng "Ai làm phần nào" (quan sát, trích token/trạng thái, màn × trạng thái → `analyst`; thiết kế `docs/design/<slug>/` → `implementer`); Việc 1 ghi người làm `analyst`; Việc 2, Việc 3 = lăng kính của `reviewer`; "Không thuộc vai" → "Không thuộc lăng kính"; Trả về tách theo Việc; checklist giữ | R2, R3, R4, BR-1, BR-2, TS-41, TS-44 | |
| 2026-12-03 | T19 | tạo | `docs/features/agent-consolidation/handoff/T19.md` | handoff của task (cp template + Edit) | Phát sinh: C-13 handoff task | |
| 2026-12-02 | T20 | sửa | `skills/sj96-expert-review/roles/tech-lead.md` | tiêu đề "lăng kính"; dòng "Ai làm: agent `reviewer` khi brief có `Lăng kính: tech-lead`"; Việc 2 review code: khi nào (`Review code: Có` ∥ `verifier`, pipeline Review), bỏ "Chạy `pipeline-check lint`" → đọc kết quả lint/test của `verifier`; pipeline Review: `reviewer` gộp `report.md`, `reviewer-done` ở phiên mới; "Không thuộc vai" → "Không thuộc lăng kính"; `planner` → `analyst` | R4, R11, R30, BR-2, BR-4, BR-14, TS-40, TS-41; điều phối viên yêu cầu (BR-14) | |
| 2026-12-02 | T20 | sửa | `skills/sj96-expert-review/roles/qc-manager.md` | tiêu đề "lăng kính"; dòng "Ai làm: agent `reviewer`"; "Không thuộc lăng kính" (agent `test-designer`/`automation-engineer`, lăng kính `solution-architect`) | R4, BR-2, TS-41 | |
| 2026-12-02 | T20 | sửa | `skills/sj96-expert-review/roles/security-auditor.md` | tiêu đề "lăng kính"; dòng "Ai làm: agent `reviewer`"; Việc 1 Audit: `reviewer` viết `report.md` + chạy quét cục bộ, `reviewer-done` ở phiên mới; "Không thuộc lăng kính"; `planner` → `analyst` | R4, R11, BR-2, BR-4, TS-40, TS-41 | |
| 2026-12-02 | T21 | sửa | `skills/sj96-work-pipeline/tests/process-pipelines.sh` | check mới `pipelines-cleanup-init-roles`: housekeeping không còn `housekeeper`, bước Quét giao `analyst`, `implementer` xoá; project-init có "Ai làm" = điều phối viên, `analyst` viết `docs/init-gap-report.md`; `templates/AGENTS.md` đủ 6 agent + 6 lăng kính, không còn `planner`/`doc-writer`/`housekeeper` (FAIL trên bản cũ 3 file, PASS sau sửa) | Phát sinh: test cho hành vi của T21 (`conformance.sh` thuộc Output T2 đang chạy song song); R2, R3, R21, TS-32, TS-115 | |
| 2026-12-02 | T21 | sửa | `skills/sj96-housekeeping/SKILL.md` | bước Quét: agent `analyst` (mỗi nhóm một phiên); xoá: `implementer` (vùng tự ghi theo quyền ghi, vùng khác chỉ `@approved`); review `tech-lead` → `reviewer` lăng kính `tech-lead`; mục "Debt:" trong báo cáo của `analyst`/`implementer` | R2, R3, TS-32 | |
| 2026-12-02 | T21 | sửa | `skills/sj96-project-init/SKILL.md` | đoạn "Ai làm": điều phối viên chạy khởi tạo, `analyst` chỉ khi cần quét code base viết `docs/init-gap-report.md`; mục "Báo cáo thiếu sót": `analyst` viết (vùng `initgap`) | R21, TS-115, TS-116 | |
| 2026-12-02 | T21 | sửa | `skills/sj96-project-init/templates/AGENTS.md` | dòng **Agent:** 6 agent + `reviewer` theo 6 lăng kính, bỏ 9 vai cũ | R21, TS-115 | |
| 2026-12-07 | T23 | sửa | `skills/sj96-work-pipeline/scope.conf` | xoá 9 khối `agent.<tên cũ>.*` | BR-8, TS-21 | |
| 2026-12-07 | T23 | sửa | `skills/sj96-work-pipeline/tests/guard-scope.test.sh` | case `removed-agents-blocked` (9 tên → exit 2 `không có trong scope.conf`) | TS-21 | |
| 2026-12-07 | T23 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | `process-agent-set`, `process-agent-hook-name`, `agents-sync-orphan`; `no-old-agent-names` bỏ loại trừ file/khối cũ; `check_setup` fixture `reviewer.md` thay `planner.md` (case 1, 4, 8) | TS-01, TS-02, TS-08, TS-53, TS-28 | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/agents/planner.md` | agent cũ | BR-8, TS-01 | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/agents/technical-consultant.md` | agent cũ | BR-8, TS-01 | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/agents/doc-writer.md` | agent cũ | BR-8, TS-01 | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/agents/housekeeper.md` | agent cũ | BR-8, TS-01 | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/agents/ui-ux-engineer.md` | agent cũ | BR-8, TS-01 | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/agents/solution-architect.md` | agent cũ | BR-8, TS-01 | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/agents/tech-lead.md` | agent cũ | BR-8, TS-01 | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/agents/qc-manager.md` | agent cũ | BR-8, TS-01 | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/agents/security-auditor.md` | agent cũ | BR-8, TS-01 | |
| 2026-12-07 | T24 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `setup-upgrade-15-to-6`, `setup-upgrade-15-to-6-ps`, `setup-rollback-6-to-15`, `setup-rollback-6-to-15-ps`, `setup-upgrade-keeps-user-file`; fixture 15 agent từ `git archive 2c38f07 skills` + khóa mkdir tránh race | TS-03, TS-04, TS-05, TS-06, TS-07, TS-09, TEST-06 | |
| 2026-12-07 | T28 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | tiền tố slug `doc-`, `auto-`, `housekeeping-`, `test-` trong `PFX`/`slug_pipe`; cổng `chay-that`+`prod-runs.md`, `duyet-xoa`, `gop`, `dang`; helper `nx_gop_ok`, `nx_duyet_xoa_ok` | BR-9c, R29, TS-165, TS-166 | |
| 2026-12-07 | T28 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | `SlugPrefixes`, cổng và helper tương đương sh | BR-9c, TS-165, TS-166 | |
| 2026-12-07 | T28 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `next-gate-a` (chay-that, duyet-xoa, gop, dang); fixture gauge `auto-so-du` (tiền tố `auto-*` cho Automation) | TS-166; Phát sinh: rule slug nhóm A chặn fixture `so-du` | |
| 2026-12-07 | T29 | sửa | `skills/sj96-work-pipeline/flow.conf` | 24 dòng `pipeline.<Pipeline> = pipelines/…` + dãy bước đủ 24 pipeline (UTF-8) | BR-9d/e, BR-16, TS-150, R29 | |
| 2026-12-07 | T29 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | cổng loại B, kiểu kiểm mới, luật không dòng bước → làm trực tiếp | TS-143, BR-16 | |
| 2026-12-07 | T29 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | port logic tương đương sh | TS-143, C-11 | |
| 2026-12-07 | T29 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `process-flow-conf-all-pipelines`, cổng `field:…`, fixture Thay đổi nhỏ | TS-150, TS-159 | |
| 2026-12-07 | T29 | sửa | `skills/sj96-work-pipeline/tests/next-pipe-fixtures.sh` | stub `np-small` (làm trực tiếp) | Phát sinh: fixture TS-143 (TS-143) | |
| 2026-12-07 | T30 | tạo | `skills/sj96-work-pipeline/templates/checkpoints.md` | bảng Checkpoint \| Kết quả \| Ngày \| Ghi chú; giá trị Kết quả hợp lệ | R32, TS-157, TS-158 | |
| 2026-12-07 | T30 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | `check_checkpoints` trong verify (mọi stage khi có file); `load_flow_gates`; cổng `next` `checkpoint:<tên>`, `chay-that`, `build`, `dang`, `changelog-project`, `don`, `release` đọc dòng cuối `checkpoints.md` | R32, BR-16, TS-157, TS-158, TS-166 | |
| 2026-12-07 | T30 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | `Test-Checkpoints`, `Get-FlowGateNames`, `Test-NxGate` tương đương sh; `Get-NxRows` nhận `FeatureDir` cho `Test-Handoff` | R32, TS-157, TS-158, TS-166 | |
| 2026-12-07 | T30 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `checkpoints-file`, `next-checkpoint`; helper `cp_count_cp`; fixture trong section `next` | TS-157, TS-158 | |
| 2026-12-07 | T31 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | `check_scope_fields`: 6 field mục 2 khi có giá trị; cổng `field:<tên>` trong `nx_gate` | R31, TS-159, TS-160 | |
| 2026-12-07 | T31 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | `Test-ScopeFields`, `Test-NxFieldOk`, cổng `field:` trong `Test-NxGate` | R31, TS-159, TS-160 | |
| 2026-12-07 | T31 | sửa | `skills/sj96-work-pipeline/templates/feature-analysis.md` | comment 6 field mục 2 và giá trị hợp lệ | TS-160, TS-161 | |
| 2026-12-07 | T31 | sửa | `skills/sj96-work-pipeline/steps/1-2-phan-tich.md` | mục lựa chọn unit test/Gauge và field cho `next` | TS-161 | |
| 2026-12-07 | T31 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `scope-choice-fields`, `next-field-missing`; helper `cp_count_field` | TS-159, TS-160 | |
| 2026-12-07 | T32 | sửa | `skills/sj96-work-pipeline/flow.conf` | dãy bước 7 pipeline nhóm A đợt 1 (Sửa lỗi…Hiệu năng) | BR-9c, TS-128…TS-134 | |
| 2026-12-07 | T32 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | section `next_pipe`, kỳ vọng ∥ cho bước song song | TS-130, TS-131 | |
| 2026-12-07 | T33 | sửa | `skills/sj96-work-pipeline/flow.conf` | dãy bước 6 pipeline nhóm A đợt 2 (Sửa dữ liệu…Dọn dẹp) | BR-9c, TS-135…TS-140 | |
| 2026-12-07 | T34 | sửa | `skills/sj96-work-pipeline/flow.conf` | dãy bước Thiết kế test, Spike, Sự cố, Release, Phân tích | BR-9d/e, TS-141…TS-146 | |
| 2026-12-07 | T35 | sửa | `skills/sj96-work-pipeline/flow.conf` | dãy bước Review, Kiểm thử, Audit, Lập kế hoạch; cổng `checkpoint:*` / `dang` | BR-9e, TS-73, TS-147…TS-149, TS-167 | |
| 2026-12-07 | T35 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | case `process-flow-conf-gate-names`; fixture `plan-a` trong `next-pipe-fixtures.sh` | TS-73, TS-167 | |
| 2026-12-07 | T12 | sửa | `skills/sj96-work-pipeline/orchestration.md` | bổ sung đối chiếu Output tasks | TS-12, bổ sung verify done | |
| 2026-12-07 | T12 | sửa | `skills/sj96-work-pipeline/SKILL.md` | bổ sung đối chiếu Output tasks | TS-12, bổ sung verify done | |
| 2026-12-07 | T12 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | bổ sung đối chiếu Output tasks | TS-12, bổ sung verify done | |
| 2026-12-07 | T12 | sửa | `skills/sj96-work-pipeline/tests/process-pipelines.sh` | bổ sung đối chiếu Output tasks | TS-12, bổ sung verify done | |
| 2026-12-07 | T13 | sửa | `skills/sj96-work-pipeline/pipelines/bugfix.md` | bổ sung đối chiếu Output tasks | TS-13, bổ sung verify done | |
| 2026-12-07 | T13 | sửa | `skills/sj96-work-pipeline/pipelines/code-review.md` | bổ sung đối chiếu Output tasks | TS-13, bổ sung verify done | |
| 2026-12-07 | T13 | sửa | `skills/sj96-work-pipeline/pipelines/data-fix.md` | bổ sung đối chiếu Output tasks | TS-13, bổ sung verify done | |
| 2026-12-07 | T13 | sửa | `skills/sj96-work-pipeline/pipelines/dependency-upgrade.md` | bổ sung đối chiếu Output tasks | TS-13, bổ sung verify done | |
| 2026-12-07 | T13 | sửa | `skills/sj96-work-pipeline/pipelines/incident.md` | bổ sung đối chiếu Output tasks | TS-13, bổ sung verify done | |
| 2026-12-07 | T14 | sửa | `skills/sj96-work-pipeline/pipelines/infra.md` | bổ sung đối chiếu Output tasks | TS-14, bổ sung verify done | |
| 2026-12-07 | T14 | sửa | `skills/sj96-work-pipeline/pipelines/planning.md` | bổ sung đối chiếu Output tasks | TS-14, bổ sung verify done | |
| 2026-12-07 | T14 | sửa | `skills/sj96-work-pipeline/pipelines/release.md` | bổ sung đối chiếu Output tasks | TS-14, bổ sung verify done | |
| 2026-12-07 | T14 | sửa | `skills/sj96-work-pipeline/pipelines/requirement-analysis.md` | bổ sung đối chiếu Output tasks | TS-14, bổ sung verify done | |
| 2026-12-07 | T14 | sửa | `skills/sj96-work-pipeline/pipelines/security-audit.md` | bổ sung đối chiếu Output tasks | TS-14, bổ sung verify done | |
| 2026-12-07 | T15 | sửa | `skills/sj96-work-pipeline/pipelines/spike.md` | bổ sung đối chiếu Output tasks | TS-15, bổ sung verify done | |
| 2026-12-07 | T15 | sửa | `skills/sj96-work-pipeline/pipelines/test-design.md` | bổ sung đối chiếu Output tasks | TS-15, bổ sung verify done | |
| 2026-12-07 | T15 | sửa | `skills/sj96-work-pipeline/pipelines/test-run.md` | bổ sung đối chiếu Output tasks | TS-15, bổ sung verify done | |
| 2026-12-07 | T15 | sửa | `skills/sj96-work-pipeline/pipelines/ui-from-design.md` | bổ sung đối chiếu Output tasks | TS-15, bổ sung verify done | |
| 2026-12-07 | T15 | sửa | `skills/sj96-work-pipeline/pipelines/ux-design.md` | bổ sung đối chiếu Output tasks | TS-15, bổ sung verify done | |
| 2026-12-07 | T17 | sửa | `skills/sj96-work-pipeline/templates/feature-analysis.md` | bổ sung đối chiếu Output tasks | TS-17, bổ sung verify done | |
| 2026-12-07 | T17 | sửa | `skills/sj96-work-pipeline/templates/design-spec.md` | bổ sung đối chiếu Output tasks | TS-17, bổ sung verify done | |
| 2026-12-07 | T17 | sửa | `skills/sj96-work-pipeline/templates/review.md` | bổ sung đối chiếu Output tasks | TS-17, bổ sung verify done | |
| 2026-12-07 | T17 | sửa | `skills/sj96-work-pipeline/templates/work-plan.md` | bổ sung đối chiếu Output tasks | TS-17, bổ sung verify done | |
| 2026-12-07 | T17 | sửa | `skills/sj96-work-pipeline/templates/report-test-run.md` | bổ sung đối chiếu Output tasks | TS-17, bổ sung verify done | |
| 2026-12-07 | T18 | sửa | `skills/sj96-work-pipeline/templates/report-code-review.md` | bổ sung đối chiếu Output tasks | TS-18, bổ sung verify done | |
| 2026-12-07 | T18 | sửa | `skills/sj96-work-pipeline/templates/report-security-audit.md` | bổ sung đối chiếu Output tasks | TS-18, bổ sung verify done | |
| 2026-12-07 | T18 | sửa | `skills/sj96-work-pipeline/templates/report-incident.md` | bổ sung đối chiếu Output tasks | TS-18, bổ sung verify done | |
| 2026-12-07 | T18 | sửa | `skills/sj96-work-pipeline/templates/report-release.md` | bổ sung đối chiếu Output tasks | TS-18, bổ sung verify done | |
| 2026-12-07 | T18 | sửa | `skills/sj96-work-pipeline/templates/report-planning.md` | bổ sung đối chiếu Output tasks | TS-18, bổ sung verify done | |
| 2026-12-07 | T22 | sửa | `README.md` | bổ sung đối chiếu Output tasks | TS-22, bổ sung verify done | |
| 2026-12-07 | T22 | sửa | `skills/sj96-workflow-setup/SKILL.md` | bổ sung đối chiếu Output tasks | TS-22, bổ sung verify done | |
| 2026-12-07 | T22 | sửa | `skills/sj96-work-pipeline/tests/process-pipelines.sh` | bổ sung đối chiếu Output tasks | TS-22, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/cursor/planner.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/codex/planner.toml` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/opencode/planner.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/copilot/planner.agent.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/cursor/technical-consultant.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/codex/technical-consultant.toml` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/opencode/technical-consultant.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/copilot/technical-consultant.agent.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/cursor/doc-writer.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/codex/doc-writer.toml` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/opencode/doc-writer.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/copilot/doc-writer.agent.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/cursor/housekeeper.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/codex/housekeeper.toml` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/opencode/housekeeper.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/copilot/housekeeper.agent.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/cursor/ui-ux-engineer.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/codex/ui-ux-engineer.toml` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/opencode/ui-ux-engineer.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/copilot/ui-ux-engineer.agent.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/cursor/solution-architect.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/codex/solution-architect.toml` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/opencode/solution-architect.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/copilot/solution-architect.agent.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/cursor/tech-lead.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/codex/tech-lead.toml` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/opencode/tech-lead.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/copilot/tech-lead.agent.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/cursor/qc-manager.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/codex/qc-manager.toml` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/opencode/qc-manager.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/copilot/qc-manager.agent.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/cursor/security-auditor.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/codex/security-auditor.toml` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/opencode/security-auditor.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T23 | xoá | `skills/sj96-workflow-setup/generated/copilot/security-auditor.agent.md` | bổ sung đối chiếu Output tasks | TS-23, bổ sung verify done | |
| 2026-12-07 | T25 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | bổ sung đối chiếu Output tasks | TS-25, bổ sung verify done | |
| 2026-12-07 | T26 | sửa | `skills/sj96-workflow-setup/VERSION` | bổ sung đối chiếu Output tasks | TS-37, TS-50 | |
| 2026-12-07 | T26 | sửa | `CHANGELOG.md` | bổ sung đối chiếu Output tasks | TS-37, TS-50 | |
| 2026-12-07 | T27 | sửa | `docs/conventions.md` | bổ sung đối chiếu Output tasks | TS-51 | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/agents/analyst.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/agents/implementer.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/agents/verifier.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T32 | sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | bổ sung đối chiếu Output tasks | TS-32, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/agents/analyst.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/agents/implementer.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/agents/verifier.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T33 | sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | bổ sung đối chiếu Output tasks | TS-33, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/agents/analyst.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/agents/implementer.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/agents/verifier.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T34 | sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | bổ sung đối chiếu Output tasks | TS-34, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/agents/analyst.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/agents/implementer.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/agents/reviewer.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/agents/test-designer.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/agents/automation-engineer.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/agents/verifier.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/cursor/analyst.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/codex/analyst.toml` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/opencode/analyst.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/copilot/analyst.agent.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/cursor/implementer.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/codex/implementer.toml` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/opencode/implementer.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/copilot/implementer.agent.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/cursor/reviewer.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/codex/reviewer.toml` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/opencode/reviewer.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/copilot/reviewer.agent.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/cursor/test-designer.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/codex/test-designer.toml` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/opencode/test-designer.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/copilot/test-designer.agent.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/cursor/automation-engineer.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/codex/automation-engineer.toml` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/opencode/automation-engineer.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/copilot/automation-engineer.agent.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/codex/verifier.toml` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/opencode/verifier.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
| 2026-12-07 | T35 | sửa | `skills/sj96-workflow-setup/generated/copilot/verifier.agent.md` | bổ sung đối chiếu Output tasks | TS-35, bổ sung verify done | |
