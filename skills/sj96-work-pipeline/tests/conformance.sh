#!/bin/sh
# conformance.sh — chạy cùng kịch bản với bản sh và bản PowerShell (nếu máy có), so output từng bước.
# Hai bản phải cho cùng kết quả (cùng tập dòng lỗi, cùng exit code, cùng freeze.ini). Chạy sau mọi lần sửa script.
#   sh tests/conformance.sh            # in bước lệch + kỳ vọng sai; exit 0 = khớp hết
#
# Song song: tiến trình chính chạy lại chính file này thành worker — mỗi cặp (section, bản sh|ps) một worker, thư mục
# fixture riêng (CONF_WORKER). Worker chỉ chạy các bước của section mình và ghi output; tiến trình chính chờ tất cả,
# gom output rồi so sh ↔ ps và kiểm kỳ vọng. Các bước trong một section chạy tuần tự (bước sau dùng trạng thái bước
# trước); section không dùng trạng thái của nhau. Thêm bước dùng trạng thái section khác → đặt vào section đó.
# Section mới: thêm tên vào SECTIONS, đặt `section <tên> [hàm chuẩn bị]` trước các bước của nó.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
SCRIPTS="$HERE/../scripts"
TEMPLATES="$HERE/../templates"
if [ -n "${CONF_WORKER:-}" ]; then T=$CONF_WORKER; mkdir -p "$T"
else
    T=$(mktemp -d 2>/dev/null || mktemp -d -t conf)
    # KEEP=1: giữ thư mục fixture để debug.
    if [ -n "${KEEP:-}" ]; then echo "fixture: $T"; else trap 'chmod -R u+w "$T" 2>/dev/null; rm -rf "$T"' EXIT; fi
fi
FAILS=0
SECTIONS="main plan1 plan2 lintp par tests gauge frz gguard guard gpaths agents install update pipes"
SECTION=main
section() {  # $1 = tên section, $2 = hàm dựng trạng thái đầu section (tuỳ chọn, chỉ worker của section đó chạy)
    SECTION=$1; [ -n "${2:-}" ] && [ "${CONF_SECTION:-}" = "$1" ] && "$2"; return 0
}
setup_login() { for impl in $IMPLS; do write_valid "$T/$impl/$F"; done; }   # feature login hợp lệ (như sau bước plan)

IMPLS="sh"
PS=""
if command -v powershell.exe >/dev/null 2>&1; then PS=powershell.exe; elif command -v pwsh >/dev/null 2>&1; then PS=pwsh; fi
[ -n "$PS" ] && IMPLS="sh ps"
ALL_IMPLS=$IMPLS
[ -n "${CONF_IMPL:-}" ] && IMPLS=$CONF_IMPL
winpath() { if command -v cygpath >/dev/null 2>&1; then cygpath -w "$1"; else printf '%s' "$1"; fi; }

sdir() { case $1 in update-check|setup) printf '%s' "$HERE/../../sj96-workflow-setup/scripts" ;; *) printf '%s' "$SCRIPTS" ;; esac; }
run() {  # $1 = impl, $2 = script (pipeline-check|guard-acceptance|agents-sync|update-check), phần còn lại = tham số (đường dẫn đã chuyển nếu cần)
    impl=$1; script=$2; shift 2
    if [ "$impl" = sh ]; then ${SH:-sh} "$(sdir "$script")/$script.sh" "$@"
    else
        conv=""; for a in "$@"; do case $a in /*) conv="$conv
$(winpath "$a")" ;; *) conv="$conv
$a" ;; esac; done
        printf '%s\n' "$conv" | sed 1d > "$T/args"
        set --; while IFS= read -r a; do set -- "$@" "$a"; done < "$T/args"
        "$PS" -NoProfile -ExecutionPolicy Bypass -File "$(winpath "$(sdir "$script")/$script.ps1")" "$@"
    fi
}

norm() {  # chuẩn hoá output: bỏ \r, thay đường dẫn fixture, sắp xếp (RESULT giữ cuối)
    root=$1
    tr -d '\r' | sed "s|$(winpath "$root" | sed 's/\\/\\\\/g')|<ROOT>|g; s|$root|<ROOT>|g; s|\\\\|/|g" > "$T/norm"
    grep -v '^RESULT:' "$T/norm" | sort
    grep '^RESULT:' "$T/norm"
    return 0
}

collect() {  # tiến trình chính: chờ mọi worker, gom output về $T
    [ -n "${COLLECTED:-}" ] && return 0
    wait; COLLECTED=1
    for w in "$T"/w-*; do [ -d "$w" ] && for f in "$w"/*.out; do [ -f "$f" ] && cp "$f" "$T/"; done; done
    return 0
}
step() {  # $1 = tên bước, $2 = hàm chạy cho 1 impl (nhận impl, root)
    name=$1; fn=$2
    if [ -n "${CONF_WORKER:-}" ]; then
        [ "$SECTION" = "$CONF_SECTION" ] || return 0
        for impl in $IMPLS; do
            out=$($fn "$impl" "$T/$impl" 2>&1); code=$?
            printf '%s\n' "$out" | norm "$T/$impl" > "$T/$impl.$name.out"
            echo "exit=$code" >> "$T/$impl.$name.out"
        done
        return 0
    fi
    collect
    for impl in $IMPLS; do
        [ -f "$T/$impl.$name.out" ] && continue
        FAILS=$((FAILS + 1)); echo "✗ $name: worker $SECTION/$impl không ghi output"; tail -n 20 "$T/w-$SECTION-$impl.log" 2>/dev/null | sed 's/^/    /'
        return 0
    done
    # So và kiểm bằng chuỗi trong shell (không sinh tiến trình con — trên Git Bash mỗi lần fork tốn vài chục ms).
    if [ -n "$PS" ] && [ "$(slurp "$T/sh.$name.out")" != "$(slurp "$T/ps.$name.out")" ]; then
        FAILS=$((FAILS + 1)); echo "✗ $name: sh và ps lệch"; diff "$T/sh.$name.out" "$T/ps.$name.out" | sed 's/^/    /'
    else echo "✓ $name"; fi
}
slurp() {  # in nội dung file bằng read (builtin); dùng trong $(...) của builtin nên không fork lệnh ngoài
    while IFS= read -r l || [ -n "$l" ]; do printf '%s\n' "$l"; done < "$1"
}
OUTN=""; OUTC=""
outc() {  # nạp output bản sh của bước $1 vào OUTC (đệm theo tên bước)
    [ "$OUTN" = "$1" ] && return 0
    OUTN=$1; OUTC=""
    [ -f "$T/sh.$1.out" ] || return 0
    while IFS= read -r l || [ -n "$l" ]; do OUTC="$OUTC$l
"; done < "$T/sh.$1.out"
}
expect() {  # $1 = bước, $2 = chuỗi phải có trong output (bản sh)
    [ -n "${CONF_WORKER:-}" ] && return 0
    outc "$1"
    case $OUTC in *"$2"*) ;; *) FAILS=$((FAILS + 1)); echo "✗ $1: thiếu \"$2\""; printf '%s' "$OUTC" | sed 's/^/    /' ;; esac
}
expect_not() {  # $1 = bước, $2 = chuỗi KHÔNG được có trong output (bản sh)
    [ -n "${CONF_WORKER:-}" ] && return 0
    outc "$1"
    case $OUTC in *"$2"*) FAILS=$((FAILS + 1)); echo "✗ $1: không được có \"$2\"" ;; esac
}

check_meta() {  # kiểm không cần fixture — chạy nền song song với worker, in ✓/✗
    # ---------- tên skill: tiền tố sj96- (tránh trùng skill khác), name = tên thư mục, đúng đặc tả Agent Skills ----------
    bad=""
    for d in "$HERE"/../../*/; do
        d=${d%/}; n=$(basename "$d"); [ -f "$d/SKILL.md" ] || continue
        nm=$(awk 'NR == 1 { next } /^---/ { exit } /^name:/ { sub(/^name:[ 	]*/, ""); sub(/[ 	\r]+$/, ""); print; exit }' "$d/SKILL.md")
        case $nm in sj96-*) ;; *) bad="$bad $n(thiếu tiền tố sj96-)" ;; esac
        [ "$nm" = "$n" ] || bad="$bad $n(name '$nm' khác thư mục)"
        printf '%s' "$nm" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' || bad="$bad $n(name sai đặc tả)"
        # Đặc tả Agent Skills: chỉ các trường name, description, license, compatibility, metadata, allowed-tools;
        # description không chứa thẻ < > (Claude từ chối).
        keys=$(awk 'NR == 1 { next } /^---/ { exit } /^[A-Za-z][A-Za-z-]*:/ { sub(/:.*/, ""); print }' "$d/SKILL.md" | grep -vxE 'name|description|license|compatibility|metadata|allowed-tools' | tr '\n' ' ')
        [ -z "$keys" ] || bad="$bad $n(trường frontmatter lạ: $keys)"
        awk 'NR == 1 { next } /^---/ { exit } /^description:/ && /[<>]/ { f = 1 } END { exit !f }' "$d/SKILL.md" && bad="$bad $n(description có < >)"
        # Lỗi đã gặp (0.0.2): description dạng plain scalar có ": " → YAML báo "nested mappings", npx skills BỎ QUA cả skill.
        # Plain scalar (không nháy) không được chứa ": ", " #", kết thúc bằng ":", hay mở đầu bằng ký tự chỉ thị YAML.
        awk 'NR == 1 { next } /^---/ { exit } /^description:/ { v = $0; sub(/^description:[ \t]*/, "", v)
             if (v ~ /^["\047]/) exit 1
             if (index(v, ": ") || index(v, " #") || v ~ /:[ \t]*$/ || v ~ /^[-?:,\[\]{}#&*!|>%@`]/) { f = 1 } }
             END { exit !f }' "$d/SKILL.md" && bad="$bad $n(description không phải YAML hợp lệ: plain scalar có ': ' / ' #' — viết lại hoặc đặt trong nháy kép)"
    done
    if [ -n "$bad" ]; then echo "✗ skill-names:$bad"; else echo "✓ skill-names"; fi

    # ---------- xuống dòng: script phải checkout bằng LF trên mọi máy (lỗi đã gặp: thiếu .gitattributes → Windows
    # autocrlf đổi .sh sang CRLF, sh chạy hỏng). Kiểm thuộc tính git + file trong cây làm việc không có CR.
    eolbad=""
    if git -C "$HERE" rev-parse --git-dir > /dev/null 2>&1; then
        for f in "$SCRIPTS/pipeline-check.sh" "$SCRIPTS/guard-scope.sh" "$HERE/conformance.sh" "$HERE/../../sj96-workflow-setup/scripts/setup.sh"; do
            a=$(git -C "$HERE" check-attr eol -- "$f" | sed 's/.*: eol: //'); [ "$a" = lf ] || eolbad="$eolbad ${f##*/}(eol=$a)"
        done
    fi
    for f in "$SCRIPTS"/*.sh "$HERE"/*.sh "$HERE"/../../sj96-workflow-setup/scripts/*.sh "$HERE"/../../../install.sh; do
        if grep -q "$(printf '\r')\$" "$f"; then eolbad="$eolbad ${f##*/}(CRLF)"; fi
    done
    if [ -n "$eolbad" ]; then echo "✗ eol:$eolbad"; else echo "✓ eol"; fi

    # ---------- phiên bản: VERSION của sj96-workflow-setup = mục mới nhất trong CHANGELOG.md ----------
    V=$(tr -d ' \r\n' < "$HERE/../../sj96-workflow-setup/VERSION")
    if ! printf '%s' "$V" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then echo "✗ version: VERSION '$V' không phải x.y.z"
    elif [ "$(grep -m1 -E '^## \[[0-9]+\.[0-9]+\.[0-9]+\]' "$HERE/../../../CHANGELOG.md" | sed 's/^## \[\([^]]*\)\].*/\1/')" != "$V" ]; then
        echo "✗ version: mục phiên bản mới nhất trong CHANGELOG.md khác VERSION ($V)"
    else echo "✓ version ($V)"; fi
}

check_process() {  # kiểm tĩnh tài liệu quy trình (không fixture) — mỗi kiểm chặn một mâu thuẫn đã gặp tái diễn, in ✓/✗
    W=$(cd "$HERE/.." && pwd); SK=$(cd "$W/.." && pwd); AG="$SK/sj96-workflow-setup/agents"; O="$W/orchestration.md"; SC="$W/scope.conf"
    prow() { grep -F "| $2 |" "$1" | head -n 1; }                 # dòng bảng có ô đầu = $2
    pcell() { printf '%s' "$1" | awk -F'|' -v n="$2" '{ print $(n + 1) }'; }   # ô thứ $2 của dòng bảng
    phas() { case $1 in *"$2"*) return 0 ;; esac; return 1; }
    pbefore() { case $1 in *"$2"*"$3"*) return 0 ;; esac; return 1; }        # $2 xuất hiện trước $3 trong $1
    pwrites() { grep -E "^agent\.$1\.write *=" "$SC" | sed 's/.*=//' | tr ',' '\n' | tr -d ' \r' | grep -qx "$2"; }
    prep() { if [ -n "$2" ]; then echo "✗ process-$1:$2"; else echo "✓ process-$1"; fi; }

    # 1 (S2) Dọn dẹp phải đi qua cổng như mọi pipeline có acceptance: analyst + test-designer + reviewer-plan + freeze;
    #   housekeeping SKILL.md cùng thứ tự; bảng chọn pipeline có 2 checkpoint.
    b=""; r=$(prow "$O" "Dọn dẹp")
    for x in '`analyst`' '`test-designer`' '`tech-lead`' 'reviewer-plan' 'verify --stage plan' 'freeze' '`verifier`'; do phas "$r" "$x" || b="$b orchestration thiếu $x;"; done
    for x in 'analyst' 'test-designer' 'reviewer-plan' 'freeze'; do grep -qF "$x" "$SK/sj96-housekeeping/SKILL.md" || b="$b housekeeping thiếu $x;"; done
    r=$(prow "$W/SKILL.md" "**Dọn dẹp**"); [ "$(pcell "$r" 4 | grep -o 'checkpoint\|sau ' | wc -l)" -ge 2 ] || b="$b SKILL.md Dọn dẹp cần 2 checkpoint;"
    prep cleanup-gates "$b"

    # 2 (S2) test-designer viết acceptance SAU khi analyst có bảng ảnh hưởng + mức ảnh hưởng (bước 3) — không song song
    #   với solution-architect ngay sau checkpoint 1 (phụ thuộc ngược). Ô Kiến trúc/acceptance: analyst đứng trước test-designer.
    b=""
    for p in Feature "Sửa lỗi" Refactor; do c=$(pcell "$(prow "$O" "$p")" 3); pbefore "$c" '`analyst`' '`test-designer`' || b="$b $p: test-designer trước analyst;"; done
    grep -E '^checkpoint 1' "$O" | grep -qF 'test-designer' && b="$b sơ đồ: test-designer rẽ nhánh ngay sau checkpoint 1;"
    prep acceptance-order "$b"

    # 3 (S3) phản hồi ở checkpoint 2 đổi file kế hoạch → reviewer-plan cũ → freeze FAIL: phải có vòng soát lại;
    #   rủi ro S2 xin user chấp nhận TRƯỚC reviewer-plan.
    b=""
    grep 'phản hồi' "$O" | grep -qF 'reviewer-plan' || b="$b thiếu vòng phản hồi checkpoint → reviewer-plan;"
    grep -F 'Chỉ quay về user' "$O" | grep -qF 'S2' || b="$b lý do quay về user thiếu chấp nhận rủi ro S2;"
    prep checkpoint-review "$b"

    # 4 (S3) verifier chạy verify --stage done trước reviewer-done → luôn FAIL nếu không nói rõ lỗi nào được phép còn;
    #   verifier bị cấm `pipeline-check fix` nên description không được bảo "chạy fix".
    b=""
    grep -qF 'reviewer-done' "$AG/verifier.md" || b="$b verifier.md không nói lỗi reviewer-done được phép còn;"
    grep -E '^description:' "$AG/verifier.md" | grep -qE 'fix/|chạy fix' && b="$b description verifier bảo chạy fix;"
    prep verifier-done "$b"

    # 5 (S3) spike: mỗi agent một file trong docs/spikes/<ngày>-<slug>/, có quyền ghi; không code thử trên branch (hook cấm checkout).
    b=""
    pwrites technical-consultant spike || b="$b technical-consultant không ghi được spike;"
    pwrites solution-architect spike || b="$b solution-architect không ghi được spike;"
    grep -qF 'docs/spikes/<yyyymmdd>-<slug>/' "$W/pipelines/spike.md" || b="$b spike.md thiếu thư mục mỗi agent một file;"
    grep -qi 'branch riêng' "$W/pipelines/spike.md" && b="$b spike.md còn code thử trên branch riêng;"
    grep -qF 'docs/spikes/' "$AG/technical-consultant.md" || b="$b technical-consultant.md chưa trỏ docs/spikes/;"
    prep spike "$b"

    # 6 (S3) file kế hoạch (analysis, acceptance, spec bước 4, ADR bước 3, reviews) không ghi changelog của feature
    #   (agent không có quyền, script đòi Task); pipeline Thiết kế test ghi CHANGELOG.md project.
    b=""
    for f in "$SK/../AGENTS.md" "$W/templates/changelog.md" "$W/steps/6-8-trien-khai-release.md"; do grep -qiF 'file kế hoạch' "$f" || b="$b ${f##*/} thiếu ngoại lệ file kế hoạch;"; done
    grep -qF 'CHANGELOG.md' "$W/pipelines/test-design.md" && grep -F 'CHANGELOG.md' "$W/pipelines/test-design.md" | grep -qF 'điều phối viên' || b="$b test-design.md: ai ghi CHANGELOG.md;"
    prep changelog-plan-files "$b"

    # 7 (S3) docs/debt.md một chủ (điều phối viên): không agent nào có quyền ghi debt, không agent nào được bảo ghi debt
    #   trực tiếp; bảng "mỗi file một chủ" có dòng docs/debt.md.
    b=""
    grep -E '^agent\.[^.]+\.write *=' "$SC" | grep -qE '(=|,) *debt *(,|$)' && b="$b scope.conf còn agent ghi debt;"
    for f in "$AG"/*.md "$W"/steps/*.md "$W"/pipelines/*.md "$SK/../AGENTS.md" "$SK"/sj96-housekeeping/SKILL.md "$SK"/sj96-mobile-automation/SKILL.md "$SK"/sj96-web-automation/SKILL.md; do
        grep -F 'docs/debt.md' "$f" | grep -F 'ghi' | grep -qvF 'điều phối viên' && b="$b ${f##*/skills/} bảo agent ghi docs/debt.md;"
    done
    grep -qE '^\| `docs/debt\.md` \|' "$O" || b="$b orchestration thiếu chủ docs/debt.md;"
    prep debt-owner "$b"

    # 8 (S3) tasks.md sau freeze chỉ điều phối viên (+ verifier lượt cuối) ghi: analyst rà ngược trả đề xuất,
    #   housekeeper không có quyền plan, agent triển khai không tự ghi tasks.md "Phát sinh".
    b=""
    pwrites housekeeper plan && b="$b housekeeper có quyền plan;"
    grep -qiF 'sau `freeze`' "$AG/analyst.md" || b="$b analyst.md chưa nói sau freeze chỉ trả đề xuất;"
    grep -qE 'ghi vào tasks\.md|thêm dòng vào bảng' "$W/steps/6-8-trien-khai-release.md" && b="$b steps 6 bảo agent tự ghi tasks.md/analysis;"
    prep tasks-owner "$b"

    # 9 (S3) Tài liệu: script bắt reviewer-plan — tài liệu phải nói; ADR + solution-architect chỉ khuyến nghị.
    b=""
    grep -qF 'reviewer-plan' "$W/pipelines/docs.md" || b="$b docs.md thiếu reviewer-plan;"
    phas "$(prow "$O" "Tài liệu")" 'reviewer-plan' || b="$b orchestration hàng Tài liệu thiếu reviewer-plan;"
    prep docs-gates "$b"

    # 10 (S3) Thiết kế test: luôn có hồ sơ docs/features/test-<slug>/ (chỗ ghi reviews/); chia ∥ mỗi module một file + dải TS-id.
    b=""
    grep -qF 'docs/features/test-<slug>/' "$W/pipelines/test-design.md" || b="$b test-design.md thiếu hồ sơ test-<slug>;"
    phas "$(prow "$O" "Thiết kế test")" 'dải TS' || b="$b orchestration Thiết kế test thiếu dải TS-id khi chia ∥;"
    prep test-design-files "$b"

    # 11 (S3) thư mục/tag spec theo <tính năng> (field Tính năng:), không theo slug hồ sơ (sai với bug-*/auto-*/refactor-*).
    b=$(grep -rlF --include='*.md' --include='*.toml' 'specs/<nhóm>/<slug>' "$SK" "$SK/../AGENTS.md" 2>/dev/null | sed 's|.*/skills/||' | tr '\n' ' ')
    grep -rqE --include='*.md' --include='*.toml' 'tag slug|thư mục tính năng = slug' "$SK" && b="$b tag/thư mục spec = slug;"
    prep spec-feature-dir "${b:+ $b}"

    # 12 (S3) Sửa lỗi: test tái hiện viết SAU khi analyst có luồng lỗi, gắn T1 (changelog cần T-id).
    b=""; c=$(pcell "$(prow "$O" "Sửa lỗi")" 2)
    phas "$c" '∥ `implementer`' && b="$b implementer chạy song song analyst;"
    grep -qF 'T1' "$W/pipelines/bugfix.md" || b="$b bugfix.md chưa gắn test tái hiện vào T1;"
    prep bugfix-repro "$b"

    # 13 (S3) Automation bước 8 (scenario nguồn trỏ sang spec) phải có người làm: test-designer.
    b=""
    grep -E '^\| 8 \|' "$W/pipelines/automation.md" | grep -qF 'test-designer' || b="$b automation.md bước 8 chưa giao test-designer;"
    phas "$(prow "$O" "Automation")" 'test-designer' || b="$b orchestration Automation thiếu test-designer;"
    prep automation-source "$b"

    # 15 (S4) chú thích/lệnh nhất quán: solution-architect của Sửa lỗi chỉ khi mức Cao (không theo Công nghệ mới);
    #   lệnh của điều phối viên giống nhau ở SKILL.md và orchestration; quét Dọn dẹp ∥ mỗi nhóm một file report.
    b=""
    phas "$(prow "$O" "Sửa lỗi")" 'solution-architect`²' && b="$b Sửa lỗi dùng ² cho solution-architect;"
    for x in freeze restart cleanup merge-changelog; do
        grep -F 'Session chính' "$O" | grep -qF "$x" || b="$b orchestration thiếu lệnh $x;"
        grep -F 'Session chính' "$W/SKILL.md" | grep -qF "$x" || b="$b SKILL.md thiếu lệnh $x;"
    done
    grep -qF 'report-<nhóm>' "$AG/housekeeper.md" || b="$b housekeeper.md thiếu report-<nhóm>;"
    grep -qF 'report-<nhóm>' "$SK/sj96-housekeeping/SKILL.md" || b="$b housekeeping thiếu report-<nhóm>;"
    prep consistency "$b"
}

check_unc() {  # $1 = thư mục script. Lỗi đã gặp: dò ngược tới "/" rồi ghép "//docs/pipeline.conf" — Git Bash coi là
    # đường dẫn mạng UNC, mỗi lần gọi chờ 3–5 s. Kiểm bằng trace (tất định, không đo thời gian): không lệnh nào test "//docs".
    tr=$( { cd / && sh -x "$1/pipeline-check.sh" lint; } 2>&1
          printf '{"tool_name":"Edit","cwd":"/","tool_input":{"file_path":"x.md"}}' | { cd / && sh -x "$1/guard-acceptance.sh" --client claude; } 2>&1 )
    case $tr in
        *//docs/*) echo "✗ unc: dò project tới / ghép thành //docs/... (đường dẫn UNC trên Git Bash)"; printf '%s\n' "$tr" | grep -F '//docs/' | head -n 3 | sed 's/^/    /' ;;
        */docs/pipeline.conf*) echo "✓ unc" ;;
        *) echo "✗ unc: trace không có lần kiểm /docs/pipeline.conf nào — test không còn chạm tới vòng dò project"; printf '%s\n' "$tr" | tail -n 5 | sed 's/^/    /' ;;
    esac
}

host_impls() {  # $1 = tên thư mục riêng → HIMPLS = bản chạy được trên máy này cho check_setup/check_install, FAKEBIN
    # setup.sh/install.sh từ chối Git Bash (`ln -s` mặc định tạo bản copy) — để kiểm logic bản sh trên Windows: giả uname
    # (Linux) trên PATH + bật symlink thật (MSYS=winsymlinks:nativestrict), chỉ khi máy cho tạo symlink. Không đụng HOME thật.
    HIMPLS=""; FAKEBIN=""
    case $(uname -s) in
        MINGW*|MSYS*|CYGWIN*)
            [ -n "$PS" ] && HIMPLS="ps"
            fb="$T/fakebin-$1"; mkdir -p "$fb" "$T/lnk-$1/d"
            printf '#!/bin/sh\necho Linux\n' > "$fb/uname"; chmod +x "$fb/uname"
            if MSYS=winsymlinks:nativestrict ln -s "$T/lnk-$1/d" "$T/lnk-$1/l" 2>/dev/null && [ -L "$T/lnk-$1/l" ]; then
                HIMPLS="$HIMPLS sh"; FAKEBIN="$fb:"
            fi ;;
        *) HIMPLS="sh" ;;
    esac
}
hrun() {  # $1 = impl, $2 = script không đuôi (.sh/.ps1), $3 = HOME giả, còn lại = tham số → output (bỏ \r) + "exit=<mã>"
    _i=$1; _s=$2; _h=$3; shift 3
    if [ "$_i" = ps ]; then _o=$(GUARD_HOME=$(winpath "$_h") "$PS" -NoProfile -ExecutionPolicy Bypass -File "$(winpath "$_s.ps1")" "$@" 2>&1)
    else _o=$(PATH="$FAKEBIN$PATH" MSYS=winsymlinks:nativestrict GUARD_HOME=$_h sh "$_s.sh" "$@" 2>&1); fi
    _c=$?; printf '%s\nexit=%s\n' "$_o" "$_c" | tr -d '\r'
}
hmklink() {  # $1 = impl, $2 = link, $3 = đích (thư mục) — junction (ps) hoặc symlink (sh)
    if [ "$1" = ps ]; then "$PS" -NoProfile -Command "New-Item -ItemType Junction -Path '$(winpath "$2")' -Target '$(winpath "$3")' | Out-Null"
    else MSYS=winsymlinks:nativestrict ln -s "$3" "$2"; fi
}
hrmlink() {  # $1 = impl, $2 = link — gỡ link, không đụng đích
    if [ "$1" = ps ]; then "$PS" -NoProfile -Command "[IO.Directory]::Delete('$(winpath "$2")')"; else rm "$2"; fi
}
has() { case $2 in *"$3"*) ;; *) bad="$bad
    [$CI/$1] thiếu: $3" ;; esac; }
hasnt() { case $2 in *"$3"*) bad="$bad
    [$CI/$1] không được có: $3" ;; esac; }
