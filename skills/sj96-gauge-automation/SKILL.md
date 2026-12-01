---
name: sj96-gauge-automation
description: Automation E2E API/web/mobile bằng Gauge theo hướng specification-driven — viết/sửa spec (.spec), concept (.cpt), step implementation gauge-ts, dùng thư viện step core (biến :ST_/:SP_/:SC_, dữ liệu ngẫu nhiên, JSON path), tag ts-NN + severity/area. Dùng cho mọi automation test scenario; lớp kênh ở sj96-api-testing, sj96-web-automation, sj96-mobile-automation.
license: MIT
compatibility: Cần Node.js và Gauge (plugin ts, json-report).
---

# Gauge Automation (specification-driven)

**Spec là nguồn duy nhất** của test scenario tự động hoá: viết spec trước (ở bước thiết kế test), rồi mới viết step implementation cho tới khi spec chạy được. `test-scenarios.md` (skill `sj96-test-design`) giữ phân tích kỹ thuật, bảng độ phủ, scenario làm tay; scenario tự động hoá chỉ trỏ tới spec:
```markdown
- **Tự động hoá:** gauge `specs/vi/so-du/xem-so-du.spec`
```
`pipeline-check verify-tests` kiểm spec đó có scenario mang tag `ts-01` (ID của scenario viết thường) với ≥ 1 step.

**Trong một feature** (skill `sj96-work-pipeline`): spec viết ở **bước 4 Acceptance**; `acceptance.md` ghi `Cách verify: gauge \`<spec>\`` và `freeze` đóng băng spec + mọi concept cùng thư mục + concept dùng chung mà spec gọi tới (kể cả gián tiếp) — hook chặn sửa tới khi feature xong. Từ đó chỉ step implementation được sửa để scenario PASS. Kết quả cuối lấy từ báo cáo JSON của Gauge (`json-report`), `verify --stage done` đối chiếu từng tag `ts-*`.

## Step implementation + concept = kho tri thức (đọc trước khi viết)
Mọi step implementation và concept đã có là thứ **dùng lại**, không viết lặp. Trước khi viết spec mới:
1. `pipeline-check steps --grep "<động từ hoặc từ khoá>"` — danh mục step + concept kèm vị trí (`file:dòng`), rẻ hơn đọc code.
2. Có sẵn → dùng đúng câu chữ đó trong spec (tham số thay giá trị).
3. Chỉ thiếu → mới viết step/concept mới, theo quy tắc dưới; đặt câu chữ tổng quát để lần sau dùng lại (tham số hoá giá trị, không gắn 1 màn/1 dữ liệu cụ thể).
4. Hai step gần nghĩa (vd: `bấm nút tiếp tục` và `chạm tiếp tục`) → gộp làm một, sửa chỗ dùng; không để kho có từ đồng nghĩa.
5. Dọn kho: `pipeline-check steps --unused` liệt kê step/concept không spec/concept nào dùng (thư viện `core_*` được bỏ qua) — một trong hai bằng chứng khi xoá (skill `sj96-housekeeping`).

## Thư viện step dùng chung: biến, dữ liệu ngẫu nhiên, JSON (bắt buộc mọi project Gauge)
Một bản dùng chung cho **mọi project**, chép từ `templates/core/` khi dựng project Gauge (dependency: `jsonpath-plus`; unit test: `vitest`):

| File template | Đặt tại | Vai trò |
|---|---|---|
| `variables.ts`, `fake.ts`, `json.ts`, `expression.ts`, `table.ts` | `support/core/` | biến `:ST_/:SP_/:SC_`, token sinh dữ liệu, JSON path, điều kiện kiểm tra, đọc bảng |
| `core.test.ts` | `support/core/` | unit test (nhánh lỗi, biên) — chạy trong `lint.tests`; tên test dùng mã quy tắc của thư viện (`VAR-`, `FAKE-`, `DATE-`, `DATA-`, `JSON-`, `EXPR-`, `TABLE-`) |
| `core_variable_steps.ts`, `core_json_steps.ts` | `tests/` | step dùng chung |
| `core_text_parameter_parser.ts` | `tests/` | **bắt buộc**: giữ tham số dạng chữ (gauge-ts mặc định đổi `"0912345678"` thành số 912345678 — lesson S4) |
| `bien-json.spec` | `specs/he-thong/thu-vien-step/` | spec tự kiểm + ví dụ; chạy lại mỗi lần chép bản core mới |

