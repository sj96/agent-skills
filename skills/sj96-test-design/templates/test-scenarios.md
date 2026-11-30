# <Đối tượng test> — Test scenarios

> Phạm vi: <feature / module / API> · Nguồn: <analysis.md / Jira / Figma> · Cập nhật: <YYYY-MM-DD>
> Kỹ thuật: EP phân vùng · BVA giá trị biên · DT bảng quyết định · ST chuyển trạng thái · PW pairwise · EG error guessing · UC luồng use case
> Kiểm: `pipeline-check verify-tests <file này> --analysis <analysis.md>`

## 1. Độ phủ

| Nguồn | Điều cần kiểm | Scenario |
|---|---|---|
| R1 | <điều kiện test rút từ R1> | TS-01, TS-02 |
| Ảnh hưởng: <phụ thuộc> | <regression> | TS-03 |

## 2. Phân tích kỹ thuật
Chỉ giữ mục của kỹ thuật thực sự dùng. Mỗi dòng trỏ tới TS-id.

### 2.1 Phân vùng & giá trị biên (EP, BVA)
| Input | Vùng hợp lệ | Vùng không hợp lệ | Giá trị biên | Scenario |
|---|---|---|---|---|
| <số tiền> | <10.000–50.000.000> | << 10.000; > 50.000.000; không phải số; rỗng> | <9.999 · 10.000 · 10.001 · 49.999.999 · 50.000.000 · 50.000.001> | |

### 2.2 Bảng quyết định (DT)
| Điều kiện / Hành động | Rule 1 | Rule 2 | Rule 3 |
|---|---|---|---|
| <điều kiện A> | Y | Y | N |
| <điều kiện B> | Y | N | – |
| → <kết quả> | | | |
| Scenario | | | |

### 2.3 Chuyển trạng thái (ST)
| Từ | Sự kiện | Đến | Hợp lệ | Scenario |
|---|---|---|---|---|
| <Chờ thanh toán> | <thanh toán thành công> | <Đã thanh toán> | có | |
| <Đã thanh toán> | <thanh toán lại> | <giữ nguyên, báo lỗi> | không | |

### 2.4 Pairwise (PW)
Tham số: <A (a1, a2) · B (b1, b2, b3) · C (c1, c2)> — cách sinh: <tự lập / lệnh công cụ>
| # | A | B | C | Scenario |
|---|---|---|---|---|

### 2.5 Error guessing (EG)
| Nguồn | Lỗi có thể xảy ra | Scenario |
|---|---|---|
| <lesson S1 / L3 · debt D2 · bug JIRA-123 · danh sách lỗi hay gặp> | | |

## 3. Test scenario

### TS-01 — <hành vi được kiểm, cụ thể>
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** EP, UC
- **Chuẩn bị môi trường:** <môi trường/build (staging, bản nào), thiết bị/trình duyệt, cấu hình/feature flag, tài khoản + quyền, service phụ thuộc/mock — và cách dựng>
- **Dữ liệu kiểm thử:** <giá trị cụ thể, vd: `amount = 10000`, `phone = 0912345678` — và cách tạo (API seed, script, token :phone, có sẵn ở staging)>
- **Cách verify:** <manual | ARTEMIS trên `<device>` | API test | unit/integration test>
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | | |

- **Bằng chứng phải nộp:** <screenshot / trace id / output lệnh / tên test>
- **Dọn dẹp:** <xoá dữ liệu đã tạo, khôi phục cấu hình/flag, đăng xuất, trả thiết bị về trạng thái đầu — hoặc `Không cần — <lý do>`>
- **Tự động hoá:** không

### TS-02 — <scenario tự động hoá: bước nằm trong spec Gauge, ở đây chỉ giữ truy vết>
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** UC
- **Chuẩn bị môi trường:** <môi trường, thiết bị, flag, tài khoản — env/<môi trường>/*.properties + hook>
- **Tự động hoá:** gauge `specs/<nhóm>/<tính năng>/<nội dung>.spec`
- **Dọn dẹp:** <teardown của spec / hook AfterScenario xoá gì — hoặc `Không cần — <lý do>`>
