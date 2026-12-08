---
name: sj96-work-pipeline
description: Quy trình làm việc chuẩn cho mọi việc không tầm thường — chọn pipeline (feature, sửa lỗi/hotfix, thay đổi nhỏ, refactor, nâng cấp, migration, hạ tầng, gỡ tính năng, hiệu năng, sửa dữ liệu, UI từ thiết kế, thiết kế UI/UX, tài liệu, thiết kế test, automation, spike, dọn dẹp; báo cáo — sự cố, release, phân tích, review, kiểm thử, audit bảo mật, lập kế hoạch), phân tích → acceptance đóng băng → task → triển khai → kiểm thử → release, điều phối agent theo vai trò. Dùng khi user giao việc từ mô tả, Jira, Figma hoặc file; câu hỏi đơn giản không cần.
license: MIT
compatibility: Script chạy bằng sh (macOS, Linux, Git Bash) hoặc PowerShell 5.1+; hook guard-scope cần sh.
---

# Work Pipeline

Mọi task không tầm thường đi qua 8 bước theo thứ tự. Không nhảy thẳng vào triển khai.

```
1. Phân tích → 2. Xác định output → 3. Cấu trúc base → 4. Acceptance 🔒 → 5. Break task → 6. Triển khai → 7. Kiểm thử → 8. Release
       ↑                                                                                                     │
       └──────────────────────── scenario không thể đạt → bắt đầu lại từ bước 1 ───────────────────────────────┘
```

**Ngôn ngữ:** tài liệu và trao đổi bằng tiếng Việt; thuật ngữ kỹ thuật, tên API, tên field, tên biến giữ nguyên tiếng Anh.

**Checkpoint với user:** dừng xin xác nhận sau bước 2 (output đúng chưa) và sau bước 5 (acceptance + task list). Các bước khác chạy liên tục, chỉ báo cáo ngắn.

**Luật cao nhất:** chỉ được báo hoàn thành khi **toàn bộ** test scenario trong `acceptance.md` đã đóng băng đều PASS trên phiên bản cuối của output. Không có ngoại lệ "pass gần hết", "fail không quan trọng", "sẽ sửa sau".

**Điều kiện tiên quyết:** project đã khởi tạo theo skill `sj96-project-init` (có `docs/pipeline.conf`). Chưa có → chạy `sj96-project-init` trước, rồi mới vào bước 1.
- **Không có repo code** (vd: viết test plan/tài liệu cho một epic Jira): dùng thư mục user chỉ định làm "project", `sj96-project-init` bản tối thiểu — `docs/pipeline.conf` chỉ có `lint.docs`, `lint.links`, `docs/conventions.md` mục tài liệu — rồi chạy pipeline bình thường.
- **Monorepo:** mỗi project con có `docs/pipeline.conf` riêng; mọi lệnh `pipeline-check` truyền `--project <project con>` / đường dẫn feature trong project con đó. Thay đổi chạm nhiều project con → một feature ở project chính, bảng ảnh hưởng liệt kê từng project con, lượt chạy cuối chạy lint của từng project bị đụng.

## Chọn pipeline theo loại việc
Xác định loại việc **trước bước 1**, nói cho user biết đã chọn pipeline nào và vì sao. Không chắc → chọn pipeline nặng hơn. Trong lúc làm phát hiện phạm vi lớn hơn (vd: thay đổi nhỏ hoá ra đổi hành vi) → dừng, báo user, chuyển sang pipeline đúng.

