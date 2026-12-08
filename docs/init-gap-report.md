# agent-skills — Init gap report

> Project có sẵn, khởi tạo sj96-work-pipeline ngày 2026-12-01. Bù thiếu sót dựa trên knowledge của dự án (skill `sj96-project-init`, mục "Project có sẵn").
> Trạng thái: chờ user duyệt

## Nguồn knowledge đã dùng
| Nguồn | Đường dẫn / lệnh | Rút ra được gì |
|---|---|---|
| README / CONTRIBUTING / ADR / wiki | `AGENTS.md`, `README.md`, `CHANGELOG.md` (header + 0.0.2–0.0.4) | Bố cục `skills/sj96-<tên>/`, hai bản script `.sh` + `.ps1`, BOM, conformance phải PASS, `generated/` sinh bằng agents-sync, quy ước phiên bản và CHANGELOG, luật test cho mọi lỗi |
| Cấu hình đang chạy (lint, CI, build) | `.gitattributes`, `.gitignore`; không có CI, không có linter | LF cho mọi file văn bản; cấm file `*.bak`/`*.tmp` |
| Mẫu code (tầng: số file đọc) | header của `pipeline-check.sh`, `agents-sync.sh`, `conformance.sh`, `guard-scope.test.sh`, `process-pipelines.sh`; đếm tên file/hàm bằng `git ls-files` + grep | Script kebab-case 16/16; Markdown kebab-case 153/153 (trừ ngoại lệ có quy luật); hàm sh snake_case 78/78; hàm ps1 Verb-Noun ~188/200; BOM 6/6 file `.ps1` |
| git log (lệnh lọc đã dùng) | `git log --oneline` | 4 commit trên `main`, mẫu `agent-skills <x.y.z>: <tóm tắt>` |
| Test có sẵn | `sh skills/sj96-work-pipeline/tests/conformance.sh` (chạy 2026-12-01: PASS sh + ps, ~3 phút); `agents-sync.sh --check`: PASS; `pipeline-check lessons skills/sj96-shared-knowledge`: PASS | Đưa vào `lint.*` của `docs/pipeline.conf` |

## Hạng mục
| Hạng mục | Hiện có (nguồn) | Thiếu | Bù bằng | Khi nào |
|---|---|---|---|---|
| Conventions | Luật rải trong AGENTS.md, README, CHANGELOG, header script | Một chỗ có rule ID + mức độ + cách kiểm | `docs/conventions.md` rút từ các nguồn trên; mục Rust để trống chờ kiến trúc | Ngay (đã làm) |
| Lint / pipeline.conf | conformance.sh, guard-scope.test.sh, process-pipelines.sh, agents-sync --check, pipeline-check lessons | Một lệnh chạy tất cả; kiểm link; markdownlint; shellcheck | `docs/pipeline.conf` gom 6 lệnh + structure.*; link/markdownlint/shellcheck → Q2, Q3, Q7 | Ngay (đã làm) / user quyết |
| Test | Test tích hợp sh trên fixture, so sh ↔ ps | Unit test, coverage, mutation | Bổ sung khi có Rust (cargo test) theo quyết định kiến trúc | Khi chạm tới |
| Cấu trúc thư mục | Bố cục `npx skills` | — | Giữ nguyên; không áp profile S/M/L (Q9) | Không làm / user quyết |
| Tài liệu feature có sẵn | Lịch sử thay đổi trong CHANGELOG.md | `docs/features/` cho việc cũ | Không bù ngược; việc mới theo sj96-work-pipeline | Khi chạm tới |
| README feature | README gốc liệt kê skill/agent | — | Giữ; DOC-03 | Khi chạm tới |
| Knowledge (lesson project) | Lesson dùng chung `S1–S5` trong sj96-shared-knowledge | Lesson riêng repo | `docs/knowledge/index.md` rỗng; ứng viên bên dưới | Khi có bằng chứng |
| CHANGELOG.md | Có (Keep a Changelog) | — | Giữ | — |
| AGENTS.md | Có, đầy đủ luật quy trình | Trỏ tới `docs/conventions.md`, `pipeline-check lint` | Đề xuất bổ sung (không tự sửa — vùng locked) | User quyết |

## Không nhất quán / mâu thuẫn — cần user quyết
| # | Điểm | Thực trạng (đếm) | Nguồn A nói | Nguồn B nói | Đề xuất |
|---|---|---|---|---|---|
| 1 | Tên hàm `.ps1` | ~188/200 Verb-Noun; 12 helper ngắn (`Err`, `ConfVal`, `FmVal`, `FmSkills`...) | codebase đa số | codebase thiểu số | Q4 — giữ, rule chỉ áp hàm mới |
| 2 | Chạy lint trên Windows PowerShell | PATH máy dev chỉ có `C:\Program Files\Git\cmd` (không có `sh`) | README: cần Git for Windows | Lệnh test của repo gọi `sh` | Q1 |

## Ứng viên lesson (chưa đủ bằng chứng để thành L-id)
| # | Dấu hiệu | Bằng chứng hiện có | Cần thêm gì |
|---|---|---|---|
| 1 | `description` plain scalar có `: ` → `npx skills` bỏ qua cả skill | CHANGELOG 0.0.3 | Đã thành check `skill-names` + ARCH-01 — chỉ tạo lesson nếu tái diễn ở dạng khác |
| 2 | `.ps1` thiếu BOM → PowerShell 5.1 hỏng chuỗi tiếng Việt; `.sh` CRLF chạy hỏng | comment "Lỗi đã gặp" trong conformance.sh | Đã thành check BOM/eol (CODE-01, CODE-02) |

