# Bộ công cụ Rust cho agent (rust-toolkit) — Phân tích

> Nguồn: mô tả của user (2026-12-01) + 4 câu trả lời của user (2026-12-01, chép trong `docs/work-plan.md` mục "Quyết định của user") · code base `sj96/agent-skills` commit `2c38f07` · mã nguồn `npx skills` 1.9.1 (npm cache) · đo trên máy dev Windows 11 + Git Bash (2026-12-01)
> Trạng thái: Checkpoint 1 đã duyệt (user 2026-12-01); thêm quyết định: thư viện CLI `lexopt`; build chỉ trên CI (technical-consultant-options.md)
> Thứ tự phân tích: người dùng (mục 3) → luồng + yêu cầu (4–5) → kiến trúc → hệ thống → logic (6) → ảnh hưởng (7) → output đạt được (8).

Yêu cầu nguyên văn: "các agent đang thiếu knowledge và tool hỗ trợ. xây dựng các tool viết bằng rust để tối ưu chi phí, các tool đóng gói sẵn theo môi trường. mỗi việc cần có bộ test riêng, tránh phải xây dựng lại bộ test lặp lại".

## 1. Mục tiêu
- **Bài toán nghiệp vụ:** agent của bộ skill tốn thời gian và token cho việc máy làm được: mỗi tool call của subagent chờ hook shell/PowerShell 0,2–0,5 giây; tra knowledge, gom lỗi lint, tìm phụ thuộc, dựng hồ sơ việc và viết lại test scenario cùng một dạng đều làm tay. Người bảo trì phải giữ hai bản logic (`.sh` + `.ps1`, khoảng 7.600 dòng) luôn khớp nhau. Yêu cầu: một bộ công cụ Rust prebuilt theo OS/arch, nằm sẵn trong skill, thay toàn bộ script và thêm 4 tool mới; cộng bộ test mẫu theo loại việc để project tái dùng.
- **Định nghĩa thành công (đo được):** ba nhóm chỉ số so với baseline ở mục 3.3 (mục tiêu số cụ thể chờ câu hỏi Q1):
  1. **Độ trễ** hook và lệnh `pipeline-check` (ms/lần, đo cùng máy, cùng fixture).
  2. **Byte output agent phải đọc** cho cùng một việc (lint lỗi, tra lesson, tìm phụ thuộc, dựng hồ sơ); byte là đại diện cho token (Q2).
  3. **Số bản logic phải bảo trì:** từ 2 (sh + ps) xuống 1; toàn bộ kỳ vọng của bộ test hiện có vẫn PASS trên bản Rust.

## 2. Phạm vi
- **Pipeline:** Feature
- **Tính năng:** rust-toolkit
- **Đổi UI/UX:** Không <!-- CLI và hook; không có giao diện đồ hoạ. Định dạng output cho agent nằm ở R11–R14 -->
- **Công nghệ mới:** Có <!-- Rust/Cargo, binary prebuilt nhiều nền tảng, CI build chéo → technical-consultant review. Phương án công nghệ: docs/features/rust-toolkit/reviews/technical-consultant-options.md (đang viết song song, chưa có lúc viết bản này) -->
- **In scope:**
  - Port sang Rust **toàn bộ** script user đã liệt kê: `sj96-work-pipeline/scripts/` `pipeline-check`, `guard-acceptance`, `guard-scope`, `agents-sync`; `sj96-workflow-setup/scripts/` `setup`, `update-check` (user 2026-12-01). Script cũ thành wrapper, xoá sau khi verify theo lesson S1.
  - 4 tool mới (user 2026-12-01): tra knowledge/lesson; nén output lint/test; tìm phụ thuộc + bảng ảnh hưởng + bằng chứng unused; scaffold hồ sơ `docs/features/` theo pipeline + khung test.
  - Đóng gói: binary prebuilt theo OS/arch **commit vào repo, nằm trong skill**, cài bằng `npx skills add` là chạy (user 2026-12-01).
  - Bộ test **mẫu** theo loại việc/pipeline (feature, bugfix, API, web, mobile...) để project tái dùng (user 2026-12-01).
  - Cập nhật tài liệu, agent (frontmatter hook), `generated/`, README, conventions, lint của repo theo cách gọi mới.
