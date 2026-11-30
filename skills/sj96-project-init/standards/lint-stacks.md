# Bộ lint theo stack (chuẩn mặc định)

Chỉ đọc mục của stack project đang dùng (nhận diện ở bảng dưới). Project nhiều stack (vd: app + backend) → lấy nhiều mục, đặt tên lệnh theo phần: `lint.code-app`, `lint.code-api`, `fix.format-app`...

Nguyên tắc:
- **Project đã có công cụ → giữ**, chỉ thêm nhóm còn thiếu. Bảng dưới là lựa chọn mặc định khi chưa có.
- **Ưu tiên công cụ tự sửa** (`fix.*`): format, sắp xếp import, xoá import thừa, thêm import thiếu (nếu có công cụ). Agent không sửa tay những thứ này — chạy `pipeline-check fix`.
- Lệnh `lint.*` chỉ **kiểm** (không sửa), warning = lỗi, exit ≠ 0 khi có lỗi.
- Naming bật theo Google Style (`naming-google.md`), doc comment bắt buộc cho public API (`comments-docs.md`).
- Cài dev-dependency: **hỏi user trước**. Lệnh dưới đây là mặc định — kiểm tra lại phiên bản/tên package với tài liệu chính thức khi cài lần đầu, ghi lệnh thực tế vào `pipeline.conf`.

## Nhận diện stack

