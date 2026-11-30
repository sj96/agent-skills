---
name: sj96-api-testing
description: Lớp gọi API cho automation dưới Gauge — chức năng, contract theo OpenAPI, luồng nhiều bước, bảo mật cơ bản, hiệu năng/tải — từ OpenAPI/Swagger, tài liệu Confluence/Jira hoặc Postman collection của dev. Spec Gauge mức nghiệp vụ + step implementation (mặc định TypeScript gauge-ts) dùng API client và validator contract của skill này. Dùng khi tự động hoá test scenario API, kiểm contract, dựng phần API cho bộ Gauge, hoặc đo hiệu năng endpoint.
license: MIT
compatibility: Cần Node.js và Gauge; tải dùng k6 nếu có.
---

# API Testing

Automation API = **spec Gauge** (skill `sj96-gauge-automation` — nguồn duy nhất, mức nghiệp vụ) + **lớp gọi API** của skill này: client `fetch` có sẵn của Node, validator contract theo OpenAPI, step implementation. Ngôn ngữ step theo dự án (mặc định TypeScript/gauge-ts; Java/Python dùng HTTP client + validator tương ứng). Unit/integration test API **bên trong service** (supertest, test của framework) thuộc skill `sj96-unit-testing`. Mọi test viết ra phải **chạy thật và PASS ổn định** trước khi báo xong.

## Input
- Scenario Gauge của test scenario `Tự động hoá: gauge ...` (spec viết ở bước thiết kế test — `sj96-test-design`, `sj96-gauge-automation`).
- **Nguồn mô tả API** (ưu tiên theo thứ tự):
  1. **OpenAPI/Swagger** → contract máy đọc được: kiểm schema response tự động (`templates/schema.ts`). Ghim version spec dùng để test (`contracts/<service>.openapi.yaml` hoặc URL + version).
  2. **Postman collection của dev** → tham chiếu request mẫu, header, auth; không coi test của dev là đủ.
  3. **Confluence/Jira** → không có schema máy đọc: ghi "contract tạm" (field, kiểu, bắt buộc, mã lỗi) vào test scenario, **hỏi dev xác nhận** chỗ mơ hồ; đề xuất dev bổ sung OpenAPI (ghi debt S3 nếu chưa có).
  4. Không có tài liệu → suy ra từ traffic thật của app (log/proxy) → vẫn phải được dev xác nhận trước khi dùng làm expected.
- Nguồn mâu thuẫn nhau (spec nói A, response thật B) → **không tự chọn**: ghi vào `analysis.md` mục Mâu thuẫn, hỏi user/dev. Đây thường là bug thật.

## Cấu trúc (trong project Gauge)
```
contracts/<service>.openapi.yaml        ← spec OpenAPI đã ghim version
specs/<nhóm>/<tính năng>/<nội dung>.spec ← spec Gauge mức nghiệp vụ, tag "api" (templates/wallet.spec)
specs/<nhóm>/<tính năng>/<tính năng>.cpt ← concept: chuỗi bước dùng lại (templates/wallet.cpt)
tests/<feature>_steps.ts                ← step implementation (templates/wallet_steps.ts)
support/api/api_client.ts               ← templates/api_client.ts — ngoài thư mục step
support/api/schema.ts                   ← templates/schema.ts
env/<môi trường>/api.properties         ← API_BASE_URL, API_ALLOWED_HOSTS, OPENAPI_SPEC (không chứa bí mật)
perf/<service>/<scenario>.k6.js         ← script tải (khi cần)
```
- Spec nói bằng ngôn ngữ nghiệp vụ ("của mình", "của người khác", "chủ ví"); step implementation ánh xạ sang id/token qua biến môi trường — spec không chứa id, URL, token.
- Response của bước gọi API lưu trong `DataStoreFactory.getScenarioDataStore()` để các bước kiểm tra đọc lại.
- Biến môi trường: `API_BASE_URL`, `API_ALLOWED_HOSTS` (client từ chối host khác — chặn chạy nhầm production), token/tài khoản test, `OPENAPI_SPEC`. Bí mật qua biến môi trường CI/máy, không commit.
Lint theo `sj96-project-init/standards/lint-stacks.md` mục Node/TS.

## Thiết kế scenario cho mỗi endpoint
Dùng kỹ thuật của skill `sj96-test-design` (EP/BVA cho tham số, DT cho rule nghiệp vụ, ST cho vòng đời resource, EG). Ma trận tối thiểu mỗi endpoint:

| Nhóm | Scenario |
|---|---|
| Thành công | request hợp lệ điển hình → status + **schema** + **giá trị nghiệp vụ** (không chỉ status) |
| Validation | mỗi field bắt buộc thiếu (1 scenario/field); sai kiểu; ngoài biên (BVA); định dạng sai; field thừa (mass assignment — không được ghi vào dữ liệu) |
| Xác thực / phân quyền | không token, token sai, token hết hạn → 401; đúng token nhưng thiếu quyền → 403; **truy cập resource của user khác (IDOR) → 403/404 và không lộ dữ liệu** |
| Không tồn tại / xung đột | id không tồn tại → 404; tạo trùng / trạng thái không cho phép → 409/422 theo spec |
| Idempotency / đồng thời | gửi lại cùng request (retry, double submit) → không tạo bản ghi/trừ tiền 2 lần; 2 request song song cùng resource |
| Danh sách | phân trang ở biên (trang đầu, trang cuối, quá trang cuối, size 0/max), sắp xếp, lọc rỗng |
| Lỗi hệ thống | response lỗi không lộ stack trace, câu SQL, thông tin nội bộ; message theo spec |

