# Điều phối bằng agent

> Thuộc skill `sj96-work-pipeline` (khung chung ở `SKILL.md`). Đường dẫn `templates/`, `scripts/`, `pipelines/` tính từ thư mục skill.

Session chính là **điều phối viên**: chọn pipeline, chạy `pipeline-check next <feature>` để biết việc kế tiếp, giao cho **một trong 5 agent** (hoặc tự làm khi `next` trả `điều phối viên`), gộp kết quả, trình checkpoint, hỏi user, chạy `freeze`/`restart`/`cleanup`/`merge-changelog`, ghi `docs/debt.md` (từ mục "Debt:" trong báo cáo agent), ghi `docs/features/<slug>/checkpoints.md` ngay sau mỗi checkpoint giữa chừng user duyệt và sau mỗi cổng điều phối viên làm (`chay-that`, `build`, `dang`, `changelog-project`, `don`, `release` — chỉ **thêm** dòng cuối bảng, không sửa dòng cũ), làm Release. Agent làm phần việc của mình rồi trả báo cáo; **agent không hỏi user** — câu hỏi đi qua điều phối viên. Điều phối viên không tự làm việc của một agent khi công cụ có agent đó (trừ pipeline Thay đổi nhỏ và các cổng ghi `điều phối viên` trong `flow.conf`).

## Agent

Chỉ **5 agent** làm việc (file `skills/sj96-workflow-setup/agents/`). Review chuyên gia và cổng kế hoạch/hoàn thành do **`reviewer`** với tham số **lăng kính** (playbook `skills/sj96-expert-review/roles/<ID>.md`, ID giữ tên cũ). **Cấm** giao việc sản xuất cho agent ngoài 5 tên trên khi công cụ đã cài bộ skill (kể cả subagent chung không có brief vai).

| Agent | Việc chính | Model (tầng) |
|---|---|---|
| `analyst` | Phân tích, bước 3 (6.4 + ADR + bảng ảnh hưởng + mức ảnh hưởng + scenario bị ảnh hưởng **một lượt**), break task; kế hoạch tổng `docs/work-plan.md` (chỉ phiên được giao trong brief); pipeline Phân tích, Lập kế hoạch, Spike; quét dọn dẹp, trích token UI, so phương án công nghệ; Sự cố (điều tra, timeline, root cause); thêm hạng mục từ báo cáo loại B | mạnh |
| `qc-engineer` | Acceptance, spec Gauge, pipeline Thiết kế test; task automation (step Gauge, khám phá app); scenario nguồn khi Release của Automation | mạnh / nhanh (theo bước) |
| `implementer` | Một việc nhỏ / lượt (một `T<n>` hoặc một lỗi); throughput = nhiều implementer ∥ cùng đợt | theo session |
| `verifier` | Kiểm sau mỗi task và lượt chạy cuối; không sửa code sản phẩm; pipeline Kiểm thử (`report.md`) | mạnh |
| `reviewer` | Cổng **kế hoạch** / **hoàn thành**; mọi review chuyên gia và báo cáo Review/Audit (lăng kính qua brief); quét cục bộ Audit bảo mật | mạnh |

Cột Model áp dụng cho Claude Code (và mức suy luận Codex). Cursor: agent `inherit`. OpenCode, Copilot: model session, trừ khi `models.conf` ghi khác.

## Giao việc theo pipeline

`∥` = song song (giao cùng lượt). `→` = chờ xong. ¹ `Đổi UI/UX: Có`. ² `Công nghệ mới: Có` hoặc so phương án song song. ³ mức ảnh hưởng Cao trở lên (lăng kính bổ sung / mỗi lăng kính một phiên — BR-3). ⁴ chạy thật: agent chuẩn bị non-prod; **điều phối viên** chạy môi trường thật sau khi user duyệt từng lần, ghi `prod-runs.md` và dòng `checkpoints.md` tương ứng.

