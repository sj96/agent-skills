# <Tên feature> — Phân tích

> Nguồn: <link Jira> · <link Figma> · <file> · mô tả của user (<ngày>)
> Trạng thái: Draft | Đã xác nhận | Đã cập nhật sau triển khai
> Thứ tự phân tích: người dùng (mục 3) → luồng + yêu cầu (4–5) → kiến trúc → hệ thống → logic (6) → ảnh hưởng (7) → output đạt được (8).
> Hồ sơ nhẹ loại B (Sự cố, Release, Review, Kiểm thử, Audit bảo mật, Lập kế hoạch): chỉ cần mục 1 (Mục tiêu), 2 (Pipeline, Tính năng nếu có), 3 (người dùng của báo cáo: ai đọc, đọc để quyết định gì) — xoá các mục còn lại. Riêng `Phân tích` (req-*) viết đủ mục 1–13.

## 1. Mục tiêu
- Bài toán nghiệp vụ:
- Định nghĩa thành công (đo được):

## 2. Phạm vi
- **Pipeline:** Feature <!-- Feature | Sửa lỗi | Refactor | Tài liệu | Thiết kế test | Automation | Spike | Dọn dẹp — slug bug-* = Sửa lỗi, refactor-* = Refactor.
     Loại A (đủ 8 bước): Nâng cấp dep-* | Migration mig-* | Hạ tầng ops-* | Gỡ tính năng rm-* | Hiệu năng perf-* | Sửa dữ liệu data-* | UI từ thiết kế ui-* | Thiết kế UI/UX ux-*.
     Loại B (đầu ra là báo cáo report.md, không acceptance/freeze, verify --stage report): Sự cố inc-* | Release rel-* | Phân tích req-* | Review rv-* | Kiểm thử run-* | Audit bảo mật sec-* | Lập kế hoạch plan-*.
     Slug có tiền tố trên thì Pipeline phải đúng giá trị tương ứng (và ngược lại). -->
- **Tính năng:** <slug tính năng> <!-- = thư mục spec specs/<nhóm>/<tính năng>/ = tag spec; Feature: trùng slug hồ sơ -->
- **Đổi UI/UX:** Không <!-- Có → lăng kính ui-ux-engineer (reviewer) -->
- **Công nghệ mới:** Không <!-- Có (thư viện/dịch vụ/framework mới, đổi công nghệ) → lăng kính technical-consultant (reviewer); có thể chạy bước so-phuong-an (analyst) -->
- **In scope:**
- **Out of scope:**
<!-- Field lựa chọn (tuỳ pipeline — thiếu thì `next` trả analyst chọn, cổng `field:<tên>`):
  **Kiểm bằng:** `unit test` | `Gauge` — Sửa lỗi (bước tái hiện).
  **Thư mục spike:** `docs/spikes/<yyyymmdd>-<slug>/` — Spike.
  **File đích:** đường dẫn doc — Tài liệu, Thiết kế test.
  **Lăng kính:** danh sách ID lăng kính (vd `tech-lead, qc-manager`) — Review.
  **Khám phá:** `cùng phân tích` | `cùng bước 3` — Automation.
  **Nguồn scenario:** `acceptance` | `test-scenarios` — Automation. -->

## 3. Góc nhìn người dùng
Viết bằng ngôn ngữ của người dùng — họ làm gì, thấy gì, cần gì — chưa nói tới code. Người dùng là bất kỳ ai dùng output: khách hàng, nhân viên vận hành, dev gọi API, QA chạy test, người đọc tài liệu.

### 3.1 Người dùng
| Vai trò | Bối cảnh sử dụng | Mục tiêu của họ | Thiết bị / kênh / mức thành thạo |
|---|---|---|---|
| <vd: chủ ví> | <kiểm tra trước khi chuyển tiền, thường trên điện thoại> | <biết còn đủ tiền không> | <app Android/iOS, không rành công nghệ> |

### 3.2 Nhu cầu
Mỗi nhu cầu một dòng. Mỗi U phải có ít nhất một yêu cầu (R) ở mục 5 đáp ứng — script kiểm.

