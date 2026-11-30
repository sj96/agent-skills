#!/bin/sh
# guard-acceptance.sh — hook chạy trước tool của Claude Code, Cursor, Codex; bản POSIX sh + awk (macOS, Linux, Git Bash).
# Cùng logic với guard-acceptance.ps1. Sửa một bản thì sửa cả bản kia và chạy tests/conformance.sh.
#
# Chặn, trước khi tool chạy (cả công cụ sửa file lẫn lệnh shell):
#   - sửa acceptance.md đang FROZEN khi feature chưa hoàn thành (freeze.ini chưa có done_at)
#   - sửa acceptance-v<n>.md (bản cũ, đã bị thay khi bắt đầu lại workflow)
#   - sửa trực tiếp freeze.ini (chỉ pipeline-check được ghi)
#   - sửa spec/concept Gauge (.spec, .cpt) đã đóng băng cùng acceptance của feature chưa hoàn thành
# Chặn bằng exit 2 + lý do ở stderr — cả 3 client đều hiểu.
#
#   sh guard-acceptance.sh --client claude|cursor|codex            hook: đọc JSON tool call từ stdin
#   sh guard-acceptance.sh --install|--uninstall [--targets claude,cursor,codex]

set -u
LC_ALL=C
export LC_ALL
TMP=$(mktemp -d 2>/dev/null || mktemp -d -t guard)
trap 'rm -rf "$TMP"' EXIT