## Vi phạm có sẵn — phân mức rồi mới xử lý
Mức theo `standards/severity.md`; không chắc → mức cao hơn. Chỉ S4 được bỏ qua.

| Rule | Mức | Số vi phạm | Vùng | Xử lý |
|---|---|---|---|---|
| Mọi rule `lint` khác | — | 0 | toàn repo | `pipeline-check lint` PASS ngày 2026-12-01 (bản ps1 khi `C:\Program Files\Git\bin` có trong PATH; bản sh) |
| NAME-05 | S4 | 12 hàm | `.ps1` | bỏ qua (không đổi hành vi); áp cho hàm mới — chờ Q4 |
| ARCH-03, TEST-01 | S2 | 1 | `skills/sj96-work-pipeline/scripts/pipeline-check.sh` (`LC_ALL=C` export ở đầu file, `run_cmds`) + `tests/conformance.sh` | `pipeline-check.sh lint` truyền `LC_ALL=C` xuống lệnh `lint.*` (bản `.ps1` không) → cùng lệnh lint cho kết quả khác giữa hai bản; `conformance.sh` chạy dưới `LC_ALL=C` FAIL 3 case `guard_paths` (v01, v02, s02 — đường dẫn tiếng Việt). Tái hiện: `LC_ALL=C sh skills/sj96-work-pipeline/tests/conformance.sh` → `CONFORMANCE: FAIL (3)`. Tạm: `lint.conformance` chạy `unset LC_ALL`. Cần điều phối viên ghi `docs/debt.md` (D-id, task, hạn) — sửa `run_cmds` giữ locale gốc (sh + ps) + case conformance kiểm hai chiều |

## Câu hỏi cho user
- **Q1 — `sh` không có trong PATH của Windows PowerShell** nên bản `pipeline-check.ps1 lint` không chạy được các lệnh test.
  - (A, khuyến nghị) Ghi vào README/AGENTS.md yêu cầu thêm `C:\Program Files\Git\bin` vào PATH của máy dev (đã thử: `Git\bin` → lint PASS; `Git\usr\bin` → conformance FAIL 103 vì `sh` không được launcher của Git đặt môi trường).
  - (B) Repo này chỉ chạy lint bằng bản sh (Git Bash); ghi rõ trong conventions.
  - (C) Chờ binary Rust thay script, khi đó lệnh lint không cần `sh`.
- **Q2 — Kiểm link trong Markdown** (repo chưa có công cụ).
  - (A, khuyến nghị) Thêm `lint.links = lychee --offline "**/*.md"` (cần cài lychee — user đồng ý cài).
  - (B) Viết check link tương đối vào `conformance.sh` (không cần cài thêm).
  - (C) Không kiểm link, để review.
- **Q3 — markdownlint.**
  - (A, khuyến nghị) Chưa bật (153 file, chưa có cấu hình; vi phạm hình thức là S4).
  - (B) Bật `markdownlint-cli2` với `.markdownlint.jsonc` nới luật độ dài dòng/bảng.
  - (C) Bật toàn repo + `--fix` một lần thành commit riêng.
- **Q4 — 12 hàm `.ps1` không theo Verb-Noun.**
  - (A, khuyến nghị) Giữ nguyên, NAME-05 chỉ áp hàm mới.
  - (B) Đổi tên hàng loạt (refactor riêng, conformance phải PASS).
  - (C) Bỏ NAME-05.
- **Q5 — `generated/` thuộc vùng `code` của guard-scope** (implementer sửa tay được; chỉ `lint.agents` bắt sau).
  - (A, khuyến nghị) Chấp nhận — `lint.agents` chặn khi lệch nguồn.
  - (B) Đặt `zone.locked` trong `pipeline.conf` = mặc định + `skills/sj96-workflow-setup/generated/**`.
- **Q6 — Quy ước branch** (git log: chỉ `main`).
  - (A, khuyến nghị) Giữ làm trực tiếp trên `main`, commit chỉ khi user yêu cầu (thực hành hiện tại).
  - (B) Nhánh `<loại>/<slug>` theo pipeline, merge vào `main` khi user yêu cầu.
- **Q7 — shellcheck / shfmt cho script sh.**
  - (A, khuyến nghị) Chưa bật; đánh giá lại khi chuyển sang Rust.
  - (B) Bật `shellcheck -S error` (cần cài).
  - (C) Bật đầy đủ shellcheck + shfmt, sửa vi phạm có sẵn theo mức.
- **Q8 — `lint.conformance` (~3 phút) đã gồm guard-scope và pipelines** nên hai lệnh riêng chạy lặp.
  - (A, khuyến nghị) Giữ cả ba (lỗi chỉ rõ nhóm).
  - (B) Chỉ giữ `lint.conformance` cho nhanh.
- **Q9 — Ngưỡng `scale.*`.**
  - (A, khuyến nghị) Không đặt — bố cục do `npx skills` quy định.
  - (B) Đặt ngưỡng số skill / số file mỗi skill.
- **Q10 — CMT-03 lấy từ chuẩn mặc định** (repo không có nguồn).
  - (A, khuyến nghị) Duyệt giữ, mức S4.
  - (B) Bỏ.

### Trả lời (user đồng ý 2026-12-01)
Q1 A · Q2 **B** (check link tương đối trong `conformance.sh`, không cài lychee — chưa làm, ghi `docs/work-plan.md`) · Q3 A · Q4 A · Q5 A · Q6 A · Q7 A · Q8 A · Q9 A · Q10 A (S4). `conventions.md` được xác nhận; bổ sung AGENTS.md như đề xuất.