**Không đụng độ giữa thư viện và project:**
- Thư viện là **hợp đồng chung**: không sửa file `core_*` / `support/core/*` trong project. Thiếu hoặc lỗi → sửa ở skill này (kèm unit test + `bien-json.spec`), tăng `CORE_VERSION` trong `variables.ts`, chép lại vào các project. Đầu mỗi lượt chạy in `[core <version>] FAKE_SEED=...` để biết project đang dùng bản nào.
- Tên dành riêng: file `tests/core_*`, thư mục `support/core/`; câu chữ step của thư viện (Gauge báo lỗi khi hai implementation trùng câu — project không viết step trùng câu); prefix biến `:ST_/:SP_/:SC_`; tên token sinh dữ liệu trong `fake-data.md`. Token mới → thêm ở thư viện, không tự định nghĩa trong project.
- Step riêng của project đặt tên file theo tính năng (`<tính_năng>_steps.ts`), không bắt đầu bằng `core_`.
- Ngôn ngữ step implementation của automation dùng thư viện là **TypeScript (gauge-ts)** ở mọi project — spec và concept không phụ thuộc ngôn ngữ app. Project buộc phải dùng ngôn ngữ khác (user quyết định) → viết bản chuyển ngữ giữ nguyên câu chữ step, cú pháp token, điều kiện, và chạy `bien-json.spec` **không sửa** tới khi PASS.

Step có sẵn (bảng tham số viết ngay dưới step):

| Step | Bảng |
|---|---|
| `lưu <biến> bằng <giá trị>` · `lưu <biến> bằng <giá trị> kiểu <kiểu>` · `lưu các biến <bảng>` | biến \| giá trị \| kiểu |
| `kiểm tra giá trị <thực tế> <điều kiện>` · `kiểm tra các giá trị <bảng>` · `kiểm tra biến <biến> chưa có giá trị` | giá trị \| điều kiện |
| `tạo JSON object <biến> <bảng>` · `tạo JSON array <biến> <bảng>` · `tạo JSON <biến> bằng <json hoặc <file:...>>` | json path \| kiểu \| giá trị |
| `tạo JSON array <biến> gồm <n> phần tử theo mẫu <bảng>` · `... theo mẫu JSON <json / <file:...> / biến>` — token sinh lại từng phần tử, `:index`, `:stt` | json path \| kiểu \| giá trị (path tính từ phần tử) |
| `cập nhật JSON <biến> <bảng>` (kiểu `xoá` để xoá) · `cập nhật JSON <biến> tại <path> bằng <giá trị>` · `xoá <path> khỏi JSON <biến>` | json path \| kiểu \| giá trị |
| `lấy <path> từ JSON <nguồn> lưu vào <biến>` · `lấy các giá trị từ JSON <nguồn> <bảng>` | json path \| biến |
| `kiểm tra JSON <nguồn> <bảng>` · `kiểm tra JSON <nguồn> tại <path> <điều kiện>` | json path \| điều kiện |

- Cột `kiểu`: trống/`auto` (một biến/token thì giữ kiểu của nó, còn lại chuỗi), `string`, `number`, `boolean`, `null`, `json`, `object`, `array`, `date`, `datetime` (kèm định dạng `datetime\|dd/MM/yyyy HH:mm`), `timestamp`, `epoch`, `xoá`.
- Giá trị lấy từ biến: `:SC_resp` (cả biến, giữ kiểu) hoặc một phần `:SC_resp[$.data.id]`.
- Điều kiện một cột: `> 1`, `= 'abc'`, `is null`, `not null`, `is empty`, `length >= 2`, `contains 'abc'`, `in ('A', 'B')`, `all > 0`, `count = 2`, `is datetime`, ghép `and` / `or`. Chuỗi trong nháy so đúng kiểu chuỗi.
- Tên cột nhận tiếng Việt hoặc tiếng Anh; cột lạ → lỗi.

