---
name: sj96-project-init
description: Khởi tạo một project trước khi làm việc theo sj96-work-pipeline — thiết lập bộ quy ước (kiến trúc, cấu trúc thư mục, naming convention, coding/testing rule), bộ lint thực thi các quy ước đó bằng một lệnh, AGENTS.md của project, khung docs và knowledge. Dùng khi project chưa có docs/pipeline.conf hoặc docs/conventions.md, khi user bảo khởi tạo/setup project mới hoặc có sẵn, hoặc khi cần cập nhật quy ước/lint.
license: MIT
---

# Project Init

Mục tiêu:
1. Mọi quyết định về **kiến trúc, thư mục, naming, coding rule** được chốt một lần, ghi thành rule có ID — agent không phải khám phá codebase hay đoán mỗi lần làm task.
2. Rule nào máy kiểm được thì **lint kiểm** — agent không tốn token tự soát. Agent chỉ review rule `review` và những gì lint không bắt được (logic, nghiệp vụ, phù hợp người dùng).

Làm **một lần** cho mỗi project. Mọi feature sau dùng lại.

**Ai làm:** điều phối viên (session chính) chạy skill này từ đầu tới checkpoint — `docs/conventions.md`, `docs/pipeline.conf`, `AGENTS.md` là vùng khoá, agent không ghi được. Chỉ khi cần quét code base của project có sẵn mới giao agent `analyst` viết `docs/init-gap-report.md` (mục "Báo cáo thiếu sót" bên dưới); không giao việc khởi tạo cho agent nào khác.

## Kết quả

```
<project>/
├── AGENTS.md                  ← rule ngắn cho mọi agent, trỏ tới conventions (templates/AGENTS.md)
├── CLAUDE.md                  ← 1 dòng: @AGENTS.md
├── docs/
│   ├── conventions.md         ← kiến trúc, thư mục, naming, coding/testing rule (templates/conventions.md)
│   ├── pipeline.conf          ← lệnh lint + luật cấu trúc + file đóng băng (templates/pipeline.conf)
│   ├── debt.md                ← sổ nợ kỹ thuật: vi phạm S1–S3 chưa sửa, có xử lý + hạn (templates/debt.md)
│   ├── features/              ← tài liệu từng feature (sj96-work-pipeline)
│   └── knowledge/
│       ├── index.md           ← lesson theo project (../sj96-shared-knowledge/templates/index.md)
│       └── lessons/
└── <cấu hình linter: eslint.config.js, ruff.toml, detekt.yml, .dependency-cruiser.cjs, .markdownlint.jsonc...>
```

Project đã có `AGENTS.md`/`CLAUDE.md` → bổ sung mục, không ghi đè nội dung cũ.

**Bản tối thiểu** (không có code — chỉ tài liệu, test scenario, test plan cho một epic/hệ thống bên ngoài): `docs/pipeline.conf` chỉ có `lint.docs` + `lint.links` (+ `specs.*` nếu có spec Gauge), `docs/conventions.md` chỉ mục 7 (tài liệu) + naming tài liệu/slug, khung `docs/features/`, `docs/knowledge/`. Bỏ qua kiến trúc, cấu trúc code, coverage.

Tự sửa rồi kiểm cả bộ bằng hai lệnh, chỉ in lỗi (gồm cả kiểm `conventions.md` hợp lệ). Cách gọi `pipeline-check` trên từng shell: skill `sj96-work-pipeline`, mục "Kiểm tra bằng script".
```
pipeline-check fix --project <project>
pipeline-check lint --project <project>
```

## Các bước

### 1. Khảo sát (đọc ít, đọc đúng chỗ)
Chỉ đọc: file manifest/build (`package.json`, `pyproject.toml`, `build.gradle*`, `pom.xml`, `go.mod`, `pubspec.yaml`...), cấu hình lint/format/CI hiện có, tài liệu convention có sẵn (README, CONTRIBUTING, wiki user đưa), cây thư mục 2–3 cấp, và **mẫu 3–5 file** đại diện cho mỗi tầng. Không đọc source hàng loạt.

