---
name: sj96-expert-review
description: Playbook review cho agent reviewer theo lăng kính (solution-architect, technical-consultant, qc-manager, tech-lead, ui-ux-engineer, security-auditor) và cổng reviewer-plan/reviewer-done — quy trình chung, nhiều lăng kính trong một phiên, checklist "Đạt khi", phát hiện có bằng chứng, mức S1–S4, kết luận ĐẠT/CHƯA ĐẠT. Dùng khi review kế hoạch, code, kết quả, báo cáo Review/Audit bảo mật.
license: MIT
---

# Expert review

Review tồn tại để **bắt sai trước khi tốn công** (cổng kế hoạch) và **chứng minh mục tiêu đã đạt** (cổng hoàn thành). Một review tốt: ngắn, có bằng chứng, mỗi phát hiện làm được ngay, kết luận không mơ hồ.

## Lăng kính, cổng và playbook

Mọi review do agent `reviewer` làm. Brief giao tham số `Lăng kính: <ID>[, <ID>…]` và/hoặc `Cổng: reviewer-plan|reviewer-done`; agent đọc file này **và đúng playbook của các lăng kính/cổng trong brief** (phần review của `roles/<ID>.md`) — không đọc playbook ngoài danh sách. Brief không có lăng kính lẫn cổng → trả về điều phối viên, không tự chọn. ID lăng kính giữ tên vai cũ để `reviews/<ID>.md` và danh sách review bắt buộc của script không đổi.

| Lăng kính | Playbook | Được gọi khi | Ghi vào |
|---|---|---|---|
| `solution-architect` | [roles/solution-architect.md](roles/solution-architect.md) | Feature/Refactor; Migration, Hạ tầng, Gỡ tính năng, Hiệu năng; Nâng cấp/Sửa lỗi mức ảnh hưởng ≥ Cao | `reviews/solution-architect.md` (6.4 và ADR do `analyst` viết — lăng kính chỉ review) |
| `technical-consultant` | [roles/technical-consultant.md](roles/technical-consultant.md) | `Công nghệ mới: Có`, mức ảnh hưởng ≥ Cao, Spike; Nâng cấp | `reviews/technical-consultant.md` |
| `qc-manager` | [roles/qc-manager.md](roles/qc-manager.md) | Feature/Refactor/Sửa lỗi/Automation/Thiết kế test; Nâng cấp, Migration, Gỡ tính năng, Hiệu năng, Sửa dữ liệu, UI từ thiết kế | `reviews/qc-manager.md` |
| `tech-lead` | [roles/tech-lead.md](roles/tech-lead.md) | Feature/Refactor/Sửa lỗi/Automation + mọi pipeline loại A trừ Thiết kế UI/UX; review code task `Review code: Có`; pipeline Review (viết `report.md`) | `reviews/tech-lead.md` (mục "Review code T<n>"), `report.md` (hồ sơ `rv-<slug>`) |
| `ui-ux-engineer` | [roles/ui-ux-engineer.md](roles/ui-ux-engineer.md) | `Đổi UI/UX: Có`; pipeline UI từ thiết kế, Thiết kế UI/UX | `reviews/ui-ux-engineer.md` (thiết kế `docs/design/<slug>/` do `implementer` viết — lăng kính chỉ review) |
| `security-auditor` | [roles/security-auditor.md](roles/security-auditor.md) | pipeline Audit bảo mật (chạy công cụ quét cục bộ); review bảo mật khi được giao | `report.md` (hồ sơ `sec-<slug>`), `reviews/security-auditor.md` |

| Cổng | Playbook | Được gọi khi | Ghi vào |
|---|---|---|---|
| `reviewer-plan` | [roles/reviewer.md](roles/reviewer.md) | mọi pipeline có acceptance: trước checkpoint 2, sau mọi lăng kính bắt buộc | `reviews/reviewer-plan.md` |
| `reviewer-done` | [roles/reviewer.md](roles/reviewer.md) | trước khi báo xong; pipeline Review và Audit bảo mật: luôn ở **phiên `reviewer` mới**, brief ghi "không phải phiên đã viết report.md" | `reviews/reviewer-done.md` |

Đường dẫn `reviews/` nằm trong `docs/features/<slug>/`. Format file: `sj96-work-pipeline/templates/review.md`. Danh sách lăng kính bắt buộc do script tính từ `analysis.md` mục 2 + mức ảnh hưởng (`sj96-work-pipeline/orchestration.md`).

## Nhiều lăng kính trong một phiên

Số phiên theo rủi ro (điều phối viên quyết, ghi trong brief): mức ảnh hưởng tổng mục 7 < Cao hoặc không có bảng → **một phiên** làm mọi lăng kính bắt buộc; Cao trở lên → mỗi lăng kính một phiên, chạy song song, `reviewer-plan` ở phiên sau cùng.

