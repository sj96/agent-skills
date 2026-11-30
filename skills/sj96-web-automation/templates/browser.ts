/**
 * Phiên trình duyệt cho Gauge — Playwright dùng như thư viện (Gauge là runner, không dùng @playwright/test).
 * Một browser cho cả suite; mỗi scenario một BrowserContext mới để cookie, storage, cache không rò giữa
 * các scenario. Context bật tracing để scenario fail có trace mở lại được bằng `npx playwright show-trace`.
 */
import * as path from 'path';
import { chromium, firefox, webkit, type Browser, type BrowserContext, type Page } from 'playwright';

let browser: Browser | undefined;
let context: BrowserContext | undefined;
let current: Page | undefined;

/**
 * Mở trình duyệt theo `BROWSER`: chromium | firefox | webkit dùng bản Playwright tải về;
 * chrome | msedge dùng trình duyệt đã cài trên máy (không cần `npx playwright install`).
 */
async function launch(): Promise<Browser> {
  const name = (process.env.BROWSER ?? 'chromium').toLowerCase();
  const headless = process.env.HEADLESS !== 'false';
  if (name === 'firefox') return firefox.launch({ headless });
  if (name === 'webkit') return webkit.launch({ headless });
  return chromium.launch({ headless, channel: name === 'chromium' ? undefined : name });
}

/** Mở context + tab sạch cho scenario; URL tương đối trong `goto` ghép với `WEB_BASE_URL`. */
export async function openContext(): Promise<Page> {
  browser ??= await launch();
  context = await browser.newContext({
    baseURL: process.env.WEB_BASE_URL,
    viewport: { width: Number(process.env.VIEWPORT_WIDTH ?? 1366), height: Number(process.env.VIEWPORT_HEIGHT ?? 768) },
    locale: process.env.WEB_LOCALE ?? 'vi-VN',
  });
  // Mọi thao tác/chờ của Playwright dùng timeout này — đặt theo thời gian đo khi khám phá × 2.
  context.setDefaultTimeout(Number(process.env.WEB_TIMEOUT_MS ?? 10000));
  await context.tracing.start({ screenshots: true, snapshots: true });
  current = await context.newPage();
  return current;
}

/**
 * Tab của scenario đang chạy — dùng trong page object và step.
 *
 * @throws Error khi chưa mở context (scenario thiếu tag `web` nên hook không chạy).
 */
export function page(): Page {
  if (!current) throw new Error('Chưa mở trình duyệt — scenario web phải có tag "web"');
  return current;
}

/**
 * Đóng context của scenario. Có `evidenceDir` (scenario fail) → lưu screenshot toàn trang + trace vào đó.
 *
 * @returns Đường dẫn các file bằng chứng đã lưu (rỗng khi scenario PASS).
 */
export async function closeContext(evidenceDir?: string): Promise<string[]> {
  if (!context) return [];
  const files: string[] = [];
  if (evidenceDir && current) {
    const shot = path.join(evidenceDir, 'screenshot.png');
    await current.screenshot({ path: shot, fullPage: true });
    files.push(shot);
  }
  const trace = evidenceDir ? path.join(evidenceDir, 'trace.zip') : undefined;
  await context.tracing.stop(trace ? { path: trace } : undefined);
  if (trace) files.push(trace);
  await context.close();
  context = undefined;
  current = undefined;
  return files;
}

/** Đóng trình duyệt khi hết suite. */
export async function closeBrowser(): Promise<void> {
  await browser?.close();
  browser = undefined;
}
