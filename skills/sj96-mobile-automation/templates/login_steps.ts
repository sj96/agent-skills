/**
 * Step implementation cho specs/tai-khoan/dang-nhap/so-dien-thoai.spec + specs/tai-khoan/dang-nhap/dang-nhap.cpt (gauge-ts).
 * Hook chỉ chạy cho scenario có tag "mobile" — chạy spec API không mở phiên Appium.
 */
import { AfterScenario, AfterSuite, BeforeScenario, ExecutionContext, Gauge, Step } from 'gauge-ts';
import { strict as assert } from 'assert';
import * as path from 'path';
import { driver, endSession, ensureSession, restartApp } from '../support/mobile/session';
import { resolveText } from '../support/core/variables';
import { loginScreen } from '../support/mobile/screens/login_screen';

export default class LoginSteps {
  @BeforeScenario({ tags: ['mobile'] })
  public async startFromCleanApp(): Promise<void> {
    await ensureSession();
    await restartApp();
  }

  @AfterSuite()
  public async closeSession(): Promise<void> {
    await endSession();
  }

  /**
   * Scenario fail → chụp màn hình thiết bị (screenshot mặc định của Gauge chụp máy chạy test, không phải điện thoại)
   * và ghi đường dẫn vào báo cáo làm bằng chứng.
   */
  @AfterScenario({ tags: ['mobile'] })
  public async captureDeviceOnFailure(context: ExecutionContext): Promise<void> {
    if (!context.getCurrentScenario()?.getIsFailing()) return;
    const file = path.join(process.env.gauge_reports_dir ?? 'reports', `device-${Date.now()}.png`);
    await driver().saveScreenshot(file);
    Gauge.writeMessage(`Screenshot thiết bị: ${file}`);
  }

  @Step('nhập số điện thoại <phone>')
  public async enterPhone(phone: string): Promise<void> {
    await loginScreen.enterPhone(resolveText(phone));
  }

  @Step('bấm nút tiếp tục')
  public async tapContinue(): Promise<void> {
    await loginScreen.tapContinue();
  }

  @Step('kiểm tra thông báo lỗi số điện thoại <message>')
  public async seePhoneError(message: string): Promise<void> {
    assert.equal(await loginScreen.phoneErrorText(), message);
  }
}
