# Đăng nhập bằng số điện thoại

Đặt tại specs/tai-khoan/dang-nhap/so-dien-thoai.spec, concept cạnh nó: specs/tai-khoan/dang-nhap/dang-nhap.cpt.
Nguồn: docs/features/dang-nhap/test-scenarios.md — mỗi scenario là 1 test scenario, ID ở tag ts-<n>.
Viết ở mức nghiệp vụ; locator, thao tác màn hình nằm trong screen object, chuỗi bước dùng lại nằm trong concept.

Tags: mobile, dang-nhap

## số điện thoại 9 số bị từ chối
Tags: ts-02, s2, a3, boundary

* nhập số điện thoại "091234567" và bấm tiếp tục
* kiểm tra thông báo lỗi số điện thoại "Số điện thoại không hợp lệ"