**Token dữ liệu, định dạng ngày, cột kiểu, toàn bộ cú pháp điều kiện, bẫy `\` và `|` khi viết spec: đọc `fake-data.md`** (chỉ khi cần viết/sửa spec dùng chúng).

Quy tắc:
- Từ 2 kiểm tra/lưu liên tiếp trở lên → nên dùng step bảng (dễ đọc, báo đủ mọi dòng sai trong một lần chạy). Đây là quy ước viết — lint **không** kiểm dữ liệu kiểm tra trong spec (giá trị, điều kiện, nội dung bảng); lint chỉ kiểm cấu trúc (động từ, tag, chuỗi ≥ 3 step lặp → concept, thư mục).
- Step riêng của tính năng nhận tham số qua `resolveText()` / `resolve()` để dùng được biến và token (`nhập email ":SC_email"`); kết quả cần kiểm sâu → lưu vào biến (`lưu body phản hồi vào ":SC_resp"`) rồi dùng `kiểm tra JSON`, không viết step kiểm tra riêng cho từng field.
- **Mức nghiệp vụ vs JSON path:** spec API (tag `api`) được dùng thẳng step biến/JSON — field của contract là thứ người dùng API đọc hiểu. Spec web/mobile và spec luồng nghiệp vụ gói step JSON/biến vào **concept có tên nghiệp vụ** (`# kiểm tra số dư ví hợp lệ`), spec chỉ gọi concept.
- **Cấp biến:** `:SC_` ghi/đọc trong scenario. `:SP_` / `:ST_` chỉ được **ghi** ở context step (trước scenario đầu tiên) hoặc hook — không ghi trong thân scenario để scenario khác đọc (scenario phải chạy riêng được: `--tags ts-02`). Chạy song song (`gauge run -p`) thì mỗi luồng có kho suite riêng: `:ST_` không chia sẻ giữa các luồng.
- Dữ liệu ngẫu nhiên in `FAKE_SEED` đầu lượt chạy; chạy lại với seed đó để tái hiện lần fail.
- Giá trị cố định có ý nghĩa nghiệp vụ (biên, giá trị từ requirement) viết thẳng; chỉ dùng token cho dữ liệu "bất kỳ hợp lệ" hoặc cần duy nhất.

## Quy tắc viết spec (lint kiểm — `specs.dir` trong `pipeline.conf`)
| Quy tắc | Ví dụ đúng | Sai |
|---|---|---|
| **Step mở đầu bằng động từ, viết thường** — bấm, chạm, chọn, nhập, xoá, thiết lập, kiểm tra, xem, mở, đóng, gọi, gửi request, đăng nhập, vuốt, cuộn, chờ, quay lại, tạo, cập nhật, lưu, tải, bật, tắt, xác nhận, chuyển, thanh toán... (project thêm bằng `specs.verb = <động từ>`) | `* nhập số điện thoại "0912345678"` · `* kiểm tra màn "Home" hiển thị` | `* Nhập số...` · `* Màn Home hiển thị` · `* Người dùng nhập...` |
| **Tên scenario mô tả hành vi, không chứa ID** | `## chủ ví xem được số dư ví của mình` | `## TS-01 Chủ ví xem...` |
| **ID là tag** `ts-<n>` — đúng 1 tag/scenario, không trùng trong spec | `Tags: ts-01, s1, a2, smoke` | thiếu `ts-*`, hai `ts-*` |
| **Severity + Area** — đúng 1 tag `s1|s2|s3` và 1 tag `a1|a2|a3|a4`/scenario, khớp field Severity/Area của test scenario (skill `sj96-test-design` mục 6) | `Tags: ts-01, s1, a2` | thiếu `s*`/`a*`, `p0`, hai tag severity |
| **Tag** chữ thường không dấu, chỉ `[a-z0-9]` và `-` | `s1`, `a2`, `smoke`, `api`, `dang-nhap`, `security` | `S1`, `đăng-nhập`, `Smoke Test` |
| **Chuỗi step lặp → concept**: ≥ 3 step liên tiếp giống nhau (bỏ qua giá trị tham số) xuất hiện ≥ 2 nơi → gom thành concept (`specs.chain` đổi độ dài) | `* nhập số điện thoại "091234567" và bấm tiếp tục` (concept = nhập + bấm) | lặp lại `nhập` → `bấm` → `nhập OTP` ở nhiều scenario |
| **Concept** mở đầu bằng động từ viết thường, không trùng tên | `# nhập số điện thoại <phone> và bấm tiếp tục` | `# Đăng nhập lại` |
| **Step implementation** (`specs.impl`) cùng quy tắc động từ viết thường | `@Step('bấm nút tiếp tục')` | `@Step("Bấm nút <name>")` |

