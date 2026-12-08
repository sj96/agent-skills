# Gộp QC agent — Task breakdown

> DoD: [acceptance.md](acceptance.md) · Phân tích: [analysis.md](analysis.md)

## Cấu trúc base

```
skills/sj96-workflow-setup/agents/qc-engineer.md   # mới
skills/sj96-work-pipeline/flow.conf                # đổi người làm
skills/sj96-work-pipeline/scope.conf
skills/sj96-work-pipeline/scripts/pipeline-check.{sh,ps1}
skills/sj96-work-pipeline/orchestration.md
skills/sj96-work-pipeline/pipelines/
skills/sj96-work-pipeline/steps/
skills/sj96-work-pipeline/templates/task-breakdown.md
skills/sj96-work-pipeline/tests/{conformance.sh,guard-scope.test.sh,process-pipelines.sh}
```

## Tổng quan

| # | Task | Output chính | Scenario | Phụ thuộc | Agent | Review code | Kích thước | Trạng thái |
|---|---|---|---|---|---|---|---|---|
| T1 | Tạo agent nguồn qc-engineer | qc-engineer.md | TS-01, TS-04 | — | implementer | Có | M | done |
| T2 | Cập nhật flow.conf | flow.conf | TS-05, TS-06 | T1 | implementer | Có | M | done |
| T3 | Cập nhật scope và guard-scope test | scope.conf | TS-04 | T1 | implementer | Có | M | done |
| T4 | Cập nhật pipeline-check bản sh | pipeline-check.sh | TS-07, TS-08, TS-09, TS-12 | T2 | implementer | Có | M | done |
| T5 | Cập nhật pipeline-check bản ps1 | pipeline-check.ps1 | TS-07, TS-08, TS-09 | T2 | implementer | Có | M | done |
| T6 | Cập nhật orchestration và pipelines | orchestration.md | TS-06, TS-11 | T2 | implementer | Không | M | done |
| T7 | Cập nhật steps và templates | 5-break-task.md | TS-11 | T2 | implementer | Không | S | done |
| T8 | Cập nhật conformance và setup | conformance.sh | TS-10, TS-13 | T4, T5 | implementer | Có | M | done |
| T9 | Xóa agent cũ và đồng bộ cài đặt | README, VERSION, generated | TS-02, TS-03, TS-11 | T1, T2, T3, T8 | implementer | Không | M | done |
| T10 | Lint scope task/full | pipeline-check, pipeline.conf | TS-13 | T8 | implementer | Không | S | done |

## Đợt triển khai (waves)

> Snapshot sau freeze — analyst chạy lại `waves` trước merge nếu đổi phụ thuộc.

**Snapshot:** 2026-12-08 · lệnh: `pipeline-check waves docs/features/qc-agent`

**Tóm tắt:** 5 đợt · 9 task chưa xong · Giao ngay đợt 1: T1

| Đợt | Task (song song) | Agent | Ràng buộc file / ghi chú |
|---|---|---|---|
| 1 | T1 | implementer | tạo agent nguồn trước flow/scope |
| 2 | T2, T3 | implementer | không chung file Output |
| 3 | T4, T5, T6, T7 | implementer | T4/T5 khác file; T6/T7 khác file |
| 4 | T8 | implementer | chờ T4,T5 |
| 5 | T9 | implementer | chờ T8; xoá agent sau khi flow/scope ổn |

```text
Đợt 1: T1
Đợt 2: T2, T3
Đợt 3: T4, T5, T6, T7
Đợt 4: T8
Đợt 5: T9
Giao ngay: T1
BATCH: 1 implementer — spawn song song; verifier sau từng handoff
RESULT: PASS (5 đợt, 9 task chưa xong)
```

## Chi tiết task

### T1 — Tạo file agent nguồn qc-engineer
- **Mục tiêu:** Một file agent gộp Việc/Không làm của test-designer + automation-engineer; hook `guard-scope --agent qc-engineer`.
- **Scenario:** TS-01, TS-04
- **Input:** `test-designer.md`, `automation-engineer.md`, quyết định user 2026-12-08.
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| tạo | `skills/sj96-workflow-setup/agents/qc-engineer.md` | frontmatter name, skills sj96-test-design + sj96-gauge-automation (+ kênh khi impl); mục Việc/Không làm/Bàn giao gộp |

- **Cách làm:**
  1. Đọc `test-designer.md` + `automation-engineer.md` làm nguồn nội dung.
  2. Viết `qc-engineer.md` gộp Việc/Không làm/skills; hook `--agent qc-engineer`.
  3. Chưa chạy `agents-sync` (để T9).