| Pipeline | Phân tích (1–2) | Acceptance + task (3–5) | Triển khai + kiểm (6–7) | Cổng xong |
|---|---|---|---|---|
| **Khởi tạo** | điều phối viên (`sj96-project-init`) | `analyst` chỉ khi quét gap → `docs/init-gap-report.md` | — | có `docs/pipeline.conf` |
| Feature | `analyst` ∥ `so-phuong-an`² → gộp | `analyst` (3, một lượt) → `qc-engineer` → `analyst` (5) | task: `implementer` / `qc-engineer`; mỗi task xong → `verifier` ∥ `reviewer` · lăng kính `tech-lead` khi `Review code: Có` | `verifier` lượt cuối → `reviewer` |
| Sửa lỗi | `analyst` → `implementer` hoặc `qc-engineer` (tái hiện, không ∥ tiếp nhận) | `analyst` (root cause + phạm vi) → `qc-engineer` → `analyst` (task; T1 = test tái hiện) → `reviewer` → `reviewer-plan` → `verify --stage plan` → `freeze` | task: `implementer` / `qc-engineer`; mỗi task → `verifier` ∥ `reviewer` · lăng kính `tech-lead` khi task lớn/lõi | `verifier` → `reviewer` |
| Refactor | `analyst` ∥ `so-phuong-an`² | `analyst` (3, một lượt) → `qc-engineer` → `analyst` (5) → `reviewer` → `reviewer-plan` → `verify --stage plan` → `freeze` | task: `implementer` / `qc-engineer`; mỗi task → `verifier` ∥ `reviewer` · lăng kính `tech-lead` khi `Review code: Có` | `verifier` lượt cuối → `reviewer` |
| Automation | `analyst` ∥ `qc-engineer` (khám phá) | `qc-engineer` → `analyst` (task) | `implementer` / `qc-engineer`; mobile: một thiết bị — một agent | `verifier` → `reviewer` |
| Thiết kế test | hồ sơ `docs/features/test-<slug>/`; `analyst` nếu chưa có `analysis.md` | `qc-engineer` (chia ∥ theo module, mỗi agent một file + dải TS-id) | — | `reviewer` · lăng kính `qc-manager` |
| Tài liệu | `analyst` | `implementer` (dàn ý) → `qc-engineer` (acceptance review) → `analyst` (task) → `reviewer` → `reviewer-plan` → `verify --stage plan` → `freeze` | `implementer` → `verifier` ∥ `reviewer` · lăng kính `tech-lead` khi `Review code: Có` | `verifier` → `reviewer` |
| Spike | `analyst` (mỗi phương án một phiên ∥, `option-<n>.md`; câu hỏi kiến trúc — file `docs/spikes/.../solution-architect.md`) → điều phối viên gộp | — | — | user |
| Dọn dẹp | `analyst` quét (nhóm ∥, `report-<nhóm>.md`) → điều phối viên gộp → user duyệt → `-approved.txt` | `analyst` → `qc-engineer` → `analyst` (task) → `reviewer` → `reviewer-plan` → `verify --stage plan` → `freeze` | task: `implementer` / `qc-engineer` xoá theo nhóm; mỗi task → `verifier` ∥ `reviewer` · lăng kính `tech-lead` khi `Review code: Có` | `verifier` → `reviewer` |
| Nâng cấp | `analyst` ∥ đọc nguồn chính thức | `analyst` (3, một lượt) → `qc-engineer` → `analyst` (5) → `reviewer` → `reviewer-plan` → `verify --stage plan` → `freeze` | task: `implementer` / `qc-engineer`; mỗi task → `verifier` ∥ `reviewer` · lăng kính `tech-lead` khi `Review code: Có` | `verifier` → `reviewer` |
| Migration | `analyst` | `analyst` (3, một lượt) → `qc-engineer` → `analyst` (5) → `reviewer` → `reviewer-plan` → `verify --stage plan` → `freeze` | task: `implementer` / `qc-engineer`; `implementer` chạy thử → `verifier` → điều phối viên chạy thật⁴ | `verifier` → `reviewer` |
| Hạ tầng | `analyst` | `analyst` (3, một lượt) → `qc-engineer` → `analyst` (5) → `reviewer` → `reviewer-plan` → `verify --stage plan` → `freeze` | task: `implementer` / `qc-engineer` (IaC ∥ runbook) → `verifier` → chạy thật⁴ | `verifier` → `reviewer` |
| Gỡ tính năng | `analyst` ∥ quan sát UX¹ | `analyst` (3, một lượt) → `qc-engineer` → `analyst` (5) → `reviewer` → `reviewer-plan` → `verify --stage plan` → `freeze` | task: `implementer` / `qc-engineer`; mỗi task → `verifier` ∥ `reviewer` · lăng kính `tech-lead` khi `Review code: Có` | `verifier` → `reviewer` |
| Hiệu năng | `analyst` (baseline) | `analyst` (3, một lượt) → `qc-engineer` → `analyst` (5) → `reviewer` → `reviewer-plan` → `verify --stage plan` → `freeze` | task: `implementer` / `qc-engineer`; mỗi task → `verifier` ∥ `reviewer` · lăng kính `tech-lead` khi `Review code: Có` | `verifier` → `reviewer` |
| Sửa dữ liệu | `analyst` (+ `analyst` thêm hạng mục Sửa lỗi vào kế hoạch) | `analyst` (3, một lượt)³ → `qc-engineer` → `analyst` (5) → `reviewer` → `reviewer-plan` → `verify --stage plan` → `freeze` | task: `implementer` / `qc-engineer`; `implementer` → `verifier` → chạy thật⁴ | `verifier` → `reviewer` |
| UI từ thiết kế | `analyst` ∥ `analyst` (trích token) | `analyst` (bước 3) → `qc-engineer` → `analyst` | `implementer` / `qc-engineer` → `verifier` ∥ `reviewer` · lăng kính `ui-ux-engineer` | `verifier` → `reviewer` |
| Thiết kế UI/UX | `analyst` ∥ quan sát app¹ | `analyst` (màn × trạng thái) → `qc-engineer` → `analyst` | `implementer` (`spec` + prototype) → `verifier` | `verifier` → `reviewer` |
| Thay đổi nhỏ | session chính làm trực tiếp | | | |

