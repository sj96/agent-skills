# Lessons index — dùng chung

Chỉ chứa lesson `active`. 1 dòng/lesson, tự đủ dùng. Chi tiết: `lessons/<ID>-<slug>.md`. Quy ước: skill `sj96-shared-knowledge`.

**Tag vocabulary:** <!-- thêm tag ở đây trước khi dùng -->
`#requirement` `#design` `#async` `#state` `#api-contract` `#test` `#mobile` `#artemis` `#adb` `#jira` `#figma` `#build` `#env` `#hook` `#tooling` `#delete` `#gauge` `#windows`

| ID | Tags | Quy tắc | Dấu hiệu nhận biết |
|---|---|---|---|
| S5 | #gauge #test | Regex trong spec/bảng Gauge không dùng dấu gạch ngược (Gauge bỏ cả khi viết đôi): viết `[0-9]`, `[.]`; dấu gạch đứng trong ô bảng thì thêm gạch ngược phía trước | Regex có `\d` hoặc `\.` trong spec; kiểm tra "khớp" PASS với giá trị lẽ ra phải sai |
| S4 | #gauge #tooling #test | gauge-ts đổi tham số dạng số/boolean → đặt `tests/core_text_parameter_parser.ts` giữ nguyên chữ | Số 0 đầu biến mất (`0912...` → `912...`), `x.trim is not a function` trong step |
| S3 | #windows #tooling #test | Stryker trên Windows có thể exit 1 dù đạt ngưỡng → gate bằng khoá `.pass` (câu "greater than or equal to break threshold"), không theo exit code | `taskkill` / "error occurred while disposing checkers" trong output Stryker |
| S2 | #gauge #windows #tooling #test | Gauge TS trên Windows: dùng launcher.bat trung gian gọi `launcher.mjs` bằng đường dẫn tuyệt đối, đặt lên đầu PATH khi chạy | `'launcher.bat' is not recognized` khi `gauge validate`/`gauge run` |
| S1 | #hook #tooling #delete | Thay script mà hook/CI/config đang gọi: chuyển chỗ gọi sang bản mới + verify trước, xoá bản cũ sau | Sắp xoá/đổi tên file được tham chiếu bởi hook, cấu hình tool, CI, cron |
