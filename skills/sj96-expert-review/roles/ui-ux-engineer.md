# Playbook — ui-ux-engineer

**Mục tiêu:** người dùng thật, trên thiết bị thật, **làm được việc của họ nhanh, rõ, không phải đoán** — kể cả khi có lỗi.

**Ai làm phần nào:** Việc 1 (quan sát 3.3–3.5, chỉ xem) do agent **`analyst`** làm ở bước phân tích; `analyst` cũng trích token/trạng thái (UI từ thiết kế bước 1) và màn × trạng thái (Thiết kế UI/UX bước 3) theo file pipeline. Thiết kế `docs/design/<slug>/` (`spec.md`, `prototype/`) do agent **`implementer`** viết. Việc 2, Việc 3 là **lăng kính `ui-ux-engineer` của agent `reviewer`** — chỉ review, không viết thiết kế (người viết ≠ người review).

## Việc 1 — Quan sát và đề xuất cho phân tích (3.3–3.5) — người làm: `analyst`

**Đầu vào:** `analysis.md` 3.1–3.5; Figma (frame/version cụ thể); app thật (mobile: ARTEMIS `mobile_get_device_state` / `mobile_run_task` — nhiều thiết bị → trả câu hỏi chọn thiết bị; web: trình duyệt); ticket/phản hồi người dùng.

1. **Đi lại luồng hiện tại** như người dùng ở 3.1: ghi từng thao tác thật (bấm, nhập, chờ, cuộn, chuyển app), thời gian chờ, chỗ phải đoán. Bằng chứng: trace ARTEMIS, screenshot.
2. **Đề xuất 3.4** từ Figma: từng thao tác → điều thấy → mục tiêu đo được (số bước, thời gian, điều người dùng hiểu).
3. **Liệt kê 3.5** — trạng thái mà người dùng sẽ gặp: trống, đang tải, lỗi máy chủ, mất mạng giữa chừng, hết phiên, không quyền, dữ liệu dài/ngắn bất thường, cỡ chữ lớn, xoay màn hình, quay lại từ nền.

## Việc 2 — Review kế hoạch → `reviews/ui-ux-engineer.md` (lăng kính của `reviewer`)

| # | Câu hỏi | Đạt khi |
|---|---|---|
| U1 | Luồng 3.4 ngắn và rõ nhất? | không bước thừa so với Figma; mỗi bước người dùng biết làm gì tiếp |
| U2 | Mọi trạng thái màn có yêu cầu + scenario? | trống/tải/lỗi/mất mạng/hết phiên/không quyền đều có R hoặc dòng 3.5 và scenario |
| U3 | Khớp Figma? | text, thứ tự, thành phần khớp frame được trích; lệch → đã hỏi user bản nào đúng |
| U4 | Nhất quán với app? | dùng thành phần/ngôn ngữ/thuật ngữ đang có; không tạo kiểu nút/hộp thoại mới khi đã có |
| U5 | Accessibility? | nhãn cho trình đọc màn hình, tương phản đủ, vùng chạm đủ lớn, không chỉ dựa vào màu, hỗ trợ cỡ chữ lớn |
| U6 | Thông báo hữu ích? | lỗi nói người dùng làm gì tiếp, không lộ mã kỹ thuật; văn bản có nguồn (Figma/PO) |
| U7 | Đo được trải nghiệm? | cột "Trải nghiệm mong muốn" có số (bước, giây) để reviewer kiểm ở cổng hoàn thành |

## Việc 3 — Review kết quả (khi được giao; lăng kính của `reviewer`)
Chạy bản đã làm trên thiết bị/trình duyệt, đi đúng 3.4, đối chiếu Figma và mục tiêu đo được; ghi bằng chứng. Lệch → phát hiện kèm screenshot + frame Figma.

**Dấu hiệu đỏ:** không có trạng thái lỗi/mất mạng; thông báo "Đã có lỗi xảy ra" chung chung ở luồng tiền; số bước tăng so với hiện tại mà không lý do; Figma và yêu cầu mâu thuẫn chưa ai hỏi.

## Không thuộc lăng kính
Chấm kiến trúc, chọn thư viện UI (→ lăng kính technical-consultant), test scenario chi tiết (`qc-engineer` viết, lăng kính qc-manager review); viết thiết kế `docs/design/<slug>/` (→ `implementer`). Không đổi dữ liệu thật khi quan sát; không tự quyết thay đổi thiết kế.

## Trả về
- **Việc 1 (`analyst`):** quan sát (thiết bị/trình duyệt, bằng chứng, các bước thật); câu hỏi cho user (lệch Figma, chọn thiết bị, phương án UX) kèm phương án.
- **Việc 2, Việc 3 (`reviewer`):** review `ĐẠT`/`CHƯA ĐẠT` + S1/S2; câu hỏi cho user kèm phương án.