**Pipeline báo cáo (loại B)** — `analysis.md` mục 1–3 + `report.md`; cổng `reviewer-done` → `verify --stage report`:

| Pipeline | Thu thập / điều tra | Viết `report.md` | Cổng xong |
|---|---|---|---|
| Sự cố | `analyst` (giảm nhẹ → user; timeline, root cause) | `analyst` (Timeline, Root cause) → `implementer` (postmortem) | `reviewer` → user |
| Release | `analyst` (chốt phạm vi `Xong`) → `verifier` ∥ `qc-engineer` (regression) | `verifier` (Regression) → `implementer` (release notes); điều phối viên Go/No-go, triển khai⁴ | `reviewer` |
| Phân tích | `analyst` ∥ quan sát¹ ∥ so phương án² → `analyst` (6.4 khi cần) | — (`analysis.md` đủ mục 1–13) | `reviewer` |
| Review | `analyst` (1–3) ∥ điều phối viên chốt phạm vi → `reviewer` · lăng kính theo phạm vi ∥ | `reviewer` · lăng kính `tech-lead` (gộp, Kết luận) | `reviewer` → user xác nhận comment → điều phối viên đăng PR |
| Kiểm thử | `analyst` (1–3) → điều phối viên chốt build → `verifier` ∥ `qc-engineer` | `verifier` (Severity × Area); `analyst` (kế hoạch tổng khi brief) | `reviewer` |
| Audit bảo mật | `analyst` (1–3) → `reviewer` · lăng kính `security-auditor` (quét ∥ đọc code; S1 → báo ngay) | `reviewer` · lăng kính `security-auditor`; `analyst` (kế hoạch tổng) | `reviewer` |
| Lập kế hoạch | `analyst` (hạng mục, ước lượng) ∥ spike khi cần | `analyst` (toàn bộ `report.md`) → user duyệt → cập nhật `docs/work-plan.md` | `reviewer` |

Ma trận trên khớp **hai chiều** với `flow.conf` (người làm ∈ 5 agent; lăng kính không tính vào tập agent làm việc của pipeline).

Review kế hoạch (pipeline có acceptance): mọi lăng kính bắt buộc **∥** (một phiên `reviewer` khi mức < Cao; mỗi lăng kính một phiên ∥ khi ≥ Cao) → sửa S1/S2 theo chủ file **∥** (S2 để lại → user chấp nhận **trước** `reviewer-plan`) → review lại **chỉ** lăng kính có phát hiện → `reviewer` (`reviewer-plan`) → `verify --stage plan` → checkpoint 2 → `freeze`. phản hồi user ở checkpoint đổi file kế hoạch → chủ file sửa → `reviewer` soát (`reviewer-plan` cập nhật) → `verify --stage plan` → `freeze` — `reviewer-plan` cũ hơn file kế hoạch thì `freeze` FAIL. **`analyst`** cập nhật `docs/work-plan.md` khi brief có "kế hoạch tổng" (sau checkpoint/cổng, bị chặn, xong hạng mục).

## Song song

