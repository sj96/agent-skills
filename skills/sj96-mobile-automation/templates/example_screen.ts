/**
 * Màn đăng nhập bằng số điện thoại — ví dụ screen object.
 * Locator lấy từ docs/features/dang-nhap/exploration-mobile.md (khám phá bằng ARTEMIS).
 * Đặt tại support/mobile/screens/ — ngoài thư mục step (gauge-ts nạp mọi file trong tests/).
 */
import { find, tap, typeInto, type Target } from '../locate';

const phoneInput: Target = {
  name: 'ô số điện thoại',
  android: ['~phone_input', 'id=com.example.app:id/phone'],
  ios: ['~phone_input'],
};

const continueButton: Target = {
  name: 'nút Tiếp tục',
  android: ['~continue_button', 'android=new UiSelector().text("Tiếp tục")'],
  ios: ['~continue_button', '-ios predicate string:label == "Tiếp tục"'],
  fallback: { xPct: 50, yPct: 88, screen: 'Pixel 7, 1080x2400' },
};

const phoneError: Target = {
  name: 'thông báo lỗi số điện thoại',
  android: ['id=com.example.app:id/phone_error'],
  ios: ['~phone_error'],
};

export const loginScreen = {
  /** Nhập số điện thoại vào ô đăng nhập (xoá nội dung cũ). */
  async enterPhone(phone: string): Promise<void> {
    await typeInto(phoneInput, phone);
  },

  /** Bấm Tiếp tục để chuyển sang bước nhập OTP. */
  async tapContinue(): Promise<void> {
    await tap(continueButton);
  },

  /**
   * Đọc thông báo lỗi dưới ô số điện thoại.
   *
   * @returns Nội dung thông báo, hoặc `null` nếu không có lỗi hiển thị sau 5s.
   */
  async phoneErrorText(): Promise<string | null> {
    const el = await find(phoneError, 5_000);
    return el ? el.getText() : null;
  },
};
