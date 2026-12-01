# Điều phối bằng agent

> Thuộc skill `sj96-work-pipeline` (khung chung ở `SKILL.md`). Đường dẫn `templates/`, `scripts/`, `pipelines/` tính từ thư mục skill.

Session chính là **điều phối viên**: chọn pipeline, giao việc cho agent theo vai trò, gộp kết quả, trình checkpoint, hỏi user, chạy `freeze`/`restart`/`cleanup`/`merge-changelog`, ghi `docs/debt.md` (từ mục "Debt:" trong báo cáo agent), làm Release. Agent làm phần việc của mình rồi trả báo cáo; **agent không hỏi user** (subagent không hỏi được) — câu hỏi đi qua điều phối viên. Điều phối viên không tự làm việc của một vai khi agent của vai đó có sẵn (trừ pipeline Thay đổi nhỏ).

## Agent

| Agent (skill `sj96-workflow-setup`, thư mục `agents/`) | Việc | Model (tầng) |
|---|---|---|
| `planner` | kế hoạch tổng `docs/work-plan.md`: hạng mục, thứ tự, phụ thuộc, song song, việc tiếp theo; pipeline Lập kế hoạch (phụ thuộc, rủi ro, `report.md`), chốt phạm vi Release | mạnh |
| `analyst` | bước 1–3 (ảnh hưởng, thiết kế base), 5 (break task); rà ngược khi fix loop / bắt đầu lại (sau `freeze`: chỉ trả đề xuất); pipeline Phân tích; Sự cố (giảm nhẹ, timeline, root cause); Lập kế hoạch (hạng mục, ước lượng) | mạnh |
| `test-designer` | bước 4 (acceptance, spec Gauge — sau bước 3); pipeline Thiết kế test; scenario nguồn khi Release của Automation | mạnh |
| `implementer` | bước 6 — một task code hoặc một lỗi mỗi lần | theo session |
| `automation-engineer` | task automation (step implementation, khám phá app); pipeline Automation | nhanh |
| `doc-writer` | task tài liệu; pipeline Tài liệu; postmortem (Sự cố), release notes (Release) trong `report.md`; runbook (Hạ tầng) | theo session |
| `verifier` | bước 7 — sau mỗi task và lượt chạy cuối; không sửa code; pipeline Kiểm thử (`report.md`), regression của Release | mạnh |
| `housekeeper` | pipeline Dọn dẹp (skill `sj96-housekeeping`): quét, xoá theo task đã duyệt | nhanh |
| `reviewer` | cổng **kế hoạch** (`reviews/reviewer-plan.md`) và cổng **hoàn thành** (`reviews/reviewer-done.md`) | mạnh |
| `solution-architect` | bước 3 — kiến trúc tổng thể (mục 6.4), ADR; review kế hoạch | mạnh |
| `technical-consultant` | phương án công nghệ, rủi ro; review kế hoạch; pipeline Spike | mạnh |
| `qc-manager` | review chiến lược test + acceptance | mạnh |
| `tech-lead` | review task breakdown; review code task lớn/chạm module lõi; pipeline Review (gộp `report.md`) | mạnh |
| `ui-ux-engineer` | 3.3–3.5 khi đổi UI (quan sát app thật); review trải nghiệm; trích token/trạng thái (UI từ thiết kế); pipeline Thiết kế UI/UX (ghi `docs/design/<slug>/`) | mạnh |
| `security-auditor` | pipeline Audit bảo mật (quét secret + CVE cục bộ, OWASP/ASVS, phân quyền → `report.md`); review bảo mật khi được giao (Review, Nâng cấp CVE) | mạnh |

Cột Model áp dụng cho Claude Code (và mức suy luận của Codex). Cursor: mọi agent `inherit` — model user chọn trong Cursor. OpenCode, Copilot: model của session, trừ khi user ghi vào `models.conf`.

## Giao việc theo pipeline