| ID | Câu chuyện người dùng | Thành công khi (người dùng thấy/làm được) | Mức cần |
|---|---|---|---|
| U1 | <Là chủ ví, tôi muốn xem số dư ngay ở màn chính, để quyết định có chuyển tiền được không> | <thấy số dư đúng, cập nhật trong 2 giây, không phải bấm thêm> | Must |

### 3.3 Trải nghiệm hiện tại
Người dùng **đang thật sự làm gì hôm nay** — quan sát, không tưởng tượng: chạy app trên thiết bị (ARTEMIS) hoặc trình duyệt, gọi API, đọc log/analytics, ticket/phản hồi, hỏi user. Chưa có tính năng → người dùng đang làm thay bằng cách nào (gọi tổng đài, làm tay, dùng app khác...). Mỗi dòng là **một thao tác thật** (bấm, nhập, chọn, cuộn, chờ, đọc, chuyển app...), không phải kết quả ("đăng nhập thành công").

- **Quan sát bằng:** <ARTEMIS trace `<id>` trên `<thiết bị>` / trình duyệt + screenshot / log / ticket JIRA-123 / user kể ngày ...>

| U | # | Người dùng làm (thao tác thật) | Thấy / nhận được | Trải nghiệm (vướng ở đâu, mất bao lâu, phải đoán gì) |
|---|---|---|---|---|
| U1 | 1 | <mở app, chờ màn chính tải> | <màn chính không có số dư> | <phải đoán còn bao nhiêu tiền> |
| U1 | 2 | <bấm "Ví" → bấm "Chi tiết"> | <số dư sau ~4 giây> | <3 lần bấm, chờ lâu, hay bỏ ngang> |

### 3.4 Trải nghiệm mong muốn
Sau thay đổi, người dùng làm gì, thấy gì — cùng mức chi tiết với 3.3 để so được. Mỗi U ít nhất một bước (script kiểm). Cột Trải nghiệm ghi mục tiêu đo được: số bước, thời gian chờ, điều người dùng hiểu mà không cần hỏi.

| U | # | Người dùng làm (thao tác thật) | Thấy / nhận được | Trải nghiệm mong muốn (đo được) |
|---|---|---|---|---|
| U1 | 1 | <mở app> | <số dư ở đầu màn chính, có giờ cập nhật> | <0 lần bấm thêm, hiện trong 2 giây> |

### 3.5 Khi mọi thứ không suôn sẻ
| Tình huống người dùng gặp | Người dùng cần thấy / làm được |
|---|---|
| <mạng chậm/mất, nhập sai, bấm 2 lần, quay lại giữa chừng, đổi ý, phiên hết hạn, màn hình nhỏ, trợ năng, ngôn ngữ/định dạng số> | <thông báo hiểu được + cách tiếp tục, không mất dữ liệu đã nhập> |

## 4. Luồng nghiệp vụ
### 4.1 Luồng chính
1.
### 4.2 Luồng phụ
### 4.3 Edge case
| # | Tình huống | Hành vi mong đợi |
|---|---|---|
### 4.4 Error case
| # | Lỗi | Hành vi mong đợi / thông báo |
|---|---|---|

## 5. Yêu cầu chi tiết
Cột Nhu cầu: U-id mà yêu cầu này đáp ứng; yêu cầu thuần kỹ thuật (hiệu năng, bảo mật, hạ tầng, dữ liệu) ghi `kỹ thuật`.

| ID | Yêu cầu | Nhu cầu | Nguồn | Acceptance criteria |
|---|---|---|---|---|
| R1 | | U1 | Jira/Figma/User | |

## 6. Phân tích theo tầng
Đầu vào = **yêu cầu (mục 3–5) + code base hiện tại**. Đọc code trước (6.0), rồi nhìn requirement từ trên xuống: kiến trúc → hệ thống → logic; mỗi tầng ghi **Hiện tại** (rút từ code, có đường dẫn/symbol) và **Theo yêu cầu** (cần thành gì) — khoảng cách giữa hai dòng là việc phải làm. Việc không có code (tài liệu, thiết kế test) → mỗi mục ghi `Không áp dụng — <lý do>`, không để trống. Script kiểm đủ các field in đậm.

