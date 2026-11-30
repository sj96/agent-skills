# Comment & docs trong code (chuẩn mặc định)

Hai loại, hai mục đích:
- **Doc comment** (trên khai báo): **cái gì** và **cách dùng** — cho người gọi, không cần đọc thân hàm.
- **Inline comment** (trong thân hàm): **tại sao** — điều code không tự nói được.

Comment nhắc lại code là nhiễu: tốn token mỗi lần AI đọc, và sai lệch khi code đổi.

## Rule

| ID | Rule | Kiểm bằng |
|---|---|---|
| CMT-01 | Mọi khai báo **public/exported** (module, class, hàm, method, hằng có ý nghĩa nghiệp vụ) có doc comment theo cú pháp chuẩn ngôn ngữ | lint ngôn ngữ (bảng dưới) |
| CMT-02 | Doc comment nói: mục đích (1 câu, bắt đầu bằng động từ/danh từ mô tả), tham số có ràng buộc gì (đơn vị, khoảng giá trị, null được không), giá trị trả về nghĩa là gì, lỗi/exception ném ra khi nào, side effect (gọi mạng, ghi DB, đổi state) | review |
| CMT-03 | **Không** doc comment chỉ lặp lại tên: `/** Gets the user. */ getUser()` → hoặc nói thêm điều hữu ích (`Trả user từ cache; gọi API nếu cache hết hạn (> 5 phút)`), hoặc với getter/setter hiển nhiên thì bỏ (nếu lint cho phép) | review |
| CMT-04 | **Inline comment chỉ giải thích tại sao**: quy tắc nghiệp vụ, quyết định không hiển nhiên, workaround (kèm link issue), giả định/invariant, lý do hiệu năng/đồng thời | review |
| CMT-05 | **Cấm comment nhắc lại code**: `// return a`, `// increment i`, `// call api`, `// constructor`, `// loop through list` | `comments` (pipeline-check) + review |
| CMT-06 | Quy tắc nghiệp vụ trong code ghi nguồn: `// R3 (analysis.md): OTP hết hạn sau 60s theo PO` — để truy ngược requirement | review |
| CMT-07 | Không để code bị comment-out, không comment kiểu nhật ký (`// sửa ngày 1/1 bởi A`) — đó là việc của git | code lint (nếu có) / review |
| CMT-08 | TODO chỉ có dạng `TODO(<jira-key>): ...`; không TODO trơn | code lint / review |
| CMT-09 | Mỗi file module có 1 dòng mô tả trách nhiệm ở đầu (doc comment module/file) khi tên file chưa đủ nói | review |
| CMT-10 | **Comment và doc comment viết bằng tiếng Việt có dấu.** Giữ nguyên tiếng Anh: thuật ngữ kỹ thuật (cache, retry, token...), tên API/class/hàm/biến/field, và cú pháp tag của doc (`@param`, `@returns`, `Args:`, `Returns:`, `Raises:`). Project có sẵn đang comment tiếng Anh → code mới vẫn tiếng Việt trừ khi user quyết khác ở checkpoint | review |

## Ví dụ

```ts
// ❌ nhắc lại code
// lấy user theo id
const user = await repo.getUser(id);
// trả về user
return user;

// ✅ giải thích tại sao
// Đọc từ replica: endpoint này chấp nhận dữ liệu trễ ≤ 2s, tránh tải lên primary (xem ADR-004).
const user = await replicaRepo.getUser(id);

/**
 * Lấy số dư ví, ưu tiên cache.
 *
 * @param walletId ID ví, dạng UUID.
 * @returns Số dư VND; gọi API khi cache cũ hơn 30s.
 * @throws WalletError khi ví bị khoá hoặc không tồn tại.
 */
export async function fetchBalance(walletId: string): Promise<Balance> { ... }
```

```python
# ❌
def calc_fee(amount):
    """Calculate fee."""          # lặp lại tên hàm
    return amount * 0.01          # multiply by 0.01

# ✅
def calc_fee(amount: int) -> int:
    """Tính phí giao dịch nội địa.

    Args:
      amount: Số tiền giao dịch, đơn vị VND, > 0.

    Returns:
      Phí VND, làm tròn xuống, tối thiểu 1_000.

    Raises:
      ValueError: amount <= 0.
    """
    if amount <= 0:
        raise ValueError("amount must be positive")
    # R2: phí 1% nhưng không thấp hơn 1.000đ theo chính sách 2026 của PO.
    return max(amount // 100, 1_000)
```

## Cú pháp doc + lint theo ngôn ngữ

| Ngôn ngữ | Doc comment | Lint bắt thiếu doc (CMT-01) |
|---|---|---|
| TypeScript/JS | JSDoc/TSDoc `/** ... */`, `@param`, `@returns`, `@throws` | `eslint-plugin-jsdoc`: `require-jsdoc` (publicOnly), `require-param`, `require-returns` |
| Java | Javadoc `/** ... */` | Checkstyle `MissingJavadocMethod`, `MissingJavadocType` (`google_checks.xml`) |
| Kotlin | KDoc `/** ... */`, `@param`, `@return`, `@throws` | detekt `UndocumentedPublicClass`, `UndocumentedPublicFunction`, `UndocumentedPublicProperty` |
| Python | Docstring Google: `Args:`, `Returns:`, `Raises:` | ruff `D` + `convention = "google"` |
| Go | Comment bắt đầu bằng tên khai báo: `// NewClient creates ...` | revive `exported` |
| Swift | `///` + `- Parameter`, `- Returns`, `- Throws` | swift-format `AllPublicDeclarationsHaveDocumentation` |
| C++ | `//` ngay trên khai báo (Google) | clang-tidy (hạn chế) → review |
| Dart | `///` | `public_member_api_docs` |
| Shell | Header hàm: mô tả + `Globals:`, `Arguments:`, `Outputs:`, `Returns:` (Google Shell) | review |

## Kiểm comment vô nghĩa (CMT-05) bằng máy
`pipeline-check lint` có kiểm `comments` (bật trong `pipeline.conf`): báo comment 1 dòng mà mọi từ có nghĩa đều đã có trong dòng code ngay dưới (`// return a` trên `return a;`). Heuristic — bắt được kiểu phổ biến nhất, phần còn lại do review.
```ini
comments.include = src/**/*.ts
comments.include = src/**/*.kt
comments.include = src/**/*.py
```
