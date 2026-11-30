/**
 * Unit test cho support/core (Vitest) — nhánh lỗi và biên mà spec tự kiểm (bien-json.spec) không đi qua được
 * vì spec chỉ chứa scenario PASS. Đặt tại support/core/core.test.ts.
 */
import { Table } from 'gauge-ts';
import { describe, expect, it } from 'vitest';
import { check, parseCondition } from './expression';
import { expandClass, formatDate, generate, seedFake, withIndex } from './fake';
import { removePath, select, setPath, typed } from './json';
import { rows } from './table';
import { getVar, hasVar, resolve, resolveDeep, resolveText, setVar } from './variables';

const sel = (json: unknown, path: string) => select(json, path);

describe('biến', () => {
  it('VAR-01 prefix và tên không phân biệt hoa thường', () => {
    setVar(':SC_Token', 'abc');
    expect(getVar(':sc_TOKEN')).toBe('abc');
  });

  it('VAR-02 tên sai dạng bị từ chối', () => {
    expect(() => setVar(':SX_a', 1)).toThrow(/Tên biến/);
    expect(() => setVar('SC_a', 1)).toThrow(/Tên biến/);
  });

  it('VAR-03 đọc biến chưa lưu thì lỗi, không trả rỗng', () => {
    expect(() => getVar(':SC_chua_co')).toThrow(/chưa được lưu/);
    expect(hasVar(':SC_chua_co')).toBe(false);
  });

  it('VAR-04 cả tham số là một biến thì giữ kiểu, nằm giữa chữ thì ghép chuỗi', () => {
    setVar(':SC_obj', { a: 1 });
    expect(resolve(':SC_obj')).toEqual({ a: 1 });
    expect(resolve('x=:SC_obj')).toBe('x={"a":1}');
  });

  it('VAR-05 sửa giá trị đọc ra không làm đổi biến', () => {
    setVar(':SC_obj', { a: 1 });
    (getVar(':SC_obj') as { a: number }).a = 2;
    expect(getVar(':SC_obj')).toEqual({ a: 1 });
  });

  it('VAR-06 chữ giống token nhưng không phải token được giữ nguyên', () => {
    expect(resolveText('10:30 http://x user:admin_1')).toBe('10:30 http://x user:admin_1');
  });
});

describe('sinh dữ liệu', () => {
  it('FAKE-01 :str_n, :num_n, :str[lớp]_n đúng độ dài và ký tự', () => {
    expect(resolveText(':str_9')).toMatch(/^[A-Za-z0-9]{9}$/);
    expect(resolveText(':num_10')).toMatch(/^[1-9][0-9]{9}$/);
    expect(resolveText(':STR[a-z]_5')).toMatch(/^[a-z]{5}$/);
    expect(resolveText(':num[0-1]_8')).toMatch(/^[01]{8}$/);
  });

  it('FAKE-02 phần chữ sau độ dài được giữ lại', () => {
    expect(resolveText(':str[x]_3abc')).toBe('xxxabc');
  });

  it('FAKE-03 :int và :dec trả về number trong khoảng', () => {
    for (let i = 0; i < 200; i++) {
      const n = resolve(':int[-2-2]') as number;
      expect(Number.isInteger(n) && n >= -2 && n <= 2).toBe(true);
      const d = resolve(':dec[1-2]_1') as number;
      expect(d >= 1 && d <= 2 && Math.round(d * 10) === d * 10).toBe(true);
    }
  });

  it('FAKE-04 cùng seed sinh cùng dữ liệu', () => {
    seedFake(42);
    const a = resolveText(':str_12 :phone :uuid');
    seedFake(42);
    expect(resolveText(':str_12 :phone :uuid')).toBe(a);
  });

  it('FAKE-05 định dạng email, phone, uuid, date', () => {
    expect(resolveText(':email')).toMatch(/^qa\.[a-z0-9]{10}@example\.com$/);
    expect(resolveText(':phone')).toMatch(/^0[35789]\d{8}$/);
    expect(resolveText(':uuid')).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
    expect(resolveText(':date[+0d|dd/MM/yyyy]')).toMatch(/^\d{2}\/\d{2}\/\d{4}$/);
  });

  it('FAKE-06 tham số sai báo lỗi rõ', () => {
    expect(() => resolve(':str')).toThrow(/cần độ dài/);
    expect(() => generate('num', undefined, '_x')).toThrow(/cần độ dài/);
    expect(() => resolve(':int[9-1]')).toThrow(/khoảng/);
    expect(() => resolve(':date[+3x]')).toThrow(/Mốc ngày sai/);
    expect(() => expandClass('z-a')).toThrow(/Lớp ký tự sai/);
  });
});

