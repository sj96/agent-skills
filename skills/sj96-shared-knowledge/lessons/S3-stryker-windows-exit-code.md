# S3 — Stryker trên Windows: exit code báo FAIL dù đạt ngưỡng → gate bằng câu kết quả

- **Trạng thái:** active
- **Gặp:** 1 lần · lần cuối 2026-11-28
- **Bước sai gốc:** Triển khai
- **Nguyên nhân:** Stryker 10.1 (vitest-runner) khi dọn tiến trình gọi `taskkill` trên tiến trình đã thoát → "An error occurred while disposing checkers" → exit 1, kể cả khi điểm 100% ≥ ngưỡng `break`. `--concurrency 1` không khắc phục.
- **Cách phòng:** Trong `pipeline.conf` đặt `mutation.<tên>.pass = greater than or equal to break threshold` để `pipeline-check run mutation` quyết định PASS theo câu Stryker in ra, không theo exit code. Kiểm lại khi nâng Stryker.
- **Nguồn:** workflow (repo bộ skill) — kiểm chứng skill sj96-unit-testing, 2026-11-28
