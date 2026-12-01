#!/bin/sh
# guard-scope.sh — hook PreToolUse trong frontmatter của từng agent (Claude Code): chặn đọc/sửa ngoài phạm vi của agent.
# Phạm vi lấy từ ../scope.conf (vùng + quyền) và zone.* trong docs/pipeline.conf của project (ghi đè đường dẫn vùng).
# Chỉ có bản sh: hook frontmatter của Claude Code luôn chạy bằng sh (Windows: Git Bash — đã thử với Claude Code 2.1);
# Cursor/Codex không có hook theo agent, phạm vi của chúng nằm trong thân agent do agents-sync sinh.
#
#   sh guard-scope.sh --agent <tên>          đọc JSON tool call từ stdin; exit 2 + lý do ở stderr = chặn
#   sh guard-scope.sh --agent <tên> --explain <đường dẫn>...   in vùng + quyền đọc/sửa của từng đường dẫn (debug)
#
# Lệnh shell được tách theo ngữ pháp shell (SHLEX của guard-acceptance.sh): ngoặc, comment, TAB, heredoc, redirect,
# cd trong chuỗi lệnh, $(...)/backtick, sh -c/bash -c/powershell -Command/eval, xargs, find -exec/-delete, glob (khai
# triển theo file thật), biến trong đường dẫn, thao tác cả thư mục (mọi file bên trong phải thuộc vùng được sửa).
# Hạn chế (không phân tích): nội dung script được chạy (`node x.js`, `python x.py`, `sh x.sh`) — kể cả script vừa ghi
# rồi chạy; mã python -c/node -e chỉ được dò tên đường dẫn trong chuỗi mã; đường dẫn có biến chỉ được xét theo phần
# tĩnh (thư mục trước biến); -EncodedCommand của PowerShell.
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
GUARD_LIB=1 . "$HERE/guard-acceptance.sh"   # JSONFLAT, SHLEX, get(), TMP (+ trap dọn TMP); awk chạy với LC_ALL=C
SCOPE=${GUARD_SCOPE:-$HERE/../scope.conf}
[ -f "$SCOPE" ] || { echo "BLOCKED by agent scope: không tìm thấy $SCOPE" >&2; exit 2; }

