# Biến, token dữ liệu, kiểu, điều kiện — tra cứu

Dùng trong mọi tham số step và ô bảng (step đi qua `resolve()` của `support/core/variables.ts`). Không phân biệt hoa thường ở tên loại, prefix biến và tuỳ chọn. Mỗi lần xuất hiện, token sinh **giá trị mới** — cần dùng lại thì lưu vào biến trước.

## Biến
| Viết | Cấp (DataStore) | Hết hạn |
|---|---|---|
| `:ST_<tên>` | suite | hết lượt chạy |
| `:SP_<tên>` | spec | hết spec |
| `:SC_<tên>` | scenario | hết scenario |

- Tên: chữ, số, `_`. `:SC_Token` = `:sc_token`. Đọc biến chưa lưu → lỗi (không trả rỗng).
- Cả tham số là **một** token → giữ kiểu gốc (number, object...); token nằm giữa chữ → ghép chuỗi (`DH-:num_6`, `Bearer :SC_token`).
- Tham số luôn là chữ như viết (parser `core_text_parameter_parser.ts` giữ `0912...`, `1.50`); kiểu do cột `kiểu` hoặc token quyết định.
- **Lấy một phần của biến** bằng JSON path trong ngoặc vuông: `:SC_resp[$.data.id]`, `:SC_resp[$.data.items[0].sku]`; path có `*`/filter → mảng (`:SC_resp[$.data.items[*].sku]`). Path không khớp → lỗi. Dùng được ở mọi chỗ nhận biến: ô `giá trị` khi tạo JSON, điều kiện, tham số step.

## Token sinh dữ liệu: `:<loại>[<tuỳ chọn>|<định dạng>]_<độ dài>`
Tuỳ chọn chung cho loại chữ: `upper`, `lower`, `ascii` (bỏ dấu) — ghép bằng dấu phẩy: `:name[ascii,upper]`.

| Nhóm | Token | Kết quả mẫu |
|---|---|---|
| Chuỗi | `:str_9` · `:str[a-z]_5` · `:str[A-Z0-9!@#]_8` · `:str[ ]_3` (khoảng trắng) | `aZ3kP0qLm` · `kqzme` |
| Chuỗi số | `:num_10` (chữ số đầu ≠ 0) · `:num[0-9]_6` (cho phép 0 đầu) · `:otp` / `:otp_4` | `4810293847` · `004213` |
| Số nguyên | `:int[1-100]` · `:int[1000000-9000000\|vi]` · `\|en` · `\|vnd` | `57` · `1.234.567` · `1,234,567` · `1.234.567 ₫` |
| Số thập phân | `:dec[1-100]_2` · `:dec[1000-5000\|vi]_2` | `42.17` · `3.120,55` |
| Số tiền | `:amount[10000-500000]` (chẵn nghìn) · `:amount[10000-500000\|vnd]` | `150000` · `150.000 ₫` |
| Chọn | `:pick[app, web, pos]` · `:bool` · `:gender` / `[en]` / `[code]` | `web` · `true` · `Nữ` / `female` / `F` |
| Định danh | `:uuid` · `:uuid[v7]` · `:uuid[upper,nodash]` · `:ulid` · `:ulid[lower]` · `:nanoid` / `:nanoid_10` · `:hex_8` / `:hex[upper]_8` | v7 và ULID sắp xếp được theo thời gian tạo |
| Người | `:name` · `:name[ho]` · `:name[ten]` · `:name[en]` · `:name[ascii,upper]` · `:username` | `Trần Minh Khoa` · `NGUYEN THI LAN` |
| Liên hệ | `:email` (`@example.com`) · `:email[gmail.com]` · `:phone` · `:phone[+84]` · `[84]` · `[space]` · `[dash]` | `0912 345 678` · `+84912345678` |
| Giấy tờ | `:cccd` (12 số) · `:mst` (đúng chữ số kiểm tra) · `:mst[chi-nhanh]` · `:card` / `[master]` / `[jcb]` / `[amex]` / `[visa,space]` (đúng Luhn) | `079095123456` · `0312345678-001` |
| Địa chỉ | `:address` · `:address[ascii]` · `:city` · `:company` | `12 Lê Lợi, Phường Bến Nghé, TP. Hồ Chí Minh` |
| Chữ | `:words` / `:words_5` · `:sentence` · `:paragraph` · `:slug` · `:emoji_3` | |
| Mạng | `:url` · `:domain` · `:ip` = `:ip[v4]` · `:ip[v6]` / `[v6,upper]` · `:mac` / `[dash,upper]` · `:color` / `[rgb]` | `10.23.4.5` · `3f2a:...:09bc` |
| Bí mật test | `:password` / `:password_16` (có hoa, thường, số, ký tự đặc biệt) | |
| Thứ tự phần tử | `:index` (0, 1, 2...) · `:stt` (1, 2, 3...) — chỉ trong mẫu của `tạo JSON array ... gồm <n> phần tử` | `SP-:stt` → `SP-1`, `SP-2`... |
| Thời gian | xem mục dưới | |

