# <Feature> — Ghi chép khám phá ARTEMIS

> Đọc file này trước khi khám phá lại — chỉ khám phá phần còn thiếu hoặc khi app đổi giao diện.
> Cập nhật: <YYYY-MM-DD> · App build: <version/build>

## Thiết bị
| Nền tảng | Serial / UDID | Model | OS | Độ phân giải |
|---|---|---|---|---|
| Android | | | | |

## Luồng theo test scenario
| TS | Trace ARTEMIS | Màn đi qua | Ghi chú |
|---|---|---|---|
| TS-01 | <trace id> | <Login → OTP → Home> | |

## Locator theo màn
### <Tên màn>
| Phần tử | Android (ưu tiên → thấp) | iOS (ưu tiên → thấp) | Bounds (Android) | Toạ độ dự phòng (x%, y%) | Ghi chú |
|---|---|---|---|---|---|
| <nút Tiếp tục> | `~continue_button` · `android=new UiSelector().text("Tiếp tục")` | `~continue_button` | `[48,2050][1032,2160]` | 50, 88 | thiếu resource-id → debt |

## Thời gian chờ đo được
| Bước | Thời gian thực (từ trace) | Timeout đặt trong code | Ghi chú |
|---|---|---|---|
| <bấm Tiếp tục → màn OTP hiện> | <1.8s> | <5s> | |

## UI thoáng qua
| Phần tử | Hiện bao lâu | Cách bắt |
|---|---|---|
| <toast "Đã gửi OTP"> | <~2s> | <`find` timeout 3s ngay sau khi bấm> |
