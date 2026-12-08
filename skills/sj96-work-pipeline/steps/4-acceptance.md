# Bước 4 — Acceptance

> Thuộc skill `sj96-work-pipeline` (khung chung ở `SKILL.md`). Đường dẫn `templates/`, `scripts/`, `pipelines/` tính từ thư mục skill.

## 4. Acceptance — checklist + test scenario 🔒

Viết `acceptance.md` theo `templates/acceptance.md`, **cực kỳ chi tiết**, trước khi viết bất kỳ dòng triển khai nào. **Người làm:** `qc-engineer`, nhận việc theo dòng `NEXT` của `pipeline-check next <feature>`; đọc `handoff/3-cau-truc-base.md` + mục được trỏ, không đọc cả hồ sơ. File chưa có → `cp templates/acceptance.md docs/features/<slug>/acceptance.md` rồi Edit (không đưa nội dung qua stdin/heredoc). Xong bước → ghi `handoff/4-acceptance.md` theo `templates/handoff.md` (≤ 30 dòng, `Agent: qc-engineer`, chạy lại thì ghi đè). **Đầu vào:** `analysis.md` đã xong bước 3 — bảng ảnh hưởng, mức độ ảnh hưởng hệ thống, scenario hiện có bị ảnh hưởng (regression và scenario rollback lấy từ đó); không viết song song với bước 3. Đây là hợp đồng định nghĩa "xong". Sinh scenario theo skill `sj96-test-design` (chọn kỹ thuật theo dấu hiệu trong yêu cầu, error guessing từ knowledge, regression từ bảng ảnh hưởng) — không liệt kê theo cảm hứng.

**Độ phủ bắt buộc** — mỗi mục dưới đây phải có ít nhất 1 scenario, ghi rõ ID nguồn:
- Mỗi requirement (R*) và acceptance criteria trong `analysis.md`
- Mỗi luồng chính, luồng phụ, edge case, error case trong `analysis.md`
- Boundary (min/max/rỗng/null/quá dài/ký tự đặc biệt), trạng thái (lần đầu/lặp lại/đồng thời/gián đoạn), lỗi môi trường (mạng, timeout, quyền) — khi áp dụng
- Regression: mỗi phụ thuộc trong bảng ảnh hưởng (`analysis.md` mục 7) không có task sửa trực tiếp → ít nhất 1 scenario regression chứng minh nó vẫn đúng
- Output không phải code (tài liệu, test scenario...): scenario là các bước review kiểm chứng được (vd: "mỗi R* xuất hiện trong mục X", "người đọc là PO hiểu được mà không cần biết code")

**Mỗi scenario phải chạy lại được bởi người khác mà không cần hỏi**, tách 4 phần (chi tiết: skill `sj96-test-design` mục 5):
1. **Chuẩn bị môi trường** — môi trường/build, thiết bị, cấu hình/flag, tài khoản + quyền, service phụ thuộc/mock và cách dựng;
2. **Dữ liệu kiểm thử** — giá trị cụ thể (không ghi "dữ liệu hợp lệ") và cách tạo;
3. **Bước** — thao tác thật + expected cụ thể từng bước (expected phải có nguồn; không có → hỏi user);
4. **Dọn dẹp** — xoá dữ liệu đã tạo, khôi phục cấu hình, trả hệ thống về như trước, hoặc `Không cần — <lý do>`.

Cùng với cách verify (unit/integration test, lệnh, ARTEMIS/ADB, review, gauge) và bằng chứng phải nộp.

**Scenario tự động hoá bằng Gauge** (API/web/mobile E2E): bước + test data + expected nằm **trong spec** (nguồn duy nhất), viết ngay ở bước này theo skill `sj96-gauge-automation` — không viết bước hai lần. Trong `acceptance.md` scenario đó chỉ giữ truy vết:
```markdown
### TS-03 — Chủ ví xem được số dư ví của mình
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Cách verify:** gauge `specs/vi/so-du/xem-so-du.spec`
```
Spec/concept viết ở bước này là file kế hoạch: không ghi changelog của feature (truy vết bằng hash trong `freeze.ini` và git). `verify --stage plan` kiểm spec có scenario mang tag `ts-03` với ≥ 1 step; `freeze` đóng băng **cả spec, mọi concept cùng thư mục và mọi concept dùng chung mà spec gọi tới** (`specs/concepts/...`, kể cả gián tiếp — chi tiết: `reference/pipeline-check.md`) (hash vào `freeze.ini`), hook chặn sửa chúng tới khi feature xong. Step implementation không bị đóng băng — sửa nó để scenario PASS. Bằng chứng PASS của scenario `gauge` là báo cáo JSON của Gauge (xem bước 7), không phải trace ARTEMIS; ARTEMIS/ADB chỉ là cách verify của scenario làm tay/thăm dò.

**Checklist** gồm Definition of Done chung (build/lint/test pass, không TODO tạm, tài liệu cập nhật...) + các mục riêng của output.

Checklist không lặp lại những gì lint đã bắt (format, style, type, cấu trúc) — chỉ ghi 1 mục "`pipeline-check lint` PASS".

**Đóng băng** sau khi user xác nhận ở checkpoint bước 5: chạy `pipeline-check freeze <feature>`. Script tự kiểm `verify plan`, đổi trạng thái sang FROZEN, ghi hash acceptance + lint config vào `freeze.ini`, đặt `acceptance.md` read-only. Không tự sửa dòng trạng thái, không tự gỡ read-only.

**Hook bảo vệ** (`scripts/guard-acceptance`, cài bằng setup của skill `sj96-workflow-setup` cho Claude Code, Cursor, Codex) chặn trước khi tool chạy — cả công cụ edit lẫn lệnh shell (sed, echo >, chmod, mv, Set-ItemProperty, Out-File...):
- `acceptance.md` FROZEN khi feature chưa hoàn thành (`verify --stage done` chưa PASS)
- `acceptance-v<n>.md` — acceptance cũ, out of date sau khi bắt đầu lại workflow
- `freeze.ini` — chỉ `pipeline-check` được ghi
- spec/concept Gauge (`.spec`, `.cpt`) đã đóng băng cùng acceptance của feature chưa hoàn thành (`gauge run`/`gauge validate` vẫn chạy được)
Bị chặn → đọc lý do trong thông báo, không tìm cách lách (đổi tên, ghi qua script khác, sửa cấu hình hook).

Từ đây **cấm sửa** `acceptance.md` — kể cả sửa chính tả, thêm scenario, nới expected. Thấy scenario sai/thiếu → xử lý theo "Scenario không thể đạt" bên dưới, không sửa tại chỗ.
