# Gộp QC agent — Acceptance

> **Trạng thái:** FROZEN · **Version:** v1 · **Đóng băng:** 2026-12-08
> Phân tích: [analysis.md](analysis.md)
>
> ⚠️ Khi FROZEN: CẤM sửa file này.

## 1. Độ phủ

| Nguồn | Nội dung | Scenario |
|---|---|---|
| R1 | 5 agent, xoá 2 agent cũ | TS-01, TS-02, TS-03 |
| R2 | Thân `qc-engineer` + hook scope | TS-04 |
| R3 | `flow.conf` + Output theo vai + orchestration | TS-05, TS-06 |
| R4 | Cột Agent + verify plan FAIL tên cũ | TS-07, TS-08 |
| R5 | `waves` đếm `qc-engineer` | TS-09 |
| R6 | Setup upgrade/rollback fixture | TS-10 |
| R7 | Docs 5 agent, lăng kính qc-manager giữ | TS-11 |
| 4.3 #1 | Task implementer không đổi | TS-12 |
| Regression | conformance + lint project | TS-13 |

## 2. Test scenario

### TS-01 — Thư mục agents nguồn còn đúng 5 file
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s1
- **Area:** a1
- **Chuẩn bị môi trường:** Clone repo tại commit feature W6; PATH có `Git\bin` trên Windows.
- **Dữ liệu kiểm thử:** Thư mục `skills/sj96-workflow-setup/agents/`.
- **Cách verify:** lệnh `ls skills/sj96-workflow-setup/agents/` (hoặc tương đương PowerShell).
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Liệt kê file `*.md` trong `agents/` | Đúng 5 file: `analyst.md`, `implementer.md`, `qc-engineer.md`, `verifier.md`, `reviewer.md` |
| 2 | Kiểm tra không tồn tại | Không có `test-designer.md`, `automation-engineer.md` |

- **Bằng chứng phải nộp:** output lệnh liệt kê.
- **Dọn dẹp:** Không cần.

### TS-02 — agents-sync --check PASS
- **Nguồn:** R1, R3
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Chuẩn bị môi trường:** Repo sau TS-01.
- **Dữ liệu kiểm thử:** —
- **Cách verify:** lệnh `sh skills/sj96-workflow-setup/scripts/agents-sync.sh --check` (và bản ps1 nếu conformance so sh↔ps).
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Chạy `agents-sync --check` | Exit 0; không báo lệch flow/scope/generated |

- **Bằng chứng phải nộp:** output đầy đủ.
- **Dọn dẹp:** Không cần.

### TS-03 — Generated mỗi công cụ đúng 5 agent
- **Nguồn:** R1
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Chuẩn bị môi trường:** Sau `agents-sync` (không `--check`).
- **Dữ liệu kiểm thử:** `generated/cursor`, `codex`, `opencode`, `copilot`.
- **Cách verify:** review thủ công + đếm file.
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Đếm agent trong từng `generated/<tool>/` | Mỗi thư mục 5 file agent; có `qc-engineer`; không có `test-designer`, `automation-engineer` |

- **Bằng chứng phải nộp:** bảng đếm 4 công cụ.
- **Dọn dẹp:** Không cần.

### TS-04 — guard-scope agent qc-engineer gộp quyền ghi
- **Nguồn:** R2
- **Loại:** happy
- **Severity:** s1
- **Area:** a3
- **Chuẩn bị môi trường:** `guard-scope.test.sh` đã cập nhật case.
- **Dữ liệu kiểm thử:** Fixture trong `skills/sj96-work-pipeline/tests/guard-scope.test.sh`.
- **Cách verify:** lệnh `sh skills/sj96-work-pipeline/tests/guard-scope.test.sh`.
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Chạy guard-scope test suite | PASS; case `qc-engineer` ghi được `acceptance`/`spec`/`automation`/`handoff` theo scope; không còn case bắt buộc tên `test-designer`/`automation-engineer` làm việc |

