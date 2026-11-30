/**
 * Token sinh dữ liệu ngẫu nhiên dùng trong tham số step: `:<loại>[<tuỳ chọn>|<định dạng>]_<độ dài>`.
 * Ví dụ: `:str_9`, `:str[a-z]_5`, `:name[ascii,upper]`, `:phone[+84]`, `:date[-30d~+30d|dd/MM/yyyy]`, `:uuid[v7]`.
 * Bảng đầy đủ: skill sj96-gauge-automation, file fake-data.md. Mỗi lần xuất hiện sinh giá trị mới; cần dùng lại thì lưu
 * vào biến. Ngẫu nhiên có seed (`FAKE_SEED`) để tái hiện đúng dữ liệu của một lần chạy fail.
 */

/** Kết quả sinh: giá trị + phần chữ thừa phía sau token (vd `:str_9abc` → rest `abc`). */
export interface Generated {
  value: unknown;
  rest: string;
}

let state = 0;

/**
 * Đặt seed cho bộ sinh ngẫu nhiên.
 *
 * @returns Seed đã dùng — in ra log để chạy lại với `FAKE_SEED=<seed>`.
 */
export function seedFake(seed?: number): number {
  const used = seed !== undefined && Number.isFinite(seed) ? Math.trunc(seed) : Math.floor(Math.random() * 2 ** 31);
  state = used >>> 0;
  return used;
}
seedFake();

/** mulberry32: đủ đều cho dữ liệu test, tái hiện được theo seed (không dùng cho bảo mật). */
function random(): number {
  state = (state + 0x6d2b79f5) >>> 0;
  let t = state;
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}

function int(min: number, max: number): number {
  return min + Math.floor(random() * (max - min + 1));
}

function pick<T>(items: readonly T[]): T {
  return items[int(0, items.length - 1)];
}

/**
 * Mở rộng lớp ký tự kiểu regex (`a-z`, `A-Z0-9`, `!@#`, `\-` cho dấu gạch) thành danh sách ký tự.
 *
 * @throws Error khi lớp rỗng hoặc khoảng ngược (`z-a`).
 */
export function expandClass(spec: string): string[] {
  const chars = Array.from(spec);
  const out: string[] = [];
  for (let i = 0; i < chars.length; i++) {
    let c = chars[i];
    if (c === '\\' && i + 1 < chars.length) c = chars[++i];
    else if (chars[i + 1] === '-' && i + 2 < chars.length) {
      const from = c.codePointAt(0)!;
      const to = chars[i + 2].codePointAt(0)!;
      if (to < from) throw new Error(`Lớp ký tự sai: ${c}-${chars[i + 2]}`);
      for (let p = from; p <= to; p++) out.push(String.fromCodePoint(p));
      i += 2;
      continue;
    }
    out.push(c);
  }
  if (out.length === 0) throw new Error(`Lớp ký tự rỗng: [${spec}]`);
  return [...new Set(out)];
}

const ALNUM = expandClass('A-Za-z0-9');
const LOWER_ALNUM = expandClass('a-z0-9');
const DIGITS = expandClass('0-9');
const HEX = expandClass('0-9a-f');
const URL_SAFE = expandClass('A-Za-z0-9_\\-');
const CROCKFORD = Array.from('0123456789ABCDEFGHJKMNPQRSTVWXYZ');

function text(pool: readonly string[], n: number): string {
  let s = '';
  for (let i = 0; i < n; i++) s += pick(pool);
  return s;
}

/** Độ dài bắt buộc ở hậu tố `_<n>`; phần sau số là chữ thường trả lại cho chuỗi. */
function lengthOf(kind: string, suffix: string): { n: number; rest: string } {
  const m = /^_(\d+)(.*)$/su.exec(suffix);
  if (!m) throw new Error(`Token :${kind} cần độ dài, vd :${kind}_9`);
  return { n: Number(m[1]), rest: m[2] };
}

