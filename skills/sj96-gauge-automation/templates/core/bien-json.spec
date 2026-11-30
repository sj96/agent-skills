# Thư viện step: biến, dữ liệu ngẫu nhiên, JSON

Đặt tại specs/he-thong/thu-vien-step/bien-json.spec — spec tự kiểm của thư viện core
(tests/core_*.ts, support/core). Chạy lại mỗi khi chép bản core mới vào project; đồng thời là ví dụ cách viết.
Regex trong spec không dùng dấu gạch ngược (Gauge bỏ đi): viết [0-9], [.]; dấu gạch đứng trong ô bảng viết có gạch ngược phía trước.
Biến cấp suite/spec chỉ ghi ở context step (dưới đây, chạy trước mỗi scenario) — scenario nào cũng chạy riêng được.

Tags: core, thu-vien-step

* lưu ":ST_moi_truong" bằng "staging"
* lưu ":SP_ma_don" bằng "DH-:num_6"

## biến ở ba cấp giữ đúng giá trị và kiểu
Tags: ts-01, s2, a3

* lưu ":sc_So_Tien" bằng "150000" kiểu "number"
* lưu các biến

   |biến     |giá trị    |kiểu  |
   |---------|-----------|------|
   |:SC_sdt  |0912345678 |      |
   |:SC_phi  |1.50       |number|
   |:SC_ma   |:SC_sdt-01 |      |

* kiểm tra các giá trị

   |giá trị         |điều kiện                   |
   |----------------|----------------------------|
   |:SC_so_tien     |>= 100000 and is integer    |
   |:SP_ma_don      |matches '^DH-[1-9][0-9]{5}$'|
   |:st_MOI_TRUONG  |= 'staging'                 |
   |:SC_sdt         |length = 10                 |
   |:SC_sdt         |= '0912345678'              |
   |:SC_phi         |= 1.5                       |
   |:SC_ma          |= '0912345678-01'           |

## biến cấp scenario không sang scenario khác, biến cấp spec và suite có sẵn từ context
Tags: ts-02, s2, a3

* kiểm tra biến ":SC_so_tien" chưa có giá trị
* kiểm tra giá trị ":SP_ma_don" "starts with 'DH-'"
* kiểm tra giá trị "môi trường :ST_moi_truong" "= 'môi trường staging'"

## dữ liệu ngẫu nhiên đúng định dạng
Tags: ts-03, s2, a3

* tạo JSON object ":SC_khach"

   |json path    |kiểu   |giá trị          |
   |-------------|-------|-----------------|
   |$.ten        |       |:str_9           |
   |$.ma         |       |:num_10          |
   |$.ma_thuong  |       |:str[a-z]_5      |
   |$.tuoi       |       |:int[18-60]      |
   |$.so_du      |       |:dec[1000-5000]_2|
   |$.email      |       |:email           |
   |$.sdt        |       |:phone           |
   |$.ip         |       |:ip              |
   |$.ip6        |       |:ip[v6]          |
   |$.vip        |boolean|true             |
   |$.the[0].loai|       |VISA             |
   |$.the[1].loai|       |MASTER           |

* kiểm tra JSON ":SC_khach"

   |json path      |điều kiện                                    |
   |---------------|---------------------------------------------|
   |$.ten          |length = 9 and matches '^[A-Za-z0-9]+$'      |
   |$.ma           |matches '^[1-9][0-9]{9}$'                    |
   |$.ma_thuong    |matches '^[a-z]{5}$'                         |
   |$.tuoi         |is integer and >= 18 and <= 60               |
   |$.so_du        |is number                                    |
   |$.email        |matches '^qa[.][a-z0-9]{10}@example[.]com$'  |
   |$.sdt          |matches '^0[35789][0-9]{8}$'                 |
   |$.ip           |matches '^[0-9]+[.][0-9]+[.][0-9]+[.][0-9]+$'|
   |$.ip6          |matches '^([0-9a-f]{4}:){7}[0-9a-f]{4}$'     |
   |$.vip          |= true                                       |
   |$.the          |length = 2                                   |
   |$.the[*].loai  |all in ('VISA', 'MASTER')                    |
   |$.the[*].loai  |count = 2                                    |
   |$.khong_co     |not exists                                   |

## định dạng ngày giờ, định danh và dữ liệu Việt Nam
Tags: ts-06, s2, a3

