/**
 * Đọc/ghi JSON theo JSON path (jsonpath-plus) cho step tạo, cập nhật, trích xuất, kiểm tra JSON.
 * Đọc: mọi cú pháp JSONPath (`$..id`, `$.items[*]`, `$.items[?(@.price > 0)]`).
 * Ghi/xoá: chỉ path xác định (`$.a.b[0].c`, `$['tên có dấu cách']`) — thiếu tầng nào thì tạo tầng đó.
 */
import { JSONPath } from 'jsonpath-plus';
import { formatDate, parseDateText } from './fake';
import { resolve, resolveDeep, resolveText } from './variables';

/** Kết quả đọc một path: có khớp không, giá trị (1 phần tử nếu path xác định, mảng nếu không), mọi phần tử khớp. */
export interface Selection {
  path: string;
  exists: boolean;
  value: unknown;
  matches: unknown[];
  definite: boolean;
}

/**
 * Giá trị JSON từ biến/tham số: chuỗi thì parse, object/array/số giữ nguyên.
 *
 * @throws Error khi là chuỗi nhưng không phải JSON hợp lệ.
 */
export function asJson(value: unknown, label: string): unknown {
  if (typeof value !== 'string') return value;
  try {
    return JSON.parse(value);
  } catch {
    throw new Error(`${label} không phải JSON hợp lệ: ${value.slice(0, 200)}`);
  }
}

/**
 * Parse JSON viết sẵn rồi thay token trong từng giá trị chuỗi — `{"id": ":SC_id"}` giữ được kiểu số của biến,
 * điều mà thay chữ trước rồi parse không làm được.
 */
export function parseRaw(text: string): { ok: true; value: unknown } | { ok: false } {
  const s = text.trim();
  if (!s.startsWith('{') && !s.startsWith('[')) return { ok: false };
  try {
    return { ok: true, value: resolveDeep(JSON.parse(s)) };
  } catch {
    return { ok: false };
  }
}