**Nguyên tắc triển khai:** **một `implementer` = một việc nhỏ (một `T<n>`)** — không gom nhiều file/thay đổi lớn vào một lượt. **Tối ưu thời gian** bằng **nhiều implementer** cùng đợt (`Giao ngay:` / `waves`), không bằng một implementer làm dài. `analyst` tách kế hoạch đủ nhỏ; điều phối viên spawn đủ số agent trong đợt.

1. **Giao mọi việc `next` in cùng lúc** — nhiều lời gọi agent trong một tin nhắn; không chờ tuần tự khi không phụ thuộc.
2. **Chỉ chờ đúng phụ thuộc:** `waves` + `next` quyết đợt task sau `freeze`.
3. **Tài nguyên độc quyền:** một thiết bị mobile — một agent; tài khoản/dữ liệu test chung — một agent.
4. **Mỗi file một chủ khi ∥:**

| File | Ai ghi |
|---|---|
| `changelog/T<n>.md` | agent task T<n>; điều phối viên `merge-changelog` trước lượt cuối |
| `analysis.md` | `analyst` (6.4 trong cùng lượt bước 3); sau `freeze`: điều phối viên (analyst rà ngược chỉ đề xuất) |
| `tasks.md` | `analyst` (bước 5); sau `freeze`: điều phối viên + `verifier` (Kết quả acceptance) |
| `docs/debt.md` | điều phối viên — agent trả "Debt:" trong báo cáo |
| `reviews/<ID>.md` | `reviewer` (lăng kính `<ID>`) |
| `reviews/reviewer-plan.md`, `reviewer-done.md` | `reviewer` |
| `docs/work-plan.md` | `analyst` (chỉ phiên được giao kế hoạch tổng) |
| `docs/features/<slug>/checkpoints.md` | **chỉ điều phối viên** — thêm dòng cuối sau mỗi duyệt (R32) |
| `report.md` (loại B) | Sự cố: `analyst` rồi `implementer`; Release: `verifier` rồi `implementer`; Review/Audit: `reviewer`; Kiểm thử: `verifier`; Lập kế hoạch: `analyst` |
| `prod-runs.md` | **chỉ điều phối viên** |
| `docs/design/<slug>/` | `implementer` |
| `docs/spikes/.../option-<n>.md`, `docs/spikes/.../solution-architect.md` | `analyst` (spike); kết luận gộp: điều phối viên |
| `docs/housekeeping/<yyyymmdd>-report-<nhóm>.md` | `analyst` (quét); `-approved.txt` + gộp: điều phối viên |
| `handoff/*.md` | agent chủ bước (5 agent) |
| Output của task | agent task đó; `waves` tách task chung file |

**Đồ thị trước triển khai (Feature; `Đổi UI/UX: Không`, `Công nghệ mới: Không`, mức < Cao):**

```text
nhận việc ─ analyst (1–2) ─────────────────────────────→ checkpoint 1
checkpoint 1 ─ analyst (3: 6.4 + ảnh hưởng + mức một lượt)
            → qc-engineer (acceptance + spec)
            → analyst (5: break task)
            → reviewer (mọi lăng kính bắt buộc, một phiên)
            → reviewer-plan → verify --stage plan → checkpoint 2 → freeze
```
→ **5 lời gọi agent** tới checkpoint 2 (1 kickoff + 4 sau checkpoint 1). Có `Công nghệ mới: Có`: tối đa thêm một phiên `analyst` `so-phuong-an` song song kickoff. 6.4 = Cần thiết kế lại → `analyst` (kế hoạch tổng) thêm hạng mục refactor tiền đề, dừng nhánh feature.

**Vòng triển khai (sau `freeze`):**

```text
lặp:
  pipeline-check next <feature>        → dòng NEXT (brief trích nguyên văn)
  pipeline-check waves <feature>       → "Giao ngay: T…"
  giao mọi NEXT/waves sẵn sàng cùng lúc; task → `doing`
  mỗi agent trả về:
    điều phối viên ghi tasks.md
    verifier (task) ∥ reviewer · lăng kính tech-lead (Review code: Có) ∥ waves/next → giao tiếp
    verifier FAIL → giao lại agent làm; PASS → `done`
    "dừng fix loop" → `blocked`, analyst đề xuất rà ngược
hết task → merge-changelog → verifier lượt cuối → reviewer-done → Release
```