| Có file | Stack | Mục |
|---|---|---|
| `package.json` + `tsconfig.json` (không có `react`) | Node.js / TypeScript | [Node/TS](#nodejs--typescript) |
| `package.json` có `react` / `next` | Web React / Next.js | [Web React](#web-react--nextjs) |
| `package.json` có `react-native` | React Native | [React Native](#react-native) |
| `pyproject.toml` / `requirements.txt` | Python | [Python](#python) |
| `pom.xml` / `build.gradle` (Java) | Java | [Java](#java) |
| `build.gradle.kts` + Android plugin / Kotlin | Kotlin / Android | [Kotlin](#kotlin--android) |
| `Package.swift` / `*.xcodeproj` | Swift / iOS | [Swift](#swift--ios) |
| `pubspec.yaml` | Flutter / Dart | [Flutter](#flutter--dart) |
| `go.mod` | Go | [Go](#go) |
| `*.csproj` / `*.sln` | C# / .NET | [.NET](#c--net) |
| `Cargo.toml` | Rust | [Rust](#rust) |
| `composer.json` | PHP | [PHP](#php) |
| `Gemfile` | Ruby | [Ruby](#ruby) |
| `*.sh` là chính | Shell | [Shell](#shell) |
| chỉ có `*.md` | Tài liệu | [Tài liệu](#tài-liệu) |

Test có 2 tầng (user): **unit test** — chạy trong `lint.tests` + `lint.coverage` mỗi lần lint, mutation qua `pipeline-check run mutation` (mục "Unit test, coverage, mutation"); **automation** — Gauge cho mọi API/web/mobile E2E (mục "Gauge"), `gauge validate` trong lint, chạy suite qua `pipeline-check run e2e`.

## Import: công cụ làm được tới đâu

| Stack | Sắp xếp + xoá import thừa | Thêm import thiếu |
|---|---|---|
| Go | `goimports` | ✅ `goimports` |
| Python | `ruff check --fix` (rule `I`, `F401`) | ⚠️ `autoimport` (package bên thứ ba — kiểm chứng trước khi dùng) |
| TS / JS | `eslint --fix` + `eslint-plugin-simple-import-sort` + `eslint-plugin-unused-imports` | ❌ không có CLI chuẩn — agent tự viết import |
| Java | Spotless (`removeUnusedImports`, `importOrder`) / `google-java-format` | ❌ |
| Kotlin | ktfmt / ktlint (qua Spotless) | ❌ |
| Dart | `dart fix --apply` (`unused_import`, `directives_ordering`) | ❌ |
| C# | `dotnet format` (IDE0005 — đặt severity warning) | ❌ |
| Swift | `swift-format` (sắp xếp) | ❌ |
| Rust | `cargo fix`, `rustfmt` | ❌ |
| PHP | `php-cs-fixer` (`ordered_imports`, `no_unused_imports`) | ❌ |

❌ → agent viết import khi viết code (rẻ); sắp xếp/dọn vẫn để công cụ.

---

## Node.js / TypeScript
```ini
fix.code = npx eslint . --fix
fix.format = npx prettier --write .
lint.format = npx prettier --check .
lint.code = npx eslint . --max-warnings 0
lint.types = npx tsc --noEmit
lint.architecture = npx depcruise src --config .dependency-cruiser.cjs
lint.unused = npx knip
lint.docs = npx markdownlint-cli2 "docs/**/*.md"
lint.tests = npm test --silent
lint.coverage = npx vitest run --coverage --coverage.thresholds.lines=80 --coverage.thresholds.branches=70
mutation.core = npx stryker run
mutation.core.pass = greater than or equal to break threshold
frozen = eslint.config.js
frozen = .prettierrc
frozen = .dependency-cruiser.cjs
frozen = knip.json
frozen = stryker.config.json
```
- Dev-dependency: `eslint typescript-eslint prettier eslint-plugin-jsdoc eslint-plugin-simple-import-sort eslint-plugin-unused-imports dependency-cruiser knip markdownlint-cli2` (hoặc `gts` — bộ eslint + prettier theo Google TS Style).
- ESLint: `@typescript-eslint/naming-convention` (naming Google), `jsdoc/require-jsdoc` với `publicOnly` (CMT-01), `simple-import-sort/imports`, `unused-imports/no-unused-imports`.
- dependency-cruiser: chặn import chéo giữa `features/*`, chặn import vòng, chặn `ui` → `data` (ARCH-*).
- knip: file, export, dependency không dùng.

## Web React / Next.js
Như Node/TS, thêm: `eslint-plugin-react`, `eslint-plugin-react-hooks` (Next.js: `eslint-config-next`). Asset trong `public/` không dùng → `knip` không bắt; để skill `sj96-housekeeping` kiểm.

## React Native
Như Node/TS, thêm `@react-native/eslint-config`. Native code: phần Android theo mục Kotlin, phần iOS theo mục Swift (chỉ khi project có sửa native).

## Python
```ini
fix.code = ruff check --fix .
fix.format = ruff format .
lint.format = ruff format --check .
lint.code = ruff check .
lint.types = mypy .
lint.architecture = lint-imports
lint.unused = vulture . --min-confidence 80
lint.docs = npx markdownlint-cli2 "docs/**/*.md"
lint.tests = pytest -q
frozen = pyproject.toml
```
- `pyproject.toml` → `[tool.ruff.lint] select = ["E", "F", "I", "N", "D", "UP", "B"]`, `[tool.ruff.lint.pydocstyle] convention = "google"`; `line-length = 80` (Google).
- `import-linter` (`lint-imports`): contract cấm import chéo giữa feature / sai tầng.
- `pyright` thay `mypy` nếu project đã dùng.

## Java
```ini
fix.format = ./gradlew spotlessApply
lint.format = ./gradlew spotlessCheck
lint.code = ./gradlew checkstyleMain checkstyleTest
lint.types = ./gradlew compileJava compileTestJava
lint.unused = ./gradlew pmdMain
lint.tests = ./gradlew test
frozen = build.gradle
frozen = config/checkstyle/google_checks.xml
frozen = config/pmd/ruleset.xml
```
- Spotless: `googleJavaFormat()`, `removeUnusedImports()`, `importOrder()`.
- Checkstyle: `google_checks.xml` (naming + Javadoc thiếu), `maxWarnings = 0`.
- PMD ruleset chỉ gồm nhóm unused (`UnusedPrivateField`, `UnusedPrivateMethod`, `UnusedLocalVariable`, `UnusedFormalParameter`).
- Kiến trúc: ArchUnit test (chạy trong `lint.tests`).
- Maven: `mvn spotless:apply`, `mvn spotless:check`, `mvn checkstyle:check`, `mvn pmd:check`, `mvn test`.

## Kotlin / Android
```ini
fix.format = ./gradlew spotlessApply
lint.format = ./gradlew spotlessCheck
lint.code = ./gradlew detekt
lint.android = ./gradlew lintDebug
lint.types = ./gradlew compileDebugKotlin
lint.unused = ./gradlew buildHealth
lint.tests = ./gradlew testDebugUnitTest
frozen = build.gradle.kts
frozen = config/detekt/detekt.yml
frozen = lint.xml
```
- Spotless + `ktfmt().googleStyle()` (format theo Google, xoá import thừa) — hoặc ktlint nếu team đang dùng.
- detekt: naming (`ClassNaming`, `FunctionNaming`...), docs (`UndocumentedPublicClass`, `UndocumentedPublicFunction`), unused (`UnusedPrivateMember`, `UnusedImports`), `maxIssues: 0`.
- Android Lint: `warningsAsErrors true`, bật `UnusedResources`, `UnusedIds`.
- `buildHealth` (plugin dependency-analysis): dependency khai báo mà không dùng.
- Kiến trúc: tách Gradle module theo feature (profile L) hoặc Konsist test (profile M).

## Swift / iOS
```ini
fix.format = swift-format format -i -r Sources Tests
fix.code = swiftlint --fix
lint.format = swift-format lint --strict -r Sources Tests
lint.code = swiftlint --strict
lint.types = xcodebuild -scheme <App> -destination "generic/platform=iOS Simulator" build -quiet
lint.unused = periphery scan --strict
lint.tests = xcodebuild -scheme <App> -destination "platform=iOS Simulator,name=<Device>" test -quiet
frozen = .swift-format
frozen = .swiftlint.yml
frozen = .periphery.yml
```
- swift-format: rule `AllPublicDeclarationsHaveDocumentation` (CMT-01); Swift Package → `swift build` / `swift test` thay `xcodebuild`.
- Điền `<App>`, `<Device>` thật khi khởi tạo (không để placeholder trong `pipeline.conf`).

## Flutter / Dart
```ini
fix.code = dart fix --apply
fix.format = dart format .
lint.format = dart format --output=none --set-exit-if-changed .
lint.code = flutter analyze --fatal-infos
lint.tests = flutter test
frozen = analysis_options.yaml
```
- `analysis_options.yaml`: include `package:flutter_lints/flutter.yaml` (Dart thuần: `package:lints/recommended.yaml`), bật `public_member_api_docs`, `directives_ordering`, `unused_import`, `unused_element`.
- File/asset không dùng: analyzer không bắt → skill `sj96-housekeeping`.

## Go
```ini
fix.imports = goimports -w .
fix.code = golangci-lint run --fix
lint.code = golangci-lint run
lint.types = go vet ./...
lint.unused = deadcode ./...
lint.tests = go test ./...
frozen = .golangci.yml
```
- golangci-lint: bật `revive` (rule `exported` — CMT-01, naming), `staticcheck`, `unused`, `depguard` (chặn import sai tầng), và formatter `gofmt` + `goimports` → file chưa format báo trong `lint.code` (không cần lệnh `lint.format` riêng, tránh cú pháp shell `$(...)` không chạy được qua `cmd /c`).

## C# / .NET
```ini
fix.format = dotnet format
lint.format = dotnet format --verify-no-changes
lint.code = dotnet build -warnaserror
lint.tests = dotnet test
frozen = .editorconfig
frozen = Directory.Build.props
```
- `.editorconfig`: naming rules (Google C#), `dotnet_diagnostic.IDE0005.severity = warning` (using thừa), IDE0051/IDE0052 (member không dùng), `GenerateDocumentationFile` + CS1591 (thiếu XML doc).
- Kiến trúc: NetArchTest / ArchUnitNET trong test.

## Rust
```ini
fix.format = cargo fmt
fix.code = cargo clippy --fix --allow-dirty --allow-staged
lint.format = cargo fmt --check
lint.code = cargo clippy --all-targets -- -D warnings -D missing_docs
lint.unused = cargo machete
lint.tests = cargo test
frozen = rustfmt.toml
frozen = clippy.toml
```

## PHP
```ini
fix.format = vendor/bin/php-cs-fixer fix
lint.format = vendor/bin/php-cs-fixer fix --dry-run --diff
lint.code = vendor/bin/phpstan analyse --error-format=raw
lint.tests = vendor/bin/phpunit
frozen = .php-cs-fixer.php
frozen = phpstan.neon
```

## Ruby
```ini
fix.code = bundle exec rubocop -A
lint.code = bundle exec rubocop
lint.tests = bundle exec rspec
frozen = .rubocop.yml
```

## Shell
```ini
fix.format = shfmt -w -i 2 -ci .
lint.format = shfmt -d -i 2 -ci .
lint.code = find . -name "*.sh" -not -path "./node_modules/*" -exec shellcheck {} +
```

## Tài liệu
```ini
fix.docs = npx markdownlint-cli2 --fix "**/*.md"
lint.docs = npx markdownlint-cli2 "**/*.md"
lint.links = lychee --offline "**/*.md"
frozen = .markdownlint.jsonc
```
- `pipeline-check lessons docs/knowledge` thêm vào `lint.docs-knowledge` để kiểm index bài học.

## Unit test, coverage, mutation
Skill `sj96-unit-testing`. Ngưỡng mặc định: code chung line ≥ 80% / branch ≥ 70%; module lõi branch ≥ 90% và mutation score ≥ 70% (`break`). Ngưỡng thực tế ghi trong `conventions.md` (rule `TEST-*`).

| Stack | Unit test | Coverage + ngưỡng (`lint.coverage`) | Mutation (`mutation.*`, chạy bằng `pipeline-check run mutation`) |
|---|---|---|---|
| TS/JS (Vitest) | `npx vitest run` | `npx vitest run --coverage --coverage.thresholds.lines=80 --coverage.thresholds.branches=70` (cần `@vitest/coverage-v8`) ✅ đã kiểm | Stryker: `npx stryker run` (`@stryker-mutator/vitest-runner`, `thresholds.break` trong `stryker.config.json`) ✅ đã kiểm — Windows thêm `.pass` (lesson S3) |
| TS/JS (Jest) | `npx jest` | `npx jest --coverage` + `coverageThreshold` trong config Jest | Stryker + `@stryker-mutator/jest-runner` |
| Python | `pytest -q` | `pytest --cov=src --cov-branch --cov-fail-under=80` (pytest-cov) | `mutmut run` (không có ngưỡng sẵn → đọc `mutmut results`, ghi bằng chứng) |
| Java (Gradle) | `./gradlew test` | `./gradlew jacocoTestCoverageVerification` (rule trong build file) | PIT: `./gradlew pitest` (gradle-pitest-plugin, `mutationThreshold`) |
| Kotlin / Android | `./gradlew testDebugUnitTest` | Kover: `./gradlew koverVerify` (rule trong build file) | PIT (JVM module) |
| Go | `go test ./...` | `go-test-coverage --config .testcoverage.yml` (go test không có ngưỡng sẵn) | chưa có công cụ ổn định — bỏ qua, ghi rõ |
| C# / .NET | `dotnet test` | `dotnet test /p:CollectCoverage=true /p:Threshold=80` (coverlet.msbuild) | Stryker.NET: `dotnet stryker --break-at 70` |
| Flutter / Dart | `flutter test` | `flutter test --coverage` + công cụ kiểm ngưỡng lcov (chưa chuẩn hoá — chọn khi init, ghi vào conventions) | chưa có công cụ ổn định |
| Swift | `swift test` / `xcodebuild test` | `--enable-code-coverage` / xccov — không có ngưỡng sẵn, kiểm bằng script khi init | chưa có công cụ ổn định |

Dòng không có ✅: lệnh/công cụ mặc định, **kiểm lại khi init** project thật rồi cập nhật bảng.

## Gauge (automation API / web / mobile)
Skill `sj96-gauge-automation` (+ `sj96-api-testing`, `sj96-web-automation`, `sj96-mobile-automation`). Spec Markdown là nguồn duy nhất của test scenario tự động hoá.
```ini
specs.dir = specs
specs.impl = tests
specs.depth = 3
lint.specs = npx gauge validate specs
e2e.api = npx gauge run --tags "api" specs
e2e.web = npx gauge run --tags "web" specs
e2e.mobile = npx gauge run --tags "mobile" specs
e2e.report = reports/json-report/result.json
frozen = manifest.json
```
- `specs.dir` → `pipeline-check lint` kiểm quy tắc spec (skill `sj96-gauge-automation`): đúng 1 tag `ts-<n>`/scenario, tên không chứa ID, tag `[a-z0-9-]`, step + concept + step implementation (`specs.impl`) mở đầu bằng động từ viết thường (`specs.verb` thêm động từ; `gửi` chỉ đi với điểm đến: `gửi request` / `gửi yêu cầu`), concept không trùng, chuỗi ≥ 3 step lặp (`specs.chain`) → concept; thư mục spec tối đa `specs.depth` cấp (mặc định 3: `<nhóm>/<tính năng>/<nội dung>.spec`), tên `[a-z0-9-]` và không chung chung (`test`, `misc`, `temp`...).
- `pipeline-check steps --grep <từ>` — danh mục step + concept để dùng lại trước khi viết mới; `--unused` — step/concept không ai dùng (bằng chứng khi xoá).
- `e2e.report` + plugin `json-report` trong `manifest.json`: `verify --stage done` đối chiếu trạng thái từng scenario `gauge` của acceptance và kiểm báo cáo mới hơn mọi file đã đổi.
- Thư viện core (`sj96-gauge-automation/templates/core`): file `tests/core_*`, `support/core/` — chép nguyên, không sửa tại project.
- `lint.specs` nhanh (không cần thiết bị/API) — bắt step chưa có implementation, step trùng.
- Thư viện step dùng chung (`sj96-gauge-automation/templates/core`): dependency `jsonpath-plus`; `support/core/core.test.ts` chạy trong `lint.tests` (Vitest).
- `e2e.*` chạy bằng `pipeline-check run e2e` khi môi trường/thiết bị sẵn sàng, không nằm trong lint.
- Windows + plugin `ts`: launcher trung gian (lesson S2) — thêm thư mục launcher vào PATH trước khi chạy.
- Đã kiểm (2026-11-28): Gauge 1.6.44, gauge-ts 0.5.1, TypeScript 5.9 — `gauge validate` + `gauge run` spec API PASS với mock; scenario sai FAIL đúng.

## Thêm cho mọi stack (script tự kiểm, không cần công cụ)
```ini
structure.required = src
structure.forbidden = src/**/utils
structure.forbidden = **/*.bak
structure.forbidden = **/*.orig
structure.naming = src/**/*.ts => ^[a-z0-9]+(_[a-z0-9]+)*(\.test)?\.ts$
structure.each_dir_has = src/features/* => README.md
comments.include = src/**/*.ts
```
Regex dùng ERE (không `\d`, không lookahead) để cả bản PowerShell lẫn sh hiểu giống nhau.
