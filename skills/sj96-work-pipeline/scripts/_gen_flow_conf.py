# Sinh flow.conf — chạy một lần khi mở rộng pipeline; output stdout
from __future__ import annotations

HEADER = """# flow.conf — một nguồn "bước → agent → output → thứ tự → cổng chờ → xong khi" của mọi pipeline (BR-16, R16).
# Đọc bởi: `pipeline-check next` (bước kế tiếp của một hồ sơ) và `agents-sync` (mục "Output theo vai" trong thân agent).
# Thêm pipeline hay đổi thứ tự bước = sửa dòng dữ liệu ở đây, không sửa code. Chỉ khi cần một LOẠI cổng hoặc kiểu kiểm
# chưa có (tập dưới đây) mới sửa code `next` (sh + ps1). Sửa xong chạy `agents-sync` (mục "Output theo vai" sinh lại).

pipeline.Feature = SKILL.md
pipeline.Sửa lỗi = pipelines/bugfix.md
pipeline.Refactor = pipelines/refactor.md
pipeline.Nâng cấp = pipelines/dependency-upgrade.md
pipeline.Migration = pipelines/migration.md
pipeline.Hạ tầng = pipelines/infra.md
pipeline.Gỡ tính năng = pipelines/deprecation.md
pipeline.Hiệu năng = pipelines/performance.md
pipeline.Sửa dữ liệu = pipelines/data-fix.md
pipeline.UI từ thiết kế = pipelines/ui-from-design.md
pipeline.Thiết kế UI/UX = pipelines/ux-design.md
pipeline.Tài liệu = pipelines/docs.md
pipeline.Automation = pipelines/automation.md
pipeline.Dọn dẹp = pipelines/housekeeping.md
pipeline.Thiết kế test = pipelines/test-design.md
pipeline.Spike = pipelines/spike.md
pipeline.Thay đổi nhỏ = pipelines/small-change.md
pipeline.Sự cố = pipelines/incident.md
pipeline.Release = pipelines/release.md
pipeline.Phân tích = pipelines/requirement-analysis.md
pipeline.Review = pipelines/code-review.md
pipeline.Kiểm thử = pipelines/test-run.md
pipeline.Audit bảo mật = pipelines/security-audit.md
pipeline.Lập kế hoạch = pipelines/planning.md

# ---------- Feature (BR-9) ----------
"""


def row(
    pipe: str,
    grp: int,
    step: str,
    who: str,
    khi: str = "",
    cho: str = "",
    sau: str = "",
    out: str = "-",
    tpl: str = "-",
    hof: str = "",
    done: str = "file:out.md",
) -> str:
    if not hof:
        hof = f"handoff/{step}.md" if step not in ("review-done",) else "-"
    if hof != "-" and not hof.startswith("handoff/"):
        hof = f"handoff/{hof}"
    return " | ".join(
        [
            pipe,
            str(grp),
            step,
            who,
            khi or "-",
            cho or "-",
            sau or "-",
            out,
            tpl,
            hof,
            done,
        ]
    )