- **Bằng chứng phải nộp:** dòng `GUARD-SCOPE: PASS`.
- **Dọn dẹp:** Không cần.

### TS-05 — flow.conf không còn người làm test-designer / automation-engineer
- **Nguồn:** R3
- **Loại:** happy
- **Severity:** s1
- **Area:** a1
- **Chuẩn bị môi trường:** Repo W6.
- **Dữ liệu kiểm thử:** `skills/sj96-work-pipeline/flow.conf`.
- **Cách verify:** lệnh `rg 'test-designer|automation-engineer' skills/sj96-work-pipeline/flow.conf` (hoặc grep).
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Grep hai tên trong `flow.conf` | 0 dòng (hoặc chỉ comment header archive — nếu có phải ghi rõ trong changelog) |
| 2 | Grep `qc-engineer` trong cột người làm | Mọi bước trước đây giao hai agent cũ đã thành `qc-engineer`; điều kiện `Agent=` dùng `qc-engineer` |

- **Bằng chứng phải nộp:** output grep.
- **Dọn dẹp:** Không cần.

### TS-06 — next Feature bước 4 giao qc-engineer
- **Nguồn:** R3, U1
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Chuẩn bị môi trường:** Fixture hồ sơ Feature hợp lệ sau bước 3 (vd `docs/features/login` trong conformance hoặc fixture `qc-agent` khi đủ file).
- **Dữ liệu kiểm thử:** Trạng thái `handoff/3-cau-truc-base.md` có, chưa `4-acceptance`.
- **Cách verify:** lệnh `pipeline-check next <feature>`.
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Chạy `next` | Có dòng `NEXT qc-engineer · 4-acceptance` |
| 2 | Kiểm tra không có | Không `NEXT test-designer` / `NEXT automation-engineer` |

- **Bằng chứng phải nộp:** output `next`.
- **Dọn dẹp:** Không cần.

### TS-07 — verify plan FAIL Agent=test-designer
- **Nguồn:** R4
- **Loại:** error
- **Severity:** s2
- **Area:** a2
- **Chuẩn bị môi trường:** Fixture `tasks.md` có cột Agent với `test-designer`.
- **Dữ liệu kiểm thử:** Hồ sơ Feature tạm trong conformance: bảng Tổng quan một dòng `Agent= test-designer`.
- **Cách verify:** lệnh `pipeline-check verify <feature> --stage plan`.
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | verify plan | `RESULT: FAIL`; message chứa Agent không hợp lệ / `test-designer` |

- **Bằng chứng phải nộp:** output verify.
- **Dọn dẹp:** Xoá fixture tạm.

### TS-08 — verify plan FAIL Agent=automation-engineer
- **Nguồn:** R4
- **Loại:** error
- **Severity:** s2
- **Area:** a2
- **Chuẩn bị môi trường:** Giố TS-07 với `automation-engineer`.
- **Dữ liệu kiểm thử:** Fixture tương tự TS-07, cột Agent = `automation-engineer`.
- **Cách verify:** verify plan.
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | verify plan | FAIL; không chấp nhận `automation-engineer` |

- **Bằng chứng phải nộp:** output.
- **Dọn dẹp:** Xoá fixture.

### TS-09 — waves đếm task qc-engineer cho snapshot
- **Nguồn:** R5
- **Loại:** happy
- **Severity:** s2
- **Area:** a2
- **Chuẩn bị môi trường:** Hồ sơ ≥4 task `implementer`/`qc-engineer` todo, path Output tách.
- **Dữ liệu kiểm thử:** `docs/features/qc-agent/tasks.md` sau freeze (hoặc fixture conformance `plan-waves`).
- **Cách verify:** `pipeline-check waves` + verify plan snapshot.
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Chạy waves trên fixture | PASS; text/script đề cập `qc-engineer` thay `automation-engineer` trong đếm ngưỡng snapshot |

