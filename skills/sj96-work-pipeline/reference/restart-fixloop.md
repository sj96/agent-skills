# Bắt đầu lại, fix loop, những lỗi không chấp nhận, xoá an toàn

> Thuộc skill `sj96-work-pipeline` (khung chung ở `SKILL.md`). Đường dẫn `templates/`, `scripts/`, `pipelines/` tính từ thư mục skill.

## Scenario không thể đạt → bắt đầu lại từ bước 1

Một scenario được coi là **không thể đạt** khi rà soát (xem fix loop) cho thấy nguyên nhân không nằm ở cách triển khai mà ở chính hợp đồng:
- Scenario mâu thuẫn với requirement khác, với ràng buộc kỹ thuật, hoặc với hệ thống hiện có
- Scenario dựa trên phân tích sai/thiếu (hiểu sai yêu cầu, giả định sai về API/hệ thống)
- Expected result sai, hoặc thiếu scenario cho luồng quan trọng vừa phát hiện

Khi đó **bắt buộc** quay lại bước 1, không sửa `acceptance.md` tại chỗ:
1. Ghi vào `tasks.md` mục "Lịch sử lỗi & rà soát": scenario nào, vì sao không thể đạt, bằng chứng.
2. Báo user lý do bắt đầu lại.
3. Chạy `pipeline-check restart <feature> --reason "<scenario nào, vì sao>"` — script lưu trữ `acceptance.md` → `acceptance-v<n>.md` (read-only) và ghi lịch sử vào `freeze.ini`. Không đổi tên/sửa tay. Acceptance mới viết từ đầu ở `DRAFT`, `Version` tăng lên (script từ chối freeze nếu trùng version cũ).
4. Chạy lại pipeline từ bước 1 với **đầu vào = yêu cầu ban đầu + những gì đã làm như một ví dụ sai**: ghi `analysis.md` mục `## 13. Lần làm trước` (template) — Yêu cầu ban đầu (nguồn gốc, không phải bản đã hiểu sai), Ví dụ sai (acceptance-v<n>, scenario, code/spec/tài liệu đã làm — đường dẫn), Vì sao sai, Điều chỉnh (phân tích mới khác gì). `verify`/`freeze` của acceptance v2+ FAIL nếu thiếu mục này. Phân tích lại, viết acceptance version mới, đi qua đủ các checkpoint, đóng băng lại với hash mới.
5. Code/tài liệu đã làm được tái sử dụng nếu vẫn phù hợp với phân tích mới — bắt đầu lại quy trình, không bắt buộc vứt bỏ output.

**Phát hiện expected/yêu cầu sai ngoài một feature đang làm** (vd: bảo trì suite, đọc lại tài liệu cũ): không sửa tại chỗ. Mở feature mới (pipeline Feature hoặc Sửa lỗi) với `## 13. Lần làm trước` ghi yêu cầu ban đầu + spec/code hiện có như ví dụ sai, rồi đi pipeline bình thường.

---

## Những lỗi user không chấp nhận

### Lỗi logic trong code
Trước khi báo xong, tự trace từng luồng ở bước 1 qua code: input nào → nhánh nào → output gì. Đặc biệt: null/empty, boundary, trạng thái đồng thời, lỗi mạng/timeout, thứ tự async.

### Làm hỏng phần khác vì chỉ nhìn vào thay đổi
Mọi thay đổi lên thứ có sẵn đi qua bảng ảnh hưởng (bước 3), có task hoặc regression xử lý (bước 5), và được kiểm bằng toàn bộ test + lint của project (bước 7). "Chỉ sửa một dòng" vẫn phải tìm ai đang dùng dòng đó.

### Bỏ qua vi phạm có rủi ro
Mọi vi phạm được phân mức S1–S4 trước khi quyết định xử lý. Chỉ S4 (không rủi ro) được bỏ qua. S1 không bao giờ tồn đọng; S2/S3 chưa sửa ngay phải có dòng trong `docs/debt.md` với xử lý và hạn — `pipeline-check lint` kiểm.

### Output không phù hợp người dùng
Luôn quay về câu trả lời ở bước 2. Nếu đang viết mà không chắc ai đọc → dừng hỏi.

