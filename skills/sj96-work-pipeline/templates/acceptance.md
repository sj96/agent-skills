# <Tên feature> — Acceptance

> **Trạng thái:** DRAFT · **Version:** v1 · **Đóng băng:** chưa
> Phân tích: [analysis.md](analysis.md) · Hash: `freeze.ini` (do script `freeze` tạo — không tự sửa dòng trạng thái)
>
> ⚠️ Khi FROZEN: CẤM sửa file này. Scenario sai/không thể đạt → bắt đầu lại pipeline từ bước 1 (skill `sj96-work-pipeline`).

## 1. Độ phủ

Mọi dòng phải có ít nhất 1 scenario. Thiếu → chưa được đóng băng.

| Nguồn (analysis.md) | Nội dung | Scenario |
|---|---|---|
| R1 | | TS-01, TS-02 |
| Luồng chính 4.1 | | |
| Edge case 4.3 #1 | | |
| Error case 4.4 #1 | | |
| Regression: <luồng hiện có> | | |

## 2. Test scenario

### TS-01 — <tên ngắn, mô tả hành vi được kiểm tra>
- **Nguồn:** R1, 4.1
- **Loại:** happy | alternative | edge | boundary | error | regression | non-functional | review
- **Severity:** s1 | s2 | s3 (hậu quả khi FAIL — skill sj96-test-design mục 6)
- **Area:** a1 | a2 | a3 | a4 (độ rộng ảnh hưởng; mọi mức đều bắt buộc PASS)
- **Chuẩn bị môi trường:** <môi trường/build (staging, bản nào), thiết bị/trình duyệt, cấu hình/feature flag, tài khoản + quyền, service phụ thuộc/mock — và cách dựng>
- **Dữ liệu kiểm thử:** <giá trị cụ thể, vd: `amount = 10000`, `phone = 0912345678` — và cách tạo (API seed, script, token :phone, có sẵn ở staging)>
- **Cách verify:** unit test | integration test | lệnh `<cmd>` | ARTEMIS/ADB trên `<device>` (làm tay/thăm dò) | review thủ công | gauge `<spec>` (xem TS-02)
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | | |
| 2 | | |

- **Bằng chứng phải nộp:** <output lệnh / tên test / screenshot / trace id>
- **Dọn dẹp:** <xoá dữ liệu đã tạo, khôi phục cấu hình/flag, đăng xuất, trả thiết bị về trạng thái đầu — hoặc `Không cần — <lý do>`>

### TS-02 — <scenario tự động hoá bằng Gauge: bước, data, expected nằm trong spec — ở đây chỉ giữ truy vết>
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Chuẩn bị môi trường:** <môi trường, thiết bị, flag, tài khoản — env/<môi trường>/*.properties + hook>
- **Cách verify:** gauge `specs/<nhóm>/<tính năng>/<nội dung>.spec`
- **Dọn dẹp:** <teardown của spec / hook AfterScenario xoá gì — hoặc `Không cần — <lý do>`>

Spec có scenario mang tag `ts-02` (+ tag tính năng ở dòng Tags đầu spec). Spec, concept cùng thư mục và concept dùng chung mà spec gọi (dưới `specs.dir`, kể cả gián tiếp) đóng băng cùng file này; bằng chứng = báo cáo JSON của Gauge trong lượt chạy cuối.

## 3. Checklist

### Definition of Done chung
- [ ] C-01 `pipeline-check lint` PASS (format, code, types, docs, architecture, tests — không liệt kê lại ở đây)
- [ ] C-02 Không còn TODO/FIXME/code debug tạm do task này thêm
- [ ] C-03 Không có try/catch nuốt lỗi, hardcode, test bị skip để "cho qua"
- [ ] C-04 `analysis.md` khớp với thực tế triển khai

### Riêng cho output này
- [ ] C-10 <vd: đúng format người dùng ở bước 2 cần; copy/text khớp Figma; response khớp API contract>
