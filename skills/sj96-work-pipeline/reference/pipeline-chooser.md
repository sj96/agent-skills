# Chọn pipeline theo loại việc

Nguồn tra cứu khi điều phối viên/agent cần bảng đầy đủ. Quy trình tóm tắt: `SKILL.md`; ma trận giao việc + review: `orchestration.md`. `process-pipelines.sh` / conformance đối chiếu bảng này với file trong `pipelines/`.

Xác định loại việc **trước bước 1**, nói cho user biết pipeline và vì sao. Không chắc → pipeline nặng hơn.

| Loại việc | Dấu hiệu | Pipeline | Checkpoint với user |
|---|---|---|---|
| **Feature** | thêm/đổi hành vi, API, dữ liệu | 8 bước trong `SKILL.md` | sau bước 2, sau bước 5 |
| **Sửa lỗi / hotfix** | hành vi sai so với yêu cầu/thiết kế đã có | [`pipelines/bugfix.md`](../pipelines/bugfix.md) | 1 lần: root cause + acceptance + task |
| **Thay đổi nhỏ** | không đổi hành vi, ≤ 2 file, không ai phụ thuộc | [`pipelines/small-change.md`](../pipelines/small-change.md) | không (báo sau khi xong) |
| **Refactor** | đổi cấu trúc, **không** đổi hành vi | [`pipelines/refactor.md`](../pipelines/refactor.md) | sau kế hoạch + acceptance |
| **Nâng cấp** | nâng dependency/framework/runtime, vá CVE | [`pipelines/dependency-upgrade.md`](../pipelines/dependency-upgrade.md) | sau kế hoạch + acceptance (CVE gấp: 1 lần như hotfix) |
| **Migration** | đổi schema có chuyển dữ liệu, chuyển DB/hệ thống | [`pipelines/migration.md`](../pipelines/migration.md) | sau bước 2, 5; **từng lần** chạy môi trường thật |
| **Hạ tầng** | CI/CD, IaC, cấu hình môi trường, giám sát | [`pipelines/infra.md`](../pipelines/infra.md) | sau bước 2, 5; **từng lần** chạy môi trường thật |
| **Gỡ tính năng** | gỡ tính năng/API đang có người dùng | [`pipelines/deprecation.md`](../pipelines/deprecation.md) | sau bước 2 (lịch gỡ), sau bước 5 |
| **Hiệu năng** | chỉ số hiệu năng phải đạt mục tiêu bằng số | [`pipelines/performance.md`](../pipelines/performance.md) | sau bước 2 (mục tiêu + baseline), sau bước 5 |
| **Sửa dữ liệu** | dữ liệu trên môi trường thật bị sai | [`pipelines/data-fix.md`](../pipelines/data-fix.md) | sau bước 2, 5; **từng lần** chạy môi trường thật |
| **UI từ thiết kế** | dựng UI từ Figma/ảnh, logic đã có | [`pipelines/ui-from-design.md`](../pipelines/ui-from-design.md) | sau bước 2, 5 (+ ngưỡng screenshot) |
| **Thiết kế UI/UX** | output spec + prototype HTML | [`pipelines/ux-design.md`](../pipelines/ux-design.md) | sau bước 2, 5 |
| **Tài liệu** | output là tài liệu | [`pipelines/docs.md`](../pipelines/docs.md) + `sj96-doc-writing` | sau người đọc, dàn ý, acceptance (→ `freeze`) |
| **Thiết kế test** | test scenario / test plan | [`pipelines/test-design.md`](../pipelines/test-design.md) + `sj96-test-design` | sau bảng độ phủ, trước chốt |
| **Automation** | tự động hoá scenario, sửa suite | [`pipelines/automation.md`](../pipelines/automation.md) + `sj96-gauge-automation` | sau danh sách scenario + khám phá |
| **Nghiên cứu / spike** | so sánh phương án, POC | [`pipelines/spike.md`](../pipelines/spike.md) | sau câu hỏi + timebox, khi có kết luận |
| **Dọn dẹp** | code/file/dependency không còn dùng | `sj96-housekeeping` (hồ sơ `housekeeping-<yyyymmdd>`) | sau báo cáo quét, sau kế hoạch + acceptance (→ `freeze`) |
| **Sự cố** | sự cố trên môi trường thật | [`pipelines/incident.md`](../pipelines/incident.md) | từng biện pháp giảm nhẹ, chốt postmortem |
| **Release** | phát hành hạng mục đã xong | [`pipelines/release.md`](../pipelines/release.md) | chốt phạm vi, go/no-go, **từng lần** chạy thật |
| **Phân tích** | chỉ phân tích, chưa cam kết triển khai | [`pipelines/requirement-analysis.md`](../pipelines/requirement-analysis.md) | khi có câu hỏi mở, khi xong |
| **Review** | review PR/branch | [`pipelines/code-review.md`](../pipelines/code-review.md) | trước khi đăng comment PR |
| **Kiểm thử** | chạy bộ test trên một build | [`pipelines/test-run.md`](../pipelines/test-run.md) | sau chốt build + scenario |
| **Audit bảo mật** | OWASP/ASVS | [`pipelines/security-audit.md`](../pipelines/security-audit.md) | sau phạm vi; S1 báo ngay |
| **Lập kế hoạch** | chia epic, ước lượng | [`pipelines/planning.md`](../pipelines/planning.md) | duyệt kế hoạch trước work-plan |

**Slug hồ sơ** (tiền tố khớp `Pipeline:`): `bug-`, `refactor-`, `auto-`, `test-`, `housekeeping-<yyyymmdd>`, `dep-`, `mig-`, `ops-`, `rm-`, `perf-`, `data-`, `ui-`, `ux-`, `inc-`, `rel-`, `req-`, `rv-`, `run-`, `sec-`, `plan-` — chi tiết field `Tính năng:` / spec trong `SKILL.md`.