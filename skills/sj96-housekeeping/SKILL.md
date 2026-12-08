---
name: sj96-housekeeping
description: Kiểm soát và dọn định kỳ những thứ không còn dùng trong project — code chết, file, export, dependency, asset/resource, feature flag hết hạn, tài liệu lỗi thời, TODO quá hạn, file rác, acceptance cũ, lesson lỗi thời. Dùng khi user yêu cầu dọn dẹp, khi lint nhóm unused báo lỗi, sau khi release nhiều feature, hoặc trước khi nâng cấp cấu trúc.
license: MIT
---

# Housekeeping

Mục tiêu: project không tích rác; mọi lần xoá **có bằng chứng** và **truy ngược được**. Công cụ quét, agent chỉ đọc báo cáo — không đọc code hàng loạt để tìm thứ thừa.

Trong lúc làm feature, rác được chặn từ gốc (skill `sj96-work-pipeline`: mục "Thứ sẽ bị thay thế / không còn dùng" ở Phân tích, dòng `xoá` ở Break task, lint `unused` ở Release). Skill này xử lý phần còn tích lại theo thời gian.

## Phạm vi quét

| Loại | Phát hiện bằng (ưu tiên công cụ) |
|---|---|
| Code, export, file không dùng | `lint.unused` của stack (`sj96-project-init/standards/lint-stacks.md`): knip, vulture, deadcode, periphery, detekt + Android Lint, PMD |
| Dependency khai báo mà không dùng | knip, `buildHealth`, `cargo machete`... |
| Asset / resource | Android Lint `UnusedResources`; web/Flutter/iOS: tìm tên file asset trong source — không còn tham chiếu nào |
| Feature flag | flag đã bật/tắt 100% lâu (hỏi user nguồn quản lý flag và ngưỡng ngày) → xoá nhánh code chết của flag |
| Tài liệu | link hỏng (`lint.links`); `docs/features/<slug>` của feature đã bị xoá; README feature lệch thực tế |
| TODO | `TODO(<key>)` mà ticket đã đóng (hỏi user hoặc tra Jira); TODO không có key (vi phạm CMT-08) |
| File rác | `structure.forbidden` (`*.bak`, `*.orig`, file tạm, thư mục `utils/temp`...) |
| Acceptance cũ | `pipeline-check cleanup <feature>` cho mọi feature đã done còn `acceptance-v<n>.md` |
| Step/concept Gauge | `pipeline-check steps --unused` — step implementation/concept không spec nào dùng (thư viện `core_*` không xoá) |
| Knowledge | `pipeline-check lessons` (dùng chung + project): lesson obsolete còn trong index, file mồ côi |
| Git | branch đã merge — **chỉ báo cáo**, không xoá |

## Quy trình

1. **Quét** — agent `analyst` (chỉ chạy công cụ và viết báo cáo, không xoá) — bằng các lệnh trên; gom kết quả vào `docs/housekeeping/<yyyymmdd>-report.md` theo `templates/report.md`. Quét chia theo nhóm song song (mỗi nhóm một phiên `analyst`) (code, dependency, asset, tài liệu/Gauge): mỗi nhóm một file `docs/housekeeping/<yyyymmdd>-report-<nhóm>.md` (ID mục có tiền tố nhóm để không trùng), điều phối viên gộp thành `<yyyymmdd>-report.md`. Mỗi mục có: loại, đường dẫn/tên, bằng chứng, **mức độ** (S1–S4 theo `sj96-project-init/standards/severity.md` — vd: dependency có lỗ hổng = S2, secret còn trong file cũ = S1), rủi ro khi xoá, đề xuất. Mục S1 → báo user ngay, không chờ hết báo cáo.
2. **Xác minh bằng chứng thứ hai** cho mọi đề xuất xoá: tìm toàn project (tên file, tên symbol, đường dẫn trong cấu hình/CI/hook/tài liệu) không còn tham chiếu. Chỉ một nguồn bằng chứng → đề xuất `hỏi`, không `xoá`.
3. **Phân loại rủi ro** theo luật xoá an toàn (`sj96-work-pipeline/reference/restart-fixloop.md`, mục "Xoá thứ không còn dùng"): thứ có thể dùng ngầm (public API, reflection/DI/codegen, resource tham chiếu bằng chuỗi, deeplink, feature flag, A/B test, migration) → `hỏi`.
4. **Checkpoint 1:** trình bày bảng tổng hợp (số mục theo loại, theo rủi ro) + danh sách cần user quyết. User duyệt → điều phối viên ghi `docs/housekeeping/<yyyymmdd>-approved.txt` (mỗi dòng một đường dẫn tương đối gốc project, `#` là ghi chú). Agent `implementer` xoá: vùng nó tự ghi được (code, tài liệu...) theo quyền ghi; vùng khác chỉ xoá/sửa được đúng các đường dẫn trong file duyệt **mới nhất** (`@approved`, hook `guard-scope`); không tự ghi file này.
5. **Thực hiện như một việc** theo `sj96-work-pipeline`, qua đủ cổng như mọi pipeline có acceptance: hồ sơ `housekeeping-<yyyymmdd>` → `analyst` viết `analysis.md` (mục 2 `Pipeline: Dọn dẹp`; mức độ ảnh hưởng hệ thống mục 7 bắt buộc vì có xoá; mục 6.4 ghi `Không áp dụng`) → `qc-engineer` viết acceptance tối thiểu (build + test + lint PASS, không đổi hành vi, mọi mục đã duyệt có dòng `xoá` trong changelog — Vì sao = ID mục trong report) → `analyst` break task (mỗi nhóm xoá một task, Output = các dòng `xoá`) → `reviewer` lăng kính `tech-lead` → `reviewer-plan` → `verify --stage plan` → **Checkpoint 2** (kế hoạch + acceptance) → `freeze` → `implementer` xoá theo nhóm nhỏ để revert được (changelog vào `changelog/T<n>.md`) → `verifier` lượt cuối → `reviewer-done`.
6. **Mục quyết định giữ lại** (dùng ngầm, giữ có chủ đích) → thêm vào danh sách bỏ qua của công cụ (knip `ignore`, vulture whitelist, lint baseline...) **kèm lý do** — đây là lint config (vùng `locked`): điều phối viên sửa sau khi user đồng ý, để lần quét sau không báo lại. Ghi vào report. Mục S1–S3 chưa xử lý trong đợt này → mục "Debt:" trong báo cáo của `analyst` (quét) hoặc `implementer` (xoá), điều phối viên ghi `docs/debt.md` (không bỏ qua).

## Không làm
- Không xoá khi chỉ có một nguồn bằng chứng.
- Không xoá branch (local/remote), không đụng dữ liệu, không sửa migration đã chạy.
- Không gộp dọn dẹp vào feature khác đang làm — luôn là feature riêng, changelog riêng.