Thêm:
- **Mức nghiệp vụ, không mức kỹ thuật:** spec không chứa locator, URL, id, token — dùng tên nghiệp vụ (`"của mình"`, `"chủ ví"`) và ánh xạ trong step implementation qua biến môi trường. PO đọc spec phải hiểu.
- **Một step một hành động:** `nhập ...` và `bấm ...` là 2 step; cần gọn thì gom bằng concept (`nhập số điện thoại <phone> và bấm tiếp tục`), không viết step implementation "nhập và bấm".
- **Tag chuẩn:** severity `s1`/`s2`/`s3` + area `a1`–`a4` (bắt buộc, thay `p0`/`p1`/`p2`); loại `smoke`, `regression`, `security`, `boundary`; kênh `api`, `web`, `mobile`; tính năng = **slug tính năng** (`so-du`, `dang-nhap`). Spec-level `Tags:` cho kênh + tính năng.
- **Dữ liệu theo bảng** cho BVA/DT: bảng ở đầu spec (mỗi dòng chạy lại các scenario) hoặc bảng làm tham số step — mỗi dòng ứng với 1 hàng phân tích kỹ thuật trong `test-scenarios.md`.
- Context step (trước scenario đầu) cho điều kiện chung; teardown sau dòng `___`.

## Động từ = thao tác người dùng thấy được
Step gọi tên **thao tác thật** trên màn hình/công cụ, không gọi tên kết quả trừu tượng:

| Dùng | Không dùng | Vì sao |
|---|---|---|
| `nhập số điện thoại "0912..."` | `gửi số điện thoại "0912..."` | người dùng *nhập* vào ô, không "gửi" |
| `bấm nút tiếp tục` · `chọn ngân hàng "VCB"` | `submit form` · `xử lý ngân hàng` | thao tác cụ thể, ai đọc cũng làm lại được |
| `gửi request xem số dư ví "của mình"` | `gửi số dư ví` · `xem số dư` (khi step là gọi API) | **gửi** chỉ dùng khi có điểm đến rõ: `gửi request ...`, `gửi yêu cầu ...` |
| `kiểm tra thông báo lỗi "..."` | `lỗi hiển thị` | step bắt đầu bằng động từ |

Lint chỉ chấp nhận `gửi request` / `gửi yêu cầu`, không chấp nhận `gửi` đứng một mình. Concept đặt tên theo chuỗi thao tác nó gom (`nhập số điện thoại <phone> và bấm tiếp tục`) hoặc theo mục tiêu nghiệp vụ khi gom cả luồng (`đăng nhập bằng số điện thoại <phone> và OTP <otp>`).

## Cấu trúc thư mục spec — tối đa 3 cấp (lint kiểm, `specs.depth`)
`specs/<nhóm>/<tính năng>/<nội dung>.spec` — 2 thư mục cha + file. Đọc đường dẫn là biết tính năng và nội dung, không phải mở file:

