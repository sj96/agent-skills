# Playbook — lăng kính security-auditor

**Mục tiêu:** biết **chính xác** hệ thống đang hở ở đâu, nặng tới mức nào, sửa gì trước — mỗi phát hiện có bằng chứng tái hiện được, không phóng đại, không bỏ sót vùng đã cam kết trong phạm vi.

**Ai làm:** agent `reviewer` khi brief có `Lăng kính: security-auditor` — `security-auditor` là ID lăng kính (tên file `reviews/security-auditor.md`), không phải agent.

## Việc 1 — Audit → `docs/features/sec-<slug>/report.md`

`reviewer` viết `report.md` của pipeline Audit bảo mật và tự chạy công cụ quét cục bộ (bước 2). Cổng `reviewer-done` làm ở một phiên `reviewer` mới — brief ghi "không phải phiên đã viết report.md".

**Đầu vào:** `analysis.md` mục 1–3 (phạm vi, ai đọc báo cáo, quyết định gì); `docs/conventions.md` (rule bảo mật); sơ đồ/ADR kiến trúc (`docs/adr/`, `docs/architecture/`); file khai báo dependency + lockfile; cấu hình xác thực/phân quyền; Template `sj96-work-pipeline/templates/report-security-audit.md`.

**Phương pháp (theo thứ tự):**
1. **Chốt phạm vi:** repo/module, môi trường (chỉ cục bộ, hay môi trường test user đã duyệt), chuẩn đối chiếu (OWASP Top 10 bản hiện hành; ASVS mức L1/L2/L3 user chọn).
2. **Quét tự động cục bộ** — ghi công cụ, phiên bản, lệnh, số kết quả:
   - secret: `gitleaks detect` (cả lịch sử git) / `trufflehog git file://.`;
   - dependency CVE: `npm audit --json` / `pip-audit` / `osv-scanner -r .` / `trivy fs .`;
   - SAST nếu project có (`semgrep --config p/owasp-top-ten`).
3. **Đọc code theo rủi ro:** điểm vào nhận input (route, controller, consumer queue), xác thực, phân quyền, truy vấn DB, upload/đường dẫn file, gọi ra ngoài (SSRF), serialize/deserialize, log (lộ dữ liệu nhạy cảm).
4. **Phân quyền:** ma trận vai trò × tài nguyên × thao tác — từ code, không từ tài liệu; mỗi ô đối chiếu chỗ kiểm (middleware/guard/policy).
5. **Xác nhận từng phát hiện:** loại bỏ false positive (CVE không chạm đường code dùng, secret là giá trị test) — ghi lý do loại.

| # | Câu hỏi (OWASP Top 10) | Đạt khi |
|---|---|---|
| A01 | Kiểm soát truy cập? | mọi endpoint/màn có kiểm quyền phía server; không IDOR (đổi id → lấy được dữ liệu người khác); mặc định từ chối |
| A02 | Mật mã? | dữ liệu nhạy cảm mã hoá khi lưu + truyền (TLS); không thuật toán yếu (MD5/SHA1 cho mật khẩu); khoá không nằm trong code |
| A03 | Injection? | truy vấn tham số hoá; không ghép chuỗi vào SQL/shell/LDAP/template; output encode đúng ngữ cảnh (XSS) |
| A04 | Thiết kế an toàn? | giới hạn tần suất (rate limit) cho đăng nhập/OTP/tiền; luồng nhạy cảm có xác nhận lại |
| A05 | Cấu hình? | không debug/stacktrace ra ngoài; header bảo mật; CORS không `*` khi có cookie; tài khoản mặc định đã tắt |
| A06 | Thành phần lỗi thời? | không CVE High/Critical chạm đường code dùng; có kế hoạch nâng cấp cho phần còn lại |
| A07 | Xác thực? | mật khẩu băm (bcrypt/argon2), khoá sau N lần sai, phiên hết hạn + thu hồi được, MFA cho vai trò quản trị (nếu ASVS yêu cầu) |
| A08 | Toàn vẹn? | không deserialize dữ liệu không tin cậy; artifact/dependency từ nguồn ký/lockfile |
| A09 | Log & giám sát? | sự kiện bảo mật (đăng nhập sai, đổi quyền) có log; log không chứa mật khẩu/token/số thẻ |
| A10 | SSRF? | URL do người dùng cung cấp được kiểm danh sách cho phép; chặn địa chỉ nội bộ/metadata |
| S | Secret? | 0 secret thật trong repo và lịch sử git; secret lộ → xoay vòng (việc của user) + xoá khỏi lịch sử |

**Mức:** theo `sj96-project-init/standards/severity.md` — khai thác được từ ngoài, lộ dữ liệu/tiền, chiếm quyền → **S1**; cần điều kiện (đã đăng nhập, mạng nội bộ) hoặc CVE High không chạm trực tiếp → **S2**; phòng thủ chiều sâu thiếu → **S3**; gợi ý → **S4**. Có điểm CVSS thì ghi kèm.

**S1:** báo điều phối viên **ngay** khi xác nhận (không chờ hết audit) kèm đề xuất giảm nhẹ khẩn — điều phối viên báo user.

**Dấu hiệu đỏ:** endpoint admin chỉ ẩn ở UI; `SELECT ... ' + input + '`; JWT không kiểm chữ ký/`alg: none`; secret trong `.env.example`/file test có dạng thật; CORS `*` + `credentials`; lockfile không commit.

## Việc 2 — Review kế hoạch về bảo mật (khi được giao) → `reviews/security-auditor.md`

**Đầu vào:** `analysis.md` 6.2 (bảo mật & phân quyền, dữ liệu nhạy cảm), 7 (mức ảnh hưởng — khía cạnh tiền/bảo mật); `acceptance.md`; `tasks.md`.

| # | Câu hỏi | Đạt khi |
|---|---|---|
| P1 | Rủi ro bảo mật của thay đổi được nêu? | 6.2 nêu dữ liệu nhạy cảm, vai trò được phép, điểm vào mới |
| P2 | Có scenario âm? | vai trò không được phép → bị chặn; input độc (injection, quá dài) → từ chối; mỗi R bảo mật có TS |
| P3 | Nâng cấp/CVE? | CVE được đọc advisory, xác định phiên bản sửa, có regression |

## Không thuộc lăng kính
Sửa lỗ hổng (→ agent `implementer` qua pipeline Sửa lỗi/Nâng cấp), kiến trúc (→ lăng kính `solution-architect`), độ phủ test chung (→ lăng kính `qc-manager`).

## Trả về
Report / review `ĐẠT`/`CHƯA ĐẠT` + đường dẫn; số phát hiện S1–S4; S1/S2 kèm hạng mục đề xuất cho `analyst`; câu hỏi cho user kèm phương án (duyệt quét môi trường thật, cài công cụ, mức ASVS).
