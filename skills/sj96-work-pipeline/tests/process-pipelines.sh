#!/bin/sh
# process-pipelines.sh — kiểm tĩnh tài liệu của 15 pipeline mở rộng (Nâng cấp ... Lập kế hoạch) theo hợp đồng chung:
# file pipeline, giá trị `Pipeline:` + tiền tố slug, bảng chọn pipeline (SKILL.md), ma trận giao việc + review bắt buộc
# (orchestration.md), template report loại B, vùng mới trong scope.conf, agent security-auditor, prod-runs.md.
# Chỉ định nghĩa hàm `check_pipelines` (in ✓/✗ như check_process của conformance.sh). Cần biến HERE = thư mục tests/.
# Chạy riêng: sh -c '. skills/sj96-work-pipeline/tests/process-pipelines.sh; HERE=skills/sj96-work-pipeline/tests; check_pipelines'

check_pipelines() {
    W=$(cd "$HERE/.." && pwd); SK=$(cd "$W/.." && pwd); AG="$SK/sj96-workflow-setup/agents"
    O="$W/orchestration.md"; SC="$W/scope.conf"; S="$W/SKILL.md"; CH="$W/reference/pipeline-chooser.md"
    qrow() { grep -F "| $2 |" "$1" | head -n 1; }                     # dòng bảng có ô = $2
    qhas() { case $1 in *"$2"*) return 0 ;; esac; return 1; }
    qwrites() { grep -E "^agent\.$1\.write *=" "$SC" | sed 's/.*=//' | tr ',' '\n' | tr -d ' \r' | grep -qx "$2"; }
    qrep() { if [ -n "$2" ]; then echo "✗ pipelines-$1:$2"; else echo "✓ pipelines-$1"; fi; }

    # Hợp đồng: file | Pipeline | tiền tố slug | loại (A/B) | chạy môi trường thật (prod/-) | review bắt buộc (A) hoặc agent viết report (B)
    LIST='dependency-upgrade|Nâng cấp|dep-|A|-|tech-lead qc-manager technical-consultant solution-architect
migration|Migration|mig-|A|prod|solution-architect tech-lead qc-manager
infra|Hạ tầng|ops-|A|prod|tech-lead solution-architect
deprecation|Gỡ tính năng|rm-|A|-|solution-architect tech-lead qc-manager
performance|Hiệu năng|perf-|A|-|tech-lead solution-architect qc-manager
data-fix|Sửa dữ liệu|data-|A|prod|tech-lead qc-manager
ui-from-design|UI từ thiết kế|ui-|A|-|ui-ux-engineer tech-lead qc-manager
ux-design|Thiết kế UI/UX|ux-|A|-|ui-ux-engineer tech-lead qc-manager
incident|Sự cố|inc-|B|-|analyst implementer
release|Release|rel-|B|prod|verifier implementer
requirement-analysis|Phân tích|req-|B|-|analyst
code-review|Review|rv-|B|-|reviewer
test-run|Kiểm thử|run-|B|-|verifier
security-audit|Audit bảo mật|sec-|B|-|reviewer
planning|Lập kế hoạch|plan-|B|-|analyst'

    # 1 Đủ 15 file pipeline; mỗi file ghi đúng `Pipeline: <giá trị>`, hồ sơ `docs/features/<tiền tố>`, trỏ hàng ma trận;
    #   loại B nói `--stage report`; pipeline chạy trên môi trường thật nhắc `prod-runs.md`.
    b=""
    while IFS='|' read -r f v p k prod who; do
        x="$W/pipelines/$f.md"
        [ -f "$x" ] || { b="$b thiếu pipelines/$f.md;"; continue; }
        grep -qF "Pipeline: $v" "$x" || b="$b $f.md thiếu 'Pipeline: $v';"
        grep -qF "docs/features/$p" "$x" || b="$b $f.md thiếu hồ sơ docs/features/$p...;"
        grep -qF 'Giao việc cho agent' "$x" || b="$b $f.md thiếu dòng Giao việc cho agent;"
        grep -qF 'Không làm' "$x" || b="$b $f.md thiếu mục Không làm;"
        [ "$k" = B ] && { grep -qF -- '--stage report' "$x" || b="$b $f.md (loại B) thiếu verify --stage report;"; }
        [ "$prod" = prod ] && { grep -qF 'prod-runs.md' "$x" || b="$b $f.md chạy môi trường thật nhưng không nhắc prod-runs.md;"; }
    done <<EOF
$LIST
EOF
    qrep files "$b"

    # 2 pipeline-chooser.md: bảng có dòng **<giá trị>** trỏ đúng file; SKILL.md trỏ chooser; slug trong chooser hoặc SKILL.
    b=""
    grep -qF 'pipeline-chooser.md' "$S" || b="$b SKILL.md chưa trỏ reference/pipeline-chooser.md;"
    [ -f "$CH" ] || b="$b thiếu reference/pipeline-chooser.md;"
    while IFS='|' read -r f v p k prod who; do
        r=$(qrow "$CH" "**$v**")
        [ -n "$r" ] || { b="$b pipeline-chooser thiếu dòng **$v**;"; continue; }
        qhas "$r" "pipelines/$f.md" || b="$b pipeline-chooser dòng $v không trỏ pipelines/$f.md;"
        grep -F 'Slug' "$CH" "$S" 2>/dev/null | grep -qF "\`$p" || b="$b slug thiếu tiền tố $p;"
    done <<EOF
