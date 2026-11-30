/**
 * Đọc bảng tham số của step Gauge theo tên cột, chấp nhận tên tiếng Việt hoặc tiếng Anh, không phân biệt hoa thường.
 */
import type { Table } from 'gauge-ts';

/** Tên cột chuẩn → các tên được chấp nhận trong spec (tên đầu tiên là tên khuyên dùng). */
export const COLUMNS = {
  path: ['json path', 'path', 'đường dẫn'],
  type: ['kiểu', 'type'],
  value: ['giá trị', 'value'],
  variable: ['biến', 'variable', 'var'],
  // Bảng kiểm tra: một cột điều kiện viết dạng biểu thức (`> 1`, `= 'abc'`, `is null`, `length >= 2`).
  condition: ['điều kiện', 'biểu thức', 'condition', 'expression'],
  // Bảng kiểm tra giá trị: cột trái là giá trị thực tế (biến/token).
  actual: ['giá trị', 'thực tế', 'actual', 'value'],
} as const;

type Column = keyof typeof COLUMNS;

function norm(text: string): string {
  return text.trim().toLowerCase().normalize('NFC');
}

/**
 * Các dòng của bảng dưới dạng { cột chuẩn: giá trị ô }; cột tuỳ chọn không có thì là ''.
 *
 * @throws Error khi thiếu cột bắt buộc hoặc có cột lạ (gõ sai tên cột không được bỏ qua im lặng).
 */
export function rows<R extends Column, O extends Column = never>(
  table: Table, required: readonly R[], optional: readonly O[] = [],
): Array<Record<R | O, string>> {
  const allowed: Column[] = [...required, ...optional];
  const byColumn = new Map<Column, string>();
  for (const h of table.getColumnNames()) {
    const column = allowed.find((c) => (COLUMNS[c] as readonly string[]).includes(norm(h)));
    if (!column) throw new Error(`Cột "${h}" không dùng cho step này — cần: ${allowed.map((c) => COLUMNS[c][0]).join(' | ')}`);
    byColumn.set(column, h);
  }
  for (const c of required) if (!byColumn.has(c)) throw new Error(`Bảng thiếu cột "${COLUMNS[c][0]}"`);
  return table.getTableRows().map((row) => {
    const out = {} as Record<R | O, string>;
    for (const c of allowed as Array<R | O>) {
      const h = byColumn.get(c);
      out[c] = h === undefined ? '' : row.getCell(h);
    }
    return out;
  });
}
