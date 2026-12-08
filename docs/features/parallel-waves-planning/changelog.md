# Parallel waves planning — Changelog

| Ngày | Task | Thao tác | Đường dẫn | Thay đổi | Vì sao | Commit |
|---|---|---|---|---|---|---|
| 2026-12-07 | T1 | sửa | `skills/sj96-work-pipeline/templates/task-breakdown.md` | section waves | R1, user yêu cầu 2026-12-07 | |
| 2026-12-07 | T1 | sửa | `skills/sj96-work-pipeline/steps/5-break-task.md` | nguyên tắc ∥ + waves | R1 | |
| 2026-12-07 | T2 | sửa | `skills/sj96-work-pipeline/orchestration.md` | batch implementer | R3 | |
| 2026-12-07 | T2 | sửa | `skills/sj96-expert-review/roles/tech-lead.md` | T4 waves | R4 | |
| 2026-12-07 | T3 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | check_waves_snapshot | R2, C-02 | |
| 2026-12-07 | T3 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` | thông báo lỗi waves khớp ps1 | Phát sinh: conformance sh↔ps | |
| 2026-12-07 | T3 | sửa | `skills/sj96-work-pipeline/scripts/pipeline-check.ps1` | Test-WavesSnapshot | R2, C-02 | |
| 2026-12-07 | T4 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | plan_waves_snap | C-01 | |
| 2026-12-07 | T4 | sửa | `skills/sj96-work-pipeline/tests/conformance.sh` | tách plan_waves_snap_bad_n (expect PASS) | Phát sinh: RESULT cuối FAIL che PASS | |
| 2026-12-07 | T4 | sửa | `skills/sj96-work-pipeline/reference/pipeline-check.md` | verify plan | R2 | |
| 2026-12-07 | T5 | tạo | `docs/features/parallel-waves-planning/` | hồ sơ feature | R1, TS-01 | |
| 2026-12-07 | — | sửa | `docs/features/parallel-waves-planning/acceptance.md` | restart v2 DRAFT | Phát sinh: guard chặn FROZEN nhầm, user báo implementer treo | |
| 2026-12-08 | — | sửa | orchestration, 5-break-task, implementer, template | 1 implementer = 1 việc nhỏ, ∥ nhiều agent | user yêu cầu 2026-12-08 | |
| 2026-12-08 | — | sửa | `pipeline-check.sh`, `pipeline-check.ps1` | dòng `BATCH:` trên `waves` | user: thường chỉ 1 implementer chạy | |
| 2026-12-08 | — | sửa | `orchestration.md`, `5-break-task.md`, `reference/pipeline-check.md`, `conformance.sh` | checklist điều phối + expect BATCH | cùng | |