/** Độ dài tuỳ chọn ở hậu tố; không có thì dùng mặc định. */
function optionalLength(suffix: string, fallback: number): { n: number; rest: string } {
  const m = /^_(\d+)(.*)$/su.exec(suffix);
  return m ? { n: Number(m[1]), rest: m[2] } : { n: fallback, rest: suffix };
}

// ---------- tuỳ chọn chung: upper, lower, ascii ----------

const CASE_OPTIONS = ['upper', 'lower', 'ascii'];

/** Bỏ dấu tiếng Việt (đ → d). */
export function unaccent(s: string): string {
  return s.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D');
}

/**
 * Tách tuỳ chọn `a,b,c` và kiểm tra tên.
 *
 * @throws Error khi có tuỳ chọn không hỗ trợ — gõ sai không được bỏ qua im lặng.
 */
function options(kind: string, arg: string | undefined, allowed: readonly string[]): Set<string> {
  const list = (arg ?? '').split(',').map((o) => o.trim().toLowerCase()).filter(Boolean);
  for (const o of list) {
    if (!allowed.includes(o) && !CASE_OPTIONS.includes(o)) {
      throw new Error(`:${kind} không có tuỳ chọn "${o}" — dùng: ${[...allowed, ...CASE_OPTIONS].join(', ')}`);
    }
  }
  return new Set(list);
}

function finish(value: string, opts: Set<string>): string {
  let v = opts.has('ascii') ? unaccent(value) : value;
  if (opts.has('upper')) v = v.toUpperCase();
  if (opts.has('lower')) v = v.toLowerCase();
  return v;
}

// ---------- ngày giờ ----------

const WEEKDAY = ['Chủ Nhật', 'Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy'];
const WEEKDAY_SHORT = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];

function pad(n: number, width = 2): string {
  return String(n).padStart(width, '0');
}

/**
 * Định dạng ngày (giờ máy chạy test): yyyy yy MM M dd d HH H hh h mm m ss s SSS a EEEE EEE XXX;
 * chữ trong '...' giữ nguyên. Preset: iso, epoch (giây), epochms.
 */
export function formatDate(d: Date, fmt: string): string | number {
  const preset = fmt.trim().toLowerCase();
  if (preset === 'iso') return d.toISOString();
  if (preset === 'epoch') return Math.floor(d.getTime() / 1000);
  if (preset === 'epochms') return d.getTime();
  const offset = -d.getTimezoneOffset();
  const tokens: Record<string, () => string> = {
    yyyy: () => String(d.getFullYear()), yy: () => pad(d.getFullYear() % 100),
    MM: () => pad(d.getMonth() + 1), M: () => String(d.getMonth() + 1),
    dd: () => pad(d.getDate()), d: () => String(d.getDate()),
    HH: () => pad(d.getHours()), H: () => String(d.getHours()),
    hh: () => pad(d.getHours() % 12 || 12), h: () => String(d.getHours() % 12 || 12),
    mm: () => pad(d.getMinutes()), m: () => String(d.getMinutes()),
    ss: () => pad(d.getSeconds()), s: () => String(d.getSeconds()),
    SSS: () => pad(d.getMilliseconds(), 3), a: () => (d.getHours() < 12 ? 'AM' : 'PM'),
    EEEE: () => WEEKDAY[d.getDay()], EEE: () => WEEKDAY_SHORT[d.getDay()],
    XXX: () => `${offset >= 0 ? '+' : '-'}${pad(Math.floor(Math.abs(offset) / 60))}:${pad(Math.abs(offset) % 60)}`,
  };
  return fmt.replace(/'([^']*)'|yyyy|yy|MM|M|dd|d|HH|H|hh|h|mm|m|ss|s|SSS|a|EEEE|EEE|XXX/g,
    (t, literal: string | undefined) => (literal !== undefined ? literal : tokens[t]()));
}

const OFFSET_PART = /([+-]\d+)(min|[dwmyhs])/giy;

