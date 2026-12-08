# Bước 6–8 — Triển khai, kiểm thử, release

> Thuộc skill `sj96-work-pipeline` (khung chung ở `SKILL.md`). Đường dẫn `templates/`, `scripts/`, `pipelines/` tính từ thư mục skill.

## 6. Triển khai

- **Giao việc theo `pipeline-check next <feature>`:** mỗi dòng `NEXT` (task `T<n>` cho `implementer`/`qc-engineer` theo cột `Agent`, `verify-T<n>` cho `verifier`, `review-T<n>` cho `reviewer` khi `Review code: Có`) là một việc; nhiều dòng = giao cùng lúc. Agent đọc mục Chi tiết của task + handoff được trỏ, tạo file chưa có bằng `cp <template> <output>` rồi Edit (không đưa nội dung qua stdin/heredoc), xong ghi `handoff/T<n>.md` (hoặc `verify-T<n>.md`, `review-T<n>.md` — tên theo cột handoff của dòng trong `flow.conf`) theo `templates/handoff.md` (≤ 30 dòng, chạy lại thì ghi đè). Dòng `NEXT` có `tạo bù: handoff/<bước>.md` → agent đó ghi bù handoff của bước trước (`Agent:` = chủ bước, thêm `Tạo bù: <agent> <ngày>`).
- Thứ tự và song song theo `pipeline-check waves <feature>` (đợt = phụ thuộc đã xong + không chung file; giao mọi task "Giao ngay" cùng lúc — [orchestration.md](../orchestration.md) mục Song song). Trạng thái trong `tasks.md` (`todo` → `doing` → `done`, `blocked (<lý do>)`) do điều phối viên ghi; agent làm task báo lại, không tự sửa `tasks.md`. Mỗi task: chỉ đọc mục Chi tiết của task đó; làm đúng bảng Output; xong thì tick từng dòng "Done khi" — thiếu dòng nào thì chưa `done`.
- **Changelog ngay khi thay đổi xong** — agent làm task T<n> ghi vào `changelog/T<n>.md` của feature (cùng cột với `templates/changelog.md`; không ghi thẳng `changelog.md` để các task song song không đè nhau); điều phối viên chạy `pipeline-check merge-changelog <feature>` trước lượt chạy cuối. Nội dung: mỗi file tạo/sửa/xoá một dòng — task, thao tác, đường dẫn, thay đổi gì, vì sao (R-/TS-/B-/rule ID), commit. Đổi tên = `xoá` cũ + `tạo` mới. Thay đổi ngoài bảng Output của task → vẫn ghi, cột Vì sao là `Phát sinh: <lý do>`, và báo user. Quyết định của user ghi đúng dạng `user yêu cầu|quyết định|đồng ý <ngày>` (lint không nhận chữ "user" đơn lẻ).
- **File kế hoạch không ghi changelog của feature:** `analysis.md`, `acceptance.md`, `test-scenarios.md`, spec/concept viết ở bước 4 rồi đóng băng, ADR viết ở bước 3, `reviews/`, `handoff/` — đã truy vết bằng `freeze.ini` (hash) và git; tác giả của chúng (`analyst`, `qc-engineer`, `reviewer`; `handoff/` do agent của từng bước/task) không ghi changelog cho chúng — kế hoạch chưa có T-id, handoff chỉ là bàn giao. Changelog chỉ cho file đổi khi triển khai task (bước 6 trở đi, kể cả test tái hiện của pipeline Sửa lỗi — thuộc `T1`). Pipeline không có `tasks.md` (Thiết kế test): điều phối viên ghi `CHANGELOG.md` của project.
- **Cột Commit** để trống cho tới khi user yêu cầu commit; lúc commit theo yêu cầu, điền hash vào mọi dòng thuộc commit đó. Không tự commit để có hash.
- Sắp sửa/xoá một thứ có sẵn **chưa có trong bảng ảnh hưởng** (phát hiện khi đang code) → dừng, tìm phụ thuộc như bước 3, **trả về điều phối viên** (mục "Phát sinh": dòng bảng ảnh hưởng + task/scenario xử lý đề xuất) — điều phối viên ghi `analysis.md` mục 7/`tasks.md` và báo user nếu phạm vi tăng. Không sửa "tiện tay" thứ dùng chung.
- Import và định dạng **giao cho công cụ**: viết code xong chạy `pipeline-check fix`, không tự sắp xếp import, xoá import thừa hay căn chỉnh format bằng tay. Chỉ tự viết import khi stack không có công cụ thêm import thiếu.
- Tuân `docs/conventions.md`. Rule `lint` để lint bắt; trước khi báo xong task, tự soát **chỉ các rule `review`** liên quan. Mỗi phát hiện khi soát/review ghi kèm **mức độ** (S1–S4, `sj96-project-init/standards/severity.md`); trong code của task thì mọi mức đều phải sửa.
- **Vi phạm có sẵn phát hiện trên đường đi** (không do task này gây ra): phân mức trước rồi xử lý theo mức — **S1** dừng, báo user ngay; **S2/S3** nằm trong vùng task đang sửa thì sửa luôn (thêm vào Output + changelog, Vì sao = rule ID), ngoài vùng thì trả mục "Debt:" (vị trí, rule, mức, xử lý, hạn đề xuất) — điều phối viên ghi `docs/debt.md`; **S4** để `fix`/bỏ qua. Không im lặng bỏ qua vi phạm S1–S3.
- Không mở rộng scope ngoài task list; phát hiện việc mới → trả về điều phối viên (mục "Phát sinh"); điều phối viên ghi `tasks.md` mục "Phát sinh" và báo user.
- Test truy vết được: unit test bắt đầu bằng ID quy tắc (`R`/`BR`/`TS`/`B`), scenario Gauge mang tag `ts-<n>`. Sửa bug → viết unit test tái hiện trước khi sửa. **Mọi lỗi tìm thấy** (cả lỗi phát hiện ngoài lề task, khi review, trong script/công cụ của project) mà chưa có test tự động bắt được → thêm test ngay trong lần sửa, kiểm cả hai chiều: FAIL trên bản lỗi, PASS trên bản sửa. Không tự động hoá được → trả lý do + mục "Debt:" về điều phối viên (điều phối viên ghi `docs/debt.md`, báo user).

