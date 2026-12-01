---
name: sj96-web-automation
description: Lớp điều khiển trình duyệt cho automation web dưới Gauge — khám phá trang (claude-in-chrome hoặc playwright codegen), page object với locator theo vai trò/nhãn người dùng thấy (test id dự phòng), Playwright dùng như thư viện (Gauge là runner), mỗi scenario một browser context sạch, screenshot + trace khi fail, chạy thật trên Chromium/Edge/Chrome/Firefox/WebKit tới khi PASS ổn định. Dùng khi tự động hoá test scenario web, sửa automation web flaky/hỏng, hoặc dựng phần web cho bộ Gauge.
license: MIT
compatibility: Cần Node.js, Gauge và Playwright (trình duyệt đã cài trên máy).
---

# Web Automation

Automation web = **spec Gauge** (skill `sj96-gauge-automation` — nguồn duy nhất, mức nghiệp vụ) + **lớp điều khiển trình duyệt** của skill này: Playwright dùng như **thư viện** (`chromium.launch()`), không dùng runner `@playwright/test` — Gauge là runner duy nhất. Step implementation theo ngôn ngữ dự án — mặc định TypeScript (gauge-ts); dự án Java/Python/C# dùng Playwright của ngôn ngữ đó với cùng nguyên tắc. Mọi test phải **chạy thật và PASS ổn định** trước khi báo xong. Chỉ dùng thuật ngữ **test scenario**.

## Input
- Scenario Gauge của test scenario `Tự động hoá: gauge ...` (spec viết ở bước thiết kế test — `sj96-test-design`, `sj96-gauge-automation`). Step implementation thực thi **đúng ý nghĩa step + expected** của spec, không tự nghĩ luồng mới.

## Cấu trúc (trong project Gauge)
```
specs/<nhóm>/<tính năng>/<nội dung>.spec ← spec mức nghiệp vụ, tag "web" (templates/email-web.spec)
specs/<nhóm>/<tính năng>/<tính năng>.cpt ← concept: chuỗi bước dùng lại (templates/dang-nhap-web.cpt)
tests/web_common_steps.ts                ← step dùng chung (mở trang, bấm nút, kiểm tra trang/lỗi) + hook phiên (templates/web_common_steps.ts)
tests/<tính_năng>_steps.ts               ← step riêng tính năng (templates/web_login_steps.ts)
support/web/browser.ts                   ← browser cho suite, context + trace cho từng scenario (templates/browser.ts)
support/web/routes.ts                    ← tên trang trong spec → route + dấu hiệu đã tải (templates/routes.ts)
support/web/accounts.ts                  ← tên tài khoản trong spec → thông tin đăng nhập từ biến môi trường (templates/accounts.ts)
support/web/pages/<trang>_page.ts        ← page object: locator + thao tác của 1 trang (templates/login_page.ts)
docs/features/<slug>/exploration-web.md ← ghi chép khám phá (templates/exploration-notes.md)
env/<môi trường>/web.properties          ← WEB_BASE_URL, BROWSER, HEADLESS, VIEWPORT_*, WEB_TIMEOUT_MS (không chứa bí mật)
```
Scenario web **phải có tag `web`** — hook mở context, lưu bằng chứng chỉ chạy cho tag này, nên spec API/mobile không mở trình duyệt.

## Quy trình

### 1. Khám phá trang — mỗi scenario
- Có skill `claude-in-chrome` → mở trang, đi đúng luồng của scenario, đọc cây accessibility/DOM để lấy **tên vai trò, nhãn, text** của từng phần tử. Không có → `npx playwright codegen <url>` (user chạy, gửi lại locator sinh ra) hoặc đọc mã nguồn UI trong repo.
- Ghi vào `docs/features/<slug>/exploration-web.md`: trang + route + dấu hiệu đã tải, phần tử + locator ưu tiên + dự phòng, hành vi động (toast, spinner, redirect) + **thời gian đo** → timeout = thời gian đo × 2, tối thiểu 5s.
- Lần sau đọc ghi chép, không khám phá lại.

### 2. Locator — theo cái người dùng thấy, dự phòng test id
| # | Locator | Khi nào |
|---|---|---|
| 1 | `getByRole('button', { name: 'Đăng nhập' })` | mặc định — khớp cả accessibility |
| 2 | `getByLabel('Email', { exact: true })` | ô nhập có label |
| 3 | `getByPlaceholder(...)` · `getByText(...)` | không có role/label rõ |
| 4 | `getByTestId('login-email')` | dự phòng — ghép bằng `.or(...)` sau locator 1–3 |
| 5 | CSS/XPath theo thuộc tính ổn định | cuối cùng; **không** theo vị trí (`nth-child`, `div > div:nth(3)`) |

