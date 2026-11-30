# Cấu trúc thư mục — theo quy mô và loại dự án, nâng cấp khi lớn lên (chuẩn mặc định)

Mục tiêu: từ một từ khoá nghiệp vụ tìm ra **mọi** file liên quan bằng 1 lệnh tìm theo đường dẫn; nhìn đường dẫn là biết file làm gì. Người và AI không phải đọc code để biết đặt file mới ở đâu.

Không có một cấu trúc cho mọi dự án: chọn **profile theo quy mô** + **khung theo loại dự án**, ghi vào `conventions.md` cùng **ngưỡng nâng cấp**. `pipeline-check lint` đo quy mô mỗi lần chạy và cảnh báo khi chạm ngưỡng.

Project có sẵn: chọn profile gần nhất với hiện trạng; không di chuyển code hàng loạt khi chưa có user đồng ý (dùng quy trình nâng cấp ở cuối file).

## 1. Chọn profile theo quy mô

| Profile | Dùng khi | Cấu trúc | Lên profile kế tiếp khi |
|---|---|---|---|
| **S — Phẳng** | script, tool, CLI, POC, thư viện nhỏ; ≤ 2 feature nghiệp vụ, ≤ ~30 file source | `src/<module>` phẳng theo trách nhiệm, `tests/` mirror | > 30 file source, hoặc ≥ 3 feature nghiệp vụ, hoặc 1 thư mục > 15 file |
| **M — Feature-first** | app/service vừa, 1 build module | `src/features/<slug>/{ui,domain,data}` + `core/` + `shared/` | > 15 feature, 1 feature > 40 file, `shared/` > 30 file, thư mục > 20 file, xuất hiện import chéo giữa feature, nhiều team cùng sửa |
| **L — Multi-module** | app/service lớn, nhiều team | mỗi feature là 1 build module/package có public API; `core/*`, `shared/*` cũng là module; build system cưỡng chế phụ thuộc | > 40 feature hoặc nhóm feature theo domain rõ rệt → nhóm `domains/<domain>/features/<slug>`, hoặc tách service/repo (quyết định kiến trúc, cần user) |

Ngưỡng là mặc định — điều chỉnh theo dự án ở checkpoint, ghi vào `pipeline.conf` mục `scale`.

## 2. Nguyên tắc chung (mọi profile)

| ID | Nguyên tắc | Kiểm bằng |
|---|---|---|
| DIR-01 | **M/L: feature-first** — cấp trên cùng chia theo feature nghiệp vụ, không theo loại kỹ thuật. **S:** chia theo trách nhiệm module | structure / review |
| DIR-02 | **Tên feature = slug tài liệu** — `features/<slug>/` trùng `docs/features/<slug>/` và thuật ngữ Jira | review |
| DIR-03 | **Mọi feature cùng bố cục bên trong**; thiếu tầng thì bỏ thư mục, không tự đặt tên khác | architecture / structure |
| DIR-04 | **M/L: mỗi feature có `README.md`** ≤ 30 dòng: mục đích, entry point, luồng chính, link `docs/features/<slug>/` | structure.each_dir_has |
| DIR-05 | **Code dùng chung:** `core/` = hạ tầng không biết feature; `shared/` = dùng bởi ≥ 2 feature, chỉ chuyển vào khi feature thứ 2 cần | review |
| DIR-06 | **Cấm tên vô nghĩa:** `utils`, `helpers`, `common`, `misc`, `stuff`, `temp`, `new`, `old`, `v2` → đặt theo mục đích (`date_format`, `currency`) | structure.forbidden |
| DIR-07 | **Độ sâu giới hạn** theo `scale.max_depth` (mặc định 4 cấp từ gốc source) | scale (WARN) |
| DIR-08 | **1 file = 1 khái niệm chính, tên file = tên khái niệm**; test cạnh file hoặc mirror theo quy ước ngôn ngữ | structure.naming |

Chiều phụ thuộc mặc định (ghi vào `ARCH-*`, kiểm bằng architecture lint / build modules):
`ui → domain ← data` trong một feature; `features/* → shared → core`; feature **không** import feature khác (giao tiếp qua `app/` hoặc interface trong `core/`).

## 3. Khung theo loại dự án

Framework có cấu trúc bắt buộc (Android `src/main/java/...`, Next.js `app/`, Flutter `lib/`...): giữ gốc của framework, áp khung **bên trong** gốc đó.

