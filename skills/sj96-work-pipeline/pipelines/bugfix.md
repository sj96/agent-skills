# Pipeline: Sửa lỗi / hotfix

Dùng khi hành vi **sai so với yêu cầu/thiết kế đã có**. Yêu cầu đổi (muốn hành vi mới) là Feature, không phải sửa lỗi.
Tài liệu: `docs/features/bug-<id>/` (id = Jira key hoặc ngày + từ khoá) — cùng bộ file, cùng `pipeline-check` như Feature.

| # | Bước | Làm gì | Ra |
|---|---|---|---|
| 1 | Tiếp nhận | Đọc báo lỗi (Jira, log, user) **và code base của luồng lỗi** (mục 6.0: phiên bản đang lỗi, điểm vào, file/symbol đã đọc, test hiện có); xác định **yêu cầu/thiết kế bị vi phạm** (R-/BR-, tài liệu, spec) — đó là expected. Không có nguồn nói hành vi đúng là gì → hỏi user, không tự định nghĩa. Tra knowledge 1 lần theo triệu chứng | `analysis.md`: mục 3 = ai bị lỗi ảnh hưởng (U = nhu cầu bị hỏng), 3.3 = các thao tác thật dẫn tới lỗi và người dùng thấy/mất gì (quan sát bằng tái hiện, log, ticket), 3.4 = sửa xong người dùng làm/thấy gì; mục 4 = luồng lỗi; mục 5 = R bị vi phạm |
| 2 | Tái hiện | **Sau** khi có luồng lỗi (mục 4) — không song song với tiếp nhận. Viết **test tái hiện FAIL** trước khi sửa: unit test (`B<n> ...`, `implementer`) nếu lỗi ở logic — file test thuộc Output của `T1` khi break task, changelog ghi vào `changelog/T1.md`; scenario Gauge (`qc-engineer`) nếu lỗi ở luồng — spec là file kế hoạch, đóng băng cùng acceptance. Không tái hiện được → BLOCKED, báo user cần gì (dữ liệu, môi trường, thiết bị) | test FAIL + output |
| 3 | Root cause + phạm vi | Root cause **có bằng chứng** (dòng code, log, dữ liệu); lỗi nằm ở tầng nào — kiến trúc / hệ thống / logic (mục 6); tìm bằng công cụ các chỗ khác cùng pattern; bảng ảnh hưởng mục 7 cho phần sẽ sửa; mục 8: sửa xong người dùng nhận lại được gì; **mức độ ảnh hưởng hệ thống** của bản sửa (mục 7, 7 khía cạnh + mức tổng — script bắt buộc) | `analysis.md` mục 6–7 |
| 4 | Acceptance 🔒 | Scenario lỗi (expected theo yêu cầu gốc) + regression mỗi phụ thuộc trong bảng ảnh hưởng + chỗ cùng pattern (sửa luôn hoặc mục "Debt:" có mức — điều phối viên ghi `docs/debt.md`); mức ảnh hưởng **Cao** trở lên: thêm scenario thử rollback trên môi trường test + regression của từng consumer/service bị chạm, biện pháp (flag, theo dõi) thành task | `acceptance.md` |
| 5 | Break task | Thường 1–2 task S; `T1` nhận test tái hiện (dòng `tạo` file test trong Output) | `tasks.md` |
| — | **Checkpoint** | Trình bày root cause + acceptance + task → user xác nhận → `freeze` | |
| 6 | Sửa | Sửa gốc, không patch triệu chứng; changelog từng file (Vì sao = `B<n>`/R-id) | |
| 7 | Kiểm thử | Test tái hiện PASS, lượt chạy cuối theo phạm vi (task + phần bị ảnh hưởng), `verify --stage done` | |
| 8 | Release | `CHANGELOG.md` mục `### Fixed`; ghi `tasks.md` "Lịch sử lỗi & rà soát"; lesson nếu lỗi dùng lại được | |

**Hotfix** (lỗi production cần gấp, user nói rõ "gấp"): được gộp checkpoint thành 1 tin nhắn ngắn (root cause + cách sửa + **mức ảnh hưởng hệ thống** + scenario) và làm ngay khi user đồng ý. Mức ảnh hưởng **Nghiêm trọng** thì không gộp: trình bày đủ biện pháp và chờ user duyệt riêng. **Không** bỏ test tái hiện, không bỏ lượt chạy cuối. Phần làm tắt (tài liệu, refactor, chỗ cùng pattern) → điều phối viên ghi dòng `docs/debt.md` có hạn ngay trong release.

Không làm: sửa test/scenario cho khớp hành vi lỗi; sửa "tiện tay" ngoài phạm vi bảng ảnh hưởng.

**Review và kế hoạch tổng:** `analysis.md` mục 2 ghi `Pipeline: Sửa lỗi`. Trước checkpoint: `reviewer` · lăng kính `tech-lead`, `qc-manager` (+ `solution-architect`, `technical-consultant` khi mức ảnh hưởng Cao trở lên; + `ui-ux-engineer` khi đổi UI) rồi cổng `reviewer-plan`; trước khi báo xong: `reviewer-done`. Hạng mục có trong `docs/work-plan.md`. Lỗi lộ ra kiến trúc không đáp ứng (mục 6.4) → không vá tạm: báo user, `analyst` (kế hoạch tổng) thêm hạng mục refactor (hotfix vẫn được vá tối thiểu, điều phối viên ghi `docs/debt.md`).

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Sửa lỗi của bảng "Giao việc theo pipeline".
