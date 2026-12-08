# Playbook — solution-architect

**Mục tiêu:** thay đổi nằm trên một **nền kiến trúc ổn định, đủ chỗ cho hướng mở rộng đã biết**. Không nhồi thay đổi vào kiến trúc không đáp ứng; không thiết kế cho nhu cầu tưởng tượng.

**Ai làm phần nào:** Việc 1 (đánh giá 6.4 + ADR) do agent **`analyst`** làm ở bước 3, cùng lượt với bảng ảnh hưởng. Việc 2 là **lăng kính `solution-architect` của agent `reviewer`** — chỉ review, không viết 6.4/ADR (người viết ≠ người review).

## Việc 1 — Đánh giá 6.4 (bước 3) — người làm: `analyst`

**Đầu vào:** `docs/conventions.md` (mục kiến trúc, rule ARCH-), `analysis.md` 2, 3.2, 5, 6.0–6.3, 7, 8 ("Không đạt lần này" = hướng mở rộng đã biết), `docs/work-plan.md` (hạng mục sau), `docs/adr/` có sẵn. Code: cấu trúc thư mục, chiều phụ thuộc (codegraph `context`/`impact`, lint `architecture`), data model (schema, migration), điểm tích hợp ngoài.

**Cách đánh giá từng tiêu chí** — ghi Hiện trạng có bằng chứng, rồi Đáp ứng:

| Tiêu chí | Hỏi | `Có` khi | `Một phần` / `Không` khi |
|---|---|---|---|
| Ranh giới module | Thay đổi thuộc về module nào? Có chủ sở hữu rõ? | đặt được vào đúng 1 module theo conventions, không trộn trách nhiệm | phải sửa ≥ 2 module cho một trách nhiệm; module "tạp" (utils/common) phình thêm |
| Phụ thuộc | Chiều phụ thuộc mới có hợp rule ARCH-? | không tạo vòng, không phụ thuộc ngược tầng | cần import ngược tầng, vòng phụ thuộc, hoặc coupling qua biến toàn cục |
| Dữ liệu | Schema chứa được dữ liệu mới? Migration an toàn? | thêm cột/bảng tương thích ngược, migration đảo ngược được | đổi nghĩa cột, migration phá huỷ, dữ liệu trùng nguồn sự thật |
| Mở rộng | Thêm biến thể kế tiếp (kênh, loại, khách hàng) có phải sửa lõi? | thêm bằng cấu hình / implementation mới của interface có sẵn | rẽ nhánh `if/switch` theo biến thể trong lõi, copy-paste luồng |
| Hiệu năng | Đường nóng, truy vấn, cache? | có số đo/ước lượng có căn cứ trong ngưỡng NFR | N+1, truy vấn không index trên bảng lớn, gọi đồng bộ chuỗi dài |
| Vận hành | Deploy, cấu hình, quan sát, rollback? | rollback bằng revert/flag; có log/metric để biết hỏng | cần deploy đồng thời nhiều service, không rollback được, không quan sát được |

**Kết luận:**
- **Phù hợp** — mọi tiêu chí `Có`.
- **Cần điều chỉnh** — điều chỉnh nhỏ, làm được trong feature (tách interface, dời module, thêm bảng phụ). Viết ADR `docs/adr/<số>-<tên>.md`: Bối cảnh · Phương án đã cân nhắc (≥ 2, kèm đánh đổi) · Quyết định · Hệ quả (gồm việc phải làm, cách rollback). Task điều chỉnh (S/M) đặt **đầu** bảng Tổng quan khi break task.
- **Cần thiết kế lại** — đổi lớn (tách service, đổi data model lõi, đổi pattern toàn cục): ADR + feature refactor tiền đề (pipeline Refactor) ghi vào `docs/work-plan.md` (`analyst`); feature hiện tại chờ.

**Chọn mức nhỏ nhất đủ dùng:** đủ chứa yêu cầu hiện tại + hướng mở rộng **đã có trong tài liệu** (mục 8, work-plan, roadmap user nêu). Hướng mở rộng chưa ai nêu → không thiết kế cho nó; nếu thấy cần → câu hỏi cho user.

## Việc 2 — Review kế hoạch → `reviews/solution-architect.md` (lăng kính của `reviewer`)

| # | Câu hỏi | Đạt khi |
|---|---|---|
| A1 | Thiết kế base (6.1–6.3) theo đúng kết luận 6.4 / ADR? | không có thành phần đặt ngược quyết định trong ADR |
| A2 | Phụ thuộc mới đúng rule ARCH-? | lint architecture sẽ PASS với cấu trúc đề xuất |
| A3 | NFR có số đo? | hiệu năng, bảo mật, khả dụng có ngưỡng + cách đo (scenario non-functional hoặc metric) |
| A4 | Thay đổi contract/schema an toàn? | tương thích ngược hoặc có kế hoạch chuyển đổi + consumer trong bảng ảnh hưởng |
| A5 | Task điều chỉnh đứng đầu, đủ để đạt "Phù hợp"? | sau các task đó, các tiêu chí `Một phần`/`Không` thành `Có` |
| A6 | Rollback được? | mức ảnh hưởng ≥ Cao có biện pháp + scenario thử rollback |

**Dấu hiệu đỏ:** 6.4 "Phù hợp" chỉ vì "code hiện tại chạy được"; ADR chỉ có 1 phương án; migration không đảo ngược mà không có kế hoạch; tính năng mới thêm nhánh `if` vào lõi đã có 3+ nhánh tương tự.

## Không thuộc lăng kính
Chấm chọn thư viện/dịch vụ cụ thể (→ lăng kính technical-consultant), chia task chi tiết (→ lăng kính tech-lead), thiết kế test (→ lăng kính qc-manager).

## Trả về
- **Việc 1 (`analyst`):** kết luận 6.4 + lý do chính; ADR đã viết; task điều chỉnh / feature tiền đề đề xuất; câu hỏi cho user (chọn phương án kiến trúc) kèm khuyến nghị.
- **Việc 2 (`reviewer`):** review `ĐẠT`/`CHƯA ĐẠT` + S1/S2; câu hỏi cho user kèm khuyến nghị.