| Loại việc | Dấu hiệu | Pipeline | Checkpoint với user |
|---|---|---|---|
| **Feature** | thêm/đổi hành vi, API, dữ liệu | 8 bước trong file này | sau bước 2, sau bước 5 |
| **Sửa lỗi / hotfix** | hành vi sai so với yêu cầu/thiết kế đã có | [`pipelines/bugfix.md`](pipelines/bugfix.md) | 1 lần: root cause + acceptance + task |
| **Thay đổi nhỏ** | không đổi hành vi, ≤ 2 file, không ai phụ thuộc (đủ điều kiện ở file) | [`pipelines/small-change.md`](pipelines/small-change.md) | không (báo sau khi xong) |
| **Refactor** | đổi cấu trúc, **không** đổi hành vi (nâng phiên bản → Nâng cấp) | [`pipelines/refactor.md`](pipelines/refactor.md) | sau kế hoạch + acceptance |
| **Nâng cấp** | nâng dependency/framework/runtime, vá CVE, không đổi hành vi | [`pipelines/dependency-upgrade.md`](pipelines/dependency-upgrade.md) | sau kế hoạch + acceptance (CVE gấp: 1 lần như hotfix) |
| **Migration** | đổi schema có chuyển dữ liệu, chuyển DB/hệ thống | [`pipelines/migration.md`](pipelines/migration.md) | sau bước 2, sau bước 5; **từng lần** chạy môi trường thật |
| **Hạ tầng** | CI/CD, IaC, cấu hình môi trường, giám sát, nâng DB server/cluster | [`pipelines/infra.md`](pipelines/infra.md) | sau bước 2, sau bước 5; **từng lần** chạy môi trường thật |
| **Gỡ tính năng** | gỡ tính năng/API đang có người dùng (code chết → Dọn dẹp) | [`pipelines/deprecation.md`](pipelines/deprecation.md) | sau bước 2 (lịch gỡ), sau bước 5 |
| **Hiệu năng** | chỉ số hiệu năng phải đạt mục tiêu bằng số | [`pipelines/performance.md`](pipelines/performance.md) | sau bước 2 (mục tiêu + baseline), sau bước 5 (+ đồng ý test tải) |
| **Sửa dữ liệu** | dữ liệu đã lưu trên môi trường thật bị sai | [`pipelines/data-fix.md`](pipelines/data-fix.md) | sau bước 2, sau bước 5; **từng lần** chạy môi trường thật |
| **UI từ thiết kế** | dựng giao diện từ Figma/ảnh/URL đã có, logic đã có | [`pipelines/ui-from-design.md`](pipelines/ui-from-design.md) | sau bước 2, sau bước 5 (+ ngưỡng so screenshot) |
| **Thiết kế UI/UX** | chưa có thiết kế; output là spec + prototype HTML | [`pipelines/ux-design.md`](pipelines/ux-design.md) | sau bước 2, sau bước 5 |
| **Tài liệu** | output là tài liệu | [`pipelines/docs.md`](pipelines/docs.md) + skill `sj96-doc-writing` | sau xác định người đọc, sau dàn ý, sau acceptance + task (→ `freeze`) |
| **Thiết kế test** | output là test scenario / test plan | [`pipelines/test-design.md`](pipelines/test-design.md) + skill `sj96-test-design` | sau bảng độ phủ, trước khi chốt |
| **Automation** | tự động hoá scenario đã có, sửa suite hỏng/flaky | [`pipelines/automation.md`](pipelines/automation.md) + skill `sj96-gauge-automation` | sau danh sách scenario + khám phá |
| **Nghiên cứu / spike** | câu hỏi kỹ thuật, so sánh phương án, POC | [`pipelines/spike.md`](pipelines/spike.md) | sau câu hỏi + timebox, khi có kết luận |
| **Dọn dẹp** | code/file/dependency không còn dùng | skill `sj96-housekeeping` (hồ sơ `housekeeping-<yyyymmdd>`, `Pipeline: Dọn dẹp`) | sau báo cáo quét (user duyệt danh sách xoá), sau kế hoạch + acceptance (→ `freeze`) |
| **Sự cố** | sự cố đang/vừa xảy ra trên môi trường thật | [`pipelines/incident.md`](pipelines/incident.md) | từng biện pháp giảm nhẹ, khi chốt postmortem |
| **Release** | phát hành các hạng mục đã xong lên môi trường thật | [`pipelines/release.md`](pipelines/release.md) | chốt phạm vi, go/no-go, **từng lần** chạy môi trường thật |
| **Phân tích** | chỉ phân tích requirement, chưa cam kết triển khai | [`pipelines/requirement-analysis.md`](pipelines/requirement-analysis.md) | khi có câu hỏi mở, khi xong |
| **Review** | review một PR/branch/dải commit | [`pipelines/code-review.md`](pipelines/code-review.md) | trước khi đăng comment lên PR |
| **Kiểm thử** | chạy bộ test có sẵn trên một build, báo cáo | [`pipelines/test-run.md`](pipelines/test-run.md) | sau chốt build + bộ scenario, khi có đề xuất go/no-go |
| **Audit bảo mật** | đánh giá bảo mật theo OWASP/ASVS | [`pipelines/security-audit.md`](pipelines/security-audit.md) | sau phạm vi (+ duyệt quét môi trường thật), S1 báo ngay |
| **Lập kế hoạch** | chia epic thành hạng mục, ước lượng, phụ thuộc | [`pipelines/planning.md`](pipelines/planning.md) | duyệt kế hoạch trước khi ghi work-plan |