| Cấp | Là gì | Ví dụ |
|---|---|---|
| `<nhóm>` | miền nghiệp vụ / module lớn (khớp nhóm thư mục code nếu có) | `tai-khoan`, `vi`, `thanh-toan` |
| `<tính năng>` | tính năng = field `Tính năng:` của `analysis.md` | `dang-nhap`, `so-du`, `chuyen-tien` |
| `<nội dung>.spec` | khía cạnh được kiểm | `so-dien-thoai.spec`, `xem-so-du.spec`, `han-muc.spec` |

- Tên thư mục/file: chữ thường không dấu, `[a-z0-9]` và `-`; không dùng tên chung chung (`test`, `misc`, `other`, `temp`, `new`, `old`, `example`, `sample`, `demo`...) — lint báo lỗi.
- Project nhỏ được phép nông hơn (`specs/<tính năng>/<nội dung>.spec`); **không** sâu hơn 3 cấp. Cần cấp thứ 4 = tính năng quá to → tách tính năng hoặc đổi nhóm, không lồng thêm.
- Concept: riêng một tính năng → cạnh spec của nó (`specs/vi/so-du/so-du.cpt`); dùng ở nhiều nhóm → `specs/concepts/<nhóm>.cpt`. Concept dùng lại chỉ một chỗ thì để ở chỗ đó.
- **Tên tính năng là một:** field `Tính năng:` của `analysis.md` mục 2 = thư mục `<tính năng>` = tag tính năng ở dòng `Tags:` đầu spec (Feature: cũng là slug hồ sơ `docs/features/<slug>`; việc khác như `bug-*`, `auto-*` có slug hồ sơ riêng nhưng dùng đúng tên tính năng) (chữ thường không dấu, `[a-z0-9-]`, vd `so-du`). Lint báo spec thiếu tag trùng tên thư mục tính năng.
- `ts-<n>` chỉ duy nhất trong **một** spec (mỗi feature đánh TS từ 01) → chạy một scenario luôn kèm tag tính năng: `--tags "ts-01 & so-du"`. Thư mục để **tìm**, tag để **chọn chạy**.
- Project cũ đang để phẳng `specs/<feature>.spec`: chuyển dần theo tính năng khi chạm tới, được user đồng ý (changelog: `tạo` đường dẫn mới + `xoá` đường dẫn cũ, Vì sao `user quyết định <ngày>: dời theo cấu trúc 3 cấp`), không dời hàng loạt khi không có task.
- **Spec ở repo automation riêng:** acceptance/test-scenarios của repo app trỏ bằng đường dẫn tương đối từ gốc project app (`gauge \`../<repo-automation>/specs/vi/so-du/xem-so-du.spec\``); `e2e.report` trong `pipeline.conf` của app trỏ tới báo cáo JSON bên repo automation. Hai repo phải nằm cạnh nhau trên máy chạy kiểm tra (ghi trong README của cả hai).

## Bảo trì scenario khi tính năng mới/cập nhật
Thiết kế test cho thay đổi = **viết scenario mới + rà scenario cũ** của vùng bị ảnh hưởng (bảng ảnh hưởng `analysis.md` mục 7). Với mỗi scenario có sẵn, quyết định 1 trong 4, ghi vào `analysis.md` mục "Scenario hiện có bị ảnh hưởng":

| Quyết định | Khi nào | Bắt buộc ghi |
|---|---|---|
| **giữ** | hành vi không đổi | — (chạy làm regression) |
| **cập nhật** | requirement đổi hành vi mà scenario kiểm | R-/BR- mới hoặc quyết định của user |
| **loại bỏ** | hành vi bị bỏ khỏi sản phẩm | R-/BR- hoặc quyết định của user; step/concept chỉ scenario đó dùng → xoá theo quy trình 2 bằng chứng |
| **gộp/tách** | trùng phủ hoặc scenario quá to | `user quyết định <ngày>` + lý do + scenario đích |

