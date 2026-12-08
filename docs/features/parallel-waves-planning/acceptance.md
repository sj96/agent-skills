# Parallel waves planning — Acceptance

> **Trạng thái:** DRAFT · **Version:** v2 · **Đóng băng:** chưa
> (v1 lưu ở `acceptance-v1.md` — restart vì ghi FROZEN nhầm trước `verify done`)

## 1. Độ phủ
| Nguồn | Nội dung | Scenario |
|---|---|---|
| R1,R2 | Snapshot + verify | C-01, C-02 |
| R3 | Batch brief | TS-01 |
| R1 | Hai task chung file | TS-02 |

## 2. Test scenario

### TS-01 — Fixture 4 task path tách, snapshot khớp waves
- **Nguồn:** R3
- **Loại:** happy
- **Severity:** s1
- **Area:** a4
- **Chuẩn bị môi trường:** repo skill, `sh` trong PATH
- **Dữ liệu kiểm thử:** fixture `waves-snap-t` trong `conformance.sh`
- **Cách verify:** `conformance.sh` bước `plan_waves_snap`
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | verify plan thiếu section waves | FAIL có thông báo thiếu mục |
| 2 | Thêm snapshot đúng N | verify plan PASS |
| 3 | Đổi N sai | FAIL không khớp waves |

- **Bằng chứng phải nộp:** output bước `plan_waves_snap`
- **Dọn dẹp:** fixture xoá trong conformance

### TS-02 — Hai task chung Đường dẫn
- **Nguồn:** R1
- **Loại:** boundary
- **Severity:** s2
- **Area:** a4
- **Chuẩn bị môi trường:** tasks.md giả 2 task todo chung `src/x.ts`
- **Dữ liệu kiểm thử:** bảng Output trùng path
- **Cách verify:** `pipeline-check waves`
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Chạy waves | Dòng `chung file` và không gộp cùng đợt trong bảng tóm tắt analyst |

- **Bằng chứng phải nộp:** stdout waves
- **Dọn dẹp:** không cần

## 3. Checklist
- [ ] C-01 `conformance.sh` PASS (`plan_waves_snap`)
- [ ] C-02 `verify --stage plan` trên fixture: thiếu/sai snapshot → FAIL; đủ + N khớp → PASS
- [ ] C-03 `pipeline-check lint --project .` PASS