Phần chữ dính sau độ dài được giữ: `:str_3abc` → `xYzabc`. Tên miền sinh ra luôn là `example.com` (dành riêng cho test), trừ khi chỉ định.

## Ngày giờ
`:date[<mốc>|<định dạng>]`, `:datetime[...]`, `:time[...]`, `:ts[...]` (epoch ms), `:birthday[<tuổi min>-<tuổi max>|<định dạng>]`.

| Viết | Nghĩa |
|---|---|
| `:date` | hôm nay `yyyy-MM-dd` |
| `:date[dd/MM/yyyy]` | chỉ định dạng (không bắt đầu bằng `+`/`-`/ngày) |
| `:date[+3d]` · `:date[-1m+2d]` · `:date[+1y\|dd/MM/yyyy]` | lệch: `y` năm, `m` tháng, `w` tuần, `d` ngày, `h` giờ, `min` phút, `s` giây — ghép được |
| `:date[-30d~+30d]` · `:date[2024-01-01~2024-12-31\|dd/MM/yyyy]` | ngẫu nhiên trong khoảng (đầu khoảng là mốc lệch hoặc ngày tuyệt đối) |
| `:datetime` | ISO UTC `2026-11-29T04:37:03.994Z`; `:datetime[+2h\|yyyy-MM-dd HH:mm]` |
| `:time` · `:time[HH:mm]` · `:time[hh:mm a]` | `14:07:09` · `14:07` · `02:07 PM` |
| `:ts` · `:datetime[epoch]` | epoch ms (number) · epoch giây |
| `:birthday[18-60\|dd/MM/yyyy]` | ngày sinh để tuổi trong khoảng |

Ký hiệu định dạng: `yyyy yy MM M dd d HH H hh h mm m ss s SSS a EEEE (Thứ Hai) EEE (T2) XXX (+07:00)`; chữ cố định đặt trong `'...'` (`yyyy-MM-dd'T'HH:mm`); preset `iso`, `epoch`, `epochms`. Giờ theo máy chạy test, trừ `iso`/`:datetime` (UTC).

## Cột `kiểu` (tạo JSON, `lưu ... kiểu`, `lưu các biến`)
| Kiểu | Giá trị nhận | Kết quả |
|---|---|---|
| trống / `auto` | bất kỳ | cả ô là một biến/token → giữ kiểu của nó (object, số...); còn lại → chuỗi |
| `string` · `number` · `boolean` · `null` | chữ, biến, token | đổi đúng kiểu, sai → lỗi |
| `json` · `object` · `array` | JSON viết sẵn (token trong giá trị chuỗi được thay, giữ kiểu), biến giữ JSON; trống → `{}` / `[]` | |
| `date` · `date\|<định dạng>` | ngày giờ dạng ISO, `yyyy-MM-dd[ HH:mm[:ss]]`, `dd/MM/yyyy[ HH:mm[:ss]]`, `dd-MM-yyyy`, `+3d`, `now`, biến, token, epoch ms | mặc định `yyyy-MM-dd` |
| `datetime` · `datetime\|dd/MM/yyyy HH:mm` | như trên | mặc định ISO UTC (`2026-11-29T01:00:00.000Z`) |
| `timestamp` · `epoch` | như trên | epoch ms · epoch giây (number) |
| `xoá` | — | xoá path (chỉ khi cập nhật JSON) |