Xác định **stack** theo bảng "Nhận diện stack" trong `standards/lint-stacks.md` (không giả định trước loại dự án — user làm đủ loại: web, server, mobile, automation, tooling).

Xác định loại project:
- **Project mới** (chưa có code đáng kể): quy ước lấy từ `standards/` của skill; hỏi user nếu có chuẩn team/công ty — chuẩn của user luôn ưu tiên.
- **Project có sẵn** (đã phát triển, không init từ đầu): làm theo mục **"Project có sẵn — bù đắp dựa trên knowledge của dự án"** bên dưới. `standards/` chỉ là gợi ý cho chỗ dự án **chưa có** thực hành nào.

Tra `sj96-shared-knowledge` theo tag stack (1 lần) — áp dụng lesson về cấu trúc/kiến trúc đã học.

### 2. Thiết lập quy ước → `docs/conventions.md`
Theo `templates/conventions.md`, đủ 8 mục: stack, kiến trúc, cấu trúc thư mục, naming, coding rules (gồm comment & docs), testing rules, tài liệu, git.

**Mỗi rule ghi nguồn** ở cuối cột Rule, để biết rule đến từ đâu và ai có quyền đổi: `(nguồn: codebase 18/20 file)`, `(nguồn: README#Style)`, `(nguồn: ADR-004)`, `(nguồn: .eslintrc)`, `(nguồn: user 2026-11-28)`, `(nguồn: chuẩn mặc định — user duyệt)`.

**Chuẩn mặc định của user** (trong `standards/`) — project mới dùng làm quy ước; project có sẵn chỉ dùng để lấp chỗ trống. Chỉ đọc phần liên quan:

| File | Nội dung | Đọc phần |
|---|---|---|
| `standards/naming-google.md` | Naming theo Google Style Guide từng ngôn ngữ + luật lint | quy tắc chung + mục ngôn ngữ của project |
| `standards/folder-structure.md` | Profile cấu trúc theo quy mô (S/M/L) + khung theo loại dự án + ngưỡng và quy trình nâng cấp (DIR-01..08) | mục 1–2, khung của loại dự án ở mục 3, mục 4 |
| `standards/comments-docs.md` | Doc comment bắt buộc cho public API, inline comment chỉ giải thích "tại sao", cấm comment nhắc lại code (CMT-01..10) | toàn bộ + dòng ngôn ngữ trong bảng lint |
| `standards/severity.md` | Thang mức độ vi phạm S1–S4 và cách xử lý theo mức (chỉ S4 được bỏ qua), sổ nợ `docs/debt.md` | toàn bộ (ngắn) |
| `standards/lint-stacks.md` | Bộ lint dựng sẵn theo stack: lệnh `fix.*` (format, import), `lint.*` (format, code, types, architecture, unused, docs, tests), file cấu hình đóng băng | bảng nhận diện + bảng import + mục của stack project |

**Cấu trúc thiết kế riêng cho từng dự án:** xác định loại dự án và quy mô (số feature hiện có + dự kiến từ user/roadmap) → chọn profile S/M/L và khung theo loại → đặt ngưỡng nâng cấp vào `pipeline.conf` mục `scale`. Không chọn profile lớn hơn nhu cầu hiện tại "cho tương lai" — nâng cấp khi chạm ngưỡng rẻ hơn gánh cấu trúc thừa ngay từ đầu.

**Chép rule cụ thể vào `conventions.md`**, không ghi "theo Google"/"theo chuẩn" chung chung — mục tiêu là về sau người và AI chỉ tra rule, không phải suy nghĩ lại nguyên tắc.

