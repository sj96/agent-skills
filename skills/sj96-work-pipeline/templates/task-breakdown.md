# <Tên feature> — Task breakdown

> Output feature: <loại output> · Người dùng output: <ai> · DoD: xem [acceptance.md](acceptance.md)
> Phân tích: [analysis.md](analysis.md) · Freeze: `freeze.ini` (do script tạo — không sửa tay)

## Cấu trúc base
<cây thư mục / module / interface chính của feature, theo `docs/conventions.md` mục "Đặt code mới ở đâu">

## Tổng quan
| # | Task | Output chính | Scenario | Phụ thuộc | Kích thước | Trạng thái |
|---|---|---|---|---|---|---|
| T1 | | | TS-01 | — | S | todo |

Trạng thái: `todo` · `doing` · `done` · `blocked (<lý do>)` (giá trị khác → `waves` FAIL) · Phụ thuộc: `T<n>` cách nhau bằng dấu phẩy, không có thì `—` (không viết dạng khoảng `T1–T3`) · Kích thước: `S` (≤ 2 file, ≤ ~150 dòng) · `M` (≤ 5 file) — lớn hơn phải tách.

## Chi tiết task

### T1 — <động từ + đối tượng, vd: "Tạo API client lấy số dư ví">
- **Mục tiêu:** <kết quả đạt được sau task, đo được, và vì sao cần — vd: "App gọi được `GET /v1/wallets/{id}/balance` và nhận về `Balance` đã parse; là nền cho màn hình số dư (T3)">
- **Scenario:** <TS-.. mà task này làm cho PASS, hoặc "nền tảng cho T<n>" nếu là task hạ tầng>
- **Input:** <task phụ thuộc + thứ cần có trước: API spec, Figma frame, file, quyết định của user>
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| tạo | `src/features/wallet/data/balance_api.ts` | `fetchBalance(walletId: string): Promise<Balance>`; map lỗi HTTP 401/404/5xx → `WalletError` |
| sửa | `src/features/wallet/domain/balance.ts` | thêm field `updatedAt: Date` |
| tạo | `src/features/wallet/data/balance_api.test.ts` | test `TS-01 ...`, `TS-04 ...` |

- **Cách làm:**
  1. <bước chính, 3–7 bước, đủ để người khác làm theo>
- **Done khi:**
  - [ ] <lệnh verify cụ thể, vd: `npm test -- balance_api` PASS>
  - [ ] `pipeline-check lint` PASS
  - [ ] <scenario TS-.. PASS / rule `review` liên quan đã soát: CMT-02, NAME-07...>
- **Ngoài phạm vi:** <những gì task này KHÔNG làm — vd: "không làm cache (T4)">
- **Rủi ro / giả định:** <vd: "giả định API trả `amount` đơn vị VND, chưa xác nhận — câu hỏi #2 analysis.md"; không có thì ghi "Không có">

## Phát sinh
<việc mới phát hiện khi triển khai, chưa làm, chờ user quyết — sau `freeze` điều phối viên ghi từ báo cáo agent>

## Lịch sử lỗi & rà soát
Ghi mọi lỗi cần > 1 lần sửa, mọi lỗi thiết kế, mọi lần bắt đầu lại (điều phối viên ghi từ báo cáo agent). Không xoá entry cũ.

### B1 — <tóm tắt lỗi> (<YYYY-MM-DD>)
- **Triệu chứng:** <hiện tượng, scenario FAIL nào, log/output>
- **Các lần sửa:** 1) <đã thử gì> → <kết quả> · 2) <...> → <...>
- **Rà soát:** <bước nào được rà, phát hiện gì>
- **Phân loại:** cục bộ | thiết kế (bước <n>) | scenario không thể đạt → bắt đầu lại (acceptance v<n> → v<n+1>) | chưa xác định
- **Root cause:** <có bằng chứng>
- **Xử lý:** <cách sửa cuối / thiết kế lại phần nào, user xác nhận ngày nào>
- **Lesson:** <S-id/L-id đã tạo hoặc cập nhật, hoặc "không cần">

## Kết quả acceptance
Lượt chạy cuối phải chạy trên phiên bản cuối của output, phạm vi = scenario của acceptance + regression của phần bị ảnh hưởng. Có thay đổi sau đó → chạy lại. Scenario `gauge`: bằng chứng là báo cáo JSON của Gauge (`verify --stage done` đối chiếu trạng thái từng tag `ts-*`).

**Lượt chạy:** <YYYY-MM-DD HH:mm> · **Tổng:** <pass>/<tổng> PASS

| ID | Kết quả | Bằng chứng |
|---|---|---|
| TS-01 | PASS / FAIL / BLOCKED | |
| C-01 | | |
