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

Xác định **trước bước 1**, nói user biết pipeline và vì sao; không chắc → nặng hơn; phạm vi lớn hơn giữa chừng → đổi pipeline.

- **Bảng loại việc** (dấu hiệu, file pipeline, checkpoint): [reference/pipeline-chooser.md](reference/pipeline-chooser.md) — conformance đối chiếu với `pipelines/`.
- **Giao việc, review bắt buộc, song song:** [orchestration.md](orchestration.md).

Chỉ đọc pipeline đã chọn. Luật chung: acceptance đóng băng, changelog, xoá an toàn, fix loop, 100% PASS mới xong.

**Loại B** (Sự cố, Release, Phân tích, Review, Kiểm thử, Audit, Lập kế hoạch): `analysis.md` 1–3 (Phân tích: 1–13), `report.md`, `reviewer-done` → `verify --stage report`. **Môi trường thật:** agent non-prod; điều phối viên chạy thật sau duyệt → `prod-runs.md`.

Hồ sơ: `docs/features/<slug>/` — slug/tiền tố và `Pipeline:` khớp nhau (chi tiết: `pipeline-chooser.md`). **Tính năng** (`analysis.md` mục 2) = `specs/<nhóm>/<tính năng>/` = tag Gauge. Chạy: `--tags "ts-<n> & <tính năng>"`.

**Kiểm tra bằng script, không bằng token.** `pipeline-check` (thư mục `scripts/` cạnh file này) kiểm thay agent — agent **không** đọc lại tài liệu/code để tự soát những gì script đã kiểm, chỉ đọc dòng lỗi script in ra. Hai bản cùng logic, không cần cài thêm gì; chọn theo shell đang dùng:

| Shell | Gọi `pipeline-check <lệnh> ...` bằng |
|---|---|
| PowerShell / cmd (Windows) | `powershell -NoProfile -ExecutionPolicy Bypass -File <skill>/scripts/pipeline-check.ps1 <lệnh> ...` |
| sh / bash / zsh (macOS, Linux, Git Bash) | `sh <skill>/scripts/pipeline-check.sh <lệnh> ...` |

`<skill>` = thư mục chứa file này. Trong tài liệu, `pipeline-check <lệnh>` nghĩa là một trong hai dòng trên.

Bảng đầy đủ các lệnh (`verify`, `freeze`, `fix`, `lint`, `run`, `steps`, `verify-tests`, `restart`, `cleanup`, `waves`, `merge-changelog`, `next`, `lessons`) và từng lệnh kiểm gì: [reference/pipeline-check.md](reference/pipeline-check.md).

## Điều phối bằng agent

Session chính là **điều phối viên**: chọn pipeline, chạy `pipeline-check next <feature>` rồi giao theo dòng `NEXT` cho một trong **5 agent** (skill `sj96-workflow-setup`; `analyst` giữ `docs/work-plan.md` khi brief có kế hoạch tổng; **mọi việc sẵn sàng giao cùng lúc**, task sau `freeze` xếp đợt bằng `pipeline-check waves`), gom câu hỏi về cho user, chạy `freeze`/`restart`/`cleanup`/`merge-changelog`, ghi `docs/debt.md` và `checkpoints.md`, làm Release. Agent không hỏi user trực tiếp; mỗi agent chỉ đọc/sửa vùng trong `scope.conf`. Ma trận giao việc theo pipeline, song song, bảng review bắt buộc, phạm vi, chế độ vai trò: [orchestration.md](orchestration.md) — **điều phối viên đọc file này trước khi giao việc**.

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
