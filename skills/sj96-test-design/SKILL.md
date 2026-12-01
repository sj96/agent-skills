---
name: sj96-test-design
description: Thiết kế test scenario (kể cả khi gọi là test case) và test plan bằng kỹ thuật chuẩn (phân vùng, giá trị biên, bảng quyết định, chuyển trạng thái, pairwise, error guessing, use case), có Severity s1–s3 × Area a1–a4, truy vết tới requirement. Dùng khi viết test scenario/test plan, scenario cho acceptance (sj96-work-pipeline bước 4), hoặc bộ regression cho vùng bị ảnh hưởng.
license: MIT
---

# Test Design

Test scenario tốt = **sinh ra từ kỹ thuật có lý do**, không liệt kê theo cảm hứng. Mỗi scenario truy được về: requirement → điều cần kiểm → kỹ thuật → scenario. Agent và người đọc đều thấy *vì sao* có scenario đó và *vì sao đủ*.

## Output

| Loại | Đường dẫn | Template |
|---|---|---|
| Test scenario của 1 feature | `docs/features/<slug>/test-scenarios.md` | `templates/test-scenarios.md` |
| Test scenario theo module / bộ regression | `docs/tests/<module>/test-scenarios.md` | `templates/test-scenarios.md` |
| Test plan | `docs/tests/<phạm vi>/test-plan.md` | `templates/test-plan.md` |
| Scenario trong acceptance (sj96-work-pipeline bước 4) | `docs/features/<slug>/acceptance.md` | dùng cùng quy trình bên dưới, cùng format scenario; scenario tự động hoá ghi `Cách verify: gauge \`<spec>\`` (chỉ giữ truy vết, spec đóng băng cùng acceptance) |
| **Scenario tự động hoá** | `specs/<nhóm>/<tính năng>/<nội dung>.spec` (Gauge — nguồn duy nhất) | skill `sj96-gauge-automation` |

**Specification-driven:** scenario sẽ tự động hoá viết **thẳng thành scenario Gauge** (tên mô tả hành vi + tag `ts-xx`, step mở đầu bằng động từ viết thường, chuỗi bước dùng concept — quy tắc ở skill `sj96-gauge-automation`) — không viết bước 2 lần. Trong `test-scenarios.md`, scenario đó chỉ giữ field truy vết và trỏ tới spec:
```markdown
### TS-01 — Chủ ví xem được số dư ví của mình
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** UC
- **Tự động hoá:** gauge `specs/vi/so-du/xem-so-du.spec`
```
Scenario làm tay (thăm dò, cần mắt người) viết đủ bước trong `test-scenarios.md` như mục 5.

Kiểm bằng máy, không tự soát: `pipeline-check verify-tests <file> [--analysis <analysis.md>]` — độ phủ, đủ field (gồm Kỹ thuật), mỗi bước có hành động + expected, không placeholder, ID không trùng; scenario `gauge` → spec tồn tại, có scenario mang tag `ts-xx` với ≥ 1 step **và tag `s<n>`/`a<n>` khớp Severity/Area**. `pipeline-check lint` (`specs.dir`) kiểm chiều ngược lại: mọi scenario mang đúng 1 tag `ts-<n>`, đúng 1 tag severity `s1|s2|s3`, đúng 1 tag area `a1|a2|a3|a4`, tên không chứa ID, step/concept đúng quy tắc. (Cách gọi `pipeline-check`: skill `sj96-work-pipeline`.)

## Quy trình

