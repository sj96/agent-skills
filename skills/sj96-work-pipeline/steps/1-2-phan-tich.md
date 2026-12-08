# Bước 1–2 — Phân tích, xác định output

> Thuộc skill `sj96-work-pipeline` (khung chung ở `SKILL.md`). Đường dẫn `templates/`, `scripts/`, `pipelines/` tính từ thư mục skill.

## 1. Phân tích

**Tra knowledge 1 lần** theo skill `sj96-shared-knowledge`: grep `index.md` (dùng chung + `docs/knowledge/index.md` của project nếu có) theo tag của task. Ghi lesson khớp vào mục "Lesson áp dụng" trong `analysis.md` — các bước sau (gồm error guessing ở bước 4) dùng mục này, không tra lại. Tra thêm chỉ khi gặp lỗi: 1 lần cho mỗi lỗi mới (fix loop).

Thu thập input từ mọi nguồn user đưa:

| Nguồn | Cách lấy |
|---|---|
| Mô tả của user | Đọc kỹ, tách yêu cầu tường minh và ngầm định |
| Jira | Atlassian/Jira MCP nếu agent đang có — đọc description, acceptance criteria, comment, sub-task, link liên quan |
| Figma | Figma MCP nếu agent đang có — đọc frame, state, luồng màn hình, text/copy |
| File (docx, pdf, md, xlsx, ảnh) | Đọc trực tiếp; file Office dùng script chuyển đổi nếu cần |
| **Code base hiện tại** (việc có code — bắt buộc) | Đầu vào ngang hàng với mô tả yêu cầu: ghi branch/commit; từ yêu cầu tìm **điểm vào** (màn hình, route, endpoint, job) rồi lần theo luồng bằng code index nếu agent có (codegraph `context`/`trace`/`impact`), không thì grep theo symbol/chuỗi hiển thị/route; đọc test đang phủ vùng đó; `git log` của vùng khi cần biết lịch sử. Chỉ đọc vùng yêu cầu chạm tới, không đọc hàng loạt. Kết quả vào `analysis.md` mục 6.0 và dòng **Hiện tại** của 6.1–6.3 |

Nếu không có MCP hoặc MCP chưa đăng nhập → hướng dẫn user kết nối, hoặc nhờ user export/paste nội dung. Không đoán nội dung ticket/design. Không phân tích việc có code khi chưa đọc code base: yêu cầu nói "A", code đang làm "B" — chỉ đọc code mới biết khoảng cách thật và chỗ mâu thuẫn (ghi mục 9 nếu cần PO/user quyết).

Kết quả ghi vào `analysis.md` theo `templates/feature-analysis.md`, phân tích **theo thứ tự**, mỗi tầng dựa trên tầng trước:

**a. Góc nhìn người dùng (User POV, mục 3)** — trước khi nghĩ tới code. Người dùng = bất kỳ ai dùng output (khách hàng, vận hành, dev gọi API, QA chạy test, người đọc tài liệu).
- Ai dùng, trong bối cảnh nào, trên thiết bị/kênh nào, thành thạo tới đâu (3.1).
- Nhu cầu dạng câu chuyện người dùng `U<n>`: "Là <vai trò>, tôi muốn <làm gì>, để <đạt gì>" + **thành công khi** người dùng thấy/làm được gì — đo được, không phải "hệ thống chạy đúng" (3.2).
- **Trải nghiệm hiện tại (3.3)** — người dùng đang **thật sự** làm gì hôm nay, quan sát chứ không tưởng tượng: chạy app trên thiết bị (ARTEMIS), mở trình duyệt, gọi API, đọc log/analytics, ticket, hỏi user; ghi **Quan sát bằng** kèm bằng chứng. Mỗi dòng một **thao tác thật** (bấm, nhập, chọn, cuộn, chờ, đọc, chuyển app…) → thấy gì → trải nghiệm (vướng ở đâu, chờ bao lâu, phải đoán gì). Chưa có tính năng → người dùng đang làm thay bằng cách nào. Sửa lỗi: các bước tái hiện lỗi chính là trải nghiệm hiện tại.
- **Trải nghiệm mong muốn (3.4)** — sau thay đổi người dùng làm gì, thấy gì, cùng mức chi tiết để so với 3.3; mục tiêu đo được (ít bước hơn, chờ ngắn hơn, hiểu ngay không phải hỏi). Mỗi U ít nhất một bước.
- Khi không suôn sẻ: mạng chậm/mất, nhập sai, bấm 2 lần, quay lại giữa chừng, phiên hết hạn, màn hình nhỏ, trợ năng, ngôn ngữ/định dạng — người dùng cần thấy/làm được gì (3.5). Đây là nguồn của edge/error case ở mục 4.
- Script kiểm: 3.3 có Quan sát bằng + ít nhất một bước; mỗi bước đủ thao tác + điều thấy; mỗi U có bước ở 3.4. Việc không có người dùng thao tác ghi `Không áp dụng — <lý do>`.