## 7. Kiểm thử

- Sau mỗi task: chạy `fix` rồi `lint` trước (rẻ, máy kiểm — gồm unit test, coverage, `gauge validate`), PASS rồi mới chạy các scenario task đó nhận (Gauge: `npx gauge run specs/<nhóm>/<tính năng>`). Lỗi lint còn lại sau `fix` → sửa code, **không sửa luật lint** (xem skill `sj96-project-init`).
- Automation: `pipeline-check run e2e` (nhóm `e2e.*`) trên môi trường/thiết bị đã thống nhất. Feature đụng module lõi → `pipeline-check run mutation` trước Release.
- **Lượt chạy cuối (bắt buộc)** — phạm vi = **task + phần liên quan bị ảnh hưởng**, sau thay đổi cuối cùng:
  - `lint` của toàn project (unit test, coverage, type, `gauge validate` — rẻ, máy chạy);
  - mọi scenario trong `acceptance.md` + mọi scenario regression trong bảng ảnh hưởng (`analysis.md` mục 7) + scenario hiện có bị ảnh hưởng (bảng con mục 7) — **không** bắt buộc chạy cả suite E2E của các feature không liên quan;
  - scenario Gauge của phạm vi trên PASS **3 lần liên tiếp**; lần cuối sinh báo cáo JSON (`json-report` trong `manifest.json`) mà `verify --stage done` đối chiếu — báo cáo phải chứa đủ các tag `ts-*` của acceptance với trạng thái `passed` và mới hơn mọi file đã đổi;
  - checklist trên phiên bản cuối.
  Ghi từng kết quả vào `tasks.md` mục "Kết quả acceptance" kèm bằng chứng (output lệnh, tên test, đường dẫn báo cáo Gauge, screenshot). Thay đổi bất kỳ sau lượt chạy cuối → chạy lại.
- Chạy `verify --stage done`. Lượt của `verifier` đứng trước cổng `reviewer-done`: lỗi **duy nhất** được phép còn là thiếu/cũ `reviews/reviewer-done.md` (ghi rõ trong báo cáo); điều phối viên chạy lại sau `reviewer-done`. FAIL → chưa được báo hoàn thành; hash lệch → dừng, báo user.
- Token để dành cho cái máy không kiểm được: **logic** theo từng luồng, không chỉ "chạy được". Mobile: khám phá/thăm dò trên thiết bị bằng ARTEMIS/ADB theo rule ARTEMIS; scenario `gauge` vẫn lấy kết quả từ lượt chạy Gauge.
- Scenario FAIL → sửa **output**, không sửa scenario. Áp dụng quy tắc fix loop bên dưới.
- Scenario bị chặn bởi môi trường (thiếu thiết bị, thiếu quyền, server dev chết) → trạng thái `BLOCKED`, báo user cần gì. BLOCKED không phải PASS: chưa được báo hoàn thành.

## 8. Release

Điều kiện vào bước này: `lint` PASS và `verify --stage done` PASS.

- Tóm tắt thay đổi, bảng kết quả acceptance (tỉ lệ PASS, link bằng chứng), rủi ro còn lại.
- **CHANGELOG.md của project** (gốc repo, định dạng Keep a Changelog): thêm 1 mục cho feature — `### Added` (tạo), `### Changed` (sửa), `### Removed` (xoá), mỗi dòng ngắn gọn ở mức người dùng/dev đọc được + link `docs/features/<slug>/changelog.md` để truy chi tiết từng file.
- **Sổ nợ** (điều phối viên ghi, từ mục "Debt:" trong báo cáo các agent): `docs/debt.md` cập nhật — dòng đã sửa trong feature chuyển `done` (ghi feature/commit), dòng mới phát hiện đã có mức, xử lý, hạn. Liệt kê trong tóm tắt release.
- **Không để rác:** nhóm lint `unused` PASS; mọi mục "Thứ sẽ bị thay thế / không còn dùng" đã có dòng `xoá` trong changelog.
- Cập nhật `analysis.md` nếu thực tế khác phân tích ban đầu (`acceptance.md` vẫn giữ nguyên).
- **Dọn acceptance cũ:** có `acceptance-v<n>.md` → `pipeline-check cleanup <feature>`: tóm tắt từng bản cũ (scenario bị bỏ/thêm/đổi, hash) vào `freeze.ini` rồi xoá file. Lịch sử đầy đủ vẫn còn trong git nếu đã commit.
- **Cảnh báo quy mô:** output `lint` có `WARN scale:` → nêu trong tóm tắt release, đề xuất user nâng cấp cấu trúc (skill `sj96-project-init`, mục "Nâng cấp cấu trúc"). Không tự nâng cấp.
- **Đúc kết knowledge** (chỉ khi `tasks.md` có entry "Lịch sử lỗi & rà soát" hoặc có lần bắt đầu lại): làm theo mục "Ghi" và "Giữ index gọn" của skill `sj96-shared-knowledge`. Liệt kê lesson mới/cập nhật/graduate trong tóm tắt release.
- Commit/push/publish chỉ khi user yêu cầu.
