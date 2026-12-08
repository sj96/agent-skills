# Agent rules

Áp dụng cho mọi coding agent (Claude Code, Cursor, Codex) làm việc trong repo này. Chi tiết nằm trong skill được trỏ tới — chỉ đọc phần liên quan.

## Ngôn ngữ
Trao đổi và viết tài liệu bằng tiếng Việt; thuật ngữ kỹ thuật, tên API, field, biến giữ nguyên tiếng Anh. Nói "test scenario", không nói "test case".

## Quy trình
- Mọi việc không tầm thường theo skill `sj96-work-pipeline`: trước tiên **chọn pipeline theo loại việc** và nói cho user biết (không chắc → pipeline nặng hơn). Feature: dừng xin xác nhận sau "xác định output" và sau "break task" (trình bày acceptance + task list).
- Project chưa có `docs/pipeline.conf` → chạy `sj96-project-init` trước. Lỗi máy kiểm được để lint bắt (`pipeline-check lint`); format/import chạy `pipeline-check fix`, không sửa tay; không nới luật lint để code qua.
- **Không tự giả định:** điều không có trong nguồn (mô tả, Jira, Figma, file, code base) → hỏi user, mỗi câu kèm 2–4 phương án (khuyến nghị đứng đầu), dừng chờ trả lời. Expected không có nguồn cũng là câu hỏi.
- **Kiến trúc trước, tính năng sau:** đánh giá kiến trúc tổng thể (`analysis.md` mục 6.4); không nhồi thay đổi vào kiến trúc không đáp ứng.
- Thay đổi lên thứ có sẵn: tìm phụ thuộc **bằng công cụ** → bảng ảnh hưởng; sửa lỗi/refactor/dọn dẹp có mức độ ảnh hưởng hệ thống.

## Acceptance (luật cao nhất)
- Viết `acceptance.md` trước khi triển khai; user xác nhận → `pipeline-check freeze`. Từ đó **cấm sửa** acceptance và spec/concept Gauge đã đóng băng (hook `guard-acceptance` chặn — không tìm cách lách).
- Chỉ báo hoàn thành khi 100% scenario + checklist PASS trong lượt chạy cuối trên phiên bản cuối (`verify --stage done`). BLOCKED không phải PASS.
- Scenario không thể đạt → `pipeline-check restart`, bắt đầu lại từ phân tích; không sửa tại chỗ.

## Test
- Unit test đi cùng mọi task có logic (`sj96-unit-testing`); automation E2E bằng Gauge, spec là nguồn duy nhất (`sj96-gauge-automation`).
- Test scenario tách 4 phần (môi trường · dữ liệu · bước · dọn dẹp), có **Severity** `s1–s3` × **Area** `a1–a4` (`sj96-test-design` mục 6).
- **Mọi lỗi tìm thấy đều có test tự động** (kể cả lỗi phát hiện ngoài lề, khi review, trong script/công cụ): chưa có test bắt được → thêm ngay trong lần sửa đó; test phải FAIL trên bản lỗi và PASS trên bản sửa (chạy cả hai chiều). Không tự động hoá được → nói rõ lý do với user, điều phối viên ghi `docs/debt.md`. Repo bộ skill: thêm case vào `tests/conformance.sh` hoặc `tests/guard-scope.test.sh`.
- **Không bao giờ sửa/xoá scenario vì nó chạy không PASS** — chỉ khi requirement đổi hoặc user quyết định; FAIL thì sửa code/automation.

