#!/bin/sh
# guard-scope.sh — hook PreToolUse trong frontmatter của từng agent (Claude Code): chặn đọc/sửa ngoài phạm vi của agent.
# Phạm vi lấy từ ../scope.conf (vùng + quyền) và zone.* trong docs/pipeline.conf của project (ghi đè đường dẫn vùng).
# Chỉ có bản sh: hook frontmatter của Claude Code luôn chạy bằng sh (Windows: Git Bash — đã thử với Claude Code 2.1);
# Cursor/Codex không có hook theo agent, phạm vi của chúng nằm trong thân agent do agents-sync sinh.
#
#   sh guard-scope.sh --agent <tên>          đọc JSON tool call từ stdin; exit 2 + lý do ở stderr = chặn
#   sh guard-scope.sh --agent <tên> --explain <đường dẫn>...   in vùng + quyền đọc/sửa của từng đường dẫn (debug)
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
agent=""; explain=0
while [ $# -gt 0 ]; do
    case $1 in
        --agent) agent=${2:-}; shift ;;
        --explain) explain=1; shift; break ;;
        *) echo "Tham số không hợp lệ: $1" >&2; exit 2 ;;
    esac
    shift
done
[ -n "$agent" ] || { echo "Dùng: guard-scope.sh --agent <tên> [--explain <đường dẫn>...]" >&2; exit 2; }
GUARD_LIB=1 . "$HERE/guard-acceptance.sh"   # JSONFLAT, get(), TMP (+ trap dọn TMP)
SCOPE=${GUARD_SCOPE:-$HERE/../scope.conf}
[ -f "$SCOPE" ] || { echo "BLOCKED by agent scope: không tìm thấy $SCOPE" >&2; exit 2; }