- Mỗi rule có **ID** (`ARCH-`, `DIR-`, `NAME-`, `CODE-`, `TEST-`, `DOC-`, `GIT-`), cột **Mức độ** (S1–S4, theo `standards/severity.md`; khác nhau theo vị trí thì ghi cả hai) và cột **Kiểm bằng**. Script kiểm đủ cả hai cột.
- Rule cụ thể, kiểm chứng được. Sai: "code sạch". Đúng: "hàm không quá 50 dòng", "`ui` không import `data`".
- Bảng **"Đặt code mới ở đâu"** phủ mọi loại thành phần thường thêm (màn hình, API, model, util, test, fixture...) — đây là thứ giúp agent không phải tự khám phá.
- Naming phủ mọi đối tượng có tên trong project: file, thư mục, class, hàm, biến, hằng, test, và loại riêng (endpoint, bảng DB, i18n key, resource id, test scenario ID...).
- Kiến trúc: sơ đồ tầng/module + **chiều phụ thuộc được phép**.

### 3. Map rule → lint (tối đa hoá phần máy kiểm)
Với từng rule, tìm cách kiểm tự động trước khi chấp nhận `review`. Lệnh cụ thể theo stack lấy từ `standards/lint-stacks.md`:

| Nhóm | Thực thi rule | Ví dụ công cụ |
|---|---|---|
| `fix.*` (tự sửa) | format, sắp xếp/xoá import thừa, thêm import thiếu — agent không làm tay | prettier --write, eslint --fix, ruff --fix, goimports, spotlessApply, dart fix |
| `format` | định dạng | prettier, black/ruff format, ktlint, gofmt, dart format |
| `code` | NAME (class/hàm/biến), CODE | eslint (naming-convention, no-console...), ruff (N, T20...), detekt, golangci-lint |
| `types` | lỗi kiểu | tsc --noEmit, mypy/pyright, compiler |
| `docs` | DOC, cấu trúc tài liệu | markdownlint-cli2, `pipeline-check lessons docs/knowledge` |
| `architecture` | ARCH (chiều phụ thuộc, import vòng) | dependency-cruiser, import-linter, ArchUnit/Konsist |
| `unused` | code, export, file, dependency, resource không còn dùng | knip, vulture, detekt + Android Lint, periphery, deadcode, PMD |
| `tests` | test hiện có vẫn pass | npm test, pytest, gradle test |
| `structure.*` (script tự kiểm) | DIR, NAME (file/thư mục) | `structure.required`, `structure.forbidden`, `structure.naming = <glob> => <ERE>`, `structure.each_dir_has = <glob> => <tên file>` |
| `comments.include` (script tự kiểm) | CMT-05 comment nhắc lại code | glob file source |

Nguyên tắc:
- **Ưu tiên công cụ project đã có**; chỉ thêm cái còn thiếu. Không thay công cụ team đang dùng.
- Mỗi lệnh `lint.*`: không tương tác, exit ≠ 0 khi có lỗi, **warning = lỗi**, không tự sửa file (`--check`). Mỗi thứ tự sửa được thì có lệnh `fix.*` tương ứng.
- Lệnh trong `pipeline.conf` chạy qua `sh -c` (macOS/Linux/Git Bash) hoặc `cmd /c` (Windows PowerShell) — viết lệnh chạy được ở cả hai (gọi CLI trực tiếp, tránh cú pháp riêng của shell như `$(...)`).
- Code cũ vi phạm hàng loạt → **phân mức trước** (mục "Project có sẵn", `standards/severity.md`): S1 sửa ngay; S2/S3 vào `docs/debt.md` có hạn (baseline công cụ chỉ kèm dòng debt); chỉ S4 được bỏ qua bằng baseline/giới hạn phạm vi kèm lý do.
- Output dạng tài liệu/test scenario/collection: thêm validator riêng (JSON schema, script kiểm cột bắt buộc...) vào nhóm `docs`.
- Mọi file cấu hình linter liệt kê trong `frozen` của `pipeline.conf`.
- Cột "Kiểm bằng" ghi đúng tên: `<nhóm lint>: <luật>`, `structure.required|forbidden|naming|each_dir_has`, `comments`, `review`, hoặc `hook`. Script kiểm tên nhóm có thật.