Chỉ đọc file pipeline đã chọn. Các pipeline dùng chung luật của file này: acceptance đóng băng, changelog, xoá an toàn, fix loop, phân mức vi phạm, chỉ báo xong khi 100% PASS.

**Loại B — đầu ra là báo cáo** (Sự cố, Release, Phân tích, Review, Kiểm thử, Audit bảo mật, Lập kế hoạch): không sửa code sản phẩm, không acceptance/`freeze`; hồ sơ nhẹ (`analysis.md` mục 1–3 — Phân tích: đủ 1–13; `report.md` theo `templates/report-<loại>.md`; `reviewer-done`) → `pipeline-check verify <feature> --stage report`. **Môi trường thật** (Migration, Hạ tầng, Sửa dữ liệu, Release): agent chuẩn bị + chạy thử non-prod; chỉ điều phối viên chạy trên môi trường thật, ngay sau khi user duyệt từng lần, ghi `prod-runs.md`.

Hồ sơ của một việc: `docs/features/<slug>/` gồm `analysis.md`, `acceptance.md`, `tasks.md`, `changelog.md`, `freeze.ini`, `reviews/`, `exploration-*.md` (+ `prod-runs.md`, `report.md` theo pipeline). **Slug hồ sơ** đặt theo việc (Feature: tên tính năng; sửa lỗi `bug-<...>`; refactor `refactor-<...>`; automation `auto-<...>`; thiết kế test `test-<...>`; dọn dẹp `housekeeping-<yyyymmdd>`; nâng cấp `dep-`, migration `mig-`, hạ tầng `ops-`, gỡ tính năng `rm-`, hiệu năng `perf-`, sửa dữ liệu `data-`, UI từ thiết kế `ui-`, thiết kế UI/UX `ux-`; sự cố `inc-`, release `rel-`, phân tích `req-`, review `rv-`, kiểm thử `run-`, audit bảo mật `sec-`, lập kế hoạch `plan-` — tiền tố và `Pipeline:` phải khớp nhau) — mỗi việc một hồ sơ, một acceptance. **Tính năng** (field `Tính năng:` ở `analysis.md` mục 2) = thư mục spec `specs/<nhóm>/<tính năng>/` = tag tính năng của spec; với Feature thì trùng slug. Chạy scenario Gauge: `--tags "ts-<n> & <tính năng>"`.

**Kiểm tra bằng script, không bằng token.** `pipeline-check` (thư mục `scripts/` cạnh file này) kiểm thay agent — agent **không** đọc lại tài liệu/code để tự soát những gì script đã kiểm, chỉ đọc dòng lỗi script in ra. Hai bản cùng logic, không cần cài thêm gì; chọn theo shell đang dùng:

| Shell | Gọi `pipeline-check <lệnh> ...` bằng |
|---|---|
| PowerShell / cmd (Windows) | `powershell -NoProfile -ExecutionPolicy Bypass -File <skill>/scripts/pipeline-check.ps1 <lệnh> ...` |
| sh / bash / zsh (macOS, Linux, Git Bash) | `sh <skill>/scripts/pipeline-check.sh <lệnh> ...` |

`<skill>` = thư mục chứa file này. Trong tài liệu, `pipeline-check <lệnh>` nghĩa là một trong hai dòng trên.

Bảng đầy đủ các lệnh (`verify`, `freeze`, `fix`, `lint`, `run`, `steps`, `verify-tests`, `restart`, `cleanup`, `waves`, `merge-changelog`, `next`, `lessons`) và từng lệnh kiểm gì: [reference/pipeline-check.md](reference/pipeline-check.md).

## Điều phối bằng agent

