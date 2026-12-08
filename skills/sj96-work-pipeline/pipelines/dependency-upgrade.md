# Pipeline: Nâng cấp

Dùng khi nâng phiên bản dependency, framework, runtime, công cụ build/test (package npm/Maven/pip, Spring Boot, Node, Gradle, Gauge, Android SDK...) hoặc vá CVE — **không đổi hành vi**.

| Không dùng khi | Dùng |
|---|---|
| đổi cấu trúc code, không đổi phiên bản | Refactor |
| thay hẳn bằng thư viện khác, hoặc bản mới buộc đổi hành vi người dùng thấy | Spike (chọn phương án) → Feature |
| gỡ dependency không còn dùng | Dọn dẹp |
| nâng phiên bản hạ tầng (DB server, cluster, OS, CI runner) | Hạ tầng |

Hồ sơ: `docs/features/dep-<slug>/` (vd `dep-spring-boot-3`) — cùng bộ file, cùng `pipeline-check` như Feature; `analysis.md` mục 2 ghi `Pipeline: Nâng cấp`.

| # | Bước | Khác Feature ở đâu |
|---|---|---|
| 1 | Phân tích | Mục 3: người dùng cuối — trải nghiệm **không đổi** (3.3 = 3.4, là danh sách hành trình regression); dev/vận hành — được gì (CVE đóng, hết EOL, tính năng cần). Mục 6.0: phiên bản hiện tại lấy từ lockfile/build file, không từ trí nhớ. **Đọc nguồn chính thức** của từng bản từ hiện tại → đích: changelog/release notes, migration guide, advisory CVE (link + id). **Bảng breaking change**: thay đổi → chỗ dùng trong code (tìm bằng công cụ: codegraph, grep API bị đổi/bỏ) → xử lý. Dependency bắc cầu đổi theo (`npm ls`, `mvn dependency:tree`, `pip show`) |
| 2 | Output | Hành vi giữ nguyên là tiêu chí số 1; bảng phiên bản trước → sau; CVE đóng (id) |
| 3 | Cấu trúc + ảnh hưởng | Bảng ảnh hưởng: mỗi breaking change + API deprecated đang dùng một dòng; **mức ảnh hưởng hệ thống** bắt buộc (mục 7 — script kiểm). Nhảy nhiều major → đi **từng major** (mỗi bước build + test PASS). Đổi major của framework lõi → `Công nghệ mới: Có` |
| 4 | Acceptance 🔒 | Regression như Refactor (test có sẵn của vùng chạm PASS trước **và** sau) + build sạch: không lỗi biên dịch, cảnh báo deprecation mới liệt kê từng cái kèm xử lý; máy quét CVE (`npm audit`, `pip-audit`, `osv-scanner`) không còn CVE mục tiêu; lockfile chỉ đổi các gói trong bảng phiên bản |
| 5 | Break task | Task đầu: chạy test hiện có trên bản cũ, ghi baseline; mỗi bước nâng (major) hoặc mỗi nhóm gói liên quan một task; codemod chính thức trước, sửa tay sau |
| — | **Checkpoint** | Bảng phiên bản + breaking change + acceptance + task → user xác nhận → `freeze` |
| 6–8 | Triển khai, kiểm thử, release | Như Feature; `CHANGELOG.md` mục `### Changed` (vá CVE thêm `### Security`) ghi phiên bản trước → sau và "không đổi hành vi" |

**Chế độ gấp — CVE nghiêm trọng** (CVSS ≥ 9.0, đang bị khai thác, hoặc user nói rõ "gấp"): như hotfix của Sửa lỗi — gộp checkpoint thành 1 tin nhắn ngắn (CVE + advisory, bản vá **nhỏ nhất** có sửa — thường patch/minor gần nhất, breaking change, mức ảnh hưởng hệ thống, scenario) và làm ngay khi user đồng ý. Mức **Nghiêm trọng** thì không gộp. Không bỏ regression, không bỏ lượt chạy cuối. Phần nâng tiếp lên bản mới hơn → `analyst` thêm hạng mục; phần làm tắt → điều phối viên ghi `docs/debt.md` có hạn.

Không làm: nâng "tiện tay" gói ngoài bảng phiên bản; sửa test/scenario cho khớp hành vi mới (hành vi đổi → dừng, báo user, tách Feature); `--force`/`--legacy-peer-deps`/ghi đè resolution để qua lỗi khi chưa ghi lý do và user đồng ý; tắt cảnh báo deprecation thay vì xử lý.

**Review và kế hoạch tổng:** `Pipeline: Nâng cấp`. Trước checkpoint: `reviewer` · lăng kính `tech-lead`, `qc-manager`, `technical-consultant` (+ `solution-architect` khi mức ảnh hưởng Cao trở lên; + `ui-ux-engineer` khi đổi UI) rồi `reviewer-plan`; trước khi báo xong: `reviewer-done`. Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Nâng cấp của bảng "Giao việc theo pipeline".
