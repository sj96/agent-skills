# Parallel waves planning — Task breakdown

> Output feature: quy trình skill · Người dùng output: điều phối viên / analyst · DoD: [acceptance.md](acceptance.md)

## Cấu trúc base
```
skills/sj96-work-pipeline/
  templates/task-breakdown.md
  steps/5-break-task.md
  orchestration.md
  scripts/pipeline-check.{sh,ps1}
  tests/conformance.sh
  reference/pipeline-check.md
skills/sj96-expert-review/roles/tech-lead.md
docs/features/parallel-waves-planning/
```

## Tổng quan
| # | Task | Output chính | Scenario | Phụ thuộc | Agent | Review code | Kích thước | Trạng thái |
|---|---|---|---|---|---|---|---|---|
| T1 | Template + bước 5 | task-breakdown, 5-break-task | C-01 | — | implementer | Có | M | done |
| T2 | Orchestration + tech-lead T4 | orchestration.md, tech-lead.md | TS-01 | T1 | implementer | Không | S | done |
| T3 | verify plan waves snapshot | pipeline-check sh+ps1 | C-02 | T1 | implementer | Có | M | done |
| T4 | Conformance + reference | conformance.sh, pipeline-check.md | C-01 | T3 | implementer | Không | M | done |
| T5 | Hồ sơ feature + ví dụ W3 | docs/features/parallel-waves-planning | TS-01 | T1 | implementer | Không | S | done |

## Đợt triển khai (waves)

> Snapshot lúc lập kế hoạch (mọi task còn `todo`); sau triển khai giữ làm ví dụ — `verify plan` không so N khi không còn toàn `todo`.

**Snapshot:** 2026-12-07 · lệnh: `sh skills/sj96-work-pipeline/scripts/pipeline-check.sh waves docs/features/parallel-waves-planning`

**Tóm tắt:** 3 đợt · 5 task chưa xong · Giao ngay đợt 1: T1

| Đợt | Task (song song) | Agent | Ràng buộc file / ghi chú |
|---|---|---|---|
| 1 | T1 | implementer | template + bước 5 |
| 2 | T2, T3, T5 | implementer | file Output không trùng (T2/T3/T5 khác nhau) |
| 3 | T4 | implementer | sau T3 (conformance + reference) |

```text
Đợt 1: T1
Đợt 2: T2, T3, T5
  T4: chung file `skills/sj96-work-pipeline/tests/conformance.sh` với T4 đợt sau — không áp dụng ở đợt 2
Giao ngay: T1
```

*(Ghi chú: khi lập kế hoạch, T4 chỉ phụ thuộc T3; T5 chỉ T1 — waves máy xếp T2∥T3∥T5 đợt 2.)*

## Chi tiết task

### T1 — Template waves + bước 5 break task
- **Mục tiêu:** Analyst có section chuẩn và checklist chạy `waves`.
- **Scenario:** C-01
- **Input:** plan user
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/templates/task-breakdown.md` | mục `## Đợt triển khai (waves)` |
| sửa | `skills/sj96-work-pipeline/steps/5-break-task.md` | nguyên tắc tách ∥ + bắt buộc waves |

- **Cách làm:** theo plan attached
- **Done khi:**
  - [ ] nội dung khớp acceptance R1
- **Ngoài phạm vi:** đổi WAVES awk
- **Rủi ro / giả định:** Không có

### T2 — Orchestration batch + tech-lead T4
- **Mục tiêu:** Điều phối viên copy-paste brief batch.
- **Scenario:** TS-01
- **Input:** T1
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/orchestration.md` | mục Giao batch implementer |
| sửa | `skills/sj96-expert-review/roles/tech-lead.md` | T4 snapshot waves |

- **Done khi:** - [ ] review nội dung C-2
- **Ngoài phạm vi:** —
- **Rủi ro / giả định:** Không có

### T3 — check_waves_snapshot trong pipeline-check
- **Mục tiêu:** `verify --stage plan` fail-closed snapshot.
- **Scenario:** C-02
- **Input:** T1
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | `check_waves_snapshot` |
| sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | `Test-WavesSnapshot` |

- **Done khi:** - [ ] sh và ps1 cùng thông báo lỗi
- **Ngoài phạm vi:** —
- **Rủi ro / giả định:** Không có

### T4 — Conformance plan-waves-snapshot
- **Mục tiêu:** Test hai chiều snapshot.
- **Scenario:** C-01
- **Input:** T3
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | `plan_waves_snap` |
| sửa | `skills/sj96-work-pipeline/reference/pipeline-check.md` | dòng verify plan |

- **Done khi:** - [ ] `conformance.sh` bước PASS
- **Ngoài phạm vi:** —
- **Rủi ro / giả định:** Không có

### T5 — Hồ sơ feature
- **Mục tiêu:** Ví dụ W3 + hồ sơ feature này.
- **Scenario:** TS-01
- **Input:** T1
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| tạo | `docs/features/parallel-waves-planning/analysis.md` | phụ lục W3 |
| tạo | `docs/features/parallel-waves-planning/acceptance.md` | checklist |
| tạo | `docs/features/parallel-waves-planning/tasks.md` | waves mẫu |

- **Done khi:** - [ ] đủ file trong plan
- **Ngoài phạm vi:** —
- **Rủi ro / giả định:** Không có