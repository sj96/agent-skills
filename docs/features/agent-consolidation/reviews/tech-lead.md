# Review — tech-lead — agent-consolidation

- **Giai đoạn:** kế hoạch
- **Đã review:** lượt 1 (2026-12-02): `tasks.md` T1–T27. **Lượt 2 (review lại, 2026-12-02):** `tasks.md` (90 882 B, 31 task, cột `Agent`/`Review code`) Tổng quan, dòng đợt, ánh xạ checklist, Chi tiết T3, T8–T12, T23, T25–T31 · `analysis.md` 6.1–6.4, 7 · lệnh `pipeline-check.sh waves docs/features/agent-consolidation` → `RESULT: PASS (19 đợt, 31 task chưa xong)`. Phiên `reviewer` chung 4 lăng kính. **Lượt 3 (review lại, 2026-12-02):** `tasks.md` (101 597 B, 35 task) Tổng quan, T28, T29, T31–T35 · `waves` → `RESULT: PASS (23 đợt, 35 task chưa xong)`.
- **Kết luận:** ĐẠT

## Tóm tắt lượt 3
#4 và #5 đã xử lý. T31 phụ thuộc T16. T28/T29 tách thành T28 (cổng nhóm A), T32, T33 (dữ liệu nhóm A, 7 + 6 pipeline), T29 (cổng loại B + khai báo + làm trực tiếp), T34, T35 (dữ liệu nhóm C/B). Các task này nối tiếp vì chung `flow.conf`/`conformance.sh`. Task nào đổi dòng bước thì có đủ 6 `agents/*.md` + 24 file sinh trong Output (T32–T35), đúng C-07. Đường găng thành 23 đợt. Không có phát hiện mới.

## Tóm tắt lượt 2

## Tóm tắt
Lượt 2: ba phát hiện cũ đều đã xử lý. T25 nay đứng trước T23. T26, T27 giao `điều phối viên`. Rủi ro "agent đang làm W3 đổi ngay" (bộ skill cài bằng link vào working tree) đã ghi vào từng task bị ảnh hưởng. Bốn task mới (T28–T31) có thứ tự hợp lý: field/checkpoint trước, dữ liệu pipeline sau, rồi mới đến thân agent. Còn hai S3: T16 và T31 cùng sửa một file mà không nối phụ thuộc; T28/T29 quá cỡ M.

