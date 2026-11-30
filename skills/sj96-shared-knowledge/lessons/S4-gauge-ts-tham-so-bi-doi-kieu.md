# S4 — gauge-ts tự đổi tham số step sang number/boolean

- **Trạng thái:** active
- **Gặp:** 1 lần · lần cuối 2026-11-29
- **Bước sai gốc:** Triển khai
- **Nguyên nhân:** `PrimitiveParser` mặc định của gauge-ts 0.5.1 đổi mọi tham số trông như số/boolean: `"0912345678"` → 912345678 (mất 0 đầu), `"1.50"` → 1.5, `"true"` → true. Step khai báo `string` vẫn nhận number → gọi `.trim()` lỗi, hoặc tệ hơn: nhập sai dữ liệu mà không báo.
- **Cách phòng:** Mọi project gauge-ts đặt `tests/core_text_parameter_parser.ts` (class mặc định có `canParse` = không phải bảng, `parse` = `getValue()`) — template ở `sj96-gauge-automation/templates/core`. Kiểu dữ liệu do step quyết định (cột `kiểu`, token).
- **Nguồn:** workflow (repo bộ skill) — kiểm chứng thư viện step core, 2026-11-29
