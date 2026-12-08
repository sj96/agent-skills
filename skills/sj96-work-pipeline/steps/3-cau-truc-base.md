# Bước 3 — Xác định cấu trúc base

> Thuộc skill `sj96-work-pipeline` (khung chung ở `SKILL.md`). Đường dẫn `templates/`, `scripts/`, `pipelines/` tính từ thư mục skill.

## 3. Xác định cấu trúc base

**Người làm:** sau checkpoint 1, `analyst` làm **một lượt** cả mục 6.4 (+ ADR khi `Cần điều chỉnh`) lẫn phần ảnh hưởng (bảng ảnh hưởng, mức độ ảnh hưởng hệ thống, scenario hiện có bị ảnh hưởng — đầu vào bắt buộc của acceptance bước 4, nên `qc-engineer` chỉ bắt đầu khi bước này xong). Nhận việc theo dòng `NEXT` của `pipeline-check next <feature>` (brief trích nguyên dòng). Thiết kế cụ thể theo kết luận 6.4 làm khi 6.4 đã có (cùng lượt break task). ADR viết ở bước này là file kế hoạch — không ghi changelog của feature. File output đã có (`analysis.md`) → Edit; file mới → tạo bằng Write hoặc `cp <template> <output>` rồi Edit, không đưa nội dung qua stdin/heredoc. Lăng kính `solution-architect` chỉ là việc review của `reviewer` ở bước review kế hoạch.

**Bàn giao:** xong bước → `analyst` ghi `handoff/3-cau-truc-base.md` theo `templates/handoff.md` (≤ 30 dòng, chạy lại thì ghi đè): kết luận 6.4, mức tổng, file đã ghi, điều `qc-engineer` cần biết (trỏ `analysis.md:7`), câu hỏi mở.

- Đối chiếu thiết kế với mục "Lesson áp dụng" trong `analysis.md`.
- **Quy ước** (kiến trúc chuẩn, thư mục, naming) **lấy từ `docs/conventions.md`** (chỉ đọc mục liên quan): đặt file theo bảng "Đặt code mới ở đâu", tuân chiều phụ thuộc ở mục Kiến trúc — không suy convention từ code. **Hiện trạng** của vùng sẽ đụng thì lấy từ code base (đã đọc ở bước 1, mục 6 "Hiện tại"); đọc thêm chỉ khi thiết kế cần chi tiết chưa có.
- Code: chỉ đọc code cần cho thiết kế (module tái sử dụng được, interface sẽ gọi — dùng code index/codegraph nếu agent có). Biến mục 6 (kiến trúc → hệ thống → logic) thành thiết kế cụ thể: cấu trúc file/module, interface, data model. Thiết kế cần thứ conventions chưa quy định → ghi "Phát sinh", đề xuất user bổ sung conventions.
- Tài liệu: dựng khung mục lục/heading trước khi viết nội dung.
- **Đánh giá kiến trúc tổng thể trước khi thiết kế** (`analysis.md` mục 6.4, agent `analyst`; bắt buộc với Feature/Refactor, script kiểm): kiến trúc hiện có chứa được thay đổi này **và** hướng mở rộng đã biết không — 6 tiêu chí (ranh giới module, phụ thuộc, dữ liệu, mở rộng, hiệu năng, vận hành) có bằng chứng từ code. **Không nhồi thay đổi vào kiến trúc thiếu ổn định**:
  - **Phù hợp** → thiết kế trong kiến trúc hiện có.
  - **Cần điều chỉnh** → ADR `docs/adr/<số>-<tên>.md` + task điều chỉnh **đứng đầu** bảng Tổng quan (sửa nền trước, xây tính năng sau); user duyệt ở checkpoint 2.
  - **Cần thiết kế lại** → feature refactor tiền đề (pipeline Refactor) làm trước; feature này chờ (`Feature tiền đề:` — script chặn tới khi tiền đề xong).
  - Chọn mức thay đổi nhỏ nhất đủ chứa yêu cầu + hướng mở rộng đã biết; không thiết kế cho nhu cầu tưởng tượng.
- Test: xác định framework, cấu trúc thư mục, cách tổ chức test data.
- **Phân tích ảnh hưởng** — bắt buộc khi thiết kế đụng tới bất cứ thứ gì có sẵn. Với mỗi thứ sẽ sửa/xoá/đổi hành vi (hàm, class, API, schema, cấu hình, file, asset, luồng), **tìm mọi chỗ phụ thuộc bằng công cụ, không đoán**:
  - code: code index nếu agent có (codegraph `impact`/`callers`), tìm toàn repo theo tên symbol, kiểm tra kiểu (`lint.types`) sau khi đổi signature;
  - ngoài code: đường dẫn/tên trong cấu hình, CI, hook, script, cron, tài liệu, test, i18n, analytics event;
  - ngoài repo: consumer của API/contract (app khác, đối tác), dữ liệu đã lưu (schema, cache, local storage), deeplink, phiên bản app cũ còn chạy.
  
  Ghi vào bảng ảnh hưởng ở `analysis.md` mục 7: thay đổi → phụ thuộc → bằng chứng tìm (lệnh/kết quả) → xử lý. Thứ chỉ "có thể" bị ảnh hưởng mà không chứng minh được là không → vẫn ghi, xử lý bằng scenario regression.

  **Mức độ ảnh hưởng hệ thống** (`analysis.md` mục 7, bảng con — bắt buộc cho sửa lỗi `bug-*` và refactor `refactor-*`, script kiểm): đánh giá rủi ro của chính thay đổi trên 7 khía cạnh — phạm vi hệ thống, người dùng, dữ liệu, tiền/bảo mật, tương thích, hiệu năng, vận hành & rollback — mỗi khía cạnh một mức (Thấp / Trung bình / Cao / Nghiêm trọng) có căn cứ; **mức tổng** = mức cao nhất. Từ **Cao**: ghi biện pháp (flag/canary, kế hoạch rollback đã thử, theo dõi sau triển khai), acceptance có scenario thử rollback + regression từng consumer, biện pháp thành task. **Nghiêm trọng**: user duyệt riêng ở checkpoint, triển khai từng bước. Mức tổng nêu rõ trong checkpoint và tóm tắt release.

  **Scenario hiện có bị ảnh hưởng** (`analysis.md` mục 7, bảng con): tìm scenario có sẵn của vùng thay đổi (grep R-id/tên tính năng trong `test-scenarios.md`, thư mục `specs/<nhóm>/<tính năng>/`, `pipeline-check steps --grep`) và quyết định từng cái: giữ / cập nhật / loại bỏ / gộp-tách. Cập nhật hay loại bỏ chỉ khi requirement đổi hoặc user quyết định, ghi rõ lý do. **Không bao giờ sửa/xoá scenario vì nó chạy không PASS**: scenario FAIL thì sửa code hoặc automation; expected sai thật thì quay về bước phân tích. Lint changelog chặn dòng `sửa`/`xoá` `.spec`/`.cpt`/`test-scenarios.md` không có R-/BR-/`user` ở cột Vì sao.
