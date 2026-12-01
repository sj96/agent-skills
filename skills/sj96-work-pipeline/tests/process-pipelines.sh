#!/bin/sh
# process-pipelines.sh — kiểm tĩnh tài liệu của 15 pipeline mở rộng (Nâng cấp ... Lập kế hoạch) theo hợp đồng chung:
# file pipeline, giá trị `Pipeline:` + tiền tố slug, bảng chọn pipeline (SKILL.md), ma trận giao việc + review bắt buộc
# (orchestration.md), template report loại B, vùng mới trong scope.conf, agent security-auditor, prod-runs.md.
# Chỉ định nghĩa hàm `check_pipelines` (in ✓/✗ như check_process của conformance.sh). Cần biến HERE = thư mục tests/.
# Chạy riêng: sh -c '. skills/sj96-work-pipeline/tests/process-pipelines.sh; HERE=skills/sj96-work-pipeline/tests; check_pipelines'

check_pipelines() {
    W=$(cd "$HERE/.." && pwd); SK=$(cd "$W/.." && pwd); AG="$SK/sj96-workflow-setup/agents"
    O="$W/orchestration.md"; SC="$W/scope.conf"; S="$W/SKILL.md"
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
incident|Sự cố|inc-|B|-|analyst doc-writer
release|Release|rel-|B|prod|verifier doc-writer
requirement-analysis|Phân tích|req-|B|-|analyst
code-review|Review|rv-|B|-|tech-lead
test-run|Kiểm thử|run-|B|-|verifier
security-audit|Audit bảo mật|sec-|B|-|security-auditor
planning|Lập kế hoạch|plan-|B|-|planner analyst'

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

    # 2 SKILL.md: bảng chọn pipeline có dòng **<giá trị>** trỏ đúng file + tiền tố slug có trong mục slug hồ sơ.
    b=""
    while IFS='|' read -r f v p k prod who; do
        r=$(qrow "$S" "**$v**")
        [ -n "$r" ] || { b="$b SKILL.md thiếu dòng **$v**;"; continue; }
        qhas "$r" "pipelines/$f.md" || b="$b SKILL.md dòng $v không trỏ pipelines/$f.md;"
        grep -F 'Slug hồ sơ' "$S" | grep -qF "\`$p" || b="$b SKILL.md mục slug thiếu $p;"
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

    # 5 scope.conf: 3 vùng mới đứng trước zone.docs; quyền theo hợp đồng; không agent nào ghi prodrun; agent security-auditor.
    b=""
    zl() { grep -nE "^zone\.$1 *=" "$SC" | head -n 1 | cut -d: -f1; }
    d=$(zl docs)
    for z in prodrun report design; do
        n=$(zl "$z"); [ -n "$n" ] || { b="$b thiếu zone.$z;"; continue; }
        [ -n "$d" ] && [ "$n" -lt "$d" ] || b="$b zone.$z không đứng trước zone.docs;"
        grep -qE "^desc\.$z *=" "$SC" || b="$b thiếu desc.$z;"
    done
    grep -E '^zone\.prodrun *=' "$SC" | grep -qF 'docs/features/*/prod-runs.md' || b="$b zone.prodrun sai đường dẫn;"
    grep -E '^zone\.report *=' "$SC" | grep -qF 'docs/features/*/report.md' || b="$b zone.report sai đường dẫn;"
    grep -E '^zone\.design *=' "$SC" | grep -qF 'docs/design/**' || b="$b zone.design sai đường dẫn;"
    grep -E '^agent\.[^.]+\.write *=' "$SC" | grep -qE '(=|,) *prodrun *(,|$)' && b="$b có agent ghi prodrun;"
    for a in doc-writer verifier analyst planner security-auditor tech-lead qc-manager; do qwrites "$a" report || b="$b $a không ghi được report;"; done
    qwrites ui-ux-engineer design || b="$b ui-ux-engineer không ghi được design;"
    qwrites security-auditor reviews || b="$b security-auditor không ghi được reviews;"
    grep -qE '^agent\.security-auditor\.read *= *\*' "$SC" || b="$b security-auditor chưa đọc được *;"
    grep -qE '^agent\.security-auditor\.external *=' "$SC" || b="$b security-auditor thiếu external;"
    qrep scope "$b"

    # 6 Agent + playbook security-auditor; bảng "mỗi file một chủ" có report.md, prod-runs.md, docs/design; quay về user khi
    #   duyệt từng lần chạy môi trường thật; danh sách agent 15.
    b=""
    [ -f "$AG/security-auditor.md" ] || b="$b thiếu agents/security-auditor.md;"
    grep -qE '^model: *opus' "$AG/security-auditor.md" 2>/dev/null || b="$b security-auditor không ở tầng mạnh (opus);"
    grep -qF -- '--agent security-auditor' "$AG/security-auditor.md" 2>/dev/null || b="$b security-auditor thiếu hook guard-scope;"
    [ -f "$SK/sj96-expert-review/roles/security-auditor.md" ] || b="$b thiếu playbook roles/security-auditor.md;"
    grep -qF '`security-auditor`' "$SK/sj96-expert-review/SKILL.md" || b="$b expert-review SKILL.md chưa có vai security-auditor;"
    grep -qF '`security-auditor`' "$O" || b="$b orchestration bảng Agent thiếu security-auditor;"
    for x in '`report.md`' '`prod-runs.md`' '`docs/design/<slug>/`'; do grep -E '^\| ' "$O" | grep -qF "$x" || b="$b orchestration bảng chủ file thiếu $x;"; done
    grep -F 'Chỉ quay về user' "$O" | grep -qF 'môi trường thật' || b="$b lý do quay về user thiếu duyệt chạy môi trường thật;"
    grep -qF '15 agent' "$SK/sj96-workflow-setup/SKILL.md" || b="$b sj96-workflow-setup/SKILL.md chưa ghi 15 agent;"
    grep -qF '`security-auditor`' "$SK/../README.md" || b="$b README.md chưa liệt kê security-auditor;"
    qrep agents "$b"
}
