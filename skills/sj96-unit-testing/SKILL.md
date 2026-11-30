---
name: sj96-unit-testing
description: Unit test (và integration test trong service) cho mọi stack — tên test truy vết tới quy tắc/requirement, sinh bằng kỹ thuật sj96-test-design, ngưỡng coverage trong lint, mutation testing cho module quan trọng. Dùng khi task có logic mới cần unit test, khi sửa bug (test tái hiện trước), khi coverage/mutation FAIL, hoặc khi dựng bộ unit test cho project.
license: MIT
---

# Unit Testing

Hai tầng test của user: **unit test** (skill này — nhanh, chạy mọi lần lint) và **automation** theo spec Gauge (skill `sj96-gauge-automation` — luồng nghiệp vụ qua API/thiết bị). Unit test chứng minh **từng quy tắc** đúng; Gauge chứng minh **luồng** đúng. Không dùng E2E để kiểm thứ unit test kiểm được.

## Kiểm cái gì
| Unit test | Không unit test (để tầng khác) |
|---|---|
| Quy tắc nghiệp vụ, tính toán (phí, giới hạn, làm tròn), validation | Bố cục UI, màu sắc |
| State machine / chuyển trạng thái | Glue code của framework không có logic |
| Mapper/parser/formatter dữ liệu | Hành vi thật của DB/API bên ngoài → integration test |
| Xử lý lỗi, nhánh biên, retry/timeout logic | Luồng nhiều màn/nhiều service → Gauge |

**Integration test trong service** (adapter DB, HTTP handler với `supertest`, repository với DB test container): cùng runner với unit test, tách thư mục/tag để chạy riêng nếu chậm.

## Bắt buộc theo task (skill `sj96-work-pipeline`)
- Task có logic mới/sửa logic → bảng Output **phải có** dòng tạo/sửa file test, Done khi **phải có** lệnh test + coverage PASS. Thiếu → task chưa `done`.
- Sửa bug → **viết test tái hiện bug trước** (FAIL), sửa code, test PASS — test giữ lại làm regression.

## Tên test truy vết tới quy tắc
`<ID> <hành vi> khi <điều kiện>` — ID là `R<n>` (requirement), `BR-<n>` (quy tắc nghiệp vụ), `TS-<n>` (test scenario), `B<n>` (bug trong `tasks.md`), hoặc mã quy tắc có định nghĩa ở tài liệu được trỏ tới (rule ID trong `docs/conventions.md`; mã quy tắc của thư viện dùng chung như `VAR-`, `JSON-`, `EXPR-` của thư viện core Gauge):
```ts
it('R2 phí tối thiểu 1.000đ khi 1% số tiền nhỏ hơn 1.000đ', ...)
it('B3 không trừ tiền 2 lần khi client gửi lại cùng idempotency key', ...)
```
Tìm test bảo vệ một quy tắc = grep ID. Test không gắn ID được → hỏi vì sao test đó tồn tại.

## Thiết kế unit test
Dùng kỹ thuật của `sj96-test-design` ở mức hàm: **BVA/EP** cho tham số (`min-1, min, min+1, max-1, max, max+1`, rỗng, null), **DT** cho tổ hợp điều kiện, **ST** cho state machine, **EG** từ lesson/debt/bug cũ. Dữ liệu dạng bảng → test tham số hoá (`it.each`, `@ParameterizedTest`, `pytest.mark.parametrize`, table-driven Go).

## Quy tắc viết
- **Một test một hành vi**, cấu trúc Arrange – Act – Assert; assert giá trị cụ thể, không chỉ "không lỗi".
- **Nhanh, xác định:** không mạng/DB thật/thời gian thật/random không seed — tiêm clock, seed, fake. Test < ~100ms.
- **Mock chỉ ở biên** (network, DB, filesystem, time, SDK bên thứ ba); không mock chính đơn vị đang test hay hàm thuần của nó. Mock quá nhiều = thiết kế cần tách — ghi debt S3.
- **Độc lập thứ tự:** không chia sẻ state giữa test; dữ liệu qua builder/factory.
- Test **phải FAIL được**: viết xong, cố ý làm sai code 1 lần để thấy test đỏ (hoặc để mutation testing làm việc này).
- Test vô nghĩa (assert luôn đúng, mock thay cho thứ đang kiểm, chỉ để tăng coverage) = vi phạm **S2**.

## Coverage — sàn, không phải mục tiêu
Ngưỡng ghi trong `docs/conventions.md` (rule `TEST-*` có mức độ), thực thi bằng `lint.coverage` trong `pipeline.conf` — FAIL khi thấp hơn:

| Vùng | Ngưỡng mặc định | Lý do |
|---|---|---|
| Logic lõi: tiền, dữ liệu, xác thực/phân quyền (liệt kê thư mục trong conventions) | branch ≥ 90% | lỗi ở đây là S1/S2 |
| Code còn lại | line ≥ 80%, branch ≥ 70% | |
| UI, code sinh tự động, glue framework | loại khỏi đo (exclude có lý do) | đo không phản ánh chất lượng |

Project có sẵn coverage thấp: không chặn mọi việc ngay — đặt ngưỡng = mức hiện tại (không cho giảm), ghi debt S3 kèm lộ trình tăng; code mới vẫn phải đủ ngưỡng (skill `sj96-project-init`, phân mức vi phạm).

## Mutation testing — test có thật sự bắt lỗi
- Chạy cho **module lõi** (liệt kê trong conventions), không chạy cả project mỗi lần (chậm): `pipeline-check run mutation` (nhóm `mutation.*` trong `pipeline.conf`), ở bước Release của feature đụng module lõi, hoặc định kỳ.
- Ngưỡng mặc định: mutation score ≥ 70% cho module lõi (`break` của công cụ). Mutant sống sót → thêm test bắt nó, hoặc ghi lý do là mutant tương đương (không đổi hành vi).
- Windows + Stryker: exit code có thể báo FAIL sai dù đạt ngưỡng (lesson S3) → dùng khoá `.pass` trong `pipeline.conf` với câu Stryker in ra khi đạt ngưỡng.

## Lệnh theo stack
Mục "Unit test, coverage, mutation" trong `sj96-project-init/standards/lint-stacks.md`. Đã kiểm chứng (2026-11-28): Vitest `--coverage.thresholds.*` FAIL đúng khi thiếu nhánh; Stryker 10.1 + vitest-runner báo đúng mutant sống sót và điểm ≥ ngưỡng.

## Không làm
- Không viết test sau cùng cho đủ coverage — test đi cùng task, cùng commit với code.
- Không hạ ngưỡng coverage/mutation để qua lint (cần user đồng ý, `freeze --lint-only`).
- Không skip/xoá test đang FAIL để báo xong.
