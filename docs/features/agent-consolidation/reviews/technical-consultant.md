# Review — technical-consultant — agent-consolidation

- **Giai đoạn:** kế hoạch
- **Đã review:** lượt 1 (2026-12-02): `analysis.md` 1, 2, 3.3, 6.1, 6.2, 6.4, 7, 12 câu 6 · T4–T7 · TS-77, TS-79, TS-101, TS-104…TS-109. **Lượt 2 (review lại, 2026-12-02):** `analysis.md` (140 697 B) 1, 3.3 U7, 6.2 dòng 234, BR-15, BR-16, R32 · `tasks.md` Rủi ro T3, T8–T12, T23, T28, T29 · `acceptance.md` TS-104, TS-155, C-11 · đếm bằng grep trong `acceptance.md`: 135 lần chạy `pipeline-check next`, 20 lần `verify` trên fixture. Phiên `reviewer` chung 4 lăng kính.
**Lượt 3 (review lại, 2026-12-02):** R15 (`analysis.md:183`), TS-168, `tasks.md` T5, T35 · kích thước hồ sơ 143 747 + 228 906 + 101 597 B ≈ 474 KB.
- **Kết luận:** ĐẠT (lượt 3: #4 đã xử lý; thêm #5 S3)

## Tóm tắt
Lượt 2: ba phát hiện cũ đều đã xử lý. BR-15 có đường lui ghi hộ (câu 13), `verify` kiểm dòng `Ghi hộ:` (TS-155). Rủi ro link working tree đã ghi vào từng task bị ảnh hưởng. Số đo kích thước hồ sơ đã cập nhật. Không có dependency mới. `flow.conf` 24 pipeline vẫn chỉ là dữ liệu. Rủi ro còn lại là thời gian chạy `conformance.sh`: số lần gọi `pipeline-check.ps1` tăng mạnh. Mức S3.

## Checklist
| # | Câu hỏi | Đánh giá | Bằng chứng |
|---|---|---|---|
| C1 | Dependency/dịch vụ mới? | Không áp dụng — `Công nghệ mới: Không` (`analysis.md:24`) |
| C2 | Không phát minh lại? | Đạt | `checkpoints.md` theo mẫu `prod-runs.md` (vùng không agent ghi); cổng/kiểu kiểm là tập cố định như loại vùng trong `scope.conf`; so sh ↔ ps dùng khung có sẵn (`conformance.sh:83`) |
| C3 | Rủi ro lớn có biện pháp? | Đạt (#4) | host chặn: đường lui BR-15 (`analysis.md:329`) + TS-104 bước 3(b), TS-106, TS-155; link working tree: Rủi ro T3, T8–T12, T23; hiệu năng `next`: đọc `flow.conf` một lần (6.2 dòng 234), TS-79 |
| C4 | Phiên bản, giấy phép? | Không áp dụng |
| C5 | Có đường lui? | Đạt | rollback TS-05/TS-06; bản cũ bỏ qua `checkpoints.md`, `handoff/`, cột mới |

## Kiểm cơ chế tạo file (BR-15) — ghi nhận ở phiên này
- Lượt 1 và lượt 2, phiên `reviewer` (subagent Claude Code): Write tạo mới/ghi đè `reviews/*.md` đều thành công, không cần `cp`.

## Phát hiện
| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |
|---|---|---|---|---|---|
| 1 | S3 | BR-15, R23 (lượt 1) | không có đường lui khi host chặn cả `cp` + Edit | thêm nhánh ghi hộ (câu hỏi Q4) | Đã xử lý (câu 13 = A; BR-15 `analysis.md:329` dòng `Ghi hộ: điều phối viên <ngày> (host chặn)`; TS-155; TS-104 bước 3(b)) |
| 2 | S3 | T3, T8…T12, T23 (lượt 1) | bộ skill link vào working tree, agent đang làm W3 đổi ngay | ghi rủi ro + cách làm | Đã xử lý (`tasks.md:175`, `:335`, `:360`, `:386`, `:422`, `:447`, `:749`) |
| 3 | S3 | `analysis.md:15`, `:81` (lượt 1) | số đo 58–68 KB đã cũ | cập nhật | Đã xử lý (`analysis.md:15`, `:81` ghi 101 879 + 130 023 + 62 355 B). Ghi chú: sau lượt sửa này hồ sơ đã là 140 697 + 223 481 + 90 882 B ≈ 455 KB. User đã chọn không giới hạn kích thước (mục 2 Out of scope) |
| 4 | S3 | `acceptance.md` C-11, TS-128…TS-167; `tasks.md` T5, T28, T29 (Done khi: cả bộ `conformance.sh`) | `acceptance.md` có 135 lần chạy `next` và 20 lần `verify` trên fixture, mỗi lần chạy cả bản sh lẫn ps1. Đo ở lượt 1: một lần `pipeline-check.ps1` mất ~2,1 s, sh ~0,5 s → có thể thêm ~5–6 phút mỗi lượt chạy cả bộ (hiện 238 s, analysis 3.3). Bộ này chạy ở Done khi của gần như mọi task (31 task) và ở lượt chạy cuối | implementer: ghi thời gian `conformance.sh` vào `changelog/T5.md`, `T28.md`, `T29.md`; nếu tăng > 5 phút thì gom nhiều fixture `next` vào một tiến trình ps1 (vd `next` nhận nhiều thư mục, hoặc mỗi worker ps chạy cả loạt) — không đổi kỳ vọng scenario | Đã xử lý (lượt 3: R15 `analysis.md:183` — `next` nhận nhiều hồ sơ một lần, conformance gom mọi fixture `next` vào một lần gọi mỗi bản sh/ps1; TS-168; T35 Done khi ghi thời gian chạy cả bộ, `tasks.md:1085`. Đây là thay đổi phạm vi nhỏ, điều phối viên trình ở checkpoint 2) |
| 5 | S3 | `analysis.md:183` (R15 nhiều hồ sơ), TS-168 | Gọi nhiều hồ sơ một lần chưa định nghĩa trường hợp một hồ sơ hỏng (TS-75: hồ sơ không tồn tại → `RESULT next: FAIL`, exit 1): khối đó in gì, `RESULT next:` tổng và exit code là gì, các khối còn lại có vẫn in không. Conformance sẽ gom mọi fixture (gồm `next-missing`, `next-err-1`) vào một lần gọi đúng theo cách này, nên một hồ sơ lỗi có thể làm sai lệch hoặc che kết quả của các fixture khác | analyst: R15 ghi luật, vd khối lỗi in `RESULT next: FAIL <lý do>` trong khối, các khối khác vẫn in, `RESULT` tổng = FAIL + exit 1 khi có khối lỗi. test-designer: TS-168 thêm một bước có hồ sơ không tồn tại ở giữa danh sách | Đã xử lý (lượt 4: R15 `analysis.md:183` "Format khi nhiều hồ sơ" — khối lỗi có `==` + một dòng `FAIL <lý do>`, các khối khác in đủ, `RESULT next: FAIL <k>/<n> hồ sơ lỗi · <m> việc`, exit 1; TS-168 bước 4–5 kiểm cả sh/ps1 và exit code) |

## Đề xuất thêm (không chặn)
- Khi release: thêm lesson về chặn Write của host cho subagent và đường lui BR-15 vào `sj96-shared-knowledge`.
