# Naming — Google Style Guides (chuẩn mặc định)

Nguồn: https://google.github.io/styleguide/ (Android Kotlin: https://developer.android.com/kotlin/style-guide).
Chỉ đọc mục ngôn ngữ của project. Chép bảng của ngôn ngữ đó vào `docs/conventions.md` mục Naming (kèm luật lint cụ thể) — không ghi "theo Google" chung chung.

Quy tắc chung cho mọi ngôn ngữ (Google):
- Tên mô tả, không viết tắt mơ hồ, không bỏ chữ giữa từ (`customerId`, không `custId`/`cstmrId`). Viết tắt phổ biến coi như một từ: `loadHttpUrl`, `XmlParser` (không `XMLParser`) — trừ C#/Go theo guide riêng.
- Không mã hoá kiểu vào tên (không `strName`, `iCount`, `mField` — trừ ngôn ngữ có quy ước riêng ghi dưới).
- Tên test mô tả hành vi; trong project này tên test chứa scenario ID: `TS-01 ...` hoặc `ts01_...`.
- **Thuật ngữ nghiệp vụ dùng thống nhất** giữa Jira, `analysis.md`, tên thư mục, tên class: một khái niệm = một từ (ghi bảng thuật ngữ trong `conventions.md` nếu cần).

## TypeScript — [Google TS Style](https://google.github.io/styleguide/tsguide.html)
| Đối tượng | Quy ước | Ví dụ |
|---|---|---|
| Class, interface, type, enum, decorator, type parameter, component | UpperCamelCase | `UserProfile`, `TItem` |
| Biến, tham số, hàm, method, property, module alias | lowerCamelCase | `fetchUser`, `isLoading` |
| Hằng module-level, giá trị enum | CONSTANT_CASE | `MAX_RETRY`, `Color.DARK_RED` |
| File | lowercase, nối bằng `_` hoặc `-` (chọn 1 cho cả project) | `user_profile.ts` |
| Private | không dùng `_` prefix/suffix | |
Lint: `gts` (eslint + prettier của Google), `@typescript-eslint/naming-convention`.

## JavaScript — [Google JS Style](https://google.github.io/styleguide/jsguide.html)
Như TypeScript. File: lowercase, `_` hoặc `-`. Lint: eslint + `eslint-config-google`, luật `camelcase`/naming.

## Java — [Google Java Style](https://google.github.io/styleguide/javaguide.html)
| Đối tượng | Quy ước | Ví dụ |
|---|---|---|
| Package | lowercase, không `_` | `com.example.deepspace` |
| Class, interface, enum, record | UpperCamelCase, class là danh từ | `ImmutableList` |
| Method | lowerCamelCase, động từ | `sendMessage` |
| Hằng (`static final` bất biến) | CONSTANT_CASE | `MAX_SIZE` |
| Field, tham số, biến local | lowerCamelCase | `computedValues` |
| Type variable | 1 chữ hoa (+ số) hoặc `NameT` | `T`, `RequestT` |
| File | trùng tên class top-level | `ImmutableList.java` |
| Test method | lowerCamelCase, được dùng `_` tách thành phần | `pop_emptyStack` |
Lint: `google-java-format` (format), Checkstyle `google_checks.xml` (naming + Javadoc).

## Kotlin / Android — [Android Kotlin Style](https://developer.android.com/kotlin/style-guide)
| Đối tượng | Quy ước | Ví dụ |
|---|---|---|
| Package | lowercase, không `_` | `com.example.payment` |
| Class, object, interface, typealias | UpperCamelCase | `PaymentRepository` |
| Hàm, property, biến local, tham số | lowerCamelCase | `loadBalance` |
| Hằng (`const val`, top-level/object `val` bất biến) | CONSTANT_CASE | `MAX_RETRY` |
| Backing property | `_` prefix | `_uiState` |
| File | 1 class → tên class; nhiều khai báo → UpperCamelCase mô tả nội dung | `PaymentRepository.kt` |
| Composable trả Unit | UpperCamelCase | `PaymentScreen()` |
| Android resource | snake_case, prefix theo loại | `activity_main.xml`, `ic_close.xml`, `payment_title` |
| Test method | backtick câu mô tả được phép | `` `TS-01 login with valid otp`() `` |
Lint: `ktfmt --google-style` hoặc ktlint (format), detekt (naming: `ClassNaming`, `FunctionNaming`...; docs: `UndocumentedPublicClass`, `UndocumentedPublicFunction`), Android Lint.

