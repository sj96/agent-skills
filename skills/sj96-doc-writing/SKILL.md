---
name: sj96-doc-writing
description: Viết tài liệu theo người đọc — phân tích/đặc tả nghiệp vụ, tài liệu kỹ thuật (design doc, ADR, runbook, setup), báo cáo (test report, postmortem, tiến độ), hướng dẫn người dùng/quy trình (user guide, SOP). Markdown trong repo là nguồn duy nhất; đăng/xuất sang Confluence, Jira, Word/PDF, Google Docs/trang web từ đó. Dùng khi output của task là tài liệu, hoặc khi cần đăng/cập nhật tài liệu ra nơi khác.
license: MIT
---

# Doc Writing

Tài liệu tốt = **người đọc làm được việc của họ sau khi đọc** (PO quyết định được, dev làm được không phải đoán, người vận hành chạy được từng bước). Viết theo người đọc, không theo người viết.

## Nguồn duy nhất, nhiều nơi đăng
- **Viết bằng Markdown trong repo** (`docs/...`) — version bằng git, review được, agent đọc rẻ, `lint.docs` kiểm được.
- Confluence / Jira / Word / PDF / Google Docs / trang web là **bản đăng** sinh từ file Markdown. Sửa nội dung → sửa Markdown → đăng lại. Không sửa trực tiếp trên bản đăng (sẽ lệch, mất lịch sử).
- Mỗi lần đăng ghi vào `docs/publish.md` (`templates/publish.md`): tài liệu → nơi đăng → link/ID → lần đăng cuối → commit. Đăng lại thì **cập nhật đúng trang cũ**, không tạo trang mới.

## Quy trình (trong khung skill `sj96-work-pipeline`)
1. **Người đọc & mục đích** (bước 2 Xác định output): ai đọc, đọc xong họ cần **làm gì / quyết định gì**, đọc trong bao lâu, họ đã biết gì. Ghi 1 dòng ở đầu tài liệu: `Dành cho: ... — để ...`.
2. **Chọn khung** theo loại tài liệu: `templates/outlines.md` (chỉ đọc mục của loại đang viết). Dựng heading trước khi viết nội dung.
3. **Viết** theo quy tắc văn phong dưới đây; mọi khẳng định quan trọng có nguồn (link Jira, `analysis.md`, bằng chứng test, commit).
4. **Kiểm:**
   - Máy: `pipeline-check lint` (markdownlint, link hỏng — nhóm `docs`, `links` của `pipeline.conf`).
   - Người đọc: scenario loại `review` trong `acceptance.md` viết từ góc nhìn người đọc (vd: "PO đọc mục Quy tắc nghiệp vụ trả lời được 3 câu hỏi X/Y/Z mà không cần hỏi dev").
5. **Đăng** (nếu có nơi đăng) theo mục dưới, cập nhật `docs/publish.md`.

## Văn phong
- **Ngôn ngữ:** tiếng Việt có dấu; thuật ngữ kỹ thuật, tên API/field/màn hình giữ nguyên; thuật ngữ nghiệp vụ dùng đúng bảng thuật ngữ trong `docs/conventions.md` (một khái niệm = một từ).
- **Kết luận trước** cho người đọc quản lý/nghiệp vụ: 3–5 dòng đầu trả lời "chuyện gì, nên làm gì, cần ai quyết gì".
- **Bảng thay đoạn văn** khi so sánh, liệt kê thuộc tính, quy tắc có điều kiện. Danh sách đánh số cho các bước theo thứ tự.
- **Cụ thể, đo được:** số kèm đơn vị, ngày dạng `YYYY-MM-DD`, tên người/nhóm chịu trách nhiệm, không "sớm", "nhiều", "một số".
- **Mỗi đoạn một ý**, câu ngắn; viết tắt giải thích ở lần đầu; không câu đệm, không nhắc lại tiêu đề.
- **Sơ đồ** bằng Mermaid trong Markdown khi luồng/trạng thái/kiến trúc khó diễn bằng chữ. Bản đăng không render được Mermaid → xuất ảnh (mermaid-cli nếu máy có) hoặc giữ bảng mô tả tương đương.
- **Theo người đọc:**

| Người đọc | Cần | Tránh |
|---|---|---|
| PO / nghiệp vụ | luồng, quy tắc nghiệp vụ, màn hình, quyết định cần đưa ra | chi tiết code, thuật ngữ kỹ thuật không giải thích |
| Dev | hành vi chính xác, edge case, contract, ràng buộc, lý do thiết kế | mô tả mơ hồ ("xử lý phù hợp") |
| QA | quy tắc kiểm chứng được, dữ liệu, trạng thái, mã lỗi | yêu cầu không có expected rõ |
| Quản lý | kết luận, rủi ro, chi phí/thời gian, quyết định cần duyệt | chi tiết triển khai |
| Người dùng / vận hành | các bước làm theo được, kết quả mong đợi mỗi bước, cách xử lý khi lỗi | lý thuyết, lịch sử thiết kế |

## Đăng / xuất

| Nơi | Cách | Ghi chú |
|---|---|---|
| **Confluence** | Atlassian MCP nếu agent đang có (tạo/cập nhật trang theo page ID trong `publish.md`); không có → xuất nội dung để user dán | Kiểm hiển thị sau khi đăng (bảng, code block, sơ đồ) |
| **Jira** | Atlassian MCP: cập nhật description / thêm comment vào issue; không có → xuất nội dung để dán | Nội dung dài → đăng Confluence, Jira chỉ để link + tóm tắt |
| **Word (.docx) / PDF** | `pandoc` nếu máy có (`pandoc in.md -o out.docx`, có reference-doc của team thì dùng `--reference-doc`); PDF từ docx hoặc qua trình duyệt | Không có pandoc → hỏi user trước khi cài, hoặc phương án khác user chọn |
| **Google Docs** | connector Google Docs nếu agent có và đã kết nối; không có → xuất .docx để user tải lên | |
| **Trang web chia sẻ** | Claude Code: Artifact (trang riêng tư, user tự chia sẻ); agent khác: xuất HTML | Không đưa dữ liệu nội bộ nhạy cảm lên trang chia sẻ khi user chưa đồng ý |

Đăng ra ngoài repo là thao tác **người khác nhìn thấy** → xác nhận với user nơi đăng (space/page/issue) ở lần đầu; lần sau cập nhật đúng trang đã ghi trong `publish.md`.

## Riêng từng loại
- **Postmortem:** không đổ lỗi cá nhân; nguyên nhân gốc có bằng chứng; mỗi hành động phòng ngừa có người phụ trách + hạn (ghi `docs/debt.md` nếu là nợ kỹ thuật); bài học dùng lại được → skill `sj96-shared-knowledge`.
- **Test report:** số liệu từ kết quả thật (`tasks.md` Kết quả acceptance, báo cáo junit), lỗi theo mức S1–S4, khuyến nghị go/no-go có lý do.
- **ADR:** một quyết định một file `docs/adr/NNNN-<slug>.md`, không sửa ADR đã chấp nhận — quyết định mới thay thế thì viết ADR mới và đánh dấu ADR cũ "Superseded by".
- **Runbook / setup / SOP:** mỗi bước có lệnh hoặc thao tác cụ thể + kết quả mong đợi để biết đã đúng; có mục "Khi lỗi"; thử làm theo từ đầu trên môi trường sạch trước khi báo xong (nếu làm được).