### 4. Viết cấu hình và scaffold
- `docs/pipeline.conf` theo `templates/pipeline.conf` (thay lệnh bằng mục stack trong `standards/lint-stacks.md`), cấu hình linter; cài dev-dependency còn thiếu (**hỏi user trước khi cài**).
- **Vùng của agent:** so cây thư mục thật với `zone.*` mặc định trong `sj96-work-pipeline/scope.conf`; chỗ khác → ghi `zone.<tên> = glob, ...` vào `docs/pipeline.conf` (vd unit test nằm trong `tests/unit/` thì `zone.automation = tests/e2e/**, support/**, env/**, manifest.json` để `tests/unit/` rơi về vùng `code`). Kiểm bằng `sh <sj96-work-pipeline>/scripts/guard-scope.sh --agent implementer --explain <file>...`.
- `CHANGELOG.md` ở gốc project (định dạng Keep a Changelog) nếu chưa có — mỗi feature release thêm một mục (skill `sj96-work-pipeline`, bước Release).
- Project mới: tạo cây thư mục theo `conventions.md` mục 3.
- `AGENTS.md` theo `templates/AGENTS.md` (mục "Điểm đặc thù" 3–7 dòng), `CLAUDE.md` = `@AGENTS.md`.
- `docs/features/`, `docs/knowledge/index.md`, `docs/knowledge/lessons/`.

### 5. Chạy thử và hiệu chỉnh
Chạy `pipeline-check fix` rồi `pipeline-check lint` đến khi PASS trên trạng thái hiện tại (nếu `fix` sửa code có sẵn hàng loạt → hỏi user trước khi giữ thay đổi, ghi vào changelog như một commit riêng) — để mọi lỗi về sau đều do thay đổi mới. Lỗi trên code có sẵn → phân mức và xử lý theo mức (bước 3), không sửa code hàng loạt khi chưa có task; S1 thì báo user ngay.

### 6. Checkpoint với user
Trình bày ngắn:
- Kiến trúc + sơ đồ phụ thuộc; cây thư mục; bảng naming
- Tỉ lệ rule `lint` / `review` — rule `review` nào có thể tự động hoá thêm nếu user muốn
- Chỗ codebase không nhất quán và lựa chọn đề xuất; rule cố ý không bật và lý do

User xác nhận → ghi "User xác nhận" + ngày vào `conventions.md` → xong.

## Project có sẵn — bù đắp dựa trên knowledge của dự án

Project đã phát triển mà không init từ đầu thì **luật của dự án là cái dự án đang thực sự làm và những gì team đã ghi lại** — không áp bộ rule cứng trong `standards/`. Mục tiêu: bù đúng chỗ thiếu, có bằng chứng, không làm vỡ cái đang chạy.

### Nguồn knowledge (theo thứ tự ưu tiên)
1. **Quyết định của user / team:** README, CONTRIBUTING, `docs/`, ADR, wiki/Confluence user đưa, PR template, CODEOWNERS.
2. **Cấu hình đang chạy:** lint/format/editorconfig, CI pipeline, ranh giới module trong build file, path alias.
3. **Thực hành trong code:** lấy mẫu theo từng tầng, ghi theo **đa số có đếm** (vd: "kebab-case 18/20 file"). Chỗ không nhất quán (vd: 11 vs 9) → không tự chọn, đưa vào câu hỏi cho user.
4. **Lịch sử:** git log — quy ước commit/branch đang dùng; vùng code hay sửa lỗi (commit `fix`/`revert`/`hotfix` lặp lại), file thay đổi nhiều nhất → ứng viên lesson và vùng ưu tiên có test.
5. **Test có sẵn:** đang phủ gì, chạy bằng gì → `lint.tests` dùng đúng lệnh đó.
6. **`standards/` của skill:** chỉ cho chỗ cả 5 nguồn trên đều trống, đánh dấu `(nguồn: chuẩn mặc định — user duyệt)`, áp cho **code mới**.

Chỉ đọc đủ để kết luận (manifest, cấu hình, tài liệu, mẫu file, `git log --oneline` có lọc) — không đọc source hàng loạt.

