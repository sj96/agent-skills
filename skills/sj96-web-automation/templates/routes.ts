/**
 * Danh mục trang theo tên nghiệp vụ dùng trong spec (`mở trang "đăng nhập"`) → đường dẫn + dấu hiệu đã tới trang.
 * Spec chỉ dùng tên; route nằm duy nhất ở đây, đổi route chỉ sửa một chỗ. Page object nằm ở support/web/pages/.
 */
import type { Locator, Page } from 'playwright';

export interface PageInfo {
  /** Đường dẫn tương đối với `WEB_BASE_URL`. */
  path: string;
  /** Phần tử chỉ có khi trang đã tải xong — dùng để chờ thay cho sleep. */
  ready: (page: Page) => Locator;
}

const pages: Record<string, PageInfo> = {
  'đăng nhập': { path: '/login', ready: (p) => p.getByRole('heading', { name: 'Đăng nhập' }) },
  'tổng quan': { path: '/dashboard', ready: (p) => p.getByRole('heading', { name: 'Tổng quan' }) },
};

/**
 * Thông tin trang theo tên trong spec.
 *
 * @throws Error khi tên chưa khai báo — thêm vào `pages`, không viết URL vào spec.
 */
export function pageInfo(name: string): PageInfo {
  const info = pages[name];
  if (!info) throw new Error(`Trang "${name}" chưa khai báo trong support/web/routes.ts`);
  return info;
}
