/**
 * Tìm và thao tác phần tử theo nguyên tắc "locator động trước, toạ độ dự phòng".
 *
 * Locator khai báo trong screen object, mỗi nền tảng một danh sách theo thứ tự ưu tiên
 * (accessibility id → resource-id/predicate → text/class chain → XPath). Toạ độ chỉ dùng khi
 * mọi locator đều không khớp, và luôn tính theo % kích thước màn hình (0–100) để chịu được khác độ phân giải.
 */
import { driver } from './session';

/** Một phần tử trên màn hình, đủ thông tin để tìm trên cả Android và iOS. */
export interface Target {
  /** Tên mô tả dùng trong log và thông báo lỗi, vd: "nút Tiếp tục". */
  name: string;
  /** Locator Android theo thứ tự ưu tiên. */
  android?: string[];
  /** Locator iOS theo thứ tự ưu tiên. */
  ios?: string[];
  /**
   * Toạ độ dự phòng theo % màn hình (0–100, gốc ở góc trên trái), đo khi khám phá bằng ARTEMIS:
   * xPct = x / chiều rộng × 100, yPct = y / chiều cao × 100 (lấy tâm phần tử).
   * `screen` ghi thiết bị/độ phân giải đã đo để biết khi nào cần đo lại.
   */
  fallback?: { xPct: number; yPct: number; screen: string };
}

function selectorsFor(target: Target): string[] {
  return (driver().isAndroid ? target.android : target.ios) ?? [];
}

/**
 * Trả về phần tử đầu tiên đang hiển thị trong số các locator của target.
 *
 * @param target Phần tử cần tìm.
 * @param timeoutMs Thời gian chờ tối đa; lấy từ thời gian đo khi khám phá × hệ số an toàn.
 * @returns Phần tử tìm thấy, hoặc `null` nếu hết thời gian mà không locator nào khớp.
 */
export async function find(target: Target, timeoutMs = 10_000): Promise<WebdriverIO.Element | null> {
  let found: WebdriverIO.Element | null = null;
  // Thử lại cả danh sách cho tới hết hạn: phần tử có thể xuất hiện muộn sau animation hoặc khi chờ mạng.
  await driver()
    .waitUntil(
      async () => {
        for (const selector of selectorsFor(target)) {
          const el = await driver().$(selector);
          if (await el.isDisplayed().catch(() => false)) {
            found = el;
            return true;
          }
        }
        return false;
      },
      { timeout: timeoutMs, interval: 250 },
    )
    .catch(() => undefined);
  return found;
}

/**
 * Chạm vào target; không tìm được bằng locator thì chạm theo toạ độ dự phòng.
 *
 * @throws Error khi không locator nào khớp và target không có toạ độ dự phòng.
 */
export async function tap(target: Target, timeoutMs?: number): Promise<void> {
  const el = await find(target, timeoutMs);
  if (el) {
    await el.click();
    return;
  }
  if (!target.fallback) {
    throw new Error(`Không tìm thấy ${target.name}: ${selectorsFor(target).join(' | ') || '(không có locator)'}`);
  }
  // Log để biết test đang chạy bằng toạ độ — cần bổ sung locator (ghi debt S3), không coi là ổn định lâu dài.
  console.warn(`[locate] ${target.name}: dùng toạ độ dự phòng (đo trên ${target.fallback.screen})`);
  const { xPct, yPct } = target.fallback;
  if (xPct < 0 || xPct > 100 || yPct < 0 || yPct > 100) throw new Error(`${target.name}: toạ độ % ngoài 0–100 (${xPct}, ${yPct})`);
  const { width, height } = await driver().getWindowSize();
  await driver()
    .action('pointer', { parameters: { pointerType: 'touch' } })
    .move({ x: Math.round((width * xPct) / 100), y: Math.round((height * yPct) / 100) })
    .down()
    .pause(50)
    .up()
    .perform();
}

/**
 * Nhập chữ vào ô nhập liệu (xoá nội dung cũ trước khi nhập).
 *
 * @throws Error khi không tìm thấy ô nhập — không có dự phòng toạ độ vì cần focus đúng ô.
 */
export async function typeInto(target: Target, text: string, timeoutMs?: number): Promise<void> {
  const el = await find(target, timeoutMs);
  if (!el) {
    throw new Error(`Không tìm thấy ô nhập ${target.name}: ${selectorsFor(target).join(' | ')}`);
  }
  await el.setValue(text);
}
