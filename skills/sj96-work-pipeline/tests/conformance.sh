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
SECTIONS="main plan1 plan2 lintp par tests gauge gguard guard agents install update"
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

check_setup() {  # setup của sj96-workflow-setup trên HOME giả — chạy bản của nền tảng đang dùng (setup.sh từ chối Git Bash,
    # setup.ps1 chỉ có trên Windows) nên không so sh ↔ ps; cùng kịch bản, cùng kỳ vọng. Lỗi đã gặp: link agent cũ/hỏng
    # không nhận ra, hook cài cho công cụ không có hook, thông báo target thiếu opencode/copilot.
    h="$T/setup-home"; mkdir -p "$h/.claude/agents" "$h/.config/opencode/agents"
    printf 'agent của user\n' > "$h/.config/opencode/agents/planner.md"
    printf '# Sinh bởi agents-sync từ skills/sj96-workflow-setup/agents/old.md\n' > "$h/.config/opencode/agents/old.md"
    win=""; case $(uname -s) in MINGW*|MSYS*|CYGWIN*) win=1 ;; esac
    if [ -n "$win" ] && [ -z "$PS" ]; then echo "✓ setup (bỏ qua: Windows không có PowerShell)"; return 0; fi
    su() { if [ -n "$win" ]; then GUARD_HOME=$(winpath "$h") "$PS" -NoProfile -ExecutionPolicy Bypass -File "$(winpath "$HERE/../../sj96-workflow-setup/scripts/setup.ps1")" "$@"
           else GUARD_HOME=$h sh "$HERE/../../sj96-workflow-setup/scripts/setup.sh" "$@"; fi 2>&1 | tr -d '\r'; }
    mklink() {  # $1 = link, $2 = đích (thư mục)
        if [ -n "$win" ]; then "$PS" -NoProfile -Command "New-Item -ItemType Junction -Path '$(winpath "$1")' -Target '$(winpath "$2")' | Out-Null"
        else ln -s "$2" "$1"; fi
    }
    bad=""
    has() { case $2 in *"$3"*) ;; *) bad="$bad
    [$1] thiếu: $3" ;; esac; }
    hasnt() { case $2 in *"$3"*) bad="$bad
    [$1] không được có: $3" ;; esac; }
    # 1. Tự phát hiện (.claude + .config/opencode); link cũ đã hỏng → thay
    mkdir -p "$h/gone/agents"; mklink "$h/.claude/agents/workflow" "$h/gone/agents"; rm -rf "$h/gone"
    o=$(su)
    has 1 "$o" "[claude] linked   agents"; has 1 "$o" "[opencode] copied   agent analyst.md"
    has 1 "$o" "[opencode] skip     agent planner.md"; has 1 "$o" "[opencode] removed  agent old.md (không còn trong bộ skill)"
    has 1 "$o" "đã cài agent + hook cho claude,opencode"; hasnt 1 "$o" "[cursor]"; hasnt 1 "$o" "[codex]"; hasnt 1 "$o" "[copilot]"
    [ -e "$h/.codex" ] && bad="$bad
    [1] cài hook cho codex dù máy không có ~/.codex"
    grep -q 'guard-acceptance' "$h/.claude/settings.json" 2>/dev/null || bad="$bad
    [1] chưa cài hook guard-acceptance cho claude"
    # 2. Chạy lại: không đổi gì
    o=$(su); has 2 "$o" "[claude] ok       agents"; has 2 "$o" "[opencode] ok       agent analyst.md"
    # 3. Target không hợp lệ
    o=$(su --targets claude,xyz); has 3 "$o" "Target 'xyz' không hợp lệ (claude, cursor, codex, opencode, copilot)"
    # 4. Gỡ: file của user giữ nguyên
    o=$(su --uninstall); has 4 "$o" "[claude] removed  agents"; has 4 "$o" "[opencode] removed  agent analyst.md"
    [ -f "$h/.config/opencode/agents/planner.md" ] || bad="$bad
    [4] xoá mất file agent của user"
    grep -q 'guard-acceptance' "$h/.claude/settings.json" 2>/dev/null && bad="$bad
    [4] hook guard-acceptance còn sau khi gỡ"
    # 5. Link của bộ skill tên cũ (tiền tố khác, còn tồn tại) → thay
    mkdir -p "$h/x/shi-workflow-setup/agents"; mklink "$h/.claude/agents/workflow" "$h/x/shi-workflow-setup/agents"
    o=$(su --targets claude); has 5 "$o" "[claude] linked   agents"
    su --uninstall --targets claude > /dev/null
    # 6. Thư mục của user cùng tên → không đụng
    mkdir -p "$h/.claude/agents/workflow"; o=$(su --targets claude); has 6 "$o" "[claude] skip     agents"
    if [ -n "$bad" ]; then echo "✗ setup:$bad"; else echo "✓ setup"; fi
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
    check_unc "$SCRIPTS" > "$T/unc.log" 2>&1 &
    check_setup > "$T/setup.log" 2>&1 &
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
    write_changelog "$2/$F" bad; mkdir -p "$2/$F/changelog"; echo "| x |" > "$2/$F/changelog/T1.md"
    run "$1" pipeline-check verify "$2/$F" --stage done; rm -rf "$2/$F/changelog"
}
step changelog_bad s_changelog_bad
expect changelog_bad "T9 không có trong bảng Tổng quan"
expect changelog_bad "changelog/T1.md: chưa gộp vào changelog.md"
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
' > "$r/skills/sj96-work-pipeline/scope.conf"
    printf '# c\ncursor.strong = strong-id[effort=high]\ncursor.default = inherit\ncursor.fast =\ncodex.strong.model = gpt-x\ncodex.strong.effort = high\ncodex.fast.effort = low\n' > "$r/skills/sj96-workflow-setup/agents/models.conf"
    write_agent "$r" b-strong opus 'Phân tích "sâu" C:\path'
    write_agent "$r" a-fast sonnet 'Chạy lệnh nhanh'
    write_agent "$r" c-def inherit 'Mặc định'
    printf '