`∥` = chạy song song (giao trong cùng một lượt). `→` = chờ việc trước xong. ¹ khi `Đổi UI/UX: Có`. ² khi `Công nghệ mới: Có` hoặc mức ảnh hưởng Cao trở lên. ³ khi mức ảnh hưởng Cao trở lên. ⁴ chạy thật: agent chuẩn bị + chạy thử non-prod; **điều phối viên** chạy trên môi trường thật ngay sau khi user duyệt từng lần, ghi `prod-runs.md`.

| Pipeline | Phân tích (1–2) | Kiến trúc, acceptance, task (3–5) | Triển khai + kiểm (6–7) | Cổng xong |
|---|---|---|---|---|
| Feature | `analyst` ∥ `ui-ux-engineer`¹ ∥ `technical-consultant`² → `analyst` gộp | `solution-architect` (6.4) ∥ `analyst` (bước 3: bảng ảnh hưởng, mức ảnh hưởng, scenario hiện có bị ảnh hưởng) → `test-designer` (acceptance + spec) → `analyst` (base theo 6.4 + break task) | theo task: `implementer` / `automation-engineer` / `doc-writer`; mỗi task xong → `verifier` ∥ `tech-lead` (task lớn/lõi) | `verifier` lượt cuối → `reviewer` |
| Sửa lỗi | `analyst` (tiếp nhận, luồng lỗi mục 4) → `implementer` (unit test tái hiện, ghi `changelog/T1.md`) hoặc `test-designer` (scenario Gauge tái hiện) — không song song: cần luồng lỗi trước | `analyst` (root cause, bảng ảnh hưởng, mức ảnh hưởng) → `solution-architect`³ ∥ `test-designer` (scenario lỗi + regression) → `analyst` (task; test tái hiện nằm trong Output của `T1`) | `implementer` → `verifier` | `verifier` → `reviewer` |
| Refactor | `analyst` ∥ `technical-consultant`² | `solution-architect` (6.4) ∥ `analyst` (bước 3: bảng ảnh hưởng, mức ảnh hưởng) → `test-designer` (regression) → `analyst` (base + break task); task "test cho hành vi hiện tại" đứng đầu | như Feature | như Feature |
| Automation | `analyst` ∥ `automation-engineer` (khám phá, `exploration-*.md`) | `test-designer` (spec, expected nguyên gốc) → `analyst` (task theo màn/endpoint) | `automation-engineer` theo task; mobile: một thiết bị — một agent | `verifier` → `reviewer`; Release: `test-designer` cho scenario nguồn trỏ sang spec (nguồn là `acceptance.md` đã đóng băng của feature khác → không sửa, truy vết nằm ở `acceptance.md` của hồ sơ automation) |
| Thiết kế test | luôn mở hồ sơ `docs/features/test-<slug>/` (chứa `reviews/`); `analyst` (khi chưa có `analysis.md`) | `test-designer` (bảng độ phủ → scenario; chia theo module ∥ khi lớn — mỗi agent một file module + một dải TS-id riêng do điều phối viên cấp) | — | `qc-manager` (`reviews/qc-manager.md` trong hồ sơ) |
| Tài liệu | `analyst` (người đọc, nguồn) | `doc-writer` (dàn ý) → `test-designer` (acceptance: scenario review) → `analyst` (task theo mục) → `reviewer-plan` → `verify --stage plan` → checkpoint → `freeze` | `doc-writer` theo mục ∥ → `verifier` (lint, scenario review) | `reviewer` (`reviewer-done`; khuyến nghị thêm `solution-architect` cho ADR/kiến trúc — script không bắt) |
| Spike | `technical-consultant` (mỗi phương án một agent ∥ khi ≥ 3 phương án, mỗi agent một file `docs/spikes/<yyyymmdd>-<slug>/option-<n>.md`) ∥ `solution-architect` (câu hỏi kiến trúc, `…/solution-architect.md`) → điều phối viên gộp kết luận `docs/spikes/<yyyymmdd>-<slug>.md` | — | — | user |
| Dọn dẹp | `housekeeper` quét (chia theo nhóm ∥: code, dependency, asset, tài liệu/Gauge — mỗi nhóm một file `docs/housekeeping/<yyyymmdd>-report-<nhóm>.md`) → điều phối viên gộp → user duyệt danh sách (checkpoint 1) → điều phối viên ghi `-approved.txt` | `analyst` (analysis, mức ảnh hưởng) → `test-designer` (acceptance tối thiểu) → `analyst` (task theo nhóm) → `tech-lead` → `reviewer-plan` → `verify --stage plan` → checkpoint 2 → `freeze` | `housekeeper` xoá theo nhóm (mỗi nhóm một task), tuần tự (mỗi nhóm build + test) → `verifier` | `verifier` → `reviewer` (`reviewer-done`) |
| Nâng cấp | `analyst` (bảng phiên bản, breaking change từ changelog/migration guide/CVE) ∥ `technical-consultant` (đọc nguồn chính thức, rủi ro) | `solution-architect`³ (6.4) ∥ `analyst` (bước 3: bảng ảnh hưởng, mức ảnh hưởng) → `test-designer` (regression) → `analyst` (task theo từng major; task baseline đứng đầu) | `implementer` theo task → `verifier` ∥ `tech-lead` | `verifier` → `reviewer`; CVE gấp: như hotfix |
| Migration | `analyst` (số đếm, consumer, cửa sổ downtime) ∥ `technical-consultant`² | `solution-architect` (6.4, expand → migrate → contract) ∥ `analyst` (bước 3) → `test-designer` (đối soát, idempotent, rollback trên bản sao) → `analyst` (task theo pha) | `implementer` theo pha, chạy thử non-prod → `verifier` (lượt cuối trên bản sao) → điều phối viên chạy thật⁴ | `verifier` (`verify --stage done` kiểm `prod-runs.md`) → `reviewer` |
| Hạ tầng | `analyst` (hiện trạng bằng `plan`/cấu hình thật) ∥ `technical-consultant`² | `solution-architect` (6.4) ∥ `analyst` (bước 3) → `test-designer` (plan, smoke, rollback non-prod) → `analyst` (task) | `implementer` (IaC, `plan`/`apply` non-prod) ∥ `doc-writer` (runbook) → `verifier` → điều phối viên chạy thật⁴ | `verifier` (`verify --stage done` kiểm `prod-runs.md`) → `reviewer` |
| Gỡ tính năng | `analyst` (lượng dùng theo consumer, đường thay thế) ∥ `ui-ux-engineer`¹ | `solution-architect` (6.4) ∥ `analyst` (bước 3, lịch gỡ) → `test-designer` (410/thông báo, regression consumer, rollback flag) → `analyst` (task: thông báo → flag → xoá) | `implementer` (xoá: 2 bằng chứng) → `verifier` ∥ `tech-lead` | `verifier` → `reviewer` |
| Hiệu năng | `analyst` (mục tiêu số, baseline ≥ 3 lần) ∥ `technical-consultant`² | `solution-architect` (6.4, profiling → điểm nóng) ∥ `analyst` (bước 3) → `test-designer` (scenario đo + regression) → `analyst` (mỗi tối ưu một task) | `implementer` (đo sau mỗi task) → `verifier`; test tải chỉ khi user đồng ý | `verifier` (đo 3 lần) → `reviewer` |
| Sửa dữ liệu | `analyst` (truy vấn bản ghi sai + số đếm, root cause → `planner` thêm hạng mục Sửa lỗi) | `solution-architect`³ ∥ `analyst` (bước 3) → `test-designer` (dry-run, đối soát, idempotent, rollback trên bản sao) → `analyst` (task: script, đối soát, rollback) | `implementer` (script, chạy thử bản sao) → `verifier` → điều phối viên chạy thật⁴ (dry-run → ghi → đối soát, mỗi lần một câu duyệt) | `verifier` (`verify --stage done` kiểm `prod-runs.md`) → `reviewer` |
| UI từ thiết kế | `analyst` ∥ `ui-ux-engineer` (trích token, trạng thái, breakpoint từ Figma/ảnh/URL) → `analyst` gộp | `analyst` (bước 3: component có sẵn, bảng ảnh hưởng) → `test-designer` (so screenshot theo ngưỡng, trạng thái trống/đang tải/lỗi, responsive, a11y) → `analyst` (task theo màn) | `implementer` / `automation-engineer` (snapshot test) → `verifier` ∥ `ui-ux-engineer` (kết quả trên thiết bị) | `verifier` → `reviewer` |
| Thiết kế UI/UX | `analyst` ∥ `ui-ux-engineer` (quan sát app thật) → `analyst` gộp | `ui-ux-engineer` (màn × trạng thái, token) → `test-designer` (scenario review thử prototype) → `analyst` (task theo luồng/màn) | `ui-ux-engineer` (`docs/design/<slug>/spec.md` + `prototype/index.html`; ghi `changelog/T<n>.md` của task) → `verifier` (mở prototype, scenario review) | `verifier` → `reviewer`; review kế hoạch: phiên `ui-ux-engineer` khác phiên thiết kế ∥ `tech-lead` (khả thi khi triển khai) ∥ `qc-manager` (kiểm thử được) |
| Thay đổi nhỏ | session chính làm trực tiếp, không agent | | | |

