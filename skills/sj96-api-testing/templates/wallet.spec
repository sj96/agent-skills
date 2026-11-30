# Số dư ví

Đặt tại specs/vi/so-du/xem-so-du.spec, concept cạnh nó: specs/vi/so-du/so-du.cpt.
Nguồn: docs/features/so-du/test-scenarios.md — mỗi scenario là 1 test scenario, ID ở tag ts-<n>.
Viết ở mức nghiệp vụ; chi tiết gọi API nằm trong step implementation, chuỗi bước dùng lại nằm trong concept.

Tags: api, so-du

## chủ ví xem được số dư ví của mình
Tags: ts-01, s1, a2, smoke

* xem số dư hợp lệ của ví "của mình" bằng tài khoản "chủ ví"

## chưa đăng nhập thì không xem được số dư
Tags: ts-05, s2, a3, security

* gửi request xem số dư ví "của mình" không kèm token
* kiểm tra bị từ chối với mã "401" đúng contract "GET /v1/wallets/{id}/balance"

## không xem được số dư ví của người khác
Tags: ts-06, s1, a2, security

* gửi request xem số dư ví "của người khác" bằng tài khoản "chủ ví"
* kiểm tra bị từ chối với mã "403" hoặc "404"
* lưu body phản hồi vào ":SC_loi"
* kiểm tra JSON ":SC_loi" tại "$..amount" "not exists"
