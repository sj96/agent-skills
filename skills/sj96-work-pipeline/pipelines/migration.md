# Pipeline: Migration

Dùng khi đổi schema có chuyển dữ liệu, chuyển dữ liệu giữa bảng/DB/hệ thống, đổi engine lưu trữ — dữ liệu đã có phải sang cấu trúc mới mà không mất, không sai.

| Không dùng khi | Dùng |
|---|---|
| sửa một tập bản ghi bị sai (cấu trúc giữ nguyên) | Sửa dữ liệu |
| feature thêm bảng/cột mới, không chuyển dữ liệu đang có | Feature (task migration trong Feature) |
| nâng phiên bản DB server, đổi cụm/máy chủ, không đổi schema | Hạ tầng |

Hồ sơ: `docs/features/mig-<slug>/` — cùng bộ file, cùng `pipeline-check` như Feature; `analysis.md` mục 2 ghi `Pipeline: Migration`; thêm `prod-runs.md` (template `templates/prod-runs.md`).

| # | Bước | Khác Feature ở đâu |
|---|---|---|
| 1 | Phân tích | Nguồn → đích: schema, bảng, **số bản ghi và kích thước đo bằng truy vấn** (không ước chừng); mọi consumer đọc/ghi (service, job, báo cáo, BI, app cũ còn chạy) — tìm bằng công cụ; dữ liệu nhạy cảm; **cửa sổ downtime** user cho phép (0 phút / N phút, khung giờ) — không có nguồn → hỏi user |
| 2 | Output | Schema đích + dữ liệu đã chuyển + đối soát khớp + downtime trong cửa sổ đã duyệt |
| 3 | Cấu trúc + ảnh hưởng | **Expand → migrate → contract**, mỗi pha một lần triển khai độc lập: *expand* thêm cấu trúc mới tương thích ngược (code ghi cả hai, đọc cũ); *migrate* backfill theo lô (batch size, throttle), **idempotent** (chạy lại không nhân đôi: upsert / điều kiện `WHERE` chưa chuyển), chạy tiếp được sau khi dừng (checkpoint theo khoá); *switch* đọc từ cấu trúc mới sau đối soát; *contract* xoá cấu trúc cũ ở lần triển khai sau, khi không còn consumer. Rollback cho từng pha (script down, giữ cấu trúc cũ tới contract). Thời gian chạy ước lượng từ **chạy thử trên bản sao** cỡ dữ liệu thật. **Mức ảnh hưởng hệ thống** bắt buộc (khía cạnh dữ liệu thường từ Cao) |
| 4 | Acceptance 🔒 | Trên bản sao (snapshot, ẩn danh nếu có dữ liệu cá nhân): **đối soát** số lượng từng bảng trước/sau, checksum/tổng theo cột (vd `sum(amount)`, hash theo khoá), mẫu ngẫu nhiên N bản ghi so từng field; chạy 2 lần → lần 2 đổi 0 bản ghi; dừng giữa chừng rồi chạy tiếp → kết quả như chạy một mạch; rollback thử → đối soát về trạng thái cũ; regression từng consumer; thời gian chạy ≤ cửa sổ downtime |
| 5 | Break task | Theo pha (expand → migrate → switch → contract); script migrate, script đối soát và script rollback là Output của task (file trong repo); task thay chỗ dùng đứng trước task contract |
| — | **Checkpoint** | Kế hoạch + acceptance + **kế hoạch chạy thật** (thứ tự môi trường, cửa sổ, sao lưu và cách khôi phục, điều kiện dừng, rollback) → user xác nhận → `freeze` |
| 6–7 | Triển khai, kiểm thử | Agent viết script và chỉ chạy thử trên môi trường **không phải prod** (dev, staging, bản sao); lượt chạy cuối trên bản sao |
| 8 | Chạy thật + release | Mỗi pha × mỗi môi trường thật: điều phối viên trình lệnh + sao lưu + đối soát dự kiến → **user duyệt lần đó** → điều phối viên sao lưu (đã kiểm khôi phục được), chạy, đối soát → ghi một dòng `prod-runs.md`. Đối soát lệch → dừng, không chạy pha tiếp; rollback cũng là một lần chạy (duyệt riêng, một dòng). Xong → `verify --stage done` (kiểm `prod-runs.md`) → `reviewer-done`; `CHANGELOG.md` `### Changed` |

**Chạy trên môi trường thật:** chỉ **điều phối viên** chạy lệnh trên môi trường thật và ghi `prod-runs.md`, ngay sau khi user duyệt **từng lần** (không gộp nhiều lần vào một câu duyệt). Agent chuẩn bị script + chạy thử trên non-prod, không có quyền ghi `prod-runs.md` (hook chặn).

Không làm: chạy trên môi trường thật khi chưa có câu duyệt của lần đó; gộp expand và contract trong một lần triển khai; `DROP`/`TRUNCATE` cùng lần chạy với backfill; migration không rollback được mà không ghi rõ và user duyệt riêng; sửa dữ liệu nguồn trong lúc migrate.

**Review và kế hoạch tổng:** `Pipeline: Migration`. Trước checkpoint: `reviewer` · lăng kính `solution-architect`, `tech-lead`, `qc-manager` (+ `technical-consultant` khi đổi engine/mức Cao; + `ui-ux-engineer` khi đổi UI) rồi `reviewer-plan`; trước khi báo xong: `reviewer-done`. Hạng mục có trong `docs/work-plan.md`; pha contract thường là hạng mục sau.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Migration của bảng "Giao việc theo pipeline".
