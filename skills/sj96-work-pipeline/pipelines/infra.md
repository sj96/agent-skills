# Pipeline: Hạ tầng

Dùng khi đổi hạ tầng và vận hành: CI/CD, IaC (Terraform, Helm, manifest Kubernetes), cấu hình môi trường, nâng phiên bản DB server/cluster/OS/runner, giám sát/alert, mạng, chứng chỉ, sao lưu.

| Không dùng khi | Dùng |
|---|---|
| nâng dependency trong code ứng dụng | Nâng cấp |
| đổi schema/chuyển dữ liệu | Migration |
| sự cố đang diễn ra | Sự cố |
| đưa một bản build lên môi trường thật | Release |

Hồ sơ: `docs/features/ops-<slug>/` — cùng bộ file, cùng `pipeline-check` như Feature; `analysis.md` mục 2 ghi `Pipeline: Hạ tầng`; thêm `prod-runs.md` (template `templates/prod-runs.md`).

| # | Bước | Khác Feature ở đâu |
|---|---|---|
| 1 | Phân tích | Mục 3: người dùng = dev/vận hành (và người dùng cuối gián tiếp: thời gian chết, tốc độ). Hiện trạng **có bằng chứng** (`terraform plan`, `kubectl get ... -o yaml`, file cấu hình, dashboard) — không từ trí nhớ; drift giữa IaC và thực tế ghi vào 6.2 |
| 2 | Output | Trạng thái đích đo được (vd: thời gian pipeline CI 18 → ≤ 10 phút; alert p95 > 500 ms trong 5 phút; chứng chỉ tự gia hạn trước 30 ngày) |
| 3 | Cấu trúc + ảnh hưởng | Mọi thay đổi bằng code trong repo (IaC, pipeline file); thao tác tay bắt buộc → runbook (`docs/`, `implementer`). Diff dự kiến từ `plan`/dry-run; vùng ảnh hưởng (service, môi trường, người dùng); **mức ảnh hưởng hệ thống** bắt buộc; rollback (apply bản trước, giữ tài nguyên cũ tới khi xác nhận); thứ tự môi trường dev → staging → prod; secret qua secret manager, không vào repo |
| 4 | Acceptance 🔒 | `plan` chỉ chứa thay đổi dự kiến (0 destroy/replace ngoài danh sách); apply trên non-prod + smoke + health check; alert bắn thử nhận được; rollback thử trên non-prod; lint IaC của project (vd `tflint`, `checkov`, `kube-linter`) PASS |
| 5 | Break task | Mỗi task một thay đổi apply độc lập được (một module/một môi trường); task tạo mới đứng trước task chuyển traffic, task xoá tài nguyên cũ đứng cuối |
| — | **Checkpoint** | Kế hoạch + acceptance + **kế hoạch chạy thật** (thứ tự môi trường, cửa sổ, rollback, người theo dõi) → user xác nhận → `freeze` |
| 6–7 | Triển khai, kiểm thử | Agent viết IaC, chạy `plan`/`apply` chỉ trên môi trường **không phải prod**; lượt chạy cuối trên non-prod |
| 8 | Chạy thật + release | Mỗi lần apply trên môi trường thật: điều phối viên trình `plan` của môi trường đó → **user duyệt lần đó** → điều phối viên apply → đối soát (`plan` sau apply = không còn thay đổi, health check, smoke) → ghi một dòng `prod-runs.md`. Lỗi → rollback (duyệt riêng, một dòng). Xong → `verify --stage done` (kiểm `prod-runs.md`) → `reviewer-done`; `CHANGELOG.md` |

**Chạy trên môi trường thật:** chỉ **điều phối viên** chạy lệnh trên môi trường thật và ghi `prod-runs.md`, ngay sau khi user duyệt **từng lần**. Agent chuẩn bị + chạy thử trên non-prod, không ghi `prod-runs.md` (hook chặn).

Không làm: apply prod từ phiên agent; `-auto-approve`/`--yes` trên prod; sửa tay trên console rồi không đưa vào IaC; quyền IAM `*` hoặc mở `0.0.0.0/0` khi chưa ghi lý do và user duyệt; đưa secret vào repo/log.

**Review và kế hoạch tổng:** `Pipeline: Hạ tầng`. Trước checkpoint: `reviewer` · lăng kính `tech-lead`, `solution-architect` (+ `technical-consultant` khi công nghệ mới/mức Cao) rồi `reviewer-plan`; trước khi báo xong: `reviewer-done`. Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Hạ tầng của bảng "Giao việc theo pipeline".