### Báo cáo thiếu sót → `docs/init-gap-report.md`
Agent `analyst` viết `docs/init-gap-report.md` (vùng `initgap`) theo `templates/gap-report.md`; điều phối viên dùng báo cáo để viết quy ước, lint, `AGENTS.md`. Mỗi hạng mục sj96-project-init cần (conventions, lint, test, cấu trúc, tài liệu feature, README feature, knowledge, changelog, AGENTS.md): **hiện có gì** (kèm nguồn) → **thiếu gì** → **bù bằng gì** (knowledge nào của dự án) → **khi nào**:
- **Ngay:** thứ mọi task sau đều cần — `conventions.md` (rút từ knowledge), `pipeline.conf` với lint đang chạy được, `AGENTS.md`, khung `docs/`.
- **Khi chạm tới (lazy):** thứ đắt nếu làm toàn bộ — tài liệu feature cũ, README feature, test cho vùng chưa có test. Feature nào đụng vùng cũ thì task đó bổ sung cho **đúng vùng đó** (skill `sj96-work-pipeline` bước 1: ghi "Hiện trạng" trước khi đổi).
- **Không làm / để user quyết:** đổi cấu trúc thư mục, đổi naming hàng loạt, thay công cụ team đang dùng.

### Nguyên tắc bù đắp
- **Vi phạm có sẵn: xác định mức trước, rồi mới xử lý** (`standards/severity.md`). Chạy lint lên toàn project, gom vi phạm theo rule, gán mức S1–S4 theo cột Mức độ của rule (xem xét vị trí: public/cục bộ, luồng tiền/dữ liệu hay không):
  - **S1** → dừng, báo user ngay trong checkpoint (không chờ hết init); task sửa riêng ưu tiên trước mọi việc; ghi `docs/debt.md` tới khi `done`.
  - **S2 / S3** → ghi `docs/debt.md` từng vi phạm (hoặc từng nhóm cùng rule + cùng vùng): xử lý (task/ticket), hạn. Baseline công cụ chỉ được dùng **kèm** dòng debt để lint không chặn việc khác — không phải bỏ qua.
  - **S4** (không rủi ro) → mới được bỏ qua: baseline/ignore kèm lý do; có `fix` an toàn thì chạy (hỏi user nếu sửa hàng loạt, commit riêng).
  - Không chắc mức → chọn mức cao hơn. Không cho rule nào lọt khỏi việc phân mức.
- **Knowledge dự án trước, chuẩn skill sau:** rule mâu thuẫn giữa dự án và `standards/` → giữ của dự án; đề xuất đổi (nếu đáng) thành câu hỏi ở checkpoint, không tự áp.
- **Lesson theo project:** chỉ tạo `L<n>` khi có bằng chứng (sự cố đã ghi, chuỗi commit sửa lỗi cùng chỗ, điều user kể); phần còn lại để "ứng viên" trong gap report.
- **CHANGELOG.md:** chưa có → tạo, mục đầu ghi "Trước khi áp dụng sj96-work-pipeline: xem git log / release notes hiện có" (không bịa lịch sử).
- Checkpoint (bước 6) trình bày thêm: gap report, các rule mâu thuẫn/không nhất quán cần user quyết.

## Nâng cấp cấu trúc khi dự án mở rộng
Theo `standards/folder-structure.md` mục 5. Tín hiệu chính: `WARN scale:` trong output của `lint`. Không nâng cấp giữa chừng một feature; đề xuất ở Release, user đồng ý thì làm như một feature riêng theo `sj96-work-pipeline` (acceptance: không đổi hành vi, build/test/lint PASS).

## Cập nhật về sau
Chỉ khi user yêu cầu hoặc đồng ý. Siết rule thì được đề xuất; **không bao giờ nới rule/lint để code đang làm qua được**. Sau khi sửa: tăng `Version` trong `conventions.md`, chạy lint toàn project; feature đang dở chạy `pipeline-check freeze <feature> --lint-only --reason "<user đồng ý gì>"`.

Phát hiện quy ước mới trong lúc làm feature (vd: loại thành phần chưa có trong "Đặt code mới ở đâu") → ghi vào `tasks.md` mục "Phát sinh", đề xuất user bổ sung vào `conventions.md`; không tự thêm.