def feat_block(
    pipe: str,
    *,
    cp1: bool = True,
    so_cond: bool = False,
    so_always: bool = False,
    step3_id: str = "3-cau-truc-base",
    step3_out: str = "analysis.md mục 6.4, 7 (+ ADR khi Cần điều chỉnh)",
    chay_before_review: bool = False,
    dang_after_review: bool = False,
    review_sau: str = "release",
    ui_review: bool = False,
) -> list[str]:
    lines: list[str] = []
    lines.append(f"# ---------- {pipe} (BR-9c) ----------")
    lines.append(
        row(
            pipe,
            1,
            "1-2-phan-tich",
            "analyst",
            out="analysis.md",
            tpl="templates/feature-analysis.md",
            done="verify:analysis",
        )
    )
    if so_cond:
        lines.append(
            row(
                pipe,
                1,
                "so-phuong-an",
                "analyst",
                khi="Công nghệ mới=Có",
                out="-",
                done="handoff:so-phuong-an",
            )
        )
    if so_always:
        lines.append(
            row(
                pipe,
                1,
                "so-phuong-an",
                "analyst",
                out="-",
                done="handoff:so-phuong-an",
            )
        )
    cho3 = "cau-hoi" + (", checkpoint-1" if cp1 else "")
    lines.append(
        row(
            pipe,
            2,
            step3_id,
            "analyst",
            cho=cho3,
            out=step3_out,
            tpl="templates/feature-analysis.md",
            done="verify:impact",
        )
    )
    lines.append(
        row(
            pipe,
            3,
            "4-acceptance",
            "qc-engineer",
            out="acceptance.md (+ spec Gauge khi có)",
            tpl="templates/acceptance.md",
            done="verify:acceptance",
        )
    )
    lines.append(
        row(
            pipe,
            4,
            "5-break-task",
            "analyst",
            out="tasks.md, analysis.md mục 7 cột Xử lý",
            tpl="templates/task-breakdown.md",
            done="verify:tasks",
        )
    )
    lines.append(
        row(
            pipe,
            5,
            "review-plan",
            "reviewer",
            out="reviews/<lăng kính>.md, reviews/reviewer-plan.md",
            tpl="templates/review.md",
            done="verify:plan",
        )
    )
    g6 = 6
    lines.append(
        row(
            pipe,
            g6,
            "T<n>",
            "implementer",
            khi="Agent=implementer",
            cho="freeze",
            out="bảng Output của task, changelog/T<n>.md",
            tpl="templates/changelog.md",
            done="tasks",
        )
    )
    lines.append(
        row(
            pipe,
            g6,
            "T<n>",
            "qc-engineer",
            khi="Agent=qc-engineer",
            cho="freeze",
            out="bảng Output của task, changelog/T<n>.md",
            tpl="templates/changelog.md",
            done="tasks",
        )
    )
    lines.append(
        row(
            pipe,
            g6,
            "verify-T<n>",
            "verifier",
            cho="freeze",
            out="-",
            hof="handoff/verify-T<n>.md",
            done="tasks",
        )
    )
    if ui_review:
        lines.append(
            row(
                pipe,
                g6,
                "review-T<n>",
                "reviewer",
                khi="Review code=Không",
                out="reviews/ui-ux-engineer.md mục Review UI T<n>",
                tpl="templates/review.md",
                hof="handoff/review-T<n>.md",
                done="tasks:ui-ux-engineer",
            )
        )
        lines.append(
            row(
                pipe,
                g6,
                "review-T<n>",
                "reviewer",
                khi="Review code=Có",
                out="reviews/ui-ux-engineer.md mục Review UI T<n>, reviews/tech-lead.md mục Review code T<n>",
                tpl="templates/review.md",
                hof="handoff/review-T<n>.md",
                done="tasks:ui-ux-engineer+tech-lead",
            )
        )
    else:
        lines.append(
            row(
                pipe,
                g6,
                "review-T<n>",
                "reviewer",
                khi="Review code=Có",
                out="reviews/tech-lead.md mục Review code T<n>",
                tpl="templates/review.md",
                hof="handoff/review-T<n>.md",
                done="tasks:tech-lead",
            )
        )
    lines.append(
        row(
            pipe,
            7,
            "final",
            "verifier",
            cho="merge-changelog",
            out="tasks.md mục Kết quả acceptance",
            done="verify:done-pre-review",
        )
    )
    rd_cho = "chay-that" if chay_before_review else ""
    rd_sau = review_sau
    if dang_after_review:
        rd_sau = "dang" if not rd_sau or rd_sau == "release" else rd_sau + ", dang"
    lines.append(
        row(
            pipe,
            8,
            "review-done",
            "reviewer",
            cho=rd_cho,
            sau=rd_sau or "-",
            out="reviews/reviewer-done.md",
            tpl="templates/review.md",
            hof="-",
            done="verify:done",
        )
    )
    return lines


