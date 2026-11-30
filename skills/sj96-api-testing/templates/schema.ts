/**
 * Kiểm response theo schema trong OpenAPI (contract test).
 * Spec được dereference một lần ($ref đã giải), validator cache theo endpoint + status.
 */
import SwaggerParser from '@apidevtools/swagger-parser';
import Ajv, { type ValidateFunction } from 'ajv';
import Ajv2020 from 'ajv/dist/2020';
import addFormats from 'ajv-formats';
import type { OpenAPIV3, OpenAPIV3_1 } from 'openapi-types';

type Spec = OpenAPIV3.Document | OpenAPIV3_1.Document;

let spec: Spec | undefined;
let ajv: Ajv | undefined;
const cache = new Map<string, ValidateFunction>();

/**
 * Nạp spec OpenAPI 3.0/3.1 (file hoặc URL) — gọi trong `beforeAll`.
 *
 * @param pathOrUrl Đường dẫn/URL spec đã ghim version dùng để test.
 */
export async function loadSpec(pathOrUrl: string): Promise<void> {
  spec = (await SwaggerParser.dereference(pathOrUrl)) as Spec;
  // OpenAPI 3.1 dùng JSON Schema 2020-12; 3.0 dùng dialect riêng (có `nullable`) mà Ajv mặc định hỗ trợ.
  ajv = spec.openapi.startsWith('3.1')
    ? (new Ajv2020({ strict: false, allErrors: true }) as unknown as Ajv)
    : new Ajv({ strict: false, allErrors: true });
  addFormats(ajv);
  cache.clear();
}

/**
 * Kiểm body response có đúng schema khai báo cho endpoint + status không.
 *
 * @param method Method viết thường, vd: `get`.
 * @param pathTemplate Đường dẫn đúng như trong spec, vd: `/v1/wallets/{id}/balance`.
 * @param status Status code thật nhận được.
 * @param body Body đã parse.
 * @returns Danh sách lỗi (rỗng = khớp contract). Endpoint/status không có trong spec cũng là lỗi.
 */
export function validateResponse(method: string, pathTemplate: string, status: number, body: unknown): string[] {
  if (!spec || !ajv) throw new Error('Chưa gọi loadSpec()');
  const key = `${method} ${pathTemplate} ${status}`;
  let validate = cache.get(key);
  if (!validate) {
    const operation = spec.paths?.[pathTemplate]?.[method as OpenAPIV3.HttpMethods];
    if (!operation) return [`${method.toUpperCase()} ${pathTemplate} không có trong spec`];
    const response = (operation.responses[String(status)] ?? operation.responses.default) as
      | OpenAPIV3.ResponseObject
      | undefined;
    if (!response) return [`status ${status} không được khai báo cho ${method.toUpperCase()} ${pathTemplate}`];
    const schema = response.content?.['application/json']?.schema;
    // Response không khai báo body (vd: 204) → body phải rỗng.
    if (!schema) return body === null || body === '' ? [] : [`spec không khai báo body cho status ${status}`];
    validate = ajv.compile(schema as object);
    cache.set(key, validate);
  }
  return validate(body) ? [] : (validate.errors ?? []).map((e) => `${e.instancePath || '/'} ${e.message ?? ''}`.trim());
}
