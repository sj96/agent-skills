/**
 * Điều kiện một cột cho step kiểm tra: `> 1`, `= 'abc'`, `is null`, `not null`, `is empty`, `length >= 2`,
 * `contains 'abc'`, `in ('A', 'B')`, `matches '^DH-'`, `all > 0`, `count = 2`, `> 0 and < 100`...
 * Từ khoá tiếng Anh hoặc tiếng Việt (bằng, chứa, rỗng, độ dài, mọi...). Bảng đầy đủ: sj96-gauge-automation/fake-data.md.
 *
 * Giá trị so sánh: '...' hoặc "..." là chuỗi (so đúng kiểu chuỗi); JSON `{...}` / `[...]`; biến/token;
 * chữ không nháy (`5`, `true`, `OK`) được đổi theo kiểu của giá trị thực tế.
 */
import { parseDateText } from './fake';
import { parseRaw, type Selection } from './json';
import { resolve, toText } from './variables';

type Base = 'eq' | 'gt' | 'ge' | 'lt' | 'le' | 'contains' | 'starts' | 'ends' | 'matches' | 'exists' | 'empty'
  | 'null' | 'type' | 'in';

/** Phép không cần giá trị so sánh. */
const UNARY: Base[] = ['exists', 'empty', 'null'];

/** Từ khoá → phép; xếp dài trước ngắn để `>=` không bị đọc thành `>`. */
const KEYWORDS: Array<[string, Base, boolean?]> = [
  ['is not null', 'null', true], ['not null', 'null', true], ['khác null', 'null', true], ['is null', 'null'],
  ['is not empty', 'empty', true], ['not empty', 'empty', true], ['không rỗng', 'empty', true],
  ['is empty', 'empty'], ['empty', 'empty'], ['rỗng', 'empty'],
  ['not exists', 'exists', true], ['không tồn tại', 'exists', true], ['exists', 'exists'], ['tồn tại', 'exists'],
  ['not contains', 'contains', true], ['không chứa', 'contains', true], ['contains', 'contains'], ['chứa', 'contains'],
  ['not starts with', 'starts', true], ['starts with', 'starts'], ['bắt đầu bằng', 'starts'],
  ['not ends with', 'ends', true], ['ends with', 'ends'], ['kết thúc bằng', 'ends'],
  ['not matches', 'matches', true], ['không khớp', 'matches', true], ['matches', 'matches'], ['khớp', 'matches'],
  ['not in', 'in', true], ['không thuộc', 'in', true], ['in', 'in'], ['thuộc', 'in'],
  ['is not', 'type', true], ['is', 'type'], ['kiểu', 'type'],
  ['>=', 'ge'], ['<=', 'le'], ['!=', 'eq', true], ['<>', 'eq', true], ['==', 'eq'], ['=', 'eq'], ['>', 'gt'], ['<', 'lt'],
  ['bằng', 'eq'], ['khác', 'eq', true],
];

/** Một điều kiện đơn đã phân tích. */
export interface Condition {
  quantifier?: 'all' | 'any';
  measure?: 'length' | 'count';
  negate: boolean;
  base: Base;
  operand: string;
}

function norm(s: string): string {
  return s.normalize('NFC').toLowerCase();
}

/** Cắt `prefix` ở đầu (không phân biệt hoa thường), cần ranh giới sau từ khoá chữ. */
function eat(text: string, prefix: string): string | undefined {
  if (!norm(text).startsWith(prefix)) return undefined;
  const rest = text.normalize('NFC').slice(prefix.length);
  if (/[\p{L}]$/u.test(prefix) && rest !== '' && !/^\s/.test(rest)) return undefined;
  return rest.trim();
}

/** Tách theo từ nối (`and`/`or`) nằm ngoài nháy và ngoặc. */
function splitBy(text: string, words: string[]): string[] {
  const parts: string[] = [];
  let depth = 0;
  let quote = '';
  let start = 0;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (quote) {
      if (c === quote) quote = '';
      continue;
    }
    if (c === "'" || c === '"') quote = c;
    else if ('([{'.includes(c)) depth++;
    else if (')]}'.includes(c)) depth--;
    else if (depth === 0 && /\s/.test(c)) {
      for (const w of words) {
        const seg = text.slice(i + 1, i + 1 + w.length);
        if (norm(seg) === w && /\s/.test(text[i + 1 + w.length] ?? '')) {
          parts.push(text.slice(start, i));
          start = i + 1 + w.length;
          i = start - 1;
          break;
        }
      }
    }
  }
  parts.push(text.slice(start));
  return parts.map((p) => p.trim());
}