- **Bằng chứng phải nộp:** output waves + case conformance cập nhật PASS.
- **Dọn dẹp:** Không cần.

### TS-10 — Setup upgrade 6 agent → 5 agent (fixture)
- **Nguồn:** R6
- **Loại:** regression
- **Severity:** s2
- **Area:** a3
- **Chuẩn bị môi trường:** HOME giả; conformance case mở rộng từ W3.
- **Dữ liệu kiểm thử:** Fixture `setup-upgrade-15-to-6` / output log `removed agent` trong conformance.
- **Cách verify:** bước conformance `setup-upgrade-*`.
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Chạy case upgrade | In `removed agent test-designer`, `removed agent automation-engineer`; còn 5 agent |
| 2 | Rollback case (nếu có) | Theo kỳ vọng case — ghi trong task T8 |

- **Bằng chứng phải nộp:** log conformance.
- **Dọn dẹp:** HOME giả conformance dọn.

### TS-11 — README và AGENTS template liệt kê 5 agent
- **Nguồn:** R7
- **Loại:** review
- **Severity:** s2
- **Area:** a4
- **Chuẩn bị môi trường:** Repo W6.
- **Dữ liệu kiểm thử:** `README.md`, `skills/sj96-project-init/templates/AGENTS.md`, `orchestration.md`.
- **Cách verify:** review thủ công + grep.
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Đọc `README.md` bảng Agent | 5 agent làm việc; `qc-engineer` mô tả gộp thiết kế + automation |
| 2 | Đọc `sj96-project-init/templates/AGENTS.md` | Không còn `test-designer` / `automation-engineer` trong danh sách agent |
| 3 | grep orchestration giao việc | Không giao `test-designer`/`automation-engineer` (trừ changelog lịch sử) |

- **Bằng chứng phải nộp:** trích dòng.
- **Dọn dẹp:** Không cần.

### TS-12 — Task implementer giữ nguyên trong next
- **Nguồn:** 4.3 #1
- **Loại:** regression
- **Severity:** s2
- **Area:** a2
- **Chuẩn bị môi trường:** Fixture task `Agent=implementer`.
- **Dữ liệu kiểm thử:** Hồ sơ có ít nhất một task `implementer` + `todo`, handoff đủ bước tới giai đoạn triển khai.
- **Cách verify:** `next` sau freeze.
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | next với task T implementer todo | `NEXT implementer · task T<n>` |

- **Bằng chứng phải nộp:** output next.
- **Dọn dẹp:** Không cần.

### TS-13 — conformance + pipeline-check lint --project . PASS
- **Nguồn:** Regression
- **Loại:** non-functional
- **Severity:** s1
- **Area:** a1
- **Chuẩn bị môi trường:** PATH `Git\bin`; đủ thời gian chạy conformance (~6 phút).
- **Dữ liệu kiểm thử:** Repo root `workflow`; skill paths `skills/sj96-work-pipeline/`.
- **Cách verify:** lệnh `sh skills/sj96-work-pipeline/tests/conformance.sh` và `pipeline-check lint --project .`.
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | conformance | `CONFORMANCE: PASS` |
| 2 | lint project | PASS |

- **Bằng chứng phải nộp:** dòng PASS cuối mỗi lệnh.
- **Dọn dẹp:** Không cần.

## 3. Checklist

### Definition of Done chung
- [ ] C-01 `pipeline-check lint --project .` PASS
- [ ] C-02 Không TODO/FIXME debug do W6
- [ ] C-03 Không skip test để che FAIL
- [ ] C-04 `analysis.md` khớp triển khai

### Riêng W6
- [ ] C-10 `verify --stage done` trên `docs/features/qc-agent` PASS (mọi TS + checklist)
- [ ] C-11 VERSION + CHANGELOG repo patch đồng bộ conformance
- [ ] C-12 `docs/work-plan.md` W6 = Xong khi done
