#!/bin/sh
# agents-sync.sh — sinh agent cho Cursor và Codex từ nguồn duy nhất (định dạng Claude Code) trong skill sj96-workflow-setup.
# Bản Windows: agents-sync.ps1 (cùng logic, cùng output từng byte). Đường dẫn dưới đây tính từ skills/sj96-workflow-setup/:
#   agents/<tên>.md  → generated/cursor/<tên>.md   (model theo tầng)
#                    → generated/codex/<tên>.toml  (developer_instructions = thân file)
#   setup.sh/.ps1 của sj96-workflow-setup cài các file này vào ~/.claude/agents, ~/.cursor/agents, ~/.codex/agents.
#   Mục "## Phạm vi" cuối thân mỗi agent (giữa <!-- scope:begin --> và <!-- scope:end -->) sinh từ
#   skills/sj96-work-pipeline/scope.conf và ghi lại vào chính file nguồn; frontmatter phải có hook guard-scope.
#   Mục "## Output theo vai" ngay trước đó (giữa <!-- flow:begin --> và <!-- flow:end -->) sinh từ
#   skills/sj96-work-pipeline/flow.conf: các dòng bước có người làm = agent; agent không có dòng → không có mục.
# Model theo tầng lấy từ agents/models.conf. File sinh ra có dòng "Sinh bởi agents-sync" — không sửa tay.
# description của bản sinh luôn ghi trong nháy kép (escape \ và ") — YAML (cursor/opencode/copilot) lẫn TOML (codex).
# Mọi dữ liệu in bằng printf '%s\n': dash (/bin/sh của Ubuntu) diễn giải dấu \ trong builtin in chuỗi kiểu cũ.
#   sh agents-sync.sh [--root <repo>]            # sinh/cập nhật, xoá file sinh ra mà nguồn đã mất
#   sh agents-sync.sh [--root <repo>] --check    # chỉ so, exit 1 nếu lệch (dùng trong conformance/CI)
set -u
LC_ALL=C; export LC_ALL  # thứ tự file theo byte, khớp bản ps (StringComparer.Ordinal)
root=""; check=0
while [ $# -gt 0 ]; do
    case $1 in
        --root) root=${2:-}; shift ;;
        --check) check=1 ;;
        *) printf '%s\n' "Tham số không hợp lệ: $1" >&2; exit 2 ;;
    esac
    shift
done
[ -n "$root" ] || root=$(cd "$(dirname "$0")/../../.." && pwd)
SRCREL=skills/sj96-workflow-setup/agents; CURREL=skills/sj96-workflow-setup/generated/cursor; CDXREL=skills/sj96-workflow-setup/generated/codex
OCREL=skills/sj96-workflow-setup/generated/opencode; CPREL=skills/sj96-workflow-setup/generated/copilot
src="$root/$SRCREL"
conf="$src/models.conf"
MARKP="# Sinh bởi agents-sync"   # mọi file do agents-sync sinh (kể cả bản cũ) mở đầu bằng chuỗi này
MARK="$MARKP từ sj96-workflow-setup/agents"
T=$(mktemp -d 2>/dev/null || mktemp -d -t agents)
trap 'rm -rf "$T"' EXIT
errors=0; diffs=0

err() { printf '%s\n' "ERROR $*"; errors=$((errors + 1)); }

confval() {  # $1 = key → giá trị (rỗng nếu không có)
    [ -f "$conf" ] || return 0
    tr -d '\r' < "$conf" | awk -v k="$1" '
        /^[ \t]*#/ { next }
        { i = index($0, "="); if (!i) next
          key = substr($0, 1, i - 1); gsub(/^[ \t]+|[ \t]+$/, "", key)
          if (key != k) next
          v = substr($0, i + 1); gsub(/^[ \t]+|[ \t]+$/, "", v); print v; exit }'
}