describe('ngày giờ', () => {
  const d = new Date(2025, 0, 5, 14, 7, 9, 45); // Chủ Nhật 05/01/2025 14:07:09.045 giờ máy

  it.each([
    ['dd/MM/yyyy', '05/01/2025'], ['d/M/yy', '5/1/25'], ['yyyy-MM-dd HH:mm:ss.SSS', '2025-01-05 14:07:09.045'],
    ['hh:mm a', '02:07 PM'], ['EEEE, dd/MM', 'Chủ Nhật, 05/01'], ['EEE', 'CN'], ["yyyy-MM-dd'T'HH:mm", '2025-01-05T14:07'],
    ["'ngày' d 'tháng' M", 'ngày 5 tháng 1'],
  ])('DATE-01 định dạng %s → %s', (fmt, expected) => {
    expect(formatDate(d, fmt)).toBe(expected);
  });

  it('DATE-02 preset iso, epoch, epochms', () => {
    expect(formatDate(d, 'iso')).toBe(d.toISOString());
    expect(formatDate(d, 'epoch')).toBe(Math.floor(d.getTime() / 1000));
    expect(formatDate(d, 'epochms')).toBe(d.getTime());
    expect(formatDate(d, 'XXX')).toMatch(/^[+-]\d{2}:\d{2}$/);
  });

  it('DATE-03 chỉ định dạng, lệch + định dạng, lệch nhiều đơn vị', () => {
    const today = new Date();
    const pad = (n: number) => String(n).padStart(2, '0');
    expect(resolve(':date[dd/MM/yyyy]')).toBe(`${pad(today.getDate())}/${pad(today.getMonth() + 1)}/${today.getFullYear()}`);
    const t = new Date(today.getFullYear(), today.getMonth(), today.getDate() + 3);
    expect(resolve(':date[+3d|yyyyMMdd]')).toBe(`${t.getFullYear()}${pad(t.getMonth() + 1)}${pad(t.getDate())}`);
    const u = new Date(today.getFullYear() + 1, today.getMonth() - 1, today.getDate());
    expect(resolve(':date[+1y-1m]')).toBe(`${u.getFullYear()}-${pad(u.getMonth() + 1)}-${pad(u.getDate())}`);
    expect(resolve(':time[HH:mm]')).toMatch(/^\d{2}:\d{2}$/);
    expect(typeof resolve(':ts')).toBe('number');
    expect(resolve(':datetime')).toMatch(/^\d{4}-\d{2}-\d{2}T.*Z$/);
  });

  it('DATE-04 khoảng ngẫu nhiên nằm trong khoảng', () => {
    for (let i = 0; i < 100; i++) {
      const v = resolve(':date[2024-02-01~2024-02-29]') as string;
      expect(v >= '2024-02-01' && v <= '2024-02-29').toBe(true);
    }
  });

  it('DATE-05 :birthday cho tuổi đúng khoảng', () => {
    const now = new Date();
    for (let i = 0; i < 200; i++) {
      const b = new Date(`${resolve(':birthday[18-20]')}T00:00:00`);
      let age = now.getFullYear() - b.getFullYear();
      if (now.getMonth() < b.getMonth() || (now.getMonth() === b.getMonth() && now.getDate() < b.getDate())) age--;
      expect(age >= 18 && age <= 20).toBe(true);
    }
  });

  it('DATE-06 mốc/khoảng sai báo lỗi', () => {
    expect(() => resolve(':date[+3x]')).toThrow(/Mốc ngày sai/);
    expect(() => resolve(':date[2025-02-01~2025-01-01]')).toThrow(/Khoảng ngày sai/);
    expect(() => resolve(':birthday[60-18]')).toThrow(/khoảng tuổi/);
  });
});

