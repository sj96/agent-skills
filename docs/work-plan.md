# Kế hoạch tổng — agent-skills (sj96/agent-skills)

- **Cập nhật:** 2026-12-08 — W6 `qc-agent` xong (`verify --stage done` PASS); W2 có thể mở tiếp.
- **Mục tiêu hiện tại:** (1) bộ agent gọn (15 → 6 vai, review theo rủi ro) để giảm chi phí điều phối; (2) bộ công cụ Rust (binary prebuilt theo OS/arch trong skill) thay script ps1+sh, thêm tool tra knowledge, nén output, tìm phụ thuộc, scaffold, và bộ test mẫu theo loại việc.

## Hạng mục
Trạng thái: Chờ | Đang làm | Chờ user | Bị chặn | Xong | Huỷ.

| ID | Hạng mục | Pipeline | Slug | Giai đoạn | Phụ thuộc | Agent đang làm | Cổng review | Trạng thái | Việc tiếp theo |
|---|---|---|---|---|---|---|---|---|---|
| W1 | Khởi tạo project cho repo bộ skill | Khởi tạo (`sj96-project-init`) | — | Xong | — | — | — | Xong | Q2 (check link tương đối trong `conformance.sh`) → W4 |
| W3 | Gộp agent 15 → 6 vai (analyst, test-designer, implementer, automation-engineer, verifier, reviewer), review theo rủi ro | Feature | `agent-consolidation` | Xong (`verify --stage done` 2026-12-07; VERSION `0.0.5`) | W1 | — | reviewer-done ĐẠT | Xong | T1–T27 done; conformance + lint PASS |
| W2 | Bộ công cụ Rust, hồ sơ 1: khung CLI + đóng gói + launcher + port hook (`guard-scope`, `guard-acceptance`, `update-check`, `setup`, `agents-sync` — bản port phải đọc `flow.conf` để sinh mục "Output theo vai", `install.*`) | Feature | `rust-toolkit` | Checkpoint 1 đã duyệt; chờ W3 | W3 (tên agent ổn định trước khi port `agents-sync`/`guard-scope`) | — | lăng kính solution-architect · tech-lead · qc-manager · technical-consultant · reviewer-plan · reviewer-done | Chờ | bước 3 sau khi W3 xong |
| W2.2 | Port `pipeline-check` (gồm `next`, `flow.conf` 24 pipeline, kiểm `handoff/`, cột `Review code`); xoá script cũ cuối hạng mục (sau chuyển tiếp) | Feature | (chưa mở) | — | W2 | — | — | Chờ | — |
| W2.3 | 4 tool mới: tra lesson, nén output lint/test, tìm phụ thuộc/bảng ảnh hưởng, (scaffold ở W2.4) | Feature | (chưa mở) | — | W2.2 | — | — | Chờ | — |
| W2.4 | Bộ test mẫu 7 loại việc + scaffold hồ sơ/test | Feature | (chưa mở) | — | W2.3 | — | — | Chờ | — |
| W4 | Check link Markdown tương đối trong `conformance.sh` (init Q2=B) | Thay đổi nhỏ / Feature nhỏ | — | — | W1 | — | — | Chờ | — |
| W5 | Snapshot waves trong `tasks.md` + verify plan + orchestration batch | Feature | `parallel-waves-planning` | Xong | — | — | Xong | 2026-12-07: T1–T5, conformance case `plan_waves_snap` |
| W6 | Gộp test-designer + automation-engineer → agent `qc-engineer` (5 agent) | Feature | `qc-agent` | 6 — T1–T10 done | W3 | implementer | reviewer-done ĐẠT | Xong | verify done PASS 2026-12-08 |

## Thứ tự và phụ thuộc
- W3 → **W6** → W2 → W2.2 → W2.3 → W2.4 (W2 port Rust chờ tên agent 5 vai ổn định).
- Nợ D1 (`LC_ALL` rò sang lint) và D2 (`guard-scope` chặn nhầm `node -e`) sửa trong W2/W2.2, mỗi lỗi có test tái hiện.

## Bị chặn / chờ user
| Hạng mục | Chờ gì | Hỏi ai | Từ ngày |
|---|---|---|---|