**b. Luồng + yêu cầu (mục 4–5):** luồng chính/phụ/edge/error; mỗi yêu cầu `R<n>` ghi **Nhu cầu** nó đáp ứng (U-id) hoặc `kỹ thuật` (phi chức năng, hạ tầng). Script kiểm: mọi U có ít nhất một R, mọi R truy về U hoặc `kỹ thuật` — không có yêu cầu "mồ côi", không có nhu cầu bị bỏ sót.

**c. Phân tích theo tầng (mục 6) — việc có code** (Feature, Sửa lỗi, Refactor, Automation); việc không có code ghi `Không áp dụng — <lý do>`. Đầu vào = yêu cầu + code base: mục **6.0** ghi đã đọc code nào (phiên bản, điểm vào, file/symbol + công cụ, test hiện có); mỗi tầng 6.1–6.3 ghi **Hiện tại** (rút từ code, có `file:symbol`) và **Theo yêu cầu** — khoảng cách giữa hai dòng là việc phải làm. Script kiểm đủ các field này.
1. **Kiến trúc (6.1):** tầng/module bị chạm, thành phần mới đặt ở đâu theo `docs/conventions.md`, chiều phụ thuộc có hợp rule ARCH- không, pattern dùng lại.
2. **Hệ thống (6.2):** service/API/DB/queue/cache/bên thứ ba, contract đổi gì, cấu hình/môi trường/flag/migration; phi chức năng — hiệu năng (số đo), bảo mật & quyền, dữ liệu nhạy cảm, chịu lỗi, log/metric.
3. **Logic (6.3):** quy tắc nghiệp vụ `BR-<n>`, trạng thái & chuyển trạng thái, luồng dữ liệu, validation, xử lý lỗi, đồng thời/idempotency, thời gian/làm tròn.

**d. Mức độ ảnh hưởng (mục 7):** sơ bộ ở bước này (module/hệ thống nào bị chạm, người dùng nào ngoài phạm vi bị ảnh hưởng), tìm phụ thuộc chi tiết bằng công cụ ở bước 3.

**e. Output đạt được (mục 8):** kết luận của a→d — lần này giao được gì, người dùng nhận được gì (U-id), đo bằng gì, cái gì **không** đạt được trong lần này và vì sao. Trình bày ở checkpoint bước 2.