**Scenario là hợp đồng bảo đảm hệ thống vẫn chạy đúng thiết kế — không bao giờ sửa/xoá scenario chỉ vì nó chạy không PASS.** Scenario FAIL → lỗi ở code (sửa code) hoặc ở môi trường/automation (sửa step implementation, locator, dữ liệu — không đổi câu chữ hay expected của spec). Expected của scenario thật sự sai → đó là requirement sai: đang trong feature → `sj96-work-pipeline` restart; ngoài feature → mở feature mới với mục "Lần làm trước" (yêu cầu ban đầu + spec hiện có làm ví dụ sai). Không sửa tại chỗ. Lint changelog chặn dòng `sửa`/`xoá` file `.spec`/`.cpt`/`test-scenarios.md` mà cột Vì sao không có R-/BR-/TS- hoặc `user yêu cầu|quyết định|đồng ý ...`; hook chặn sửa spec/concept đang đóng băng cùng acceptance.

## Cấu trúc project (theo `gauge init ts`, Gauge 1.6)
```
<automation root>/
├── manifest.json                    ← {"Language": "ts", "Plugins": ["html-report", "json-report"]} — json-report là bằng chứng cho verify done
├── env/default/default.properties   ← gauge_reports_dir, screenshot_on_failure, gauge_specs_dir...
├── env/default/ts.properties        ← STEP_IMPL_DIR = tests
├── env/<staging|dev>/*.properties   ← biến theo môi trường (không chứa bí mật)
├── specs/<nhóm>/<tính năng>/<nội dung>.spec ← spec mức nghiệp vụ (tối đa 3 cấp — mục dưới)
├── specs/<nhóm>/<tính năng>/<tính năng>.cpt ← concept riêng của tính năng; dùng chung nhiều nhóm: specs/concepts/<nhóm>.cpt
├── tests/<domain>_steps.ts          ← step implementation — CHỈ file có class step/parser (gauge-ts nạp mọi file ở đây)
├── tests/core_variable_steps.ts, core_json_steps.ts, core_text_parameter_parser.ts ← thư viện dùng chung (templates/core) — không sửa tại project
├── support/core/                    ← biến, token dữ liệu, JSON, điều kiện kiểm tra + unit test (templates/core)
├── support/                         ← client, screen object, session — ngoài thư mục step
├── contracts/                       ← OpenAPI đã ghim (sj96-api-testing)
└── tsconfig.json                    ← KHÔNG bật experimentalDecorators: gauge-ts 0.5 dùng decorator chuẩn TypeScript 5
```
`pipeline.conf`: `specs.dir = specs`, `specs.impl = tests`, `specs.depth = 3` (mặc định), `lint.specs = npx gauge validate specs`, `e2e.report = reports/json-report/result.json` (mặc định — báo cáo JSON mà `verify --stage done` đối chiếu). Step implementation: TypeScript (gauge-ts) để dùng thư viện core (mục trên); spec + concept không phụ thuộc ngôn ngữ app. `specs.impl` cũng nhận thư mục step Java/Python (`@Step("...")` / `@step("...")`) khi user quyết định dùng bản chuyển ngữ.

## Viết step implementation
- `import { Step, BeforeSuite, BeforeScenario, AfterScenario, DataStoreFactory, Gauge, ExecutionContext } from 'gauge-ts'` — export mặc định 1 class mỗi file trong `tests/`, nhóm theo domain (`wallet_steps.ts`, `login_steps.ts`).
- Dữ liệu giữa các step: biến `:SC_/:SP_/:ST_` (`setVar`/`getVar` trong `support/core/variables.ts`, nằm trên DataStore của Gauge); không dùng biến toàn cục cho dữ liệu scenario.
- Hook theo tag (`@BeforeScenario({ tags: ['mobile'] })`) để chạy spec API không mở thiết bị.
- Assert bằng `assert` của Node với thông điệp có ngữ cảnh (request/response đã che dữ liệu nhạy cảm; tên phần tử + màn hình).
- Doc comment tiếng Việt cho class/helper; step text đã là tài liệu nên không comment lặp lại.