### 6.0 Code base hiện tại
- **Phiên bản:** <repo · branch · commit đã đọc>
- **Điểm vào:** <màn hình/route/endpoint/job/CLI mà luồng của yêu cầu đi qua — `file:symbol`>
- **Đã đọc:** <file/symbol chính + công cụ đã dùng: codegraph context/trace, grep `<từ>`, đọc test>
- **Test hiện có:** <unit/integration/spec Gauge đang phủ vùng này, hoặc "chưa có">
- **Lịch sử:** <git log của vùng: sửa lỗi lặp lại, thay đổi gần đây — nếu đáng chú ý>

### 6.1 Kiến trúc
- **Hiện tại:** <tầng/module đang xử lý việc này, chiều phụ thuộc đang có, pattern đang dùng — `src/features/wallet/...`>
- **Theo yêu cầu:** <thành phần mới / đổi và đặt ở đâu (theo `docs/conventions.md`), chiều phụ thuộc mới có hợp rule ARCH- không, pattern dùng lại hay cần thêm>

### 6.2 Hệ thống
- **Hiện tại:** <service, API + contract, DB/bảng, queue, cache, bên thứ ba, cấu hình/flag đang tham gia>
- **Theo yêu cầu:** <contract/schema/cấu hình đổi gì, migration dữ liệu; phi chức năng: hiệu năng (số đo mục tiêu), bảo mật & phân quyền, dữ liệu nhạy cảm, chịu lỗi/retry, log/metric để vận hành>

### 6.3 Logic
- **Hiện tại:** <quy tắc, trạng thái, validation, xử lý lỗi code đang làm — kể cả hành vi chưa có tài liệu>
- **Theo yêu cầu:** <quy tắc nghiệp vụ BR-<n> (công thức, giới hạn, làm tròn), trạng thái & chuyển trạng thái, luồng dữ liệu, validation, xử lý lỗi, đồng thời/idempotency, thời gian/múi giờ>
- Chỗ code hiện tại mâu thuẫn với yêu cầu (ghi thêm vào mục 9 nếu cần PO/user quyết):

### 6.4 Độ phù hợp kiến trúc
Agent `analyst` đánh giá **kiến trúc tổng thể** (mục này; lăng kính `solution-architect` review độc lập qua `reviewer`) (không chỉ chỗ sửa) có chứa được thay đổi này và hướng mở rộng đã biết (roadmap, mục 8 "Không đạt được lần này") không. **Không nhồi thay đổi vào kiến trúc thiếu ổn định**: còn tiêu chí `Một phần`/`Không` thì Kết luận không được là `Phù hợp` — script kiểm. Bắt buộc với Pipeline Feature/Refactor; pipeline khác được ghi `Không áp dụng — <lý do>`.

| Tiêu chí | Hiện trạng (bằng chứng từ code) | Đáp ứng | Căn cứ |
|---|---|---|---|
| Ranh giới module / trách nhiệm | <module nào sở hữu việc này, có bị trộn trách nhiệm không> | Có | <`src/features/wallet` sở hữu số dư, không phụ thuộc ngược> |
| Phụ thuộc / coupling | <chiều phụ thuộc, vòng phụ thuộc, rule ARCH-> | Có | |
| Dữ liệu / data model | <schema có chứa được dữ liệu mới, migration> | Có | |
| Mở rộng (tính năng, tải sau này) | <thêm biến thể/kênh/khách hàng có phải sửa lõi không> | Có | |
| Hiệu năng / tài nguyên | <đường nóng, truy vấn, cache> | Có | |
| Vận hành / triển khai | <deploy, cấu hình, quan sát, rollback> | Có | |

- **Kết luận:** Phù hợp <!-- Phù hợp | Cần điều chỉnh | Cần thiết kế lại -->
- **Điều chỉnh:** <!-- bắt buộc khi Cần điều chỉnh: ADR `docs/adr/<số>-<tên>.md` + task điều chỉnh T<n> đứng ĐẦU bảng Tổng quan (sửa nền trước, xây tính năng sau); user duyệt ở checkpoint -->
- **Feature tiền đề:** <!-- bắt buộc khi Cần thiết kế lại: slug feature refactor (pipeline Refactor) phải hoàn thành trước; feature này chờ — analyst (kế hoạch tổng) ghi phụ thuộc vào docs/work-plan.md -->

## 7. Ảnh hưởng kỹ thuật

