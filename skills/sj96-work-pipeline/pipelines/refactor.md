# Pipeline: Refactor

Dùng khi đổi cấu trúc code, tách/gộp module, nâng cấp cấu trúc thư mục (`WARN scale:`) — **không đổi hành vi**. Nâng phiên bản dependency/framework/công cụ hoặc vá CVE → pipeline Nâng cấp (`dependency-upgrade.md`). Muốn đổi hành vi cùng lúc → tách thành Feature riêng.
Tài liệu: `docs/features/refactor-<slug>/` — cùng bộ file, cùng `pipeline-check` như Feature.

| # | Bước | Khác Feature ở đâu |
|---|---|---|
| 1 | Phân tích | Người dùng (mục 3): người dùng cuối — trải nghiệm **không đổi**: 3.3 và 3.4 giống nhau từng thao tác (đó là danh sách hành trình regression phải giữ nguyên); dev/vận hành — họ được gì (build nhanh hơn, dễ sửa hơn: số đo). Mục tiêu đo được (vd: "bỏ import vòng giữa `wallet` và `payment`", "tách `payment` thành module riêng"); mục 6.0 đọc code base của vùng refactor (phiên bản, điểm vào, test hiện có); 6.1–6.3 Hiện tại → Theo yêu cầu: cái gì đổi, cái gì phải giữ; mục "Hiện trạng" bắt buộc cho vùng bị đụng |
| 2 | Output | Hành vi giữ nguyên là tiêu chí số 1 |
| 3 | Cấu trúc + ảnh hưởng | Bảng ảnh hưởng đầy đủ — refactor là thay đổi lên thứ có sẵn ở mọi dòng; **mức độ ảnh hưởng hệ thống** (mục 7, 7 khía cạnh + mức tổng — script bắt buộc); mức Cao trở lên: acceptance thêm scenario thử rollback + regression từng consumer, biện pháp (flag, làm từng bước, theo dõi) thành task; Nghiêm trọng: user duyệt riêng |
| 4 | Acceptance 🔒 | Scenario = **regression**: mỗi luồng/phụ thuộc trong bảng ảnh hưởng chứng minh hành vi không đổi + toàn bộ test có sẵn của vùng đó PASS trước **và** sau. Vùng chưa có test → viết test cho hành vi hiện tại **trước** khi refactor |
| 5 | Break task | Bước nhỏ, mỗi task để project build + test PASS (không có trạng thái "gãy giữa chừng"); task chuyển chỗ dùng đứng trước task xoá cái cũ |
| — | **Checkpoint** | Kế hoạch + acceptance → user xác nhận → `freeze` |
| 6–8 | Triển khai, kiểm thử, release | Như Feature; `CHANGELOG.md` mục `### Changed` ghi rõ "không đổi hành vi" |

Không làm: sửa test/scenario để hợp với cấu trúc mới khi hành vi đổi — hành vi đổi nghĩa là refactor sai.

**Review và kế hoạch tổng:** `analysis.md` mục 2 ghi `Pipeline: Refactor`; mục 6.4 bắt buộc — refactor chính là chỗ đưa kiến trúc về **Phù hợp** cho thay đổi sắp tới (ghi feature đang chờ trong `docs/work-plan.md`). Trước checkpoint: `reviewer` · lăng kính `solution-architect`, `tech-lead`, `qc-manager` (+ `technical-consultant` khi đổi công nghệ/mức Cao) rồi `reviewer-plan`; trước khi báo xong: `reviewer-done`.

**Giao việc cho agent** (ai làm bước nào, việc nào chạy song song): [orchestration.md](../orchestration.md), hàng Refactor của bảng "Giao việc theo pipeline".