## Quyết định của user
- 2026-12-01: yêu cầu W2 ("các agent đang thiếu knowledge và tool hỗ trợ; tool Rust tối ưu chi phí, đóng gói sẵn theo môi trường; bộ test riêng mỗi việc").
- 2026-12-01: port hết script sang một binary Rust + tool mới; binary prebuilt nằm sẵn trong skill; "bộ test riêng" = bộ test mẫu theo loại việc.
- 2026-12-01: checkpoint 1 W2 — đồng ý mọi khuyến nghị 18 câu ở `docs/features/rust-toolkit/analysis.md` mục 12 (Q10: chặn mọi tool call khi binary hỏng; lexopt; build chỉ trên CI).
- 2026-12-01: W1 — đồng ý khuyến nghị Q1–Q10 (`docs/init-gap-report.md`), Q2 chọn B; xác nhận `conventions.md`; bổ sung AGENTS.md.
- 2026-12-01: "quá nhiều agent" — gộp 15 → 6 vai theo bảng đã duyệt, review theo rủi ro (chuyên gia tách phiên riêng chỉ khi mức ảnh hưởng Cao trở lên); W3 làm trước W2.
- 2026-12-02: lỗi "agent làm sai vai / tạo output của agent khác" và "không nối tiếp việc giữa agent" gộp vào W3; hướng sửa: `pipeline-check next <feature>` + file bàn giao ngắn `handoff/`; bằng chứng lấy từ phiên này.

- 2026-12-02: review kế hoạch W3 — Q1 `next` hỗ trợ **đủ mọi pipeline** ngay W3; Q2 tiêu chí "task lớn/lõi" = **cột riêng trong `tasks.md`**; Q3 nhận cả trạng thái kiểu cũ ("Checkpoint 1 đã duyệt" / suy từ file đã có); Q4 host chặn ghi → điều phối viên ghi hộ, có dòng "Ghi hộ: điều phối viên <ngày> (host chặn)".

- 2026-12-02: W3 câu 14 — `next` thiếu dữ liệu chọn người/file thì **phân tích lại để chọn**; quy tắc: code → unit test, UI/UX + chức năng → Gauge. Câu 15 — checkpoint giữa chừng ghi ở **`checkpoints.md`** riêng của hồ sơ (điều phối viên ghi).

- 2026-12-02: W3 câu 16–19 — cổng điều phối viên (`chay-that`, `build`, `dang`, `changelog-project`, `don`) ghi một dòng vào `checkpoints.md` (chạy thật vẫn cần `prod-runs.md`); UI từ thiết kế `Review code: Có` → 2 việc ∥ (verifier ∥ một phiên reviewer hai lăng kính tech-lead + ui-ux-engineer); Automation thêm field `Nguồn scenario` ở `analysis.md` mục 2; Dọn dẹp: quét → gộp → phân tích → duyệt xoá. Câu 20 (mặc định điều phối viên chọn, user có thể đổi): "dòng mới nhất" của `checkpoints.md` = dòng cuối file (file chỉ ghi thêm).

