# <Tên project> — Conventions

> **Version:** 1 · **Cập nhật:** <YYYY-MM-DD> · User xác nhận
> Quy ước bắt buộc cho người và agent. Mỗi rule có ID, **Mức độ** và cách kiểm. `Kiểm bằng` = tên nhóm/luật lint trong `docs/pipeline.conf`, hoặc `review` nếu máy không kiểm được.
> **Mức độ** S1–S4 theo skill `sj96-project-init` → `standards/severity.md`: quyết định vi phạm có sẵn được xử lý thế nào (S1 sửa ngay · S2/S3 vào `docs/debt.md` có hạn · chỉ S4 được bỏ qua). Rule có mức khác nhau theo vị trí thì ghi cả hai, vd: `S3 (public) / S4 (cục bộ)`.
> Agent: chỉ đọc mục liên quan đến việc đang làm. Rule `lint` không cần tự soát — chạy `pipeline-check lint`.
> Mỗi rule ghi nguồn ở cuối cột Rule: `(nguồn: codebase 18/20 file | README#... | ADR-x | <file cấu hình> | user <ngày> | chuẩn mặc định — user duyệt)`. Project có sẵn: knowledge của dự án đứng trước chuẩn mặc định.
> Đường dẫn/tên có biến đặt trong backtick (vd: `src/features/<feature>/ui/`), nếu không script coi là placeholder chưa điền.
> File này được đóng băng cùng acceptance của mỗi feature; sửa cần user đồng ý (skill `sj96-project-init`, mục "Cập nhật về sau").

## 1. Stack
| Thành phần | Lựa chọn | Phiên bản |
|---|---|---|
| Ngôn ngữ | | |
| Framework | | |
| Test | | |
| Build/package | | |

## 2. Kiến trúc

<Mô hình: layered / clean / feature-sliced / MVVM / ... và lý do chọn>

```
<sơ đồ tầng/module và chiều phụ thuộc, vd:
ui → domain ← data
       ↑
     core>
```

| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| ARCH-01 | <vd: `ui` không import trực tiếp `data`> | S2 | architecture: <tên luật> |
| ARCH-02 | <vd: không có import vòng giữa module> | S2 | architecture: no-circular |

## 3. Cấu trúc thư mục

Nguồn: skill `sj96-project-init` → `standards/folder-structure.md` (DIR-01..08), điều chỉnh theo framework.

- **Loại dự án:** <mobile app | web frontend | backend | thư viện | test automation | tooling | tài liệu>
- **Profile:** <S | M | L> — lý do: <quy mô hiện tại: số feature, số file>
- **Ngưỡng nâng cấp** (khớp `pipeline.conf` → `scale`; chạm ngưỡng → lint WARN → quy trình "Nâng cấp cấu trúc"):

| Chỉ số | Ngưỡng |
|---|---|
| Số feature | |
| File / feature | |
| File / thư mục | |
| Độ sâu | |
| File trong `shared/` | |

- **Lịch sử nâng cấp:** <Version — ngày — từ profile nào sang profile nào, lý do>

```
<cây thư mục chuẩn, mỗi thư mục 1 dòng mục đích>
```

### Đặt code mới ở đâu
| Muốn thêm | Đặt ở | Ví dụ |
|---|---|---|
| <màn hình mới> | `src/features/<feature>/ui/` | |
| <API client> | | |
| <test> | | |

| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| DIR-01 | <vd: thư mục bắt buộc> | S3 | structure.required |
| DIR-02 | <vd: không file .bak/debug trong src> | S3 | structure.forbidden |

## 4. Naming convention

Nguồn: Google Style Guide của <ngôn ngữ> — skill `sj96-project-init` → `standards/naming-google.md`. Chép **đủ bảng của ngôn ngữ đó** vào đây, kèm luật lint cụ thể.

**Thuật ngữ nghiệp vụ** (một khái niệm = một từ, dùng giống nhau ở Jira, docs, thư mục, code):
| Khái niệm | Từ dùng trong code | Không dùng |
|---|---|---|
| | | |

| ID | Đối tượng | Quy ước | Ví dụ | Mức độ | Kiểm bằng |
|---|---|---|---|---|---|
| NAME-01 | File source | <kebab-case> | `user-profile.ts` | S3 | structure.naming |
| NAME-02 | Thư mục | | | S3 | structure.naming |
| NAME-03 | Class/Type/Component | <PascalCase> | | S3 (public) / S4 (cục bộ) | code: <luật> |
| NAME-04 | Hàm/biến | <camelCase> | | S3 (public) / S4 (cục bộ) | code: <luật> |
| NAME-05 | Hằng số | <UPPER_SNAKE> | | S4 | code: <luật> |
| NAME-06 | File test | `<tên>.test.ts` | | S3 | structure.naming |
| NAME-07 | Tên test | chứa scenario ID: `TS-01 <mô tả>` | | S3 | review |
| NAME-08 | <API endpoint / DB table / i18n key / resource id ...> | | | S3 | |
| NAME-09 | Slug tính năng: một tên cho `docs/features/<slug>`, thư mục spec `<tính năng>`, tag tính năng của spec | kebab-case không dấu `[a-z0-9-]` | `so-du`, `dang-nhap` | S3 | specs: pipeline-check lint (tag = thư mục) / review |