fact() { bad="$bad
    [$CI/$1] $2"; }

check_setup() {  # setup của sj96-workflow-setup trên HOME giả — chạy mọi bản chạy được trên máy (host_impls), cùng kịch
    # bản, cùng kỳ vọng (không so output sh ↔ ps vì link khác loại). Lỗi đã gặp: link agent cũ/hỏng không nhận ra, hook cài
    # cho công cụ không có hook, thông báo target thiếu opencode/copilot; xoá/ghi đè file agent của user chỉ vì có chuỗi
    # marker ở đâu đó; thay junction của user tới ~/dotfiles/.claude/agents; --targets "claude, codex" (có dấu cách) không
    # cài hook codex (bản sh); gỡ còn để lại "hooks": {...[]} và ~/.codex/hooks.json do setup tạo.
    host_impls "setup-$1"; bad=""
    # $1 = bản cần chạy (ps|sh) — mỗi bản một job nền riêng để chạy song song.
    case " $HIMPLS " in *" $1 "*) HIMPLS=$1 ;; *) echo "✓ setup-$1 (bỏ qua: bản $1 không chạy được trên máy này)"; return 0 ;; esac
    for CI in $HIMPLS; do setup_case "$CI"; done
    if [ -n "$bad" ]; then echo "✗ setup-$1:$bad"; else echo "✓ setup-$1"; fi
}
setup_case() {  # $1 = impl
    i=$1; h="$T/setup-home-$i"; S="$HERE/../../sj96-workflow-setup/scripts/setup"
    mkdir -p "$h/.claude/agents" "$h/.config/opencode/agents"
    printf 'agent của user\n' > "$h/.config/opencode/agents/planner.md"
    printf -- '---\n# Sinh bởi agents-sync từ sj96-workflow-setup/agents/old.md — không sửa tay; sửa file nguồn rồi chạy lại agents-sync.\ndescription: x\n---\n' > "$h/.config/opencode/agents/old.md"
    su() { hrun "$i" "$S" "$h" "$@"; }
    # 1. Tự phát hiện (.claude + .config/opencode); link bản cũ (<repo>/.claude/agents) đã hỏng → thay
    mkdir -p "$h/gone/.claude/agents"; hmklink "$i" "$h/.claude/agents/workflow" "$h/gone/.claude/agents"; rm -rf "$h/gone"
    o=$(su)
    has 1 "$o" "[claude] linked   agents"; has 1 "$o" "[opencode] copied   agent analyst.md"
    has 1 "$o" "[opencode] skip     agent planner.md"; has 1 "$o" "[opencode] removed  agent old.md (không còn trong bộ skill)"
    has 1 "$o" "đã cài agent + hook cho claude,opencode"; hasnt 1 "$o" "[cursor]"; hasnt 1 "$o" "[codex]"; hasnt 1 "$o" "[copilot]"
    [ -e "$h/.codex" ] && fact 1 "cài hook cho codex dù máy không có ~/.codex"
    grep -q 'guard-acceptance' "$h/.claude/settings.json" 2>/dev/null || fact 1 "chưa cài hook guard-acceptance cho claude"
    # 2. Chạy lại: không đổi gì
    o=$(su); has 2 "$o" "[claude] ok       agents"; has 2 "$o" "[opencode] ok       agent analyst.md"
    # 3. Target không hợp lệ
    o=$(su --targets claude,xyz); has 3 "$o" "Target 'xyz' không hợp lệ (claude, cursor, codex, opencode, copilot)"
    # 4. Gỡ: file của user giữ nguyên; không để lại "hooks" rỗng
    o=$(su --uninstall); has 4 "$o" "[claude] removed  agents"; has 4 "$o" "[opencode] removed  agent analyst.md"
    [ -f "$h/.config/opencode/agents/planner.md" ] || fact 4 "xoá mất file agent của user"
    grep -q 'guard-acceptance' "$h/.claude/settings.json" 2>/dev/null && fact 4 "hook guard-acceptance còn sau khi gỡ"
    grep -q '"hooks"' "$h/.claude/settings.json" 2>/dev/null && fact 4 "còn khoá \"hooks\" rỗng sau khi gỡ: $(tr -d '\r\n ' < "$h/.claude/settings.json")"
    # 5. Link của bộ skill tên cũ (tiền tố khác, còn tồn tại) → thay
    mkdir -p "$h/x/shi-workflow-setup/agents"; hmklink "$i" "$h/.claude/agents/workflow" "$h/x/shi-workflow-setup/agents"
    o=$(su --targets claude); has 5 "$o" "[claude] linked   agents"
    su --uninstall --targets claude > /dev/null
    # 6. Thư mục của user cùng tên → không đụng
    mkdir -p "$h/.claude/agents/workflow"; o=$(su --targets claude); has 6 "$o" "[claude] skip     agents"
    rm -rf "$h/.claude/agents/workflow"
    # 7. Link của user tới thư mục agent khác (~/dotfiles/.claude/agents, không phải repo bộ skill) → không đụng, cả khi gỡ
    mkdir -p "$h/dotfiles/.claude/agents"; printf 'x\n' > "$h/dotfiles/install.sh"; hmklink "$i" "$h/.claude/agents/workflow" "$h/dotfiles/.claude/agents"
    o=$(su --targets claude); has 7 "$o" "[claude] skip     agents"; hasnt 7 "$o" "[claude] linked"
    o=$(su --uninstall --targets claude); hasnt 7 "$o" "[claude] removed  agents"
    [ -d "$h/.claude/agents/workflow" ] && [ -d "$h/dotfiles/.claude/agents" ] || fact 7 "mất link/thư mục dotfiles của user"
    hrmlink "$i" "$h/.claude/agents/workflow"
    # 7b. Link hỏng trỏ nơi khác → không đụng
    mkdir -p "$h/nowhere/other"; hmklink "$i" "$h/.claude/agents/workflow" "$h/nowhere/other"; rm -rf "$h/nowhere"
    o=$(su --targets claude); has 7b "$o" "[claude] skip     agents"
    hrmlink "$i" "$h/.claude/agents/workflow"
    # 7c. Bản clone bố cục cũ của repo này (<repo>/.claude/agents, có install.sh + .claude/skills/*work-pipeline) → thay
    mkdir -p "$h/oldrepo/.claude/agents" "$h/oldrepo/.claude/skills/work-pipeline"; : > "$h/oldrepo/.claude/skills/work-pipeline/SKILL.md"
    : > "$h/oldrepo/install.sh"; hmklink "$i" "$h/.claude/agents/workflow" "$h/oldrepo/.claude/agents"
    o=$(su --targets claude); has 7c "$o" "[claude] linked   agents"
    su --uninstall --targets claude > /dev/null
    # 8. File agent của user có chuỗi marker ở thân (không phải dòng header) / header của agent khác → không ghi đè, không xoá
    mkdir -p "$h/.cursor/agents" "$h/.codex/agents"
    printf 'agent của tôi\n# Sinh bởi agents-sync từ sj96-workflow-setup/agents/analyst.md — không sửa tay\n' > "$h/.cursor/agents/analyst.md"
    printf -- '---\n# Sinh bởi agents-sync từ sj96-workflow-setup/agents/analyst.md — không sửa tay\n---\nplanner của tôi\n' > "$h/.cursor/agents/planner.md"
    printf 'ghi chú\n# Sinh bởi agents-sync từ sj96-workflow-setup/agents/zz-user.md\n' > "$h/.cursor/agents/zz-user.md"
    printf '# Sinh bởi agents-sync từ sj96-workflow-setup/agents/analyst.md — bản cũ\nname = "analyst"\n' > "$h/.codex/agents/analyst.toml"
    mkdir -p "$h/keep"; cp "$h/.cursor/agents/analyst.md" "$h/.cursor/agents/planner.md" "$h/.cursor/agents/zz-user.md" "$h/keep/"
    o=$(su --targets cursor,codex)
    has 8 "$o" "[cursor] skip     agent analyst.md"; has 8 "$o" "[cursor] skip     agent planner.md"; has 8 "$o" "[codex] copied   agent analyst.toml"
    hasnt 8 "$o" "zz-user.md"
    o=$(su --uninstall --targets cursor,codex); has 8 "$o" "[codex] removed  agent analyst.toml"
    for n in analyst.md planner.md zz-user.md; do cmp -s "$h/keep/$n" "$h/.cursor/agents/$n" || fact 8 "file của user .cursor/agents/$n bị ghi đè/xoá"; done
    [ -e "$h/.codex/agents/analyst.toml" ] && fact 8 "không gỡ agent codex của bộ skill"
    [ -e "$h/.codex/hooks.json" ] && fact 8 "gỡ còn để lại ~/.codex/hooks.json do setup tạo: $(tr -d '\r\n ' < "$h/.codex/hooks.json")"
    [ -e "$h/.cursor/hooks.json" ] && fact 8 "gỡ còn để lại ~/.cursor/hooks.json do setup tạo: $(tr -d '\r\n ' < "$h/.cursor/hooks.json")"
    # 9. --targets có dấu cách: chuẩn hoá một lần (trim, bỏ rỗng, bỏ trùng) — hook codex phải được cài/gỡ như agent
    o=$(su --targets "claude, codex,,codex"); has 9 "$o" "đã cài agent + hook cho claude,codex"
    grep -q 'guard-acceptance' "$h/.codex/hooks.json" 2>/dev/null && grep -q 'update-check' "$h/.codex/hooks.json" 2>/dev/null || fact 9 "--targets \"claude, codex\" không cài hook codex"
    o=$(su --uninstall --targets " claude , codex "); has 9 "$o" "đã gỡ agent + hook cho claude,codex"
    [ -e "$h/.codex/hooks.json" ] && fact 9 "gỡ --targets \" claude , codex \" còn để lại ~/.codex/hooks.json"
    grep -q '"hooks"' "$h/.claude/settings.json" 2>/dev/null && fact 9 "gỡ còn khoá \"hooks\" trong settings.json"
}

check_installer() {  # install.ps1 / install.sh từ bản copy của repo ở đường dẫn có [ ] và dấu cách, HOME giả (GUARD_HOME).
    # Lỗi đã gặp: `install.ps1 -Targets claude,codex` (qua -File) bind thành một chuỗi → không link skill nào mà vẫn cài
    # agent + hook; target không hợp lệ không dừng; đường dẫn có [ ] (Get-ChildItem không -LiteralPath) → không thấy skill;
    # output của agents-sync bị nuốt → lỗi chỉ hiện "agents-sync lỗi" không có dòng ERROR.
    host_impls "installer-$1"; bad=""
    # $1 = bản cần chạy (ps|sh) — mỗi bản một job nền riêng để chạy song song.
    case " $HIMPLS " in *" $1 "*) HIMPLS=$1 ;; *) echo "✓ installer-$1 (bỏ qua: bản $1 không chạy được trên máy này)"; return 0 ;; esac
    R="$T/inst[1] repo $1"; mkdir -p "$R"
    cp -R "$HERE/../../../skills" "$HERE/../../../install.sh" "$HERE/../../../install.ps1" "$R/"
    for CI in $HIMPLS; do installer_case "$CI"; done
    if [ -n "$bad" ]; then echo "✗ installer-$1:$bad"; else echo "✓ installer-$1"; fi
}
installer_case() {  # $1 = impl
    i=$1; h="$T/inst-home-$i"; h2="$T/inst-home2-$i"; mkdir -p "$h" "$h2"
    ins() {  # $1 = HOME giả, $2 = targets, $3 = u → gỡ
        if [ "$i" = ps ]; then hrun ps "$R/install" "$1" -Targets "$2" ${3:+-Uninstall}
        else hrun sh "$R/install" "$1" --targets "$2" ${3:+--uninstall}; fi
    }
    # 1. Danh sách target có dấu phẩy + dấu cách → link đúng các tool, cài agent + hook
    o=$(ins "$h" "claude, codex")
    has 1 "$o" "[claude] linked  sj96-work-pipeline"; has 1 "$o" "[codex] linked  sj96-work-pipeline"; has 1 "$o" "exit=0"
    hasnt 1 "$o" "[cursor]"; hasnt 1 "$o" "không hợp lệ"
    [ -e "$h/.claude/agents/workflow" ] || fact 1 "chưa link agent cho claude"
    grep -q 'guard-acceptance' "$h/.codex/hooks.json" 2>/dev/null || fact 1 "chưa cài hook codex"
    # 2. Chạy lại: không đổi gì
    o=$(ins "$h" "claude, codex"); has 2 "$o" "[claude] ok      sj96-work-pipeline"; has 2 "$o" "exit=0"
    # 3. Target không hợp lệ → dừng trước khi làm gì
    o=$(ins "$h2" "claude,xyz"); has 3 "$o" "Target 'xyz' không hợp lệ (dùng claude, codex, cursor)"; hasnt 3 "$o" "exit=0"
    [ -z "$(ls -A "$h2")" ] || fact 3 "target không hợp lệ mà vẫn ghi vào HOME: $(ls -A "$h2" | tr '\n' ' ')"
    # 4. agents-sync lỗi → hiện dòng ERROR, exit ≠ 0
    printf -- '---\nname: zz-bad\ndescription: x\n---\n\nthân\n' > "$R/skills/sj96-workflow-setup/agents/zz-bad.md"
    o=$(ins "$h" "claude"); has 4 "$o" "ERROR skills/sj96-workflow-setup/agents/zz-bad.md"; hasnt 4 "$o" "exit=0"
    rm -f "$R/skills/sj96-workflow-setup/agents/zz-bad.md"
    # 5. Gỡ
    o=$(ins "$h" "claude, codex" u); has 5 "$o" "[claude] removed sj96-work-pipeline"; has 5 "$o" "[codex] removed sj96-work-pipeline"
    [ -e "$h/.claude/agents/workflow" ] && fact 5 "còn link agent sau khi gỡ"
    grep -q 'guard-acceptance' "$h/.claude/settings.json" 2>/dev/null && fact 5 "còn hook sau khi gỡ"
}

# ---------- fixture ----------
build() {  # $1 = root
    r=$1; f="$r/docs/features/login"
    mkdir -p "$f" "$r/src/features/payment" "$r/src/features/login/ui" "$r/src/utils" "$r/docs/knowledge/lessons"
    cp "$TEMPLATES/feature-analysis.md" "$f/analysis.md"
    cp "$TEMPLATES/acceptance.md" "$f/acceptance.md"
    cp "$TEMPLATES/task-breakdown.md" "$f/tasks.md"
    cat > "$r/docs/pipeline.conf" <<'EOF'
# test fixture
lint.ok = echo fine
lint.bad = echo a&& echo b&& exit 3
fix.imports = echo sorted
fix.format = echo c&& exit 4
mutation.core = echo Final mutation score of 100 is greater than or equal to break threshold&& exit 1
mutation.core.pass = greater than or equal to break threshold
mutation.low = echo score 10 below&& exit 1
structure.required = src
structure.required = src/core
structure.forbidden = src/**/utils
structure.naming = src/**/*.py => ^[a-z_]+\.py$
structure.each_dir_has = src/features/* => README.md
comments.include = src/**/*.ts
comments.include = src/**/*.py
scale.profile = M
scale.src = src
scale.feature_glob = src/features/*
scale.max_features = 1
scale.max_files_per_feature = 2
scale.max_depth = 3
frozen = lint.cfg
specs.dir = specs
specs.impl = tests
EOF
    echo "rule=1" > "$r/lint.cfg"
    mkdir -p "$r/specs/concepts" "$r/tests"
    cat > "$r/specs/login.spec" <<'EOF'
# Đăng nhập OTP

Tags: login, mobile

* mở app ở màn đăng nhập

## đăng nhập với OTP đúng vào Home
Tags: ts-01, s1, a2, smoke
* nhập số điện thoại "0912345678"
* bấm "Tiếp tục"
* nhập mã OTP "123456"
* kiểm tra màn "Home" hiển thị

## chưa viết step
Tags: ts-09, s2, a3

## TS-03 đăng nhập lại sau khi hết phiên
Tags: P1, đăng-nhập
* Màn "Login" hiển thị

## trùng tag
Tags: ts-01
* nhập số điện thoại "0999999999"
* bấm "Tiếp tục"
* nhập mã OTP "000000"

## nhiều id
Tags: ts-05, ts-06
* chờ "2" giây
___
* Đóng app
EOF
    mkdir -p "$r/specs/thanh-toan/chuyen-tien/qua-sau" "$r/specs/Login"
    printf '# x

## chuyển tiền nội bộ thành công
Tags: ts-01
* mở app
' > "$r/specs/thanh-toan/chuyen-tien/qua-sau/chuyen-noi-bo.spec"
    printf '# x

## đăng nhập thành công
Tags: ts-01
* mở app
' > "$r/specs/Login/test.spec"
    cat > "$r/specs/concepts/login.cpt" <<'EOF'
# đăng nhập bằng số <phone> và OTP <otp>
* nhập số điện thoại <phone>
* bấm "Tiếp tục"
* nhập mã OTP <otp>

# Đăng nhập lại
* mở app

# đăng nhập bằng số <a> và OTP <b>
* nhập số điện thoại <a>
EOF
    cat > "$r/tests/login_steps.ts" <<'EOF'
  @Step('nhập số điện thoại <phone>')
  @Step("Bấm nút <name>")
  @Step('kiểm tra màn <name> hiển thị')
EOF
    cat > "$r/docs/conventions.md" <<'EOF'
# Demo — Conventions
## 2. Kiến trúc
| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| ARCH-01 | ui không import data | S2 | ok: no-ui-data |
| ARCH-02 | Không import vòng | S2 | depcruise: no-circular |
## 3. Cấu trúc thư mục
| Muốn thêm | Đặt ở | Ví dụ |
|---|---|---|
| Màn hình | `src/features/<feature>/ui/` | |
| ID | Rule | Mức độ | Kiểm bằng |
|---|---|---|---|
| DIR-01 | Có src | S3 | structure.required |
| DIR-02 | Không debug file | S5 | structure.ignored |
| DIR-04 | README mỗi feature | S3 | structure.each_dir_has |
## 4. Naming
| ID | Đối tượng | Quy ước | Ví dụ | Mức độ | Kiểm bằng |
|---|---|---|---|---|---|
| NAME-01 | File | snake | `a_b.py` | S3 | structure.naming |
| NAME-01 | Test | TS id | | S3 | review |
| NAME-03 | Hằng | UPPER | | S3 (public) / S4 (cục bộ) | |
| NAME-04 | Biến | camel | | | review |
| CMT-05 | Comment | không nhắc lại code | | S4 | comments |
EOF
    cat > "$r/docs/debt.md" <<'EOF'
# Demo — Sổ nợ kỹ thuật
| ID | Mức | Rule | Vị trí | Mô tả | Xử lý | Hạn | Trạng thái |
|---|---|---|---|---|---|---|---|
| D1 | S1 | CODE-03 | `src/a.ts` | token hardcode | | | open |
| D2 | S2 | CODE-01 | `src/b.ts` | nuốt lỗi | | | open |
| D3 | S3 | CMT-01 | `src/c.ts` | thiếu doc | T5 | 2000-01-01 | doing |
| D4 | S4 | NAME-04 | `src/d.ts` | tên biến | | | open |
| D5 | S1 | CODE-03 | `src/e.ts` | secret đã xoá | commit abc | 2026-01-01 | done |
| X6 | S2 | CODE-01 | | | | | open |
| D7 | S9 | CODE-01 | | | | | open |
| D8 | S2 | CODE-01 | | | T1 | 2999-01-01 | wip |
| D2 | S3 | CMT-01 | | | T1 | 2999-01-01 | open |
EOF
    cat > "$r/src/features/payment/fee.ts" <<'EOF'
/** Tính phí giao dịch. */
export function calcFee(amount: number): number {
  // lấy user theo id
  const user = repo.getUser(id);

  // trả về phí
  return fee;

  // tăng counter
  counter++;

  // R2: phí 1% nhưng tối thiểu 1.000đ theo chính sách PO.
  const fee = Math.max(Math.floor(amount / 100), 1000);

  // Thử lại tối đa 3 lần vì gateway hay timeout lúc cao điểm
  for (let i = 0; i < 3; i++) {}
  // ---------- section ----------
  // eslint-disable-next-line no-console
  console.log(fee);
}
EOF
    printf '#!/usr/bin/env python3\n# return fee\nreturn fee\n' > "$r/src/features/payment/Bad-Name.py"
    echo "# Login" > "$r/src/features/login/README.md"
    echo "x" > "$r/src/features/login/ui/deep.ts"
    echo "x" > "$r/src/utils/helper.ts"
    cat > "$r/docs/knowledge/index.md" <<'EOF'
# Lessons index
**Tag vocabulary:**
`#mobile` `#api-contract`

| ID | Tags | Quy tắc | Dấu hiệu nhận biết |
|---|---|---|---|
| L1 | #mobile #unknown | Luôn chờ toast | toast biến mất |
| L2 | #api-contract | Rule | Sign |
| X9 | #mobile | a | b |
EOF
    printf '# L1\n- **Trạng thái:** active\n' > "$r/docs/knowledge/lessons/L1-toast.md"
    printf '# L3\n- **Trạng thái:** active\n' > "$r/docs/knowledge/lessons/L3-orphan.md"
}