- 2026-12-02: **checkpoint 2 W3 duyệt** — sửa S3 (TC #5: `next` nhiều hồ sơ khi một hồ sơ lỗi) + S4 (SA #7: cổng `release` đã qua; TS-102 "từng dòng bước") rồi `freeze`; đồng ý R15 (`next` nhận nhiều hồ sơ); xác nhận câu 20 (dòng cuối `checkpoints.md`) và tên `xac-nhan-comment`.

- 2026-12-02: W3 T3/TS-19 — ban đầu chọn "xoá luôn cần `*-approved.txt`", nhưng không đạt được nếu không sửa `guard-scope.sh` (trái TS-22) → `restart` (acceptance v1 lưu trữ). User chọn lại: implementer xoá được trong vùng mình ghi; `@approved` chỉ mở thêm quyền xoá ở vùng không ghi được; sửa đường dẫn TS-18/19.

- 2026-12-02: user vắng mặt — "tự hoàn thành mọi việc", không duyệt giữa chừng. Điều phối viên chọn phương án khuyến nghị cho quyết định mới, ghi ở đây; không commit/push.

- 2026-12-02 (điều phối viên, user vắng): verifier T4 nêu 2 điểm — (3) bước `final` của flow.conf phải theo BR-9 dòng 13 (`verify --stage done` chỉ còn lỗi thiếu reviewer-done), không theo `handoff:final` → làm trong T5 kèm fixture "có handoff/final.md nhưng verify done còn lỗi khác → NEXT verifier"; (5) lăng kính của bước review (tech-lead / ui-ux-engineer) ghi trong dữ liệu flow.conf, không hằng số trong code (giữ R29/TS-165).

- 2026-12-02 (điều phối viên, user vắng): mức ≥ Cao, các phiên reviewer chỉ-lăng-kính ∥ **không** ghi handoff (tránh ghi đè); chỉ phiên `reviewer-plan` ghi `handoff/review-plan.md` → sửa `next`/flow.conf (T5). Reviewer không chạy lint đầy đủ (BR-14) → sửa thân reviewer (T10) + `roles/tech-lead.md` (T19/T20).

- 2026-12-03 (điều phối viên, user vắng): output dòng `review-T<n>` = `reviews/tech-lead.md mục Review code T<n>` + `handoff/review-T<n>.md` (ghi thêm mục, không ghi đè). Lỗi có sẵn `freeze` ghi lại acceptance.md làm `verify --stage plan` luôn báo "reviewer-plan cũ hơn acceptance" (S3, chặn cả hồ sơ W3) → sửa trong W3 như phát sinh kèm T7, có test hai chiều. Điều phối viên cập nhật cột Trạng thái `tasks.md` (done) sau khi verifier PASS.

- 2026-12-03 (điều phối viên, user vắng): T7 verifier PASS → done. Ghi chú C-13 trong `tasks.md` lệch R19b → sửa ghi chú (task trước T7 không tạo bù; chỉ tạo bù handoff của bước, agent kế tiếp làm theo `next`). Phát hiện các task `Review code = Có` (T1, T3–T7) đã đánh `done` trước khi review code → giao một phiên reviewer lăng kính tech-lead review bù; từ nay chỉ đánh `done` khi verifier PASS **và** review code ĐẠT (nếu cột = Có). T30 (cũng sửa `pipeline-check.*`) giao sau khi review bù xong để tránh xung đột sửa. Dòng `verify` ở `reference/pipeline-check.md` chưa mô tả kiểm handoff (S3) → giao kèm T30.
- 2026-12-03 (điều phối viên, user vắng): review code bù — T1, T3, T4, T5, T7 ĐẠT; T6 CHƯA ĐẠT vì S2 (task `done` có `Review code = Có` chưa có mục review thì `next`/`tasks:<lăng kính>` không bắt — đúng lỗi vừa xảy ra trên hồ sơ này). Chọn (A, khuyến nghị): `next` giao dòng reviewer cho task như vậy, `tasks:<lăng kính>` chỉ tính xong khi đủ mục `Review code T<n>`, test hai chiều, giữ kỳ vọng TS đã freeze. Sửa kèm S3 T5 (`echo` → `printf` cho đường dẫn có `\`) và S4 T7 (tên file có dấu cách). Giao implementer sau khi verifier T16 chạy lint xong.
- 2026-12-03 (điều phối viên): T16 verifier PASS → done. Implementer đã sửa T6 #1, T5 #1, T7 #1 (case `next_review_done`, `next_printf`, `reviews-unknown-space`, hai chiều). **Việc tiếp theo khi mở phiên mới:** (1) verifier chạy lint tuần tự cho bản sửa T6; (2) reviewer tech-lead review lại T6 → ĐẠT thì T6 `done`; (3) S3 có sẵn: dòng `final` của `next` ghép đầu vào nhóm 6 lặp và chưa thế `T<n>` → giao implementer sửa kèm fixture (trong vùng, không ghi debt); (4) T30 (+ dòng `verify` ở `reference/pipeline-check.md`) → các đợt sau theo `next`. Chờ user cuối W3: thêm `handoff/` vào ngoại lệ changelog ở `AGENTS.md` (vùng khoá) cùng T27.

## Lịch sử
- 2026-12-01: lập kế hoạch; W1 xong (lint PASS với PATH `Git\bin`, bọc `unset LC_ALL`); W2 checkpoint 1 duyệt; thêm W3, W4.
