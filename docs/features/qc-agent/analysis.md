# Gộp test-designer + automation-engineer → qc-engineer — Phân tích

> Nguồn: user (2026-12-08): "automation-engineer và test-designer gộp làm qc" · lựa chọn qua form: Feature `qc-agent`, ID `qc-engineer`, giữ 2 pha flow (4-acceptance rồi task T), `verify --stage plan` FAIL nếu cột Agent còn tên cũ · `docs/work-plan.md` (W3 xong, W2 chờ tên agent) · code base repo `sj96/agent-skills` (mục 6.0)
> Trạng thái: Đã xác nhận — checkpoint bước 2 (user đồng ý 2026-12-08)

## 1. Mục tiêu
- **Bài toán nghiệp vụ:** Bộ skill hiện có 6 agent; hai vai `test-designer` (thiết kế acceptance/spec) và `automation-engineer` (step Gauge, khám phá app) tách rời → điều phối tốn brief, dễ lệch pha “thiết kế xong chưa ai impl” trên cùng một người QC thực tế. User muốn **một agent làm việc QC** (`qc-engineer`), còn **lăng kính** `qc-manager` (review kế hoạch chất lượng) vẫn do `reviewer` — không gộp.
- **Định nghĩa thành công:** Sau release skill: **5 agent** (`analyst`, `implementer`, `qc-engineer`, `verifier`, `reviewer`); `pipeline-check next` / `flow.conf` / `scope.conf` / setup / conformance thống nhất sh↔ps1; mọi scenario trong `acceptance.md` (khi freeze) PASS; project đã cài báo `removed agent test-designer` và `removed agent automation-engineer`.

## 2. Phạm vi
- **Pipeline:** Feature
- **Tính năng:** qc-agent
- **Đổi UI/UX:** Không
- **Công nghệ mới:** Không
- **In scope:**
  - Agent mới `qc-engineer` (gộp nhiệm vụ + skill `sj96-test-design`, `sj96-gauge-automation`, kênh api/web/mobile khi làm task).
  - `flow.conf`: mọi dòng `Người làm` = `test-designer` hoặc `automation-engineer` → `qc-engineer` (giữ điều kiện dòng, ví dụ `Agent=qc-engineer` cho task T automation).
  - `scope.conf`, `guard-scope`, `agents-sync`, `setup.*`, `models.conf`, xoá 2 file nguồn + 8 file sinh (`generated/*`).
  - `orchestration.md`, `pipelines/*`, `steps/4-acceptance.md`, `5-break-task.md`, templates, `pipeline-check` (cột Agent, `waves` đếm `qc-engineer`, suy agent khi thiếu cột).
  - README, `sj96-project-init/templates/AGENTS.md`, conformance + `guard-scope.test.sh`, `process-pipelines.sh`.
  - **Compat:** không alias — `test-designer` / `automation-engineer` trong cột Agent → **lỗi** `verify --stage plan`.
- **Out of scope:**
  - Gộp `verifier` vào `qc-engineer`.
  - Đổi logic review / tên lăng kính `qc-manager`.
  - Port Rust (W2) — chỉ cập nhật tên agent trong kế hoạch W2.
  - Tự sửa hàng loạt `tasks.md` của feature cũ trong repo (user/project tự sửa khi verify plan báo lỗi).

## 3. Góc nhìn người dùng

### 3.1 Người dùng
| Vai trò | Bối cảnh | Mục tiêu | Thiết bị / kênh |
|---|---|---|---|
| Điều phối viên | Giao việc Feature / Automation / Thiết kế test | Gọi đúng một vai QC, ít nhầm brief | Cursor / Claude / Codex |
| QC / automation engineer | Nhận `NEXT` bước 4 hoặc task T | Làm acceptance/spec hoặc step impl đúng pha, đúng scope | IDE + Gauge |
| Dev cài skill | `npx skills update` + setup | Chỉ thấy 5 agent, không còn 2 tên cũ | Windows / macOS |

