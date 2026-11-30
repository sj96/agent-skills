/**
 * Phiên Appium cho Gauge — WebdriverIO ở chế độ standalone (`remote()`), không dùng test runner của WDIO.
 * Mở phiên khi scenario mobile đầu tiên chạy, đóng khi hết suite; capabilities lấy từ biến môi trường
 * (env/<môi trường>/*.properties hoặc CI) để cùng spec chạy được local, simulator và device farm.
 */
import { remote } from 'webdriverio';

let current: WebdriverIO.Browser | undefined;

/** Capabilities theo `PLATFORM` (android | ios); farm thêm user/key qua biến môi trường của farm. */
function capabilities(): WebdriverIO.Capabilities {
  const common = { 'appium:app': process.env.APP_PATH, 'appium:newCommandTimeout': 120 };
  if ((process.env.PLATFORM ?? 'android').toLowerCase() === 'ios') {
    return { platformName: 'iOS', 'appium:automationName': 'XCUITest', 'appium:udid': process.env.IOS_UDID, ...common };
  }
  // ANDROID_SERIAL = thiết bị user đã chọn (adb devices -l) — nhiều thiết bị thì phải hỏi user, không tự chọn.
  return { platformName: 'Android', 'appium:automationName': 'UiAutomator2', 'appium:udid': process.env.ANDROID_SERIAL, ...common };
}

/** Phiên hiện tại; mở mới nếu chưa có. */
export async function ensureSession(): Promise<WebdriverIO.Browser> {
  current ??= await remote({
    hostname: process.env.APPIUM_HOST ?? '127.0.0.1',
    port: Number(process.env.APPIUM_PORT ?? 4723),
    logLevel: 'warn',
    capabilities: capabilities(),
  });
  return current;
}

/**
 * Phiên đang mở — dùng trong screen object và step.
 *
 * @throws Error khi chưa mở phiên (scenario thiếu tag `mobile` nên hook không chạy).
 */
export function driver(): WebdriverIO.Browser {
  if (!current) throw new Error('Chưa có phiên Appium — scenario mobile phải có tag "mobile"');
  return current;
}

/** Đóng phiên nếu đã mở. */
export async function endSession(): Promise<void> {
  await current?.deleteSession();
  current = undefined;
}

/** Khởi động lại app để mỗi scenario bắt đầu từ trạng thái sạch, không phụ thuộc thứ tự chạy. */
export async function restartApp(): Promise<void> {
  const appId = process.env.APP_ID ?? ''; // package (Android) / bundle id (iOS)
  await driver().terminateApp(appId);
  await driver().activateApp(appId);
}