Mỗi thứ **có sẵn** sẽ bị sửa/xoá/đổi hành vi (hàm, class, API, schema, cấu hình, file, asset, luồng) là một dòng. Cột Xử lý trỏ tới task cập nhật phụ thuộc đó (`T<n>`) hoặc scenario regression chứng minh nó vẫn đúng (`TS-<n>`) — điền xong ở bước Break task. Feature chỉ tạo mới, không đụng gì có sẵn → 1 dòng "Không ảnh hưởng phần có sẵn" kèm bằng chứng đã kiểm.

| Thay đổi | Phụ thuộc bị ảnh hưởng | Bằng chứng (cách tìm) | Xử lý |
|---|---|---|---|
| <vd: đổi signature `getBalance(id)` → `getBalance(id, currency)`> | <vd: `wallet_screen.ts`, `transfer_service.ts`, job `daily_report`> | <vd: codegraph impact `getBalance`; grep `getBalance(` toàn repo: 3 chỗ> | <vd: T2 sửa 3 chỗ gọi; TS-07 regression màn ví> |

- Hiện trạng vùng có sẵn chưa có tài liệu (hành vi hiện tại rút từ code/test/log/user — chi tiết ở mục 6 "Hiện tại"):
- Data model thay đổi:
- Phụ thuộc hệ thống khác (service, app khác, đối tác, dữ liệu đã lưu):
- Người dùng bị ảnh hưởng ngoài phạm vi (người dùng của tính năng khác, phiên bản app cũ còn chạy):
- **Thứ sẽ bị thay thế / không còn dùng** (code, file, asset, cấu hình, feature flag, dependency, tài liệu — mỗi mục phải có dòng `xoá` trong task):

### Mức độ ảnh hưởng hệ thống
**Bắt buộc cho sửa lỗi (`bug-*`) và refactor (`refactor-*`)** — script kiểm; feature thường nên điền khi đụng phần có sẵn. Đánh giá rủi ro của **chính thay đổi** lên hệ thống đang chạy (sửa lỗi: ghi thêm mức S1–S4 của lỗi ở mục 1). Căn cứ lấy từ mục 6.0–6.3 và bảng ảnh hưởng ở trên — có bằng chứng, không cảm tính.

| Mức | Dấu hiệu |
|---|---|
| Thấp | 1 module, không đổi contract/schema/dữ liệu, rollback = revert |
| Trung bình | nhiều module trong 1 service, hoặc đổi hành vi người dùng thấy ở luồng phụ; rollback = revert + deploy lại |
| Cao | nhiều service/consumer, luồng chính, ghi dữ liệu, đổi contract/schema còn tương thích ngược, ảnh hưởng hiệu năng đo được |
| Nghiêm trọng | tiền, bảo mật, dữ liệu không đảo ngược được (migration phá huỷ), contract không tương thích ngược, toàn bộ người dùng, không rollback được |

| Khía cạnh | Mức | Căn cứ (bằng chứng) |
|---|---|---|
| Phạm vi hệ thống | <Thấp> | <module/service/hệ thống ngoài bị chạm — từ bảng ảnh hưởng> |
| Người dùng | | <ai, bao nhiêu, luồng chính hay phụ — từ mục 3> |
| Dữ liệu | | <đọc/ghi/migration, đảo ngược được không> |
| Tiền / bảo mật | | <có chạm luồng tiền, quyền, dữ liệu nhạy cảm không> |
| Tương thích | | <API/contract/schema, client/app phiên bản cũ, consumer ngoài repo> |
| Hiệu năng | | <truy vấn, tải, độ trễ — số đo trước/sau nếu có> |
| Vận hành & rollback | | <cách deploy, cần migration/flag không, rollback bằng gì, mất bao lâu> |

- **Mức tổng:** <mức cao nhất trong bảng — script kiểm>
- **Biện pháp:** <bắt buộc từ mức Cao: feature flag/canary, kế hoạch rollback đã thử, theo dõi log/metric sau triển khai, thông báo consumer; mức Nghiêm trọng: user duyệt riêng, triển khai từng bước>