### 3.2 Nhu cầu
| ID | Câu chuyện | Thành công khi | Mức |
|---|---|---|---|
| U1 | Là điều phối viên, tôi muốn một agent QC duy nhất, để không phải book 2 agent cho cùng một người | `next` in `NEXT qc-engineer` cho bước 4 và task automation | Must |
| U2 | Là điều phối viên, tôi muốn luồng vẫn tách thiết kế (trước freeze) và impl (sau freeze), để không phá cổng acceptance | Flow vẫn có `4-acceptance` trước `freeze`, task T sau | Must |
| U3 | Là người cài skill, tôi muốn máy gỡ agent cũ rõ ràng | Setup in removed + chỉ 5 file agent | Must |

### 3.3 Trải nghiệm hiện tại
- **Quan sát bằng:** đọc `orchestration.md`, `flow.conf`, agent md; hội thoại user 2026-12-08.

| U | # | Người dùng làm | Thấy / nhận được | Trải nghiệm |
|---|---|---|---|---|
| U1 | 1 | `next` sau bước 3 | `NEXT test-designer · 4-acceptance` | phải mở agent khác cho bước 6 |
| U1 | 2 | giao task T automation | `NEXT automation-engineer · task T3` | cùng một người QC, hai profile agent |

### 3.4 Trải nghiệm mong muốn
| U | # | Người dùng làm | Thấy / nhận được | Trải nghiệm mong muốn |
|---|---|---|---|---|
| U1 | 1 | `next` sau bước 3 | `NEXT qc-engineer · 4-acceptance` | một vai QC xuyên suốt |
| U1 | 2 | `next` task T (Agent=qc-engineer) | `NEXT qc-engineer · task T<n>` | cùng file agent, skill đủ cho impl |
| U2 | 1 | `freeze` rồi mới giao task T | acceptance FROZEN, `next` không quay lại bước 4 | cổng kế hoạch giữ nguyên |
| U3 | 1 | chạy setup sau `skills update` | log `removed agent test-designer` và `automation-engineer` | còn 5 agent |

### 3.5 Khi mọi thứ không suôn sẻ
| Tình huống | Người dùng cần |
|---|---|
| `tasks.md` còn cột Agent cũ | `verify --stage plan` báo rõ giá trị sai + gợi ý `qc-engineer` |
| Gọi nhầm agent cũ trong Cursor | Subagent description trỏ `qc-engineer` (ngoài repo: cập nhật doc Cursor riêng) |

## 4. Luồng nghiệp vụ
### 4.1 Luồng chính (Feature — không đổi thứ tự cổng)
1. `analyst` (1–2, 3) → **`qc-engineer` (4-acceptance)** → `analyst` (5) → freeze → task `implementer` / **`qc-engineer`** (cột Agent) → `verifier` ∥ `reviewer`…

### 4.2 Luồng phụ
- Pipeline **Thiết kế test**, **Automation**, **Release/Kiểm thử**: mọi bước từng giao `test-designer` hoặc `automation-engineer` → `qc-engineer`.

### 4.3 Edge case
| # | Tình huống | Hành vi mong đợi |
|---|---|---|
| 1 | Task Output chỉ code (implementer) | Cột Agent vẫn `implementer` — không đổi |
| 2 | Task Output spec/automation | Cột Agent `qc-engineer` |