describe('dữ liệu phổ biến', () => {
  const luhn = (s: string) => Array.from(s).reverse().reduce((acc, c, i) => {
    let n = Number(c);
    if (i % 2 === 1) n = n * 2 > 9 ? n * 2 - 9 : n * 2;
    return acc + n;
  }, 0) % 10 === 0;

  it('DATA-01 định danh: uuid v4/v7/upper/nodash, ulid, nanoid, hex', () => {
    expect(resolve(':uuid[v7]')).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
    expect(resolve(':uuid[upper,nodash]')).toMatch(/^[0-9A-F]{32}$/);
    expect(resolve(':ulid')).toMatch(/^[0-9A-HJKMNP-TV-Z]{26}$/);
    expect(resolve(':ulid[lower]')).toMatch(/^[0-9a-hjkmnp-tv-z]{26}$/);
    expect(resolve(':nanoid')).toMatch(/^[A-Za-z0-9_-]{21}$/);
    expect(resolve(':nanoid_8')).toMatch(/^[A-Za-z0-9_-]{8}$/);
    expect(resolve(':hex[upper]_6')).toMatch(/^[0-9A-F]{6}$/);
  });

  it('DATA-02 v7 và ulid sắp xếp theo thời gian tạo', () => {
    const a = resolve(':ulid') as string;
    const t = Date.now();
    while (Date.now() === t) { /* chờ sang ms sau */ }
    expect((resolve(':ulid') as string).slice(0, 10) > a.slice(0, 10)).toBe(true);
  });

  it('DATA-03 tên: đủ, họ, tên, tiếng Anh, bỏ dấu, viết hoa', () => {
    expect(resolve(':name')).toMatch(/^\S+ \S+ \S+$/u);
    expect(resolve(':name[ho]')).toMatch(/^\S+$/u);
    expect(resolve(':name[ten,ascii,upper]')).toMatch(/^[A-Z]+$/);
    expect(resolve(':name[en]')).toMatch(/^[A-Z][a-z]+ [A-Z][a-z]+$/);
    expect(resolve(':username')).toMatch(/^[a-z]+\d{3}$/);
  });

  it('DATA-04 số điện thoại các định dạng', () => {
    expect(resolve(':phone[+84]')).toMatch(/^\+84[35789]\d{8}$/);
    expect(resolve(':phone[84]')).toMatch(/^84[35789]\d{8}$/);
    expect(resolve(':phone[space]')).toMatch(/^0\d{3} \d{3} \d{3}$/);
    expect(resolve(':phone[+84,dash]')).toMatch(/^\+84-\d{3}-\d{3}-\d{3}$/);
  });

  it('DATA-05 giấy tờ: CCCD 12 số, MST có chữ số kiểm tra đúng', () => {
    expect(resolve(':cccd')).toMatch(/^\d{3}[0-3]\d{8}$/);
    const weights = [31, 29, 23, 19, 17, 13, 7, 5, 3];
    for (let i = 0; i < 50; i++) {
      const mst = resolve(':mst') as string;
      const sum = Array.from(mst.slice(0, 9)).reduce((acc, c, j) => acc + Number(c) * weights[j], 0);
      expect(Number(mst[9])).toBe(10 - (sum % 11));
    }
    expect(resolve(':mst[chi-nhanh]')).toMatch(/^\d{10}-\d{3}$/);
  });

  it('DATA-06 thẻ test hợp lệ Luhn theo loại', () => {
    for (let i = 0; i < 50; i++) {
      expect(luhn(resolve(':card') as string)).toBe(true);
      expect(luhn(resolve(':card[amex]') as string)).toBe(true);
    }
    expect(resolve(':card[master]')).toMatch(/^5[1-5]\d{14}$/);
    expect(resolve(':card[jcb,space]')).toMatch(/^35\d{2} \d{4} \d{4} \d{4}$/);
  });

  it('DATA-07 số: định dạng vi/en/vnd, amount chẵn nghìn', () => {
    expect(resolve(':int[1234567-1234567|vi]')).toBe('1.234.567');
    expect(resolve(':int[1234567-1234567|en]')).toBe('1,234,567');
    expect(resolve(':dec[1234.5-1234.5|vi]_2')).toBe('1.234,50');
    expect(resolve(':amount[150000-150000|vnd]')).toMatch(/^150\.000\s₫$/u);
    expect((resolve(':amount[1000-9999]') as number) % 1000).toBe(0);
    expect(() => resolve(':amount[1-999]')).toThrow(/bội số 1000/);
  });

  it('DATA-08 pick, password, otp, giới tính', () => {
    expect(['A', 'B', 'C']).toContain(resolve(':pick[A, B, C]'));
    const pw = resolve(':password_10') as string;
    expect(pw).toHaveLength(10);
    expect(/[A-Z]/.test(pw) && /[a-z]/.test(pw) && /\d/.test(pw) && /[^A-Za-z0-9]/.test(pw)).toBe(true);
    expect(resolve(':otp')).toMatch(/^\d{6}$/);
    expect(['M', 'F']).toContain(resolve(':gender[code]'));
  });

  it('DATA-09 mạng, chữ, địa chỉ', () => {
    expect(resolve(':ip')).toMatch(/^(\d{1,3}\.){3}\d{1,3}$/);
    expect(resolve(':ip[v4]')).toMatch(/^(\d{1,3}\.){3}\d{1,3}$/);
    expect(resolve(':ip[v6]')).toMatch(/^([0-9a-f]{4}:){7}[0-9a-f]{4}$/);
    expect(resolve(':ip[v6,upper]')).toMatch(/^([0-9A-F]{4}:){7}[0-9A-F]{4}$/);
    expect(resolveText(':ipv4')).toBe(':ipv4'); // tên cũ không còn là token
    expect(resolve(':mac[dash,upper]')).toMatch(/^([0-9A-F]{2}-){5}[0-9A-F]{2}$/);
    expect(resolve(':color')).toMatch(/^#[0-9a-f]{6}$/);
    expect(resolve(':url')).toMatch(/^https:\/\/[a-z0-9-]+\.example\.com\/[a-z0-9-]+$/);
    expect((resolve(':words_4') as string).length).toBeGreaterThan(0);
    expect(resolve(':sentence')).toMatch(/^\p{Lu}.*\.$/u);
    expect(resolve(':address[ascii]')).toMatch(/^\d+ [\x20-\x7e]+$/);
    expect(resolve(':email[gmail.com]')).toMatch(/@gmail\.com$/);
  });

  it('DATA-10 tuỳ chọn lạ báo lỗi', () => {
    expect(() => resolve(':uuid[v9]')).toThrow(/không có tuỳ chọn "v9"/);
    expect(() => resolve(':pick[]')).toThrow(/cần danh sách/);
    expect(() => resolve(':int[1-9|fr]')).toThrow(/Định dạng số/);
  });
});

describe('JSON', () => {
  it('JSON-01 ghi path tạo tầng thiếu, khoá số tạo array', () => {
    expect(setPath({}, '$.a.b[0].c', 1)).toEqual({ a: { b: [{ c: 1 }] } });
    expect(setPath({}, "$['tên có cách']", 'x')).toEqual({ 'tên có cách': 'x' });
  });

  it('JSON-02 ghi xuyên qua giá trị nguyên thuỷ hoặc path không xác định thì lỗi', () => {
    expect(() => setPath({ a: 1 }, '$.a.b', 2)).toThrow(/không phải object/);
    expect(() => setPath({}, '$.a[*]', 2)).toThrow(/path xác định/);
  });

  it('JSON-03 xoá phần tử mảng không để lỗ; xoá path không có thì lỗi', () => {
    expect(removePath({ a: [1, 2, 3] }, '$.a[1]')).toEqual({ a: [1, 3] });
    expect(() => removePath({ a: 1 }, '$.b')).toThrow(/Không có/);
  });

  it('JSON-04 kiểu ở cột kiểu', () => {
    expect(typed('12', 'number')).toBe(12);
    expect(typed('true', 'boolean')).toBe(true);
    expect(typed('', 'array')).toEqual([]);
    expect(typed('{"id": ":int[5-5]"}', 'json')).toEqual({ id: 5 });
    expect(() => typed('abc', 'number')).toThrow(/không phải số/);
    expect(() => typed('[1]', 'object')).toThrow(/không phải object/);
    expect(() => typed('1', 'ngày giờ')).toThrow(/không hỗ trợ/);
    expect(() => typed('1', 'number|0.00')).toThrow(/không nhận định dạng/);
  });

  it('JSON-05 kiểu date/datetime/timestamp/epoch đọc nhiều dạng, xuất theo định dạng', () => {
    expect(typed('29/11/2026', 'date')).toBe('2026-11-29');
    expect(typed('2026-11-29 08:05', 'datetime|dd/MM/yyyy HH:mm')).toBe('29/11/2026 08:05');
    expect(typed('29-11-2026 08:05:09', 'datetime|yyyy-MM-dd HH:mm:ss')).toBe('2026-11-29 08:05:09');
    expect(typed('2026-11-29T01:00:00Z', 'datetime')).toBe('2026-11-29T01:00:00.000Z');
    expect(typed('2026-11-29T01:00:00Z', 'timestamp')).toBe(Date.UTC(2026, 10, 29, 1));
    expect(typed('2026-11-29T01:00:00Z', 'epoch')).toBe(Date.UTC(2026, 10, 29, 1) / 1000);
    expect(typed(':datetime[+1d]', 'date')).toMatch(/^\d{4}-\d{2}-\d{2}$/);
    expect(typed('+0d', 'date|dd/MM/yyyy')).toMatch(/^\d{2}\/\d{2}\/\d{4}$/);
    expect(() => typed('31/02/2026', 'date')).toThrow(/không phải ngày giờ/);
    expect(() => typed('abc', 'datetime')).toThrow(/không phải ngày giờ/);
  });

  it('JSON-06 giá trị là biến giữ kiểu; lấy một phần biến bằng JSON path', () => {
    setVar(':SC_resp', { data: { id: 7, items: [{ sku: 'A1' }, { sku: 'B2' }] } });
    expect(typed(':SC_resp[$.data]', '')).toEqual({ id: 7, items: [{ sku: 'A1' }, { sku: 'B2' }] });
    expect(resolve(':SC_resp[$.data.items[1].sku]')).toBe('B2');
    expect(resolve(':SC_resp[$.data.items[*].sku]')).toEqual(['A1', 'B2']);
    expect(resolve('mã :SC_resp[$.data.id]!')).toBe('mã 7!');
    expect(() => resolve(':SC_resp[$.khong_co]')).toThrow(/không tồn tại/);
    expect(resolveText(':str[x]_2[abc]')).toBe('xx[abc]'); // ngoặc sau token sinh dữ liệu giữ nguyên
  });

  it('JSON-07 :index / :stt chỉ có trong mẫu phần tử', () => {
    expect(withIndex(2, () => resolveDeep({ i: ':index', no: ':stt', id: 'SP-:stt' }))).toEqual({ i: 2, no: 3, id: 'SP-3' });
    expect(() => resolve(':index')).toThrow(/chỉ dùng trong mẫu/);
  });
});

describe('phép so sánh', () => {
  const data = {
    n: 5, s: 'Xin chào', arr: [{ id: 1, t: 'a' }, { id: 2, t: 'b' }], e: [], z: null, id: '007',
    d: '2030-01-02', dt: '2026-11-29T01:00:00Z', s2: 'tom and jerry',
  };

  it('EXPR-01 phân tích điều kiện', () => {
    expect(parseCondition('Mọi Độ Dài >= 2')).toEqual({ quantifier: 'all', measure: 'length', negate: false, base: 'ge', operand: '2' });
    expect(parseCondition('not contains "x"')).toMatchObject({ negate: true, base: 'contains', operand: '"x"' });
    expect(parseCondition('is not null')).toMatchObject({ negate: true, base: 'null', operand: '' });
    expect(parseCondition('>1')).toMatchObject({ base: 'gt', operand: '1' });
    expect(parseCondition('not matches ^a')).toMatchObject({ negate: true, base: 'matches' });
    expect(parseCondition('not > 3')).toMatchObject({ negate: true, base: 'gt' });
    expect(() => parseCondition('gần bằng 5')).toThrow(/không hiểu/);
    expect(() => parseCondition('is null 5')).toThrow(/không nhận giá trị/);
    expect(() => parseCondition('>=')).toThrow(/thiếu giá trị/);
  });

  it.each([
    ['$.n', '= 5'], ['$.n', '== 5'], ['$.n', '> 4'], ['$.n', '<= 5'], ['$.n', '!= 6'], ['$.n', 'in (3, 5)'], ['$.n', 'in [3, 5]'],
    ['$.n', 'is number'], ['$.n', 'is integer'], ['$.n', 'is not string'], ['$.n', '> 1 and < 10'], ['$.n', '= 1 or = 5'],
    ['$.s', "= 'Xin chào'"], ['$.s', "contains 'chào'"], ['$.s', 'contains chào'], ['$.s', "starts with 'Xin'"],
    ['$.s', 'ends with chào'], ['$.s', 'length = 8'], ['$.s', "matches '^Xin'"], ['$.s', "not in ('A', 'B')"],
    ['$.arr', 'contains {"id": 2}'], ['$.arr', 'length >= 2'], ['$.arr[*].id', 'all > 0'], ['$.arr[*].t', "any = 'b'"],
    ['$.arr[*]', 'count = 2'], ['$.e', 'is empty'], ['$.s', 'not empty'], ['$.z', 'is null'], ['$.n', 'not null'],
    ['$.x', 'not exists'], ['$.n', 'exists'], ['$.arr[?(@.id == 2)].t', '= ["b"]'], ['$.id', "= '007'"],
    ['$.d', '> 2030-01-01'], ['$.d', '< 03/01/2030'], ['$.d', 'is date'], ['$.dt', 'is datetime'], ['$.dt', '> 2026-01-01 00:00'],
    ['$.n', 'bằng 5'], ['$.s', 'chứa chào'], ['$.e', 'rỗng'], ['$.arr[*].id', 'mọi > 0'], ['$.n', 'thuộc 3, 5'],
    ['$.s2', "contains ' and ' and length > 3"], ['$.s2', "= 'tom and jerry' or = 'x'"], ['$.n', '>= 5 và <= 5'],
  ])('EXPR-02 %s %s đạt', (path, condition) => {
    expect(check(sel(data, path), condition)).toBeUndefined();
  });

  it.each([
    ['$.n', '= 6', /thực tế 5 \(number\)/], ['$.n', "= '5'", /thực tế 5 \(number\)/], ['$.id', '= 7', /thực tế "007"/],
    ['$.x', '= 1', /không tồn tại/], ['$.x', 'not empty', /không tồn tại/], ['$.arr[*].id', 'all > 1', /phần tử không đạt 1/],
    ['$.nothing[*]', 'all > 0', /không tồn tại/], ['$.n', 'contains {"a": 1}', /cần chuỗi, array hoặc object/],
    ['$.s', '> 1', /không phải số hoặc ngày giờ/], ['$.n', "matches '('", /Invalid regular expression/],
    ['$.n', 'gần bằng 5', /không hiểu/], ['$.n', '> 1 and < 3', /thực tế 5/], ['$.z', 'not null', /thực tế null/],
    ['$.s', 'is date', /thực tế "Xin chào"/],
  ])('EXPR-03 %s %s không đạt và nói rõ lý do', (path, condition, reason) => {
    expect(check(sel(data, path), condition)).toMatch(reason);
  });

  it('EXPR-04 token/biến trong giá trị so sánh giữ kiểu', () => {
    setVar(':SC_id', 2);
    expect(check(sel(data, '$.arr'), 'contains {"id": ":SC_id"}')).toBeUndefined();
    expect(check(sel(data, '$.n'), 'in [":SC_id", 5]')).toBeUndefined();
    expect(check(sel(data, '$.arr[1].id'), '= :SC_id')).toBeUndefined();
    expect(check(sel({ d: '2030-01-02' }, '$.d'), '> :date')).toBeUndefined();
  });
});

describe('bảng', () => {
  it('TABLE-01 đọc theo tên cột tiếng Việt/Anh; cột lạ hoặc thiếu cột thì lỗi', () => {
    const t = new Table(['Json Path', 'Value']);
    t.addRow(['$.a', '1']);
    expect(rows(t, ['path', 'value'], ['type'])).toEqual([{ path: '$.a', value: '1', type: '' }]);
    expect(() => rows(new Table(['json path', 'gia tri']), ['path', 'value'])).toThrow(/không dùng cho step này/);
    expect(() => rows(new Table(['json path']), ['path', 'value'])).toThrow(/thiếu cột/);
  });
});