## Luồng nhiều bước
- Test luồng nghiệp vụ end-to-end qua API (đăng nhập → tạo → thanh toán → kiểm trạng thái) theo bảng chuyển trạng thái (ST) của `sj96-test-design`.
- **Mỗi scenario tự tạo dữ liệu nó cần** (step setup qua API, id duy nhất mỗi lần chạy) và **dọn sau khi chạy** (teardown sau `___` trong spec hoặc hook `AfterScenario`); không dựa vào dữ liệu dùng chung có thể bị scenario khác sửa.
- Kiểm trạng thái cuối bằng API đọc độc lập (GET lại), không chỉ tin response của bước ghi.

## Bảo mật cơ bản (checklist — mỗi mục áp dụng được thành ≥ 1 scenario)
- [ ] Thiếu / sai / hết hạn token; token của user khác (IDOR); leo quyền (user thường gọi API admin)
- [ ] Input độc trong path/query/body: chuỗi rất dài, ký tự điều khiển, payload injection (`' OR 1=1 --`, `<script>`, `../`) → bị từ chối hoặc xử lý an toàn, không 500
- [ ] Mass assignment: gửi field không được phép (`role`, `balance`, `userId`) → bị bỏ qua
- [ ] Response không chứa dữ liệu nhạy cảm thừa (mật khẩu, token, PII của người khác, stack trace)
- [ ] Method không cho phép → 405; rate limit (nếu spec có) → 429
Phát hiện lỗ hổng = vi phạm **S1**: dừng, báo user ngay (skill `sj96-project-init` → `standards/severity.md`).

## Hiệu năng / tải
- **Luôn xác nhận với user trước khi bắn tải:** môi trường (không bao giờ production nếu user không nói rõ), endpoint, số user ảo, thời gian, ngưỡng đạt (p95 latency, tỉ lệ lỗi). Tải thật tạo traffic thật.
- Công cụ: k6 (`k6 run perf/<service>/<scenario>.k6.js`) nếu máy/CI có; không có → dùng công cụ project đang dùng, hoặc skill `postman:performance-testing` nếu project dùng Postman. Không tự cài công cụ hệ thống khi chưa hỏi.
- Assert latency nhẹ trong test chức năng (`durationMs` của client) chỉ để phát hiện bất thường lớn — không thay test tải.
- Kết quả: p50/p95/p99, throughput, tỉ lệ lỗi, so với ngưỡng đã thống nhất; ghi vào `tasks.md` kèm lệnh đã chạy.

## Chạy và ổn định
- Chạy: `npx gauge run --tags "api" specs` (một tính năng: `npx gauge run specs/<nhóm>/<tính năng>`), trên môi trường test đã thống nhất (`--env <tên>`). `gauge validate specs` trước để chắc mọi step đã có implementation. Windows: launcher trung gian cho plugin `ts` (skill `sj96-gauge-automation`, lesson S2).
- PASS **3 lần liên tiếp** mới tính là ổn định. Flaky = **S2**: tìm gốc (dữ liệu dùng chung, thứ tự chạy, phụ thuộc thời gian, môi trường) — không retry để che.
- Fail → đọc thông báo assert (đã kèm request/response đã che dữ liệu nhạy cảm qua `describeExchange`), áp dụng fix loop của `sj96-work-pipeline`. Response khác spec mà test đúng spec → **không sửa test cho khớp**; đó là bug hoặc spec sai → hỏi user/dev.
- Bằng chứng: lệnh đã chạy + `Scenarios: n executed n passed` + báo cáo JSON `reports/json-report/result.json` (bằng chứng cho `verify --stage done`; HTML chỉ để người đọc), ghi vào `tasks.md` mục Kết quả acceptance.

## Không làm
- Không chạy test ghi/xoá dữ liệu hoặc test tải vào production.
- Không log token, mật khẩu, OTP, số thẻ, PII — dùng `mask`.
- Không assert chỉ status code khi spec có body: luôn kiểm schema và giá trị nghiệp vụ.

## Lưu ý về template
2026-11-28: `api_client.ts`, `schema.ts` chạy thật với mock API + OpenAPI 3.0 — validator bắt sai contract / status không khai báo / endpoint lạ, `nullable` 3.0 đúng, `mask` che token/password, chặn host ngoài `API_ALLOWED_HOSTS`. `wallet.spec` + `wallet_steps.ts` **chạy thật bằng Gauge 1.6.44 + gauge-ts 0.5.1** (TypeScript 5.9): 3/3 scenario PASS; cấu hình sai → scenario FAIL kèm request/response trong thông báo lỗi. Chưa thử OpenAPI 3.1 và API thật — lần đầu gặp thì chạy thử và cập nhật skill nếu cần.