- **Done khi:**
  - [ ] File tồn tại, đọc được; chưa chạy agents-sync (T9)
- **Ngoài phạm vi:** Xoá agent cũ, cập nhật generated (T9); sửa flow (T2).
- **Rủi ro / giả định:** Giả định tên agent `qc-engineer` đã chốt với user 2026-12-08.

### T2 — Cập nhật ma trận flow mọi pipeline
- **Mục tiêu:** Mọi bước `test-designer`/`automation-engineer` → `qc-engineer`; `Agent=qc-engineer` cho task automation.
- **Scenario:** TS-05, TS-06
- **Input:** `qc-engineer.md` (T1); `flow.conf` hiện tại.
- **Phụ thuộc:** T1
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/flow.conf` | thay người làm + điều kiện Agent |
| sửa | `skills/sj96-work-pipeline/scripts/_gen_flow_conf.py` | nếu script sinh/kiểm có hardcode tên cũ |

- **Cách làm:**
  1. Thay mọi `test-designer`/`automation-engineer` → `qc-engineer` trong cột người làm.
  2. Đổi điều kiện `Agent=` cho task automation/spec.
  3. Cập nhật `_gen_flow_conf.py` nếu còn tên cũ.
- **Done khi:**
  - [ ] Grep flow.conf 0 tên cũ (cột người làm)
- **Ngoài phạm vi:** orchestration/pipelines (T6); pipeline-check enum (T4/T5).
- **Rủi ro / giả định:** Không có.

### T3 — Cập nhật scope và test guard-scope
- **Mục tiêu:** Một khối `agent.qc-engineer` read/write = hợp hai agent cũ; test đổi tên agent.
- **Scenario:** TS-04
- **Input:** `scope.conf` hiện tại; `qc-engineer.md` (T1).
- **Phụ thuộc:** T1
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scope.conf` | xoá test-designer + automation-engineer; thêm qc-engineer |
| sửa | `skills/sj96-work-pipeline/tests/guard-scope.test.sh` | case agent qc-engineer; cập nhật mô tả 5 agent |

- **Cách làm:**
  1. Gộp khối read/write của hai agent cũ vào `agent.qc-engineer`.
  2. Xoá khối agent cũ; cập nhật test guard-scope.
  3. Chạy `guard-scope.test.sh` đến PASS.
- **Done khi:**
  - [ ] `guard-scope.test.sh` PASS
- **Ngoài phạm vi:** `pipeline-check` (T4); xoá file agent (T9).
- **Rủi ro / giả định:** Không có.

### T4 — Cập nhật pipeline-check sh
- **Mục tiêu:** Enum Agent; waves count qc-engineer; next suy zone → qc-engineer.
- **Scenario:** TS-07, TS-08, TS-09
- **Input:** `flow.conf` sau T2; enum agent hiện trong sh.
- **Phụ thuộc:** T2
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | check_tasks, WAVES_SNAP_COUNT, nx infer agent |

- **Cách làm:**
  1. Cập nhật danh sách 5 agent; reject Agent=tên cũ ở verify plan.
  2. Waves snapshot đếm `qc-engineer`; `next` suy zone → `qc-engineer`.
  3. Giữ hành vi `next` với task `implementer` (TS-12).
- **Done khi:**
  - [ ] Case conformance Agent sai FAIL (khi T8 thêm case)
  - [ ] TS-12: `next` vẫn giao `implementer` cho task implementer
- **Ngoài phạm vi:** Bản ps1 (T5); conformance (T8).
- **Rủi ro / giả định:** Không có.

### T5 — Cập nhật pipeline-check ps1
- **Mục tiêu:** Khớp byte-logic với sh (TS-13).
- **Scenario:** TS-07, TS-08, TS-09
- **Input:** Diff logic T4 trên `pipeline-check.sh`.
- **Phụ thuộc:** T2
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | cùng thay đổi T4 |

- **Cách làm:**
  1. Port từng thay đổi T4 sang ps1; chạy conformance `pipeline-check-parity` nếu có.
  2. So byte-logic với sh trên Agent/next/waves.
- **Done khi:**
  - [ ] sh ↔ ps lệch = 0 trên case Agent/next
- **Ngoài phạm vi:** conformance.sh (T8).
- **Rủi ro / giả định:** Windows ps1 phải giữ UTF-8 BOM.