/**
 * Phân tích một điều kiện đơn.
 *
 * @throws Error khi không nhận ra phép so sánh hoặc thiếu/thừa giá trị so sánh.
 */
export function parseCondition(raw: string): Condition {
  let rest = raw.trim().normalize('NFC');
  const c: Partial<Condition> = { negate: false };
  let r: string | undefined;
  for (const [w, q] of [['all', 'all'], ['mọi', 'all'], ['any', 'any'], ['bất kỳ', 'any']] as const) {
    if ((r = eat(rest, w)) !== undefined) { c.quantifier = q; rest = r; break; }
  }
  for (const [w, m] of [['length', 'length'], ['độ dài', 'length'], ['count', 'count'], ['số lượng', 'count']] as const) {
    if ((r = eat(rest, w)) !== undefined) { c.measure = m; rest = r; break; }
  }
  if (c.quantifier && c.measure === 'count') throw new Error(`"${raw}": không ghép all/any với count`);
  for (const [w, base, negate] of KEYWORDS) {
    if ((r = eat(rest, w)) !== undefined) {
      c.base = base;
      c.negate = Boolean(negate);
      c.operand = r;
      break;
    }
  }
  if (!c.base && ((r = eat(rest, 'not')) !== undefined || (r = eat(rest, 'không')) !== undefined)) {
    const inner = parseCondition(r);
    return { ...inner, quantifier: c.quantifier ?? inner.quantifier, measure: c.measure ?? inner.measure, negate: !inner.negate };
  }
  if (!c.base) throw new Error(`Điều kiện "${raw}" không hiểu — vd: > 1, = 'abc', is null, length >= 2, contains 'x'`);
  if (UNARY.includes(c.base) && c.operand) throw new Error(`"${raw}": phép này không nhận giá trị so sánh`);
  if (!UNARY.includes(c.base) && c.operand === '') throw new Error(`"${raw}": thiếu giá trị so sánh`);
  return c as Condition;
}

/** Mô tả giá trị kèm kiểu cho thông báo lỗi. */
export function show(value: unknown): string {
  if (value === undefined) return '(không tồn tại)';
  const kind = value === null ? 'null' : Array.isArray(value) ? 'array' : typeof value;
  const text = typeof value === 'string' ? JSON.stringify(value) : toText(value);
  return `${text.length > 300 ? `${text.slice(0, 300)}…` : text} (${kind})`;
}

function deepEqual(a: unknown, b: unknown): boolean {
  if (Object.is(a, b)) return true;
  if (typeof a !== typeof b || a === null || b === null || typeof a !== 'object') return false;
  if (Array.isArray(a) !== Array.isArray(b)) return false;
  const ka = Object.keys(a as object);
  const kb = Object.keys(b as object);
  return ka.length === kb.length && ka.every((k) => deepEqual((a as Record<string, unknown>)[k], (b as Record<string, unknown>)[k]));
}

/** `expected` là tập con của `actual`: object chỉ so các khoá có trong expected, array cần mọi phần tử expected có mặt. */
function partialMatch(actual: unknown, expected: unknown): boolean {
  if (expected === null || typeof expected !== 'object') return deepEqual(actual, expected);
  if (actual === null || typeof actual !== 'object' || Array.isArray(actual) !== Array.isArray(expected)) return false;
  if (Array.isArray(expected)) return expected.every((e) => (actual as unknown[]).some((a) => partialMatch(a, e)));
  return Object.entries(expected).every(([k, v]) => k in (actual as object) && partialMatch((actual as Record<string, unknown>)[k], v));
}

/** Chuỗi trong nháy đơn/kép → nội dung (token bên trong vẫn được thay); undefined nếu không có nháy. */
function quoted(text: string): string | undefined {
  const t = text.trim();
  if (t.length >= 2 && (t[0] === "'" || t[0] === '"') && t[t.length - 1] === t[0]) return toText(resolve(t.slice(1, -1)));
  return undefined;
}