## 5. Coding rules
| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| CODE-01 | <Xử lý lỗi: không nuốt lỗi, không catch rỗng> | S2 | code: <luật> |
| CODE-02 | <Logging: dùng logger X, không console.log/print; không log dữ liệu nhạy cảm> | S3 / S1 (log PII, secret) | code: <luật> |
| CODE-03 | <Config/secret: chỉ qua env/config, không hardcode> | S1 | code: <luật> / review |
| CODE-04 | <Async/state: ...> | S2 | review |
| CODE-05 | <Import: thứ tự, alias, không import tương đối vượt module> | S4 (thứ tự) / S2 (vượt module) | code: <luật> |

### Comment & docs
Nguồn: skill `sj96-project-init` → `standards/comments-docs.md`. Chép CMT-01..10, điền luật lint cụ thể của ngôn ngữ. Ngôn ngữ comment: tiếng Việt có dấu (CMT-10); thuật ngữ kỹ thuật, tên code và tag doc giữ tiếng Anh.

| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| CMT-01 | Mọi khai báo public/exported có doc comment (<cú pháp>) | S3 | code: <luật> |
| CMT-05 | Cấm comment nhắc lại code (`// return a`) | S4 | comments / review |

## 6. Testing rules
Hai tầng: unit test (skill `sj96-unit-testing`) và automation Gauge (skill `sj96-gauge-automation`). **Module lõi** (ngưỡng cao + mutation): <liệt kê thư mục, vd: `src/features/payment/domain`, `src/core/auth`>.

| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| TEST-01 | <vị trí, cấu trúc test> | S3 | structure.naming |
| TEST-02 | Mock chỉ ở biên ngoài (network, DB, time, FS); không mock thứ đang test | S2 | review |
| TEST-03 | <test data: builder/fixture ở đâu> | S3 | review |
| TEST-04 | Task có logic mới có unit test trong cùng task; sửa bug viết test tái hiện trước | S2 | review |
| TEST-05 | Tên unit test bắt đầu bằng ID quy tắc (`R<n>`, `BR-<n>`, `TS-<n>`, `B<n>`, rule ID trong file này, mã quy tắc của thư viện dùng chung) | S3 | review |
| TEST-06 | Coverage: code chung line ≥ <80>% / branch ≥ <70>%; module lõi branch ≥ <90>% | S2 | coverage |
| TEST-07 | Mutation score module lõi ≥ <70>% | S2 | review (`pipeline-check run mutation`) |
| TEST-08 | Spec Gauge: ID là tag `ts-<n>` (tên scenario không chứa ID), tag `[a-z0-9-]`, step/concept mở đầu bằng động từ thao tác viết thường (`gửi` chỉ khi có điểm đến), chuỗi step lặp gom thành concept; scenario tự động hoá chỉ nằm trong spec (acceptance ghi `Cách verify: gauge`); thư mục `specs/<nhóm>/<tính năng>/<nội dung>.spec` tối đa 3 cấp, spec mang tag `<tính năng>` (field `Tính năng:` của analysis mục 2) | S3 | specs: pipeline-check lint + gauge validate |
| TEST-09 | Tính năng mới/cập nhật: rà scenario hiện có của vùng ảnh hưởng (giữ / cập nhật / loại bỏ / gộp-tách); chỉ sửa/xoá scenario khi requirement đổi (R-/BR-/TS-) hoặc `user yêu cầu\|quyết định\|đồng ý` — không bao giờ vì chạy không PASS | S2 | changelog: pipeline-check lint / hook / review |
| TEST-10 | Thư viện step Gauge dùng chung (`tests/core_*`, `support/core/`) chép nguyên từ skill `sj96-gauge-automation`, không sửa tại project; báo cáo JSON (`json-report`) bật trong `manifest.json` | S2 | review / verify done |

## 7. Tài liệu
| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| DOC-01 | Tài liệu feature theo `sj96-work-pipeline` ở `docs/features/<slug>/` | S3 | docs: verify |
| DOC-02 | Markdown theo markdownlint | S4 | docs: markdownlint |

## 8. Git (nếu áp dụng)
| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| GIT-01 | <branch: `feature/<jira-key>-<slug>`> | S4 | review / hook |
| GIT-02 | <commit: Conventional Commits> | S4 | commitlint / review |