**Chỉ quay về user khi:** agent có câu hỏi; duyệt từng lần **môi trường thật** (Migration, Hạ tầng, Sửa dữ liệu, Release, giảm nhẹ Sự cố); rủi ro S2 cần chấp nhận (trước `reviewer-plan`); BLOCKED; S1; tăng phạm vi; scenario không thể đạt; chọn thiết bị; xong.

### Giao batch implementer (sau `freeze`)

Điều phối viên **không đoán** task nào chạy ∥ — đọc `tasks.md` mục **`## Đợt triển khai (waves)`** và xác nhận với `pipeline-check waves <feature>` (`Giao ngay:`).

1. Mọi `T<n>` trong `Giao ngay:` (và mọi dòng `NEXT` tương ứng từ `next`) → **cùng một lượt giao** (nhiều agent trong một tin nhắn khi IDE cho phép).
2. **Một brief / một agent / một task** — task đủ nhỏ (`steps/5-break-task.md` “Lượt implementer”); task M / nhiều file → tách trước spawn. Brief: dòng `NEXT`, repo, `### T<n>`, `handoff/`; ghi “∥ T… — chỉ sửa Output của T<n>”.
4. Đặt task → `doing` khi giao; sau khi agent trả về → `verifier` (∥ `reviewer` lăng kính `tech-lead` khi `Review code: Có`) **từng** `T<n>`; PASS → `done` rồi chạy lại `waves`/`next`.
5. IDE không spawn song song (xem **Theo công cụ**): vẫn giữ brief batch sẵn; chạy lần lượt trong đúng đợt, không chen task đợt sau.

**Vì sao hay chỉ 1 implementer chạy (checklist điều phối viên):**

| Triệu chứng | Nguyên nhân | Việc làm |
|---|---|---|
| `Giao ngay:` / `BATCH:` chỉ **1** | Phụ thuộc `T<n>` dây chuyền, chung file Output, hoặc hot file | `analyst` tách file, phụ thuộc `—` khi không cần artefact; chạy lại `waves` |
| `BATCH: N` nhưng chỉ spawn 1 agent | Chỉ copy dòng `NEXT` đầu; hoặc chờ T1 `done` mới `next` | Một tin **N brief** (hoặc N subagent); đặt **cả** T trong `Giao ngay:` → `doing` **cùng lúc**; `next` phải có `RESULT next: N việc` (N ≥ số implementer đợt) |
| Luôn thấy `verify-T<n>` trước T tiếp | Đúng flow **sau** handoff — không có nghĩa chỉ được 1 implementer | **Trước** handoff: vẫn phải đã giao đủ implementer của đợt |

**Thứ tự đúng một đợt:** `waves` → đọc `BATCH:` → `next` → giao **hết** implementer của đợt → khi từng T có `handoff/T<n>.md` → `verifier` (và review nếu có) **từng** T → `done` → `waves` lại.

**Mẫu brief (rút gọn):**

```text
Vai: implementer · Task: T14
NEXT (dán từ pipeline-check next …)
Đọc: docs/features/<slug>/tasks.md ### T14; handoff/T13.md (nếu có)
∥ cùng đợt: T13, T15 — chỉ sửa file trong bảng Output của T14
Done khi: theo checklist task + handoff/T14.md
```

## Review kế hoạch bắt buộc

Theo `analysis.md` mục 2 và mức ảnh hưởng mục 7; `pipeline-check` tính danh sách lăng kính (`need_reviews`). Cột **Chuyên gia** = phiên `reviewer` với `Lăng kính:` tương ứng (file `reviews/<ID>.md`).

| Điều kiện | Lăng kính (reviewer) |
|---|---|
| Pipeline Feature, Refactor | lăng kính `solution-architect`, `tech-lead`, `qc-manager` |
| Pipeline Sửa lỗi | lăng kính `tech-lead`, `qc-manager` (+ `solution-architect`, `technical-consultant` khi mức Cao trở lên) |
| Pipeline Automation | lăng kính `tech-lead`, `qc-manager` |
| Pipeline Thiết kế test | lăng kính `qc-manager` |
| Pipeline Dọn dẹp | lăng kính `tech-lead` |
| Pipeline Tài liệu | — (khuyến nghị lăng kính `solution-architect` khi ADR/kiến trúc) |
| Pipeline Nâng cấp | lăng kính `tech-lead`, `qc-manager`, `technical-consultant` (+ `solution-architect` khi mức Cao trở lên) |
| Pipeline Migration | lăng kính `solution-architect`, `tech-lead`, `qc-manager` |
| Pipeline Hạ tầng | lăng kính `tech-lead`, `solution-architect` |
| Pipeline Gỡ tính năng | lăng kính `solution-architect`, `tech-lead`, `qc-manager` |
| Pipeline Hiệu năng | lăng kính `tech-lead`, `solution-architect`, `qc-manager` |
| Pipeline Sửa dữ liệu | lăng kính `tech-lead`, `qc-manager` |
| Pipeline UI từ thiết kế | lăng kính `ui-ux-engineer`, `tech-lead`, `qc-manager` |
| Pipeline Thiết kế UI/UX | lăng kính `ui-ux-engineer`, `tech-lead`, `qc-manager` |
| Pipeline loại B | — không review kế hoạch; chỉ `reviewer-done` |
| `Đổi UI/UX: Có` | + lăng kính `ui-ux-engineer` |
| `Công nghệ mới: Có` hoặc mức Cao trở lên | + lăng kính `technical-consultant` |
| Mọi pipeline có acceptance | + cổng `reviewer-plan` và `reviewer-done` |

