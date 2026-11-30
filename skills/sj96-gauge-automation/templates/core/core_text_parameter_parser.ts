/**
 * Giữ nguyên tham số step dạng chữ. Mặc định gauge-ts đổi "0912345678" thành số 912345678 (mất số 0 đầu),
 * "1.50" thành 1.5, "true" thành boolean — sai dữ liệu test mà không báo lỗi. Kiểu do step quyết định
 * (cột "kiểu", biến, token) chứ không do runner đoán. Đặt tại tests/core_text_parameter_parser.ts — gauge-ts nạp
 * class mặc định có canParse/parse trong thư mục step làm parser ưu tiên.
 */
import type { Parameter, ParameterParser } from 'gauge-ts';

export default class TextParameterParser implements ParameterParser {
  /** Bảng để parser bảng của gauge-ts xử lý; mọi tham số khác giữ chữ. */
  public canParse(parameter: Parameter): boolean {
    return !parameter.hasTable();
  }

  public parse(parameter: Parameter): unknown {
    return parameter.getValue();
  }
}