# ---------- tách lệnh shell thành sự kiện "<op>\t<đường dẫn>[\t<từ gốc>]" ----------
# op: w = ghi, w? = có thể ghi (sh kiểm tồn tại), r? / l? = có thể là đọc / liệt kê, wv = ghi vào đường dẫn có biến
# (đường dẫn = thư mục tĩnh trước biến), x = lệnh cấm, f = pipeline-check fix.
SHELLEV='
BEGIN {
    shlexinit()
    split("rm rmdir mv touch tee truncate unlink ln chmod chown install shred remove-item ri del erase rd move-item mi move rename-item rni ren new-item ni set-content sc add-content ac out-file clear-content clc", a, " "); for (i in a) WCMD[a[i]] = 1
    split("cp copy copy-item cpi xcopy robocopy rsync", a, " "); for (i in a) CPCMD[a[i]] = 1
    split("ls dir gci get-childitem find tree du stat test-path", a, " "); for (i in a) LCMD[a[i]] = 1
    split("python python3 py node perl ruby php deno bun", a, " "); for (i in a) INTERP[a[i]] = 1
    split("grep egrep fgrep rg", a, " "); for (i in a) GREP[a[i]] = 1
    split("-A -B -C -m -e -f -g -t -T -j -M -d -D --glob --iglob --type --type-not --regexp --file --max-count --context --after-context --before-context --max-depth", a, " "); for (i in a) GREPV[a[i]] = 1
    split("commit push reset checkout clean restore rm mv stash rebase merge apply cherry-pick revert switch am pull", a, " "); for (i in a) GITW[a[i]] = 1
    PIECE = "[ \t\r\n\"\047`<>|;&(),=]+"
    BASE = ENVIRON["CWD"]
    lexq(ENVIRON["COMMAND"], ENVIRON["FLAVOR"], 0); lexdrain()
    for (c = 1; c <= NC; c++) seg(c)
}
function out(op, p, raw) {
    if (CWG != BASE && p !~ /^[\/\\]/ && p !~ /^[A-Za-z]:/) p = CWG "/" p   # sau cd trong cùng chuỗi lệnh
    print op "\t" p (raw != "" ? "\t" raw : "")
}
function pth(op, w, isvar,   p, pre, lit) {
    if (w == "" || w == "-" || w ~ /^[0-9]+$/ || w ~ /^[A-Za-z][A-Za-z0-9+.-]*:\/\//) return
    if (!isvar) { out(op, w); return }
    if (op != "w" && op != "w?") return
    # Đường dẫn có biến: xét thư mục tĩnh trước biến; biến đứng đầu → thư mục làm việc (bỏ qua nếu là thư mục gốc lúc gọi).
    p = w; gsub(/\\/, "/", p); pre = substr(p, 1, index(p, "$") - 1); lit = pre; sub(/[^\/]*$/, "", lit)
    if (lit == "") { if (CWG == BASE) return; lit = "." }
    else if (lit != "/") sub(/\/$/, "", lit)
    out("wv", lit, w)
}
function pcev(c, from, any,   j, w) {  # lệnh con của pipeline-check: freeze/restart/cleanup cấm, fix theo quyền
    for (j = from; j <= NWD[c]; j++) {
        w = tolower(WV[c, j]); if (w ~ /^-/) continue
        if (w ~ /^(freeze|restart|cleanup)$/) out("x", "pipeline-check " w)
        else if (w == "fix") out("f", "pipeline-check fix")
        if (!any) return
    }
}
function scls(c, k, name,   j, w) {
    if (name in WCMD) return "w"
    if (name in CPCMD) return "cp"
    if (name == "mkdir" || name == "md") return ""
    if (name == "dd") return "dd"
    if (name == "sed" && sedw(c, k)) return "w?"
    if (name == "perl") for (j = k + 1; j <= NWD[c]; j++) if (WV[c, j] ~ /^-[A-Za-z]*i/) return "w?"
    if ((name == "awk" || name == "gawk") && awkw(c, k)) return "w?"
    if (name == "sort" && sortw(c, k)) return "sort"
    if (name == "uniq" && uniqw(c, k)) return "uniq"
    for (j = k; j <= NWD[c]; j++) {
        w = tolower(WV[c, j])
        if (j > k && w ~ /^--(fix|write)(=|$)/) return "w?"
        if (w ~ /^\[(system\.)?io\.(file|directory)\]::/) { NETJ = j; return "net" }
    }
    if (name in INTERP) for (j = k + 1; j <= NWD[c]; j++) if (WV[c, j] ~ /^-(c|e|r|p|-eval|[A-Za-z]*e)$/) return "code"
    if (name in LCMD) return "l"
    if (name in GREP) return "grep"
    return "r"
}
function seg(c,   g, k, name, x, j, w, cls, dj, sc, n, pc, i, m, np, pat, rec, nop) {
    g = CGRP[c]; if (!(g in GCUR)) GCUR[g] = GORIG[g] ? CWDOF[GORIG[g]] : BASE
    CWG = GCUR[g]; CWDOF[c] = CWG
    # Redirect: > >> ghi, < đọc (bỏ /dev/null, nul, $null; 2>&1 đã bỏ khi tách)
    for (j = 1; j <= NRD[c]; j++) {
        w = RDV[c, j]; if (tolower(w) ~ /^(\/dev\/null|nul|\$null)$/) continue
        pth(RDO[c, j] == "w" ? "w" : "r?", w, RDVAR[c, j])
    }
    k = cmdword(c); if (!k) return
    if (WVAR[c, k]) { pcev(c, k + 1, 1); for (j = k + 1; j <= NWD[c]; j++) if (WV[c, j] !~ /^-/) pth("w?", WV[c, j], WVAR[c, j]); return }
    name = bname(WV[c, k])
    if (name == "npx") { k = npxskip(c, k); if (!k) return; name = pkgname(WV[c, k]) }
    x = pcscript(c, k)
    if (x > 0) { if (bname(WV[c, x]) ~ /^pipeline-check/) pcev(c, x + 1, 0); return }
    if (x < 0) { pcev(c, k + 1, 1); return }   # script là biến: lệnh con cấm ở bất kỳ đâu → chặn
    if (wrapcode(c, k, name)) { lexq(WRT, WRF, c); lexdrain(); return }
    if (name in CDCMD) {
        for (j = k + 1; j <= NWD[c]; j++) if (WV[c, j] !~ /^-./) break
        if (j <= NWD[c] && !WVAR[c, j] && WV[c, j] != "-") { w = WV[c, j]; GCUR[g] = (w ~ /^[\/\\]/ || w ~ /^[A-Za-z]:/) ? w : CWG "/" w }
        return
    }
    if (name == "gauge") return   # chạy/validate spec (redirect đã xét ở trên)
    if (name == "git") {
        j = gitsub(c, k); sc = tolower(WV[c, j]); if (sc in GITW) out("x", "git " sc)
        for (i = j + 1; i <= NWD[c]; i++) if (WV[c, i] !~ /^-/) pth("r?", WV[c, i], WVAR[c, i])
        return
    }
    if (name == "xargs" || name == "find") {   # lệnh ghi qua xargs/find: mọi đường dẫn trong cả chuỗi là đích
        m = 0; cls = ""
        if (name == "xargs") { for (j = k + 1; j <= NWD[c] && WV[c, j] ~ /^-/; j++) if (WV[c, j] ~ /^-[ILnPsdEa]$/) j++; if (j <= NWD[c]) m = j }
        else for (j = k + 1; j <= NWD[c]; j++) { if (WV[c, j] == "-delete") cls = "w"; if (WV[c, j] ~ /^-(exec|execdir|ok|okdir)$/) { m = j + 1; break } }
        if (m && m <= NWD[c]) { x = scls(c, m, bname(WV[c, m])); if (x != "r" && x != "l" && x != "grep" && x != "") cls = "w" }
        if (cls == "") { if (m) k = m; else { for (j = k + 1; j <= NWD[c]; j++) if (WV[c, j] !~ /^-/) pth("l?", WV[c, j], WVAR[c, j]); return } }
        else {
            for (i = 1; i <= NC; i++) for (j = 1; j <= NWD[i]; j++) { w = WV[i, j]; if (w ~ /^-/) continue; if (index(w, "{}")) { gsub(/\{\}/, "$", w); pth("w", w, 1) } else pth("w?", w, WVAR[i, j]) }
            pth("w", "$", 1)
            return
        }
        name = bname(WV[c, k])
    }
    cls = scls(c, k, name)
    if (cls == "") return
    if (cls == "cp") dj = cpdest(c, k, name)
    if (cls == "net") {   # [IO.File]::WriteAllText(đường dẫn, nội dung): chỉ các đối số đường dẫn đầu
        m = tolower(WV[c, NETJ]); sub(/^.*::/, "", m)
        np = (m ~ /^(copy|move|replace)/) ? 2 : 1; if (m ~ /^replace/) np = 3
        i = 1
        for (j = NETJ + 1; j <= NWD[c] && i <= np; j++) {
            if (WV[c, j] ~ /^-/) continue
            pth((m ~ /^(write|append|delete|move|copy|create|replace|open|set|encrypt|decrypt)/ && !(m ~ /^copy/ && i == 1)) ? "w" : "r?", WV[c, j], WVAR[c, j]); i++
        }
        return
    }
    if (cls == "code") {   # python -c/node -e: chuỗi mã → tên đường dẫn trong mã (có / hoặc \ → ghi, có đuôi → nếu tồn tại)
        for (j = k + 1; j <= NWD[c]; j++) {
            w = WV[c, j]
            if (w ~ /^-(c|e|r|p|-eval|[A-Za-z]*e)$/ && j < NWD[c]) {
                j++; n = split(WV[c, j], pc, PIECE)
                for (i = 1; i <= n; i++) if (pc[i] ~ /[\/\\]/) pth("w", pc[i], 0); else if (pc[i] ~ /\.[A-Za-z0-9]+$/) pth("w?", pc[i], 0)
                continue
            }
            if (w !~ /^-/) pth("r?", w, WVAR[c, j])
        }
        return
    }
    if (cls == "grep") {   # bỏ mẫu tìm; không có đường dẫn mà tìm đệ quy (rg, grep -r) → đọc cả thư mục làm việc
        pat = 0; rec = (name == "rg"); nop = 0
        for (j = k + 1; j <= NWD[c]; j++) {
            w = WV[c, j]
            if (w in GREPV) { if (w ~ /^-(e|f)$|^--(regexp|file)$/) pat = 1; j++; continue }
            if (w ~ /^--(regexp|file)=/) { pat = 1; continue }
            if (w ~ /^--recursive$|^--dereference-recursive$/ || w ~ /^-[A-Za-z]*[rR]/ && w !~ /^--/) rec = 1
            if (w ~ /^-./) continue
            if (!pat) { pat = 1; continue }
            nop++; pth("r?", w, WVAR[c, j])
        }
        if (!nop && rec) pth("r?", ".", 0)
        return
    }
    for (j = k + 1; j <= NWD[c]; j++) {
        w = WV[c, j]
        if (w ~ /^-./) { if (cls == "sort" && w ~ /^-o./) { pth("w", substr(w, 3), WVAR[c, j]); continue }
                         if (cls == "sort" && w ~ /^(-o|--output)$/) { j++; pth("w", WV[c, j], WVAR[c, j]); continue }
                         if (!index(w, "=")) continue; x = substr(w, 1, index(w, "=") - 1); w = substr(w, index(w, "=") + 1)
                         if (cls == "sort" && x == "--output") { pth("w", w, WVAR[c, j]); continue } }
        # sed: lệnh w <file> trong script → file đó bị ghi
        if (name == "sed" && sedscriptw(w) && match(w, /[wW][ \t]+[^;}\n]+/)) { x = substr(w, RSTART + 1, RLENGTH - 1); sub(/^[ \t]+/, "", x); pth("w", x, 0); continue }
        if (cls == "dd") { if (w ~ /^of=/) pth("w", substr(w, 4), WVAR[c, j]); else if (w ~ /^if=/) pth("r?", substr(w, 4), WVAR[c, j]); continue }
        if (cls == "uniq") { nop++; pth(nop == 2 ? "w" : "r?", w, WVAR[c, j]); continue }
        if (cls == "cp") { pth(j == dj ? "w" : "r?", w, WVAR[c, j]); continue }
        pth(cls == "w" ? "w" : cls == "w?" ? "w?" : cls == "l" ? "l?" : "r?", w, WVAR[c, j])
    }
}
'