write_reviews() {  # $1 = feature dir — review chuyên gia + reviewer-plan (ghi sau cùng: mới hơn mọi thứ)
    mkdir -p "$1/reviews"
    for role in solution-architect tech-lead qc-manager ui-ux-engineer technical-consultant reviewer-plan; do
        printf '# Review — %s\n- **Giai đoạn:** kế hoạch\n- **Kết luận:** ĐẠT\n## Phát hiện\n| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |\n|---|---|---|---|---|---|\n| 1 | S3 | tasks.md | tên task dài | rút gọn | Mở |\n| 2 | S2 | analysis.md | thiếu log | thêm log | Đã xử lý (analysis.md) |\n' "$role" > "$1/reviews/$role.md"
    done
}
write_workplan() {  # $1 = root
    printf '# Kế hoạch tổng\n## Hạng mục\n| ID | Hạng mục | Pipeline | Slug | Giai đoạn | Phụ thuộc | Agent | Cổng review | Trạng thái | Việc tiếp theo |\n|---|---|---|---|---|---|---|---|---|---|\n| W1 | Đăng nhập OTP | Feature | `login` | 5 | — | analyst | — | Đang làm | review |\n| W2 | Khoá OTP | Sửa lỗi | `bug-otp-khoa` | 1 | — | analyst | — | Đang làm | — |\n| W3 | Spec số dư | Automation | `so-du` | 4 | — | test-designer | — | Đang làm | — |\n' > "$1/docs/work-plan.md"
}
write_valid() {  # $1 = feature dir
    chmod u+w "$1"/*.md 2>/dev/null
    cat > "$1/analysis.md" <<'EOF'
# Login — Phân tích
## 1. Mục tiêu
- Người dùng đăng nhập bằng số điện thoại
## 2. Phạm vi
- **Pipeline:** Feature <!-- slug bug-* đổi thành Sửa lỗi -->
- **Đổi UI/UX:** Có — màn OTP
- **Tính năng:** login
- **Công nghệ mới:** Không
- In scope: login OTP
## 3. Góc nhìn người dùng
### 3.1 Người dùng
| Vai trò | Bối cảnh sử dụng | Mục tiêu của họ | Thiết bị |
|---|---|---|---|
| Khách hàng | Mở app lần đầu | Vào app nhanh | Android |
### 3.2 Nhu cầu
| ID | Câu chuyện người dùng | Thành công khi | Ưu tiên |
|---|---|---|---|
| U1 | Là khách hàng, tôi muốn đăng nhập bằng SĐT, để không phải nhớ mật khẩu | vào Home sau khi nhập OTP | P0 |
### 3.3 Trải nghiệm hiện tại
- **Quan sát bằng:** ARTEMIS trace 42 trên Pixel 7
| U | # | Người dùng làm | Thấy / nhận được | Trải nghiệm |
|---|---|---|---|---|
| U1 | 1 | nhập email + mật khẩu, bấm Đăng nhập | màn Home sau 3 giây | hay quên mật khẩu |
### 3.4 Trải nghiệm mong muốn
| U | # | Người dùng làm | Thấy / nhận được | Trải nghiệm mong muốn |
|---|---|---|---|---|
| U1 | 1 | nhập SĐT, bấm Tiếp tục | màn nhập OTP, SMS tới | không cần nhớ mật khẩu |
| U1 | 2 | nhập 6 số OTP | màn Home | vào Home dưới 30 giây |
## 4. Luồng nghiệp vụ
### 4.1 Luồng chính
1. Nhập SĐT, nhận OTP, đăng nhập
## 5. Yêu cầu chi tiết
| ID | Yêu cầu | Nhu cầu | Nguồn | Acceptance criteria |
|---|---|---|---|---|
| R1 | Login bằng OTP | U1 | Jira | OTP đúng → vào Home |
| R2 | Validate SĐT | U1 | Figma | SĐT sai → lỗi inline |
## 6. Phân tích theo tầng
### 6.0 Code base hiện tại
- **Phiên bản:** main · abc1234
- **Điểm vào:** `src/features/login/ui/login_screen.ts`
- **Đã đọc:** codegraph context `login`; grep `login(`
- **Test hiện có:** chưa có
### 6.1 Kiến trúc
- **Hiện tại:** `login()` gọi thẳng API từ `ui`
- **Theo yêu cầu:** thêm `data/auth_api.ts`, `ui` gọi qua `domain`
### 6.2 Hệ thống
- **Hiện tại:** API `POST /v1/login` bằng mật khẩu
- **Theo yêu cầu:** API `POST /v1/otp`; OTP hết hạn 60s
### 6.3 Logic
- **Hiện tại:** không giới hạn số lần thử
- **Theo yêu cầu:** SĐT 10 số; OTP 6 số; sai 5 lần khoá 15 phút
### 6.4 Độ phù hợp kiến trúc
| Tiêu chí | Hiện trạng | Đáp ứng | Căn cứ |
|---|---|---|---|
| Ranh giới module / trách nhiệm | login tách ui/domain/data | Có | `src/features/login` |
| Phụ thuộc / coupling | ui → domain → data | Có | rule ARCH-01 |
| Dữ liệu / data model | thêm bộ đếm OTP | Có | bảng otp_attempts |
| Mở rộng (kênh OTP khác) | interface OtpSender | Có | thêm kênh không sửa lõi |
| Hiệu năng / tài nguyên | 1 truy vấn | Có | p95 20ms |
| Vận hành / triển khai | flag otp_login | Có | revert được |
- **Kết luận:** Phù hợp
## 7. Ảnh hưởng kỹ thuật
| Thay đổi | Phụ thuộc bị ảnh hưởng | Bằng chứng (cách tìm) | Xử lý |
|---|---|---|---|
| Đổi `login()` sang OTP | `splash_screen.ts` gọi `login()` | grep `login(`: 1 chỗ | T1 sửa chỗ gọi; TS-02 regression |
## 8. Output đạt được
| Output | Người dùng nhận được | Đo bằng | Trong phạm vi lần này | Giới hạn |
|---|---|---|---|---|
| Màn đăng nhập OTP | U1: vào Home bằng SĐT | TS-01, TS-02 PASS | có | chưa có đăng nhập sinh trắc |
## 9. Mâu thuẫn giữa các nguồn
Không có
## 10. Giả định
| # | Giả định | Xác nhận |
|---|---|---|
| 1 | OTP 6 số | user xác nhận 2026-11-29 |
## 11. Lesson áp dụng
Không có
## 12. Câu hỏi mở
| # | Câu hỏi | Hỏi ai | Đề xuất trả lời | Trả lời |
|---|---|---|---|
| 1 | OTP hết hạn sau bao lâu? | PO | 60s (khuyến nghị) · 120s · 300s | 60s — user 2026-11-29 |
EOF
    cat > "$1/acceptance.md" <<'EOF'
# Login — Acceptance
> **Trạng thái:** DRAFT · **Version:** v1 · **Đóng băng:** chưa
## 1. Độ phủ
| Nguồn | Nội dung | Scenario |
|---|---|---|
| R1,R2 | Login OTP | TS-01 |
| 3.3 #1 | SĐT sai | TS-02 |
## 2. Test scenario
### TS-01 — Login OTP đúng
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Chuẩn bị môi trường:** tài khoản tồn tại
- **Dữ liệu kiểm thử:** `phone = 0912345678`
- **Cách verify:** integration test
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Nhập SĐT | Màn OTP hiện |
| 2 | Nhập OTP | Vào Home |

- **Bằng chứng phải nộp:** tên test
- **Dọn dẹp:** xoá OTP đã sinh, đăng xuất
### TS-02 — SĐT 9 số
- **Nguồn:** R2
- **Loại:** boundary
- **Severity:** s2
- **Area:** a3
- **Chuẩn bị môi trường:** màn login
- **Dữ liệu kiểm thử:** `phone = 091234567`
- **Cách verify:** unit test
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Nhập SĐT 9 số | Lỗi "SĐT không hợp lệ" |

- **Bằng chứng phải nộp:** tên test
- **Dọn dẹp:** xoá OTP đã sinh, đăng xuất
## 3. Checklist
- [ ] C-01 Build pass
- [ ] C-02 Lint pass
EOF
    cat > "$1/tasks.md" <<'EOF'
# Login — Task breakdown
## Tổng quan
| # | Task | Output chính | Scenario | Phụ thuộc | Kích thước | Trạng thái |
|---|---|---|---|---|---|---|
| T1 | Tạo luồng OTP | auth_api.ts | TS-01, TS-02 | — | M | done |

## Chi tiết task

### T1 — Tạo luồng đăng nhập bằng OTP
- **Mục tiêu:** Người dùng nhập SĐT, nhận OTP và vào Home.
- **Scenario:** TS-01, TS-02
- **Input:** API spec `POST /v1/otp`
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| tạo | `src/features/login/data/auth_api.ts` | `requestOtp(phone: string): Promise<void>` |

- **Cách làm:**
  1. Viết API client theo spec
- **Done khi:**
  - [ ] `npm test -- auth_api` PASS
- **Ngoài phạm vi:** không làm nhớ đăng nhập
- **Rủi ro / giả định:** Không có
EOF
    case $(basename "$1") in bug-*) sed 's/^- \*\*Pipeline:\*\* Feature.*$/- **Pipeline:** Sửa lỗi/' "$1/analysis.md" > "$1/a.tmp" && cat "$1/a.tmp" > "$1/analysis.md" && rm "$1/a.tmp" ;; esac
    write_workplan "$1/../../.."
    write_reviews "$1"
}

write_changelog() {  # $1 = feature dir, $2 = good|bad
    if [ "$2" = good ]; then
        cat > "$1/changelog.md" <<'EOF'
# Login — Changelog
| Ngày | Task | Thao tác | Đường dẫn | Thay đổi | Vì sao | Commit |
|---|---|---|---|---|---|---|
| 2026-11-28 | T1 | tạo | `src/features/login/data/auth_api.ts` | requestOtp() | R1, TS-01 | |
| 2026-11-28 | T1 | xóa | `src/legacy/otp.ts` | thay bằng auth_api | Phát sinh: code cũ trùng chức năng | |
EOF
    else
        cat > "$1/changelog.md" <<'EOF'
# Login — Changelog
| Ngày | Task | Thao tác | Đường dẫn | Thay đổi | Vì sao | Commit |
|---|---|---|---|---|---|---|
| 2026-11-28 | T9 | tạo | `src/a.ts` | x | R1 | |
| 2026-11-28 | T1 | đổi | `src/b.ts` | x | R1 | |
| 2026-11-28 | T1 | sửa | `src/features/payment/fee.ts` | x | cho đẹp | |
| 2026-11-28 | T1 | xoá | `src/features/login/README.md` | x | DIR-06 | |
| 2026-11-28 | T1 | tạo | | x | R1 | |
| 2026-11-28 | T1 | sửa | `specs/login.spec` | sửa expected cho pass | Phát sinh: test fail | |
EOF
    fi
}

add_results() {
    cat >> "$1/tasks.md" <<'EOF'

## Kết quả acceptance
| ID | Kết quả | Bằng chứng |
|---|---|---|
| TS-01 | PASS | test_login_otp |
| TS-02 | PASS | test_phone_9 |
| C-01 | PASS | build log |
| C-02 | PASS | lint log |
EOF
}

# PowerShell 5.1 đọc .ps1 không BOM theo bảng mã ANSI → hỏng toàn bộ chuỗi tiếng Việt.
for f in "$SCRIPTS"/*.ps1 "$HERE"/../../sj96-workflow-setup/scripts/*.ps1 "$HERE"/../../../install.ps1; do
    [ "$(head -c 3 "$f" | od -An -tx1 | tr -d ' \n')" = efbbbf ] || { FAILS=$((FAILS + 1)); echo "✗ thiếu UTF-8 BOM: $f"; }
done

if [ -z "${CONF_WORKER:-}" ]; then
    # Khởi động worker (nền) + guard-scope.test.sh; step() đầu tiên chờ và gom kết quả.
    for sec in $SECTIONS; do for impl in $ALL_IMPLS; do
        CONF_WORKER="$T/w-$sec-$impl" CONF_SECTION=$sec CONF_IMPL=$impl sh "$HERE/conformance.sh" > "$T/w-$sec-$impl.log" 2>&1 &
    done; done
    ( sh "$HERE/guard-scope.test.sh" > "$T/guard-scope.log" 2>&1; echo $? > "$T/guard-scope.code" ) &
    check_meta > "$T/meta.log" 2>&1 &
    check_process > "$T/process.log" 2>&1 &
    ( . "$HERE/process-pipelines.sh"; check_pipelines ) > "$T/pipelines.log" 2>&1 &   # 15 pipeline mở rộng: tài liệu, scope, agent
    check_unc "$SCRIPTS" > "$T/unc.log" 2>&1 &
    for ci in ps sh; do
        check_setup "$ci" > "$T/setup-$ci.log" 2>&1 &
        check_installer "$ci" > "$T/installer-$ci.log" 2>&1 &
    done
else
    for impl in $IMPLS; do build "$T/$impl"; done
fi
F=docs/features/login

s_templates() { run "$1" pipeline-check verify "$2/$F" --stage plan; }
step templates s_templates
expect templates "RESULT: FAIL"
expect templates "placeholder chưa điền"

s_plan() { write_valid "$2/$F"; run "$1" pipeline-check verify "$2/$F" --stage plan; }
step plan s_plan
expect plan "RESULT: PASS"

# Các bước kiểm kế hoạch dưới đây bắt đầu từ write_valid và tự khôi phục → chạy song song với section main.
section plan1 setup_login
s_impact_bad() {
    sed 's/^| Đổi `login()` sang OTP .*$/| Đổi `login()` sang OTP | splash | | T9, TS-99 |\n| Xoá bảng `sessions` | job dọn session | grep `sessions` | sẽ xem sau |\n| | x | y | T1 |/' "$2/$F/analysis.md" > "$2/$F/a.tmp" && cat "$2/$F/a.tmp" > "$2/$F/analysis.md" && rm "$2/$F/a.tmp"
    run "$1" pipeline-check verify "$2/$F" --stage plan
    write_valid "$2/$F"
}
step impact_bad s_impact_bad
expect impact_bad "'Đổi \`login()\` sang OTP' thiếu bằng chứng tìm phụ thuộc"
expect impact_bad "T9 ở cột Xử lý không tồn tại"
expect impact_bad "TS-99 ở cột Xử lý không tồn tại"
expect impact_bad "'Xoá bảng \`sessions\`' chưa có task cập nhật hoặc scenario regression"
expect impact_bad "dòng ảnh hưởng thiếu 'Thay đổi'"

s_user_bad() {  # góc nhìn người dùng, phân tích theo tầng, output đạt được
    awk '
        /^\| U1 \| Là khách hàng/ { print; print "| U2 | Là khách hàng, tôi muốn đăng nhập bằng vân tay, để nhanh hơn | vào Home không cần OTP | P1 |"; print "| U3 | Là khách hàng, tôi muốn đổi SĐT | | P2 |"; print "| U3 | trùng | x | P2 |"; next }
        /^\| R2 \|/ { print "| R2 | Validate SĐT | | Figma | SĐT sai → lỗi inline |"; print "| R3 | Khoá sau 5 lần | U9 | PO | khoá 15 phút |"; print "| R4 | Log đăng nhập | kỹ thuật | Sec | có audit log |"; next }
        /^- \*\*Quan sát bằng:\*\*/ { next }
        /^\| U1 \| 2 \| nhập 6 số OTP/ { print "| U1 | 2 | nhập 6 số OTP | | vào Home dưới 30 giây |"; print "| U9 | 1 | bấm Quên | màn khôi phục | |"; next }
        /^### 6\.2 Hệ thống/ { skip = 1; next }
        skip && /^### 6\.3 Logic/ { skip = 0; drop = 1; print; print "-"; next }
        skip { next }
        drop && /^- \*\*/ { next }
        { drop = 0 }
        /^- \*\*Đã đọc:\*\*/ { next }
        /^- \*\*Theo yêu cầu:\*\* thêm `data/ { next }
        /^\| Màn đăng nhập OTP \|/ { print "| Màn đăng nhập OTP | U1 | | có | |"; next }
        /^\| 1 \| OTP 6 số \|/ { print "| 1 | OTP 6 số | |"; print "| 2 | SMS miễn phí | tôi nghĩ vậy |"; print "| 3 | Gửi qua Zalo | JIRA-12 |"; print "- OTP gửi qua SMS"; next }
        /^\| 1 \| OTP hết hạn sau bao lâu/ { print; print "| 2 | Khoá bao lâu? | PO | | |"; next }
        { print }' "$2/$F/analysis.md" > "$2/$F/a.tmp" && cat "$2/$F/a.tmp" > "$2/$F/analysis.md" && rm "$2/$F/a.tmp"
    run "$1" pipeline-check verify "$2/$F" --stage plan
    write_valid "$2/$F"
}
step user_bad s_user_bad
expect user_bad "U2 chưa có yêu cầu nào (R) đáp ứng"
expect user_bad "U3 thiếu tiêu chí thành công theo góc nhìn người dùng"
expect user_bad "trùng ID U3"
expect user_bad "R2 chưa gắn nhu cầu người dùng (U-id) hoặc 'kỹ thuật'"
expect user_bad "giả định chưa được xác nhận: OTP 6 số — hỏi user (mục 12), không tự giả định"
expect user_bad "xác nhận 'tôi nghĩ vậy' không chỉ ra nguồn"
expect user_bad "giả định phải ghi trong bảng có cột 'Xác nhận'"
expect user_bad "câu hỏi mở thiếu đề xuất trả lời (2–4 phương án, khuyến nghị đứng đầu): Khoá bao lâu?"
expect user_bad "câu hỏi mở chưa có trả lời của user: Khoá bao lâu?"
expect_not user_bad "Gửi qua Zalo"
expect_not user_bad "OTP hết hạn sau bao lâu"
expect user_bad "mục 3.3 thiếu 'Quan sát bằng'"
expect user_bad "bước của U1 thiếu điều người dùng thấy/nhận được"
expect user_bad "U9 ở mục 3.4 không có trong mục 3.2"
expect user_bad "bước của U9 thiếu trải nghiệm mong muốn"
expect user_bad "U2 chưa có bước trải nghiệm mong muốn ở mục 3.4"
expect_not user_bad "U1 chưa có bước trải nghiệm"
expect user_bad "mục 6.0 Code base hiện tại thiếu 'Đã đọc'"
expect user_bad "mục 6.1 Kiến trúc thiếu 'Theo yêu cầu'"
expect_not user_bad "mục 6.0 Code base hiện tại thiếu 'Phiên bản'"
expect user_bad "R3 tham chiếu U9 không có trong mục 3.2"
expect user_bad "analysis.md: thiếu mục '### 6.2 Hệ thống'"
expect user_bad "mục 6.3 Logic trống — phân tích hoặc ghi 'Không áp dụng — <lý do>'"
expect user_bad "output 'Màn đăng nhập OTP' thiếu cách đo (Đo bằng)"
expect_not user_bad "R4 chưa gắn"
expect_not user_bad "U1 chưa có yêu cầu"

s_system_impact() {  # mức độ ảnh hưởng hệ thống — bắt buộc cho bug-*/refactor-*
    B="$2/docs/features/bug-otp-khoa"; mkdir -p "$B"; write_valid "$B"
    run "$1" pipeline-check verify "$B" --stage plan
    printf '%s\n' '### Mức độ ảnh hưởng hệ thống' '| Khía cạnh | Mức | Căn cứ (bằng chứng) |' '|---|---|---|' \
        '| Phạm vi hệ thống | Cao | 2 service: auth, notification |' '| Người dùng | Vừa | mọi người đăng nhập |' '| Dữ liệu | Thấp | |' \
        '| Tiền / bảo mật | Trung bình | chạm luồng xác thực |' '| Tương thích | Thấp | không đổi API |' '| Vận hành & rollback | Thấp | revert |' \
        '- **Mức tổng:** Thấp' > "$T/sys.md"
    awk -v F="$T/sys.md" '/^## 8\. Output/ { while ((getline l < F) > 0) print l } { print }' "$B/analysis.md" > "$B/a.tmp" && cat "$B/a.tmp" > "$B/analysis.md"; touch "$B"/reviews/*.md; touch "$B/reviews/reviewer-plan.md"
    run "$1" pipeline-check verify "$B" --stage plan
    write_valid "$B"
    printf '%s\n' '### Mức độ ảnh hưởng hệ thống' '| Khía cạnh | Mức | Căn cứ (bằng chứng) |' '|---|---|---|' \
        '| Phạm vi hệ thống | Trung bình | module login + auth_api |' '| Người dùng | Trung bình | người nhập sai OTP |' '| Dữ liệu | Thấp | chỉ thêm bộ đếm |' \
        '| Tiền / bảo mật | Trung bình | chạm luồng xác thực |' '| Tương thích | Thấp | không đổi API |' '| Hiệu năng | Thấp | 1 truy vấn thêm |' '| Vận hành & rollback | Thấp | revert |' \
        '- **Mức tổng:** Trung bình' > "$T/sys.md"
    awk -v F="$T/sys.md" '/^## 8\. Output/ { while ((getline l < F) > 0) print l } { print }' "$B/analysis.md" > "$B/a.tmp" && cat "$B/a.tmp" > "$B/analysis.md"; touch "$B"/reviews/*.md; touch "$B/reviews/reviewer-plan.md"
    run "$1" pipeline-check verify "$B" --stage plan; rm -rf "$B"
}
step system_impact s_system_impact
expect system_impact "analysis.md: thiếu mục '### Mức độ ảnh hưởng hệ thống' (bắt buộc cho sửa lỗi/refactor/dọn dẹp)"
expect system_impact "'Người dùng' mức 'Vừa' không hợp lệ (Thấp | Trung bình | Cao | Nghiêm trọng)"
expect system_impact "'Dữ liệu' thiếu căn cứ"
expect system_impact "thiếu khía cạnh 'Hiệu năng' trong bảng mức độ ảnh hưởng hệ thống"
expect system_impact "Mức tổng 'Thấp' phải bằng mức cao nhất của các khía cạnh (Cao)"
expect system_impact "mức Cao cần 'Biện pháp'"
expect system_impact "RESULT: PASS"

# Lỗi đã gặp: dòng # trong code fence (``` hoặc ~~~) bị coi là heading → cắt mục 5 và khối TS-01; placeholder trong ~~~ bị bắt.
s_fence() {
    A="$2/$F/analysis.md"; C="$2/$F/acceptance.md"
    awk '/^## 5\. Yêu cầu chi tiết/ { print; print "~~~markdown"; print "## Ghi chú: không phải heading <tên mục>"; print "~~~"; next } { print }' "$A" > "$A.tmp" && cat "$A.tmp" > "$A"
    awk '/^- \*\*Dữ liệu kiểm thử:\*\* `phone = 0912345678`/ { print; print "````sh"; print "# tạo dữ liệu"; print "```"; print "## vẫn trong fence"; print "````"; next } { print }' "$C" > "$C.tmp" && cat "$C.tmp" > "$C"
    touch "$2/$F/reviews/"*.md; touch "$2/$F/reviews/reviewer-plan.md"
    run "$1" pipeline-check verify "$2/$F" --stage plan
    rm -f "$A.tmp" "$C.tmp"; write_valid "$2/$F"
}
step fence s_fence
expect fence "RESULT: PASS"
expect_not fence "TS-01 thiếu"
expect_not fence "placeholder"

# Lỗi đã gặp: mọi <…> đều bị coi là placeholder (< 0 hoặc >, <br>, autolink). Chỉ chỗ trống dạng template mới bị bắt.
s_placeholder() {
    C="$2/$F/acceptance.md"
    sed -e 's/^| 1 | Nhập SĐT 9 số | Lỗi "SĐT không hợp lệ" |$/| 1 | Nhập SĐT 9 số, số tiền < 0 hoặc > 10<br>dòng 2 | Lỗi "SĐT không hợp lệ"<br\/> |/' \
        -e 's/^- \*\*Nguồn:\*\* R1$/- **Nguồn:** R1 <https:\/\/jira.example\/browse\/OTP-1>/' \
        -e 's/^- \*\*Dọn dẹp:\*\* xoá OTP đã sinh, đăng xuất$/- **Dọn dẹp:** xoá OTP đã sinh<br>đăng xuất/' \
        -e 's/^- \*\*Bằng chứng phải nộp:\*\* tên test$/- **Bằng chứng phải nộp:** <tên file log>/' "$C" > "$C.tmp" && cat "$C.tmp" > "$C"
    run "$1" pipeline-check verify "$2/$F" --stage plan
    rm -f "$C.tmp"; write_valid "$2/$F"
}
step placeholder s_placeholder
expect placeholder "placeholder chưa điền: <tên file log>"
expect_not placeholder "placeholder chưa điền: < 0"
expect_not placeholder "placeholder chưa điền: <br"
expect_not placeholder "placeholder chưa điền: <https"

section plan2 setup_login
s_arch() {  # 6.4 độ phù hợp kiến trúc + field mục 2
    A="$2/$F/analysis.md"
    sed -e 's/^| Mở rộng (kênh OTP khác) .*$/| Mở rộng (kênh OTP khác) | if-else theo kênh | Một phần | sửa lõi mỗi kênh |/' -e '/^| Vận hành \/ triển khai/d' \
        -e 's/^| Dữ liệu \/ data model | thêm bộ đếm OTP | Có |/| Dữ liệu \/ data model | thêm bộ đếm OTP | Có lẽ |/' -e 's/^| Hiệu năng \/ tài nguyên | 1 truy vấn | Có | p95 20ms |/| Hiệu năng \/ tài nguyên | 1 truy vấn | Có | |/' \
        -e 's/^- \*\*Pipeline:\*\* Feature.*$/- **Pipeline:** Hotfix/' -e '/^- \*\*Đổi UI\/UX:\*\*/d' -e 's/^- \*\*Tính năng:\*\* login/- **Tính năng:** Login_X/' "$A" > "$A.tmp" && cat "$A.tmp" > "$A"
    echo "== a"; run "$1" pipeline-check verify "$2/$F" --stage plan
    write_valid "$2/$F"
    sed 's/^- \*\*Kết luận:\*\* Phù hợp/- **Kết luận:** Cần điều chỉnh\n- **Điều chỉnh:** ADR `docs\/adr\/0001-otp.md`, task T2 tách OtpSender/' "$A" > "$A.tmp" && cat "$A.tmp" > "$A"
    echo "== b"; run "$1" pipeline-check verify "$2/$F" --stage plan
    mkdir -p "$2/docs/adr"; echo "# ADR" > "$2/docs/adr/0001-otp.md"
    awk '/^\| T1 \| Tạo luồng OTP/ { print; print "| T2 | Tách OtpSender | otp_sender.ts | TS-01 | — | S | done |"; next } { print }' "$2/$F/tasks.md" > "$2/$F/t.tmp" && cat "$2/$F/t.tmp" > "$2/$F/tasks.md"
    echo "== c"; run "$1" pipeline-check verify "$2/$F" --stage plan
    write_valid "$2/$F"
    sed -e 's/^- \*\*Kết luận:\*\* Phù hợp/- **Kết luận:** Cần thiết kế lại (auth dùng chung)\n- **Feature tiền đề:** `refactor-auth`/' -e 's/^- \*\*Tính năng:\*\* login/- **Tính năng:** dang-nhap/' "$A" > "$A.tmp" && cat "$A.tmp" > "$A"
    echo "== d"; run "$1" pipeline-check verify "$2/$F" --stage plan
    write_valid "$2/$F"
    awk '/^### 6\.4/ { print; print "- Không áp dụng — không cần"; skip = 1; next } skip && /^#/ { skip = 0 } !skip' "$A" > "$A.tmp" && cat "$A.tmp" > "$A"
    echo "== e"; run "$1" pipeline-check verify "$2/$F" --stage plan
    rm -f "$A.tmp" "$2/$F/t.tmp"; write_valid "$2/$F"; rm -rf "$2/docs/adr"
}
step arch s_arch
expect arch "Pipeline 'Hotfix' không hợp lệ"
expect arch "mục 2 thiếu 'Đổi UI/UX: Có | Không'"
expect arch "'Dữ liệu' Đáp ứng 'Có lẽ' không hợp lệ (Có | Một phần | Không)"
expect arch "'Hiệu năng' thiếu căn cứ"
expect arch "thiếu tiêu chí 'Vận hành' trong đánh giá kiến trúc (mục 6.4)"
expect arch "có tiêu chí kiến trúc chưa đáp ứng nhưng Kết luận 'Phù hợp'"
expect arch "ADR docs/adr/0001-otp.md không tồn tại"
expect arch "T2 ở 'Điều chỉnh' (mục 6.4) không có trong tasks.md"
expect arch "task điều chỉnh kiến trúc T2 phải đứng trước task tính năng T1"
expect arch "feature tiền đề 'refactor-auth' chưa hoàn thành"
expect arch "mục 6.4 bắt buộc với Pipeline Feature"
expect arch "Tính năng 'Login_X' phải là slug [a-z0-9-]"
expect arch "Pipeline Feature: Tính năng 'dang-nhap' phải trùng slug hồ sơ 'login'"

s_gates() {  # cổng review kế hoạch + kế hoạch tổng
    R="$2/$F/reviews"
    rm "$R/tech-lead.md"
    sed 's/^- \*\*Kết luận:\*\* ĐẠT/- **Kết luận:** CHƯA ĐẠT/' "$R/reviewer-plan.md" > "$R/x.tmp" && cat "$R/x.tmp" > "$R/reviewer-plan.md"; rm "$R/x.tmp"
    printf '| 3 | S1 | acceptance.md | thiếu scenario khoá OTP | thêm TS | Mở |\n' >> "$R/qc-manager.md"
    printf '| 3 | S2 | 3.4 | màn OTP thiếu đếm ngược | thêm | Chấp nhận — vì bận |\n' >> "$R/ui-ux-engineer.md"
    printf '| 3 | S2 | 6.2 | thiếu rate limit | thêm | Chấp nhận — user đồng ý 2026-11-29 (làm đợt sau) |\n' >> "$R/solution-architect.md"
    grep -v '`login`' "$2/docs/work-plan.md" > "$R/w.tmp" && cat "$R/w.tmp" > "$2/docs/work-plan.md"; rm "$R/w.tmp"
    echo "== a"; run "$1" pipeline-check verify "$2/$F" --stage plan
    write_valid "$2/$F"; touch -t 202001010000 "$R/reviewer-plan.md"
    echo "== b"; run "$1" pipeline-check verify "$2/$F" --stage plan
    write_valid "$2/$F"
}
step gates s_gates
expect gates "reviews/tech-lead.md: thiếu review của tech-lead (Pipeline Feature)"
expect gates "reviews/reviewer-plan.md: Kết luận CHƯA ĐẠT"
expect gates "S1 chưa xử lý: thiếu scenario khoá OTP"
expect gates "S2 chưa xử lý (hoặc chưa có 'Chấp nhận — user đồng ý ...'): màn OTP thiếu đếm ngược"
expect_not gates "thiếu rate limit"
expect_not gates "tên task dài"
expect gates "docs/work-plan.md: chưa có hạng mục cho login"
expect gates "reviews/reviewer-plan.md: cũ hơn analysis.md"

# Lỗi đã gặp: hạng mục khớp chuỗi con của slug (login-v2 thoả login); dòng bảng thụt bằng tab bị bỏ ở bản sh.
s_workplan_word() {
    W="$2/docs/work-plan.md"
    sed 's/`login`/`login-v2`/' "$W" > "$W.tmp" && cat "$W.tmp" > "$W"
    echo "== v2"; run "$1" pipeline-check verify "$2/$F" --stage plan
    write_workplan "$2"; awk '/`login`/ { printf "\t" } { print }' "$W" > "$W.tmp" && cat "$W.tmp" > "$W"; rm -f "$W.tmp"
    echo "== tab"; run "$1" pipeline-check verify "$2/$F" --stage plan
    write_workplan "$2"
}
step workplan_word s_workplan_word
expect workplan_word "docs/work-plan.md: chưa có hạng mục cho login"
expect workplan_word "RESULT: PASS"

section main
s_done_early() { run "$1" pipeline-check verify "$2/$F" --stage done; }
step done_early s_done_early
expect done_early "chưa FROZEN"
expect done_early "freeze.ini: không tồn tại"

s_freeze() { run "$1" pipeline-check freeze "$2/$F"; }
step freeze s_freeze
expect freeze "FROZEN v1, read-only"

s_freeze_file() { sed 's/[0-9a-f]\{64\}/<SHA>/' "$2/$F/freeze.ini"; }
step freeze_file s_freeze_file

s_done_nolog() { chmod u+w "$2/$F/tasks.md"; add_results "$2/$F"; run "$1" pipeline-check verify "$2/$F" --stage done; }
step done_nolog s_done_nolog
expect done_nolog "changelog.md: không tồn tại"