$LIST
EOF
    qrep skill-table "$b"

    # 3 orchestration.md: ma trận giao việc có hàng <giá trị>; loại A có dòng review bắt buộc "Pipeline <giá trị>" đủ chuyên gia;
    #   loại B: hàng ma trận nêu agent viết report.
    b=""
    while IFS='|' read -r f v p k prod who; do
        r=$(qrow "$O" "$v")
        [ -n "$r" ] || { b="$b orchestration thiếu hàng ma trận $v;"; continue; }
        if [ "$k" = A ]; then
            rr=$(qrow "$O" "Pipeline $v")
            [ -n "$rr" ] || { b="$b orchestration thiếu dòng review 'Pipeline $v';"; continue; }
            for e in $who; do qhas "$rr" "\`$e\`" || b="$b review $v thiếu $e;"; done
        else
            for e in $who; do qhas "$r" "\`$e\`" || b="$b hàng $v thiếu $e;"; done
        fi
    done <<EOF
$LIST
EOF
    qrep orchestration "$b"

    # 4 Template report loại B: đủ mục `##` bắt buộc (đúng chữ); bảng bắt buộc có cột đúng tên.
    b=""
    rp() {  # $1 = template, còn lại = mục
        t="$W/templates/$1.md"; shift
        [ -f "$t" ] || { b="$b thiếu templates/${t##*/};"; return; }
        for h in "$@"; do grep -qx "## $h" "$t" || b="$b ${t##*/} thiếu '## $h';"; done
    }
    rp report-incident 'Tóm tắt' 'Ảnh hưởng' 'Timeline' 'Root cause' 'Giảm nhẹ' 'Action items'
    rp report-release 'Phạm vi' 'Regression' 'Go/No-go' 'Triển khai' 'Theo dõi sau triển khai' 'Rollback'
    rp report-code-review 'Phạm vi review' 'Phát hiện' 'Kết luận'
    rp report-test-run 'Build và môi trường' 'Phạm vi' 'Kết quả' 'Lỗi' 'Đề xuất go/no-go'
    rp report-security-audit 'Phạm vi' 'Phương pháp' 'Phát hiện' 'Kết luận'
    rp report-planning 'Hạng mục' 'Ước lượng' 'Phụ thuộc' 'Rủi ro'
    grep -qF '| Hạng mục |' "$W/templates/report-incident.md" 2>/dev/null || b="$b report-incident thiếu cột Hạng mục;"
    grep -qF '| Mức |' "$W/templates/report-code-review.md" 2>/dev/null || b="$b report-code-review thiếu cột Mức;"
    grep -qF '**Kết luận:**' "$W/templates/report-code-review.md" 2>/dev/null || b="$b report-code-review thiếu **Kết luận:**;"
    grep -qF '| Mức |' "$W/templates/report-security-audit.md" 2>/dev/null || b="$b report-security-audit thiếu cột Mức;"
    for c in PASS FAIL BLOCKED; do grep -E '^\|' "$W/templates/report-test-run.md" 2>/dev/null | grep -qF "| $c |" || b="$b report-test-run thiếu cột $c;"; done
    grep -qF '| Căn cứ |' "$W/templates/report-planning.md" 2>/dev/null || b="$b report-planning thiếu cột Căn cứ;"
    grep -qF '| Lần | Môi trường | Lệnh / script | User duyệt | Kết quả | Đối soát |' "$W/templates/prod-runs.md" 2>/dev/null || b="$b prod-runs.md thiếu bảng đúng cột;"
    [ -f "$W/templates/design-spec.md" ] || b="$b thiếu templates/design-spec.md;"
    qrep templates "$b"

    # 5 scope.conf: vùng mới đứng trước zone.docs; quyền theo hợp đồng (6 agent gộp — R7, R18, R21, R32, TS-35, TS-95);
    #   không agent nào ghi prodrun, checkpoints.
    b=""
    zl() { grep -nE "^zone\.$1 *=" "$SC" | head -n 1 | cut -d: -f1; }
    d=$(zl docs)
    for z in prodrun report design handoff initgap checkpoints; do
        n=$(zl "$z"); [ -n "$n" ] || { b="$b thiếu zone.$z;"; continue; }
        [ -n "$d" ] && [ "$n" -lt "$d" ] || b="$b zone.$z không đứng trước zone.docs;"
        grep -qE "^desc\.$z *=" "$SC" || b="$b thiếu desc.$z;"
    done
    grep -E '^zone\.prodrun *=' "$SC" | grep -qF 'docs/features/*/prod-runs.md' || b="$b zone.prodrun sai đường dẫn;"
    grep -E '^zone\.report *=' "$SC" | grep -qF 'docs/features/*/report.md' || b="$b zone.report sai đường dẫn;"
    grep -E '^zone\.design *=' "$SC" | grep -qF 'docs/design/**' || b="$b zone.design sai đường dẫn;"
    grep -E '^zone\.handoff *=' "$SC" | grep -qF 'docs/features/*/handoff/**' || b="$b zone.handoff sai đường dẫn;"
    grep -E '^zone\.initgap *=' "$SC" | grep -qF 'docs/init-gap-report.md' || b="$b zone.initgap sai đường dẫn;"
    grep -E '^zone\.checkpoints *=' "$SC" | grep -qF 'docs/features/*/checkpoints.md' || b="$b zone.checkpoints sai đường dẫn;"
    for z in prodrun checkpoints; do
        grep -E '^agent\.[^.]+\.write *=' "$SC" | grep -qE "(=|,) *$z *(,|\$)" && b="$b có agent ghi $z;"
    done
    for a in analyst implementer verifier reviewer; do qwrites "$a" report || b="$b $a không ghi được report;"; done
    qwrites implementer design || b="$b implementer không ghi được design;"
    for a in analyst implementer qc-engineer verifier reviewer; do
        qwrites "$a" handoff || b="$b $a không ghi được handoff;"
        grep -qE "^agent\.$a\.read *= *\*" "$SC" || b="$b $a chưa đọc được *;"
    done
    qwrites analyst initgap || b="$b analyst không ghi được initgap;"
    qwrites reviewer reviews || b="$b reviewer không ghi được reviews;"
    grep -E '^agent\.reviewer\.external *=' "$SC" | grep -qF 'chạy cục bộ công cụ quét' || b="$b reviewer thiếu quét cục bộ ở external;"
    qrep scope "$b"

    # 5 Agent nguồn + playbook lăng kính security-auditor; bảng chủ file; README/setup nói 5 agent.
    b=""
    for a in analyst implementer qc-engineer verifier reviewer; do
        [ -f "$AG/$a.md" ] || b="$b thiếu agents/$a.md;"
    done
    n=$(find "$AG" -maxdepth 1 -name '*.md' ! -name '_*.md' 2>/dev/null | wc -l | tr -d ' ')
    [ "$n" -ge 5 ] || b="$b agents/ ít hơn 5 file;"
    [ -f "$SK/sj96-expert-review/roles/security-auditor.md" ] || b="$b thiếu playbook roles/security-auditor.md;"
    grep -qF '`security-auditor`' "$SK/sj96-expert-review/SKILL.md" || b="$b expert-review SKILL.md chưa có lăng kính security-auditor;"
    grep -qF 'lăng kính' "$O" || b="$b orchestration thiếu mô tả lăng kính;"
    for x in '`report.md`' '`prod-runs.md`' '`docs/design/<slug>/`'; do grep -E '^\| ' "$O" | grep -qF "$x" || b="$b orchestration bảng chủ file thiếu $x;"; done
    grep -F 'Chỉ quay về user' "$O" | grep -qF 'môi trường thật' || b="$b lý do quay về user thiếu duyệt chạy môi trường thật;"
    grep -qF '5 agent' "$SK/sj96-workflow-setup/SKILL.md" || b="$b sj96-workflow-setup/SKILL.md chưa ghi 5 agent;"
    grep -qF '`security-auditor`' "$SK/../README.md" || b="$b README.md chưa liệt kê lăng kính security-auditor;"
    qrep agents "$b"

    # 7 Dọn dẹp + khởi tạo project theo 6 agent (R2, R3, R21, TS-32, TS-115): housekeeping — `analyst` quét, `implementer`
    #   xoá, không còn agent `housekeeper`; project-init — điều phối viên chạy, `analyst` viết docs/init-gap-report.md;
    #   templates/AGENTS.md liệt kê đủ 6 agent + 6 lăng kính, không còn agent đã gộp.
    b=""; HK="$SK/sj96-housekeeping/SKILL.md"; PI="$SK/sj96-project-init/SKILL.md"; TA="$SK/sj96-project-init/templates/AGENTS.md"
    grep -qF 'housekeeper' "$HK" && b="$b housekeeping còn housekeeper;"
    grep -F '**Quét**' "$HK" | grep -qF '`analyst`' || b="$b housekeeping: bước Quét không giao analyst;"
    grep -qF '`implementer` xoá' "$HK" || b="$b housekeeping: không giao implementer xoá;"
    grep -F 'Ai làm' "$PI" | grep -qF 'điều phối viên' || b="$b project-init chưa nói điều phối viên chạy;"
    grep -F 'init-gap-report.md' "$PI" | grep -qF '`analyst`' || b="$b project-init: gap report không do analyst viết;"
    r=$(grep -F '**Agent:**' "$TA")
    for x in analyst implementer qc-engineer verifier reviewer solution-architect tech-lead qc-manager ui-ux-engineer technical-consultant security-auditor 'lăng kính'; do
        qhas "$r" "$x" || b="$b templates/AGENTS.md thiếu $x;"
    done
    for x in planner doc-writer housekeeper; do qhas "$r" "\`$x\`" && b="$b templates/AGENTS.md còn $x;"; done
    qrep cleanup-init-roles "$b"
}
