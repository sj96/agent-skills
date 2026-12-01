---
name: sj96-mobile-automation
description: Lớp điều khiển thiết bị cho automation mobile (Android/iOS) dưới Gauge — khám phá app bằng ARTEMIS, screen object với locator động trước/toạ độ dự phòng, phiên Appium qua WebdriverIO (standalone), step implementation cho spec Gauge, chạy thật trên thiết bị/emulator/simulator/device farm tới khi PASS ổn định. Dùng khi tự động hoá test scenario mobile, sửa automation mobile flaky/hỏng, hoặc dựng phần mobile cho bộ Gauge.
license: MIT
compatibility: Cần Node.js, Gauge, Appium + WebdriverIO; khám phá thiết bị bằng ARTEMIS (Android) nếu có.
---

# Mobile Automation

Automation mobile = **spec Gauge** (skill `sj96-gauge-automation` — nguồn duy nhất, mức nghiệp vụ) + **lớp điều khiển thiết bị** của skill này: Appium + WebdriverIO dùng như thư viện (`remote()`), không dùng test runner của WDIO. Step implementation theo ngôn ngữ dự án — mặc định TypeScript (gauge-ts); dự án Java/Python dùng Appium client tương ứng với cùng nguyên tắc. Khám phá app bằng **ARTEMIS** (rule `artemis.md` của user). Mọi test phải **chạy thật và PASS ổn định** trước khi báo xong.

## Input
- Scenario Gauge của test scenario `Tự động hoá: gauge ...` (spec viết ở bước thiết kế test — `sj96-test-design`, `sj96-gauge-automation`). Step implementation thực thi **đúng ý nghĩa step + expected** của spec, không tự nghĩ luồng mới.

## Cấu trúc (trong project Gauge)
```
specs/<nhóm>/<tính năng>/<nội dung>.spec ← spec mức nghiệp vụ, tag "mobile" (templates/login.spec)
specs/<nhóm>/<tính năng>/<tính năng>.cpt ← concept: chuỗi bước dùng lại (templates/login.cpt)
tests/<feature>_steps.ts                 ← step implementation (templates/login_steps.ts)
support/mobile/session.ts                ← phiên Appium: mở khi scenario "mobile" đầu tiên chạy, capabilities từ biến môi trường (templates/session.ts)
support/mobile/locate.ts                 ← tìm/chạm phần tử: động trước, toạ độ dự phòng (templates/locate.ts)
support/mobile/screens/<screen>_screen.ts ← screen object: locator + thao tác của 1 màn (templates/example_screen.ts)
docs/features/<slug>/exploration-mobile.md ← ghi chép khám phá ARTEMIS (templates/exploration-notes.md)
env/<môi trường>/mobile.properties       ← PLATFORM, APP_ID, APP_PATH, APPIUM_HOST/PORT (không chứa bí mật)
```
Scenario mobile **phải có tag `mobile`** (spec hoặc scenario) — hook mở phiên và chụp màn hình thiết bị chỉ chạy cho tag này, nên chạy spec API không cần Appium.

## Quy trình

### 1. Chọn thiết bị
- Android: `adb devices -l`. iOS: `xcrun simctl list devices booted` (macOS). Farm: cấu hình của project.
- **Nhiều thiết bị hoặc không rõ → hỏi user chọn** (rule ARTEMIS). Ghi serial/model/OS/độ phân giải vào ghi chép khám phá; đặt `ANDROID_SERIAL` / `IOS_UDID`.
- ARTEMIS lỗi / không thấy thiết bị → `mobile_diagnose` trước, không thử mò.

### 2. Khám phá bằng ARTEMIS — mỗi scenario
- Chạy đúng luồng của scenario trên thiết bị (Flash cho luồng ngắn, xác định; Pro khi cần kế hoạch, kiểm chứng, ADB/log).
- Tại mỗi màn: `mobile_get_device_state` lấy cây UI → ghi **locator ứng viên** theo thứ tự ưu tiên ở bước 3, kèm bounds và **toạ độ % màn hình** (xPct = x tâm / chiều rộng × 100, yPct = y tâm / chiều cao × 100) làm dự phòng.
- Ghi **thời gian chờ thực tế** mỗi chuyển màn/tải dữ liệu (từ trace, không tính độ trễ của model) → timeout trong code = thời gian đo × 2, tối thiểu 5s.
- Ghi UI thoáng qua (toast, snackbar, control tự ẩn) và cách bắt (chờ ngay sau hành động, timeout ngắn).
- Tất cả vào `docs/features/<slug>/exploration-mobile.md` dạng bảng — lần sau đọc ghi chép, không khám phá lại.

