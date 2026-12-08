# Pipeline: Sửa dữ liệu

Dùng khi dữ liệu **đã lưu** trên môi trường thật bị sai (do lỗi code, nhập sai, import/đồng bộ hỏng) và phải sửa — cấu trúc giữ nguyên.

| Không dùng khi | Dùng |
|---|---|
| code vẫn đang sinh dữ liệu sai | Sửa lỗi (chặn tái diễn) — trước hoặc song song, hạng mục riêng `bug-` |
| đổi schema/chuyển dữ liệu sang cấu trúc mới | Migration |
| dữ liệu test/môi trường dev | không cần pipeline (dựng lại dữ liệu test) |

Hồ sơ: `docs/features/data-<slug>/` — cùng bộ file, cùng `pipeline-check` như Feature; `analysis.md` mục 2 ghi `Pipeline: Sửa dữ liệu`; thêm `prod-runs.md` (template `templates/prod-runs.md`).

| # | Bước | Khác Feature ở đâu |
|---|---|---|
| 1 | Phân tích | **Định nghĩa "bản ghi sai" bằng truy vấn** (điều kiện chính xác), **đếm** (tổng, theo ngày/loại), mẫu; **giá trị đúng** lấy từ đâu (log, hệ thống đối tác, quy tắc BR-) — không có nguồn → hỏi user; ai bị ảnh hưởng (mục 3). **Root cause** có bằng chứng → đã chặn chưa: chưa → `analyst` thêm hạng mục pipeline Sửa lỗi vào `docs/work-plan.md`; sửa dữ liệu khi lỗi còn sinh dữ liệu sai thì số đếm tăng lại (chỉ làm trước khi user quyết, ghi lý do) |
| 2 | Output | N bản ghi sửa; truy vấn "sai" về 0; dữ liệu ngoài điều kiện không đổi |
| 3 | Cấu trúc + ảnh hưởng | Script (SQL/job) **idempotent**, theo lô, trong transaction; **chế độ dry-run** (chỉ đọc: in số bản ghi sẽ đổi + mẫu trước/sau); **sao lưu** các bản ghi bị đổi trước khi ghi (bảng backup/export có thời điểm); script **rollback** từ bản sao lưu; audit (ai, khi nào, lý do); tác động phụ (event, email, sổ cái, cache, đồng bộ đối tác) — tắt hoặc chủ đích. **Mức ảnh hưởng hệ thống** bắt buộc (dữ liệu, tiền) |
| 4 | Acceptance 🔒 | Trên bản sao: số đếm dry-run = số đếm phân tích; sau khi chạy truy vấn "sai" trả 0; tổng/checksum đúng kỳ vọng; bản ghi ngoài điều kiện không đổi (checksum trước = sau); chạy lần 2 đổi 0 bản ghi; rollback khôi phục đúng từng field |
| 5 | Break task | Script sửa + dry-run, script đối soát, script rollback — mỗi script là Output (file trong repo) |
| — | **Checkpoint** | Root cause + số đếm + acceptance + task + **kế hoạch chạy thật** (sao lưu, lô, giờ chạy, điều kiện dừng, rollback) → user xác nhận → `freeze` |
| 6–7 | Triển khai, kiểm thử | Agent viết script, chỉ chạy trên môi trường **không phải prod** (bản sao); lượt chạy cuối trên bản sao |
| 8 | Chạy thật + release | Trên môi trường thật, mỗi lần một câu duyệt, một dòng `prod-runs.md`: (1) dry-run → trình số đếm + mẫu; (2) sao lưu + chạy ghi; (3) đối soát. Điều phối viên trình → **user duyệt lần đó** → điều phối viên chạy → ghi kết quả + đối soát. Số đếm dry-run lệch phân tích → dừng, quay lại bước 1. Xong → `verify --stage done` (kiểm `prod-runs.md`) → `reviewer-done` |

**Chạy trên môi trường thật:** chỉ **điều phối viên** chạy lệnh trên môi trường thật và ghi `prod-runs.md`, ngay sau khi user duyệt **từng lần**. Agent chuẩn bị script + chạy thử trên non-prod, không ghi `prod-runs.md` (hook chặn).

Không làm: `UPDATE`/`DELETE` không có `WHERE` đã kiểm bằng số đếm; sửa tay từng bản ghi trên console; xoá thay vì sửa khi chưa có câu duyệt; chạy ghi khi chưa có sao lưu; bỏ đối soát vì "số đếm đã khớp ở dry-run".

**Review và kế hoạch tổng:** `Pipeline: Sửa dữ liệu`. Trước checkpoint: `reviewer` · lăng kính `tech-lead`, `qc-manager` (+ `solution-architect`, `technical-consultant` khi mức ảnh hưởng Cao trở lên) rồi `reviewer-plan`; trước khi báo xong: `reviewer-done`. Hạng mục có trong `docs/work-plan.md`, kèm hạng mục Sửa lỗi chặn tái diễn.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Sửa dữ liệu của bảng "Giao việc theo pipeline".
