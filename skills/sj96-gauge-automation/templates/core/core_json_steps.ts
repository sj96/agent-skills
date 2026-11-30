/**
 * Step dùng chung cho JSON: tạo object/array (kể cả array n phần tử theo mẫu), cập nhật, xoá trường,
 * trích xuất vào biến, kiểm tra theo JSON path với điều kiện một cột.
 * Nguồn JSON là biến (`:SC_body`, `:SC_body[$.data]`) hoặc chuỗi JSON; đặt tại tests/core_json_steps.ts. Thư viện core — không sửa tại project.
 */
import { Step, type Table } from 'gauge-ts';
import { strict as assert } from 'assert';
import { check } from '../support/core/expression';
import { withIndex } from '../support/core/fake';
import { asJson, normalizeType, removePath, select, setPath, typed } from '../support/core/json';
import { rows } from '../support/core/table';
import { getVar, resolve, resolveDeep, setVar } from '../support/core/variables';

/** JSON từ tham số nguồn: biến → giá trị của biến, chuỗi → parse. */
function source(text: string): unknown {
  return asJson(resolve(text), `Nguồn ${text}`);
}

type Row = { path: string; value: string; type: string };

/** Áp từng dòng (json path | kiểu | giá trị) lên JSON gốc theo thứ tự; kiểu `xoá` xoá path. */
function apply(root: unknown, lines: Row[]): unknown {
  let json = root;
  for (const r of lines) {
    json = normalizeType(r.type) === 'remove' ? removePath(json, r.path) : setPath(json, r.path, typed(r.value, r.type));
  }
  return json;
}

/**
 * Số phần tử từ tham số (số, biến, token như `:int[1-5]`).
 *
 * @throws Error khi không phải số nguyên từ 0 đến 10000.
 */
function countOf(text: string): number {
  const n = Number(resolve(text));
  if (!Number.isInteger(n) || n < 0 || n > 10000) throw new Error(`Số phần tử "${text}" phải là số nguyên 0..10000`);
  return n;
}

export default class JsonSteps {
  /** Bảng: json path | kiểu | giá trị — vd `$.user.name`, `$.items[0].id`; giá trị là biến thì giữ kiểu của biến. */
  @Step('tạo JSON object <variable> <table>')
  public createObject(variable: string, table: Table): void {
    setVar(variable, apply({}, rows(table, ['path', 'value'], ['type'])));
  }

  /** Bảng: json path | kiểu | giá trị — path tính từ gốc array, vd `$[0].id`, `$[1]`. */
  @Step('tạo JSON array <variable> <table>')
  public createArray(variable: string, table: Table): void {
    setVar(variable, apply([], rows(table, ['path', 'value'], ['type'])));
  }

  /**
   * Mẫu một phần tử (path tính từ phần tử: `$.id`, `$.name`; `$` cho phần tử không phải object).
   * Token sinh lại cho từng phần tử; `:index` = 0, 1, 2...; `:stt` = 1, 2, 3...
   */
  @Step('tạo JSON array <variable> gồm <count> phần tử theo mẫu <table>')
  public createArrayFromTable(variable: string, count: string, table: Table): void {
    const lines = rows(table, ['path', 'value'], ['type']);
    setVar(variable, Array.from({ length: countOf(count) }, (_, i) => withIndex(i, () => apply({}, lines))));
  }

  /**
   * Mẫu là JSON viết sẵn, `<file:...>` hoặc biến đang giữ mẫu; token trong mẫu sinh lại cho từng phần tử
   * (lưu mẫu vào biến bằng `lưu ... kiểu "json"` sẽ thay token ngay lúc lưu — mẫu cần token thì viết thẳng hoặc dùng file).
   */
  @Step('tạo JSON array <variable> gồm <count> phần tử theo mẫu JSON <template>')
  public createArrayFromJson(variable: string, count: string, template: string): void {
    const text = String(template).trim();
    const raw = /^[[{]/.test(text) ? asJson(text, `Mẫu ${text}`) : source(text);
    setVar(variable, Array.from({ length: countOf(count) }, (_, i) => withIndex(i, () => resolveDeep(raw))));
  }

  /** JSON viết sẵn (chuỗi hoặc tham số file `<file:...>`); token ở giá trị chuỗi được thay. */
  @Step('tạo JSON <variable> bằng <json>')
  public createFromText(variable: string, json: string): void {
    setVar(variable, typed(json, 'json'));
  }

  @Step('cập nhật JSON <variable> <table>')
  public update(variable: string, table: Table): void {
    setVar(variable, apply(asJson(getVar(variable), variable), rows(table, ['path', 'value'], ['type'])));
  }

  @Step('cập nhật JSON <variable> tại <path> bằng <value>')
  public updateOne(variable: string, path: string, value: string): void {
    setVar(variable, setPath(asJson(getVar(variable), variable), path, resolve(value)));
  }

  @Step('xoá <path> khỏi JSON <variable>')
  public remove(path: string, variable: string): void {
    setVar(variable, removePath(asJson(getVar(variable), variable), path));
  }

  /** Path xác định → lưu 1 giá trị; path có wildcard/filter → lưu mảng các giá trị khớp. */
  @Step('lấy <path> từ JSON <json> lưu vào <variable>')
  public extract(path: string, json: string, variable: string): void {
    const s = select(source(json), path);
    assert.ok(s.exists, `${path} không tồn tại trong ${json}`);
    setVar(variable, s.value);
  }

  /** Bảng: json path | biến. */
  @Step('lấy các giá trị từ JSON <json> <table>')
  public extractAll(json: string, table: Table): void {
    const data = source(json);
    for (const r of rows(table, ['path', 'variable'])) {
      const s = select(data, r.path);
      assert.ok(s.exists, `${r.path} không tồn tại trong ${json}`);
      setVar(r.variable, s.value);
    }
  }

  /** Bảng: json path | điều kiện — kiểm mọi dòng rồi báo tất cả dòng không đạt một lần. */
  @Step('kiểm tra JSON <json> <table>')
  public checkAll(json: string, table: Table): void {
    const data = source(json);
    const errors = rows(table, ['path', 'condition'])
      .map((r) => check(select(data, r.path), r.condition))
      .filter((e): e is string => e !== undefined);
    assert.ok(errors.length === 0, `${errors.length} điều kiện không đạt:\n- ${errors.join('\n- ')}`);
  }

  /** Vd: `kiểm tra JSON ":SC_resp" tại "$.status" "= 'OK'"`. */
  @Step('kiểm tra JSON <json> tại <path> <condition>')
  public checkOne(json: string, path: string, condition: string): void {
    const error = check(select(source(json), path), condition);
    assert.ok(!error, error);
  }
}