### 3. Locator — động trước, toạ độ dự phòng
| # | Android (UiAutomator2) | iOS (XCUITest) |
|---|---|---|
| 1 | accessibility id `~content_desc` | accessibility id `~name` |
| 2 | resource-id `id=<package>:id/<id>` | `-ios predicate string:name == "..."` |
| 3 | `android=new UiSelector().text("...")` | `-ios class chain:**/XCUIElementTypeButton[\`label == "..."\`]` |
| 4 | XPath ngắn theo thuộc tính (tránh index) | XPath ngắn theo thuộc tính |
| 5 | **Toạ độ % màn hình** (`fallback: { xPct, yPct }` trong `locate.ts`, 0–100) | **Toạ độ % màn hình** |

- Locator khai báo **một lần trong screen object**, mỗi nền tảng một danh sách; step và spec không chứa locator.
- App thiếu accessibility id/resource-id → vẫn chạy bằng mức thấp hơn, nợ S3 vào `docs/debt.md` ("thiếu id cho automation", đề xuất dev thêm — trong bộ agent: trả mục "Debt:", điều phối viên ghi).
- Test chạy bằng toạ độ dự phòng (log `[locate] ... dùng toạ độ dự phòng`) → không coi là ổn định lâu dài: nợ S3 kèm locator cần bổ sung (mục "Debt:" của báo cáo, điều phối viên ghi `docs/debt.md`).

### 4. Viết code
- **Screen object** (`support/mobile/screens/`): locator + thao tác nghiệp vụ của màn (`submitPhone(phone)`), doc comment tiếng Việt, không assert.
- **Step** (`tests/`): gọi screen object, assert kết quả bằng `assert` với thông điệp rõ (tên phần tử, giá trị mong đợi). Step text đã có trong spec — viết implementation cho tới khi `gauge validate` hết lỗi.
- **Chờ bằng điều kiện** (`find` của `locate.ts`, `waitUntil`) — không `pause` cố định, trừ chờ có lý do ghi trong comment.
- Mỗi scenario **bắt đầu từ app sạch** (`restartApp` trong hook `BeforeScenario` tag `mobile`) — không phụ thuộc thứ tự chạy.
- Scenario fail → hook `AfterScenario` chụp màn hình **thiết bị** (screenshot mặc định của Gauge chụp máy chạy test) và ghi đường dẫn vào báo cáo.
- Bí mật (tài khoản, token farm) qua biến môi trường CI/máy — không commit vào `env/`.
- Import, format: `pipeline-check fix`.

### 5. Chạy thật tới khi ổn định
```
npx gauge run --tags "mobile" specs/<nhóm>/<tính năng>
```
- PASS **3 lần liên tiếp** trên thiết bị đã chọn. iOS/farm: chạy khi project có cấu hình và môi trường sẵn sàng; không có → ghi rõ "chưa chạy trên iOS/farm" (không báo là đã PASS).
- FAIL → screenshot thiết bị + báo cáo Gauge, so với ghi chép khám phá; cần nhìn lại app → ARTEMIS (`mobile_get_device_state`, `mobile_inspect_trace`). Fix loop của `sj96-work-pipeline`.
- **Flaky** = **S2**: tìm gốc (thời gian chờ, dữ liệu, môi trường, locator), không retry để che.
- Windows: Gauge plugin `ts` cần launcher trung gian (skill `sj96-gauge-automation`, lesson S2).

### 6. Device farm / CI
- `env/<farm>/mobile.properties` + biến môi trường bí mật (user/key) trên CI; `session.ts` đọc `APPIUM_HOST/PORT` và capabilities — mở rộng capabilities theo tài liệu farm.
- Cách build và upload app (apk/ipa) cho farm ghi trong README của automation root.

## Không làm
- Không viết test chưa từng chạy rồi báo xong.
- Không sửa spec/step cho PASS bằng cách nới expected hoặc bỏ bước — spec là hợp đồng.
- Không đặt locator/toạ độ trong spec hay step; không toạ độ tuyệt đối (pixel) — chỉ toạ độ % màn hình (quyết định của user 2026-11-29, thay cho toạ độ tuyệt đối trong rule ARTEMIS chung).

## Mức kiểm chứng của template
2026-11-28: `session.ts`, `locate.ts`, `example_screen.ts`, `login_steps.ts` type-check sạch (TypeScript 5.9, gauge-ts 0.5.1, webdriverio 10.1); `gauge validate` không lỗi với `login.spec`; hook theo tag `mobile` không chạy khi chạy spec khác. **Chưa chạy trên thiết bị** — lần dùng đầu: chạy 1 scenario thật, sửa template nếu cần, cập nhật skill.
