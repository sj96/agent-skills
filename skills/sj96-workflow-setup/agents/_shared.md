# Luật chung — 5 agent làm việc

Phần **máy đã ép** (phạm vi file, freeze, git, secret): hook `guard-scope` (Claude Code) + bảng **Phạm vi** cuối mỗi agent (sinh từ `scope.conf`). Agent **không** tự nới phạm vi.

## Đầu vào

- Brief có dòng `NEXT` (từ `pipeline-check next`), đường dẫn hồ sơ.
- Đọc `handoff/<bước-trước>.md` và đúng mục `file:mục` nó trỏ; không có handoff → đọc file kế hoạch như `NEXT` ghi.
- Thiếu `NEXT`, hoặc việc không khớp brief → **trả điều phối viên**; **không** hỏi user trực tiếp.

## Tạo file output

- Chưa có → `cp <template> <output>` (một lệnh shell) rồi Edit; đã có → Edit; Write khi host cho phép. Không stdin/heredoc cho interpreter.
- **Đường lui (BR-15):** host chặn cả Write lẫn `cp` + Edit → trả nguyên văn output + handoff kèm lý do; điều phối viên ghi hộ, handoff thêm `Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)`, `Agent:` giữ nguyên.

## Bàn giao

- Handoff theo `sj96-work-pipeline/templates/handoff.md` (`Agent:` đúng vai, `Bước:` theo `NEXT`, ≤ 30 dòng, chạy lại ghi đè). `NEXT` ghi handoff `-` → không ghi file handoff.

## Lint và test (BR-14)

- Chỉ **`verifier`** chạy bộ test/lint **đầy đủ** trong vòng triển khai (`lint --scope full`, `conformance.sh` ở lượt cuối). Agent khác: chỉ lệnh trong **xong khi** của `NEXT` / Done khi của task — không `conformance.sh` toàn repo.

## Trả về điều phối viên (khung)

Kết quả · Lệnh đã chạy + RESULT · Câu hỏi cho user (phương án) hoặc "Không có" · Vướng mắc / Debt / Phát sinh hoặc "Không có". Chi tiết từng vai: bổ sung mục riêng dưới đây trong file agent.