/**
 * Step dùng chung cho mọi trang web (gauge-ts): mở trang, bấm nút, kiểm tra trang, thông báo lỗi + hook phiên trình duyệt.
 * Hook chỉ chạy cho scenario có tag "web" — chạy spec API/mobile không mở trình duyệt.
 */
import { AfterScenario, AfterSuite, BeforeScenario, ExecutionContext, Gauge, Step } from 'gauge-ts';
import { strict as assert } from 'assert';
import * as path from 'path';
import { closeBrowser, closeContext, openContext, page } from '../support/web/browser';
import { pageInfo } from '../support/web/routes';

export default class WebCommonSteps {
  @BeforeScenario({ tags: ['web'] })
  public async openCleanContext(): Promise<void> {
    await openContext();
  }

  /** Scenario fail → giữ screenshot + trace làm bằng chứng và ghi đường dẫn vào báo cáo Gauge. */
  @AfterScenario({ tags: ['web'] })
  public async closeScenarioContext(context: ExecutionContext): Promise<void> {
    const failing = context.getCurrentScenario()?.getIsFailing() ?? false;
    const dir = failing ? path.join(process.env.gauge_reports_dir ?? 'reports', 'web', `fail-${Date.now()}`) : undefined;
    for (const file of await closeContext(dir)) Gauge.writeMessage(`Bằng chứng: ${file}`);
  }

  @AfterSuite()
  public async closeAll(): Promise<void> {
    await closeBrowser();
  }

  @Step('mở trang <name>')
  public async openPage(name: string): Promise<void> {
    const info = pageInfo(name);
    await page().goto(info.path);
    await info.ready(page()).waitFor();
  }

  @Step('bấm nút <name>')
  public async clickButton(name: string): Promise<void> {
    await page().getByRole('button', { name, exact: true }).click();
  }

  @Step('kiểm tra trang <name> hiển thị')
  public async seePage(name: string): Promise<void> {
    const info = pageInfo(name);
    await page().waitForURL((url) => url.pathname === info.path);
    await info.ready(page()).waitFor();
  }

  @Step('kiểm tra thông báo lỗi <message>')
  public async seeError(message: string): Promise<void> {
    const alert = page().getByRole('alert');
    await alert.waitFor();
    assert.equal((await alert.innerText()).trim(), message, `Thông báo lỗi trên trang ${page().url()}`);
  }
}
