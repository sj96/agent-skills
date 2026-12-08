# Pipeline: Audit bảo mật

Dùng khi cần đánh giá bảo mật một repo/module/hệ thống theo chuẩn (OWASP Top 10, ASVS): quét secret, CVE dependency, phân quyền, đọc code theo rủi ro — đầu ra là báo cáo phát hiện.

| Không dùng khi | Dùng |
|---|---|
| một lỗ hổng đã biết cần sửa | Sửa lỗi (hotfix nếu gấp) |
| vá CVE dependency | Nâng cấp (chế độ gấp khi CVE nghiêm trọng) |
| review một PR có chạm bảo mật | Review (+ lăng kính `security-auditor`) |

Hồ sơ nhẹ (loại B): `docs/features/sec-<slug>/` — `analysis.md` mục 1–3 (`Pipeline: Audit bảo mật`; mục 3 = ai đọc: tech lead, quản lý, bảo mật — quyết định sửa gì trước), `report.md` (template `templates/report-security-audit.md`), `reviews/reviewer-done.md`; hạng mục trong `docs/work-plan.md`. Không acceptance, không `freeze`. Kiểm: `pipeline-check verify <feature> --stage report`.

| # | Bước | Làm gì | Ai |
|---|---|---|---|
| 1 | Phạm vi | Repo/module + commit; chuẩn (OWASP Top 10 bản hiện hành; ASVS L1/L2/L3 — user chọn); môi trường: mặc định **chỉ mã nguồn cục bộ**, quét môi trường đang chạy cần user duyệt riêng → **checkpoint** | điều phối viên |
| 2 | Quét cục bộ | Secret trong repo **và lịch sử git** (vd `gitleaks`, `trufflehog`); CVE dependency (vd `npm audit`, `pip-audit`, `osv-scanner`, `trivy fs`); SAST nếu project có (vd `semgrep`). Ghi công cụ, phiên bản, lệnh, số kết quả. Công cụ chưa cài → hỏi user, không tự cài | `reviewer` · lăng kính `security-auditor` |
| 3 | Đọc code theo rủi ro | Điểm vào nhận input, xác thực, phân quyền (ma trận vai trò × tài nguyên × thao tác từ code), truy vấn, upload/đường dẫn file, gọi ra ngoài, log — checklist A01–A10 của playbook | `reviewer` · lăng kính `security-auditor` |
| 4 | Xác nhận | Loại false positive (CVE không chạm đường code dùng, secret là giá trị test) kèm lý do; mức S1–S4 (+ CVSS); **S1 → báo ngay** (điều phối viên báo user, không chờ báo cáo) | `reviewer` · lăng kính `security-auditor` |
| 5 | Báo cáo | `report.md`: Phạm vi, Phương pháp, Phát hiện (bảng có cột `Mức`; secret chỉ ghi vị trí + loại, giá trị che), Kết luận | `reviewer` · lăng kính `security-auditor` |
| 6 | Chuyển việc | S1/S2 → hạng mục Sửa lỗi / Nâng cấp (`analyst`); secret lộ → user xoay vòng khoá | `analyst`, điều phối viên |
| 7 | Cổng | `reviewer-done` ĐẠT → `verify --stage report` — **phiên mới**, tách phiên audit | `reviewer` |

Không làm: quét/tấn công hệ thống thật (môi trường đang chạy, API, máy chủ) khi user chưa duyệt; in hoặc chép giá trị secret; sửa code/cấu hình; tự xoay vòng khoá; báo phát hiện không có bằng chứng tái hiện được.

**Review:** `reviewer-done` (mọi vùng trong phạm vi được đi qua, phát hiện có bằng chứng, mức đúng thang, S1 đã báo user). Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Audit bảo mật của bảng "Pipeline báo cáo (loại B)".
