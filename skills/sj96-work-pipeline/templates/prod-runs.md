# Nhật ký chạy trên môi trường thật — <slug>

<!-- Đặt tại docs/features/<slug>/prod-runs.md. Dùng cho pipeline Migration, Hạ tầng, Sửa dữ liệu (verify --stage done)
     và Release (verify --stage report).
     CHỈ ĐIỀU PHỐI VIÊN ghi file này và chỉ điều phối viên chạy lệnh trên môi trường thật — ngay sau khi user duyệt LẦN ĐÓ.
     Agent chuẩn bị script + chạy thử trên môi trường không phải prod (kết quả chạy thử ghi ở tasks.md / changelog, không ở đây).
     Mỗi lần chạy một dòng; duyệt từng lần, không gộp nhiều lần vào một câu duyệt.
     User duyệt: đúng dạng `user duyệt <yyyy-mm-dd>: "<nguyên văn câu duyệt>"`.
     Kết quả: thành công / thất bại + exit code, thời gian chạy, log (đường dẫn). Không để trống.
     Đối soát: số đếm / checksum / smoke trước–sau (vd: "orders: 10 234 → 10 234; tổng amount khớp; smoke 5/5 PASS"). Không để trống.
     Thất bại → dòng kế tiếp là lần rollback (cũng cần user duyệt). Xoá comment này khi dùng. -->

| Lần | Môi trường | Lệnh / script | User duyệt | Kết quả | Đối soát |
|---|---|---|---|---|---|
| 1 | <prod / staging-prod / tên cụm> | <`scripts/migrate/2026-12-01-split-name.sql` @ commit abc123> | <user duyệt 2026-12-01: "ok chạy migrate prod lần 1"> | <thành công, exit 0, 4 phút 12 giây, log `reports/prod-run-1.log`> | <customers: 52 310 → 52 310; full_name null: 0 → 0; checksum cột cũ khớp; smoke 5/5 PASS> |
