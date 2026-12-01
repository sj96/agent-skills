# Pipeline: Review

Dùng khi user yêu cầu review **một PR, branch hoặc dải commit** — đầu ra là báo cáo phát hiện, không sửa code.

| Không dùng khi | Dùng |
|---|---|
| review kế hoạch/code trong một hồ sơ đang chạy | `reviews/<vai>.md` của hồ sơ đó (orchestration.md) |
| đánh giá bảo mật cả hệ thống/module | Audit bảo mật |
| muốn sửa luôn các phát hiện | Review → hạng mục Sửa lỗi/Refactor |

Hồ sơ nhẹ (loại B): `docs/features/rv-<slug>/` (vd `rv-pr-123`) — `analysis.md` mục 1–3 (`Pipeline: Review`; mục 3 = ai đọc: tác giả PR, người merge), `report.md` (template `templates/report-code-review.md`), `reviews/<vai>.md` của từng vai tham gia, `reviews/reviewer-done.md`; hạng mục trong `docs/work-plan.md`. Không acceptance, không `freeze`. Kiểm: `pipeline-check verify <feature> --stage report`.

| # | Bước | Làm gì | Ai |
|---|---|---|---|
| 1 | Chốt phạm vi | PR/branch/dải commit, mục tiêu thay đổi (mô tả PR, ticket). Đọc bằng lệnh chỉ đọc: `gh pr view`, `gh pr diff`, `git diff <base>...<head>`, `git show` — không `checkout` (hook chặn). Vai tham gia theo phạm vi: chạm UI → `ui-ux-engineer`; module lõi/kiến trúc → `solution-architect`; test/scenario → `qc-manager`; xác thực, phân quyền, dữ liệu nhạy cảm → `security-auditor` | điều phối viên |
| 2 | Máy trước | `pipeline-check lint`, unit test, trạng thái CI — lỗi máy không chép lại thành phát hiện | `tech-lead` |
| 3 | Review ∥ | Mỗi vai theo playbook `sj96-expert-review` → `reviews/<vai>.md`; `tech-lead` theo việc 2 (review code) | `tech-lead` ∥ vai khác |
| 4 | Gộp | `report.md`: Phạm vi review, Phát hiện (bảng có cột `Mức` S1–S4, vị trí `file:dòng`, bằng chứng, đề xuất), Kết luận (`**Kết luận:** ĐẠT` khi không còn S1/S2, ngược lại `CHƯA ĐẠT`) | `tech-lead` |
| 5 | Cổng | `reviewer-done` ĐẠT → `verify --stage report` | `reviewer` |
| 6 | Đăng | Điều phối viên trình nội dung comment → **checkpoint: user xác nhận** → đăng lên PR (`gh pr review --comment` / comment theo dòng); ghi link vào Kết luận | điều phối viên |

Không làm: sửa code, push, approve/request-changes thay user; đăng comment khi user chưa xác nhận; review ngoài phạm vi đã chốt (thấy vấn đề ngoài → "Đề xuất thêm").

**Review:** `reviewer-done` (phát hiện có bằng chứng, mức đúng thang, kết luận khớp phát hiện). Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Review của bảng "Pipeline báo cáo (loại B)".
