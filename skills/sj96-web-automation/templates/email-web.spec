# Đăng nhập web bằng email

Đặt tại specs/tai-khoan/dang-nhap/email-web.spec, concept cạnh nó: specs/tai-khoan/dang-nhap/dang-nhap-web.cpt.
Nguồn: docs/features/dang-nhap/test-scenarios.md — mỗi scenario là 1 test scenario, ID ở tag ts-<n>.
Viết ở mức nghiệp vụ: tên trang, nhãn nút người dùng thấy; URL, locator, mật khẩu thật nằm trong support/web.

Tags: web, dang-nhap

## chủ ví đăng nhập thành công
Tags: ts-11, s1, a2, smoke

* đăng nhập web bằng tài khoản "chủ ví"
* kiểm tra trang "tổng quan" hiển thị

## sai mật khẩu thì bị từ chối
Tags: ts-12, s1, a2, security

* đăng nhập web bằng tài khoản "chủ ví" với mật khẩu "sai-mat-khau-1"
* kiểm tra thông báo lỗi "Email hoặc mật khẩu không đúng"

## email sai định dạng bị từ chối
Tags: ts-13, s2, a3, boundary

* mở trang "đăng nhập"
* nhập email "chu-vi.example.com"
* nhập mật khẩu "mat-khau-bat-ky"
* bấm nút "Đăng nhập"
* kiểm tra thông báo lỗi "Email không hợp lệ"