## Python — [Google Python Style](https://google.github.io/styleguide/pyguide.html#316-naming)
| Đối tượng | Quy ước | Ví dụ |
|---|---|---|
| Module, package, file | lower_with_under | `payment_client.py` |
| Class, exception | CapWords; exception kết thúc `Error` | `PaymentClient`, `TimeoutError` |
| Hàm, method, biến, tham số | lower_with_under | `load_balance` |
| Hằng module-level | CAPS_WITH_UNDER | `MAX_RETRY` |
| Internal | `_` prefix | `_parse_row` |
| Test | `test_` + mô tả | `test_ts01_login_with_valid_otp` |
Lint: `ruff` (`N` pep8-naming, `D` + `pydocstyle.convention = "google"`), hoặc pylint với `pylintrc` của Google. Format: `ruff format`/pyink, dòng 80.

## Go — [Google Go Style](https://google.github.io/styleguide/go/)
| Đối tượng | Quy ước | Ví dụ |
|---|---|---|
| Package | lowercase 1 từ, không `_`, không `util/common` | `payment` |
| Exported | MixedCaps | `NewClient` |
| Unexported | mixedCaps | `parseRow` |
| Initialism | giữ nguyên hoa/thường cả cụm | `userID`, `HTTPClient` |
| File | lowercase, `_` | `payment_client.go`, `_test.go` |
| Getter | không `Get` prefix | `Owner()` |
Lint: `gofmt`, golangci-lint (`revive`: exported, var-naming).

## Swift — [Google Swift Style](https://google.github.io/styleguide/swift)
UpperCamelCase cho type/protocol; lowerCamelCase cho mọi thứ khác, **kể cả hằng** (không `k` prefix, không CONSTANT_CASE). File: tên type chính, extension `Type+Protocol.swift`. Lint: `swift-format lint --strict`.

## C++ — [Google C++ Style](https://google.github.io/styleguide/cppguide.html#Naming)
| Đối tượng | Quy ước | Ví dụ |
|---|---|---|
| File | lowercase, `_` hoặc `-` | `payment_client.cc` |
| Type | UpperCamelCase | `PaymentClient` |
| Biến, tham số | snake_case; data member của class thêm `_` cuối | `table_name`, `table_name_` |
| Hằng, enumerator | `k` + UpperCamelCase | `kMaxRetry` |
| Hàm | UpperCamelCase (accessor được snake_case) | `AddTableEntry()` |
| Namespace | snake_case | `payment_api` |
| Macro | CAPS_WITH_UNDER (hạn chế dùng) | |
Lint: `clang-format` (`BasedOnStyle: Google`), cpplint, clang-tidy `readability-identifier-naming`.

## C# — [Google C# Style](https://google.github.io/styleguide/csharp-style.html)
PascalCase: class, method, enum, property, public field, namespace, hằng. camelCase: biến local, tham số. `_camelCase`: field private/protected/internal. Interface prefix `I`. File và thư mục: PascalCase. Lint: `dotnet format` + analyzer naming rules trong `.editorconfig`.

## Shell — [Google Shell Style](https://google.github.io/styleguide/shellguide.html)
Hàm, biến: lowercase_with_under. Hằng, biến env export: CAPS_WITH_UNDER (`readonly`). File: lowercase_with_under, executable không đuôi hoặc `.sh`, library `.sh`. Lint: `shellcheck`, `shfmt -i 2 -ci`.

## Dart / Flutter
Google không có style guide Dart riêng; dùng [Effective Dart](https://dart.dev/effective-dart/style) (do team Dart của Google viết): UpperCamelCase type/extension; lowerCamelCase member, biến, **hằng**; lowercase_with_underscores file, thư mục, package, import prefix. Lint: `dart format`, `flutter_lints`/`lints` + `analysis_options.yaml`.

## Objective-C — [Google Objective-C Style](https://google.github.io/styleguide/objcguide.html)
Class/protocol có prefix 3 chữ; method lowerCamelCase đọc như câu; hằng `k` + UpperCamelCase (hoặc prefix class). Lint: `clang-format` Google.

## HTML/CSS — [Google HTML/CSS Style](https://google.github.io/styleguide/htmlcssguide.html)
ID và class: lowercase, nối `-`, mô tả chức năng không mô tả hình thức (`.video-player`, không `.red-box`). File lowercase.

## JSON / REST API — [Google JSON Style](https://google.github.io/styleguide/jsoncstyleguide.xml), [Google AIP](https://google.aip.dev/)
Property JSON: lowerCamelCase. Collection trong URL: danh từ số nhiều lowerCamelCase (`/v1/userProfiles/{id}`). Enum value: CONSTANT_CASE.