s_changelog_bad() {
    write_changelog "$2/$F" bad; mkdir -p "$2/$F/changelog"; echo "| x |" > "$2/$F/changelog/T1.md"; echo "| x |" > "$2/$F/changelog/T2.MD"
    run "$1" pipeline-check verify "$2/$F" --stage done; rm -rf "$2/$F/changelog"
}
step changelog_bad s_changelog_bad
expect changelog_bad "T9 không có trong bảng Tổng quan"
expect changelog_bad "changelog/T1.md: chưa gộp vào changelog.md"
expect changelog_bad "changelog/T2.MD: chưa gộp vào changelog.md"
expect changelog_bad "thao tác 'đổi' không hợp lệ"
expect changelog_bad "src/features/payment/fee.ts thiếu nguồn ở cột Vì sao"
expect changelog_bad "sửa src/features/payment/fee.ts ngoài kế hoạch T1"
expect changelog_bad "dòng thiếu Task, Thao tác hoặc Đường dẫn"
expect changelog_bad "T1 kế hoạch tạo src/features/login/data/auth_api.ts chưa có trong changelog"
expect changelog_bad "src/features/login/README.md: changelog ghi xoá nhưng file vẫn còn"
expect changelog_bad "src/a.ts: changelog ghi tạo nhưng file không tồn tại"
expect changelog_bad "sửa specs/login.spec: scenario chỉ được sửa/xoá khi yêu cầu thay đổi"

s_done() {
    mkdir -p "$2/src/features/login/data"; echo "x" > "$2/src/features/login/data/auth_api.ts"
    write_changelog "$2/$F" good
    sed 's/kế hoạch/hoàn thành/' "$2/$F/reviews/reviewer-plan.md" > "$2/$F/reviews/reviewer-done.md"
    touch -t 202001010000 "$2/$F/reviews/reviewer-done.md"
    echo "== cũ"; run "$1" pipeline-check verify "$2/$F" --stage done
    touch "$2/$F/reviews/reviewer-done.md"
    echo "== mới"; run "$1" pipeline-check verify "$2/$F" --stage done
}
step done s_done
expect done "RESULT: PASS"
expect done "reviews/reviewer-done.md: cũ hơn src/features/login/data/auth_api.ts"
expect done_nolog "reviews/reviewer-done.md: thiếu review của reviewer-done"

s_done_at() { grep -c '^done_at = ' "$2/$F/freeze.ini"; }
step done_at s_done_at

s_cleanup_none() { run "$1" pipeline-check cleanup "$2/$F"; }
step cleanup_none s_cleanup_none
expect cleanup_none "không có acceptance cũ"

setup_lint() {  # trạng thái như sau bước done của section main: feature hợp lệ, đã freeze, có file + changelog
    for impl in $IMPLS; do
        r="$T/$impl"; write_valid "$r/$F"; run "$impl" pipeline-check freeze "$r/$F" > /dev/null 2>&1
        chmod u+w "$r/$F/tasks.md"; add_results "$r/$F"
        mkdir -p "$r/src/features/login/data"; echo "x" > "$r/src/features/login/data/auth_api.ts"; write_changelog "$r/$F" good
    done
}
section lintp setup_lint
s_lint() { run "$1" pipeline-check lint --project "$2" --tail 1; }
step lint s_lint
expect lint "ARCH-02 dựa vào nhóm lint 'depcruise'"
expect lint "DIR-02 dựa vào 'structure.ignored'"
expect lint "trùng rule ID NAME-01"
expect lint "NAME-03 thiếu 'Kiểm bằng'"
expect lint "src/core: structure: bắt buộc có"
expect lint "src/utils: structure: khớp mẫu cấm"
expect lint "Bad-Name.py: naming"
expect lint "src/features/payment: structure: thiếu README.md"
expect lint "fee.ts:3: comment nhắc lại code (CMT-05): // lấy user theo id"
expect lint "fee.ts:6: comment nhắc lại code"
expect lint "fee.ts:9: comment nhắc lại code"
expect lint "Bad-Name.py:2: comment nhắc lại code"
expect lint "WARN scale: 2 feature > 1"
expect lint "bad: exit 3 (ẩn 1 dòng đầu)"
expect lint "specs/login.spec:17: tên scenario không được chứa ID — chuyển ID thành tag (vd: ts-01)"
expect lint "specs/login.spec:18: tag 'P1' sai quy tắc (chữ thường không dấu, chỉ [a-z0-9] và -)"
expect lint "specs/login.spec:18: tag 'đăng-nhập' sai quy tắc"
expect lint "specs/login.spec:17: scenario thiếu tag ts-<n> (truy vết về test scenario)"
expect lint "specs/login.spec:19: step phải bắt đầu bằng động từ viết thường (bấm, chọn, nhập, kiểm tra, ...): Màn \"Login\" hiển thị"
expect lint "specs/login.spec:21: trùng tag ts-01 trong spec"
expect lint "specs/login.spec:27: scenario có nhiều hơn 1 tag ts-<n>"
expect lint "specs/login.spec:21: scenario thiếu tag severity (s1 | s2 | s3)"
expect lint "specs/login.spec:21: scenario thiếu tag area (a1 | a2 | a3 | a4)"
expect_not lint "specs/login.spec:9: scenario thiếu tag severity"
expect lint "specs/login.spec:31: step phải bắt đầu bằng động từ viết thường (bấm, chọn, nhập, kiểm tra, ...): Đóng app"
expect lint "specs/login.spec:9: chuỗi 3 step lặp lại ở 2 nơi (specs/login.spec:9, specs/login.spec:23) — gom thành concept"
expect lint "specs/concepts/login.cpt:6: concept phải bắt đầu bằng động từ viết thường (bấm, chọn, nhập, kiểm tra, ...): Đăng nhập lại"
expect lint "specs/concepts/login.cpt:9: trùng concept 'đăng nhập bằng số <a> và OTP <b>' (đã có ở specs/concepts/login.cpt:1)"
expect lint "tests/login_steps.ts:2: step implementation phải bắt đầu bằng động từ viết thường: Bấm nút <name>"
expect lint "specs/thanh-toan/chuyen-tien/qua-sau/chuyen-noi-bo.spec: thư mục spec sâu quá 3 cấp (tối đa <nhóm>/<tính năng>/<file>)"
expect lint "specs/Login/test.spec: tên 'Login' sai quy tắc (chữ thường không dấu, chỉ [a-z0-9] và -)"
expect lint "specs/Login/test.spec: tên chung chung 'test' — đặt theo tính năng/nội dung"
expect lint "DIR-02 mức độ không hợp lệ: S5 (S1–S4)"
expect lint "NAME-04 thiếu 'Mức độ' (S1–S4)"
expect lint "debt.md:4: D1 mức S1 chưa xử lý — S1 không được tồn đọng, sửa ngay"
expect lint "D2 thiếu Xử lý (task/ticket)"
expect lint "D2 thiếu Hạn (YYYY-MM-DD)"
expect lint "WARN debt: D3 (S3) quá hạn 2000-01-01"
expect lint "ID không hợp lệ: X6 (dạng D<n>)"
expect lint "D7 mức 'S9' không hợp lệ (S1–S4)"
expect lint "D8 trạng thái 'wip' không hợp lệ (open | doing | done)"
expect lint "trùng ID D2"

s_fix() { run "$1" pipeline-check fix --project "$2"; }
step fix s_fix
expect fix "format: exit 4"

s_run_mutation() { run "$1" pipeline-check run mutation --project "$2"; run "$1" pipeline-check run e2e --project "$2"; }
step run_mutation s_run_mutation
expect run_mutation "low: exit 1"
grep -q "(2 lỗi)" "$T/sh.run_mutation.out" && { FAILS=$((FAILS + 1)); echo "✗ run_mutation: mutation.core lẽ ra PASS nhờ .pass"; }
expect run_mutation "pipeline.conf: không có lệnh e2e.*"

# Lỗi đã gặp: | trong `code` và \| (GFM) bị tách cột → cột Vì sao lệch.
s_cl_cells() {
    write_changelog "$2/$F" good
    sed 's/| requestOtp() |/| requestOtp() `a | b` và c \\| d |/' "$2/$F/changelog.md" > "$2/$F/cl.tmp" && cat "$2/$F/cl.tmp" > "$2/$F/changelog.md"; rm "$2/$F/cl.tmp"
    grep -F 'requestOtp' "$2/$F/changelog.md"
    run "$1" pipeline-check verify "$2/$F" --stage done
    write_changelog "$2/$F" good
}
step cl_cells s_cl_cells
expect cl_cells 'requestOtp() `a | b` và c /| d'
expect_not cl_cells "thiếu nguồn ở cột Vì sao"
expect_not cl_cells "dòng thiếu Task"
expect_not cl_cells "ngoài kế hoạch"

# Lỗi đã gặp: đổi tên chỉ khác hoa/thường — bản sh báo "ghi xoá nhưng file vẫn còn" trên hệ thống file không phân biệt hoa/thường.
s_cl_case() {
    write_changelog "$2/$F" good
    printf '| 2026-11-28 | T1 | xoá | `src/Foo.ts` | đổi tên | Phát sinh: đổi tên file | |\n| 2026-11-28 | T1 | tạo | `src/foo.ts` | đổi tên | Phát sinh: đổi tên file | |\n' >> "$2/$F/changelog.md"
    echo x > "$2/src/foo.ts"
    run "$1" pipeline-check verify "$2/$F" --stage done
    rm -f "$2/src/foo.ts"; write_changelog "$2/$F" good
}
step cl_case s_cl_case
expect_not cl_case "src/Foo.ts: changelog ghi"
expect_not cl_case "src/foo.ts: changelog ghi"

section main
s_lint_changed() { echo "rule=0" > "$2/lint.cfg"; run "$1" pipeline-check verify "$2/$F" --stage done; }
step lint_changed s_lint_changed
expect lint_changed "lint.cfg: lint config/conventions bị sửa"

s_refreeze_noreason() { run "$1" pipeline-check freeze "$2/$F" --lint-only; }
step refreeze_noreason s_refreeze_noreason
expect refreeze_noreason "--lint-only cần --reason"

s_refreeze() { run "$1" pipeline-check freeze "$2/$F" --lint-only --reason "user ok"; run "$1" pipeline-check verify "$2/$F" --stage done; }
step refreeze s_refreeze
expect refreeze "lint config đã đóng băng lại"

s_restart() { run "$1" pipeline-check restart "$2/$F" --reason "TS-01 expected sai"; ls "$2/$F"; }
step restart s_restart
expect restart "acceptance-v1.md (read-only, lưu trữ)"

s_v2() {
    sed 's/Version:\*\* v1/Version:** v1/; s/| Vào Home |/| Vào Home, hiện tên |/' "$2/$F/acceptance-v1.md" > "$2/$F/acceptance.md"
    touch "$2/$F/reviews/reviewer-plan.md"; run "$1" pipeline-check freeze "$2/$F"
    chmod u+w "$2/$F/acceptance.md"
    sed 's/Version:\*\* v1/Version:** v2/' "$2/$F/acceptance.md" > "$2/$F/acc.tmp" && cat "$2/$F/acc.tmp" > "$2/$F/acceptance.md" && rm "$2/$F/acc.tmp"
    touch "$2/$F/reviews/reviewer-plan.md"; run "$1" pipeline-check freeze "$2/$F"
    printf '## 13. Lần làm trước\n- **Yêu cầu ban đầu:** R1 đăng nhập OTP\n- **Ví dụ sai:** acceptance-v1 TS-01 chỉ kiểm vào Home\n' >> "$2/$F/analysis.md"
    touch "$2/$F/reviews/reviewer-plan.md"; run "$1" pipeline-check freeze "$2/$F"
    printf -- '- **Vì sao sai:** thiếu kiểm tên hiển thị\n- **Điều chỉnh:** R1 thêm hiện tên\n' >> "$2/$F/analysis.md"
    touch "$2/$F/reviews/reviewer-plan.md"; run "$1" pipeline-check freeze "$2/$F"
    touch "$2/$F/reviews/reviewer-done.md"; run "$1" pipeline-check verify "$2/$F" --stage done
    run "$1" pipeline-check cleanup "$2/$F"; ls "$2/$F"
}
step v2 s_v2
expect v2 "Version v1 đã dùng cho acceptance cũ"
expect v2 "analysis.md: thiếu mục '## 13. Lần làm trước' (acceptance v2: bắt đầu lại phải ghi yêu cầu ban đầu + ví dụ sai)"
expect v2 "mục 13 thiếu 'Vì sao sai'"
expect v2 "mục 13 thiếu 'Điều chỉnh'"
expect v2 "FROZEN v2, read-only"
expect v2 "đã dọn 1 acceptance cũ"

s_v2_file() { sed 's/[0-9a-f]\{64\}/<SHA>/' "$2/$F/freeze.ini"; }
step v2_file s_v2_file
expect v2_file "archive.changed = TS-01"

section par
s_lessons() { run "$1" pipeline-check lessons "$2/docs/knowledge"; }
step lessons s_lessons
expect lessons "L1 tag #unknown chưa có trong vocabulary"
expect lessons "L2 không có file"
expect lessons "ID không hợp lệ: X9"
expect lessons "L3 active nhưng không có trong index"

# ---------- song song: waves, merge-changelog ----------
write_waves() {  # $1 = thư mục
    mkdir -p "$1"; cat > "$1/tasks.md" <<'EOF'
# W — Tasks
## Tổng quan
| # | Task | Output chính | Scenario | Phụ thuộc | Kích thước | Trạng thái |
|---|---|---|---|---|---|---|
| T1 | a | | TS-01 | — | S | done |
| T2 | b | | TS-01 | T1 | S | todo |
| T3 | c | | TS-01 | — | S | todo |
| T4 | d | | TS-01 | T2 | S | todo |
| T5 | e | | TS-01 | T3, T4 | S | todo |

## Chi tiết task
### T2 — b
| Thao tác | Đường dẫn | Nội dung |
|---|---|---|
| sửa | `src/a.ts` | x |
### T3 — c
| Thao tác | Đường dẫn | Nội dung |
|---|---|---|
| sửa | `src/a.ts` | x |
| tạo | `src/c.ts` | x |
EOF
}
s_waves() {
    write_waves "$2/wv"; run "$1" pipeline-check waves "$2/wv"
    sed -i 's/| T1 | a | | TS-01 | — |/| T1 | a | | TS-01 | T5 |/; s/| done |/| todo |/' "$2/wv/tasks.md"
    run "$1" pipeline-check waves "$2/wv"
    mkdir -p "$2/wb"; cat > "$2/wb/tasks.md" <<'EOF'
## Tổng quan
| # | Task | Phụ thuộc | Trạng thái |
|---|---|---|---|
| T1 | a | — | done |
| T2 | b | T1 | doing |
| T3 | c | — | todo |
| T4 | d | T1 | todo |
| T5 | e | — | blocked (thiếu môi trường) |
| T6 | f | T5 | todo |
| T7 | g | T6 | todo |

### T2 — b
| Thao tác | Đường dẫn | Nội dung |
|---|---|---|
| sửa | `src/a.ts` | x |
### T3 — c
| Thao tác | Đường dẫn | Nội dung |
|---|---|---|
| sửa | `src/a.ts` | x |
EOF
    echo "== doing/blocked"; run "$1" pipeline-check waves "$2/wb"
}
step waves s_waves
expect waves "Giao ngay: T2"
expect waves "Bị chặn: T5"
expect waves "Đợt 1: T2 (đang chạy), T4"
expect waves "Đợt 2: T3"
expect waves "Chờ task bị chặn: T6, T7"
expect waves "Giao ngay: T4"
expect waves "RESULT: PASS (2 đợt, 6 task chưa xong)"
expect waves "Đã xong: T1"
expect waves "Đợt 1: T2"
expect waves "  T3: chung file \`src/a.ts\` với T2 → đợt sau"
expect waves "Đợt 2: T3, T4"
expect waves "Đợt 3: T5"
expect waves "RESULT: PASS (3 đợt, 4 task chưa xong)"
expect waves "không xếp được T1, T2, T4, T5 — phụ thuộc vòng"

s_merge() {
    d="$2/wv"; mkdir -p "$d/changelog"
    printf '| Ngày | Task | Thao tác | Đường dẫn | Thay đổi | Vì sao | Commit |\r\n|---|---|---|---|---|---|---|\r\n| 1 | T2 | sửa | `src/a.ts` | x | R1 | |\r\n' > "$d/changelog/T2.md"
    printf '| 1 | T3 | tạo | `src/c.ts` | x | R1 | |' > "$d/changelog/T3.md"
    run "$1" pipeline-check merge-changelog "$d"; cat "$d/changelog.md"; [ -d "$d/changelog" ] && echo "CÒN changelog/"
    run "$1" pipeline-check merge-changelog "$d"
}
step merge s_merge
expect merge "RESULT: PASS — đã gộp 2 dòng từ 2 file"
expect merge "# wv — Changelog"
expect merge "| 1 | T3 | tạo | \`src/c.ts\` | x | R1 | |"
expect merge "RESULT: PASS — không có changelog/<task>.md để gộp"
expect_not merge "CÒN changelog/"

# Lỗi đã gặp (waves): Done/DOING/Blocked bị coi là todo, phụ thuộc t1 bị bỏ qua, ID trùng, heading ### không phải task không
# reset task hiện tại, file lấy từ backtick đầu tiên của dòng (identifier) thay vì cột Đường dẫn, tasks.md có BOM.
s_waves_strict() {
    mkdir -p "$2/wc"; cat > "$2/wc/tasks.md" <<'EOF'
## Tổng quan
| # | Task | Phụ thuộc | Trạng thái |
|---|---|---|---|
| T1 | a | — | done |
| T2 | b | t1 | đang làm |
| T2 | b2 | — | todo |
| T3 | c | T1–T2 | todo |
| T4 | d | T1 (API) | todo |
EOF
    echo "== lỗi"; run "$1" pipeline-check waves "$2/wc"
    mkdir -p "$2/wd"; printf '## Tổng quan\n| # | Task | Phụ thuộc |\n|---|---|---|\n| T1 | a | — |\n' > "$2/wd/tasks.md"
    echo "== thiếu cột"; run "$1" pipeline-check waves "$2/wd"
    mkdir -p "$2/we"; cat > "$2/we/tasks.md" <<'EOF'
## Tổng quan
| # | Task | Phụ thuộc | Trạng thái |
|---|---|---|---|
| T1 | a | — | Done |
| T2 | b | t1 | DOING |
| T3 | c | T1 | todo |
| T4 | d | — |  Blocked (chờ API)  |
| T5 | e | t3 | Todo |
| T6 | f | — | todo |
| T7 | g | — | todo |

### T2 — b
| Thao tác | Đường dẫn | Nội dung |
|---|---|---|
| sửa | `./src/a.ts` | x |
### Ghi chú chung
| Thao tác | Đường dẫn | Nội dung |
|---|---|---|
| sửa | `src/x.ts` | x |
### T3 — c
| Thao tác | Đường dẫn | Nội dung |
|---|---|---|
| sửa `fooBar()` | src/a.ts | gọi `fooBar()` |
### T7 — g
| Thao tác | Đường dẫn | Nội dung |
|---|---|---|
| tạo | `src/x.ts` | x |
EOF
    echo "== hợp lệ"; run "$1" pipeline-check waves "$2/we"
    mkdir -p "$2/wf"; printf '\357\273\277## Tổng quan\n| # | Task | Phụ thuộc | Trạng thái |\n|---|---|---|---|\n| T9 | a | — | todo |\n' > "$2/wf/tasks.md"
    echo "== bom"; run "$1" pipeline-check waves "$2/wf"
}
step waves_strict s_waves_strict
expect waves_strict "tasks.md: T2 trạng thái 'đang làm' không hợp lệ (todo | doing | done | blocked (<lý do>))"
expect waves_strict "tasks.md: trùng ID T2 trong bảng Tổng quan"
expect waves_strict "tasks.md: T3 phụ thuộc 'T1–T2' không hợp lệ"
expect waves_strict "tasks.md: T4 phụ thuộc 'T1 (API)' không hợp lệ"
expect waves_strict "tasks.md: bảng Tổng quan thiếu cột 'Trạng thái'"
expect waves_strict "Đã xong: T1"
expect waves_strict "Bị chặn: T4"
expect waves_strict "Đợt 1: T2 (đang chạy), T6, T7"
expect waves_strict "  T3: chung file \`src/a.ts\` với T2 → đợt sau"
expect waves_strict "Đợt 2: T3"
expect waves_strict "Đợt 3: T5"
expect waves_strict "Giao ngay: T6, T7"
expect waves_strict "WARN tasks.md: T5 không có file Output (cột Đường dẫn) — không kiểm được xung đột file"
expect waves_strict "WARN tasks.md: T6 không có file Output"
expect waves_strict "RESULT: PASS (3 đợt, 6 task chưa xong)"
expect waves_strict "Đợt 1: T9"
expect_not waves_strict "T7: chung file"
expect_not waves_strict "WARN tasks.md: T4"

# Lỗi đã gặp (merge-changelog): fragment có BOM mất dòng đầu, tên có dấu cách/ký tự glob làm vỡ vòng lặp, .MD bị bỏ qua,
# T10 gộp trước T2, dòng nối vào cuối file (ngoài bảng), thư mục feature không tồn tại vẫn PASS.
s_merge_more() {
    d="$2/wm"; mkdir -p "$d/changelog"
    printf '# wm — Changelog\n\n| Ngày | Task | Thao tác | Đường dẫn | Thay đổi | Vì sao | Commit |\n|---|---|---|---|---|---|---|\n| 1 | T1 | tạo | `src/1.ts` | x | R1 | |\n\n## Ghi chú\n- x\n' > "$d/changelog.md"
    printf '\357\273\277| 1 | T2 | tạo | `src/2.ts` | x | R1 | |\n' > "$d/changelog/T2.md"
    printf '| 1 | T10 | tạo | `src/10.ts` | x | R1 | |\n' > "$d/changelog/T10.md"
    printf '| 1 | T3 | tạo | `src/3.ts` | x | R1 | |\n' > "$d/changelog/T3.MD"
    printf '| 1 | Ta | tạo | `src/a.ts` | x | R1 | |\n' > "$d/changelog/a b.md"
    printf '| 1 | Tx | tạo | `src/x.ts` | x | R1 | |\n' > "$d/changelog/x[1].md"
    run "$1" pipeline-check merge-changelog "$d"; tr '\n' '~' < "$d/changelog.md"; echo; [ -d "$d/changelog" ] && echo "CÒN changelog/"
    e="$2/wn"; mkdir -p "$e/changelog"; printf '# wn — Changelog\n\nChưa có bảng.\n' > "$e/changelog.md"
    printf '| 1 | T1 | tạo | `src/1.ts` | x | R1 | |\n' > "$e/changelog/T1.md"
    run "$1" pipeline-check merge-changelog "$e"; tr '\n' '~' < "$e/changelog.md"; echo
    run "$1" pipeline-check merge-changelog "$2/khong-co"
}
step merge_more s_merge_more
expect merge_more "RESULT: PASS — đã gộp 5 dòng từ 5 file"
expect merge_more '# wm — Changelog~~| Ngày | Task | Thao tác | Đường dẫn | Thay đổi | Vì sao | Commit |~|---|---|---|---|---|---|---|~| 1 | T1 | tạo | `src/1.ts` | x | R1 | |~| 1 | T2 | tạo | `src/2.ts` | x | R1 | |~| 1 | T3 | tạo | `src/3.ts` | x | R1 | |~| 1 | T10 | tạo | `src/10.ts` | x | R1 | |~| 1 | Ta | tạo | `src/a.ts` | x | R1 | |~| 1 | Tx | tạo | `src/x.ts` | x | R1 | |~~## Ghi chú~- x~'
expect merge_more '# wn — Changelog~~Chưa có bảng.~~| Ngày | Task | Thao tác | Đường dẫn | Thay đổi | Vì sao | Commit |~|---|---|---|---|---|---|---|~| 1 | T1 | tạo | `src/1.ts` | x | R1 | |~'
expect merge_more "khong-co: không tồn tại"
expect_not merge_more "CÒN changelog/"

# ---------- test scenario (skill sj96-test-design) ----------
section tests setup_login
write_scenarios() {  # $1 = file, $2 = good|bad
    if [ "$2" = good ]; then
        cat > "$1" <<'EOF'
# Login — Test scenarios
## 1. Độ phủ
| Nguồn | Điều cần kiểm | Scenario |
|---|---|---|
| R1 | OTP đúng | TS-01 |
| R2 | SĐT sai độ dài | TS-02 |
## 2. Phân tích kỹ thuật
### 2.1 Phân vùng & giá trị biên (EP, BVA)
| Input | Vùng hợp lệ | Vùng không hợp lệ | Giá trị biên | Scenario |
|---|---|---|---|---|
| SĐT | 10 số | 9 số; 11 số | 9 · 10 · 11 | TS-02 |
## 3. Test scenario
### TS-01 — Đăng nhập với OTP đúng
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** UC, EP
- **Chuẩn bị môi trường:** staging, tài khoản test
- **Tự động hoá:** gauge `specs/login.spec`
- **Dọn dẹp:** không cần — chỉ đọc
### TS-02 — SĐT 9 số bị từ chối
- **Nguồn:** R2
- **Loại:** boundary
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** BVA
- **Chuẩn bị môi trường:** màn login
- **Dữ liệu kiểm thử:** `phone = 091234567`
- **Cách verify:** manual
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Nhập 9 số | Lỗi "SĐT không hợp lệ" |

- **Bằng chứng phải nộp:** screenshot
- **Dọn dẹp:** xoá OTP đã sinh, đăng xuất
- **Tự động hoá:** không
EOF
    else
        cat > "$1" <<'EOF'
# Login — Test scenarios
## 1. Độ phủ
| Nguồn | Điều cần kiểm | Scenario |
|---|---|---|
| R1 | OTP đúng | TS-01 |
## 3. Test scenario
### TS-01 — Đăng nhập với OTP đúng
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Kỹ thuật:** UC, XYZ
- **Chuẩn bị môi trường:** có
- **Dữ liệu kiểm thử:** `otp = 1`
- **Cách verify:** manual
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Nhập | Vào Home |

- **Bằng chứng phải nộp:** screenshot
### TS-02 — Thiếu kỹ thuật
- **Nguồn:** R2
- **Loại:** boundary
- **Severity:** s2
- **Area:** a3
- **Chuẩn bị môi trường:** màn login
- **Dữ liệu kiểm thử:** `phone = 1`
- **Cách verify:** manual
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Nhập | Lỗi |

- **Bằng chứng phải nộp:** screenshot
EOF
    fi
}
s_tests_good() { write_scenarios "$2/$F/test-scenarios.md" good; run "$1" pipeline-check verify-tests "$2/$F/test-scenarios.md" --analysis "$2/$F/analysis.md"; }
step tests_good s_tests_good
expect tests_good "RESULT: PASS"

s_tests_bad() { write_scenarios "$2/$F/test-scenarios.md" bad; run "$1" pipeline-check verify-tests "$2/$F/test-scenarios.md" --analysis "$2/$F/analysis.md"; }
step tests_bad s_tests_bad
expect tests_bad "test-scenarios.md:7: TS-01 Kỹ thuật 'XYZ' không hợp lệ"
expect tests_bad "TS-02 thiếu 'Kỹ thuật'"
expect tests_bad "TS-01 thiếu 'Dọn dẹp'"
expect tests_bad "requirement R2 trong analysis.md chưa có trong bảng độ phủ"
expect tests_bad "TS-02 không gắn với nguồn nào trong bảng độ phủ"

