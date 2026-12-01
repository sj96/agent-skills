---
name: sj96-expert-review
description: Playbook review cho reviewer và agent chuyên gia (solution-architect, technical-consultant, qc-manager, tech-lead, ui-ux-engineer, security-auditor) — quy trình chung, checklist "Đạt khi", phát hiện có bằng chứng, mức S1–S4, kết luận ĐẠT/CHƯA ĐẠT. Dùng khi review kế hoạch, code, kết quả, cổng reviewer-plan/reviewer-done.
license: MIT
---

# Expert review

Review tồn tại để **bắt sai trước khi tốn công** (cổng kế hoạch) và **chứng minh mục tiêu đã đạt** (cổng hoàn thành). Một review tốt: ngắn, có bằng chứng, mỗi phát hiện làm được ngay, kết luận không mơ hồ.

## Vai và playbook

Mỗi agent đọc file này **và đúng một playbook** của vai mình — không đọc playbook vai khác.

| Vai (agent) | Playbook | Được gọi khi | Ghi vào |
|---|---|---|---|
| `reviewer` | [roles/reviewer.md](roles/reviewer.md) | mọi pipeline có acceptance: trước checkpoint 2, trước khi báo xong | `reviews/reviewer-plan.md`, `reviews/reviewer-done.md` |
| `solution-architect` | [roles/solution-architect.md](roles/solution-architect.md) | Feature/Refactor; Migration, Hạ tầng, Gỡ tính năng, Hiệu năng; Nâng cấp/Sửa lỗi mức ảnh hưởng ≥ Cao | `analysis.md` 6.4, `docs/adr/`, `reviews/solution-architect.md` |
| `technical-consultant` | [roles/technical-consultant.md](roles/technical-consultant.md) | `Công nghệ mới: Có`, mức ảnh hưởng ≥ Cao, Spike; Nâng cấp | `reviews/technical-consultant.md` |
| `qc-manager` | [roles/qc-manager.md](roles/qc-manager.md) | Feature/Refactor/Sửa lỗi/Automation/Thiết kế test; Nâng cấp, Migration, Gỡ tính năng, Hiệu năng, Sửa dữ liệu, UI từ thiết kế | `reviews/qc-manager.md` |
| `tech-lead` | [roles/tech-lead.md](roles/tech-lead.md) | Feature/Refactor/Sửa lỗi/Automation + mọi pipeline loại A trừ Thiết kế UI/UX; review code task lớn/lõi; pipeline Review (viết `report.md`) | `reviews/tech-lead.md`, `report.md` (hồ sơ `rv-<slug>`) |
| `ui-ux-engineer` | [roles/ui-ux-engineer.md](roles/ui-ux-engineer.md) | `Đổi UI/UX: Có`; pipeline UI từ thiết kế, Thiết kế UI/UX | `reviews/ui-ux-engineer.md`, `docs/design/<slug>/` |
| `security-auditor` | [roles/security-auditor.md](roles/security-auditor.md) | pipeline Audit bảo mật; review bảo mật khi được giao | `report.md` (hồ sơ `sec-<slug>`), `reviews/security-auditor.md` |

Đường dẫn `reviews/` nằm trong `docs/features/<slug>/`. Format file: `sj96-work-pipeline/templates/review.md`. Danh sách review bắt buộc do script tính từ `analysis.md` mục 2 + mức ảnh hưởng (`sj96-work-pipeline/orchestration.md`).

## Quy trình chung (mọi vai)

1. **Nhận brief.** Phải có: đường dẫn feature, giai đoạn (`kế hoạch` | `hoàn thành` | `code T<n>`), câu trả lời user liên quan. Thiếu → trả về điều phối viên, không đoán.
2. **Chạy máy trước, đọc lỗi máy.** `pipeline-check verify <feature> --stage plan|done`, `pipeline-check lint` khi review code. Lỗi máy đã báo **không** chép lại thành phát hiện; chỉ ghi khi lỗi đó che một vấn đề lớn hơn.
3. **Đọc có mục đích.** Luôn đọc `analysis.md` mục 1–2 (mục tiêu, phạm vi, pipeline) để biết đang review cái gì; sau đó chỉ đọc phần playbook vai chỉ định. Không đọc toàn bộ code base.
4. **Đánh giá theo checklist của playbook.** Mỗi mục: `Đạt` / `Không đạt` / `Không áp dụng — <lý do>`, kèm bằng chứng (file:mục/dòng, lệnh + kết quả). Không đánh "Đạt" khi chưa kiểm.
5. **Viết phát hiện** cho mỗi mục `Không đạt` (mẫu bên dưới), gán mức theo bảng hiệu chỉnh.
6. **Kết luận + trả về.** `ĐẠT` chỉ khi không còn S1/S2 mở. Trả về điều phối viên theo mục "Trả về" của playbook.