FEATURE_TAIL = """
Feature | 1 | 1-2-phan-tich   | analyst             |                  |                       |         | analysis.md                                      | templates/feature-analysis.md | handoff/1-2-phan-tich.md   | verify:analysis
Feature | 1 | so-phuong-an    | analyst             | Công nghệ mới=Có |                       |         | -                                                | -                             | handoff/so-phuong-an.md    | handoff:so-phuong-an
Feature | 2 | 3-cau-truc-base | analyst             |                  | cau-hoi, checkpoint-1 |         | analysis.md mục 6.4, 7 (+ ADR khi Cần điều chỉnh) | templates/feature-analysis.md | handoff/3-cau-truc-base.md | verify:impact
Feature | 3 | 4-acceptance    | qc-engineer       |                  |                       |         | acceptance.md (+ spec Gauge khi có)              | templates/acceptance.md       | handoff/4-acceptance.md    | verify:acceptance
Feature | 4 | 5-break-task    | analyst             |                  |                       |         | tasks.md, analysis.md mục 7 cột Xử lý            | templates/task-breakdown.md   | handoff/5-break-task.md    | verify:tasks
Feature | 5 | review-plan     | reviewer            |                  |                       |         | reviews/<lăng kính>.md, reviews/reviewer-plan.md | templates/review.md           | handoff/review-plan.md     | verify:plan
Feature | 6 | T<n>            | implementer         | Agent=implementer | freeze               |         | bảng Output của task, changelog/T<n>.md          | templates/changelog.md        | handoff/T<n>.md            | tasks
Feature | 6 | T<n>            | qc-engineer | Agent=qc-engineer | freeze       |         | bảng Output của task, changelog/T<n>.md          | templates/changelog.md        | handoff/T<n>.md            | tasks
Feature | 6 | verify-T<n>     | verifier            |                  | freeze                |         | -                                                | -                             | handoff/verify-T<n>.md     | tasks
Feature | 6 | review-T<n>     | reviewer            | Review code=Có   |                       |         | reviews/tech-lead.md mục Review code T<n>        | templates/review.md           | handoff/review-T<n>.md     | tasks:tech-lead
Feature | 7 | final           | verifier            |                  | merge-changelog       |         | tasks.md mục Kết quả acceptance                  | -                             | handoff/final.md           | verify:done-pre-review
Feature | 8 | review-done     | reviewer            |                  |                       | release | reviews/reviewer-done.md                         | templates/review.md           | -                          | verify:done
"""

lines_out = [HEADER.strip(), FEATURE_TAIL.strip()]

# Sửa lỗi
lines_out.extend(
    [
        "# ---------- Sửa lỗi (BR-9c) ----------",
        row(
            "Sửa lỗi",
            1,
            "1-2-phan-tich",
            "analyst",
            out="analysis.md",
            tpl="templates/feature-analysis.md",
            done="verify:analysis",
        ),
        row(
            "Sửa lỗi",
            2,
            "2-tai-hien",
            "implementer",
            khi="Kiểm bằng=unit test",
            cho="field:Kiểm bằng",
            out="changelog/T1.md, file test tái hiện (Output T1)",
            tpl="templates/changelog.md",
            done="file:changelog/T1.md",
        ),
        row(
            "Sửa lỗi",
            2,
            "2-tai-hien",
            "qc-engineer",
            khi="Kiểm bằng=Gauge",
            cho="field:Kiểm bằng",
            out="spec Gauge tái hiện (+ acceptance khi có)",
            tpl="templates/acceptance.md",
            done="handoff:2-tai-hien",
        ),
    ]
)
lines_out.extend(
    feat_block(
        "Sửa lỗi",
        cp1=False,
        step3_out="analysis.md mục 6–7 (root cause + phạm vi)",
    )[1:]
)  # skip header duplicate

lines_out.extend(feat_block("Refactor", cp1=False)[1:])
lines_out.extend(feat_block("Nâng cấp", cp1=False, so_always=True)[1:])
lines_out.extend(feat_block("Migration", so_cond=True, chay_before_review=True)[1:])
lines_out.extend(feat_block("Hạ tầng", chay_before_review=True)[1:])
lines_out.extend(feat_block("Gỡ tính năng")[1:])
lines_out.extend(feat_block("Hiệu năng", so_cond=True)[1:])
lines_out.extend(feat_block("Sửa dữ liệu", chay_before_review=True)[1:])
lines_out.extend(feat_block("UI từ thiết kế", ui_review=True)[1:])
lines_out.extend(feat_block("Thiết kế UI/UX")[1:])