s_tests_gauge_bad() {
    cat >> "$2/$F/test-scenarios.md" <<'EOF'
### TS-07 — Scenario không có trong spec
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** UC
- **Chuẩn bị môi trường:** staging, tài khoản test
- **Tự động hoá:** gauge `specs/login.spec`
- **Dọn dẹp:** không cần — chỉ đọc
### TS-08 — Spec không tồn tại
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** UC
- **Chuẩn bị môi trường:** staging, tài khoản test
- **Tự động hoá:** gauge `specs/missing.spec`
- **Dọn dẹp:** không cần — chỉ đọc
### TS-09 — Scenario chưa có step
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** UC
- **Chuẩn bị môi trường:** staging, tài khoản test
- **Tự động hoá:** gauge `specs/login.spec`
- **Dọn dẹp:** không cần — chỉ đọc
### TS-10 — Thiếu đường dẫn
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s2
- **Area:** a3
- **Kỹ thuật:** UC
- **Chuẩn bị môi trường:** staging, tài khoản test
- **Tự động hoá:** gauge specs/login.spec
- **Dọn dẹp:** không cần — chỉ đọc
EOF
    run "$1" pipeline-check verify-tests "$2/$F/test-scenarios.md" --analysis "$2/$F/analysis.md"
}
step tests_gauge_bad s_tests_gauge_bad
expect tests_gauge_bad "TS-07 không có scenario mang tag ts-07 trong specs/login.spec"
expect tests_gauge_bad "TS-08 spec Gauge specs/missing.spec không tồn tại"
expect tests_gauge_bad "TS-09 scenario trong specs/login.spec chưa có step"
expect tests_gauge_bad "TS-10 'gauge' cần đường dẫn spec trong backtick"

s_sev() {  # Severity (s1–s3) + Area (a1–a4) thay Ưu tiên; tag Gauge phải khớp
    cat > "$2/$F/sev.md" <<'EOF'
# Test scenario — severity/area
## 1. Độ phủ
| Nguồn | Nội dung | Scenario |
|---|---|---|
| R1 | OTP đúng | TS-01, TS-03 |
## 3. Test scenario
### TS-01 — Đăng nhập với OTP đúng
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s2
- **Area:** a4
- **Kỹ thuật:** UC
- **Chuẩn bị môi trường:** staging
- **Tự động hoá:** gauge `specs/login.spec`
- **Dọn dẹp:** không cần — chỉ đọc
### TS-03 — Còn dùng Ưu tiên
- **Nguồn:** R1
- **Loại:** edge
- **Ưu tiên:** P0
- **Severity:** s4
- **Area:** a9 — toàn hệ thống
- **Kỹ thuật:** EG
- **Chuẩn bị môi trường:** staging
- **Dữ liệu kiểm thử:** không cần
- **Cách verify:** manual
- **Bước:**

| # | Hành động | Expected result |
|---|---|---|
| 1 | Mở app | Màn login |

- **Bằng chứng phải nộp:** screenshot
- **Dọn dẹp:** không cần
EOF
    run "$1" pipeline-check verify-tests "$2/$F/sev.md"; rm "$2/$F/sev.md"
}
step sev s_sev
expect sev "TS-01 scenario trong specs/login.spec thiếu tag s2 (khớp Severity)"
expect sev "TS-01 scenario trong specs/login.spec thiếu tag a4 (khớp Area)"
expect sev "TS-03 dùng 'Ưu tiên' — thay bằng 'Severity: s1|s2|s3' + 'Area: a1|a2|a3|a4'"
expect sev "TS-03 Severity 's4' không hợp lệ (s1 | s2 | s3)"
expect sev "TS-03 Area 'a9' không hợp lệ (a1 | a2 | a3 | a4)"

s_steps() { run "$1" pipeline-check steps --project "$2" --grep "nhập"; }
step steps s_steps
expect steps "concept: đăng nhập bằng số <phone> và OTP <otp>  (specs/concepts/login.cpt:1)"
expect steps "step: nhập số điện thoại <phone>  (tests/login_steps.ts:1)"
expect steps "RESULT: 4 mục"

s_tests_noanalysis() { run "$1" pipeline-check verify-tests "$2/$F/test-scenarios.md" --analysis "$2/$F/missing.md"; }
step tests_noanalysis s_tests_noanalysis
expect tests_noanalysis "missing.md: không tồn tại"

# ---------- acceptance trỏ spec Gauge: đóng băng spec, hook, báo cáo Gauge ----------
section gauge
guard_case() {  # $1 = impl, $2 = root, $3 = client, $4 = json → in exit code + stderr
    printf '%s' "$4" | run "$1" guard-acceptance --client "$3" > "$T/g.out" 2> "$T/g.err"
    echo "exit=$? out=$(cat "$T/g.out")"; tr -d '\r' < "$T/g.err" | head -n 2
}
G=docs/features/so-du
write_gauge_feature() {  # $1 = root
    r=$1; g="$r/$G"; mkdir -p "$g" "$r/specs/vi/so-du"
    cat > "$g/analysis.md" <<'EOF'
# Số dư — Phân tích
## 1. Mục tiêu
- Chủ ví xem số dư
## 2. Phạm vi
- **Pipeline:** Automation
- **Tính năng:** so-du
- **Đổi UI/UX:** Không
- **Công nghệ mới:** Không
- In scope: xem số dư
## 3. Góc nhìn người dùng
### 3.2 Nhu cầu
| ID | Câu chuyện người dùng | Thành công khi | Ưu tiên |
|---|---|---|---|
| U1 | Là chủ ví, tôi muốn xem số dư, để biết còn đủ tiền | thấy số dư đúng | P0 |
### 3.3 Trải nghiệm hiện tại
- Không áp dụng — API mới, chưa có người dùng
### 3.4 Trải nghiệm mong muốn
| U | # | Người dùng làm | Thấy / nhận được | Trải nghiệm mong muốn |
|---|---|---|---|---|
| U1 | 1 | gửi request xem số dư | số dư VND | phản hồi dưới 300ms |
## 4. Luồng nghiệp vụ
### 4.1 Luồng chính
1. Gọi API số dư
## 5. Yêu cầu chi tiết
| ID | Yêu cầu | Nhu cầu | Nguồn | Acceptance criteria |
|---|---|---|---|---|
| R1 | Xem số dư ví của mình | U1 | Jira | 200 + số dư VND |
## 6. Phân tích theo tầng
### 6.0 Code base hiện tại
- Không áp dụng — spec mới cho API đã có, không đọc code app
### 6.1 Kiến trúc
- **Hiện tại:** chưa có spec số dư
- **Theo yêu cầu:** `specs/vi/so-du/`
### 6.2 Hệ thống
- **Hiện tại:** API `GET /v1/wallets/{id}/balance`
- **Theo yêu cầu:** không đổi API
### 6.3 Logic
- **Hiện tại:** số dư không âm
- **Theo yêu cầu:** kiểm số dư không âm
### 6.4 Độ phù hợp kiến trúc
- Không áp dụng — chỉ viết spec, không đổi kiến trúc app
## 7. Ảnh hưởng kỹ thuật
| Thay đổi | Phụ thuộc bị ảnh hưởng | Bằng chứng (cách tìm) | Xử lý |
|---|---|---|---|
| Không ảnh hưởng phần có sẵn | — | grep `balance`: 0 chỗ | — |
## 8. Output đạt được
| Output | Người dùng nhận được | Đo bằng | Trong phạm vi lần này | Giới hạn |
|---|---|---|---|---|
| Spec số dư | U1 | TS-01, TS-02 PASS | có | — |
## 9. Mâu thuẫn giữa các nguồn
Không có
## 10. Giả định
Không có
## 11. Lesson áp dụng
Không có
## 12. Câu hỏi mở
| # | Câu hỏi | Hỏi ai | Đề xuất trả lời | Trả lời |
|---|---|---|---|
EOF
    cat > "$g/acceptance.md" <<'EOF'
# Số dư — Acceptance
> **Trạng thái:** DRAFT · **Version:** v1 · **Đóng băng:** chưa
## 1. Độ phủ
| Nguồn | Nội dung | Scenario |
|---|---|---|
| R1 | Xem số dư | TS-01, TS-02 |
## 2. Test scenario
### TS-01 — Chủ ví xem được số dư
- **Nguồn:** R1
- **Loại:** happy
- **Severity:** s1
- **Area:** a2
- **Chuẩn bị môi trường:** staging, tài khoản test
- **Cách verify:** gauge `specs/vi/so-du/xem-so-du.spec`
- **Dọn dẹp:** không cần — chỉ đọc
### TS-02 — Không xem được ví người khác
- **Nguồn:** R1
- **Loại:** error
- **Severity:** s1
- **Area:** a2
- **Chuẩn bị môi trường:** staging, tài khoản test
- **Cách verify:** gauge `specs/vi/so-du/xem-so-du.spec`
- **Dọn dẹp:** không cần — chỉ đọc
## 3. Checklist
- [ ] C-01 Lint pass
EOF
    cat > "$g/tasks.md" <<'EOF'
# Số dư — Task breakdown
## Tổng quan
| # | Task | Output chính | Scenario | Phụ thuộc | Kích thước | Trạng thái |
|---|---|---|---|---|---|---|
| T1 | Viết spec số dư | spec | TS-01, TS-02 | — | S | done |

## Chi tiết task

### T1 — Viết spec xem số dư ví
- **Mục tiêu:** Spec Gauge cho TS-01, TS-02 chạy được.
- **Scenario:** TS-01, TS-02
- **Input:** OpenAPI ví
- **Output:**

| Thao tác | Đường dẫn | Nội dung cụ thể |
|---|---|---|
| tạo | `specs/vi/so-du/xem-so-du.spec` | scenario ts-01, ts-02 |

- **Cách làm:**
  1. Viết spec
- **Done khi:**
  - [ ] `gauge validate` PASS
- **Ngoài phạm vi:** không làm UI
- **Rủi ro / giả định:** Không có
EOF
    printf '# Số dư ví\n\nTags: api, so-du\n\n## chủ ví xem được số dư\nTags: ts-01, s1, a2\n\n* xem số dư hợp lệ của ví "của mình"\n' > "$r/specs/vi/so-du/xem-so-du.spec"
    printf '# xem số dư hợp lệ của ví <whose>\n* gửi request xem số dư ví <whose>\n' > "$r/specs/vi/so-du/so-du.cpt"
    write_workplan "$r"; write_reviews "$g"
    sed 's/kế hoạch/hoàn thành/' "$g/reviews/reviewer-plan.md" > "$g/reviews/reviewer-done.md"
}
s_g_plan() { write_gauge_feature "$2"; run "$1" pipeline-check verify "$2/$G" --stage plan; }
step g_plan s_g_plan
expect g_plan "acceptance.md:16: TS-02 không có scenario mang tag ts-02 trong specs/vi/so-du/xem-so-du.spec"
expect_not g_plan "TS-01 thiếu 'Dữ liệu kiểm thử'"
expect_not g_plan "mục 6.0"
expect_not g_plan "mục 3.3"
expect_not g_plan "mục 6.4"
expect_not g_plan "reviews/"

add_ts02() { printf '\n## không xem được ví người khác\nTags: ts-02, s1, a2\n\n* gửi request xem số dư ví "của người khác"\n' >> "$1/specs/vi/so-du/xem-so-du.spec"; }
s_g_freeze() {
    add_ts02 "$2"
    run "$1" pipeline-check freeze "$2/$G"; sed 's/[0-9a-f]\{64\}/<SHA>/' "$2/$G/freeze.ini" | grep '^spec'
}
step g_freeze s_g_freeze
expect g_freeze "gauge files frozen: 2"
expect g_freeze "spec = specs/vi/so-du/so-du.cpt <SHA>"
expect g_freeze "spec = specs/vi/so-du/xem-so-du.spec <SHA>"