* tạo JSON object ":SC_ho_so"

   |json path      |giá trị                          |
   |---------------|---------------------------------|
   |$.ngay_vn      |:date[dd/MM/yyyy]                |
   |$.han          |:date[+1m-1d\|yyyy-MM-dd]        |
   |$.lich_hen     |:date[+1d~+30d\|dd/MM/yyyy HH:mm]|
   |$.gio          |:time[HH:mm]                     |
   |$.tao_luc      |:datetime                        |
   |$.ngay_sinh    |:birthday[18-60\|dd/MM/yyyy]     |
   |$.id           |:uuid[v7]                        |
   |$.ma_don       |:ulid                            |
   |$.ten_khong_dau|:name[ascii,upper]               |
   |$.sdt_quoc_te  |:phone[+84]                      |
   |$.cccd         |:cccd                            |
   |$.mst          |:mst                             |
   |$.the          |:card[visa,space]                |
   |$.so_tien      |:amount[10000-500000\|vnd]       |
   |$.kenh         |:pick[app, web, pos]             |

* kiểm tra JSON ":SC_ho_so"

   |json path      |điều kiện                                                     |
   |---------------|--------------------------------------------------------------|
   |$.ngay_vn      |is date                                                       |
   |$.han          |> :date                                                       |
   |$.lich_hen     |is datetime and > :datetime                                   |
   |$.gio          |matches '^[0-9]{2}:[0-9]{2}$'                                 |
   |$.tao_luc      |is datetime and <= :datetime[+1min]                           |
   |$.ngay_sinh    |is date and < :date[-18y]                                     |
   |$.id           |matches '^[0-9a-f]{8}-[0-9a-f]{4}-7'                          |
   |$.ma_don       |length = 26                                                   |
   |$.ten_khong_dau|matches '^[A-Z ]+$'                                           |
   |$.sdt_quoc_te  |starts with '+84'                                             |
   |$.cccd         |matches '^[0-9]{12}$'                                         |
   |$.mst          |matches '^[0-9]{10}$'                                         |
   |$.the          |matches '^4[0-9]{3} [0-9]{4} [0-9]{4} [0-9]{4}$'              |
   |$.so_tien      |ends with '₫'                                                 |
   |$.kenh         |in ('app', 'web', 'pos')                                      |

## kiểu ngày giờ đổi định dạng khi tạo JSON
Tags: ts-07, s2, a3

* lưu ":SC_han" bằng "2026-12-31 23:59"
* tạo JSON object ":SC_don"

   |json path     |kiểu                     |giá trị         |
   |--------------|-------------------------|----------------|
   |$.ngay        |date                     |31/12/2026      |
   |$.het_han     |datetime\|dd/MM/yyyy HH:mm|:SC_han        |
   |$.het_han_iso |datetime                 |2026-12-31T16:59:00Z|
   |$.ts          |timestamp                |2026-12-31T16:59:00Z|
   |$.tao_luc     |datetime\|yyyy-MM-dd     |now             |

* kiểm tra JSON ":SC_don"

   |json path    |điều kiện                        |
   |-------------|---------------------------------|
   |$.ngay       |= '2026-12-31'                   |
   |$.het_han    |= '31/12/2026 23:59'             |
   |$.het_han_iso|= '2026-12-31T16:59:00.000Z'     |
   |$.ts         |= 1798736340000 and is integer   |
   |$.tao_luc    |= :date                          |
   |$.het_han    |> 30/12/2026 and < 2027-01-01    |

## tạo JSON lấy giá trị từ biến
Tags: ts-08, s2, a3

* tạo JSON ":SC_phan_hoi" bằng "{\"data\": {\"id\": 101, \"khach\": {\"ten\": \"An\"}, \"items\": [{\"sku\": \"A1\"}, {\"sku\": \"B2\"}]}}"
* lưu ":SC_so_luong" bằng "3" kiểu "number"
* tạo JSON object ":SC_yeu_cau"

   |json path       |giá trị                          |
   |----------------|---------------------------------|
   |$.ma_don        |:SC_phan_hoi[$.data.id]          |
   |$.khach         |:SC_phan_hoi[$.data.khach]       |
   |$.skus          |:SC_phan_hoi[$.data.items[*].sku]|
   |$.so_luong      |:SC_so_luong                     |
   |$.ghi_chu       |Đơn :SC_phan_hoi[$.data.id] gồm :SC_so_luong món|
   |$.ban_sao       |:SC_phan_hoi                     |

* kiểm tra JSON ":SC_yeu_cau"

   |json path           |điều kiện                    |
   |--------------------|-----------------------------|
   |$.ma_don            |= 101 and is integer         |
   |$.khach             |= {"ten": "An"}              |
   |$.skus              |= ["A1", "B2"]               |
   |$.so_luong          |is number                    |
   |$.ghi_chu           |= 'Đơn 101 gồm 3 món'        |
   |$.ban_sao.data.items|length = 2                   |