## 5. Yêu cầu chi tiết
| ID | Yêu cầu | Nhu cầu | Nguồn | Acceptance criteria |
|---|---|---|---|---|
| R1 | Bộ agent còn 5; xoá `test-designer`, `automation-engineer` (nguồn + sinh) | U3 | user 2026-12-08 | `agents/` 5 file; `agents-sync --check` PASS |
| R2 | `qc-engineer.md` gộp Việc/Không làm/Phạm vi của hai agent cũ; hook `guard-scope --agent qc-engineer` | U1 | user 2026-12-08 | conformance đọc thân agent |
| R3 | `flow.conf` + mục "Output theo vai" sinh khớp hai chiều `orchestration.md` | U1, U2 | user 2026-12-08 | `process-flow-conf`, `agents_flow` PASS; bước 4 trước freeze |
| R4 | Cột Agent ∈ {`implementer`, `qc-engineer`, `điều phối viên`}; giá trị cũ → lỗi verify plan | U1 | user 2026-12-08 | fixture FAIL có message |
| R5 | `waves` / snapshot đếm task `implementer`/`qc-engineer` (thay `automation-engineer`) | kỹ thuật | W5 | case `plan_waves_snap` cập nhật |
| R6 | Setup upgrade 6→5 agent + rollback test (mở rộng fixture agent-consolidation) | U3 | TS tương tự W3 | conformance setup-* PASS |
| R7 | Tài liệu "6 agent" → "5 agent"; lăng kính `qc-manager` giữ nguyên | U3 | R9 pattern W3 | grep README/AGENTS.md |

## 6. Phân tích theo tầng

### 6.0 Code base hiện tại
- **Phiên bản:** repo workflow local · 2026-12-08
- **Điểm vào:** `skills/sj96-workflow-setup/agents/`, `skills/sj96-work-pipeline/flow.conf`, `scripts/pipeline-check.{sh,ps1}`, `scope.conf`
- **Đã đọc:** grep `test-designer|automation-engineer` (~50+ file); `flow.conf` 36 dòng người làm; `agent-consolidation/analysis.md` BR-1; `models.conf` không tồn tại tại path đã thử — dùng `agents/*.md` + `agents-sync`
- **Test hiện có:** `conformance.sh`, `guard-scope.test.sh`, hàng trăm scenario trong `agent-consolidation/acceptance.md` (frozen — không sửa)

### 6.1 Kiến trúc
- **Hiện tại:** 6 agent làm việc; phân tách thiết kế test vs automation ở **tên agent**, không ở `verifier`.
- **Theo yêu cầu:** 5 agent; **một** module agent `qc-engineer` với hai **pha** trong flow (bước kế hoạch vs task T) — ranh giới nghiệp vụ giữ nguyên, chỉ gộp identity.

### 6.2 Hệ thống
- **Hiện tại:** `pipeline-check next` map agent từ `flow.conf` + cột Agent + zone Output.
- **Theo yêu cầu:** cùng machinery; tập hợp enum Agent và WAVES_SNAP_COUNT đổi tên; không đổi contract HTTP/API (repo skill).

### 6.3 Logic
- **Hiện tại:** thiếu cột Agent → suy `automation`/`spec` → `automation-engineer`.
- **Theo yêu cầu:** suy → `qc-engineer`; không chấp nhận giá trị cũ.

### 6.4 Độ phù hợp kiến trúc
| Tiêu chí | Hiện trạng | Đáp ứng | Căn cứ |
|---|---|---|---|
| Ranh giới module | 6 agent tách QC | Có | Gộp identity, giữ verifier + lăng kính qc-manager |
| Phụ thuộc | W3 đã flow.conf trung tâm | Có | Chỉ đổi tên + 1 agent file |
| Dữ liệu | không đổi schema/dữ liệu runtime | Có | chỉ metadata agent |
| Mở rộng | Rust port đọc flow | Có | W2 sync sau W6 |
| Hiệu năng | không đổi đường nóng runtime | Có | — |
| Vận hành | setup xoá agent | Có | Pattern W3 |

- **Kết luận:** Phù hợp
- **Feature tiền đề:** `agent-consolidation` (W3) xong; `parallel-waves-planning` (W5) có thể cần rebase nhẹ text `automation-engineer` → `qc-engineer` khi verify plan chạm.