fm() {  # $1 = file (đã bỏ \r), $2 = key → giá trị dòng `key: value` trong frontmatter. Dòng nối thụt lề ngay sau (plain
    # scalar nhiều dòng của YAML) gộp vào bằng một khoảng trắng như YAML; dòng trống giữa chừng bỏ qua.
    awk -v k="$2" 'NR == 1 { if ($0 != "---") exit; next }
        $0 == "---" { exit }
        on && /^[ \t]*$/ { next }
        on { if ($0 !~ /^[ \t]/) exit; s = $0; sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); v = v (v == "" ? "" : " ") s; next }
        index($0, k ":") == 1 { v = substr($0, length(k) + 2); sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v); on = 1 }
        END { if (on) print v }' "$1"
}

skills() {  # $1 = file → danh sách skill, mỗi dòng một tên
    awk 'NR == 1 { next } $0 == "---" { exit }
        /^[A-Za-z]/ { on = ($0 ~ /^skills:[ \t]*$/); next }
        on && /^[ \t]+-[ \t]+/ { s = $0; sub(/^[ \t]+-[ \t]+/, "", s); sub(/[ \t]+$/, "", s); print s }' "$1"
}

HOOKINC=$src/_guard-scope-hook.inc

fm_merge_hook() {  # $1 = agent → ghi frontmatter đã gắn hook từ _guard-scope-hook.inc vào $T/fm
    awk '/^disallowedTools:/ { skip = 1; next }
        /^hooks:/ { skip = 1; next }
        skip && /^  / { next }
        skip && /^[^ \t]/ { skip = 0 }
        { print }' "$T/fm" > "$T/fm.nohook"
    sed "s/__AGENT__/$1/g" "$HOOKINC" >> "$T/fm.nohook"
    mv "$T/fm.nohook" "$T/fm"
}

body() {  # $1 = file → thân sau frontmatter, bỏ dòng trống đầu/cuối
    awk 'NR == 1 { next } !done && $0 == "---" { done = 1; next } done { l[++n] = $0 }
        END { a = 1; while (a <= n && l[a] ~ /^[ \t]*$/) a++
              b = n; while (b >= a && l[b] ~ /^[ \t]*$/) b--
              for (i = a; i <= b; i++) print l[i] }' "$1"
}