## Chạy
| Mục đích | Lệnh |
|---|---|
| Kiểm mọi step có implementation (nhanh, không cần thiết bị/API) — `lint.specs` | `npx gauge validate specs` |
| Chạy tất cả / theo kênh | `npx gauge run specs` · `npx gauge run --tags "api" specs` |
| Smoke | `npx gauge run --tags "s1 & (a1 | a2)" specs` (kết hợp: `--tags "s1 & api"`) |
| Regression nhanh | `npx gauge run --tags "s1 | s2" specs` |
| Một test scenario | `npx gauge run --tags "ts-01 & so-du" specs` (ts-<n> chỉ duy nhất trong 1 spec — luôn kèm tag tính năng) · cả tính năng: `npx gauge run specs/vi/so-du` |
| Một môi trường | `npx gauge run --env staging specs` |

- Báo cáo HTML: `reports/html-report/index.html`; báo cáo JSON (`json-report`, bắt buộc): `reports/json-report/result.json` — bằng chứng cho `verify --stage done`; CI cần XML: `gauge install xml-report` + thêm vào `manifest.json`.
- PASS **3 lần liên tiếp** mới tính là ổn định; flaky = **S2**, sửa gốc, không dùng `--max-retries-count` để che.
- Bằng chứng: lệnh + `Scenarios: n executed n passed` + đường dẫn báo cáo → `tasks.md` mục Kết quả acceptance.

## Windows: plugin `ts` không khởi động (lesson S2)
Triệu chứng: `'launcher.bat' is not recognized as an internal or external command`. Dùng `templates/gauge-win-launcher.bat` (đổi tên thành `launcher.bat`, sửa version plugin nếu khác) trong một thư mục, đặt thư mục đó lên đầu PATH khi chạy Gauge — vd: `tools/gauge-win/` trong project + script chạy thêm vào PATH. Đổi PATH cấp user → **hỏi user trước**. Kiểm lại khi nâng Gauge/plugin.

## Mức kiểm chứng
- 2026-11-28 — Gauge 1.6.44 + gauge-ts 0.5.1 + TypeScript 5.9: `gauge validate` không lỗi với spec + concept + step theo quy tắc trên; spec API chạy qua concept 3/3 PASS với mock; lọc `--tags "p0 & api"` đúng; `pipeline-check lint` PASS trên chính các template; `templates/gauge-win-launcher.bat` dùng thật làm launcher trung gian.
- 2026-11-29 — thư viện `templates/core` (Gauge 1.6.18, gauge-ts 0.5.1, jsonpath-plus 11.3, Vitest 5.1): 68 unit test PASS (chạy lặp với seed khác nhau); `bien-json.spec` 6/6 PASS ba lần liên tiếp; bảng kiểm tra sai báo đủ mọi dòng; `pipeline-check lint` (sh + ps1) không lỗi spec; chạy chung với spec web 9/9 PASS.
- 2026-11-29 (lần 2) — điều kiện một cột, kiểu ngày giờ, biến + JSON path, array theo mẫu, `:ip[v4|v6]`: 105 unit test PASS (3 lần); `bien-json.spec` 9/9 PASS ba lần liên tiếp; spec sai báo đủ 5 dòng (kể cả điều kiện viết sai); `pipeline-check lint` (sh + ps1) không lỗi spec.

## Không làm
- Không viết test scenario tự động hoá 2 lần (vừa đủ bước trong `test-scenarios.md` vừa trong spec).
- Không viết step/concept mới khi kho đã có step cùng nghĩa (tra `pipeline-check steps` trước).
- Không đặt locator/URL/id/token trong spec; không để spec phụ thuộc thứ tự chạy.
- Không sửa spec cho PASS khi hành vi sai — spec là hợp đồng; spec sai trong feature → `sj96-work-pipeline` restart, ngoài feature → mở feature mới với "Lần làm trước" (mục Bảo trì scenario).