**Pipeline báo cáo (loại B)** — không acceptance/`freeze`; hồ sơ nhẹ (`analysis.md` mục 1–3, `report.md`), cổng `reviewer-done` → `pipeline-check verify <feature> --stage report`:

| Pipeline | Thu thập / điều tra | Viết `report.md` | Cổng xong |
|---|---|---|---|
| Sự cố | `analyst` (đề xuất giảm nhẹ → user duyệt từng biện pháp → điều phối viên thực hiện; rồi timeline, giả thuyết → kiểm, root cause) | `doc-writer` (postmortem không đổ lỗi; Action items → `planner` thêm hạng mục Sửa lỗi/Sửa dữ liệu) | `reviewer` → user |
| Release | `planner` (chốt phạm vi: hạng mục `Xong`) → `verifier` ∥ `automation-engineer` (regression tổng trên build ứng viên) | `verifier` (Regression) → `doc-writer` (release notes, phần còn lại); điều phối viên: Go/No-go của user, triển khai + theo dõi + rollback⁴ (`prod-runs.md`) | `reviewer` (`--stage report` kiểm `prod-runs.md`) |
| Phân tích | `analyst` ∥ `ui-ux-engineer`¹ ∥ `technical-consultant`² → `solution-architect` (6.4 khi chạm kiến trúc) | — (`analysis.md` đủ mục 1–13 của `analyst` là đầu ra) | `reviewer` |
| Review | điều phối viên chốt phạm vi PR/branch + vai → `tech-lead` ∥ `qc-manager` / `solution-architect` / `ui-ux-engineer` / `security-auditor` theo phạm vi (mỗi vai `reviews/<vai>.md`) | `tech-lead` (gộp, Kết luận) | `reviewer` → user xác nhận → điều phối viên đăng comment lên PR |
| Kiểm thử | điều phối viên chốt build + bộ scenario → `verifier` ∥ `automation-engineer` (mỗi thiết bị một agent) | `verifier` (Severity × Area, lỗi → `planner` thêm hạng mục Sửa lỗi) | `reviewer` |
| Audit bảo mật | `security-auditor` (quét secret + CVE cục bộ ∥ đọc code theo rủi ro + phân quyền; S1 → báo ngay) | `security-auditor` | `reviewer` |
| Lập kế hoạch | `analyst` (hạng mục, ước lượng có căn cứ) ∥ `technical-consultant` (khi cần spike) → `planner` (phụ thuộc, rủi ro) | `planner` (+ `analyst`) → user duyệt → `planner` cập nhật `docs/work-plan.md` | `reviewer` |

