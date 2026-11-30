# pipeline-check — các lệnh

> Thuộc skill `sj96-work-pipeline` (khung chung ở `SKILL.md`). Đường dẫn `templates/`, `scripts/`, `pipelines/` tính từ thư mục skill.

| Lệnh | Kiểm gì | Dùng ở |
|---|---|---|
| `verify <feature> --stage plan` | analysis đủ mục (gồm mục 2 Pipeline/UI/công nghệ, 6.4 kiến trúc), mọi R có acceptance criteria, câu hỏi mở đã trả lời; mọi R/luồng có scenario; mỗi scenario đủ trường + bước; mọi scenario có task nhận; mỗi task đủ trường; task điều chỉnh kiến trúc đứng đầu; feature tiền đề đã xong; review bắt buộc `ĐẠT`, không S1/S2 mở, `reviewer-plan` mới nhất; có hạng mục trong `docs/work-plan.md`; không còn placeholder | cuối bước 5, trước checkpoint |
| `freeze <feature>` | chạy `verify plan`, rồi đóng băng acceptance + lint config (hash vào `freeze.ini`, read-only) | sau khi user xác nhận |
| `fix --project <dir>` | chạy các lệnh tự sửa `fix.*` của project: format, sắp xếp/xoá import thừa, thêm import thiếu (nếu stack có công cụ) | trước `lint`, sau mỗi lần sửa code |
| `lint --project <dir>` | toàn bộ lint của project (`docs/pipeline.conf`), gồm unit test + coverage + `gauge validate` + quy tắc spec Gauge (tag `ts-<n>`, tag `[a-z0-9-]`, step/concept mở đầu bằng động từ viết thường, chuỗi step lặp → concept) | sau `fix`, sau mỗi task, lượt chạy cuối |
| `run <nhóm> --project <dir>` | chạy nhóm lệnh `<nhóm>.*` không nằm trong lint: `e2e` (Gauge), `mutation` | kiểm thử automation; trước Release nếu đụng module lõi |
| `steps --project <dir> [--grep <từ>] [--unused]` | danh mục step implementation + concept Gauge đã có (kèm `file:dòng`) — kho tri thức để dùng lại; `--unused`: step/concept không spec nào dùng (bỏ qua thư viện `core_*`) | trước khi viết spec/step/concept mới; bằng chứng khi xoá |
| `verify-tests <file> [--analysis ...]` | tài liệu test scenario (skill `sj96-test-design`): độ phủ, field, bước; scenario `gauge` trỏ đúng scenario | khi output là test scenario |
| `verify <feature> --stage done` | thêm: `reviews/reviewer-done.md` `ĐẠT` và mới hơn mọi file đã đổi; không còn `changelog/<task>.md` chưa gộp, changelog khớp kế hoạch task và ổ đĩa, hash acceptance + lint config + spec/concept Gauge khớp, 100% scenario + checklist PASS có bằng chứng, scenario `gauge` PASS trong báo cáo JSON của Gauge (`e2e.report`, mặc định `reports/json-report/result.json`) và báo cáo mới hơn mọi file đã đổi, mọi task done | trước khi báo hoàn thành |
| `restart <feature> --reason "..."` | lưu trữ acceptance hiện tại thành `acceptance-v<n>.md` (read-only), ghi lịch sử vào `freeze.ini`; chỉ giữ 1 bản cũ gần nhất, bản cũ hơn thu gọn thành tóm tắt | khi scenario không thể đạt |
| `cleanup <feature>` | sau khi done: tóm tắt + xoá mọi `acceptance-v<n>.md` | bước Release |
| `waves <feature>` | xếp task chưa xong thành đợt chạy song song: phụ thuộc đã `done`/ở đợt trước, không chung file trong bảng Output; task `doing` giữ file ở đợt 1, task `blocked` và task chờ nó liệt kê riêng; in "Giao ngay"; phụ thuộc vòng → FAIL | bước 6, mỗi khi một task xong |
| `merge-changelog <feature>` | gộp `changelog/<task>.md` (agent ghi riêng khi chạy song song) vào `changelog.md`, xoá file đã gộp | trước lượt chạy cuối (`verify --stage done` FAIL nếu còn file chưa gộp) |
| `lessons <knowledge-dir>` | index ≤ 60 dòng, tag đúng vocabulary, file chi tiết tồn tại và ngắn | khi ghi lesson |