/** Áp chuỗi lệch `+1y-2d+3h` (y năm, m tháng, w tuần, d ngày, h giờ, min phút, s giây); undefined nếu không phải chuỗi lệch. */
function shift(base: Date, spec: string): Date | undefined {
  const s = spec.trim();
  if (s === '' || s.toLowerCase() === 'now') return new Date(base);
  const d = new Date(base);
  OFFSET_PART.lastIndex = 0;
  let consumed = 0;
  let m: RegExpExecArray | null;
  while ((m = OFFSET_PART.exec(s))) {
    const n = Number(m[1]);
    const unit = m[2].toLowerCase();
    if (unit === 'y') d.setFullYear(d.getFullYear() + n);
    else if (unit === 'm') d.setMonth(d.getMonth() + n);
    else if (unit === 'w') d.setDate(d.getDate() + 7 * n);
    else if (unit === 'd') d.setDate(d.getDate() + n);
    else if (unit === 'h') d.setHours(d.getHours() + n);
    else if (unit === 'min') d.setMinutes(d.getMinutes() + n);
    else d.setSeconds(d.getSeconds() + n);
    consumed = OFFSET_PART.lastIndex;
  }
  return consumed === s.length ? d : undefined;
}

/** Một mốc: ngày tuyệt đối (các dạng của `parseDateText`) hoặc chuỗi lệch so với bây giờ. */
function point(spec: string): Date | undefined {
  const s = spec.trim();
  return /^\d/.test(s) ? parseDateText(s) : shift(new Date(), s);
}

/** Dựng Date giờ máy từ các thành phần; undefined khi ngày/giờ không tồn tại (31/02, 25:00). */
function localDate(y: number, mo: number, d: number, h = 0, mi = 0, s = 0, ms = 0): Date | undefined {
  const date = new Date(y, mo - 1, d, h, mi, s, ms);
  const ok = date.getFullYear() === y && date.getMonth() === mo - 1 && date.getDate() === d
    && date.getHours() === h && date.getMinutes() === mi && date.getSeconds() === s;
  return ok ? date : undefined;
}

/**
 * Đọc ngày giờ từ chữ: ISO có múi giờ (`2026-11-29T04:37:03Z`, `...+07:00`), `yyyy-MM-dd[ HH:mm[:ss[.SSS]]]`,
 * `dd/MM/yyyy[ HH:mm[:ss]]` (hoặc `dd-MM-yyyy`), chuỗi lệch (`+3d`, `-1m+2h`) và `now`. Không có múi giờ → giờ máy.
 *
 * @returns undefined khi không phải ngày giờ hợp lệ.
 */
export function parseDateText(input: string): Date | undefined {
  const s = input.trim();
  if (s === '') return undefined;
  if (/^[+-]\d|^now$/i.test(s)) return shift(new Date(), s);
  let m = /^(\d{4})-(\d{2})-(\d{2})(?:[ T](\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{1,3}))?)?)?(Z|[+-]\d{2}:?\d{2})?$/i.exec(s);
  if (m) {
    if (m[8]) {
      const t = Date.parse(s.replace(' ', 'T'));
      return Number.isNaN(t) ? undefined : new Date(t);
    }
    return localDate(+m[1], +m[2], +m[3], +(m[4] ?? 0), +(m[5] ?? 0), +(m[6] ?? 0), +(m[7] ?? '0').padEnd(3, '0'));
  }
  m = /^(\d{1,2})[/-](\d{1,2})[/-](\d{4})(?:[ T](\d{1,2}):(\d{2})(?::(\d{2}))?)?$/.exec(s);
  if (m) return localDate(+m[3], +m[2], +m[1], +(m[4] ?? 0), +(m[5] ?? 0), +(m[6] ?? 0));
  return undefined;
}

let loopIndex: number | undefined;

/** Chạy `fn` với `:index` = i và `:stt` = i + 1 — dùng khi sinh từng phần tử array theo mẫu. */
export function withIndex<T>(i: number, fn: () => T): T {
  const saved = loopIndex;
  loopIndex = i;
  try {
    return fn();
  } finally {
    loopIndex = saved;
  }
}

/**
 * Ngày theo `[<mốc hoặc khoảng>|<định dạng>]`; chỉ một phần mà không phải mốc thì đó là định dạng.
 * Khoảng `a~b` (mỗi đầu là ngày tuyệt đối hoặc chuỗi lệch) → ngày ngẫu nhiên trong khoảng.
 */
