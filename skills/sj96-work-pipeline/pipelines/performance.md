# Pipeline: Hiệu năng

Dùng khi phải đưa một chỉ số hiệu năng về **mục tiêu bằng số**: thời gian phản hồi (p95/p99), throughput, bộ nhớ, CPU, thời gian khởi động, kích thước bundle, thời gian truy vấn.

| Không dùng khi | Dùng |
|---|---|
| kết quả sai, không phải chậm | Sửa lỗi |
| chỉ đo/so sánh phương án, chưa định sửa | Spike |
| đổi cấu trúc không có mục tiêu số | Refactor |
| hệ thống đang sập vì tải | Sự cố |

Hồ sơ: `docs/features/perf-<slug>/` — cùng bộ file, cùng `pipeline-check` như Feature; `analysis.md` mục 2 ghi `Pipeline: Hiệu năng`.

| # | Bước | Khác Feature ở đâu |
|---|---|---|
| 1 | Phân tích | **Mục tiêu số** có điều kiện đo (vd: p95 `GET /balance` ≤ 300 ms ở 200 rps, dữ liệu 1 triệu ví; cold start ≤ 2 s trên Pixel 6) — không có số → hỏi user kèm phương án. **Baseline**: đo **lặp ≥ 3 lần** cùng điều kiện (build, dữ liệu, môi trường, máy, warm-up, công cụ + phiên bản), ghi trung vị và độ lệch; lệnh đo ghi lại để chạy lại được. 3.3 = người dùng chờ bao lâu ở đâu |
| 2 | Output | Bảng chỉ số: baseline → mục tiêu; chỉ số không được xấu đi (bộ nhớ, lỗi, CPU) kèm ngưỡng |
| 3 | Cấu trúc + ảnh hưởng | **Profiling có bằng chứng** chỉ ra điểm nóng và % thời gian/tài nguyên (flame graph, `EXPLAIN ANALYZE`, trace APM, profiler Android/iOS, Lighthouse); mỗi tối ưu đề xuất nối với một điểm nóng — không tối ưu theo đoán. Cache: chiến lược invalidation. Mục 6.4 tiêu chí hiệu năng. Mức ảnh hưởng hệ thống không bắt buộc (khuyến nghị khi đổi cache/truy vấn dùng chung). **Test tải** (k6, Gatling, JMeter, Postman performance) cần **user đồng ý trước**: môi trường, mức tải, thời lượng — không bao giờ vào production |
| 4 | Acceptance 🔒 | Scenario đo: đạt mục tiêu ở **≥ 3 lần đo** cùng điều kiện baseline (lệnh + báo cáo); chỉ số không được xấu đi nằm trong ngưỡng; regression chức năng: hành vi không đổi |
| 5 | Break task | Mỗi tối ưu một task, đo lại sau mỗi task; tối ưu không cải thiện → bỏ (ghi số đo), không giữ "cho chắc" |
| — | **Checkpoint** | Mục tiêu + baseline + điểm nóng + acceptance + task (+ kế hoạch test tải nếu có) → user xác nhận → `freeze` |
| 6–8 | Triển khai, kiểm thử, release | Như Feature; lượt chạy cuối gồm đo 3 lần; `CHANGELOG.md` `### Changed` ghi số trước → sau |

Không làm: so số đo khác điều kiện (máy, dữ liệu, build); tắt kiểm tra/validation/log bắt buộc để nhanh hơn; cache không có invalidation; chạy test tải khi chưa có đồng ý, hoặc vào production; báo đạt từ một lần đo.

**Review và kế hoạch tổng:** `Pipeline: Hiệu năng`. Trước checkpoint: `reviewer` · lăng kính `tech-lead`, `solution-architect`, `qc-manager` (+ `technical-consultant` khi công nghệ mới/mức Cao; + `ui-ux-engineer` khi đổi UI) rồi `reviewer-plan`; trước khi báo xong: `reviewer-done`. Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Hiệu năng của bảng "Giao việc theo pipeline".
