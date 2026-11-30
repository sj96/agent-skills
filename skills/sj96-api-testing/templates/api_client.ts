/**
 * Client HTTP cho test API: base URL theo môi trường, token, đo thời gian phản hồi,
 * và mô tả request/response đã che dữ liệu nhạy cảm để đính vào thông báo assert khi fail.
 * Dùng `fetch` có sẵn của Node — không cần thêm thư viện HTTP.
 */

/** Kết quả một lần gọi API. */
export interface ApiResponse<T = unknown> {
  status: number;
  headers: Headers;
  /** Body đã parse JSON; giữ nguyên chuỗi nếu server không trả JSON. */
  body: T;
  /** Thời gian phản hồi (ms) — chỉ để phát hiện bất thường lớn, không thay test tải. */
  durationMs: number;
}

/** Tuỳ chọn cho một request. */
export interface RequestOptions {
  query?: Record<string, string | number | boolean>;
  body?: unknown;
  /** `null` = cố ý không gửi token (test thiếu xác thực); bỏ trống = dùng token mặc định của client. */
  token?: string | null;
  headers?: Record<string, string>;
}

// Khoá có giá trị nhạy cảm trong JSON/query: che trước khi đưa vào log hay thông báo lỗi.
const SENSITIVE = /("?(?:password|token|accessToken|refreshToken|otp|pin|authorization|cardNumber|cvv)"?\s*[:=]\s*)("[^"]*"|[^,}&\s]+)/gi;

/** Che giá trị nhạy cảm trong chuỗi trước khi log. */
export function mask(text: string): string {
  return text.replace(SENSITIVE, '$1"***"');
}

/** Gọi API của một service trong môi trường test. */
export class ApiClient {
  /**
   * @param baseUrl URL gốc của service, vd: `https://api.staging.example.com`.
   * @param defaultToken Token gửi kèm mọi request, trừ khi request ghi đè.
   * @throws Error khi host không nằm trong `API_ALLOWED_HOSTS` — chặn chạy nhầm vào production.
   */
  constructor(
    private readonly baseUrl: string,
    private readonly defaultToken?: string,
  ) {
    const allowed = (process.env.API_ALLOWED_HOSTS ?? '')
      .split(',')
      .map((h) => h.trim())
      .filter(Boolean);
    const host = new URL(baseUrl).host;
    if (!allowed.includes(host)) {
      throw new Error(`Host ${host} không nằm trong API_ALLOWED_HOSTS — dừng để không chạy nhầm môi trường`);
    }
  }

  /** Gửi request và trả về status, header, body, thời gian phản hồi. */
  async request<T = unknown>(method: string, path: string, opts: RequestOptions = {}): Promise<ApiResponse<T>> {
    const url = new URL(path, this.baseUrl);
    for (const [key, value] of Object.entries(opts.query ?? {})) url.searchParams.set(key, String(value));

    const headers: Record<string, string> = { accept: 'application/json', ...opts.headers };
    const token = opts.token === undefined ? this.defaultToken : opts.token;
    if (token) headers.authorization = `Bearer ${token}`;
    if (opts.body !== undefined) headers['content-type'] = 'application/json';

    const started = performance.now();
    const res = await fetch(url, {
      method,
      headers,
      body: opts.body === undefined ? undefined : JSON.stringify(opts.body),
    });
    const text = await res.text();
    const durationMs = performance.now() - started;

    let body: unknown = text;
    try {
      body = text ? JSON.parse(text) : null;
    } catch {
      // Body không phải JSON (trang lỗi HTML, text): giữ nguyên chuỗi để test assert được.
    }
    return { status: res.status, headers: res.headers, body: body as T, durationMs };
  }

  get<T = unknown>(path: string, opts?: RequestOptions): Promise<ApiResponse<T>> {
    return this.request<T>('GET', path, opts);
  }

  post<T = unknown>(path: string, opts?: RequestOptions): Promise<ApiResponse<T>> {
    return this.request<T>('POST', path, opts);
  }

  put<T = unknown>(path: string, opts?: RequestOptions): Promise<ApiResponse<T>> {
    return this.request<T>('PUT', path, opts);
  }

  patch<T = unknown>(path: string, opts?: RequestOptions): Promise<ApiResponse<T>> {
    return this.request<T>('PATCH', path, opts);
  }

  delete<T = unknown>(path: string, opts?: RequestOptions): Promise<ApiResponse<T>> {
    return this.request<T>('DELETE', path, opts);
  }
}

/**
 * Mô tả ngắn một lần gọi để đính vào thông báo assert — đủ để debug mà không phải chạy lại,
 * đã che dữ liệu nhạy cảm và cắt body dài.
 */
export function describeExchange(method: string, path: string, res: ApiResponse): string {
  return mask(`${method} ${path} → ${res.status} (${Math.round(res.durationMs)}ms) ${JSON.stringify(res.body).slice(0, 500)}`);
}
