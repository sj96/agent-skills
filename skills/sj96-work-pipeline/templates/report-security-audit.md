# Audit bảo mật — <hệ thống / module> — Báo cáo

<!-- Đặt tại docs/features/sec-<slug>/report.md (pipeline Audit bảo mật). reviewer · lăng kính security-auditor viết.
     verify --stage report kiểm: đủ mục ## dưới đây (đúng chữ), không còn <...>; Phát hiện là bảng có cột Mức (S1–S4).
     Không in giá trị secret — chỉ vị trí + loại, giá trị che (vd `AKIA****`). S1 đã báo điều phối viên ngay khi xác nhận.
     Xoá comment này khi dùng. -->

## Phạm vi
- **Đối tượng:** <repo/module, commit `abc123`>
- **Môi trường:** <chỉ mã nguồn cục bộ | môi trường test `URL` — user duyệt yyyy-mm-dd: "nguyên văn">
- **Chuẩn:** <OWASP Top 10 (2021) + ASVS 4.0 mức L2>
- **Ngoài phạm vi:** <hạ tầng mạng, pentest prod, ...>

## Phương pháp
| Bước | Công cụ / cách | Phiên bản | Lệnh | Kết quả thô |
|---|---|---|---|---|
| Secret (repo + lịch sử git) | <gitleaks> | <8.21.2> | <`gitleaks detect --report-path reports/gitleaks.json`> | <3 phát hiện, 2 false positive> |
| CVE dependency | <osv-scanner> | <1.9.1> | <`osv-scanner -r . --format json`> | <5 CVE: 1 Critical, 2 High> |
| Đọc code theo rủi ro | <OWASP A01–A10> | — | <điểm vào: `src/routes/**`, auth: `src/auth/**`> | <ghi chú> |
| Phân quyền | <ma trận vai trò × tài nguyên × thao tác> | — | <từ `src/policies/**`> | <ghi chú> |

## Phát hiện
Mức theo `sj96-project-init/standards/severity.md` (+ CVSS nếu có). Không có phát hiện → 1 dòng "—", Mức S4.

| # | Mức | Hạng mục OWASP/ASVS | Vị trí | Phát hiện + bằng chứng | Đề xuất | Hạng mục xử lý |
|---|---|---|---|---|---|---|
| 1 | <S1> | <A01 — IDOR> | <`src/routes/orders.ts:31`> | <`GET /orders/:id` không kiểm chủ sở hữu; user A đọc được đơn của user B (request + response đã che)> | <kiểm chủ sở hữu ở policy> | <W12 `bug-orders-idor`> |
| 2 | <S2> | <A06 — CVE-2024-xxxx (CVSS 8.1)> | <`package-lock.json` lodash 4.17.20> | <hàm bị ảnh hưởng `template` được gọi ở `src/mail.ts:12`> | <nâng lên 4.17.21> | <W13 `dep-lodash`> |

## Kết luận
- **Tổng hợp:** <S1: 1 · S2: 2 · S3: 4 · S4: 1>
- **Đánh giá:** <đạt/không đạt mức ASVS đã chọn; điều cần làm trước release>
- **Việc tiếp theo:** <hạng mục Sửa lỗi / Nâng cấp đã đề xuất cho analyst (kế hoạch tổng); secret cần user xoay vòng>