# ---------- tách lệnh shell thành sự kiện "<op>\t<đường dẫn>" ----------
# op: w = ghi, r? / l? = có thể là đọc / liệt kê (sh kiểm tồn tại rồi mới tính), r = đọc, x = lệnh cấm.
SHELLEV='
BEGIN {
    DELIM = "[ \t\r\n\"'\''`<>|;&(),]"
    split("rm rmdir mv touch tee truncate unlink ln chmod chown install shred remove-item ri del erase rd move-item mi move rename-item rni ren new-item ni set-content add-content out-file clear-content", a, " "); for (i in a) WCMD[a[i]] = 1
    split("cp copy copy-item cpi xcopy robocopy", a, " "); for (i in a) CPCMD[a[i]] = 1
    split("ls dir gci get-childitem find tree du stat test-path", a, " "); for (i in a) LCMD[a[i]] = 1
    split("python python3 py node perl ruby php pwsh powershell bash sh", a, " "); for (i in a) INTERP[a[i]] = 1
    split("commit push reset checkout clean restore rm mv stash rebase merge apply cherry-pick revert switch am pull", a, " "); for (i in a) GITW[a[i]] = 1
    cmd = ENVIRON["COMMAND"]; gsub(/\|\||&&/, "\n", cmd)
    n = split(cmd, segs, /[;|\n]/)
    for (i = 1; i <= n; i++) seg(segs[i])
}
function trim(s) { sub(/^[ \t\r\n]+/, "", s); sub(/[ \t\r\n]+$/, "", s); return s }
function unq(s) { gsub(/^["'\'']+|["'\'']+$/, "", s); return s }
function out(op, p) { if (p != "" && p !~ /^\$/ && p != "-") print op "\t" p }
function seg(s,   low, w, nw, first, t, nt, j, tok, rest, k, x, last, cls) {
    s = trim(s); if (s == "") return
    sub(/^(\$[A-Za-z0-9_]+[ \t]*=[ \t]*|&[ \t]*|\.[ \t]+)/, "", s)
    while (s ~ /^[A-Za-z_][A-Za-z0-9_]*=[^ \t]*[ \t]+/) sub(/^[A-Za-z_][A-Za-z0-9_]*=[^ \t]*[ \t]+/, "", s)
    low = tolower(s)
    if (index(low, "pipeline-check")) {
        if (match(low, /pipeline-check[^ \t]*[ \t]+(freeze|restart|cleanup)([ \t]|$)/)) { x = trim(substr(low, RSTART, RLENGTH)); sub(/^.*[ \t]+/, "", x); out("x", "pipeline-check " x) }
        # fix = format/sửa import trên toàn project → chỉ agent được sửa code hoặc automation.
        if (match(low, /pipeline-check[^ \t]*[ \t]+fix([ \t]|$)/)) out("f", "pipeline-check fix")
        return
    }
    if (index(low, "agents-sync")) return
    nw = split(s, w, /[ \t]+/)
    first = tolower(unq(w[1])); sub(/.*[\/\\]/, "", first); sub(/\.exe$/, "", first)
    if (first == "gauge" || (first == "npx" && tolower(w[2]) == "gauge")) return
    if (first == "git") { if (tolower(w[2]) in GITW) out("x", "git " tolower(w[2])); }
    # Redirect > / >> (bỏ 2>&1, >/dev/null, >$null, > nul)
    rest = s
    while ((k = index(rest, ">"))) {
        x = substr(rest, k + 1); rest = x
        if (substr(x, 1, 1) == "&") continue
        sub(/^>+/, "", x); sub(/^[ \t]+/, "", x); split(x, t, DELIM)
        if (t[1] == "" && match(x, /^["'\''][^"'\'']+["'\'']/)) t[1] = substr(x, 2, RLENGTH - 2)
        if (t[1] != "" && tolower(t[1]) !~ /^(\/dev\/null|nul|\$null)$/) out("w", t[1])
    }
    # Phân loại lệnh
    cls = "r"
    if (first in WCMD) cls = "w"
    else if (first in CPCMD) cls = "cp"
    else if (first == "mkdir" || first == "md") return
    else if ((first == "sed" || first == "perl") && s ~ /[ \t]-(i|pi|-in-place)([^A-Za-z0-9_]|$)/) cls = "w?"
    else if (low ~ /(^|[ \t])--(fix|write)([ \t=]|$)/) cls = "w?"
    else if ((first in INTERP) && low ~ /[ \t]-(c|e|command)[ \t]/ && low ~ /write|set-content|add-content|out-file|remove-item|unlink|rmtree|rename|copyfile|move|\.save\(/) cls = "w?"
    else if (first in LCMD) cls = "l"
    # Token đường dẫn: bỏ lệnh, option (-x, --x, -Path) và phần trước dấu = của --opt=value
    nt = split(s, t, DELIM "+"); last = ""; j0 = 0
    for (j = 1; j <= nt; j++) {
        tok = t[j]; if (tok == "") continue
        if (!j0) { j0 = 1; continue }   # chính lệnh
        if (first == "git" && tok == w[2]) continue
        if (tok ~ /^-/) { if (tok ~ /=/) { sub(/^[^=]*=/, "", tok) } else continue }
        if (tok == "" || tok ~ /^[0-9]+$/ || tok ~ /^[a-z]+:\/\//) continue
        if (cls == "w") out("w", tok)
        else if (cls == "w?") out("w?", tok)
        else if (cls == "cp") { if (last != "") out("r?", last); last = tok }
        else if (cls == "l") out("l?", tok)
        else out("r?", tok)
    }
    if (cls == "cp" && last != "") out("w", last)
}
'

# ---------- quyết định ----------
DECIDE='
BEGIN {
    FS = "\t"; agent = ENVIRON["AGENT"]; cwd = norm(ENVIRON["CWD"])
    # Gốc project ở cả dạng POSIX lẫn dạng ổ đĩa (Git Bash: /tmp/x và C:/Users/.../Temp/x là cùng một thư mục).
    nroot = split(ENVIRON["ROOTS"], rs, "\n"); for (i = 1; i <= nroot; i++) ROOTS[i] = lower(norm(rs[i]))
    loadconf(ENVIRON["SCOPE"], 1)
    if (ENVIRON["PCONF"] != "") loadconf(ENVIRON["PCONF"], 0)
    if (!(("agent." agent ".read") in CONF)) { print "agent '\''" agent "'\'' không có trong scope.conf — chặn mọi thao tác"; NOAGENT = 1 }
    nr = split(CONF["agent." agent ".read"], a, /[ \t]*,[ \t]*/); for (i = 1; i <= nr; i++) if (a[i] != "") READ[trim(a[i])] = 1
    nw = split(CONF["agent." agent ".write"], a, /[ \t]*,[ \t]*/); for (i = 1; i <= nw; i++) if (a[i] != "") WRITE[trim(a[i])] = 1
    # Vùng theo thứ tự trong scope.conf; pattern: scope.conf hoặc pipeline.conf (ghi đè)
    for (z = 1; z <= NZ; z++) {
        np = split(PAT[ZN[z]], a, /[ \t]*,[ \t]*/); RN[z] = 0
        for (i = 1; i <= np; i++) {
            g = trim(a[i]); if (g == "") continue
            if (g == "@frozen") { for (f = 1; f <= NFROZEN; f++) RX[z, ++RN[z]] = g2r(FROZEN[f]); continue }
            RX[z, ++RN[z]] = g2r(g)
        }
    }
    if (ENVIRON["APPROVED"] != "") while ((getline l < ENVIRON["APPROVED"]) > 0) { l = trim(l); sub(/\r$/, "", l); if (l != "" && l !~ /^#/) APPR[lower(norm(l))] = 1 }
    ntmp = split(ENVIRON["TMPDIRS"], tm, "\n"); for (i = 1; i <= ntmp; i++) if (tm[i] != "") TMPD[lower(norm(tm[i]))] = 1
    if (ENVIRON["MODE"] == "explain") { split(ENVIRON["PATHS"], ps, "\n"); for (i in ps) if (ps[i] != "") explain(ps[i]); exit }
}
NOAGENT { exit }
{ check($1, $2) }
function trim(s) { sub(/^[ \t\r]+/, "", s); sub(/[ \t\r]+$/, "", s); return s }
function lower(s) { return tolower(s) }
function loadconf(path, base,   l, k, key, v) {
    while ((getline l < path) > 0) {
        sub(/\r$/, "", l); l = trim(l); if (l == "" || l ~ /^#/) continue
        k = index(l, "="); if (k < 2) continue
        key = trim(substr(l, 1, k - 1)); v = trim(substr(l, k + 1))
        if (key == "frozen" && !base) { FROZEN[++NFROZEN] = v; continue }
        if (key ~ /^zone\./) {
            key = substr(key, 6)
            if (base) { if (!(key in PAT)) ZN[++NZ] = key; PAT[key] = v }
            else if (key in PAT) PAT[key] = v
            continue
        }
        if (base) CONF[key] = v
    }
    close(path)
}
function norm(p,   n, a, i, o, k, s, lead) {
    gsub(/\\/, "/", p)
    if (p ~ /^[A-Za-z]:/) p = "/" tolower(substr(p, 1, 1)) substr(p, 3)
    lead = (substr(p, 1, 1) == "/") ? "/" : ""
    n = split(p, a, "/"); k = 0
    for (i = 1; i <= n; i++) {
        if (a[i] == "" || a[i] == ".") continue
        if (a[i] == ".." && k > 0 && o[k] != "..") { k--; continue }
        o[++k] = a[i]
    }
    s = lead; for (i = 1; i <= k; i++) s = s (i > 1 ? "/" : "") o[i]
    return s
}
function g2r(g,   r, i, c, n) {
    g = tolower(g); r = ""; n = length(g); i = 1
    while (i <= n) {
        c = substr(g, i, 1)
        if (c == "*" && substr(g, i + 1, 1) == "*") {
            if (substr(g, i + 2, 1) == "/") { r = r "(.*/)?"; i += 3 } else { r = r ".*"; i += 2 }
            continue
        }
        if (c == "*") r = r "[^/]*"
        else if (c == "?") r = r "[^/]"
        else if (index(".+()^$|{}[]\\", c)) r = r "[" (c == "\\" ? "\\\\" : c == "^" ? "\\^" : c == "]" ? "\\]" : c) "]"
        else r = r c
        i++
    }
    return "^" r "$"
}
function zoneof(rel,   z, i) {
    for (z = 1; z <= NZ; z++) for (i = 1; i <= RN[z]; i++) if (rel ~ RX[z, i]) return ZN[z]
    return "code"
}
function secretname(abs,   b, i, z) {
    b = abs; sub(/.*\//, "", b)
    for (z = 1; z <= NZ; z++) if (ZN[z] == "secret") for (i = 1; i <= RN[z]; i++) if (b ~ RX[z, i] || abs ~ RX[z, i]) return 1
    return 0
}
function istmp(low,   d) {
    if (low ~ /^\/tmp\// || low ~ /\/appdata\/local\/temp\//) return 1
    for (d in TMPD) if (index(low, d "/") == 1) return 1
    return 0
}
function canread(z) { return (("*" in READ) && z != "secret") || (z in READ) }
function canwrite(z, rel) {
    if (z in WRITE) return 1
    if (("@approved" in WRITE) && (rel in APPR) && z != "secret" && z != "locked" && z != "core" && z != "approval") return 1
    return 0
}
function block(msg) { if (!(msg in SEEN)) { SEEN[msg] = 1; print msg } }
function relof(low,   i) {  # → đường dẫn tương đối gốc project; "" = chính gốc; "\001" = ngoài project
    for (i = 1; i <= nroot; i++) {
        if (ROOTS[i] == "") continue
        if (low == ROOTS[i]) return ""
        if (index(low, ROOTS[i] "/") == 1) return substr(low, length(ROOTS[i]) + 2)
    }
    return "\001"
}
function check(op, p,   abs, low, rel, z, target, dir) {
    if (op == "x") { block(p ": chỉ điều phối viên (session chính) được chạy — trả về điều phối viên nếu cần."); return }
    if (op == "f") { if (!canwrite("code", "") && !canwrite("automation", "")) block(p ": " agent " không được sửa `code`/`automation` — chỉ chạy `pipeline-check lint`; còn lỗi format/import → trả về điều phối viên để implementer chạy fix."); return }
    dir = (op == "d" || op == "wd")
    abs = (p ~ /^[\/\\]/ || p ~ /^[A-Za-z]:/) ? norm(p) : norm(cwd "/" p); low = lower(abs)
    rel = relof(low)
    if (rel == "\001") {
        if ((op == "w" || op == "wd") && !istmp(low)) block(p ": ngoài project — " agent " chỉ được ghi trong project (theo phạm vi) hoặc thư mục tạm.")
        else if ((op == "r" || op == "d") && secretname(low)) block(p ": file bí mật — không agent nào được đọc.")
        return
    }
    if (op == "l") return
    target = dir ? (rel == "" ? "__dir__" : rel "/__dir__") : rel
    z = zoneof(target)
    if (op == "r" || op == "d") {
        if (!canread(z)) block(p ": vùng `" z "` — " agent " chỉ được đọc: " (("*" in READ) ? "mọi vùng trừ secret" : CONF["agent." agent ".read"]) ". Cần thông tin ở vùng này → trả về điều phối viên.")
        return
    }
    if (!canwrite(z, rel)) block(p ": vùng `" z "` — " agent " chỉ được sửa: " CONF["agent." agent ".write"] ". Cần sửa ở vùng này → dừng, trả về điều phối viên (file nào, vì sao).")
}
function explain(p,   abs, low, rel, z) {
    abs = (p ~ /^[\/\\]/ || p ~ /^[A-Za-z]:/) ? norm(p) : norm(cwd "/" p); low = lower(abs)
    rel = relof(low)
    if (rel == "\001") { print p "\t(ngoài project)"; return }
    z = zoneof(rel == "" ? "__dir__" : rel)
    print p "\t" z "\tđọc=" (canread(z) ? "có" : "không") "\tsửa=" (canwrite(z, rel) ? "có" : "không")
}
'

# ---------- chuẩn bị ngữ cảnh ----------
# Hook chạy trước MỌI lệnh gọi tool của agent → hạn chế tạo tiến trình (Git Bash trên Windows: ~30–50 ms mỗi tiến trình).
WINDRIVE=""; command -v cygpath >/dev/null 2>&1 && WINDRIVE=1

context() {  # $1 = cwd
    cwd=$1
    case $cwd in [A-Za-z]:*|*\\*) [ -n "$WINDRIVE" ] && cwd=$(cygpath -u "$cwd" 2>/dev/null || printf '%s' "$cwd") ;; esac
    case $cwd in /*) ;; *) cwd=$(cd "$cwd" 2>/dev/null && pwd || printf '%s' "$cwd") ;; esac
    root=$cwd; d=$cwd
    while [ -n "$d" ] && [ "$d" != / ]; do [ -f "$d/docs/pipeline.conf" ] && { root=$d; break; }; d=${d%/*}; done
    pconf=""; [ -f "$root/docs/pipeline.conf" ] && pconf="$root/docs/pipeline.conf"
    approved=""   # file duyệt xoá mới nhất (glob của shell đã sắp theo tên = theo ngày)
    for a in "$root"/docs/housekeeping/*-approved.txt; do [ -f "$a" ] && approved=$a; done
    # Thư mục tạm: awk tự chuẩn hoá cả dạng C:\... lẫn /tmp → không cần cygpath.
    tmpdirs="${TMPDIR:-}
${TEMP:-}
${TMP:-}"
    # Git Bash gắn /tmp vào ...\AppData\Local\Temp: gốc project ở đó cần thêm dạng ổ đĩa để so đường dẫn kiểu C:/...
    ROOTS=$root
    case $root in /tmp*) [ -n "$WINDRIVE" ] && ROOTS="$root
$(cygpath -m "$root" 2>/dev/null)" ;; esac
    AGENT=$agent; CWD=$cwd; PCONF=$pconf; APPROVED=$approved; TMPDIRS=$tmpdirs
    export AGENT ROOTS CWD SCOPE PCONF APPROVED TMPDIRS
}

if [ "$explain" = 1 ]; then
    context "$(pwd)"
    PATHS=$(printf '%s\n' "$@") MODE=explain awk "$DECIDE" < /dev/null
    exit 0
fi

# Một lượt awk lấy mọi field cần dùng từ JSON đã làm phẳng → mỗi field một file trong $TMP.
awk "$JSONFLAT" | D=$TMP awk -F '\t' '
    BEGIN { split("tool_name cwd tool_input\034.file_path tool_input\034.path tool_input\034.notebook_path tool_input\034.command tool_input\034.working_directory", k, " ")
            split("tool cwd fp path nb cmd wd", n, " "); for (i in k) K["." k[i]] = n[i] }
    ($1 in K) && $2 == "s" { v = $0; sub(/^[^\t]*\t[^\t]*\t/, "", v); gsub(/\001/, "\n", v); if (K[$1] == "tool") v = tolower(v)
                             f = ENVIRON["D"] "/x." K[$1]; printf "%s", v > f; close(f) }'
val() { [ -f "$TMP/x.$1" ] && cat "$TMP/x.$1"; }
tool=""; [ -f "$TMP/x.tool" ] && read -r tool < "$TMP/x.tool"
c=""; [ -f "$TMP/x.cwd" ] && read -r c < "$TMP/x.cwd"
[ -n "$c" ] || { [ -f "$TMP/x.wd" ] && read -r c < "$TMP/x.wd"; }
[ -n "$c" ] || c=.
context "$c"

resolve() {  # "<op>\t<p>" có dấu ? → kiểm tồn tại; w → wd nếu là thư mục
    while IFS="$(printf '\t')" read -r op p; do
        q=$p
        case $q in *\\*) q=$(printf '%s' "$q" | tr '\\' '/') ;; esac
        case $q in /*) ;; [A-Za-z]:*) [ -n "$WINDRIVE" ] && q=$(cygpath -u "$q" 2>/dev/null || printf '%s' "$q") ;; *) q="$cwd/$q" ;; esac
        case $op in
            'r?'|'l?')
                case $p in *'*'*|*'?'*) printf 'r\t%s\n' "$p"; continue ;; esac
                if [ -d "$q" ]; then if [ "$op" = 'l?' ]; then printf 'l\t%s\n' "$p"; else printf 'd\t%s\n' "$p"; fi
                elif [ -e "$q" ]; then printf 'r\t%s\n' "$p"; fi ;;
            'w?') if [ -d "$q" ]; then printf 'wd\t%s\n' "$p"; elif [ -e "$q" ]; then printf 'w\t%s\n' "$p"; fi ;;
            w) if [ -d "$q" ]; then printf 'wd\t%s\n' "$p"; else printf 'w\t%s\n' "$p"; fi ;;
            *) printf '%s\t%s\n' "$op" "$p" ;;
        esac
    done
}

case $tool in
    read) printf 'r\t%s\n' "$(val fp)" ;;
    grep) p=$(val path); [ -n "$p" ] || p=.; printf 'r?\t%s\n' "$p" | resolve ;;
    edit|write|multiedit) printf 'w\t%s\n' "$(val fp)" ;;
    notebookedit) printf 'w\t%s\n' "$(val nb)" ;;
    bash|powershell) COMMAND=$(val cmd) awk "$SHELLEV" | resolve ;;
    *) : ;;
esac > "$TMP/events"

reasons=$(awk "$DECIDE" "$TMP/events")
if [ -n "$reasons" ]; then
    printf 'BLOCKED by agent scope (%s, sj96-work-pipeline/scope.conf):\n%s\n' "$agent" "$reasons" >&2
    exit 2
fi
exit 0
