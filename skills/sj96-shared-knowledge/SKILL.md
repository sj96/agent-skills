---
name: sj96-shared-knowledge
description: Bài học (lesson) rút ra từ lỗi đã gặp — dùng chung mọi project (công cụ, framework, quy trình, Jira/Figma, ARTEMIS, API testing...) và theo từng project. Tra index trước khi phân tích, thiết kế, sửa lỗi; ghi lesson mới khi release. Chỉ đọc phần khớp, không đọc toàn bộ.
license: MIT
---

# Shared Knowledge

Knowledge phải **rẻ khi đọc**: agent chỉ tốn token cho bài học thật sự liên quan task đang làm.

## Cấu trúc

```
sj96-shared-knowledge/                     docs/knowledge/          (trong từng project)
├── index.md      ← 1 dòng/lesson     ├── index.md
└── lessons/                          └── lessons/
    └── S<n>-<slug>.md ← chi tiết         └── L<n>-<slug>.md
```

| Cấp | Vị trí | ID | Chứa |
|---|---|---|---|
| Dùng chung | thư mục skill này | `S<n>` | Đúng ở mọi project: hành vi công cụ/thư viện/framework, ARTEMIS/ADB, quy trình, pattern test, lỗi tư duy thiết kế chung |
| Theo project | `docs/knowledge/` của project | `L<n>` | Gắn codebase/nghiệp vụ cụ thể: module, API nội bộ, data model, convention riêng |

Phân loại: bỏ tên module/feature đi mà bài học vẫn đúng → dùng chung; ngược lại → theo project. Không ghi trùng hai nơi.

Template: [`templates/index.md`](templates/index.md), [`templates/lesson.md`](templates/lesson.md).

## Đọc — 3 tầng, dừng sớm nhất có thể

1. **Grep index theo tag/từ khoá** của task (vd: `#artemis`, `#payment`, triệu chứng lỗi). Index ≤ 60 dòng thì đọc thẳng cả file cũng được.
2. **Dòng index đã đủ** (có quy tắc + dấu hiệu) → áp dụng luôn, không mở file chi tiết.
3. **Chỉ mở `lessons/<id>.md`** khi cần nguyên nhân/cách phòng chi tiết: đang sửa lỗi khớp dấu hiệu, hoặc đang thiết kế đúng vùng bài học nói tới.

Thời điểm đọc — chỉ hai loại, không tra ngoài hai loại này:
- **Bước Phân tích** (1 lần cho cả task): grep theo tag của task, ghi các lesson khớp vào mục "Lesson áp dụng" của `analysis.md`. Mọi bước sau (cấu trúc base, error guessing khi viết scenario, break task) đọc từ `analysis.md`, không tra lại index. Pipeline không có `analysis.md` (thiết kế test, spike) → tra 1 lần ở bước đầu.
- **Khi gặp lỗi mới** (trước lần sửa đầu): grep index theo từ khoá triệu chứng — 1 lần **cho mỗi lỗi khác nhau**. Không tra lại cho cùng một lỗi.

Không đọc thư mục `lessons/` bằng cách liệt kê/đọc hàng loạt. Không đọc lesson `obsolete`/`graduated` (chúng không có trong index).

## Ghi — chỉ khi đáng, và ngắn

Ở bước Release, với mỗi entry "Lịch sử lỗi & rà soát" trong `tasks.md`:

1. **Có đáng thành lesson?** Chỉ khi dùng lại được cho task khác **và** không hiển nhiên. Lỗi gõ nhầm, lỗi một lần → không.
2. **Đã có lesson tương tự?** Grep index → có thì cập nhật file cũ (thêm nguồn, tăng `Gặp`, sửa index), **không tạo mới**.
3. **Tạo mới:** file chi tiết ≤ 15 dòng + đúng 1 dòng index. Dòng index phải tự đủ dùng: quy tắc + dấu hiệu.
4. Tag chỉ lấy từ "Tag vocabulary" ở đầu index; cần tag mới thì thêm vào vocabulary trước. Tag thống nhất thì grep mới trúng.

## Giữ index gọn

- **Graduate:** lesson `Gặp ≥ 3` lần → chuyển thành quy tắc trong `SKILL.md` của skill liên quan (vd: `sj96-work-pipeline`, skill mobile/test), đánh `graduated → <skill>` trong file chi tiết, **xoá khỏi index**. Bài học đã nằm trong skill thì không cần tra nữa.
- **Obsolete:** lesson sai/hết hiệu lực → ghi lý do trong file chi tiết, xoá khỏi index. Không xoá file (giữ lịch sử).
- **Gộp:** index vượt 60 dòng → gộp lesson cùng chủ đề thành một, graduate những bài hay gặp, báo user kết quả.