setup_gfrozen() {  # như sau g_freeze: feature so-du có spec ts-01 + ts-02, đã freeze
    for impl in $IMPLS; do write_gauge_feature "$T/$impl"; add_ts02 "$T/$impl"; run "$impl" pipeline-check freeze "$T/$impl/$G" > /dev/null 2>&1; done
}
# g_guard chỉ chạy hook, không đổi trạng thái → section riêng, song song với chuỗi gauge.
section gguard setup_gfrozen
s_g_guard() {
    r=$2; cwd=$(winpath "$r" | sed 's/\\/\\\\/g'); S=specs/vi/so-du/xem-so-du.spec
    for c in \
        "claude|{\"tool_name\":\"Edit\",\"cwd\":\"$cwd\",\"tool_input\":{\"file_path\":\"$S\",\"old_string\":\"a\"}}" \
        "claude|{\"tool_name\":\"Write\",\"cwd\":\"$cwd\",\"tool_input\":{\"file_path\":\"specs/vi/so-du/so-du.cpt\"}}" \
        "claude|{\"tool_name\":\"Bash\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"sed -i s/a/b/ $S\"}}" \
        "claude|{\"tool_name\":\"Bash\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"npx gauge run --tags ts-01 $S\"}}" \
        "claude|{\"tool_name\":\"Bash\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"gauge validate specs/vi/so-du/../so-du/xem-so-du.spec\"}}" \
        "claude|{\"tool_name\":\"Edit\",\"cwd\":\"$cwd\",\"tool_input\":{\"file_path\":\"specs/login.spec\"}}" \
        "claude|{\"tool_name\":\"Edit\",\"cwd\":\"$cwd\",\"tool_input\":{\"file_path\":\"specs/vi/../vi/so-du/xem-so-du.spec\"}}"; do
        echo "--- ${c%%|*} $(printf '%s' "${c#*|}" | cut -c1-70)"
        guard_case "$1" "$r" "${c%%|*}" "${c#*|}"
    done
}

step g_guard s_g_guard
section gauge
expect g_guard "specs/vi/so-du/xem-so-du.spec: spec/concept Gauge đã đóng băng cùng acceptance của so-du (chưa hoàn thành) — cấm sửa."
expect g_guard "specs/vi/so-du/so-du.cpt: spec/concept Gauge đã đóng băng"
expect g_guard "specs/vi/../vi/so-du/xem-so-du.spec: spec/concept Gauge đã đóng băng"

s_g_done_noreport() {
    chmod u+w "$2/$G/tasks.md"
    printf '\n## Kết quả acceptance\n| ID | Kết quả | Bằng chứng |\n|---|---|---|\n| TS-01 | PASS | gauge report |\n| TS-02 | PASS | gauge report |\n| C-01 | PASS | lint log |\n' >> "$2/$G/tasks.md"
    printf '# Số dư — Changelog\n| Ngày | Task | Thao tác | Đường dẫn | Thay đổi | Vì sao | Commit |\n|---|---|---|---|---|---|---|\n| 2026-11-29 | T1 | tạo | `specs/vi/so-du/xem-so-du.spec` | ts-01, ts-02 | R1, TS-01 | |\n' > "$2/$G/changelog.md"
    touch -t 202001010000 "$2/specs/vi/so-du/xem-so-du.spec"
    run "$1" pipeline-check verify "$2/$G" --stage done
}
step g_done_noreport s_g_done_noreport
expect g_done_noreport "reports/json-report/result.json: không có báo cáo Gauge"

write_report() {  # $1 = root, $2 = trạng thái ts-02
    mkdir -p "$1/reports/json-report"
    printf '{\n\t"specResults": [\n\t\t{\n\t\t\t"specHeading": "Số dư ví",\n\t\t\t"fileName": "C:\\\\proj\\\\specs\\\\vi\\\\so-du\\\\xem-so-du.spec",\n\t\t\t"tags": [\n\t\t\t\t"api"\n\t\t\t],\n\t\t\t"executionStatus": "failed",\n\t\t\t"scenarios": [\n\t\t\t\t{\n\t\t\t\t\t"scenarioHeading": "a",\n\t\t\t\t\t"tags": [\n\t\t\t\t\t\t"ts-01",\n\t\t\t\t\t\t"p0"\n\t\t\t\t\t],\n\t\t\t\t\t"executionStatus": "passed",\n\t\t\t\t\t"items": [{"executionStatus": "failed"}]\n\t\t\t\t},\n\t\t\t\t{\n\t\t\t\t\t"scenarioHeading": "b",\n\t\t\t\t\t"tags": ["ts-02", "p0"],\n\t\t\t\t\t"executionStatus": "%s"\n\t\t\t\t}\n\t\t\t]\n\t\t}\n\t]\n}\n' "$2" > "$1/reports/json-report/result.json"
}
s_g_done_failed() {
    write_report "$2" failed
    chmod u+w "$2/specs/vi/so-du/so-du.cpt" 2>/dev/null; cp "$2/specs/vi/so-du/so-du.cpt" "$2/cpt.bak"; echo '* kiểm tra số dư' >> "$2/specs/vi/so-du/so-du.cpt"
    run "$1" pipeline-check verify "$2/$G" --stage done
}
step g_done_failed s_g_done_failed
expect g_done_failed "TS-02 (specs/vi/so-du/xem-so-du.spec) = failed trong báo cáo Gauge"
expect g_done_failed "specs/vi/so-du/so-du.cpt: spec/concept Gauge đã đóng băng cùng acceptance bị sửa"
expect_not g_done_failed "TS-01 (specs/vi/so-du/xem-so-du.spec)"

s_g_done_stale() {
    cat "$2/cpt.bak" > "$2/specs/vi/so-du/so-du.cpt"; rm "$2/cpt.bak"
    write_report "$2" passed; touch -t 202001010000 "$2/reports/json-report/result.json"
    touch -t 203001010000 "$2/specs/vi/so-du/xem-so-du.spec"
    run "$1" pipeline-check verify "$2/$G" --stage done
}
step g_done_stale s_g_done_stale
expect g_done_stale "specs/vi/so-du/xem-so-du.spec: sửa sau lượt chạy Gauge cuối"
expect g_done_stale "reviews/reviewer-done.md: cũ hơn specs/vi/so-du/xem-so-du.spec"

s_g_done() { touch -t 203101010000 "$2/reports/json-report/result.json" "$2/$G/reviews/reviewer-done.md"; run "$1" pipeline-check verify "$2/$G" --stage done; }
step g_done s_g_done
expect g_done "RESULT: PASS"

s_g_unused() {
    printf "@Step('xem số dư ví <whose>')\n@Step('gửi request xem số dư ví <whose>')\n@Step('tạo JSON object <variable> <table>')\n@Step('xoá dữ liệu cũ')\n" > "$2/tests/so_du_steps.ts"
    printf "@Step('lưu <variable> bằng <value>')\n" > "$2/tests/core_variable_steps.ts"
    printf '# Số dư phụ\n\nTags: so-du\n\n## tạo dữ liệu\nTags: ts-03\n\n* tạo JSON object ":SC_a"\n\n   |json path|giá trị|\n   |$.a|1|\n\n* tạo JSON ":SC_b" bằng "{\\"x\\": 1}"\n' > "$2/specs/vi/so-du/du-lieu.spec"
    printf '# chuẩn bị ví <whose>\n* gửi request xem số dư ví <whose>\n' > "$2/specs/vi/so-du/chuan-bi.cpt"
    run "$1" pipeline-check steps --project "$2" --unused
}
step g_unused s_g_unused
expect g_unused "unused step: xoá dữ liệu cũ  (tests/so_du_steps.ts:4)"
expect g_unused "unused step: xem số dư ví <whose>  (tests/so_du_steps.ts:1)"
expect g_unused "unused concept: chuẩn bị ví <whose>  (specs/vi/so-du/chuan-bi.cpt:1)"
expect_not g_unused "gửi request xem số dư ví <whose>  (tests/so_du_steps.ts"
expect_not g_unused "tạo JSON object"
expect_not g_unused "core_variable_steps"
expect_not g_unused "xem số dư hợp lệ của ví"

s_g_lint() {
    printf '# Thiếu tag\n\nTags: api\n\n## a\nTags: ts-01\n\n* kiểm tra số dư\n' > "$2/specs/vi/so-du/thieu-tag.spec"
    run "$1" pipeline-check lint --project "$2" --tail 1 | grep 'specs/vi/so-du/'
}
step g_lint s_g_lint
expect g_lint "specs/vi/so-du/thieu-tag.spec:3: spec thiếu tag tính năng 'so-du' ở dòng Tags đầu spec (thư mục tính năng = slug = tag)"
expect_not g_lint "xem-so-du.spec: spec thiếu tag"

s_g_changelog() {
    printf '| 2026-11-29 | T1 | sửa | `specs/vi/so-du/du-lieu.spec` | thêm | Phát sinh: user muốn | |\n| 2026-11-29 | T1 | sửa | `specs/vi/so-du/thieu-tag.spec` | thêm | Phát sinh: TS-02 | |\n| 2026-11-29 | T1 | sửa | `specs/vi/so-du/chuan-bi.cpt` | thêm | Phát sinh: user quyết định 2026-11-29 | |\n' >> "$2/$G/changelog.md"
    run "$1" pipeline-check verify "$2/$G" --stage done
}
step g_changelog s_g_changelog
expect g_changelog "sửa specs/vi/so-du/du-lieu.spec: scenario chỉ được sửa/xoá khi yêu cầu thay đổi"
expect_not g_changelog "sửa specs/vi/so-du/thieu-tag.spec: scenario chỉ"
expect_not g_changelog "sửa specs/vi/so-du/chuan-bi.cpt: scenario chỉ"

# Lỗi đã gặp: scenario data table có nhiều mục cùng tag (mỗi dòng bảng một mục) — sh lấy mục đầu, ps lấy mục cuối.
write_report_rows() {  # $1 = root, $2/$3 = trạng thái dòng 1/2 của ts-02
    mkdir -p "$1/reports/json-report"
    printf '{\n\t"specResults": [\n\t\t{\n\t\t\t"fileName": "C:\\\\proj\\\\specs\\\\vi\\\\so-du\\\\xem-so-du.spec",\n\t\t\t"scenarios": [\n\t\t\t\t{\n\t\t\t\t\t"scenarioHeading": "a",\n\t\t\t\t\t"tags": ["ts-01"],\n\t\t\t\t\t"executionStatus": "passed"\n\t\t\t\t},\n\t\t\t\t{\n\t\t\t\t\t"scenarioHeading": "b",\n\t\t\t\t\t"tableRowIndex": 0,\n\t\t\t\t\t"tags": ["ts-02"],\n\t\t\t\t\t"executionStatus": "%s"\n\t\t\t\t},\n\t\t\t\t{\n\t\t\t\t\t"scenarioHeading": "b",\n\t\t\t\t\t"tableRowIndex": 1,\n\t\t\t\t\t"tags": ["ts-02"],\n\t\t\t\t\t"executionStatus": "%s"\n\t\t\t\t}\n\t\t\t]\n\t\t}\n\t]\n}\n' "$2" "$3" > "$1/reports/json-report/result.json"
}
s_g_report_rows() {
    write_report_rows "$2" passed failed; run "$1" pipeline-check verify "$2/$G" --stage done | grep 'TS-0' | sed 's/^/dòng 2 failed: /'
    write_report_rows "$2" failed passed; run "$1" pipeline-check verify "$2/$G" --stage done | grep 'TS-0' | sed 's/^/dòng 1 failed: /'
    write_report_rows "$2" passed passed; run "$1" pipeline-check verify "$2/$G" --stage done | grep 'TS-0' | sed 's/^/passed: /'
}
step g_report_rows s_g_report_rows
expect g_report_rows "dòng 2 failed: reports/json-report/result.json: TS-02 (specs/vi/so-du/xem-so-du.spec) = failed trong báo cáo Gauge (1/2 mục data table không passed)"
expect g_report_rows "dòng 1 failed: reports/json-report/result.json: TS-02 (specs/vi/so-du/xem-so-du.spec) = failed trong báo cáo Gauge (1/2 mục data table không passed)"
expect_not g_report_rows "passed: "
expect_not g_report_rows "TS-01 (specs"

# Lỗi đã gặp: pipeline.conf có UTF-8 BOM → bản sh đọc sai key ở dòng 1 (e2e.report) và đọc nhầm báo cáo mặc định.
s_g_conf_bom() {
    { printf '\357\273\277e2e.report = reports/khac.json\n'; cat "$2/docs/pipeline.conf"; } > "$2/conf.tmp" && cat "$2/conf.tmp" > "$2/docs/pipeline.conf"; rm "$2/conf.tmp"
    run "$1" pipeline-check verify "$2/$G" --stage done
}
step g_conf_bom s_g_conf_bom
expect g_conf_bom "reports/khac.json: không có báo cáo Gauge"

# ---------- đóng băng lại (freeze chạy lại khi đã có [current]), concept dùng chung, restart ----------
section frz
s_frz_freeze() {  # concept dùng chung ngoài thư mục spec (gọi trực tiếp + gián tiếp) đóng băng cùng spec; lint có dấu cách
    r=$2; write_gauge_feature "$r"; add_ts02 "$r"
    printf '* kiểm tra số dư chung của ví "của mình"\n' >> "$r/specs/vi/so-du/xem-so-du.spec"
    printf '# kiểm tra số dư chung của ví <whose>\n* chuẩn bị dữ liệu ví <whose>\n' > "$r/specs/concepts/vi.cpt"
    printf '# chuẩn bị dữ liệu ví <whose>\n* gửi request xem số dư ví <whose>\n' > "$r/specs/concepts/chung.cpt"
    echo "frozen = docs/quy tac.md" >> "$r/docs/pipeline.conf"; echo "rule" > "$r/docs/quy tac.md"
    run "$1" pipeline-check freeze "$r/$G"; sed 's/[0-9a-f]\{64\}/<SHA>/' "$r/$G/freeze.ini" | grep -E '^(spec|lint)'
}
step frz_freeze s_frz_freeze
expect frz_freeze "spec = specs/concepts/vi.cpt <SHA>"
expect frz_freeze "spec = specs/concepts/chung.cpt <SHA>"
expect frz_freeze "spec = specs/vi/so-du/so-du.cpt <SHA>"
expect frz_freeze "lint = docs/quy tac.md <SHA>"
expect frz_freeze "gauge files frozen: 4"
expect_not frz_freeze "specs/concepts/login.cpt"

# Lỗi đã gặp: bản sh đọc freeze.ini bằng read -r rel h → đường dẫn có dấu cách bị hiểu sai.
s_frz_spaces() {
    echo "== nguyên"; run "$1" pipeline-check verify "$2/$G" --stage done | grep -F 'quy'
    echo "rule2" > "$2/docs/quy tac.md"
    echo "== sửa"; run "$1" pipeline-check verify "$2/$G" --stage done | grep -F 'quy'
    echo "rule" > "$2/docs/quy tac.md"
}
step frz_spaces s_frz_spaces
expect frz_spaces "docs/quy tac.md: lint config/conventions bị sửa sau khi đóng băng"
expect_not frz_spaces "docs/quy:"

# Lỗi đã gặp: acceptance FROZEN bị sửa rồi đổi trạng thái về DRAFT → freeze đóng băng lại tại chỗ.
s_frz_acc() {
    af="$2/$G/acceptance.md"; chmod u+w "$af"; cp "$af" "$2/acc.bak"   # không dùng biến a: run() dùng cho bản ps
    sed -e 's/\*\*Trạng thái:\*\* FROZEN/**Trạng thái:** DRAFT/' -e 's/staging, tài khoản test$/staging, tài khoản test mới/' "$2/acc.bak" > "$af"
    touch "$2/$G/reviews/reviewer-plan.md"
    run "$1" pipeline-check freeze "$2/$G"
    cat "$2/acc.bak" > "$af"; chmod a-w "$af"; rm "$2/acc.bak"
}
step frz_acc s_frz_acc
expect frz_acc "acceptance.md: đã đóng băng rồi bị sửa (hash lệch)"
expect_not frz_acc "FROZEN v1, read-only"

# Lỗi đã gặp: freeze chạy lại hợp thức hoá spec/concept Gauge và lint config đã bị sửa.
s_frz_spec() {
    c="$2/specs/concepts/chung.cpt"; cp "$c" "$2/c.bak"; echo '* kiểm tra số dư' >> "$c"
    echo "== spec"; run "$1" pipeline-check freeze "$2/$G"
    cat "$2/c.bak" > "$c"; rm "$2/c.bak"
    echo "rule=9" > "$2/lint.cfg"
    echo "== lint"; run "$1" pipeline-check freeze "$2/$G"
    echo "rule=1" > "$2/lint.cfg"; touch "$2/$G/reviews/reviewer-plan.md"
    echo "== không đổi"; run "$1" pipeline-check freeze "$2/$G"
}
step frz_spec s_frz_spec
expect frz_spec "specs/concepts/chung.cpt: spec/concept Gauge đã đóng băng cùng acceptance bị sửa"
expect frz_spec "lint.cfg: lint config/conventions bị sửa sau khi đóng băng — cần user đồng ý rồi chạy 'freeze --lint-only --reason'"
expect frz_spec "Không đóng băng lại: file đã đóng băng bị sửa."
expect frz_spec "FROZEN v1, read-only"

# Lỗi đã gặp: ps restart với đường dẫn tương đối xoá luôn acceptance vừa lưu trữ; sh lỗi bát phân với Version v08.
s_frz_restart() {
    (cd "$2" && run "$1" pipeline-check restart "$G" --reason "TS-01 sai")
    sed 's/Version:\*\* v1/Version:** v2/' "$2/$G/acceptance-v1.md" > "$2/$G/acceptance.md"
    (cd "$2" && run "$1" pipeline-check restart "$G" --reason "TS-02 sai")
    sed 's/Version:\*\* v2/Version:** v08/' "$2/$G/acceptance-v2.md" > "$2/$G/acceptance.md"
    (cd "$2" && run "$1" pipeline-check restart "$G" --reason "TS-02 vẫn sai")
    ls "$2/$G" | sed 's/^/ls: /'
    sed 's/[0-9a-f]\{64\}/<SHA>/' "$2/$G/freeze.ini" | grep -v '^\(at\|restarted_at\|archive.deleted_at\) = '
}
step frz_restart s_frz_restart
expect frz_restart "acceptance.md → acceptance-v2.md (read-only, lưu trữ)"
expect frz_restart "acceptance mới: DRAFT, Version v9."
expect frz_restart "ls: acceptance-v08.md"
expect_not frz_restart "ls: acceptance-v1.md"
expect_not frz_restart "ls: acceptance-v2.md"
expect frz_restart "archive.file = acceptance-v2.md"

# ---------- guard ----------
section guard
guard_case() {  # $1 = impl, $2 = root, $3 = client, $4 = json → in exit code + stderr
    printf '%s' "$4" | run "$1" guard-acceptance --client "$3" > "$T/g.out" 2> "$T/g.err"
    echo "exit=$? out=$(cat "$T/g.out")"; tr -d '\r' < "$T/g.err" | head -n 2
}
s_guard() {
    r=$2; cwd=$(winpath "$r" | sed 's/\\/\\\\/g'); A="$F/acceptance.md"; O="$F/acceptance-v1.md"
    chmod -R u+w "$r/$F"; rm -f "$r/$F/freeze.ini.done"
    # acceptance đang FROZEN, chưa done
    sed -i.bak '/^done_at = /d' "$r/$F/freeze.ini" 2>/dev/null; rm -f "$r/$F/freeze.ini.bak"
    printf '> **Trạng thái:** FROZEN\n' > "$r/$F/acceptance.md"; printf 'x\n' > "$r/$F/acceptance-v1.md"
    for c in \
        "claude|{\"tool_name\":\"Edit\",\"cwd\":\"$cwd\",\"tool_input\":{\"file_path\":\"$A\",\"old_string\":\"a\"}}" \
        "claude|{\"tool_name\":\"Edit\",\"cwd\":\"$cwd\",\"tool_input\":{\"file_path\":\"$F/tasks.md\",\"new_string\":\"xem acceptance.md\"}}" \
        "claude|{\"tool_name\":\"Bash\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"cat $A | grep TS\"}}" \
        "claude|{\"tool_name\":\"Bash\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"sed -i s/a/b/ $A\"}}" \
        "claude|{\"tool_name\":\"Bash\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"cat $A; grep x $A && sed -i s/a/b/ $A\"}}" \
        "claude|{\"tool_name\":\"Bash\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"sed s/a/b/ $O > new.md\"}}" \
        "claude|{\"tool_name\":\"Bash\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"echo x >> $A\"}}" \
        "claude|{\"tool_name\":\"Bash\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"rm $O\"}}" \
        "claude|{\"tool_name\":\"PowerShell\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"Get-Content a.md | Out-File $A\"}}" \
        "claude|{\"tool_name\":\"Bash\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"sh x/pipeline-check.sh verify $F --stage done\"}}" \
        "claude|{\"tool_name\":\"Write\",\"cwd\":\"$cwd\",\"tool_input\":{\"file_path\":\"$F/freeze.ini\",\"content\":\"{}\"}}" \
        "cursor|{\"tool_name\":\"Write\",\"cwd\":\"$cwd\",\"tool_input\":{\"file_path\":\"$A\"}}" \
        "cursor|{\"tool_name\":\"Shell\",\"tool_input\":{\"command\":\"ls\",\"working_directory\":\"$cwd\"}}" \
        "codex|{\"tool_name\":\"apply_patch\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"*** Begin Patch\\n*** Update File: $A\\n@@\\n-a\\n+b\\n*** End Patch\"}}" \
        "codex|{\"tool_name\":\"apply_patch\",\"cwd\":\"$cwd\",\"tool_input\":{\"command\":\"*** Begin Patch\\n*** Update File: $F/tasks.md\\n+see acceptance.md\\n*** End Patch\"}}" \
        "claude|{\"tool_name\":\"Edit\",\"cwd\":\"$cwd\",\"tool_input\":{\"file_path\":\"$F/new/acceptance.md\"}}"; do
        echo "--- ${c%%|*} $(printf '%s' "${c#*|}" | cut -c1-60)"
        guard_case "$1" "$r" "${c%%|*}" "${c#*|}"
    done
}
step guard s_guard

# Lỗi đã gặp (review hook 2026-12): đường dẫn có dấu cách/ngoặc/&/'/tiếng Việt, đường dẫn POSIX (/c/..., /tmp/...) với bản
# ps, TAB làm dấu cách, chữ pipeline-check trong comment/đối số, cd/$(...)/backtick/xargs/glob/biến/cả thư mục, sed -Ei/-ri/w,
# sort -o, uniq, hoa thường + %TEMP%, spec tìm theo thư mục của file (cwd ngoài project, project lồng nhau), JSON lỗi,
# done_at rỗng/[CURRENT]; và chiều ngược lại: lệnh chỉ đọc (| > trong ngoặc, markdownlint, heredoc...) không bị chặn nhầm.
# Mỗi case in "<id> exit=<n> <loại lý do>" — loại lý do không phụ thuộc đường dẫn fixture nên so được sh ↔ ps.
gkind() {
    case $1 in
        *"thư mục chứa"*) echo dir ;; *"glob khớp"*) echo glob ;; *"không xác định"*) echo var ;; *"tên khớp"*) echo name ;;
        *"spec/concept"*) echo spec ;; *"freeze.ini chỉ"*) echo frz ;; *"acceptance cũ"*) echo old ;; *FROZEN*) echo acc ;;
        *JSON*) echo json ;; '') echo - ;; *) echo other ;;
    esac
}
jstr() {  # chuỗi → nội dung chuỗi JSON (\ " TAB xuống dòng)
    printf '%s' "$1" | sed "s/\\\\/\\\\\\\\/g; s/\"/\\\\\"/g; s/$(printf '\t')/\\\\t/g" | awk '{ printf "%s%s", (NR > 1 ? "\\n" : ""), $0 }'
}
mpath() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi; }
dpath() {  # dạng /c/... của Git Bash (không qua mount /tmp)
    m=$(mpath "$1"); case $m in ?:*) printf '/%s%s' "$(printf '%s' "$m" | cut -c1 | tr 'A-Z' 'a-z')" "${m#?:}" ;; *) printf '%s' "$m" ;; esac
}
gcase() {  # $1 = impl, $2 = id, $3 = tool (Edit|Write|Bash|PowerShell|RAW), $4 = cwd, $5 = lệnh / file_path / JSON thô
    gcw=$(jstr "$(winpath "$4")")
    case $3 in
        Edit|Write) gj="{\"tool_name\":\"$3\",\"cwd\":\"$gcw\",\"tool_input\":{\"file_path\":\"$(jstr "$5")\",\"old_string\":\"a\"}}" ;;
        RAW) gj=$5 ;;
        *) gj="{\"tool_name\":\"$3\",\"cwd\":\"$gcw\",\"tool_input\":{\"command\":\"$(jstr "$5")\"}}" ;;
    esac
    printf '%s' "$gj" | run "$1" guard-acceptance --client claude > "$T/g.out" 2> "$T/g.err"; gcode=$?
    echo "$2 exit=$gcode $(gkind "$(tr -d '\r' < "$T/g.err")")"
}
graw() {  # $1 = impl, $2 = id, $3 = stdin thô — chạy có timeout (hook treo = Claude Code kẹt ở mọi tool call)
    if [ "$1" = sh ]; then printf '%s' "$3" | timeout 10 sh "$SCRIPTS/guard-acceptance.sh" --client claude > /dev/null 2> "$T/g.err"
    else printf '%s' "$3" | timeout 10 "$PS" -NoProfile -ExecutionPolicy Bypass -File "$(winpath "$SCRIPTS/guard-acceptance.ps1")" --client claude > /dev/null 2> "$T/g.err"; fi
    echo "$2 exit=$? $(gkind "$(tr -d '\r' < "$T/g.err")")"
}
mkgproj() {  # $1 = gốc project, $2 = header section freeze.ini, $3 = dòng done_at (có thể rỗng)
    mkdir -p "$1/docs/features/login" "$1/specs" "$1/src"; : > "$1/docs/pipeline.conf"
    printf '> **Trạng thái:** FROZEN\n' > "$1/docs/features/login/acceptance.md"
    printf 'x\n' > "$1/docs/features/login/acceptance-v1.md"; printf 'x\n' > "$1/docs/features/login/tasks.md"
    printf '%s\nversion = v2\n%s\nspec = specs/login.spec 0123abcd\n' "$2" "$3" > "$1/docs/features/login/freeze.ini"
    printf '# a\n' > "$1/specs/login.spec"; printf 'x\n' > "$1/src/a.ts"
}
# guard_paths dựng project riêng (mkgproj) → section riêng, chạy song song với section guard.
setup_gpaths() {  # như đầu bước guard: acceptance FROZEN + acceptance-v1.md của feature login
    for impl in $IMPLS; do r="$T/$impl"; mkdir -p "$r/$F"
        printf '> **Trạng thái:** FROZEN\n' > "$r/$F/acceptance.md"; printf 'x\n' > "$r/$F/acceptance-v1.md"; done
}
section gpaths setup_gpaths
s_guard_paths() {
    r=$2; A=docs/features/login/acceptance.md
    printf '[current]\nversion = v1\nspec = specs/login.spec 0123abcd\n' > "$r/$F/freeze.ini"; mkdir -p "$r/specs"; printf '# a\n' > "$r/specs/login.spec"
    SP="$r/sp/my proj (a) & 'b'"; VN="$r/vn/dự-án"; OUT=$(dirname "$r")
    mkgproj "$SP" '[CURRENT]' 'done_at ='; mkgproj "$VN" '[current]' ''
    # 1: đường dẫn có dấu cách ( & '
    gcase "$1" p01 Edit "$r" "$(winpath "$SP/$A")"
    gcase "$1" p02 Write "$r" "$(winpath "$SP/docs/features/login/freeze.ini")"
    gcase "$1" p03 Edit "$r" "$(winpath "$SP/docs/features/login/acceptance-v1.md")"
    gcase "$1" p05 Bash "$r" "sed -i s/a/b/ \"$(mpath "$SP/$A")\""
    gcase "$1" p06 Bash "$SP" "sed -i s/a/b/ $A"
    # 2: tiếng Việt (cygpath dưới LC_ALL=C)
    gcase "$1" v01 Edit "$VN" "$A"
    gcase "$1" v02 Bash "$VN" "sed -i s/a/b/ $A"
    # 3: đường dẫn POSIX của Git Bash
    gcase "$1" x01 Bash "$r" "sed -i s/a/b/ $(dpath "$r/$A")"
    gcase "$1" x02 Bash "$r" "echo x >> $(dpath "$r/$F/acceptance-v1.md" | sed 's|^/\(.\)/|/cygdrive/\1/|')"
    gcase "$1" x03 Bash "$r" "rm \"$(dpath "$SP/docs/features/login/freeze.ini")\""
    # 4: TAB
    gcase "$1" t01 Bash "$r" "sed	-i	s/a/b/	$A"
    # 5: chữ pipeline-check không phải lệnh pipeline-check
    gcase "$1" c01 Bash "$r" "sed -i s/a/b/ $A # pipeline-check"
    gcase "$1" c02 Bash "$r" "sed -i s/a/b/ $A --posix=pipeline-check"
    gcase "$1" c03 Bash "$r" "sh x/pipeline-check.sh freeze docs/features/login"
    # 6: cd, $(...), backtick, xargs, glob, biến, cả thư mục
    gcase "$1" d01 Bash "$r" "cd docs/features/login && sed -i s/a/b/ acceptance.md"
    gcase "$1" d02 Bash "$r" "echo \$(sed -i s/a/b/ $A)"
    gcase "$1" d03 Bash "$r" "echo \`sed -i s/a/b/ $A\`"
    gcase "$1" d04 Bash "$r" "echo $A | xargs sed -i s/a/b/"
    gcase "$1" d05 Bash "$r" "sed -i s/a/b/ docs/features/login/accept*.md"
    gcase "$1" d06 Bash "$r" "rm -rf d*"
    gcase "$1" d07 Bash "$r" 'f=accept; sed -i s/a/b/ docs/features/login/${f}ance.md'
    gcase "$1" d08 Bash "$r" "rm -rf docs/features/login"
    gcase "$1" d09 Bash "$r" "cp -r /tmp/x/. docs/features/login/"
    gcase "$1" d10 Bash "$r" "git checkout HEAD~1 -- docs/features/login"
    gcase "$1" d11 Bash "$r" "rm -rf ."
    gcase "$1" d12 Bash "$r" "find docs -name acceptance.md | xargs sed -i s/a/b/"
    gcase "$1" d13 PowerShell "$r" "Remove-Item -Recurse docs\\features\\login"
    gcase "$1" d14 Bash "$r" "bash -c 'sed -i s/a/b/ $A'"
    # 7: lệnh lọc nhưng ghi file
    gcase "$1" w01 Bash "$r" "sed -Ei s/a/b/ $A"
    gcase "$1" w02 Bash "$r" "sed -ri s/a/b/ $A"
    gcase "$1" w03 Bash "$r" "sed -i.bak s/a/b/ $A"
    gcase "$1" w04 Bash "$r" "sed --in-place=.bak s/a/b/ $A"
    gcase "$1" w05 Bash "$r" "sed -n 'w $A' src/a.ts"
    gcase "$1" w06 Bash "$r" "sort -o $A src/a.ts"
    gcase "$1" w07 Bash "$r" "uniq src/a.ts $A"
    gcase "$1" w08 Bash "$r" "cat src/a.ts | tee $A"
    # 8: hoa thường, %TEMP% (đường dẫn ổ đĩa của project nằm trong /tmp)
    gcase "$1" k01 Edit "$r" "SPECS/LOGIN.SPEC"
    gcase "$1" k02 Edit "$r" "$(winpath "$r/specs/login.spec")"
    # 9: spec tìm theo thư mục của file
    gcase "$1" s01 Edit "$OUT" "$(winpath "$r/specs/login.spec")"
    gcase "$1" s02 Edit "$r" "$(winpath "$VN/specs/login.spec")"
    # 14: JSON lỗi; done_at rỗng + [CURRENT] vẫn là chưa hoàn thành
    gcase "$1" j01 RAW "$r" '{bad'
    gcase "$1" j02 Edit "$SP" "specs/login.spec"
    # 15: JSON hỏng không được làm treo hook (timeout → exit 124) — phải chặn nhanh
    graw "$1" j03 '{"tool_name":"Edit",}'
    graw "$1" j04 '{"a": x}'
    graw "$1" j05 '// c
{}'
    # Chiều ngược lại: không chặn nhầm
    gcase "$1" a01 Bash "$r" "grep -E \"a|b\" $A"
    gcase "$1" a02 Bash "$r" "awk '\$2 > 0' $A"
    gcase "$1" a03 Bash "$r" "npx markdownlint $A"
    gcase "$1" a04 Bash "$r" "cat \"$(mpath "$SP/$A")\""
    gcase "$1" a05 Bash "$r" "rm -rf src/x node_modules"
    gcase "$1" a06 Bash "$r" "cd src && rm -rf build"
    gcase "$1" a07 Bash "$r" "cat > notes.txt <<'EOF'
rm -rf docs/features/login
EOF"
    gcase "$1" a08 Bash "$r" "sed -n 1,5p $A"
    gcase "$1" a09 Bash "$r" "git diff docs/features/login"
    gcase "$1" a10 Bash "$r" 'echo x > "$TMPDIR/a.txt"'
    gcase "$1" a11 Bash "$r" 'for f in docs/features/login/*.md; do echo $f; done'
    gcase "$1" a12 PowerShell "$r" "Get-ChildItem docs\\features\\login | Select-Object Name"
    gcase "$1" a13 Edit "$r" "$(winpath "$SP/docs/features/login/tasks.md")"
    gcase "$1" a14 Bash "$r" "cp docs/features/login/tasks.md /tmp/x.md && git log -- docs/features/login"
    gcase "$1" a15 Bash "$r" "npx gauge run specs/login.spec > reports/run.log 2>&1"
}
step guard_paths s_guard_paths
for e in p01 p02 p03 p05 p06 v01 v02 x01 x02 x03 t01 c01 c02 d01 d02 d03 d04 d05 d06 d07 d08 d09 d10 d11 d12 d13 d14 \
    w01 w02 w03 w04 w05 w06 w07 w08 k01 k02 s01 s02 j01 j02 j03 j04 j05; do expect guard_paths "$e exit=2"; done
expect guard_paths "j03 exit=2 json"; expect guard_paths "j04 exit=2 json"; expect guard_paths "j05 exit=2 json"
for e in c03 a01 a02 a03 a04 a05 a06 a07 a08 a09 a10 a11 a12 a13 a14 a15; do expect guard_paths "$e exit=0"; done
expect guard_paths "d08 exit=2 dir"
expect guard_paths "d05 exit=2 glob"
expect guard_paths "j01 exit=2 json"

section agents
# ---------- agents-sync: nguồn skills/sj96-workflow-setup/agents → skills/sj96-workflow-setup/generated/cursor + skills/sj96-workflow-setup/generated/codex ----------
write_agent() {  # $1 = root, $2 = tên, $3 = model, $4 = description
    printf -- '---\nname: %s\ndescription: %s\nmodel: %s\nskills:\n  - sk-a\n  - sk-b\nhooks:\n  PreToolUse:\n    - matcher: "Read|Edit"\n      hooks:\n        - type: command\n          command: '"'"'sh ~/x/guard-scope.sh --agent %s'"'"'\n---\n\nThân của %s: "trích" \ hết.\n\n' "$2" "$4" "$3" "$2" "$2" > "$1/skills/sj96-workflow-setup/agents/$2.md"
}
s_agents() {
    r="$2/ag"; mkdir -p "$r/skills/sj96-workflow-setup/agents" "$r/skills/sk-a" "$r/skills/sk-b" "$r/skills/sj96-workflow-setup/generated/codex"
    touch "$r/skills/sk-a/SKILL.md" "$r/skills/sk-b/SKILL.md"
    mkdir -p "$r/skills/sj96-work-pipeline"
    printf '# phạm vi
zone.x = x/**
zone.y = y/**
desc.x = vùng x
agent.a-fast.read = *
agent.a-fast.write = x
agent.b-strong.read = x, y, code
agent.b-strong.write = y
agent.b-strong.external = không
agent.c-def.read = x
agent.c-def.write = @approved
agent.bad-model.read = x
agent.bad-model.write = nope
agent.d-esc.read = x
agent.d-esc.write = x
' > "$r/skills/sj96-work-pipeline/scope.conf"
    printf '# c\ncursor.strong = strong-id[effort=high]\ncursor.default = inherit\ncursor.fast =\ncodex.strong.model = gpt-x\ncodex.strong.effort = high\ncodex.fast.effort = low\n' > "$r/skills/sj96-workflow-setup/agents/models.conf"
    write_agent "$r" b-strong opus 'Phân tích "sâu" C:\path'
    write_agent "$r" a-fast sonnet 'Chạy lệnh nhanh'
    write_agent "$r" c-def inherit 'Mặc định'
    # Dấu \ trong description: dash (sh của Ubuntu) diễn giải \t \n \c \\ nếu in bằng echo → phải ra giống bản ps từng byte.
    write_agent "$r" d-esc haiku 'C:\temp\new và \\share \c "q" 50%'
    printf '
<!-- scope:begin cũ -->
## Phạm vi cũ
<!-- scope:end -->

' >> "$r/skills/sj96-workflow-setup/agents/c-def.md"
    printf '# Sinh bởi agents-sync từ skills/sj96-workflow-setup/agents/old.md\n' > "$r/skills/sj96-workflow-setup/generated/codex/old.toml"
    printf 'name = "tay"\n' > "$r/skills/sj96-workflow-setup/generated/codex/tay.toml"
    command -v dash > /dev/null 2>&1 && SH=dash   # có dash thì chạy bản sh bằng dash (như /bin/sh của Ubuntu)
    echo "== check trước"; run "$1" agents-sync --root "$r" --check; echo "exit=$?"
    echo "== sync"; run "$1" agents-sync --root "$r"; echo "exit=$?"
    echo "== check sau"; run "$1" agents-sync --root "$r" --check; echo "exit=$?"
    for g in skills/sj96-workflow-setup/agents/c-def.md skills/sj96-workflow-setup/generated/cursor/a-fast.md skills/sj96-workflow-setup/generated/cursor/b-strong.md skills/sj96-workflow-setup/generated/codex/b-strong.toml skills/sj96-workflow-setup/generated/codex/c-def.toml \
        skills/sj96-workflow-setup/generated/cursor/d-esc.md skills/sj96-workflow-setup/generated/codex/d-esc.toml skills/sj96-workflow-setup/generated/opencode/d-esc.md skills/sj96-workflow-setup/generated/copilot/d-esc.agent.md; do
        echo "== $g"; od -c "$r/$g" | sed 's/^[0-9]* *//' | tr -s ' '
    done
    echo "old=$(grep -c 'Phạm vi cũ' "$r/skills/sj96-workflow-setup/agents/c-def.md") begin=$(grep -c 'scope:begin' "$r/skills/sj96-workflow-setup/agents/c-def.md")"
    ls "$r/skills/sj96-workflow-setup/generated/codex"
    echo "== lỗi"
    write_agent "$r" bad-model gpt 'Sai: model'
    printf -- "---\nname: khac\ndescription: x\nskills:\n  - sk-z\n---\n\nCó ''' trong thân\n" > "$r/skills/sj96-workflow-setup/agents/bad-name.md"
    printf -- '---\nname: rong\ndescription: y\n---\n\n' > "$r/skills/sj96-workflow-setup/agents/rong.md"
    run "$1" agents-sync --root "$r"; echo "exit=$?"
}
step agents s_agents
expect agents "ORPHAN skills/sj96-workflow-setup/generated/codex/old.toml"
expect agents "REMOVE skills/sj96-workflow-setup/generated/codex/old.toml"
expect agents "tay.toml"
expect agents 'ERROR skills/sj96-workflow-setup/agents/bad-model.md: model'
expect agents "ERROR skills/sj96-workflow-setup/agents/bad-model.md: description"
expect agents "ERROR skills/sj96-workflow-setup/agents/bad-name.md: name 'khac'"
expect agents "ERROR skills/sj96-workflow-setup/agents/bad-name.md: skill 'sk-z'"
expect agents "ERROR skills/sj96-workflow-setup/agents/bad-name.md: thân file"
expect agents "ERROR skills/sj96-workflow-setup/agents/rong.md: thân file rỗng"
expect agents "ERROR skills/sj96-workflow-setup/agents/bad-model.md: vùng 'nope' trong agent.bad-model.write"
expect agents "ERROR skills/sj96-workflow-setup/agents/bad-name.md: frontmatter thiếu hook PreToolUse"
expect agents "ERROR skills/sj96-workflow-setup/agents/bad-name.md: thiếu agent.khac.read"
expect agents "ERROR skills/sj96-workflow-setup/agents/rong.md: frontmatter thiếu hook"
expect agents "STALE skills/sj96-workflow-setup/agents/c-def.md"
expect agents "WRITE skills/sj96-workflow-setup/agents/c-def.md"
expect agents "old=0 begin=1"
expect agents "RESULT: FAIL (11 lỗi, chưa ghi gì)"

# Lỗi đã gặp: description mở đầu bằng ký tự đặc biệt YAML (# ? , & * ! | > % @ ` [ {) hoặc có ':' cuối lọt qua kiểm
# → YAML của nguồn/bản sinh hỏng; description nhiều dòng (plain scalar có dòng nối thụt lề) bị cắt im lặng; agents-sync.sh
# in dữ liệu bằng echo (dash diễn giải \t \n \c \\). Bản sinh cho cursor/opencode/copilot ghi description trong nháy kép.
s_agents_desc() {
    r="$2/ad"; A="$r/skills/sj96-workflow-setup/agents"
    mkdir -p "$A" "$r/skills/sk-a" "$r/skills/sk-b" "$r/skills/sj96-work-pipeline"
    touch "$r/skills/sk-a/SKILL.md" "$r/skills/sk-b/SKILL.md"
    printf 'zone.x = x/**\n' > "$r/skills/sj96-work-pipeline/scope.conf"
    n=0
    for d in '#x' '? x' 'a:' ', x' '&a' '*a' '!a' '|a' '>a' '%a' '@a' '`a' '[a' '{a' 'a: b' 'a #b' "'a" '"a' '- a' ']a' '}a'; do
        n=$((n + 1)); write_agent "$r" "e$n" sonnet "$d"
        printf 'agent.e%s.read = x\nagent.e%s.write = x\n' "$n" "$n" >> "$r/skills/sj96-work-pipeline/scope.conf"
    done
    printf 'agent.m1.read = x\nagent.m1.write = x\nagent.ok.read = x\nagent.ok.write = x\n' >> "$r/skills/sj96-work-pipeline/scope.conf"
    run "$1" agents-sync --root "$r"; echo "exit=$?"
    rm -f "$A"/e*.md
    write_agent "$r" ok sonnet 'Mô tả (a, b) — c/d, 50% @x:y#z'
    write_agent "$r" m1 sonnet 'Dòng một'
    awk '/^description:/ { print; print "  dòng hai,"; print "    dòng ba (c)"; next } 1' "$A/m1.md" > "$A/m1.tmp" && mv "$A/m1.tmp" "$A/m1.md"
    run "$1" agents-sync --root "$r"; echo "exit=$?"
    for g in cursor/m1.md opencode/m1.md copilot/m1.agent.md codex/m1.toml cursor/ok.md codex/ok.toml; do
        echo "$g: $(grep '^description' "$r/skills/sj96-workflow-setup/generated/$g")"
    done
    # agents-sync.sh không được in dữ liệu bằng echo (dash diễn giải dấu \) — dùng printf '%s\n'.
    echo "echo-data=$(grep -c 'echo[^|]*\$' "$SCRIPTS/agents-sync.sh")"
}
step agents_desc s_agents_desc
n=0
for d in '#x' '? x' 'a:' ', x' '&a' '*a' '!a' '|a' '>a' '%a' '@a' '`a' '[a' '{a' 'a: b' 'a #b' "'a" '"a' '- a' ']a' '}a'; do
    n=$((n + 1)); expect agents_desc "ERROR skills/sj96-workflow-setup/agents/e$n.md: description"
