/**
 * Page object trang đăng nhập: locator + thao tác của trang, không assert.
 * Locator theo thứ tự ưu tiên: vai trò/nhãn người dùng thấy → test id (dự phòng qua `or`) — không CSS theo layout.
 */
import type { Locator, Page } from 'playwright';

export class LoginPage {
  constructor(private readonly page: Page) {}

  private get email(): Locator {
    return this.page.getByLabel('Email', { exact: true }).or(this.page.getByTestId('login-email'));
  }

  private get password(): Locator {
    return this.page.getByLabel('Mật khẩu', { exact: true }).or(this.page.getByTestId('login-password'));
  }

  async enterEmail(value: string): Promise<void> {
    await this.email.fill(value);
  }

  async enterPassword(value: string): Promise<void> {
    await this.password.fill(value);
  }
}
