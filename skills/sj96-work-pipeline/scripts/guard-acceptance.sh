#!/bin/sh
# guard-acceptance.sh — hook chạy trước tool của Claude Code, Cursor, Codex; bản POSIX sh + awk (macOS, Linux, Git Bash).
# Cùng logic với guard-acceptance.ps1. Sửa một bản thì sửa cả bản kia và chạy tests/conformance.sh.
#
# Chặn, trước khi tool chạy (cả công cụ sửa file lẫn lệnh shell):
#   - sửa acceptance.md đang FROZEN khi feature chưa hoàn thành (freeze.ini chưa có done_at)
#   - sửa acceptance-v<n>.md (bản cũ, đã bị thay khi bắt đầu lại workflow)
#   - sửa trực tiếp freeze.ini (chỉ pipeline-check được ghi)
#   - sửa spec/concept Gauge (.spec, .cpt) đã đóng băng cùng acceptance của feature chưa hoàn thành
#   - lệnh shell xoá/ghi đè/chép vào cả thư mục chứa các file trên, glob hoặc đường dẫn có biến có thể trỏ tới chúng
#   - JSON tool call hỏng / thiếu tool_name
# Chặn bằng exit 2 + lý do ở stderr — cả 3 client đều hiểu.
# Lệnh shell được tách theo ngữ pháp shell (SHLEX): ngoặc, comment, TAB, heredoc, redirect, cd trong chuỗi lệnh,
# $(...)/backtick, sh -c/powershell -Command/eval, xargs, find -exec/-delete. Project của file = thư mục cha gần nhất
# có docs/pipeline.conf (theo từng file đích, không theo cwd).
# Hạn chế (không phân tích): nội dung script được chạy (`node x.js`, `python x.py`, `sh x.sh`) — kể cả script vừa ghi
# rồi chạy; mã python -c/node -e chỉ được dò tên file trong chuỗi mã; biến trong đường dẫn chỉ xét theo phần tĩnh và thư
# mục làm việc; -EncodedCommand của PowerShell; git reset --hard/stash không kèm đường dẫn.
#
#   sh guard-acceptance.sh --client claude|cursor|codex            hook: đọc JSON tool call từ stdin
#   sh guard-acceptance.sh --install|--uninstall [--targets claude,cursor,codex]

