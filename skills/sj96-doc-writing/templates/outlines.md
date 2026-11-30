# Khung tài liệu theo loại

Chỉ đọc mục của loại đang viết. Mọi tài liệu mở đầu bằng:

```markdown
# <Tiêu đề>
> Dành cho: <người đọc> — để <việc họ cần làm/quyết định sau khi đọc>
> Version: <v1> · Cập nhật: <YYYY-MM-DD> · Người viết: <...> · Nguồn: <Jira / analysis.md / ...>
```

---

## 1. Đặc tả tính năng (PO / dev / QA)
1. **Tóm tắt** — 3–5 dòng: tính năng gì, cho ai, giải quyết vấn đề gì
2. **Mục tiêu & chỉ số thành công**
3. **Phạm vi** — trong / ngoài phạm vi (bảng)
4. **Luồng nghiệp vụ** — sơ đồ + các bước; luồng phụ, ngoại lệ
5. **Quy tắc nghiệp vụ** — bảng `BR-<n>` | quy tắc | ví dụ | nguồn
6. **Màn hình & trạng thái** — từng màn: mục đích, thành phần, trạng thái (rỗng / đang tải / lỗi / thành công), copy text, link Figma
7. **Dữ liệu & tích hợp** — field, nguồn, API liên quan
8. **Câu hỏi mở / quyết định cần duyệt** — bảng có người quyết và hạn

> Với feature đang làm theo `sj96-work-pipeline`, `analysis.md` là bản phân tích nội bộ; đặc tả này là bản viết lại cho người đọc ngoài (PO, team khác).

## 2. Design doc (dev, reviewer kỹ thuật)
1. **Bối cảnh** — vấn đề, hiện trạng, ràng buộc
2. **Mục tiêu / Không phải mục tiêu**
3. **Thiết kế đề xuất** — sơ đồ thành phần, luồng dữ liệu, contract/API, data model, thay đổi với hệ thống hiện có (bảng ảnh hưởng)
4. **Phương án đã cân nhắc** — bảng: phương án | ưu | nhược | lý do không chọn
5. **Rủi ro & giảm thiểu** — bảng có mức S1–S4
6. **Triển khai** — các bước, feature flag, migration, **rollback**
7. **Theo dõi sau release** — metric, log, cảnh báo
8. **Câu hỏi mở**

## 3. ADR — `docs/adr/NNNN-<slug>.md`
1. **Trạng thái** — Proposed | Accepted | Superseded by ADR-xxxx
2. **Bối cảnh** — vì sao phải quyết định
3. **Quyết định** — 1–3 câu, khẳng định
4. **Hệ quả** — tốt, xấu, việc phải làm theo
5. **Phương án khác đã xem** — ngắn

## 4. Runbook / hướng dẫn setup (người vận hành, dev mới)
1. **Khi nào dùng** — triệu chứng / tình huống
2. **Điều kiện trước** — quyền, công cụ (kèm phiên bản), truy cập
3. **Các bước** — đánh số; mỗi bước: lệnh/thao tác + **kết quả mong đợi**
4. **Kiểm tra đã xong**
5. **Khi lỗi** — bảng: hiện tượng | nguyên nhân thường gặp | cách xử lý | báo ai
6. **Hoàn tác** (nếu thao tác thay đổi hệ thống)

## 5. Báo cáo test (QA lead, PO, quản lý)
1. **Kết luận & khuyến nghị** — go / no-go / go có điều kiện, lý do (đầu tiên)
2. **Số liệu** — bảng: tổng scenario, PASS, FAIL, BLOCKED, theo severity s1/s2/s3 × area a1–a4
3. **Lỗi còn mở theo mức** — bảng S1–S4, link Jira
4. **Rủi ro còn lại** — phần chưa test được, lý do
5. **Phạm vi & môi trường đã test** — build, thiết bị, dữ liệu
6. **Bằng chứng** — link báo cáo, trace, `tasks.md`

## 6. Postmortem (team, quản lý)
1. **Tóm tắt** — chuyện gì, tác động, đã khắc phục chưa (3–5 dòng)
2. **Tác động** — người dùng/giao dịch bị ảnh hưởng, thời gian, số liệu
3. **Timeline** — bảng `HH:mm` | sự kiện | ai (theo vai trò)
4. **Nguyên nhân gốc** — có bằng chứng; các yếu tố góp phần
5. **Khắc phục đã làm**
6. **Hành động phòng ngừa** — bảng: hành động | người phụ trách | hạn | ticket
7. **Bài học** — dùng lại được → `sj96-shared-knowledge`
> Không đổ lỗi cá nhân — mô tả hệ thống/quy trình đã để lỗi xảy ra.

## 7. Báo cáo tiến độ (quản lý, PO)
1. **Trạng thái chung** — đúng tiến độ / chậm / có rủi ro (1 dòng + lý do)
2. **Đã xong** · **Đang làm** · **Kế tiếp** — bảng ngắn, có link
3. **Vướng mắc / cần hỗ trợ** — ai cần làm gì, hạn
4. **Rủi ro** — mức S1–S4, kế hoạch xử lý

## 8. Hướng dẫn người dùng (người dùng cuối, team nghiệp vụ)
Theo **tác vụ** người dùng muốn làm, không theo cấu trúc phần mềm:
1. **Tác vụ** — "Cách <làm việc X>": mục đích 1 câu → điều kiện → các bước đánh số (kèm ảnh màn hình khi cần) → kết quả
2. **Câu hỏi thường gặp / lỗi thường gặp** — bảng: hiện tượng | cách xử lý

## 9. SOP — quy trình (team)
1. **Mục đích & phạm vi**
2. **Khi nào áp dụng** — sự kiện kích hoạt
3. **Vai trò** — bảng: vai trò | trách nhiệm
4. **Các bước** — đánh số, mỗi bước: ai làm, làm gì, đầu ra, thời hạn
5. **Kiểm tra / tiêu chí hoàn thành**
6. **Ngoại lệ** — khi nào và xin ai phê duyệt