### 1. Thu thập test basis (đọc ít, đúng chỗ)
- Yêu cầu: `analysis.md` (R-id, luồng, edge/error case), hoặc Jira/Figma theo `sj96-work-pipeline/steps/1-2-phan-tich.md`.
- **Knowledge cho error guessing:** dùng mục "Lesson áp dụng" của `analysis.md` (đã tra ở bước Phân tích — không tra lại). Không có `analysis.md` (pipeline thiết kế test độc lập) → grep `index.md` của `sj96-shared-knowledge` + `docs/knowledge/` theo tag **1 lần**. Thêm: `docs/debt.md` vùng liên quan; lịch sử bug của vùng (user/Jira) nếu có.
- **Regression:** bảng ảnh hưởng (`analysis.md` mục 7) — mỗi phụ thuộc không có task sửa trực tiếp cần ≥ 1 scenario regression.
- **Scenario hiện có của vùng bị ảnh hưởng** (tính năng mới hoặc cập nhật): tìm bằng công cụ — `grep` tên tính năng/R-id trong `docs/**/test-scenarios.md`, thư mục `specs/<nhóm>/<tính năng>/`, `pipeline-check steps --grep <từ khoá>` — rồi đề xuất quyết định từng scenario: **giữ / cập nhật / loại bỏ / gộp-tách** cho `analysis.md` mục "Scenario hiện có bị ảnh hưởng" (trong bộ agent: `test-designer` trả bảng đề xuất về điều phối viên, `analyst` ghi vào analysis) (chi tiết bảng quyết định: skill `sj96-gauge-automation`, mục "Bảo trì scenario").
  - **cập nhật / loại bỏ** chỉ khi requirement đổi (R-/BR- mới) hoặc user quyết định — ghi lý do đó.
  - **Không bao giờ sửa/xoá scenario vì nó chạy không PASS.** Scenario bảo đảm hệ thống vẫn chạy đúng thiết kế: FAIL thì sửa code hoặc automation (step implementation, locator, dữ liệu), không sửa expected. Expected sai thật → requirement sai → quay lại phân tích.

### 2. Liệt kê điều cần kiểm
Từ mỗi R / luồng / màn hình / API: các **điều kiện test** (input nào, quy tắc nào, trạng thái nào, tích hợp nào). Đây là cột "Nguồn" của bảng độ phủ. Thêm từ góc nhìn người dùng (`analysis.md` mục 3): mỗi nhu cầu U có ít nhất một scenario đi đúng **các thao tác thật ở mục 3.4 Trải nghiệm mong muốn** (UC) — bước của scenario là thao tác người dùng, expected là cái người dùng thấy; trải nghiệm hiện tại (3.3) của vùng bị đổi là nguồn scenario regression/so sánh; mỗi dòng "Khi mọi thứ không suôn sẻ" (3.5) là một scenario edge/error (EG).

### 3. Chọn kỹ thuật theo dấu hiệu

| Dấu hiệu trong yêu cầu | Mã | Sinh scenario |
|---|---|---|
| Input có miền giá trị (số tiền, độ dài, ngày, số lượng) | **EP** + **BVA** | Mỗi vùng hợp lệ ≥ 1 scenario; **mỗi vùng không hợp lệ 1 scenario riêng** (không gộp 2 lỗi vào 1 scenario). Biên 3 giá trị: `min-1, min, min+1, max-1, max, max+1`. Chuỗi: rỗng, chỉ khoảng trắng, ký tự đặc biệt, Unicode có dấu/emoji, quá dài, có khoảng trắng đầu/cuối |
| Kết quả phụ thuộc **nhiều điều kiện kết hợp** (phí theo loại user × số tiền × kênh) | **DT** | Bảng điều kiện → hành động; gộp rule cho cùng kết quả khi điều kiện còn lại "không quan tâm"; mỗi rule còn lại 1 scenario |
| Đối tượng có **vòng đời** (đơn hàng, giao dịch, OTP, phiên đăng nhập) | **ST** | Bảng trạng thái × sự kiện; phủ **mọi chuyển hợp lệ** + chuyển **không hợp lệ** quan trọng (thanh toán 2 lần, huỷ khi đã hoàn tất) + timeout/retry/khôi phục sau gián đoạn |
| Nhiều tham số **độc lập** (OS × phiên bản × ngôn ngữ × mạng × loại tài khoản) | **PW** | Mọi cặp giá trị xuất hiện ≥ 1 lần. ≤ 4 tham số nhỏ → tự lập bảng; lớn hơn → công cụ sinh pairwise (vd: PICT) nếu máy có, ghi lệnh đã dùng |
| Luồng nghiệp vụ end-to-end | **UC** | Luồng chính + luồng phụ + luồng ngoại lệ, mỗi luồng 1 scenario |
| Mọi tính năng | **EG** | Từ knowledge (lesson S/L, debt D, bug cũ) + danh sách lỗi hay gặp: mạng chập chờn/mất giữa chừng, bấm 2 lần, back/đóng app giữa luồng, app chạy nền rồi quay lại, quyền bị từ chối, đổi timezone/locale/định dạng số, dữ liệu cũ sau khi cập nhật app, 2 thiết bị/2 tab cùng lúc, phiên hết hạn |