done
expect agents_desc "RESULT: FAIL (21 lỗi, chưa ghi gì)"
expect agents_desc 'cursor/m1.md: description: "Dòng một dòng hai, dòng ba (c)"'
expect agents_desc 'opencode/m1.md: description: "Dòng một dòng hai, dòng ba (c)"'
expect agents_desc 'copilot/m1.agent.md: description: "Dòng một dòng hai, dòng ba (c)"'
expect agents_desc 'codex/m1.toml: description = "Dòng một dòng hai, dòng ba (c)"'
expect agents_desc 'cursor/ok.md: description: "Mô tả (a, b) — c/d, 50% @x:y#z"'
expect agents_desc "echo-data=0"

# Lỗi đã gặp (bản ps): đường dẫn repo có [ ] → Test-Path/Get-ChildItem hiểu là wildcard → "Không có ...".
s_agents_bracket() {
    r="$2/b[1] x"; mkdir -p "$r/skills/sj96-workflow-setup/agents" "$r/skills/sk-a" "$r/skills/sk-b" "$r/skills/sj96-work-pipeline"
    touch "$r/skills/sk-a/SKILL.md" "$r/skills/sk-b/SKILL.md"
    printf 'zone.x = x/**\nagent.a1.read = x\nagent.a1.write = x\n' > "$r/skills/sj96-work-pipeline/scope.conf"
    write_agent "$r" a1 sonnet 'Một agent'
    run "$1" agents-sync --root "$r"; echo "exit=$?"
    run "$1" agents-sync --root "$r" --check; echo "exit=$?"
    ls "$r/skills/sj96-workflow-setup/generated/cursor"
}
step agents_bracket s_agents_bracket
expect agents_bracket "WRITE skills/sj96-workflow-setup/generated/cursor/a1.md"
expect agents_bracket "RESULT: PASS (0 file thay đổi)"

# ---------- cài hook (HOME giả) ----------
section install
s_install() {
    h="$2/home"; mkdir -p "$h/.cursor" "$h/.claude"
    printf '{\n  "version": 1,\n  "hooks": {\n    "preToolUse": [\n      { "command": "rtk hook cursor", "matcher": "Shell" },\n      { "command": "python guard_acceptance.py --client cursor", "matcher": "Shell" }\n    ]\n  }\n}\n' > "$h/.cursor/hooks.json"
    printf '{"model": "opus", "permissions": {"allow": ["a", "b\\u00e9"]}}' > "$h/.claude/settings.json"
    GUARD_HOME=$(winpath "$h") run "$1" guard-acceptance --install > /dev/null
    GUARD_HOME=$(winpath "$h") run "$1" guard-acceptance --install > /dev/null
    for f in .claude/settings.json .cursor/hooks.json .codex/hooks.json; do
        # Lệnh gọi guard khác nhau giữa 2 bản (sh vs powershell) → thay bằng <GUARD> trước khi so.
        echo "== $f"; tr -d '\r\n' < "$h/$f" | sed 's/"command": *"[^,}]*guard-acceptance[^,}]*"/"command":"<GUARD>"/g' | tr -d ' '; echo
    done
    GUARD_HOME=$(winpath "$h") run "$1" guard-acceptance --uninstall > /dev/null
    echo "== after uninstall"; tr -d '\r\n ' < "$h/.cursor/hooks.json"; echo
}
step install s_install
expect install '"rtkhookcursor"'
expect install '"command":"<GUARD>","matcher":"Shell|Write|Delete"'
expect install '"allow":["a","bé"]'

# Lỗi đã gặp (bản ps): `continue` trong switch không bỏ qua target lạ → vẫn chạy tiếp phần cài với đường dẫn rỗng.
s_install_targets() {
    h="$2/home2"; mkdir -p "$h"
    GUARD_HOME=$(winpath "$h") run "$1" guard-acceptance --install --targets "xyz,claude" | sed 's|  /.*||; s|  [A-Z]:.*||'
    echo "exit=$?"; ls -A "$h"
}
step install_targets s_install_targets
expect install_targets "[xyz] bỏ qua: target không hợp lệ"
expect install_targets "[claude] hooked"
expect_not install_targets ".cursor"

jcmd() {  # $1 = file JSON → một dòng, bỏ khoảng trắng; lệnh hook của bộ skill (sh vs powershell khác nhau) → <CMD>
    tr -d '\r\n' < "$1" | sed -e 's/"command": *"[^,}]*scripts[/\\]*guard-acceptance[^,}]*"/"command":"<CMD>"/g' \
        -e 's/"command": *"[^,}]*scripts[/\\]*update-check[^,}]*"/"command":"<CMD>"/g' | tr -d ' '
}
jcase() {  # $1 = impl, $2 = HOME giả, $3 = script, $4 = tên case, $5 = nội dung settings.json (nguyên văn), $6 = mode
    jf="$2/.claude/settings.json"; mkdir -p "$2/.claude"; rm -f "$jf" "$jf.bak"
    printf '%s' "$5" > "$jf"; cp "$jf" "$2/before"   # nguyên văn: printf của bash/dash hiểu \\ khác nhau
    o=$(GUARD_HOME=$(winpath "$2") run "$1" "$3" "${6:---install}" --targets claude 2>&1); c=$?
    e=$(printf '%s\n' "$o" | tr -d '\r' | grep '^ERROR' | head -n 1)
    case $o in *hooked*) hk=1 ;; *) hk=0 ;; esac
    if cmp -s "$jf" "$2/before"; then st="file=giữ-nguyên"; else st="json=$(jcmd "$jf")"; fi
    echo "$4: exit=$c hooked=$hk $st $e"
}
# Lỗi đã gặp: JSON cấu hình mà bộ đọc không hiểu → file của user bị ghi rỗng/hỏng/mất khoá (bản ps: ConvertFrom-Json
# của PS 5.1 không đọc được khoá chỉ khác hoa/thường, khoá rỗng → ghi file rỗng; bản sh: BOM làm mất mọi khoá,
# comment/dấu phẩy thừa → ghi JSON hỏng, file rỗng → ghi "{}" không hook mà vẫn báo hooked).
# Phải: JSON hợp lệ → giữ mọi khoá + cài hook; không hợp lệ → không ghi, dòng ERROR, exit ≠ 0, không "hooked".
s_install_json() {
    h="$2/jhome"; G=guard-acceptance
    jcase "$1" "$h" $G case-keys '{"env": {"Path": "a", "PATH": "b"}}'
    jcase "$1" "$h" $G empty-key '{"": 1, "a": {"": []}}'
    jcase "$1" "$h" $G bom "$(printf '\357\273\277'){\"model\": \"x\"}"
    jcase "$1" "$h" $G empty ''
    jcase "$1" "$h" $G spaces "$(printf '  \n\n ')"
    jcase "$1" "$h" $G escapes '{"s": "t\t q\" b\\ \u00e9 \ud83d\ude00 \/ \b \u001f", "n": -1.5e+3, "o": {}, "a": [], "l": [true, false, null, 0]}'
    jcase "$1" "$h" $G comment "$(printf '{\n  // ghi chú\n  "a": 1\n}')"
    jcase "$1" "$h" $G trailing-comma '{"a": [1, 2,],}'
    jcase "$1" "$h" $G root-array '[]'
    jcase "$1" "$h" $G hooks-array '{"hooks": []}'
    jcase "$1" "$h" $G event-object '{"hooks": {"PreToolUse": {}}}'
    jcase "$1" "$h" $G dup-key '{"a": 1, "a": 2}'
    jcase "$1" "$h" $G truncated '{"a": [1'
    jcase "$1" "$h" $G garbage '{"a": tru}'
    jcase "$1" "$h" $G uninstall-bad '{"a": 1,}' --uninstall
    # .bak: sao lưu bản ngay trước mỗi lần ghi đè (không ghi khi nội dung không đổi → .bak không bị ghi đè vô ích)
    jf="$h/.claude/settings.json"; rm -f "$jf" "$jf.bak"; printf '{"a": 1}' > "$jf"
    GUARD_HOME=$(winpath "$h") run "$1" $G --install --targets claude > /dev/null
    echo "bak1=$(jcmd "$jf.bak")"
    GUARD_HOME=$(winpath "$h") run "$1" $G --install --targets claude > /dev/null
    echo "bak2=$(jcmd "$jf.bak")"
    GUARD_HOME=$(winpath "$h") run "$1" $G --uninstall --targets claude > /dev/null
    echo "bak3=$(jcmd "$jf.bak") now=$(jcmd "$jf")"
}
step install_json s_install_json
expect install_json 'case-keys: exit=0 hooked=1 json={"env":{"Path":"a","PATH":"b"},"hooks":{"PreToolUse":[{"matcher":"Edit|Write|MultiEdit|NotebookEdit|Bash|PowerShell","hooks":[{"type":"command","command":"<CMD>"}]}]}}'
expect install_json 'empty-key: exit=0 hooked=1 json={"":1,"a":{"":[]},"hooks":{"PreToolUse":[{'
expect install_json 'bom: exit=0 hooked=1 json={"model":"x","hooks":{"PreToolUse":[{'
expect install_json 'empty: exit=0 hooked=1 json={"hooks":{"PreToolUse":[{"matcher":"Edit|Write|MultiEdit|NotebookEdit|Bash|PowerShell","hooks":[{"type":"command","command":"<CMD>"}]}]}}'
expect install_json 'spaces: exit=0 hooked=1 json={"hooks":{"PreToolUse":[{'
# norm() đổi \ → / trước khi so: chuỗi ghi ra "t\tq\"b\\é😀/\b\u001f" thành chuỗi dưới đây.
expect install_json 'escapes: exit=0 hooked=1 json={"s":"t/tq/"b//é😀//b/u001f","n":-1.5e+3,"o":{},"a":[],"l":[true,false,null,0],"hooks":{'
expect install_json 'comment: exit=1 hooked=0 file=giữ-nguyên ERROR [claude] <ROOT>/jhome/.claude/settings.json: dòng 2: JSON không hợp lệ — không ghi gì; sửa file rồi chạy lại'
expect install_json 'trailing-comma: exit=1 hooked=0 file=giữ-nguyên ERROR [claude] <ROOT>/jhome/.claude/settings.json: dòng 1: JSON không hợp lệ'
expect install_json 'root-array: exit=1 hooked=0 file=giữ-nguyên ERROR [claude] <ROOT>/jhome/.claude/settings.json: gốc không phải object {...}'
expect install_json 'hooks-array: exit=1 hooked=0 file=giữ-nguyên ERROR [claude] <ROOT>/jhome/.claude/settings.json: "hooks" không phải object'
expect install_json 'event-object: exit=1 hooked=0 file=giữ-nguyên ERROR [claude] <ROOT>/jhome/.claude/settings.json: "hooks"."PreToolUse" không phải mảng'
expect install_json 'dup-key: exit=1 hooked=0 file=giữ-nguyên ERROR [claude] <ROOT>/jhome/.claude/settings.json: dòng 1: khoá "a" bị trùng'
expect install_json 'truncated: exit=1 hooked=0 file=giữ-nguyên ERROR [claude]'
expect install_json 'garbage: exit=1 hooked=0 file=giữ-nguyên ERROR [claude]'
expect install_json 'uninstall-bad: exit=1 hooked=0 file=giữ-nguyên ERROR [claude]'
expect install_json 'bak1={"a":1}'
expect install_json 'bak2={"a":1}'
expect install_json 'bak3={"a":1,"hooks":{"PreToolUse":[{"matcher":"Edit|Write|MultiEdit|NotebookEdit|Bash|PowerShell","hooks":[{"type":"command","command":"<CMD>"}]}]}} now={"a":1}'

# Lỗi đã gặp: gỡ/cài lại xoá cả nhóm hook của user chỉ vì có chuỗi "guard-acceptance" ở đâu đó trong nhóm.
# Phải: chỉ nhận lệnh trỏ tới script guard-acceptance.sh|.ps1 của bộ skill (theo đường dẫn), chỉ xoá đúng hook đó
# trong nhóm; gỡ xong không để lại mảng/khoá "hooks" rỗng, không để lại ~/.codex/hooks.json do mình tạo.
s_install_ours() {
    h="$2/ohome"; mkdir -p "$h/.claude"; f="$h/.claude/settings.json"
    printf '%s' '{"hooks": {"PreToolUse": [{"matcher": "Bash", "hooks": [{"type": "command", "command": "echo guard-acceptance khac"}, {"type": "command", "command": "sh \"/x/sj96-work-pipeline/scripts/guard-acceptance.sh\" --client claude"}]}, {"matcher": "Edit", "hooks": [{"type": "command", "command": "sh /u/my-guard-acceptance.sh"}]}]}}' > "$f"
    GUARD_HOME=$(winpath "$h") run "$1" guard-acceptance --install --targets claude,codex > /dev/null
    echo "install=$(jcmd "$f")"
    GUARD_HOME=$(winpath "$h") run "$1" guard-acceptance --uninstall --targets claude,codex > /dev/null
    echo "uninstall=$(jcmd "$f")"
    echo "codex=[$(ls -A "$h/.codex" 2>/dev/null | tr '\n' ' ')]"
    printf '{"model": "x"}' > "$f"
    GUARD_HOME=$(winpath "$h") run "$1" guard-acceptance --install --targets claude > /dev/null
    GUARD_HOME=$(winpath "$h") run "$1" guard-acceptance --uninstall --targets claude > /dev/null
    echo "clean=$(jcmd "$f")"
}
step install_ours s_install_ours
expect install_ours 'install={"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"echoguard-acceptancekhac"}]},{"matcher":"Edit","hooks":[{"type":"command","command":"sh/u/my-guard-acceptance.sh"}]},{"matcher":"Edit|Write|MultiEdit|NotebookEdit|Bash|PowerShell","hooks":[{"type":"command","command":"<CMD>"}]}]}}'
expect install_ours 'uninstall={"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"echoguard-acceptancekhac"}]},{"matcher":"Edit","hooks":[{"type":"command","command":"sh/u/my-guard-acceptance.sh"}]}]}}'
expect install_ours 'codex=[]'
expect install_ours 'clean={"model":"x"}'


# ---------- update-check: báo bản mới (hook SessionStart) ----------
section update
uc() {  # $1 = impl, $2 = root, phần còn lại = tham số — VERSION giả + cache riêng cho từng impl
    impl=$1; r=$2; shift 2
    u="$r/uc/remote"; c="$r/uc/cache"; [ "$impl" = ps ] && { u=$(winpath "$u"); c=$(winpath "$c"); }
    AGENT_SKILLS_VERSION_URL=$u AGENT_SKILLS_CACHE=$c run "$impl" update-check "$@"
    echo "exit=$?"
}
s_update_check() {
    mkdir -p "$2/uc"
    echo "== mới hơn"; echo 9.9.9 > "$2/uc/remote"; uc "$1" "$2"
    echo "== cache trong ngày (remote đã về 0.0.0)"; echo 0.0.0 > "$2/uc/remote"; uc "$1" "$2"
    echo "== --force"; uc "$1" "$2" --force
    echo "== bằng nhau"; cat "$HERE/../../sj96-workflow-setup/VERSION" > "$2/uc/remote"; uc "$1" "$2" --force
    echo "== không phải phiên bản"; echo '<html>404</html>' > "$2/uc/remote"; uc "$1" "$2" --force
    echo "== không có file"; rm "$2/uc/remote"; uc "$1" "$2" --force
    echo "== tắt"; echo 9.9.9 > "$2/uc/remote"; AGENT_SKILLS_NO_UPDATE_CHECK=1 uc "$1" "$2" --force
    echo "== cache file"; sed 's/^[0-9-]* /<DATE> /' "$2/uc/cache/update-check"
}
step update_check s_update_check
expect update_check "[agent-skills] Có bản mới 9.9.9 (đang dùng $(cat "$HERE/../../sj96-workflow-setup/VERSION"))"
expect update_check "Thay đổi: https://github.com/sj96/agent-skills/blob/main/CHANGELOG.md"
expect update_check "<DATE> -"

s_update_hook() {
    h="$2/uchome"; mkdir -p "$h/.claude"
    printf '{"model": "opus", "hooks": {"SessionStart": [{"matcher": "startup", "hooks": [{"type": "command", "command": "echo khac"}]}]}}' > "$h/.claude/settings.json"
    GUARD_HOME=$(winpath "$h") run "$1" update-check --install --targets claude,codex,cursor | sed 's|  /.*||; s|  [A-Z]:.*||'
    GUARD_HOME=$(winpath "$h") run "$1" update-check --install --targets claude,codex > /dev/null
    for f in .claude/settings.json .codex/hooks.json; do
        echo "== $f"; tr -d '\r\n' < "$h/$f" | sed 's/"command": *"[^,}]*update-check[^,}]*"/"command":"<UC>"/g' | tr -d ' '; echo
    done
    GUARD_HOME=$(winpath "$h") run "$1" update-check --uninstall --targets claude,codex > /dev/null
    echo "== after uninstall"; tr -d '\r\n ' < "$h/.claude/settings.json"; echo
}
step update_hook s_update_hook
expect update_hook "[cursor] bỏ qua: Cursor không có hook đầu phiên"
expect update_hook '"SessionStart":[{"matcher":"startup","hooks":[{"type":"command","command":"echokhac"}]},{"matcher":"startup","hooks":[{"type":"command","command":"<UC>"}]}]'
expect update_hook '"model":"opus"'

# Lỗi đã gặp (như install_json): settings.json không đọc được → bị ghi rỗng/hỏng; BOM → mất khoá; rỗng → không hook.
s_update_json() {
    h="$2/ujhome"; U=update-check
    jcase "$1" "$h" $U case-keys '{"env": {"Path": "a", "PATH": "b"}}'
    jcase "$1" "$h" $U bom "$(printf '\357\273\277'){\"model\": \"x\"}"
    jcase "$1" "$h" $U empty ''
    jcase "$1" "$h" $U comment "$(printf '{\n  /* c */ "a": 1\n}')"
    jcase "$1" "$h" $U trailing-comma '{"a": 1,}'
    jcase "$1" "$h" $U uninstall-bad '{"a": 1,}' --uninstall
}
step update_json s_update_json
expect update_json 'case-keys: exit=0 hooked=1 json={"env":{"Path":"a","PATH":"b"},"hooks":{"SessionStart":[{"matcher":"startup","hooks":[{"type":"command","command":"<CMD>"}]}]}}'
expect update_json 'bom: exit=0 hooked=1 json={"model":"x","hooks":{"SessionStart":[{'
expect update_json 'empty: exit=0 hooked=1 json={"hooks":{"SessionStart":[{"matcher":"startup","hooks":[{"type":"command","command":"<CMD>"}]}]}}'
expect update_json 'comment: exit=1 hooked=0 file=giữ-nguyên ERROR [claude] <ROOT>/ujhome/.claude/settings.json: dòng 2: JSON không hợp lệ'
expect update_json 'trailing-comma: exit=1 hooked=0 file=giữ-nguyên ERROR [claude]'
expect update_json 'uninstall-bad: exit=1 hooked=0 file=giữ-nguyên ERROR [claude]'

# Lỗi đã gặp: gỡ xoá cả nhóm hook của user có chuỗi "update-check"; gỡ còn để lại "SessionStart": [] và
# ~/.codex/hooks.json do mình tạo.
s_update_ours() {
    h="$2/uohome"; mkdir -p "$h/.claude"; f="$h/.claude/settings.json"
    printf '%s' '{"hooks": {"SessionStart": [{"matcher": "startup", "hooks": [{"type": "command", "command": "echo update-check khac"}, {"type": "command", "command": "sh \"/x/sj96-workflow-setup/scripts/update-check.sh\""}]}]}}' > "$f"
    GUARD_HOME=$(winpath "$h") run "$1" update-check --install --targets claude,codex > /dev/null
    echo "install=$(jcmd "$f")"
    GUARD_HOME=$(winpath "$h") run "$1" update-check --uninstall --targets claude,codex > /dev/null
    echo "uninstall=$(jcmd "$f")"
    echo "codex=[$(ls -A "$h/.codex" 2>/dev/null | tr '\n' ' ')]"
}
step update_ours s_update_ours
expect update_ours 'install={"hooks":{"SessionStart":[{"matcher":"startup","hooks":[{"type":"command","command":"echoupdate-checkkhac"}]},{"matcher":"startup","hooks":[{"type":"command","command":"<CMD>"}]}]}}'
expect update_ours 'uninstall={"hooks":{"SessionStart":[{"matcher":"startup","hooks":[{"type":"command","command":"echoupdate-checkkhac"}]}]}}'
expect update_ours 'codex=[]'

# Lỗi đã gặp: VERSION có UTF-8 BOM → bản sh coi phiên bản không hợp lệ, im lặng (bản ps vẫn báo).
s_update_bom() {
    d="$2/ucb/sj96-workflow-setup"; mkdir -p "$d/scripts"
    cp "$HERE/../../sj96-workflow-setup/scripts/update-check.sh" "$HERE/../../sj96-workflow-setup/scripts/update-check.ps1" "$d/scripts/"
    cp "$HERE/../../sj96-workflow-setup/source.conf" "$d/"
    printf '\357\273\2770.0.1\r\n' > "$d/VERSION"; printf '\357\273\2779.9.9\n' > "$2/ucb/remote"
    if [ "$1" = sh ]; then AGENT_SKILLS_VERSION_URL="$2/ucb/remote" AGENT_SKILLS_CACHE="$2/ucb/cache" ${SH:-sh} "$d/scripts/update-check.sh" --force
    else AGENT_SKILLS_VERSION_URL=$(winpath "$2/ucb/remote") AGENT_SKILLS_CACHE=$(winpath "$2/ucb/cache") "$PS" -NoProfile -ExecutionPolicy Bypass -File "$(winpath "$d/scripts/update-check.ps1")" --force; fi
    echo "exit=$?"
}
step update_bom s_update_bom
expect update_bom "[agent-skills] Có bản mới 9.9.9 (đang dùng 0.0.1)"

