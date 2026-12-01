# Pipeline: Phân tích

Dùng khi output chỉ là **phân tích requirement** — để PO quyết định, ước lượng, hoặc giao cho team khác — chưa cam kết triển khai.

| Không dùng khi | Dùng |
|---|---|
| sẽ triển khai ngay | Feature — phân tích là bước 1–2 của Feature, không mở hồ sơ `req-` riêng |
| câu hỏi kỹ thuật, so sánh phương án | Spike |
| chia epic thành hạng mục + ước lượng | Lập kế hoạch |
| tài liệu đặc tả cho người đọc cụ thể (đăng Confluence...) | Tài liệu |

Hồ sơ (loại B): `docs/features/req-<slug>/` — `analysis.md` **đầy đủ mục 1–13** như Feature (`Pipeline: Phân tích`), `reviews/reviewer-done.md`; hạng mục trong `docs/work-plan.md`. Không cần `report.md`, không acceptance, không `freeze`. Kiểm: `pipeline-check verify <feature> --stage report` (kiểm analysis như phần analysis của `--stage plan`).

| # | Bước | Làm gì | Ai |
|---|---|---|---|
| 1 | Tiếp nhận | Nguồn (Jira, Figma, file, mô tả) + người đọc phân tích (mục 3: ai, quyết định gì) | điều phối viên |
| 2 | Phân tích | `analysis.md` theo `steps/1-2-phan-tich.md` + phần ảnh hưởng của `steps/3-cau-truc-base.md`: người dùng 3.1–3.5 (quan sát thật), luồng, R gắn U, 6.0–6.3 từ code base, bảng ảnh hưởng, output đạt được | `analyst` ∥ `ui-ux-engineer` (khi đổi UI) ∥ `technical-consultant` (công nghệ mới) |
| 3 | Kiến trúc | Mục 6.4 (Feature/Refactor bắt buộc; ở đây: bắt buộc khi yêu cầu chạm kiến trúc, còn lại `Không áp dụng — <lý do>`) | `solution-architect` |
| 4 | Câu hỏi | Mục 12 → **checkpoint**: user trả lời (mỗi câu 2–4 phương án, khuyến nghị đứng đầu) | điều phối viên |
| 5 | Cổng | `reviewer-done` ĐẠT (chuỗi mục tiêu → U → R → output, không giả định) → `verify --stage report` | `reviewer` |
| 6 | Bàn giao | User quyết triển khai → `planner` thêm hạng mục Feature; `analysis.md` này là nguồn của bước 1 | `planner` |

Không làm: viết acceptance, tasks, code; ghi giả định chưa xác nhận; tự chọn thay user ở câu hỏi mở.

**Review:** `reviewer-done`; khuyến nghị `solution-architect` khi 6.4 có kết luận khác `Phù hợp`. Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Phân tích của bảng "Pipeline báo cáo (loại B)".
