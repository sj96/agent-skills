/**
 * Step implementation cho specs/vi/so-du/xem-so-du.spec + specs/vi/so-du/so-du.cpt (gauge-ts).
 * Step viết ở mức nghiệp vụ; ánh xạ "của mình"/"của người khác" sang dữ liệu test lấy từ biến môi trường
 * (env/<môi trường>/*.properties hoặc CI) — không hardcode id, token.
 */
import { BeforeSuite, DataStoreFactory, Step } from 'gauge-ts';
import { strict as assert } from 'assert';
import { ApiClient, describeExchange, type ApiResponse } from '../support/api/api_client';
import { loadSpec, validateResponse } from '../support/api/schema';
import { setVar } from '../support/core/variables';

const WALLETS: Record<string, string | undefined> = {
  'của mình': process.env.TEST_WALLET_ID,
  'của người khác': process.env.TEST_OTHER_WALLET_ID,
};

let api: ApiClient;

/** Response của bước gọi API gần nhất trong scenario — các bước kiểm tra đọc lại từ đây. */
function lastResponse(): { path: string; res: ApiResponse } {
  const saved = DataStoreFactory.getScenarioDataStore().get('last') as { path: string; res: ApiResponse } | undefined;
  assert.ok(saved, 'Chưa có bước gọi API nào trước bước kiểm tra này');
  return saved;
}

function walletId(whose: string): string {
  const id = WALLETS[whose];
  assert.ok(id, `Chưa cấu hình ví "${whose}" (TEST_WALLET_ID / TEST_OTHER_WALLET_ID)`);
  return id;
}

export default class WalletSteps {
  @BeforeSuite()
  public async setUp(): Promise<void> {
    api = new ApiClient(process.env.API_BASE_URL ?? '', process.env.API_TOKEN);
    await loadSpec(process.env.OPENAPI_SPEC ?? 'contracts/wallet.openapi.yaml');
  }

  @Step('gửi request xem số dư ví <whose> bằng tài khoản <who>')
  public async viewBalance(whose: string, _who: string): Promise<void> {
    const path = `/v1/wallets/${walletId(whose)}/balance`;
    DataStoreFactory.getScenarioDataStore().put('last', { path, res: await api.get(path) });
  }

  @Step('gửi request xem số dư ví <whose> không kèm token')
  public async viewBalanceWithoutLogin(whose: string): Promise<void> {
    const path = `/v1/wallets/${walletId(whose)}/balance`;
    DataStoreFactory.getScenarioDataStore().put('last', { path, res: await api.get(path, { token: null }) });
  }

  @Step('kiểm tra kết quả thành công và đúng contract <endpoint>')
  public async succeedsWithContract(endpoint: string): Promise<void> {
    const { path, res } = lastResponse();
    assert.equal(res.status, 200, describeExchange('GET', path, res));
    const [method, template] = endpoint.split(' ');
    assert.deepEqual(validateResponse(method.toLowerCase(), template, res.status, res.body), []);
  }

  @Step('kiểm tra bị từ chối với mã <status> đúng contract <endpoint>')
  public async rejectedWithContract(status: string, endpoint: string): Promise<void> {
    const { path, res } = lastResponse();
    assert.equal(res.status, Number(status), describeExchange('GET', path, res));
    const [method, template] = endpoint.split(' ');
    assert.deepEqual(validateResponse(method.toLowerCase(), template, res.status, res.body), []);
  }

  @Step('kiểm tra bị từ chối với mã <first> hoặc <second>')
  public async rejectedWithEither(first: string, second: string): Promise<void> {
    const { path, res } = lastResponse();
    assert.ok([Number(first), Number(second)].includes(res.status), describeExchange('GET', path, res));
  }

  /** Lưu body của response gần nhất vào biến để kiểm bằng step JSON dùng chung (`kiểm tra JSON ":SC_resp" <bảng>`). */
  @Step('lưu body phản hồi vào <variable>')
  public saveBody(variable: string): void {
    setVar(variable, lastResponse().res.body);
  }

  @Step('lưu mã trạng thái phản hồi vào <variable>')
  public saveStatus(variable: string): void {
    setVar(variable, lastResponse().res.status);
  }
}