Cùng với đó:
- **Hiện trạng vùng có sẵn** (project cũ chưa có tài liệu cho vùng sắp đụng — xem `docs/init-gap-report.md`): hành vi hiện tại rút từ code, test, log, user — ghi trước khi đổi, làm nền cho bảng ảnh hưởng và scenario regression. Chỉ vùng feature chạm tới, không tài liệu hoá cả project. Vùng đó chưa có test → thêm scenario regression cho hành vi hiện tại.
- **Thứ sẽ bị thay thế / không còn dùng** sau feature: code, file, asset, cấu hình, feature flag, dependency, tài liệu — để bước 5 lên kế hoạch xoá, không để rác lại
- **Mâu thuẫn hoặc thiếu sót giữa các nguồn** (vd: Jira nói A, Figma vẽ B)
- **Không tự giả định.** Mọi điều phân tích viết ra phải có trong nguồn (mô tả, Jira, Figma, file, code base). Chỗ nguồn không nói, nói mơ hồ hoặc mâu thuẫn — yêu cầu, expected, dữ liệu, môi trường, hành vi khi lỗi — là **câu hỏi cho user** (mục 12), mỗi câu kèm **2–4 phương án trả lời gợi ý**, phương án khuyến nghị đứng đầu kèm lý do ngắn. Gom câu hỏi lại và **dừng hỏi** (công cụ hỏi có lựa chọn nếu agent có, không thì liệt kê đánh số) — không đi tiếp bằng cách tự chọn. Câu trả lời ghi vào cột Trả lời (kèm ngày); điều đã được user/nguồn xác nhận mới được ghi ở mục 10 Giả định, cột Xác nhận. Script chặn giả định thiếu xác nhận, câu hỏi thiếu đề xuất hoặc chưa có trả lời.

## 2. Xác định output

Trả lời rõ trước khi làm (ghi ở `analysis.md` mục 8):
- Output là gì: markdown, docx, code, test scenario, test script, collection...
- **Ai dùng** output này và họ cần gì từ nó (PO đọc khác dev đọc khác QA chạy) — lấy từ mục 3, không đoán lại
- Định dạng, nơi lưu, tiêu chí "xong" (Definition of Done), cách đo
- Phần **không** đạt được trong lần này và lý do (giới hạn kiến trúc/hệ thống/logic/ảnh hưởng ở mục 6–7)

→ **Checkpoint:** trình bày ngắn cho user xác nhận: nhu cầu người dùng (U), điểm chính của kiến trúc → hệ thống → logic, ảnh hưởng sơ bộ, output đạt được và phần không đạt. Output sai người dùng là lỗi đắt nhất, sửa ở đây rẻ nhất.

### Lựa chọn cách kiểm và dữ liệu cho `next`

**Luật chọn mặc định (field `Kiểm bằng`):** thay đổi/lỗi ở **tầng code** (logic, script, thư viện) → `unit test`; **UI/UX + chức năng người dùng thấy** → `Gauge`. Áp cho bước tái hiện của Sửa lỗi và cột `Agent` của mọi task test (`unit test` → `implementer`; Gauge → pha thiết kế và step implementation do `qc-engineer` (spec trước freeze, step sau freeze)).

**Khi nào điền field nào ở mục 2** (thiếu field mà bước kế cần → `next` trả `analyst` chọn qua cổng `field:<tên>`):

| Field | Pipeline dùng |
|---|---|
| `Kiểm bằng` | Sửa lỗi |
| `Thư mục spike` | Spike |
| `File đích` | Tài liệu, Thiết kế test |
| `Lăng kính` | Review |
| `Khám phá`, `Nguồn scenario` | Automation |

Giá trị hợp lệ: xem comment mục 2 trong `templates/feature-analysis.md`. `verify` chỉ kiểm giá trị khi field đã có — không bắt buộc mọi pipeline.

**Người làm và bàn giao** (bước 1–2 của `analyst`): nhận việc theo dòng `NEXT` của `pipeline-check next <feature>` (brief trích nguyên dòng; việc khác mục "Việc" của agent → trả về). File output chưa có → `cp templates/feature-analysis.md docs/features/<slug>/analysis.md` rồi Edit (không đưa nội dung qua stdin/heredoc). Xong bước → ghi `handoff/1-2-phan-tich.md` theo `templates/handoff.md` (≤ 30 dòng, `Agent: analyst`, chạy lại thì ghi đè): quyết định, file đã ghi, điều agent sau cần biết (trỏ `file:mục`), câu hỏi mở.
