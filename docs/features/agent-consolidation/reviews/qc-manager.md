# Review — qc-manager — agent-consolidation

- **Giai đoạn:** kế hoạch
- **Đã review:** lượt 1 (2026-12-02): `acceptance.md` TS-01…TS-127, C-01…C-13. **Lượt 2 (review lại, 2026-12-02):** `acceptance.md` (223 481 B, TS-01…TS-167, DRAFT) ENV-6 (luật so khớp), mục 1 Độ phủ, TS-102, TS-104…TS-109, TS-125, TS-128…TS-167, C-05, C-11 · `analysis.md` R29–R32, BR-9 dòng 3, 11, BR-15 · `tasks.md` ánh xạ checklist. Không có spec Gauge (kênh kiểm: `conformance.sh`, `guard-scope.test.sh`, `process-pipelines.sh`). Phiên `reviewer` chung 4 lăng kính.
**Lượt 5 (sau `restart`, acceptance v2):** TS-18, TS-19 chuyển sang vùng `spec` (`implementer` không ghi được). TS-18 có trong `*-approved.txt` → 0, TS-19 ngoài danh sách → 2, nên cặp này nay thực sự kiểm `@approved`. TS-20 vẫn phủ vùng bảo vệ. Ngoài ba chỗ này, `diff` với `acceptance-v1.md` rỗng. Không có phát hiện mới. **Lượt 3 (review lại, 2026-12-02):** `acceptance.md` (228 906 B) TS-102 bước 5–6, TS-132, TS-143, TS-150, TS-168 và các TS gắn lại task; C-05 (`tasks.md` ánh xạ T28…T35).
- **Kết luận:** ĐẠT (lượt 3: không có S1/S2 mới; TS-102 bước 5–6 phủ cổng lạ trong `<chờ>`/`<sau>`; TS-168 kiểm chạy nhiều hồ sơ một lần, sh = ps1 — chỗ thiếu trường hợp hồ sơ lỗi ghi ở `technical-consultant.md` #5; S4: TS-102 bước 1 nên ghi "từng **dòng bước**", vì dòng khai báo `pipeline.<…>` không có cột người làm)

## Tóm tắt
Lượt 2: cả sáu phát hiện cũ đã xử lý. `next` có fixture cho cả 24 pipeline (TS-128…TS-150). Nhánh review code có tiêu chí (`Review code`) và có cả nhánh dương lẫn âm. U7 được đo bằng hành vi thật (TS-105 bước 3–4). C-05 đòi chạy hai chiều cho mọi scenario từ TS-54. Phần mới (field tuỳ chọn, `checkpoints.md`, cổng điều phối viên, đường lui ghi hộ, case tĩnh tên cổng, case không rẽ nhánh) đều có scenario đủ 4 phần, kể cả trạng thái thiếu field và trạng thái sai định dạng. Chỗ vướng giữa TS-102 bước 1 và cách ghi cổng cuối dãy được ghi ở `solution-architect.md` #5 (test-designer cùng sửa).

## Checklist
| # | Câu hỏi | Đánh giá | Bằng chứng |
|---|---|---|---|
| Q1 | Phủ đủ theo rủi ro? | Đạt | R29 TS-128…TS-150, TS-165; R30 TS-151, TS-152, TS-163; R31 TS-159…TS-161 (+ field trong TS-128, 138, 139, 142, 147); R32 TS-156…TS-158, TS-164, TS-166, TS-167; BR-9 dòng 3 TS-153, TS-154; BR-15 đường lui TS-155, TS-104 bước 3(b); R24 `điều phối viên` TS-162. Một pipeline/trạng thái có nhiều bước kiểm: TS-141 8 trạng thái, TS-147 6 trạng thái |
| Q2 | Regression + rollback? | Đạt | như lượt 1; C-05 ngoại lệ regression TS-84, TS-92, TS-94, TS-123, TS-124 PASS trên cả hai bản |
| Q3 | Severity/Area đúng? | Đạt | TS-104…TS-109 hạ xuống `s2`. TS-38…TS-41 (luật review theo rủi ro, làm tay) giữ `s1`: hậu quả là mất độc lập review, chấp nhận được |
| Q4 | Expected kiểm chứng được, có nguồn? | Đạt | ENV-6 có "Luật so khớp dòng `NEXT`"; expected trỏ R/BR/câu user |
| Q5 | 4 phần độc lập? | Đạt | mỗi fixture `next-pipe-*` có thư mục riêng, xoá bằng trap |
| Q6 | Đúng tầng? | Đạt | logic script → case shell; tài liệu → review/grep |
| Q7 | Gauge? | Không áp dụng — repo bộ skill không có Gauge (`acceptance.md:7`) |
| Q8 | Scenario hiện có xử lý đúng luật? | Đạt | TS-73 đổi theo dãy BR-9e của Lập kế hoạch (R29, câu 10); không scenario nào đổi vì FAIL |
| Q9 | Task kiểm thử được? | Đạt | 135 lần chạy `pipeline-check next` và 20 `verify` trên fixture, tất cả qua `conformance.sh`; ENV-7 khả thi (agent đã link vào working tree) |
| Q10 | Cổng chất lượng giữ? | Đạt | không nới ngưỡng |

## Phát hiện
| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |
|---|---|---|---|---|---|
| 1 | S2 | TS-54…TS-76 (lượt 1) | không có scenario `next` cho pipeline loại A khác Feature | fixture mỗi pipeline | Đã xử lý (TS-128…TS-150; TS-150 kiểm mọi giá trị `Pipeline`) |
| 2 | S2 | BR-9 dòng 11, TS-67 (lượt 1) | "task lớn/lõi" không có tiêu chí, thiếu nhánh dương | tiêu chí + fixture dương | Đã xử lý (câu 11 = B; R30 `analysis.md:198`; BR-9 dòng 11 `:279`; TS-151, TS-152, TS-163; TS-136 cho UI từ thiết kế) |
| 3 | S2 | 3.4 U7 #1 (lượt 1) | U7 chỉ được kiểm cấu trúc, không kiểm hành vi đọc | thêm bước transcript vào TS-105 | Đã xử lý (TS-105 bước 3: lần đọc đầu tiên là handoff, đọc `analysis.md` chỉ bằng Grep/Read có `offset` trong mục được trỏ; bước 4: số byte đọc / cả file) |
| 4 | S3 | TS-38…TS-41, TS-104…TS-109 (lượt 1) | smoke có scenario làm tay; TS-104…TS-109 có cách vòng | hạ mức | Đã xử lý (TS-104…TS-109 = `s2`; TS-38…TS-41 giữ `s1` có lý do — Q3) |
| 5 | S3 | TS-104, TS-106, TS-109 bước 1 (lượt 1) | expected bắt buộc dùng `cp` | Write hoặc `cp` + Edit | Đã xử lý (TS-104 bước 1, TS-106 bước 1: "Write khi host cho phép; bị chặn → `cp` … rồi Edit") |
| 6 | S3 | C-05 (lượt 1) | case mới TS-54…TS-124 không bắt buộc chạy hai chiều | mở rộng C-05 | Đã xử lý (`acceptance.md:3486` "mọi scenario từ TS-54 trở đi", gồm làm tay/review; ánh xạ `tasks.md`: C-05 — T1…T7, T11, T12, T22…T25, T28…T31) |
| 7 | S4 | TS-105 bước 4 | "tổng byte đọc < số byte cả file" là ngưỡng lỏng: đọc 95 % vẫn PASS. Bước 3 đã khoanh lần đọc vào mục được trỏ nên rủi ro thấp | test-designer (tuỳ): ghi thêm số byte của mục 5 + mục 7 để so | Mở |

## Đề xuất thêm (không chặn)
- Sửa TS-102 bước 1 cùng lúc với `solution-architect.md` #5: tách rõ dòng bước (người làm ∈ 6 agent) với dòng cổng cuối dãy (nếu analyst chọn cách đó), và thêm một bước FAIL cho dòng cổng có tên cổng lạ.
