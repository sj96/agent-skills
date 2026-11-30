/**
 * Step implementation cho specs/tai-khoan/dang-nhap/email-web.spec + specs/tai-khoan/dang-nhap/dang-nhap-web.cpt (gauge-ts).
 */
import { Step } from 'gauge-ts';
import { account } from '../support/web/accounts';
import { page } from '../support/web/browser';
import { resolveText } from '../support/core/variables';
import { LoginPage } from '../support/web/pages/login_page';

export default class WebLoginSteps {
  @Step('nhập email của tài khoản <who>')
  public async enterAccountEmail(who: string): Promise<void> {
    await new LoginPage(page()).enterEmail(account(who).email);
  }

  @Step('nhập mật khẩu của tài khoản <who>')
  public async enterAccountPassword(who: string): Promise<void> {
    await new LoginPage(page()).enterPassword(account(who).password);
  }

  @Step('nhập email <email>')
  public async enterEmail(email: string): Promise<void> {
    await new LoginPage(page()).enterEmail(resolveText(email));
  }

  @Step('nhập mật khẩu <password>')
  public async enterPassword(password: string): Promise<void> {
    await new LoginPage(page()).enterPassword(resolveText(password));
  }
}