**Mobile app (Android / iOS / Flutter / React Native)**
- M: `<root>/app/` (khởi động, navigation, DI) · `core/{network,storage,designsystem,analytics}` · `features/<slug>/{ui,domain,data}`
- L (Android): Gradle module `:app`, `:core:<x>`, `:feature:<slug>` (mỗi module có `api`/`impl` nếu cần ẩn chi tiết)

**Web frontend**
- M: `src/app/` (route của framework, chỉ ghép trang) · `src/features/<slug>/{components,hooks,api,model}` · `src/shared/ui/` · `src/core/{http,auth,config}`

**Backend service / API**
- M: `src/features/<resource>/{api,service,repository,model}` · `src/core/{db,http,auth,config,logging}`
- L: module/package theo bounded context, mỗi context có public interface

**Thư viện / SDK**
- S/M: `src/` = public API (mỗi file 1 khái niệm export) · `src/internal/` = không export · `examples/` · `tests/`

**Test automation (mobile/web/API)**
- `tests/<feature>/` spec, tên test chứa scenario ID · `screens/<feature>/` (hoặc `pages/`) screen/page object · `api/<service>/` client cho API test · `fixtures/<feature>/` test data · `support/{device,reporting,config}` hạ tầng test (đặt tên theo mục đích, không `utils`)

**Script / tooling / CLI**
- S: `src/<command>` hoặc `scripts/<task>`, mỗi script có usage ở đầu file · `tests/`

**Dự án tài liệu**
- `docs/<area>/<topic>.md`, mỗi area có `README.md` mục lục

## 4. Cấu hình lint (docs/pipeline.conf)

```ini
structure.required = src/core
structure.required = src/features
structure.required = docs/features
structure.forbidden = src/**/utils
structure.forbidden = src/**/helpers
structure.forbidden = src/**/common
structure.forbidden = src/**/misc
structure.forbidden = src/**/temp
structure.forbidden = src/**/*_old.*
structure.forbidden = src/**/*.bak
structure.naming = src/**/*.ts => ^[a-z0-9]+(_[a-z0-9]+)*(\.test)?\.ts$
structure.each_dir_has = src/features/* => README.md
scale.profile = M
scale.src = src
scale.feature_glob = src/features/*
scale.max_features = 15
scale.max_files_per_feature = 40
scale.max_files_per_dir = 20
scale.max_depth = 4
scale.shared_dir = src/shared
scale.max_shared_files = 30
```
Profile S: bỏ `scale.feature_glob`/`scale.max_features`, đặt `scale.max_files_per_dir = 15`.

## 5. Nâng cấp cấu trúc

**Tín hiệu:** `WARN scale:` từ lint · user yêu cầu · agent nhiều lần lúng túng chỗ đặt file mới (bảng "Đặt code mới ở đâu" không trả lời được) · import chéo giữa feature tăng.

**Quy trình:**
1. **Không nâng cấp giữa chừng một feature.** Gặp WARN → ghi `tasks.md` mục "Phát sinh", báo trong tóm tắt Release.
2. User đồng ý → đánh giá dựa trên số liệu WARN (không đọc toàn bộ code), đề xuất **thay đổi nhỏ nhất đủ dùng**: tách 1 feature lớn, đẩy code `shared/` thành module, nhóm theo domain, hoặc lên profile kế tiếp.
3. Làm như **một feature riêng** theo `sj96-work-pipeline` (slug `structure-upgrade-<yyyymmdd>`). Acceptance tối thiểu: build + test + lint PASS, **không đổi hành vi**, mọi file di chuyển theo bảng mapping cũ → mới, import đã cập nhật, không còn đường dẫn cũ.
4. Di chuyển bằng công cụ (refactor của IDE, `git mv`, script đổi import) theo từng feature một — không sửa tay từng file; giữ lịch sử git.
5. Cập nhật `conventions.md` (tăng Version, profile, cây thư mục, "Đặt code mới ở đâu", ARCH), `pipeline.conf` (`structure`, `scale` ngưỡng mới); đóng băng lại theo skill `sj96-project-init` mục "Cập nhật về sau".
6. Bài học rút ra → `sj96-shared-knowledge` (vd: ngưỡng nào thực tế hợp lý cho loại dự án này).
