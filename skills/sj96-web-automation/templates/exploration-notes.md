# <Tính năng> — ghi chép khám phá web

> Ngày: <YYYY-MM-DD> · Môi trường: <URL staging/dev> · Trình duyệt: <msedge 1xx / chromium> · Viewport: <1366×768> · Công cụ: <claude-in-chrome / playwright codegen / tay>
> Đọc file này trước khi viết/sửa page object — không khám phá lại phần đã ghi.

## Trang
| Tên trong spec | Route | Dấu hiệu đã tải xong (`ready`) | Thời gian tải đo được |
|---|---|---|---|
| <đăng nhập> | </login> | <heading "Đăng nhập"> | <0,8s> |

## Phần tử
| Trang | Phần tử | Locator ưu tiên (role/label/text) | Dự phòng (test id) | Ghi chú |
|---|---|---|---|---|
| <đăng nhập> | <ô email> | <`getByLabel('Email', { exact: true })`> | <`getByTestId('login-email')`> | |
| <đăng nhập> | <nút đăng nhập> | <`getByRole('button', { name: 'Đăng nhập' })`> | | |

## Hành vi động
| Sau thao tác | Điều gì xảy ra | Cách chờ | Thời gian đo |
|---|---|---|---|
| <bấm "Đăng nhập" sai mật khẩu> | <`role=alert` hiện "Email hoặc mật khẩu không đúng"> | <`getByRole('alert').waitFor()`> | <0,3s> |

## Thiếu sót của app cho automation (→ `docs/debt.md`, S3)
- <ô X không có label/aria-label → phải dùng test id / CSS>