1. Làm **lần lượt từng lăng kính** theo thứ tự trong brief; mỗi lăng kính chấm chỉ theo checklist của playbook đó và ghi file riêng `reviews/<ID>.md` — không gộp phát hiện của hai lăng kính vào một file, không chấm một mục hai lần.
2. Một vấn đề thuộc nhiều lăng kính → ghi ở lăng kính sở hữu checklist mục đó; lăng kính kia chỉ trỏ tới (`xem reviews/<ID>.md #n`) ở "Đề xuất thêm".
3. Brief có thêm `Cổng: reviewer-plan` → làm **cuối phiên**, sau khi mọi lăng kính đã ghi file, và chỉ khi không còn S1/S2 mở; còn S1/S2 → dừng ở lăng kính, trả về. Lượt review lại sau khi sửa: làm lăng kính có phát hiện rồi `reviewer-plan` (thứ tự thời gian file: `reviewer-plan` mới nhất).
4. `reviewer-done` của `report.md` không làm trong phiên đã viết `report.md` đó.

## Quy trình chung (mọi lăng kính và cổng)

1. **Nhận brief.** Phải có: dòng `NEXT`, đường dẫn feature, giai đoạn (`kế hoạch` | `hoàn thành` | `code T<n>` | `report`), `Lăng kính:` và/hoặc `Cổng:`, câu trả lời user liên quan. Thiếu → trả về điều phối viên, không đoán.
2. **Chạy máy trước, đọc lỗi máy.** `pipeline-check verify <feature> --stage plan|done|report`; review code đọc kết quả lint/test do `verifier` ghi (chỉ verifier chạy lint, bộ test — không chạy lại). Lỗi máy đã báo **không** chép lại thành phát hiện; chỉ ghi khi lỗi đó che một vấn đề lớn hơn.
3. **Đọc có mục đích.** Luôn đọc `analysis.md` mục 1–2 (mục tiêu, phạm vi, pipeline) để biết đang review cái gì; sau đó đọc handoff của bước trước và đầu vào của đúng playbook lăng kính/cổng chỉ định. Không đọc toàn bộ code base.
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
| Đề xuất | sửa **thế nào** + **agent nào** sửa (analyst, qc-engineer, implementer...) |
| Trạng thái | `Mở` → `Đã xử lý (...)` hoặc `Chấp nhận — user đồng ý <ngày> (...)` |

| Phát hiện kém | Phát hiện tốt |
|---|---|
| "Thiếu test" | "`acceptance.md` không có scenario cho R4 (khoá sau 5 lần sai OTP) — 3.5 dòng 2 nêu luồng này. Đề xuất: qc-engineer thêm TS boundary 4/5/6 lần (BVA), s1 · a2" |
| "Kiến trúc chưa tốt" | "`analysis.md:6.4` ghi Mở rộng = Có, nhưng `src/payment/fee.ts:30-80` rẽ nhánh `if (channel == ...)` cho từng kênh; R5 thêm kênh thứ 4 → sửa lõi. Đề xuất: Cần điều chỉnh — tách `FeePolicy` theo kênh (ADR), task điều chỉnh đứng đầu" |
| "UI khó dùng" | "3.4 bước 2 cần 3 lần bấm để xem số dư (Figma frame `Home/v3` hiển thị ngay ở màn chính). Đề xuất: analyst sửa 3.4 theo Figma, hoặc hỏi user bản nào đúng" |

## Luật

- **Không sửa output** người khác viết (analysis kể cả 6.4 và ADR, acceptance, tasks, code, thiết kế). Phát hiện → người phụ trách sửa (`analyst`, `qc-engineer`, `implementer`). Không review thứ chính mình viết.
- **Ở trong lăng kính.** Thấy vấn đề ngoài các lăng kính trong brief → ghi ở "Đề xuất thêm" kèm lăng kính nên xem, không chấm thay.
- **Không đòi thêm phạm vi.** Thứ ngoài mục 2 "In scope" là câu hỏi cho user (kèm phương án), không phải phát hiện.
- **Thiếu thông tin là câu hỏi, không phải phát hiện.** Expected không có nguồn, yêu cầu mơ hồ → câu hỏi kèm 2–4 phương án.
- **Bằng chứng thật.** Không chấp nhận "đã kiểm" không có output; không tự khai PASS.
- **Mâu thuẫn giữa các lăng kính** — trong cùng một phiên hay giữa các phiên (vd: kiến trúc muốn tách module, tech-lead muốn giữ nhỏ) → ghi **cả hai phương án** ở "Đề xuất thêm" của file liên quan + **câu hỏi cho user** trong phần trả về; không tự chọn.