# Tài liệu
lines_out.extend(
    [
        "# ---------- Tài liệu (BR-9c) ----------",
        row(
            "Tài liệu",
            1,
            "1-2-phan-tich",
            "analyst",
            out="analysis.md",
            tpl="templates/feature-analysis.md",
            done="verify:analysis",
        ),
        row(
            "Tài liệu",
            2,
            "3-dan-y",
            "implementer",
            cho="cau-hoi, checkpoint-1, field:File đích",
            out="file ở field File đích (dàn ý heading)",
            tpl="templates/feature-analysis.md",
            done="handoff:3-dan-y",
        ),
    ]
)
lines_out.extend(
    feat_block(
        "Tài liệu",
        cp1=False,
        step3_id="__skip__",
    )[5:]
)  # 4-acceptance onward — hack: fix manually

# Fix Tài liệu — regenerate tail without skip
lines_out = [x for x in lines_out if "Tài liệu" not in x or "__skip__" not in x]
doc_tail = feat_block("Tài liệu", cp1=False)[4:]  # from 4-acceptance
# Replace 3-cau-truc with nothing — already have 3-dan-y
doc_tail[0] = row(
    "Tài liệu",
    3,
    "4-acceptance",
    "qc-engineer",
    cho="checkpoint:dan-y",
    out="acceptance.md (+ spec Gauge khi có)",
    tpl="templates/acceptance.md",
    done="verify:acceptance",
)
for i, dline in enumerate(doc_tail[1:], start=4):
    if dline.startswith("Tài liệu | 4 |"):
        doc_tail[i - 3] = dline.replace("| 4 |", "| 4 |", 1)
# simpler rebuild doc section
doc_lines = [
    "# ---------- Tài liệu (BR-9c) ----------",
    row(
        "Tài liệu",
        1,
        "1-2-phan-tich",
        "analyst",
        out="analysis.md",
        tpl="templates/feature-analysis.md",
        done="verify:analysis",
    ),
    row(
        "Tài liệu",
        2,
        "3-dan-y",
        "implementer",
        cho="cau-hoi, checkpoint-1, field:File đích",
        out="file ở field File đích (dàn ý heading)",
        done="handoff:3-dan-y",
    ),
    row(
        "Tài liệu",
        3,
        "4-acceptance",
        "qc-engineer",
        cho="checkpoint:dan-y",
        out="acceptance.md (+ spec Gauge khi có)",
        tpl="templates/acceptance.md",
        done="verify:acceptance",
    ),
    row(
        "Tài liệu",
        4,
        "5-break-task",
        "analyst",
        out="tasks.md, analysis.md mục 7 cột Xử lý",
        tpl="templates/task-breakdown.md",
        done="verify:tasks",
    ),
    row(
        "Tài liệu",
        5,
        "review-plan",
        "reviewer",
        out="reviews/<lăng kính>.md, reviews/reviewer-plan.md",
        tpl="templates/review.md",
        done="verify:plan",
    ),
]
for r in feat_block("Tài liệu")[6:9]:
    doc_lines.append(r)
doc_lines.extend(feat_block("Tài liệu")[9:-1])
doc_lines.append(
    row(
        "Tài liệu",
        8,
        "review-done",
        "reviewer",
        sau="dang",
        out="reviews/reviewer-done.md",
        tpl="templates/review.md",
        hof="-",
        done="verify:done",
    )
)
# strip broken tài liệu from lines_out and append doc_lines
start = next(i for i, l in enumerate(lines_out) if l.startswith("# ---------- Tài liệu"))
lines_out = lines_out[:start] + doc_lines