set -u
# awk xử lý theo byte (utf8() của JSONFLAT cần LC_ALL=C). cygpath KHÔNG được chạy dưới LC_ALL=C (hỏng tên tiếng Việt):
# hook không gọi cygpath ở shell; chỗ cần (msys() trong GUARD, guard-scope.sh) gọi với LC_ALL=C.UTF-8.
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
    skip(); if (P <= LEN) value(""); skip(); if (P <= LEN) bad()
    if (JERR) print "!\tE\t"   # JSON hỏng (ký tự lạ, comment, dấu phẩy thừa...): dừng ngay, báo bằng dòng kiểu E
}
function bad() { JERR = 1; P = LEN + 1 }
function skip() { while (P <= LEN && index(" \t\r\n", substr(S, P, 1))) P++ }
function emit(path, type, v) { gsub(/\n/, "\001", v); gsub(/\t/, "\002", v); print path "\t" type "\t" v }
function join(path, comp) { return path == "" ? comp : path SEP comp }
function value(path,   c, key, i, v) {
    skip(); c = substr(S, P, 1)
    if (c == "{") {
        P++; skip()
        if (substr(S, P, 1) == "}") { P++; emit(path, "o", ""); return }
        while (P <= LEN) {
            skip(); if (substr(S, P, 1) != "\"") { bad(); return }
            key = str(); skip(); if (substr(S, P, 1) != ":") { bad(); return }
            P++; value(join(path, "." key)); skip()
            c = substr(S, P, 1); P++
            if (c != ",") { if (c != "}") bad(); return }
        }
        bad(); return
    }
    if (c == "[") {
        P++; skip(); i = 0
        if (substr(S, P, 1) == "]") { P++; emit(path, "a", ""); return }
        while (P <= LEN) {
            value(join(path, "#" i)); i++; skip()
            c = substr(S, P, 1); P++
            if (c != ",") { if (c != "]") bad(); return }
        }
        bad(); return
    }
    if (c == "\"") { emit(path, "s", str()); return }
    if (!match(substr(S, P, 64), /^(true|false|null|-?[0-9][-+0-9.eE]*)/)) { bad(); return }
    v = substr(S, P, RLENGTH); P += RLENGTH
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
BEGIN { SEP = "\034"; FS = "\t"; m = 0; first = 1; for (i = 1; i < 32; i++) CTL = CTL sprintf("%c", i); CTLRE = "[" CTL "]" }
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
function quote(s,   i, c) {
    gsub(/\\/, "\\\\", s); gsub(/"/, "\\\"", s); gsub(/\n/, "\\n", s); gsub(/\r/, "\\r", s); gsub(/\t/, "\\t", s)
    # Ký tự điều khiển khác (\b \f \u0001...) không được nằm thô trong chuỗi JSON.
    if (match(s, CTLRE)) for (i = 1; i < 32; i++) { c = sprintf("%c", i); if (index(s, c)) s = rep(s, c, i == 8 ? "\\b" : i == 12 ? "\\f" : sprintf("\\u%04x", i)) }
    return "\"" s "\""
}
function rep(s, c, r,   out, k) { out = ""; while ((k = index(s, c))) { out = out substr(s, 1, k - 1) r; s = substr(s, k + 1) } return out s }   # thay nguyên văn (gsub xử lý \ trong chuỗi thay khác nhau giữa các awk)
'

get() {  # $1 = path dạng a.b → giá trị lá (xuống dòng vẫn mã hoá \001)
    P=$(printf '%s' "$1" | awk '{ n = split($0, a, "."); s = ""; for (i = 1; i <= n; i++) s = s (i > 1 ? "\034" : "") "." a[i]; printf "%s", s }') \
        awk -F '\t' '$1 == ENVIRON["P"] { v = $0; sub(/^[^\t]*\t[^\t]*\t/, "", v); print v; exit }' "$TMP/flat"
}

# ---------- tách lệnh shell (dùng chung với guard-scope.sh) ----------
# LEX: tách chuỗi lệnh theo ngữ pháp shell — tôn trọng ngoặc '...' "...", bỏ comment (# đầu từ), TAB là dấu cách, bỏ thân
# heredoc, tách redirect (> >> &> 2>&1 <), phân tách ; && || | & xuống dòng. $(...), backtick, <(...) được tách tiếp như
# lệnh riêng (nhóm mới, gốc = lệnh chứa nó). flavor "ps" (PowerShell): \ là ký tự thường, ` là escape, ( ) , là dấu tách
# từ, { } là dấu tách lệnh. Kết quả (biến toàn cục):
#   NC lệnh; lệnh c: NWD[c] từ WV[c,j] (đã bỏ ngoặc), WVAR[c,j] (có biến/thay lệnh), WGLOB[c,j] (* ? [ ngoài ngoặc);
#   NRD[c] redirect RDO[c,j] ("w" ghi | "r" đọc), RDV/RDVAR/RDGLOB[c,j]; CGRP[c] nhóm, CFL[c] flavor; GORIG[g] lệnh gốc.
SHLEX='
function shlexinit(   a, i) {
    split("{ } ! then do else elif if while until time nohup sudo doas command builtin exec nice . call", a, " ")
    for (i in a) PREFIXW[a[i]] = 1
    split("sh bash dash zsh ksh", a, " "); for (i in a) SHELLS[a[i]] = 1
    split("powershell pwsh", a, " "); for (i in a) PSH[a[i]] = 1
    split("cd pushd chdir set-location sl push-location", a, " "); for (i in a) CDCMD[a[i]] = 1
    SHESC = " \t\n\"'\''\\$`;&|<>()#*?[]{}~"; SQ = "\047"; HOMEDIR = ENVIRON["HOME"]
}
function lexq(text, fl, orig) { LQN++; LQT[LQN] = text; LQF[LQN] = fl; LQO[LQN] = orig }
function lexdrain() { while (LQD < LQN) { LQD++; lex1(LQT[LQD], LQF[LQD], LQO[LQD]) } }
function wreset() { WB = ""; WI = 0; WVF = 0; WGF = 0; WQ = 0 }
function lnew() { NC++; NWD[NC] = 0; NRD[NC] = 0; CGRP[NC] = LG; CFL[NC] = LFL }
function wend(   j) {
    if (!WI) return
    if (PEND == "w" || PEND == "r" || (PEND == "dup" && WB !~ /^([0-9]+|-)$/)) {
        j = ++NRD[NC]; RDO[NC, j] = (PEND == "r") ? "r" : "w"; RDV[NC, j] = WB; RDVAR[NC, j] = WVF; RDGLOB[NC, j] = WGF
    } else if (PEND == "hd" || PEND == "hd-") { HDN++; HDD[HDN] = WB; HDT[HDN] = (PEND == "hd-") }
    else if (PEND == "") { j = ++NWD[NC]; WV[NC, j] = WB; WVAR[NC, j] = WVF; WGLOB[NC, j] = WGF }
    PEND = ""; wreset()
}
function lcmd() { wend(); PEND = ""; if (NWD[NC] || NRD[NC]) lnew() }
function lparen(s, i, n,   dep, j, c, q) {  # s[i] = "(" → vị trí ")" khớp (n + 1 nếu thiếu)
    dep = 0; q = ""
    for (j = i; j <= n; j++) {
        c = substr(s, j, 1)
        if (q != "") { if (c == "\\" && q == "\"" && LFL == "sh") j++; else if (c == q) q = ""; continue }
        if (c == "\047" || c == "\"") { q = c; continue }
        if (c == "\\" && LFL == "sh") { j++; continue }
        if (c == "(") dep++
        else if (c == ")" && --dep == 0) return j
    }
    return n + 1
}
function ldollar(s, i, n,   d, j) {  # s[i] = "$"
    WI = 1; d = substr(s, i + 1, 1)
    if (d == "(") { j = lparen(s, i + 1, n); lexq(substr(s, i + 2, j - i - 2), LFL, NC); WB = WB "$"; WVF = 1; return j + 1 }
    if (d == "{") { j = index(substr(s, i + 2), "}"); j = j ? i + 1 + j : n; WB = WB substr(s, i, j - i + 1); WVF = 1; return j + 1 }
    if (match(substr(s, i + 1, 256), LFL == "ps" ? "^[A-Za-z0-9_:]+" : "^[A-Za-z0-9_]+")) { WB = WB "$" substr(s, i + 1, RLENGTH); WVF = 1; return i + 1 + RLENGTH }
    if (LFL == "sh" && d != "" && index("?#@*!$-", d)) { WB = WB "$" d; WVF = 1; return i + 2 }
    WB = WB "$"; return i + 1
}
function lbtick(s, i, n,   j, c, t) {  # sh: `...` = thay lệnh
    t = ""
    for (j = i + 1; j <= n; j++) { c = substr(s, j, 1); if (c == "\\") { t = t substr(s, j + 1, 1); j++; continue }; if (c == "`") break; t = t c }
    lexq(t, "sh", NC); WB = WB "$"; WVF = 1; WI = 1; return j + 1
}
function lex1(s, fl, orig,   n, i, c, d, d2, j, k, line) {
    NG++; GORIG[NG] = orig; LFL = fl; LG = NG
    n = length(s); i = 1; HDN = 0; PEND = ""
    lnew(); wreset()
    while (i <= n) {
        c = substr(s, i, 1); d = substr(s, i + 1, 1)
        if (c == " " || c == "\t" || c == "\r") { wend(); i++; continue }
        if (c == "\n") {
            lcmd(); i++
            for (k = 1; k <= HDN; k++) while (i <= n) {   # thân heredoc là dữ liệu, không phải lệnh
                j = index(substr(s, i), "\n"); if (j) { line = substr(s, i, j - 1); i += j } else { line = substr(s, i); i = n + 1 }
                sub(/\r$/, "", line); if (HDT[k]) sub(/^\t+/, "", line)
                if (line == HDD[k]) break
            }
            HDN = 0; continue
        }
        if (c == ";") { lcmd(); i++; continue }
        if (c == "&") {
            if (d == "&") { lcmd(); i += 2; continue }
            if (d == ">") { wend(); i += 2; if (substr(s, i, 1) == ">") i++; PEND = "w"; continue }
            lcmd(); i++; continue
        }
        if (c == "|") { lcmd(); i++; if (d == "|" || d == "&") i++; continue }
        if (c == "(" || c == ")") { if (LFL == "sh") lcmd(); else wend(); i++; continue }
        if (LFL == "ps" && (c == "{" || c == "}")) { lcmd(); i++; continue }
        if (LFL == "ps" && c == ",") { wend(); i++; continue }
        if (c == "#" && !WI) { j = index(substr(s, i), "\n"); i = j ? i + j - 1 : n + 1; continue }
        if (c == "<" && d == "#" && LFL == "ps") { j = index(substr(s, i + 2), "#>"); i = j ? i + j + 3 : n + 1; continue }
        if (c == "<" || c == ">") {
            if (WI && !WQ && !WVF && (WB ~ /^[0-9]+$/ || (LFL == "ps" && WB == "*"))) wreset(); else wend()
            if (LFL == "sh" && d == "(") { j = lparen(s, i + 1, n); lexq(substr(s, i + 2, j - i - 2), "sh", NC); i = j + 1; continue }
            if (c == "<") {
                if (substr(s, i + 1, 2) == "<<") { i += 3; PEND = "skip"; continue }
                if (d == "<") { i += 2; if (substr(s, i, 1) == "-") { i++; PEND = "hd-" } else PEND = "hd"; continue }
                i++; if (substr(s, i, 1) == "&") { i++; PEND = "skip" } else PEND = "r"
                continue
            }
            i++; if (substr(s, i, 1) == ">") i++; if (substr(s, i, 1) == "|") i++
            if (substr(s, i, 1) == "&") { i++; PEND = "dup" } else PEND = "w"
            continue
        }
        if (c == "\047") {
            WI = 1; WQ = 1
            if (LFL == "sh") { j = index(substr(s, i + 1), "\047"); j = j ? i + j : n + 1; WB = WB substr(s, i + 1, j - i - 1); i = j + 1; continue }
            for (i++; i <= n; i++) { c = substr(s, i, 1); if (c == "\047") { if (substr(s, i + 1, 1) == "\047") { WB = WB c; i++; continue }; break }; WB = WB c }
            i++; continue
        }
        if (c == "\"") {
            WI = 1; WQ = 1; i++
            while (i <= n) {
                c = substr(s, i, 1); d2 = substr(s, i + 1, 1)
                if (c == "\"") { if (LFL == "ps" && d2 == "\"") { WB = WB c; i += 2; continue }; break }
                if (LFL == "sh" && c == "\\" && d2 != "" && index("\"\\$`\n", d2)) { if (d2 != "\n") WB = WB d2; i += 2; continue }
                if (LFL == "ps" && c == "`") { WB = WB d2; i += 2; continue }
                if (c == "$") { i = ldollar(s, i, n); continue }
                if (LFL == "sh" && c == "`") { i = lbtick(s, i, n); continue }
                WB = WB c; i++
            }
            i++; continue
        }
        if (c == "$") { i = ldollar(s, i, n); continue }
        if (c == "`") {
            if (LFL == "sh") { i = lbtick(s, i, n); continue }
            WI = 1; if (d != "\n") WB = WB d; i += 2; continue
        }
        if (c == "\\" && LFL == "sh" && d != "" && index(SHESC, d)) { if (d != "\n") { WB = WB d; WI = 1 }; i += 2; continue }
        if (c == "~" && !WI && HOMEDIR != "" && (d == "" || d == "/" || d == "\\" || index(" \t\n;|&)", d))) { WB = HOMEDIR; WI = 1; i++; continue }
        if (c == "*" || c == "?" || (c == "[" && LFL == "sh")) WGF = 1
        WB = WB c; WI = 1; i++
    }
    lcmd()
}
# ---------- nhận diện lệnh (dùng chung) ----------
function bname(w) { w = tolower(w); sub(/^.*[\/\\]/, "", w); sub(/\.exe$/, "", w); return w }
function pkgname(w) { w = bname(w); sub(/@.*/, "", w); return w }
function cmdword(c,   k, w, lw) {  # vị trí tên lệnh, bỏ gán biến, sudo/env/timeout, từ khoá if/then/do...; 0 = không có
    for (k = 1; k <= NWD[c]; k++) {
        w = WV[c, k]; lw = tolower(w)
        if (CFL[c] == "sh" && w ~ /^[A-Za-z_][A-Za-z0-9_]*=/) continue
        if (CFL[c] == "ps" && w ~ /^\$[A-Za-z0-9_:]+$/ && WV[c, k + 1] ~ /^[-+*\/]?=$/) { k++; continue }
        if (lw in PREFIXW) continue
        if (lw == "env") { while (k < NWD[c] && (WV[c, k + 1] ~ /^-/ || WV[c, k + 1] ~ /^[A-Za-z_][A-Za-z0-9_]*=/)) k++; continue }
        if (lw == "timeout") { while (k < NWD[c] && WV[c, k + 1] ~ /^-/) k++; k++; continue }
        return k
    }
    return 0
}
function npxskip(c, k,   j, w) {  # npx [-y] [-p gói] <lệnh> → vị trí <lệnh>
    for (j = k + 1; j <= NWD[c]; j++) { w = WV[c, j]; if (w == "-p" || w == "--package") { j++; continue }; if (w ~ /^-/) continue; return j }
    return 0
}
# Lệnh gọi script pipeline-check/agents-sync: chính đường dẫn script, hoặc sh|bash|powershell|pwsh + script.
# → vị trí từ chứa script; 0 = không phải; -1 = không xác định (tên lệnh/script là biến).
function pcscript(c, k,   n, j, w) {
    if (WVAR[c, k]) return -1
    n = bname(WV[c, k])
    if (n ~ /^(pipeline-check|agents-sync)(\.(sh|ps1))?$/) return k
    if (!(n in SHELLS) && !(n in PSH)) return 0
    for (j = k + 1; j <= NWD[c]; j++) {
        w = tolower(WV[c, j])
        if (w ~ /^-(executionpolicy|ep|ex|exec|configurationname|workingdirectory|wd|outputformat|inputformat|version)$/) { j++; continue }
        if (w ~ /^-/) { if ((n in SHELLS) && w ~ /^-[a-z]*c[a-z]*$/) return 0; if ((n in PSH) && w ~ /^-(c|com|comm|comma|comman|command)$/) return 0; continue }
        if (WVAR[c, j]) return -1
        return (bname(WV[c, j]) ~ /^(pipeline-check|agents-sync)\.(sh|ps1)$/) ? j : 0
    }
    return 0
}
# sh -c / bash -c '...', powershell -Command ..., cmd /c ..., eval ... → WRT = chuỗi lệnh bên trong, WRF = flavor.
function wrapcode(c, k, name,   j, w, t) {
    if (name in SHELLS) {
        for (j = k + 1; j <= NWD[c]; j++) { w = WV[c, j]; if (w !~ /^-/) return 0; if (w ~ /^-[A-Za-z]*c[A-Za-z]*$/) { WRT = WV[c, j + 1]; WRF = "sh"; return 1 } }
        return 0
    }
    if ((name in PSH) || name == "cmd" || name == "eval") {
        for (j = k + 1; j <= NWD[c]; j++) {
            w = tolower(WV[c, j])
            if (name == "eval" || (name == "cmd" && (w == "/c" || w == "/k")) || ((name in PSH) && w ~ /^-(c|com|comm|comma|comman|command)$/)) {
                t = ""; for (j += (name == "eval" ? 0 : 1); j <= NWD[c]; j++) t = t (t == "" ? "" : " ") WV[c, j]
                WRT = t; WRF = (name == "eval") ? CFL[c] : "ps"; return 1
            }
            if ((name in PSH) && w ~ /^-(f|file)$/) return 0
        }
    }
    return 0
}
function gitsub(c, k,   j, w) {  # vị trí lệnh con của git, bỏ option toàn cục (-C x, -c k=v, --no-pager, --git-dir=x...)
    for (j = k + 1; j <= NWD[c]; j++) {
        w = WV[c, j]
        if (w == "-C" || w == "-c" || w == "--git-dir" || w == "--work-tree" || w == "--namespace") { j++; continue }
        if (w ~ /^-/) continue
        return j
    }
    return NWD[c] + 1
}
function sedscriptw(t) { return t ~ /(^|[;}\n \t0-9$!])[wW][ \t]+[^ \t;}\n]/ || t ~ /\/[gpiImMe0-9]*[wW][ \t]+[^ \t;}\n]/ }
function sedw(c, k,   j, w, m, ch, scr, got) {  # sed ghi file: -i (cả -Ei, -ri, -i.bak, --in-place), lệnh w trong script
    got = 0
    for (j = k + 1; j <= NWD[c]; j++) {
        w = WV[c, j]
        if (w ~ /^--in-place/) return 1
        if (w == "--expression" || w == "--file") { j++; if (w == "--expression" && sedscriptw(WV[c, j])) return 1; got = 1; continue }
        if (w ~ /^--expression=/) { if (sedscriptw(substr(w, 14))) return 1; got = 1; continue }
        if (w ~ /^--/) continue
        if (w ~ /^-[A-Za-z]/) {
            for (m = 2; m <= length(w); m++) {
                ch = substr(w, m, 1)
                if (ch == "i") return 1
                if (ch == "e" || ch == "f") { scr = substr(w, m + 1); if (scr == "") { j++; scr = WV[c, j] }; if (ch == "e" && sedscriptw(scr)) return 1; got = 1; break }
                if (ch == "l") { if (m == length(w)) j++; break }
            }
            continue
        }
        if (!got) { got = 1; if (sedscriptw(w)) return 1 }
    }
    return 0
}
function awkw(c, k,   j, w) {  # awk ghi file: -i inplace, print/printf > hoặc |, system(
    for (j = k + 1; j <= NWD[c]; j++) {
        w = WV[c, j]
        if (index(tolower(w), "inplace")) return 1
        if (w == "-F" || w == "-v" || w == "-f" || w == "-i" || w == "--include") { j++; continue }
        if (w ~ /^-/) continue
        return w ~ /(print|printf)[^;{}]*[>|]|system[ \t]*\(/
    }
    return 0
}
function sortw(c, k,   j, w) { for (j = k + 1; j <= NWD[c]; j++) { w = WV[c, j]; if (w ~ /^--output/ || (w ~ /^-[A-Za-z]*o/ && w !~ /^--/)) return 1 }; return 0 }
function uniqw(c, k,   j, w, n) {  # uniq vào ra: đối số thứ hai là file ghi
    n = 0
    for (j = k + 1; j <= NWD[c]; j++) { w = WV[c, j]; if (w ~ /^-[fsw]$/) { j++; continue }; if (w ~ /^-./) continue; n++ }
    return n >= 2
}
function shq(s,   n, a, i, o) { n = split(s, a, SQ); o = a[1]; for (i = 2; i <= n; i++) o = o SQ "\\" SQ SQ a[i]; return SQ o SQ }
function cpdest(c, k, name,   j, w, cnt, last, second) {  # vị trí đích của lệnh chép
    cnt = 0; last = -1; second = -1
    for (j = k + 1; j <= NWD[c]; j++) {
        w = tolower(WV[c, j])
        if (w == "-t" || w == "--target-directory" || w ~ /^-dest(ination)?$/) return j + 1
        if (w ~ /^--target-directory=/) return j
        if (w ~ /^-./) continue
        if (++cnt == 2) second = j
        last = j
    }
    return (name == "robocopy") ? second : last
}
'

# ---------- quyết định chặn ----------
# Đọc file phẳng của JSON tool call. Sự kiện → lý do (mỗi lý do một dòng):
#   tham chiếu file được bảo vệ (theo tên) · thư mục chứa file được bảo vệ (xoá/ghi đè/chép vào cả thư mục) · glob khớp ·
#   đường dẫn có biến/xargs mà thư mục làm việc hoặc phần tĩnh chạm thư mục feature/spec · tên khớp (xargs/find).
# Đường dẫn chuẩn hoá: dấu /, giải . và .., Windows: ổ đĩa (/c/, /cygdrive/c/, /mnt/c/, /tmp → C:/...), chữ thường, bỏ
# dấu . / dấu cách cuối tên và hậu tố ::$DATA. Project của file = thư mục cha gần nhất có docs/pipeline.conf (theo FILE).
GUARD='
BEGIN {
    FS = "\t"; SEP = "\034"; shlexinit()
    WIN = (ENVIRON["WIN"] != "")
    PROTRX = "acceptance(-v[0-9]+)?\\.md|freeze\\.ini|\\.(spec|cpt)$"
    PIECE = "[ \t\r\n\"\047`<>|;&(),=]+"
    split("cat head tail less more grep egrep fgrep rg wc sha256sum shasum md5sum file stat ls diff type echo printf findstr get-content gc select-string sls get-filehash get-item gi get-childitem gci dir test-path measure-object write-output write-host resolve-path select-object for foreach case select in test [ true false pwd which where", a, " "); for (i in a) RO[a[i]] = 1
    split("diff log show status blame add commit grep ls-files rev-parse cat-file", a, " "); for (i in a) GITRO[a[i]] = 1
    split("checkout restore reset clean rm mv stash apply am cherry-pick revert merge rebase pull switch", a, " "); for (i in a) GITD[a[i]] = 1
    # Đọc dữ liệu, không ghi file (sed/awk/sort/uniq xét riêng).
    split("jq cut tr cmp od xxd", a, " "); for (i in a) FILT[a[i]] = 1
    split("markdownlint markdownlint-cli markdownlint-cli2", a, " "); for (i in a) MDL[a[i]] = 1
    # Ghi phá huỷ: xoá/ghi đè/chép vào — đích là thư mục thì mọi file bên trong bị ảnh hưởng.
    split("rm rmdir mv cp copy xcopy robocopy rsync unlink shred truncate install ln chmod chown remove-item ri del erase rd move-item mi move copy-item cpi rename-item rni ren set-content sc add-content ac out-file clear-content clc new-item ni tee unzip", a, " "); for (i in a) DESTR[a[i]] = 1
    split("cp copy xcopy robocopy rsync install ln copy-item cpi", a, " "); for (i in a) CPLIKE[a[i]] = 1
    split("python python3 py node perl ruby php awk gawk sed deno bun", a, " "); for (i in a) CODECMD[a[i]] = 1
    split("file_path notebook_path path target_file filePath target", PK, " ")
}
{ v = $0; sub(/^[^\t]*\t[^\t]*\t/, "", v); gsub(/\001/, "\n", v); gsub(/\002/, "\t", v); n = split($1, cc, SEP) }
$1 == ".tool_name" && $2 == "s" { TOOL = tolower(v) }
$2 == "E" { JERR = 1 }
n == 2 && cc[1] == ".tool_input" && $2 == "s" { TI[substr(cc[2], 2)] = v; if (length(v) < 300 && !index(v, "\n")) FB[++NFB] = v }
END {
    if (TOOL == "" || JERR) { print "JSON tool call không đọc được (JSON hỏng hoặc thiếu tool_name) — chặn để an toàn."; exit }
    BASE = canon("", ENVIRON["CWD"]); if (ENVIRON["CWDROOT"] != "") CWDROOT = canon("", ENVIRON["CWDROOT"])
    if (TOOL == "bash" || TOOL == "powershell" || TOOL == "shell") {
        lexq(TI["command"], TOOL == "powershell" ? "ps" : "sh", 0); lexdrain()
        for (c = 1; c <= NC; c++) gacmd(c)
    } else if (TOOL == "apply_patch") {   # Codex: nội dung patch nằm trong tool_input.command
        t = ("command" in TI) ? TI["command"] : TI["patch"]; n = split(t, L, "\n")
        for (i = 1; i <= n; i++) if (L[i] ~ /^\*\*\* (Add File|Update File|Delete File|Move to):/) { x = L[i]; sub(/^\*\*\* [^:]*:[ \t]*/, "", x); sub(/[ \t\r]+$/, "", x); edit(x, 0) }
    } else {
        for (i = 1; i <= 6; i++) if (PK[i] in TI) { found = 1; edit(TI[PK[i]], 0) }
        if (!found) for (i = 1; i <= NFB; i++) edit(FB[i], 1)   # schema lạ: chuỗi ngắn một dòng
    }
    for (i = 1; i <= nr; i++) print R[i]
}
function addr(r,   i) { if (r == "") return; for (i = 1; i <= nr; i++) if (R[i] == r) return; R[++nr] = r }
function protname(p) { p = tolower(p); sub(/::?\$data$/, "", p); if (WIN) sub(/[. ]+$/, "", p); return p }
function protref(t,   l) { l = protname(t); return match(l, PROTRX) ? substr(t, 1, RSTART + RLENGTH - 1) : "" }
function edit(t, fb) {
    gsub(/^["\047]+|["\047]+$/, "", t)
    if (t == "" || (fb && t ~ /[ \t"\047`<>|;&()]/ && t !~ /[\/\\]/)) return   # schema lạ: câu có dấu cách, không phải đường dẫn
    if (protname(t) ~ ("(" PROTRX ")$")) evR(t, BASE)
}
# ---------- một lệnh ----------
function gacmd(c,   g, cw, k, name, cls, j) {
    g = CGRP[c]; if (!(g in GCUR)) GCUR[g] = GORIG[g] ? CWDOF[GORIG[g]] : BASE
    cw = GCUR[g]; CWDOF[c] = cw
    for (j = 1; j <= NRD[c]; j++) if (RDO[c, j] == "w") gatarget(RDV[c, j], RDVAR[c, j], RDGLOB[c, j], cw, 0, 0)
    k = cmdword(c); if (!k) return
    if (WVAR[c, k]) { name = ""; cls = 1 }   # tên lệnh là biến → không xác định, coi là lệnh ghi
    else {
        name = bname(WV[c, k])
        if (name == "npx") { k = npxskip(c, k); if (!k) return; name = pkgname(WV[c, k]) }
        if (pcscript(c, k) > 0) return   # pipeline-check/agents-sync được ghi freeze.ini, acceptance
        if (wrapcode(c, k, name)) { lexq(WRT, WRF, c); lexdrain(); return }
        if (name in CDCMD) { gacd(c, k, g); return }
        if (name == "xargs" || name == "find") { gaxargs(c, k, name, cw); return }
        cls = gaclass(c, k, name)
    }
    if (!cls) return
    if (name == "git") cw = gitcwd(c, k, cw)
    gaargs(c, k, name, cls, cw)
}
# 0 = chỉ đọc, 1 = ghi, 2 = ghi phá huỷ (đích là thư mục → mọi file trong đó)
function gaclass(c, k, name,   j) {
    if (name in RO) return 0
    if (name == "git") { j = gitsub(c, k); name = tolower(WV[c, j]); if (name in GITRO) return 0; return (name in GITD) ? 2 : 1 }
    if (name == "sed") return sedw(c, k)
    if (name == "awk" || name == "gawk") return awkw(c, k)
    if (name == "sort") return sortw(c, k)
    if (name == "uniq") return uniqw(c, k)
    if ((name in FILT) || name == "gauge") return 0   # gauge: chạy/validate spec không sửa spec
    if (name in MDL) return hasword(c, k, "--fix") ? 2 : 0
    if (name == "tar") return hasword(c, k, "-x") || hasword(c, k, "--extract") || WV[c, k + 1] ~ /^-?[A-Za-wyz]*x[A-Za-z]*$/ ? 2 : 1
    if (name in DESTR) return 2
    for (j = k + 1; j <= NWD[c]; j++) if (WV[c, j] ~ /^--(fix|write)(=|$)/) return 2
    return 1
}
function hasword(c, k, w,   j) { for (j = k + 1; j <= NWD[c]; j++) if (WV[c, j] == w) return 1; return 0 }
function gitcwd(c, k, cw,   j) { for (j = k + 1; j < NWD[c] && WV[c, j] ~ /^-/; j++) if (WV[c, j] == "-C") { cw = canon(cw, WV[c, j + 1]); j++ }; return cw }
function gacd(c, k, g,   j, w) {
    for (j = k + 1; j <= NWD[c]; j++) if (WV[c, j] !~ /^-./) break
    if (j > NWD[c]) { if (HOMEDIR != "") GCUR[g] = canon("", HOMEDIR); return }
    w = WV[c, j]; if (WVAR[c, j] || w == "-") return
    GCUR[g] = canon(GCUR[g], w)
}
function markcode(c, k, name,   j, w, got) {  # từ là mã nguồn (script sed/awk, python -c, node -e...) → tìm tên file trong mã
    got = 0
    for (j = k + 1; j <= NWD[c]; j++) {
        w = WV[c, j]
        if (name == "sed" || name == "awk" || name == "gawk") {
            if (w == "-e" || w == "--expression") { ISCODE[c, j + 1] = 1; got = 1; j++; continue }
            if (w == "-f" || w == "--file") { got = 1; j++; continue }
            if (w == "-F" || w == "-v") { j++; continue }
            if (w ~ /^-/) continue
            if (!got) { ISCODE[c, j] = 1; got = 1 }
            continue
        }
        if (w ~ /^-(c|e|r|p|-eval|[A-Za-z]*e)$/) { ISCODE[c, j + 1] = 1; j++ }
    }
}
function gaargs(c, k, name, cls, cw,   j, w, dj) {
    dj = (cls == 2 && (name in CPLIKE)) ? cpdest(c, k, name) : -1
    if (name in CODECMD) markcode(c, k, name)
    for (j = k + 1; j <= NWD[c]; j++) {
        w = WV[c, j]
        if (w ~ /^-./) { if (!index(w, "=")) continue; w = substr(w, index(w, "=") + 1) }
        else if (!ISCODE[c, j] && w ~ /^[A-Za-z_]+=/) w = substr(w, index(w, "=") + 1)   # dd of=x
        gatarget(w, WVAR[c, j], WGLOB[c, j], cw, cls == 2 && (dj < 0 || j == dj), ISCODE[c, j])
    }
}
function gatarget(raw, isvar, isglob, cw, destr, code,   n, i, pc, ref) {
    if (raw == "" || tolower(raw) ~ /^(\/dev\/(null|stdout|stderr|tty)|nul|\$null)$/) return
    if (isvar) { evV(raw, cw, raw); return }
    if (isglob) { evG(raw, cw, destr); return }
    if (code || index(raw, "\n")) { n = split(raw, pc, PIECE); for (i = 1; i <= n; i++) if ((ref = protref(pc[i])) != "") evR(ref, cw) }
    else if ((ref = protref(raw)) != "") evR(ref, cw)
    if (destr) evD(raw, cw)
}
# xargs <lệnh> / find ... -exec <lệnh> / find -delete: đích = mọi đường dẫn trong cả chuỗi lệnh
function gaxargs(c, k, name, cw,   j, k2, cls, x, cc, jj, w) {
    cls = 0; k2 = 0
    if (name == "xargs") {
        for (j = k + 1; j <= NWD[c] && WV[c, j] ~ /^-/; j++) if (WV[c, j] ~ /^-[ILnPsdEa]$/) j++
        k2 = (j <= NWD[c]) ? j : 0
    } else for (j = k + 1; j <= NWD[c]; j++) {
        if (WV[c, j] == "-delete") cls = 2
        if (WV[c, j] ~ /^-(exec|execdir|ok|okdir)$/) { k2 = j + 1; break }
    }
    if (k2 && k2 <= NWD[c]) { x = gaclass(c, k2, bname(WV[c, k2])); if (x > cls) cls = x }
    if (!cls) return
    for (cc = 1; cc <= NC; cc++) for (jj = 1; jj <= NWD[cc]; jj++) {
        w = WV[cc, jj]; if (w ~ /^-/) continue
        xtarget(w, WVAR[cc, jj], WGLOB[cc, jj], (cc in CWDOF) ? CWDOF[cc] : cw, cls == 2)
    }
    evV("{}", cw, "$")   # đầu vào của xargs: thư mục làm việc trong thư mục feature/spec → chặn
}
function xtarget(w, isvar, isglob, cw, destr,   p) {
    if (isvar || index(w, "{}")) { p = w; gsub(/\{\}/, "$", p); evV(w, cw, p); return }
    if (w ~ /[\/\\]/ || w == "." || w == "..") { gatarget(w, 0, isglob, cw, destr, 0); return }
    evN(w, cw)
}
# ---------- đường dẫn ----------
function canon(base, p,   lead, n, a, i, k, o, s) {
    gsub(/\\/, "/", p); sub(/::?\$[Dd][Aa][Tt][Aa]$/, "", p)
    if (WIN) {
        if (p ~ /^\/[A-Za-z](\/|$)/) p = substr(p, 2, 1) ":" substr(p, 3)
        else if (p ~ /^\/(cygdrive|mnt)\/[A-Za-z](\/|$)/) { sub(/^\/(cygdrive|mnt)\//, "", p); p = substr(p, 1, 1) ":" substr(p, 2) }
        else if (p ~ /^\/tmp(\/|$)/) p = msys(2) substr(p, 5)
        else if (p ~ /^\/([^\/]|$)/) p = msys(1) substr(p, 2)
    }
    if (p !~ /^\// && p !~ /^[A-Za-z]:/) p = (base == "" ? "." : base) "/" p
    lead = ""
    if (p ~ /^[A-Za-z]:/) { lead = substr(p, 1, 2); p = substr(p, 3) } else if (p ~ /^\/\/[^\/]/) lead = "/"
    n = split(p, a, "/"); k = 0
    for (i = 1; i <= n; i++) {
        if (WIN && a[i] != "." && a[i] != "..") sub(/[. ]+$/, "", a[i])
        if (a[i] == "" || a[i] == ".") continue
        if (a[i] == "..") { if (k > 0) k--; continue }
        o[++k] = a[i]
    }
    s = lead; for (i = 1; i <= k; i++) s = s "/" o[i]
    if (!k) s = lead "/"
    return WIN ? tolower(s) : s
}
function msys(i,   c, l, n) {  # Git Bash: gốc "/" và "/tmp" ở dạng ổ đĩa (cygpath dưới UTF-8 — LC_ALL=C làm hỏng tên tiếng Việt)
    if (!MSYSOK) {
        MSYSOK = 1; c = "LC_ALL=C.UTF-8 cygpath -m / /tmp 2>/dev/null"; n = 0
        while ((c | getline l) > 0) MSYS[++n] = l
        close(c); if (MSYS[1] == "") MSYS[1] = "c:/"; if (MSYS[2] == "") MSYS[2] = MSYS[1] "tmp"
    }
    return MSYS[i]
}
function dirof(p) { if (p ~ /^[A-Za-z]:\/[^\/]*$/) return substr(p, 1, 3); if (p ~ /^\/[^\/]*$/) return "/"; sub(/\/[^\/]*$/, "", p); return p }
function jn(d, x) { return d ~ /\/$/ ? d x : d "/" x }
function isroot(d) { return d == "/" || d == "" || d ~ /^[A-Za-z]:\/$/ }
function under(f, d) { return d ~ /\/$/ ? (index(f, d) == 1 && f != d) : index(f, d "/") == 1 }
function fexists(f,   x, r) { r = (getline x < f); close(f); return r >= 0 }
function rootof(d,   p, q) {  # project chứa d: thư mục cha gần nhất có docs/pipeline.conf; "" = không có
    if (d in RCACHE) return RCACHE[d]
    p = d; q = ""
    while (1) { if (fexists(jn(p, "docs/pipeline.conf"))) { q = p; break }; if (isroot(p)) break; p = dirof(p) }
    RCACHE[d] = q; return q
}
function fzdone(fz,   l, t, cur) {  # freeze.ini: [current] có done_at = <giá trị> → feature đã hoàn thành
    cur = 0
    while ((getline l < fz) > 0) {
        t = l; sub(/\r$/, "", t); gsub(/^[ \t]+|[ \t]+$/, "", t)
        if (t ~ /^\[.+\]$/) { cur = (tolower(t) == "[current]"); continue }
        if (cur && t ~ /^done_at[ \t]*=[ \t]*[^ \t]/) { close(fz); return 1 }
    }
    close(fz); return 0
}
function accfrozen(p,   l, st) {  # acceptance.md đang FROZEN và feature chưa hoàn thành
    st = ""
    while ((getline l < p) > 0) if (match(l, /\*\*Trạng thái:\*\*[ \t]*[A-Z]+/)) { st = substr(l, RSTART, RLENGTH); sub(/^.*:\*\*[ \t]*/, "", st); break }
    close(p)
    return st == "FROZEN" && !fzdone(jn(dirof(p), "freeze.ini"))
}
function addp(f, kind, feat, r) { if ((f SUBSEP kind) in PSEEN) return; PSEEN[f, kind] = 1; PN++; PF[PN] = f; PKD[PN] = kind; PFT[PN] = feat; PRT[PN] = r; if (kind == "spec") PSPEC[f] = feat }
function loadprot(r,   base, cmd, l, n, i, j, f, fd, nm, feat, cur, t, done, ns) {  # file được bảo vệ của project r
    if (r == "" || (r in PLOADED)) return; PLOADED[r] = 1
    base = jn(r, "docs/features")
    cmd = "cd " shq(base) " 2>/dev/null && for f in */freeze.ini */acceptance.md */acceptance-v*.md; do [ -f \"$f\" ] && printf \"%s\\n\" \"$f\"; done"
    n = 0; while ((cmd | getline l) > 0) LST[++n] = l; close(cmd)
    for (i = 1; i <= n; i++) {
        f = canon(base, LST[i]); fd = dirof(f); feat = fd; sub(/.*\//, "", feat); nm = f; sub(/.*\//, "", nm); nm = tolower(nm)
        if (nm == "freeze.ini") {
            addp(f, "frz", feat, r); cur = 0; done = 0; ns = 0
            while ((getline l < f) > 0) {
                t = l; sub(/\r$/, "", t); gsub(/^[ \t]+|[ \t]+$/, "", t)
                if (t ~ /^\[.+\]$/) { cur = (tolower(t) == "[current]"); continue }
                if (cur && t ~ /^done_at[ \t]*=[ \t]*[^ \t]/) done = 1
                if (cur && t ~ /^spec[ \t]*=/) { sub(/^spec[ \t]*=[ \t]*/, "", t); sub(/[ \t]+[0-9a-f]+$/, "", t); SPL[++ns] = t }
            }
            close(f); FDONE[fd] = done
            if (!done) for (j = 1; j <= ns; j++) addp(canon(r, SPL[j]), "spec", feat, r)
        }
    }
    for (i = 1; i <= n; i++) {
        f = canon(base, LST[i]); fd = dirof(f); feat = fd; sub(/.*\//, "", feat); nm = f; sub(/.*\//, "", nm); nm = tolower(nm)
        if (nm ~ /^acceptance-v[0-9]+\.md$/) addp(f, "old", feat, r)
        else if (nm == "acceptance.md" && accfrozen(f)) addp(f, "acc", feat, r)
    }
}
function loadroots(p, cw) { loadprot(rootof(p)); loadprot(rootof(cw)); loadprot(CWDROOT) }
function relp(i,   r) { r = PRT[i]; return substr(PF[i], length(r) + (r ~ /\/$/ ? 1 : 2)) }
function kmsg(kind, feat) {
    if (kind == "spec") return "spec/concept Gauge đã đóng băng cùng acceptance của " feat " (chưa hoàn thành) — cấm sửa. Sửa code/step implementation để scenario PASS; scenario sai/không thể đạt: `pipeline-check restart` rồi bắt đầu lại từ bước 1."
    if (kind == "frz") return "freeze.ini chỉ được ghi bởi pipeline-check (freeze / restart / cleanup / verify)."
    if (kind == "old") return "acceptance cũ, đã bị thay khi bắt đầu lại workflow — chỉ lưu trữ, không được sửa. Sửa acceptance.md version hiện tại (khi còn DRAFT)."
    return "acceptance đang FROZEN và feature chưa hoàn thành — cấm sửa. Sửa output để scenario PASS. Nếu scenario sai/không thể đạt: chạy `pipeline-check restart <feature> --reason \"...\"` rồi bắt đầu lại workflow từ bước 1 (skill sj96-work-pipeline)."
}
function pick(i, best) { return !best || PF[i] < PF[best] }   # chọn file đầu tiên theo thứ tự đường dẫn (sh và ps1 giống nhau)
# ---------- sự kiện ----------
function evR(raw, cw,   abs, name, r) {  # tham chiếu file có tên được bảo vệ
    abs = canon(cw, raw); name = abs; sub(/.*\//, "", name); name = protname(name)
    if (name ~ /\.(spec|cpt)$/) { r = rootof(dirof(abs)); loadprot(r); if (abs in PSPEC) addr(raw ": " kmsg("spec", PSPEC[abs])); return }
    if (name == "freeze.ini") { addr(raw ": " kmsg("frz")); return }
    if (name ~ /^acceptance-v[0-9]+\.md$/) { addr(raw ": " kmsg("old")); return }
    if (accfrozen(abs)) addr(raw ": " kmsg("acc"))   # không có file (tạo acceptance.md mới, DRAFT) hoặc chưa FROZEN → cho phép
}
function evD(raw, cw,   abs, i, best) {  # đích là thư mục chứa file được bảo vệ
    abs = canon(cw, raw); loadroots(abs, cw); best = 0
    for (i = 1; i <= PN; i++) if (under(PF[i], abs) && pick(i, best)) best = i
    if (best) addr(raw ": thư mục chứa " relp(best) " — " kmsg(PKD[best], PFT[best]))
}
function globre(g,   r, i, n, c, j, b) {
    r = ""; n = length(g)
    for (i = 1; i <= n; i++) {
        c = substr(g, i, 1)
        if (c == "*") r = r "[^/]*"
        else if (c == "?") r = r "[^/]"
        else if (c == "[" && (j = index(substr(g, i + 1), "]")) > 1) { b = substr(g, i + 1, j - 1); sub(/^!/, "^", b); r = r "[" b "]"; i += j }
        else if (index("\\^$.|+(){}[]", c)) r = r "\\" c
        else r = r c
    }
    return "^" r "$"
}
function gmatch(f, re, anc,   d) {  # f khớp glob; anc: hoặc một thư mục tổ tiên của f khớp (rm -rf d*)
    if (f ~ re) return 1
    if (!anc) return 0
    for (d = dirof(f); ; d = dirof(d)) { if (d ~ re) return 1; if (isroot(d)) return 0 }
}
function evG(raw, cw, destr,   abs, lit, re, i, best) {
    abs = canon(cw, raw); lit = abs; sub(/[*?[].*$/, "", lit); lit = dirof(lit)
    loadroots(lit, cw); re = globre(abs); best = 0
    for (i = 1; i <= PN; i++) if (gmatch(PF[i], re, destr) && pick(i, best)) best = i
    if (best) addr(raw ": glob khớp " relp(best) " — " kmsg(PKD[best], PFT[best]))
}
function basematch(f, pat,   b) { b = f; sub(/.*\//, "", b); return b ~ globre(pat) }
# Đường dẫn có biến (p = dạng phân tích, biến là $): phần tĩnh trước biến là thư mục D. Chặn khi D nằm trong thư mục chứa
# file được bảo vệ, khi phần tĩnh có thư mục và D là tổ tiên của file đó, hoặc khi tên (biến = *) khớp tên file đó.
function evV(raw, cw, p,   pre, ex, lit, D, tail, pat, x, i, best, fd) {
    gsub(/\\/, "/", p); pre = substr(p, 1, index(p, "$") - 1); ex = (pre ~ /\//)
    lit = pre; sub(/[^\/]*$/, "", lit); D = canon(cw, lit == "" ? "." : lit)
    tail = p; sub(/.*\//, "", tail); pat = tail; gsub(/\$\{[^}]*\}|\$[A-Za-z0-9_:]+|\$/, "*", pat); gsub(/\*+/, "*", pat)
    if (WIN) pat = tolower(pat)
    x = pat; gsub(/[*.]/, "", x); if (x == "") pat = ""
    loadroots(D, cw); best = 0
    for (i = 1; i <= PN; i++) {
        fd = dirof(PF[i])
        if ((D == fd || under(D, fd) || (ex && under(PF[i], D)) || (pat != "" && basematch(PF[i], pat))) && pick(i, best)) best = i
    }
    if (best) addr(raw ": đường dẫn không xác định (biến/xargs), có thể trỏ tới " relp(best) " — " kmsg(PKD[best], PFT[best]))
}
function evN(w, cw,   pat, i, best) {  # tên (có thể là glob) trong chuỗi xargs/find
    pat = WIN ? tolower(w) : w; loadroots(cw, cw); best = 0
    for (i = 1; i <= PN; i++) if (basematch(PF[i], pat) && pick(i, best)) best = i
    if (best) addr(w ": tên khớp " relp(best) " (lệnh ghi qua xargs/find) — " kmsg(PKD[best], PFT[best]))
}
'

hook() {  # $1 = client
    awk "$JSONFLAT" > "$TMP/flat"
    # cwd của tool call (Cursor: tool_input.working_directory) → dạng "/" để dò project bằng builtin (không cygpath).
    cwd=$(awk -F '\t' '$1 == ".cwd" && $2 == "s" { c = $3 } $1 == ".tool_input\034.working_directory" && $2 == "s" { w = $3 }
        END { if (c == "") c = w; if (c == "") c = "."; gsub(/\\/, "/", c); printf "%s", c }' "$TMP/flat")
    case $cwd in /*|[A-Za-z]:*) ;; *) cwd=$(cd "$cwd" 2>/dev/null && pwd || printf '%s' "$cwd") ;; esac
    # Gốc project của cwd. ${d%/}: ở "/" kiểm "/docs/..." — không ghép thành "//docs" (Git Bash hiểu là đường dẫn mạng UNC).
    root=""; d=$cwd
    while :; do
        if [ -f "${d%/}/docs/pipeline.conf" ]; then root=${d%/}; root=${root:-/}; break; fi
        case $d in /|[A-Za-z]:|[A-Za-z]:/) break ;; esac
        p=${d%/*}; [ "$p" = "$d" ] && break; d=${p:-/}
    done
    WIN=""; command -v cygpath >/dev/null 2>&1 && WIN=1
    CWD=$cwd CWDROOT=$root; export CWD CWDROOT WIN
    reasons=$(awk "$SHLEX$GUARD" "$TMP/flat")
    if [ -n "$reasons" ]; then
        printf 'BLOCKED by sj96-work-pipeline guard:\n%s\n' "$reasons" >&2
        exit 2
    fi
    [ "$1" = cursor ] && printf '{"permission": "allow"}'   # Cursor coi output rỗng/sai là deny
    exit 0
}

# ---------- cài hook vào cấu hình của từng tool ----------
# Kiểm JSON chặt (RFC 8259) trước khi đụng tới file cấu hình của user — JSONFLAT ở trên dễ dãi (dùng cho hook), gặp
# comment, dấu phẩy thừa, BOM... sẽ đọc sai mà không báo. Không hợp lệ → in lý do, exit 1; người gọi không ghi gì.
# Cùng thuật toán + thông báo với Read-JsonValue của bản ps. JSON_ROOT=object: gốc phải là {...}. Khoá trùng = lỗi.
JSONCHECK='
BEGIN {
    S = ""; while ((getline line) > 0) S = S line "\n"
    LEN = length(S); P = 1
    for (i = 1; i < 32; i++) CTL = CTL sprintf("%c", i)
    CTLRE = "[" CTL "]"
    skip(); if (P > LEN) bad()
    if (ENVIRON["JSON_ROOT"] == "object" && substr(S, P, 1) != "{") { print "gốc không phải object {...}"; exit 1 }
    value(); skip(); if (P <= LEN) bad()
    exit 0
}
function lineno(   t) { t = substr(S, 1, P - 1); return gsub(/\n/, "", t) + 1 }
function bad() { print "dòng " lineno() ": JSON không hợp lệ"; exit 1 }
function skip() { while (P <= LEN && index(" \t\r\n", substr(S, P, 1))) P++ }
function value(   c, id, key, kp) {
    skip(); if (P > LEN) bad()
    c = substr(S, P, 1)
    if (c == "{") {
        P++; skip(); id = ++NOBJ
        if (substr(S, P, 1) == "}") { P++; return }
        while (1) {
            skip(); if (substr(S, P, 1) != "\"") bad()
            kp = P; key = str()
            if ((id SUBSEP key) in SEEN) { P = kp; print "dòng " lineno() ": khoá \"" key "\" bị trùng"; exit 1 }
            SEEN[id SUBSEP key] = 1
            skip(); if (substr(S, P, 1) != ":") bad()
            P++; value(); skip()
            c = substr(S, P, 1); P++
            if (c == "}") return
            if (c != ",") { P--; bad() }
        }
    }
    if (c == "[") {
        P++; skip()
        if (substr(S, P, 1) == "]") { P++; return }
        while (1) {
            value(); skip()
            c = substr(S, P, 1); P++
            if (c == "]") return
            if (c != ",") { P--; bad() }
        }
    }
    if (c == "\"") { str(); return }
    if (match(substr(S, P, 5), /^(true|false|null)/)) { P += RLENGTH; return }
    if (match(substr(S, P, 400), /^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?/)) { P += RLENGTH; return }
    bad()
}
function str(   out, chunk, c, h) {   # → nội dung (chỉ dùng để so khoá trùng); ký tự điều khiển thô / escape sai → lỗi
    P++; out = ""
    while (1) {
        if (match(substr(S, P, 4096), /^[^"\\]+/)) {
            chunk = substr(S, P, RLENGTH)
            if (match(chunk, CTLRE)) { P += RSTART - 1; bad() }
            out = out chunk; P += length(chunk); continue
        }
        if (P > LEN) bad()
        if (substr(S, P, 1) == "\"") { P++; return out }
        c = substr(S, P + 1, 1)
        if (c != "" && index("\"\\/bfnrt", c)) { out = out "\\" c; P += 2; continue }
        h = substr(S, P + 2, 4)
        if (c == "u" && h ~ /^[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]$/) { out = out "\\u" tolower(h); P += 6; continue }
        bad()
    }
}
'

# Đổi hook của mình trong dạng phẳng của file cấu hình: bỏ hook cũ của mình, thêm entry mới (install), giữ nguyên phần còn
# lại. "Của mình" = lệnh khớp regex OURS (đường dẫn tới script của bộ skill, không phải chuỗi con bất kỳ) — ở chính phần tử
# của mảng event (Cursor: {command, matcher}) hoặc trong mảng hooks của phần tử (Claude/Codex: {matcher, hooks: [...]}):
# chỉ bỏ đúng hook đó, phần tử chỉ bị bỏ khi không còn hook nào khác của user. Gỡ: mảng event/khoá hooks rỗng vì mình gỡ
# → bỏ luôn. "hooks" không phải object / event không phải mảng → in "ERR <lý do>", exit 3 (không đoán cách sửa).
JSONHOOK='
BEGIN { SEP = "\034"; FS = "\t"; EV = ".hooks" SEP "." ENVIRON["EVENT"]; H = ".hooks"; RX = ENVIRON["OURS"] }
{ n++; LP[n] = $1; TY[n] = $2; LINE[n] = $0 }
END {
    for (i = 1; i <= n; i++) {
        if ((LP[i] == H && TY[i] != "o") || index(LP[i], H SEP "#") == 1) { print "ERR \"hooks\" không phải object"; exit 3 }
        if ((LP[i] == EV && TY[i] != "a") || index(LP[i], EV SEP ".") == 1) { print "ERR \"hooks\".\"" ENVIRON["EVENT"] "\" không phải mảng"; exit 3 }
    }
    for (i = 1; i <= n; i++) {
        if (index(LP[i], EV SEP "#") != 1) continue
        k = split(substr(LP[i], length(EV SEP) + 1), c, SEP); e = c[1]
        if (k == 2 && c[2] == ".command" && TY[i] == "s" && ours(i)) DROPE[e] = 1
        if (k >= 3 && c[2] == ".hooks" && c[3] ~ /^#/) {
            if (!((e SEP c[3]) in SEENH)) { SEENH[e SEP c[3]] = 1; TOTAL[e]++ }
            if (k == 4 && c[4] == ".command" && TY[i] == "s" && ours(i)) { DROPH[e SEP c[3]] = 1; MINE[e]++ }
        }
    }
    for (e in MINE) if (MINE[e] == TOTAL[e]) DROPE[e] = 1
    firstgone = 0
    for (i = 1; i <= n; i++) if (index(LP[i], EV SEP "#") == 1) {
        k = split(substr(LP[i], length(EV SEP) + 1), c, SEP)
        if ((c[1] in DROPE) || (k >= 3 && c[2] == ".hooks" && ((c[1] SEP c[3]) in DROPH))) { GONE[i] = 1; if (!firstgone) firstgone = i }
    }
    if (ENVIRON["MODE"] == "uninstall") { for (i = 1; i <= n; i++) if (!GONE[i]) print LINE[i]; exit }
    # Chỗ chèn entry mới, theo thứ tự ưu tiên; replace = thay dòng đó (lá rỗng) thay vì chèn sau.
    at = 0; replace = 0
    for (i = 1; i <= n; i++) if (!GONE[i] && index(LP[i], EV SEP) == 1) at = i            # sau phần tử cuối của mảng event
    if (!at) for (i = 1; i <= n; i++) if (LP[i] == EV) { at = i; replace = 1 }             # mảng event rỗng []
    if (!at && firstgone) { at = firstgone; replace = 1 }                                   # mảng chỉ có entry cũ của mình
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
function ours(i,   v) { v = LINE[i]; sub(/^[^\t]*\t[^\t]*\t/, "", v); gsub(/\\/, "/", v); return tolower(v) ~ RX }
function emit(   j) { for (j = 1; j <= ne; j++) if (ent[j] != "") print EV SEP "#99999" ent[j] }
'
# Lệnh hook của mình: đường dẫn tới guard-acceptance.sh|.ps1 trong <tiền tố>work-pipeline/scripts/ (mọi vị trí cài, kể cả
# tên skill cũ), hoặc guard_acceptance.py (bản python cũ). So trên lệnh đã đổi \ → / và chữ thường.
Q="'"
GUARD_RX="(^|[/\"$Q ])[^/\"$Q ]*work-pipeline/scripts/guard-acceptance\\.(sh|ps1)([\"$Q ]|\$)|(^|[/\"$Q ])guard_acceptance\\.py([\"$Q ]|\$)"

jerr() { printf 'ERROR %s %s: %s — không ghi gì; sửa file rồi chạy lại\n' "$1" "$2" "$3" >&2; }

# Đổi hook của mình trong một file cấu hình JSON. $1 = nhãn ([claude]...), $2 = file, $3 = nội dung khi file chưa có/rỗng,
# $4 = event, $5 = entry (dạng phẳng), $6 = install|uninstall, $7 = regex lệnh của mình, $8 = 1 → gỡ xong file chỉ còn
# khung rỗng ({} / {"version": 1}) thì xoá file (hooks.json riêng của Cursor/Codex; settings.json của Claude luôn giữ).
# Đọc: bỏ UTF-8 BOM; JSON không hợp lệ / cấu trúc lạ → ERROR, không ghi gì, return 1. Nội dung không đổi → không ghi.
# Ghi đè → sao lưu bản ngay trước vào <file>.bak (mỗi lần ghi, .bak luôn là trạng thái trước lần ghi gần nhất).
json_hook() {
    if [ -f "$2" ]; then awk 'NR == 1 && substr($0, 1, 3) == "\357\273\277" { $0 = substr($0, 4) } { print }' "$2" > "$TMP/in.json"
    else : > "$TMP/in.json"; fi
    if ! awk '/[^ \t\r]/ { f = 1 } END { exit !f }' "$TMP/in.json"; then   # chưa có file / file rỗng → coi như mặc định
        [ "$6" = uninstall ] && return 0
        printf '%s\n' "$3" > "$TMP/in.json"
    fi
    if ! msg=$(JSON_ROOT=object awk "$JSONCHECK" < "$TMP/in.json"); then jerr "$1" "$2" "$msg"; return 1; fi
    awk "$JSONFLAT" < "$TMP/in.json" > "$TMP/flat"
    if ! EVENT=$4 ENTRY=$5 MODE=$6 OURS=$7 awk "$JSONHOOK" "$TMP/flat" > "$TMP/hooked"; then
        jerr "$1" "$2" "$(sed 's/^ERR //' "$TMP/hooked")"; return 1
    fi
    awk "$JSONWRITE" "$TMP/flat" > "$TMP/orig.json"; awk "$JSONWRITE" "$TMP/hooked" > "$TMP/out.json"
    # Kiểm lại bản sắp ghi: không bao giờ ghi JSON hỏng đè lên cấu hình của user.
    if ! JSON_ROOT=object awk "$JSONCHECK" < "$TMP/out.json" > /dev/null; then jerr "$1" "$2" "lỗi nội bộ: JSON sinh ra không hợp lệ"; return 1; fi
    [ -f "$2" ] && cmp -s "$TMP/orig.json" "$TMP/out.json" && return 0
    if [ "$6" = uninstall ] && [ "$8" = 1 ] && ! awk -F '\t' '$1 != "" && $1 != ".version" { f = 1 } END { exit !f }' "$TMP/hooked"; then
        rm -f "$2"; return 0
    fi
    mkdir -p "$(dirname "$2")"
    if [ -f "$2" ]; then cp "$2" "$2.bak" || { jerr "$1" "$2" "không sao lưu được sang $2.bak"; return 1; }; fi
    cat "$TMP/out.json" > "$2"
}

install_hooks() {  # $1 = install|uninstall, $2 = targets
    self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
    cmd="sh $(printf '"%s"' "$self")"
    home=${GUARD_HOME:-$HOME}   # GUARD_HOME: chỉ dùng khi test, để không đụng cấu hình thật của user
    rc=0
    for t in $(printf '%s' "$2" | tr ',' ' '); do
        case $t in
            claude) file="$home/.claude/settings.json"; default='{}'; event=PreToolUse; del=0
                entry=$(printf '\034.matcher\ts\tEdit|Write|MultiEdit|NotebookEdit|Bash|PowerShell\n\034.hooks\034#0\034.type\ts\tcommand\n\034.hooks\034#0\034.command\ts\t%s --client claude' "$cmd") ;;
            cursor) file="$home/.cursor/hooks.json"; default='{"version": 1, "hooks": {}}'; event=preToolUse; del=1
                entry=$(printf '\034.command\ts\t%s --client cursor\n\034.matcher\ts\tShell|Write|Delete' "$cmd") ;;
            codex) file="$home/.codex/hooks.json"; default='{"hooks": {}}'; event=PreToolUse; del=1
                entry=$(printf '\034.matcher\ts\tBash|apply_patch\n\034.hooks\034#0\034.type\ts\tcommand\n\034.hooks\034#0\034.command\ts\t%s --client codex' "$cmd") ;;
            *) echo "[$t] bỏ qua: target không hợp lệ"; continue ;;
        esac
        json_hook "[$t]" "$file" "$default" "$event" "$entry" "$1" "$GUARD_RX" "$del" || { rc=1; continue; }
        if [ "$1" = uninstall ]; then echo "[$t] removed  $file"; else echo "[$t] hooked  $file"; fi
    done
    return $rc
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
if [ -n "$mode" ]; then install_hooks "$mode" "$targets"; exit $?
elif [ -n "$client" ]; then hook "$client"
else echo "Dùng: guard-acceptance.sh --client claude|cursor|codex | --install | --uninstall [--targets ...]"; exit 2; fi
