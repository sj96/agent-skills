/**
 * Step dùng chung: lưu biến (:ST_/:SP_/:SC_), sinh dữ liệu ngẫu nhiên, kiểm tra giá trị bằng điều kiện một cột.
 * Đặt tại tests/core_variable_steps.ts; logic nằm ở support/core. Thư viện core dùng chung mọi project — không sửa tại project (xem sj96-gauge-automation/SKILL.md).
 */
import { BeforeSuite, Step, type Table } from 'gauge-ts';
import { strict as assert } from 'assert';
import { check } from '../support/core/expression';
import { seedFake } from '../support/core/fake';
import { typed } from '../support/core/json';
import { rows } from '../support/core/table';
import { CORE_VERSION, hasVar, resolve, setVar } from '../support/core/variables';

/** Kiểm một giá trị (biến/token/chữ) theo điều kiện; undefined khi đạt. */
function checkValue(actual: string, condition: string): string | undefined {
  const value = resolve(actual);
  return check({ path: String(actual), exists: true, value, matches: [value], definite: true }, condition);
}

export default class VariableSteps {
  /** In seed để chạy lại đúng dữ liệu ngẫu nhiên của lần fail: `FAKE_SEED=<seed>`. */
  @BeforeSuite()
  public seedRandom(): void {
    const seed = seedFake(process.env.FAKE_SEED ? Number(process.env.FAKE_SEED) : undefined);
    console.log(`[core ${CORE_VERSION}] FAKE_SEED=${seed}`);
  }

  @Step('lưu <variable> bằng <value>')
  public save(variable: string, value: string): void {
    setVar(variable, resolve(value));
  }

  @Step('lưu <variable> bằng <value> kiểu <type>')
  public saveTyped(variable: string, value: string, type: string): void {
    setVar(variable, typed(value, type));
  }

  /** Bảng: biến | giá trị | kiểu (tuỳ chọn). Lưu theo thứ tự dòng — dòng sau dùng được biến của dòng trước. */
  @Step('lưu các biến <table>')
  public saveAll(table: Table): void {
    for (const r of rows(table, ['variable', 'value'], ['type'])) setVar(r.variable, typed(r.value, r.type));
  }

  @Step('kiểm tra biến <variable> chưa có giá trị')
  public notSaved(variable: string): void {
    assert.ok(!hasVar(variable), `Biến ${variable} đang có giá trị — mong đợi chưa được lưu`);
  }

  /** Vd: `kiểm tra giá trị ":SC_id" "> 0"`, `kiểm tra giá trị ":SC_ma" "matches '^DH-'"`. */
  @Step('kiểm tra giá trị <actual> <condition>')
  public checkOne(actual: string, condition: string): void {
    const error = checkValue(actual, condition);
    assert.ok(!error, error);
  }

  /** Bảng: giá trị | điều kiện — kiểm mọi dòng rồi báo tất cả dòng không đạt một lần. */
  @Step('kiểm tra các giá trị <table>')
  public checkAll(table: Table): void {
    const errors = rows(table, ['actual', 'condition'])
      .map((r) => checkValue(r.actual, r.condition))
      .filter((e): e is string => e !== undefined);
    assert.ok(errors.length === 0, `${errors.length} điều kiện không đạt:\n- ${errors.join('\n- ')}`);
  }
}