SCOPEBLK='
BEGIN {
    a = ENVIRON["AGENT"]
    while ((getline l < ENVIRON["SCOPE"]) > 0) {
        sub(/\r$/, "", l); t = trim(l); if (t == "" || t ~ /^#/) continue
        k = index(t, "="); if (k < 2) continue
        key = trim(substr(t, 1, k - 1)); C[key] = trim(substr(t, k + 1))
        if (key ~ /^zone\./) Z[substr(key, 6)] = 1
    }
    Z["code"] = 1
    if (!(("agent." a ".read") in C) || !(("agent." a ".write") in C)) { print "ERR thiếu agent." a ".read / agent." a ".write trong scope.conf"; exit }
    r = lst(C["agent." a ".read"], "r"); w = lst(C["agent." a ".write"], "w")
    if (bad) exit
    ext = (("agent." a ".external") in C) ? C["agent." a ".external"] : "không"
    print "<!-- scope:begin — sinh bởi agents-sync từ sj96-work-pipeline/scope.conf, không sửa tay -->"
    print "## Phạm vi"
    print ""
    print "Claude Code: hook `guard-scope` chặn mọi thao tác ngoài phạm vi. Cursor/Codex: không có hook — tự tuân thủ đúng bảng này."
    print ""
    print "| Quyền | Vùng |"
    print "|---|---|"
    print "| Được đọc | " r " |"
    print "| Được sửa | " w " |"
    print "| Hệ thống ngoài | " ext " |"
    print ""
    print "- Không bao giờ: đọc/sửa `secret`; sửa `locked`, `core`, `approval`; chạy `pipeline-check freeze`/`restart`/`cleanup`; `git commit`/`push`/`reset`/`checkout`/`clean`/`stash`; ghi ra ngoài project (trừ thư mục tạm)."
    print "- Cần đọc/sửa ngoài phạm vi → dừng, trả về điều phối viên: file nào, vì sao."
    print "- Đường dẫn của vùng: `zone.*` trong `sj96-work-pipeline/scope.conf`; project ghi đè trong `docs/pipeline.conf`. Không khớp vùng nào → `code`."
    print "<!-- scope:end -->"
}
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function lst(s, kind,   n, x, i, z, item, out) {
    n = split(s, x, ","); out = ""
    for (i = 1; i <= n; i++) {
        z = trim(x[i]); if (z == "") continue
        if (z == "*" && kind == "r") item = "mọi vùng trừ `secret`"
        else if (z == "@approved" && kind == "w") item = "`@approved` (đường dẫn trong `docs/housekeeping/*-approved.txt` mới nhất)"
        else if (z in Z) item = "`" z "`" ((("desc." z) in C) ? " (" C["desc." z] ")" : "")
        else { print "ERR vùng '\''" z "'\'' trong agent." a (kind == "r" ? ".read" : ".write") " không có trong scope.conf"; bad = 1; continue }
        out = out (out == "" ? "" : ", ") item
    }
    return out == "" ? "(không có)" : out
}
'
scope="$root/skills/sj96-work-pipeline/scope.conf"

# Mục "Output theo vai" (R26, BR-16): dòng bước của flow.conf (11 cột) gom theo người làm (cột 4). AGENT rỗng = chế độ
# kiểm: in "ERR <dòng>: ..." cho dòng sai số cột, "WHO <dòng> <người làm>" để sh kiểm agent có file nguồn.
FLOWBLK='
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function opt(s) { return (s == "-") ? "" : s }
BEGIN {
    a = ENVIRON["AGENT"]; n = 0
    while ((getline l < ENVIRON["FLOW"]) > 0) {
        ln++; sub(/\r$/, "", l); t = trim(l)
        if (t == "" || t ~ /^#/ || index(t, "|") == 0) continue
        k = split(t, c, "|")
        if (k != 11) { if (a == "") print "ERR " ln ": cần 11 cột, có " k; continue }
        for (i = 1; i <= 11; i++) c[i] = trim(c[i])
        if (a == "") { print "WHO " ln " " c[4]; continue }
        if (c[4] != a) continue
        s = "- " c[1] " · `" c[3] "`"
        if (c[5] != "") s = s " (khi " c[5] ")"
        o = opt(c[8])
        if (opt(c[9]) != "") o = o (o == "" ? "" : " ") "(template " c[9] ")"
        if (opt(c[10]) != "") o = (o == "" ? c[10] : o " + " c[10])
        if (o == "") o = "—"
        r[++n] = s " → " o " · xong khi " c[11]
    }
    if (a == "" || n == 0) exit
    print "<!-- flow:begin — sinh bởi agents-sync từ sj96-work-pipeline/flow.conf, không sửa tay -->"
    print "## Output theo vai"
    print ""
    print "Bước của bạn trong `sj96-work-pipeline/flow.conf` (`pipeline-check next` in dòng `NEXT` cho từng hồ sơ). Output và handoff tính từ thư mục hồ sơ `docs/features/<slug>/`, template từ `sj96-work-pipeline/`; handoff theo `templates/handoff.md` (≤ 30 dòng, chạy lại thì ghi đè)."
    print ""
    for (i = 1; i <= n; i++) print r[i]
    print "<!-- flow:end -->"
}
'
flow="$root/skills/sj96-work-pipeline/flow.conf"
FLOWREL=skills/sj96-work-pipeline/flow.conf

mkdir -p "$T/out/$CURREL" "$T/out/$CDXREL" "$T/out/$OCREL" "$T/out/$CPREL" "$T/out/$SRCREL"
[ -d "$src" ] || { printf '%s\n' "Không có $src" "RESULT: FAIL"; exit 1; }
[ -f "$scope" ] || err "skills/sj96-work-pipeline/scope.conf: không có — cần bảng phạm vi của agent"
if [ -f "$flow" ]; then
    AGENT="" FLOW=$flow awk "$FLOWBLK" < /dev/null > "$T/flowchk"
    while IFS= read -r l; do
        case $l in
            "ERR "*) l=${l#ERR }; err "$FLOWREL:$l" ;;
            "WHO "*) l=${l#WHO }; w=${l#* }
                [ -n "$w" ] && [ -f "$src/$w.md" ] || err "$FLOWREL:${l%% *}: người làm '$w' không có trong $SRCREL/" ;;
        esac
    done < "$T/flowchk"
fi

for f in "$src"/*.md; do
    [ -f "$f" ] || continue
    base=$(basename "$f" .md)
    case "$base" in _*) continue ;; esac
    rel="$SRCREL/$base.md"
    tr -d '\r' < "$f" > "$T/src.md"
    name=$(fm "$T/src.md" name); desc=$(fm "$T/src.md" description); model=$(fm "$T/src.md" model)
    if [ -z "$name" ] || [ -z "$desc" ]; then err "$rel: thiếu name hoặc description trong frontmatter"; continue; fi
    [ "$name" = "$base" ] || err "$rel: name '$name' phải trùng tên file '$base'"
    # Nguồn (Claude Code đọc YAML): description phải là plain scalar hợp lệ — không ': ', ' #', ':' ở cuối, không mở đầu
    # bằng ký tự chỉ thị của YAML (- ? : , [ ] { } # & * ! | > ' " % @ `).
    printf '%s\n' "$desc" | awk 'index($0, ": ") || index($0, " #") || /:$/ || index("-?:,[]{}#&*!|>'"'"'\"%@`", substr($0, 1, 1)) { exit 1 }' ||
        err "$rel: description phải là một dòng YAML thường (không có ': ', ' #', ':' ở cuối, không mở đầu bằng ký tự đặc biệt)"
    case $model in
        opus) tier=strong ;;
        sonnet|haiku) tier=fast ;;
        ""|inherit) tier=default ;;
        *) err "$rel: model '$model' không thuộc opus | sonnet | haiku | inherit"; tier=default ;;
    esac
    list=""
    for s in $(skills "$T/src.md"); do
        [ -f "$root/skills/$s/SKILL.md" ] || err "$rel: skill '$s' không có trong skills/"
        list="$list${list:+, }\`$s\`"
    done
    awk 'NR == 1 { if ($0 != "---") exit; next } $0 == "---" { exit } 1' "$T/src.md" > "$T/fm"
    [ -f "$HOOKINC" ] || err "thiếu $SRCREL/_guard-scope-hook.inc"
    fm_merge_hook "$name"
    { grep -q '^  PreToolUse:' "$T/fm" && grep -qF 'guard-scope.sh' "$T/fm" && grep -qF -- "--agent $name'" "$T/fm"; } ||
        err "$rel: frontmatter thiếu hook PreToolUse gọi guard-scope.sh --agent $name"
    : > "$T/block"
    if [ -f "$scope" ]; then
        AGENT=$name SCOPE=$scope awk "$SCOPEBLK" < /dev/null > "$T/block"
        if grep -q '^ERR ' "$T/block"; then
            while IFS= read -r l; do err "$rel: ${l#ERR }"; done < "$T/block"; : > "$T/block"
        fi
    fi
    : > "$T/flow"
    [ -f "$flow" ] && AGENT=$name FLOW=$flow awk "$FLOWBLK" < /dev/null > "$T/flow"
    # Thân = phần viết tay (bỏ mục Output theo vai, mục phạm vi cũ và dòng trống cuối) + mục Output theo vai + mục phạm vi
    # mới; ghi ngược vào nguồn.
    body "$T/src.md" | awk '/^<!-- (scope|flow):begin/ { s = 1 } !s { l[++n] = $0 } /^<!-- (scope|flow):end -->/ { s = 0 }
        END { while (n > 0 && l[n] ~ /^[ \t]*$/) n--; for (i = 1; i <= n; i++) print l[i] }' > "$T/body"
    [ -s "$T/body" ] || err "$rel: thân file rỗng (Cursor bỏ qua agent không có thân)"
    if [ -s "$T/flow" ]; then printf '\n' >> "$T/body"; cat "$T/flow" >> "$T/body"; fi
    if [ -s "$T/block" ]; then printf '\n' >> "$T/body"; cat "$T/block" >> "$T/body"; fi
    { printf '%s\n' '---'; cat "$T/fm"; printf '%s\n' '---' ''; cat "$T/body"; } > "$T/out/$SRCREL/$base.md"
    grep -q "'''" "$T/body" && err "$rel: thân file không được chứa ''' (phá chuỗi TOML)"
    note=""
    [ -n "$list" ] && note="> Trước khi làm, đọc skill: $list (\`<thư mục skill đã cài>/<tên>/SKILL.md\`)."
    head="$MARK/$base.md — không sửa tay; sửa file nguồn rồi chạy lại agents-sync."
    # Chuỗi nháy kép: YAML double-quoted và TOML basic string cùng escape \ và " (description một dòng, không ký tự điều khiển).
    qdesc=$(printf '%s' "$desc" | sed 's/\\/\\\\/g; s/"/\\"/g')

    cm=$(confval "cursor.$tier")
    {
        printf '%s\n' "---" "$head" "name: $name" "description: \"$qdesc\""
        [ -n "$cm" ] && printf '%s\n' "model: $cm"
        printf '%s\n\n' "---"
        [ -n "$note" ] && printf '%s\n\n' "$note"
        cat "$T/body"
    } > "$T/out/$CURREL/$base.md"

    xm=$(confval "codex.$tier.model"); xe=$(confval "codex.$tier.effort")
    {
        printf '%s\n' "$head" "name = \"$name\"" "description = \"$qdesc\""
        [ -n "$xm" ] && printf '%s\n' "model = \"$xm\""
        [ -n "$xe" ] && printf '%s\n' "model_reasoning_effort = \"$xe\""
        printf '%s\n' "developer_instructions = '''"
        [ -n "$note" ] && printf '%s\n\n' "$note"
        cat "$T/body"
        printf '%s\n' "'''"
    } > "$T/out/$CDXREL/$base.toml"

    # OpenCode: ~/.config/opencode/agents/<tên>.md, mode subagent (tên agent = tên file).
    om=$(confval "opencode.$tier")
    {
        printf '%s\n' "---" "$head" "description: \"$qdesc\"" "mode: subagent"
        [ -n "$om" ] && printf '%s\n' "model: $om"
        printf '%s\n\n' "---"
        [ -n "$note" ] && printf '%s\n\n' "$note"
        cat "$T/body"
    } > "$T/out/$OCREL/$base.md"

    # GitHub Copilot (CLI, IDE): ~/.copilot/agents/<tên>.agent.md.
    pm=$(confval "copilot.$tier")
    {
        printf '%s\n' "---" "$head" "name: $name" "description: \"$qdesc\""
        [ -n "$pm" ] && printf '%s\n' "model: $pm"
        printf '%s\n\n' "---"
        [ -n "$note" ] && printf '%s\n\n' "$note"
        cat "$T/body"
    } > "$T/out/$CPREL/$base.agent.md"
done

if [ "$errors" -gt 0 ]; then printf '%s\n' "RESULT: FAIL ($errors lỗi, chưa ghi gì)"; exit 1; fi

# So/ghi từng file sinh ra; file sinh ra trước đây mà nguồn đã mất → xoá (chỉ file có dòng đánh dấu).
for dir in "$SRCREL" "$CURREL" "$CDXREL" "$OCREL" "$CPREL"; do
    for g in "$T/out/$dir"/*; do
        [ -f "$g" ] || continue
        rel="$dir/$(basename "$g")"; dst="$root/$rel"
        if [ -f "$dst" ] && cmp -s "$g" "$dst"; then continue; fi
        diffs=$((diffs + 1))
        if [ "$check" = 1 ]; then printf '%s\n' "STALE $rel"
        else mkdir -p "$root/$dir"; cp "$g" "$dst"; printf '%s\n' "WRITE $rel"; fi
    done
    for d in "$root/$dir"/*; do
        [ -f "$d" ] || continue
        rel="$dir/$(basename "$d")"
        [ -f "$T/out/$rel" ] && continue
        grep -qF "$MARKP" "$d" || continue
        diffs=$((diffs + 1))
        if [ "$check" = 1 ]; then printf '%s\n' "ORPHAN $rel"; else rm "$d"; printf '%s\n' "REMOVE $rel"; fi
    done
done

if [ "$check" = 1 ] && [ "$diffs" -gt 0 ]; then printf '%s\n' "RESULT: FAIL ($diffs file lệch — chạy agents-sync)"; exit 1; fi
printf '%s\n' "RESULT: PASS ($diffs file thay đổi)"