## Checklist
| # | Câu hỏi | Đánh giá | Bằng chứng |
|---|---|---|---|
| T1 | Một mục tiêu, cỡ S/M? | Đạt (#5) | T28 (13 pipeline + 5 cổng + 13 fixture nhiều trạng thái, sh + ps1) và T29 (10 pipeline + 6 cổng + 4 kiểu kiểm) vượt ~1 ngày công |
| T2 | Lát cắt dọc? | Đạt | mỗi task có case FAIL trước, PASS sau; T28/T29 mỗi pipeline có fixture `next-pipe-<pipeline>` |
| T3 | Thứ tự đúng? | Đạt | T25 phụ thuộc T12…T22 (`tasks.md:54`), T23 sau T25 (đợt 16 → 17; C-06 `tasks.md` dòng ánh xạ checklist); T31 → T28 → T29 → T8 |
| T4 | Song song an toàn? | Đạt (#4) | 19 đợt, không đợt nào có hai task chung file trong Output. Riêng T16 và T31 sửa chung `steps/1-2-phan-tich.md` (`tasks.md:530`, `:981`) mà không có phụ thuộc |
| T5 | Output đúng chỗ? | Đạt | `templates/checkpoints.md`, `templates/handoff.md`, `flow.conf` cạnh `scope.conf` |
| T6 | Bảng ảnh hưởng được phủ? | Đạt | nhóm A–U, mục 7 có T/TS; T28/T29 → nhóm S |
| T7 | Rủi ro kỹ thuật có xử lý? | Đạt | rủi ro link working tree: `tasks.md:175` (T3), `:335` (T8), `:360` (T9), `:386` (T10), `:422` (T11), `:447` (T12), `:749` (T23), `:885`, `:942` |
| T8 | "Done khi" kiểm được? | Đạt | lệnh cụ thể; ENV-7 ghi cho verifier |

## Phát hiện
| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |
|---|---|---|---|---|---|
| 1 | S3 | `tasks.md` T25 (lượt 1: phụ thuộc T24) | check tên cũ viết sau khi xoá | đặt T25 trước T23 | Đã xử lý (`tasks.md:54` T25 phụ thuộc T12…T22; T23 sau T25 — đợt 16/17; C-06) |
| 2 | S3 | `tasks.md:3`, R24 (lượt 1) | T26/T27 của điều phối viên bị `next` suy thành `implementer` | R24 thêm `điều phối viên` | Đã xử lý (`tasks.md:55–56` cột Agent `điều phối viên`; R24 `analysis.md:193`; 4.3 #14; TS-162) |
| 3 | S4 | `tasks.md:285` (T7) vs TS-125 | lệch cách kiểm TS-125 | thống nhất | Đã xử lý (TS-125 tự động, fixture `next-rerun`) |
| 4 | S3 | `tasks.md:45` (T16: `steps/1-2`), `:60` (T31: `steps/1-2-phan-tich.md`, `feature-analysis.md`), `:992` ("`waves` xếp khác đợt") | T16 và T31 cùng sửa `steps/1-2-phan-tich.md` mà không có phụ thuộc. Hiện chúng nằm ở đợt 7 và 8 chỉ vì T31 chờ T30. Điều phối viên chạy lại `waves` sau mỗi task: nếu T30 xong khi T16 còn `doing`, T31 thành sẵn sàng → hai agent sửa cùng một file | analyst: T31 phụ thuộc thêm T16 (hoặc ngược lại); với `feature-analysis.md` thì T17 đã đứng sau T31 qua chuỗi T12, không cần thêm | Đã xử lý (`tasks.md:60` T31 phụ thuộc T16, T30; `waves` đợt 7 T16 → đợt 8 T31) |
| 5 | S3 | `tasks.md:57` (T28 cỡ M), `:58` (T29 cỡ M) | T28 gồm dữ liệu 13 pipeline, 5 loại cổng mới ở sh + ps1 và 13 fixture (TS-128…TS-140, nhiều fixture có 4–8 trạng thái). T29 gồm 10 pipeline, 6 cổng, 4 kiểu kiểm, 10 fixture. Mỗi task vượt "M ≤ ~1 ngày", nên khó review code và khó sửa khi FAIL (`Review code: Có`) | analyst: tách T28 thành (a) cổng/kiểu kiểm mới + fixture cổng và (b), (c) dữ liệu pipeline theo 2 đợt; T29 tách cổng loại B ↔ dữ liệu. Các phần vẫn nối tiếp (chung `flow.conf`, `conformance.sh`) | Đã xử lý (`tasks.md:57–58`, `:61–64`: T28 cổng nhóm A · T32 7 pipeline · T33 6 pipeline · T29 cổng loại B + khai báo · T34 5 pipeline · T35 4 pipeline, mỗi task M ≤ ~7 fixture; nối tiếp đợt 9–14) |

## Đề xuất thêm (không chặn)
- Đường găng nay 19 đợt. Có thể tách case `next` ra file riêng trong `tests/` mà `conformance.sh` gọi tới, để T8–T11 không phải chờ T28–T29 chỉ vì chung file.
- Trong lúc làm task, chạy `CONF_SECTION=<case>` (`conformance.sh:25`); chạy cả bộ chỉ ở Done khi.

<!-- Các mục "Review code T<n>" dưới đây là review code từng task (giai đoạn code T<n>, 2026-12-03), độc lập với Kết luận
     review kế hoạch ở đầu file. Lỗi máy (lint, conformance, sh ↔ ps1 từng byte) đã do verifier chạy — đọc
     handoff/verify-T<n>.md và changelog/T<n>.md, không chạy lại. Mã soát: R1–R6 của roles/tech-lead.md Việc 2. -->

## Review code T1
- **Đã review:** `git diff HEAD` phần T1 theo `changelog/T1.md`: `pipeline-check.sh` `table_with` (dòng 146–155) + `check_system_impact` (dòng 414); `pipeline-check.ps1` `Get-TableWith` (dòng 172–184) + `Test-SystemImpact` (dòng 271); `conformance.sh` `sys_impact_fixture` + 3 bước (dòng 1097–1128). Bằng chứng hai chiều: `changelog/T1.md` mục "Bằng chứng hai chiều".
- **Kết luận:** ĐẠT

| # | Câu hỏi | Đánh giá | Bằng chứng |
|---|---|---|---|
| R1 | Đúng thiết kế | Đạt | thêm hàm phụ, `table()` không đổi (`pipeline-check.sh:134–144`), chỉ `check_system_impact` dùng — đúng "Ngoài phạm vi" của T1 |
| R2 | Rule conventions | Đạt | CODE-01 (BOM giữ — verifier), CODE-03 (sh + ps1 cùng thay đổi), CODE-05 (không regex mới), TEST-02 (FAIL bản cũ 7 lỗi → PASS) |
| R3 | Biên và lỗi | Đạt | không có bảng nào có cột `Khía cạnh` → bảng rỗng → báo đủ 7 khía cạnh thiếu (như trước); bảng khía cạnh trước/sau bảng thang mức đều chọn đúng; sh tiếp tục quét từ dòng kế tiếp nhưng bỏ dòng giữa bảng (`isrow && prev`) |
| R4 | Test đúng thứ | Đạt | 3 bước TS-121…TS-124, `expect "RESULT: FAIL (1 lỗi)"` bắt in trùng (`conformance.sh:1128`) |
| R5 | Đọc được | Đạt | `table_with`/`Get-TableWith` cùng cấu trúc, comment một dòng nói rõ hành vi |
| R6 | Không patch triệu chứng | Đạt | sửa gốc (chọn bảng theo cột), không nới kiểm |

### Phát hiện T1
| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |
|---|---|---|---|---|---|
| — | S4 | — | — | — | — |

## Review code T3
- **Đã review:** `git diff HEAD -- scope.conf` (khối 6 agent, `zone.handoff`/`initgap`/`checkpoints` trước `zone.docs`, dòng 52–57); `guard-scope.test.sh` (agent giả `narrow` qua `GUARD_SCOPE`, case gộp quyền, `@approved` v2); `process-pipelines.sh` `pipelines-scope`; mục "Phạm vi" sinh. Bằng chứng: `changelog/T3.md` mục 1–6 (FAIL 42/191 trên bản cũ → PASS 193).
- **Kết luận:** ĐẠT

| # | Câu hỏi | Đánh giá | Bằng chứng |
|---|---|---|---|
| R1 | Đúng thiết kế | Đạt | quyền khớp bảng Output T3 (`scope.conf:91–107`, `:123`); không agent ghi `checkpoints`; 9 khối cũ giữ (T23) |
| R2 | Rule conventions | Đạt | ARCH-04 (mục Phạm vi sinh bằng `agents-sync`), TEST-03, TEST-06 (`narrow` dùng bản sao `scope.conf` trong thư mục tạm, không đụng scope thật) |
| R3 | Biên và lỗi | Đạt | thứ tự vùng: `handoff`/`initgap`/`checkpoints` trước `zone.docs` (vùng đầu tiên khớp thắng); `@approved` không mở `locked`/`secret` (case TS-20); chỉ danh sách mới nhất |
| R4 | Test đúng thứ | Đạt | case đọc hẹp chuyển sang `narrow` giữ ý định (không mất phủ khi 6 agent đọc `*`); chiều FAIL từng nhóm quyền cấm (`changelog/T3.md` mục 4) |
| R5 | Đọc được | Đạt | comment đầu `scope.conf` nói rõ 6 agent + khối cũ tạm giữ |
| R6 | Không patch triệu chứng | Đạt | `guard-scope.sh` không đổi; không nới case cũ — case đổi agent đều có lý do trong changelog |

### Phát hiện T3
| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |
|---|---|---|---|---|---|
| — | S4 | — | — | — | — |

## Review code T4
- **Đã review:** `flow.conf` (61 dòng, dãy Feature + header); `templates/handoff.md`; `git diff HEAD -- agents-sync.sh agents-sync.ps1` (`FLOWBLK` ↔ `Get-FlowBlock`, bỏ/ghi khối `flow:begin…end`); mục "Output theo vai" sinh trong 6 agent. Kết quả máy: `handoff/verify-T5.md`…`verify-T7.md` (`agents-sync --check` PASS).
- **Kết luận:** ĐẠT

| # | Câu hỏi | Đánh giá | Bằng chứng |
|---|---|---|---|
| R1 | Đúng thiết kế | Đạt | 11 cột (gồm `<sau>`), người làm ∈ 6 agent, chỉ dãy Feature (BR-9, BR-16); template handoff đủ `Agent:`/`Bước:`/`Tạo bù:`/`Ghi hộ:` + 4 mục |
| R2 | Rule conventions | Đạt | ARCH-02 (bản sinh chỉ qua `agents-sync`), ARCH-03 (sh ↔ ps1 cùng output — checksum trong step `agents_flow`), CODE-06 (sh in bằng `printf '%s\n'`/awk `print`) |
| R3 | Biên và lỗi | Đạt | sai số cột / người làm không có file nguồn → ERROR theo thứ tự dòng, không ghi gì (sh: `ERR`/`WHO`, ps: `$flowErrs`); agent không có dòng → không có mục; CRLF bỏ (`sub(/\r$/…)`); sinh lại bỏ khối cũ trước khi ghi |
| R4 | Test đúng thứ | Đạt | `process-flow-conf` có chiều FAIL trên bản sao (`planner`, cổng lạ, template không có); `process-handoff-template` thử 31 dòng / thiếu mục |
| R5 | Đọc được | Đạt | header `flow.conf` giải thích từng cột, tập cổng, tập kiểu kiểm |
| R6 | Không patch triệu chứng | Đạt | — |

### Phát hiện T4
| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |
|---|---|---|---|---|---|
| — | S4 | — | — | — | — |

## Review code T5
- **Đã review:** `pipeline-check.sh` vùng `# next:begin`…`# next:end` (dòng 2212–2605: `NXROWS`, `NXPART`, `NXFIND`, `NXFACT`, `nx_gate(s)`, `nx_plan`, `nx_check`, `nx_one`, `cmd_next`), `verify_run`, `slug_pipe`; `pipeline-check.ps1` `Get-NxOne`, `Invoke-Next` và hàm `*-Nx*`; `reference/pipeline-check.md`, `SKILL.md`. Kết quả máy: `handoff/verify-T5.md` (lint PASS, sh = ps1, TS-165 hai chiều).
- **Kết luận:** ĐẠT

| # | Câu hỏi | Đánh giá | Bằng chứng |
|---|---|---|---|
| R1 | Đúng thiết kế | Đạt | bộ máy duyệt dữ liệu, không nhánh theo tên Pipeline (TS-165); chỉ đọc (dùng lại `verify_run` trong cùng tiến trình, `nx_verr` một lần/hồ sơ); nhiều hồ sơ một khối `==` mỗi hồ sơ (R15) |
| R2 | Rule conventions | Không đạt (#1) | CODE-06: dữ liệu người dùng in bằng `echo` |
| R3 | Biên và lỗi | Đạt | thiếu `analysis.md` → suy Pipeline từ slug, không đoán (BR-9 dòng 1); Pipeline chưa khai báo → FAIL hoặc giao analyst; cổng/kiểu kiểm chưa hỗ trợ → `RESULT next: FAIL` exit 1 (không im lặng); S2 "Chấp nhận" chỉ nhận khi có `user (yêu cầu|quyết định|đồng ý)` |
| R4 | Test đúng thứ | Đạt | fixture dạng dữ liệu, so sh ↔ ps1 một lần gọi; `nbranch` bắt nhánh tên Pipeline (verify-T5 #1) |
| R5 | Đọc được | Đạt | mỗi khối awk có comment đầu vào/ra; tên `nx_*` nhất quán |
| R6 | Không patch triệu chứng | Đạt | lỗi PS 5.1 `Test-Path` với `<` `>` xử lý có comment lý do (`pipeline-check.ps1` trong `Get-NxOne`) |

### Phát hiện T5
| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |
|---|---|---|---|---|---|
| 1 | S3 | `pipeline-check.sh:2599` (`echo "== $nxd"`), `:2595`, `:2600` (`echo "… $NXWHY"`) | CODE-06: in dữ liệu (đường dẫn hồ sơ do người gọi đưa vào) bằng `echo`. Dash (`/bin/sh` của Ubuntu) diễn giải `\`: đường dẫn kiểu Windows `docs\features\x` → `\f` thành form feed, output sh khác ps1 (ARCH-03). Git Bash dùng bash nên test hiện tại không lộ | implementer: đổi thành `printf '== %s\n' "$nxd"`, `printf 'FAIL %s\n' "$NXWHY"`…; thêm bước `next-multi` với đường dẫn có `\` (hoặc chạy `dash` nếu có) — FAIL trên bản cũ dưới dash / PASS bản sửa (TEST-02) | Mở |

## Review code T6
- **Đã review:** `pipeline-check.sh` `NXTASK` (dòng 2402–2484), `nx_istask`, `nx_tasks`, `nx_check` nhánh `tasks|tasks:*` (dòng 2527–2533), `check_tasks` cột `Agent`/`Review code` (dòng 818–827), `WAVES` dòng `NXT`; `pipeline-check.ps1` `Invoke-NxTasks` (dòng 2813–2873), `Get-NxZones`, `ConvertTo-NxGlobRx`, `Get-NxInferAgent`, `Get-WavesData`; `flow.conf` nhóm 6–8; `templates/task-breakdown.md`, `steps/5-break-task.md`. Kết quả máy: `handoff/verify-T6.md` (lint PASS, 30 FAIL thuộc T6 trên bản cũ). Đối chiếu thực tế: `pipeline-check.sh next docs/features/agent-consolidation` (2026-12-03) → `∥ NEXT implementer · task T16`, `∥ NEXT implementer · task T30`, `RESULT next: 2 việc`.
- **Kết luận:** ĐẠT (user chọn A; `next_review_done` + `tasks:<lăng kính>` kiểm mục Review code T<n>)

| # | Câu hỏi | Đánh giá | Bằng chứng |
|---|---|---|---|
| R1 | Đúng thiết kế | Đạt | khớp BR-9 dòng 10–11 như đang viết: `todo` sẵn sàng theo `waves` → agent theo cột `Agent`; `doing` + `handoff/T<n>.md` → verifier ∥ reviewer khi `Review code=Có`; thiếu cột → suy theo vùng + WARN (R24, R30) |
| R2 | Rule conventions | Đạt | CODE-03 (sh + ps1), CODE-05 (glob → regex ERE tự dựng, không `\d`); `waves` không đổi output (TS-84, verify-T6) |
| R3 | Biên và lỗi | Đạt | task `done` + `Review code: Có` thiếu mục → vẫn giao reviewer (`next-12r`, TS-162) |
| R4 | Test đúng thứ | Đạt | fixture theo tên acceptance (`next-10a`…`next-12`), `tasks_agent_column`, `tasks_review_code_column`, chiều FAIL trên bản cũ |
| R5 | Đọc được | Đạt | comment đầu `NXTASK` nêu đầu vào/ra; `infer` ghi rõ luật R24 |
| R6 | Không patch triệu chứng | Đạt | — |

### Phát hiện T6
| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |
|---|---|---|---|---|---|
| 1 | S2 | (đã sửa) | `next` giao reviewer khi `done` thiếu mục; `tasks:tech-lead` đọc `reviews/tech-lead.md` | Đóng (user chọn A, conformance `next_review_done` PASS) |

## Review code T7
- **Đã review:** `pipeline-check.sh` `check_gates` (P1, dòng 919–951), `HANDOFF` + `check_handoff` (dòng 956–1022), `reviews_unknown` (dòng 1024–1032), gọi trong `verify_run`, `check_report`, `cmd_freeze`; `nx_fin` (tạo bù), `nx_owner`; `pipeline-check.ps1` `Test-Gates` (dòng 518–553), `Get-DirNames`, `Test-Handoff` (dòng 715–775), `Get-ReviewsUnknown`, `Complete-Nx`; `flow.conf` dòng `review-T<n>` (P2). Kết quả máy: `handoff/verify-T7.md` (lint PASS, `verify --stage plan` PASS sh/ps1, chiều FAIL 8 lỗi handoff).
- **Kết luận:** ĐẠT

| # | Câu hỏi | Đánh giá | Bằng chứng |
|---|---|---|---|
| R1 | Đúng thiết kế | Đạt | handoff có mặt mới kiểm (U4); chủ bước theo `flow.conf` + cột `Agent` của task; `Tạo bù:`/`Ghi hộ:` đúng BR-15, R19b; tạo bù chỉ gắn vào dòng của 6 agent; WARN `reviews/` lạ không đổi dòng NEXT (BR-13) |
| R2 | Rule conventions | Đạt | CODE-03; CODE-05 (`[0-9]{4}` ở ps1, `[0-9][0-9][0-9][0-9]` ở awk); CODE-06 (`printf` ở `reviews_unknown`) |
| R3 | Biên và lỗi | Đạt | dòng trong comment HTML (kể cả nhiều dòng) bỏ qua — ghi chú của template không bị tính là `Tạo bù`; `Agent:` rỗng = thiếu; Pipeline chưa có dòng → chỉ kiểm cấu trúc; thứ tự liệt kê file sh (glob, LC_ALL=C) = ps1 (`Get-DirNames`) |
| R4 | Test đúng thứ | Đạt | `handoff-checks` phủ 30/31 dòng, thiếu mục, sai chủ, `Tạo bù` sai, `Ghi hộ` sai dạng, tên lạ; `plan_frozen` cho P1; TS-92 fixture cũ không đổi |
| R5 | Đọc được | Đạt | comment P1 nêu lý do (freeze tự ghi lại acceptance.md) |
| R6 | Không patch triệu chứng | Đạt | P1 sửa gốc (FAIL giả do `cmd_freeze` ghi lại acceptance.md), giữ kiểm chặt cho lệnh `freeze` (`GATES_STRICT`) |

### Phát hiện T7
| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |
|---|---|---|---|---|---|
| 1 | S4 | `pipeline-check.sh:1029` | `case " $LENSES … " in *" ${rb%.md} "*` nhận cả tên có dấu cách trùng hai lăng kính liền nhau (vd `qc-manager tech-lead.md` không bị WARN ở sh, ps1 có WARN) — sh ≠ ps1 ở biên rất hiếm | implementer (tuỳ chọn): so từng lăng kính bằng vòng lặp thay vì `case` trên chuỗi nối | Mở |

## Đề xuất thêm — review code (không chặn)
- T6/T7: dòng `verify-T<n>`/`review-T<n>` vẫn in khi `handoff/verify-T<n>.md`/`handoff/review-T<n>.md` đã có (task còn `doing`) — đúng BR-9 dòng 11 (điều phối viên đặt `done`), nhưng dễ giao lại việc đã xong. Nếu chọn (A) ở T6 #1, có thể xét luôn: chỉ in lại khi handoff kiểm cũ hơn `handoff/T<n>.md` (lăng kính `solution-architect` nên xem nếu đổi BR-9).
- P1 (T7) bỏ so thời gian `reviewer-plan` sau freeze: verifier đã nêu rủi ro (verify-T7), điều phối viên đã quyết — không chấm lại.
