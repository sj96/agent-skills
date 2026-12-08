# Bước 5 — Break task

> Thuộc skill `sj96-work-pipeline` (khung chung ở `SKILL.md`). Đường dẫn `templates/`, `scripts/`, `pipelines/` tính từ thư mục skill.

## 5. Break task

Ghi vào `tasks.md` theo `templates/task-breakdown.md`: bảng **Tổng quan** + mục **Chi tiết** cho từng task. Task phải đủ cụ thể để một agent khác làm được mà không cần hỏi lại, không cần đọc lại `analysis.md`.

**Mỗi task bắt buộc có** (script `verify --stage plan` kiểm đủ):

| Trường | Yêu cầu |
|---|---|
| Tên | động từ + đối tượng cụ thể ("Tạo API client lấy số dư ví"), không "Xử lý phần data" |
| Mục tiêu | kết quả đạt được, **đo được**, và vì sao cần |
| Scenario | TS-.. task này làm cho PASS, hoặc "nền tảng cho T<n>" |
| Input | task phụ thuộc + artifact cần có trước |
| Output | bảng **từng file**: thao tác (tạo/sửa/xoá), đường dẫn đúng conventions, nội dung cụ thể (hàm/class + signature, field, section tài liệu) |
| Cách làm | 3–7 bước chính |
| Done khi | checklist có **lệnh verify chạy được**, lint, scenario, rule `review` liên quan |
| Ngoài phạm vi | những gì task này không làm |
| Rủi ro / giả định | hoặc "Không có" |
| Kích thước | S (≤ 2 file, ≤ ~150 dòng) hoặc M (≤ 5 file); lớn hơn → tách. **Lượt implementer** (spawn song song): xem mục dưới — thường **chặt hơn** S |
| Agent | cột bảng Tổng quan: `implementer` (code, tài liệu, thiết kế, xoá đã duyệt) · `qc-engineer` (Output là spec/automation) · `điều phối viên` (khi Output thuộc vùng không agent nào ghi: `locked`, `release`, `core`, `approval`…) — `pipeline-check next` giao task theo cột này |
| Review code | cột bảng Tổng quan: `Có` khi task lớn có logic, hoặc chạm module lõi (script kiểm, hook, quyền, vùng `core`), hoặc xoá → `reviewer` lăng kính `tech-lead` review code song song với `verifier`; còn lại `Không` |

**Nguyên tắc chia:**
- Ưu tiên **lát cắt dọc** (một luồng chạy được end-to-end, có scenario PASS) hơn chia theo tầng (làm hết data rồi mới UI) — để kiểm chứng sớm.
- Task nền (interface, model, cấu hình) đứng đầu, chỉ khi task sau thực sự cần.
- Mỗi task kết thúc ở trạng thái build + lint PASS; không task nào để project "gãy" chờ task sau.
- **Hai tầng test trong task:** task có logic mới/sửa logic → Output có file **unit test** + Done khi có lệnh test + coverage PASS (skill `sj96-unit-testing`); scenario acceptance tự động hoá → spec đã có từ bước 4 (đóng băng), task viết **step implementation** tới khi `gauge validate` hết lỗi và scenario PASS (skill `sj96-gauge-automation`).
- Mọi scenario có ít nhất 1 task nhận; mọi file trong Output nằm đúng chỗ theo `conventions.md`.
- Mỗi mục trong "Thứ sẽ bị thay thế / không còn dùng" của `analysis.md` có dòng `xoá` trong Output của một task — không để "xoá sau".
- Mỗi dòng bảng ảnh hưởng có cột Xử lý trỏ tới task cập nhật phụ thuộc (`T<n>`) hoặc scenario regression (`TS-<n>`) có thật — `verify --stage plan` kiểm.
- **Thay rồi mới xoá:** task xoá/đổi tên một thứ đứng **sau** task chuyển mọi chủ đang dùng nó (code, hook, CI, cấu hình, cron) sang bản mới và verify bản mới chạy được (lesson S1).
- Output và Done khi là hợp đồng của task: lúc báo task `done`, đối chiếu từng dòng.

**Một implementer = một việc nhỏ:** mỗi phiên `implementer` chỉ nhận **một** `T<n>` đủ nhỏ để xong nhanh. Muốn làm nhiều việc song song → **nhiều task** trong `tasks.md` (path Output khác nhau) + **nhiều implementer** trong cùng đợt `waves`, không phải một task “bự”.

