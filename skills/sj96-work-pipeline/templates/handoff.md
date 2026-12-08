# Handoff — <ID bước hoặc T<n>>
Agent: <agent làm bước — đúng người làm của dòng này trong flow.conf>
Bước: <ID bước theo flow.conf, vd 1-2-phan-tich, T3, verify-T3>
<!-- Tuỳ chọn, mỗi dòng khi đúng trường hợp:
Tạo bù: <agent> <yyyy-mm-dd>  — handoff của bước trước bị thiếu, agent bước sau ghi bù (R19b)
Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)  — host chặn agent cả Write lẫn cp + Edit, điều phối viên ghi hộ (BR-15)
Cả file ≤ 30 dòng; chạy lại bước thì ghi đè. Không chép lại tài liệu — trỏ file:mục để agent sau đọc đúng chỗ. -->

## Quyết định
- <quyết định đã chốt ở bước này + lý do ngắn>

## File đã ghi
- <đường dẫn> — <tạo|sửa>

## Agent sau cần biết
- <điều phải biết> → `<file>:<mục>` (đọc bằng Grep/Read có offset, không đọc cả file)

## Câu hỏi mở
- <câu hỏi chưa có trả lời, ai trả lời> hoặc "Không có"
