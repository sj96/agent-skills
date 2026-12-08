# <Tên feature> — Changelog

> Ghi **ngay khi** thay đổi xong, mỗi file một dòng, kể cả file tài liệu/cấu hình/asset.
> - **Chạy song song:** agent làm task T<n> ghi bảng cùng cột vào `changelog/T<n>.md`; điều phối viên gộp bằng `pipeline-check merge-changelog <feature>`.
> - **Thao tác:** `tạo` · `sửa` · `xoá`. Một file đổi tên = `xoá` đường dẫn cũ + `tạo` đường dẫn mới.
> - **Vì sao:** nguồn truy ngược được — R-id, TS-id, B-id (lỗi), rule ID (`DIR-06`), Jira key; ngoài kế hoạch task thì ghi `Phát sinh: <lý do>`; theo user thì `user yêu cầu|quyết định|đồng ý <ngày>` (chữ "user" đơn lẻ không được tính).
> - **Sửa/xoá `.spec`, `.cpt`, `test-scenarios.md`:** Vì sao phải có R-/BR-/TS- hoặc `user yêu cầu|quyết định|đồng ý ...` — scenario không sửa vì test không pass.
> - **Commit:** để trống; chỉ điền hash khi user yêu cầu commit (điền cho mọi dòng thuộc commit đó).
> - **Không ghi ở đây — file kế hoạch:** `analysis.md`, `acceptance.md`, `test-scenarios.md`, spec/concept viết ở bước 4 rồi đóng băng, ADR viết ở bước 3, `reviews/`, `handoff/` (truy vết bằng hash đóng băng + git; handoff chỉ là bàn giao giữa agent). Pipeline không có `tasks.md` (Thiết kế test): điều phối viên ghi `CHANGELOG.md` của project, không dùng file này.
>
> `pipeline-check verify --stage done` đối chiếu bảng này với bảng Output của từng task và với file thực tế trên đĩa.

| Ngày | Task | Thao tác | Đường dẫn | Thay đổi | Vì sao | Commit |
|---|---|---|---|---|---|---|