function dateValue(kind: string, arg: string | undefined, defaultFormat: string): string | number {
  const parts = (arg ?? '').split('|');
  let spec = parts[0];
  let fmt = parts.length > 1 ? parts.slice(1).join('|') : '';
  // Một phần duy nhất: bắt đầu bằng +/- hoặc là ngày tuyệt đối thì là mốc (sai thì báo lỗi), còn lại là định dạng.
  if (parts.length === 1 && spec !== '' && !spec.includes('~') && !/^([+-]\d|\d{4}-\d{2}-\d{2}|\d{1,2}[/-]\d{1,2}[/-]\d{4}|now$)/i.test(spec.trim())) {
    fmt = spec;
    spec = '';
  }
  let d: Date | undefined;
  if (spec.includes('~')) {
    const [a, b] = spec.split('~').map(point);
    if (!a || !b || b < a) throw new Error(`Khoảng ngày sai: [${spec}] (vd -30d~+30d, 2020-01-01~2020-12-31)`);
    d = new Date(a.getTime() + Math.floor(random() * (b.getTime() - a.getTime() + 1)));
  } else {
    d = point(spec);
    if (!d) throw new Error(`Mốc ngày sai: [${spec}] (vd +3d, -1m+2d, 2025-01-31)`);
  }
  if (kind === 'date' && !spec.includes('~') && !/[hs]|min/i.test(spec)) d.setHours(0, 0, 0, 0);
  return formatDate(d, fmt || defaultFormat);
}

/** Ngày sinh theo tuổi `[min-max|định dạng]`, mặc định 18–60. */
function birthday(arg: string | undefined): string | number {
  const [range, fmt] = (arg ?? '').split('|');
  const m = /^(\d+)-(\d+)$/.exec(range.trim() || '18-60');
  if (!m || Number(m[2]) < Number(m[1])) throw new Error(`Token :birthday cần khoảng tuổi, vd :birthday[18-60] (nhận: [${range}])`);
  const now = new Date();
  // Tuổi trong [min, max]: sinh sau (hôm nay − max − 1 năm) và không muộn hơn (hôm nay − min năm).
  const latest = new Date(now.getFullYear() - Number(m[1]), now.getMonth(), now.getDate());
  const earliest = new Date(now.getFullYear() - Number(m[2]) - 1, now.getMonth(), now.getDate() + 1);
  const d = new Date(earliest.getTime() + Math.floor(random() * (latest.getTime() - earliest.getTime())));
  return formatDate(d, fmt || 'yyyy-MM-dd');
}

// ---------- số ----------

/** Định dạng số: vi `1.234.567,5`, en `1,234,567.5`, vnd `1.234.567 ₫`; rỗng → giữ number. */
function formatNumber(n: number, fmt: string | undefined, scale = 0): string | number {
  const f = (fmt ?? '').trim().toLowerCase();
  if (!f) return n;
  const opts = { minimumFractionDigits: scale, maximumFractionDigits: scale };
  if (f === 'vi') return n.toLocaleString('vi-VN', opts);
  if (f === 'en') return n.toLocaleString('en-US', opts);
  if (f === 'vnd') return `${n.toLocaleString('vi-VN', opts)} ₫`;
  throw new Error(`Định dạng số "${fmt}" không hỗ trợ — vi, en, vnd`);
}

function range(kind: string, arg: string | undefined, decimal: boolean): { min: number; max: number; fmt?: string } {
  const [r, fmt] = (arg ?? '').split('|');
  const num = decimal ? '-?\\d+(?:\\.\\d+)?' : '-?\\d+';
  const m = new RegExp(`^(${num})-(${num})$`).exec(r.trim());
  if (!m || Number(m[2]) < Number(m[1])) throw new Error(`Token :${kind} cần khoảng, vd :${kind}[1-100] (nhận: [${arg ?? ''}])`);
  return { min: Number(m[1]), max: Number(m[2]), fmt };
}