- **Out of scope:**
  - Đổi **hành vi** của các lệnh hiện có (port giữ nguyên output, exit code, file ghi ra). Muốn đổi hành vi thì làm feature riêng.
  - Test scenario/automation cụ thể của project người dùng (bộ mẫu chỉ là khung để họ điền).
  - `install.sh` / `install.ps1` ở gốc repo: user chưa liệt kê, chờ Q15.
  - Tự động phát hành (release/tag) — chỉ khi user yêu cầu (AGENTS.md#Bảo trì).

## 3. Góc nhìn người dùng

### 3.1 Người dùng
| Vai trò | Bối cảnh sử dụng | Mục tiêu của họ | Thiết bị / kênh / mức thành thạo |
|---|---|---|---|
| Agent theo vai trò (15 agent: analyst, implementer, verifier...) | Mỗi tool call đi qua hook `guard-scope` + `guard-acceptance`; gọi `pipeline-check` để kiểm thay vì tự đọc lại tài liệu | Làm xong bước được giao, ít lượt và ít token nhất; biết ngay mình bị chặn vì sao | Claude Code (hook theo agent), Cursor/Codex/OpenCode/Copilot (bản sinh trong `generated/`), mọi OS; gọi lệnh qua Bash (Git Bash trên Windows) hoặc PowerShell |
| Điều phối viên (session chính) | Chạy `freeze`/`restart`/`cleanup`/`merge-changelog`/`waves`, dựng hồ sơ việc, giao việc song song | Hồ sơ đúng loại việc ngay từ đầu, kiểm bằng script | Như trên |
| Người cài bộ skill (dev/QA dùng coding agent) | `npx skills add sj96/agent-skills -g --all`, chạy setup, sau đó `npx skills update` định kỳ | Cài một lần là chạy, cập nhật không làm hỏng hook đang dùng | Windows (PowerShell 5.1 + Git for Windows), macOS, Linux; x64/arm64; không chắc có Rust, PowerShell 7 hay quyền admin |
| Người bảo trì repo bộ skill | Sửa luật trong `pipeline-check`/hook, chạy `conformance.sh` trước khi đẩy lên GitHub | Sửa một chỗ, test chứng minh hành vi không đổi | Windows là máy chính (repo đang ở Windows, `core.fileMode=false`); có Rust 1.95 target `x86_64-pc-windows-msvc` |
| test-designer / automation-engineer / dev của project dùng bộ skill | Viết acceptance + test scenario + spec Gauge cho từng việc | Không viết lại từ đầu những scenario lặp theo loại việc (đối soát migration, test tái hiện lỗi, regression refactor...) | Markdown + Gauge (gauge-ts), unit test theo stack của project |

### 3.2 Nhu cầu
| ID | Câu chuyện người dùng | Thành công khi (người dùng thấy/làm được) | Mức cần |
|---|---|---|---|
| U1 | Là agent, tôi muốn hook và lệnh kiểm chạy nhanh với output gọn, để mỗi bước tốn ít thời gian chờ và ít token | Độ trễ mỗi hook/lệnh giảm tới mục tiêu Q1 so với baseline 3.3; output kiểm không dài hơn hiện tại | Must |
| U2 | Là agent, tôi muốn tra lesson theo tag/triệu chứng bằng một lệnh chỉ trả dòng khớp, để không đọc cả index hay thư mục lessons | Một lệnh trả đúng các dòng khớp (dùng chung + project) kèm đường dẫn file chi tiết; không khớp → một dòng báo không có | Must |
| U3 | Là agent, tôi muốn output lint/test bị nén thành danh sách lỗi theo `file:dòng`, để sửa đúng chỗ mà không đọc log dài | Thấy mọi lỗi (không mất lỗi nào) gom theo file, có tổng số; log đầy đủ vẫn mở được khi cần | Must |
| U4 | Là analyst/housekeeper, tôi muốn một lệnh tìm mọi chỗ phụ thuộc vào thứ sắp đổi/xoá và in thành bảng ảnh hưởng có bằng chứng, để bước 3 và bước xoá không phải grep tay từng tên | Nhận bảng Markdown đúng cột mục 7 (Thay đổi · Phụ thuộc · Bằng chứng · Xử lý) với lệnh tìm làm bằng chứng; chế độ unused cho đủ 2 bằng chứng xoá | Must |
| U5 | Là điều phối viên, tôi muốn dựng hồ sơ `docs/features/` theo đúng loại việc bằng một lệnh, kèm khung test của loại việc đó, để không phải đọc và chép template rồi tự cắt mục | Thư mục hồ sơ có đúng các file của pipeline, mục 2 đã ghi Pipeline/Tính năng, không ghi đè file có sẵn | Must |
| U6 | Là người cài bộ skill, tôi muốn `npx skills add` xong là công cụ chạy được trên máy tôi, và cập nhật không làm gãy hook đang cài, để không phải cài Rust hay sửa cấu hình tay | Trên mỗi OS/arch hỗ trợ: cài + setup chạy được, hook chặn/cho phép đúng; sau `npx skills update` hook cũ vẫn chạy; máy không hỗ trợ nhận thông báo rõ cách xử lý | Must |
| U7 | Là test-designer/dev của project, tôi muốn có bộ test mẫu theo loại việc (và theo kênh API/web/mobile), để chỉ điền dữ liệu của việc mình thay vì viết lại scenario lặp | Chọn loại việc → có sẵn scenario mẫu (4 phần, Severity × Area) + spec/concept Gauge mẫu khi tự động hoá được; `verify-tests` và `gauge validate` PASS trên mẫu | Must |
| U8 | Là người bảo trì, tôi muốn logic chỉ có một bản và vẫn có bộ test chứng minh hành vi, để sửa một luật không phải sửa hai nơi | Sửa một luật = sửa một file Rust + test; bộ test cũ (kỳ vọng hiện có) PASS trên bản Rust | Must |

### 3.3 Trải nghiệm hiện tại
- **Quan sát bằng:** đo trên máy dev Windows 11 + Git Bash, 2026-12-01, bằng `date +%s%N` quanh mỗi lệnh (thời gian gồm cả khởi động `sh`/`powershell.exe`); đọc `~/.claude/settings.json` của máy (hook đã cài); chạy `sh skills/sj96-work-pipeline/tests/conformance.sh` (PASS, 238 giây); chạy `pipeline-check verify --stage plan` trên hồ sơ chép từ template (fixture trong thư mục tạm); đọc mã nguồn `npx skills` 1.9.1 trong npm cache (`dist/_chunks/remove.mjs`); `git log --stat`; đọc `pipeline-check.sh:run_cmds`, `pipelines/migration.md`, thư mục `templates/` của các skill test.

| U | # | Người dùng làm (thao tác thật) | Thấy / nhận được | Trải nghiệm (vướng ở đâu, mất bao lâu, phải đoán gì) |
|---|---|---|---|---|
| U1 | 1 | Subagent gọi Read/Grep/Edit/Write/Bash/PowerShell | Hook `guard-scope.sh --agent` chạy trước mỗi lời gọi | 247–283 ms mỗi lời gọi (3 lần đo: 262, 247, 283 ms) — cộng dồn trên mọi tool call của mọi subagent |
| U1 | 2 | Agent gọi Edit/Write/Bash | Hook `guard-acceptance` chạy trước; `settings.json` trên máy này trỏ bản `.ps1` | 462–482 ms mỗi lời gọi với `.ps1` (bản `.sh` 183–197 ms) |
| U1 | 3 | Điều phối viên mở phiên mới | Hook SessionStart `update-check.ps1` | 331–344 ms mỗi phiên |
| U1 | 4 | Agent chạy `pipeline-check verify` trên hồ sơ còn nguyên template, `--stage plan` | 68 dòng, 5.747 byte, 67 lỗi dạng `analysis.md:3: placeholder chưa điền: ...`, dòng `RESULT: FAIL (67 lỗi)` | 397 ms (sh) / 845 ms (ps). Output **đã gọn** (khoảng 85 byte/lỗi) — ít chỗ giảm token ở lệnh này |
| U1 | 5 | Agent đọc bảng "Gọi `pipeline-check` bằng" trong `SKILL.md` để chọn dòng lệnh theo shell | `powershell -NoProfile -ExecutionPolicy Bypass -File .../pipeline-check.ps1 ...` hoặc `sh .../pipeline-check.sh ...` | Phải tự đoán shell; gap-report Q1: PowerShell trên máy này không có `sh` trong PATH nên `pipeline-check.ps1 lint` không chạy được các lệnh test gọi `sh` |
| U2 | 1 | Agent grep `skills/sj96-shared-knowledge/index.md` (1.850 byte) theo tag, rồi grep thêm `docs/knowledge/index.md` của project | Dòng khớp của từng index | 2 lệnh; hai index dùng **vocabulary tag khác nhau** (dùng chung: `#tooling #hook #windows...`; repo này: `#script #powershell #sh...`) nên cùng một từ khoá có thể trượt ở một bên |
| U3 | 1 | Agent chạy `pipeline-check lint`, một lệnh lint FAIL | `run_cmds` in 1 lỗi kèm **30 dòng cuối** output của lệnh đó (`--tail 30`) | Không gom theo `file:dòng`; công cụ in lỗi đầu tiên ở đầu log (vd `tsc`) thì 30 dòng cuối có thể không chứa nó → agent chạy lại lệnh gốc để đọc log đầy đủ |
| U4 | 1 | Analyst (chính phân tích này) tìm chỗ tham chiếu 11 tên script | 6 lệnh grep → `guard-scope.sh` 28 file, `pipeline-check.(sh\|ps1)` 9, `agents-sync` 11, `setup` 11, `update-check` 9, `guard-acceptance` 9; tên lệnh `pipeline-check` xuất hiện 142 lần trong tài liệu | Mỗi tên một lệnh; phải tự loại `.claude/worktrees/` và `generated/`, tự ghép bảng ảnh hưởng; không có lệnh gom kết quả `lint.unused` + "không còn tham chiếu" thành 2 bằng chứng xoá |
| U5 | 1 | Điều phối viên/analyst dựng hồ sơ việc mới | Đọc `templates/feature-analysis.md` (17.376 byte) + `acceptance.md` (3.382) + `task-breakdown.md` (3.988) rồi chép | Khoảng 25 KB đọc mỗi hồ sơ; tự cắt mục theo loại việc (loại B chỉ giữ mục 1–3, v1 xoá mục 13...), dễ sai tiền tố slug ↔ Pipeline (chỉ bị bắt lúc `verify`) |
| U6 | 1 | Người dùng chạy `npx skills add sj96/agent-skills -g --all` | `npx skills` 1.9.1: owner `sj96` không thuộc danh sách tải blob → `git clone --depth 1`, xoá thư mục skill cũ rồi chép, giữ quyền file (`chmod(destPath, sourceStats.mode & 511)`) | Chỉ là script nên không vướng gì về nhị phân; Windows cần PowerShell 5.1 + Git for Windows |
| U6 | 2 | Người dùng chạy setup (`setup.ps1` / `setup.sh`) | Hook ghi vào `~/.claude/settings.json`, `~/.cursor/hooks.json`, `~/.codex/hooks.json` với **đường dẫn tuyệt đối tới `.ps1`/`.sh`** (vd `powershell ... -File "...\guard-acceptance.ps1" --client claude`) | Đổi tên/xoá script mà người dùng chưa chạy lại setup → hook trỏ vào file không còn (lesson S1: hook lỗi exit 2 chặn mọi tool call) |
| U7 | 1 | test-designer viết acceptance cho một migration | `pipelines/migration.md` mô tả **bằng văn xuôi** các scenario bắt buộc (đối soát số lượng/checksum, chạy 2 lần đổi 0 bản ghi, dừng rồi chạy tiếp, rollback) | Không có file scenario/spec mẫu → viết lại mỗi lần. Mẫu hiện có: thư viện core Gauge + 1 ví dụ mỗi kênh (API `wallet.spec`, web `email-web.spec`, mobile `login.spec`), template chung `test-scenarios.md`; `sj96-unit-testing` không có template |
| U8 | 1 | Người bảo trì sửa một luật kiểm | Sửa `pipeline-check.sh` **và** `pipeline-check.ps1` (2.138 + 2.349 dòng), chạy `conformance.sh` so sh ↔ ps | 238 giây mỗi lượt; bản 0.0.2 đổi khoảng 1.800 dòng chia trên hai bản (git log --stat); CHANGELOG có 60 dòng nhắc ps1/PowerShell/lệch hai bản |

### 3.4 Trải nghiệm mong muốn
| U | # | Người dùng làm (thao tác thật) | Thấy / nhận được | Trải nghiệm mong muốn (đo được) |
|---|---|---|---|---|
| U1 | 1 | Subagent gọi Read/Grep/Edit/Write/Bash/PowerShell | Hook phạm vi (binary) cho phép/chặn với cùng lý do như hiện tại | Độ trễ ≤ mục tiêu Q1 (đề xuất ≤ 50 ms trên cùng máy, baseline 247–283 ms) |
| U1 | 2 | Agent gọi Edit/Write/Bash | Hook khoá acceptance (binary) cho phép/chặn như hiện tại | ≤ mục tiêu Q1 (baseline 183–482 ms) |
| U1 | 3 | Agent chạy một dòng lệnh duy nhất, không phụ thuộc shell (cách gọi chờ Q8) | Output y hệt bản hiện tại | Không phải chọn lệnh theo shell; `verify` ≤ mục tiêu Q1 (baseline 397/845 ms) |
| U2 | 1 | Agent chạy lệnh tra lesson với tag/từ khoá | Chỉ các dòng index khớp (dùng chung + project) + đường dẫn file chi tiết | 1 lệnh thay 2; không khớp → đúng 1 dòng; không đọc `lessons/` |
| U3 | 1 | Agent chạy `pipeline-check lint` có lệnh FAIL | Danh sách lỗi gom theo `file:dòng`, tổng số lỗi, đường dẫn log đầy đủ | Byte output giảm theo mục tiêu Q1 trên fixture log thật; 100% `file:dòng` trong log gốc có trong bản nén |
| U4 | 1 | Analyst chạy lệnh tìm phụ thuộc với danh sách tên/đường dẫn | Bảng Markdown đúng cột mục 7, mỗi dòng có lệnh tìm làm bằng chứng | 1 lệnh thay N lệnh grep; kết quả khớp grep toàn repo (không sót file) |
| U4 | 2 | Housekeeper chạy chế độ unused cho một file/symbol | Hai bằng chứng: kết quả `lint.unused` của project + "0 tham chiếu" kèm lệnh tìm | Đủ điều kiện xoá theo luật 2 bằng chứng mà không ghép tay |
| U5 | 1 | Điều phối viên chạy lệnh scaffold với slug + Pipeline | Thư mục hồ sơ có đúng file của loại việc, mục 2 đã điền, khung test của loại việc | 0 byte template phải đọc để dựng khung; slug ↔ Pipeline sai bị từ chối ngay lúc tạo |
| U6 | 1 | Người dùng `npx skills add` rồi chạy setup trên máy mình | Setup cài hook trỏ binary đúng nền tảng; hook chạy | Không cần Rust/PowerShell 7; chạy được trên mọi target của Q3 |
| U6 | 2 | Người dùng `npx skills update` nhưng chưa chạy lại setup | Hook cũ (trỏ `.ps1`/`.sh`) vẫn chạy qua wrapper; đầu phiên được nhắc chạy lại setup | 0 lần hook gãy trong giai đoạn chuyển tiếp (Q9) |
| U7 | 1 | test-designer chọn bộ mẫu theo loại việc (vd Migration) | File scenario mẫu + spec/concept Gauge mẫu (khi tự động hoá được) đã có Severity × Area, chỗ cần điền đánh dấu rõ | Chỉ điền dữ liệu/R-id; mẫu qua `verify-tests` + `gauge validate` |
| U8 | 1 | Người bảo trì sửa một luật | Sửa 1 file Rust + test; chạy bộ test | 1 bản logic; mọi kỳ vọng hiện có của `conformance.sh`/`guard-scope.test.sh`/`process-pipelines.sh` PASS trên bản Rust |

### 3.5 Khi mọi thứ không suôn sẻ
| Tình huống người dùng gặp | Người dùng cần thấy / làm được |
|---|---|
| Máy có OS/arch không có binary (vd Linux armv7, FreeBSD) | Thông báo rõ nền tảng không hỗ trợ + cách xử lý (Q10); hook không chặn nhầm mọi tool call kiểu lesson S1 |
| Binary bị antivirus/SmartScreen chặn, hoặc mất quyền thực thi sau khi chép | Thông báo nêu đúng nguyên nhân (không chạy được file X) + lệnh khắc phục; `update-check`/setup phát hiện được ngay đầu phiên (Q10, Q5) |
| `npx skills update` khi một hook đang chạy binary trên Windows (file `.exe` đang mở bị khoá khi xoá) | Cập nhật không để skill ở trạng thái nửa cũ nửa mới; chạy lại là xong (cần kiểm ở spike — mục 7) |
| Người dùng cập nhật skill nhưng chưa chạy lại setup | Hook cũ vẫn chạy (wrapper), đầu phiên có nhắc chạy setup (Q9) |
| Đường dẫn project/HOME có tiếng Việt hoặc dấu cách | Hành vi như bản hiện tại (đã có test: `guard-scope.test.sh` dự án `dự-án`, `freeze.ini` đường dẫn có dấu cách) |
| Cấu hình hook của người dùng (`settings.json`, `hooks.json`) có JSON hỏng hoặc có hook riêng của họ | Như hiện tại: không ghi đè JSON hỏng, giữ hook của người dùng, sao lưu `.bak` |
| Không có mạng khi kiểm cập nhật | Như hiện tại: im lặng, exit 0, tối đa 1 lần/ngày, timeout 3 giây |
| Log lint/test rất lớn hoặc công cụ có định dạng lạ | Bản nén không mất lỗi; định dạng không nhận ra → dùng cách gom chung + đường dẫn log đầy đủ (Q14) |
| Scaffold vào thư mục hồ sơ đã có file | Không ghi đè; báo file nào đã có |
| Tìm phụ thuộc cho tên quá chung (vd `run`) | Vẫn liệt kê đủ (không bỏ sót), có số lượng; agent thu hẹp bằng tham số |

## 4. Luồng nghiệp vụ
### 4.1 Luồng chính
1. **Cài:** người dùng `npx skills add ... -g --all` (git clone, chép skill kèm binary) → chạy setup (binary hoặc launcher, Q8) → setup cài agent + hook trỏ binary đúng nền tảng.
2. **Mỗi tool call:** công cụ (Claude Code/Cursor/Codex) gọi hook → binary đọc JSON tool call từ stdin → cho phép (exit 0) hoặc chặn (exit 2 + lý do ở stderr), cùng quy tắc như hiện tại.
3. **Mỗi bước pipeline:** agent gọi `pipeline-check` kèm lệnh (binary) → output cùng định dạng hiện tại (`file:dòng: lỗi`, `RESULT: PASS|FAIL`).
4. **Tool mới:** bước 1 tra lesson (U2) → bước 3 tìm phụ thuộc in bảng ảnh hưởng (U4) → triển khai `lint` có output nén (U3) → xoá có 2 bằng chứng (U4) → mở việc mới bằng scaffold (U5) kèm bộ test mẫu (U7).
5. **Bảo trì:** sửa Rust → build → chạy bộ test (conformance trên bản Rust + `cargo test`) → build binary cho mọi target (Q4) → commit binary + checksum.

### 4.2 Luồng phụ
- **Chuyển tiếp:** người dùng cập nhật skill trước khi chạy lại setup → hook cũ gọi `.ps1`/`.sh` → wrapper chuyển sang binary → đầu phiên nhắc chạy setup. Sau giai đoạn chuyển tiếp (Q9), xoá wrapper theo thứ tự lesson S1.
- **Agent dùng công cụ không có hook** (OpenCode, Copilot, chế độ vai trò): chỉ gọi lệnh CLI; bảng phạm vi trong thân agent vẫn do `agents-sync` sinh.
- **Bản clone của người bảo trì** (`install.sh`/`install.ps1`): symlink skill từ repo → binary trong repo được dùng trực tiếp (Q15 về việc port 2 file này).

### 4.3 Edge case
| # | Tình huống | Hành vi mong đợi |
|---|---|---|
| E1 | Skill cài ở nhiều chỗ (`~/.claude/skills`, `~/.agents/skills`, thư mục project `.claude/skills`) | Hook tìm binary theo cùng thứ tự đang dùng cho `guard-scope.sh` (project trước, HOME sau) |
| E2 | Chỉ cài một phần bộ skill (vd không có `sj96-shared-knowledge`) | Lệnh cần skill thiếu báo rõ thiếu skill nào; lệnh khác vẫn chạy (vị trí binary chờ Q6) |
| E3 | Windows arm64 chạy binary x64 (giả lập) | Chạy được nếu Q3 không có target arm64 riêng; đo độ trễ riêng |
| E4 | macOS: binary build trên máy khác, chưa ký | Chạy được sau `git clone` (không bị gắn cờ quarantine như tải bằng trình duyệt) — **chưa kiểm**, spike ở mục 7 |
| E5 | Mất bit thực thi (repo đang `core.fileMode=false`, mọi script hiện ở mode `100644`) | Binary trong git phải ở mode `100755`; launcher/setup phát hiện và báo (Q10) |
| E6 | File có UTF-8 BOM, CRLF, tên file khác hoa/thường trên Windows/macOS | Như hiện tại (reference/pipeline-check.md mục "Quy tắc đọc file") |
| E7 | Hai agent gọi cùng lệnh ghi file song song (`merge-changelog`, `freeze`) | Như hiện tại; không xấu đi |

### 4.4 Error case
| # | Lỗi | Hành vi mong đợi / thông báo |
|---|---|---|
| X1 | Binary không tồn tại cho nền tảng / không chạy được | Thông báo: nền tảng phát hiện được, file mong đợi, cách xử lý; guard theo Q10 (chặn hay cho qua) |
| X2 | JSON tool call hỏng / thiếu `tool_name` | Như hiện tại: chặn bằng exit 2 kèm lý do |
| X3 | Lệnh lint của project lỗi khi chạy (không tìm thấy công cụ) | 1 lỗi rõ tên lệnh + phần log liên quan (nén), không im lặng |
| X4 | Checksum binary không khớp file kèm theo | Báo lỗi toàn vẹn khi setup/kiểm cài đặt (nếu Q5 chọn có checksum) |
| X5 | `npx skills update` dừng giữa chừng | Lần chạy lại hoàn tất; hook không trỏ vào binary hỏng (cần spike) |

## 5. Yêu cầu chi tiết
| ID | Yêu cầu | Nhu cầu | Nguồn | Acceptance criteria |
|---|---|---|---|---|
| R1 | Binary Rust làm toàn bộ lệnh `pipeline-check` (`verify` plan/done/report, `freeze`, `fix`, `lint`, `run`, `steps`, `verify-tests`, `restart`, `cleanup`, `waves`, `merge-changelog`, `lessons`) với cùng tập dòng lỗi, dòng `RESULT`, exit code và file ghi ra (`freeze.ini`, acceptance read-only...) như bản sh hiện tại | U1, U8 | User (port hết, 2026-12-01) | Mọi section của `conformance.sh` liên quan `pipeline-check` chạy trên bản Rust: output khớp bản sh và mọi kỳ vọng hiện có PASS |
| R2 | Port `guard-acceptance` (hook claude/cursor/codex + `--install`/`--uninstall`): cùng quyết định chặn/cho phép, cùng lý do; cài hook giữ nguyên luật (sao lưu `.bak`, không ghi JSON hỏng, giữ hook của người dùng, xoá `hooks.json` rỗng của Cursor/Codex) | U1, U6 | User | Section `gguard`, `guard`, `gpaths`, `install` của conformance PASS trên bản Rust |
| R3 | Port `guard-scope` (`--agent`, `--explain`), đọc `scope.conf` + `zone.*` của `docs/pipeline.conf` | U1 | User | 132 case của `guard-scope.test.sh` PASS trên bản Rust |
| R4 | Port `agents-sync` (sinh + `--check`) | U8 | User | `generated/` sinh ra giống từng byte bản hiện tại; section `agents` PASS; `lint.agents` PASS |
| R5 | Port `setup` + `update-check` (tự phát hiện công cụ, `--targets`, `--uninstall`, `GUARD_HOME`, luật `link_ours`/`gen_ours`, cache 1 lần/ngày, timeout 3 giây, `AGENT_SKILLS_NO_UPDATE_CHECK`, `AGENT_SKILLS_VERSION_URL`, `AGENT_SKILLS_CACHE`) | U6 | User | Section `install`, `update` PASS trên bản Rust |
| R6 | Độ trễ hook và lệnh đạt mục tiêu đo được | U1 | User ("tối ưu chi phí") | Theo Q1: đo ≥ 3 lần mỗi lệnh trên cùng máy baseline (mục 3.3), median ≤ mục tiêu |
| R7 | Binary prebuilt cho mỗi target, commit trong skill, chạy được ngay sau `npx skills add` (không cần Rust, PowerShell, `sh` để chạy lệnh) | U6 | User (đóng gói, 2026-12-01) | Cài thật bằng `npx skills add` trên mỗi target của Q3 → `--version` chạy, hook chặn/cho phép đúng 1 case mỗi loại; binary mode `100755` trong git |
| R8 | Một cách gọi cố định, không phụ thuộc OS/shell, cho agent, hook và tài liệu | U1, U6 | Suy ra từ R7 + mục 3.3 U1#5 — cách làm chờ Q8 | Mọi tài liệu/agent/hook dùng đúng một mẫu lệnh; chạy được từ Git Bash, PowerShell, sh macOS/Linux |
| R9 | Tương thích ngược: hook đã cài trỏ `.ps1`/`.sh` tiếp tục chạy đúng sau khi cập nhật skill mà chưa chạy lại setup; setup mới thay hook sang binary; xoá script cũ chỉ sau khi chỗ gọi mới đã verify (lesson S1) | U6 | User (wrapper rồi xoá, 2026-12-01) + lesson S1 | Scenario: cấu hình hook phiên bản 0.0.4 + skill bản mới → hook chặn/cho phép đúng; setup chạy lại → hook trỏ binary; task xoá đứng sau task chuyển chỗ gọi |
| R10 | Lỗi môi trường (thiếu target, mất quyền thực thi, bị chặn bởi AV, checksum sai) cho thông báo rõ nguyên nhân + cách sửa; hành vi guard khi binary không chạy theo Q10 | U6 | Lesson S1 + mục 3.5 | Scenario cho từng lỗi X1, X4: thông báo có tên file + cách xử lý; guard đúng chính sách Q10 |
| R11 | Tool tra knowledge: tìm theo tag/từ khoá trong `index.md` dùng chung + `docs/knowledge/index.md` của project, chỉ in dòng khớp + đường dẫn file chi tiết, không đọc `lessons/` | U2 | User (tool mới 1) | Fixture 2 index: in đúng dòng khớp ở cả hai; không khớp → 1 dòng; không mở file trong `lessons/` (kiểm bằng fixture thiếu file chi tiết vẫn chạy) |
| R12 | Tool nén output lint/test: gom lỗi theo `file:dòng`, khử trùng, có tổng số, lưu log đầy đủ ra file; dùng trong `lint`/`fix`/`run` (Q14) | U3 | User (tool mới 2) | Fixture log thật của các công cụ trong phạm vi Q14: 100% `file:dòng` của log gốc có trong bản nén; byte giảm ≥ mục tiêu Q1 |
| R13 | Tool tìm phụ thuộc: với danh sách symbol/đường dẫn/tên, tìm trong code + cấu hình + hook + CI + tài liệu + test (bỏ thư mục không thuộc nguồn: `.git`, `node_modules`, worktree tạm...) → bảng Markdown đúng cột mục 7 (`Thay đổi`, `Phụ thuộc bị ảnh hưởng`, `Bằng chứng`, `Xử lý`); chế độ unused gộp kết quả `lint.unused` + "0 tham chiếu" thành 2 bằng chứng | U4 | User (tool mới 3) | Fixture repo: tập file tìm được = tập file của grep toàn repo theo cùng tên (không sót); bảng qua kiểm cột của `verify`; chế độ unused in đủ 2 bằng chứng hoặc nói rõ thiếu bằng chứng nào |
| R14 | Tool scaffold: tạo `docs/features/` cho slug + Pipeline: đúng bộ file theo loại việc (loại A/B, `prod-runs.md` khi cần), mục 2 đã điền `Pipeline`/`Tính năng`, kiểm tiền tố slug ↔ Pipeline, không ghi đè file có sẵn, kèm khung test mẫu của loại việc (R15) | U5 | User (tool mới 4) | Với mỗi Pipeline hợp lệ: hồ sơ sinh ra chạy `verify` chỉ còn lỗi placeholder/nội dung chưa điền (không lỗi cấu trúc); slug sai tiền tố → từ chối; file có sẵn → giữ nguyên |
| R15 | Bộ test mẫu theo loại việc (+ theo kênh API/web/mobile khi tự động hoá được): scenario 4 phần có Severity × Area và chỗ điền R-id; spec/concept Gauge mẫu dùng thư viện core | U7 | User (bộ test mẫu, 2026-12-01) | Mỗi loại việc trong danh sách Q12: scenario mẫu qua `verify-tests`; spec mẫu qua `gauge validate` + luật spec của `lint` |
| R16 | Một nguồn logic: sau khi port, không còn logic kiểm trong `.sh`/`.ps1`; luật repo (AGENTS.md#Bảo trì, conventions ARCH-03, CODE-03, CODE-04, NAME-02, TEST-01) cập nhật theo cách làm mới | U8 | User (port hết) | Không còn file `.sh`/`.ps1` chứa logic kiểm (ngoài wrapper/launcher theo Q8–Q9); tài liệu luật đã đổi có user đồng ý |
| R17 | Bộ test: hành vi hiện có được chứng minh trên bản Rust bằng bộ test hộp đen (kế thừa `conformance.sh`, `guard-scope.test.sh`, `process-pipelines.sh`) + unit test Rust cho logic nội bộ; mọi lỗi tìm thấy có test | kỹ thuật | AGENTS.md#Test, user (conformance phải PASS hoặc thay tương đương) | Theo Q11: bộ test chạy trên bản Rust PASS; số kỳ vọng không giảm so với bản 0.0.4 |
| R18 | Build tái lập được từ source trong repo cho mọi target; mỗi binary có checksum SHA-256 và ghi commit source | kỹ thuật | Rủi ro chuỗi cung ứng (mục 7) — cách ký chờ Q5 | Build lại từ commit ghi trong file checksum ra binary cùng checksum (hoặc theo phương án Q5); kiểm checksum trong bộ test |
| R19 | Kích thước binary trong skill nằm trong ngưỡng | kỹ thuật | Đóng gói commit vào repo (user) — ngưỡng chờ Q7 | Tổng byte thư mục binary ≤ ngưỡng Q7, kiểm bằng lint |
| R20 | Tài liệu, agent và cấu hình dùng cách gọi mới: `SKILL.md`, `reference/`, `pipelines/`, `steps/`, `templates/`, 15 agent (frontmatter hook) + `generated/`, README, `docs/pipeline.conf` của repo, `sj96-project-init` (template `pipeline.conf`, `standards/`) | U1, U6 | Mục 7 (bảng ảnh hưởng) | Tìm lại các tên script cũ trong repo (trừ CHANGELOG lịch sử và wrapper) → 0 chỗ; `lint` của repo PASS |

## 6. Phân tích theo tầng

### 6.0 Code base hiện tại
- **Phiên bản:** repo `sj96/agent-skills` · branch `main` · commit `2c38f07` (0.0.4, cây làm việc sạch lúc bắt đầu).
- **Điểm vào:**
  - Hook PreToolUse theo agent: frontmatter `skills/sj96-workflow-setup/agents/*.md` (15 file) → `sh .../sj96-work-pipeline/scripts/guard-scope.sh --agent` kèm tên agent (tìm ở `$CLAUDE_PROJECT_DIR/.claude/skills` trước, rồi `~/.claude/skills`; không thấy → exit 2).
  - Hook PreToolUse toàn cục: `guard-acceptance.sh:install_hooks` ghi `~/.claude/settings.json` (matcher `Edit|Write|MultiEdit|NotebookEdit|Bash|PowerShell`), `~/.cursor/hooks.json` (`Shell|Write|Delete`), `~/.codex/hooks.json` (`Bash|apply_patch`) với đường dẫn tuyệt đối tới script; bản `.ps1` ghi `powershell -NoProfile -ExecutionPolicy Bypass -File "...guard-acceptance.ps1" --client claude`.
  - Hook SessionStart: `update-check.sh`/`.ps1` (đăng ký cho claude, codex).
  - CLI cho agent: `pipeline-check.sh`/`.ps1` theo bảng trong `sj96-work-pipeline/SKILL.md`; 142 chỗ nhắc `pipeline-check` trong Markdown của bộ skill (nhiều nhất: `freeze` 63, `lint` 51, `verify` 31, `steps` 24, `fix` 24).
  - Cài đặt: `sj96-workflow-setup/scripts/setup.sh` (gọi `guard-acceptance.sh --install` và `update-check.sh --install`), `install.sh`/`install.ps1` ở gốc repo cho bản clone.
  - Lint của repo: `docs/pipeline.conf` gọi `sh .../conformance.sh`, `guard-scope.test.sh`, `process-pipelines.sh`, `agents-sync.sh --check`, `pipeline-check.sh lessons`.
- **Đã đọc:** `pipeline-check.sh` (danh sách hàm, `run_cmds`, `is_ph`/`placeholders`), `guard-acceptance.sh` (header, `install_hooks`, ghi JSON), `guard-scope.test.sh` (header, cách gọi), `conformance.sh` (header, `run`, `SECTIONS`), `setup.sh` (toàn bộ), `update-check.sh` (header, gọi mạng), `agents/analyst.md` (frontmatter), `models.conf`, `scope.conf`, `reference/pipeline-check.md`, `steps/3-cau-truc-base.md` (luật tìm phụ thuộc), `pipelines/migration.md`, `pipelines/performance.md`, `sj96-unit-testing/SKILL.md`, `sj96-project-init/standards/lint-stacks.md` (lệnh `lint.unused` theo stack), `docs/pipeline.conf`, `docs/conventions.md`, `docs/init-gap-report.md`, `docs/work-plan.md`, `README.md`, `CHANGELOG.md` (0.0.2–0.0.4), mã nguồn `npx skills` 1.9.1 (`dist/_chunks/remove.mjs`: `copyDirectory`, `cleanAndCreateDirectory`, `EXCLUDE_DIRS`, `tryBlobInstall`, `BLOB_ALLOWED_OWNERS`, clone `--depth 1`). Công cụ: grep, `wc`, `git ls-files -s`, `git log --stat`, đo thời gian bằng `date +%s%N`.
- **Test hiện có:** `tests/conformance.sh` (2.795 dòng, 15 section `main plan1 plan2 lintp par tests gauge frz gguard guard gpaths agents install update pipes`, mỗi bước chạy bản sh và ps rồi so output đã chuẩn hoá + kiểm kỳ vọng; PASS 238 giây ngày 2026-12-01); `tests/guard-scope.test.sh` (132 case, chỉ bản sh); `tests/process-pipelines.sh` (hợp đồng tài liệu pipeline). Chưa có unit test. Mẫu test cho project: thư viện core Gauge (`sj96-gauge-automation/templates/core/`, có `core.test.ts` 363 dòng, `bien-json.spec` 283 dòng), ví dụ API/web/mobile, `sj96-test-design/templates/test-scenarios.md` + `test-plan.md`.
- **Lịch sử:** 0.0.1 chuyển Python → PowerShell/sh (lesson S1 sinh ra từ đây: xoá script trước khi đổi hook → mọi tool call bị chặn); 0.0.2 sửa khoảng 70 lỗi logic, đổi khoảng 1.800 dòng trên hai bản script; 0.0.3–0.0.4 mỗi thay đổi luật đều sửa cả `.sh` lẫn `.ps1`.

### 6.1 Kiến trúc
- **Hiện tại:** theo `docs/conventions.md` mục 2: script dùng chung nằm trong `sj96-work-pipeline/scripts/`, phần cài đặt trong `sj96-workflow-setup/scripts/`; mỗi script có 2 bản `.sh` + `.ps1` cùng logic (ARCH-03, CODE-03), chỉ dùng công cụ có sẵn (CODE-04); skill tham chiếu nhau bằng tên hoặc đường dẫn tương đối `../sj96-<tên>/` (ARCH-05); agent một nguồn ở `agents/` → `generated/` bằng `agents-sync` (ARCH-02); phạm vi agent ở `scope.conf` (ARCH-04). `setup.sh` bắt buộc `sj96-work-pipeline` nằm cạnh `sj96-workflow-setup` (`WP="$(dirname "$SKILL")/sj96-work-pipeline/scripts"`). Vị trí code Rust: `docs/conventions.md` ghi **chưa chốt**.
- **Theo yêu cầu:**
  - Một Cargo workspace chứa source; build ra binary theo target; binary đặt trong skill. Ba quyết định kiến trúc chờ user/kiến trúc sư: vị trí source (Q16), một binary nhiều lệnh con hay nhiều binary (technical-consultant), binary nằm ở skill nào (Q6).
  - Cách gọi cố định không phụ thuộc OS (R8): `npx skills update` **xoá cả thư mục skill rồi chép lại** (`cleanAndCreateDirectory`), nên file mà setup đặt thêm vào thư mục skill sẽ mất sau mỗi lần cập nhật → cần launcher nằm sẵn trong skill hoặc đường dẫn theo target (Q8).
  - Tool mới là lệnh con của cùng bộ công cụ, đọc `docs/pipeline.conf` bằng cùng bộ đọc cấu hình với `pipeline-check`.
  - Bộ test mẫu là nội dung (Markdown + spec Gauge), đặt trong skill test phù hợp (Q12), scaffold chép từ đó.
  - Luật ARCH-03, CODE-03, CODE-04, NAME-02, TEST-01 và AGENTS.md#Bảo trì ("sửa cả `.ps1` lẫn `.sh`") không còn đúng sau khi port → phải đổi (vùng `locked`, chỉ điều phối viên sửa khi user đồng ý; mục 9).
  - Đánh giá kiến trúc tổng thể: mục 6.4 do `solution-architect` làm ở bước 3.

### 6.2 Hệ thống
- **Hiện tại:**
  - Không có service. Thành phần ngoài: `npx skills` (Node ≥ 22.20) cài skill bằng `git clone --depth 1`, xoá thư mục đích rồi chép, giữ quyền file (`chmod(dest, mode & 511)`), mặc định symlink từ thư mục chung `~/.agents/skills` sang thư mục từng công cụ; không loại file nhị phân khi chép (chỉ bỏ `metadata.json`, `.git`, `__pycache__`, `__pypackages__`). Đường tải "blob" qua skills.sh chỉ dành cho owner `vercel`, `vercel-labs`, `heygen-com`, `remotion-dev` (không áp dụng cho `sj96`).
  - Cấu hình của công cụ trên máy người dùng: `~/.claude/settings.json`, `~/.cursor/hooks.json`, `~/.codex/hooks.json` (hook), `~/.claude/agents/workflow` (symlink), `~/.cursor|.codex|.config/opencode|.copilot/agents/` (file sinh).
  - Mạng: `update-check` đọc `VERSION` từ GitHub (`source.conf`: `sj96/agent-skills`, `main`) bằng `curl`/`wget` (sh) hoặc `Invoke-WebRequest` (ps), timeout 3 giây, 1 lần/ngày.
  - Phụ thuộc chạy: sh + coreutils/awk/sed/grep, PowerShell 5.1; Claude Code trên Windows chạy hook qua Git Bash.
  - Git: mọi script mode `100644`, repo `core.fileMode=false`.
- **Theo yêu cầu:**
  - Binary cho từng target (danh sách Q3) commit vào repo; build trên máy Windows hiện chỉ có target `x86_64-pc-windows-msvc` và không có `zig`/`cross` → build macOS/Linux cần nơi khác (Q4).
  - Mode git `100755` cho binary và launcher (đặt bằng `git update-index --chmod=+x` vì `core.fileMode=false`).
  - Kích thước: clone `--depth 1` nên người cài chỉ tải bản hiện tại; lịch sử git của người bảo trì tăng theo mỗi lần commit binary (Q7). Chưa đo kích thước binary thật — spike ở bước 3.
  - `update-check` bản Rust cần gọi HTTPS (thư viện TLS trong binary hoặc gọi `curl` có sẵn — quyết định của technical-consultant; ảnh hưởng kích thước R19).
  - **Phi chức năng:** độ trễ hook/lệnh theo Q1 (baseline mục 3.3); bảo mật: guard là cơ chế bảo vệ acceptance và phạm vi agent — bản Rust không được lỏng hơn (R2, R3), binary nhị phân trong repo là bề mặt chuỗi cung ứng mới (R18, Q5); chịu lỗi: binary không chạy được không được biến thành "chặn mọi tool call" (lesson S1, Q10); vận hành: hook đổi đường dẫn trên máy mọi người dùng (R9).

### 6.3 Logic
- **Hiện tại:** toàn bộ luật kiểm nằm trong awk/sh và PowerShell: phân tích Markdown (heading ngoài code fence, bảng có `\|` và code span, placeholder `is_ph`), hash đóng băng (`freeze.ini`), tách lệnh shell kiểu SHLEX trong `guard-acceptance` (ngoặc, heredoc, `sh -c`, `xargs`, `find -exec`...), khớp glob vùng trong `guard-scope`, đọc/ghi JSON cấu hình hook bằng awk (`JSONFLAT`/`JSONWRITE`/`JSONCHECK`), chạy lệnh `lint.*`/`fix.*` qua `sh -c` hoặc `cmd /c` và in `--tail 30` dòng cuối khi lỗi (`run_cmds`). Hai bản phải cho cùng tập dòng lỗi; `conformance.sh` chuẩn hoá (bỏ `\r`, thay đường dẫn fixture, sắp xếp, giữ `RESULT` cuối) rồi so.
- **Theo yêu cầu:**
  - BR-1: port giữ nguyên hành vi quan sát được (output đã chuẩn hoá như `conformance.sh:norm`, exit code, file ghi ra) — bằng chứng là bộ test hiện có chạy trên bản Rust.
  - BR-2: guard chặn bằng exit 2 + lý do ở stderr (cả 3 client hiểu); khi chính binary không chạy được thì theo chính sách Q10.
  - BR-3: tool nén output không được làm mất lỗi: mọi cặp `file:dòng` trong log gốc có trong bản nén; log gốc luôn lưu lại (R12).
  - BR-4: tool tìm phụ thuộc không lọc theo "độ liên quan": thiếu chắc chắn thì vẫn liệt kê (luật bước 3 "thứ chỉ có thể bị ảnh hưởng vẫn ghi").
  - BR-5: unused đủ điều kiện xoá chỉ khi có **2 bằng chứng** (công cụ `unused` + 0 tham chiếu); thiếu một → nói rõ thiếu cái nào.
  - BR-6: scaffold không ghi đè, kiểm slug ↔ Pipeline theo cùng bảng tiền tố của `pipeline-check` (một nguồn, không chép luật).
  - BR-7: lệnh chạy `lint.*`/`fix.*` giữ cách gọi qua `sh -c` / `cmd /c` của project (CODE-07), vì `pipeline.conf` của project người dùng viết theo luật đó.
- Chỗ code hiện tại mâu thuẫn với yêu cầu (ghi mục 9): luật "hai bản cùng logic, không cần cài thêm gì" (`sj96-work-pipeline/SKILL.md`, conventions ARCH-03/CODE-04) mâu thuẫn với yêu cầu thay bằng binary Rust; `lint` hiện cắt `--tail 30` (mất lỗi đầu log) mâu thuẫn BR-3 — đây là đổi hành vi, cần user quyết có nằm trong lần port hay không (Q14).

### 6.4 Độ phù hợp kiến trúc
Do `solution-architect` đánh giá ở bước 3 (chạy song song với analyst; analyst không sửa mục này). Đầu vào đã có ở 6.0–6.3 và mục 7.

| Tiêu chí | Hiện trạng (bằng chứng từ code) | Đáp ứng | Căn cứ |
|---|---|---|---|
| Ranh giới module / trách nhiệm | chờ solution-architect | chờ đánh giá | — |
| Phụ thuộc / coupling | chờ solution-architect | chờ đánh giá | — |
| Dữ liệu / data model | chờ solution-architect | chờ đánh giá | — |
| Mở rộng (tính năng, tải sau này) | chờ solution-architect | chờ đánh giá | — |
| Hiệu năng / tài nguyên | chờ solution-architect | chờ đánh giá | — |
| Vận hành / triển khai | chờ solution-architect | chờ đánh giá | — |

- **Kết luận:** chờ solution-architect (bước 3)

## 7. Ảnh hưởng kỹ thuật
Sơ bộ ở bước 1–2 (tìm bằng grep toàn repo, đã loại `.git` và `.claude/worktrees/`); hoàn thiện và điền cột Xử lý ở bước 3/5.

| Thay đổi | Phụ thuộc bị ảnh hưởng | Bằng chứng (cách tìm) | Xử lý |
|---|---|---|---|
| Thay `guard-scope.sh` bằng binary | Frontmatter hook của 15 agent trong `sj96-workflow-setup/agents/*.md`; `orchestration.md` (lệnh `--explain`); `scope.conf` (header); `guard-scope.test.sh`; `conformance.sh`; README; AGENTS.md; `docs/conventions.md`; `docs/pipeline.conf`; tổng 28 file | `grep -rlE 'guard-scope\.sh' . --exclude-dir=.git --exclude-dir=worktrees` → 28 file | bước 5 |
| Thay `guard-acceptance.{sh,ps1}` | Hook đã cài trên máy người dùng (`settings.json`/`hooks.json` trỏ đường dẫn tuyệt đối); `setup.{sh,ps1}`; `install.{sh,ps1}`; conformance (`gguard`, `guard`, `gpaths`, `install`); 9 file | grep `guard-acceptance\.(sh\|ps1)` → 9 file; đọc `~/.claude/settings.json` của máy dev: lệnh `powershell ... guard-acceptance.ps1 --client claude` | bước 5 (R9) |
| Thay `pipeline-check.{sh,ps1}` | 142 chỗ nhắc lệnh trong Markdown của 11 skill (bảng gọi lệnh ở `sj96-work-pipeline/SKILL.md`); `docs/pipeline.conf` (`lint.docs`, `lint.docs-shared`); conformance; 9 file nhắc tên file | grep `pipeline-check` trong `*.md` → 142 dòng; grep `pipeline-check\.(sh\|ps1)` → 9 file | bước 5 (R20) |
| Thay `agents-sync.{sh,ps1}` | `models.conf` (hướng dẫn chạy), `install.{sh,ps1}`, `docs/pipeline.conf` (`lint.agents`), conformance (`agents`); 11 file | grep `agents-sync\.(sh\|ps1)` → 11 file | bước 5 |
| Thay `setup.{sh,ps1}`, `update-check.{sh,ps1}` | README (lệnh cài cho Windows/macOS/Linux), `sj96-workflow-setup/SKILL.md`, `source.conf`, `install.{sh,ps1}`, hook SessionStart đã cài trên máy người dùng; 11 + 9 file | grep `setup\.(sh\|ps1)` → 11 file, `update-check\.(sh\|ps1)` → 9 file | bước 5 (R9) |
| `lint` đổi output lỗi (nén thay `--tail 30`) | Mọi agent đọc output `lint`/`fix`/`run`; section `lintp` của conformance kiểm định dạng lỗi lint | đọc `pipeline-check.sh:run_cmds` (tail + `sed 's/^/    /'`); `conformance.sh` section `lintp` | chờ Q14 |
| Luật repo đổi (ARCH-03, CODE-03, CODE-04, NAME-02, TEST-01, AGENTS.md#Bảo trì, `sj96-work-pipeline/SKILL.md` "Hai bản cùng logic...") | Mọi người/agent bảo trì repo; `structure.naming` trong `docs/pipeline.conf` | đọc `docs/conventions.md`, AGENTS.md | điều phối viên sửa khi user đồng ý (vùng `locked`) |
| Thêm binary vào skill | Kích thước cài, lịch sử git; `structure.*` của repo; `.gitattributes` (binary không được chuyển EOL) | `npx skills` clone `--depth 1`, không lọc file nhị phân (đọc `remove.mjs`) | Q7, bước 3 |
| Thêm bộ test mẫu + scaffold | `sj96-test-design`, `sj96-gauge-automation`, `sj96-api-testing`, `sj96-web-automation`, `sj96-mobile-automation` (SKILL.md trỏ tới mẫu); `pipelines/*.md` có mô tả scenario bằng văn xuôi (vd `migration.md`, `performance.md`) | đọc thư mục `templates/` của từng skill (liệt kê ở 6.0) | Q12 |
| `sj96-project-init` hướng dẫn project gọi `pipeline-check` | `templates/pipeline.conf`, `standards/*.md` (4 file), `templates/` (3 file) nhắc lệnh | grep `pipeline-check` theo thư mục | bước 5 (R20) |

- Hiện trạng vùng có sẵn chưa có tài liệu: hành vi chi tiết của script chỉ được ghi trong header script + `reference/pipeline-check.md`; bộ test `conformance.sh` là đặc tả thực thi duy nhất của hành vi → dùng làm hợp đồng port (R1–R5, R17).
- Data model thay đổi: không có DB. File trạng thái phải giữ nguyên định dạng: `freeze.ini`, `changelog.md`, `prod-runs.md`, cache của `update-check`, JSON cấu hình hook.
- Phụ thuộc hệ thống khác: `npx skills` (hành vi chép, giữ mode, xoá thư mục khi cập nhật — đọc từ bản 1.9.1, **chưa thử thật với file nhị phân**); Claude Code/Cursor/Codex (định dạng hook, chạy hook qua Git Bash trên Windows); GitHub (update-check, nơi build nếu Q4 chọn CI).
- Người dùng bị ảnh hưởng ngoài phạm vi: mọi người đã cài 0.0.1–0.0.4 (hook trỏ script); người dùng Cursor/Codex/OpenCode/Copilot (file agent sinh lại); project đã có `docs/pipeline.conf` gọi lệnh theo kiểu cũ (vd repo này).
- **Thứ sẽ bị thay thế / không còn dùng** (mỗi mục có dòng `xoá` trong task, sau khi chỗ gọi mới đã verify — lesson S1): `pipeline-check.sh`, `pipeline-check.ps1`, `guard-acceptance.sh`, `guard-acceptance.ps1`, `guard-scope.sh`, `agents-sync.sh`, `agents-sync.ps1`, `setup.sh`, `setup.ps1`, `update-check.sh`, `update-check.ps1` (thời điểm theo Q9); luật/tài liệu về hai bản sh/ps; phần so sh ↔ ps trong `conformance.sh` (thay theo Q11).

### Mức độ ảnh hưởng hệ thống
Sơ bộ (feature đụng phần có sẵn trên máy mọi người dùng); `solution-architect`/analyst chốt ở bước 3.

| Khía cạnh | Mức | Căn cứ (bằng chứng) |
|---|---|---|
| Phạm vi hệ thống | Cao | Thay toàn bộ 11 script lõi + cách gọi ở 11 skill, 15 agent, `generated/` (bảng trên) |
| Người dùng | Cao | Hook chạy trên **mọi** tool call của mọi người đã cài (mục 3.3 U1#1–2); lỗi hook = agent không làm được gì (lesson S1) |
| Dữ liệu | Trung bình | Ghi `freeze.ini`, acceptance read-only, cấu hình hook của người dùng (`settings.json`...) — đã có sao lưu `.bak`; định dạng phải giữ nguyên |
| Tiền / bảo mật | Cao | Guard là cơ chế bảo vệ acceptance/phạm vi — port lỏng hơn = mất bảo vệ; binary nhị phân trong repo chạy trên máy người dùng (chuỗi cung ứng, Q5) |
| Tương thích | Cao | Hook đã cài trỏ đường dẫn `.ps1`/`.sh` tuyệt đối; tài liệu/agent các bản cũ; `pipeline.conf` của project |
| Hiệu năng | Trung bình | Mục tiêu là cải thiện; rủi ro chậm hơn ở lần chạy đầu (AV quét binary mới trên Windows — chưa đo) |
| Vận hành & rollback | Cao | Rollback = cài lại phiên bản cũ (`npx skills add` theo tag/commit cũ) + chạy lại setup; người dùng phải tự làm — chưa thử |

- **Mức tổng:** Cao
- **Biện pháp:** giai đoạn chuyển tiếp có wrapper (R9) để hook cũ không gãy; thứ tự lesson S1 (cài/verify chỗ gọi mới trước, xoá sau); thử cài thật bằng `npx skills add` trên từng target trước khi xoá script cũ (R7); kế hoạch rollback ghi trong README và được thử ít nhất một lần; bộ test hiện có chạy trên bản Rust trước khi đổi bất kỳ hook nào (R17); chi tiết chốt ở bước 3.

### Scenario hiện có bị ảnh hưởng
Repo không có `test-scenarios.md` hay spec Gauge cho chính nó; "scenario" hiện có là bộ test script. Tìm bằng: liệt kê `skills/sj96-work-pipeline/tests/`, đọc `SECTIONS` của `conformance.sh`, header `guard-scope.test.sh`.

| Scenario (file · tag/TS) | Quyết định (giữ / cập nhật / loại bỏ / gộp-tách) | Lý do (R-/BR- mới hoặc quyết định của user) | Xử lý |
|---|---|---|---|
| `tests/conformance.sh` · 15 section, kỳ vọng từng bước | giữ kỳ vọng; cập nhật cách chạy (thêm bản Rust vào phần so) | R1–R5, R17, BR-1 | chờ Q11 |
| `tests/guard-scope.test.sh` · 132 case | giữ case; cập nhật lệnh gọi sang binary | R3 | bước 5 |
| `tests/process-pipelines.sh` · hợp đồng tài liệu pipeline | giữ; cập nhật nếu hợp đồng nhắc tên script | R20 | bước 3 (grep tên script trong file) |
| `conformance.sh` section `lintp` · định dạng lỗi lint | cập nhật chỉ khi user chọn đổi định dạng ở Q14 | R12 | chờ Q14 |
| Ví dụ test trong skill (`sj96-gauge-automation/templates/core/core.test.ts`, `bien-json.spec`, `wallet.spec`, `email-web.spec`, `login.spec`) | giữ | Bộ test mẫu (R15) thêm mới, không thay | — |

## 8. Output đạt được
| Output | Người dùng nhận được (U-id) | Đo bằng | Trong phạm vi lần này | Giới hạn / ghi chú |
|---|---|---|---|---|
| Binary Rust thay `pipeline-check`, `guard-acceptance`, `guard-scope`, `agents-sync`, `setup`, `update-check` | U1: hook/lệnh nhanh hơn, cách gọi một mẫu; U8: một bản logic | Bộ test hiện có PASS trên bản Rust (R1–R5, R17); độ trễ median ≥ 3 lần đo so baseline 3.3 (R6, Q1) | có | Output của các lệnh kiểm vốn đã gọn (verify: khoảng 85 byte/lỗi) → **lợi ích token ở các lệnh này gần như không có**; lợi ích chính là độ trễ và bảo trì |
| Lệnh tra lesson | U2 | Fixture (R11); 1 lệnh thay 2 | có | Gộp hai vocabulary tag khác nhau là việc của nội dung, không phải của tool (Q17) |
| Nén output lint/test | U3 | Fixture log thật: 0 lỗi bị mất, byte giảm theo Q1 (R12) | có | Phạm vi công cụ hỗ trợ theo Q14 |
| Lệnh tìm phụ thuộc + bảng ảnh hưởng + bằng chứng unused | U4 | Fixture: không sót so với grep toàn repo; bảng đúng cột (R13) | có | Tìm theo văn bản (không hiểu ngữ nghĩa như codegraph); mức sâu theo Q13 |
| Lệnh scaffold hồ sơ + khung test | U5 | Mọi Pipeline: hồ sơ sinh ra qua kiểm cấu trúc của `verify` (R14) | có | — |
| Binary prebuilt theo OS/arch trong skill + launcher/wrapper chuyển tiếp | U6 | Cài thật trên từng target (R7); scenario người dùng cũ (R9); thông báo lỗi môi trường (R10) | có | Danh sách target, ký số, nơi build chờ Q3–Q5; nền tảng ngoài danh sách không chạy |
| Bộ test mẫu theo loại việc/kênh | U7 | `verify-tests` + `gauge validate` PASS trên mẫu (R15) | có | Danh sách loại việc ưu tiên chờ Q12 |
| Tài liệu, agent, `generated/`, README, luật repo cập nhật | U1, U6, U8 | 0 chỗ còn gọi script cũ (R20); `lint` repo PASS | có | Luật ở vùng `locked` cần user đồng ý (mục 9) |

- Không đạt được trong lần này (và vì sao, đề xuất):
  - **Giảm token của các lệnh kiểm hiện có:** đo được output `verify` đã ở mức 1 dòng/lỗi; không có gì đáng kể để nén. Đề xuất: đo chi phí token ở đúng nơi tốn (log lint/test, tra cứu, dựng hồ sơ, tìm phụ thuộc) — đó là phần tool mới.
  - **Tìm phụ thuộc theo ngữ nghĩa** (call graph, kiểu): ngoài phạm vi nếu Q13 chọn tìm theo văn bản; agent có codegraph vẫn dùng codegraph cho code.
  - **Nền tảng ngoài danh sách Q3**: không có binary; xử lý theo Q10.
  - **Tính năng lớn:** đây là 4 nhóm việc (port, tool mới, đóng gói, bộ test mẫu) — một hồ sơ Feature duy nhất sẽ có rất nhiều task; đề xuất chia hạng mục ở Q18.

## 9. Mâu thuẫn giữa các nguồn
| Điểm | Jira | Figma | Mô tả | Đề xuất |
|---|---|---|---|---|
| Luật "script có hai bản `.sh` + `.ps1` cùng logic, chỉ dùng công cụ có sẵn" (AGENTS.md#Bảo trì; `sj96-work-pipeline/SKILL.md`; conventions ARCH-03, CODE-03, CODE-04, TEST-01) vs yêu cầu port hết sang binary Rust | — | — | User 2026-12-01: port hết sang Rust | Đổi luật thành "một nguồn Rust + test; binary prebuilt" — điều phối viên sửa AGENTS.md/conventions khi user đồng ý (vùng `locked`), ngay ở task đầu |
| "Script cũ thành wrapper rồi xoá sau khi verify" vs cần một cách gọi cố định không phụ thuộc OS (thư mục skill bị xoá-chép lại mỗi lần `npx skills update`, nên setup không đặt thêm file vào đó được) | — | — | User 2026-12-01 | Xoá wrapper **tên cũ** sau chuyển tiếp, nhưng giữ một launcher mỏng không chứa logic — Q8 |
| `lint` hiện in `--tail 30` (có thể mất lỗi đầu log) vs "port giữ nguyên hành vi" và yêu cầu nén output không mất lỗi | — | — | User: port + tool nén output | Q14 |
| `docs/init-gap-report.md` Q1 phương án (C) "chờ binary Rust thay script" — gap-report đang chờ user quyết | — | — | — | Nếu user chọn (C) ở gap-report, R8 của feature này là nơi giải quyết |

## 10. Giả định
| # | Giả định | Xác nhận |
|---|---|---|
| 1 | Port hết `pipeline-check`, `guard-acceptance`, `guard-scope`, `agents-sync`, `setup`, `update-check` sang Rust; script cũ thành wrapper rồi xoá sau khi verify | user 2026-12-01 |
| 2 | Tool mới gồm đủ 4 loại: tra knowledge, nén output lint/test, tìm phụ thuộc + bảng ảnh hưởng + unused, scaffold hồ sơ + khung test | user 2026-12-01 |
| 3 | Binary prebuilt nằm sẵn trong skill theo từng OS/arch, commit vào repo, cài qua `npx skills add` | user 2026-12-01 |
| 4 | "Mỗi việc có bộ test riêng" = bộ test mẫu theo loại việc/pipeline để project tái dùng | user 2026-12-01 |
| 5 | `conformance.sh` phải tiếp tục PASS hoặc được thay bằng bộ test tương đương | user 2026-12-01 (giao việc qua điều phối viên) |

## 11. Lesson áp dụng
Tra 1 lần: `skills/sj96-shared-knowledge/index.md` theo `#hook #tooling #delete #windows #build #test #gauge` và `docs/knowledge/index.md` (chưa có lesson nào).

| Lesson | Áp dụng thế nào |
|---|---|
| S1 | Mọi task xoá script đứng sau task chuyển chỗ gọi (hook đã cài, agent frontmatter, `pipeline.conf`, tài liệu) + verify chỗ gọi mới; hook mới phải được test chặn/cho phép đúng trước khi xoá bản cũ; binary không chạy được không được biến thành exit 2 chặn mọi tool call (Q10) |
| S2 | Bộ test mẫu Gauge trên Windows: kèm launcher `.bat` trung gian (đã có `gauge-win-launcher.bat`) |
| S3 | Không gate bằng exit code của công cụ đã biết báo sai (Stryker/Windows): tool nén output phải đọc theo nội dung/khoá `.pass`, không chỉ theo exit code |
| S4 | Spec/step mẫu dùng `core_text_parameter_parser.ts` để giữ nguyên chữ của tham số số/boolean |
| S5 | Spec mẫu không dùng regex có dấu gạch ngược (`\d`, `\.`) |

## 12. Câu hỏi mở
| # | Câu hỏi | Hỏi ai | Đề xuất trả lời | Trả lời |
|---|---|---|---|---|
| 1 | "Tối ưu chi phí" đo bằng chỉ số nào, mục tiêu bao nhiêu? (baseline mục 3.3) | user | (khuyến nghị) 3 chỉ số: độ trễ median ≥ 3 lần đo trên máy baseline — hook ≤ 50 ms, `verify` ≤ 100 ms; byte output của `lint` lỗi giảm ≥ 70% trên fixture log thật mà không mất lỗi; còn 1 bản logic — lý do: đo được ngay với baseline đã có · chỉ đo độ trễ · chỉ đo byte/token output · user đưa số khác | Khuyến nghị (user đồng ý 2026-12-01) |
| 2 | Đo "token" bằng gì? | user | (khuyến nghị) byte stdout làm đại diện, ghi kèm số dòng — lý do: đo được offline, không cần API key, ổn định giữa các lần chạy · đếm token thật bằng API đếm token của model (cần key, phụ thuộc mạng) · cả hai: byte trong test tự động, token thật trong báo cáo cuối | Khuyến nghị (user đồng ý 2026-12-01) |
| 3 | Hỗ trợ những target OS/arch nào? | user | (khuyến nghị) 6 target: Windows x64, Windows arm64, Linux x64 (musl, tĩnh), Linux arm64 (musl), macOS x64, macOS arm64 — lý do: phủ máy dev phổ biến, musl chạy mọi distro · 4 target (bỏ Windows arm64, Linux arm64) · 5 target (bỏ Windows arm64) | Khuyến nghị (user đồng ý 2026-12-01) |
| 4 | Build binary macOS/Linux ở đâu? (máy Windows hiện chỉ có target `x86_64-pc-windows-msvc`, không có `zig`/`cross`) | user | (khuyến nghị) GitHub Actions matrix (runner Windows/Linux/macOS) build + tạo checksum, người bảo trì duyệt rồi commit binary — lý do: build native, macOS ký ad-hoc trên runner mac, tái lập được · `cargo-zigbuild` trên máy Windows của người bảo trì · build tay trên từng máy thật | GitHub Actions matrix native, bot mở PR commit `bin/` + `SHA256SUMS` + attestation; chỉ build lại khi mã Rust đổi (user đồng ý 2026-12-01) |
| 5 | Ký số và kiểm toàn vẹn binary thế nào? (macOS Gatekeeper, Windows SmartScreen/AV — chưa kiểm thật) | user | (khuyến nghị) không mua chứng chỉ; macOS ký ad-hoc khi build, mọi binary có file SHA-256 + commit source, setup kiểm checksum — lý do: không tốn phí, phát hiện file hỏng/bị sửa · ký thật (Apple Developer ID + notarize, Authenticode Windows — có phí hằng năm) · không ký, không checksum | Chưa ký; VirusTotal + gửi WDSI mỗi bản; macOS ad-hoc; setup kiểm checksum (user đồng ý 2026-12-01) |
| 6 | Binary đặt ở skill nào? (mỗi skill cài được riêng; `setup` đã bắt buộc có `sj96-work-pipeline` cạnh nó) | user | (khuyến nghị) trong `sj96-work-pipeline` (thư mục `bin/` theo target), skill khác gọi qua đường dẫn tương đối `../sj96-work-pipeline/` — lý do: skill trung tâm, không trùng kích thước · skill mới riêng (vd `sj96-toolkit`) chứa mọi binary — phải cài thêm 1 skill · mỗi skill chứa binary của tool mình — trùng lặp kích thước | Khuyến nghị (user đồng ý 2026-12-01) |
| 7 | Ngưỡng kích thước binary và cách giữ lịch sử git gọn? | user | (khuyến nghị) chỉ commit binary khi tăng phiên bản (không mỗi commit), build tối ưu kích thước (strip, LTO), lint chặn khi tổng thư mục binary vượt ngưỡng chốt sau spike đo thật — lý do: người cài clone `--depth 1` nên chỉ lịch sử của người bảo trì lớn lên · Git LFS (chưa rõ `npx skills` có tải LFS không — phải kiểm) · không giới hạn | Khuyến nghị (user đồng ý 2026-12-01) |
| 8 | Agent, hook và tài liệu gọi binary bằng lệnh nào? (`npx skills update` xoá rồi chép lại thư mục skill nên setup không đặt thêm file vào đó được) | user | (khuyến nghị) giữ lâu dài một launcher mỏng **không chứa logic** (một file sh + một file `.cmd`/`.ps1`) chỉ chọn binary theo OS/arch; các script tên cũ (`pipeline-check.sh/.ps1`...) xoá sau chuyển tiếp — lý do: một mẫu lệnh cho mọi OS, bền qua cập nhật · gọi thẳng `bin/` theo target, tài liệu ghi bảng đường dẫn theo OS · setup đặt binary vào thư mục ngoài skill (vd `~/.local/bin`) — phải chạy lại setup sau mỗi lần cập nhật | Khuyến nghị (user đồng ý 2026-12-01) |
| 9 | Giai đoạn chuyển tiếp của wrapper tên cũ kéo dài bao lâu? (hook đã cài trên máy người dùng trỏ đường dẫn `.ps1`/`.sh`) | user | (khuyến nghị) wrapper giữ ít nhất tới phiên bản kế tiếp sau bản phát hành binary; `update-check` đầu phiên nhắc chạy lại setup khi thấy hook còn trỏ script cũ; xoá wrapper ở phiên bản sau đó — lý do: người dùng không chạy lại setup vẫn không gãy (lesson S1) · xoá ngay trong bản này, README yêu cầu chạy lại setup · giữ wrapper vĩnh viễn | Khuyến nghị (user đồng ý 2026-12-01) |
| 10 | Khi binary không chạy được (thiếu target, bị AV chặn, mất quyền thực thi), hook guard nên chặn hay cho qua? | user | (khuyến nghị) chặn thao tác **sửa file trong `docs/features/`** kèm thông báo cách sửa, cho qua thao tác khác kèm cảnh báo; `update-check` báo ngay đầu phiên — lý do: giữ bảo vệ acceptance mà không lặp lỗi S1 khoá mọi tool call · chặn tất cả (như `guard-scope` hiện tại khi thiếu file) · cho qua tất cả, chỉ cảnh báo | Chặn mọi tool call kèm hướng dẫn sửa; launcher tự chmod, lỗi → exit 2 + `onFailure: block`; panic → exit 2 (phương án của technical-consultant, user đồng ý 2026-12-01) |
| 11 | Bộ test hành vi sau khi port tổ chức thế nào? | user | (khuyến nghị) giữ `conformance.sh` làm test hộp đen, thêm bản Rust vào phần so (sh ↔ ps ↔ rust) trong giai đoạn chuyển tiếp; khi xoá script cũ, các kỳ vọng hiện có chạy trên bản Rust; thêm `cargo test` cho logic nội bộ — lý do: dùng lại 2.795 dòng kỳ vọng đã có, chứng minh "không đổi hành vi" · viết lại toàn bộ thành test Rust (cargo) rồi bỏ `conformance.sh` · giữ cả hai song song lâu dài | Khuyến nghị (user đồng ý 2026-12-01) |
| 12 | Bộ test mẫu: những loại việc nào trước, dạng gì, đặt ở đâu? | user | (khuyến nghị) đợt đầu các loại việc có mẫu lặp đã mô tả trong pipeline: Feature (API/web/mobile), Sửa lỗi (test tái hiện), Refactor (regression giữ hành vi), Migration (đối soát, chạy 2 lần, chạy tiếp, rollback), Sửa dữ liệu (đối soát), Hiệu năng (đo ≥ 3 lần), Nâng cấp (smoke + regression); mỗi loại = scenario Markdown + spec/concept Gauge khi tự động hoá được; đặt trong `sj96-test-design` (scenario) và `sj96-gauge-automation` (spec) — lý do: đúng skill sở hữu, scaffold chép từ đó · đủ mọi pipeline loại A ngay đợt đầu · chỉ scenario Markdown, chưa có spec | Khuyến nghị (user đồng ý 2026-12-01) |
| 13 | Tool tìm phụ thuộc sâu tới mức nào? | user | (khuyến nghị) tìm theo văn bản (tên symbol, đường dẫn, chuỗi) trên mọi file nguồn + cấu hình + tài liệu, gộp kết quả `lint.unused` của project — lý do: chạy mọi ngôn ngữ, binary nhỏ; agent có codegraph vẫn dùng cho call graph · thêm phân tích cú pháp (tree-sitter) cho vài ngôn ngữ phổ biến — binary lớn hơn nhiều · chỉ văn bản, không gộp `lint.unused` | Khuyến nghị (user đồng ý 2026-12-01) |
| 14 | Nén output lint/test: hỗ trợ công cụ nào, và có thay `--tail 30` của `lint`/`fix`/`run` không? | user | (khuyến nghị) bộ đọc riêng cho các công cụ trong `sj96-project-init/standards/lint-stacks.md` (eslint, tsc, vitest/jest, pytest, go test/golangci-lint, cargo, gauge, markdownlint...) + cách gom chung theo `file:dòng`; thay `--tail 30` mặc định trong `lint`/`fix`/`run`, log đầy đủ lưu file — lý do: không mất lỗi đầu log · chỉ cách gom chung · tool riêng, `lint` giữ `--tail 30` như cũ | Khuyến nghị (user đồng ý 2026-12-01) |
| 15 | Port luôn `install.sh`/`install.ps1` (cài từ bản clone, gốc repo) không? | user | (khuyến nghị) có, cùng đợt với `setup` — lý do: tránh còn một cặp sh/ps duy nhất phải giữ đồng bộ · không, giữ nguyên script | Khuyến nghị (user đồng ý 2026-12-01) |
| 16 | Source Rust đặt ở đâu? (`npx skills` chép mọi file trong thư mục skill, trừ `.git`, `__pycache__`, `__pypackages__`, `metadata.json`) | user | (khuyến nghị) Cargo workspace ở gốc repo (vd `crates/`), ngoài `skills/` — lý do: người cài không tải source/`target/`, skill chỉ chứa binary · trong thư mục skill (người dùng tự build được nhưng tải thêm source) | Khuyến nghị (user đồng ý 2026-12-01) |
| 17 | Hai index lesson dùng vocabulary tag khác nhau (dùng chung `#tooling #hook...`, repo này `#script #powershell...`). Tool tra knowledge xử lý thế nào? | user | (khuyến nghị) tool tìm theo cả tag lẫn từ khoá trong cột Quy tắc/Dấu hiệu, không phân biệt hoa thường, không đổi vocabulary — lý do: không đụng nội dung knowledge của project · thêm bảng đồng nghĩa tag trong tool · thống nhất vocabulary (sửa index — việc riêng) | Khuyến nghị (user đồng ý 2026-12-01) |
| 18 | Chia việc thế nào? (4 nhóm: port, tool mới, đóng gói, bộ test mẫu) | user | (khuyến nghị) 4 hồ sơ tuần tự có phụ thuộc: (1) `rust-toolkit` = khung CLI + đóng gói + launcher + port `guard-scope`/`guard-acceptance`/`update-check`/`setup`/`agents-sync` (đường nóng hook trước, giảm độ trễ sớm nhất); (2) port `pipeline-check`; (3) 4 tool mới; (4) bộ test mẫu + scaffold dùng chúng — xoá script cũ ở cuối (2) theo Q9 — lý do: mỗi hồ sơ có acceptance riêng vừa sức, rủi ro hook xử lý đầu tiên · một hồ sơ Feature duy nhất (rất nhiều task) · chạy pipeline Lập kế hoạch trước để planner chia | Khuyến nghị (user đồng ý 2026-12-01) |

<!-- Mục 13 "Lần làm trước": lần đầu (v1) — không áp dụng -->