- Locator khai báo **một lần trong page object**; spec chỉ có tên nghiệp vụ (tên trang, nhãn nút người dùng thấy), step không chứa selector.
- Toạ độ (`page.mouse.click(x, y)`) chỉ cho canvas/bản đồ — tính theo bounding box của phần tử, không pixel tuyệt đối.
- Phải xuống mức 4–5 vì app thiếu label/role → nợ S3 vào `docs/debt.md` (accessibility + automation), đề xuất dev bổ sung — trong bộ agent: trả mục "Debt:", điều phối viên ghi.

### 3. Viết code
- **Page object** (`support/web/pages/`): class nhận `Page`, locator là getter, thao tác nghiệp vụ (`enterEmail`), doc comment tiếng Việt, không assert.
- **Step chung trước, step riêng sau:** `pipeline-check steps --grep "<từ>"` — `mở trang <name>`, `bấm nút <name>`, `kiểm tra trang <name> hiển thị`, `kiểm tra thông báo lỗi <message>` đã có thì dùng lại; trang mới chỉ cần thêm dòng vào `routes.ts`.
- **Chờ bằng điều kiện:** Playwright tự chờ phần tử actionable; chờ kết quả bằng `locator.waitFor()`, `page.waitForURL(...)`. Không `waitForTimeout`/sleep cố định, trừ chờ có lý do ghi trong comment.
- **Mỗi scenario một context mới** (hook `BeforeScenario` tag `web`) — không phụ thuộc thứ tự chạy, không dùng chung cookie. Cần đăng nhập sẵn cho nhiều scenario → `storageState` theo vai trò tạo một lần ở `BeforeSuite`, không bỏ bước đăng nhập ở scenario đang kiểm đăng nhập.
- **Scenario fail** → hook `AfterScenario` lưu screenshot toàn trang + `trace.zip` vào `reports/web/fail-*/` và ghi đường dẫn vào báo cáo Gauge. Xem trace: `npx playwright show-trace <trace.zip>`.
- Bí mật (mật khẩu, token) qua biến môi trường máy/CI (`ACCOUNT_<KEY>_EMAIL/PASSWORD`) — không commit vào `env/`, không đặt trong spec.
- Import, format: `pipeline-check fix`.

### 4. Trình duyệt, kích thước màn hình
- `BROWSER=chrome|msedge` dùng trình duyệt đã cài (không tải gì); `chromium|firefox|webkit` cần `npx playwright install <tên>` → **hỏi user trước** khi tải.
- Ma trận trình duyệt × viewport chọn theo test plan (pairwise khi nhiều tham số — skill `sj96-test-design`); mỗi tổ hợp là một lần chạy với `env/<tên>/web.properties`, không nhân bản spec.
- Responsive: thêm tag `mobile-web` **bên cạnh** tag `web` (hook chỉ mở trình duyệt cho tag `web`) + env đặt `VIEWPORT_WIDTH/HEIGHT`; khác hẳn về luồng → scenario riêng.

### 5. Chạy thật tới khi ổn định
```
npx gauge run --tags "web" specs/<nhóm>/<tính năng>
```
- PASS **3 lần liên tiếp** trên trình duyệt đã chọn. Trình duyệt/môi trường chưa chạy → ghi rõ "chưa chạy trên ..." (không báo là đã PASS).
- FAIL → mở screenshot + trace, so với ghi chép khám phá; cần nhìn lại trang → `claude-in-chrome`. Fix loop của `sj96-work-pipeline`.
- **Flaky** = **S2**: tìm gốc (chờ chưa đúng điều kiện, dữ liệu dùng chung, animation, môi trường), không retry để che.
- Windows: Gauge plugin `ts` cần launcher trung gian (skill `sj96-gauge-automation`, lesson S2) — Git Bash thêm thư mục launcher vào PATH bằng dạng `/c/...` (`cygpath -u`), không dùng `C:/...`.

## Không làm
- Không viết test chưa từng chạy rồi báo xong.
- Không sửa spec/step cho PASS bằng cách nới expected hoặc bỏ bước — spec là hợp đồng (skill `sj96-gauge-automation`, mục "Bảo trì scenario").
- Không đặt URL, selector, mật khẩu trong spec; không chạy automation phá dữ liệu trên production.
- Không dùng `@playwright/test` song song với Gauge cho cùng scenario — một nguồn, một runner.

## Mức kiểm chứng của template
2026-11-28, Windows 11: Gauge 1.6.18 + gauge-ts 0.5.1 + TypeScript 5.9 + Playwright 1.65.1, `BROWSER=msedge` (Edge đã cài, không tải trình duyệt), app giả lập local: type-check sạch; `gauge validate` không lỗi; `email-web.spec` 3/3 scenario PASS, 3 lần liên tiếp; mật khẩu sai → ts-11 FAIL đúng, lưu `screenshot.png` + `trace.zip`, đường dẫn có trong báo cáo HTML; `pipeline-check lint` không lỗi spec (cả `.sh` và `.ps1`). Chưa chạy trên Firefox/WebKit và app thật.