// ---------- định danh ----------

function uuid(opts: Set<string>): string {
  const h = Array.from({ length: 32 }, () => pick(HEX));
  if (opts.has('v7')) {
    // 48 bit đầu là thời điểm (ms) → sắp xếp được theo thời gian tạo.
    const ms = Date.now().toString(16).padStart(12, '0').slice(-12);
    for (let i = 0; i < 12; i++) h[i] = ms[i];
    h[12] = '7';
  } else {
    h[12] = '4';
  }
  h[16] = (8 + int(0, 3)).toString(16);
  const s = h.join('');
  const v = opts.has('nodash') ? s : `${s.slice(0, 8)}-${s.slice(8, 12)}-${s.slice(12, 16)}-${s.slice(16, 20)}-${s.slice(20)}`;
  return finish(v, opts);
}

/** ULID: 10 ký tự thời gian (ms) + 16 ký tự ngẫu nhiên, Crockford base32. */
function ulid(): string {
  let t = Date.now();
  let time = '';
  for (let i = 0; i < 10; i++) {
    time = CROCKFORD[t % 32] + time;
    t = Math.floor(t / 32);
  }
  return time + text(CROCKFORD, 16);
}

// ---------- dữ liệu Việt Nam ----------

const HO = ['Nguyễn', 'Trần', 'Lê', 'Phạm', 'Hoàng', 'Huỳnh', 'Phan', 'Vũ', 'Võ', 'Đặng', 'Bùi', 'Đỗ', 'Hồ', 'Ngô', 'Dương', 'Lý'];
const DEM = ['Văn', 'Thị', 'Hữu', 'Minh', 'Ngọc', 'Thanh', 'Đức', 'Quốc', 'Gia', 'Bảo', 'Thu', 'Xuân'];
const TEN = ['An', 'Bình', 'Châu', 'Dũng', 'Hà', 'Hải', 'Hương', 'Khoa', 'Lan', 'Linh', 'Long', 'Mai', 'Nam', 'Phúc', 'Quân', 'Tâm', 'Trang', 'Tuấn', 'Vy', 'Yến', 'Đạt', 'Thảo'];
const EN_FIRST = ['James', 'Mary', 'John', 'Linda', 'David', 'Emma', 'Daniel', 'Olivia', 'Michael', 'Sophia'];
const EN_LAST = ['Smith', 'Johnson', 'Brown', 'Taylor', 'Miller', 'Wilson', 'Davis', 'Clark'];
// Đầu số di động Việt Nam đang dùng (10 số).
const PHONE_PREFIX = ['032', '033', '034', '035', '036', '037', '038', '039', '056', '058', '070', '076', '077', '078', '079', '081', '082', '083', '084', '085', '086', '088', '089', '090', '091', '093', '094', '096', '097', '098'];
// Mã tỉnh trên CCCD (mẫu các tỉnh lớn).
const CCCD_PROVINCE = ['001', '031', '048', '079', '092', '074', '075', '056', '026', '038'];
const STREETS = ['Lê Lợi', 'Nguyễn Huệ', 'Trần Hưng Đạo', 'Hai Bà Trưng', 'Lý Thường Kiệt', 'Điện Biên Phủ', 'Võ Văn Tần', 'Pasteur', 'Cầu Giấy', 'Bạch Đằng'];
const WARDS = ['Phường Bến Nghé', 'Phường Tân Định', 'Phường 7', 'Phường Dịch Vọng', 'Phường Hải Châu 1', 'Phường Láng Hạ', 'Phường An Phú'];
const CITIES = ['TP. Hồ Chí Minh', 'Hà Nội', 'Đà Nẵng', 'Cần Thơ', 'Hải Phòng', 'Bình Dương', 'Đồng Nai', 'Khánh Hòa', 'Nghệ An'];
const COMPANY_TYPE = ['Công ty TNHH', 'Công ty Cổ phần', 'Doanh nghiệp tư nhân'];
const COMPANY_NAME = ['Thành Công', 'Phương Nam', 'Á Châu', 'Sao Việt', 'Hưng Thịnh', 'Minh Long', 'Đại Dương', 'Ánh Dương'];
const WORDS = ['tài khoản', 'thanh toán', 'giao dịch', 'khách hàng', 'số dư', 'ưu đãi', 'hoá đơn', 'chuyển tiền', 'xác nhận', 'thông báo', 'dịch vụ', 'đơn hàng', 'nhanh chóng', 'an toàn', 'tiện lợi', 'hôm nay', 'cập nhật', 'hỗ trợ', 'liên kết', 'ngân hàng'];
const EMOJI = ['😀', '🎉', '🚀', '💰', '✅', '❤️', '🔥', '👍', '🇻🇳', '😅'];
const SPECIAL = Array.from('!@#$%^&*()-_=+?');

