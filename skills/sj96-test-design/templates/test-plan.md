# <Phạm vi> — Test plan

> Version: v1 · Ngày: <YYYY-MM-DD> · Duyệt: <user> · Nguồn: <analysis.md / Jira epic / release>
> Ngắn gọn có chủ đích: mỗi dòng trỏ tới tài liệu hoặc lệnh cụ thể. Không viết lý thuyết.

## 1. Mục tiêu & phạm vi
| | Nội dung |
|---|---|
| Mục tiêu | <kết quả cần chứng minh, vd: "luồng chuyển tiền mới không làm sai số dư"> |
| Trong phạm vi | <feature, màn hình, API, nền tảng> |
| Ngoài phạm vi | <và lý do> |

## 2. Rủi ro → chiến lược
Mức theo thang S1–S4 (hậu quả nếu lỗi lọt ra production).

| # | Rủi ro | Mức | Khả năng | Cách test (mức test · kỹ thuật) | Ở đâu / bằng gì | Severity · Area |
|---|---|---|---|---|---|---|
| 1 | <trừ tiền 2 lần khi mạng chập chờn> | S1 | trung bình | <E2E · ST + EG> | <`docs/.../test-scenarios.md` TS-05..08 · ARTEMIS> | s1 · a2 |

## 3. Mức & loại test
| Loại | Phạm vi | Thực hiện bởi | Tự động | File / lệnh |
|---|---|---|---|---|
| Unit / integration | | dev / agent | có | <`npm test`> |
| API | | agent (skill `sj96-api-testing`) | có | |
| UI / E2E web | <trình duyệt × viewport> | agent (skill `sj96-web-automation`) / tester | một phần | <`npx gauge run --tags "web" specs`> |
| UI / E2E mobile | | agent (skill `sj96-mobile-automation`) / tester | một phần | <`npx gauge run --tags "mobile" specs`> |
| Thăm dò (exploratory) | | tester | không | <charter: ...> |
| Non-functional | <hiệu năng / bảo mật / truy cập> | | | |

## 4. Môi trường & dữ liệu
| Thứ cần | Chi tiết | Ai chuẩn bị | Sẵn sàng |
|---|---|---|---|
| Môi trường | <dev / staging, URL, build> | | |
| Thiết bị | <model, OS> | | |
| Tài khoản test | <loại tài khoản, số dư, quyền> | | |
| Dữ liệu / cấu hình | <feature flag, mock> | | |

## 5. Tiêu chí vào / ra
| Tiêu chí | Điều kiện (đo được) |
|---|---|
| Vào | <build đã deploy staging · test scenario đã `verify-tests` PASS · dữ liệu test sẵn sàng> |
| Ra | <100% s1 PASS · ≥ 95% s2 PASS, phần FAIL có ticket · 0 lỗi S1/S2 mở · regression vùng ảnh hưởng PASS> |
| Dừng test | <lỗi S1 chặn luồng chính · môi trường không ổn định> |

## 6. Thứ tự thực hiện & ước lượng
| Bước | Việc | Phụ thuộc | Ước lượng |
|---|---|---|---|
| 1 | Smoke (s1 & a1/a2) | build | |
| 2 | Test scenario feature (s1, s2) | bước 1 PASS | |
| 3 | Regression vùng ảnh hưởng | bước 1 PASS | |
| 4 | Thăm dò + s3 | | |

## 7. Báo cáo
| Nội dung | Ở đâu | Định dạng |
|---|---|---|
| Kết quả từng scenario | <`tasks.md` mục Kết quả acceptance / Jira> | PASS / FAIL / BLOCKED + bằng chứng |
| Lỗi | <Jira, mức S1–S4> | |
| Tổng kết | <tóm tắt release> | tỉ lệ PASS, lỗi mở theo mức, rủi ro còn lại |

## 8. Giả định & phụ thuộc
-
