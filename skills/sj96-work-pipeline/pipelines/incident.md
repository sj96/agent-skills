# Pipeline: Sự cố

Dùng khi sự cố **đang hoặc vừa** xảy ra trên môi trường thật: người dùng bị ảnh hưởng, alert, mất/sai dữ liệu. Đầu ra là postmortem `report.md` — không sửa code trong pipeline này.

| Không dùng khi | Dùng |
|---|---|
| lỗi đã biết, không khẩn | Sửa lỗi |
| sửa gốc sau khi đã giảm nhẹ | Sửa lỗi (hotfix nếu gấp) — hạng mục riêng `bug-` từ Action items |
| dữ liệu bị sai cần sửa | Sửa dữ liệu — hạng mục riêng `data-` từ Action items |

Hồ sơ nhẹ (loại B): `docs/features/inc-<slug>/` (vd `inc-20261201-login-5xx`) — `analysis.md` mục 1–3 (`Pipeline: Sự cố`; mục 3 = ai đọc postmortem, đọc để quyết định gì), `report.md` (template `templates/report-incident.md`), `reviews/reviewer-done.md`; hạng mục trong `docs/work-plan.md`. Không acceptance, không `freeze`. Kiểm: `pipeline-check verify <feature> --stage report`.

| # | Bước | Làm gì | Ai |
|---|---|---|---|
| 1 | Tiếp nhận | Mức S1–S4, phạm vi ảnh hưởng ban đầu, mở hồ sơ; `analyst` thêm hạng mục vào `docs/work-plan.md` | điều phối viên |
| 2 | **Giảm nhẹ trước** | Đề xuất biện pháp nhanh nhất **đảo ngược được** (rollback bản trước, tắt flag, scale, chặn traffic xấu) kèm rủi ro → **checkpoint: user duyệt từng biện pháp** → điều phối viên thực hiện trên môi trường thật → ghi mục Giảm nhẹ (giờ, biện pháp, câu duyệt, kết quả đo được) | `analyst` đề xuất; điều phối viên chạy |
| 3 | Timeline | Thu thập log, alert, lịch sử deploy, thao tác — giờ có múi giờ, mỗi dòng có bằng chứng | `analyst` |
| 4 | Điều tra | Bảng giả thuyết → cách kiểm → kết quả; root cause **có bằng chứng** (dòng code, log, dữ liệu, commit); yếu tố góp phần (thiếu test/alert/review); giả thuyết bị loại cũng ghi | `analyst` |
| 5 | Postmortem | `report.md`: Tóm tắt, Ảnh hưởng (số liệu), Timeline, Root cause, Giảm nhẹ, Action items (bảng có cột `Hạng mục`, mỗi dòng có phụ trách + hạn). **Không đổ lỗi cá nhân** — mô tả hệ thống/quy trình đã để lỗi xảy ra | `analyst` (Timeline, Root cause) → `implementer` (phần postmortem còn lại) |
| 6 | Chuyển việc | Sửa gốc → hạng mục pipeline Sửa lỗi; dữ liệu sai → Sửa dữ liệu; nợ kỹ thuật → mục "Debt:" trong báo cáo (điều phối viên ghi `docs/debt.md`); lesson dùng lại được → `sj96-shared-knowledge` | `analyst`, điều phối viên |
| 7 | Cổng | `reviewer-done` ĐẠT (mới hơn `report.md`) → `verify --stage report` → **checkpoint**: user đọc root cause + action items — **phiên mới**, không gộp với điều tra | `reviewer`, điều phối viên |

Không làm: sửa code/dữ liệu/cấu hình trên môi trường thật ngoài biện pháp giảm nhẹ đã duyệt; điều tra trước khi giảm nhẹ khi người dùng còn đang bị ảnh hưởng; kết luận root cause không có bằng chứng; đổ lỗi cho người; đóng sự cố khi Action items chưa có phụ trách + hạn.

**Review:** `reviewer-done` (soát report trả lời được câu hỏi của người đọc mục 3, mọi khẳng định có bằng chứng, Action items đủ). Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Sự cố của bảng "Pipeline báo cáo (loại B)".