### Scenario hiện có bị ảnh hưởng
Scenario có sẵn (`test-scenarios.md`, spec Gauge) của vùng trong bảng trên. Tìm bằng công cụ (grep R-id/tên tính năng, thư mục `specs/<nhóm>/<tính năng>/` (field `Tính năng:` mục 2), `pipeline-check steps --grep`). **Cập nhật / loại bỏ chỉ khi requirement đổi hoặc user quyết định — không bao giờ vì scenario chạy không PASS.** Không có scenario nào bị ảnh hưởng → 1 dòng "Không có" kèm cách đã tìm.

| Scenario (file · tag/TS) | Quyết định (giữ / cập nhật / loại bỏ / gộp-tách) | Lý do (R-/BR- mới hoặc quyết định của user) | Xử lý |
|---|---|---|---|
| <vd: `specs/vi/so-du/xem-so-du.spec` · ts-01> | <cập nhật> | <R3: số dư hiển thị thêm ngoại tệ> | <T4 sửa spec + step; chạy lại ts-01> |

## 8. Output đạt được
Kết luận sau khi đi qua người dùng → kiến trúc → hệ thống → logic → ảnh hưởng: lần này giao được gì, người dùng nhận được gì, đo thế nào. Đây là thứ trình bày ở checkpoint bước 2.

| Output | Người dùng nhận được (U-id) | Đo bằng | Trong phạm vi lần này | Giới hạn / ghi chú |
|---|---|---|---|---|
| <vd: màn số dư + API `GET /v1/wallets/{id}/balance`> | <U1: thấy số dư đúng trong 2 giây> | <TS-01..TS-05 PASS; p95 API < 300ms> | có | <chưa hỗ trợ đa tiền tệ — R6 để feature sau> |

- Không đạt được trong lần này (và vì sao, đề xuất):

## 9. Mâu thuẫn giữa các nguồn
| Điểm | Jira | Figma | Mô tả | Đề xuất |
|---|---|---|---|---|

## 10. Giả định
**Không tự giả định.** Chỉ ghi điều không có trong nguồn nhưng đã được xác nhận — bởi nguồn (R-id, Jira key, link, file) hoặc user (`user ... YYYY-MM-DD`). Chưa xác nhận → chuyển thành câu hỏi ở mục 12. Script chặn giả định thiếu xác nhận và gạch đầu dòng tự do ở mục này. Không có → ghi `Không có`.

| # | Giả định | Xác nhận |
|---|---|---|
| 1 | <vd: OTP 6 chữ số> | <user xác nhận 2026-11-29 / JIRA-123 / R2> |

## 11. Lesson áp dụng
| Lesson | Áp dụng thế nào |
|---|---|
| L<n> | |

## 12. Câu hỏi mở
Mọi chỗ nguồn không nói rõ (yêu cầu, expected, dữ liệu, môi trường, hành vi code hiện tại mâu thuẫn yêu cầu) là một câu hỏi — **hỏi user, không tự chọn**. Mỗi câu kèm 2–4 phương án trả lời gợi ý (phương án khuyến nghị đứng đầu, kèm lý do ngắn) để user chọn nhanh. Script chặn câu hỏi thiếu đề xuất hoặc chưa có trả lời của user.

| # | Câu hỏi | Hỏi ai | Đề xuất trả lời | Trả lời |
|---|---|---|---|---|
| 1 | <vd: OTP hết hạn sau bao lâu?> | <PO/user> | <60 giây (khuyến nghị — theo chuẩn SMS OTP hiện có) · 120 giây · 300 giây> | <câu trả lời của user + ngày> |

## 13. Lần làm trước
Chỉ khi bắt đầu lại (acceptance v2 trở lên) — `verify`/`freeze` FAIL nếu thiếu. Lần đầu (v1) xoá mục này.
- **Yêu cầu ban đầu:** <nguồn gốc nguyên văn: Jira/Figma/mô tả của user — không phải bản đã hiểu sai>
- **Ví dụ sai:** <những gì đã làm theo cách hiểu sai: acceptance-v<n>, TS-.., file code/spec/tài liệu — đường dẫn>
- **Vì sao sai:** <mâu thuẫn/giả định sai/expected sai — bằng chứng>
- **Điều chỉnh:** <phân tích lần này khác gì: R nào đổi, luồng nào thêm/bỏ, scenario nào bỏ/thêm>