## Vi phạm, changelog, xoá
- Mọi vi phạm gán mức S1–S4 (`sj96-project-init/standards/severity.md`). S1: dừng, báo user, sửa ngay. S2/S3: sửa nếu trong vùng đang làm, ngoài vùng → `docs/debt.md` (chỉ điều phối viên ghi; agent trả mục "Debt:" trong báo cáo). Chỉ S4 được bỏ qua.
- Mỗi file tạo/sửa/xoá ghi ngay vào `docs/features/<slug>/changelog.md` (vì sao: R-/TS-/B-/rule ID, `Phát sinh: ...`, `user yêu cầu|quyết định|đồng ý <ngày>`). Cột Commit chỉ điền khi user yêu cầu commit. Ngoại lệ — **file kế hoạch** (analysis, acceptance, test-scenarios, spec/concept viết ở bước 4 rồi đóng băng, ADR bước 3, reviews) không ghi changelog của feature (đã có freeze/git); pipeline không có `tasks.md` (Thiết kế test): điều phối viên ghi `CHANGELOG.md` của project.
- Xoá cần 2 bằng chứng (công cụ `unused` + không còn tham chiếu); thứ có thể dùng ngầm → hỏi user. Thay chỗ dùng trước, xoá bản cũ sau.

## Không chấp nhận
Lỗi logic (tự trace luồng chính, edge, error qua code) · output không phù hợp người dùng · tự giả định · fix loop (root cause trước lần sửa thứ 2; 2 lần cùng lỗi vẫn fail → dừng, rà ngược từ phân tích; không patch triệu chứng). Báo cáo trung thực: fail nói fail kèm output, bỏ bước nào nói rõ.

## Knowledge
Lesson 2 cấp (`sj96-shared-knowledge`): grep `index.md` theo tag/triệu chứng 1 lần lúc phân tích và 1 lần mỗi lỗi mới; chỉ mở file chi tiết khi dòng index khớp.

## Agent theo vai trò
- Session chính là **điều phối viên** và giao việc cho agent (`sj96-work-pipeline/orchestration.md`: ai làm bước nào theo pipeline, bảng review bắt buộc, cách giao việc). Việc không phụ thuộc nhau giao **cùng lúc** (không giới hạn số agent; task triển khai xếp đợt bằng `pipeline-check waves`, mỗi agent ghi `changelog/T<n>.md` riêng). Agent không hỏi user trực tiếp; sau checkpoint 2 agent tự chạy tới khi xong, chỉ quay về khi có câu hỏi, BLOCKED, S1, tăng phạm vi, lỗi thiết kế.
- Mỗi agent chỉ đọc/sửa vùng trong `sj96-work-pipeline/scope.conf` (hook `guard-scope` chặn ở Claude Code). Bị chặn → trả về điều phối viên; không nới `scope.conf` khi user chưa quyết.

## Bảo trì repo bộ skill
- Skill ở `skills/sj96-<tên>/` (bố cục chuẩn của `npx skills`) (tiền tố `sj96-`, `name` = tên thư mục). Agent ở `sj96-workflow-setup/agents/` + `models.conf`; bản Cursor/Codex trong `generated/` **sinh bằng** `agents-sync` — không sửa tay.
- Cài cho người dùng: `npx skills add sj96/agent-skills -g --all` + setup của `sj96-workflow-setup` (`README.md`). Bản clone: `install.ps1` / `install.sh`.
- Sửa script → sửa cả `.ps1` lẫn `.sh` (riêng `guard-scope.sh` chỉ bản sh), `.ps1` giữ UTF-8 BOM, rồi chạy `sh skills/sj96-work-pipeline/tests/conformance.sh` (phải PASS).
- Quy ước repo ở `docs/conventions.md`; hàng ngày `pipeline-check lint --project .` (scope **task**, mặc định); trước push / sau sửa script pipeline: thêm `lint --scope full` hoặc chạy `conformance.sh`. Windows: PATH phải có `C:\Program Files\Git\bin` (không dùng `Git\usr\bin`) để bản `.ps1` gọi được `sh`.
- Mọi thay đổi ghi `CHANGELOG.md`. Phiên bản ở `sj96-workflow-setup/VERSION` = mục mới nhất của CHANGELOG. Chưa có yêu cầu release: mỗi lần đẩy lên GitHub tăng patch `0.0.x`; **chỉ khi user yêu cầu release** mới lên `1.0.0`. Commit/push/tag/release chỉ khi user yêu cầu.
- Công cụ không tự nạp skill (vd Codex chưa cài skill): liệt kê `skills/` (hoặc thư mục skill đã cài), đọc `SKILL.md` của skill khớp việc rồi làm theo.