<!-- scope:begin cũ -->
## Phạm vi cũ
<!-- scope:end -->

' >> "$r/skills/sj96-workflow-setup/agents/c-def.md"
    printf '# Sinh bởi agents-sync từ skills/sj96-workflow-setup/agents/old.md\n' > "$r/skills/sj96-workflow-setup/generated/codex/old.toml"
    printf 'name = "tay"\n' > "$r/skills/sj96-workflow-setup/generated/codex/tay.toml"
    echo "== check trước"; run "$1" agents-sync --root "$r" --check; echo "exit=$?"
    echo "== sync"; run "$1" agents-sync --root "$r"; echo "exit=$?"
    echo "== check sau"; run "$1" agents-sync --root "$r" --check; echo "exit=$?"
    for g in skills/sj96-workflow-setup/agents/c-def.md skills/sj96-workflow-setup/generated/cursor/a-fast.md skills/sj96-workflow-setup/generated/cursor/b-strong.md skills/sj96-workflow-setup/generated/codex/b-strong.toml skills/sj96-workflow-setup/generated/codex/c-def.toml; do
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

[ -n "${CONF_WORKER:-}" ] && exit 0   # worker xong phần của mình; phần dưới chỉ tiến trình chính chạy
collect

for lg in meta unc setup; do
    if [ -s "$T/$lg.log" ]; then cat "$T/$lg.log"; FAILS=$((FAILS + $(grep -c '^✗' "$T/$lg.log")))
    else FAILS=$((FAILS + 1)); echo "✗ $lg: không có kết quả"; fi
done

# ---------- guard-scope: chỉ có bản sh (hook frontmatter của Claude Code luôn chạy bằng sh) ----------
if [ "$(cat "$T/guard-scope.code" 2>/dev/null)" = 0 ]; then echo "✓ guard-scope ($(tail -n 1 "$T/guard-scope.log"))"
else FAILS=$((FAILS + 1)); echo "✗ guard-scope"; sed 's/^/    /' "$T/guard-scope.log"; fi

echo
if [ "$FAILS" -eq 0 ]; then echo "CONFORMANCE: PASS ($IMPLS)"; exit 0; fi
echo "CONFORMANCE: FAIL ($FAILS)"; exit 1
