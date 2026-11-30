/**
 * Tài khoản test theo tên nghiệp vụ trong spec ("chủ ví") → thông tin đăng nhập từ biến môi trường.
 * Bí mật đặt ở biến môi trường của máy/CI, không commit vào `env/`.
 */
const keys: Record<string, string> = { 'chủ ví': 'OWNER' };

/**
 * Email + mật khẩu của tài khoản.
 *
 * @throws Error khi tên chưa khai báo hoặc thiếu `ACCOUNT_<KEY>_EMAIL` / `ACCOUNT_<KEY>_PASSWORD`.
 */
export function account(who: string): { email: string; password: string } {
  const key = keys[who];
  if (!key) throw new Error(`Tài khoản "${who}" chưa khai báo trong support/web/accounts.ts`);
  const email = process.env[`ACCOUNT_${key}_EMAIL`];
  const password = process.env[`ACCOUNT_${key}_PASSWORD`];
  if (!email || !password) throw new Error(`Thiếu biến môi trường ACCOUNT_${key}_EMAIL / ACCOUNT_${key}_PASSWORD`);
  return { email, password };
}