/**
 * Giá trị mong đợi theo giá trị thực tế: nháy → chuỗi đúng nghĩa đen; JSON → giá trị JSON; còn lại đổi theo kiểu
 * thực tế (thực tế là số → so như số, boolean → true/false, null → null).
 */
export function coerce(text: string, actual: unknown): unknown {
  const q = quoted(text);
  if (q !== undefined) return q;
  const raw = parseRaw(text);
  if (raw.ok) return raw.value;
  const r = resolve(text.trim());
  if (r !== null && typeof r === 'object') return r;
  const s = r === null ? 'null' : String(r);
  if (typeof actual === 'number') return s.trim() === '' ? Number.NaN : Number(s);
  if (typeof actual === 'boolean') return s === 'true' ? true : s === 'false' ? false : s;
  if (actual === null) return s === 'null' ? null : s;
  return s;
}

/** Chữ của giá trị so sánh (cho contains/starts/matches/is): bỏ nháy, thay token. */
function textOf(operand: string): string {
  return quoted(operand) ?? toText(resolve(operand.trim()));
}

/** Số hoặc thời điểm (ms) để so lớn/nhỏ: number, chuỗi số, ngày giờ các dạng `parseDateText` nhận. */
function numberOrDate(value: unknown, label: string): number {
  if (typeof value === 'number') return value;
  const s = String(value).trim();
  if (s !== '' && Number.isFinite(Number(s))) return Number(s);
  const d = parseDateText(s);
  if (d) return d.getTime();
  throw new Error(`${label} ${show(value)} không phải số hoặc ngày giờ để so sánh lớn/nhỏ`);
}

function sizeOf(value: unknown): number {
  if (typeof value === 'string') return Array.from(value).length;
  if (Array.isArray(value)) return value.length;
  if (value !== null && typeof value === 'object') return Object.keys(value).length;
  throw new Error(`Không đo được độ dài của ${show(value)}`);
}

const TYPE_NAMES: Record<string, string> = {
  string: 'string', 'chuỗi': 'string', number: 'number', 'số': 'number', integer: 'integer', 'số nguyên': 'integer',
  boolean: 'boolean', bool: 'boolean', array: 'array', 'mảng': 'array', object: 'object', null: 'null',
  date: 'date', 'ngày': 'date', datetime: 'datetime',
};

function typeMatches(value: unknown, expected: string): boolean {
  const want = TYPE_NAMES[norm(expected.trim())];
  if (!want) throw new Error(`Kiểu "${expected}" không hỗ trợ — string, number, integer, boolean, null, array, object, date, datetime`);
  if (want === 'integer') return Number.isInteger(value);
  if (want === 'null') return value === null;
  if (want === 'array') return Array.isArray(value);
  if (want === 'object') return value !== null && typeof value === 'object' && !Array.isArray(value);
  if (typeof value !== 'string' && (want === 'date' || want === 'datetime')) return false;
  if (want === 'date') return /^(\d{4}-\d{2}-\d{2}|\d{1,2}[/-]\d{1,2}[/-]\d{4})$/.test((value as string).trim()) && parseDateText(value as string) !== undefined;
  if (want === 'datetime') return /^\d/.test((value as string).trim()) && parseDateText(value as string) !== undefined;
  return typeof value === want;
}

/** Tách danh sách `('A', 'B')`, `[1, 2]`, `A, B` theo dấu phẩy ngoài nháy; mỗi phần tử giữ cách viết để so như toán hạng. */
function listOf(operand: string): string[] {
  const t = operand.trim();
  const asItems = (values: unknown[]) => values.map((v) => (typeof v === 'string' ? `'${v}'` : JSON.stringify(v)));
  const raw = parseRaw(t);
  if (raw.ok && Array.isArray(raw.value)) return asItems(raw.value);
  const resolved = resolve(t);
  if (Array.isArray(resolved)) return asItems(resolved);
  const inner = /^[([].*[)\]]$/s.test(t) ? t.slice(1, -1) : t;
  const items: string[] = [];
  let quote = '';
  let start = 0;
  for (let i = 0; i <= inner.length; i++) {
    const c = inner[i];
    if (quote) { if (c === quote) quote = ''; continue; }
    if (c === "'" || c === '"') quote = c;
    else if (c === ',' || i === inner.length) {
      items.push(inner.slice(start, i).trim());
      start = i + 1;
    }
  }
  return items.filter((x) => x !== '');
}