Ngày giờ không có múi giờ hiểu theo giờ máy chạy test; ngày không tồn tại (`31/02/2026`) → lỗi.

## Điều kiện (`kiểm tra JSON`, `kiểm tra giá trị`, `kiểm tra các giá trị`) — một cột
Viết như biểu thức: `[all|any] [length|count] <phép> [giá trị]`, ghép bằng `and` / `or` (`and` ưu tiên hơn).

| Điều kiện | Ý nghĩa |
|---|---|
| `= 'abc'` · `= 5` · `!= 'OK'` · `= {"id": 1}` · `= ["a", "b"]` | bằng / khác (`==`, `<>` cũng được) |
| `> 1` · `>= 18` · `< 2027-01-01` · `<= :date` · `> 30/12/2026 10:00` | số hoặc ngày giờ (mọi dạng của cột `kiểu`) |
| `is null` · `not null` (`is not null`) | đúng là `null` / khác `null` |
| `is empty` · `not empty` | rỗng = `""`, `null`, `[]`, `{}` |
| `exists` · `not exists` | path có / không có trong JSON |
| `contains 'abc'` · `contains {"sku": "A1"}` · `not contains 'x'` | chuỗi chứa chuỗi; array chứa phần tử; object/array chứa **tập con** JSON |
| `starts with 'DH-'` · `ends with '₫'` · `matches '^[0-9]{10}$'` · `not matches ...` | chuỗi, regex |
| `in ('A', 'B')` · `in [1, 2]` · `not in ('X')` | thuộc danh sách |
| `is string` · `is integer` · `is not array` · `is date` · `is datetime` | kiểu: string, number, integer, boolean, null, array, object, date, datetime |
| `length = 10` · `length >= 2` | độ dài chuỗi / số phần tử array / số khoá object |
| `count = 2` | số phần tử khớp path (`$.items[*]`) |
| `all > 0` · `any = 'b'` · `all matches '^SP-'` | áp lên từng phần tử khớp path (`$.items[*].price`) |
| `> 0 and < 100` · `= 'A' or = 'B'` · `is integer and >= 1` | ghép điều kiện |

Giá trị so sánh:
- `'...'` hoặc `"..."` → **chuỗi**, so đúng kiểu: `= '5'` không khớp số 5, `= '007'` giữ số 0 đầu.
- Không nháy → đổi theo kiểu giá trị thực tế: thực tế là số thì `= 5` so như số, boolean thì `= true`, null thì `= null`.
- JSON `{...}` / `[...]`, biến `:SC_x`, `:SC_resp[$.id]`, token `:date` đều dùng được; token trong chuỗi nháy vẫn được thay.
- Từ khoá tiếng Việt vẫn nhận: `bằng`, `khác`, `chứa`, `khớp`, `thuộc`, `rỗng`, `tồn tại`, `kiểu`, `độ dài`, `số lượng`, `mọi`, `bất kỳ`, `không <phép>`, `và`, `hoặc`.

Path không tồn tại → mọi điều kiện (trừ `not exists`) đều không đạt. Bảng kiểm tra báo **tất cả** dòng không đạt một lần; điều kiện viết sai cũng được báo trong danh sách đó.

## Viết trong spec Gauge — bẫy đã kiểm
- **`\` bị Gauge bỏ** (cả trong tham số `"..."` và ô bảng; `\\.` vẫn thành `.`): regex viết không dùng `\` — `[0-9]` thay `\d`, `[.]` thay `\.`, `[ ]` thay `\s`.
- **`|` trong ô bảng** viết `\|`: `:date[+3d\|dd/MM/yyyy]`, `datetime\|dd/MM/yyyy`, `matches '(19\|20)'`. Trong tham số `"..."` viết `|` bình thường.
- Điều kiện trong tham số step dùng nháy đơn cho chuỗi: `* kiểm tra JSON ":SC_resp" tại "$.status" "= 'OK'"`.
- JSON dài: viết trong file và dùng tham số `<file:đường/dẫn.json>` thay cho chuỗi đầy `\"`.
- Lặp lại dữ liệu ngẫu nhiên của lần fail: lấy `FAKE_SEED=<số>` trong log đầu lượt chạy, chạy lại với biến môi trường đó.