Review kế hoạch (mọi pipeline có acceptance): mọi chuyên gia bắt buộc **∥** → sửa S1/S2 theo chủ file **∥** (S2 muốn để lại → xin user chấp nhận **trước** `reviewer-plan`, gộp với câu hỏi khác một lượt) → review lại **chỉ** vai có phát hiện → `reviewer` (`reviewer-plan`) → `verify --stage plan` → checkpoint 2 → `freeze`. Phản hồi của user ở checkpoint làm đổi file kế hoạch → chủ file sửa → `reviewer` soát lại phần đổi (cập nhật `reviewer-plan`; vai chuyên gia có phần bị đổi soát lại) → `verify --stage plan` → `freeze` — `reviewer-plan` cũ hơn file kế hoạch thì `freeze` FAIL. `planner` được gọi khi nhận việc (∥ với phân tích), sau mỗi checkpoint/cổng, khi bị chặn, khi xong.

## Song song

1. **Giao mọi việc sẵn sàng cùng lúc, không giới hạn số agent** — nhiều lời gọi agent trong **một** tin nhắn (Claude Code: nhiều tool call `Agent`; chạy nền khi điều phối viên còn việc khác). Không gọi từng agent rồi ngồi chờ khi việc kế tiếp không phụ thuộc nó.
2. **Chỉ chờ đúng thứ cần:** việc bắt đầu ngay khi phụ thuộc của nó xong, không chờ cả đợt/cả giai đoạn.
3. **Tài nguyên độc quyền chạy lần lượt:** một thiết bị mobile — một agent; tài khoản/dữ liệu test dùng chung không cô lập được — một agent. Còn lại không xếp hàng.
4. **Mỗi file một chủ khi chạy song song:**