Một chức năng thường cần nhiều kỹ thuật cùng lúc — ghi tất cả mã vào field Kỹ thuật.

### 4. Ghi "Phân tích kỹ thuật"
Trong file test scenario, mục 2: bảng vùng/biên, bảng quyết định, bảng trạng thái, bảng pairwise, nguồn error guessing — **mỗi dòng trỏ tới TS-id**. Chỉ ghi mục của kỹ thuật thực sự dùng. Đây là bằng chứng "đủ": người duyệt nhìn bảng là thấy thiếu vùng/rule/chuyển nào.

### 5. Viết test scenario chi tiết từng bước
Field (giống scenario acceptance, thêm Kỹ thuật và Tự động hoá):

- **Nguồn** (R-id / luồng / dòng bảng ảnh hưởng) · **Loại** (happy | alternative | edge | boundary | error | regression | non-functional | review) · **Severity** (s1–s3) · **Area** (a1–a4) · **Kỹ thuật** (EP, BVA, DT, ST, PW, EG, UC) · **Chuẩn bị môi trường** · **Dữ liệu kiểm thử** · **Cách verify** · bảng **Bước** (hành động | expected từng bước) · **Bằng chứng phải nộp** · **Dọn dẹp** · **Tự động hoá**

**Bốn phần tách riêng — phân tích và thiết kế từng phần, không trộn vào nhau** (script kiểm đủ field):

| Phần | Ghi gì | Không ghi |
|---|---|---|
| **Chuẩn bị môi trường** | môi trường/build (staging, bản nào), thiết bị/trình duyệt/OS, cấu hình & feature flag, tài khoản + quyền, service phụ thuộc/mock, trạng thái hệ thống cần có — **và cách dựng** | dữ liệu riêng của scenario, thao tác kiểm |
| **Dữ liệu kiểm thử** | giá trị cụ thể của scenario (input, bản ghi cần có, số dư...) **và cách tạo** (API seed, script, token `:phone`, có sẵn ở staging — tên cụ thể) | "dữ liệu hợp lệ", giá trị tự nghĩ cho expected khi nguồn không nói |
| **Bước** | thao tác thật (lấy từ `analysis.md` 3.4) + expected từng bước, expected lấy từ nguồn | bước dựng môi trường, tạo dữ liệu, dọn dẹp |
| **Dọn dẹp** | xoá dữ liệu đã tạo, khôi phục cấu hình/flag, đăng xuất, huỷ giao dịch treo, trả thiết bị về trạng thái đầu — để scenario sau không bị ảnh hưởng; hoặc `Không cần — <lý do>` (vd: chỉ đọc) | để trống |

Scenario Gauge (bước + dữ liệu nằm trong spec): môi trường = `env/<môi trường>/*.properties` + hook `BeforeSuite/BeforeScenario` theo tag; dữ liệu = step `lưu`/`tạo JSON`/`chuẩn bị ...` ở đầu scenario (hoặc bảng dữ liệu); bước = thao tác + kiểm tra; dọn dẹp = teardown sau `___` hoặc hook `AfterScenario`. `test-scenarios.md`/`acceptance.md` vẫn ghi Chuẩn bị môi trường và Dọn dẹp cho scenario đó.

Quy tắc chất lượng:
- **1 scenario kiểm 1 điều** (1 vùng / 1 rule / 1 chuyển trạng thái). Không gộp nhiều lỗi vào 1 scenario.
- **Expected kiểm chứng được và có nguồn:** giá trị, thông báo chính xác (copy từ Figma/spec), trạng thái dữ liệu, mã lỗi API — không ghi "hiển thị đúng", "hoạt động bình thường". Nguồn không nói expected (thông báo lỗi nào, giới hạn bao nhiêu, mã lỗi gì) → **hỏi user** kèm đề xuất (`analysis.md` mục 12), không tự đặt.
- **Scenario tự đủ:** môi trường + dữ liệu ghi rõ cách đạt; không phụ thuộc thứ tự chạy scenario khác; dọn dẹp xong hệ thống trở lại như trước.
- Không viết scenario không gắn nguồn; không lặp scenario chỉ khác data mà cùng vùng và cùng expected.