# ---------- quyết định ----------
DECIDE='
BEGIN {
    FS = "\t"; agent = ENVIRON["AGENT"]; cwd = norm(ENVIRON["CWD"]); SQ = "\047"
    # Gốc project ở cả dạng POSIX lẫn dạng ổ đĩa (Git Bash: /tmp/x và C:/Users/.../Temp/x là cùng một thư mục).
    nroot = split(ENVIRON["ROOTS"], rs, "\n"); for (i = 1; i <= nroot; i++) ROOTS[i] = lower(norm(rs[i]))
    loadconf(ENVIRON["SCOPE"], 1)
    if (ENVIRON["PCONF"] != "") loadconf(ENVIRON["PCONF"], 0)
    if (!(("agent." agent ".read") in CONF)) { print "agent '\''" agent "'\'' không có trong scope.conf — chặn mọi thao tác"; NOAGENT = 1 }
    nr = split(CONF["agent." agent ".read"], a, /[ \t]*,[ \t]*/); for (i = 1; i <= nr; i++) if (a[i] != "") READ[trim(a[i])] = 1
    nw = split(CONF["agent." agent ".write"], a, /[ \t]*,[ \t]*/); for (i = 1; i <= nw; i++) if (a[i] != "") WRITE[trim(a[i])] = 1
    # Vùng theo thứ tự trong scope.conf; pattern: scope.conf hoặc pipeline.conf (ghi đè)
    for (z = 1; z <= NZ; z++) {
        ZI[ZN[z]] = z
        np = split(PAT[ZN[z]], a, /[ \t]*,[ \t]*/); RN[z] = 0
        for (i = 1; i <= np; i++) {
            g = trim(a[i]); if (g == "") continue
            if (g == "@frozen") { for (f = 1; f <= NFROZEN; f++) { RX[z, ++RN[z]] = g2r(FROZEN[f]); RG[z, RN[z]] = tolower(FROZEN[f]) }; continue }
            RX[z, ++RN[z]] = g2r(g); RG[z, RN[z]] = tolower(g)
        }
    }
    ZI["code"] = NZ + 1
    if (ENVIRON["APPROVED"] != "") while ((getline l < ENVIRON["APPROVED"]) > 0) { l = trim(l); sub(/\r$/, "", l); if (l != "" && l !~ /^#/) APPR[lower(norm(l))] = 1 }
    ntmp = split(ENVIRON["TMPDIRS"], tm, "\n"); for (i = 1; i <= ntmp; i++) if (tm[i] != "") TMPD[lower(norm(tm[i]))] = 1
    if (ENVIRON["MODE"] == "explain") { split(ENVIRON["PATHS"], ps, "\n"); for (i in ps) if (ps[i] != "") explain(ps[i]); exit }
}
NOAGENT { exit }
{ check($1, $2, $3) }
function trim(s) { sub(/^[ \t\r]+/, "", s); sub(/[ \t\r]+$/, "", s); return s }
function lower(s) { return tolower(s) }
function shq(s,   n, a, i, o) { n = split(s, a, SQ); o = a[1]; for (i = 2; i <= n; i++) o = o SQ "\\" SQ SQ a[i]; return SQ o SQ }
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
    gsub(/\\/, "/", p); sub(/::?\$[Dd][Aa][Tt][Aa]$/, "", p)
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
function gunder(g, rel,   m, k, gs, rs, i) {  # glob vùng g có thể khớp file nằm dưới thư mục rel
    if (rel == "") return 1
    m = split(g, gs, "/"); k = split(rel, rs, "/")
    for (i = 1; i <= k; i++) { if (i > m) return 0; if (gs[i] == "**") return 1; if (rs[i] !~ g2r(gs[i])) return 0 }
    return 1
}
# Ghi/xoá cả thư mục: vùng đầu tiên (theo thứ tự scope.conf) không được sửa mà có file nằm trong thư mục. Duyệt file
# thật (tối đa 5000); thư mục lớn hơn → thêm điều kiện theo glob vùng (glob **/tên: tìm tên đó trong thư mục).
function dirscan(abs, rel,   cmd, l, n, z, best, fr, i, names) {
    cmd = "find " shq(abs) " -type f 2>/dev/null | head -n 5001"; n = 0; best = ""
    while ((cmd | getline l) > 0) {
        if (++n > 5000) break
        fr = relof(lower(norm(l))); if (fr == "\001") continue
        z = zoneof(fr); if (!canwrite(z, fr) && (best == "" || ZI[z] < ZI[best])) best = z
    }
    close(cmd)
    if (n <= 5000) return best
    names = ""
    for (z = 1; z <= NZ; z++) if (!canwrite(ZN[z], "")) for (i = 1; i <= RN[z]; i++) {
        if (RG[z, i] ~ /^\*\*\/[^\/]+$/) { names = names (names == "" ? "" : " -o") " -iname " shq(substr(RG[z, i], 4)); continue }
        if (gunder(RG[z, i], rel) && (best == "" || z < ZI[best])) best = ZN[z]
    }
    if (best == "" && names != "") {
        cmd = "find " shq(abs) " \\(" names " \\) -print 2>/dev/null | head -n 1"
        if ((cmd | getline l) > 0) { fr = relof(lower(norm(l))); if (fr != "\001") best = zoneof(fr) }
        close(cmd)
    }
    return best
}
function check(op, p, raw,   abs, low, rel, z, target, dir, zz, shown) {
    if (op == "x") { block(p ": chỉ điều phối viên (session chính) được chạy — trả về điều phối viên nếu cần."); return }
    if (op == "f") { if (!canwrite("code", "") && !canwrite("automation", "")) block(p ": " agent " không được sửa `code`/`automation` — chỉ chạy `pipeline-check lint`; còn lỗi format/import → trả về điều phối viên để implementer chạy fix."); return }
    dir = (op == "d" || op == "wd" || op == "wv")
    shown = (raw != "") ? raw : p
    abs = (p ~ /^[\/\\]/ || p ~ /^[A-Za-z]:/) ? norm(p) : norm(cwd "/" p); low = lower(abs)
    rel = relof(low)
    if (rel == "\001") {
        if ((op == "w" || op == "wd" || op == "wv") && !istmp(low)) block(shown ": ngoài project — " agent " chỉ được ghi trong project (theo phạm vi) hoặc thư mục tạm.")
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
    if (!canwrite(z, rel)) { block(shown ": vùng `" z "` — " agent " chỉ được sửa: " CONF["agent." agent ".write"] ". Cần sửa ở vùng này → dừng, trả về điều phối viên (file nào, vì sao)."); return }
    if (op == "wd" || op == "wv") {
        zz = dirscan(abs, rel)
        if (zz != "") block(shown ": thư mục chứa file vùng `" zz "` — " agent " chỉ được sửa: " CONF["agent." agent ".write"] ". Cần sửa ở vùng này → dừng, trả về điều phối viên (file nào, vì sao).")
    }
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
# cygpath chạy với LC_ALL=C.UTF-8: guard-acceptance.sh export LC_ALL=C cho awk, cygpath dưới C làm hỏng tên tiếng Việt.
WINDRIVE=""; command -v cygpath >/dev/null 2>&1 && WINDRIVE=1
TAB=$(printf '\t')

context() {  # $1 = cwd
    cwd=$1
    case $cwd in [A-Za-z]:*|*\\*) [ -n "$WINDRIVE" ] && cwd=$(LC_ALL=C.UTF-8 cygpath -u "$cwd" 2>/dev/null || printf '%s' "$cwd") ;; esac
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
$(LC_ALL=C.UTF-8 cygpath -m "$root" 2>/dev/null)" ;; esac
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
    ($1 in K) && $2 == "s" { v = $0; sub(/^[^\t]*\t[^\t]*\t/, "", v); gsub(/\001/, "\n", v); gsub(/\002/, "\t", v); if (K[$1] == "tool") v = tolower(v)
                             f = ENVIRON["D"] "/x." K[$1]; printf "%s", v > f; close(f) }
    $2 == "E" { f = ENVIRON["D"] "/x.err"; printf "1" > f; close(f) }'
val() { [ -f "$TMP/x.$1" ] && cat "$TMP/x.$1"; }
tool=""; [ -f "$TMP/x.tool" ] && read -r tool < "$TMP/x.tool"
if [ -f "$TMP/x.err" ] || [ -z "$tool" ]; then
    printf 'BLOCKED by agent scope (%s, sj96-work-pipeline/scope.conf):\nJSON tool call không đọc được (JSON hỏng hoặc thiếu tool_name) — chặn để an toàn.\n' "$agent" >&2
    exit 2
fi
c=""; [ -f "$TMP/x.cwd" ] && read -r c < "$TMP/x.cwd"
[ -n "$c" ] || { [ -f "$TMP/x.wd" ] && read -r c < "$TMP/x.wd"; }
[ -n "$c" ] || c=.
context "$c"

resolve() {  # "<op>\t<p>[\t<từ gốc>]": glob → khai triển theo file thật; r?/l?/w? → kiểm tồn tại; w → wd nếu là thư mục
    while IFS="$TAB" read -r op p raw; do
        q=$p
        case $q in *\\*) q=$(printf '%s' "$q" | tr '\\' '/') ;; esac
        case $q in /*) ;; [A-Za-z]:*) [ -n "$WINDRIVE" ] && q=$(LC_ALL=C.UTF-8 cygpath -u "$q" 2>/dev/null || printf '%s' "$q") ;; *) q="$cwd/$q" ;; esac
        case $op in x|f|wv) printf '%s\t%s\t%s\n' "$op" "$p" "$raw"; continue ;; esac
        case $p in
            *'*'*|*'?'*|*'['*)   # glob: khai triển (IFS rỗng: không tách theo dấu cách); không khớp gì → giữ nguyên
                IFS=; set +f; hit=0
                for m in $q; do
                    [ -e "$m" ] || continue; hit=1
                    case $op in
                        'r?') if [ -d "$m" ]; then printf 'd\t%s\n' "$m"; else printf 'r\t%s\n' "$m"; fi ;;
                        'l?') [ -d "$m" ] && printf 'l\t%s\n' "$m" || printf 'r\t%s\n' "$m" ;;
                        *) if [ -d "$m" ]; then printf 'wd\t%s\n' "$m"; else printf 'w\t%s\n' "$m"; fi ;;
                    esac
                done
                unset IFS
                [ "$hit" = 1 ] && continue
                case $op in 'r?'|'l?') printf 'r\t%s\n' "$p" ;; *) printf 'w\t%s\n' "$p" ;; esac
                continue ;;
        esac
        case $op in
            'r?'|'l?')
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
    bash|powershell) fl=sh; [ "$tool" = powershell ] && fl=ps; COMMAND=$(val cmd) FLAVOR=$fl awk "$SHLEX$SHELLEV" | resolve ;;
    *) : ;;
esac > "$TMP/events"

reasons=$(awk "$DECIDE" "$TMP/events")
if [ -n "$reasons" ]; then
    printf 'BLOCKED by agent scope (%s, sj96-work-pipeline/scope.conf):\n%s\n' "$agent" "$reasons" >&2
    exit 2
fi
exit 0