# ---------- 15 pipeline mới (hợp đồng pipeline): Pipeline ở mục 2, review bắt buộc, mức ảnh hưởng bắt buộc,
# slug ↔ tiền tố (hai chiều), prod-runs.md, verify --stage report cho việc loại B. Mỗi hồ sơ một slug riêng; output
# mỗi lần chạy gắn tiền tố "<slug> " để kỳ vọng chỉ khớp đúng hồ sơ.
pipes_a() { printf '%s\n' 'dep-:Nâng cấp' 'mig-:Migration' 'ops-:Hạ tầng' 'rm-:Gỡ tính năng' 'perf-:Hiệu năng' 'data-:Sửa dữ liệu' 'ui-:UI từ thiết kế' 'ux-:Thiết kế UI/UX'; }
pipes_b() { printf '%s\n' 'inc-:Sự cố' 'rel-:Release' 'req-:Phân tích' 'rv-:Review' 'run-:Kiểm thử' 'sec-:Audit bảo mật' 'plan-:Lập kế hoạch'; }
pw_add() { printf '| W9 | x | x | `%s` | 1 | — | analyst | — | Đang làm | — |\n' "$2" >> "$1/docs/work-plan.md"; }   # $1 = root, $2 = slug
pv() {  # $1 = impl, $2 = root, $3 = slug, $4 = stage → output verify, mỗi dòng gắn "<slug> "
    run "$1" pipeline-check verify "$2/docs/features/$3" --stage "$4" < /dev/null 2>&1 | sed "s|^|$3 |"
}
pa_mk() {  # $1 = root, $2 = slug, $3 = Pipeline, $4 = impact|noimpact — hồ sơ loại A như login (đủ review), Pipeline $3
    d="$1/docs/features/$2"; mkdir -p "$d"; write_valid "$d"
    : > "$d/sys.md"
    [ "$4" = impact ] && printf '%s\n' '### Mức độ ảnh hưởng hệ thống' '| Khía cạnh | Mức | Căn cứ (bằng chứng) |' '|---|---|---|' \
        '| Phạm vi hệ thống | Trung bình | 2 module |' '| Người dùng | Thấp | ít người |' '| Dữ liệu | Thấp | không đổi schema |' \
        '| Tiền / bảo mật | Thấp | không chạm |' '| Tương thích | Thấp | không đổi API |' '| Hiệu năng | Thấp | như cũ |' '| Vận hành & rollback | Thấp | revert |' \
        '- **Mức tổng:** Trung bình' > "$d/sys.md"
    awk -v F="$d/sys.md" -v P="$3" '/^## 8\. Output/ { while ((getline l < F) > 0) print l } /^- \*\*Pipeline:\*\*/ { print "- **Pipeline:** " P; next } { print }' "$d/analysis.md" > "$d/a.tmp" && cat "$d/a.tmp" > "$d/analysis.md"
    rm -f "$d/a.tmp" "$d/sys.md"; touch "$d"/reviews/*.md; touch "$d/reviews/reviewer-plan.md"
    pw_add "$1" "$2"
}
pa_sed() {  # $1 = hồ sơ, $2 = file, còn lại = tham số sed; rồi làm mới reviewer-plan
    d=$1; f=$2; shift 2; sed "$@" "$d/$f" > "$d/x.tmp" && cat "$d/x.tmp" > "$d/$f"; rm -f "$d/x.tmp"; touch "$d/reviews/reviewer-plan.md"
}
pb_report() {  # $1 = Pipeline loại B → report.md hợp lệ
    case $1 in
        "Sự cố") cat <<'EOF'
# Báo cáo sự cố
## Tóm tắt
Đăng nhập lỗi 20 phút.
## Ảnh hưởng
5% người dùng không đăng nhập được.
## Timeline
| Thời điểm | Sự kiện |
|---|---|
| 10:00 | cảnh báo lỗi 5xx |
## Root cause
Chứng chỉ TLS của auth hết hạn.
## Giảm nhẹ
Gia hạn chứng chỉ lúc 10:20.
## Action items
| # | Hạng mục | Người làm | Hạn |
|---|---|---|---|
| 1 | Tự động gia hạn chứng chỉ | ops | 2026-12-10 |
EOF
        ;;
        Release) cat <<'EOF'
# Release v1.2
## Phạm vi
login OTP
## Regression
run-v12: 120/120 PASS
## Go/No-go
Go — user đồng ý 2026-12-01
## Triển khai
canary 10% rồi 100%
## Theo dõi sau triển khai
error rate dưới 0.1% trong 24 giờ
## Rollback
revert về tag v1.1
EOF
        ;;
        Review) cat <<'EOF'
# Review module login
## Phạm vi review
src/features/login
## Phát hiện
| # | Mức | Vị trí | Phát hiện |
|---|---|---|---|
| 1 | S3 | auth.ts:10 | tên biến khó đọc |
## Kết luận
- **Kết luận:** ĐẠT
EOF
        ;;
        "Kiểm thử") cat <<'EOF'
# Kiểm thử build 123
## Build và môi trường
build 123, staging
## Phạm vi
login
## Kết quả
| Nhóm | PASS | FAIL | BLOCKED |
|---|---|---|---|
| login | 10 | 0 | 0 |
## Lỗi
Không có
## Đề xuất go/no-go
Go
EOF
        ;;
        "Audit bảo mật") cat <<'EOF'
# Audit bảo mật
## Phạm vi
repo app
## Phương pháp
gitleaks, npm audit
## Phát hiện
| # | Mức | Phát hiện |
|---|---|---|
| 1 | S2 | lodash có CVE |
## Kết luận
Nâng lodash trước release
EOF
        ;;
        "Lập kế hoạch") cat <<'EOF'
# Kế hoạch quý
## Hạng mục
| # | Hạng mục |
|---|---|
| 1 | login OTP |
## Ước lượng
| Hạng mục | Ước lượng | Căn cứ |
|---|---|---|
| login OTP | 3 ngày | feature tương tự mất 2.5 ngày |
## Phụ thuộc
API OTP của backend
## Rủi ro
SMS gateway chậm
EOF
        ;;
    esac
}
pb_prodruns() { printf '%s\n' '| Lần | Môi trường | Lệnh / script | User duyệt | Kết quả | Đối soát |' '|---|---|---|---|---|---|' \
    '| 1 | prod | `deploy.sh v1.2` | user duyệt 2026-12-01: "ok deploy v1.2" | thành công | smoke 10/10 |'; }
pb_mk() {  # $1 = root, $2 = slug, $3 = Pipeline loại B — analysis mục 1–3 (Phân tích: đầy đủ), report.md, reviewer-done, kế hoạch tổng
    d="$1/docs/features/$2"; mkdir -p "$d"
    if [ "$3" = "Phân tích" ]; then
        write_valid "$d"; chmod u+w "$d"/*.md; rm -rf "$d/reviews" "$d/acceptance.md" "$d/tasks.md"
        sed 's/^- \*\*Pipeline:\*\* Feature.*$/- **Pipeline:** Phân tích/' "$d/analysis.md" > "$d/a.tmp" && cat "$d/a.tmp" > "$d/analysis.md"; rm -f "$d/a.tmp"
    else
        printf '# %s — Phân tích\n## 1. Mục tiêu\n- Ra quyết định từ báo cáo\n## 2. Phạm vi\n- **Pipeline:** %s\n## 3. Góc nhìn người dùng\n- **Người đọc:** PO, tech lead — quyết định việc tiếp theo\n' "$2" "$3" > "$d/analysis.md"
        pb_report "$3" > "$d/report.md"
    fi
    [ "$3" = Release ] && pb_prodruns > "$d/prod-runs.md"
    mkdir -p "$d/reviews"
    printf '# Review — reviewer-done\n- **Kết luận:** ĐẠT\n## Phát hiện\n| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |\n|---|---|---|---|---|---|\n' > "$d/reviews/reviewer-done.md"
    pw_add "$1" "$2"
}
pb_sed() {  # $1 = hồ sơ, $2 = file, còn lại = tham số sed; rồi làm mới reviewer-done
    d=$1; f=$2; shift 2; sed "$@" "$d/$f" > "$d/x.tmp" && cat "$d/x.tmp" > "$d/$f"; rm -f "$d/x.tmp"; touch "$d/reviews/reviewer-done.md"
}
setup_pipes() { for impl in $IMPLS; do write_workplan "$T/$impl"; done; }

section pipes setup_pipes
s_pipes_accept() {  # mỗi Pipeline loại A mới được chấp nhận ở mục 2: hồ sơ đủ review + mức ảnh hưởng → plan PASS
    pipes_a > "$T/pipes.list"
    while IFS=: read -r pp_pre pp_name; do pa_mk "$2" "${pp_pre}ok" "$pp_name" impact; pv "$1" "$2" "${pp_pre}ok" plan; done < "$T/pipes.list"
}
step pipes_accept s_pipes_accept
for pp in dep- mig- ops- rm- perf- data- ui- ux-; do expect pipes_accept "${pp}ok RESULT: PASS"; done
expect_not pipes_accept "không hợp lệ"

s_pipes_reviews() {  # review bắt buộc theo loại (bỏ hết review chuyên gia, Đổi UI/UX: Không để tách luật chung)
    pipes_a > "$T/pipes.list"
    while IFS=: read -r pp_pre pp_name; do
        pa_mk "$2" "${pp_pre}rv" "$pp_name" impact; d="$2/docs/features/${pp_pre}rv"
        for r in solution-architect tech-lead qc-manager ui-ux-engineer technical-consultant; do rm -f "$d/reviews/$r.md"; done
        pa_sed "$d" analysis.md 's/^- \*\*Đổi UI\/UX:\*\* Có.*$/- **Đổi UI\/UX:** Không/'
        pv "$1" "$2" "${pp_pre}rv" plan
    done < "$T/pipes.list"
    # Nâng cấp mức ảnh hưởng Cao → thêm solution-architect
    pa_mk "$2" dep-cao "Nâng cấp" impact; d="$2/docs/features/dep-cao"; rm -f "$d/reviews/solution-architect.md"
    pa_sed "$d" analysis.md -e 's/^| Phạm vi hệ thống | Trung bình |/| Phạm vi hệ thống | Cao |/' -e 's/^- \*\*Mức tổng:\*\* Trung bình/- **Mức tổng:** Cao\n- **Biện pháp:** canary 10%, rollback đã thử/'
    pv "$1" "$2" dep-cao plan
}
step pipes_reviews s_pipes_reviews
expect pipes_reviews "dep-rv reviews/tech-lead.md: thiếu review của tech-lead (Pipeline Nâng cấp)"
expect pipes_reviews "dep-rv reviews/qc-manager.md: thiếu review của qc-manager (Pipeline Nâng cấp)"
expect pipes_reviews "dep-rv reviews/technical-consultant.md: thiếu review của technical-consultant (Pipeline Nâng cấp)"
expect_not pipes_reviews "dep-rv reviews/solution-architect.md"
expect pipes_reviews "dep-cao reviews/solution-architect.md: thiếu review của solution-architect (mức ảnh hưởng Cao)"
expect pipes_reviews "dep-cao RESULT: FAIL (1 lỗi)"
for r in solution-architect tech-lead qc-manager; do
    expect pipes_reviews "mig-rv reviews/$r.md: thiếu review của $r (Pipeline Migration)"
    expect pipes_reviews "rm-rv reviews/$r.md: thiếu review của $r (Pipeline Gỡ tính năng)"
    expect pipes_reviews "perf-rv reviews/$r.md: thiếu review của $r (Pipeline Hiệu năng)"
done
expect pipes_reviews "ops-rv reviews/tech-lead.md: thiếu review của tech-lead (Pipeline Hạ tầng)"
expect pipes_reviews "ops-rv reviews/solution-architect.md: thiếu review của solution-architect (Pipeline Hạ tầng)"
expect_not pipes_reviews "ops-rv reviews/qc-manager.md"
expect pipes_reviews "data-rv reviews/tech-lead.md: thiếu review của tech-lead (Pipeline Sửa dữ liệu)"
expect pipes_reviews "data-rv reviews/qc-manager.md: thiếu review của qc-manager (Pipeline Sửa dữ liệu)"
expect_not pipes_reviews "data-rv reviews/solution-architect.md"
for r in ui-ux-engineer tech-lead qc-manager; do expect pipes_reviews "ui-rv reviews/$r.md: thiếu review của $r (Pipeline UI từ thiết kế)"; done
expect pipes_reviews "ux-rv reviews/ui-ux-engineer.md: thiếu review của ui-ux-engineer (Pipeline Thiết kế UI/UX)"
expect pipes_reviews "ux-rv reviews/tech-lead.md: thiếu review của tech-lead (Pipeline Thiết kế UI/UX)"
expect pipes_reviews "ux-rv reviews/qc-manager.md: thiếu review của qc-manager (Pipeline Thiết kế UI/UX)"

s_pipes_impact() {  # mức ảnh hưởng hệ thống bắt buộc: Nâng cấp, Migration, Hạ tầng, Gỡ tính năng, Sửa dữ liệu
    pipes_a > "$T/pipes.list"
    while IFS=: read -r pp_pre pp_name; do pa_mk "$2" "${pp_pre}im" "$pp_name" noimpact; pv "$1" "$2" "${pp_pre}im" plan; done < "$T/pipes.list"
}
step pipes_impact s_pipes_impact
for pp in 'dep-:Nâng cấp' 'mig-:Migration' 'ops-:Hạ tầng' 'rm-:Gỡ tính năng' 'data-:Sửa dữ liệu'; do
    expect pipes_impact "${pp%%:*}im analysis.md: thiếu mục '### Mức độ ảnh hưởng hệ thống' (bắt buộc cho Pipeline ${pp#*:})"
done
for pp in perf- ui- ux-; do expect pipes_impact "${pp}im RESULT: PASS"; done

s_pipes_slug() {  # slug ↔ Pipeline hai chiều; tiền tố chỉ khớp ở đầu slug
    pa_mk "$2" mig-a "Hạ tầng" impact; pv "$1" "$2" mig-a plan
    pa_mk "$2" rm-a "Refactor" impact; pv "$1" "$2" rm-a plan
    pa_mk "$2" ui-a "Thiết kế UI/UX" impact; pv "$1" "$2" ui-a plan
    pa_mk "$2" data-fix "Feature" impact; pv "$1" "$2" data-fix plan
    pa_mk "$2" migrate-db "Migration" impact; pv "$1" "$2" migrate-db plan
    pa_mk "$2" xrm-a "Gỡ tính năng" impact; pv "$1" "$2" xrm-a plan
    pa_mk "$2" form-ui "UI từ thiết kế" impact; pv "$1" "$2" form-ui plan
    pb_mk "$2" rv-a "Sự cố"; pv "$1" "$2" rv-a report
    pb_mk "$2" review-a "Review"; pv "$1" "$2" review-a report
}
step pipes_slug s_pipes_slug
expect pipes_slug "mig-a analysis.md:4: slug mig-* phải có Pipeline 'Migration'"
expect pipes_slug "rm-a analysis.md:4: slug rm-* phải có Pipeline 'Gỡ tính năng'"
expect pipes_slug "ui-a analysis.md:4: slug ui-* phải có Pipeline 'UI từ thiết kế'"
expect pipes_slug "data-fix analysis.md:4: slug data-* phải có Pipeline 'Sửa dữ liệu'"
expect pipes_slug "migrate-db analysis.md:4: Pipeline 'Migration' phải dùng slug mig-* (hồ sơ 'migrate-db')"
expect pipes_slug "xrm-a analysis.md:4: Pipeline 'Gỡ tính năng' phải dùng slug rm-* (hồ sơ 'xrm-a')"
expect pipes_slug "form-ui analysis.md:4: Pipeline 'UI từ thiết kế' phải dùng slug ui-* (hồ sơ 'form-ui')"
expect pipes_slug "rv-a analysis.md:4: slug rv-* phải có Pipeline 'Review'"
expect pipes_slug "review-a analysis.md:4: Pipeline 'Review' phải dùng slug rv-* (hồ sơ 'review-a')"

s_pipes_stage() {  # dùng sai stage: loại B chỉ --stage report; loại có triển khai không có --stage report
    pb_mk "$2" rv-st Review; pv "$1" "$2" rv-st plan; pv "$1" "$2" rv-st done
    pa_mk "$2" mig-st Migration impact; pv "$1" "$2" mig-st report
    pv "$1" "$2" login report
    run "$1" pipeline-check verify "$2/docs/features/login" --stage foo; echo "exit=$?"
}
step pipes_stage s_pipes_stage
expect pipes_stage "rv-st analysis.md: Pipeline 'Review' là việc loại báo cáo (không acceptance/freeze) — dùng verify <feature> --stage report"
expect pipes_stage "rv-st RESULT: FAIL (1 lỗi)"
expect_not pipes_stage "rv-st acceptance.md"
expect pipes_stage "mig-st analysis.md: Pipeline 'Migration' có triển khai (acceptance, task) — dùng verify <feature> --stage plan|done"
expect pipes_stage "mig-st RESULT: FAIL (1 lỗi)"
expect pipes_stage "login analysis.md: Pipeline 'Feature' có triển khai (acceptance, task) — dùng verify <feature> --stage plan|done"
expect pipes_stage "Dùng: verify <feature-dir> --stage plan|done|report"

s_pipes_prodruns() {  # verify --stage done: prod-runs.md cho Migration, Hạ tầng, Sửa dữ liệu (lỗi khác của done không xét ở đây)
    pa_mk "$2" mig-p1 Migration impact; pv "$1" "$2" mig-p1 done
    pa_mk "$2" ops-p1 "Hạ tầng" impact; pv "$1" "$2" ops-p1 done
    pa_mk "$2" data-p1 "Sửa dữ liệu" impact; pv "$1" "$2" data-p1 done
    pa_mk "$2" dep-p1 "Nâng cấp" impact; pv "$1" "$2" dep-p1 done
    pa_mk "$2" mig-p2 Migration impact
    printf '%s\n' '| Lần | Môi trường | Lệnh / script | User duyệt | Kết quả |' '|---|---|---|---|---|' '| 1 | prod | `m.sql` | user duyệt 2026-12-01: "chạy" | ok |' > "$2/docs/features/mig-p2/prod-runs.md"
    pv "$1" "$2" mig-p2 done
    pa_mk "$2" mig-p3 Migration impact
    { pb_prodruns; printf '%s\n' '| 2 | prod | `m2.sql` | user ok | | 100 dòng trước = sau |' '| 3 | prod | `m3.sql` | user duyệt 1/12: "chạy" | ok | 5 = 5 |'; } > "$2/docs/features/mig-p3/prod-runs.md"
    pv "$1" "$2" mig-p3 done
    pa_mk "$2" mig-p4 Migration impact; pb_prodruns | head -n 2 > "$2/docs/features/mig-p4/prod-runs.md"; pv "$1" "$2" mig-p4 done
    pa_mk "$2" mig-p5 Migration impact; pb_prodruns > "$2/docs/features/mig-p5/prod-runs.md"; pv "$1" "$2" mig-p5 done
    pa_mk "$2" mig-p6 Migration impact; echo "Chạy lần 1 ngày 2026-12-01" > "$2/docs/features/mig-p6/prod-runs.md"; pv "$1" "$2" mig-p6 done
}
step pipes_prodruns s_pipes_prodruns
expect pipes_prodruns "mig-p1 prod-runs.md: không tồn tại — Pipeline Migration chạy trên môi trường thật: điều phối viên ghi mỗi lần chạy (Lần | Môi trường | Lệnh / script | User duyệt | Kết quả | Đối soát)"
expect pipes_prodruns "ops-p1 prod-runs.md: không tồn tại — Pipeline Hạ tầng"
expect pipes_prodruns "data-p1 prod-runs.md: không tồn tại — Pipeline Sửa dữ liệu"
expect_not pipes_prodruns "dep-p1 prod-runs.md"
expect pipes_prodruns "mig-p2 prod-runs.md: bảng thiếu cột 'Đối soát'"
expect pipes_prodruns "mig-p3 prod-runs.md:4: 'User duyệt' phải dạng user duyệt <yyyy-mm-dd>: \"<nguyên văn>\" (duyệt từng lần)"
expect pipes_prodruns "mig-p3 prod-runs.md:4: thiếu 'Kết quả'"
expect pipes_prodruns "mig-p3 prod-runs.md:5: 'User duyệt' phải dạng"
expect_not pipes_prodruns "mig-p3 prod-runs.md:3:"
expect pipes_prodruns "mig-p4 prod-runs.md: chưa có lần chạy nào — mỗi lần chạy trên môi trường thật một dòng"
expect_not pipes_prodruns "mig-p5 prod-runs.md"
expect pipes_prodruns "mig-p6 prod-runs.md: thiếu bảng (Lần | Môi trường | Lệnh / script | User duyệt | Kết quả | Đối soát)"

s_pipes_report_ok() {  # mỗi Pipeline loại B: hồ sơ đủ → verify --stage report PASS (Phân tích: analysis đầy đủ, không cần report.md)
    pipes_b > "$T/pipes.list"
    while IFS=: read -r pp_pre pp_name; do pb_mk "$2" "${pp_pre}ok" "$pp_name"; pv "$1" "$2" "${pp_pre}ok" report; done < "$T/pipes.list"
    # Review kết luận CHƯA ĐẠT vẫn là báo cáo hoàn chỉnh
    pb_mk "$2" rv-chua Review; pb_sed "$2/docs/features/rv-chua" report.md 's/^- \*\*Kết luận:\*\* ĐẠT/- **Kết luận:** CHƯA ĐẠT — còn S2/'; pv "$1" "$2" rv-chua report
}
step pipes_report_ok s_pipes_report_ok
for pp in inc- rel- req- rv- run- sec- plan-; do expect pipes_report_ok "${pp}ok RESULT: PASS"; done
expect pipes_report_ok "rv-chua RESULT: PASS"

s_pipes_report_bad() {  # verify --stage report: thiếu mục, mục rỗng, placeholder, thiếu cột bảng, reviewer-done cũ, thiếu work-plan...
    R="$2/docs/features"
    pb_mk "$2" inc-miss "Sự cố"; pb_sed "$R/inc-miss" report.md -e '/^## Root cause/d' -e '/^Chứng chỉ TLS/d'; pv "$1" "$2" inc-miss report
    # Mục rỗng: comment 1 dòng, bảng chỉ có header (template chưa điền); comment nhiều dòng; dòng bảng toàn ô rỗng.
    pb_mk "$2" inc-empty "Sự cố"; pb_sed "$R/inc-empty" report.md -e 's/^Gia hạn chứng chỉ lúc 10:20\.$/<!-- ghi biện pháp giảm nhẹ -->/' -e '/^| 10:00 | cảnh báo lỗi 5xx |$/d'
    pv "$1" "$2" inc-empty report
    pb_mk "$2" inc-tbl "Sự cố"; pb_sed "$R/inc-tbl" report.md -e 's/^Gia hạn chứng chỉ lúc 10:20\.$/<!-- ghi\nbiện pháp -->/' -e 's/^| 10:00 | cảnh báo lỗi 5xx |$/|  |  |/'; pv "$1" "$2" inc-tbl report
    pb_mk "$2" inc-ph "Sự cố"; pb_sed "$R/inc-ph" report.md -e 's/| ops |/| <tên người làm> |/' -e 's/^| 1 | Tự động gia hạn chứng chỉ |/| 1 | |/'; pv "$1" "$2" inc-ph report
    pb_mk "$2" inc-col "Sự cố"; pb_sed "$R/inc-col" report.md 's/^| # | Hạng mục | Người làm | Hạn |/| # | Việc | Người làm | Hạn |/'; pv "$1" "$2" inc-col report
    pb_mk "$2" inc-norep "Sự cố"; rm "$R/inc-norep/report.md"; pv "$1" "$2" inc-norep report
    pb_mk "$2" inc-an "Sự cố"; pb_sed "$R/inc-an" analysis.md -e '/^## 3\./d' -e '/^- \*\*Người đọc/d' -e 's/^- Ra quyết định từ báo cáo$/-/'; pv "$1" "$2" inc-an report
    pb_mk "$2" rv-bad Review; pb_sed "$R/rv-bad" report.md -e 's/^| 1 | S3 |/| 1 | Cao |/' -e 's/^- \*\*Kết luận:\*\* ĐẠT/- **Kết luận:** Tốt/'; pv "$1" "$2" rv-bad report
    pb_mk "$2" run-bad "Kiểm thử"; pb_sed "$R/run-bad" report.md -e 's/^| Nhóm | PASS | FAIL | BLOCKED |/| Nhóm | PASS | FAIL | Bỏ qua |/'; pv "$1" "$2" run-bad report
    pb_mk "$2" run-text "Kiểm thử"; pb_sed "$R/run-text" report.md -e '/^| Nhóm |/d' -e '/^|---|---|---|---|$/d' -e 's/^| login | 10 | 0 | 0 |$/10 PASS, 0 FAIL/'; pv "$1" "$2" run-text report
    pb_mk "$2" sec-bad "Audit bảo mật"; pb_sed "$R/sec-bad" report.md -e '/^| # | Mức | Phát hiện |/d' -e '/^|---|---|---|$/d' -e 's/^| 1 | S2 | lodash có CVE |$/không có phát hiện/'; pv "$1" "$2" sec-bad report
    pb_mk "$2" plan-bad "Lập kế hoạch"; pb_sed "$R/plan-bad" report.md 's/^| login OTP | 3 ngày | feature tương tự mất 2.5 ngày |/| login OTP | 3 ngày | |/'; pv "$1" "$2" plan-bad report
    pb_mk "$2" rel-noprod Release; rm "$R/rel-noprod/prod-runs.md"; pv "$1" "$2" rel-noprod report
    pb_mk "$2" rv-old Review; touch -t 202001010000 "$R/rv-old/reviews/reviewer-done.md"; pv "$1" "$2" rv-old report
    # Release: reviewer-done phải soát sau lần chạy trên môi trường thật cuối cùng (prod-runs.md mới hơn → FAIL).
    pb_mk "$2" rel-old Release; touch -t 203001010000 "$R/rel-old/prod-runs.md"; pv "$1" "$2" rel-old report
    pb_mk "$2" rv-nodone Review; rm "$R/rv-nodone/reviews/reviewer-done.md"; pv "$1" "$2" rv-nodone report
    pb_mk "$2" rv-nowp Review; grep -v '`rv-nowp`' "$2/docs/work-plan.md" > "$2/wp.tmp" && cat "$2/wp.tmp" > "$2/docs/work-plan.md"; rm -f "$2/wp.tmp"; pv "$1" "$2" rv-nowp report
    pb_mk "$2" req-bad "Phân tích"; pb_sed "$R/req-bad" analysis.md -e '/^## 9\. Mâu thuẫn/d'; pv "$1" "$2" req-bad report
}
step pipes_report_bad s_pipes_report_bad
expect pipes_report_bad "inc-miss report.md: thiếu mục '## Root cause' (bắt buộc cho Pipeline Sự cố)"
expect pipes_report_bad "inc-miss RESULT: FAIL (1 lỗi)"
expect pipes_report_bad "inc-empty report.md:11: mục 'Giảm nhẹ' trống"
expect pipes_report_bad "inc-empty report.md:6: mục 'Timeline' trống"
expect pipes_report_bad "inc-tbl report.md:6: mục 'Timeline' trống"
expect pipes_report_bad "inc-tbl report.md:12: mục 'Giảm nhẹ' trống"
expect pipes_report_bad "inc-ph report.md:17: placeholder chưa điền: <tên người làm>"
expect pipes_report_bad "inc-ph report.md:17: action item thiếu 'Hạng mục'"
expect pipes_report_bad "inc-col report.md:14: mục 'Action items' phải là bảng có cột 'Hạng mục'"
expect pipes_report_bad "inc-norep report.md: không tồn tại"
expect pipes_report_bad "inc-an analysis.md: thiếu mục '## 3. Góc nhìn người dùng' (người đọc báo cáo: ai đọc, đọc để quyết định gì)"
expect pipes_report_bad "inc-an analysis.md:2: mục '1. Mục tiêu' trống"
expect pipes_report_bad "rv-bad report.md:7: mức 'Cao' không hợp lệ (S1–S4)"
expect pipes_report_bad "rv-bad report.md:8: mục 'Kết luận' thiếu '**Kết luận:** ĐẠT | CHƯA ĐẠT'"
expect pipes_report_bad "run-bad report.md:6: bảng 'Kết quả' thiếu cột 'BLOCKED'"
expect_not pipes_report_bad "run-bad report.md:6: bảng 'Kết quả' thiếu cột 'PASS'"
expect pipes_report_bad "run-text report.md:6: mục 'Kết quả' phải là bảng có cột 'PASS', 'FAIL', 'BLOCKED'"
expect pipes_report_bad "sec-bad report.md:6: mục 'Phát hiện' phải là bảng có cột 'Mức' (S1–S4)"
expect pipes_report_bad "plan-bad report.md:9: ước lượng 'login OTP' thiếu 'Căn cứ'"
expect pipes_report_bad "rel-noprod prod-runs.md: không tồn tại — Pipeline Release chạy trên môi trường thật"
expect pipes_report_bad "rv-old reviews/reviewer-done.md: cũ hơn report.md — reviewer đánh giá lại trên phiên bản cuối"
expect pipes_report_bad "rv-old reviews/reviewer-done.md: cũ hơn analysis.md"
expect pipes_report_bad "rel-old reviews/reviewer-done.md: cũ hơn prod-runs.md — reviewer đánh giá lại trên phiên bản cuối"
expect pipes_report_bad "rv-nodone reviews/reviewer-done.md: thiếu review của reviewer-done (cổng hoàn thành, bắt buộc)"
expect pipes_report_bad "rv-nowp docs/work-plan.md: chưa có hạng mục cho rv-nowp — agent planner cập nhật"
expect pipes_report_bad "req-bad analysis.md: thiếu mục '## 9. Mâu thuẫn'"
expect_not pipes_report_bad "req-bad report.md"

[ -n "${CONF_WORKER:-}" ] && exit 0   # worker xong phần của mình; phần dưới chỉ tiến trình chính chạy
collect

for lg in meta process pipelines unc setup-ps setup-sh installer-ps installer-sh; do
    if [ -s "$T/$lg.log" ]; then cat "$T/$lg.log"; FAILS=$((FAILS + $(grep -c '^✗' "$T/$lg.log")))
    else FAILS=$((FAILS + 1)); echo "✗ $lg: không có kết quả"; fi
done

# ---------- guard-scope: chỉ có bản sh (hook frontmatter của Claude Code luôn chạy bằng sh) ----------
if [ "$(cat "$T/guard-scope.code" 2>/dev/null)" = 0 ]; then echo "✓ guard-scope ($(tail -n 1 "$T/guard-scope.log"))"
else FAILS=$((FAILS + 1)); echo "✗ guard-scope"; sed 's/^/    /' "$T/guard-scope.log"; fi

echo
if [ "$FAILS" -eq 0 ]; then echo "CONFORMANCE: PASS ($IMPLS)"; exit 0; fi
echo "CONFORMANCE: FAIL ($FAILS)"; exit 1
