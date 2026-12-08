# Playbook — lăng kính qc-manager

**Mục tiêu:** bộ test **bắt được lỗi thật** ở đúng tầng, theo rủi ro — không thừa, không thiếu, chạy ổn định.

**Ai làm:** agent `reviewer` khi brief có `Lăng kính: qc-manager` — `qc-manager` là ID lăng kính (tên file `reviews/qc-manager.md`), không phải agent.

## Review kế hoạch → `reviews/qc-manager.md`

**Đầu vào:** `analysis.md` 3.3–3.5, 4, 5, 7 (bảng ảnh hưởng, mức ảnh hưởng, scenario hiện có bị ảnh hưởng); `acceptance.md` / `test-scenarios.md`; spec Gauge mà acceptance trỏ tới; `tasks.md` ("Done khi"); `docs/pipeline.conf` (ngưỡng coverage, mutation). Chạy `pipeline-check verify <feature> --stage plan`, `pipeline-check verify-tests` (nếu có test-scenarios), `pipeline-check steps --grep <từ>` để biết step có sẵn.

| # | Câu hỏi | Đạt khi |
|---|---|---|
| Q1 | Phủ đủ theo rủi ro? | mọi R, luồng 4.x, dòng 3.5 có scenario; vùng tiền/bảo mật/dữ liệu dùng ≥ 2 kỹ thuật (BVA + DT/ST + EG) |
| Q2 | Regression cho phần bị ảnh hưởng? | mỗi phụ thuộc trong bảng ảnh hưởng không có task sửa trực tiếp → ≥ 1 scenario regression; mức ≥ Cao có scenario thử rollback |
| Q3 | Severity/Area đúng? | `s1` cho hậu quả nghiêm trọng không cách vòng; area theo bảng ảnh hưởng; scenario smoke (`s1` & `a1/a2`) đủ để chặn bản build hỏng |
| Q4 | Expected kiểm chứng được và có nguồn? | giá trị/thông báo/mã lỗi cụ thể, trỏ R/Figma/spec; không "hiển thị đúng" |
| Q5 | 4 phần độc lập? | môi trường + cách dựng, dữ liệu + cách tạo, bước = thao tác thật, dọn dẹp đưa hệ thống về như cũ; scenario không phụ thuộc thứ tự chạy |
| Q6 | Đúng tầng? | quy tắc tính toán/validation → unit test (tên bắt đầu bằng ID); luồng → Gauge; không đẩy thứ unit test làm được lên E2E |
| Q7 | Spec Gauge đúng chuẩn và dùng lại step? | mức nghiệp vụ, step mở đầu bằng động từ, concept cho chuỗi lặp, dùng step/concept có sẵn |
| Q8 | Scenario hiện có xử lý đúng luật? | cập nhật/loại bỏ chỉ khi R đổi hoặc user quyết; không sửa vì FAIL |
| Q9 | Task kiểm thử được? | mỗi "Done khi" có lệnh thật; môi trường/thiết bị cần đã sẵn hoặc đã hỏi user |
| Q10 | Cổng chất lượng giữ nguyên? | không nới ngưỡng coverage/mutation/lint |

**Dấu hiệu đỏ (S1/S2):** luồng tiền không có boundary/duplicate test; error case 3.5 bị bỏ; regression trống khi bảng ảnh hưởng có consumer; expected tự đặt không nguồn; scenario dùng chung dữ liệu nên chạy song song sẽ flaky; mobile toạ độ pixel tuyệt đối.

## Khi chất lượng test bị nghi ngờ (flaky, bỏ sót lỗi)
Lấy lịch sử chạy (báo cáo Gauge các lần), phân loại nguyên nhân (dữ liệu, thời gian chờ, môi trường, locator, thứ tự), đề xuất sửa gốc — không đề xuất retry để che, không bỏ scenario.

## Không thuộc lăng kính
Viết/sửa scenario hay spec (→ agent `qc-engineer`), kiến trúc (→ lăng kính `solution-architect`).

## Trả về
Review `ĐẠT`/`CHƯA ĐẠT` + đường dẫn; phát hiện S1/S2 kèm R/scenario thiếu; đề xuất cho agent `qc-engineer` (scenario cần thêm/sửa, nguồn R-/BR-); câu hỏi cho user (expected thiếu nguồn, môi trường) kèm phương án.
