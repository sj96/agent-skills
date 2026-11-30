/**
 * Biến trong spec Gauge: `:ST_<tên>` (suite), `:SP_<tên>` (spec), `:SC_<tên>` (scenario).
 * Không phân biệt hoa thường (`:sc_Token` = `:SC_token`). Lưu trong DataStore cùng cấp của Gauge nên tự hết hạn
 * khi hết scenario/spec/suite. Mọi tham số step đi qua `resolve()` để dùng được biến và token sinh dữ liệu
 * (fake.ts) ở bất kỳ step nào.
 */
import { DataStoreFactory, type DataStore } from 'gauge-ts';
import { JSONPath } from 'jsonpath-plus';
import { generate } from './fake';

/** Phiên bản thư viện core — in ra đầu lượt chạy để biết project đang chép bản nào (so với skill sj96-gauge-automation). */
export const CORE_VERSION = '2026.11.29';

const SCOPES: Record<string, { name: string; store: () => DataStore }> = {
  st: { name: 'suite', store: () => DataStoreFactory.getSuiteDataStore() },
  sp: { name: 'spec', store: () => DataStoreFactory.getSpecDataStore() },
  sc: { name: 'scenario', store: () => DataStoreFactory.getScenarioDataStore() },
};

// :<loại>[<tham số>]_<hậu tố>[<JSON path của biến>] — loại bắt đầu bằng chữ cái nên "10:30", "http://"
// không bị coi là token. Ngoặc vuông cho phép lồng 1 cấp: `:SC_resp[$.items[0].id]`.
const BRACKET = String.raw`\[((?:[^\[\]]|\[[^\[\]]*\])*)\]`;
const TOKEN = new RegExp(String.raw`:([a-z][a-z0-9]*)(?:${BRACKET})?(_[\p{L}\p{N}_]*)?(?:${BRACKET})?`, 'giu');
const VARIABLE = /^:(st|sp|sc)_([\p{L}\p{N}_]+)$/iu;
const KEY_PREFIX = 'var:';

/**
 * Tách tên biến thành DataStore + khoá.
 *
 * @throws Error khi tên không đúng dạng `:ST_|:SP_|:SC_<tên>`.
 */
function parse(variable: unknown): { scope: (typeof SCOPES)[string]; key: string } {
  const m = VARIABLE.exec(String(variable).trim());
  if (!m) throw new Error(`Tên biến "${variable}" sai — dùng :ST_<tên> (suite), :SP_<tên> (spec) hoặc :SC_<tên> (scenario)`);
  return { scope: SCOPES[m[1].toLowerCase()], key: KEY_PREFIX + m[2].toLowerCase() };
}

/** Bản sao sâu cho object/array để sửa JSON ở biến này không làm đổi biến khác. */
function copy<T>(value: T): T {
  return value !== null && typeof value === 'object' ? structuredClone(value) : value;
}

/** Lưu giá trị (giữ nguyên kiểu: string, number, boolean, null, object, array) vào biến. */
export function setVar(variable: string, value: unknown): void {
  const { scope, key } = parse(variable);
  scope.store().put(key, copy(value));
}

/** Kiểm tra biến đã có giá trị chưa. */
export function hasVar(variable: string): boolean {
  const { scope, key } = parse(variable);
  return scope.store().get(key) !== undefined;
}

/**
 * Giá trị của biến (bản sao — sửa không ảnh hưởng biến gốc).
 *
 * @throws Error khi biến chưa được lưu ở cấp đó — không trả rỗng để tránh scenario PASS nhầm.
 */
export function getVar(variable: string): unknown {
  const { scope, key } = parse(variable);
  const value = scope.store().get(key);
  if (value === undefined) throw new Error(`Biến ${variable.trim()} chưa được lưu (cấp ${scope.name})`);
  return copy(value);
}

/** Giá trị dạng chữ để ghép vào chuỗi: object/array → JSON, null → "null". */
export function toText(value: unknown): string {
  if (typeof value === 'string') return value;
  if (value !== null && typeof value === 'object') return JSON.stringify(value);
  return String(value);
}

/** Giá trị của một token; undefined khi không phải token (giữ nguyên chữ). */
function evaluate(
  kind: string, arg: string | undefined, suffix: string | undefined, path: string | undefined,
): { value: unknown; rest: string } | undefined {
  if (SCOPES[kind.toLowerCase()] && suffix && suffix.length > 1 && arg === undefined) {
    const value = getVar(`:${kind}${suffix}`);
    return { value: path === undefined ? value : pathOf(value, path, `:${kind}${suffix}`), rest: '' };
  }
  const r = generate(kind, arg, suffix ?? '');
  // Ngoặc sau token sinh dữ liệu không phải JSON path — trả lại nguyên chữ.
  return r && path !== undefined ? { value: r.value, rest: `${r.rest}[${path}]` } : r;
}

/**
 * Giá trị trong biến theo JSON path: path xác định → 1 giá trị, có wildcard/filter → mảng.
 *
 * @throws Error khi path không khớp gì — lấy nhầm path không được im lặng thành rỗng.
 */
function pathOf(value: unknown, path: string, variable: string): unknown {
  const p = path.trim();
  if (!p.startsWith('$')) throw new Error(`${variable}[${path}]: JSON path phải bắt đầu bằng $`);
  let json = value;
  if (typeof json === 'string') {
    try {
      json = JSON.parse(json);
    } catch {
      throw new Error(`${variable} không phải JSON nên không lấy được ${p}`);
    }
  }
  const matches = JSONPath({ path: p, json: json as object, wrap: true }) as unknown[];
  if (matches.length === 0) throw new Error(`${variable}[${p}] không tồn tại`);
  return /\*|\.\.|\?\(|\[[^\]'"]*[,:][^\]'"]*\]/.test(p) ? matches : matches[0];
}

/**
 * Thay biến và token sinh dữ liệu trong tham số step.
 * Cả tham số là đúng một token → trả về giá trị gốc với kiểu của nó (number, object...);
 * token nằm giữa chữ → ghép thành chuỗi.
 */
export function resolve(input: unknown): unknown {
  const text = typeof input === 'string' ? input : String(input);
  const whole = new RegExp(`^${TOKEN.source}$`, 'iu').exec(text);
  if (whole) {
    const r = evaluate(whole[1], whole[2], whole[3], whole[4]);
    if (r && r.rest === '') return r.value;
  }
  return text.replace(TOKEN, (match: string, kind: string, arg?: string, suffix?: string, path?: string) => {
    const r = evaluate(kind, arg, suffix, path);
    return r ? toText(r.value) + r.rest : match;
  });
}

/** Như `resolve` nhưng luôn trả về chuỗi — dùng cho tham số chắc chắn là chữ (ô nhập, URL...). */
export function resolveText(text: unknown): string {
  return toText(resolve(text));
}

/** Thay token trong mọi chuỗi của một giá trị JSON (key giữ nguyên). */
export function resolveDeep(value: unknown): unknown {
  if (typeof value === 'string') return resolve(value);
  if (Array.isArray(value)) return value.map(resolveDeep);
  if (value !== null && typeof value === 'object') {
    return Object.fromEntries(Object.entries(value).map(([k, v]) => [k, resolveDeep(v)]));
  }
  return value;
}