### Báo hoàn thành khi chưa pass toàn bộ acceptance
Không bao giờ. Không sửa, xoá, skip, đánh "N/A" scenario để đạt 100%. Không viết test chỉ để pass (assert luôn đúng, mock thay cho chính thứ đang kiểm tra).

### Sửa đi sửa lại không dứt (fix loop)
Mọi lỗi cần > 1 lần sửa đều ghi vào "Lịch sử lỗi & rà soát" trong `tasks.md` ngay khi xảy ra, kể cả các lần sửa thất bại (bộ agent: điều phối viên ghi từ báo cáo của agent — sau `freeze` agent không ghi `tasks.md`). Trước lần sửa đầu tiên, grep hai file `index.md` (dùng chung + project) theo từ khoá triệu chứng — 1 lần cho mỗi lỗi; chỉ mở file lesson chi tiết khi dòng index khớp.

Quy tắc cứng:
1. Lần sửa đầu thất bại → **không** sửa tiếp theo cảm tính. Thu thập bằng chứng: log, reproduce tối thiểu, đọc code liên quan rộng hơn.
2. Viết ra giả thuyết root cause **trước khi** sửa lần 2.
3. **Sau 2 lần sửa cùng một lỗi vẫn fail → dừng sửa, quay lại rà soát từ đầu.** Lỗi cứng đầu thường là triệu chứng của sai ở tầng trên, không phải ở dòng code đang sửa. Rà ngược từng bước, dừng ở bước đầu tiên tìm thấy sai:
   - **Bước 1 — Phân tích:** hiểu sai yêu cầu? thiếu luồng/edge case? giả định sai về hệ thống hiện có (API trả gì, state quản lý thế nào, thư viện hoạt động ra sao)?
   - **Bước 2 — Output:** đang giải đúng bài toán không?
   - **Bước 3 — Cấu trúc base:** kiến trúc, data model, interface, luồng dữ liệu có mâu thuẫn với yêu cầu? có đang chống lại convention/framework thay vì đi theo nó?
   - **Bước 4 — Acceptance:** scenario có đạt được không, hay chính nó sai?
   - **Bước 5 — Break task:** thứ tự/ranh giới task sai làm phần sau dựa trên phần trước chưa đúng?
   - **Bước 6 — Triển khai:** lệch khỏi thiết kế ở đâu?
4. Xử lý theo kết quả rà soát:
   - **Lỗi cục bộ** (thiết kế đúng, sai ở chi tiết) → sửa theo root cause có bằng chứng.
   - **Lỗi thiết kế, scenario vẫn đúng** (sai ở bước 3 hoặc 5) → báo user điểm sai, phạm vi ảnh hưởng, đề xuất thiết kế lại; làm sau khi user đồng ý. `acceptance.md` không đổi.
   - **Scenario không thể đạt** (sai ở bước 1, 2 hoặc 4) → **bắt đầu lại từ bước 1** theo mục trên.
   - **Chưa xác định** → báo user đã loại trừ gì, giả thuyết còn lại, cần thêm thông tin gì. Chưa được báo hoàn thành.
5. Không patch triệu chứng (try/catch nuốt lỗi, hardcode, skip test) để "cho qua".

## Xoá thứ không còn dùng — luật an toàn

Áp dụng cho mọi dòng `xoá` (trong feature lẫn khi dọn định kỳ bằng skill `sj96-housekeeping`):
- **Có bằng chứng** trước khi xoá: công cụ (nhóm lint `unused`) báo không dùng **và** tìm toàn project không còn tham chiếu (tên file, tên symbol, đường dẫn trong cấu hình/CI/hook/tài liệu).
- **Hỏi user trước** với thứ có thể được dùng ngầm: public API/SDK, thứ gọi qua reflection/DI/codegen, resource tham chiếu bằng chuỗi tên, deeplink/route, feature flag, code đang trong A/B test, migration DB.
- Xoá theo nhóm nhỏ, mỗi nhóm build + test + lint PASS rồi mới sang nhóm sau — để revert được từng phần.
- Mọi thứ đã xoá có trong changelog kèm lý do.
