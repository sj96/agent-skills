# Pipeline: Tài liệu

Dùng khi output là tài liệu (đặc tả, design doc, ADR, runbook, báo cáo, user guide, SOP). Chi tiết viết: skill `sj96-doc-writing`.
Tài liệu nằm ở đích của nó (`docs/...`); hồ sơ làm việc ở `docs/features/doc-<slug>/` — cùng bộ file, cùng `pipeline-check` như Feature.

| # | Bước | Khác Feature ở đâu |
|---|---|---|
| 1 | Phân tích | Người dùng (mục 3) = **người đọc**: vai trò, họ đọc để làm/quyết định gì (U-id); 3.3 = hôm nay họ tìm thông tin này thế nào (hỏi ai, mở tài liệu nào, mất bao lâu); 3.4 = đọc tài liệu mới họ làm gì, thấy câu trả lời ở đâu; nguồn (Jira, Confluence, code, phỏng vấn user); R-id = câu hỏi người đọc phải trả lời được / quyết định họ phải đưa ra; mục 6 ghi `Không áp dụng — output là tài liệu` |
| 2 | Output | **Người đọc + đọc xong họ làm được gì** (skill `sj96-doc-writing`), định dạng, nơi đăng → **checkpoint** |
| 3 | Cấu trúc base | Dàn ý heading theo `sj96-doc-writing/templates/outlines.md` → **checkpoint ngắn** (dàn ý đúng chưa) |
| 4 | Acceptance 🔒 | `qc-engineer` viết; scenario loại `review`, viết từ góc nhìn người đọc ("PO đọc mục 3 trả lời được X, Y không cần hỏi dev"); mỗi khẳng định quan trọng có nguồn; lint `docs`, `links` |
| 5 | Break task | Theo mục/chương |
| — | **Checkpoint** | Acceptance + task → user xác nhận → `freeze` |
| 6 | Viết | Theo văn phong `sj96-doc-writing` |
| 7 | Kiểm | `pipeline-check lint` (markdownlint, link); tự soát theo scenario review; runbook/SOP: làm theo từng bước trên môi trường sạch nếu làm được |
| 8 | Đăng | Theo `sj96-doc-writing` mục Đăng — xác nhận nơi đăng với user ở lần đầu, cập nhật `docs/publish.md` |

**Review:** trước checkpoint kế hoạch: `reviewer-plan` (script bắt buộc với mọi pipeline có acceptance); trước khi đăng/báo xong: `reviewer-done` — `reviewer` soát tài liệu có trả lời đúng câu hỏi của người đọc (mục 3). Tài liệu kiến trúc/ADR: **khuyến nghị** thêm `reviewer` · lăng kính `solution-architect` (script không bắt buộc). Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Tài liệu của bảng "Giao việc theo pipeline".