### 6. Severity + Area (thay cho "Ưu tiên")
Mỗi scenario gắn **đúng 1 severity** và **đúng 1 area** — field `Severity` / `Area` trong tài liệu và **tag cùng tên** trên scenario Gauge (`Tags: ts-01, s1, a2`). Script kiểm cả hai chiều; field `Ưu tiên` cũ bị báo lỗi.

**Severity — hậu quả nếu scenario FAIL** (đánh giá trên hệ thống thật, không theo độ khó viết test):

| Tag | Mức | Khi scenario FAIL thì |
|---|---|---|
| `s1` | Nghiêm trọng | chặn luồng chính, sai tiền/dữ liệu, lộ/mất quyền (bảo mật), crash/treo — **không có cách vòng** |
| `s2` | Chính | chức năng sai hoặc thiếu nhưng **có cách vòng**, hoặc lỗi ở luồng phụ |
| `s3` | Nhỏ | hiển thị, nội dung, trải nghiệm — không làm sai kết quả |

**Area — độ rộng bị ảnh hưởng** (căn cứ: bảng ảnh hưởng `analysis.md` mục 7, người dùng ở mục 3.1):

| Tag | Phạm vi | Ví dụ |
|---|---|---|
| `a1` | Toàn hệ thống / nhiều service / mọi người dùng | đăng nhập, thanh toán chung, cấu hình toàn cục |
| `a2` | Cả một tính năng hoặc luồng chính của nó | toàn bộ luồng chuyển tiền |
| `a3` | Một màn hình / endpoint / luồng phụ | màn lịch sử giao dịch, API lọc |
| `a4` | Cục bộ: một thành phần, trường hợp biên hiếm | định dạng số ở một ô, ngôn ngữ hiếm |

Không chắc giữa hai mức → chọn mức **nặng hơn**; không có căn cứ (không biết lỗi ảnh hưởng ai) → hỏi user kèm đề xuất.

**Thứ tự và tần suất chạy suy từ severity × area** — mọi scenario trong acceptance vẫn phải PASS:

| Bộ chạy | Điều kiện | Gauge | Khi nào |
|---|---|---|---|
| Smoke | `s1` và (`a1` hoặc `a2`) | `--tags "s1 & (a1 \| a2)"` | mọi bản build, chạy đầu tiên |
| Regression nhanh | `s1` hoặc `s2` | `--tags "s1 \| s2"` | mỗi release, sau mỗi merge vào nhánh chính |
| Regression đầy đủ | tất cả | không lọc | theo lịch, trước release lớn |

Severity của **test scenario** (`s1–s3`, chữ thường) khác mức **vi phạm** S1–S4 (chữ hoa, `sj96-project-init/standards/severity.md`) — đừng lẫn.

### 7. Đánh dấu tự động hoá
Tiêu chí tự động hoá: ổn định, lặp lại, `s1`/`s2` hoặc area `a1`/`a2`, có locator/API rõ. Scenario đạt → `gauge \`specs/<nhóm>/<tính năng>/<nội dung>.spec\`` (`<tính năng>` = field `Tính năng:` ở `analysis.md` mục 2 = tag tính năng của spec; Feature thì trùng slug hồ sơ, `bug-*`/`auto-*`/`refactor-*` thì không) và **viết scenario Gauge ngay** (skill `sj96-gauge-automation`; lớp API/web/thiết bị: `sj96-api-testing` / `sj96-web-automation` / `sj96-mobile-automation`). Không đạt (thăm dò, cần đánh giá bằng mắt, chạy 1 lần) → `không`, viết đủ bước. Quy tắc tính toán/validation thuần → ưu tiên **unit test** (skill `sj96-unit-testing`), không cần E2E.

### 8. Kiểm
`pipeline-check verify-tests <file> --analysis <analysis.md>` PASS. Phần máy không kiểm được (expected có thật sự kiểm chứng được, scenario có thừa/thiếu so với bảng kỹ thuật) → tự soát theo quy tắc mục 5, ghi mức độ cho phát hiện (S1–S4).

## Test plan
Theo `templates/test-plan.md` — ngắn (≤ 2 trang), toàn bảng, mỗi dòng chiến lược trỏ tới **tài liệu hoặc lệnh cụ thể** để agent thực thi được và người đọc lướt được:
rủi ro → cách test → ở đâu/bằng gì → tiêu chí vào/ra đo được → thứ tự thực hiện → báo cáo ở đâu. Không viết đoạn văn lý thuyết.