function vnName(opts: Set<string>): string {
  if (opts.has('en')) return opts.has('ho') ? pick(EN_LAST) : opts.has('ten') ? pick(EN_FIRST) : `${pick(EN_FIRST)} ${pick(EN_LAST)}`;
  if (opts.has('ho')) return pick(HO);
  if (opts.has('ten')) return pick(TEN);
  return `${pick(HO)} ${pick(DEM)} ${pick(TEN)}`;
}

function phone(opts: Set<string>): string {
  const local = pick(PHONE_PREFIX) + text(DIGITS, 7);
  const sep = opts.has('space') ? ' ' : opts.has('dash') ? '-' : '';
  const grouped = sep ? `${local.slice(0, 4)}${sep}${local.slice(4, 7)}${sep}${local.slice(7)}` : local;
  if (opts.has('+84')) return `+84${sep}${grouped.slice(1)}`;
  if (opts.has('84')) return `84${sep}${grouped.slice(1)}`;
  return grouped;
}

/** CCCD 12 số: mã tỉnh (3) + giới tính/thế kỷ (1) + năm sinh (2) + ngẫu nhiên (6). */
function cccd(): string {
  return pick(CCCD_PROVINCE) + String(int(0, 3)) + text(DIGITS, 2) + text(DIGITS, 6);
}

/** Mã số thuế 10 số có chữ số kiểm tra đúng; `chi-nhanh` → thêm `-001`. */
function taxCode(opts: Set<string>): string {
  const weights = [31, 29, 23, 19, 17, 13, 7, 5, 3];
  for (;;) {
    const body = String(int(1, 9)) + text(DIGITS, 8);
    const sum = Array.from(body).reduce((acc, c, i) => acc + Number(c) * weights[i], 0);
    const check = 10 - (sum % 11);
    if (check >= 0 && check <= 9) return `${body}${check}${opts.has('chi-nhanh') ? `-${pad(int(1, 999), 3)}` : ''}`;
  }
}

/** Số thẻ test hợp lệ Luhn theo loại (visa mặc định). Chỉ dùng cho môi trường test. */
function card(opts: Set<string>): string {
  const brand = ['master', 'jcb', 'amex'].find((b) => opts.has(b)) ?? 'visa';
  const prefix = brand === 'master' ? String(int(51, 55)) : brand === 'jcb' ? String(int(3528, 3589)) : brand === 'amex' ? pick(['34', '37']) : '4';
  const len = brand === 'amex' ? 15 : 16;
  const body = prefix + text(DIGITS, len - prefix.length - 1);
  let sum = 0;
  for (let i = 0; i < body.length; i++) {
    let n = Number(body[body.length - 1 - i]);
    if (i % 2 === 0) n = n * 2 > 9 ? n * 2 - 9 : n * 2;
    sum += n;
  }
  const full = body + String((10 - (sum % 10)) % 10);
  return opts.has('space') ? full.replace(/(\d{4})(?=\d)/g, '$1 ') : full;
}

function slug(): string {
  return unaccent(`${pick(WORDS)} ${pick(WORDS)}`).toLowerCase().replace(/\s+/g, '-') + `-${text(LOWER_ALNUM, 4)}`;
}

function sentence(): string {
  const words = Array.from({ length: int(6, 12) }, () => pick(WORDS)).join(' ');
  return `${words[0].toUpperCase()}${words.slice(1)}.`;
}

