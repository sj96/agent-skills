# Kế hoạch waves song song — Phân tích

> Trạng thái: Đã xác nhận · Nguồn: user (điều phối viên, 2026-12-07) sau W3 `agent-consolidation`
> Pipeline: Feature · Tính năng: parallel-waves-planning

## 1. Mục tiêu
- **Bài toán:** `pipeline-check waves` đã xếp đợt và in `Giao ngay:`, nhưng `tasks.md` không bắt buộc ghi snapshot → kế hoạch và điều phối thực tế thường chạy tuần tự dù Output đã tách file.
- **Thành công khi:** analyst luôn có artifact đợt ∥ trước checkpoint 2; `verify --stage plan` đối chiếu snapshot với `waves`; điều phối viên có mẫu giao batch implementer.

## 2. Phạm vi
- **Pipeline:** Feature
- **Tính năng:** parallel-waves-planning
- **Đổi UI/UX:** Không
- **Công nghệ mới:** Không
- **In scope:** template `task-breakdown.md`, bước 5, `orchestration.md`, tech-lead T4, `check_waves_snapshot` (sh+ps1), conformance, `reference/pipeline-check.md`, hồ sơ ví dụ W3.
- **Out scope:** đổi thuật toán `WAVES`; bắt buộc format plan Cursor `.cursor/plans/`.

## 3. Góc nhìn người dùng

### 3.1 Người dùng
| Vai trò | Bối cảnh | Mục tiêu | Thiết bị |
|---|---|---|---|
| Điều phối viên | Sau freeze, đọc `tasks.md` + `next`/`waves` | Spawn nhiều `implementer` cùng lượt an toàn | Cursor / Claude Code |
| Analyst | Bước 5 break task | Ghi đợt ∥ có bằng chứng máy | Như trên |
| Tech-lead | Review kế hoạch | So snapshot với `waves` tái chạy | Như trên |

### 3.2 Nhu cầu
| ID | Câu chuyện | Thành công khi | Ưu tiên |
|---|---|---|---|
| U1 | Là điều phối viên, tôi muốn thấy task nào giao cùng lượt | Bảng đợt + `Giao ngay:` khớp `waves` | P0 |
| U2 | Là analyst, tôi muốn quy tắc tách task theo file | Bước 5 có checklist và nguyên tắc hot file | P0 |

### 3.3 Trải nghiệm hiện tại
- **Quan sát bằng:** W3 `agent-consolidation` — `tasks.md` một dòng chạy `waves`, 23+ đợt thực tế vì không gom batch.
| U | # | Làm | Thấy | Trải nghiệm |
|---|---|---|---|---|
| U1 | 1 | Đọc plan Cursor đợt 0–6 | Không map 1:1 `Giao ngay:` | Phải đoán spawn |

### 3.4 Trải nghiệm mong muốn
| U | # | Làm | Thấy | Mong muốn |
|---|---|---|---|---|
| U1 | 1 | Mở `## Đợt triển khai` | N đợt, bảng, paste `waves` | Copy brief batch từ orchestration |

## 4. Luồng nghiệp vụ
1. Analyst break task → chạy `waves` → ghi snapshot vào `tasks.md`.
2. Checkpoint 2 → `verify plan` so N đợt.
3. Sau freeze → điều phối viên giao theo `Giao ngay:` / bảng đợt.

## 5. Yêu cầu chi tiết
| ID | Yêu cầu | Nhu cầu | Nguồn | Acceptance criteria |
|---|---|---|---|---|
| R1 | Section waves trong template | U2 | plan | C-01 |
| R2 | `verify plan` kiểm snapshot ≥4 task exec | U1 | plan | C-02 |
| R3 | Orchestration mẫu batch brief | U1 | plan | TS-01 |
| R4 | Tech-lead T4 đối chiếu waves | U2 | plan | checklist review |

## 6. Phân tích theo tầng

### 6.0 Code base hiện tại
- **Phiên bản:** main sau W3 0.0.5
- **Điểm vào:** `pipeline-check.sh` `cmd_waves`, `Get-WavesData` ps1
- **Đã đọc:** grep `check_waves_snapshot`, `orchestration.md` §Song song
- **Test hiện có:** `conformance.sh` plan (chưa có waves snapshot)

### 6.1 Kiến trúc
- **Hiện tại:** waves tính toán động, artifact kế hoạch tự do
- **Theo yêu cầu:** artifact bắt buộc, verify fail-closed khi ≥4 task implementer/automation-engineer pending

### 6.2 Hệ thống
- Không đổi runtime app — chỉ skill pipeline.

### 6.3 Logic
- `check_waves_snapshot`: ngưỡng 4; chỉ so N khi mọi task Tổng quan còn `todo`.

### 6.4 Độ phù hợp kiến trúc
| Tiêu chí | Hiện trạng | Đáp ứng | Căn cứ |
|---|---|---|---|
| Ranh giới | waves vs verify tách hàm | Có | không đổi WAVES awk |
| Mở rộng | ngưỡng 4 configurable sau | Một phần | hằng số trong script |
- **Kết luận:** Phù hợp

## 7. Ảnh hưởng kỹ thuật
| Thay đổi | Phụ thuộc | Bằng chứng | Xử lý |
|---|---|---|---|
| `verify plan` mới | mọi feature ≥4 task exec | conformance | case `plan-waves-snapshot` |
| Template tasks | analyst mọi feature lớn | templates | TS-02 |

## 8. Output đạt được
| Output | Người dùng nhận | Đo bằng | Trong phạm vi | Giới hạn |
|---|---|---|---|---|
| Snapshot waves trong `tasks.md` | U1: giao batch | C-02, TS-01 | có | không ép plan Cursor |

## 9. Mâu thuẫn giữa các nguồn
Không có

## 10. Giả định
| # | Giả định | Xác nhận |
|---|---|---|
| 1 | Feature &lt;4 task exec không FAIL | user đồng ý plan 2026-12-07 |

## 11. Lesson áp dụng
- W3: tách Output theo path; hot file `pipeline-check.*` một task/đợt.

## 12. Câu hỏi mở
| # | Câu hỏi | Hỏi ai | Đề xuất | Trả lời |
|---|---|---|---|---|
| — | (không) | — | — | — |

## Phụ lục — W3: đợt có thể ∥ (minh hoạ, không sửa W3 đã đóng)

| Đợt gợi ý | Task | Ghi chú |
|---|---|---|
| A | T13, T14, T15 | 15 file `pipelines/*.md`, path khác nhau |
| B | T17, T18 | template disjoint |
| C | T8, T9, T10 | 3 agent body — ∥ nếu conformance tách case theo task |

**Lesson:** tách case conformance theo task hoặc task “chỉ test” cuối đợt để mở ∥ phần thân.

### Phụ lục — W5 tách lại (micro-task)

| Task cũ | Nên tách thành |
|---|---|
| T1 | T1a `task-breakdown.md` · T1b `5-break-task.md` |
| T3 | T3a `pipeline-check.sh` · T3b `pipeline-check.ps1` |
| T4 | T4a `conformance.sh` (case) · T4b `reference/pipeline-check.md` |

`waves` ∥ chỉ có ý nghĩa khi mỗi T ≈ **một lượt implementer** (~5–15 phút), không phải “M cả cụm”.