# Pipeline: Release

Dùng khi phát hành một phiên bản gom **các hạng mục đã xong** lên môi trường thật: chốt phạm vi, regression tổng, go/no-go, triển khai từng môi trường, theo dõi, rollback.

| Không dùng khi | Dùng |
|---|---|
| bước 8 của từng hồ sơ (CHANGELOG, sổ nợ, `cleanup`, lesson) | bước 8 trong pipeline của hồ sơ đó |
| thay đổi hạ tầng | Hạ tầng |
| chạy bộ test trên một build, chưa phát hành | Kiểm thử |

Hồ sơ nhẹ (loại B): `docs/features/rel-<slug>/` (vd `rel-2.4.0`) — `analysis.md` mục 1–3 (`Pipeline: Release`; mục 3 = ai quyết go/no-go, ai vận hành), `report.md` (template `templates/report-release.md`), `prod-runs.md` (template `templates/prod-runs.md`), `reviews/reviewer-done.md`; hạng mục trong `docs/work-plan.md`. Không acceptance, không `freeze`. Kiểm: `pipeline-check verify <feature> --stage report` (kiểm cả `prod-runs.md`).

| # | Bước | Làm gì | Ai |
|---|---|---|---|
| 1 | Chốt phạm vi | Từ `docs/work-plan.md`: chỉ hạng mục `Xong` (`verify --stage done` PASS); hạng mục chưa xong không vào → **checkpoint**: user xác nhận phạm vi | `analyst` |
| 2 | Build ứng viên | Một build/commit cố định cho cả release (tag/push chỉ khi user yêu cầu) | điều phối viên |
| 3 | Regression tổng | Toàn bộ unit + lint + Gauge regression (tối thiểu mọi `s1`–`s2`, mọi area) trên **đúng build ứng viên**, Gauge 3 lần, báo cáo JSON → mục Regression. FAIL → hạng mục Sửa lỗi, build mới, chạy lại toàn bộ | `verifier` (+ `qc-engineer`) |
| 4 | Release notes | Phạm vi + thay đổi với người dùng → mục Phạm vi của `report.md`; điều phối viên chép vào `CHANGELOG.md` gốc | `implementer` |
| 5 | **Go/No-go** | Điều phối viên trình Regression + rủi ro còn lại + đề xuất → **checkpoint: user quyết** → ghi nguyên văn | user |
| 6 | Triển khai | Từng môi trường theo thứ tự (staging → prod, canary nếu có); **mỗi lần chạy trên môi trường thật: user duyệt lần đó → điều phối viên chạy → smoke → một dòng `prod-runs.md`** | điều phối viên |
| 7 | Theo dõi | Chỉ số + ngưỡng + thời lượng (từ analysis/user); vượt ngưỡng → đề xuất rollback → user duyệt → điều phối viên chạy → một dòng `prod-runs.md` | điều phối viên |
| 8 | Đóng | `reviewer-done` ĐẠT → `verify --stage report`; `analyst` cập nhật hạng mục đã release trong `docs/work-plan.md`; lesson nếu có | `reviewer`, `analyst` |

**Chạy trên môi trường thật:** chỉ **điều phối viên** chạy lệnh trên môi trường thật và ghi `prod-runs.md`, ngay sau khi user duyệt **từng lần**. Agent không ghi `prod-runs.md` (hook chặn).

Không làm: thêm hạng mục chưa `Xong` vào phút cuối; triển khai build khác build đã regression; triển khai khi chưa có go của user; bỏ smoke sau mỗi môi trường; rollback khi chưa có câu duyệt.

**Review:** `reviewer-done` (phạm vi khớp work-plan, regression có bằng chứng thật, mỗi lần chạy thật có câu duyệt + đối soát). Hạng mục có trong `docs/work-plan.md`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Release của bảng "Pipeline báo cáo (loại B)".
