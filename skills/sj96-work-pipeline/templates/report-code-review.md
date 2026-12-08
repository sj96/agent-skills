# Review <PR #số / branch> — Báo cáo

<!-- Đặt tại docs/features/rv-<slug>/report.md (pipeline Review). reviewer · lăng kính tech-lead viết (+ reviews/<ID>.md từ các lăng kính
     qc-manager, solution-architect, ui-ux-engineer, security-auditor khi phạm vi chạm; lăng kính tech-lead gộp vào bảng Phát hiện).
     verify --stage report kiểm: đủ mục ## dưới đây (đúng chữ), không còn <...>; Phát hiện là bảng có cột Mức (S1–S4);
     dòng **Kết luận:** ĐẠT hoặc CHƯA ĐẠT. Không sửa code. Đăng comment lên PR chỉ khi user xác nhận (điều phối viên đăng).
     Xoá comment này khi dùng. -->

## Phạm vi review
- **Đối tượng:** <PR #123 `feature/otp` → `main` · commit đầu–cuối `abc123..def456`>
- **Mục tiêu của thay đổi:** <theo mô tả PR / ticket JIRA-123>
- **File:** <số file, dòng +/-; vùng chạm: `src/auth/**`, `specs/login/**`>
- **Lăng kính tham gia:** <tech-lead; + security-auditor (chạm xác thực)>
- **Máy đã kiểm:** <`pipeline-check lint` RESULT ..., unit test ..., CI #881>

## Phát hiện
Mức theo `sj96-project-init/standards/severity.md`. Không có phát hiện → 1 dòng "—", Mức S4.

| # | Mức | Vị trí | Phát hiện | Đề xuất | Vai |
|---|---|---|---|---|---|
| 1 | <S1–S4> | <`src/auth/otp.ts:42`> | <sai/thiếu gì + bằng chứng (trích code, lệnh + output, so với R-/rule)> | <sửa thế nào> | <lăng kính tech-lead> |

## Kết luận
**Kết luận:** <ĐẠT | CHƯA ĐẠT>

- <ĐẠT chỉ khi không còn S1/S2; CHƯA ĐẠT → điều kiện để ĐẠT>
- **Comment lên PR:** <chưa đăng | đã đăng sau khi user xác nhận yyyy-mm-dd — link>