/** Phép cơ bản trên một giá trị đã tồn tại. */
function test(base: Base, actual: unknown, operand: string): boolean {
  switch (base) {
    case 'eq':
      return deepEqual(actual, coerce(operand, actual));
    case 'gt':
    case 'ge':
    case 'lt':
    case 'le': {
      const a = numberOrDate(actual, 'Thực tế');
      const e = numberOrDate(quoted(operand) ?? resolve(operand.trim()), 'Mong đợi');
      return base === 'gt' ? a > e : base === 'ge' ? a >= e : base === 'lt' ? a < e : a <= e;
    }
    case 'contains':
      if (typeof actual === 'string') return actual.includes(textOf(operand));
      if (Array.isArray(actual)) return actual.some((item) => partialMatch(item, coerce(operand, item)));
      if (actual !== null && typeof actual === 'object') return partialMatch(actual, coerce(operand, actual));
      throw new Error(`contains cần chuỗi, array hoặc object — thực tế ${show(actual)}`);
    case 'starts':
    case 'ends': {
      if (actual !== null && typeof actual === 'object') throw new Error(`starts/ends with cần chuỗi — thực tế ${show(actual)}`);
      const e = textOf(operand);
      return base === 'starts' ? String(actual).startsWith(e) : String(actual).endsWith(e);
    }
    case 'matches':
      if (actual !== null && typeof actual === 'object') throw new Error(`matches cần chuỗi — thực tế ${show(actual)}`);
      return new RegExp(textOf(operand), 'u').test(String(actual));
    case 'exists':
      return true;
    case 'null':
      return actual === null;
    case 'empty':
      return actual === null || actual === '' || (typeof actual === 'object' && sizeOf(actual) === 0);
    case 'type':
      return typeMatches(actual, textOf(operand));
    case 'in':
      return listOf(operand).some((item) => deepEqual(actual, coerce(item, actual)));
  }
}

/** Đánh giá một điều kiện đơn; undefined khi đạt, lý do khi không đạt. */
function checkOne(subject: Selection, raw: string): string | undefined {
  const c = parseCondition(raw);
  if (c.measure === 'count') {
    return test(c.base, subject.matches.length, c.operand) !== c.negate ? undefined : `thực tế ${subject.matches.length} phần tử khớp`;
  }
  if (c.base === 'exists') {
    return subject.exists !== c.negate ? undefined : `thực tế ${subject.exists ? show(subject.value) : '(không tồn tại)'}`;
  }
  if (!subject.exists) return 'thực tế (không tồn tại)';
  const one = (v: unknown) => test(c.base, c.measure === 'length' ? sizeOf(v) : v, c.operand) !== c.negate;
  if (c.quantifier) {
    const failed = subject.matches.filter((v) => !one(v));
    const pass = c.quantifier === 'all' ? failed.length === 0 : failed.length < subject.matches.length;
    return pass ? undefined : `phần tử không đạt ${failed.slice(0, 5).map(show).join(', ')}`;
  }
  return one(subject.value) ? undefined : `thực tế ${show(c.measure === 'length' ? sizeOf(subject.value) : subject.value)}`;
}

/**
 * Kiểm tra một lựa chọn JSON theo điều kiện (ghép `and` / `or`, `and` ưu tiên hơn; `và` / `hoặc` cũng được).
 *
 * @returns undefined khi đạt; câu mô tả (path, điều kiện, thực tế) khi không đạt hoặc điều kiện viết sai.
 */
export function check(subject: Selection, conditionInput: unknown): string | undefined {
  const condition = String(conditionInput ?? '').trim();
  const label = `${subject.path} ${condition}`;
  try {
    let firstReason: string | undefined;
    for (const alternative of splitBy(condition, ['or', 'hoặc'])) {
      const reasons = splitBy(alternative, ['and', 'và']).map((part) => checkOne(subject, part)).filter((x) => x !== undefined);
      if (reasons.length === 0) return undefined;
      firstReason ??= reasons[0];
    }
    return `${label}: ${firstReason}`;
  } catch (e) {
    return `${label}: ${(e as Error).message}`;
  }
}
