# S1 — Thay script mà hook đang gọi: cài hook mới trước, xoá script cũ sau

- **Trạng thái:** active
- **Gặp:** 1 lần · lần cuối 2026-11-28
- **Bước sai gốc:** Break task
- **Nguyên nhân:** Xoá `guard_acceptance.py` trước khi đổi cấu hình hook sang bản mới. Python báo "không tìm thấy file" với exit 2, Claude Code hiểu exit 2 là lệnh chặn → mọi Bash/PowerShell/Edit/Write bị chặn, agent không tự sửa được; phải nhờ user và dùng tool không bị hook theo dõi.
- **Cách phòng:** Ở bước Break task, task "xoá file X" phải đứng sau task "chuyển mọi chỗ gọi X sang bản mới" và có bước verify chỗ gọi mới chạy được. Với hook: cài hook mới → test hook mới chặn/cho phép đúng → mới xoá script cũ.
- **Nguồn:** workflow (repo bộ skill) — đợt chuyển script Python sang PowerShell/sh, 2026-11-28