/** Mật khẩu đủ mạnh: có hoa, thường, số, ký tự đặc biệt; độ dài tối thiểu 4. */
function password(n: number): string {
  if (n < 4) throw new Error('Token :password cần độ dài ≥ 4');
  const chars = [pick(expandClass('A-Z')), pick(expandClass('a-z')), pick(DIGITS), pick(SPECIAL)];
  while (chars.length < n) chars.push(pick([...ALNUM, ...SPECIAL]));
  for (let i = chars.length - 1; i > 0; i--) {
    const j = int(0, i);
    [chars[i], chars[j]] = [chars[j], chars[i]];
  }
  return chars.join('');
}

/**
 * Sinh giá trị cho token `:<kind>[<arg>]_<suffix>`.
 *
 * @returns undefined khi `kind` không phải token sinh dữ liệu (chuỗi được giữ nguyên).
 * @throws Error khi token đúng loại nhưng sai tham số (thiếu độ dài, khoảng sai, tuỳ chọn lạ...).
 */
export function generate(kind: string, arg: string | undefined, suffix: string): Generated | undefined {
  const k = kind.toLowerCase();
  const same = (value: unknown): Generated => ({ value, rest: suffix });
  switch (k) {
    case 'str': {
      const { n, rest } = lengthOf(k, suffix);
      return { value: text(arg === undefined ? ALNUM : expandClass(arg), n), rest };
    }
    case 'num': {
      const { n, rest } = lengthOf(k, suffix);
      if (arg !== undefined) return { value: text(expandClass(arg), n), rest };
      // Chữ số đầu khác 0 để đổi sang number không mất độ dài.
      return { value: n === 0 ? '' : String(int(1, 9)) + text(DIGITS, n - 1), rest };
    }
    case 'otp': {
      const { n, rest } = optionalLength(suffix, 6);
      return { value: text(DIGITS, n), rest };
    }
    case 'int': {
      const r = range(k, arg, false);
      return same(formatNumber(int(r.min, r.max), r.fmt));
    }
    case 'amount': {
      // Số tiền chẵn nghìn trong khoảng.
      const r = range(k, arg, false);
      const lo = Math.ceil(r.min / 1000);
      const hi = Math.floor(r.max / 1000);
      if (hi < lo) throw new Error(`Khoảng :amount[${arg}] không chứa bội số 1000 nào`);
      return same(formatNumber(int(lo, hi) * 1000, r.fmt));
    }
    case 'dec': {
      const r = range(k, arg, true);
      const scaleMatch = /^_(\d+)(.*)$/su.exec(suffix);
      const scale = scaleMatch ? Number(scaleMatch[1]) : 2;
      const value = Number((r.min + random() * (r.max - r.min)).toFixed(scale));
      return { value: formatNumber(value, r.fmt, scale), rest: scaleMatch ? scaleMatch[2] : suffix };
    }
    case 'bool':
      return same(random() < 0.5);
    case 'pick': {
      const items = (arg ?? '').split(',').map((x) => x.trim()).filter(Boolean);
      if (items.length === 0) throw new Error('Token :pick cần danh sách, vd :pick[A,B,C]');
      return same(pick(items));
    }
    case 'uuid':
      return same(uuid(options(k, arg, ['v4', 'v7', 'nodash'])));
    case 'ulid':
      return same(finish(ulid(), options(k, arg, [])));
    case 'nanoid': {
      const { n, rest } = optionalLength(suffix, 21);
      return { value: text(URL_SAFE, n), rest };
    }
    case 'hex': {
      const { n, rest } = lengthOf(k, suffix);
      return { value: finish(text(HEX, n), options(k, arg, [])), rest };
    }
    case 'name':
      { const o = options(k, arg, ['ho', 'ten', 'en']); return same(finish(vnName(o), o)); }
    case 'username':
      return same(`${unaccent(pick(TEN)).toLowerCase()}${unaccent(pick(HO)).toLowerCase()}${text(DIGITS, 3)}`);
    case 'email': {
      // example.com là tên miền dành riêng cho tài liệu/test — không gửi nhầm thư cho người thật.
      const domain = arg?.trim() || 'example.com';
      if (!/^[a-z0-9.-]+\.[a-z]{2,}$/i.test(domain)) throw new Error(`Tên miền email sai: [${arg}]`);
      return same(`qa.${text(LOWER_ALNUM, 10)}@${domain}`);
    }
    case 'phone':
      return same(phone(options(k, arg, ['+84', '84', 'space', 'dash'])));
    case 'gender': {
      const o = options(k, arg, ['en', 'code']);
      const male = random() < 0.5;
      return same(o.has('code') ? (male ? 'M' : 'F') : o.has('en') ? (male ? 'male' : 'female') : male ? 'Nam' : 'Nữ');
    }
    case 'cccd':
      return same(cccd());
    case 'mst':
      return same(taxCode(options(k, arg, ['chi-nhanh'])));
    case 'card':
      return same(card(options(k, arg, ['visa', 'master', 'jcb', 'amex', 'space'])));
    case 'address':
      { const o = options(k, arg, []); return same(finish(`${int(1, 999)} ${pick(STREETS)}, ${pick(WARDS)}, ${pick(CITIES)}`, o)); }
    case 'city':
      return same(finish(pick(CITIES), options(k, arg, [])));
    case 'company':
      return same(finish(`${pick(COMPANY_TYPE)} ${pick(COMPANY_NAME)}`, options(k, arg, [])));
    case 'words': {
      const { n, rest } = optionalLength(suffix, 3);
      return { value: finish(Array.from({ length: n }, () => pick(WORDS)).join(' '), options(k, arg, [])), rest };
    }
    case 'sentence':
      return same(finish(sentence(), options(k, arg, [])));
    case 'paragraph':
      return same(finish(Array.from({ length: int(3, 5) }, sentence).join(' '), options(k, arg, [])));
    case 'slug':
      return same(slug());
    case 'domain':
      return same(`${slug()}.example.com`);
    case 'url':
      return same(`https://${slug()}.example.com/${slug()}`);
    case 'ip': {
      const o = options(k, arg, ['v4', 'v6']);
      if (o.has('v6')) return same(finish(Array.from({ length: 8 }, () => text(HEX, 4)).join(':'), o));
      return same([int(10, 223), int(0, 255), int(0, 255), int(1, 254)].join('.'));
    }
    case 'index':
    case 'stt':
      if (loopIndex === undefined) throw new Error(`Token :${k} chỉ dùng trong mẫu phần tử của "tạo JSON array ... gồm <n> phần tử"`);
      return same(k === 'index' ? loopIndex : loopIndex + 1);
    case 'mac': {
      const o = options(k, arg, ['dash']);
      return same(finish(Array.from({ length: 6 }, () => text(HEX, 2)).join(o.has('dash') ? '-' : ':'), o));
    }
    case 'color': {
      const o = options(k, arg, ['rgb']);
      const [r, g, b] = [int(0, 255), int(0, 255), int(0, 255)];
      return same(o.has('rgb') ? `rgb(${r}, ${g}, ${b})` : finish(`#${[r, g, b].map((c) => c.toString(16).padStart(2, '0')).join('')}`, o));
    }
    case 'password': {
      const { n, rest } = optionalLength(suffix, 12);
      return { value: password(n), rest };
    }
    case 'emoji': {
      const { n, rest } = lengthOf(k, suffix);
      return { value: Array.from({ length: n }, () => pick(EMOJI)).join(''), rest };
    }
    case 'date':
      return same(dateValue(k, arg, 'yyyy-MM-dd'));
    case 'datetime':
      return same(dateValue(k, arg, 'iso'));
    case 'time':
      return same(dateValue(k, arg, 'HH:mm:ss'));
    case 'ts':
      return same(dateValue(k, arg ? `${arg}|epochms` : undefined, 'epochms'));
    case 'birthday':
      return same(birthday(arg));
    default:
      return undefined;
  }
}
