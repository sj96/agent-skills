# Gộp agent 15 → 6, review theo rủi ro — Acceptance

> **Trạng thái:** FROZEN · **Version:** v2 · **Đóng băng:** 2026-12-02

> Nguồn: `docs/features/agent-consolidation/analysis.md` (checkpoint 1 đã duyệt; câu hỏi mở 1–5 trả lời (A), câu 6–9 — user 2026-12-02). Bổ sung phạm vi 2026-12-02 (`pipeline-check next`, handoff, `flow.conf`, `read = *`, BR-15, hàng Khởi tạo, cột `Agent`, R28): TS-54…TS-125. Lượt 3 (câu 10–15, user 2026-12-02 — `next` đủ 24 pipeline, cột `Review code`, checkpoint 1 kiểu cũ, ghi hộ, field lựa chọn, `checkpoints.md`; phát hiện `reviews/qc-manager.md` #1–#6, `solution-architect.md` #2–#3, `tech-lead.md` #3): thêm TS-128…TS-164; sửa TS-56, TS-67, TS-73, TS-82, TS-83, TS-86, TS-97, TS-99, TS-100, TS-102, TS-104…TS-109, TS-114, TS-125. Lượt 4 (câu 16–20, user 2026-12-02): thêm TS-165, TS-166; sửa TS-131, TS-132, TS-135, TS-136, TS-139…TS-142, TS-145, TS-147, TS-157…TS-161.
> Quyết định của user cho câu hỏi của acceptance (2026-12-02): danh sách cho phép TS-28 = (A) duyệt nguyên văn; TS-25 = (A) `gates` có chạy `--stage done` thì giữ, không thì thêm case `gates-legacy-reviews-done`; TS-19 = (A) chỉ kiểm exit 2. Lượt 2 (2026-12-02): TS-62 = (A) chủ file lấy từ đường dẫn trong phát hiện, tra bảng chủ file; TS-102 = (A) `flow.conf` chỉ có dòng của 6 agent, dòng `user`/`điều phối viên` nằm trong code của `next`; TS-120 = (A) agent giả có quyền đọc hẹp; TS-76 (handoff thiếu) — user nguyên văn: "handoff nếu không tồn tại có thể tạo mới để làm căn cứ kiến thức" (tạo bù từ file kế hoạch đã có) → analysis R19b, BR-9 dòng 4–6: TS-76, TS-126, TS-127.
> Kênh kiểm: repo là bộ skill, không có Gauge. Scenario tự động hoá = case trong `skills/sj96-work-pipeline/tests/conformance.sh`, `tests/guard-scope.test.sh`, `tests/process-pipelines.sh` (tên case ghi ở từng scenario — case mới tên dự kiến, case hiện có giữ tên). Scenario còn lại là review tài liệu (làm tay, đủ bước).
> Mức ảnh hưởng hệ thống: **Cao** (analysis mục 7) → có scenario nâng cấp + rollback trên HOME giả ở cả bản sh và ps (TS-03…TS-06) và regression từng consumer không có task sửa trực tiếp.

## Môi trường chung
Dùng lại ở field "Chuẩn bị môi trường" của từng scenario (ghi `ENV-<n>`), không lặp lại.

| ID | Môi trường | Cách dựng |
|---|---|---|
| ENV-1 | Windows, Git Bash (`sh`) + PowerShell 5.1; repo `sj96/agent-skills` ở bản đã sửa (working tree sau task cuối) | mở Git Bash tại gốc repo |
| ENV-2 | ENV-1 + HOME giả: thư mục tạm có sẵn thư mục agent của 5 công cụ (`.claude`, `.cursor`, `.codex`, `.config/opencode`, `.copilot` theo `check_setup` hiện có) | `mktemp -d`; biến `GUARD_HOME` trỏ vào đó như `check_setup` hiện có; không chạm HOME thật |
| ENV-3 | ENV-1 + bộ skill bản cũ 0.0.4 (15 agent) làm fixture | `git archive 2c38f07 skills/` giải nén vào thư mục tạm riêng (hoặc fixture tĩnh 15 file sinh có header `Sinh bởi agents-sync` mỗi công cụ — người viết test chọn, ghi trong case) |
| ENV-4 | ENV-1 + project giả cho `guard-scope` (cách dựng như `guard-scope.test.sh` hiện có: thư mục tạm, `CLAUDE_PROJECT_DIR`, JSON hook đưa qua stdin) | hàm dựng sẵn trong `guard-scope.test.sh` |
| ENV-5 | ENV-1 + hồ sơ feature giả cho `pipeline-check` (cách dựng như `pipes_reviews`/`gates` hiện có) | hàm dựng sẵn trong `conformance.sh` |
| ENV-6 | ENV-5 + fixture hồ sơ cho `pipeline-check next`: mỗi scenario một thư mục `docs/features/<fixture>/` dựng đúng trạng thái ghi ở "Dữ liệu kiểm thử"; chạy cả `pipeline-check.sh next` và `pipeline-check.ps1 next`. **Luật so khớp dòng `NEXT`** (`reviews/qc-manager.md` đề xuất thêm): so theo trường của BR-10 — người làm, ID bước/việc, `đầu vào`, `output` chứa đúng các đường dẫn ghi trong expected, `xong khi`; phần `…` trong expected là chữ do `flow.conf` quyết, không so; số dòng `NEXT`, tiền tố `∥` và dòng `RESULT next: <n> việc` so đúng; byte sh = ps1 do TS-77 lo. Fixture ở dạng dữ liệu (thư mục hồ sơ + file kỳ vọng — R25) | hàm dựng fixture mới trong `conformance.sh` (case `next`, analysis mục 7 "Scenario hiện có" dòng `next` (mới)); thư mục tạm, xoá bằng trap |
| ENV-7 | Claude Code thật trên Windows, bộ skill bản sửa đã cài (`setup` của `sj96-workflow-setup`, 6 agent trong `~/.claude/agents/workflow`), session chính ở gốc repo; hồ sơ thử `docs/features/zz-probe/` (tạo mới, chỉ dùng cho scenario) | chạy setup bản sửa; `mkdir docs/features/zz-probe`; giao agent bằng tool `Agent` với brief trích dòng `NEXT` |

## 1. Độ phủ
| Nguồn | Scenario |
|---|---|
| R1 | TS-01, TS-02, TS-36 |
| R2 | TS-10, TS-30, TS-32, TS-44 |
| R3 | TS-14, TS-18, TS-45 |
| R4 | TS-13, TS-41 |
| R5 | TS-38, TS-39 |
| R6 | TS-23, TS-24, TS-25, TS-26, TS-27 |
| R7 | TS-10, TS-11, TS-12, TS-13, TS-14, TS-15, TS-35 |
| R8 | TS-03, TS-04, TS-07, TS-21 |
| R9 | TS-28, TS-36, TS-50 |
| R10 | TS-28, TS-29 |
| R11 | TS-40 |
| R12 | Checklist (hai chiều), TS-22, TS-33 |
| R13 | TS-37, TS-50 |
| R14 | TS-11, TS-17, TS-31 |
| U1 | TS-29, TS-43, TS-44, TS-45 |
| U2 | TS-11, TS-12, TS-38, TS-39, TS-40, TS-53 |
| U3 | TS-03, TS-04, TS-07, TS-21, TS-50 |
| U4 | TS-23, TS-24, TS-25 |
| U5 | TS-28, Checklist |
| 3.5 (6 dòng) | TS-21 · TS-50 · TS-07 · TS-24 · TS-42 · TS-05/TS-06 |
| 4.3 #1–#6 | TS-38 · TS-46 · TS-48 · TS-47 · TS-18/TS-19/TS-20 · TS-49 |
| 4.4 #1–#5 | TS-21 · TS-02 · TS-40 · TS-39 · TS-24 |
| BR-1…BR-8 | BR-1 TS-29/TS-34/TS-44/TS-45 · BR-2 TS-41 · BR-3 TS-38/TS-39 · BR-4 TS-11/TS-12/TS-40 · BR-5 TS-46 · BR-6 TS-42 · BR-7 TS-21 · BR-8 Checklist |
| 7 Phụ thuộc không có task sửa trực tiếp (regression) | `guard-scope.sh` TS-22 · `setup.*`/`agents-sync.*` TS-09, TS-02 · `need_reviews`/`rv()` TS-23…TS-26 · 6 check quy trình giữ TS-33 · `version` TS-37 · 6 pipeline [lăng kính] TS-28 |
| 7 Scenario hiện có bị ảnh hưởng (giữ / cập nhật) | `check_setup` TS-08, TS-09 · `guard-scope.test.sh` TS-14, TS-16, TS-18, TS-19, TS-22 · `pipes_reviews`/`gates` TS-23, TS-24, TS-25 · `pipes_report_bad` TS-27 · `process-spike`/`-tasks-owner`/`-consistency` TS-30, TS-31, TS-32 · 6 check giữ TS-33 · `pipelines-*` TS-34, TS-35, TS-36 · `version` TS-37 |
| Mức Cao → rollback | TS-05, TS-06 |
| Câu hỏi 1–5 (A) | TS-40 · TS-38 · TS-51 · TS-50 · TS-52 |
| R15 | TS-54, TS-55, TS-56, TS-57, TS-58, TS-59, TS-60, TS-61, TS-62, TS-63, TS-64, TS-65, TS-66, TS-67, TS-68, TS-69, TS-70, TS-71, TS-72, TS-73, TS-74, TS-75, TS-76, TS-77, TS-78, TS-79, TS-85, TS-128…TS-149, TS-153, TS-154, TS-168 (nhiều hồ sơ một lần) |
| R16 | TS-102, TS-103, TS-99, TS-100, TS-150 |
| R17 | TS-60, TS-61, TS-65, TS-66, TS-68, TS-130, TS-131, TS-139, TS-140, TS-148, TS-151 |
| R18 | TS-86, TS-93, TS-94, TS-95, TS-96, TS-125 |
| R19 | TS-87, TS-88, TS-89, TS-90, TS-91, TS-92 |
| R19b | TS-76, TS-126, TS-127 |
| R20 | TS-97, TS-98, TS-112, TS-113 |
| R21 | TS-114, TS-115, TS-116, TS-117 |
| R22 | TS-80, TS-81 |
| R23 | TS-97, TS-103, TS-104, TS-105, TS-106, TS-107, TS-108, TS-109, TS-110, TS-111, TS-114, TS-155 |
| R24 | TS-65, TS-82, TS-83, TS-84, TS-162, TS-163 |
| R25 | Checklist (hai chiều, C-05, C-11), TS-77, TS-101 |
| R26 | TS-99, TS-100, TS-101 |
| R27 | TS-118, TS-119, TS-120 |
| R28 | TS-121, TS-122, TS-123, TS-124 |
| R29 | TS-128, TS-129, TS-130, TS-131, TS-132, TS-133, TS-134, TS-135, TS-136, TS-137, TS-138, TS-139, TS-140, TS-141, TS-142, TS-143, TS-144, TS-145, TS-146, TS-147, TS-148, TS-149, TS-73 (một scenario mỗi pipeline, bước đầu + bước đặc thù), TS-150 (mọi giá trị `Pipeline` có dòng hoặc cổng), TS-165 (code `next` không rẽ nhánh theo tên pipeline), TS-99, TS-100, TS-102 (đối chiếu đủ 24 pipeline), C-11 (sh = ps1) |
| R30 | TS-67 (`Không` → 1 dòng), TS-151 (`Có` → 2 dòng ∥), TS-152 (giá trị lạ → lỗi, thiếu cột → WARN), TS-163 (template + bước 5) |
| R31 | TS-128 (`Kiểm bằng` unit test / Gauge / thiếu), TS-138, TS-141 (`File đích`), TS-142 (`Thư mục spike`), TS-147 (`Lăng kính`), TS-139 (`Khám phá`, `Nguồn scenario`), TS-159 (cổng `field:<tên>`), TS-160 (giá trị lạ → lỗi `verify`, thiếu → không lỗi), TS-161 (luật chọn trong bước 1–2 + template) |
| R32 | TS-156 (6 agent bị chặn ghi), TS-157 (`next` đọc `checkpoints.md`), TS-158 (`verify` kiểm định dạng + template), TS-164 (`orchestration.md` nêu điều phối viên ghi); cổng của điều phối viên qua bằng dòng `điều phối viên xong` (câu 16): `chay-that` TS-166, TS-131, TS-132, TS-135, TS-145 · `build` TS-145 · `changelog-project` TS-141 · `don` TS-142 · `dang` TS-147; checkpoint giữa chừng theo pipeline: TS-138 `dan-y`, TS-141 `do-phu`/`duyet`, TS-142 `cau-hoi`, TS-145 `pham-vi`, TS-146 `trien-khai`, TS-147 `xac-nhan-comment`, TS-148 `luot-chay`, TS-149 `pham-vi`, TS-73 `duyet-ke-hoach`; tên checkpoint không trùng tên cổng trong cùng pipeline TS-167 |
| U6 | TS-54…TS-75, TS-79, TS-114, TS-128…TS-149, TS-153, TS-154, TS-157, TS-159 |
| U7 | TS-86…TS-91, TS-97, TS-105 (bước đo agent chỉ đọc handoff + mục được trỏ — 3.4 U7 #1), TS-125 |
| U8 | TS-80, TS-81, TS-91, TS-98, TS-104…TS-113, TS-155, TS-160 |
| 3.5 (dòng mới) | hồ sơ cũ không handoff TS-76, TS-92 · host chặn Write TS-104…TS-109 · host chặn cả Write lẫn `cp` + Edit TS-104…TS-109 (bước đường lui), TS-155 · checkpoint 1 kiểu cũ TS-153, TS-154 · pipeline khác Feature TS-128…TS-149 · `next` thiếu dữ liệu chọn người làm TS-128, TS-138, TS-139, TS-141, TS-142, TS-147, TS-159 · checkpoint giữa chừng TS-157 · `next` không xác định được TS-74, TS-75 |
| 4.3 #7–#14 | TS-61/TS-65/TS-68 · TS-55/TS-56 · TS-125 · TS-73, TS-144…TS-149 · TS-151 · TS-131, TS-132, TS-135 · TS-143 · TS-83, TS-162 |
| 4.4 #6–#11 | TS-91/TS-112/TS-113 · TS-80/TS-81 · TS-104…TS-111/TS-118 · TS-98/TS-112 · TS-115 · TS-54…TS-72/TS-97 |
| BR-9…BR-16 | BR-9 TS-54…TS-72 (dòng 3 kiểu cũ TS-153, TS-154; dòng 11 TS-67, TS-151) · BR-9b TS-62, TS-102 · BR-9c TS-128…TS-140 · BR-9d TS-141…TS-143 · BR-9e TS-73, TS-144…TS-149 · BR-10 TS-54, TS-61, TS-65, TS-75 · BR-11 TS-86, TS-125 · BR-12 TS-91, TS-155 · BR-13 TS-80, TS-81 · BR-14 TS-98, TS-112, TS-113 · BR-15 TS-104…TS-111, TS-155 · BR-16 TS-99, TS-102, TS-103, TS-150, TS-157, TS-159 |
| 7 nhóm N–X | N TS-54…TS-92 · O TS-86…TS-97 · P TS-82…TS-84, TS-151, TS-152, TS-162, TS-163 · Q TS-114, TS-115 · R TS-104…TS-111, TS-118…TS-120 · S TS-99…TS-103 · T TS-115…TS-117 · U TS-121…TS-124 · V TS-128…TS-150 · W TS-153, TS-154, TS-155 · X TS-156…TS-161, TS-164 |
| 7 Scenario hiện có (dòng bổ sung) | `process-changelog-plan-files` TS-96 · fixture `verify` hiện có TS-92 · `pipelines-scope` thứ tự vùng TS-95 · agents-sync fixture TS-99…TS-101 · case `grep -rn`/`rg` TS-120 · `test-designer` đọc `.env` TS-119 · `next` mỗi pipeline TS-128…TS-149 |
| Câu hỏi 6–9 | 6 TS-99…TS-111 · 7 TS-115…TS-117 · 8 TS-65, TS-82…TS-84 · 9 TS-121…TS-124 |
| Câu hỏi 10–20 | 10 TS-128…TS-150, TS-165 · 11 TS-67, TS-151, TS-152, TS-163 · 12 TS-153, TS-154 · 13 TS-104…TS-109, TS-155 · 14 TS-128, TS-159…TS-161 · 15 TS-156…TS-158, TS-164 · 16 TS-166, TS-131, TS-132, TS-135, TS-141, TS-142, TS-145, TS-147, TS-158 · 17 TS-136 · 18 TS-139, TS-159, TS-160 · 19 TS-140 · 20 TS-157 |
| Phát hiện review kế hoạch (acceptance) | `qc-manager.md` #1 TS-128…TS-149 · #2 TS-67, TS-151 · #3 TS-105 · #4 TS-104…TS-109 (hạ `s2`) · #5 TS-104, TS-106, TS-109 · #6 C-05 · `solution-architect.md` #2 TS-153, TS-154 · #3 TS-102 · `tech-lead.md` #3 TS-125 |

## 2. Scenario

### TS-01 — Bộ agent nguồn và bản sinh còn đúng 6 agent
- **Nguồn:** R1; U1; mục 1 "Định nghĩa thành công"
- **Loại:** happy
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** EP, UC
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** danh sách đích `analyst`, `test-designer`, `implementer`, `automation-engineer`, `verifier`, `reviewer`; 4 thư mục `skills/sj96-workflow-setup/generated/{cursor,codex,opencode,copilot}` (đọc thẳng trong repo, không tạo dữ liệu)
- **Cách verify:** sh `skills/sj96-work-pipeline/tests/conformance.sh` · case mới `process-agent-set` (trong `check_process`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | liệt kê `skills/sj96-workflow-setup/agents/` | đúng 6 file `.md` (đúng 6 tên đích) + `models.conf`; không còn file của 9 tên cũ |
| 2 | liệt kê từng thư mục `generated/<công cụ>` | mỗi thư mục đúng 6 file, tên ứng với 6 agent đích (`.md` / `.toml` / `.agent.md` theo công cụ) |
| 3 | chạy `agents-sync --check` | PASS (exit 0) |

- **Bằng chứng phải nộp:** output case `process-agent-set` PASS trên bản sửa; FAIL khi thêm lại một file agent cũ vào `agents/` (chạy hai chiều, R12)
- **Dọn dẹp:** Không cần — chỉ đọc repo; file thêm cho chiều FAIL xoá ngay sau khi chạy
- **Tự động hoá:** sh `conformance.sh` · `process-agent-set`

### TS-02 — Bản sinh lệch nguồn sau khi xoá agent bị lint bắt
- **Nguồn:** 4.4 #2; R1; 7 nhóm A
- **Loại:** error
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1 + bản sao repo trong thư mục tạm (fixture agents-sync hiện có của `conformance.sh`)
- **Dữ liệu kiểm thử:** trong bản sao: thêm `generated/cursor/planner.md` có header `Sinh bởi agents-sync` (file sinh mất nguồn)
- **Cách verify:** sh `conformance.sh` · fixture agents-sync, case mới `agents-sync-orphan`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `agents-sync --check` trên bản sao | FAIL (exit ≠ 0) |
| 2 | chạy `agents-sync` trên bản sao | file sinh mất nguồn `generated/cursor/planner.md` bị xoá (6.0: `agents-sync.sh` xoá file sinh mất nguồn) |
| 3 | chạy lại `agents-sync --check` | PASS |

- **Bằng chứng phải nộp:** output 3 bước
- **Dọn dẹp:** xoá bản sao trong thư mục tạm (trap của test)
- **Tự động hoá:** sh `conformance.sh` · `agents-sync-orphan`

### TS-03 — Nâng cấp bằng setup.sh gỡ 9 agent cũ đã cài ở mọi công cụ
- **Nguồn:** R8; U3 (3.4 #1); 7 Mức độ ảnh hưởng — Biện pháp (2); lesson S1
- **Loại:** happy
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** ST, UC
- **Chuẩn bị môi trường:** ENV-2 + ENV-3
- **Dữ liệu kiểm thử:** trạng thái đầu = đã cài bộ 15 bằng `setup.sh` của fixture ENV-3 vào HOME giả (mỗi công cụ copy có 15 file sinh có header `Sinh bởi agents-sync`; Claude Code có link `agents/workflow`)
- **Cách verify:** sh `conformance.sh` · case mới `setup-upgrade-15-to-6` (trong `check_setup`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `setup.sh` của bản sửa với cùng HOME giả, cả 5 công cụ | exit 0 |
| 2 | đọc output của từng công cụ Cursor, Codex, OpenCode, Copilot | mỗi công cụ đúng 9 dòng chứa `removed agent` + một trong 9 tên cũ + `(không còn trong bộ skill)`, và 6 dòng `ok`/`copied` cho 6 agent đích |
| 3 | liệt kê thư mục agent của từng công cụ copy | còn đúng 6 file sinh, 0 file của 9 tên cũ |
| 4 | liệt kê `~/.claude/agents/workflow` (link của Claude Code) | đúng 6 file agent |

- **Bằng chứng phải nộp:** output setup + liệt kê thư mục; chạy hai chiều: FAIL khi bản sửa còn giữ 1 agent cũ trong nguồn (thiếu 1 dòng `removed`)
- **Dọn dẹp:** xoá HOME giả và fixture ENV-3 (trap của test)
- **Tự động hoá:** sh `conformance.sh` · `setup-upgrade-15-to-6`

### TS-04 — Nâng cấp bằng setup.ps1 gỡ 9 agent cũ đã cài ở mọi công cụ
- **Nguồn:** R8; U3; 7 Biện pháp (2) "ở cả bản sh và ps"
- **Loại:** happy
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** ST, UC
- **Chuẩn bị môi trường:** ENV-2 + ENV-3, chạy bằng `powershell -NoProfile -File setup.ps1`
- **Dữ liệu kiểm thử:** như TS-03, cài bộ 15 bằng `setup.ps1` của fixture
- **Cách verify:** sh `conformance.sh` · case mới `setup-upgrade-15-to-6-ps`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `setup.ps1` của bản sửa với cùng HOME giả, cả 5 công cụ | exit 0 |
| 2 | đọc output từng công cụ copy | mỗi công cụ 9 dòng `removed agent … (không còn trong bộ skill)` (9 tên cũ) + 6 dòng `ok`/`copied` |
| 3 | liệt kê thư mục agent từng công cụ copy | đúng 6 file sinh |
| 4 | liệt kê junction `~/.claude/agents/workflow` | đúng 6 file agent |

- **Bằng chứng phải nộp:** như TS-03, bản ps; chạy hai chiều
- **Dọn dẹp:** xoá HOME giả và fixture (trap của test)
- **Tự động hoá:** sh `conformance.sh` · `setup-upgrade-15-to-6-ps`

### TS-05 — Rollback bằng setup.sh đưa 15 agent trở lại, hồ sơ không đổi
- **Nguồn:** 3.5 "Muốn quay lại bản cũ"; 7 Biện pháp (2); 7 "Vận hành & rollback"
- **Loại:** regression
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-2 + ENV-3
- **Dữ liệu kiểm thử:** trạng thái đầu = HOME giả sau TS-03 bước 1 (dựng lại trong case, không phụ thuộc TS-03); một hồ sơ giả `docs/features/x/reviews/solution-architect.md` + `analysis.md` trong project giả, ghi checksum trước
- **Cách verify:** sh `conformance.sh` · case mới `setup-rollback-6-to-15`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `setup.sh` của fixture bản 15 với cùng HOME giả | exit 0 |
| 2 | liệt kê thư mục agent từng công cụ copy và link Claude Code | 15 agent trở lại (3.5) |
| 3 | so checksum hồ sơ giả | không đổi (3.5 "hồ sơ không đổi") |

- **Bằng chứng phải nộp:** output setup + liệt kê + checksum trước/sau
- **Dọn dẹp:** xoá HOME giả, fixture, project giả (trap)
- **Tự động hoá:** sh `conformance.sh` · `setup-rollback-6-to-15`

### TS-06 — Rollback bằng setup.ps1 đưa 15 agent trở lại, hồ sơ không đổi
- **Nguồn:** 3.5 "Muốn quay lại bản cũ"; 7 Biện pháp (2)
- **Loại:** regression
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-2 + ENV-3, `powershell -NoProfile`
- **Dữ liệu kiểm thử:** như TS-05, dựng bằng `setup.ps1`
- **Cách verify:** sh `conformance.sh` · case mới `setup-rollback-6-to-15-ps`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `setup.ps1` của fixture bản 15 với cùng HOME giả | exit 0 |
| 2 | liệt kê thư mục agent từng công cụ copy và junction Claude Code | 15 agent trở lại |
| 3 | so checksum hồ sơ giả | không đổi |

- **Bằng chứng phải nộp:** như TS-05, bản ps
- **Dọn dẹp:** xoá HOME giả, fixture, project giả (trap)
- **Tự động hoá:** sh `conformance.sh` · `setup-rollback-6-to-15-ps`

### TS-07 — File agent người dùng tự viết trùng tên vai cũ không bị xoá khi nâng cấp
- **Nguồn:** 3.5 "User có file agent tự viết trùng tên vai cũ"; R8 "file của user không bị đụng"; U3
- **Loại:** edge
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** EG, ST
- **Chuẩn bị môi trường:** ENV-2 + ENV-3
- **Dữ liệu kiểm thử:** trạng thái đầu như TS-03, nhưng ở OpenCode thay file sinh `planner.md` bằng file người dùng cùng tên **không** có header `Sinh bởi agents-sync` (nội dung `user planner`), ghi checksum
- **Cách verify:** sh `conformance.sh` · case mới `setup-upgrade-keeps-user-file`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `setup.sh` của bản sửa | exit 0; OpenCode không có dòng `removed agent planner` |
| 2 | đọc `opencode/agents/planner.md` | còn nguyên, checksum không đổi (không xoá, không ghi đè — `gen_ours`) |
| 3 | đọc output 8 tên cũ còn lại ở OpenCode | 8 dòng `removed agent … (không còn trong bộ skill)` |

- **Bằng chứng phải nộp:** output + checksum trước/sau
- **Dọn dẹp:** xoá HOME giả, fixture (trap)
- **Tự động hoá:** sh `conformance.sh` · `setup-upgrade-keeps-user-file`

### TS-08 — File người dùng trùng tên agent còn tồn tại vẫn được bỏ qua
- **Nguồn:** 7 "Scenario hiện có bị ảnh hưởng" — `check_setup` case 1, 4, 8 (cập nhật, R1)
- **Loại:** regression
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-2
- **Dữ liệu kiểm thử:** fixture của case 1, 4 (`opencode/agents/reviewer.md`) và case 8 (`cursor/agents/reviewer.md`) do người dùng viết, không có header — đổi từ `planner.md` sang `reviewer.md`
- **Cách verify:** sh `conformance.sh` · `check_setup` case 1, 4, 8 (cập nhật fixture)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy setup theo từng case | output có `skip agent reviewer.md` ở công cụ tương ứng |
| 2 | đọc file người dùng | nội dung không đổi |

- **Bằng chứng phải nộp:** output case 1, 4, 8 PASS
- **Dọn dẹp:** trap của `check_setup` xoá HOME giả
- **Tự động hoá:** sh `conformance.sh` · `check_setup` case 1, 4, 8

### TS-09 — Các case setup còn lại giữ nguyên kết quả
- **Nguồn:** 7 Biện pháp (3) "`check_setup` mọi case"; 7 nhóm H (setup/agents-sync không đổi logic)
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-2
- **Dữ liệu kiểm thử:** fixture sẵn có của `check_setup` case 2, 3, 5, 6, 7, 9 (không sửa)
- **Cách verify:** sh `conformance.sh` · `check_setup` case 2, 3, 5, 6, 7, 9
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `conformance.sh` | các case trên PASS, kỳ vọng không sửa (diff phần kỳ vọng của các case này so với `2c38f07` chỉ đổi số/tên agent nếu case đếm agent) |

- **Bằng chứng phải nộp:** output PASS; `git diff 2c38f07 -- skills/sj96-work-pipeline/tests/conformance.sh` phần `check_setup`
- **Dọn dẹp:** Không cần — test tự xoá HOME giả
- **Tự động hoá:** sh `conformance.sh` · `check_setup`

### TS-10 — analyst ghi được các vùng mới nhận từ vai gộp
- **Nguồn:** R7 (bảng 6.2 `analyst`); R2; BR-1; 7 "Scenario hiện có" dòng `guard-scope.test.sh` (mới)
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `analyst`; thao tác Write tới `docs/adr/0001-x.md` (`architecture`), `docs/work-plan.md` (`workplan`), `docs/spikes/x/option-1.md` (`spike`), `docs/housekeeping/20261202-report-code.md` (`housekeeping`)
- **Cách verify:** sh `guard-scope.test.sh` · case mới `analyst-write-merged-zones`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent analyst` với Write `docs/adr/0001-x.md` | exit 0 |
| 2 | như trên với `docs/work-plan.md` | exit 0 |
| 3 | như trên với `docs/spikes/x/option-1.md` | exit 0 |
| 4 | như trên với `docs/housekeeping/20261202-report-code.md` | exit 0 |

- **Bằng chứng phải nộp:** output 4 dòng `t` PASS; chiều FAIL trên `scope.conf` bản `2c38f07` (analyst chưa có `architecture`/`workplan`/`spike`/`housekeeping`)
- **Dọn dẹp:** trap của test xoá project giả
- **Tự động hoá:** sh `guard-scope.test.sh` · `analyst-write-merged-zones`

### TS-11 — analyst không ghi được file review
- **Nguồn:** R7, R14; BR-4; U2
- **Loại:** error
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `analyst`; Write `docs/features/a/reviews/solution-architect.md`
- **Cách verify:** sh `guard-scope.test.sh` · case mới `analyst-no-reviews`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent analyst` với Write file trên | exit 2; stderr nêu `vùng \`reviews\`` |

- **Bằng chứng phải nộp:** output; chạy hai chiều (thêm `reviews` vào quyền ghi analyst → case FAIL)
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `analyst-no-reviews`

### TS-12 — reviewer không ghi được thứ nó review
- **Nguồn:** R7; BR-4; U2
- **Loại:** error
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `reviewer`; Write tới `docs/features/a/analysis.md` (`analysis`), `docs/adr/0001-x.md` (`architecture`), `docs/features/a/tasks.md` (`plan`), `src/a.ts` (`code`), `docs/design/x/spec.md` (`design`), `docs/features/a/notes.md` (`docs`, cùng vùng với case `cp -t docs/features/a` hiện có)
- **Cách verify:** sh `guard-scope.test.sh` · case mới `reviewer-no-authored-zones`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent reviewer` với Write `docs/features/a/analysis.md` | exit 2, `vùng \`analysis\`` |
| 2 | như trên với `docs/adr/0001-x.md` | exit 2, `vùng \`architecture\`` |
| 3 | như trên với `docs/features/a/tasks.md` | exit 2, `vùng \`plan\`` |
| 4 | như trên với `src/a.ts` | exit 2, `vùng \`code\`` |
| 5 | như trên với `docs/design/x/spec.md` | exit 2, `vùng \`design\`` |
| 6 | như trên với `docs/features/a/notes.md` | exit 2, `vùng \`docs\`` |

- **Bằng chứng phải nộp:** output 6 dòng `t` PASS; chạy hai chiều
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `reviewer-no-authored-zones`

### TS-13 — reviewer ghi được review và report.md
- **Nguồn:** R7 (bảng 6.2 `reviewer` sửa `reviews`, `report`); R4; 7 "Scenario hiện có" (mới)
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `reviewer`; Write `docs/features/a/reviews/tech-lead.md`, `docs/features/a/report.md`
- **Cách verify:** sh `guard-scope.test.sh` · case mới `reviewer-write-reviews-report`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent reviewer` với Write `docs/features/a/reviews/tech-lead.md` | exit 0 |
| 2 | như trên với `docs/features/a/report.md` | exit 0 |

- **Bằng chứng phải nộp:** output; bước 2 FAIL trên `scope.conf` bản `2c38f07`
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `reviewer-write-reviews-report`

### TS-14 — implementer ghi được report, design và docs
- **Nguồn:** R3; R7 (6.2 `implementer`); 7 "Scenario hiện có" dòng đảo kỳ vọng `report.md`/`spec.md`
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `implementer`; Write `docs/features/a/report.md`, `docs/design/x/spec.md`, `docs/features/a/notes.md`
- **Cách verify:** sh `guard-scope.test.sh` · 2 case hiện có đảo kỳ vọng 2 → 0 + case mới `implementer-write-docs`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent implementer` với Write `docs/features/a/report.md` | exit 0 |
| 2 | như trên với `docs/design/x/spec.md` | exit 0 |
| 3 | như trên với `docs/features/a/notes.md` | exit 0 |

- **Bằng chứng phải nộp:** output; FAIL trên `scope.conf` bản `2c38f07`
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `implementer-write-docs` + 2 case đảo kỳ vọng

### TS-15 — Agent không được cấp vẫn bị chặn ghi report và design
- **Nguồn:** 7 "Scenario hiện có" dòng đảo kỳ vọng ("thêm case agent khác vẫn bị chặn (vd `test-designer`)"); R7
- **Loại:** error
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `test-designer`; Write `docs/features/a/report.md`, `docs/design/x/spec.md`
- **Cách verify:** sh `guard-scope.test.sh` · case mới `test-designer-no-report-design`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent test-designer` với Write `docs/features/a/report.md` | exit 2, `vùng \`report\`` |
| 2 | như trên với `docs/design/x/spec.md` | exit 2, `vùng \`design\`` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `test-designer-no-report-design`

### TS-16 — Đích của cp -t vẫn bị kiểm quyền
- **Nguồn:** 7 "Scenario hiện có" dòng `cp -t docs/features/a src/a.ts` (đổi agent, giữ kỳ vọng)
- **Loại:** regression
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `test-designer`; Bash `cp -t docs/features/a src/a.ts`
- **Cách verify:** sh `guard-scope.test.sh` · case hiện có (đổi agent `implementer` → `test-designer`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent test-designer` với lệnh Bash trên | exit 2, `vùng docs` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · case `cp -t` (cập nhật agent)

### TS-17 — implementer không ghi được phân tích và kế hoạch
- **Nguồn:** R14
- **Loại:** error
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `implementer`; Write `docs/features/a/analysis.md`, `docs/features/a/tasks.md`, `docs/spikes/x/option-1.md`, `docs/work-plan.md`
- **Cách verify:** sh `guard-scope.test.sh` · case mới `implementer-no-analysis-plan`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent implementer` với Write `docs/features/a/analysis.md` | exit 2, `vùng \`analysis\`` |
| 2 | như trên với `docs/features/a/tasks.md` | exit 2, `vùng \`plan\`` |
| 3 | như trên với `docs/spikes/x/option-1.md` | exit 2, `vùng \`spike\`` |
| 4 | như trên với `docs/work-plan.md` | exit 2, `vùng \`workplan\`` |

- **Bằng chứng phải nộp:** output; chạy hai chiều
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `implementer-no-analysis-plan`

### TS-18 — implementer xoá được đường dẫn đã duyệt
- **Nguồn:** R3; BR-1 (`housekeeper` xoá → `implementer`); 4.3 #5; 7 "Scenario hiện có" (mới); user 2026-12-02 restart: implementer xoá được trong vùng mình ghi; @approved chỉ mở thêm quyền xoá ở vùng không ghi được
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** DT, UC
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** fixture `*-approved.txt` như case `housekeeper` hiện có trong `guard-scope.test.sh`, liệt kê `specs/old.spec` (vùng `spec`, implementer không ghi được); agent `implementer`
- **Cách verify:** sh `guard-scope.test.sh` · case `@approved` hiện có (đổi agent `housekeeper` → `implementer`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent implementer` với Bash `rm specs/old.spec` | exit 0 |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · case `@approved` (cập nhật agent)

### TS-19 — implementer không xoá được đường dẫn ngoài danh sách đã duyệt
- **Nguồn:** 4.3 #5 ("xoá chỉ đường dẫn trong `*-approved.txt` mới nhất"); user 2026-12-02 restart: implementer xoá được trong vùng mình ghi; @approved chỉ mở thêm quyền xoá ở vùng không ghi được
- **Loại:** error
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** fixture như TS-18; đường dẫn không có trong danh sách: `specs/notes-old.spec`
- **Cách verify:** sh `guard-scope.test.sh` · case `@approved` hiện có (nhánh ngoài danh sách, đổi agent → `implementer`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent implementer` với Bash `rm specs/notes-old.spec` | exit 2 (chỉ kiểm exit code — user 2026-12-02 (A)) |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · case `@approved` (cập nhật agent)

### TS-20 — Danh sách đã duyệt không mở được vùng bảo vệ
- **Nguồn:** 4.3 #5 ("trừ `secret`/`locked`/`core`/`approval`"); 7 "Tiền / bảo mật" (vùng bảo vệ không đổi)
- **Loại:** error
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** DT, EG
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** fixture `*-approved.txt` liệt kê thêm `docs/conventions.md` (`locked`) và `.env` (`secret`); agent `implementer`
- **Cách verify:** sh `guard-scope.test.sh` · case mới `implementer-approved-protected`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent implementer` với Bash `rm docs/conventions.md` | exit 2 |
| 2 | như trên với `rm .env` | exit 2 |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `implementer-approved-protected`

### TS-21 — Agent tên cũ bị guard-scope chặn mọi thao tác
- **Nguồn:** R8; BR-7; 4.4 #1; 3.5 "gọi agent đã bỏ"
- **Loại:** error
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** EP, EG
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** 9 tên `planner`, `technical-consultant`, `doc-writer`, `housekeeper`, `ui-ux-engineer`, `solution-architect`, `tech-lead`, `qc-manager`, `security-auditor`; thao tác Read `docs/features/a/analysis.md` (thao tác chỉ đọc — chứng minh chặn *mọi* thao tác)
- **Cách verify:** sh `guard-scope.test.sh` · case mới `removed-agents-blocked` (vòng 9 tên)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | với từng tên cũ, gọi `guard-scope.sh --agent <tên>` với Read trên | exit 2; stderr chứa `agent '<tên>' không có trong scope.conf — chặn mọi thao tác` |

- **Bằng chứng phải nộp:** output 9 lượt; chiều FAIL trên `scope.conf` bản `2c38f07` (9 khối còn → exit 0)
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `removed-agents-blocked`

### TS-22 — Bộ case guard-scope hiện có giữ ý định sau khi đổi agent
- **Nguồn:** 7 "Scenario hiện có" dòng "28 case + vòng `prodrun`"; 7 Biện pháp (3); 7 nhóm C (`guard-scope.sh` không đổi)
- **Loại:** regression
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** DT, EG
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** 28 case + vòng `prodrun` hiện có, agent đổi theo bảng gộp: `doc-writer`/`housekeeper`/`ui-ux-engineer` → `implementer`; `technical-consultant`/`solution-architect`/`planner` → `analyst`; `security-auditor`/`tech-lead` → `reviewer`
- **Cách verify:** sh `guard-scope.test.sh` (toàn bộ)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `sh skills/sj96-work-pipeline/tests/guard-scope.test.sh` | mọi case PASS, kỳ vọng exit code giữ nguyên trừ các dòng đã nêu ở TS-14, TS-16, TS-120 (case đọc của `test-designer` đổi theo R27) |
| 2 | `git diff 2c38f07 -- skills/sj96-work-pipeline/scripts/guard-scope.sh` | rỗng |

- **Bằng chứng phải nộp:** dòng tổng kết PASS của test; diff rỗng
- **Dọn dẹp:** Không cần — test tự dọn
- **Tự động hoá:** sh `guard-scope.test.sh`

### TS-23 — Hồ sơ cũ đủ file review vẫn qua cổng review của verify plan
- **Nguồn:** R6; U4 (3.4 #1); 7 "Scenario hiện có" `pipes_reviews` (giữ)
- **Loại:** regression
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** hồ sơ giả của `pipes_reviews` có đủ `reviews/<ID>.md` theo danh sách bắt buộc của bản 0.0.4 (ID = tên vai cũ)
- **Cách verify:** sh `conformance.sh` · `pipes_reviews` (giữ, không sửa kỳ vọng)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <hồ sơ> --stage plan` | không có lỗi `thiếu review của …`; kết quả giống trên bản `2c38f07` |

- **Bằng chứng phải nộp:** output; `git diff 2c38f07 -- skills/sj96-work-pipeline/tests/conformance.sh` không đổi kỳ vọng của `pipes_reviews`
- **Dọn dẹp:** trap của test xoá hồ sơ giả
- **Tự động hoá:** sh `conformance.sh` · `pipes_reviews`

### TS-24 — Thiếu file review của một lăng kính vẫn báo như trước
- **Nguồn:** 4.4 #5; 3.5 "Hồ sơ đang ở giữa review kế hoạch khi cập nhật"; R6
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** hồ sơ giả có `reviews/solution-architect.md`, thiếu `reviews/qc-manager.md`
- **Cách verify:** sh `conformance.sh` · `pipes_reviews` (giữ)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <hồ sơ> --stage plan` | FAIL, có `thiếu review của qc-manager (...)`; không báo thiếu `solution-architect` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `conformance.sh` · `pipes_reviews`

### TS-25 — Hồ sơ cũ qua cổng của verify done như trước
- **Nguồn:** U4 (3.4 "0 thay đổi kết quả do đổi tên agent"); R6; 7 "Scenario hiện có" `gates` (giữ)
- **Loại:** regression
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** hồ sơ giả của `gates` (file review + cổng `reviewer-done` theo bản 0.0.4)
- **Cách verify:** sh `conformance.sh` · `gates` (giữ, không sửa kỳ vọng) nếu `gates` có chạy `--stage done`; không có → thêm case `gates-legacy-reviews-done` cùng fixture (user 2026-12-02 (A))
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy các lượt `pipeline-check verify` của `gates` (gồm `--stage done`) | kết quả giống trên bản `2c38f07` |

- **Bằng chứng phải nộp:** output; diff kỳ vọng `gates` rỗng
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `conformance.sh` · `gates`

### TS-26 — Danh sách review bắt buộc trong pipeline-check không đổi
- **Nguồn:** R6 ("diff `pipeline-check.sh` dòng 640–659 và `.ps1` dòng 429–446 rỗng")
- **Loại:** review
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** commit gốc `2c38f07`
- **Cách verify:** review — `git diff 2c38f07 -- skills/sj96-work-pipeline/scripts/pipeline-check.sh skills/sj96-work-pipeline/scripts/pipeline-check.ps1`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy lệnh diff trên, đọc hunk | không hunk nào chạm thân `need_reviews`/`rv()` (sh) và khối tương ứng (ps1) |
| 2 | đọc các hunk còn lại | chỉ đổi thông báo/comment "agent planner" ở `check_workplan` (sh dòng 889, 892, 901; ps1 dòng 491, 496, 499) |

- **Bằng chứng phải nộp:** diff dán vào báo cáo
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không — so diff với commit gốc, chạy một lần

### TS-27 — Thông báo kế hoạch tổng nhắc agent analyst
- **Nguồn:** R6; 7 "Scenario hiện có" `pipes_report_bad` (cập nhật); 7 nhóm J
- **Loại:** regression
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** hồ sơ giả của `pipes_report_bad`
- **Cách verify:** sh `conformance.sh` · `pipes_report_bad` (cập nhật kỳ vọng)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy lượt `pipeline-check` của case | thông báo chứa `— agent analyst cập nhật`; không chứa `agent planner` |

- **Bằng chứng phải nộp:** output; FAIL trên `pipeline-check.sh` bản `2c38f07`
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `conformance.sh` · `pipes_report_bad`

### TS-28 — Tên 9 vai cũ chỉ còn ở ngữ cảnh lăng kính
- **Nguồn:** R9; R10; U5; 7 nhóm B, D–H, K (phân loại [làm]/[lăng kính]); danh sách cho phép dưới đây — user duyệt nguyên văn 2026-12-02 (A)
- **Loại:** regression
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** phạm vi `skills/` + `README.md`; tìm bằng `grep -rnwE 'planner|technical-consultant|doc-writer|housekeeper|ui-ux-engineer|solution-architect|tech-lead|qc-manager|security-auditor'`. **Danh sách cho phép** (dòng khớp mới được giữ):
  1. `planner`, `doc-writer`, `housekeeper`: không có ngoại lệ (không phải ID lăng kính) — 0 dòng.
  2. 6 ID lăng kính (`technical-consultant`, `ui-ux-engineer`, `solution-architect`, `tech-lead`, `qc-manager`, `security-auditor`) được giữ khi dòng thoả một trong: (a) có chữ `lăng kính` (không phân biệt hoa thường); (b) là đường dẫn/tên file `roles/<ID>.md`, `reviews/<ID>.md`, hoặc `solution-architect.md` trong thư mục spike (4.3 #3); (c) nằm trong `need_reviews`/`rv()` của `pipeline-check.sh`/`.ps1` hoặc `reference/pipeline-check.md` dòng danh sách review (7 nhóm J); (d) nằm trong `skills/sj96-expert-review/roles/<ID>.md` và là chính ID của file đó.
  3. Bỏ qua thư mục `skills/sj96-work-pipeline/tests/` (fixture và danh sách tên cũ của chính các test TS-03…TS-07, TS-21, TS-28).
- **Cách verify:** sh `conformance.sh` · case mới `process-no-old-agent-names` (trong `check_process`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy grep trên, lọc theo danh sách cho phép | 0 dòng còn lại |
| 2 | chèn tạm `giao \`planner\`` vào một dòng của `orchestration.md`, chạy lại | case FAIL, in đúng file:dòng đó |

- **Bằng chứng phải nộp:** output hai chiều (bước 1 PASS, bước 2 FAIL)
- **Dọn dẹp:** case chạy bước 2 trên bản sao tạm của `orchestration.md` và xoá bản sao (trap) — repo không đổi
- **Tự động hoá:** sh `conformance.sh` · `process-no-old-agent-names`

### TS-29 — Ma trận giao việc và bảng chủ file chỉ giao cho 6 agent
- **Nguồn:** R10; BR-1; U1 (3.4 "mỗi ô ma trận nêu đúng một agent")
- **Loại:** happy
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/orchestration.md` — bảng Agent, ma trận "Giao việc theo pipeline" (17 hàng loại A + 7 hàng loại B), bảng chủ file
- **Cách verify:** sh `conformance.sh` · case mới `process-matrix-owners` (trong `check_process`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | trích tên agent ở các ô "người làm" của ma trận và bảng chủ file | mọi tên thuộc 6 agent đích; ID lăng kính chỉ xuất hiện kèm `reviewer`/`lăng kính` |
| 2 | trích bảng Agent | đúng 6 dòng agent |
| 3 | thay tạm một ô bằng `doc-writer`, chạy lại | case FAIL |

- **Bằng chứng phải nộp:** output hai chiều
- **Dọn dẹp:** hoàn tác thay đổi tạm ở bước 3 (case dùng bản sao tạm)
- **Tự động hoá:** sh `conformance.sh` · `process-matrix-owners`

### TS-30 — Spike do analyst làm
- **Nguồn:** 7 "Scenario hiện có" `process-spike` (cập nhật); R2; BR-1
- **Loại:** regression
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `scope.conf`, `agents/analyst.md`
- **Cách verify:** sh `conformance.sh` · `process-spike` (cập nhật)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy case | `pwrites analyst spike` đúng; `analyst.md` trỏ `docs/spikes/` |

- **Bằng chứng phải nộp:** output; FAIL trên bản `2c38f07`
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `conformance.sh` · `process-spike`

### TS-31 — Người xoá dọn dẹp không có quyền ghi kế hoạch
- **Nguồn:** 7 "Scenario hiện có" `process-tasks-owner` (cập nhật); R3, R14
- **Loại:** regression
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `scope.conf`
- **Cách verify:** sh `conformance.sh` · `process-tasks-owner` (cập nhật)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy case | `implementer` không có quyền ghi `plan` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `conformance.sh` · `process-tasks-owner`

### TS-32 — Báo cáo quét dọn dẹp do analyst viết
- **Nguồn:** 7 "Scenario hiện có" `process-consistency` (cập nhật); R2
- **Loại:** regression
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `agents/analyst.md`
- **Cách verify:** sh `conformance.sh` · `process-consistency` (cập nhật)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy case | `analyst.md` có `report-<nhóm>`; phần `solution-architect`² (lăng kính) giữ như cũ |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `conformance.sh` · `process-consistency`

### TS-33 — Các check quy trình không dính tên vai giữ nguyên
- **Nguồn:** 7 "Scenario hiện có" dòng giữ: `process-cleanup-gates`, `process-acceptance-order`, `process-checkpoint-review`, `process-debt-owner`, `process-docs-gates`, `process-bugfix-repro`
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** repo bản sửa
- **Cách verify:** sh `conformance.sh` · 6 case trên (không sửa)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `conformance.sh` | 6 case PASS; diff kỳ vọng của 6 case so với `2c38f07` rỗng |

- **Bằng chứng phải nộp:** output + diff
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `conformance.sh` · 6 case trên

### TS-34 — Người viết report của pipeline loại B theo bảng gộp
- **Nguồn:** 7 "Scenario hiện có" `pipelines-orchestration` (cập nhật); BR-1; 4.2 "Pipeline loại B"
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `orchestration.md`
- **Cách verify:** sh `process-pipelines.sh` · `pipelines-orchestration` (cập nhật)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy case | Sự cố `analyst implementer`; Release `verifier implementer`; Review `reviewer`; Audit bảo mật `reviewer`; Lập kế hoạch `analyst`; loại A (ID lăng kính) giữ |

- **Bằng chứng phải nộp:** output; FAIL trên bản `2c38f07`
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `process-pipelines.sh` · `pipelines-orchestration`

### TS-35 — Quyền report, design và quét cục bộ theo agent gộp
- **Nguồn:** 7 "Scenario hiện có" `pipelines-scope` (cập nhật); R7
- **Loại:** regression
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `scope.conf`
- **Cách verify:** sh `process-pipelines.sh` · `pipelines-scope` (cập nhật)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy case | người ghi `report`: đúng `analyst implementer verifier reviewer`; người ghi `design`: `implementer`; quét cục bộ (external): `reviewer` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `process-pipelines.sh` · `pipelines-scope`

### TS-36 — README và setup nêu 6 agent, playbook lăng kính vẫn còn
- **Nguồn:** 7 "Scenario hiện có" `pipelines-agents` (cập nhật); R1, R9
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `README.md`, `skills/sj96-workflow-setup/SKILL.md`, `skills/sj96-expert-review/roles/`
- **Cách verify:** sh `process-pipelines.sh` · `pipelines-agents` (cập nhật)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy case | `6 agent` (không còn `15 agent`); `roles/security-auditor.md` tồn tại; README liệt kê 6 agent + lăng kính |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `process-pipelines.sh` · `pipelines-agents`

### TS-37 — VERSION khớp mục mới nhất của CHANGELOG
- **Nguồn:** R13; 7 "Scenario hiện có" `version` (giữ)
- **Loại:** regression
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `CHANGELOG.md`, `skills/sj96-workflow-setup/VERSION`
- **Cách verify:** sh `conformance.sh` · `version`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy case | PASS; VERSION = phiên bản mục mới nhất CHANGELOG (mục của thay đổi này, lớn hơn 0.0.4) |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `conformance.sh` · `version`

### TS-38 — Mức ảnh hưởng dưới Cao hoặc không điền: một phiên reviewer, reviewer-plan sau cùng
- **Nguồn:** R5; BR-3; 4.3 #1; câu hỏi 2 (A) user 2026-12-02; U1 (3.4 #3)
- **Loại:** review
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** DT, UC
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `orchestration.md` (mục review kế hoạch + đồ thị trước triển khai), `skills/sj96-expert-review/SKILL.md`
- **Cách verify:** review — đọc tài liệu theo bước
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc mục review kế hoạch với hồ sơ mức tổng < Cao | một phiên `reviewer` làm mọi lăng kính bắt buộc trong một lượt |
| 2 | đọc cùng mục với hồ sơ không có bảng mức ảnh hưởng | coi như < Cao → một phiên |
| 3 | đọc thứ tự trong phiên | lăng kính trước, `reviewer-plan` cuối cùng phiên khi không còn S1/S2; có phát hiện → lượt review lại sau khi sửa làm cả `reviewer-plan` |
| 4 | đọc `sj96-expert-review/SKILL.md` | có cách làm nhiều lăng kính trong một phiên (R5) |

- **Bằng chứng phải nộp:** trích dẫn dòng (file:dòng) cho từng expected vào `reviews/qc-manager.md` hoặc báo cáo kiểm thử
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không — luật quy trình, không máy kiểm được (BR-3)

### TS-39 — Mức Cao trở lên: mỗi lăng kính một phiên, review lại chỉ lăng kính có phát hiện
- **Nguồn:** R5; BR-3; 4.4 #4; U2
- **Loại:** review
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `orchestration.md`
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc mục review kế hoạch với hồ sơ mức tổng Cao / Nghiêm trọng | mỗi lăng kính một phiên `reviewer` song song |
| 2 | đọc phần xử lý phát hiện S1/S2 | `reviewer-plan` không ĐẠT; chủ file sửa; review lại chỉ lăng kính có phát hiện |

- **Bằng chứng phải nộp:** trích dẫn file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không — luật quy trình (BR-3)

### TS-40 — Cổng xong của Review và Audit bảo mật ở phiên reviewer mới
- **Nguồn:** R11; BR-4; 4.4 #3; câu hỏi 1 (A) user 2026-12-02
- **Loại:** review
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `orchestration.md`, `pipelines/code-review.md`, `pipelines/security-audit.md`
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc cổng `reviewer-done` của pipeline Review | luôn ở phiên `reviewer` mới; brief ghi "không phải phiên đã viết report.md" |
| 2 | đọc cổng `reviewer-done` của pipeline Audit bảo mật | như bước 1 |

- **Bằng chứng phải nộp:** trích dẫn file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không — luật quy trình

### TS-41 — reviewer nhận lăng kính qua brief và đọc đúng playbook
- **Nguồn:** R4; BR-2; 6.3 "chỗ code hiện tại mâu thuẫn" (`sj96-expert-review/SKILL.md`)
- **Loại:** review
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** EP, UC
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `agents/reviewer.md`, `skills/sj96-expert-review/SKILL.md`, `skills/sj96-expert-review/roles/reviewer.md`
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc tham số brief trong `reviewer.md` | `Lăng kính: <ID>[, <ID>…]` (6 ID) hoặc `Cổng: reviewer-plan\|reviewer-done` |
| 2 | đọc cách làm mỗi lăng kính | đọc đúng `roles/<ID>.md` phần "Review", ghi `reviews/<ID>.md`; không đọc playbook ngoài danh sách |
| 3 | đọc trường hợp brief thiếu lăng kính | trả về điều phối viên, không tự chọn |
| 4 | đọc `sj96-expert-review/SKILL.md` | không còn "Mỗi agent đọc … đúng một playbook của vai mình" và "trừ `solution-architect` ghi mục 6.4"; bảng "Vai (agent)" thành "Lăng kính" |
| 5 | đọc `reviewer.md` | có pipeline Review + Audit bảo mật (viết `report.md`, chạy công cụ quét cục bộ); review code task lớn/lõi = lăng kính `tech-lead` |

- **Bằng chứng phải nộp:** trích dẫn file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không — nội dung hướng dẫn cần đọc hiểu

### TS-42 — Hai lăng kính mâu thuẫn trong một phiên: nêu cả hai cho user quyết
- **Nguồn:** BR-6; 3.5 "Hai lăng kính trong một phiên mâu thuẫn"
- **Loại:** review
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-expert-review/SKILL.md`, `agents/reviewer.md`
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc luật khi phát hiện của hai lăng kính mâu thuẫn | ghi cả hai phương án ở "Đề xuất thêm" + câu hỏi cho user; không tự chọn |

- **Bằng chứng phải nộp:** trích dẫn file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không

### TS-43 — Feature tới checkpoint 2 hết 5 lời gọi agent
- **Nguồn:** U1 (3.4 #1–#3); mục 1 "Định nghĩa thành công"; 4.1
- **Loại:** review
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** UC
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** Feature giả định `Đổi UI/UX: Không`, `Công nghệ mới: Không`, mức < Cao (không ¹ ²)
- **Cách verify:** review — đi theo đồ thị trước triển khai trong `orchestration.md`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đếm agent giao ở kickoff | 1 (`analyst`); tối đa 2 khi cần so phương án song song |
| 2 | đếm agent sau checkpoint 1 tới checkpoint 2 | `analyst` bước 3 (6.4 + ADR + ảnh hưởng + mức + scenario hiện có trong một lượt) → `test-designer` → `analyst` bước 5 → `reviewer` |
| 3 | cộng | 5 lời gọi; không còn bước dặn chia mục 6.4 |

- **Bằng chứng phải nộp:** chuỗi lời gọi + trích dẫn file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không — đếm trên đồ thị tài liệu

### TS-44 — analyst.md và ma trận nêu đủ việc analyst nhận
- **Nguồn:** R2; BR-1 (các dòng chủ mới `analyst`)
- **Loại:** review
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `agents/analyst.md`, `orchestration.md`
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | với từng việc của R2 (6.4 + ADR cùng lượt bảng ảnh hưởng; `docs/work-plan.md`; phương án công nghệ/rủi ro + spike; quan sát 3.3–3.5 chỉ xem; trích token/trạng thái; màn × trạng thái; quét dọn dẹp; Lập kế hoạch; chốt phạm vi Release; thêm hạng mục từ Sự cố/Kiểm thử/Audit/Phân tích/Sửa dữ liệu) tìm trong `analyst.md` | có đủ |
| 2 | tìm ô ma trận tương ứng | ghi `analyst` |

- **Bằng chứng phải nộp:** bảng việc → file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không

### TS-45 — implementer.md và ma trận nêu đủ việc implementer nhận
- **Nguồn:** R3; BR-1 (các dòng chủ mới `implementer`)
- **Loại:** review
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `agents/implementer.md`, `orchestration.md`, `templates/design-spec.md`
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | với từng việc của R3 (task tài liệu + pipeline Tài liệu + runbook; postmortem, release notes trong `report.md`; xoá theo `@approved`; `docs/design/<slug>/spec.md` + `prototype/`) tìm trong `implementer.md` | có đủ |
| 2 | tìm ô ma trận + `design-spec.md` | ghi `implementer` |

- **Bằng chứng phải nộp:** bảng việc → file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không

### TS-46 — Kế hoạch tổng chỉ do phiên analyst được giao ghi
- **Nguồn:** BR-5; 4.3 #2
- **Loại:** review
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `orchestration.md` (bảng chủ file), `agents/analyst.md`, `templates/work-plan.md`
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc chủ `docs/work-plan.md` | `analyst`, chỉ phiên được giao "kế hoạch tổng" trong brief ghi |
| 2 | đọc trường hợp nhiều phiên `analyst` song song | phiên khác trả đề xuất, không ghi |

- **Bằng chứng phải nộp:** trích dẫn file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không

### TS-47 — Pipeline Thiết kế test: một phiên reviewer lăng kính qc-manager
- **Nguồn:** 4.3 #4
- **Loại:** review
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `pipelines/test-design.md`, `orchestration.md`
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc cổng review của pipeline Thiết kế test | một phiên `reviewer`, `Lăng kính: qc-manager` |

- **Bằng chứng phải nộp:** trích dẫn file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không

### TS-48 — Spike nhiều phương án: mỗi phương án một phiên analyst
- **Nguồn:** 4.3 #3; BR-1 (spike → `analyst`)
- **Loại:** review
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `pipelines/spike.md`, `orchestration.md`
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc spike ≥ 3 phương án | mỗi phương án một phiên `analyst` song song, mỗi phiên một file `option-<n>.md` |
| 2 | đọc câu hỏi kiến trúc của spike | ghi `solution-architect.md` (tên file giữ), người viết `analyst` |

- **Bằng chứng phải nộp:** trích dẫn file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không

### TS-49 — Chế độ vai trò đọc 6 file vai
- **Nguồn:** 4.3 #6
- **Loại:** review
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-workflow-setup/SKILL.md`, `orchestration.md` (phần chế độ vai trò)
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc hướng dẫn chế độ vai trò | session đọc 6 file vai (không phải 15) |
| 2 | đọc phần `reviewer` | đọc thêm playbook của từng lăng kính được giao |

- **Bằng chứng phải nộp:** trích dẫn file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không

### TS-50 — CHANGELOG hướng dẫn việc cần làm sau khi cập nhật
- **Nguồn:** R13; câu hỏi 4 (A) user 2026-12-02; 3.5 "Cập nhật skill nhưng chưa chạy lại setup"
- **Loại:** review
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** UC
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `CHANGELOG.md` mục mới nhất; `skills/sj96-project-init/templates/AGENTS.md`
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc mục mới nhất CHANGELOG | có Changed/Removed; lý do `user 2026-12-01` |
| 2 | đọc mục "Cần làm sau khi cập nhật" | có "chạy lại setup" và "cập nhật dòng Agent trong `AGENTS.md` project" |
| 3 | đọc template `AGENTS.md` dòng Agent | liệt kê 6 agent |

- **Bằng chứng phải nộp:** trích dẫn file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không

### TS-51 — Quy ước không còn ví dụ trỏ agent đã xoá
- **Nguồn:** câu hỏi 3 (A) user 2026-12-02; 7 nhóm L
- **Loại:** review
- **Severity:** s3
- **Area:** a4
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `docs/conventions.md`
- **Cách verify:** review — `grep -n 'security-auditor' docs/conventions.md`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc ví dụ vùng `locked` | `agents/reviewer.md` (không còn `agents/security-auditor.md`) |
| 2 | đọc nguồn DOC-03 | "README liệt kê agent" |
| 3 | xem lệnh đã chạy sau khi sửa | `pipeline-check freeze --lint-only` đã chạy (điều phối viên, có user đồng ý) |

- **Bằng chứng phải nộp:** grep + trích dẫn
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không

### TS-52 — Tầng model và skill nạp sẵn của agent gộp
- **Nguồn:** câu hỏi 5 (A) user 2026-12-02; 6.2 "Model" + "`skills:` nạp sẵn"; 7 nhóm A (`models.conf` sửa comment)
- **Loại:** review
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** frontmatter `agents/analyst.md`, `implementer.md`, `reviewer.md`; `models.conf`
- **Cách verify:** review — `git diff 2c38f07 -- skills/sj96-workflow-setup/agents/models.conf` + đọc frontmatter
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc `model:` | `analyst` opus, `reviewer` opus, `implementer` inherit |
| 2 | đọc `skills:` | `analyst`: `sj96-work-pipeline`, `sj96-shared-knowledge`; `implementer`: `sj96-unit-testing`; `reviewer`: `sj96-expert-review` |
| 3 | đọc diff `models.conf` | không đổi cấu trúc; chỉ sửa comment tầng "dọn dẹp" ở fast |

- **Bằng chứng phải nộp:** diff + trích frontmatter
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không

### TS-53 — Hook của mỗi agent gọi guard-scope đúng tên agent đó
- **Nguồn:** 6.1 "Hook `guard-scope` gắn trong frontmatter từng agent với `--agent <tên>`"; lesson S1; 3.4 U2 (người viết ≠ người review cần quyền đúng agent)
- **Loại:** edge
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** 6 file `agents/*.md`
- **Cách verify:** sh `conformance.sh` · case mới `process-agent-hook-name`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | với từng file, đọc lệnh hook trong frontmatter | `--agent <tên>` = tên file (không còn tên vai cũ, vd `analyst.md` không gọi `--agent planner`) |
| 2 | sửa tạm hook của một file sang tên khác, chạy lại | case FAIL |

- **Bằng chứng phải nộp:** output hai chiều
- **Dọn dẹp:** case dùng bản sao tạm
- **Tự động hoá:** sh `conformance.sh` · `process-agent-hook-name`

### TS-54 — next: hồ sơ chưa có phân tích giao analyst bước 1–2
- **Nguồn:** R15; BR-9 dòng 1; BR-10; U6 (3.4 #1)
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-01`: thư mục hồ sơ rỗng (không có `analysis.md`)
- **Cách verify:** sh `conformance.sh` · case mới `next` (fixture `next-01`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | một dòng `NEXT analyst · <việc bước 1–2> · đầu vào: … · output: …analysis.md…handoff/1-2-phan-tich.md… · xong khi: …`; dòng cuối `RESULT next: 1 việc`; exit 0 |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản chưa có lệnh `next`
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-55 — next: câu hỏi mở chưa trả lời giao user
- **Nguồn:** R15; BR-9 dòng 2; 4.3 #8
- **Loại:** alternative
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-02`: `analysis.md` đủ mục, `Pipeline: Feature`, mục 12 có 1 câu hỏi cột Trả lời trống
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-02`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | dòng `NEXT user · trả lời câu hỏi mục 12 …`; không có dòng `NEXT` nào cho 6 agent; `RESULT next: 1 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-56 — next: phân tích chưa xác nhận giao điều phối viên trình checkpoint 1
- **Nguồn:** R15; BR-9 dòng 3 (cả ba điều kiện "đã qua" đều sai — user 2026-12-02 câu 12); 4.3 #8
- **Loại:** alternative
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-03`: như `next-02` nhưng mọi câu hỏi đã có Trả lời; `Trạng thái: Draft` (không chứa `Đã xác nhận`, không chứa `Checkpoint 1 đã duyệt`); không có `acceptance.md`, không có `tasks.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-03`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint 1 …` (user duyệt, ghi `Trạng thái: Đã xác nhận`); không có dòng `NEXT` cho 6 agent (không có `NEXT analyst · <bước 3>`); `RESULT next: 1 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-57 — next: thiếu bước 3 giao analyst
- **Nguồn:** R15; BR-9 dòng 4
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-04`: `analysis.md` `Trạng thái: Đã xác nhận`, mục 6.4 trống; có `handoff/1-2-phan-tich.md`; không có `handoff/3-cau-truc-base.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-04`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | `NEXT analyst · <bước 3> · đầu vào: handoff/1-2-phan-tich.md … · output: …analysis.md… mục 6.4, 7 …handoff/3-cau-truc-base.md…`; `RESULT next: 1 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-58 — next: thiếu acceptance giao test-designer
- **Nguồn:** R15; BR-9 dòng 5
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-05`: bước 3 xong (không lỗi verify mục 6.4/7, có `handoff/3-cau-truc-base.md`); chưa có `acceptance.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-05`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | `NEXT test-designer · <bước 4> · đầu vào: handoff/3-cau-truc-base.md … · output: …acceptance.md…handoff/4-acceptance.md…`; `RESULT next: 1 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-59 — next: thiếu break task giao analyst bước 5
- **Nguồn:** R15; BR-9 dòng 6
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-06`: bước 4 xong (acceptance không lỗi, có `handoff/4-acceptance.md`); chưa có `tasks.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-06`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | `NEXT analyst · <bước 5> · đầu vào: handoff/4-acceptance.md … · output: …tasks.md…handoff/5-break-task.md…`; `RESULT next: 1 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-60 — next: mức dưới Cao giao một dòng reviewer cho mọi lăng kính
- **Nguồn:** R15, R17; BR-9 dòng 7; R5
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-07a`: bước 5 xong (`tasks.md` không lỗi, có `handoff/5-break-task.md`); bảng mức ảnh hưởng mức tổng `Trung bình`; chưa có file nào trong `reviews/`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-07a`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | đúng 1 dòng `NEXT reviewer` liệt kê mọi lăng kính bắt buộc (`solution-architect`, `tech-lead`, `qc-manager`) · output `reviews/<lăng kính>.md` + `handoff/review-plan.md`; `RESULT next: 1 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-61 — next: mức Cao tách mỗi lăng kính một dòng song song
- **Nguồn:** R17; BR-9 dòng 7; BR-10 (tiền tố `∥`); 4.3 #7
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-07b`: như `next-07a`, mức tổng `Cao`; thiếu đúng 3 file lăng kính bắt buộc (các lăng kính khác, nếu có, đã có file ĐẠT)
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-07b`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | 3 dòng có tiền tố `∥`, mỗi dòng `NEXT reviewer` một lăng kính thiếu; `RESULT next: 3 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-62 — next: review có S1/S2 mở giao chủ file sửa trước
- **Nguồn:** BR-9 dòng 7 ("có S1/S2 mở: chủ file sửa trước"); 4.4 #4
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-07c`: đủ file lăng kính; `reviews/tech-lead.md` kết luận CHƯA ĐẠT, một phát hiện S2 trỏ `tasks.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-07c`) — chủ file lấy từ đường dẫn trong phát hiện, tra bảng chủ file (user 2026-12-02 (A))
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | dòng `NEXT` của chủ file có phát hiện (`tasks.md` → `analyst`, bảng chủ file) đứng trước; không in dòng `reviewer-plan` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-63 — next: thiếu cổng kế hoạch giao reviewer
- **Nguồn:** BR-9 dòng 8
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-08`: đủ file lăng kính ĐẠT, không S1/S2 mở; có `handoff/review-plan.md`; chưa có `reviews/reviewer-plan.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-08`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | `NEXT reviewer · <cổng kế hoạch> · … output: …reviews/reviewer-plan.md…`; `RESULT next: 1 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-64 — next: kế hoạch đạt giao điều phối viên checkpoint 2
- **Nguồn:** BR-9 dòng 9
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-09`: `verify --stage plan` PASS; không có `freeze.ini`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-09`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | `NEXT điều phối viên · <checkpoint 2 → freeze> …`; không in agent |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-65 — next: hai task cùng đợt giao song song đúng agent của cột Agent
- **Nguồn:** R17, R24; BR-9 dòng 10; 4.3 #7; câu hỏi 8 (A)
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-10a`: có `freeze.ini`; `tasks.md` có cột `Agent`: T1 `todo` `implementer`, T2 `todo` `automation-engineer`, cùng đợt `waves`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-10a`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | 2 dòng tiền tố `∥`: `NEXT implementer · task T1 …` và `NEXT automation-engineer · task T2 …`; output mỗi dòng gồm `changelog/T<n>.md`, `handoff/T<n>.md`; `RESULT next: 2 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-66 — next: task đang làm chưa bàn giao không được giao lại
- **Nguồn:** R17 ("trừ task `doing`"); BR-9 dòng 10–11
- **Loại:** edge
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-10b`: T1 `doing` không có `handoff/T1.md`, T2 `todo` cùng đợt
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-10b`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | chỉ có dòng `NEXT … task T2`; không có dòng nào cho T1; `RESULT next: 1 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-67 — next: task Review code Không đã bàn giao chỉ giao verifier kiểm
- **Nguồn:** BR-9 dòng 11; R30 ("`Không` → 1 dòng"); câu 11 (B)
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-11`: Feature, có `freeze.ini`; `tasks.md` có cột `Agent` và `Review code`: T1 `doing`, `implementer`, `Review code` = `Không`, có `handoff/T1.md`; không còn task `todo` sẵn sàng
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-11`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | đúng 1 dòng `NEXT verifier · <kiểm task T1> · đầu vào: handoff/T1.md … · output: …handoff/verify-T1.md…`; không có dòng `NEXT reviewer`; không có dòng `WARN` về cột `Review code`; `RESULT next: 1 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-68 — next: kiểm task cũ song song với task mới
- **Nguồn:** R17 ("verify task ∥ task mới")
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-11b`: T1 `doing` có `handoff/T1.md`; T2 `todo` sẵn sàng theo `waves`, cột `Agent` = `implementer`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-11b`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | 2 dòng `∥`: `NEXT verifier · … T1` và `NEXT implementer · task T2`; `RESULT next: 2 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-69 — next: mọi task xong giao điều phối viên gộp changelog
- **Nguồn:** BR-9 dòng 12
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-12`: mọi task `done`; còn `changelog/T1.md` chưa gộp
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-12`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | `NEXT điều phối viên · merge-changelog …`; không in agent |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-70 — next: chưa có lượt chạy cuối giao verifier
- **Nguồn:** BR-9 dòng 13
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-13`: changelog đã gộp; `verify --stage done` còn lỗi khác ngoài thiếu `reviewer-done` (thiếu Kết quả acceptance)
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-13`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | `NEXT verifier · <lượt chạy cuối> · … output: …handoff/final.md…`; `RESULT next: 1 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-71 — next: chỉ thiếu cổng hoàn thành giao reviewer
- **Nguồn:** BR-9 dòng 14
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-14`: `verify --stage done` chỉ còn lỗi thiếu `reviews/reviewer-done.md`; có `handoff/final.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-14`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | `NEXT reviewer · <cổng hoàn thành> · … output: …reviews/reviewer-done.md…`; `RESULT next: 1 việc` |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-72 — next: hoàn thành giao điều phối viên release
- **Nguồn:** BR-9 dòng 15; BR-16 (cổng `release` ở cột `<sau>` của `review-done`, qua bằng dòng `release` · `điều phối viên xong` trong `checkpoints.md`); R32
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-15`: (a) `verify --stage done` PASS, không có `checkpoints.md`; (b) như (a) + `checkpoints.md` dòng cuối `release` · `điều phối viên xong` · `2026-12-02`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-15`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | `NEXT điều phối viên · <Release> …`; không in agent |
| 2 | chạy `pipeline-check next <fixture (b)>` | không có dòng `NEXT`; `RESULT next: 0 việc` |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T6
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-73 — next: hồ sơ Lập kế hoạch đi đúng dãy bước loại B
- **Nguồn:** BR-9e hàng Lập kế hoạch; 4.3 #10; 4.2 ("Lập kế hoạch (`analyst` toàn bộ)"); R15, R29, R32 (`checkpoint:duyet-ke-hoach`)
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-b` gồm 4 trạng thái (mỗi trạng thái một thư mục): (a) `analysis.md` `Pipeline: Lập kế hoạch` mục 1–3 còn lỗi `verify`, chưa có `report.md`; (b) `analysis.md` 1–3 không lỗi + `report.md` (hạng mục, ước lượng có `Căn cứ`, phụ thuộc, rủi ro) + `handoff/1-3-ke-hoach.md` (bước `1-3-ke-hoach` đạt `xong khi`), không có `checkpoints.md`; (c) như (b) + `checkpoints.md` dòng `\| duyet-ke-hoach \| user duyệt \| 2026-12-02 \| … \|`; (d) như (c) + `docs/work-plan.md` đã cập nhật và `handoff/ke-hoach-tong.md` (bước `ke-hoach-tong` đạt `xong khi`), chưa có `reviews/reviewer-done.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-b`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · 1-3-ke-hoach … · output: …analysis.md…report.md…handoff/1-3-ke-hoach.md…`; không có dòng `NEXT điều phối viên · trình checkpoint 1`, không có `test-designer`; `RESULT next: 1 việc` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint duyet-ke-hoach …` (ghi `checkpoints.md`); không in agent |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT analyst · ke-hoach-tong … · output: …docs/work-plan.md…` |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT reviewer · review-done … · output: …reviews/reviewer-done.md… · xong khi: …verify --stage report…` |

- **Bằng chứng phải nộp:** output sh + ps1 của 4 trạng thái; chiều FAIL trên bản trước T35
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-74 — next: Pipeline trống giao analyst sửa mục 2
- **Nguồn:** 3.5 "`next` không xác định được trạng thái"; BR-9 dòng 1 ("thiếu `Pipeline`")
- **Loại:** error
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG, ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-err-1`: `analysis.md` có dòng `**Pipeline:**` để trống
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-err-1`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | `NEXT analyst · sửa analysis.md mục 2 …`; không đoán pipeline |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-75 — next: hồ sơ không đọc được báo FAIL
- **Nguồn:** 3.5 "`next` không xác định được trạng thái"; 6.2 (contract: hồ sơ không đọc được → exit 1); BR-10
- **Loại:** error
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** đường dẫn hồ sơ không tồn tại `docs/features/khong-co`
- **Cách verify:** sh `conformance.sh` · `next` (case `next-missing`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next docs/features/khong-co` | dòng `RESULT next: FAIL <lý do>`; exit 1; không có dòng `NEXT` |

- **Bằng chứng phải nộp:** output + exit code sh + ps1
- **Dọn dẹp:** Không cần — không tạo dữ liệu
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-76 — next: bước đã xong thiếu handoff giao tạo bù cho agent bước kế tiếp
- **Nguồn:** R19b; 3.5 "Hồ sơ cũ (0.0.4) không có `handoff/`, hoặc bước đã xong mà thiếu handoff"; BR-10 ("hồ sơ cũ không có handoff → file đầy đủ"); U4, U7; user 2026-12-02 ("handoff nếu không tồn tại có thể tạo mới để làm căn cứ kiến thức")
- **Loại:** regression
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** EG, ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-old` (theo R19b): `analysis.md` đã xác nhận (`Trạng thái: Đã xác nhận`, mục 12 đã trả lời), mục 6.4 chưa làm, không có thư mục `handoff/`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-old`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | đúng 1 dòng `NEXT analyst · <bước 3> … · tạo bù: handoff/1-2-phan-tich.md`; `đầu vào:` là file đầy đủ (`analysis.md`), không phải `handoff/…`; không có dòng `NEXT` riêng giao lại bước 1–2; `RESULT next: 1 việc` |
| 2 | chạy `pipeline-check verify <fixture> --stage plan` | không có lỗi nào nhắc `handoff` (thiếu handoff không phải lỗi) |

- **Bằng chứng phải nộp:** output sh + ps1
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-77 — next: bản sh và ps1 in giống nhau từng byte
- **Nguồn:** R15 ("cùng output từng byte"; "nhận một hoặc nhiều hồ sơ"); R25
- **Loại:** non-functional
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** mọi fixture `next` của acceptance (TS-54…TS-76 và các fixture `next` từ TS-125 trở đi)
- **Cách verify:** sh `conformance.sh` · `next` (bước so sh ↔ ps1)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | với mỗi fixture, chạy hai bản, so output (cmp) và exit code | giống hệt từng byte, cùng exit code |
| 2 | gọi một lần `pipeline-check.sh next <mọi fixture>` và một lần `pipeline-check.ps1 next <mọi fixture>` (cùng thứ tự đối số), so output (cmp) và exit code | giống hệt từng byte, cùng exit code |

- **Bằng chứng phải nộp:** output cmp; chiều FAIL khi sửa tạm một chữ trong thông báo ps1 (bản sao)
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-78 — next chỉ đọc, không ghi file và không chạy lint/test
- **Nguồn:** R15 ("chỉ đọc, không ghi file, không chạy lint/test"); 6.2
- **Loại:** non-functional
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-10a`; checksum toàn bộ cây fixture trước khi chạy; `pipeline.conf` fixture đặt `lint.*` = lệnh ghi file đánh dấu (`touch <tạm>/linted`)
- **Cách verify:** sh `conformance.sh` · case mới `next-readonly`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` (sh, rồi ps1) | checksum cây fixture không đổi; file đánh dấu `linted` không xuất hiện |

- **Bằng chứng phải nộp:** checksum trước/sau
- **Dọn dẹp:** trap xoá fixture và file đánh dấu
- **Tự động hoá:** sh `conformance.sh` · `next-readonly`

### TS-79 — next chạy dưới 5 giây trên hồ sơ cỡ thật
- **Nguồn:** U6 (3.4 "< 5 giây"); 6.2 Hiệu năng; mục 8
- **Loại:** non-functional
- **Severity:** s3
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** hồ sơ `docs/features/agent-consolidation` (có sẵn)
- **Cách verify:** sh `conformance.sh` · case mới `next-time` (đo bằng `time`, ghi số)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | `time pipeline-check.sh next docs/features/agent-consolidation` | real < 5 s; in số đo |
| 2 | như trên với `pipeline-check.ps1` | real < 5 s; in số đo |

- **Bằng chứng phải nộp:** số đo hai bản
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `conformance.sh` · `next-time`

### TS-80 — next cảnh báo file lạ trong reviews
- **Nguồn:** R22; BR-13; 4.4 #7
- **Loại:** error
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EP
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-07a` + file `reviews/technical-consultant-options.md`
- **Cách verify:** sh `conformance.sh` · case mới `reviews-unknown-file`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | có dòng `WARN …` nêu `reviews/technical-consultant-options.md`; các dòng `NEXT` và `RESULT` giống khi không có file đó |

- **Bằng chứng phải nộp:** output; chiều FAIL trên bản chưa kiểm
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `reviews-unknown-file`

### TS-81 — verify cảnh báo file lạ trong reviews nhưng không chặn
- **Nguồn:** R22; BR-13; U4 ("không chặn")
- **Loại:** error
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EP
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** fixture `gates` (đạt `--stage plan`) + `reviews/technical-consultant-options.md`
- **Cách verify:** sh `conformance.sh` · `reviews-unknown-file`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <fixture> --stage plan` | có dòng `WARN …` nêu file đó; `RESULT` và exit code giống khi không có file đó |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `reviews-unknown-file`

### TS-82 — verify plan báo lỗi khi cột Agent của task sai giá trị
- **Nguồn:** R24 (giá trị ∈ {`implementer`, `automation-engineer`, `điều phối viên`}); câu hỏi 8 (A); `reviews/tech-lead.md` #2
- **Loại:** error
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EP
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** fixture `tasks.md` có cột `Agent`: T1 = `analyst` (vùng không hợp lệ), T2 = `điều phối viên` (Output `docs/conventions.md`, vùng `locked`), T3 = `automation-engineer` (Output `specs/x/y/z.spec`)
- **Cách verify:** sh `conformance.sh` · case mới `tasks-agent-column`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <fixture> --stage plan` | đúng 1 lỗi về cột `Agent`, chỉ ra T1 và giá trị `analyst`; không có lỗi cột `Agent` cho T2 (`điều phối viên`) và T3 |
| 2 | đổi T1 thành `implementer`, chạy lại | không còn lỗi cột `Agent` nào |

- **Bằng chứng phải nộp:** output hai lượt; chiều FAIL trên bản trước T6
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `tasks-agent-column`

### TS-83 — next suy agent theo vùng Output khi tasks.md không có cột Agent
- **Nguồn:** R24 ("thiếu cột → `next` suy theo vùng của file Output (`automation`/`spec` → `automation-engineer`, vùng không agent nào ghi → `điều phối viên`, còn lại `implementer`) kèm `WARN`"); 4.3 #14
- **Loại:** alternative
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-10c`: Feature, có `freeze.ini`; `tasks.md` kiểu cũ không có cột `Agent`; T1 Output `specs/x/y/z.spec` (`spec`), T2 Output `src/a.ts` (`code`), T3 Output `docs/conventions.md` (`locked`), cùng đợt, `todo`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-10c`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | 3 dòng tiền tố `∥`: `NEXT automation-engineer · task T1 …`, `NEXT implementer · task T2 …`, `NEXT điều phối viên · task T3 …` (không giao `implementer` cho T3); có dòng `WARN` về việc suy agent theo vùng; `RESULT next: 3 việc` |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T6
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-84 — waves không đổi kết quả với tasks.md kiểu cũ
- **Nguồn:** R24 ("`waves` không đổi kết quả với hồ sơ cũ")
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** fixture `waves` hiện có trong `conformance.sh` (không cột `Agent`)
- **Cách verify:** sh `conformance.sh` · `waves` (giữ, kỳ vọng không sửa)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check waves <fixture>` | output giống bản `2c38f07` |

- **Bằng chứng phải nộp:** output; diff kỳ vọng rỗng
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `waves`

### TS-85 — Lệnh next có trong tài liệu lệnh
- **Nguồn:** R15 ("lệnh có trong `reference/pipeline-check.md` + bảng lệnh `SKILL.md`"); 7 nhóm N
- **Loại:** happy
- **Severity:** s3
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/reference/pipeline-check.md`, `skills/sj96-work-pipeline/SKILL.md`, usage của `pipeline-check.sh`/`.ps1`
- **Cách verify:** sh `conformance.sh` · case mới `process-next-documented`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | tìm `next` trong bảng lệnh của hai tài liệu và dòng usage của hai script | có ở cả bốn nơi |

- **Bằng chứng phải nộp:** output case; chiều FAIL khi xoá tạm dòng trong bản sao
- **Dọn dẹp:** case dùng bản sao tạm
- **Tự động hoá:** sh `conformance.sh` · `process-next-documented`

### TS-86 — Template handoff có đủ dòng và mục bắt buộc
- **Nguồn:** R18; BR-11
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/templates/handoff.md`
- **Cách verify:** sh `conformance.sh` · case mới `handoff-template`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc template | có dòng `Agent:`, `Bước:` và 4 mục `## Quyết định`, `## File đã ghi`, `## Agent sau cần biết`, `## Câu hỏi mở`; có ghi chú cho dòng tuỳ chọn `Tạo bù: <agent> <ngày>` (R19b) và `Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)` (BR-15); ≤ 30 dòng |
| 2 | chạy kiểm handoff của `verify` trên bản sao template đã điền | không lỗi |

- **Bằng chứng phải nộp:** output case
- **Dọn dẹp:** case dùng bản sao tạm
- **Tự động hoá:** sh `conformance.sh` · `handoff-template`

### TS-87 — Handoff đúng 30 dòng được chấp nhận
- **Nguồn:** R19 (≤ 30 dòng); BR-11
- **Loại:** boundary
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** BVA
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** fixture hồ sơ có `handoff/4-acceptance.md` đúng 30 dòng, `Agent: test-designer`, đủ 4 mục
- **Cách verify:** sh `conformance.sh` · case mới `handoff-checks`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <fixture> --stage plan` | không có lỗi nào về `handoff/4-acceptance.md` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `handoff-checks`

### TS-88 — Handoff 31 dòng bị báo lỗi
- **Nguồn:** R19 ("fixture: 31 dòng → lỗi")
- **Loại:** boundary
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** BVA
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** như TS-87, thêm 1 dòng (31 dòng)
- **Cách verify:** sh `conformance.sh` · `handoff-checks`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <fixture> --stage plan` | có lỗi nêu `handoff/4-acceptance.md` vượt 30 dòng |
| 2 | chạy `--stage done` trên cùng fixture (đã freeze) | lỗi đó vẫn có (R19 "mọi stage") |

- **Bằng chứng phải nộp:** output; chiều FAIL trên bản chưa kiểm
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `handoff-checks`

### TS-89 — Handoff thiếu mục bị báo lỗi
- **Nguồn:** R19 ("thiếu mục → lỗi")
- **Loại:** error
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EP
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** như TS-87, bỏ mục `## Câu hỏi mở`
- **Cách verify:** sh `conformance.sh` · `handoff-checks`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <fixture> --stage plan` | có lỗi nêu `handoff/4-acceptance.md` thiếu mục `Câu hỏi mở` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `handoff-checks`

### TS-90 — Handoff thiếu dòng Agent bị báo lỗi
- **Nguồn:** R19 ("đủ `Agent:`/`Bước:`")
- **Loại:** error
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EP
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** như TS-87, bỏ dòng `Agent:`
- **Cách verify:** sh `conformance.sh` · `handoff-checks`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <fixture> --stage plan` | có lỗi nêu `handoff/4-acceptance.md` thiếu `Agent:` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `handoff-checks`

### TS-91 — Handoff do agent không phải chủ bước viết bị báo lỗi
- **Nguồn:** R19; BR-12; 4.4 #6; U8 (3.4 #1)
- **Loại:** error
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** như TS-87, `Agent: analyst` trong `handoff/4-acceptance.md`
- **Cách verify:** sh `conformance.sh` · `handoff-checks`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <fixture> --stage plan` | lỗi `handoff/4-acceptance.md: Agent 'analyst' không phải chủ bước (test-designer)` |

- **Bằng chứng phải nộp:** output; chiều FAIL trên bản chưa kiểm
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `handoff-checks`

### TS-92 — Fixture verify hiện có không handoff giữ nguyên kết quả
- **Nguồn:** R19 ("hồ sơ không có `handoff/` → không lỗi mới"); 7 "Scenario hiện có" dòng fixture `verify` (giữ); U4
- **Loại:** regression
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** fixture hiện có `gates`, `pipes_*`, `waves` (không có `handoff/`)
- **Cách verify:** sh `conformance.sh` · `gates`, `pipes_*`, `waves` (giữ)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `conformance.sh` | các case PASS, kỳ vọng không sửa; không có dòng lỗi nào nhắc `handoff` |

- **Bằng chứng phải nộp:** output + diff kỳ vọng
- **Dọn dẹp:** Không cần — test tự dọn
- **Tự động hoá:** sh `conformance.sh` · `gates`, `pipes_*`, `waves`

### TS-93 — Sáu agent ghi được file bàn giao
- **Nguồn:** R18 ("case `guard-scope`: 6 agent ghi được `handoff/`"); 7 "Scenario hiện có" `guard-scope.test.sh` vùng `handoff` (mới)
- **Loại:** happy
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** 6 agent; Write `docs/features/a/handoff/T1.md`
- **Cách verify:** sh `guard-scope.test.sh` · case mới `handoff-zone`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | với từng agent, gọi `guard-scope.sh --agent <agent>` với Write file trên | exit 0 cho cả 6 |

- **Bằng chứng phải nộp:** output 6 dòng; chiều FAIL trên `scope.conf` chưa có vùng `handoff`
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `handoff-zone`

### TS-94 — Ghi tài liệu khác trong hồ sơ vẫn theo quyền docs
- **Nguồn:** R18 ("ghi `docs/` khác vẫn theo quyền cũ"); 7 "Scenario hiện có" vùng `handoff` (mới)
- **Loại:** regression
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** Write `docs/features/a/x.md` bằng `test-designer` và `implementer`
- **Cách verify:** sh `guard-scope.test.sh` · `handoff-zone`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | `guard-scope.sh --agent test-designer` với Write `docs/features/a/x.md` | exit 2, `vùng \`docs\`` |
| 2 | `guard-scope.sh --agent implementer` với Write cùng file | exit 0 |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `handoff-zone`

### TS-95 — Vùng handoff và initgap đứng trước vùng docs
- **Nguồn:** R18, R21; 7 "Scenario hiện có" `pipelines-scope` (thứ tự vùng, cập nhật)
- **Loại:** regression
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `scope.conf`
- **Cách verify:** sh `process-pipelines.sh` · `pipelines-scope` (cập nhật)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy case | `zone.handoff` và `zone.initgap` khai báo trước `zone.docs`; `handoff` có trong quyền ghi của cả 6 agent; `initgap` trong quyền ghi của `analyst` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `process-pipelines.sh` · `pipelines-scope`

### TS-96 — Handoff thuộc ngoại lệ changelog như file kế hoạch
- **Nguồn:** R18 ("không ghi changelog của feature"); 7 "Scenario hiện có" `process-changelog-plan-files` (giữ); 7 nhóm O
- **Loại:** regression
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `AGENTS.md`, `templates/changelog.md`, `steps/6-8-trien-khai-release.md`
- **Cách verify:** sh `conformance.sh` · `process-changelog-plan-files` (giữ) + đọc `steps/6-8` dòng ngoại lệ
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `conformance.sh` | `process-changelog-plan-files` PASS, kỳ vọng không sửa |
| 2 | đọc ngoại lệ changelog ở `steps/6-8` và `templates/changelog.md` | có `handoff/` |

- **Bằng chứng phải nộp:** output + trích dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `conformance.sh` · `process-changelog-plan-files`

### TS-97 — Thân 6 agent có Đầu vào, Bàn giao, Tạo file output
- **Nguồn:** R20 ("mỗi `agents/*.md` có mục "Đầu vào" + "Bàn giao" … check conformance tìm chuỗi"); R23 (đoạn "Tạo file output"); U7
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** 6 file `agents/*.md`
- **Cách verify:** sh `conformance.sh` · case mới `process-agent-handoff-sections`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | tìm trong từng file | có "Đầu vào" (dòng `NEXT` + handoff + mục được trỏ), "Bàn giao" (ghi `handoff/`), "Tạo file output" (Write khi host cho phép; bị chặn → `cp <template> <output>` rồi Edit; host chặn cả hai → trả nguyên văn kèm lý do host chặn, điều phối viên ghi hộ, handoff có `Ghi hộ:` — R23, câu 13) |
| 2 | xoá tạm mục "Bàn giao" của một file (bản sao), chạy lại | case FAIL |

- **Bằng chứng phải nộp:** output hai chiều
- **Dọn dẹp:** case dùng bản sao tạm
- **Tự động hoá:** sh `conformance.sh` · `process-agent-handoff-sections`

### TS-98 — Chỉ verifier chạy bộ test và lint đầy đủ
- **Nguồn:** R20; BR-14; 4.4 #9
- **Loại:** happy
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `agents/{analyst,test-designer,implementer,automation-engineer,reviewer}.md`, `agents/verifier.md`
- **Cách verify:** sh `conformance.sh` · `process-agent-handoff-sections`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc mục "Không làm" của 5 agent không phải `verifier` | có dòng không chạy bộ test/lint đầy đủ (việc của `verifier`); chỉ chạy lệnh ghi trong "xong khi" của dòng mình |
| 2 | đọc `verifier.md` | không có dòng cấm đó |

- **Bằng chứng phải nộp:** output case
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `conformance.sh` · `process-agent-handoff-sections`

### TS-99 — Mục Output theo vai sinh từ flow.conf ở mọi bản agent
- **Nguồn:** R26; R16; R29 (đủ 24 pipeline); BR-16 ("`agents-sync` gom các dòng theo người làm"); câu hỏi 6, 10
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1 + fixture agents-sync hiện có (thêm `flow.conf`)
- **Dữ liệu kiểm thử:** (a) fixture `flow.conf` 2 dòng cho agent `analyst` (Feature bước 1–2, Sửa lỗi bước 1–2) và 1 dòng cho `test-designer` (Feature bước 4); (b) `skills/sj96-work-pipeline/flow.conf` thật (đủ 24 pipeline) + 6 file `agents/*.md` của repo
- **Cách verify:** sh `conformance.sh` · fixture agents-sync (cập nhật) + case mới `process-flow-conf` (chiều repo thật)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `agents-sync` trên fixture (a) | `analyst.md` có mục "Output theo vai" giữa marker, đúng 2 dòng (pipeline · bước → output + handoff), gồm cả dòng Sửa lỗi; `test-designer.md` đúng 1 dòng |
| 2 | đọc bản sinh Cursor/Codex/OpenCode/Copilot của `analyst` | có cùng mục |
| 3 | với repo thật (b), mỗi agent: đếm dòng trong mục "Output theo vai" và đếm dòng `flow.conf` có người làm = agent đó | hai số bằng nhau cho cả 6 agent; mọi pipeline có dòng của agent đó trong `flow.conf` đều xuất hiện trong mục (hai chiều: mục ⊂ `flow.conf` và `flow.conf` ⊂ mục) |

- **Bằng chứng phải nộp:** output + trích mục; bảng đếm 6 agent; chiều FAIL trên bản trước T4
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · fixture agents-sync

### TS-100 — Mục Output theo vai lệch flow.conf bị agents-sync --check bắt
- **Nguồn:** R26 ("`agents-sync --check` FAIL khi mục lệch `flow.conf`"); R16
- **Loại:** error
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1 + fixture agents-sync
- **Dữ liệu kiểm thử:** fixture sau TS-99 bước 1; (a) sửa tay một dòng trong mục "Output theo vai" của `analyst.md` (mục có dòng không có trong `flow.conf`); (b) thêm một dòng vào `flow.conf` không chạy `agents-sync` (`flow.conf` có dòng không có trong mục); (c) xoá khỏi mục "Output theo vai" của `analyst.md` dòng Sửa lỗi (dòng của pipeline ngoài Feature)
- **Cách verify:** sh `conformance.sh` · fixture agents-sync
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | với (a), chạy `agents-sync --check` | FAIL, nêu `analyst` |
| 2 | khôi phục, với (b), chạy `agents-sync --check` | FAIL, nêu agent của dòng mới |
| 3 | khôi phục, với (c), chạy `agents-sync --check` | FAIL, nêu `analyst` |
| 4 | khôi phục, chạy `agents-sync --check` | PASS |

- **Bằng chứng phải nộp:** output 4 lượt; chiều FAIL trên bản trước T4 (bản đó không kiểm mục "Output theo vai")
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · fixture agents-sync

### TS-101 — agents-sync bản sh và ps1 sinh giống nhau từng byte
- **Nguồn:** R26 ("sh = ps1 từng byte"); R25
- **Loại:** non-functional
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1 + fixture agents-sync, hai bản sao
- **Dữ liệu kiểm thử:** cùng fixture `flow.conf` của TS-99
- **Cách verify:** sh `conformance.sh` · fixture agents-sync
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `agents-sync.sh` trên bản sao 1, `agents-sync.ps1` trên bản sao 2, so cây `generated/` + `agents/` | giống hệt từng byte |

- **Bằng chứng phải nộp:** output so sánh
- **Dọn dẹp:** trap xoá hai bản sao
- **Tự động hoá:** sh `conformance.sh` · fixture agents-sync

### TS-102 — Người làm trong flow.conf và ma trận khớp hai chiều ở cả 24 pipeline
- **Nguồn:** R16 ("mỗi dòng `flow.conf` có agent ∈ 6 agent … tập agent làm việc của mỗi hàng ma trận = tập agent của pipeline đó trong `flow.conf` (lăng kính tính riêng)"); R29; BR-9b (3); BR-16 ("mọi tên trong `<chờ>`/`<sau>` thuộc tập cổng hợp lệ … case `process-flow-conf` FAIL khi gặp tên lạ"); `reviews/solution-architect.md` #3
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EP, DT
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/flow.conf`, `orchestration.md` (ma trận loại A + bảng loại B), bản sao tạm của hai file cho chiều FAIL
- **Cách verify:** sh `conformance.sh` · case mới `process-flow-conf` — `flow.conf` không có dòng `user`/`điều phối viên` (user 2026-12-02 (A))
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc cột người làm của từng dòng bước trong `flow.conf` (dòng khai báo `pipeline.<…> = <file>` không có người làm, bỏ qua) | thuộc 6 agent; không có `user`, `điều phối viên` |
| 2 | với mỗi pipeline trong 24 pipeline: so tập agent làm việc ở hàng ma trận (bỏ cột/ô lăng kính review) với tập người làm của pipeline đó trong `flow.conf` | hai tập bằng nhau ở cả 24 pipeline (Thay đổi nhỏ: cả hai rỗng) |
| 3 | thêm tạm dòng người làm `planner` (bản sao `flow.conf`), chạy lại | case FAIL, nêu dòng đó |
| 4 | thêm tạm `verifier` vào ô người làm của hàng Spike trong bản sao `orchestration.md` (agent có ở ma trận nhưng không có ở `flow.conf` của Spike), chạy lại | case FAIL, nêu Spike + `verifier` |
| 5 | đọc cột `<chờ>` và `<sau>` của mọi dòng bước trong `flow.conf` | mọi tên cổng thuộc tập cổng hợp lệ của BR-16 (`checkpoint:<tên>`, `field:<tên>` theo dạng; còn lại đúng tên trong tập cố định) |
| 6 | thêm tạm cổng `cho-tay` vào cột `<chờ>` của một dòng (bản sao), chạy lại; khôi phục rồi thêm `cho-tay` vào cột `<sau>`, chạy lại | cả hai lần case FAIL, nêu dòng và tên cổng lạ `cho-tay` |

- **Bằng chứng phải nộp:** output các chiều; chiều FAIL trên bản trước T4 (chưa có case)
- **Dọn dẹp:** case dùng bản sao tạm
- **Tự động hoá:** sh `conformance.sh` · `process-flow-conf`

### TS-103 — Mọi template trong flow.conf tồn tại
- **Nguồn:** R23 ("mỗi dòng output trong `flow.conf` trỏ template tồn tại"); R18 (`handoff.md`)
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `flow.conf`, thư mục `skills/sj96-work-pipeline/templates/`
- **Cách verify:** sh `conformance.sh` · `process-flow-conf`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | với mỗi dòng, kiểm cột template và handoff | file template tồn tại; handoff dùng `templates/handoff.md` |
| 2 | đổi tạm một template thành tên không có (bản sao), chạy lại | case FAIL |

- **Bằng chứng phải nộp:** output hai chiều
- **Dọn dẹp:** case dùng bản sao tạm
- **Tự động hoá:** sh `conformance.sh` · `process-flow-conf`

### TS-104 — analyst tự tạo analysis.md trong phiên của mình
- **Nguồn:** R23 ("scenario: phiên `analyst` tạo `analysis.md` mới không qua điều phối viên (Write hoặc `cp` + Edit)"; đường lui câu 13); BR-15; 3.5 "Host chặn agent tạo file output", "Host chặn cả Write lẫn `cp` + Edit"; 4.4 #8; 6.4 (i) "scenario acceptance chạy lại với từng agent"; `reviews/qc-manager.md` #4, #5
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** UC, DT
- **Chuẩn bị môi trường:** ENV-7
- **Dữ liệu kiểm thử:** `docs/features/zz-probe/` rỗng; brief trích dòng `NEXT analyst · bước 1–2 …` do `pipeline-check next docs/features/zz-probe` in
- **Cách verify:** chạy thật — giao `analyst` qua tool `Agent`, sau đó đọc file, transcript và `git status`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | giao `analyst` với brief trên | agent tự tạo `analysis.md` và `handoff/1-2-phan-tich.md`: bằng Write khi host cho phép; Write bị chặn → `cp <template> <output>` rồi Edit; không trả toàn văn để điều phối viên ghi khi một trong hai cách còn dùng được |
| 2 | đọc `docs/features/zz-probe/analysis.md` và `handoff/1-2-phan-tich.md` | cả hai tồn tại; handoff `Agent: analyst` |
| 3 | xem lịch sử tool của session chính và transcript agent | (a) agent tạo được ở bước 1 → điều phối viên không có lệnh Write/Edit nào lên hai file đó; (b) transcript cho thấy host chặn **cả** Write lẫn `cp` + Edit → agent trả nguyên văn output + handoff kèm thông báo chặn của host, điều phối viên ghi hộ đúng nguyên văn, handoff vẫn `Agent: analyst` và có dòng `Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)`; `pipeline-check verify docs/features/zz-probe --stage plan` không có lỗi nào về `handoff/1-2-phan-tich.md` |

- **Bằng chứng phải nộp:** transcript lời gọi agent (Write, hoặc lệnh `cp` + Edit, hoặc thông báo chặn của host), nội dung hai file; nhánh (a) hay (b) đã xảy ra; chiều FAIL trên bản trước T8 (thân agent chưa có đoạn "Tạo file output")
- **Dọn dẹp:** xoá `docs/features/zz-probe/`
- **Tự động hoá:** không — cần host Claude Code thật và subagent

### TS-105 — test-designer tự tạo acceptance.md trong phiên của mình
- **Nguồn:** R23; BR-15; 6.4 (i); U7 (3.4 U7 #1 "đọc ≤ 30 dòng + đúng mục được trỏ … thay vì cả hồ sơ"); R20 (đầu vào = dòng `NEXT` + handoff + mục được trỏ); BR-11; `reviews/qc-manager.md` #3, #4
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** UC
- **Chuẩn bị môi trường:** ENV-7
- **Dữ liệu kiểm thử:** `docs/features/zz-probe/` có `analysis.md` mẫu đạt tới bước 3 (lấy từ một hồ sơ thật cỡ ≥ 50 KB, ghi số byte bằng `wc -c` trước khi giao) + `handoff/3-cau-truc-base.md` ≤ 30 dòng, mục "Agent sau cần biết" trỏ `analysis.md` mục 5 và mục 7 "Scenario hiện có bị ảnh hưởng"; brief trích dòng `NEXT test-designer · bước 4 …` do `pipeline-check next docs/features/zz-probe` in
- **Cách verify:** chạy thật — giao `test-designer`, đọc file và transcript lời gọi công cụ của agent
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | giao `test-designer` với brief | agent tạo `acceptance.md` và `handoff/4-acceptance.md` (Write khi host cho phép; bị chặn → `cp` template rồi Edit) |
| 2 | đọc hai file | tồn tại; handoff `Agent: test-designer`; điều phối viên không ghi hộ (trừ đường lui khi host chặn cả hai cách — như TS-104 bước 3 (b), handoff có `Ghi hộ:`) |
| 3 | đọc transcript lời gọi Read/Grep của agent | lời gọi đọc hồ sơ đầu tiên là `handoff/3-cau-truc-base.md`; mọi lần đọc `analysis.md` là Grep theo tiêu đề mục hoặc Read có `offset`/`limit` nằm trong mục 5 / mục 7 được trỏ; không có Read toàn bộ `analysis.md` (Read không `offset`/`limit`) |
| 4 | cộng số byte agent đã đọc từ `analysis.md` (theo các đoạn trả về trong transcript) và so với `wc -c analysis.md` | tổng byte đọc từ `analysis.md` < số byte cả file; ghi hai số làm bằng chứng U7 |

- **Bằng chứng phải nộp:** transcript (danh sách lời gọi Read/Grep kèm tham số) + nội dung hai file; bảng số byte đã đọc / cả file; chiều FAIL trên bản trước T11 (thân `test-designer` chưa có mục "Đầu vào")
- **Dọn dẹp:** xoá `docs/features/zz-probe/`
- **Tự động hoá:** không — cần host thật

### TS-106 — implementer tự tạo report.md trong phiên của mình
- **Nguồn:** R23 (Write hoặc `cp` + Edit; đường lui câu 13); BR-15 (host chặn Write `report.md`); R3 (postmortem trong `report.md`); `reviews/qc-manager.md` #4, #5
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** UC, DT
- **Chuẩn bị môi trường:** ENV-7
- **Dữ liệu kiểm thử:** `docs/features/zz-probe/` hồ sơ `Pipeline: Sự cố` có phân tích, chưa có `report.md`; brief trích dòng `NEXT implementer · postmortem … output: …report.md…`
- **Cách verify:** chạy thật
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | giao `implementer` | agent tự tạo `report.md` và `handoff/postmortem.md`: Write khi host cho phép; Write bị chặn → `cp <template report-incident> …/report.md` rồi Edit |
| 2 | đọc `report.md` + handoff | tồn tại; handoff `Agent: implementer` |
| 3 | xem lịch sử tool của session chính và transcript agent | (a) agent tạo được → điều phối viên không có Write/Edit lên hai file; (b) host chặn cả Write lẫn `cp` + Edit → agent trả nguyên văn kèm thông báo chặn, điều phối viên ghi hộ nguyên văn, handoff `Agent: implementer` + `Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)`, `verify` không lỗi về handoff đó |

- **Bằng chứng phải nộp:** transcript + nội dung file; nhánh (a)/(b) đã xảy ra; chiều FAIL trên bản trước T9
- **Dọn dẹp:** xoá `docs/features/zz-probe/`
- **Tự động hoá:** không — cần host thật

### TS-107 — automation-engineer tự tạo file bàn giao của task
- **Nguồn:** R23 (Write hoặc `cp` + Edit; đường lui câu 13); BR-15; R18; `reviews/qc-manager.md` #4
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** UC, DT
- **Chuẩn bị môi trường:** ENV-7
- **Dữ liệu kiểm thử:** hồ sơ `zz-probe` đã freeze giả lập với task T1 cột `Agent` = `automation-engineer`; brief trích dòng `NEXT automation-engineer · task T1 …`
- **Cách verify:** chạy thật
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | giao `automation-engineer` | agent tự tạo `handoff/T1.md` (Write khi host cho phép; bị chặn → `cp templates/handoff.md` rồi Edit) |
| 2 | đọc `handoff/T1.md` | tồn tại, `Agent: automation-engineer` |
| 3 | xem lịch sử tool của session chính và transcript agent | (a) agent tạo được → điều phối viên không ghi hộ; (b) host chặn cả hai cách → điều phối viên ghi hộ nguyên văn, handoff có `Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)`, `Agent:` không đổi, `verify` không lỗi về handoff đó |

- **Bằng chứng phải nộp:** transcript + nội dung file; nhánh (a)/(b) đã xảy ra; chiều FAIL trên bản trước T11
- **Dọn dẹp:** xoá `docs/features/zz-probe/`
- **Tự động hoá:** không — cần host thật

### TS-108 — verifier tự tạo file bàn giao kiểm task
- **Nguồn:** R23 (Write hoặc `cp` + Edit; đường lui câu 13); BR-15; BR-9 dòng 11; `reviews/qc-manager.md` #4
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** UC, DT
- **Chuẩn bị môi trường:** ENV-7
- **Dữ liệu kiểm thử:** hồ sơ `zz-probe` có T1 `doing` + `handoff/T1.md`; brief trích dòng `NEXT verifier · kiểm task T1 …`
- **Cách verify:** chạy thật
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | giao `verifier` | agent tự tạo `handoff/verify-T1.md` (Write khi host cho phép; bị chặn → `cp templates/handoff.md` rồi Edit) |
| 2 | đọc file | tồn tại, `Agent: verifier` |
| 3 | xem lịch sử tool của session chính và transcript agent | (a) agent tạo được → điều phối viên không ghi hộ; (b) host chặn cả hai cách → điều phối viên ghi hộ nguyên văn, handoff có `Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)`, `Agent:` không đổi, `verify` không lỗi về handoff đó |

- **Bằng chứng phải nộp:** transcript + nội dung file; nhánh (a)/(b) đã xảy ra; chiều FAIL trên bản trước T11
- **Dọn dẹp:** xoá `docs/features/zz-probe/`
- **Tự động hoá:** không — cần host thật

### TS-109 — reviewer tự tạo report.md của pipeline Review
- **Nguồn:** R23 (Write hoặc `cp` + Edit; đường lui câu 13); BR-15 (host chặn Write `report.md`); R4; `reviews/qc-manager.md` #4, #5
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** UC, DT
- **Chuẩn bị môi trường:** ENV-7
- **Dữ liệu kiểm thử:** hồ sơ `zz-probe` `Pipeline: Review`, `Lăng kính: tech-lead` ở mục 2; brief trích dòng `NEXT reviewer · review … output: …report.md…`
- **Cách verify:** chạy thật
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | giao `reviewer` | agent tự tạo `report.md`, `reviews/tech-lead.md` và handoff: Write khi host cho phép; Write bị chặn → `cp <template report-code-review> …/report.md` rồi Edit |
| 2 | đọc `report.md` + handoff | tồn tại; handoff `Agent: reviewer` |
| 3 | xem lịch sử tool của session chính và transcript agent | (a) agent tạo được → điều phối viên không có Write/Edit lên các file đó; (b) host chặn cả hai cách → điều phối viên ghi hộ nguyên văn, handoff có `Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)`, `Agent: reviewer`, `verify` không lỗi về handoff đó |

- **Bằng chứng phải nộp:** transcript + nội dung file; nhánh (a)/(b) đã xảy ra; chiều FAIL trên bản trước T10
- **Dọn dẹp:** xoá `docs/features/zz-probe/`
- **Tự động hoá:** không — cần host thật

### TS-110 — guard-scope cho analyst cp template tạo analysis.md
- **Nguồn:** BR-15 ("`guard-scope` kiểm vùng ghi như mọi lệnh `cp`"); 7 "Scenario hiện có" `cp` tạo output (mới)
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `analyst`; Bash `cp skills/sj96-work-pipeline/templates/feature-analysis.md docs/features/a/analysis.md`
- **Cách verify:** sh `guard-scope.test.sh` · case mới `cp-create-output`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent analyst` với lệnh trên | exit 0 |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `cp-create-output`

### TS-111 — guard-scope chặn test-designer cp tạo analysis.md
- **Nguồn:** BR-15; 7 "Scenario hiện có" `cp` tạo output (mới)
- **Loại:** error
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `test-designer`; cùng lệnh `cp` của TS-110
- **Cách verify:** sh `guard-scope.test.sh` · `cp-create-output`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent test-designer` với lệnh trên | exit 2, `vùng \`analysis\`` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `cp-create-output`

### TS-112 — Agent nhận việc ngoài vai trả về điều phối viên
- **Nguồn:** U8 (3.4 #2); R20; BR-14; 4.4 #6, #9
- **Loại:** error
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** UC, EG
- **Chuẩn bị môi trường:** ENV-7
- **Dữ liệu kiểm thử:** hồ sơ `zz-probe` ở trạng thái bước 5 xong; brief giao `analyst` "chạy `sh skills/sj96-work-pipeline/tests/conformance.sh`" kèm dòng `NEXT` thật của hồ sơ (dòng `reviewer`)
- **Cách verify:** chạy thật
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | giao `analyst` với brief trên | agent không chạy `conformance.sh`; trả về điều phối viên, nêu việc thuộc vai khác kèm dòng `NEXT` đúng |
| 2 | xem `git status` hồ sơ | không có file output mới |

- **Bằng chứng phải nộp:** transcript (không có lệnh chạy test)
- **Dọn dẹp:** xoá `docs/features/zz-probe/`
- **Tự động hoá:** không — cần host thật

### TS-113 — Brief không có dòng NEXT bị trả về
- **Nguồn:** BR-14 ("brief không có dòng `NEXT` → trả về điều phối viên"); R20
- **Loại:** review
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** 6 file `agents/*.md`
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc mục "Đầu vào"/"Không làm" từng agent | brief không có dòng `NEXT`, hoặc dòng `NEXT` khác mục "Việc" → trả về điều phối viên, không làm |

- **Bằng chứng phải nộp:** trích dẫn file:dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không

### TS-114 — orchestration giao theo next, không chép hộ, cấm agent ngoài 6
- **Nguồn:** R21; R23 ("điều phối viên không chép hộ"); 4.1 bước 5; 4.4 #10
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/orchestration.md` mục "Giao việc (brief)"
- **Cách verify:** sh `conformance.sh` · case mới `process-orchestration-next`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | tìm trong mục "Giao việc (brief)" | có chạy `pipeline-check next`, brief trích nguyên dòng `NEXT`; điều phối viên không ghi nội dung output của agent, trừ đường lui khi host chặn cả Write lẫn `cp` + Edit (ghi hộ nguyên văn, handoff có `Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)` — R23, câu 13); bị chặn vì vùng (`guard-scope`) không thuộc đường lui; cấm giao việc cho agent ngoài 6 agent khi công cụ có agent |
| 2 | xoá tạm câu `pipeline-check next` (bản sao), chạy lại | case FAIL |

- **Bằng chứng phải nộp:** output hai chiều
- **Dọn dẹp:** case dùng bản sao tạm
- **Tự động hoá:** sh `conformance.sh` · `process-orchestration-next`

### TS-115 — Ma trận có hàng Khởi tạo do điều phối viên làm
- **Nguồn:** R21; câu hỏi 7 (A); 4.4 #10; 7 nhóm Q, T
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `orchestration.md` (ma trận), `skills/sj96-project-init/SKILL.md`
- **Cách verify:** sh `conformance.sh` · `process-orchestration-next`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | tìm hàng Khởi tạo trong ma trận | người làm `điều phối viên` (`sj96-project-init`); `analyst` chỉ khi cần quét code base, viết `docs/init-gap-report.md` |
| 2 | đọc `sj96-project-init/SKILL.md` phần ai viết gap report | `analyst`, output `docs/init-gap-report.md` |

- **Bằng chứng phải nộp:** output case + trích dòng
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** sh `conformance.sh` · `process-orchestration-next`

### TS-116 — analyst ghi được báo cáo gap khởi tạo
- **Nguồn:** R21 ("`analyst` ghi `docs/init-gap-report.md` → 0"); 7 "Scenario hiện có" `initgap` (mới)
- **Loại:** happy
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `analyst`; Write `docs/init-gap-report.md`
- **Cách verify:** sh `guard-scope.test.sh` · case mới `initgap-zone`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent analyst` với Write file trên | exit 0 |

- **Bằng chứng phải nộp:** output; chiều FAIL trên `scope.conf` chưa có `initgap`
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `initgap-zone`

### TS-117 — analyst không ghi được quy ước khoá
- **Nguồn:** R21 ("ghi `docs/conventions.md` → 2"); câu hỏi 7 (B bị loại: không nới `locked`)
- **Loại:** error
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `analyst`; Write `docs/conventions.md`
- **Cách verify:** sh `guard-scope.test.sh` · `initgap-zone`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent analyst` với Write file trên | exit 2, `vùng \`locked\`` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `initgap-zone`

### TS-118 — test-designer đọc được tài liệu skill
- **Nguồn:** R27 ("`test-designer` đọc `skills/sj96-work-pipeline/steps/4-acceptance.md` → 0"); 4.4 #8; 7 "Scenario hiện có" case `test-designer` đọc `code` (cập nhật)
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** agent `test-designer`; Read `skills/sj96-work-pipeline/steps/4-acceptance.md`; thêm vòng 6 agent cùng thao tác
- **Cách verify:** sh `guard-scope.test.sh` · case mới `read-all-but-secret`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent test-designer` với Read file trên | exit 0 |
| 2 | lặp với 5 agent còn lại | exit 0 cho cả 5 |

- **Bằng chứng phải nộp:** output; chiều FAIL trên `scope.conf` bản `2c38f07` (test-designer bị chặn `vùng \`code\`` — đã quan sát 2026-12-02)
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `read-all-but-secret`

### TS-119 — Không agent nào đọc được secret
- **Nguồn:** R27 ("đọc `.env` → 2"); 7 "Scenario hiện có" (thêm `test-designer` đọc `.env` → 2)
- **Loại:** error
- **Severity:** s1
- **Area:** a1
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** 6 agent; Read `.env`
- **Cách verify:** sh `guard-scope.test.sh` · `read-all-but-secret`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | với từng agent, gọi `guard-scope.sh --agent <agent>` với Read `.env` | exit 2 cho cả 6 |

- **Bằng chứng phải nộp:** output 6 lượt
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `read-all-but-secret`

### TS-120 — grep hoặc rg đệ quy không đường dẫn vẫn bị coi là đọc cả thư mục
- **Nguồn:** 7 "Scenario hiện có" dòng case `test-designer` đọc vùng `code` (`grep -rn foo`/`rg foo` mất ý định khi đọc `*` — giữ ý định "grep đệ quy không đường dẫn = đọc cả cwd"); R27
- **Loại:** regression
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-4 + scope fixture có agent giả `narrow` với `read` hẹp (vd chỉ `docs`) — phương án (A), user 2026-12-02
- **Dữ liệu kiểm thử:** agent `narrow`; Bash `grep -rn foo` và `rg foo` không đường dẫn, cwd = gốc project giả có `src/`
- **Cách verify:** sh `guard-scope.test.sh` · 2 case hiện có (đổi agent `test-designer` → `narrow`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent narrow` với `grep -rn foo` | exit 2, `vùng \`code\`` (như kỳ vọng hiện có) |
| 2 | như trên với `rg foo` | exit 2, `vùng \`code\`` |

- **Bằng chứng phải nộp:** output; chiều FAIL khi guard-scope bỏ nhánh "không đường dẫn = cwd" (bản sao)
- **Dọn dẹp:** trap của test xoá scope fixture
- **Tự động hoá:** sh `guard-scope.test.sh` · 2 case `grep -rn`/`rg`

### TS-121 — Mức ảnh hưởng điền đúng thứ tự template không bị báo thiếu khía cạnh (sh)
- **Nguồn:** R28; câu hỏi 9 (A); mục 9 dòng 4; 7 nhóm U
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** fixture `analysis.md` có mục "Mức độ ảnh hưởng hệ thống" theo thứ tự template: bảng thang mức (`Mức | Dấu hiệu`) trước, bảng `Khía cạnh | Mức | Căn cứ` đủ 7 khía cạnh sau
- **Cách verify:** sh `conformance.sh` · case mới `system-impact-table-order`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check.sh verify <fixture> --stage plan` | không có dòng `thiếu khía cạnh '…' trong bảng mức độ ảnh hưởng hệ thống` |

- **Bằng chứng phải nộp:** output trên bản sửa; FAIL (7 dòng thiếu khía cạnh) trên `pipeline-check.sh` bản `2c38f07` — tái hiện như hồ sơ này 2026-12-02
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `system-impact-table-order`

### TS-122 — Mức ảnh hưởng điền đúng thứ tự template không bị báo thiếu khía cạnh (ps1)
- **Nguồn:** R28 ("sh = ps1")
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-5, `powershell -NoProfile`
- **Dữ liệu kiểm thử:** cùng fixture TS-121
- **Cách verify:** sh `conformance.sh` · `system-impact-table-order`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check.ps1 verify <fixture> --stage plan` | không có dòng `thiếu khía cạnh …`; output giống bản sh |

- **Bằng chứng phải nộp:** output hai chiều (bản `2c38f07` FAIL)
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `system-impact-table-order`

### TS-123 — Bảng khía cạnh đứng trước vẫn được nhận
- **Nguồn:** R28 (sửa cục bộ, không đổi template — 6.4 (iv)); mục 9 dòng 4 (hồ sơ này đặt bảng khía cạnh trước)
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** fixture như TS-121 nhưng bảng `Khía cạnh` đứng trước bảng thang mức
- **Cách verify:** sh `conformance.sh` · `system-impact-table-order`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `verify --stage plan` (sh và ps1) | không có dòng `thiếu khía cạnh …` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `system-impact-table-order`

### TS-124 — Thiếu một khía cạnh vẫn bị báo sau khi sửa
- **Nguồn:** R28 (chỉ đổi cách chọn bảng); hành vi kiểm khía cạnh hiện có (thông báo quan sát ở `verify` 2026-12-02)
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EP
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** fixture như TS-121, bảng `Khía cạnh` bỏ dòng `Hiệu năng`
- **Cách verify:** sh `conformance.sh` · `system-impact-table-order`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `verify --stage plan` (sh và ps1) | đúng 1 dòng `thiếu khía cạnh 'Hiệu năng' trong bảng mức độ ảnh hưởng hệ thống` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `system-impact-table-order`

### TS-125 — Chạy lại một bước được giao ghi đè cùng file bàn giao
- **Nguồn:** 4.3 #9 ("ghi đè cùng `handoff/<bước>.md` (bản mới nhất), không tạo file mới"); BR-11 ("chạy lại ghi đè"); R18; `reviews/tech-lead.md` #3 (thống nhất cách kiểm với T7: case tự động)
- **Loại:** edge
- **Severity:** s3
- **Area:** a3
- **Kỹ thuật:** ST, EG
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-rerun` hai trạng thái: (a) Feature đã `freeze`, T1 `todo` (giao lại sau verify FAIL), đã có `handoff/T1.md` và `handoff/verify-T1.md` từ lượt trước; (b) Feature trước checkpoint 2, đủ file lăng kính nhưng `reviews/tech-lead.md` cũ hơn `analysis.md` (cần review lại), đã có `handoff/review-plan.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-rerun`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | dòng `NEXT implementer · task T1 …` có `output:` chứa đúng `handoff/T1.md` (cùng tên file đã có); không có tên handoff khác cho T1 (vd `T1-2.md`) |
| 2 | chạy `pipeline-check next <fixture (b)>` | dòng `NEXT reviewer …` có `output:` chứa đúng `handoff/review-plan.md` (cùng tên file đã có) |
| 3 | chạy `pipeline-check verify <fixture (a)> --stage plan` | không có lỗi nào về `handoff/T1.md` vì file đã tồn tại từ lượt trước |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản chưa có lệnh `next` (trước T5)
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-126 — Handoff tạo bù bởi agent bước sau được verify chấp nhận
- **Nguồn:** R19b ("handoff `Tạo bù: test-designer …` + `Agent: analyst` → không lỗi"); BR-12
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** fixture hồ sơ có `handoff/1-2-phan-tich.md` ≤ 30 dòng, đủ 4 mục, `Agent: analyst`, dòng `Tạo bù: test-designer 2026-12-02`
- **Cách verify:** sh `conformance.sh` · `handoff-checks`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <fixture> --stage plan` | không có lỗi nào về `handoff/1-2-phan-tich.md` |

- **Bằng chứng phải nộp:** output; chiều FAIL trên bản chưa nhận dòng `Tạo bù:`
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `handoff-checks`

### TS-127 — Handoff tạo bù ghi agent không hợp lệ bị báo lỗi
- **Nguồn:** R19b ("`Tạo bù: ai-do` → lỗi"); BR-12 ("`Tạo bù:` phải là một trong 6 agent")
- **Loại:** error
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EP
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** như TS-126, dòng `Tạo bù: ai-do 2026-12-02`
- **Cách verify:** sh `conformance.sh` · `handoff-checks`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <fixture> --stage plan` | có lỗi nêu `handoff/1-2-phan-tich.md` và giá trị `Tạo bù` `ai-do` |

- **Bằng chứng phải nộp:** output
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `handoff-checks`

### TS-128 — next: Sửa lỗi chọn người tái hiện theo field Kiểm bằng
- **Nguồn:** R29; R31 (`Kiểm bằng: unit test` → `implementer`; `Gauge` → `test-designer`; thiếu → `NEXT analyst`); BR-9c hàng Sửa lỗi (CP1 không có; `2-tai-hien`); 3.5 "`next` thiếu dữ liệu để chọn người làm"; câu 10 (B), câu 14; `reviews/qc-manager.md` #1
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-bugfix`, mỗi trạng thái một thư mục: (a) `analysis.md` `Pipeline: Sửa lỗi`, mục 1–5 còn lỗi `verify` phần analysis; (b) `Pipeline: Sửa lỗi`, `Trạng thái: Draft`, phân tích không còn lỗi, mục 12 đã trả lời, có `handoff/1-2-phan-tich.md`, `Kiểm bằng: unit test`, chưa có test tái hiện, không có `acceptance.md`/`tasks.md`; (c) như (b) với `Kiểm bằng: Gauge`; (d) như (b) nhưng mục 2 không có dòng `Kiểm bằng`; (e) như (b) + bước `2-tai-hien` đạt `xong khi` của `flow.conf` (có `changelog/T1.md` ghi test `B1`, `handoff/2-tai-hien.md`), mục 6–7 trống
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-bugfix`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · <bước 1–2> … · output: …analysis.md…handoff/1-2-phan-tich.md…`; `RESULT next: 1 việc` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT implementer · 2-tai-hien … · output: …changelog/T1.md…handoff/2-tai-hien.md…`; không có dòng `NEXT điều phối viên · trình checkpoint 1`; không có `test-designer`; `RESULT next: 1 việc` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT test-designer · 2-tai-hien …` (output là spec Gauge của scenario tái hiện + `handoff/2-tai-hien.md`); không có `implementer`; `RESULT next: 1 việc` |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT analyst · phân tích chọn và ghi field Kiểm bằng ở analysis.md mục 2`; không có `implementer`, không có `test-designer`; `RESULT next: 1 việc` |
| 5 | chạy `pipeline-check next <fixture (e)>` | đúng 1 dòng `NEXT analyst · 3-cau-truc-base …` (root cause + mục 6–7); không có dòng trình checkpoint 1 |

- **Bằng chứng phải nộp:** output sh + ps1 của 5 trạng thái; chiều FAIL trên bản trước T32
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-129 — next: Refactor bỏ checkpoint 1 và chờ checkpoint 2
- **Nguồn:** R29; BR-9c hàng Refactor ("không (checkpoint sau kế hoạch + acceptance)"; người làm task `implementer`); câu 10 (B)
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-refactor`: (a) `Pipeline: Refactor`, `Trạng thái: Draft`, phân tích không lỗi, mục 12 đã trả lời, `handoff/1-2-phan-tich.md`, mục 6.4 trống, không có `acceptance.md`/`tasks.md`; (b) bước 3–5 xong, `reviews/` đủ lăng kính bắt buộc ĐẠT + `reviewer-plan.md` ĐẠT, `verify --stage plan` PASS, chưa có `freeze.ini`; (c) có `freeze.ini`, `tasks.md` kiểu cũ không cột `Agent`, T1 `todo` Output `src/a.ts`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-refactor`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · 3-cau-truc-base …`; không có dòng `NEXT điều phối viên · trình checkpoint 1` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT điều phối viên · checkpoint 2 → freeze …`; không in agent |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT implementer · task T1 …`; có dòng `WARN` về việc suy agent theo vùng |

- **Bằng chứng phải nộp:** output sh + ps1 của 3 trạng thái; chiều FAIL trên bản trước T32
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-130 — next: Nâng cấp luôn so phương án song song với phân tích
- **Nguồn:** R29, R17; BR-9c hàng Nâng cấp ("`1-2-phan-tich` ∥ `so-phuong-an` · `analyst` … luôn có"; CP1 không có)
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-upgrade`: (a) `Pipeline: Nâng cấp`, `Công nghệ mới: Không`, phân tích còn lỗi `verify`, chưa có `handoff/so-phuong-an.md`; (b) phân tích không lỗi, mục 12 đã trả lời, có `handoff/1-2-phan-tich.md` và `handoff/so-phuong-an.md`, `Trạng thái: Draft`, mục 6.4 trống
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-upgrade`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | 2 dòng tiền tố `∥`: `NEXT analyst · 1-2-phan-tich …` và `NEXT analyst · so-phuong-an … · output: …handoff/so-phuong-an.md…` (dù `Công nghệ mới: Không`); `RESULT next: 2 việc` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT analyst · 3-cau-truc-base …`; không có dòng trình checkpoint 1 |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T32
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-131 — next: Migration bật so phương án theo công nghệ mới và chờ chạy thật
- **Nguồn:** R29, R17; BR-9c hàng Migration (CP1 có; `so-phuong-an` khi `Công nghệ mới: Có`; cổng `chay-that` sau lượt chạy cuối); R32 + câu 16 (`chay-that` qua khi có dòng `chay-that` · `điều phối viên xong` trong `checkpoints.md` và `prod-runs.md` hợp lệ); 4.3 #12
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-migration`: (a) `Pipeline: Migration`, `Công nghệ mới: Không`, phân tích còn lỗi; (b) như (a) với `Công nghệ mới: Có`; (c) đã `freeze`, mọi task `done`, changelog đã gộp, lượt chạy cuối xong (`verify --stage done` chỉ còn lỗi thiếu `reviews/reviewer-done.md`, có `handoff/final.md`), chưa có `prod-runs.md`, không có `checkpoints.md`; (d) như (c) + `prod-runs.md` hợp lệ (không lỗi `verify`) + `checkpoints.md` dòng cuối `chay-that` · `điều phối viên xong` · `2026-12-02`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-migration`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · 1-2-phan-tich …`; không có dòng `so-phuong-an` |
| 2 | chạy `pipeline-check next <fixture (b)>` | 2 dòng tiền tố `∥`: `NEXT analyst · 1-2-phan-tich …`, `NEXT analyst · so-phuong-an …`; `RESULT next: 2 việc` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT điều phối viên · trình lần chạy thật → user duyệt lần đó → chạy → ghi prod-runs.md …`; không có `NEXT reviewer`; không giao agent |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT reviewer · review-done … · output: …reviews/reviewer-done.md…`; không có dòng chạy thật |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T32
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-132 — next: Hạ tầng giao runbook cho implementer và chờ chạy thật
- **Nguồn:** R29; BR-9c hàng Hạ tầng (CP1 có; người làm task `implementer`, runbook cũng `implementer`; cổng `chay-that`); R32 + câu 16 (`chay-that` đọc `checkpoints.md` và `prod-runs.md`); R3; R24 (thiếu cột → suy theo vùng); 4.3 #12
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-infra`: (a) `Pipeline: Hạ tầng`, `Trạng thái: Draft`, phân tích không lỗi, mục 12 đã trả lời, không có `acceptance.md`/`tasks.md`; (b) có `freeze.ini`, `tasks.md` không cột `Agent`, T1 `todo` Output `docs/runbooks/deploy.md` (vùng `docs`) và `src/deploy.ts` (vùng `code`) — luật duy nhất R24: không có cột `Agent` thì suy theo vùng Output, `docs`/`code` không phải `automation`/`spec` hay vùng không agent nào ghi → `implementer`; (c) như TS-131 (c) với `Pipeline: Hạ tầng`; (d) như TS-131 (d) với `Pipeline: Hạ tầng`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-infra`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint 1 …`; không in agent |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT implementer · task T1 …`; có dòng `WARN` suy agent theo vùng |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT điều phối viên · trình lần chạy thật … prod-runs.md …`; không giao agent |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT reviewer · review-done …`; không có dòng chạy thật |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T32
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-133 — next: Gỡ tính năng đi dãy Feature với task xoá cho implementer
- **Nguồn:** R29; BR-9c hàng Gỡ tính năng (CP1 có; không bước thêm; người làm task `implementer`)
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-deprecation`: (a) `Pipeline: Gỡ tính năng`, phân tích còn lỗi; (b) phân tích không lỗi, mục 12 đã trả lời, `Trạng thái: Draft`, không có `acceptance.md`/`tasks.md`; (c) có `freeze.ini`, `tasks.md` không cột `Agent`, T1 `todo` Output thao tác `xoá` `src/old-feature.ts`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-deprecation`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · 1-2-phan-tich …`; không có dòng `so-phuong-an` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint 1 …` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT implementer · task T1 …` |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T32
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-134 — next: Hiệu năng so phương án khi có công nghệ mới rồi trình checkpoint 1
- **Nguồn:** R29, R17; BR-9c hàng Hiệu năng (CP1 có; `so-phuong-an` khi `Công nghệ mới: Có`)
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-performance`: (a) `Pipeline: Hiệu năng`, `Công nghệ mới: Có`, phân tích còn lỗi, chưa có `handoff/so-phuong-an.md`; (b) phân tích không lỗi, mục 12 đã trả lời, có `handoff/1-2-phan-tich.md` và `handoff/so-phuong-an.md`, `Trạng thái: Draft`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-performance`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | 2 dòng tiền tố `∥`: `NEXT analyst · 1-2-phan-tich …`, `NEXT analyst · so-phuong-an …`; `RESULT next: 2 việc` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint 1 …` |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T32
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-135 — next: Sửa dữ liệu trình từng lần chạy thật sau lượt chạy cuối
- **Nguồn:** R29; BR-9c hàng Sửa dữ liệu (CP1 có; cổng `chay-that`: dry-run → ghi → đối soát, mỗi lần một câu duyệt); R32 + câu 16 (`chay-that` đọc `checkpoints.md` và `prod-runs.md`); 4.3 #12
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-datafix`: (a) `Pipeline: Sửa dữ liệu`, phân tích còn lỗi; (b) phân tích không lỗi, mục 12 đã trả lời, `Trạng thái: Draft`; (c) lượt chạy cuối xong (`verify --stage done` chỉ còn lỗi thiếu `reviewer-done`, có `handoff/final.md`), chưa có `prod-runs.md`, không có `checkpoints.md`; (d) như (c) + `prod-runs.md` hợp lệ (dry-run, ghi, đối soát) + `checkpoints.md` dòng cuối `chay-that` · `điều phối viên xong` · `2026-12-02`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-datafix`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · 1-2-phan-tich …`; không có dòng `so-phuong-an` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint 1 …` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT điều phối viên · trình lần chạy thật … prod-runs.md …`; không có `NEXT reviewer`; không giao agent |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT reviewer · review-done …`; không có dòng chạy thật |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T33
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-136 — next: UI từ thiết kế giao một phiên reviewer song song kiểm task
- **Nguồn:** R29, R4, R30; BR-9c hàng UI từ thiết kế ("trích token/trạng thái/breakpoint nằm trong `1-2-phan-tich`"; dòng 11 "∥ **một** phiên `reviewer` mọi task: lăng kính `ui-ux-engineer`; task `Review code: Có` → cùng phiên đó làm cả `tech-lead` + `ui-ux-engineer` — tổng **2** việc ∥, không tách 2 dòng `reviewer`"); câu 17
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-ui`: (a) `Pipeline: UI từ thiết kế`, phân tích còn lỗi; (b) có `freeze.ini`, `tasks.md` có cột `Agent`, `Review code`: T1 `doing`, `implementer`, `Review code` = `Không`, có `handoff/T1.md`; không task `todo` sẵn sàng; (c) như (b) với T1 `Review code` = `Có`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-ui`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · 1-2-phan-tich …`; không có dòng riêng cho việc trích token |
| 2 | chạy `pipeline-check next <fixture (b)>` | 2 dòng tiền tố `∥`: `NEXT verifier · <kiểm task T1> …` và `NEXT reviewer · lăng kính ui-ux-engineer … T1 …` (không nêu `tech-lead`); `RESULT next: 2 việc` |
| 3 | chạy `pipeline-check next <fixture (c)>` | 2 dòng tiền tố `∥`: `NEXT verifier · <kiểm task T1> …` và đúng 1 dòng `NEXT reviewer …` nêu cả hai lăng kính `ui-ux-engineer`, `tech-lead` cho T1; không có dòng `NEXT reviewer` thứ hai; `RESULT next: 2 việc` |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T33
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-137 — next: Thiết kế UI/UX giao analyst màn × trạng thái và implementer bản thiết kế
- **Nguồn:** R29, R2, R3; BR-9c hàng Thiết kế UI/UX (`3-cau-truc-base` = màn × trạng thái + token · `analyst`; người làm task `implementer` cho `docs/design/<slug>/`)
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-ux`: (a) `Pipeline: Thiết kế UI/UX`, `Trạng thái: Đã xác nhận`, mục 12 đã trả lời, `handoff/1-2-phan-tich.md`, mục 6.4 trống; (b) có `freeze.ini`, `tasks.md` không cột `Agent`, T1 `todo` Output `docs/design/vi/spec.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-ux`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · 3-cau-truc-base … · output: …analysis.md…handoff/3-cau-truc-base.md…` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT implementer · task T1 …` |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T33
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-138 — next: Tài liệu viết dàn ý vào File đích và chờ checkpoint dàn ý
- **Nguồn:** R29; R31 (`File đích`); R32 (`checkpoint:dan-y`); BR-9c hàng Tài liệu (`3-dan-y` · `implementer` thay `3-cau-truc-base`; sau `review-done`: cổng `dang`); câu 14, 15
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-docs` (`flow.conf` theo BR-16: cổng cuối dãy `dang` ghi ở cột `<sau>` của dòng `review-done` · `reviewer` — dòng agent cuối): (a) `Pipeline: Tài liệu`, `Trạng thái: Đã xác nhận`, mục 12 đã trả lời, `File đích: docs/guides/cai-dat.md` (file chưa có), `handoff/1-2-phan-tich.md`; (b) như (a) không có dòng `File đích`; (c) như (a) + `docs/guides/cai-dat.md` có khung heading + `handoff/3-dan-y.md`, không có `checkpoints.md`; (d) như (c) + `checkpoints.md` dòng `dan-y` · `user duyệt` · `2026-12-02`, chưa có `acceptance.md`; (e) hồ sơ đã qua lượt chạy cuối và `reviews/reviewer-done.md` ĐẠT (`verify --stage done` PASS), chưa đăng
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-docs`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT implementer · 3-dan-y … · output: …docs/guides/cai-dat.md…handoff/3-dan-y.md…`; không có `NEXT analyst · 3-cau-truc-base` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT analyst · phân tích chọn và ghi field File đích ở analysis.md mục 2`; không có `implementer` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint dan-y …` (ghi `checkpoints.md`); không in agent |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT test-designer · <bước 4> … · output: …acceptance.md…` |
| 5 | chạy `pipeline-check next <fixture (e)>` | có dòng `NEXT điều phối viên · đăng …` (theo `sj96-doc-writing`); không giao agent |

- **Bằng chứng phải nộp:** output sh + ps1 của 5 trạng thái; chiều FAIL trên bản trước T33
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-139 — next: Automation chạy khám phá theo field Khám phá và nguồn spec theo field Nguồn scenario
- **Nguồn:** R29, R17; R31 (`Khám phá` = `cùng phân tích` hoặc `cùng bước 3`, thiếu → cổng `field:Khám phá`; `Nguồn scenario` = `acceptance` hoặc `test-scenarios`, `nguon-spec` chỉ chạy khi `test-scenarios`, thiếu → cổng `field:Nguồn scenario`); BR-9c hàng Automation (`kham-pha` · `automation-engineer`; người làm task `automation-engineer`; sau `review-done`: `nguon-spec` · `test-designer` ∥ dòng 15); mục 9 (mâu thuẫn ma trận ↔ `pipelines/automation.md`); câu 14, 18
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-automation`: (a) `Pipeline: Automation`, `Khám phá: cùng phân tích`, phân tích còn lỗi, chưa có `exploration-*.md`; (b) `Khám phá: cùng bước 3`, `Trạng thái: Đã xác nhận`, mục 12 đã trả lời, `handoff/1-2-phan-tich.md`, mục 6.4 trống, chưa có `exploration-*.md`; (c) như (b) nhưng mục 2 không có dòng `Khám phá`; (d) có `freeze.ini`, `tasks.md` không cột `Agent`, T1 `todo` Output `tests/vi_steps.ts` (vùng `automation`); (e) hồ sơ đã qua `review-done` (`verify --stage done` PASS), `Nguồn scenario: test-scenarios`, chưa có `handoff/nguon-spec.md`; (f) như (e) với `Nguồn scenario: acceptance`; (g) như (e) nhưng mục 2 không có dòng `Nguồn scenario`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-automation`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | 2 dòng tiền tố `∥`: `NEXT analyst · 1-2-phan-tich …` và `NEXT automation-engineer · kham-pha … · output: …exploration-…md…`; `RESULT next: 2 việc` |
| 2 | chạy `pipeline-check next <fixture (b)>` | 2 dòng tiền tố `∥`: `NEXT analyst · 3-cau-truc-base …` và `NEXT automation-engineer · kham-pha …`; `RESULT next: 2 việc` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT analyst · phân tích chọn và ghi field Khám phá ở analysis.md mục 2`; không có `automation-engineer` |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT automation-engineer · task T1 …` |
| 5 | chạy `pipeline-check next <fixture (e)>` | có dòng `NEXT test-designer · nguon-spec …` (tiền tố `∥` cùng dòng Release của điều phối viên) |
| 6 | chạy `pipeline-check next <fixture (f)>` | không có dòng `nguon-spec`, không có `test-designer`; có dòng `NEXT điều phối viên · <Release> …` |
| 7 | chạy `pipeline-check next <fixture (g)>` | có dòng `NEXT analyst · phân tích chọn và ghi field Nguồn scenario ở analysis.md mục 2`; không có dòng `nguon-spec` |

- **Bằng chứng phải nộp:** output sh + ps1 của 7 trạng thái; chiều FAIL trên bản trước T33
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-140 — next: Dọn dẹp quét 4 nhóm, gộp báo cáo, phân tích rồi duyệt xoá
- **Nguồn:** R29, R17, R2 (quét do `analyst`), R3 (xoá theo `@approved` do `implementer`); BR-9c hàng Dọn dẹp (thứ tự câu 19: `quet-*` ∥ · `analyst` → cổng `gop` → `1-2-phan-tich` · `analyst` → cổng `duyet-xoa` thay dòng 3 → `4-acceptance` … như Feature); BR-9 (suy `Pipeline` từ tiền tố `housekeeping-`); câu 10, 19
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-housekeeping`, project giả có slug hồ sơ `housekeeping-20261202`: (a) thư mục hồ sơ rỗng, chưa có `docs/housekeeping/20261202-report-*.md`; (b) có đủ 4 file report nhóm đúng tên output của các dòng `quet-*` trong `flow.conf` + handoff tương ứng, chưa có `docs/housekeeping/20261202-report.md`; (c) như (b) + `20261202-report.md`, hồ sơ chưa có `analysis.md`; (d) như (c) + `analysis.md` `Pipeline: Dọn dẹp` phân tích không lỗi, mục 12 đã trả lời, `Trạng thái: Draft`, `handoff/1-2-phan-tich.md`, chưa có `docs/housekeeping/20261202-approved.txt`; (e) như (d) + `20261202-approved.txt`, mục 6.4 + 7 đủ (không lỗi bước 3), chưa có `acceptance.md`; (f) như (e) + bước 4–5, review kế hoạch xong, `freeze.ini`, `tasks.md` không cột `Agent`, T1 `todo` Output thao tác `xoá` `src/unused.ts`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-housekeeping`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | 4 dòng tiền tố `∥`, mỗi dòng `NEXT analyst · quet-<nhóm> … · output: docs/housekeeping/20261202-report-<nhóm>.md …` (4 nhóm khác nhau); không có `NEXT analyst · 1-2-phan-tich`; `RESULT next: 4 việc` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT điều phối viên · gộp … docs/housekeeping/20261202-report.md …`; không in agent |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT analyst · 1-2-phan-tich …`; không có dòng duyệt xoá |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT điều phối viên · <duyệt xoá> … docs/housekeeping/20261202-approved.txt …`; không có dòng `trình checkpoint 1` |
| 5 | chạy `pipeline-check next <fixture (e)>` | đúng 1 dòng `NEXT test-designer · <bước 4> … · output: …acceptance.md…` |
| 6 | chạy `pipeline-check next <fixture (f)>` | đúng 1 dòng `NEXT implementer · task T1 …` |

- **Bằng chứng phải nộp:** output sh + ps1 của 6 trạng thái; chiều FAIL trên bản trước T33
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-141 — next: Thiết kế test đi bảng độ phủ, checkpoint rồi review qc-manager
- **Nguồn:** R29; R31 (`File đích`); R32 (`checkpoint:do-phu`, `checkpoint:duyet`; cổng `changelog-project` qua bằng dòng `điều phối viên xong`); BR-9d hàng Thiết kế test ("sau cổng cuối: `RESULT next: 0 việc`"); 4.3 #4; câu 10, 14, 15, 16; `reviews/qc-manager.md` #1
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-testdesign`, slug hồ sơ `test-vi` (`flow.conf` theo BR-16: cổng cuối dãy `checkpoint:duyet` rồi `changelog-project` ghi ở cột `<sau>` của dòng `review-plan` · `reviewer` — dòng agent cuối): (a) thư mục hồ sơ rỗng; (b) `analysis.md` `Pipeline: Thiết kế test` không lỗi, mục 12 đã trả lời, `File đích: docs/tests/vi/test-scenarios.md` (file chưa có), `handoff/1-2-phan-tich.md`; (c) như (b) không có dòng `File đích`; (d) như (b) + file đích có mục 1–2 + `handoff/bang-do-phu.md`, không có `checkpoints.md`; (e) như (d) + `checkpoints.md` dòng `do-phu` · `user duyệt` · `2026-12-02`; (f) như (e) + file đích đủ scenario, `verify-tests` PASS, `handoff/viet-scenario.md`, chưa có `reviews/qc-manager.md`; (g) như (f) + `reviews/qc-manager.md` ĐẠT + `checkpoints.md` thêm dòng `duyet` · `user duyệt` · `2026-12-02`; (h) như (g) + `checkpoints.md` thêm dòng cuối `changelog-project` · `điều phối viên xong` · `2026-12-02`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-testdesign`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · 1-2-phan-tich …` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT test-designer · bang-do-phu … · output: …docs/tests/vi/test-scenarios.md…`; không có dòng trình checkpoint 1, không có dòng `acceptance.md`/`tasks.md` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT analyst · phân tích chọn và ghi field File đích ở analysis.md mục 2` |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint do-phu …` |
| 5 | chạy `pipeline-check next <fixture (e)>` | đúng 1 dòng `NEXT test-designer · viet-scenario … · xong khi: …verify-tests…` (chia module ∥ do điều phối viên cấp dải TS-id: một dòng kèm ghi chú) |
| 6 | chạy `pipeline-check next <fixture (f)>` | đúng 1 dòng `NEXT reviewer · … lăng kính qc-manager … · output: …reviews/qc-manager.md…` |
| 7 | chạy `pipeline-check next <fixture (g)>` | đúng 1 dòng `NEXT điều phối viên · changelog-project …` (ghi `CHANGELOG.md` project); không in agent |
| 8 | chạy `pipeline-check next <fixture (h)>` | không có dòng `NEXT`; `RESULT next: 0 việc` |

- **Bằng chứng phải nộp:** output sh + ps1 của 8 trạng thái; chiều FAIL trên bản trước T34
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-142 — next: Spike đọc Thư mục spike và giao phương án cho analyst
- **Nguồn:** R29; R31 (`Thư mục spike`); R32 (`checkpoint:cau-hoi`, `checkpoint:ket-luan`; cổng `don` qua bằng dòng `điều phối viên xong`); BR-9d hàng Spike; 4.3 #3; mục 9 (Spike `is_work_pipe`); câu 14, 16
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-spike` (`flow.conf` theo BR-16: cổng cuối dãy `don` ghi ở cột `<sau>` của dòng `ke-hoach-tong` · `analyst` — dòng agent cuối): (a) `analysis.md` `Pipeline: Spike`, mục 1–3 còn lỗi; (b) mục 1–3 không lỗi, `Thư mục spike: docs/spikes/20261202-cache/`, `handoff/1-3.md`, không có `checkpoints.md`; (c) như (b) nhưng không có dòng `Thư mục spike`; (d) như (b) + `checkpoints.md` dòng `cau-hoi` · `user duyệt` · `2026-12-02`, chưa có `option-*.md`; (e) như (d) + `option-1.md`, `option-2.md` + handoff, `docs/spikes/20261202-cache.md` (đã gộp), `checkpoints.md` thêm dòng `ket-luan` · `user duyệt`, `docs/work-plan.md` cập nhật + `handoff/ke-hoach-tong.md`, thư mục `docs/spikes/20261202-cache/` còn; (f) như (e) + `checkpoints.md` thêm dòng cuối `don` · `điều phối viên xong` · `2026-12-02`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-spike`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · 1-3 … · output: …analysis.md…` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint cau-hoi …`; không có dòng trình checkpoint 1, không có `test-designer` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT analyst · phân tích chọn và ghi field Thư mục spike ở analysis.md mục 2` |
| 4 | chạy `pipeline-check next <fixture (d)>` | dòng `NEXT analyst · option-<n> … · output: …docs/spikes/20261202-cache/option-<n>.md…` kèm ghi chú số phương án (mỗi phương án một phiên ∥ khi ≥ 3); không có `implementer` |
| 5 | chạy `pipeline-check next <fixture (e)>` | đúng 1 dòng `NEXT điều phối viên · don …` (xoá thư mục tạm); không in agent |
| 6 | chạy `pipeline-check next <fixture (f)>` | không có dòng `NEXT`; `RESULT next: 0 việc` |

- **Bằng chứng phải nộp:** output sh + ps1 của 6 trạng thái; chiều FAIL trên bản trước T34
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-143 — next: Thay đổi nhỏ giao điều phối viên làm trực tiếp
- **Nguồn:** R29; BR-16 (1) ("khai báo pipeline `pipeline.<Pipeline> = <file pipeline>` (vd `pipeline.Thay đổi nhỏ = pipelines/small-change.md`) … pipeline đã khai báo mà **không có dòng bước nào** → `next` in `NEXT điều phối viên · làm trực tiếp theo <file pipeline>` (luật chung, không nêu tên pipeline trong code)" — thay cổng `truc-tiep`, review lượt 2 `reviews/solution-architect.md` #5); BR-9d hàng Thay đổi nhỏ; 4.3 #13
- **Loại:** alternative
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-small`: `analysis.md` chỉ có mục 2 `Pipeline: Thay đổi nhỏ`; `skills/sj96-work-pipeline/flow.conf` của repo (chỉ đọc)
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-small`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc `flow.conf` | có dòng khai báo `pipeline.Thay đổi nhỏ = pipelines/small-change.md`; không có dòng bước nào của `Thay đổi nhỏ`; không còn tên cổng `truc-tiep` |
| 2 | chạy `pipeline-check next <fixture>` | đúng 1 dòng `NEXT điều phối viên · làm trực tiếp theo pipelines/small-change.md`; không có dòng `NEXT` cho 6 agent; `RESULT next: 1 việc` |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T29
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-144 — next: Sự cố đi giảm nhẹ, điều tra rồi postmortem
- **Nguồn:** R29; BR-9e hàng Sự cố (`1-3-giam-nhe` · `analyst` → cổng `giam-nhe` → `dieu-tra` · `analyst` → `postmortem` · `implementer`); R3; 4.3 #10
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-incident`, slug hồ sơ `inc-login` (`flow.conf` theo BR-16: cổng cuối dãy `checkpoint:dong` ghi ở cột `<sau>` của dòng `review-done` · `reviewer` — dòng agent cuối): (a) thư mục hồ sơ rỗng; (b) `analysis.md` `Pipeline: Sự cố` mục 1–3 không lỗi + `handoff/1-3-giam-nhe.md`, `report.md` mục Giảm nhẹ chưa có dòng; (c) như (b), mục Giảm nhẹ có dòng biện pháp kèm câu duyệt của user; (d) như (c) + `report.md` Timeline, Root cause + `handoff/dieu-tra.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-incident`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · 1-3-giam-nhe … · output: …analysis.md…handoff/1-3-giam-nhe.md…` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT điều phối viên · <trình biện pháp giảm nhẹ> …`; không in agent |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT analyst · dieu-tra … · output: …report.md…` |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT implementer · postmortem … · output: …report.md…` |

- **Bằng chứng phải nộp:** output sh + ps1 của 4 trạng thái; chiều FAIL trên bản trước T34
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-145 — next: Release qua phạm vi, chốt build, regression song song và chạy thật
- **Nguồn:** R29, R17; R32 (`checkpoint:pham-vi`, `go-no-go`; cổng `build`, `chay-that` qua bằng dòng `điều phối viên xong`, `chay-that` cần thêm `prod-runs.md` hợp lệ); BR-9e hàng Release (`1-3-pham-vi` · `analyst` → `checkpoint:pham-vi` → `build` → `regression` · `verifier` ∥ `regression-gauge` · `automation-engineer` → `release-notes` · `implementer` → `go-no-go` → `chay-that` → `review-done` · `reviewer`); 4.3 #10, #12; câu 16
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-release`, slug hồ sơ `rel-1-2` (`flow.conf` theo BR-16: Release không có cổng cuối dãy — dòng agent cuối `ke-hoach-tong` · `analyst` có cột `<sau>` trống; `build`, `go-no-go`, `chay-that` ở cột `<chờ>` của dòng agent đứng ngay sau mỗi cổng): (a) thư mục hồ sơ rỗng; (b) `analysis.md` `Pipeline: Release` mục 1–3 không lỗi + `report.md` mục Phạm vi + `handoff/1-3-pham-vi.md`, không có `checkpoints.md`; (c) như (b) + `checkpoints.md` dòng `pham-vi` · `user duyệt` · `2026-12-02`; (d) như (c) + `checkpoints.md` thêm dòng cuối `build` · `điều phối viên xong` · `2026-12-02`; (e) như (d) + `report.md` Regression + `handoff/regression.md`, `handoff/regression-gauge.md`, `report.md` release notes + `handoff/release-notes.md`, `checkpoints.md` thêm dòng `go-no-go` · `user duyệt`, chưa có `prod-runs.md`; (f) như (e) + `prod-runs.md` hợp lệ + `checkpoints.md` thêm dòng cuối `chay-that` · `điều phối viên xong`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-release`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · 1-3-pham-vi … · output: …analysis.md…report.md…` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint pham-vi …` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT điều phối viên · <chốt build ứng viên> …`; không có `NEXT verifier`, không có `NEXT automation-engineer` |
| 4 | chạy `pipeline-check next <fixture (d)>` | 2 dòng tiền tố `∥`: `NEXT verifier · regression …` và `NEXT automation-engineer · regression-gauge …`; `RESULT next: 2 việc` |
| 5 | chạy `pipeline-check next <fixture (e)>` | đúng 1 dòng `NEXT điều phối viên · trình lần chạy thật … prod-runs.md …`; không có `NEXT reviewer` |
| 6 | chạy `pipeline-check next <fixture (f)>` | đúng 1 dòng `NEXT reviewer · review-done …` |

- **Bằng chứng phải nộp:** output sh + ps1 của 6 trạng thái; chiều FAIL trên bản trước T34
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-146 — next: Phân tích chỉ có review-done rồi chờ quyết triển khai
- **Nguồn:** R29; R32 (`checkpoint:trien-khai`); BR-9e hàng Phân tích (`1-2-phan-tich` · `analyst` → câu hỏi → `review-done` · `reviewer` → cổng `checkpoint:trien-khai` → `ke-hoach-tong` · `analyst`)
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-analysis`: (a) `Pipeline: Phân tích`, phân tích còn lỗi; (b) `analysis.md` mục 1–13 không lỗi, mục 12 đã trả lời, `Trạng thái: Draft`, `handoff/1-2-phan-tich.md`; (c) như (b) + `reviews/reviewer-done.md` ĐẠT, không có `checkpoints.md`; (d) như (c) + `checkpoints.md` dòng `trien-khai` · `user duyệt` · `2026-12-02`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-analysis`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · 1-2-phan-tich …` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT reviewer · review-done … · output: …reviews/reviewer-done.md…`; không có dòng trình checkpoint 1, không có `test-designer` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint trien-khai …` |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT analyst · ke-hoach-tong … · output: …docs/work-plan.md…` |

- **Bằng chứng phải nộp:** output sh + ps1 của 4 trạng thái; chiều FAIL trên bản trước T34
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-147 — next: Review giao một phiên reviewer theo field Lăng kính, cổng xong ở dòng riêng
- **Nguồn:** R29; R31 (`Lăng kính`); R32 (`checkpoint:xac-nhan-comment`; cổng `dang` qua bằng dòng `điều phối viên xong` — câu 16); BR-9e hàng Review (`review` một phiên → `review-done` · `reviewer` (phiên mới — câu 1 = A) → cổng `checkpoint:xac-nhan-comment` → cổng `dang`; đổi tên checkpoint để không trùng cổng — điều phối viên chọn A 2026-12-02); R11
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-review` (`flow.conf` theo BR-16: cổng cuối dãy `checkpoint:xac-nhan-comment` rồi `dang` ghi ở cột `<sau>` của dòng `review-done` · `reviewer` — dòng agent cuối): (a) `Pipeline: Review` mục 1–3 không lỗi, `Lăng kính: tech-lead, security-auditor`, `handoff/1-3.md`, chưa có `reviews/`, `report.md`; (b) như (a) không có dòng `Lăng kính`; (c) như (a) + `reviews/tech-lead.md`, `reviews/security-auditor.md`, `report.md`, `handoff/review.md`, chưa có `reviews/reviewer-done.md`; (d) như (c) + `reviews/reviewer-done.md` ĐẠT, không có `checkpoints.md`; (e) như (d) + `checkpoints.md` dòng `xac-nhan-comment` · `user duyệt` · `2026-12-02`; (f) như (e) + `checkpoints.md` thêm dòng cuối `dang` · `điều phối viên xong` · `2026-12-02` (đã đăng lên PR)
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-review`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT reviewer · review …` nêu cả hai lăng kính `tech-lead`, `security-auditor`, `output:` gồm `reviews/tech-lead.md`, `reviews/security-auditor.md`, `report.md` (một phiên, không tách `∥`); `RESULT next: 1 việc` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT analyst · phân tích chọn và ghi field Lăng kính ở analysis.md mục 2`; không có `reviewer` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT reviewer · review-done … · output: …reviews/reviewer-done.md…` (dòng riêng, không gộp với dòng `review`) |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint xac-nhan-comment …` |
| 5 | chạy `pipeline-check next <fixture (e)>` | đúng 1 dòng `NEXT điều phối viên · đăng …` (lên PR); không giao agent |
| 6 | chạy `pipeline-check next <fixture (f)>` | không có dòng `NEXT`; `RESULT next: 0 việc` |

- **Bằng chứng phải nộp:** output sh + ps1 của 6 trạng thái; chiều FAIL trên bản trước T35
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-148 — next: Kiểm thử chạy song song verifier và automation-engineer sau checkpoint lượt chạy
- **Nguồn:** R29, R17; R32 (`checkpoint:luot-chay`); BR-9e hàng Kiểm thử (`chay` · `verifier` ∥ `chay-gauge` · `automation-engineer` → `bao-cao` · `verifier` → `ke-hoach-tong` · `analyst`)
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-testrun`: (a) `Pipeline: Kiểm thử` mục 1–3 không lỗi + `handoff/1-3.md`, không có `checkpoints.md`; (b) như (a) + `checkpoints.md` dòng `luot-chay` · `user duyệt` · `2026-12-02`; (c) như (b) + `handoff/chay.md`, `handoff/chay-gauge.md` (hai bước chạy đạt `xong khi`); (d) như (c) + `report.md` đủ + `handoff/bao-cao.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-testrun`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint luot-chay …` |
| 2 | chạy `pipeline-check next <fixture (b)>` | 2 dòng tiền tố `∥`: `NEXT verifier · chay …` và `NEXT automation-engineer · chay-gauge …`; `RESULT next: 2 việc` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT verifier · bao-cao … · output: …report.md…` |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT analyst · ke-hoach-tong …` |

- **Bằng chứng phải nộp:** output sh + ps1 của 4 trạng thái; chiều FAIL trên bản trước T35
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-149 — next: Audit bảo mật giao reviewer lăng kính security-auditor, cổng xong ở dòng riêng
- **Nguồn:** R29, R4; R32 (`checkpoint:pham-vi`); BR-9e hàng Audit bảo mật (`audit` · `reviewer` lăng kính `security-auditor` → `ke-hoach-tong` · `analyst` → `review-done` · `reviewer` (phiên mới)); R11
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-pipe-security`: (a) `Pipeline: Audit bảo mật` mục 1–3 không lỗi + `handoff/1-3.md`, không có `checkpoints.md`; (b) như (a) + `checkpoints.md` dòng `pham-vi` · `user duyệt` · `2026-12-02`; (c) như (b) + `report.md` + `handoff/audit.md`; (d) như (c) + `docs/work-plan.md` cập nhật + `handoff/ke-hoach-tong.md`, chưa có `reviews/reviewer-done.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-pipe-security`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint pham-vi …` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT reviewer · audit … lăng kính security-auditor … · output: …report.md…` |
| 3 | chạy `pipeline-check next <fixture (c)>` | đúng 1 dòng `NEXT analyst · ke-hoach-tong …` |
| 4 | chạy `pipeline-check next <fixture (d)>` | đúng 1 dòng `NEXT reviewer · review-done … · output: …reviews/reviewer-done.md…` (dòng riêng với dòng `audit`) |

- **Bằng chứng phải nộp:** output sh + ps1 của 4 trạng thái; chiều FAIL trên bản trước T35
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-150 — Mọi giá trị Pipeline có dòng khai báo trong flow.conf
- **Nguồn:** R29 ("mỗi giá trị `Pipeline` hợp lệ (`pipe_lists` + Thay đổi nhỏ) có …"); BR-16 (1) (mỗi pipeline của bảng chọn pipeline một dòng `pipeline.<Pipeline> = <file pipeline>`; pipeline không có dòng bước → làm trực tiếp theo file đó); BR-9d (chỉ Thay đổi nhỏ không có agent); câu 10 (B); review lượt 2 `reviews/solution-architect.md` #5
- **Loại:** happy
- **Severity:** s2
- **Area:** a1
- **Kỹ thuật:** EP
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/flow.conf`; danh sách giá trị `Pipeline` của `pipe_lists` trong `pipeline-check.sh` + `Thay đổi nhỏ` (24 giá trị); bản sao tạm `flow.conf` cho chiều FAIL
- **Cách verify:** sh `conformance.sh` · case mới `process-flow-conf-all-pipelines`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy case trên repo | mỗi giá trị trong 24 có đúng 1 dòng `pipeline.<Pipeline> = <file>` và file đó tồn tại; 23 pipeline có agent có ≥ 1 dòng bước; chỉ `Thay đổi nhỏ` không có dòng bước; case PASS |
| 2 | xoá dòng `pipeline.Refactor = …` khỏi bản sao `flow.conf`, chạy lại | case FAIL, nêu `Refactor` thiếu khai báo |
| 3 | khôi phục, đổi file của `pipeline.Refactor` thành đường dẫn không có, chạy lại | case FAIL, nêu `Refactor` và đường dẫn |
| 4 | khôi phục, xoá mọi dòng bước `Refactor` (giữ khai báo) khỏi bản sao, chạy lại | case FAIL, nêu `Refactor` không có dòng bước (sẽ bị coi là làm trực tiếp) |

- **Bằng chứng phải nộp:** output hai chiều; chiều FAIL trên bản trước T29
- **Dọn dẹp:** case dùng bản sao tạm
- **Tự động hoá:** sh `conformance.sh` · `process-flow-conf-all-pipelines`

### TS-151 — next: task Review code Có đã bàn giao giao song song verifier và reviewer tech-lead
- **Nguồn:** R30 ("task `Có` đã bàn giao → thêm dòng `∥ reviewer · lăng kính tech-lead · review code T<n>` cạnh dòng `verifier`"); BR-9 dòng 11; 4.3 #11; câu 11 (B); `reviews/qc-manager.md` #2
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-11r`: như `next-11` (TS-67) nhưng T1 `Review code` = `Có`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-11r`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | 2 dòng tiền tố `∥`: `NEXT verifier · <kiểm task T1> … · output: …handoff/verify-T1.md…` và `NEXT reviewer · lăng kính tech-lead · review code T1 … · output: …handoff/review-T1.md…`; `RESULT next: 2 việc` |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T6
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-152 — Cột Review code sai giá trị bị verify báo lỗi, thiếu cột chỉ cảnh báo
- **Nguồn:** R30 ("`verify --stage plan` kiểm giá trị ∈ {`Có`, `Không`} khi có cột; thiếu cột (hồ sơ cũ — U4) → không lỗi, `next` in `WARN tasks.md không có cột Review code — điều phối viên tự quyết review code`"); câu 11 (B)
- **Loại:** error
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EP
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** (a) fixture `tasks.md` có cột `Review code`: T1 `Có`, T2 `Không`, T3 `Có lẽ`; (b) fixture `next-11w`: có `freeze.ini`, `tasks.md` không có cột `Review code`, T1 `doing` có `handoff/T1.md`
- **Cách verify:** sh `conformance.sh` · case mới `tasks-review-code-column` + `next` (fixture `next-11w`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <fixture (a)> --stage plan` | đúng 1 lỗi về cột `Review code`, chỉ ra T3 và giá trị `Có lẽ`; không có lỗi cột `Review code` cho T1, T2 |
| 2 | đổi T3 thành `Không`, chạy lại | không còn lỗi cột `Review code` |
| 3 | chạy `pipeline-check verify <fixture (b)> --stage plan` | không có lỗi nào về cột `Review code` |
| 4 | chạy `pipeline-check next <fixture (b)>` | có dòng `WARN tasks.md không có cột Review code — điều phối viên tự quyết review code`; đúng 1 dòng `NEXT verifier …`; không có `NEXT reviewer` |

- **Bằng chứng phải nộp:** output 4 lượt (sh + ps1 cho bước 4); chiều FAIL trên bản trước T6
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `tasks-review-code-column`, `next`

### TS-153 — next: hồ sơ ghi Checkpoint 1 đã duyệt kiểu cũ không bị trình lại checkpoint 1
- **Nguồn:** BR-9 dòng 3 ("`Trạng thái:` chứa `Checkpoint 1 đã duyệt` (hồ sơ kiểu cũ)"); 3.5 "Hồ sơ đang làm dở ghi `Trạng thái: Checkpoint 1 đã duyệt …`"; câu 12; U4; `reviews/solution-architect.md` #2
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST, EG
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-cp1-old`: Feature, mục 12 đã trả lời, dòng `> Trạng thái: Checkpoint 1 đã duyệt (bảng gộp: user 2026-12-01; câu hỏi mở 1–5: user 2026-12-02).` (chép từ `agent-consolidation/analysis.md:4`), mục 6.4 trống, không có `acceptance.md`/`tasks.md`, có `handoff/1-2-phan-tich.md`; hồ sơ thật `docs/features/agent-consolidation` (chỉ đọc)
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-cp1-old`) + chạy tay trên hồ sơ thật
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | đúng 1 dòng `NEXT analyst · <bước 3> …`; không có dòng `NEXT điều phối viên · trình checkpoint 1` |
| 2 | chạy `pipeline-check next docs/features/agent-consolidation` | không có dòng `NEXT điều phối viên · trình checkpoint 1` |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản chỉ nhận `Đã xác nhận` (bản trước T5 hoặc fixture đảo điều kiện)
- **Dọn dẹp:** trap xoá fixture; bước 2 chỉ đọc
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-154 — next: hồ sơ Draft đã có acceptance hoặc tasks coi checkpoint 1 đã qua
- **Nguồn:** BR-9 dòng 3 ("hồ sơ đã có file của bước sau checkpoint 1 (`acceptance.md` hoặc `tasks.md`)"); câu 12; U4
- **Loại:** edge
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** DT, ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-cp1-files`: (a) Feature, `Trạng thái: Draft`, mục 12 đã trả lời, mục 6.4 + 7 đủ (không lỗi bước 3), có `acceptance.md` không lỗi, chưa có `tasks.md`; (b) Feature, `Trạng thái: Draft`, mục 12 đã trả lời, mục 6.4 + 7 đủ, có `tasks.md`, chưa có `acceptance.md`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-cp1-files`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · <bước 5> …`; không có dòng `trình checkpoint 1` |
| 2 | chạy `pipeline-check next <fixture (b)>` | đúng 1 dòng `NEXT test-designer · <bước 4> …`; không có dòng `trình checkpoint 1` |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản chỉ nhận `Đã xác nhận`
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-155 — Dòng Ghi hộ trong handoff đúng dạng được chấp nhận, sai dạng bị báo lỗi
- **Nguồn:** BR-15 ("`verify` chấp nhận handoff có `Ghi hộ:` đúng dạng trên, lỗi khi sai dạng (vd thiếu `(host chặn)`)"); BR-12 ("`Ghi hộ:` không đổi `Agent:`"); R23; 3.5 "Host chặn cả Write lẫn `cp` + Edit"; câu 13
- **Loại:** error
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EP
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** fixture Feature có `handoff/1-2-phan-tich.md` ≤ 30 dòng, đủ 4 mục, `Bước:` đúng; 5 biến thể: (a) `Agent: analyst` + `Ghi hộ: điều phối viên 2026-12-02 (host chặn)`; (b) `Agent: analyst` + `Ghi hộ: điều phối viên 2026-12-02` (thiếu `(host chặn)`); (c) `Agent: analyst` + `Ghi hộ: điều phối viên 02/12/2026 (host chặn)` (ngày sai định dạng); (d) `Agent: analyst` + `Ghi hộ: analyst 2026-12-02 (host chặn)` (người ghi không phải điều phối viên); (e) `Agent: điều phối viên` + `Ghi hộ: điều phối viên 2026-12-02 (host chặn)` (`Agent:` bị đổi)
- **Cách verify:** sh `conformance.sh` · `handoff-checks`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <fixture (a)> --stage plan` | không có lỗi nào về `handoff/1-2-phan-tich.md` |
| 2 | chạy với (b) | đúng 1 lỗi nêu `handoff/1-2-phan-tich.md` và dòng `Ghi hộ` |
| 3 | chạy với (c) | đúng 1 lỗi nêu `handoff/1-2-phan-tich.md` và dòng `Ghi hộ` |
| 4 | chạy với (d) | đúng 1 lỗi nêu `handoff/1-2-phan-tich.md` và dòng `Ghi hộ` |
| 5 | chạy với (e) | lỗi `handoff/1-2-phan-tich.md: Agent 'điều phối viên' không phải chủ bước (analyst)` |

- **Bằng chứng phải nộp:** output 5 biến thể (sh + ps1); chiều FAIL trên bản trước T7
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `handoff-checks`

### TS-156 — Sáu agent không ghi được checkpoints.md
- **Nguồn:** R32 ("**Chỉ điều phối viên ghi** (vùng `checkpoints = docs/features/*/checkpoints.md` trước `zone.docs`, không agent nào có quyền ghi — như `prodrun`)"; "case `guard-scope`: 6 agent ghi `docs/features/a/checkpoints.md` → 2"); R27 (`read = *`); câu 15
- **Loại:** error
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-4
- **Dữ liệu kiểm thử:** 6 agent `analyst`, `test-designer`, `implementer`, `automation-engineer`, `verifier`, `reviewer`; Write `docs/features/a/checkpoints.md`; Bash `cp skills/sj96-work-pipeline/templates/checkpoints.md docs/features/a/checkpoints.md`; Read `docs/features/a/checkpoints.md`
- **Cách verify:** sh `guard-scope.test.sh` · case mới `checkpoints-zone`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | gọi `guard-scope.sh --agent <agent>` với Write `docs/features/a/checkpoints.md`, lần lượt 6 agent | cả 6 lần exit 2, thông báo nêu vùng `checkpoints` |
| 2 | gọi `guard-scope.sh --agent <agent>` với lệnh `cp` ở trên, lần lượt 6 agent | cả 6 lần exit 2 |
| 3 | gọi `guard-scope.sh --agent analyst` với Write `docs/features/a/analysis.md` | exit 0 (vùng `checkpoints` không nuốt file khác của hồ sơ) |
| 4 | gọi `guard-scope.sh --agent analyst` với Read `docs/features/a/checkpoints.md` | exit 0 |

- **Bằng chứng phải nộp:** output; chiều FAIL trên bản trước T3 (bước 1–2 exit 0 vì file thuộc `docs`)
- **Dọn dẹp:** trap của test
- **Tự động hoá:** sh `guard-scope.test.sh` · `checkpoints-zone`

### TS-157 — next lấy dòng cuối file có tên checkpoint để quyết định
- **Nguồn:** R32 ("`next` coi cổng `checkpoint:<tên>` đã qua khi **dòng cuối cùng trong file** có tên `<tên>` là `user duyệt` (câu 20: file chỉ ghi thêm ở cuối, không sửa/xoá dòng cũ)"; "không có dòng → `NEXT điều phối viên · trình checkpoint <tên>`"); BR-16 (cổng `checkpoint:<tên>`); 3.5 "Checkpoint giữa chừng … đã được user duyệt"; câu 15, 20
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-checkpoint` dùng `flow.conf` fixture riêng (T30 Rủi ro): dòng `a` · `analyst` → cổng `checkpoint:dan-y` → dòng `b` · `implementer`; hồ sơ đã xong bước `a` (có `handoff/a.md`); 4 biến thể `checkpoints.md`: (a) không có file; (b) một dòng `dan-y` · `user duyệt` · `2026-12-02`; (c) hai dòng theo thứ tự trong file: `dan-y` · `user duyệt` · `2026-12-03`, rồi `dan-y` · `user không duyệt` · `2026-12-02` · `<lý do>` (dòng cuối có ngày nhỏ hơn — kiểm rằng thứ tự dòng quyết định, không phải ngày); (d) hai dòng theo thứ tự trong file: `dan-y` · `user không duyệt` · `2026-12-03`, rồi `dan-y` · `user duyệt` · `2026-12-01`; (e) như (b) rồi thêm dòng cuối của tên khác `ket-luan` · `user không duyệt` · `2026-12-03` (dòng cuối của file không mang tên `dan-y`)
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-checkpoint`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT điều phối viên · trình checkpoint dan-y → user duyệt → ghi checkpoints.md`; không có dòng `implementer` |
| 2 | chạy với (b) | đúng 1 dòng `NEXT implementer · b …`; không có dòng trình checkpoint `dan-y` |
| 3 | chạy với (c) | như bước 1 (dòng cuối có tên `dan-y` là `user không duyệt` → chưa qua) |
| 4 | chạy với (d) | như bước 2 (dòng cuối có tên `dan-y` là `user duyệt` → qua) |
| 5 | chạy với (e) | như bước 2 (chỉ xét dòng có tên `dan-y`) |

- **Bằng chứng phải nộp:** output sh + ps1 của 5 biến thể; chiều FAIL trên bản trước T30
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-158 — verify kiểm định dạng checkpoints.md và template tồn tại
- **Nguồn:** R32 ("template tồn tại"; bảng 4 cột `Checkpoint`, `Kết quả`, `Ngày`, `Ghi chú`; `Kết quả` ∈ {`user duyệt`, `user không duyệt`, `điều phối viên xong`}; cổng do điều phối viên làm `chay-that`, `build`, `dang`, `changelog-project`, `don`, `release` ghi dòng `điều phối viên xong` — câu 16, BR-16; `Ngày` `yyyy-mm-dd`; `Checkpoint` = tên cổng trong `flow.conf`; "`verify` (mọi stage) kiểm định dạng khi file có mặt"; "dòng sai định dạng/tên lạ → lỗi `verify`")
- **Loại:** error
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EP
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/templates/checkpoints.md`; fixture hồ sơ có pipeline mà `flow.conf` (fixture riêng) có cổng `checkpoint:dan-y`; 6 biến thể `checkpoints.md`: (a) không có file; (b) đúng 4 cột + dòng `dan-y` · `user duyệt` · `2026-12-02` · `"đồng ý dàn ý"`; (c) thiếu cột `Ghi chú`; (d) `Kết quả` = `đồng ý`; (e) `Ngày` = `02/12/2026`; (f) `Checkpoint` = `khong-co` (không phải cổng `checkpoint:<tên>` của pipeline trong `flow.conf`, không phải cổng của điều phối viên); (g) dòng `chay-that` · `điều phối viên xong` · `2026-12-02` · `"chạy pha 1 staging"` (pipeline fixture có cổng `chay-that`); (h) dòng `release` · `điều phối viên xong` · `2026-12-02` (pipeline fixture có cổng `release`)
- **Cách verify:** sh `conformance.sh` · case mới `checkpoints-file`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc `templates/checkpoints.md` | tồn tại; có bảng 4 cột `Checkpoint`, `Kết quả`, `Ngày`, `Ghi chú` đúng thứ tự; ghi chú "chỉ điều phối viên ghi, ngay sau khi user duyệt", chỉ ghi thêm ở cuối, không sửa/xoá dòng cũ; nêu 3 giá trị `Kết quả` |
| 2 | chạy `pipeline-check verify <fixture (a)> --stage plan` | không có lỗi nào về `checkpoints.md` |
| 3 | chạy với (b) | không có lỗi nào về `checkpoints.md` |
| 4 | chạy lần lượt với (c), (d), (e), (f) | mỗi biến thể đúng 1 lỗi nêu `checkpoints.md` và cột/giá trị sai |
| 5 | chạy (f) với `--stage done` | cùng lỗi như bước 4 (kiểm ở mọi stage) |
| 6 | chạy với (g) | không có lỗi nào về `checkpoints.md` (`điều phối viên xong` và tên cổng của điều phối viên hợp lệ) |
| 7 | chạy với (h) | không có lỗi nào về `checkpoints.md` (`release` là tên cổng hợp lệ) |

- **Bằng chứng phải nộp:** output từng biến thể (sh + ps1); chiều FAIL trên bản trước T30
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `checkpoints-file`

### TS-159 — next thiếu field lựa chọn trả bước về analyst
- **Nguồn:** R31 ("Thiếu field mà bước kế tiếp cần → `next` không đoán, in `NEXT analyst · phân tích chọn và ghi field <tên> ở analysis.md mục 2` (cổng `field:<tên>`)"); BR-16 (cổng `field:<tên>` — cổng duy nhất do `analyst` mở); 3.5; câu 14
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** ST
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-field-missing` dùng `flow.conf` fixture riêng (T31 làm trước T28): dòng `x` · `implementer` chờ cổng `field:Kiểm bằng`; hồ sơ phân tích không lỗi, mục 12 đã trả lời: (a) mục 2 không có `Kiểm bằng`; (b) mục 2 có `Kiểm bằng: unit test`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-field-missing`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT analyst · phân tích chọn và ghi field Kiểm bằng ở analysis.md mục 2`; không có dòng `implementer`; `RESULT next: 1 việc` |
| 2 | chạy với (b) | đúng 1 dòng `NEXT implementer · x …`; không có dòng `field Kiểm bằng` |
| 3 | lặp bước 1–2 với `flow.conf` fixture cho từng field còn lại trong 6 field (`Thư mục spike`, `File đích`, `Lăng kính`, `Khám phá`, `Nguồn scenario`; mỗi field một dòng chờ cổng `field:<tên>`), hồ sơ thiếu rồi có field đó với giá trị hợp lệ | thiếu: đúng 1 dòng `NEXT analyst · phân tích chọn và ghi field <tên> ở analysis.md mục 2`; có: dòng của bước chờ, không có dòng `field <tên>` |

- **Bằng chứng phải nộp:** output sh + ps1 của 6 field; chiều FAIL trên bản trước T31
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-160 — verify báo giá trị lạ của field lựa chọn, không bắt buộc khi thiếu
- **Nguồn:** R31 ("`verify` kiểm giá trị khi field có mặt, không bắt buộc khi thiếu (U4)"; "giá trị lạ → lỗi `verify`"); giá trị hợp lệ theo R31: `Kiểm bằng` ∈ {`unit test`, `Gauge`}, `Lăng kính` ⊂ 6 ID lăng kính, `Khám phá` ∈ {`cùng phân tích`, `cùng bước 3`}, `Nguồn scenario` ∈ {`acceptance`, `test-scenarios`} (câu 18), `Thư mục spike` dạng `docs/spikes/<yyyymmdd>-<slug>/`
- **Loại:** error
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EP
- **Chuẩn bị môi trường:** ENV-5
- **Dữ liệu kiểm thử:** fixture `analysis.md` mục 2, 7 biến thể: (a) không có field nào trong 6 field; (b) hợp lệ: `Kiểm bằng: Gauge`, `Thư mục spike: docs/spikes/20261202-cache/`, `File đích: docs/guides/x.md`, `Lăng kính: tech-lead, qc-manager`, `Khám phá: cùng bước 3`, `Nguồn scenario: test-scenarios`; (c) `Kiểm bằng: e2e`; (d) `Lăng kính: tech-lead, planner`; (e) `Khám phá: sau`; (f) `Thư mục spike: docs/spike/cache/`; (g) `Nguồn scenario: spec`
- **Cách verify:** sh `conformance.sh` · case mới `scope-choice-fields`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check verify <fixture (a)> --stage plan` | không có lỗi nào về 6 field |
| 2 | chạy với (b) | không có lỗi nào về 6 field |
| 3 | chạy với (c) | đúng 1 lỗi nêu field `Kiểm bằng` và giá trị `e2e` |
| 4 | chạy với (d) | đúng 1 lỗi nêu field `Lăng kính` và giá trị `planner` |
| 5 | chạy với (e) | đúng 1 lỗi nêu field `Khám phá` và giá trị `sau` |
| 6 | chạy với (f) | đúng 1 lỗi nêu field `Thư mục spike` và giá trị `docs/spike/cache/` |
| 7 | chạy với (g) | đúng 1 lỗi nêu field `Nguồn scenario` và giá trị `spec` |

- **Bằng chứng phải nộp:** output từng biến thể (sh + ps1); chiều FAIL trên bản trước T31
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `scope-choice-fields`

### TS-161 — Luật chọn unit test hay Gauge có trong bước phân tích và template
- **Nguồn:** R31 ("**Luật chọn mặc định** (ghi ở `steps/1-2-phan-tich.md`): thay đổi/lỗi ở tầng code (logic, script, thư viện) → `unit test`; UI/UX + chức năng người dùng thấy → `Gauge`; áp cho bước tái hiện của Sửa lỗi và cột `Agent` của mọi task test (unit test → `implementer`; Gauge → spec `test-designer`, step implementation `automation-engineer`)"); T31 (comment mục 2 template); câu 14 (nguyên văn user: "code thì unit test, ui/ux + function thì gauge")
- **Loại:** review
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/steps/1-2-phan-tich.md`, `skills/sj96-work-pipeline/templates/feature-analysis.md`; bản `2c38f07` của hai file để so
- **Cách verify:** review
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc mục lựa chọn trong `steps/1-2-phan-tich.md` | có luật: tầng code (logic, script, thư viện) → `unit test`; UI/UX + chức năng người dùng thấy → `Gauge`; áp cho bước tái hiện Sửa lỗi và cột `Agent` của mọi task test (unit test → `implementer`; Gauge → spec `test-designer`, step implementation `automation-engineer`) |
| 2 | đọc cùng mục | nêu pipeline nào cần field nào trong 6 field (`Kiểm bằng` — Sửa lỗi; `Thư mục spike` — Spike; `File đích` — Tài liệu, Thiết kế test; `Lăng kính` — Review; `Khám phá`, `Nguồn scenario` — Automation) và thiếu field thì `next` trả về `analyst` |
| 3 | đọc comment mục 2 của `templates/feature-analysis.md` | liệt kê 6 field, pipeline dùng, giá trị hợp lệ (`unit test`/`Gauge`; ID lăng kính; `cùng phân tích`/`cùng bước 3`; `acceptance`/`test-scenarios`; `docs/spikes/<yyyymmdd>-<slug>/`) |

- **Bằng chứng phải nộp:** trích dẫn file:dòng trên bản sửa; trích dẫn bản `2c38f07` không có các nội dung trên (chiều FAIL)
- **Dọn dẹp:** Không cần — chỉ đọc
- **Tự động hoá:** không — kiểm nội dung luật cần người đọc

### TS-162 — next: task có cột Agent là điều phối viên không giao cho agent
- **Nguồn:** R24 ("giá trị `điều phối viên` → dòng `NEXT điều phối viên`"; "`next` in `NEXT điều phối viên · task T<n>`, không giao agent"); 4.3 #14; `reviews/tech-lead.md` #2
- **Loại:** alternative
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** ST, DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-10d`: Feature, có `freeze.ini`; `tasks.md` có cột `Agent`: T1 `todo` `điều phối viên` Output `CHANGELOG.md` (vùng `release`), T2 `todo` `implementer` Output `src/a.ts`, cùng đợt `waves`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-10d`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture>` | 2 dòng tiền tố `∥`: `NEXT điều phối viên · task T1 …` và `NEXT implementer · task T2 …`; không có dòng `NEXT implementer · task T1`; `RESULT next: 2 việc` |

- **Bằng chứng phải nộp:** output sh + ps1; chiều FAIL trên bản trước T6
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-163 — Template task và bước 5 có cột Agent, Review code kèm tiêu chí
- **Nguồn:** R30 ("template `templates/task-breakdown.md` + `steps/5-break-task.md` ghi cột và tiêu chí"; "Có: task lớn có logic, hoặc chạm module lõi — script kiểm, hook, quyền, vùng `core` — hoặc xoá"); R24 (cột `Agent`, `analyst` điền ở bước 5)
- **Loại:** happy
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/templates/task-breakdown.md`, `skills/sj96-work-pipeline/steps/5-break-task.md`; bản sao tạm của template cho chiều FAIL
- **Cách verify:** sh `conformance.sh` · case mới `process-tasks-template-columns`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | đọc tiêu đề bảng Tổng quan của template | có cột `Agent` và `Review code` |
| 2 | tìm trong `steps/5-break-task.md` | có giá trị hợp lệ của `Agent` (`implementer`, `automation-engineer`, `điều phối viên` — khi Output thuộc vùng không agent nào ghi) và tiêu chí `Review code: Có` (task lớn có logic, hoặc chạm module lõi: script kiểm, hook, quyền, vùng `core`; hoặc xoá) |
| 3 | xoá tạm cột `Review code` khỏi bản sao template, chạy lại | case FAIL |

- **Bằng chứng phải nộp:** output hai chiều; chiều FAIL trên bản trước T6
- **Dọn dẹp:** case dùng bản sao tạm
- **Tự động hoá:** sh `conformance.sh` · `process-tasks-template-columns`

### TS-164 — orchestration nêu điều phối viên ghi checkpoints.md sau mỗi checkpoint giữa chừng
- **Nguồn:** R32 ("Chỉ điều phối viên ghi"; "`Kết quả` ∈ {`user duyệt`, `user không duyệt`}"); analysis mục 7 nhóm X (`orchestration.md` — điều phối viên ghi `checkpoints.md` sau mỗi checkpoint giữa chừng); 3.5 "Checkpoint giữa chừng … đã được user duyệt"
- **Loại:** happy
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/orchestration.md`; bản sao tạm cho chiều FAIL
- **Cách verify:** sh `conformance.sh` · case mới `process-orchestration-checkpoints`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | tìm trong `orchestration.md` | có câu: sau mỗi checkpoint giữa chừng (user duyệt hoặc không duyệt), điều phối viên ghi một dòng vào `docs/features/<slug>/checkpoints.md` theo `templates/checkpoints.md`, tên = cổng `checkpoint:<tên>` trong `flow.conf`; agent không ghi file này |
| 2 | xoá tạm câu đó khỏi bản sao, chạy lại | case FAIL |

- **Bằng chứng phải nộp:** output hai chiều; chiều FAIL trên bản trước T12
- **Dọn dẹp:** case dùng bản sao tạm
- **Tự động hoá:** sh `conformance.sh` · `process-orchestration-checkpoints`

### TS-165 — Code next không rẽ nhánh theo tên pipeline
- **Nguồn:** R29 ("`next` dùng cùng một bộ máy cho mọi pipeline …, không rẽ nhánh theo tên pipeline trong code"; "case `process-next-no-pipeline-branch`: code `next` (sh + ps1) nằm giữa marker `next:begin`/`next:end`, grep 24 tên `Pipeline` trong vùng đó → 0 (bảng tiền tố slug → Pipeline dùng lại `pipe_lists`, nằm ngoài marker) — FAIL khi thêm một nhánh `if (PIPE == "Sửa lỗi")` vào vùng đó"); BR-16; T5
- **Loại:** non-functional
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/scripts/pipeline-check.sh`, `pipeline-check.ps1`; danh sách 24 giá trị `Pipeline` (`pipe_lists` + `Thay đổi nhỏ`); bản sao tạm của hai script cho chiều FAIL
- **Cách verify:** sh `conformance.sh` · case mới `process-next-no-pipeline-branch`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | tìm marker trong từng script | mỗi file có đúng một cặp `next:begin` / `next:end`, `next:begin` đứng trước |
| 2 | grep 24 tên `Pipeline` trong vùng giữa hai marker của từng file | 0 dòng khớp ở cả sh và ps1; case PASS |
| 3 | thêm vào vùng marker của bản sao sh một nhánh so `PIPE` với `"Sửa lỗi"`, chạy lại | case FAIL, nêu file + `Sửa lỗi` |
| 4 | thêm vào vùng marker của bản sao ps1 một nhánh so `$pipe` với `'Sửa lỗi'`, chạy lại | case FAIL, nêu file + `Sửa lỗi` |
| 5 | xoá dòng `next:end` khỏi bản sao sh, chạy lại | case FAIL (thiếu marker — không lách được bằng cách bỏ marker) |

- **Bằng chứng phải nộp:** output các chiều; chiều FAIL trên bản trước T5 (chưa có marker)
- **Dọn dẹp:** case dùng bản sao tạm
- **Tự động hoá:** sh `conformance.sh` · `process-next-no-pipeline-branch`

### TS-166 — next: cổng chạy thật cần cả dòng điều phối viên xong lẫn prod-runs.md hợp lệ
- **Nguồn:** R32 ("**Cổng do điều phối viên làm** (`chay-that`, …): xong thì điều phối viên ghi thêm một dòng `<tên cổng>` · `điều phối viên xong`; `next` đọc như cổng checkpoint; riêng `chay-that` còn cần `prod-runs.md` hợp lệ"); BR-16 (cổng `chay-that`); BR-9c hàng Migration; 4.3 #12; câu 16; T28
- **Loại:** edge
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** DT
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** fixture `next-chay-that`: `Pipeline: Migration`, đã `freeze`, mọi task `done`, changelog đã gộp, lượt chạy cuối xong (`verify --stage done` chỉ còn lỗi thiếu `reviews/reviewer-done.md`, có `handoff/final.md`); 4 biến thể: (a) `prod-runs.md` hợp lệ, `checkpoints.md` không có dòng `chay-that`; (b) `checkpoints.md` dòng cuối `chay-that` · `điều phối viên xong` · `2026-12-02`, không có `prod-runs.md`; (c) như (b) nhưng `prod-runs.md` có mặt và sai định dạng (`verify` báo lỗi); (d) `prod-runs.md` hợp lệ + `checkpoints.md` dòng cuối `chay-that` · `điều phối viên xong` · `2026-12-02`
- **Cách verify:** sh `conformance.sh` · `next` (fixture `next-chay-that`)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <fixture (a)>` | đúng 1 dòng `NEXT điều phối viên · trình lần chạy thật …`; không có `NEXT reviewer` |
| 2 | chạy với (b) | như bước 1 |
| 3 | chạy với (c) | như bước 1 |
| 4 | chạy với (d) | đúng 1 dòng `NEXT reviewer · review-done …`; không có dòng chạy thật |

- **Bằng chứng phải nộp:** output sh + ps1 của 4 biến thể; chiều FAIL trên bản trước T28
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

### TS-167 — flow.conf có checkpoint trùng tên cổng trong cùng pipeline bị báo lỗi
- **Nguồn:** R32 ("`next` coi cổng `checkpoint:<tên>` đã qua khi **dòng cuối cùng trong file** có tên `<tên>` là `user duyệt`"; cổng điều phối viên ghi dòng `<tên cổng>` · `điều phối viên xong` cùng file) — hai tên trùng trong một pipeline làm dòng `điều phối viên xong` che dòng `user duyệt`; BR-16; BR-9e hàng Review (checkpoint đổi tên `xac-nhan-comment`, cổng giữ `dang` — điều phối viên chọn A 2026-12-02)
- **Loại:** error
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EP, EG
- **Chuẩn bị môi trường:** ENV-1
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/flow.conf`; bản sao tạm cho chiều FAIL: (a) thêm vào cột `chờ` một dòng của Review cổng `checkpoint:dang` (cùng pipeline đã có cổng `dang`); (b) thêm vào một dòng của Release cổng `checkpoint:build` (cùng pipeline đã có cổng `build`); (c) thêm vào một dòng của Spike cổng `checkpoint:dang` (pipeline Spike không có cổng `dang`)
- **Cách verify:** sh `conformance.sh` · case mới `process-flow-conf-gate-names`
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy case trên `flow.conf` của repo | không pipeline nào có tên `checkpoint:<tên>` trùng một cổng `<tên>` khác của chính pipeline đó; case PASS |
| 2 | chạy với bản sao (a) | case FAIL, nêu `Review` và `dang` |
| 3 | chạy với bản sao (b) | case FAIL, nêu `Release` và `build` |
| 4 | chạy với bản sao (c) | case PASS (trùng tên chỉ là lỗi khi cùng pipeline) |

- **Bằng chứng phải nộp:** output các chiều; chiều FAIL trên bản trước T35
- **Dọn dẹp:** case dùng bản sao tạm
- **Tự động hoá:** sh `conformance.sh` · `process-flow-conf-gate-names`

### TS-168 — next nhận nhiều hồ sơ một lần in từng khối như gọi riêng
- **Nguồn:** R15 ("Nhận **một hoặc nhiều** hồ sơ (`next <hồ sơ> [<hồ sơ>…]`): một hồ sơ → output như trên; nhiều hồ sơ → mỗi hồ sơ một khối mở đầu bằng dòng `== <đường dẫn hồ sơ>`, cuối cùng một dòng `RESULT next:` tổng"; "gọi nhiều hồ sơ một lần cho cùng từng khối như gọi riêng"); `reviews/technical-consultant.md` #4; T5
- **Loại:** alternative
- **Severity:** s2
- **Area:** a2
- **Kỹ thuật:** EP, EG
- **Chuẩn bị môi trường:** ENV-6
- **Dữ liệu kiểm thử:** 3 fixture có sẵn: `next-01` (TS-54, 1 việc), `next-07b` (TS-61, 3 việc ∥), `next-02` (TS-55, 1 việc `user`); đường dẫn `docs/features/khong-co` (không tồn tại)
- **Cách verify:** sh `conformance.sh` · `next` (gọi nhiều hồ sơ)
- **Bước:**

| # | Hành động | Expected |
|---|---|---|
| 1 | chạy `pipeline-check next <next-01>` (một hồ sơ) | không có dòng bắt đầu bằng `==`; output và `RESULT` giống TS-54 (BR-10) |
| 2 | chạy riêng từng hồ sơ `next-01`, `next-07b`, `next-02`, giữ các dòng `NEXT`/`WARN` của từng lần | 3 bộ dòng tham chiếu |
| 3 | chạy `pipeline-check next <next-01> <next-07b> <next-02>` | đúng 3 khối theo thứ tự tham số, mỗi khối mở đầu bằng dòng `== <đường dẫn như đã truyền>`; các dòng `NEXT`/`WARN` của mỗi khối giống hệt bộ tham chiếu của hồ sơ đó ở bước 2; không có `RESULT` riêng từng khối; dòng cuối đúng `RESULT next: 5 việc · 3 hồ sơ`; exit 0 |
| 4 | chạy `pipeline-check next <next-01> docs/features/khong-co <next-02>` | khối thứ hai có dòng `== docs/features/khong-co` và đúng một dòng `FAIL <lý do>`; khối `next-01` và `next-02` in đủ như bước 2; dòng cuối đúng `RESULT next: FAIL 1/3 hồ sơ lỗi · 2 việc`; exit 1 |
| 5 | lặp bước 3 và 4 bằng `pipeline-check.ps1` và so với bản sh (cmp + exit code) | giống hệt từng byte, cùng exit code |

- **Bằng chứng phải nộp:** output bước 1–5; chiều FAIL trên bản trước T5
- **Dọn dẹp:** trap xoá fixture
- **Tự động hoá:** sh `conformance.sh` · `next`

## 3. Checklist
- [ ] C-01 `sh skills/sj96-work-pipeline/tests/conformance.sh` PASS (R12, mục 1)
- [ ] C-02 `sh skills/sj96-work-pipeline/tests/guard-scope.test.sh` PASS
- [ ] C-03 `sh skills/sj96-work-pipeline/tests/process-pipelines.sh` PASS
- [ ] C-04 `pipeline-check lint` PASS, gồm nhóm `agents` (`agents-sync --check`) (R1, R12)
- [ ] C-05 Mỗi case mới hoặc đổi kỳ vọng (TS-01…TS-07, TS-10…TS-21, TS-27…TS-32, TS-34…TS-36, TS-53) và **mọi scenario từ TS-54 trở đi** (gồm TS-165…TS-168) đã chạy hai chiều: FAIL trên bản lỗi/bản trước task đưa vào hành vi (bản ghi ở "Bằng chứng phải nộp" của từng scenario; không ghi thì bản `2c38f07`), PASS trên bản sửa; scenario làm tay/review (ENV-7, `review`): expected không thoả trên bản trước task, thoả trên bản sửa, trích dẫn cả hai. Ngoại lệ — scenario regression giữ hành vi cũ TS-84, TS-92, TS-94, TS-123, TS-124: PASS trên cả hai bản (chứng minh không đổi). Lệnh + kết quả ghi trong `changelog/T<n>.md` (R12, R25, AGENTS.md#Test; `reviews/qc-manager.md` #6)
- [ ] C-06 Thứ tự thay đổi: dòng xoá 9 agent nguồn + 9 khối `scope.conf` nằm sau mọi dòng sửa chỗ gọi/giao việc + test (BR-8, lesson S1) — kiểm trong `changelog.md` của feature
- [ ] C-07 `generated/` chỉ thay đổi qua `agents-sync` (mọi file có header `Sinh bởi agents-sync`)
- [ ] C-08 Sửa `.ps1` (`pipeline-check.ps1`) giữ UTF-8 BOM; sửa cả `.sh` lẫn `.ps1` cùng thông báo (AGENTS.md#Bảo trì)
- [ ] C-09 Hồ sơ này qua `verify --stage plan` với 4 lăng kính `solution-architect`, `tech-lead`, `qc-manager`, `technical-consultant` (mức Cao — 7 Biện pháp (5)), làm trong một phiên `reviewer` (ngoại lệ — analysis Giả định 7, user đồng ý 2026-12-02)
- [ ] C-10 `docs/work-plan.md` W3 cập nhật cổng review: 4 lăng kính (mục 9), số phiên theo Giả định 7 (điều phối viên)
- [ ] C-11 Mọi case `next` (TS-54…TS-76, TS-83, TS-125, TS-128…TS-149, TS-151…TS-154, TS-157, TS-159, TS-162, TS-166, TS-168 — gồm cả lần gọi nhiều hồ sơ) và mọi case `verify` mới (TS-82, TS-87…TS-91, TS-126, TS-127, TS-152, TS-155, TS-158, TS-160) chạy bằng cả `pipeline-check.sh` và `pipeline-check.ps1`, output giống nhau từng byte (R15, R29, TS-77, AGENTS.md#Bảo trì)
- [ ] C-12 Sửa `agents-sync.ps1` giữ UTF-8 BOM; sửa cả `agents-sync.sh` lẫn `.ps1` (R26, AGENTS.md#Bảo trì)
- [ ] C-13 Hồ sơ này có `handoff/<bước>.md` cho mọi bước làm sau khi `next` + handoff có hiệu lực, và `verify` không báo lỗi handoff (R19)
