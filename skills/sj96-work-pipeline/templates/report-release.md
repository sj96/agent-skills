# Release <phiên bản> — Báo cáo

<!-- Đặt tại docs/features/rel-<slug>/report.md (pipeline Release). verifier viết Regression, implementer viết release notes và phần còn lại;
     điều phối viên ghi quyết định Go/No-go của user và nhật ký chạy thật ở prod-runs.md cùng thư mục.
     verify --stage report kiểm: đủ 6 mục ## dưới đây (đúng chữ), mỗi mục không rỗng, không còn <...>; prod-runs.md hợp lệ.
     Xoá comment này khi dùng. -->

## Phạm vi
Lấy từ `docs/work-plan.md` — chỉ hạng mục `Xong` (`verify --stage done` PASS).

| Hạng mục | Slug | Pipeline | Thay đổi với người dùng | `verify --stage done` |
|---|---|---|---|---|
| <W3> | <`so-du`> | <Feature> | <thấy số dư ở màn chính> | <PASS 2026-11-30> |

- **Không vào release này:** <hạng mục + lý do>
- **Release notes:** <đường dẫn `CHANGELOG.md` mục phiên bản / bản cho người dùng>

## Regression
Chạy trên đúng build sẽ triển khai.

- **Build:** <phiên bản, commit, artifact>
- **Môi trường:** <staging, thiết bị/trình duyệt>

| Bộ | Tổng | PASS | FAIL | BLOCKED | Báo cáo |
|---|---|---|---|---|---|
| <unit + lint> | <1 240> | <1 240> | <0> | <0> | <`reports/unit.xml`> |
| <Gauge regression (s1–s2, mọi area)> | <186> | <186> | <0> | <0> | <`reports/json-report/result.json`> |

- **Lỗi còn mở:** <S1–S4 + ticket, hoặc "Không có">

## Go/No-go
- **Đề xuất:** <Go | No-go | Go có điều kiện> — <lý do: số liệu Regression, rủi ro còn lại>
- **Quyết định:** <user duyệt 2026-12-01: "go" — chỉ user quyết; điều phối viên ghi nguyên văn>

## Triển khai
Theo thứ tự môi trường; mỗi lần chạy trên môi trường thật có dòng trong `prod-runs.md`.

| # | Môi trường | Cách triển khai | Smoke sau triển khai | Dòng prod-runs |
|---|---|---|---|---|
| 1 | <staging> | <helm upgrade app 2.4.0> | <5/5 PASS> | <—> |
| 2 | <prod> | <canary 10% → 100%> | <5/5 PASS> | <Lần 1, 2> |

## Theo dõi sau triển khai
| Chỉ số | Ngưỡng | Thời gian theo dõi | Kết quả |
|---|---|---|---|
| <tỉ lệ 5xx> | <dưới 0.5%> | <2 giờ sau 100%> | <0.08%> |
| <p95 `/balance`> | <dưới 300 ms> | <2 giờ> | <210 ms> |

## Rollback
- **Cách rollback:** <lệnh/quy trình, đã thử trên staging ngày ...>
- **Điều kiện kích hoạt:** <vượt ngưỡng nào ở mục Theo dõi>
- **Đã dùng:** <Không | Có — lần nào, prod-runs dòng nào, kết quả>