/** Path chỉ trỏ tới đúng 1 vị trí (không wildcard, đệ quy, filter, nhiều chỉ số, slice). */
export function isDefinite(path: string): boolean {
  return !/\*|\.\.|\?\(|\[[^\]'"]*[,:][^\]'"]*\]/.test(path);
}

/** Đọc path trên JSON. */
export function select(json: unknown, path: unknown): Selection {
  const p = String(path).trim();
  if (!p.startsWith('$')) throw new Error(`JSON path phải bắt đầu bằng $: ${path}`);
  const matches = JSONPath({ path: p, json: json as object, wrap: true }) as unknown[];
  const definite = isDefinite(p);
  return { path: p, exists: matches.length > 0, value: definite ? matches[0] : matches, matches, definite };
}

/** Các khoá của path xác định, bỏ `$`. */
function segments(path: string): string[] {
  const p = path.trim();
  if (!p.startsWith('$') || !isDefinite(p)) throw new Error(`Ghi/xoá chỉ nhận path xác định (vd $.a.b[0]): ${path}`);
  return JSONPath.toPathArray(p).slice(1);
}

/**
 * Ghi giá trị vào path, tạo object/array trung gian khi thiếu (khoá tiếp theo là số → array).
 *
 * @returns JSON sau khi ghi (path `$` thay cả gốc).
 * @throws Error khi path đi xuyên qua giá trị không phải object/array.
 */
export function setPath(root: unknown, path: string, value: unknown): unknown {
  const keys = segments(path);
  if (keys.length === 0) return value;
  if (root === null || typeof root !== 'object') throw new Error(`Không ghi được ${path}: gốc JSON không phải object/array`);
  let node = root as Record<string, unknown>;
  for (let i = 0; i < keys.length - 1; i++) {
    const next = node[keys[i]];
    if (next === undefined || next === null) {
      node[keys[i]] = /^\d+$/.test(keys[i + 1]) ? [] : {};
    } else if (typeof next !== 'object') {
      throw new Error(`Không ghi được ${path}: "${keys.slice(0, i + 1).join('.')}" là ${typeof next}, không phải object/array`);
    }
    node = node[keys[i]] as Record<string, unknown>;
  }
  node[keys[keys.length - 1]] = value;
  return root;
}

/**
 * Xoá phần tử tại path (phần tử mảng bị cắt khỏi mảng, không để lỗ).
 *
 * @throws Error khi path không tồn tại — xoá nhầm path sai chính tả không được im lặng.
 */
export function removePath(root: unknown, path: string): unknown {
  const keys = segments(path);
  if (keys.length === 0) throw new Error('Không xoá được gốc $');
  let parent: unknown = root;
  for (const k of keys.slice(0, -1)) parent = parent !== null && typeof parent === 'object' ? (parent as Record<string, unknown>)[k] : undefined;
  const last = keys[keys.length - 1];
  if (Array.isArray(parent) && /^\d+$/.test(last) && Number(last) < parent.length) parent.splice(Number(last), 1);
  else if (parent !== null && typeof parent === 'object' && last in parent) delete (parent as Record<string, unknown>)[last];
  else throw new Error(`Không có ${path} để xoá`);
  return root;
}

const TYPES: Record<string, string> = {
  '': 'auto', auto: 'auto', 'chuỗi': 'string', string: 'string', 'số': 'number', number: 'number',
  boolean: 'boolean', bool: 'boolean', null: 'null', json: 'json', object: 'object', array: 'array', 'mảng': 'array',
  date: 'date', 'ngày': 'date', datetime: 'datetime', timestamp: 'timestamp', epoch: 'epoch',
};

/** Tách cột "kiểu" thành kiểu + định dạng (`datetime|dd/MM/yyyy HH:mm`). */
function parseType(type: unknown): { kind: string; format: string } {
  const [name, ...format] = String(type ?? '').split('|');
  const t = name.trim().toLowerCase().normalize('NFC');
  if (t === 'xoá' || t === 'xóa' || t === 'remove') return { kind: 'remove', format: '' };
  const kind = TYPES[t];
  if (!kind) {
    throw new Error(`Kiểu "${type}" không hỗ trợ — dùng string, number, boolean, null, json, object, array, date, datetime, timestamp, epoch, auto, xoá`);
  }
  if (format.length > 0 && kind !== 'date' && kind !== 'datetime') throw new Error(`Kiểu "${name.trim()}" không nhận định dạng (chỉ date, datetime)`);
  return { kind, format: format.join('|').trim() };
}

/** Kiểu ở cột "kiểu" đã chuẩn hoá (bỏ định dạng); `xoá`/`remove` trả về `remove`. */
export function normalizeType(type: unknown): string {
  return parseType(type).kind;
}

/**
 * Thời điểm từ giá trị: number là epoch ms; chữ theo `parseDateText` (ISO, yyyy-MM-dd HH:mm, dd/MM/yyyy HH:mm,
 * `+3d`, `now`); token như `:datetime[+1d]` được thay trước.
 *
 * @throws Error khi không đọc được ngày giờ.
 */
function toDate(text: string): Date {
  const v = resolve(text);
  if (typeof v === 'number') return new Date(v);
  const d = parseDateText(String(v));
  if (!d) throw new Error(`"${text}" không phải ngày giờ (vd 2026-11-29 10:30, 29/11/2026, +3d, now, :datetime)`);
  return d;
}

/**
 * Giá trị đã đổi kiểu theo cột "kiểu". `auto` (mặc định): cả ô là một token/biến → giữ kiểu của nó, còn lại là chuỗi.
 * Ngày giờ: `date`, `datetime` (kèm định dạng `datetime|dd/MM/yyyy HH:mm`), `timestamp` (epoch ms), `epoch` (giây).
 *
 * @throws Error khi giá trị không đổi được sang kiểu yêu cầu.
 */
export function typed(input: unknown, type: unknown): unknown {
  const text = String(input);
  const { kind: t, format } = parseType(type);
  switch (t) {
    case 'date':
      return formatDate(toDate(text), format || 'yyyy-MM-dd');
    case 'datetime':
      return formatDate(toDate(text), format || 'iso');
    case 'timestamp':
      return toDate(text).getTime();
    case 'epoch':
      return Math.floor(toDate(text).getTime() / 1000);
    case 'auto':
      return resolve(text);
    case 'string':
      return resolveText(text);
    case 'number': {
      const v = resolve(text);
      const n = typeof v === 'number' ? v : Number(String(v).trim());
      if (String(v).trim() === '' || !Number.isFinite(n)) throw new Error(`"${text}" không phải số`);
      return n;
    }
    case 'boolean': {
      const v = resolve(text);
      if (typeof v === 'boolean') return v;
      if (v === 'true' || v === 'false') return v === 'true';
      throw new Error(`"${text}" không phải boolean (true/false)`);
    }
    case 'null':
      return null;
    default: {
      // json / object / array: JSON viết sẵn (parse trước, rồi thay token ở từng giá trị để giữ kiểu)
      // hoặc một biến đang giữ JSON.
      const raw = parseRaw(text);
      const v = raw.ok ? raw.value : resolve(text);
      const parsed = typeof v === 'string'
        ? (v.trim() === '' && t !== 'json' ? (t === 'array' ? [] : {}) : asJson(v, `Giá trị "${text}"`))
        : v;
      if (t === 'array' && !Array.isArray(parsed)) throw new Error(`"${text}" không phải array JSON`);
      if (t === 'object' && (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed))) {
        throw new Error(`"${text}" không phải object JSON`);
      }
      return parsed;
    }
  }
}
