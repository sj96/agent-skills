# S2 — Gauge plugin ts trên Windows: cần launcher.bat trung gian gọi đường dẫn tuyệt đối

- **Trạng thái:** active
- **Gặp:** 1 lần · lần cuối 2026-11-28
- **Bước sai gốc:** Triển khai
- **Nguyên nhân:** Plugin `ts` 0.5.1 khai báo lệnh chạy Windows là `launcher.bat` (tương đối); Gauge 1.6.44 gọi qua `cmd` với thư mục hiện hành là project → `'launcher.bat' is not recognized`. `launcher.bat` gốc lại gọi `node launcher.mjs` tương đối nên thêm thư mục plugin vào PATH cũng không đủ.
- **Cách phòng:** Khi dựng Gauge TS trên Windows: tạo `launcher.bat` trung gian `node "%APPDATA%\gauge\plugins\ts\<version>\launcher.mjs" %1`, đặt thư mục chứa nó lên đầu PATH lúc chạy Gauge (skill `sj96-gauge-automation`). Nâng version plugin → sửa đường dẫn; kiểm lại xem bản mới đã sửa chưa.
- **Nguồn:** workflow (repo bộ skill) — kiểm chứng skill sj96-gauge-automation, 2026-11-28
