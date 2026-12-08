# Agent rules

Áp dụng cho mọi coding agent trong repo **bộ skill** `sj96/agent-skills`. Chi tiết nằm trong skill — **chỉ đọc phần liên quan**, không đọc lại luật đã có trong `pipeline-check` / hook.

## Ngôn ngữ

Trao đổi và tài liệu: tiếng Việt; thuật ngữ kỹ thuật, API, field, biến: tiếng Anh. Nói **test scenario**, không "test case".

## Luồng việc

| Việc | Đọc |
|---|---|
| Chọn pipeline, checkpoint, điều phối | `sj96-work-pipeline/SKILL.md`, `orchestration.md` |
| Project mới / thiếu `docs/pipeline.conf` | `sj96-project-init` |
| Agent theo vai (5 agent) | `sj96-workflow-setup/agents/` + `agents/_shared.md` |
| Review lăng kính / cổng | `sj96-expert-review` + `roles/<ID>.md` |
| Thiết kế test / Gauge / unit test | `sj96-test-design`, `sj96-gauge-automation`, `sj96-unit-testing` |
| Lesson khi lỗi / phân tích | `sj96-shared-knowledge` (grep `index.md`) |

**Không tự giả định** — thiếu nguồn → hỏi user qua điều phối viên, 2–4 phương án (khuyến nghị đầu).

## Ép buộc bằng máy (không lặp lại trong prompt)

- Format, import, conventions, spec Gauge, verify stage, freeze hash → `pipeline-check lint` / `verify` / `fix`
- Sửa acceptance/spec đã đóng băng → hook `guard-acceptance`
- Phạm vi file/agent → hook `guard-scope` + `scope.conf`
- Đồng bộ agent, flow, phạm vi sinh → `agents-sync` + `conformance.sh`
- Mức vi phạm S1–S4 → `sj96-project-init/standards/severity.md`
- **File kế hoạch** (analysis, acceptance, spec bước 4, ADR, reviews) — không ghi changelog feature; Thiết kế test → `CHANGELOG.md` project

Chỉ báo **xong** khi `verify --stage done` PASS trên phiên bản cuối; BLOCKED ≠ PASS. Scenario không đạt → `restart`, không vá spec cho qua.

## Bảo trì repo bộ skill

- Skill: `skills/sj96-<tên>/`. Agent nguồn: `sj96-workflow-setup/agents/`; `generated/` chỉ qua `agents-sync`.
- Sửa script: cả `.ps1` và `.sh` (`.ps1` UTF-8 BOM); rồi `sh skills/sj96-work-pipeline/tests/conformance.sh`.
- Mọi thay đổi: `CHANGELOG.md`; `VERSION` = mục mới nhất. Commit/push/release chỉ khi user yêu cầu.
- Hàng ngày: `pipeline-check lint --project .` (scope **task**); trước push / sau sửa pipeline: `--scope full` hoặc `conformance.sh`.