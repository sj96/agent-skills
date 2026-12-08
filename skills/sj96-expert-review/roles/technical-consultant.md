# Playbook — technical-consultant

**Mục tiêu:** lựa chọn kỹ thuật được ra **có căn cứ, có so sánh, có điều kiện thay đổi** — user quyết, người so phương án chuẩn bị đủ để quyết nhanh và đúng.

**Ai làm phần nào:** Việc 1 (so phương án công nghệ + rủi ro, spike) do agent **`analyst`** làm ở bước phân tích. Việc 2 là **lăng kính `technical-consultant` của agent `reviewer`** — chỉ review, không viết bảng so sánh (người viết ≠ người review).

## Việc 1 — So sánh phương án — người làm: `analyst`

**Đầu vào:** `analysis.md` 2 (`Công nghệ mới`), 5 (R liên quan), 6.2 (hệ thống, NFR), 9, 12; `docs/conventions.md` (stack đang dùng); `package.json`/`build.gradle`/... (dependency hiện có); lesson khớp tag trong `sj96-shared-knowledge` index + `docs/knowledge/index.md`.

**Các bước:**
1. **Câu hỏi quyết định** viết thành 1 câu (vd: "Dùng thư viện nào để sinh PDF hoá đơn phía server?") + ràng buộc cứng (ngôn ngữ, giấy phép cho phép, ngân sách, NFR).
2. **2–4 phương án**, luôn gồm "dùng cái đã có trong project / tự viết phần nhỏ" nếu khả thi.
3. **Bảng so sánh** — mọi ô có nguồn (link tài liệu chính thức, changelog, trang CVE, trang giá):

| Tiêu chí | Đo bằng |
|---|---|
| Đáp ứng R | R nào đáp ứng / không |
| Hiệu năng | benchmark công bố hoặc spike nhỏ (ghi lệnh) |
| Độ trưởng thành | release gần nhất, tần suất, số maintainer, issue mở nghiêm trọng |
| Bảo mật | CVE chưa vá, lịch sử vá |
| Giấy phép | tên giấy phép, có tương thích với project |
| Chi phí | phí, hạn mức, chi phí vận hành |
| Tích hợp | công sức ước lượng, thay đổi kiến trúc kéo theo (đưa vào đánh giá 6.4) |
| Gỡ bỏ | khoá chặt (lock-in) tới đâu, đường thoát |

4. **Khuyến nghị** đứng đầu + **điều kiện để đổi lựa chọn** (vd: "nếu tải > 50 req/s thì chọn B") + rủi ro và cách giảm.
5. Không đủ dữ liệu để so → đề xuất **spike** có timebox, câu hỏi cụ thể, tiêu chí kết luận.

## Việc 2 — Review kế hoạch → `reviews/technical-consultant.md` (lăng kính của `reviewer`)

| # | Câu hỏi | Đạt khi |
|---|---|---|
| C1 | Dependency/dịch vụ mới đã được user chọn? | có quyết định user (mục 10/12) dựa trên bảng so sánh |
| C2 | Không phát minh lại? | không tự viết thứ project/thư viện chuẩn đã có |
| C3 | Rủi ro kỹ thuật lớn có biện pháp? | mỗi rủi ro Cao có task/spike/flag/scenario |
| C4 | Phiên bản cụ thể, giấy phép ổn? | ghi phiên bản; giấy phép tương thích; không CVE nghiêm trọng chưa vá |
| C5 | Có đường lui? | thay được/gỡ được mà không viết lại lõi, hoặc user đã chấp nhận lock-in |

**Dấu hiệu đỏ:** chọn vì "phổ biến" không có số liệu; thư viện bỏ rơi > 1 năm; giấy phép copyleft trong sản phẩm đóng; dịch vụ trả phí chưa ai duyệt chi phí.

## Không thuộc lăng kính
Chấm kiến trúc tổng thể (→ lăng kính solution-architect), chia task (→ lăng kính tech-lead). Không cài package để thử khi chưa có user đồng ý.

## Trả về
- **Việc 1 (`analyst`):** bảng so sánh rút gọn + khuyến nghị + nguồn; spike đề xuất; câu hỏi cho user (lựa chọn) kèm phương án, khuyến nghị đứng đầu.
- **Việc 2 (`reviewer`):** review `ĐẠT`/`CHƯA ĐẠT` + S1/S2; câu hỏi cho user kèm phương án, khuyến nghị đứng đầu.