# ---------- JSON ↔ dạng phẳng ----------
# Mỗi giá trị lá thành 1 dòng: <path>\t<kiểu>\t<giá trị>. path = các thành phần nối bằng \034,
# key object là ".key", phần tử mảng là "#n". Kiểu: s chuỗi, l số/true/false/null, o {} rỗng, a [] rỗng.
# Trong giá trị: xuống dòng → \001, tab → \002 để mỗi lá nằm trên đúng 1 dòng.
JSONFLAT='
BEGIN {
    SEP = "\034"; S = ""
    while ((getline line) > 0) S = S line "\n"
    LEN = length(S); P = 1
    skip(); if (P <= LEN) value("")
}
function skip() { while (P <= LEN && index(" \t\r\n", substr(S, P, 1))) P++ }
function emit(path, type, v) { gsub(/\n/, "\001", v); gsub(/\t/, "\002", v); print path "\t" type "\t" v }
function join(path, comp) { return path == "" ? comp : path SEP comp }
function value(path,   c, key, i, v) {
    skip(); c = substr(S, P, 1)
    if (c == "{") {
        P++; skip()
        if (substr(S, P, 1) == "}") { P++; emit(path, "o", ""); return }
        while (P <= LEN) {
            skip(); key = str(); skip(); P++
            value(join(path, "." key)); skip()
            c = substr(S, P, 1); P++
            if (c != ",") return
        }
        return
    }
    if (c == "[") {
        P++; skip(); i = 0
        if (substr(S, P, 1) == "]") { P++; emit(path, "a", ""); return }
        while (P <= LEN) {
            value(join(path, "#" i)); i++; skip()
            c = substr(S, P, 1); P++
            if (c != ",") return
        }
        return
    }
    if (c == "\"") { emit(path, "s", str()); return }
    match(substr(S, P, 64), /^[-+0-9.eEa-z]+/); v = substr(S, P, RLENGTH); P += RLENGTH
    emit(path, "l", v)
}
function str(   out, c, cp, lo) {
    P++; out = ""
    while (P <= LEN) {
        # Lấy nguyên đoạn không có " hoặc \ (cửa sổ 4096 byte để không copy cả chuỗi mỗi vòng).
        if (match(substr(S, P, 4096), /^[^"\\]+/)) { out = out substr(S, P, RLENGTH); P += RLENGTH; continue }
        c = substr(S, P, 1)
        if (c == "\"") { P++; return out }
        c = substr(S, P + 1, 1); P += 2
        if (c == "n") out = out "\n"; else if (c == "t") out = out "\t"; else if (c == "r") out = out "\r"
        else if (c == "b") out = out "\b"; else if (c == "f") out = out "\f"
        else if (c == "u") {
            cp = hex(substr(S, P, 4)); P += 4
            if (cp >= 55296 && cp <= 56319 && substr(S, P, 2) == "\\u") { lo = hex(substr(S, P + 2, 4)); P += 6; cp = 65536 + (cp - 55296) * 1024 + (lo - 56320) }
            out = out utf8(cp)
        }
        else out = out c
    }
    return out
}
function hex(h,   i, n) { n = 0; h = tolower(h); for (i = 1; i <= 4; i++) n = n * 16 + index("0123456789abcdef", substr(h, i, 1)) - 1; return n }
function utf8(cp) {
    if (cp < 128) return sprintf("%c", cp)
    if (cp < 2048) return sprintf("%c%c", 192 + int(cp / 64), 128 + cp % 64)
    if (cp < 65536) return sprintf("%c%c%c", 224 + int(cp / 4096), 128 + int(cp / 64) % 64, 128 + cp % 64)
    return sprintf("%c%c%c%c", 240 + int(cp / 262144), 128 + int(cp / 4096) % 64, 128 + int(cp / 64) % 64, 128 + cp % 64)
}
'

# Ghi ngược dạng phẳng thành JSON (thụt lề 2 space), dựa vào thứ tự dòng.
JSONWRITE='
BEGIN { SEP = "\034"; FS = "\t"; m = 0; first = 1 }
{
    v = $0; sub(/^[^\t]*\t[^\t]*\t/, "", v); gsub(/\001/, "\n", v); gsub(/\002/, "\t", v)
    n = ($1 == "") ? 0 : split($1, q, SEP)
    if (first) { first = 0; if (n == 0) { print leaf($2, v); done = 1; next } openc(0, q[1]) ; k = 0 }
    else {
        k = 0; while (k < m - 1 && k < n - 1 && p[k + 1] == q[k + 1]) k++
        for (d = m - 1; d > k; d--) closec(d)
        printf ",\n"
    }
    for (d = k + 1; d < n; d++) { printf "%s%s", ind(d), label(q[d]); openc(d, q[d + 1]) }
    printf "%s%s%s", ind(n), label(q[n]), leaf($2, v)
    for (d = 1; d <= n; d++) p[d] = q[d]
    m = n
}
END { if (done) exit; if (first) { print "{}"; exit }; for (d = m - 1; d >= 0; d--) closec(d); printf "\n" }
function ind(d,   s, i) { s = ""; for (i = 0; i < d; i++) s = s "  "; return s }
function label(comp) { return substr(comp, 1, 1) == "." ? quote(substr(comp, 2)) ": " : "" }
function openc(d, nextcomp) { TYPE[d] = substr(nextcomp, 1, 1) == "." ? "}" : "]"; printf "%s\n", TYPE[d] == "}" ? "{" : "[" }
function closec(d) { printf "\n%s%s", ind(d), TYPE[d] }
function leaf(t, v) { return t == "s" ? quote(v) : t == "o" ? "{}" : t == "a" ? "[]" : v }
function quote(s) {
    gsub(/\\/, "\\\\", s); gsub(/"/, "\\\"", s); gsub(/\n/, "\\n", s); gsub(/\r/, "\\r", s); gsub(/\t/, "\\t", s)
    return "\"" s "\""
}
'

get() {  # $1 = path dạng a.b → giá trị lá (xuống dòng vẫn mã hoá \001)
    P=$(printf '%s' "$1" | awk '{ n = split($0, a, "."); s = ""; for (i = 1; i <= n; i++) s = s (i > 1 ? "\034" : "") "." a[i]; printf "%s", s }') \
        awk -F '\t' '$1 == ENVIRON["P"] { v = $0; sub(/^[^\t]*\t[^\t]*\t/, "", v); print v; exit }' "$TMP/flat"
}

# ---------- quyết định chặn ----------
GUARD='
BEGIN {
    DELIM = "[ \t\r\n\"'\''`<>|;&()]"
    PROT = "acceptance(-v[0-9]+)?\\.md|freeze\\.ini|\\.(spec|cpt)$"
    # Spec/concept Gauge đang đóng băng cùng acceptance chưa hoàn thành: "<đường dẫn tuyệt đối>\t<feature>" mỗi dòng.
    nf = split(ENVIRON["FROZEN_SPECS"], fl, "\n")
    for (i = 1; i <= nf; i++) if (fl[i] != "") { split(fl[i], kv, "\t"); FROZEN[normpath(kv[1])] = kv[2] }
    split("cat head tail less more grep egrep rg wc sha256sum shasum md5sum file stat ls diff type echo printf findstr get-content gc select-string sls get-filehash get-item gi get-childitem gci dir test-path measure-object write-output write-host resolve-path", a, " ")
    for (i in a) RO[a[i]] = 1
    split("diff log show status blame add commit", a, " "); for (i in a) GITRO[a[i]] = 1
    # Đọc dữ liệu, chỉ ghi file khi chạy in-place.
    split("sed awk gawk jq sort uniq cut tr cmp od xxd", a, " "); for (i in a) FILT[a[i]] = 1
    cwd = ENVIRON["CWD"]; nr = 0
    if (ENVIRON["MODE"] == "shell") shell(ENVIRON["COMMAND"])
    else { n = split(ENVIRON["TARGETS"], t, "\n"); for (i = 1; i <= n; i++) edit(t[i]) }
    for (i = 1; i <= nr; i++) print R[i]
}
function trim(s) { sub(/^[ \t\r\n]+/, "", s); sub(/[ \t\r\n]+$/, "", s); return s }
function addr(r,   i) { if (r == "") return; for (i = 1; i <= nr; i++) if (R[i] == r) return; R[++nr] = r }
function unquote(s) { gsub(/^["'\'']+|["'\'']+$/, "", s); return s }
function edit(t) {
    t = unquote(t)
    if (t != "" && t !~ DELIM && tolower(t) ~ ("(" PROT ")$")) addr(reason(t))
}
function shell(cmd,   segs, n, i, seg, toks, nt, j, tok, refs, nrf, s, w, first, ro, k, rest, tk, redirect) {
    gsub(/\|\||&&/, "\n", cmd)
    n = split(cmd, segs, /[;|\n]/)
    for (i = 1; i <= n; i++) {
        seg = segs[i]; nrf = 0; split("", refs)
        nt = split(seg, toks, DELIM "+")
        for (j = 1; j <= nt; j++) { tok = toks[j]; if (tok != "" && match(tolower(tok), PROT)) refs[++nrf] = substr(tok, 1, RSTART + RLENGTH - 1) }
        if (!nrf || index(seg, "pipeline-check")) continue
        s = seg; sub(/^[ \t]*(\$[A-Za-z0-9_]+[ \t]*=[ \t]*|&[ \t]*|\.[ \t]+)?/, "", s)
        split(trim(s), w, /[ \t]+/)
        first = tolower(unquote(w[1])); sub(/.*[\/\\]/, "", first); sub(/\.exe$/, "", first)
        ro = (first in RO) || (first == "git" && (w[2] in GITRO)) || ((first in FILT) && seg !~ /[ \t]-(i|-in-place)([^A-Za-z0-9_]|$)|inplace/) ||
            first == "gauge" || (first == "npx" && w[2] == "gauge")   # chạy/validate spec không sửa spec
        # Ghi qua redirect (> hoặc >>) vào file được bảo vệ thì luôn là ghi, dù lệnh chỉ đọc.
        redirect = 0; rest = seg
        while ((k = index(rest, ">"))) {
            rest = substr(rest, k + 1); s = rest
            sub(/^>+/, "", s); sub(/^[ \t]+/, "", s); sub(/^["'\'']+/, "", s)
            split(s, tk, DELIM); if (tk[1] != "" && match(tolower(tk[1]), PROT)) redirect = 1
        }
        if (ro && !redirect) continue
        for (j = 1; j <= nrf; j++) addr(reason(refs[j]))
    }
}
# Đường dẫn chuẩn: dấu /, bỏ "." và giải "..". Git Bash: "D:\x" → "/d/x" để so được với đường dẫn POSIX.
function normpath(p,   n, a, i, out, k, s) {
    gsub(/\\/, "/", p)
    if (ENVIRON["WINDRIVE"] != "" && p ~ /^[A-Za-z]:/) p = "/" tolower(substr(p, 1, 1)) substr(p, 3)
    n = split(p, a, "/"); k = 0
    for (i = 1; i <= n; i++) {
        if (a[i] == "." || (a[i] == "" && i > 1)) continue
        if (a[i] == ".." && k > 0 && out[k] != "") { k--; continue }
        out[++k] = a[i]
    }
    s = ""; for (i = 1; i <= k; i++) s = s (i > 1 ? "/" : "") out[i]
    return s
}
function reason(raw,   p, name, line, st, r, fz, incur, t, key) {
    raw = unquote(raw)
    p = (raw ~ /^[\/\\]/ || raw ~ /^[A-Za-z]:/) ? raw : cwd "/" raw
    name = tolower(p); sub(/.*[\/\\]/, "", name)
    if (name ~ /\.(spec|cpt)$/) {
        key = normpath(p)
        if (key in FROZEN) return raw ": spec/concept Gauge đã đóng băng cùng acceptance của " FROZEN[key] " (chưa hoàn thành) — cấm sửa. Sửa code/step implementation để scenario PASS; scenario sai/không thể đạt: `pipeline-check restart` rồi bắt đầu lại từ bước 1."
        return ""
    }
    if (name == "freeze.ini") return raw ": freeze.ini chỉ được ghi bởi pipeline-check (freeze / restart / cleanup / verify)."
    if (name ~ /^acceptance-v[0-9]+\.md$/) return raw ": acceptance cũ, đã bị thay khi bắt đầu lại workflow — chỉ lưu trữ, không được sửa. Sửa acceptance.md version hiện tại (khi còn DRAFT)."
    st = ""
    while ((r = (getline line < p)) > 0) if (st == "" && match(line, /\*\*Trạng thái:\*\*[ \t]*[A-Z]+/)) { st = substr(line, RSTART, RLENGTH); sub(/^.*:\*\*[ \t]*/, "", st) }
    close(p)
    if (st != "FROZEN") return ""   # không có file (tạo acceptance.md mới, DRAFT) hoặc chưa FROZEN → cho phép
    fz = p; sub(/[^\/\\]*$/, "", fz); fz = fz "freeze.ini"; incur = 0
    while ((getline line < fz) > 0) {
        t = trim(line)
        if (t ~ /^\[.+\]$/) { incur = (tolower(t) == "[current]"); continue }
        if (incur && t ~ /^done_at[ \t]*=[ \t]*[^ \t]/) { close(fz); return "" }
    }
    close(fz)
    return raw ": acceptance đang FROZEN và feature chưa hoàn thành — cấm sửa. Sửa output để scenario PASS. Nếu scenario sai/không thể đạt: chạy `pipeline-check restart <feature> --reason \"...\"` rồi bắt đầu lại workflow từ bước 1 (skill sj96-work-pipeline)."
}
'

frozen_specs() {  # $1 = thư mục làm việc → "<đường dẫn tuyệt đối>\t<feature>" của spec/concept đóng băng, feature chưa done
    d=$(cd "$1" 2>/dev/null && pwd) || return 0
    # ${d%/}: ở "/" kiểm "/docs/..." — không ghép thành "//docs" (Git Bash hiểu là đường dẫn mạng UNC → chờ vài giây).
    while [ ! -f "${d%/}/docs/pipeline.conf" ]; do [ "$d" = / ] || [ -z "$d" ] && return 0; d=${d%/*}; [ -n "$d" ] || d=/; done
    d=${d%/}
    for fz in "$d"/docs/features/*/freeze.ini; do
        [ -f "$fz" ] || continue
        f=${fz%/freeze.ini}; f=${f##*/}
        ROOT=$d FEAT=$f awk '{ sub(/\r$/, ""); t = $0; sub(/^[ \t]+/, "", t); sub(/[ \t]+$/, "", t) }
            t ~ /^\[.+\]$/ { cur = (t == "[current]"); next }
            cur && t ~ /^done_at[ \t]*=/ { done = 1 }
            cur && t ~ /^spec[ \t]*=/ { v = t; sub(/^spec[ \t]*=[ \t]*/, "", v); sub(/[ \t]+[0-9a-f]+$/, "", v); s[++n] = v }
            END { if (!done) for (i = 1; i <= n; i++) print ENVIRON["ROOT"] "/" s[i] "\t" ENVIRON["FEAT"] }' "$fz"
    done
}

hook() {  # $1 = client
    awk "$JSONFLAT" > "$TMP/flat"
    tool=$(get tool_name | tr 'A-Z' 'a-z')
    cwd=$(get cwd); [ -n "$cwd" ] || cwd=$(get tool_input.working_directory); [ -n "$cwd" ] || cwd=.
    # Git Bash: client gửi đường dẫn Windows; đổi sang dạng POSIX để đọc file và so đường dẫn.
    WINDRIVE=""; if command -v cygpath >/dev/null 2>&1; then WINDRIVE=1; cwd=$(cygpath -u "$cwd" 2>/dev/null || printf '%s' "$cwd"); fi
    # Đường dẫn tuyệt đối để so được với danh sách spec đóng băng (client có thể gửi "." hoặc không gửi cwd).
    cwd=$(cd "$cwd" 2>/dev/null && pwd || printf '%s' "$cwd")
    FROZEN_SPECS=$(frozen_specs "$cwd")
    export WINDRIVE FROZEN_SPECS
    case $tool in
        bash|powershell|shell)
            reasons=$(MODE=shell CWD=$cwd COMMAND=$(get tool_input.command | tr '\001' '\n') awk "$GUARD") ;;
        *)
            if [ "$tool" = apply_patch ]; then   # Codex: nội dung patch nằm trong tool_input.command
                patch=$(get tool_input.command); [ -n "$patch" ] || patch=$(get tool_input.patch)
                targets=$(printf '%s' "$patch" | tr '\001' '\n' | awk '/^\*\*\* (Add File|Update File|Delete File|Move to):/ { sub(/^\*\*\* [^:]*:[ \t]*/, ""); sub(/[ \t\r]+$/, ""); print }')
            else
                targets=$(for k in file_path notebook_path path target_file filePath target; do
                    awk -F '\t' -v p="$(printf '.tool_input\034.%s' "$k")" '$1 == p && $2 == "s" { v = $0; sub(/^[^\t]*\t[^\t]*\t/, "", v); print v }' "$TMP/flat"
                done)
                # Schema lạ: chỉ chuỗi ngắn một dòng mới có thể là đường dẫn.
                [ -n "$targets" ] || targets=$(awk -F '\t' '{ n = split($1, c, "\034") } n == 2 && c[1] == ".tool_input" && $2 == "s" {
                    v = $0; sub(/^[^\t]*\t[^\t]*\t/, "", v); if (length(v) < 300 && index(v, "\001") == 0) print v }' "$TMP/flat")
            fi
            reasons=$(MODE=edit CWD=$cwd TARGETS=$targets awk "$GUARD") ;;
    esac
    if [ -n "$reasons" ]; then
        printf 'BLOCKED by sj96-work-pipeline guard:\n%s\n' "$reasons" >&2
        exit 2
    fi
    [ "$1" = cursor ] && printf '{"permission": "allow"}'   # Cursor coi output rỗng/sai là deny
    exit 0
}

# ---------- cài hook vào cấu hình của từng tool ----------
# Gộp entry vào mảng hook của event: bỏ entry cũ của guard, thêm entry mới (nếu install), giữ nguyên phần còn lại.
JSONHOOK='
BEGIN { SEP = "\034"; FS = "\t"; EV = ".hooks" SEP "." ENVIRON["EVENT"]; H = ".hooks" }
{ n++; LP[n] = $1; LINE[n] = $0 }
END {
    # Phần tử mảng event là của mình (MARK — mặc định guard bản sh/ps1 hoặc bản python cũ) → bỏ cả phần tử.
    for (i = 1; i <= n; i++) if (index(LP[i], EV SEP "#") == 1 && ours(LINE[i])) DROP[elem(LP[i])] = 1
    firstgone = 0
    for (i = 1; i <= n; i++) if (index(LP[i], EV SEP "#") == 1) {
        if (elem(LP[i]) in DROP) { GONE[i] = 1; if (!firstgone) firstgone = i } else KEEP = 1
    }
    if (ENVIRON["MODE"] == "uninstall") {
        for (i = 1; i <= n; i++) {
            if (GONE[i]) { if (i == firstgone && !KEEP) print EV "\ta\t"; continue }   # mảng còn rỗng → "[]"
            print LINE[i]
        }
        exit
    }
    # Chỗ chèn entry mới, theo thứ tự ưu tiên; replace = thay dòng đó (lá rỗng) thay vì chèn sau.
    at = 0; replace = 0
    for (i = 1; i <= n; i++) if (!GONE[i] && index(LP[i], EV SEP) == 1) at = i            # sau phần tử cuối của mảng event
    if (!at) for (i = 1; i <= n; i++) if (LP[i] == EV) { at = i; replace = 1 }             # mảng event rỗng []
    if (!at && firstgone) { at = firstgone; replace = 1 }                                   # mảng chỉ có entry cũ của guard
    if (!at) for (i = 1; i <= n; i++) if (index(LP[i], H SEP) == 1) at = i                  # thêm key event vào cuối hooks
    if (!at) for (i = 1; i <= n; i++) if (LP[i] == H) { at = i; replace = 1 }              # hooks rỗng {}
    if (!at) { at = n; if (n == 1 && LP[1] == "") replace = 1 }                             # thêm hooks vào cuối file / file {}
    ne = split(ENVIRON["ENTRY"], ent, "\n")
    for (i = 1; i <= n; i++) {
        if (i == at && replace) { emit(); continue }
        if (!GONE[i]) print LINE[i]
        if (i == at) emit()
    }
}
function ours(l) { if (ENVIRON["MARK"] != "") return index(l, ENVIRON["MARK"]) > 0; return index(l, "guard-acceptance") || index(l, "guard_acceptance") }
function elem(path,   e) { e = substr(path, length(EV SEP) + 1); sub(SEP ".*", "", e); return e }
function emit(   j) { for (j = 1; j <= ne; j++) if (ent[j] != "") print EV SEP "#99999" ent[j] }
'

install_hooks() {  # $1 = install|uninstall, $2 = targets
    self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
    cmd="sh $(printf '"%s"' "$self")"
    home=${GUARD_HOME:-$HOME}   # GUARD_HOME: chỉ dùng khi test, để không đụng cấu hình thật của user
    for t in $(printf '%s' "$2" | tr ',' ' '); do
        case $t in
            claude) file="$home/.claude/settings.json"; default='{}'; event=PreToolUse
                entry=$(printf '\034.matcher\ts\tEdit|Write|MultiEdit|NotebookEdit|Bash|PowerShell\n\034.hooks\034#0\034.type\ts\tcommand\n\034.hooks\034#0\034.command\ts\t%s --client claude' "$cmd") ;;
            cursor) file="$home/.cursor/hooks.json"; default='{"version": 1, "hooks": {}}'; event=preToolUse
                entry=$(printf '\034.command\ts\t%s --client cursor\n\034.matcher\ts\tShell|Write|Delete' "$cmd") ;;
            codex) file="$home/.codex/hooks.json"; default='{"hooks": {}}'; event=PreToolUse
                entry=$(printf '\034.matcher\ts\tBash|apply_patch\n\034.hooks\034#0\034.type\ts\tcommand\n\034.hooks\034#0\034.command\ts\t%s --client codex' "$cmd") ;;
            *) echo "[$t] bỏ qua: target không hợp lệ"; continue ;;
        esac
        mkdir -p "$(dirname "$file")"
        if [ -f "$file" ]; then [ -f "$file.bak" ] || cp "$file" "$file.bak"; awk "$JSONFLAT" < "$file"; else printf '%s' "$default" | awk "$JSONFLAT"; fi > "$TMP/flat"
        EVENT=$event ENTRY=$entry MODE=$1 awk "$JSONHOOK" "$TMP/flat" | awk "$JSONWRITE" > "$TMP/out.json" && cat "$TMP/out.json" > "$file"
        if [ "$1" = uninstall ]; then echo "[$t] removed  $file"; else echo "[$t] hooked  $file"; fi
    done
}

# ---------- main ----------
# GUARD_LIB=1: chỉ nạp hàm/awk (guard-scope.sh dùng lại bộ đọc JSON), không chạy main.
[ -n "${GUARD_LIB:-}" ] && return 0
mode=""; client=""; targets="claude,cursor,codex"
while [ $# -gt 0 ]; do
    case $1 in
        --install) mode=install ;;
        --uninstall) mode=uninstall ;;
        --client) client=${2:-}; shift ;;
        --targets) targets=${2:-}; shift ;;
    esac
    shift
done
if [ -n "$mode" ]; then install_hooks "$mode" "$targets"
elif [ -n "$client" ]; then hook "$client"
else echo "Dùng: guard-acceptance.sh --client claude|cursor|codex | --install | --uninstall [--targets ...]"; exit 2; fi