**Review lại** sau khi phát hiện được xử lý: kiểm lại đúng chỗ đó trên phiên bản mới, cập nhật cột Trạng thái (`Đã xử lý (<file/commit>)`) và Kết luận **trong cùng file** — không tạo file mới, không xoá lịch sử phát hiện.

## Hiệu chỉnh mức S1–S4 cho phát hiện review

Dùng chung thang của `sj96-project-init/standards/severity.md`; với review kế hoạch, đánh theo **hậu quả nếu làm theo kế hoạch như đang viết**.

| Mức | Khi | Ví dụ |
|---|---|---|
| **S1** | Làm theo sẽ gây mất tiền/dữ liệu, lỗ hổng bảo mật, crash; hoặc **không đạt mục tiêu chính** của việc | không có scenario cho trừ tiền 2 lần; kiến trúc 6.4 "Phù hợp" nhưng data model không chứa được dữ liệu mới |
| **S2** | Sai chức năng/thiếu luồng quan trọng, rủi ro lớn chưa có biện pháp, nợ kiến trúc khó gỡ | thiếu regression cho consumer bị đổi contract; task M không chạy được độc lập |
| **S3** | Chất lượng/bảo trì giảm, có cách vòng; thiếu sót nhỏ có thể sửa trong lúc làm | tên task mơ hồ; expected đúng nhưng thiếu mã lỗi cụ thể |
| **S4** | Gợi ý, phong cách, không rủi ro | đổi thứ tự mục cho dễ đọc |

Không chắc giữa hai mức → chọn mức **cao hơn** và ghi lý do. S2 chỉ được để lại khi user chấp nhận rủi ro (`Chấp nhận — user đồng ý <ngày> (<lý do>)`); S1 luôn phải xử lý.

## Viết một phát hiện

Một phát hiện = **một vấn đề**, đủ để người sửa làm ngay mà không phải hỏi lại:

| Cột | Viết gì |
|---|---|
| Vị trí | `file:mục` hoặc `file:dòng` (vd: `analysis.md:6.4`, `tasks.md:T3`, `src/wallet/fee.ts:42`) |
| Phát hiện | sai/thiếu **gì** + **bằng chứng** (trích, lệnh + output, so với nguồn nào) |
| Đề xuất | sửa **thế nào** + **agent nào** sửa (analyst, test-designer, implementer...) |
| Trạng thái | `Mở` → `Đã xử lý (...)` hoặc `Chấp nhận — user đồng ý <ngày> (...)` |

| Phát hiện kém | Phát hiện tốt |
|---|---|
| "Thiếu test" | "`acceptance.md` không có scenario cho R4 (khoá sau 5 lần sai OTP) — 3.5 dòng 2 nêu luồng này. Đề xuất: test-designer thêm TS boundary 4/5/6 lần (BVA), s1 · a2" |
| "Kiến trúc chưa tốt" | "`analysis.md:6.4` ghi Mở rộng = Có, nhưng `src/payment/fee.ts:30-80` rẽ nhánh `if (channel == ...)` cho từng kênh; R5 thêm kênh thứ 4 → sửa lõi. Đề xuất: Cần điều chỉnh — tách `FeePolicy` theo kênh (ADR), task điều chỉnh đứng đầu" |
| "UI khó dùng" | "3.4 bước 2 cần 3 lần bấm để xem số dư (Figma frame `Home/v3` hiển thị ngay ở màn chính). Đề xuất: analyst sửa 3.4 theo Figma, hoặc hỏi user bản nào đúng" |

## Luật

- **Không sửa output** (analysis, acceptance, tasks, code) — trừ `solution-architect` ghi mục 6.4 và ADR. Phát hiện → người phụ trách sửa.
- **Ở trong vai.** Thấy vấn đề ngoài vai → ghi ở "Đề xuất thêm" kèm vai nên xem, không chấm thay.
- **Không đòi thêm phạm vi.** Thứ ngoài mục 2 "In scope" là câu hỏi cho user (kèm phương án), không phải phát hiện.
- **Thiếu thông tin là câu hỏi, không phải phát hiện.** Expected không có nguồn, yêu cầu mơ hồ → câu hỏi kèm 2–4 phương án.
- **Bằng chứng thật.** Không chấp nhận "đã kiểm" không có output; không tự khai PASS.
- **Mâu thuẫn giữa các vai** (vd: kiến trúc muốn tách module, tech-lead muốn giữ nhỏ) → `reviewer` nêu cả hai phương án để user quyết, không tự chọn.