### T6 — Cập nhật orchestration và pipelines
- **Mục tiêu:** Ma trận orchestration/pipelines khớp `flow.conf` với 5 agent.
- **Scenario:** TS-06, TS-11
- **Input:** `flow.conf` (T2); `orchestration.md` hiện tại.
- **Phụ thuộc:** T2
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/orchestration.md` | 5 agent; qc-engineer thay 2 vai |
| sửa | `skills/sj96-work-pipeline/pipelines/automation.md` | qc-engineer |
| sửa | `skills/sj96-work-pipeline/pipelines/bugfix.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/code-review.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/data-fix.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/dependency-upgrade.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/deprecation.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/docs.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/housekeeping.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/incident.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/infra.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/migration.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/performance.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/planning.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/refactor.md` | qc-engineer |
| sửa | `skills/sj96-work-pipeline/pipelines/release.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/requirement-analysis.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/security-audit.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/small-change.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/spike.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/test-design.md` | qc-engineer |
| sửa | `skills/sj96-work-pipeline/pipelines/test-run.md` | qc-engineer lăng kính giữ |
| sửa | `skills/sj96-work-pipeline/pipelines/ui-from-design.md` | qc-engineer |
| sửa | `skills/sj96-work-pipeline/pipelines/ux-design.md` | qc-engineer lăng kính giữ |

- **Cách làm:**
  1. Bảng Agent 5 dòng; brief ghi `5 agent`.
  2. Thay giao việc/pipeline hai tên cũ → `qc-engineer`.
- **Done khi:**
  - [ ] Ma trận khớp flow.conf hai chiều
- **Ngoài phạm vi:** steps/templates (T7); README (T9).
- **Rủi ro / giả định:** Không có.

### T7 — Cập nhật steps và template task
- **Mục tiêu:** Bước pipeline và template task phản ánh enum Agent mới.
- **Scenario:** TS-11
- **Input:** `flow.conf` (T2).
- **Phụ thuộc:** T2
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/steps/4-acceptance.md` | người làm qc-engineer |
| sửa | `skills/sj96-work-pipeline/steps/5-break-task.md` | cột Agent qc-engineer |
| sửa | `skills/sj96-work-pipeline/templates/task-breakdown.md` | idem |
| sửa | `skills/sj96-work-pipeline/reference/pipeline-check.md` | mô tả enum Agent |

- **Cách làm:**
  1. Cập nhật `4-acceptance`, `5-break-task`, `task-breakdown.md`, reference.
  2. Grep không còn giao `test-designer`/`automation-engineer` trong steps (trừ changelog lịch sử).
- **Done khi:**
  - [ ] `grep` steps/templates không còn tên agent cũ làm việc
- **Ngoài phạm vi:** conformance (T8).
- **Rủi ro / giả định:** Không có.

### T8 — Cập nhật conformance và setup fixture
- **Mục tiêu:** `conformance.sh` + test liên quan phản ánh 5 agent và case Agent FAIL.
- **Scenario:** TS-10, TS-13; sửa `plan_waves_snap`/`next_handoff` nếu còn FAIL phát sinh
- **Input:** T4/T5 đã merge; setup scripts hiện tại.
- **Phụ thuộc:** T4, T5
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | 5 agent; case Agent FAIL; setup 6→5 |
| sửa | `skills/sj96-work-pipeline/tests/process-pipelines.sh` | README/agent list |
| sửa | `skills/sj96-expert-review/roles/qc-manager.md` | agent làm việc = qc-engineer (lăng kính giữ) |
| sửa | `skills/sj96-housekeeping/SKILL.md` | qc-engineer viết acceptance |
| sửa | `skills/sj96-test-design/SKILL.md` | agent qc-engineer |
| sửa | `skills/sj96-expert-review/SKILL.md` | agent làm việc |
| sửa | `skills/sj96-expert-review/roles/ui-ux-engineer.md` | agent làm việc |
| sửa | `skills/sj96-workflow-setup/SKILL.md` | 5 agent |

- **Cách làm:**
  1. Đổi fixture 6→5 agent; `SETUP_NEW5`; setup_expect_5_home.
  2. Cập nhật orchestration/housekeeping/test-design refs trong test.
  3. Chạy `conformance.sh` đến PASS (hoặc ghi debt nếu `next_handoff` sh/ps còn lệch ngoài W6).
- **Done khi:**
  - [ ] `conformance.sh` PASS
- **Ngoài phạm vi:** VERSION/README (T9).
- **Rủi ro / giả định:** Case `next_handoff` có thể cần sửa riêng nếu FAIL không liên quan W6.