Session chính là **điều phối viên**: chọn pipeline, chạy `pipeline-check next <feature>` rồi giao theo dòng `NEXT` cho một trong **6 agent** (skill `sj96-workflow-setup`; `analyst` giữ `docs/work-plan.md` khi brief có kế hoạch tổng; **mọi việc sẵn sàng giao cùng lúc**, task sau `freeze` xếp đợt bằng `pipeline-check waves`), gom câu hỏi về cho user, chạy `freeze`/`restart`/`cleanup`/`merge-changelog`, ghi `docs/debt.md` và `checkpoints.md`, làm Release. Agent không hỏi user trực tiếp; mỗi agent chỉ đọc/sửa vùng trong `scope.conf`. Ma trận giao việc theo pipeline, song song, bảng review bắt buộc, phạm vi, chế độ vai trò: [orchestration.md](orchestration.md) — **điều phối viên đọc file này trước khi giao việc**.

## Các bước

Chi tiết mỗi bước nằm ở file riêng — **chỉ đọc file của bước đang làm**.

| Bước | Làm gì | Chi tiết |
|---|---|---|
| 1–2. Phân tích, xác định output | Đầu vào = yêu cầu + code base hiện tại. `analysis.md` theo template: người dùng (U, trải nghiệm hiện tại/mong muốn) → luồng + R → kiến trúc/hệ thống/logic → ảnh hưởng → output đạt được. Không tự giả định: câu hỏi kèm phương án. **Checkpoint 1**: output đúng người dùng chưa | [steps/1-2-phan-tich.md](steps/1-2-phan-tich.md) |
| 3. Cấu trúc base | Đánh giá kiến trúc tổng thể (mục 6.4), thiết kế theo `docs/conventions.md`, tìm phụ thuộc bằng công cụ → bảng ảnh hưởng, mức ảnh hưởng hệ thống, scenario hiện có bị ảnh hưởng | [steps/3-cau-truc-base.md](steps/3-cau-truc-base.md) |
| 4. Acceptance 🔒 | Checklist + test scenario 4 phần (môi trường · dữ liệu · bước · dọn dẹp), Severity × Area; scenario tự động hoá trỏ spec Gauge | [steps/4-acceptance.md](steps/4-acceptance.md) |
| 5. Break task | `tasks.md`: task S/M lát cắt dọc, bảng Output, Done khi; `verify --stage plan`; review kế hoạch. **Checkpoint 2** → `freeze` | [steps/5-break-task.md](steps/5-break-task.md) |
| 6–8. Triển khai, kiểm thử, release | Changelog ngay từng file, `fix` → `lint`, unit test; lượt chạy cuối (task + phần bị ảnh hưởng, Gauge 3 lần, báo cáo JSON); `verify --stage done`; CHANGELOG, sổ nợ, `cleanup`, lesson | [steps/6-8-trien-khai-release.md](steps/6-8-trien-khai-release.md) |

## Luật dùng chung mọi pipeline

Chi tiết: [reference/restart-fixloop.md](reference/restart-fixloop.md).
- **Scenario không thể đạt** (mâu thuẫn, phân tích sai, expected sai) → `pipeline-check restart`, bắt đầu lại từ bước 1 với yêu cầu ban đầu + việc đã làm như ví dụ sai (`analysis.md` mục 13); không sửa acceptance tại chỗ.
- **Fix loop:** trước lần sửa thứ 2 phải có giả thuyết root cause có bằng chứng; sửa 2 lần cùng một lỗi vẫn FAIL → dừng, rà ngược từ bước 1 (lỗi cục bộ / lỗi thiết kế / scenario không thể đạt). Không patch triệu chứng.
- **Không chấp nhận:** lỗi logic (tự trace luồng, null/biên/đồng thời/lỗi mạng), làm hỏng phần khác (mọi phụ thuộc qua bảng ảnh hưởng), bỏ qua vi phạm có rủi ro (chỉ S4 được bỏ), output sai người dùng, báo xong khi chưa 100% PASS.
- **Xoá thứ không còn dùng:** 2 bằng chứng (công cụ `unused` + tìm không còn tham chiếu); thứ có thể dùng ngầm → hỏi user; xoá theo nhóm nhỏ.

## Skill chuyên biệt

Ở bước 4, 6, 7, dùng skill chuyên biệt của bộ (`sj96-*`) nếu đã cài (vd: viết test scenario, mobile automation, API testing). Skill này là khung chung; skill chuyên biệt quy định chi tiết.
