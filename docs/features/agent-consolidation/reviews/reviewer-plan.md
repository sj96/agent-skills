# Review — reviewer-plan — agent-consolidation

- **Giai đoạn:** kế hoạch
- **Đã review:** lượt 1 (2026-12-02): `analysis.md` 1–3, 5, 6.4, 7, 8, 10, 12 · `acceptance.md` TS-01…TS-127 · `tasks.md` T1–T27 · 4 review lăng kính · `docs/work-plan.md`. **Lượt 2 (review lại, 2026-12-02)** trên phiên bản sau câu 10–20: `analysis.md` (140 697 B) mục 1–2, 3.4, R29–R32, BR-9…BR-9e, BR-15, BR-16, 6.4, 8, 10, 12 (câu 10–20) · `acceptance.md` (223 481 B, TS-01…TS-167, C-01…C-13) · `tasks.md` (31 task, 19 đợt) · 4 review lăng kính lượt 2 (viết trước file này, cùng phiên) · `docs/work-plan.md` W2, W2.2, W3. Một phiên `reviewer` làm 4 lăng kính rồi đến cổng này (ngoại lệ user đồng ý 2026-12-02, analysis mục 10 #7).
**Lượt 3 (review lại, 2026-12-02):** `analysis.md` (143 747 B) BR-16, BR-9c, R15, R24 · `acceptance.md` (228 906 B, TS-01…TS-168) · `tasks.md` (35 task, 23 đợt) · 4 review lăng kính lượt 3 (viết trước file này) · `docs/work-plan.md:13` (W2).
- **Kết luận:** ĐẠT

## Tóm tắt lượt 5 (sau `restart`, acceptance v2, 2026-12-02)
Đã soát phần đổi:
- `diff acceptance-v1.md acceptance.md` chỉ khác dòng 3 (`DRAFT · v2`) và TS-18, TS-19 (nguồn, dữ liệu, bước 1). TS-18: `rm specs/old.spec` có trong danh sách → 0. TS-19: `rm specs/notes-old.spec` ngoài danh sách → 2. Cả hai đều ở vùng `spec`, nơi `implementer` không có quyền ghi (`scope.conf:42` `zone.spec = specs/**`; `:99` quyền ghi của `implementer` không có `spec`), nên kiểm đúng phần `@approved` mở thêm.
- 4.3 #5 (`analysis.md:140`), R3 (`:171`) và câu 21 (`:516`, user chọn A) khớp nhau.
- Mục 13 (`analysis.md:518`) có đủ: yêu cầu ban đầu, ví dụ sai (TS-19 v1, kèm việc T1/T3 đã làm), vì sao sai (mâu thuẫn với quyền ghi `docs` ở 6.2 và với TS-22) và điều chỉnh. TS-20 (vùng bảo vệ không mở được dù có trong danh sách) giữ nguyên, vẫn phủ phần "luôn trừ `secret`/`locked`/`core`/`approval`".
- Ghi chú S4, không chặn: mục 13 chưa nêu lý do đổi TS-18 (`src/old.ts` → `specs/old.spec`). Với bản v1, `src/` là vùng `implementer` vốn đã ghi được, nên TS-18 v1 không kiểm được `@approved`.

Chuỗi mục tiêu không đổi. Không có phát hiện S1–S3 mới; `qc-manager.md` lượt 5 đã cập nhật trước file này. Kết luận vẫn ĐẠT.

## Tóm tắt lượt 4 (trước freeze, 2026-12-02)
Đã soát lại phần vừa đổi: R15 khi nhiều hồ sơ có hồ sơ lỗi (TS-168 bước 4–5), cổng `release` (BR-9 dòng 15, TS-72 (b)), TS-102 bước 1 (chỉ dòng bước), TS-158. Ba mục còn mở ở lượt 3 đều đã xử lý: `technical-consultant.md` #5, `solution-architect.md` #7, #3 ở file này (user xác nhận ở checkpoint 2). Không còn phát hiện mở nào ở mức S1–S3. Kết luận: ĐẠT.

## Tóm tắt lượt 3
Không còn S1/S2 mở. `solution-architect.md` #5 (cổng cuối dãy) và #6 đã xử lý, nên lăng kính này ĐẠT; ba lăng kính còn lại ĐẠT. P5 đạt. #2 đã xử lý (W2 ghi bản port `agents-sync` phải đọc `flow.conf`). Còn mở, không chặn:
- #3: hai mặc định do điều phối viên chọn — nêu ở checkpoint 2;
- `technical-consultant.md` #5 (S3): chạy `next` nhiều hồ sơ khi có một hồ sơ lỗi;
- `solution-architect.md` #7 (S4): cổng `release` không có điều kiện "đã qua".

Khi trình checkpoint 2, điều phối viên cần nêu thêm: thay đổi phạm vi nhỏ ở R15 (`next` nhận nhiều hồ sơ — TS-168), và #3.

## Tóm tắt lượt 2 (lịch sử)

## Tóm tắt
Lượt 2: chuỗi mục tiêu nay liền mạch. Gộp 15 → 6 (U1), review theo rủi ro (U2), agent đúng vai (U8), bàn giao nối tiếp qua `next` cho cả 24 pipeline (U6, R29), agent chỉ đọc handoff được đo bằng hành vi thật (U7, TS-105), agent tự ghi output có đường lui (R23, BR-15). Các S2 của lượt 1 (2 `solution-architect`, 3 `qc-manager`) đều đã xử lý, và Q1–Q4 đã có trả lời của user (câu 10–13). Còn **một S2 mới**: `solution-architect.md` #5 — BR-16 chưa có cách ghi cổng nằm sau bước agent cuối cùng. Chỗ này đụng hai scenario sẽ bị đóng băng (TS-165, TS-102), nên phải chốt trước checkpoint 2. Analyst sửa được, không cần user quyết.

## Checklist
| # | Câu hỏi | Đánh giá | Bằng chứng |
|---|---|---|---|
| P1 | Mục tiêu đo được? | Đạt | mục 1 có số; mục 8 có cột "Đo bằng" |
| P2 | U → R → scenario theo 3.4 → task? | Đạt | U7 → R18/R20 → TS-105 bước 3–4 (transcript + số byte) → T11; U6 → R15/R29 → TS-54…TS-76, TS-128…TS-150 → T5–T7, T28, T29; R30–R32 (U2/U6/U8) → TS-151…TS-167 → T6, T30, T31 |
| P3 | Output mục 8 đủ cho mục tiêu? | Đạt | phần "Không đạt" đều là lựa chọn của user hoặc giới hạn công cụ |
| P4 | Kiến trúc xét nghiêm túc? | Đạt | 6.4 Mở rộng = `Có` có căn cứ (BR-16 dữ liệu, TS-165 kiểm không rẽ nhánh) — `solution-architect.md` A5 chỉ còn #5 |
| P5 | Chuyên gia làm đủ, phát hiện đã xử lý? | Đạt (lượt 3: cả 4 lăng kính ĐẠT, không còn S1/S2 mở; lượt 2: Không đạt) | đủ 4 file. `tech-lead` ĐẠT, `qc-manager` ĐẠT, `technical-consultant` ĐẠT, `solution-architect` CHƯA ĐẠT (#5 S2 mở) |
| P6 | Mâu thuẫn giữa các review? | Đạt | không; TS-102 (`qc-manager`) và cách ghi cổng cuối (`solution-architect` #5) được giao sửa cùng lượt, không phải hai phương án đối nghịch |
| P7 | Không còn giả định/câu hỏi treo? | Đạt (#3) | mục 12 câu 1–20 đều có trả lời; câu 20 và tên checkpoint `xac-nhan-comment` (TS-147) là mặc định do điều phối viên chọn, cần user xác nhận ở checkpoint 2 |
| P8 | Phạm vi khớp? | Đạt | mục 2 In scope đã có câu 6–9, 10–13, 14–15 (`analysis.md:33–35`) |
| P9 | Kế hoạch tổng đúng? | Đạt (lượt 3: W2 `:13` đã ghi; lượt 2: Đạt một phần — #2) | W3 "5. Review kế hoạch", agent `reviewer` (`work-plan.md:12`); W2.2 có `next`, `flow.conf`, handoff, `Review code` (`:14`); W2 (`:13`) chưa ghi rằng bản port `agents-sync` phải đọc `flow.conf` |

## Phát hiện
Phát hiện chặn (S2) của chuyên gia — chi tiết ở từng file:
- `solution-architect.md` #1, #2 (lượt 1) — Đã xử lý (R29, BR-9…9e, BR-9 dòng 3; TS-128…TS-154, TS-165).
- `qc-manager.md` #1, #2, #3 (lượt 1) — Đã xử lý (TS-128…TS-150; R30, TS-151, TS-152; TS-105 bước 3–4).
- `solution-architect.md` #5 (lượt 2) — **Mở**. BR-16 (`analysis.md:330`) không có cách ghi cổng sau bước agent cuối (`dang`, `don`, `checkpoint:dong`, `changelog-project`, `release`). Làm theo kế hoạch hiện tại thì implementer hoặc vi phạm TS-165/R29, hoặc vi phạm TS-102 bước 1. Ai sửa: **analyst** (BR-16) + **test-designer** (TS-102 bước 1), trước `freeze`.

| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |
|---|---|---|---|---|---|
| 1 | S3 | `analysis.md:25–32` (lượt 1) | In scope thiếu các hạng mục của câu 6–9 | thêm dòng In scope | Đã xử lý (`analysis.md:33–35`) |
| 2 | S3 | `docs/work-plan.md:12–14` | W3 giai đoạn cũ; W2/W2.2 chưa có phần port tăng thêm | cập nhật | Đã xử lý một phần: W3 (`:12`) và W2.2 (`:14`) đã sửa. **Còn mở**: W2 (`:13`) port `agents-sync` nhưng chưa ghi rằng bản Rust phải đọc `flow.conf` và sinh mục "Output theo vai" (R26). Hồ sơ `rust-toolkit` đã qua checkpoint 1 với phạm vi cũ. Ai sửa: analyst (phiên kế hoạch tổng) hoặc điều phối viên (C-10) | Đã xử lý (lượt 3: `docs/work-plan.md:13` W2 "`agents-sync` — bản port phải đọc `flow.conf` để sinh mục "Output theo vai"") |
| 3 | S3 | `analysis.md:512` (câu 20 "điều phối viên chọn mặc định … (user có thể đổi)"), `acceptance.md:3027` (TS-147 "đổi tên checkpoint để không trùng cổng — điều phối viên chọn A") | Hai expected do điều phối viên tự chọn, không phải user: "dòng mới nhất" = dòng cuối file, và tên `xac-nhan-comment`. Cả hai sẽ bị đóng băng trong acceptance. AGENTS.md: expected không có nguồn thì hỏi user | điều phối viên: nêu hai mặc định này trong phần tóm tắt checkpoint 2; user xác nhận thì ghi "user đồng ý <ngày>" vào mục 12 câu 20 và nguồn TS-147 trước `freeze` (không cần một lượt hỏi riêng) | Đã xử lý (lượt 4: user duyệt checkpoint 2 ngày 2026-12-02, xác nhận câu 20 — `analysis.md:512` "user xác nhận 2026-12-02 (checkpoint 2)" — và tên `xac-nhan-comment`. Ghi chú S4: nguồn TS-147 (`acceptance.md:3027`) vẫn chỉ ghi "điều phối viên chọn A"; test-designer nên thêm "user xác nhận 2026-12-02" trước `freeze`) |

## Câu hỏi cho user
Không có câu hỏi mới cần user quyết trước khi sửa. Q1–Q4 của lượt 1 đã có trả lời: câu 10 (B), 11 (B), 12, 13 (A) ở `analysis.md:502–505`. Hai mặc định ở #3 chỉ cần user xác nhận ở checkpoint 2.

## Đề xuất thêm (không chặn)
- S3 còn mở của lăng kính: `solution-architect.md` #6 (hai luật người làm task khi thiếu cột `Agent`), `tech-lead.md` #4 (T16 ∥ T31 sửa chung `steps/1-2-phan-tich.md`), `tech-lead.md` #5 (T28/T29 quá cỡ M), `technical-consultant.md` #4 (thời gian `conformance.sh`). Nên sửa cùng lượt với #5. Riêng `solution-architect.md` #6 nên chốt trước `freeze` vì liên quan expected của TS-132.
- Sau khi sửa: review lại chỉ lăng kính `solution-architect` (S2) và cổng này.