# Automation
auto = [
    "# ---------- Automation (BR-9c) ----------",
    row(
        "Automation",
        1,
        "1-2-phan-tich",
        "analyst",
        out="analysis.md",
        tpl="templates/feature-analysis.md",
        done="verify:analysis",
    ),
    row(
        "Automation",
        1,
        "kham-pha",
        "qc-engineer",
        khi="Khám phá=cùng phân tích",
        cho="field:Khám phá",
        out="exploration-web.md",
        done="file:exploration-web.md",
    ),
    row(
        "Automation",
        2,
        "3-cau-truc-base",
        "analyst",
        cho="cau-hoi, checkpoint-1",
        out="analysis.md mục 6.4, 7 (+ ADR khi Cần điều chỉnh)",
        tpl="templates/feature-analysis.md",
        done="verify:impact",
    ),
    row(
        "Automation",
        2,
        "kham-pha",
        "qc-engineer",
        khi="Khám phá=cùng bước 3",
        cho="field:Khám phá",
        out="exploration-web.md",
        done="file:exploration-web.md",
    ),
]
auto.extend(feat_block("Automation")[4:9])
auto.extend(feat_block("Automation")[9:12])
auto.append(
    row(
        "Automation",
        9,
        "nguon-spec",
        "qc-engineer",
        khi="Nguồn scenario=test-scenarios",
        cho="field:Nguồn scenario",
        out="test-scenarios.md (scenario nguồn trỏ spec)",
        done="handoff:nguon-spec",
    )
)
auto.append(feat_block("Automation")[-1])
lines_out.extend(auto)

# Dọn dẹp
hk = ["# ---------- Dọn dẹp (BR-9c) ----------"]
for grp_name in ("code", "dependency", "asset", "tai-lieu"):
    hk.append(
        row(
            "Dọn dẹp",
            1,
            f"quet-{grp_name}",
            "analyst",
            out=f"docs/housekeeping/<yyyymmdd>-report-{grp_name}.md",
            done=f"file:docs/housekeeping/<yyyymmdd>-report-{grp_name}.md",
        )
    )
hk.extend(
    [
        row(
            "Dọn dẹp",
            2,
            "1-2-phan-tich",
            "analyst",
            cho="gop",
            out="analysis.md",
            tpl="templates/feature-analysis.md",
            done="verify:analysis",
        ),
        row(
            "Dọn dẹp",
            3,
            "4-acceptance",
            "qc-engineer",
            cho="duyet-xoa",
            out="acceptance.md (+ spec Gauge khi có)",
            tpl="templates/acceptance.md",
            done="verify:acceptance",
        ),
    ]
)
for r in feat_block("Dọn dẹp")[4:]:
    hk.append(r.replace("Dọn dẹp | 2 | 3-cau-truc-base", "Dọn dẹp | 3 | 3-cau-truc-base") if "3-cau-truc-base" in r else r)
# rebuild hk tail from group 4
hk = hk[:7] + [
    row(
        "Dọn dẹp",
        4,
        "5-break-task",
        "analyst",
        out="tasks.md, analysis.md mục 7 cột Xử lý",
        tpl="templates/task-breakdown.md",
        done="verify:tasks",
    ),
    row(
        "Dọn dẹp",
        5,
        "review-plan",
        "reviewer",
        out="reviews/<lăng kính>.md, reviews/reviewer-plan.md",
        tpl="templates/review.md",
        done="verify:plan",
    ),
]
hk.extend(feat_block("Dọn dẹp")[6:])
lines_out.extend(hk)

# Thiết kế test
lines_out.extend(
    [
        "# ---------- Thiết kế test (BR-9d) ----------",
        row(
            "Thiết kế test",
            1,
            "1-2-phan-tich",
            "analyst",
            khi="analysis=thiếu",
            out="analysis.md",
            tpl="templates/feature-analysis.md",
            done="verify:analysis",
        ),
        row(
            "Thiết kế test",
            2,
            "bang-do-phu",
            "qc-engineer",
            cho="field:File đích",
            out="file ở field File đích mục 1–2",
            done="handoff:bang-do-phu",
        ),
        row(
            "Thiết kế test",
            3,
            "viet-scenario",
            "qc-engineer",
            cho="checkpoint:do-phu",
            out="file ở field File đích (scenario)",
            done="verify-tests:test-scenarios.md",
        ),
        row(
            "Thiết kế test",
            4,
            "review-plan",
            "reviewer",
            sau="checkpoint:duyet, changelog-project",
            out="reviews/qc-manager.md",
            tpl="templates/review.md",
            done="review:qc-manager",
        ),
    ]
)