### T9 — Xóa agent cũ đồng bộ và phát hành patch
- **Mục tiêu:** Xoá nguồn agent cũ; đồng bộ generated + semver patch.
- **Scenario:** TS-02, TS-03, TS-11
- **Input:** flow/scope/conformance (T2,T3,T8); `qc-engineer.md` (T1).
- **Phụ thuộc:** T1, T2, T3, T8
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| xoá | `skills/sj96-workflow-setup/agents/test-designer.md` | xoá nguồn |
| xoá | `skills/sj96-workflow-setup/agents/automation-engineer.md` | xoá nguồn |
| sửa | `README.md` | bảng 5 agent |
| sửa | `CHANGELOG.md` | 0.0.7 W6 |
| sửa | `skills/sj96-workflow-setup/VERSION` | 0.0.7 |
| sửa | `skills/sj96-project-init/templates/AGENTS.md` | danh sách agent |
| sửa | `skills/sj96-workflow-setup/generated/cursor/qc-engineer.md` | agents-sync |
| sửa | `skills/sj96-workflow-setup/generated/codex/qc-engineer.toml` | agents-sync |
| sửa | `skills/sj96-workflow-setup/generated/opencode/qc-engineer.md` | agents-sync |
| sửa | `skills/sj96-workflow-setup/generated/copilot/qc-engineer.agent.md` | agents-sync |
| sửa | `skills/sj96-workflow-setup/generated/cursor/verifier.md` | agents-sync lint scope brief |

- **Cách làm:**
  1. Xoá hai file agent nguồn; cập nhật setup removed list.
  2. Chạy `agents-sync`; bump VERSION + CHANGELOG.
  3. Chạy TS-02, TS-03.
- **Done khi:**
  - [ ] TS-02, TS-03 PASS
- **Ngoài phạm vi:** Sửa logic pipeline-check (đã xong ở T4/T5).
- **Rủi ro / giả định:** Không chạy agents-sync trước khi flow/scope ổn.

### T10 — Lint `--scope task|full`
- **Mục tiêu:** Giảm tần suất chạy `conformance.sh` (~5 phút) khi verifier kiểm sau mỗi task.
- **Scenario:** TS-13 (phần lint hàng ngày)
- **Input:** User phản hồi lint/test quá thường xuyên 2026-12-08.
- **Phụ thuộc:** T8
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | `--scope task|full` |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | khớp sh |
| sửa | `skills/sj96-workflow-setup/agents/verifier.md` | hướng dẫn scope |
| sửa | `skills/sj96-work-pipeline/reference/pipeline-check.md` | mô tả scope |
| sửa | `docs/pipeline.conf` | comment task vs full |
| sửa | `AGENTS.md` | lint hàng ngày vs full |
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | bước `lint_task` + expect_not conformance |

- **Cách làm:** Mặc định `lint` bỏ `lint.conformance`; `s_lint` conformance giữ `--scope full`.
- **Done khi:** - [ ] `lint --scope task` không gọi conformance (smoke)
- **Ngoài phạm vi:** CI riêng (chưa mở).
- **Rủi ro / giả định:** Không có.

## Kết quả acceptance

**Lượt chạy:** 2026-12-08 · **Tổng:** 13/13 PASS (checklist + TS; Gauge N/A)

| ID | Kết quả | Bằng chứng |
|---|---|---|
| TS-01 | PASS | `agents/` 5 file; không test-designer/automation-engineer |
| TS-02 | PASS | `agents-sync --check` RESULT: PASS |
| TS-03 | PASS | generated mỗi tool 5 agent, có qc-engineer |
| TS-04 | PASS | `GUARD-SCOPE: PASS (202 case)` |
| TS-05 | PASS | grep flow.conf 0 tên cũ |
| TS-06 | PASS | conformance `next` Feature bước 4 |
| TS-07 | PASS | conformance `tasks_agent_column` |
| TS-08 | PASS | idem automation-engineer |
| TS-09 | PASS | `plan_waves_snap` PASS |
| TS-10 | PASS | `setup-upgrade-15-to-6` PASS |
| TS-11 | PASS | README 5 agent; AGENTS template |
| TS-12 | PASS | conformance `next` implementer task |
| TS-13 | PASS | `CONFORMANCE: PASS`; `lint --scope full` PASS |
| C-01 | PASS | `lint --scope full` |
| C-02 | PASS | không có |
| C-03 | PASS | conformance đầy đủ |
| C-04 | PASS | triển khai khớp analysis |
| C-10 | PASS | lượt này |
| C-11 | PASS | VERSION 0.0.7 |
| C-12 | PASS | `docs/work-plan.md` W6 Xong |