| File | Ai ghi |
|---|---|
| `changelog/T<n>.md` | agent làm task T<n> — **không** ghi `changelog.md`; điều phối viên chạy `merge-changelog` trước lượt chạy cuối (`verify --stage done` báo nếu còn file chưa gộp) |
| `analysis.md` | `analyst`; mục 6.4 — `solution-architect` (chạy song song với analyst bước 3: chỉ sửa mục 6.4). Sau `freeze`: điều phối viên (analyst rà ngược chỉ trả đề xuất) |
| `tasks.md` | `analyst` (bước 5, trước `freeze`); sau `freeze`: điều phối viên (trạng thái, lịch sử lỗi, mục Phát sinh từ báo cáo agent, đề xuất rà ngược của `analyst`) và `verifier` lượt cuối (Kết quả acceptance — chạy một mình) |
| `docs/debt.md` | điều phối viên — agent trả mục "Debt:" (vị trí, rule, mức, xử lý, hạn đề xuất) trong báo cáo, không tự ghi |
| `reviews/<vai>.md` | chuyên gia của vai đó |
| `docs/work-plan.md` | `planner` |
| `report.md` (loại B) | theo pipeline: Sự cố — `analyst` (Timeline, Root cause) rồi `doc-writer` (postmortem); Release — `verifier` (Regression) rồi `doc-writer`; Review — `tech-lead`; Kiểm thử — `verifier`; Audit bảo mật — `security-auditor`; Lập kế hoạch — `analyst` rồi `planner`; hai agent không ghi cùng lúc; Go/No-go và câu duyệt: điều phối viên |
| `prod-runs.md` | **chỉ điều phối viên** (không agent nào có quyền) — một dòng mỗi lần chạy trên môi trường thật, ngay sau khi user duyệt lần đó |
| `docs/design/<slug>/` | `ui-ux-engineer` (`spec.md`, `prototype/`, wireframe) |
| `docs/spikes/<yyyymmdd>-<slug>/option-<n>.md` (hoặc `<vai>.md`) | agent spike được giao file đó; file kết luận `docs/spikes/<yyyymmdd>-<slug>.md`: điều phối viên |
| `docs/housekeeping/<yyyymmdd>-report-<nhóm>.md` | `housekeeper` quét nhóm đó; bản gộp `<yyyymmdd>-report.md` và `-approved.txt`: điều phối viên |
| `test-scenarios.md` khi chia ∥ (Thiết kế test) | mỗi `test-designer` một file module, một dải TS-id do điều phối viên cấp |
| file trong bảng Output của task | agent làm task đó; hai task chung file không chạy cùng lúc (`waves` xếp đợt sau) |