File review theo `templates/review.md`. S2 chỉ giữ khi user chấp nhận trước `reviewer-plan`; S1 luôn xử lý.

## Phạm vi (đọc gì, sửa gì)

`scope.conf` là nguồn duy nhất. Claude Code: hook `guard-scope`. Công cụ khác: mục "Phạm vi" trong thân agent (sinh bởi `agents-sync`).

- Agent bị chặn → trả điều phối viên; không nới `scope.conf` khi user chưa quyết.
- Không agent sửa: `locked`, `core`, `approval`, `secret`, `CHANGELOG.md` gốc, `docs/knowledge/`, `docs/debt.md`, `prod-runs.md`, `checkpoints.md` (chỉ điều phối viên).
- `sh scripts/guard-scope.sh --agent <tên> --explain <file>...`

## Giao việc (brief)

1. Chạy `pipeline-check next <feature>` (hoặc nhiều hồ sơ một lần).
2. Brief **trích nguyên văn** từng dòng `NEXT` (agent, việc, đầu vào, output, xong khi, `tạo bù` nếu có).
3. Thêm: đường dẫn project + feature, task/scenario ID, ràng buộc user, task song song + file của chúng. **Không** dán nội dung file — trỏ đường dẫn/mục.
4. Review: `Lăng kính: <ID>[, …]` hoặc `Cổng: reviewer-plan|reviewer-done`.
5. **Không chép hộ** output agent (BR-15): agent tự `Write` hoặc `cp` template + `Edit`. **Đường lui:** host chặn cả hai → agent trả nguyên văn + lý do; điều phối viên ghi hộ, handoff có `Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)` — không áp dụng khi chỉ bị `guard-scope` vùng.
6. **Cấm** giao việc sản xuất cho agent **ngoài 5 agent** khi công cụ đã cài bộ skill (`subagent_type` ∈ `analyst`|`implementer`|`qc-engineer`|`verifier`|`reviewer`).

Thiếu field lựa chọn mục 2 (`Kiểm bằng`, `Thư mục spike`, …) mà `next` báo `field:<tên>` → giao `analyst` ghi field đó (R31).

## Theo công cụ

| Công cụ | Agent cài ở | Gọi agent |
|---|---|---|
| Claude Code | `~/.claude/agents/workflow/` + hook | `subagent_type:` một trong 5 agent |
| Cursor | `~/.cursor/agents/` | "dùng agent `<tên>` để …" |
| Codex | `~/.codex/agents/` | tương tự |
| OpenCode | `~/.config/opencode/agents/` | `@<tên>` |
| GitHub Copilot | `~/.copilot/agents/` | chọn agent `<tên>` |
| Công cụ khác | chế độ vai trò | xem dưới |

Công cụ không song song agent: giữ thứ tự `waves`/`next`, chạy lần lượt.

**Chế độ vai trò** (agent chưa cài):
- Subagent chung: brief = thân `agents/<một trong 5>.md` + dòng `NEXT`.
- Không subagent: session đọc lần lượt **5 file** vai, mở đầu "Vai: `analyst`"…; review vẫn ghi `reviews/<lăng kính>.md` qua vai `reviewer`.
- Báo user cài `sj96-workflow-setup` nếu công cụ hỗ trợ.

`reviewer` làm theo `sj96-expert-review`. Sửa agent: chỉ `agents/<tên>.md` + `models.conf`, rồi `agents-sync`; không sửa tay `generated/`.