## tạo JSON array nhiều phần tử theo mẫu
Tags: ts-09, s2, a3

* tạo JSON array ":SC_san_pham" gồm "5" phần tử theo mẫu

   |json path |kiểu  |giá trị            |
   |----------|------|-------------------|
   |$.stt     |      |:stt               |
   |$.ma      |      |SP-:index          |
   |$.id      |      |:uuid              |
   |$.gia     |      |:amount[1000-90000]|
   |$.ten     |      |:words_2           |
   |$.con_hang|boolean|true              |

* tạo JSON array ":SC_ma_so" gồm ":int[3-3]" phần tử theo mẫu JSON "{\"id\": \":stt\", \"code\": \"C:num_4\"}"
* kiểm tra JSON ":SC_san_pham"

   |json path          |điều kiện                  |
   |-------------------|---------------------------|
   |$                  |length = 5                 |
   |$[0].stt           |= 1                        |
   |$[4].stt           |= 5                        |
   |$[4].ma            |= 'SP-4'                   |
   |$[*].gia           |all >= 1000 and all <= 90000|
   |$[*].con_hang      |all = true                 |
   |$[*].id            |all matches '^[0-9a-f-]{36}$'|

* kiểm tra JSON ":SC_ma_so"

   |json path |điều kiện                    |
   |----------|-----------------------------|
   |$         |length = 3                   |
   |$[*].id   |all is integer               |
   |$[2].id   |= 3                          |
   |$[*].code |all matches '^C[1-9][0-9]{3}$'|

## trích xuất, cập nhật và kiểm tra JSON lồng nhau
Tags: ts-04, s2, a3

* tạo JSON ":SC_phan_hoi" bằng "{\"status\": \"OK\", \"data\": {\"id\": 101, \"note\": null, \"items\": [{\"sku\": \"A1\", \"gia\": 50000}, {\"sku\": \"B2\", \"gia\": 0}]}}"
* lấy "$.data.id" từ JSON ":SC_phan_hoi" lưu vào ":SC_id"
* lấy các giá trị từ JSON ":SC_phan_hoi"

   |json path          |biến      |
   |-------------------|----------|
   |$.data.items[*].sku|:SC_skus  |
   |$.status           |:SC_status|

* kiểm tra các giá trị

   |giá trị    |điều kiện                  |
   |-----------|---------------------------|
   |:SC_id     |= 101 and is integer       |
   |:SC_skus   |contains 'B2'              |
   |:SC_status |in ('OK', 'PENDING')       |

* cập nhật JSON ":SC_phan_hoi"

   |json path       |kiểu  |giá trị|
   |----------------|------|-------|
   |$.status        |      |DONE   |
   |$.data.items[1] |xoá   |       |
   |$.data.tong     |number|50000  |
   |$.data.ghi_chu  |null  |       |

* xoá "$.data.ghi_chu" khỏi JSON ":SC_phan_hoi"
* cập nhật JSON ":SC_phan_hoi" tại "$.data.nguoi_tao" bằng ":name"
* kiểm tra JSON ":SC_phan_hoi"

   |json path                      |điều kiện                     |
   |-------------------------------|------------------------------|
   |$.status                       |= 'DONE' and != 'OK'          |
   |$.data.items                   |length = 1                    |
   |$.data.items                   |contains {"sku": "A1"}        |
   |$.data                         |contains {"id": ":SC_id"}     |
   |$.data.items[?(@.gia > 0)].sku |contains 'A1'                 |
   |$.data.note                    |is null                       |
   |$.data.id                      |not null                      |
   |$.data.ghi_chu                 |not exists                    |
   |$.data.tong                    |is number                     |
   |$.data.nguoi_tao               |not empty                     |

* kiểm tra JSON ":SC_phan_hoi" tại "$.data.items[0].gia" "> 0"

## tạo JSON array và kiểm tra từng phần tử
Tags: ts-05, s2, a3

* tạo JSON array ":SC_ds"

   |json path |kiểu  |giá trị    |
   |----------|------|-----------|
   |$[0].id   |number|1          |
   |$[1].id   |number|2          |
   |$[1].tags |array |["a", "b"] |

* kiểm tra JSON ":SC_ds"

   |json path |điều kiện        |
   |----------|-----------------|
   |$         |is array         |
   |$         |length >= 2      |
   |$[*].id   |all > 0          |
   |$[*].id   |any = 2          |
   |$[1].tags |= ["a", "b"]     |
   |$[0].tags |not exists       |
   |$[0]      |not empty        |