**Đồ thị trước triển khai (Feature; pipeline khác lấy phần tương ứng theo bảng trên):**

```text
nhận việc ─┬─ planner
           ├─ analyst (1–2) ─────────────┐
           ├─ ui-ux-engineer¹ (3.3–3.5) ─┼─→ analyst gộp → checkpoint 1
           └─ technical-consultant² ─────┘
checkpoint 1 ─┬─ solution-architect (6.4) ──────────────────────────────────────────────────────┬─→ analyst (base theo 6.4 + break task)
              └─ analyst (3: bảng ảnh hưởng, mức ảnh hưởng) → test-designer (acceptance + spec) ┘
              6.4 = Cần thiết kế lại → dừng nhánh, planner thêm refactor tiền đề
break task ─→ chuyên gia ∥ → sửa ∥ (S2 để lại → user chấp nhận) → reviewer-plan → verify --stage plan → checkpoint 2 → freeze
checkpoint 2 có phản hồi đổi file kế hoạch → chủ file sửa → reviewer-plan cập nhật (soát phần đổi) → verify --stage plan → freeze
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
    agent báo "dừng fix loop" → `blocked (…)`, analyst rà ngược (chỉ trả đề xuất; điều phối viên ghi tasks.md/analysis.md); task khác vẫn chạy
hết task → merge-changelog → verifier lượt cuối (verify --stage done: chỉ còn lỗi thiếu reviewer-done) → reviewer-done → điều phối viên chạy lại verify --stage done → Release
```

`waves` dựa vào cột `Phụ thuộc` và bảng Output (đường dẫn trong backtick) của từng task: task `blocked` và mọi task phụ thuộc nó được liệt kê riêng, không chặn phần còn lại. Task chung file với task đang chạy → đợt sau (không chạy cùng lúc).

Kiểm sau một task khi task khác đang chạy: `verifier` chỉ tính lỗi lint/unit test thuộc file của task đó (bảng Output); lỗi ở file của task khác ghi "ngoài task" — lượt chạy cuối bắt tất cả.

**Chỉ quay về user khi:** agent có câu hỏi; duyệt từng lần chạy trên môi trường thật (Migration, Hạ tầng, Sửa dữ liệu, Release, giảm nhẹ Sự cố — không gộp); rủi ro S2 cần user chấp nhận (trước `reviewer-plan`, gộp với câu hỏi checkpoint); BLOCKED (môi trường, thiết bị, quyền) mà không còn task nào chạy được; vi phạm S1; phát sinh làm tăng phạm vi; lỗi thiết kế hoặc scenario không thể đạt; chọn thiết bị khi có nhiều thiết bị; xong.

## Review kế hoạch bắt buộc

Theo `analysis.md` mục 2 (`Pipeline`, `Đổi UI/UX`, `Công nghệ mới`) và mức ảnh hưởng mục 7; script tính danh sách và kiểm. Mức ảnh hưởng hệ thống (mục 7) bắt buộc với Sửa lỗi, Refactor, Nâng cấp, Migration, Hạ tầng, Gỡ tính năng, Sửa dữ liệu:

| Điều kiện | Chuyên gia |
|---|---|
| Pipeline Feature, Refactor | `solution-architect`, `tech-lead`, `qc-manager` |
| Pipeline Sửa lỗi | `tech-lead`, `qc-manager` (+ `solution-architect` khi mức ảnh hưởng Cao trở lên) |
| Pipeline Automation | `tech-lead`, `qc-manager` |
| Pipeline Thiết kế test | `qc-manager` |
| Pipeline Dọn dẹp | `tech-lead` |
| Pipeline Tài liệu | — (khuyến nghị `solution-architect` khi tài liệu kiến trúc/ADR — script không bắt) |
| Pipeline Nâng cấp | `tech-lead`, `qc-manager`, `technical-consultant` (+ `solution-architect` khi mức ảnh hưởng Cao trở lên) |
| Pipeline Migration | `solution-architect`, `tech-lead`, `qc-manager` |
| Pipeline Hạ tầng | `tech-lead`, `solution-architect` |
| Pipeline Gỡ tính năng | `solution-architect`, `tech-lead`, `qc-manager` |
| Pipeline Hiệu năng | `tech-lead`, `solution-architect`, `qc-manager` |
| Pipeline Sửa dữ liệu | `tech-lead`, `qc-manager` |
| Pipeline UI từ thiết kế | `ui-ux-engineer`, `tech-lead`, `qc-manager` |
| Pipeline Thiết kế UI/UX | `ui-ux-engineer`, `tech-lead`, `qc-manager` |
| Pipeline loại B (Sự cố, Release, Phân tích, Review, Kiểm thử, Audit bảo mật, Lập kế hoạch) | — không review kế hoạch; chỉ cổng `reviewer-done` (mới hơn `report.md` / `analysis.md`) |
| `Đổi UI/UX: Có` | + `ui-ux-engineer` |
| `Công nghệ mới: Có` hoặc mức ảnh hưởng Cao trở lên | + `technical-consultant` |
| Mọi pipeline có acceptance | + `reviewer` (`reviewer-plan`, rồi `reviewer-done` trước khi báo xong) |

File review theo `templates/review.md`; review là sản phẩm quy trình, không ghi changelog của feature. S2 chỉ được để lại khi user chấp nhận (`Chấp nhận — user đồng ý <ngày>`) — hỏi trước `reviewer-plan`; S1 luôn phải xử lý.

## Phạm vi (đọc gì, sửa gì)

`scope.conf` cạnh file này là nguồn duy nhất: project chia thành vùng (`analysis`, `plan`, `acceptance`, `spec`, `automation`, `code`, `docs`, `report`, `prodrun`, `design`, `locked`, `secret`...), mỗi agent có danh sách vùng được đọc và được sửa. Claude Code: hook `scripts/guard-scope.sh` trong frontmatter từng agent chặn trước khi tool chạy (Read/Grep/Edit/Write/Bash/PowerShell — kể cả lệnh shell ghi file, `pipeline-check freeze|restart|cleanup`, `git commit|push|reset|checkout|clean`). Công cụ khác: bảng phạm vi nằm trong thân agent (mục "Phạm vi", do `agents-sync` sinh), agent tự tuân thủ — điều phối viên so file agent báo đã đổi với vùng được sửa.

- Agent bị chặn → trả về điều phối viên (file nào, vì sao). Điều phối viên giao cho agent có quyền, tự làm phần thuộc quyền điều phối, hoặc hỏi user — **không** nới `scope.conf` để cho qua; đổi phạm vi là quyết định của user.
- Không agent nào sửa: `locked` (quy ước, `pipeline.conf`, lint config đóng băng, `freeze.ini`, acceptance cũ), `core`, `approval`, `secret`, `CHANGELOG.md` gốc, `docs/knowledge/`, `docs/debt.md`, `prod-runs.md` — điều phối viên làm (lint config/quy ước: khi user đồng ý).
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