## 7. Ảnh hưởng kỹ thuật
| Thay đổi | Phụ thuộc bị ảnh hưởng | Bằng chứng | Xử lý |
|---|---|---|---|
| Đổi tên agent làm việc | `flow.conf`, orchestration, 24 pipeline md, steps, templates, scripts, tests, setup, generated | grep 2 tên | T2–T8; TS-05, TS-06 |
| Xoá 2 agent nguồn | Cursor subagent types (ngoài repo) | — | T9; TS-01–TS-03 |
| `check_tasks` enum Agent | mọi `tasks.md` repo với cột cũ | verify plan | T4, T5; TS-07, TS-08 |

- **Thứ sẽ bị thay thế:** `agents/test-designer.md`, `agents/automation-engineer.md` + 8 generated; references trong docs.

### Mức độ ảnh hưởng hệ thống
| Khía cạnh | Mức | Căn cứ |
|---|---|---|
| Phạm vi hệ thống | Cao | Toàn bộ pipeline skill, không chỉ một feature |
| Người dùng | Trung bình | Mọi project dùng sj96-workflow |
| Dữ liệu | Thấp | Không migration DB |
| Tiền / bảo mật | Thấp | Không luồng tiền |
| Tương thích | Cao | Breaking: tên agent + verify plan FAIL tasks cũ |
| Hiệu năng | Thấp | Không đổi runtime app |
| Vận hành & rollback | Trung bình | Git revert + setup rollback fixture |

- **Mức tổng:** Cao
- **Biện pháp:** conformance đầy đủ; fixture upgrade/rollback; VERSION patch; mục "Cần làm sau cập nhật" trong CHANGELOG cho `AGENTS.md` project con.

### Scenario hiện có bị ảnh hưởng
| Scenario | Quyết định | Lý do | Xử lý |
|---|---|---|---|
| `agent-consolidation` acceptance (frozen) | giữ | không sửa file frozen | scenario mới trong `qc-agent/acceptance.md` |
| conformance kỳ vọng `6 agent` | cập nhật | R1 | task T conformance |

## 8. Output đạt được
| Output | Người dùng nhận được | Đo bằng | Trong phạm vi | Giới hạn |
|---|---|---|---|---|
| Agent `qc-engineer` + 5-agent setup | U1, U3: một vai QC, cài gọn | TS trong acceptance (freeze sau) + `agents-sync --check` | có | Subagent Cursor product cập nhật tay nếu cần |
| `flow.conf` / `next` / verify plan | U1: đúng người, FAIL tên cũ | conformance `next`, `agents_flow`, fixture Agent sai | có | |
| Docs orchestration + pipelines | U1: brief đúng | grep không còn giao việc cho 2 tên cũ (trừ lịch sử/changelog) | có | |

- **Không đạt được lần này:** tự động migrate mọi `tasks.md` trên mọi repo khách hàng.

## 9. Mâu thuẫn giữa các nguồn
Không có (user chọn `qc-engineer` thay vì `qc` để lệch tên với lăng kính `qc-manager` — chấp nhận).

## 10. Giả định
| # | Giả định | Xác nhận |
|---|---|---|
| 1 | ID agent = `qc-engineer` (không phải `qc`) | user chọn 2026-12-08 |
| 2 | Hai pha flow (4-acceptance vs T) giữ nguyên | user chọn 2026-12-08 |
| 3 | Không alias tên cũ trong verify plan | user chọn 2026-12-08 |

## 11. Lesson áp dụng
| Lesson | Áp dụng |
|---|---|
| W3 agent-consolidation | Làm theo cùng pattern: flow.conf → agents-sync → scope → conformance → setup fixture |

## 12. Câu hỏi mở
| # | Câu hỏi | Hỏi ai | Đề xuất | Trả lời |
|---|---|---|---|---|
| — | (không) | — | — | — |

## 13. Break task

Chi tiết T1–T9: [tasks.md](tasks.md).