**Lượt implementer (một lần gọi — vài phút, không “treo” session):**

| Tiêu chí | Khuyến nghị | Vì sao |
|---|---|---|
| File Output | **1 file** / task (file test unit **cùng** module được tính 1 “nhóm”) | agent đọc ít, merge conflict thấp |
| Diff kỳ vọng | ≤ ~80 dòng logic (không tính copy template) | giảm fix loop |
| Done khi | 1–3 lệnh cụ thể; **không** `conformance.sh` / lint toàn repo trong task | lệnh nặng → task `verifier` hoặc điều phối viên chạy ngoài batch |
| Script song song | `.sh` và `.ps1` → **hai task** S (cùng đợt ∥ nếu `waves` cho phép) | C-11 sh↔ps; tránh một agent ôm đôi |
| Case test | sửa `pipeline-check` + case conformance → **tách**: implementer logic → verifier/conformance task | W3/W5: một T ôm cả script + `conformance.sh` quá lớn |
| Review code | task chỉ doc/markdown đơn giản → `Không` | bớt reviewer ∥ trên micro-task |

Một task **M** trong bảng Tổng quan vẫn hợp lệ khi không giao song song; trước freeze, nếu đợt ∥ có ≥2 `implementer` → **tách tiếp** cho đến khi mỗi task trong đợt đạt bảng trên (hoặc ghi ngoại lệ + lý do trong cột ghi chú waves).

**Tách task để triển khai song song (sau khi có bản nháp Tổng quan + Chi tiết):**

- **Ưu tiên tập `Đường dẫn` disjoint:** hai task cùng đợt ∥ chỉ khi `waves` không báo `chung file` — **mặc định 1 file / 1 task** (vd 15 file `pipelines/*.md` → 15 task S, đợt 1 giao tối đa số task `Giao ngay:` cho phép).
- **Hot file** (`pipeline-check.sh`/`.ps1`, `flow.conf`, `conformance.sh`): một task một đợt, hoặc tách case/fixture sang file riêng (`tests/next-pipe-fixtures.sh`, section conformance riêng).
- **`generated/`:** liệt kê từng file Output (ARCH-02); không gộp wildcard `generated/*` — `waves` cần path cụ thể.
- **Phụ thuộc tối thiểu:** chỉ `T<n>` khi artifact thật sự cần; tránh “mọi task tài liệu phụ thuộc T orchestration” nếu chỉ cần nội dung đã merge. Task cùng đợt `Giao ngay:` mong muốn **không** phụ thuộc lẫn nhau — phụ thuộc giả làm `waves` chỉ còn 1 task → 1 implementer.
- **Conformance:** nếu nhiều task cùng sửa `conformance.sh`, cân nhắc task “chỉ test” cuối đợt hoặc case tách section để mở ∥ phần thân.

**Snapshot `waves` (bắt buộc khi ≥ 4 task `implementer`/`qc-engineer`):**

1. Chạy `sh skills/sj96-work-pipeline/scripts/pipeline-check.sh waves docs/features/<slug>` (mọi task triển khai còn `todo`).
2. Điền mục **`## Đợt triển khai (waves)`** trong `tasks.md`: dòng **Tóm tắt** (số đợt khớp `RESULT: PASS (N đợt, …)`), bảng tóm tắt, khối ` ```text ` dán nguyên văn output `waves`.
3. `verify --stage plan` so số đợt trong **Tóm tắt** với lệnh `waves` chạy lại (khi mọi task còn `todo`).

→ Review kế hoạch (chuyên gia ∥ → sửa → rủi ro S2 để lại thì xin user chấp nhận **trước** `reviewer-plan`) → `reviewer-plan` → chạy `verify --stage plan` đến khi PASS ([orchestration.md](../orchestration.md)).
→ **Checkpoint:** trình bày `acceptance.md` + task list cho user. User xác nhận → `freeze` → triển khai. Phản hồi của user làm đổi file kế hoạch → chủ file sửa → `reviewer` soát lại phần đổi (cập nhật `reviewer-plan`) → `verify --stage plan` → `freeze` (`reviewer-plan` cũ hơn file kế hoạch thì `freeze` FAIL).
