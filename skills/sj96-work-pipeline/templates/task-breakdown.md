# <Tên feature> — Task breakdown

> Output feature: <loại output> · Người dùng output: <ai> · DoD: xem [acceptance.md](acceptance.md)
> Phân tích: [analysis.md](analysis.md) · Freeze: `freeze.ini` (do script tạo — không sửa tay)

## Cấu trúc base
<cây thư mục / module / interface chính của feature, theo `docs/conventions.md` mục "Đặt code mới ở đâu">

## Tổng quan
| # | Task | Output chính | Scenario | Phụ thuộc | Agent | Review code | Kích thước | Trạng thái |
|---|---|---|---|---|---|---|---|---|
| T1 | | | TS-01 | — | implementer | Không | S | todo |

Trạng thái: `todo` · `doing` · `done` · `blocked (<lý do>)` (giá trị khác → `waves` FAIL) · Phụ thuộc: `T<n>` cách nhau bằng dấu phẩy, không có thì `—` (không viết dạng khoảng `T1–T3`) · Kích thước: `S` (≤ 2 file, ≤ ~150 dòng) · `M` (≤ 5 file) — lớn hơn phải tách. **Song song:** **1 implementer = 1 task = 1 việc nhỏ** (≈1 file Output); tăng tốc bằng **nhiều task + nhiều implementer** cùng `Giao ngay:` — `steps/5-break-task.md` (“Một implementer = một việc nhỏ”).

Agent (người làm task, `analyst` điền): `implementer` · `qc-engineer` (Output là spec/automation) · `điều phối viên` (Output thuộc vùng không agent nào ghi: `locked`, `release`, `core`, `approval`…) — giá trị khác → `verify --stage plan` lỗi; thiếu cột → `next` suy theo vùng Output kèm WARN. Review code: `Có` khi task lớn có logic, hoặc chạm module lõi (script kiểm, hook, quyền, vùng `core`), hoặc xoá → `next` giao `reviewer` lăng kính `tech-lead` song song với `verifier`; còn lại `Không`.

## Đợt triển khai (waves)

> Chỉ `analyst` ghi **trước checkpoint 2** (sau khi bảng Tổng quan + Chi tiết task ổn). Cập nhật lại nếu đổi task, Output hoặc phụ thuộc sau phản hồi user. Bắt buộc khi ≥ **4** task `implementer`/`qc-engineer` còn `todo` (`verify --stage plan` đối chiếu với `pipeline-check waves`).

**Snapshot:** <YYYY-MM-DD> · lệnh: `sh skills/sj96-work-pipeline/scripts/pipeline-check.sh waves docs/features/<slug>`

**Tóm tắt:** <N> đợt · <M> task chưa xong · Giao ngay đợt 1: <T…, T…>

| Đợt | Task (song song) | Agent | Ràng buộc file / ghi chú |
|---|---|---|---|
| 1 | <T2, T4> | implementer | không chung cột `Đường dẫn` trong Output |
| 2 | <T3> | implementer | <vd: chung `src/x.ts` với T2 → waves đẩy sang đợt sau> |

```text
(dán nguyên văn output lệnh waves: Đợt 1: … / Giao ngay: … / dòng chung file nếu có)
```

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