# Spike
lines_out.extend(
    [
        "# ---------- Spike (BR-9d) ----------",
        row(
            "Spike",
            1,
            "1-3",
            "analyst",
            out="analysis.md mục 1–3",
            tpl="templates/feature-analysis.md",
            done="section:analysis.md#1",
        ),
        row(
            "Spike",
            2,
            "option-<n>",
            "analyst",
            cho="checkpoint:cau-hoi, field:Thư mục spike",
            out="docs/spikes/<yyyymmdd>-<slug>/option-<n>.md",
            done="handoff:option-<n>",
        ),
        row(
            "Spike",
            2,
            "kien-truc",
            "analyst",
            khi="Công nghệ mới=Có",
            cho="checkpoint:cau-hoi, field:Thư mục spike",
            out="docs/spikes/<yyyymmdd>-<slug>/solution-architect.md",
            done="file:docs/spikes/<yyyymmdd>-<slug>/solution-architect.md",
        ),
        row(
            "Spike",
            3,
            "ke-hoach-tong",
            "analyst",
            cho="gop, checkpoint:ket-luan",
            sau="don",
            out="docs/work-plan.md",
            tpl="templates/work-plan.md",
            done="file:docs/work-plan.md",
        ),
    ]
)

# Type B pipelines
lines_out.extend(
    [
        "# ---------- Sự cố (BR-9e) ----------",
        row(
            "Sự cố",
            1,
            "1-3-giam-nhe",
            "analyst",
            out="analysis.md mục 1–3, report.md mục Giảm nhẹ",
            tpl="templates/report-incident.md",
            done="handoff:1-3-giam-nhe",
        ),
        row(
            "Sự cố",
            2,
            "dieu-tra",
            "analyst",
            cho="giam-nhe",
            out="report.md mục Timeline, Root cause",
            tpl="templates/report-incident.md",
            done="handoff:dieu-tra",
        ),
        row(
            "Sự cố",
            3,
            "postmortem",
            "implementer",
            out="report.md (phần còn lại, Action items)",
            tpl="templates/report-incident.md",
            done="section:report.md#Action items",
        ),
        row(
            "Sự cố",
            4,
            "ke-hoach-tong",
            "analyst",
            out="docs/work-plan.md",
            tpl="templates/work-plan.md",
            done="file:docs/work-plan.md",
        ),
        row(
            "Sự cố",
            5,
            "review-done",
            "reviewer",
            sau="checkpoint:dong",
            out="reviews/reviewer-done.md",
            tpl="templates/review.md",
            hof="-",
            done="verify:report",
        ),
        "# ---------- Release (BR-9e) ----------",
        row(
            "Release",
            1,
            "1-3-pham-vi",
            "analyst",
            out="analysis.md mục 1–3, report.md mục Phạm vi",
            tpl="templates/report-release.md",
            done="handoff:1-3-pham-vi",
        ),
        row(
            "Release",
            2,
            "regression",
            "verifier",
            cho="checkpoint:pham-vi, build",
            out="report.md mục Regression",
            tpl="templates/report-release.md",
            done="handoff:regression",
        ),
        row(
            "Release",
            2,
            "regression-gauge",
            "qc-engineer",
            cho="checkpoint:pham-vi, build",
            out="report.md mục Regression",
            tpl="templates/report-release.md",
            done="handoff:regression-gauge",
        ),
        row(
            "Release",
            3,
            "release-notes",
            "implementer",
            cho="go-no-go",
            out="report.md mục Release notes",
            tpl="templates/report-release.md",
            done="handoff:release-notes",
        ),
        row(
            "Release",
            4,
            "review-done",
            "reviewer",
            cho="chay-that",
            out="reviews/reviewer-done.md",
            tpl="templates/review.md",
            hof="-",
            done="verify:report",
        ),
        row(
            "Release",
            5,
            "ke-hoach-tong",
            "analyst",
            out="docs/work-plan.md",
            tpl="templates/work-plan.md",
            done="file:docs/work-plan.md",
        ),
        "# ---------- Phân tích (BR-9e) ----------",
        row(
            "Phân tích",
            1,
            "1-2-phan-tich",
            "analyst",
            out="analysis.md mục 1–13",
            tpl="templates/feature-analysis.md",
            done="verify:analysis",
        ),
        row(
            "Phân tích",
            2,
            "review-done",
            "reviewer",
            cho="cau-hoi",
            out="reviews/reviewer-done.md",
            tpl="templates/review.md",
            hof="-",
            done="verify:report",
        ),
        row(
            "Phân tích",
            3,
            "ke-hoach-tong",
            "analyst",
            cho="checkpoint:trien-khai",
            out="docs/work-plan.md",
            tpl="templates/work-plan.md",
            done="file:docs/work-plan.md",
        ),
        "# ---------- Review (BR-9e) ----------",
        row(
            "Review",
            1,
            "1-3",
            "analyst",
            cho="field:Lăng kính",
            out="analysis.md mục 1–3",
            tpl="templates/report-code-review.md",
            done="handoff:1-3",
        ),
        row(
            "Review",
            2,
            "review",
            "reviewer",
            out="reviews/<lăng kính>.md, report.md",
            tpl="templates/review.md",
            done="handoff:review",
        ),
        row(
            "Review",
            3,
            "review-done",
            "reviewer",
            sau="checkpoint:xac-nhan-comment, dang",
            out="reviews/reviewer-done.md",
            tpl="templates/review.md",
            hof="-",
            done="verify:report",
        ),
        "# ---------- Kiểm thử (BR-9e) ----------",
        row(
            "Kiểm thử",
            1,
            "1-3",
            "analyst",
            out="analysis.md mục 1–3",
            tpl="templates/report-test-run.md",
            done="handoff:1-3",
        ),
        row(
            "Kiểm thử",
            2,
            "chay",
            "verifier",
            cho="checkpoint:luot-chay",
            out="-",
            done="handoff:chay",
        ),
        row(
            "Kiểm thử",
            2,
            "chay-gauge",
            "qc-engineer",
            cho="checkpoint:luot-chay",
            out="-",
            done="handoff:chay-gauge",
        ),
        row(
            "Kiểm thử",
            3,
            "bao-cao",
            "verifier",
            out="report.md",
            tpl="templates/report-test-run.md",
            done="handoff:bao-cao",
        ),
        row(
            "Kiểm thử",
            4,
            "ke-hoach-tong",
            "analyst",
            out="docs/work-plan.md",
            tpl="templates/work-plan.md",
            done="file:docs/work-plan.md",
        ),
        row(
            "Kiểm thử",
            5,
            "review-done",
            "reviewer",
            out="reviews/reviewer-done.md",
            tpl="templates/review.md",
            hof="-",
            done="verify:report",
        ),
        "# ---------- Audit bảo mật (BR-9e) ----------",
        row(
            "Audit bảo mật",
            1,
            "1-3",
            "analyst",
            out="analysis.md mục 1–3",
            tpl="templates/report-security-audit.md",
            done="handoff:1-3",
        ),
        row(
            "Audit bảo mật",
            2,
            "audit",
            "reviewer",
            cho="checkpoint:pham-vi",
            out="report.md",
            tpl="templates/report-security-audit.md",
            done="review:security-auditor",
        ),
        row(
            "Audit bảo mật",
            3,
            "ke-hoach-tong",
            "analyst",
            out="docs/work-plan.md",
            tpl="templates/work-plan.md",
            done="file:docs/work-plan.md",
        ),
        row(
            "Audit bảo mật",
            4,
            "review-done",
            "reviewer",
            out="reviews/reviewer-done.md",
            tpl="templates/review.md",
            hof="-",
            done="verify:report",
        ),
        "# ---------- Lập kế hoạch (BR-9e) ----------",
        row(
            "Lập kế hoạch",
            1,
            "1-3-ke-hoach",
            "analyst",
            out="analysis.md mục 1–3, report.md",
            tpl="templates/report-planning.md",
            done="handoff:1-3-ke-hoach",
        ),
        row(
            "Lập kế hoạch",
            2,
            "ke-hoach-tong",
            "analyst",
            cho="checkpoint:duyet-ke-hoach",
            out="docs/work-plan.md",
            tpl="templates/work-plan.md",
            done="file:docs/work-plan.md",
        ),
        row(
            "Lập kế hoạch",
            3,
            "review-done",
            "reviewer",
            out="reviews/reviewer-done.md",
            tpl="templates/review.md",
            hof="-",
            done="verify:report",
        ),
    ]
)

print("\n".join(lines_out) + "\n")