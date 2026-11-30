@echo off
rem Launcher trung gian cho plugin Gauge "ts" trên Windows (lesson S2): plugin gọi "launcher.bat" bằng
rem đường dẫn tương đối nên cmd không tìm thấy. Đặt file này với tên launcher.bat trong một thư mục,
rem thêm thư mục đó lên đầu PATH khi chạy gauge. Đổi version plugin thì sửa đường dẫn bên dưới.
node "%APPDATA%\gauge\plugins\ts\0.5.1\launcher.mjs" %1
