#!/bin/sh
# pipeline-check.sh — kiểm tra tự động cho skill sj96-work-pipeline, bản POSIX sh + awk (macOS, Linux, Git Bash).
# Cùng logic và cùng output với pipeline-check.ps1. Sửa một bản thì sửa cả bản kia và chạy tests/conformance.sh.
#
# Dùng:
#   sh pipeline-check.sh verify  <feature-dir> --stage plan|done
#   sh pipeline-check.sh verify  <feature-dir> --stage report     (việc loại B — đầu ra là báo cáo: report.md)
#   sh pipeline-check.sh freeze  <feature-dir> [--lint-only --reason "<user đồng ý gì>"]
#   sh pipeline-check.sh restart <feature-dir> --reason "<scenario nào không thể đạt, vì sao>"
#   sh pipeline-check.sh cleanup <feature-dir>
#   sh pipeline-check.sh fix     [--project <dir>] [--tail 30]     (chạy các lệnh fix.* — format, import)
#   sh pipeline-check.sh run <nhóm> [--project <dir>]           (chạy các lệnh <nhóm>.* — vd: mutation, e2e)
#   sh pipeline-check.sh steps   [--project <dir>] [--grep <từ>] [--unused]   (danh mục step + concept Gauge để dùng lại; --unused: không ai dùng)
#   sh pipeline-check.sh lint    [--project <dir>] [--scope task|full] [--tail 30]   (mặc định task — không conformance)
#   sh pipeline-check.sh verify-tests <file> [--analysis <analysis.md>]   (tài liệu test scenario — skill sj96-test-design)
#   sh pipeline-check.sh lessons <knowledge-dir>
#   sh pipeline-check.sh waves <feature-dir>             (đợt task chạy song song được: phụ thuộc + file Output)
#   sh pipeline-check.sh merge-changelog <feature-dir>   (gộp changelog/<task>.md vào changelog.md)
#   sh pipeline-check.sh next <feature-dir> [<feature-dir>...]   (việc kế tiếp theo flow.conf — chỉ đọc; dòng NEXT, RESULT next:)
# Chỉ in lỗi (và WARN), rồi 1 dòng RESULT. Exit 0 = pass, 1 = fail.

set -u
# awk chạy theo byte (C locale) để mọi bản awk (gawk, mawk, BSD awk) cho cùng kết quả với chuỗi UTF-8.
LC_ALL=C
export LC_ALL
TMP=$(mktemp -d 2>/dev/null || mktemp -d -t pipecheck)
trap 'rm -rf "$TMP"' EXIT
: > "$TMP/errs"
: > "$TMP/warns"

# Lỗi nhiều dòng được lưu thành 1 dòng (xuống dòng → \001) để đếm đúng số lỗi.
err() {
    if [ "${2:-0}" -gt 0 ] 2>/dev/null; then printf '%s:%s: %s\n' "$1" "$2" "$3"; else printf '%s: %s\n' "$1" "$3"; fi >> "$TMP/errs"
}
nerr() { grep -c '' "$TMP/errs"; }
finish() {
    sed 's/^/WARN /' "$TMP/warns"
    tr '\001' '\n' < "$TMP/errs"
    n=$(nerr)
    if [ "$n" -gt 0 ]; then echo "RESULT: FAIL ($n lỗi)"; exit 1; fi
    echo "RESULT: ${1:-PASS}"
    exit 0
}
today() { date +%Y-%m-%d; }
sha() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1
    elif command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | cut -d' ' -f1
    else openssl dgst -sha256 -r "$1" | cut -d' ' -f1; fi
}
fsize() { wc -c < "$1" | tr -d ' '; }
writable() { [ -w "$1" ]; }

# ---------- thư viện awk dùng chung ----------
AWKLIB='
function trim(s) { sub(/^[ \t\r]+/, "", s); sub(/[ \t\r]+$/, "", s); return s }
function E(name, line, msg) { if (line > 0) print name ":" line ": " msg; else print name ": " msg }
# Bỏ UTF-8 BOM ở dòng đầu file (bản PowerShell đọc bằng ReadAllLines đã tự bỏ).
function nobom(s) { sub(/^\357\273\277/, "", s); return s }
# Nạp file vào L[f, 1..N[f]]; FN[f, i] = 1 nếu dòng i thuộc code fence (``` hoặc ~~~, kể cả dòng mở/đóng):
# heading trong fence không phải heading.
function load(f, path,   line, t, fc, fl) {
    N[f] = 0
    if (path == "") return 0
    fc = ""
    while ((getline line < path) > 0) {
        sub(/\r$/, "", line); if (!N[f]) line = nobom(line)
        N[f]++; L[f, N[f]] = line
        t = line; sub(/^[ \t]+/, "", t)
        if (fc == "") {
            FN[f, N[f]] = 0
            if (match(t, /^(```+|~~~+)/)) { fc = substr(t, 1, 1); fl = RLENGTH; FN[f, N[f]] = 1 }
        } else {
            FN[f, N[f]] = 1
            if (match(t, "^" (fc == "~" ? "~" : "`") "+") && RLENGTH >= fl && trim(substr(t, RLENGTH + 1)) == "") fc = ""
        }
    }
    close(path); LOADED[f] = 1; return 1
}
# Số dấu # đầu dòng nếu là heading (theo sau là space/tab), ngược lại 0.
function hashes(line,   k) {
    if (match(line, /^#+/)) { k = RLENGTH; if (substr(line, k + 1, 1) ~ /[ \t]/) return k }
    return 0
}
# Heading cấp level của file f ở dòng i (ngoài code fence), 0 nếu không phải.
function hd(f, i) { return FN[f, i] ? 0 : hashes(L[f, i]) }
function is_heading(line, level, title,   rest) {
    if (hashes(line) != level) return 0
    rest = line; sub(/^#+[ \t]+/, "", rest)
    return index(rest, title) == 1
}
function section(f, title, level,   i, j, h) {
    for (i = 1; i <= N[f]; i++) if (!FN[f, i] && is_heading(L[f, i], level, title)) {
        for (j = i + 1; j <= N[f]; j++) { h = hd(f, j); if (h >= 1 && h <= level) break }
        SS = i; SE = j; return 1
    }
    return 0
}
function block_end(f, i, maxlevel,   j, h) {
    for (j = i + 1; j <= N[f]; j++) { h = hd(f, j); if (h >= 1 && h <= maxlevel) return j }
    return N[f] + 1
}
# Ô của dòng bảng: tách theo | nhưng không tách | trong code span (cặp backtick cùng độ dài) và \| (GFM, thành |).
# Code span không đóng → tách lại không xét backtick.
function cells(line, arr,   t, n) {
    t = trim(line)
    if (substr(t, 1, 1) != "|") return -1
    n = cells_scan(t, arr, 1)
    if (n < 0) n = cells_scan(t, arr, 0)
    return n
}
function cells_scan(t, arr, usecode,   n, i, c, cur, code, run, sep, len) {
    split("", arr); n = 0; cur = ""; code = 0; sep = 1; len = length(t)
    for (i = 2; i <= len; i++) {
        c = substr(t, i, 1); sep = 0
        if (c == "\\" && substr(t, i + 1, 1) == "|") { cur = cur "|"; i++; continue }
        if (c == "`" && usecode) {
            run = 1; while (substr(t, i + run, 1) == "`") run++
            if (!code) code = run; else if (code == run) code = 0
            cur = cur substr(t, i, run); i += run - 1; continue
        }
        if (c == "|" && !code) { arr[++n] = trim(cur); cur = ""; sep = 1; continue }
        cur = cur c
    }
    if (code) return -1
    if (!sep) arr[++n] = trim(cur)
    return n
}
function is_sep(arr, n,   i) {
    if (n < 0) return 0
    for (i = 1; i <= n; i++) if (arr[i] != "" && arr[i] !~ /^:?---+:?$/) return 0
    return 1
}
# Bảng đầu tiên trong [s, e): header → TH[1..THn], dòng → TRl[k], TRc[k,j], TRcn[k], k = 1..TRn.
function table(f, s, e,   i, j, n, c, started) {
    THn = 0; TRn = 0; split("", TH); started = 0
    for (i = s; i < e; i++) {
        split("", c); n = cells(L[f, i], c)
        if (n < 0) { if (started) break; continue }
        if (is_sep(c, n)) continue
        if (!started) { started = 1; THn = n; for (j = 1; j <= n; j++) TH[j] = c[j]; continue }
        TRn++; TRl[TRn] = i; TRcn[TRn] = n
        for (j = 1; j <= n; j++) TRc[TRn, j] = c[j]
    }
}
# Bảng đầu tiên trong [s, e) có cột bắt đầu bằng name (mục có nhiều bảng) → nạp như table(); không có → trả 0, bảng rỗng.
function table_with(f, s, e, name,   i, prev, isrow, c) {
    prev = 0
    for (i = s; i < e; i++) {
        split("", c); isrow = (cells(L[f, i], c) >= 0)
        if (isrow && !prev) { table(f, i, e); if (col(name)) return 1 }
        prev = isrow
    }
    THn = 0; TRn = 0; split("", TH)
    return 0
}
function col(name,   j) {
    for (j = 1; j <= THn; j++) if (index(tolower(TH[j]), tolower(name)) == 1) return j
    return 0
}
function cell(k, j) { return (j > 0 && j <= TRcn[k]) ? TRc[k, j] : "" }
function field(f, s, e, name,   i, k, p) {
    p = "**" name ":**"
    for (i = s; i < e; i++) { k = index(L[f, i], p); if (k) return trim(substr(L[f, i], k + length(p))) }
    return "\001"
}
# Placeholder = chỗ trống dạng template <…> dài 2–80 byte, ngoài code fence và inline code: ngay sau < là chữ cái
# (ASCII hoặc ký tự ngoài ASCII, vd <tên>, <Mô tả ...>, <ĐẠT | CHƯA ĐẠT>) hoặc đúng <...>. Không tính: < 0 hoặc >,
# thẻ HTML đã biết (<br>, <b>, <sup>, <details open>...), autolink (<https://...>), comment <!-- -->.
function is_ph(x,   n) {
    if (x == "...") return 1
    if (substr(x, 1, 1) !~ /[A-Za-z\200-\377]/) return 0
    if (x ~ /^[A-Za-z][A-Za-z0-9+.-]*:[^ \t]*$/) return 0
    n = tolower(x); sub(/[ \t\/].*$/, "", n)
    return n !~ /^(a|abbr|b|blockquote|br|center|cite|code|dd|del|details|div|dl|dt|em|font|hr|i|img|ins|kbd|li|mark|ol|p|pre|q|s|samp|small|span|strong|sub|summary|sup|table|tbody|td|th|thead|tr|u|ul|var)$/
}
# Giá trị lựa chọn của field: bỏ comment <!-- --> và phần ghi chú sau " —" hoặc " (".
function optval(v) { if (v == "\001") return ""; sub(/[ \t]*<!--.*$/, "", v); v = trim(v); sub(/[ \t]+(—|\().*$/, "", v); return v }
function placeholders(f, name,   i, s, v, inner) {
    for (i = 1; i <= N[f]; i++) {
        if (FN[f, i]) continue
        s = L[f, i]; gsub(/`[^`]*`/, "", s)
        while (match(s, /<[^<>]+>/)) {
            v = substr(s, RSTART, RLENGTH); inner = RLENGTH - 2
            if (inner >= 2 && inner <= 80 && is_ph(substr(v, 2, inner))) { E(name, i, "placeholder chưa điền: " v); break }
            s = substr(s, RSTART + RLENGTH)
        }
    }
}
# Sắp xếp key của mảng (so sánh byte = ordinal), trả về số phần tử trong out[1..n].
function sorted(arr, out,   n, k, i, j, t) {
    n = 0; split("", out)
    for (k in arr) out[++n] = k
    for (i = 2; i <= n; i++) { t = out[i]; for (j = i - 1; j >= 1 && out[j] > t; j--) out[j + 1] = out[j]; out[j + 1] = t }
    return n
}
# Glob → ERE: **/ = 0..n thư mục, ** = mọi thứ, * = trong 1 cấp, ? = 1 ký tự.
function glob2re(g,   i, c, re) {
    gsub(/\\/, "/", g); re = "^"
    for (i = 1; i <= length(g); i++) {
        c = substr(g, i, 1)
        if (c == "*" && substr(g, i + 1, 1) == "*") {
            if (substr(g, i + 2, 1) == "/") { re = re "(.*/)?"; i += 2 } else { re = re ".*"; i++ }
        }
        else if (c == "*") re = re "[^/]*"
        else if (c == "?") re = re "[^/]"
        else if (index(".+()|^$[]{}\\", c)) re = re "\\" c
        else re = re c
    }
    return re "$"
}
'

# checkpoints.md — checkpoint giữa chừng (R32): chỉ điều phối viên ghi; verify kiểm khi file có mặt.
CHECKPOINTS='
function load_flow_gates(pipe,   f, line, n, c, i, g, k, p, gt) {
    split("chay-that build dang changelog-project don release", coords, " ")
    for (i = 1; coords[i] != ""; i++) ALLOW[coords[i]] = 1
    f = ENVIRON["FLOWCONF"]; if (f == "") return
    while ((getline line < f) > 0) {
        sub(/\r$/, "", line); if (line == "" || substr(line, 1, 1) == "#" || !index(line, "|")) continue
        n = split(line, c, "|"); if (n != 11) continue
        p = trim(c[1]); if (p != pipe) continue
        for (i = 6; i <= 7; i++) {
            g = trim(c[i]); if (g == "" || g == "-") continue
            m = split(g, gs, ",")
            for (k = 1; k <= m; k++) {
                gt = trim(gs[k])
                if (index(gt, "checkpoint:") == 1) ALLOW[substr(gt, 12)] = 1
                else if (gt == "chay-that" || gt == "build" || gt == "dang" || gt == "changelog-project" || gt == "don" || gt == "release") ALLOW[gt] = 1
            }
        }
    }
    close(f)
}
function check_checkpoints(   name, cc, rc, dc, gc, ck, res, dt, pipe) {
    if (ENVIRON["F_CP"] == "") return
    name = "checkpoints.md"; load("cp", ENVIRON["F_CP"]); pipe = ENVIRON["PIPE"]
    table("cp", 1, N["cp"] + 1)
    cc = col("Checkpoint"); rc = col("Kết quả"); dc = col("Ngày"); gc = col("Ghi chú")
    if (!THn) { E(name, 0, "thiếu bảng (Checkpoint | Kết quả | Ngày | Ghi chú)"); return }
    if (!cc || !rc || !dc || !gc) { E(name, 0, "bảng thiếu cột Checkpoint, Kết quả, Ngày hoặc Ghi chú"); return }
    load_flow_gates(pipe)
    for (k = 1; k <= TRn; k++) {
        if (row_empty(k)) continue
        ck = cell(k, cc); res = cell(k, rc); dt = cell(k, dc)
        if (res != "user duyệt" && res != "user không duyệt" && res != "điều phối viên xong")
            E(name, TRl[k], "Kết quả \047" res "\047 không hợp lệ (user duyệt | user không duyệt | điều phối viên xong)")
        if (dt !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/)
            E(name, TRl[k], "Ngày \047" dt "\047 không hợp lệ (yyyy-mm-dd)")
        if (ck == "" || !(ck in ALLOW)) E(name, TRl[k], "Checkpoint \047" ck "\047 không hợp lệ cho Pipeline " pipe)
    }
}
'

# ---------- analysis.md, acceptance.md, tasks.md ----------
DOCS='
BEGIN {
    stage = ENVIRON["STAGE"]
    load("a", ENVIRON["F_A"]); load("c", ENVIRON["F_C"]); load("t", ENVIRON["F_T"]); load("l", ENVIRON["F_L"])
    cname = (ENVIRON["CNAME"] != "") ? ENVIRON["CNAME"] : "acceptance.md"
    if (stage == "tests") {
        # Tài liệu test scenario độc lập: chỉ lấy R-id từ analysis (nếu có) để kiểm độ phủ.
        if (LOADED["a"] && section("a", "5. Yêu cầu chi tiết", 2)) { table("a", SS, SE); for (k = 1; k <= TRn; k++) if (TRc[k, 1] ~ /^R[0-9]+$/) REQ[TRc[k, 1]] = 1 }
        if (LOADED["c"]) check_acceptance()
        exit
    }
    if (stage == "report") { load("r", ENVIRON["F_R"]); check_report(); exit }
    if (LOADED["a"]) check_analysis()
    if (LOADED["c"]) check_acceptance()
    if (LOADED["t"]) check_tasks()
    check_impact()
    check_arch_tasks()
    if (stage == "done" && LOADED["l"]) check_changelog()
    if (ENVIRON["F_CP"] != "") check_checkpoints()
}
# Task điều chỉnh kiến trúc (mục 6.4 "Cần điều chỉnh") phải có thật và đứng trước mọi task khác trong bảng Tổng quan:
# sửa nền trước, xây tính năng sau — không nhồi tính năng vào kiến trúc chưa đáp ứng.
function check_arch_tasks(   i, id, amax, aid, omin, oid) {
    if (!NARCHT) return
    amax = 0; omin = 0
    for (i = 1; i <= NARCHT; i++) {
        id = ARCHT[i]
        if (!(id in TASK)) { E("analysis.md", ARCHL, id " ở \047Điều chỉnh\047 (mục 6.4) không có trong tasks.md"); continue }
        if (TORD[id] > amax) { amax = TORD[id]; aid = id }
        ISARCH[id] = 1
    }
    for (id in TASK) if (!(id in ISARCH) && (!omin || TORD[id] < omin)) { omin = TORD[id]; oid = id }
    if (amax && omin && amax > omin) E("tasks.md", 0, "task điều chỉnh kiến trúc " aid " phải đứng trước task tính năng " oid " trong bảng Tổng quan (mục 6.4: sửa nền trước)")
}
# Mỗi phụ thuộc bị ảnh hưởng phải có bằng chứng tìm và được xử lý: task cập nhật (T<n>) hoặc
# scenario regression (TS-<n>) có thật. Tách token theo ký tự ngoài [A-Za-z0-9-] để giống bản PowerShell.
function check_impact(   i, c, n, tok, j, ids) {
    for (i = 1; i <= NIMP; i++) {
        if (IMP_C[i] == "") { E("analysis.md", IMP_L[i], "dòng ảnh hưởng thiếu \047Thay đổi\047"); continue }
        c = IMP_C[i]
        if (IMP_E[i] == "") E("analysis.md", IMP_L[i], "\047" c "\047 thiếu bằng chứng tìm phụ thuộc")
        if (index(c, "Không") == 1) continue
        n = split(IMP_H[i], tok, /[^A-Za-z0-9-]+/); ids = 0
        for (j = 1; j <= n; j++) {
            if (tok[j] !~ /^(TS-[0-9]+|T[0-9]+)$/) continue
            ids++
            if (substr(tok[j], 1, 3) == "TS-" ? !(tok[j] in SCN) : !(tok[j] in TASK)) E("analysis.md", IMP_L[i], tok[j] " ở cột Xử lý không tồn tại")
        }
        if (!ids) E("analysis.md", IMP_L[i], "\047" c "\047 chưa có task cập nhật hoặc scenario regression (T<n>/TS-<n>) ở cột Xử lý")
    }
}
# "xóa" và "xoá" là hai cách viết cùng một từ → quy về một.
function normop(s) { s = trim(s); gsub(/xóa/, "xoá", s); return s }
# Mỗi thay đổi thực tế phải: thuộc task có thật, đúng thao tác, có nguồn truy ngược; khớp kế hoạch task;
# và khớp ổ đĩa (tạo/sửa → file còn, xoá → file không còn; tính theo thao tác cuối cùng của mỗi file).
# Hệ thống file không phân biệt hoa/thường (FSCI = 1: Windows, macOS mặc định) → so đường dẫn không phân biệt hoa/thường
# (chữ ASCII), để đổi tên chỉ khác hoa/thường (xoá src/Foo.ts + tạo src/foo.ts) không bị báo "file vẫn còn".
function check_changelog(   ct, co, cp, cw, k, tid, op, p, why, key, logged, last, order, n, j, s, path, line, r, exists, pk, disp) {
    table("l", 1, N["l"] + 1)
    ct = col("Task"); co = col("Thao tác"); cp = col("Đường dẫn"); cw = col("Vì sao"); n = 0
    for (k = 1; k <= TRn; k++) {
        tid = cell(k, ct); op = normop(cell(k, co)); why = cell(k, cw); p = cell(k, cp)
        if (match(p, /`[^`]+`/)) p = substr(p, RSTART + 1, RLENGTH - 2)
        if (tid == "" || op == "" || p == "") { E("changelog.md", TRl[k], "dòng thiếu Task, Thao tác hoặc Đường dẫn"); continue }
        if (!(tid in TASK)) E("changelog.md", TRl[k], tid " không có trong bảng Tổng quan của tasks.md")
        if (op != "tạo" && op != "sửa" && op != "xoá") { E("changelog.md", TRl[k], "thao tác \047" op "\047 không hợp lệ (tạo | sửa | xoá)"); continue }
        if (why !~ /[A-Z]+-?[0-9]+|Phát sinh|user (yêu cầu|quyết định|đồng ý)/) E("changelog.md", TRl[k], p " thiếu nguồn ở cột Vì sao (R-/TS-/B-/rule ID, \047Phát sinh: ...\047, \047user yêu cầu|quyết định|đồng ý ...\047)")
        # Scenario là thứ bảo đảm hệ thống đúng thiết kế: chỉ sửa/xoá khi yêu cầu đổi (R-/BR-), theo scenario của
        # acceptance (TS-) hoặc user quyết định — không vì test không pass.
        if ((op == "sửa" || op == "xoá") && (p ~ /\.spec$/ || p ~ /\.cpt$/ || p ~ /test-scenarios\.md$/) && why !~ /(^|[^A-Za-z])R[0-9]+|BR-[0-9]+|TS-[0-9]+|user (yêu cầu|quyết định|đồng ý)/)
            E("changelog.md", TRl[k], op " " p ": scenario chỉ được sửa/xoá khi yêu cầu thay đổi — ghi R-/BR-/TS- hoặc \047user yêu cầu|quyết định|đồng ý ...\047 ở cột Vì sao (không sửa vì test không pass)")
        key = tid "|" op "|" p; logged[key] = 1
        if (!(key in PLAN) && index(why, "Phát sinh") == 0) E("changelog.md", TRl[k], op " " p " ngoài kế hoạch " tid " — ghi \047Phát sinh: <lý do>\047 ở cột Vì sao")
        pk = ENVIRON["FSCI"] ? tolower(p) : p
        if (!(pk in last)) order[++n] = pk
        last[pk] = op; disp[pk] = p
    }
    for (j = 1; j <= NPLAN; j++) if (!(PLANORD[j] in logged)) { split(PLANORD[j], s, "|"); E("changelog.md", 0, s[1] " kế hoạch " s[2] " " s[3] " chưa có trong changelog") }
    if (ENVIRON["ROOT"] == "") return
    for (j = 1; j <= n; j++) {
        pk = order[j]; p = disp[pk]; path = ENVIRON["ROOT"] "/" p
        if (last[pk] != "xoá" && ENVIRON["COUT"] != "") print p > ENVIRON["COUT"]
        r = (getline line < path); close(path); exists = (r >= 0)
        if (last[pk] == "xoá" && exists) E(p, 0, "changelog ghi xoá nhưng file vẫn còn")
        else if (last[pk] != "xoá" && !exists) E(p, 0, "changelog ghi " last[pk] " nhưng file không tồn tại")
    }
}
# Mục có nội dung thật: ít nhất 1 dòng không trống, không phải gạch đầu dòng rỗng, không phải heading.
function filled(f, s, e,   i, t) {
    for (i = s + 1; i < e; i++) { t = trim(L[f, i]); if (t != "" && t != "-" && substr(t, 1, 1) != "#") return 1 }
    return 0
}
# Mục báo cáo có nội dung thật: dòng chữ (không tính heading, gạch đầu dòng rỗng, comment <!-- -->) hoặc dòng dữ liệu
# bảng có ô không rỗng — header bảng không tính (bảng template chưa điền là mục rỗng).
function has_content(f, s, e,   i, t, c, n, j, inc, hdr) {
    inc = 0; hdr = 0
    for (i = s + 1; i < e; i++) {
        t = trim(L[f, i])
        if (inc) { if (index(t, "-->")) inc = 0; continue }
        if (substr(t, 1, 4) == "<!--") { if (!index(t, "-->")) inc = 1; continue }
        split("", c); n = cells(L[f, i], c)
        if (n >= 0) {
            if (is_sep(c, n)) continue
            if (!hdr) { hdr = 1; continue }
            for (j = 1; j <= n; j++) if (c[j] != "") return 1
            continue
        }
        hdr = 0
        if (t == "" || t == "-" || substr(t, 1, 1) == "#") continue
        return 1
    }
    return 0
}
function row_empty(k,   j) { for (j = 1; j <= TRcn[k]; j++) if (TRc[k, j] != "") return 0; return 1 }
# Việc loại B — đầu ra là báo cáo (verify --stage report): analysis.md chỉ cần mục 1–3 (Phân tích: đầy đủ như verify
# plan); report.md đủ các mục ## bắt buộc của loại, mỗi mục có nội dung, không còn placeholder; vài mục phải là bảng.
function check_report(   n, s, nm, i, req, sec, k, c, v, j, cols) {
    if (LOADED["a"]) {
        if (ENVIRON["PIPE0"] == "Phân tích") check_analysis()
        else {
            placeholders("a", "analysis.md")
            n = split("1. Mục tiêu|2. Phạm vi|3. ", s, "|"); split("1. Mục tiêu|2. Phạm vi|3. Góc nhìn người dùng", nm, "|")
            for (i = 1; i <= n; i++) {
                if (!section("a", s[i], 2)) E("analysis.md", 0, "thiếu mục \047## " nm[i] "\047" (i == 3 ? " (người đọc báo cáo: ai đọc, đọc để quyết định gì)" : ""))
                else if (!has_content("a", SS, SE)) E("analysis.md", SS, "mục \047" nm[i] "\047 trống")
            }
            check_scope_fields()
        }
    }
    if (!LOADED["r"]) return
    if (PIPE == "Sự cố") req = "Tóm tắt|Ảnh hưởng|Timeline|Root cause|Giảm nhẹ|Action items"
    else if (PIPE == "Release") req = "Phạm vi|Regression|Go/No-go|Triển khai|Theo dõi sau triển khai|Rollback"
    else if (PIPE == "Review") req = "Phạm vi review|Phát hiện|Kết luận"
    else if (PIPE == "Kiểm thử") req = "Build và môi trường|Phạm vi|Kết quả|Lỗi|Đề xuất go/no-go"
    else if (PIPE == "Audit bảo mật") req = "Phạm vi|Phương pháp|Phát hiện|Kết luận"
    else if (PIPE == "Lập kế hoạch") req = "Hạng mục|Ước lượng|Phụ thuộc|Rủi ro"
    else return
    placeholders("r", "report.md")
    n = split(req, s, "|")
    for (i = 1; i <= n; i++) {
        if (!section("r", s[i], 2)) { E("report.md", 0, "thiếu mục \047## " s[i] "\047 (bắt buộc cho Pipeline " PIPE ")"); continue }
        if (!has_content("r", SS, SE)) { E("report.md", SS, "mục \047" s[i] "\047 trống"); continue }
        sec = SS; table("r", SS, SE)
        if (PIPE == "Sự cố" && s[i] == "Action items") {
            c = col("Hạng mục")
            if (!THn || !c) { E("report.md", sec, "mục \047Action items\047 phải là bảng có cột \047Hạng mục\047"); continue }
            for (k = 1; k <= TRn; k++) if (!row_empty(k) && cell(k, c) == "") E("report.md", TRl[k], "action item thiếu \047Hạng mục\047")
        }
        else if ((PIPE == "Review" || PIPE == "Audit bảo mật") && s[i] == "Phát hiện") {
            c = col("Mức")
            if (!THn || !c) { E("report.md", sec, "mục \047Phát hiện\047 phải là bảng có cột \047Mức\047 (S1–S4)"); continue }
            for (k = 1; k <= TRn; k++) if (!row_empty(k) && cell(k, c) !~ /^S[1-4]$/) E("report.md", TRl[k], "mức \047" cell(k, c) "\047 không hợp lệ (S1–S4)")
        }
        else if (PIPE == "Review" && s[i] == "Kết luận") {
            v = optval(field("r", sec, SE, "Kết luận"))
            if (v != "ĐẠT" && v != "CHƯA ĐẠT") E("report.md", sec, "mục \047Kết luận\047 thiếu \047**Kết luận:** ĐẠT | CHƯA ĐẠT\047")
        }
        else if (PIPE == "Kiểm thử" && s[i] == "Kết quả") {
            if (!THn) { E("report.md", sec, "mục \047Kết quả\047 phải là bảng có cột \047PASS\047, \047FAIL\047, \047BLOCKED\047"); continue }
            split("PASS|FAIL|BLOCKED", cols, "|")
            for (j = 1; j <= 3; j++) if (!col(cols[j])) E("report.md", sec, "bảng \047Kết quả\047 thiếu cột \047" cols[j] "\047")
        }
        else if (PIPE == "Lập kế hoạch" && s[i] == "Ước lượng") {
            c = col("Căn cứ")
            if (!THn || !c) { E("report.md", sec, "mục \047Ước lượng\047 phải là bảng có cột \047Căn cứ\047"); continue }
            for (k = 1; k <= TRn; k++) if (!row_empty(k) && cell(k, c) == "") E("report.md", TRl[k], "ước lượng \047" TRc[k, 1] "\047 thiếu \047Căn cứ\047")
        }
    }
}
# Trải nghiệm thực tế của người dùng: hiện tại (quan sát thật, có bằng chứng) và mong muốn — từng thao tác người dùng
# làm, thấy gì, trải nghiệm ra sao. Việc không có người dùng thao tác ghi '\''Không áp dụng — <lý do>'\''.
function check_experience(needs,   m, sx, i, asis, sec, v, uc, dc, sc, ec, k, u, n, covered) {
    m = split("3.3 Trải nghiệm hiện tại|3.4 Trải nghiệm mong muốn", sx, "|")
    for (i = 1; i <= m; i++) {
        if (!section("a", sx[i], 3)) { E("analysis.md", 0, "thiếu mục \047### " sx[i] "\047"); continue }
        if (not_applicable("a", SS, SE)) continue
        asis = (i == 1); sec = SS
        if (asis) { v = field("a", SS, SE, "Quan sát bằng"); if (v == "\001" || v == "") E("analysis.md", sec, "mục 3.3 thiếu \047Quan sát bằng\047 (chạy app/ARTEMIS, trình duyệt, log, ticket, user kể — kèm bằng chứng)") }
        table("a", SS, SE); uc = col("U"); dc = col("Người dùng làm"); sc = col("Thấy"); ec = col("Trải nghiệm"); n = 0; split("", covered)
        for (k = 1; k <= TRn; k++) {
            u = cell(k, uc)
            if (u !~ /^U[0-9]+$/) continue
            n++
            if (!(u in needs)) E("analysis.md", TRl[k], u " ở mục " substr(sx[i], 1, 3) " không có trong mục 3.2"); else covered[u] = 1
            if (cell(k, dc) == "") E("analysis.md", TRl[k], "bước của " u " thiếu thao tác thực tế (Người dùng làm: bấm/nhập/chọn/chờ...)")
            if (cell(k, sc) == "") E("analysis.md", TRl[k], "bước của " u " thiếu điều người dùng thấy/nhận được")
            if (!asis && cell(k, ec) == "") E("analysis.md", TRl[k], "bước của " u " thiếu trải nghiệm mong muốn (đo được: số bước, thời gian, điều người dùng hiểu)")
        }
        if (asis) { if (!n) E("analysis.md", sec, "mục 3.3 chưa có bước nào — người dùng đang làm gì hôm nay (chưa có tính năng: họ làm thay bằng cách nào)") }
        else for (u in needs) if (!(u in covered)) E("analysis.md", needs[u], u " chưa có bước trải nghiệm mong muốn ở mục 3.4")
    }
}
# Mức độ ảnh hưởng của thay đổi lên hệ thống (mục 7) — bắt buộc cho sửa lỗi (bug-*) và refactor (refactor-*).
function check_system_impact(slug,   sec, ac, lc, ec, k, j, n, asp, lv, a, known, level, idx, max, seen, total, levels) {
    n = split("Phạm vi hệ thống|Người dùng|Dữ liệu|Tiền / bảo mật|Tương thích|Hiệu năng|Vận hành & rollback", asp, "|")
    split("Thấp|Trung bình|Cao|Nghiêm trọng", levels, "|")
    if (!section("a", "Mức độ ảnh hưởng hệ thống", 3)) {
        if (index(slug, "bug-") == 1 || index(slug, "refactor-") == 1 || PIPE == "Sửa lỗi" || PIPE == "Refactor" || PIPE == "Dọn dẹp") E("analysis.md", 0, "thiếu mục \047### Mức độ ảnh hưởng hệ thống\047 (bắt buộc cho sửa lỗi/refactor/dọn dẹp)")
        else if (PIPE == "Nâng cấp" || PIPE == "Migration" || PIPE == "Hạ tầng" || PIPE == "Gỡ tính năng" || PIPE == "Sửa dữ liệu") E("analysis.md", 0, "thiếu mục \047### Mức độ ảnh hưởng hệ thống\047 (bắt buộc cho Pipeline " PIPE ")")
        return
    }
    sec = SS; table_with("a", SS, SE, "Khía cạnh"); ac = col("Khía cạnh"); lc = col("Mức"); ec = col("Căn cứ"); max = 0
    for (k = 1; k <= TRn; k++) {
        a = cell(k, ac); known = ""
        for (j = 1; j <= n; j++) if (index(a, asp[j]) == 1) { known = asp[j]; break }
        if (known == "") continue
        seen[known] = 1; level = cell(k, lc); idx = 0
        for (j = 1; j <= 4; j++) if (level == levels[j]) idx = j
        if (!idx) E("analysis.md", TRl[k], "\047" known "\047 mức \047" level "\047 không hợp lệ (Thấp | Trung bình | Cao | Nghiêm trọng)")
        else if (idx > max) max = idx
        if (cell(k, ec) == "") E("analysis.md", TRl[k], "\047" known "\047 thiếu căn cứ")
    }
    for (j = 1; j <= n; j++) if (!(asp[j] in seen)) E("analysis.md", sec, "thiếu khía cạnh \047" asp[j] "\047 trong bảng mức độ ảnh hưởng hệ thống")
    IMPMAX = max
    if (!max) return
    section("a", "Mức độ ảnh hưởng hệ thống", 3)
    total = field("a", SS, SE, "Mức tổng"); if (total == "\001") total = ""
    if (total != levels[max]) E("analysis.md", sec, "Mức tổng \047" total "\047 phải bằng mức cao nhất của các khía cạnh (" levels[max] ")")
    if (max >= 3) { v = field("a", SS, SE, "Biện pháp"); if (v == "\001" || v == "") E("analysis.md", sec, "mức " levels[max] " cần \047Biện pháp\047 (flag/canary, kế hoạch rollback đã thử, theo dõi sau triển khai...)") }
}
# Dòng nội dung đầu tiên bắt đầu bằng "Không áp dụng" → việc không có code, miễn các field.
function not_applicable(f, s, e,   i, t) {
    for (i = s + 1; i < e; i++) {
        t = trim(L[f, i]); if (t == "" || t == "-") continue
        if (substr(t, 1, 2) == "- ") t = trim(substr(t, 3))
        return index(t, "Không áp dụng") == 1
    }
    return 0
}
function check_analysis(   n, i, s, sec, ac, ans, k, id, ch, ev, hd, st, ok, nc, v, pos, before, after, u, needs, served, oc, mc, o, cnt, nf, fs, gc, xc, g, x, qc, pc, q) {
    placeholders("a", "analysis.md")
    n = split("1. Mục tiêu|2. Phạm vi|3. Góc nhìn người dùng|4. Luồng nghiệp vụ|5. Yêu cầu chi tiết|6. Phân tích theo tầng|7. Ảnh hưởng kỹ thuật|8. Output đạt được|9. Mâu thuẫn|10. Giả định|11. Lesson áp dụng|12. Câu hỏi mở", s, "|")
    for (i = 1; i <= n; i++) if (!section("a", s[i], 2)) E("analysis.md", 0, "thiếu mục \047## " s[i] "\047")
    check_scope_fields()
    # Góc nhìn người dùng: mỗi nhu cầu U<n> là câu chuyện người dùng + cách người dùng thấy là thành công.
    if (section("a", "3. Góc nhìn người dùng", 2)) {
        if (!section("a", "3.2 Nhu cầu", 3)) E("analysis.md", 0, "thiếu mục \047### 3.2 Nhu cầu\047 (bảng U1, U2... — câu chuyện người dùng)")
        else {
            sec = SS; table("a", SS, SE); st = col("Câu chuyện"); ok = col("Thành công")
            for (k = 1; k <= TRn; k++) {
                id = TRc[k, 1]
                if (id !~ /^U[0-9]+$/) continue
                if (id in needs) { E("analysis.md", TRl[k], "trùng ID " id); continue }
                needs[id] = TRl[k]
                if (cell(k, st) == "") E("analysis.md", TRl[k], id " thiếu câu chuyện người dùng (Là <vai trò>, tôi muốn <làm gì>, để <đạt gì>)")
                if (cell(k, ok) == "") E("analysis.md", TRl[k], id " thiếu tiêu chí thành công theo góc nhìn người dùng")
            }
            if (!length_of(needs)) E("analysis.md", sec, "chưa có nhu cầu người dùng nào (U1, U2...)")
        }
        check_experience(needs)
    }
    if (section("a", "5. Yêu cầu chi tiết", 2)) {
        sec = SS; table("a", SS, SE); ac = col("Acceptance"); nc = col("Nhu cầu")
        if (THn && !nc) E("analysis.md", sec, "bảng yêu cầu thiếu cột \047Nhu cầu\047 (U-id hoặc \047kỹ thuật\047)")
        for (k = 1; k <= TRn; k++) {
            id = TRc[k, 1]
            if (id !~ /^R[0-9]+$/) continue
            if (id in REQ) E("analysis.md", TRl[k], "trùng ID " id)
            REQ[id] = 1
            if (cell(k, 2) == "") E("analysis.md", TRl[k], id " thiếu nội dung yêu cầu")
            if (cell(k, ac) == "") E("analysis.md", TRl[k], id " thiếu acceptance criteria")
            if (!nc) continue
            # Yêu cầu truy về nhu cầu người dùng (U-id có ranh giới từ); yêu cầu thuần kỹ thuật ghi '\''kỹ thuật'\''.
            v = cell(k, nc); pos = 0; cnt = 0
            while (match(substr(v, pos + 1), /U[0-9]+/)) {
                before = substr(v, pos + RSTART - 1, 1); after = substr(v, pos + RSTART + RLENGTH, 1)
                if ((pos + RSTART == 1 || before !~ /[A-Za-z0-9_]/) && after !~ /[A-Za-z0-9_]/) {
                    u = substr(v, pos + RSTART, RLENGTH); cnt++
                    if (!(u in needs)) E("analysis.md", TRl[k], id " tham chiếu " u " không có trong mục 3.2"); else served[u] = 1
                }
                pos += RSTART + RLENGTH - 1
            }
            if (!cnt && index(v, "kỹ thuật") == 0) E("analysis.md", TRl[k], id " chưa gắn nhu cầu người dùng (U-id) hoặc \047kỹ thuật\047")
        }
        if (!length_of(REQ)) E("analysis.md", sec, "không có requirement nào (R1, R2...)")
        for (u in needs) if (!(u in served)) E("analysis.md", needs[u], u " chưa có yêu cầu nào (R) đáp ứng")
    }
    # Phân tích theo tầng: đầu vào = yêu cầu + code base hiện tại (6.0); mỗi tầng ghi Hiện tại (rút từ code) và
    # Theo yêu cầu. Việc không có code ghi '\''Không áp dụng — <lý do>'\'', không để trống.
    if (section("a", "6. Phân tích theo tầng", 2)) {
        n = split("6.0 Code base hiện tại|6.1 Kiến trúc|6.2 Hệ thống|6.3 Logic", s, "|")
        for (i = 1; i <= n; i++) {
            if (!section("a", s[i], 3)) { E("analysis.md", 0, "thiếu mục \047### " s[i] "\047"); continue }
            if (!filled("a", SS, SE)) { E("analysis.md", SS, "mục " s[i] " trống — phân tích hoặc ghi \047Không áp dụng — <lý do>\047"); continue }
            if (not_applicable("a", SS, SE)) continue
            nf = split(i == 1 ? "Phiên bản|Đã đọc" : "Hiện tại|Theo yêu cầu", fs, "|")
            for (k = 1; k <= nf; k++) { v = field("a", SS, SE, fs[k]); if (v == "\001" || v == "") E("analysis.md", SS, "mục " s[i] " thiếu \047" fs[k] "\047") }
        }
        check_arch()
    }
    if (section("a", "8. Output đạt được", 2)) {
        sec = SS; table("a", SS, SE); oc = col("Output"); mc = col("Đo bằng"); cnt = 0
        for (k = 1; k <= TRn; k++) {
            o = cell(k, oc); if (o == "") continue
            cnt++
            if (cell(k, mc) == "") E("analysis.md", TRl[k], "output \047" o "\047 thiếu cách đo (Đo bằng)")
        }
        if (!cnt) E("analysis.md", sec, "mục 8 chưa có output nào (Output | Người dùng nhận được | Đo bằng | ...)")
    }
    check_system_impact(ENVIRON["SLUG"])
    if (section("a", "7. Ảnh hưởng kỹ thuật", 2)) {
        sec = SS; table("a", SS, SE)
        ch = col("Thay đổi"); ev = col("Bằng chứng"); hd = col("Xử lý")
        if (!ch || !hd) E("analysis.md", sec, "thiếu bảng ảnh hưởng (Thay đổi | Phụ thuộc bị ảnh hưởng | Bằng chứng | Xử lý)")
        else {
            for (k = 1; k <= TRn; k++) { NIMP++; IMP_L[NIMP] = TRl[k]; IMP_C[NIMP] = cell(k, ch); IMP_E[NIMP] = cell(k, ev); IMP_H[NIMP] = cell(k, hd) }
            if (!NIMP) E("analysis.md", sec, "bảng ảnh hưởng trống — không đụng phần có sẵn thì ghi 1 dòng \047Không ảnh hưởng phần có sẵn\047 kèm bằng chứng")
        }
    }
    # Không tự giả định: giả định phải có xác nhận (nguồn hoặc user + ngày); thiếu thông tin thì hỏi user kèm đề xuất trả lời.
    if (section("a", "10. Giả định", 2)) {
        for (i = SS + 1; i < SE; i++) if (L["a", i] ~ /^[ \t]*[-*][ \t]+[^ \t]/) E("analysis.md", i, "giả định phải ghi trong bảng có cột \047Xác nhận\047 (nguồn hoặc user + ngày) — chưa xác nhận thì chuyển thành câu hỏi ở mục 12")
        table("a", SS, SE); gc = col("Giả định"); xc = col("Xác nhận")
        for (k = 1; k <= TRn; k++) {
            g = cell(k, gc); if (g == "") continue
            x = cell(k, xc)
            if (x == "") E("analysis.md", TRl[k], "giả định chưa được xác nhận: " g " — hỏi user (mục 12), không tự giả định")
            else if (x !~ /user[^|]*[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]|https?:\/\/|[A-Z][A-Z0-9]*-[0-9]+|(^|[^A-Za-z])R[0-9]+|Jira|Figma|Confluence|\.md/) E("analysis.md", TRl[k], "xác nhận \047" x "\047 không chỉ ra nguồn (R-id, Jira key, link, file) hay \047user ... YYYY-MM-DD\047")
        }
    }
    if (section("a", "12. Câu hỏi mở", 2)) {
        sec = SS; table("a", SS, SE); qc = col("Câu hỏi"); pc = col("Đề xuất"); ans = col("Trả lời")
        if (THn && !pc) E("analysis.md", sec, "bảng câu hỏi mở thiếu cột \047Đề xuất trả lời\047")
        for (k = 1; k <= TRn; k++) {
            q = cell(k, qc); if (q == "") continue
            if (pc && cell(k, pc) == "") E("analysis.md", TRl[k], "câu hỏi mở thiếu đề xuất trả lời (2–4 phương án, khuyến nghị đứng đầu): " q)
            if (cell(k, ans) == "") E("analysis.md", TRl[k], "câu hỏi mở chưa có trả lời của user: " q)
        }
    }
    # Bắt đầu lại (acceptance v2+): phân tích mới phải mang theo yêu cầu gốc và cái đã làm sai làm ví dụ.
    ver = 0
    if (LOADED["c"]) for (i = 1; i <= N["c"]; i++) if (match(L["c", i], /\*\*Version:\*\*[ \t]*v[0-9]+/)) { v = substr(L["c", i], RSTART, RLENGTH); sub(/^.*v/, "", v); ver = v + 0; break }
    if (ver > 1) {
        if (!section("a", "13. Lần làm trước", 2)) E("analysis.md", 0, "thiếu mục \047## 13. Lần làm trước\047 (acceptance v" ver ": bắt đầu lại phải ghi yêu cầu ban đầu + ví dụ sai)")
        else {
            sec = SS; n = split("Yêu cầu ban đầu|Ví dụ sai|Vì sao sai|Điều chỉnh", s, "|")
            for (i = 1; i <= n; i++) { v = field("a", SS, SE, s[i]); if (v == "\001" || v == "") E("analysis.md", sec, "mục 13 thiếu \047" s[i] "\047") }
        }
    }
    need_reviews()
}
# Pipeline hợp lệ ở mục 2 (đúng chữ của hợp đồng pipeline): 8 loại gốc + loại A mới (có triển khai, đi đủ 8 bước) +
# loại B (đầu ra là báo cáo, kiểm bằng verify --stage report).
# PFX: tiền tố slug ↔ Pipeline. Hai mục đầu (bug-, refactor-) chỉ một chiều (slug có tiền tố → đúng Pipeline); các mục
# sau hai chiều (Pipeline loại mới cũng bắt buộc slug đúng tiền tố). Tiền tố chỉ khớp ở đầu slug (rm-, ui-, rv-...).
function pipe_lists() {
    PIPES_B = "Sự cố|Release|Phân tích|Review|Kiểm thử|Audit bảo mật|Lập kế hoạch"
    PIPES = "Feature|Sửa lỗi|Refactor|Tài liệu|Thiết kế test|Automation|Spike|Dọn dẹp|Nâng cấp|Migration|Hạ tầng|Gỡ tính năng|Hiệu năng|Sửa dữ liệu|UI từ thiết kế|Thiết kế UI/UX|" PIPES_B
    PIPELIST = PIPES; gsub(/\|/, " | ", PIPELIST)
    PFX = "bug-=Sửa lỗi|refactor-=Refactor|dep-=Nâng cấp|mig-=Migration|ops-=Hạ tầng|rm-=Gỡ tính năng|perf-=Hiệu năng|data-=Sửa dữ liệu|ui-=UI từ thiết kế|ux-=Thiết kế UI/UX|doc-=Tài liệu|auto-=Automation|housekeeping-=Dọn dẹp|test-=Thiết kế test|inc-=Sự cố|rel-=Release|req-=Phân tích|rv-=Review|run-=Kiểm thử|sec-=Audit bảo mật|plan-=Lập kế hoạch"
}
# Mục 2: loại việc (pipeline) và hai cờ quyết định chuyên gia nào phải review kế hoạch.
# Việc loại B (verify --stage report, trừ Phân tích): chỉ bắt buộc Pipeline; Tính năng có thì phải là slug.
function check_scope_fields(   sec, ok, n, a, j, slug, np, pp, k, pre, pv, hit, light) {
    if (!section("a", "2. Phạm vi", 2)) return
    sec = SS; slug = ENVIRON["SLUG"]; pipe_lists()
    PIPE = optval(field("a", SS, SE, "Pipeline")); UIUX = optval(field("a", SS, SE, "Đổi UI/UX")); TECH = optval(field("a", SS, SE, "Công nghệ mới"))
    n = split(PIPES, a, "|"); ok = 0
    for (j = 1; j <= n; j++) if (PIPE == a[j]) ok = 1
    if (PIPE == "") E("analysis.md", sec, "mục 2 thiếu \047Pipeline\047 (" PIPELIST ")")
    else if (!ok) { E("analysis.md", sec, "Pipeline \047" PIPE "\047 không hợp lệ (" PIPELIST ")"); PIPE = "" }
    else {
        np = split(PFX, pp, "|"); hit = 0
        for (j = 1; j <= np; j++) {
            k = index(pp[j], "="); pre = substr(pp[j], 1, k - 1); pv = substr(pp[j], k + 1)
            if (index(slug, pre) == 1) { hit = 1; if (PIPE != pv) E("analysis.md", sec, "slug " pre "* phải có Pipeline \047" pv "\047"); break }
        }
        if (!hit) for (j = 3; j <= np; j++) {
            k = index(pp[j], "="); pre = substr(pp[j], 1, k - 1); pv = substr(pp[j], k + 1)
            if (PIPE == pv) E("analysis.md", sec, "Pipeline \047" PIPE "\047 phải dùng slug " pre "* (hồ sơ \047" slug "\047)")
        }
    }
    light = (ENVIRON["STAGE"] == "report" && PIPE != "Phân tích")
    if (light) UIUX = TECH = ""
    else {
        if (UIUX != "Có" && UIUX != "Không") { E("analysis.md", sec, "mục 2 thiếu \047Đổi UI/UX: Có | Không\047"); UIUX = "" }
        if (TECH != "Có" && TECH != "Không") { E("analysis.md", sec, "mục 2 thiếu \047Công nghệ mới: Có | Không\047"); TECH = "" }
    }
    # Tính năng = thư mục spec = tag tính năng của spec; slug hồ sơ có thể khác (bug-*, refactor-*, auto-*...).
    FEAT = optval(field("a", sec, SE, "Tính năng")); gsub(/`/, "", FEAT)
    if (FEAT == "") { if (!light) E("analysis.md", sec, "mục 2 thiếu \047Tính năng\047 (slug tính năng = thư mục spec = tag; Feature: trùng slug hồ sơ)") }
    else if (FEAT !~ /^[a-z0-9]+(-[a-z0-9]+)*$/) E("analysis.md", sec, "Tính năng \047" FEAT "\047 phải là slug [a-z0-9-]")
    else if (PIPE == "Feature" && FEAT != ENVIRON["SLUG"]) E("analysis.md", sec, "Pipeline Feature: Tính năng \047" FEAT "\047 phải trùng slug hồ sơ \047" ENVIRON["SLUG"] "\047")
    # Field lựa chọn mục 2 (R31): kiểm giá trị khi có, không bắt buộc khi thiếu.
    v = optval(field("a", sec, SE, "Kiểm bằng")); if (v != "" && v != "unit test" && v != "Gauge") E("analysis.md", sec, "field \047Kiểm bằng\047 giá trị \047" v "\047 không hợp lệ (unit test | Gauge)")
    v = optval(field("a", sec, SE, "Khám phá")); if (v != "" && v != "cùng phân tích" && v != "cùng bước 3") E("analysis.md", sec, "field \047Khám phá\047 giá trị \047" v "\047 không hợp lệ (cùng phân tích | cùng bước 3)")
    v = optval(field("a", sec, SE, "Nguồn scenario")); if (v != "" && v != "acceptance" && v != "test-scenarios") E("analysis.md", sec, "field \047Nguồn scenario\047 giá trị \047" v "\047 không hợp lệ (acceptance | test-scenarios)")
    v = optval(field("a", sec, SE, "Thư mục spike")); if (v != "" && v !~ /^docs\/spikes\/[0-9]{8}-[a-z0-9-]+\/$/) E("analysis.md", sec, "field \047Thư mục spike\047 giá trị \047" v "\047 không hợp lệ (docs/spikes/<yyyymmdd>-<slug>/)")
    v = optval(field("a", sec, SE, "Lăng kính")); if (v != "") {
        n = split(v, lx, /[ \t]*,[ \t]*/); ok = 0
        for (j = 1; j <= n; j++) {
            id = trim(lx[j]); if (id == "") continue
            if (id != "solution-architect" && id != "technical-consultant" && id != "ui-ux-engineer" && id != "tech-lead" && id != "qc-manager" && id != "security-auditor") {
                E("analysis.md", sec, "field \047Lăng kính\047 giá trị \047" id "\047 không hợp lệ (ID lăng kính)")
            } else ok = 1
        }
        if (!ok) E("analysis.md", sec, "field \047Lăng kính\047 trống sau khi bỏ khoảng trắng")
    }
}
# 6.4 Độ phù hợp kiến trúc: kiến trúc tổng thể có chứa được thay đổi (và mở rộng sau này) không — không nhồi thay đổi
# vào kiến trúc thiếu ổn định. Chưa đáp ứng → điều chỉnh trước (ADR + task đứng đầu) hoặc thiết kế lại (feature tiền đề).
function check_arch(   sec, e, tc, dc, cc, k, j, n, cr, c, known, v, gap, seen, kl, adj, p, path, line, r, pre, fz, incur, done, t, tok, m) {
    if (!section("a", "6.4 Độ phù hợp kiến trúc", 3)) { E("analysis.md", 0, "thiếu mục \047### 6.4 Độ phù hợp kiến trúc\047"); return }
    sec = SS; e = SE
    if (!filled("a", SS, SE)) { E("analysis.md", sec, "mục 6.4 Độ phù hợp kiến trúc trống — đánh giá hoặc ghi \047Không áp dụng — <lý do>\047"); return }
    if (not_applicable("a", SS, SE)) {
        if (PIPE == "Feature" || PIPE == "Refactor") E("analysis.md", sec, "mục 6.4 bắt buộc với Pipeline " PIPE " — đánh giá kiến trúc tổng thể trước khi thiết kế")
        return
    }
    n = split("Ranh giới module|Phụ thuộc|Dữ liệu|Mở rộng|Hiệu năng|Vận hành", cr, "|")
    table("a", sec, e); tc = col("Tiêu chí"); dc = col("Đáp ứng"); cc = col("Căn cứ"); gap = 0
    for (k = 1; k <= TRn; k++) {
        c = cell(k, tc); known = ""
        for (j = 1; j <= n; j++) if (index(c, cr[j]) == 1) { known = cr[j]; break }
        if (known == "") continue
        seen[known] = 1; v = cell(k, dc)
        if (v != "Có" && v != "Một phần" && v != "Không") E("analysis.md", TRl[k], "\047" known "\047 Đáp ứng \047" v "\047 không hợp lệ (Có | Một phần | Không)")
        else if (v != "Có") gap = 1
        if (cell(k, cc) == "") E("analysis.md", TRl[k], "\047" known "\047 thiếu căn cứ")
    }
    for (j = 1; j <= n; j++) if (!(cr[j] in seen)) E("analysis.md", sec, "thiếu tiêu chí \047" cr[j] "\047 trong đánh giá kiến trúc (mục 6.4)")
    kl = optval(field("a", sec, e, "Kết luận"))
    if (kl != "Phù hợp" && kl != "Cần điều chỉnh" && kl != "Cần thiết kế lại") { E("analysis.md", sec, "mục 6.4 thiếu \047Kết luận: Phù hợp | Cần điều chỉnh | Cần thiết kế lại\047"); return }
    if (gap && kl == "Phù hợp") E("analysis.md", sec, "có tiêu chí kiến trúc chưa đáp ứng nhưng Kết luận \047Phù hợp\047 — không nhồi thay đổi vào kiến trúc không đáp ứng: Cần điều chỉnh hoặc Cần thiết kế lại")
    if (kl == "Cần điều chỉnh") {
        adj = field("a", sec, e, "Điều chỉnh"); if (adj == "\001") adj = ""
        if (adj == "") { E("analysis.md", sec, "Kết luận \047Cần điều chỉnh\047 cần \047Điều chỉnh:\047 (ADR + task điều chỉnh T<n>)"); return }
        if (!match(adj, /docs\/adr\/[^ `|)]+\.md/)) E("analysis.md", sec, "\047Điều chỉnh\047 cần ADR (docs/adr/<số>-<tên>.md)")
        else if (ENVIRON["ROOT"] != "") {
            p = substr(adj, RSTART, RLENGTH); path = ENVIRON["ROOT"] "/" p
            r = (getline line < path); close(path)
            if (r < 0) E("analysis.md", sec, "ADR " p " không tồn tại")
        }
        m = split(adj, tok, /[^A-Za-z0-9]+/)
        for (j = 1; j <= m; j++) if (tok[j] ~ /^T[0-9]+$/) { ARCHT[++NARCHT] = tok[j] }
        ARCHL = sec
        if (!NARCHT) E("analysis.md", sec, "\047Điều chỉnh\047 cần task điều chỉnh kiến trúc (T<n>) đứng trước task tính năng")
    }
    if (kl == "Cần thiết kế lại") {
        pre = field("a", sec, e, "Feature tiền đề"); if (pre == "\001") pre = ""
        gsub(/`/, "", pre); pre = trim(pre); sub(/[ \t].*$/, "", pre)
        if (pre == "") { E("analysis.md", sec, "Kết luận \047Cần thiết kế lại\047 cần \047Feature tiền đề:\047 (slug feature refactor chạy trước)"); return }
        if (ENVIRON["ROOT"] == "") return
        fz = ENVIRON["ROOT"] "/docs/features/" pre "/freeze.ini"; incur = 0; done = 0
        while ((getline line < fz) > 0) {
            t = trim(line)
            if (t ~ /^\[.+\]$/) { incur = (t == "[current]"); continue }
            if (incur && t ~ /^done_at[ \t]*=[ \t]*[^ \t]/) done = 1
        }
        close(fz)
        if (!done) E("analysis.md", sec, "feature tiền đề \047" pre "\047 chưa hoàn thành — thiết kế lại kiến trúc (pipeline Refactor) xong trước, feature này chờ")
    }
}
# Review bắt buộc trước checkpoint kế hoạch, theo loại việc + tác động (ghi ra ROUT: "<vai>\t<vì sao>").
function need_reviews(   lv) {
    if (ENVIRON["ROUT"] == "" || PIPE == "") return
    split("Thấp|Trung bình|Cao|Nghiêm trọng", lv, "|")
    if (PIPE == "Feature" || PIPE == "Refactor") { rv("solution-architect", "Pipeline " PIPE); rv("tech-lead", "Pipeline " PIPE); rv("qc-manager", "Pipeline " PIPE) }
    else if (PIPE == "Sửa lỗi") { rv("tech-lead", "Pipeline " PIPE); rv("qc-manager", "Pipeline " PIPE); if (IMPMAX >= 3) rv("solution-architect", "mức ảnh hưởng " lv[IMPMAX]) }
    else if (PIPE == "Automation") { rv("tech-lead", "Pipeline " PIPE); rv("qc-manager", "Pipeline " PIPE) }
    else if (PIPE == "Thiết kế test") rv("qc-manager", "Pipeline " PIPE)
    else if (PIPE == "Dọn dẹp") rv("tech-lead", "Pipeline " PIPE)
    # Loại A mới (hợp đồng pipeline): review bắt buộc ngoài luật chung bên dưới.
    else if (PIPE == "Nâng cấp") { rv("tech-lead", "Pipeline " PIPE); rv("qc-manager", "Pipeline " PIPE); rv("technical-consultant", "Pipeline " PIPE); if (IMPMAX >= 3) rv("solution-architect", "mức ảnh hưởng " lv[IMPMAX]) }
    else if (PIPE == "Migration" || PIPE == "Gỡ tính năng" || PIPE == "Hiệu năng") { rv("solution-architect", "Pipeline " PIPE); rv("tech-lead", "Pipeline " PIPE); rv("qc-manager", "Pipeline " PIPE) }
    else if (PIPE == "Hạ tầng") { rv("tech-lead", "Pipeline " PIPE); rv("solution-architect", "Pipeline " PIPE) }
    else if (PIPE == "Sửa dữ liệu") { rv("tech-lead", "Pipeline " PIPE); rv("qc-manager", "Pipeline " PIPE) }
    else if (PIPE == "UI từ thiết kế") { rv("ui-ux-engineer", "Pipeline " PIPE); rv("tech-lead", "Pipeline " PIPE); rv("qc-manager", "Pipeline " PIPE) }
    else if (PIPE == "Thiết kế UI/UX") { rv("ui-ux-engineer", "Pipeline " PIPE); rv("tech-lead", "Pipeline " PIPE); rv("qc-manager", "Pipeline " PIPE) }
    if (UIUX == "Có") rv("ui-ux-engineer", "Đổi UI/UX: Có")
    if (TECH == "Có") rv("technical-consultant", "Công nghệ mới: Có")
    else if (IMPMAX >= 3) rv("technical-consultant", "mức ảnh hưởng " lv[IMPMAX])
}
function rv(role, why) { if (role in RV) return; RV[role] = 1; print role "\t" why > ENVIRON["ROUT"] }
function length_of(arr,   k, n) { n = 0; for (k in arr) n++; return n }
# "Tự động hoá: gauge `specs/x.spec`" → spec phải có scenario mang tag ts-<n> (ID viết thường) với ít nhất 1 step.
function gauge_link(line, sid, auto, sev, area,   rel, root, path, l, r, ok, tag, insc, tagsdone, found, steps, t, n, a, j, tags) {
    if (!match(auto, /`[^`]+`/)) { E(cname, line, sid " \047gauge\047 cần đường dẫn spec trong backtick"); return }
    rel = substr(auto, RSTART + 1, RLENGTH - 2)
    root = (ENVIRON["ROOT"] != "") ? ENVIRON["ROOT"] : "."
    path = root "/" rel; tag = tolower(sid); ok = 0; insc = 0; found = 0; steps = 0
    while ((r = (getline l < path)) > 0) {
        sub(/\r$/, "", l); if (!ok) l = nobom(l); ok = 1
        if (l ~ /^##[ \t]/) { if (found) break; insc = 1; tagsdone = 0; continue }
        if (substr(l, 1, 3) == "___") { if (found) break; insc = 0; continue }
        if (insc && !tagsdone && l ~ /^Tags:/) {
            tagsdone = 1; t = l; sub(/^Tags:[ \t]*/, "", t); n = split(t, a, ",")
            for (j = 1; j <= n; j++) if (trim(a[j]) == tag) found = 1
            if (found) for (j = 1; j <= n; j++) tags[trim(a[j])] = 1
            continue
        }
        if (insc && l ~ /^\*[ \t]/) { tagsdone = 1; if (found) steps++ }
    }
    close(path)
    if (!ok && r < 0) { E(cname, line, sid " spec Gauge " rel " không tồn tại"); return }
    if (ENVIRON["GOUT"] != "") print sid "\t" rel > ENVIRON["GOUT"]
    if (!found) { E(cname, line, sid " không có scenario mang tag " tag " trong " rel); return }
    if (!steps) E(cname, line, sid " scenario trong " rel " chưa có step")
    # Tag severity/area của scenario Gauge phải khớp Severity/Area của test scenario (lọc chạy theo rủi ro: --tags "s1 & a1").
    if (sev != "" && !(sev in tags)) E(cname, line, sid " scenario trong " rel " thiếu tag " sev " (khớp Severity)")
    if (area != "" && !(area in tags)) E(cname, line, sid " scenario trong " rel " thiếu tag " area " (khớp Area)")
}
function check_acceptance(   i, j, m, v, status, sid, end, nf, fs, f, types, tech, codes, nc, q, b, k, s, ids, id, pos, before, after, out, n, ref, cov, auto, gauge) {
    placeholders("c", cname)
    # Stage "tests" = tài liệu test scenario (skill sj96-test-design): không có trạng thái/checklist, bắt buộc field Kỹ thuật.
    if (stage != "tests") {
        status = ""
        for (i = 1; i <= N["c"]; i++) if (match(L["c", i], /\*\*Trạng thái:\*\*[ \t]*[A-Z]+/)) {
            v = substr(L["c", i], RSTART, RLENGTH); sub(/^.*:\*\*[ \t]*/, "", v); status = v; break
        }
        if (status != "DRAFT" && status != "FROZEN") E(cname, 0, "thiếu \047**Trạng thái:** DRAFT|FROZEN\047")
        else if (stage == "done" && status != "FROZEN") E(cname, 0, "chưa FROZEN — chạy freeze sau khi user xác nhận")
    }

    nf = split("Nguồn|Loại|Severity|Area|Chuẩn bị môi trường|Dữ liệu kiểm thử|Cách verify|Bằng chứng phải nộp|Dọn dẹp" (stage == "tests" ? "|Kỹ thuật" : ""), fs, "|")
    split("EP BVA DT ST PW EG UC", m, " "); for (k in m) tech[m[k]] = 1
    split("happy alternative edge boundary error regression non-functional review", m, " ")
    for (k in m) types[m[k]] = 1
    for (i = 1; i <= N["c"]; i++) {
        if (FN["c", i] || L["c", i] !~ /^###[ \t]+TS-[0-9]+([^A-Za-z0-9]|$)/) continue
        match(L["c", i], /TS-[0-9]+/); sid = substr(L["c", i], RSTART, RLENGTH)
        if (sid in SCN) E(cname, i, "trùng ID " sid)
        SCN[sid] = i
        end = block_end("c", i, 3)
        # Scenario tự động hoá bằng Gauge: bước + data nằm trong spec (nguồn duy nhất) → chỉ giữ field truy vết, kiểm link tới spec.
        # test-scenarios.md ghi "Tự động hoá: gauge `...`"; acceptance.md ghi "Cách verify: gauge `...`" (spec đóng băng cùng acceptance).
        auto = field("c", i, end, stage == "tests" ? "Tự động hoá" : "Cách verify"); gauge = (index(auto, "gauge") == 1)
        sev = ""; area = ""
        if (field("c", i, end, "Ưu tiên") != "\001") E(cname, i, sid " dùng \047Ưu tiên\047 — thay bằng \047Severity: s1|s2|s3\047 + \047Area: a1|a2|a3|a4\047 (skill sj96-test-design)")
        for (j = 1; j <= nf; j++) {
            if (gauge && fs[j] != "Nguồn" && fs[j] != "Loại" && fs[j] != "Severity" && fs[j] != "Area" && fs[j] != "Kỹ thuật" && fs[j] != "Chuẩn bị môi trường" && fs[j] != "Dọn dẹp") continue
            v = field("c", i, end, fs[j])
            if (v == "\001" || v == "") E(cname, i, sid " thiếu \047" fs[j] "\047")
            else if (fs[j] == "Loại") { split(v, m, " "); if (!(tolower(m[1]) in types)) E(cname, i, sid " Loại không hợp lệ: " v) }
            else if (fs[j] == "Severity") { gsub(/`/, "", v); split(v, m, " "); sev = m[1]; if (sev !~ /^s[1-3]$/) { E(cname, i, sid " Severity \047" sev "\047 không hợp lệ (s1 | s2 | s3)"); sev = "" } }
            else if (fs[j] == "Area") { gsub(/`/, "", v); split(v, m, " "); area = m[1]; if (area !~ /^a[1-4]$/) { E(cname, i, sid " Area \047" area "\047 không hợp lệ (a1 | a2 | a3 | a4)"); area = "" } }
            else if (fs[j] == "Kỹ thuật") {
                nc = split(v, codes, /[^A-Za-z]+/)
                for (q = 1; q <= nc; q++) if (codes[q] != "" && !(codes[q] in tech)) E(cname, i, sid " Kỹ thuật \047" codes[q] "\047 không hợp lệ (EP, BVA, DT, ST, PW, EG, UC)")
            }
        }
        if (gauge) { gauge_link(i, sid, auto, sev, area); continue }
        b = 0
        for (j = i; j < end; j++) if (index(L["c", j], "**Bước:**")) { b = j; break }
        if (!b) E(cname, i, sid " thiếu \047**Bước:**\047")
        else {
            table("c", b + 1, end)
            if (!TRn) E(cname, i, sid " không có bước nào")
            for (k = 1; k <= TRn; k++) if (cell(k, 2) == "" || cell(k, 3) == "") E(cname, TRl[k], sid " bước thiếu hành động hoặc expected result")
        }
    }
    if (!length_of(SCN)) E(cname, 0, "không có test scenario nào (### TS-01 ...)")

    if (!section("c", "1. Độ phủ", 2)) E(cname, 0, "thiếu mục \047## 1. Độ phủ\047")
    else {
        table("c", SS, SE); s = col("Scenario")
        for (k = 1; k <= TRn; k++) {
            v = cell(k, s); n = 0; split("", ids)
            while (match(v, /TS-[0-9]+/)) { id = substr(v, RSTART, RLENGTH); if (!(id in ids)) { ids[id] = 1; n++ }; v = substr(v, RSTART + RLENGTH) }
            if (!n) E(cname, TRl[k], "nguồn \047" TRc[k, 1] "\047 chưa có scenario")
            n = sorted(ids, out)
            for (j = 1; j <= n; j++) { if (!(out[j] in SCN)) E(cname, TRl[k], out[j] " được tham chiếu nhưng không tồn tại"); ref[out[j]] = 1 }
            # R-id có ranh giới từ ở hai đầu (giống \b trong regex).
            v = TRc[k, 1]; pos = 0
            while (match(substr(v, pos + 1), /R[0-9]+/)) {
                before = substr(v, pos + RSTART - 1, 1); after = substr(v, pos + RSTART + RLENGTH, 1)
                if ((pos + RSTART == 1 || before !~ /[A-Za-z0-9_]/) && after !~ /[A-Za-z0-9_]/) cov[substr(v, pos + RSTART, RLENGTH)] = 1
                pos += RSTART + RLENGTH - 1
            }
        }
    }
    n = sorted(REQ, out)
    for (j = 1; j <= n; j++) if (!(out[j] in cov)) E(cname, 0, "requirement " out[j] " trong analysis.md chưa có trong bảng độ phủ")
    n = sorted(SCN, out)
    for (j = 1; j <= n; j++) if (!(out[j] in ref)) E(cname, SCN[out[j]], out[j] " không gắn với nguồn nào trong bảng độ phủ")

    for (i = 1; i <= N["c"]; i++) if (L["c", i] ~ /^[ \t]*-[ \t]*\[[ xX]\][ \t]*C-[0-9]+([^A-Za-z0-9]|$)/) {
        match(L["c", i], /C-[0-9]+/); id = substr(L["c", i], RSTART, RLENGTH)
        if (id in CHK) E(cname, i, "trùng ID " id)
        CHK[id] = 1
    }
    if (stage != "tests" && !length_of(CHK)) E(cname, 0, "checklist trống (- [ ] C-01 ...)")
}
function check_task_details(   i, j, k, tid, end, heads, order, nh, nf, fs, title, w, val, found, ok, d, box, missing, out, n) {
    nh = 0
    for (i = 1; i <= N["t"]; i++) if (!FN["t", i] && L["t", i] ~ /^###[ \t]+T[0-9]+([^A-Za-z0-9]|$)/) {
        match(L["t", i], /T[0-9]+/); tid = substr(L["t", i], RSTART, RLENGTH)
        if (!(tid in heads)) { heads[tid] = i; order[++nh] = tid }
    }
    for (tid in TASK) if (!(tid in heads)) missing[tid] = 1
    n = sorted(missing, out)
    for (j = 1; j <= n; j++) E("tasks.md", 0, out[j] " thiếu mục chi tiết \047### " out[j] " — <tên>\047")
    nf = split("Mục tiêu|Scenario|Input|Output|Cách làm|Done khi|Ngoài phạm vi|Rủi ro / giả định", fs, "|")
    for (k = 1; k <= nh; k++) {
        tid = order[k]; i = heads[tid]; end = block_end("t", i, 3)
        # Tên task phải đủ cụ thể: "— " rồi ít nhất 3 từ.
        title = L["t", i]
        if (!match(title, /^###[ \t]+T[0-9]+[ \t]+—[ \t]+/) || split(trim(substr(title, RLENGTH + 1)), w, /[ \t]+/) < 3) E("tasks.md", i, tid " thiếu tên cụ thể (động từ + đối tượng)")
        for (j = 1; j <= nf; j++) {
            found = 0
            for (d = i; d < end; d++) if (index(L["t", d], "- **" fs[j] ":**") == 1) { found = d; break }
            if (!found) { E("tasks.md", i, tid " thiếu \047" fs[j] "\047"); continue }
            # Giá trị có thể nằm ở các dòng sau (danh sách, bảng) cho tới field kế tiếp.
            val = substr(L["t", found], length("- **" fs[j] ":**") + 1)
            for (d = found + 1; d < end; d++) { if (L["t", d] ~ /^- \*\*[^*]+:\*\*/) break; val = val L["t", d] }
            if (trim(val) == "") E("tasks.md", i, tid " \047" fs[j] "\047 trống")
        }
        table("t", i, end); ok = 0
        for (d = 1; d <= TRn; d++) {
            if (cell(d, 2) ~ /`[^`]*[\/.][^`]*`/ && cell(d, 3) != "") ok = 1
            # Kế hoạch tạo/sửa/xoá của task — đối chiếu với changelog.md ở stage done.
            val = cell(d, 2); w[1] = normop(cell(d, 1))
            if (match(val, /`[^`]+`/) && w[1] != "") { val = tid "|" w[1] "|" substr(val, RSTART + 1, RLENGTH - 2); if (!(val in PLAN)) { PLAN[val] = 1; PLANORD[++NPLAN] = val } }
        }
        if (!ok) E("tasks.md", i, tid " Output cần bảng: thao tác | `đường dẫn` | nội dung cụ thể")
        box = 0; found = 0
        for (d = i; d < end; d++) { if (!found && index(L["t", d], "Done khi:**")) found = 1; if (found && L["t", d] ~ /- \[[ xX]\]/) { box = 1; break } }
        if (!box) E("tasks.md", i, tid " \047Done khi\047 cần checklist \047- [ ] ...\047")
    }
}
function check_tasks(   sec, sc, st, sz, ag, rc, k, v, id, c0, size, assigned, n, out, j, res, ev, seen, all) {
    if (!section("t", "Tổng quan", 2)) { E("tasks.md", 0, "thiếu mục \047## Tổng quan\047"); return }
    sec = SS; table("t", SS, SE)
    sc = col("Scenario"); st = col("Trạng thái"); sz = col("Kích thước"); ag = col("Agent"); rc = col("Review code")
    if (!sc) { E("tasks.md", sec, "bảng Tổng quan thiếu cột \047Scenario\047"); return }
    for (k = 1; k <= TRn; k++) {
        c0 = TRc[k, 1]
        # Cột tuỳ chọn (R24, R30): kiểm giá trị khi bảng có cột; thiếu cột (hồ sơ cũ) không lỗi.
        v = cell(k, ag); if (ag && v != "implementer" && v != "qc-engineer" && v != "điều phối viên") E("tasks.md", TRl[k], c0 " cột Agent \047" v "\047 không hợp lệ (implementer | qc-engineer | điều phối viên)")
        v = cell(k, rc); if (rc && v != "Có" && v != "Không") E("tasks.md", TRl[k], c0 " cột Review code \047" v "\047 không hợp lệ (Có | Không)")
        if (c0 ~ /^T[0-9]+$/) { TASK[c0] = 1; if (!(c0 in TORD)) TORD[c0] = ++NTORD }
        v = cell(k, sc)
        while (match(v, /TS-[0-9]+/)) {
            id = substr(v, RSTART, RLENGTH)
            if (!(id in SCN)) E("tasks.md", TRl[k], id " không tồn tại trong acceptance.md")
            assigned[id] = 1; v = substr(v, RSTART + RLENGTH)
        }
        size = cell(k, sz)
        if (size != "S" && size != "M") E("tasks.md", TRl[k], c0 " kích thước \047" size "\047 — chỉ S hoặc M, lớn hơn phải tách")
        if (stage == "done" && cell(k, st) != "done") E("tasks.md", TRl[k], c0 " chưa done (" cell(k, st) ")")
    }
    if (!length_of(TASK)) E("tasks.md", sec, "chưa có task nào")
    check_task_details()
    n = sorted(SCN, out)
    for (j = 1; j <= n; j++) if (!(out[j] in assigned)) E("tasks.md", sec, out[j] " chưa được task nào nhận")

    if (stage != "done") return
    if (!section("t", "Kết quả acceptance", 2)) { E("tasks.md", 0, "thiếu mục \047## Kết quả acceptance\047"); return }
    sec = SS; table("t", SS, SE); res = col("Kết quả"); ev = col("Bằng chứng")
    for (k = 1; k <= TRn; k++) {
        id = TRc[k, 1]; seen[id] = 1; v = cell(k, res)
        if (v != "PASS") E("tasks.md", TRl[k], id " = " (v == "" ? "trống" : v) " (yêu cầu PASS)")
        if (cell(k, ev) == "") E("tasks.md", TRl[k], id " thiếu bằng chứng")
    }
    for (id in SCN) all[id] = 1
    for (id in CHK) all[id] = 1
    n = sorted(all, out)
    for (j = 1; j <= n; j++) if (!(out[j] in seen)) E("tasks.md", sec, out[j] " chưa có kết quả trong lượt chạy cuối")
}
'

# Snapshot waves trong tasks.md (≥ 4 task implementer/qc-engineer chưa xong): verify --stage plan.
WAVES_SNAP_COUNT='
function exec_pending(   sec, ag, st, k, v, n) {
    if (!section("t", "Tổng quan", 2)) return 0
    table("t", SS, SE); ag = col("Agent"); st = col("Trạng thái")
    n = 0
    for (k = 1; k <= TRn; k++) {
        v = cell(k, ag); if (v != "implementer" && v != "qc-engineer") continue
        v = tolower(cell(k, st)); if (v == "done") continue
        n++
    }
    return n
}
BEGIN { load("t", ENVIRON["F_T"]); print exec_pending() + 0 }
'

check_waves_snapshot() {  # $1 = feature dir
    [ -f "$1/tasks.md" ] || return 0
  vp=$(pipe_of "$1"); [ -z "$vp" ] && vp=$(slug_pipe "$(basename "$(cd "$1" && pwd)")")
  is_work_pipe "$vp" || return 0
  need=$(F_T="$1/tasks.md" awk "$AWKLIB
$WAVES_SNAP_COUNT")
  [ -n "$need" ] && [ "$need" -ge 4 ] 2>/dev/null || return 0
  tm="$1/tasks.md"
  if ! awk 'BEGIN { b=0 }
      /^##[ \t]+Đợt triển khai/ { b=1; exit }
      END { exit !b }' "$tm"; then
    err tasks.md 0 "thiếu mục '## Đợt triển khai (waves)' — analyst chạy waves và ghi snapshot (≥ $need task implementer/qc-engineer)"
    return
  fi
  sn=$(awk '/\*\*Tóm tắt:\*\*/ { if (match($0, /[0-9]+/)) { print substr($0, RSTART, RLENGTH); exit } }' "$tm")
  if [ -z "$sn" ] || ! echo "$sn" | grep -q '^[0-9][0-9]*$'; then
    err tasks.md 0 "mục 'Đợt triển khai (waves)' thiếu '**Tóm tắt:** <N> đợt' (N phải khớp pipeline-check waves)"
    return
  fi
  if ! awk 'BEGIN { t=0 }
    /^\|[ \t]*Đợt[ \t]*\|/ { t=1; exit }
    END { exit !t }' "$tm"; then
    err tasks.md 0 "mục 'Đợt triển khai (waves)' thiếu bảng tóm tắt (cột 'Đợt')"
    return
  fi
  if ! grep -q '^```text' "$tm"; then
    err tasks.md 0 "mục 'Đợt triển khai (waves)' thiếu khối '\`\`\`text' dán output lệnh waves"
    return
  fi
  alltodo=$(F_T="$tm" awk "$AWKLIB
BEGIN {
    load(\"t\", ENVIRON[\"F_T\"]); a = 1
    if (!section(\"t\", \"Tổng quan\", 2)) { print 0; exit }
    table(\"t\", SS, SE); st = col(\"Trạng thái\")
    for (k = 1; k <= TRn; k++) {
        id = TRc[k, 1]; if (id !~ /^T[0-9]+$/) continue
        if (tolower(cell(k, st)) != \"todo\") a = 0
    }
    print a + 0
}")
  [ "$alltodo" = 1 ] || return 0
  : > "$TMP/wsnap"
  F_T="$tm" awk "$AWKLIB
$WAVES" >> "$TMP/wsnap" 2>/dev/null
  if grep -q '^ERR ' "$TMP/wsnap"; then
    grep '^ERR ' "$TMP/wsnap" | while IFS="$(printf '\t')" read -r f msg; do err "${f#ERR }" 0 "$msg"; done
    return
  fi
  live=$(grep '^SUM ' "$TMP/wsnap" | cut -c5- | cut -f1)
  if [ -z "$live" ]; then
    err tasks.md 0 "pipeline-check waves không tính được SUM — sửa tasks.md (phụ thuộc, trạng thái, Output)"
    return
  fi
  if [ "$sn" != "$live" ]; then
    err tasks.md 0 "waves snapshot '**Tóm tắt:** $sn đợt' không khớp waves hiện tại ($live đợt) — chạy lại waves và cập nhật mục 'Đợt triển khai'"
  fi
}

check_docs() {  # $1 = feature dir, $2 = stage
    F_A=""; F_C=""; F_T=""; F_L=""; F_CP=""
    pairs="analysis.md:F_A acceptance.md:F_C tasks.md:F_T"
    [ "$2" = done ] && pairs="$pairs changelog.md:F_L"
    for pair in $pairs; do
        f=${pair%%:*}; v=${pair##*:}
        if [ -f "$1/$f" ]; then eval "$v=\"\$1/\$f\""; else err "$f" 0 "không tồn tại"; fi
    done
    [ -f "$1/checkpoints.md" ] && F_CP="$1/checkpoints.md"
    : > "$TMP/gauge"; : > "$TMP/changed"; : > "$TMP/reviews"
    root=$(find_project "$1")
    nxf="$NXFLOW"; [ -f "$1/flow.conf" ] && nxf="$1/flow.conf"
    vp=$(pipe_of "$1"); [ -z "$vp" ] && vp=$(slug_pipe "$(basename "$(cd "$1" && pwd)")")
    F_A=$F_A F_C=$F_C F_T=$F_T F_L=$F_L F_CP=$F_CP FLOWCONF=$nxf PIPE=$vp STAGE=$2 SLUG=$(basename "$(cd "$1" && pwd)") ROOT=$root FSCI=$(fs_ci "$root") GOUT="$TMP/gauge" COUT="$TMP/changed" ROUT="$TMP/reviews" awk "$AWKLIB
$CHECKPOINTS
$DOCS" >> "$TMP/errs"
    [ "$2" = plan ] && check_waves_snapshot "$1"
}

# ---------- cổng review + kế hoạch tổng ----------
# File review (templates/review.md): "**Kết luận:** ĐẠT | CHƯA ĐẠT" + bảng Phát hiện (Mức S1–S4, Trạng thái).
# S1 phải "Đã xử lý"; S2 "Đã xử lý" hoặc "Chấp nhận — user đồng ý ..." (user chấp nhận rủi ro).
REVIEW='
BEGIN {
    f = ENVIRON["RF"]; name = ENVIRON["RN"]; load("r", f)
    kl = field("r", 1, N["r"] + 1, "Kết luận"); if (kl == "\001") kl = ""
    kl = trim(kl); sub(/[ \t]+(—|\().*$/, "", kl)
    if (kl == "CHƯA ĐẠT") E(name, 0, "Kết luận CHƯA ĐẠT — xử lý phát hiện rồi review lại")
    else if (kl != "ĐẠT") E(name, 0, "thiếu \047**Kết luận:** ĐẠT | CHƯA ĐẠT\047")
    if (!section("r", "Phát hiện", 2)) { E(name, 0, "thiếu mục \047## Phát hiện\047 (bảng # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái)"); exit }
    table("r", SS, SE); lc = col("Mức"); sc = col("Trạng thái"); pc = col("Phát hiện")
    if (THn && (!lc || !sc)) { E(name, SS, "bảng Phát hiện thiếu cột \047Mức\047 hoặc \047Trạng thái\047"); exit }
    for (k = 1; k <= TRn; k++) {
        lv = cell(k, lc); st = cell(k, sc); what = cell(k, pc)
        if (lv == "" && what == "") continue
        if (lv !~ /^S[1-4]$/) { E(name, TRl[k], "mức \047" lv "\047 không hợp lệ (S1–S4)"); continue }
        if (lv == "S1" && index(st, "Đã xử lý") != 1) E(name, TRl[k], "S1 chưa xử lý: " what)
        if (lv == "S2" && index(st, "Đã xử lý") != 1 && !(index(st, "Chấp nhận") == 1 && st ~ /user (yêu cầu|quyết định|đồng ý)/))
            E(name, TRl[k], "S2 chưa xử lý (hoặc chưa có \047Chấp nhận — user đồng ý ...\047): " what)
    }
}
'

review_file() {  # $1 = feature, $2 = vai, $3 = vì sao bắt buộc
    rf="$1/reviews/$2.md"
    if [ ! -f "$rf" ]; then err "reviews/$2.md" 0 "thiếu review của $2 ($3) — theo templates/review.md"; return; fi
    RF=$rf RN="reviews/$2.md" awk "$AWKLIB
$REVIEW" >> "$TMP/errs"
}

check_workplan() {  # $1 = feature. Kế hoạch tổng (agent analyst): mọi việc đang làm có hạng mục trong docs/work-plan.md.
    root=$(find_project "$1"); slug=$(basename "$(cd "$1" && pwd)")
    [ -n "$root" ] || return 0
    if [ ! -f "$root/docs/work-plan.md" ]; then err docs/work-plan.md 0 "không có kế hoạch tổng — agent analyst lập theo templates/work-plan.md trước checkpoint"
    # Dòng bảng (có thể thụt bằng space/tab) chứa nguyên slug: hai bên không phải [a-z0-9-] (so-du-v2 không thoả so-du).
    elif ! SLUG=$slug awk '{ sub(/\r$/, ""); if (NR == 1) sub(/^\357\273\277/, "") }
        /^[ \t]*\|/ { s = $0; k = ENVIRON["SLUG"]; p = 0
            while ((i = index(substr(s, p + 1), k)) > 0) {
                a = p + i; b = (a > 1) ? substr(s, a - 1, 1) : ""; c = substr(s, a + length(k), 1)
                if (b !~ /[a-z0-9-]/ && c !~ /[a-z0-9-]/) { f = 1; exit }
                p = a
            } }
        END { exit !f }' "$root/docs/work-plan.md"; then err docs/work-plan.md 0 "chưa có hạng mục cho $slug — agent analyst cập nhật"; fi
}

check_gates() {  # $1 = feature, $2 = stage
    root=$(find_project "$1")
    if [ "$2" = plan ]; then
        check_workplan "$1"
        while IFS="$(printf '\t')" read -r role why; do [ -n "$role" ] && review_file "$1" "$role" "$why"; done < "$TMP/reviews"
        review_file "$1" reviewer-plan "cổng kế hoạch, bắt buộc"
        rp="$1/reviews/reviewer-plan.md"
        if [ -f "$rp" ]; then
            # Đã freeze và acceptance còn đúng hash: freeze chỉ chạy khi kiểm này PASS, freeze tự ghi lại acceptance.md
            # (DRAFT → FROZEN) và tasks.md đổi theo tiến độ triển khai → verify không so thời gian nữa (B: FAIL giả sau
            # freeze). Lệnh freeze (GATES_STRICT=1) chỉ bỏ acceptance.md: đóng băng lại không bỏ qua kế hoạch sửa sau review.
            gfz="$1/freeze.ini"; gx=""
            if [ -f "$gfz" ] && [ -f "$1/acceptance.md" ] && [ "$(ini "$gfz" has_current)" = 1 ] && [ "$(sha "$1/acceptance.md")" = "$(KEY=acceptance ini "$gfz" get)" ]; then
                if [ "${GATES_STRICT:-}" = 1 ]; then gx=acceptance.md; else gx='*'; fi
            fi
            { printf 'analysis.md\nacceptance.md\ntasks.md\n'; cut -f1 "$TMP/reviews" | sed 's|^\(..*\)$|reviews/\1.md|'; } | while IFS= read -r f; do
                { [ "$gx" = '*' ] || [ "$f" = "$gx" ]; } && continue
                [ -f "$1/$f" ] && [ "$1/$f" -nt "$rp" ] && err reviews/reviewer-plan.md 0 "cũ hơn $f — reviewer soát lại kế hoạch trên phiên bản cuối"
            done
        fi
    else
        review_file "$1" reviewer-done "cổng hoàn thành, bắt buộc"
        rd="$1/reviews/reviewer-done.md"
        if [ -f "$rd" ] && [ -n "$root" ]; then
            sort -u "$TMP/changed" | while IFS= read -r p; do
                [ -n "$p" ] && [ -f "$root/$p" ] && [ "$root/$p" -nt "$rd" ] && err reviews/reviewer-done.md 0 "cũ hơn $p — reviewer đánh giá lại trên phiên bản cuối"
            done
        fi
    fi
}

# ---------- handoff + reviews/ lạ (R19, R19b, R22, BR-11…BR-13, BR-15) ----------
AGENTS5="analyst implementer qc-engineer verifier reviewer"
LENSES="solution-architect technical-consultant qc-manager tech-lead ui-ux-engineer security-auditor"
# Một file handoff/<ID>.md (có mặt mới kiểm — thiếu handoff không lỗi, U4): ≤ 30 dòng, Agent:/Bước:, 4 mục, Agent: = chủ bước
# theo flow.conf (task T<n>: cột Agent của tasks.md), Tạo bù: <1 trong 6 agent> <ngày>, Ghi hộ: điều phối viên <ngày> (host chặn).
# Dòng trong comment HTML (ghi chú của template) bỏ qua.
HANDOFF='
function owners(   l, c, re, n, tc, ac, k, v, own) {
    own = ""; NR0 = 0
    while ((getline l < ENVIRON["ROWS"]) > 0) {
        n = split(l, c, "\t"); if (c[1] != "R") continue
        NR0++; if (c[10] == "-") continue
        re = c[10]; gsub(/[.]/, "[.]", re); gsub(/T<n>/, "T[0-9]+", re)
        if (("handoff/" ID ".md") !~ ("^" re "$")) continue
        if (c[3] == "T<n>" && TAG != "") { v = TAG }
        else v = c[4]
        if (index("|" own "|", "|" v "|") == 0) own = own (own == "" ? "" : "|") v
    }
    close(ENVIRON["ROWS"]); return own
}
BEGIN {
    f = ENVIRON["HF"]; name = ENVIRON["HN"]; ID = ENVIRON["HID"]; load("h", f)
    if (N["h"] > 30) E(name, 0, N["h"] " dòng, vượt 30 dòng (handoff chỉ ghi quyết định, file đã ghi, điều agent sau cần biết, câu hỏi mở)")
    TAG = ""
    if (ENVIRON["F_T"] != "" && ID ~ /^T[0-9]+$/) {
        load("t", ENVIRON["F_T"])
        if (section("t", "Tổng quan", 2)) { table("t", SS, SE); ac = col("Agent"); if (ac) for (k = 1; k <= TRn; k++) if (cell(k, 1) == ID) TAG = cell(k, ac) }
    }
    cm = 0; ag = "\001"; st = "\001"
    for (i = 1; i <= N["h"]; i++) {
        s = L["h", i]
        if (cm) { if (!(p = index(s, "-->"))) continue; s = substr(s, p + 3); cm = 0 }
        while ((p = index(s, "<!--"))) { q = index(substr(s, p + 4), "-->"); if (q) s = substr(s, 1, p - 1) substr(s, p + 4 + q + 2); else { s = substr(s, 1, p - 1); cm = 1 } }
        t = trim(s)
        if (t ~ /^Agent:/ && ag == "\001") { ag = trim(substr(t, 7)); continue }
        if (t ~ /^Bước:/ && st == "\001") { st = trim(substr(t, length("Bước:") + 1)); continue }
        if (t ~ /^Tạo bù:/) {
            v = trim(substr(t, length("Tạo bù:") + 1)); split(v, w, " ")
            if (!(v ~ /^[a-z-]+ [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ && index(" " ENVIRON["AGENTS5"] " ", " " w[1] " ")))
                E(name, 0, "Tạo bù \047" v "\047 không hợp lệ — dạng \047Tạo bù: <agent> <yyyy-mm-dd>\047, agent là một trong " ENVIRON["AGENTS5"] " (R19b)")
            continue
        }
        if (t ~ /^Ghi hộ:/) {
            v = trim(substr(t, length("Ghi hộ:") + 1))
            if (v !~ /^điều phối viên [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9] \(host chặn\)$/)
                E(name, 0, "dòng Ghi hộ \047" v "\047 sai dạng — phải là \047Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)\047 (BR-15)")
            continue
        }
        if (t == "## Quyết định") H1 = 1; else if (t == "## File đã ghi") H2 = 1; else if (t == "## Agent sau cần biết") H3 = 1; else if (t == "## Câu hỏi mở") H4 = 1
    }
    if (ag == "\001" || ag == "") E(name, 0, "thiếu dòng \047Agent:\047 (agent làm bước — templates/handoff.md)")
    if (st == "\001" || st == "") E(name, 0, "thiếu dòng \047Bước:\047 (ID bước theo flow.conf)")
    if (!H1) E(name, 0, "thiếu mục \047## Quyết định\047")
    if (!H2) E(name, 0, "thiếu mục \047## File đã ghi\047")
    if (!H3) E(name, 0, "thiếu mục \047## Agent sau cần biết\047")
    if (!H4) E(name, 0, "thiếu mục \047## Câu hỏi mở\047")
    if (ENVIRON["ROWS"] == "") exit
    own = owners()
    if (own == "") { if (NR0) E(name, 0, "không khớp bước nào của Pipeline " ENVIRON["PIPE"] " trong flow.conf (tên handoff = handoff/<ID bước>.md)"); exit }
    if (ag != "\001" && ag != "" && index("|" own "|", "|" ag "|") == 0) { gsub(/\|/, " | ", own); E(name, 0, "Agent \047" ag "\047 không phải chủ bước (" own ")") }
}
'
check_handoff() {  # $1 = feature — mọi handoff/*.md có mặt (R19, BR-12, BR-15, R19b)
    [ -d "$1/handoff" ] || return 0
    hp=$(pipe_of "$1"); hrows=""
    if [ -n "$hp" ] && [ -f "$NXFLOW" ]; then P=$hp awk "$NXROWS" "$NXFLOW" > "$TMP/ho.rows"; hrows="$TMP/ho.rows"; fi
    hft=""; [ -f "$1/tasks.md" ] && hft="$1/tasks.md"
    for hf in "$1"/handoff/*.md; do
        [ -f "$hf" ] || continue
        hb=$(basename "$hf")
        HF=$hf HN="handoff/$hb" HID=${hb%.md} ROWS=$hrows PIPE=$hp F_T=$hft AGENTS5=$AGENTS5 awk "$AWKLIB
$HANDOFF" < /dev/null >> "$TMP/errs"
    done
}
reviews_unknown() {  # $1 = feature → mỗi file lạ trong reviews/ một dòng (R22, BR-13): không phải <lăng kính>.md, reviewer-plan.md, reviewer-done.md
    [ -d "$1/reviews" ] || return 0
    for rf in "$1"/reviews/* "$1"/reviews/.[!.]*; do
        [ -f "$rf" ] || continue
        rb=$(basename "$rf"); rk=0
        # So từng tên (không so chuỗi nối): tên có dấu cách như "qc-manager tech-lead.md" là file lạ (= ps1).
        for rl in $LENSES reviewer-plan reviewer-done; do [ "$rb" = "$rl.md" ] && { rk=1; break; }; done
        [ "$rk" = 1 ] && continue
        printf 'reviews/%s: file lạ — reviews/ chỉ chứa <lăng kính>.md, reviewer-plan.md, reviewer-done.md (ghi output đúng đường dẫn của dòng NEXT)\n' "$rb"
    done
}

# ---------- loại pipeline, chạy trên môi trường thật, báo cáo (loại B) ----------
pipe_of() {  # $1 = feature → giá trị Pipeline ở mục 2 của analysis.md (rỗng nếu chưa có) — chọn bộ kiểm theo loại việc
    [ -f "$1/analysis.md" ] || return 0
    F=$1/analysis.md awk "$AWKLIB"'
BEGIN { load("a", ENVIRON["F"]); if (section("a", "2. Phạm vi", 2)) print optval(field("a", SS, SE, "Pipeline")) }'
}
is_report_pipe() { case $1 in "Sự cố"|Release|"Phân tích"|Review|"Kiểm thử"|"Audit bảo mật"|"Lập kế hoạch") return 0 ;; esac; return 1; }
is_work_pipe() {  # Pipeline có triển khai (acceptance, task) — verify --stage plan|done
    case $1 in Feature|"Sửa lỗi"|Refactor|"Tài liệu"|"Thiết kế test"|Automation|Spike|"Dọn dẹp"|"Nâng cấp"|Migration|"Hạ tầng"|"Gỡ tính năng"|"Hiệu năng"|"Sửa dữ liệu"|"UI từ thiết kế"|"Thiết kế UI/UX") return 0 ;; esac
    return 1
}

# prod-runs.md: mỗi lần chạy trên môi trường thật một dòng, user duyệt từng lần (nguyên văn), có kết quả + đối soát.
PRODRUNS='
BEGIN {
    name = "prod-runs.md"; load("p", ENVIRON["PF"])
    m = split("Lần|Môi trường|Lệnh / script|User duyệt|Kết quả|Đối soát", cs, "|")
    table("p", 1, N["p"] + 1)
    if (!THn) { E(name, 0, "thiếu bảng (Lần | Môi trường | Lệnh / script | User duyệt | Kết quả | Đối soát)"); exit }
    for (j = 1; j <= m; j++) { ci[j] = col(cs[j]); if (!ci[j]) { E(name, 0, "bảng thiếu cột \047" cs[j] "\047"); miss = 1 } }
    if (miss) exit
    for (k = 1; k <= TRn; k++) {
        if (row_empty(k)) continue
        rows++
        for (j = 1; j <= m; j++) if (cell(k, ci[j]) == "") E(name, TRl[k], "thiếu \047" cs[j] "\047")
        u = cell(k, ci[4])
        if (u != "" && u !~ /^user duyệt [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]: ".+"$/) E(name, TRl[k], "\047User duyệt\047 phải dạng user duyệt <yyyy-mm-dd>: \"<nguyên văn>\" (duyệt từng lần)")
    }
    if (!rows) E(name, 0, "chưa có lần chạy nào — mỗi lần chạy trên môi trường thật một dòng")
}
function row_empty(k,   j) { for (j = 1; j <= TRcn[k]; j++) if (TRc[k, j] != "") return 0; return 1 }
'
check_prodruns() {  # $1 = feature, $2 = Pipeline (Migration, Hạ tầng, Sửa dữ liệu, Release)
    if [ ! -f "$1/prod-runs.md" ]; then
        err prod-runs.md 0 "không tồn tại — Pipeline $2 chạy trên môi trường thật: điều phối viên ghi mỗi lần chạy (Lần | Môi trường | Lệnh / script | User duyệt | Kết quả | Đối soát)"; return
    fi
    PF="$1/prod-runs.md" awk "$AWKLIB
$PRODRUNS" >> "$TMP/errs"
}

check_report() {  # $1 = feature, $2 = Pipeline đọc trước. Việc loại B: analysis + report.md + reviewer-done + kế hoạch tổng.
    fa=""; fr=""
    if [ -f "$1/analysis.md" ]; then fa="$1/analysis.md"; else err analysis.md 0 "không tồn tại"; fi
    if [ "$2" != "Phân tích" ]; then
        if [ -f "$1/report.md" ]; then fr="$1/report.md"; else err report.md 0 "không tồn tại — viết theo template báo cáo của Pipeline"; fi
    fi
    root=$(find_project "$1")
    F_A=$fa F_R=$fr STAGE=report PIPE0=$2 SLUG=$(basename "$(cd "$1" && pwd)") ROOT=$root FSCI=$(fs_ci "$root") awk "$AWKLIB
$DOCS" >> "$TMP/errs"
    [ "$2" = Release ] && check_prodruns "$1" "$2"
    review_file "$1" reviewer-done "cổng hoàn thành, bắt buộc"
    rd="$1/reviews/reviewer-done.md"
    if [ -f "$rd" ]; then
        # Release: reviewer-done soát sau lần chạy trên môi trường thật cuối cùng.
        for f in report.md analysis.md $([ "$2" = Release ] && echo prod-runs.md); do
            [ -f "$1/$f" ] && [ "$1/$f" -nt "$rd" ] && err reviews/reviewer-done.md 0 "cũ hơn $f — reviewer đánh giá lại trên phiên bản cuối"
        done
    fi
    check_workplan "$1"
    check_handoff "$1"
    reviews_unknown "$1" >> "$TMP/warns"
}

# Concept (*.cpt dưới specs.dir) được spec dùng — trực tiếp hoặc qua concept khác. Step khớp heading concept theo dạng
# stepkey ("..." và <...> → {}); step có bảng ở cuối khớp heading có thêm 1 tham số <table>.
USEDCPT='
BEGIN {
    root = ENVIRON["ROOT"]
    n = split(ENVIRON["SPECS"], sp, "\n")
    for (i = 1; i <= n; i++) if (sp[i] != "") { path = root "/" sp[i]; k = 0
        while ((getline l < path) > 0) { sub(/\r$/, "", l); if (!k++) sub(/^\357\273\277/, "", l); if (l ~ /^\*[ \t]/) { sub(/^\*[ \t]+/, "", l); USED[stepkey(l)] = 1 } }
        close(path) }
    m = split(ENVIRON["CPTS"], cp, "\n"); NC = 0
    for (i = 1; i <= m; i++) if (cp[i] != "") { path = root "/" cp[i]; k = 0; c = 0
        while ((getline l < path) > 0) {
            sub(/\r$/, "", l); if (!k++) sub(/^\357\273\277/, "", l)
            if (l ~ /^#[ \t]/) { sub(/^#[ \t]+/, "", l); c = ++NC; CK[c] = stepkey(l); CF[c] = cp[i]; CS[c] = ""; continue }
            if (c && l ~ /^\*[ \t]/) { sub(/^\*[ \t]+/, "", l); CS[c] = CS[c] "\n" stepkey(l) }
        }
        close(path) }
    do { ch = 0
        for (c = 1; c <= NC; c++) if (!(c in DONE) && used(CK[c])) {
            DONE[c] = 1; ch = 1; OUT[CF[c]] = 1; k = split(CS[c], st, "\n")
            for (j = 1; j <= k; j++) if (st[j] != "") USED[st[j]] = 1
        }
    } while (ch)
    for (f in OUT) print f
}
function used(k) { return (k in USED) || (substr(k, length(k) - 2) == " {}" && (substr(k, 1, length(k) - 3) in USED)) }
'

spec_hashes() {  # $1 = feature → "rel sha": spec Gauge mà acceptance trỏ tới + concept đóng băng cùng acceptance:
    # mọi *.cpt cùng thư mục spec + mọi concept dưới specs.dir mà spec dùng (trực tiếp hoặc gián tiếp).
    root=$(find_project "$1"); [ -n "$root" ] || return 0
    cut -f2 "$TMP/gauge" | sort -u | while IFS= read -r rel; do [ -f "$root/$rel" ] && printf '%s\n' "$rel"; done > "$TMP/gspecs"
    [ -s "$TMP/gspecs" ] || return 0
    list_paths "$root" > "$TMP/paths"
    {
        cat "$TMP/gspecs"
        while IFS= read -r rel; do
            case $rel in */*) rdir="${rel%/*}/" ;; *) rdir="" ;; esac
            for c in "$(dirname "$root/$rel")"/*.cpt; do [ -f "$c" ] && printf '%s\n' "$rdir${c##*/}"; done
        done < "$TMP/gspecs"
        ROOT=$root SPECS=$(cat "$TMP/gspecs") CPTS=$(spec_files "$root" .cpt) awk "$STEPKEY$USEDCPT"
    } | sort -u | while IFS= read -r rel; do printf '%s %s\n' "$rel" "$(sha "$root/$rel")"; done
}

spec_tail() {  # bỏ "./" và "../" ở đầu đường dẫn spec — so phần đuôi với fileName tuyệt đối trong báo cáo Gauge
    t=$(printf '%s' "$1" | tr '\\' '/')
    while :; do case $t in ./*) t=${t#./} ;; ../*) t=${t#../} ;; *) break ;; esac; done
    printf '%s\n' "$t"
}

check_gauge_report() {  # $1 = feature. Scenario "Cách verify: gauge" phải PASS trong báo cáo JSON của Gauge (plugin
    # json-report) — không tin bằng chứng tự khai; báo cáo phải mới hơn mọi file đã đổi (lượt chạy cuối trên phiên bản cuối).
    [ -s "$TMP/gauge" ] || return 0
    root=$(find_project "$1"); [ -n "$root" ] || return 0
    rel=$(conf_first "$root" e2e.report); [ -n "$rel" ] || rel=reports/json-report/result.json
    report="$root/$rel"
    if [ ! -f "$report" ]; then err "$rel" 0 "không có báo cáo Gauge — thêm plugin json-report vào manifest.json rồi chạy lượt cuối (pipeline-check run e2e)"; return; fi
    # Báo cáo json-report in mỗi khoá một dòng: lấy fileName của spec, tags + executionStatus đầu tiên sau scenarioHeading.
    # Scenario data table: mỗi dòng bảng là một mục riêng cùng tag (có tableRowIndex) → giữ hết, theo thứ tự báo cáo.
    awk '{ sub(/\r$/, ""); if (NR == 1) sub(/^\357\273\277/, "") }
        /"fileName":/ { v = $0; sub(/^[^:]*:[ \t]*"/, "", v); sub(/",?[ \t]*$/, "", v); gsub(/\\\\/, "/", v); file = v; next }
        /"scenarioHeading":/ { insc = 1; tags = ""; next }
        insc && /"tags":/ { t = $0; sub(/^[^\[]*\[/, "", t); if (t ~ /\]/) { sub(/\].*$/, "", t); gsub(/[ \t"]/, "", t); gsub(/,/, " ", t); tags = t } else intags = 1; next }
        intags { if ($0 ~ /\]/) { intags = 0; next } t = $0; gsub(/[ \t",]/, "", t); if (t != "") tags = tags " " t; next }
        insc && /"executionStatus":/ { v = $0; sub(/^[^:]*:[ \t]*"/, "", v); sub(/".*$/, "", v); n = split(tags, a, " ")
            for (j = 1; j <= n; j++) print file "|" a[j] "\t" v
            insc = 0; next }' "$report" > "$TMP/report"
    while IFS="$(printf '\t')" read -r sid srel; do
        tail=$(spec_tail "$srel"); tag=$(printf '%s' "$sid" | tr 'A-Z' 'a-z')
        # Mọi mục mang tag (mọi dòng data table) phải passed; báo trạng thái của mục không passed đầu tiên.
        st=$(KEY="$tail|$tag" awk -F '\t' '{ k = ENVIRON["KEY"]; if ($1 == k || (length($1) > length(k) && substr($1, length($1) - length(k)) == "/" k)) {
                n++; if ($2 != "passed") { b++; if (b == 1) f = ($2 == "" ? "?" : $2) } } }
            END { if (n) print (b ? f : "passed") "\t" b + 0 "\t" n + 0 }' "$TMP/report")
        n=$(printf '%s' "$st" | cut -f3); b=$(printf '%s' "$st" | cut -f2); st=$(printf '%s' "$st" | cut -f1)
        if [ -z "$st" ]; then err "$rel" 0 "$sid ($srel) không có trong báo cáo Gauge — chưa chạy trong lượt cuối"
        elif [ "$b" -gt 0 ]; then
            more=""; [ "$n" -gt 1 ] && more=" ($b/$n mục data table không passed)"
            err "$rel" 0 "$sid ($srel) = $st trong báo cáo Gauge$more"
        fi
    done < "$TMP/gauge"
    { cat "$TMP/changed"; cut -f2 "$TMP/gauge"; } | sort -u | while IFS= read -r p; do
        [ -n "$p" ] && [ -f "$root/$p" ] && [ "$root/$p" -nt "$report" ] && err "$p" 0 "sửa sau lượt chạy Gauge cuối — chạy lại toàn bộ scenario rồi verify lại"
    done
}

# ---------- pipeline.conf ----------

find_project() {  # in ra thư mục gốc project (có docs/pipeline.conf), hoặc rỗng
    d=$(cd "$1" 2>/dev/null && pwd) || return 0
    while :; do
        # ${d%/}: ở "/" kiểm "/docs/..." — không ghép thành "//docs" (Git Bash hiểu là đường dẫn mạng UNC → chờ vài giây).
        if [ -f "${d%/}/docs/pipeline.conf" ]; then printf '%s\n' "$d"; return 0; fi
        p=${d%/*}; [ -n "$p" ] || p=/; [ "$p" = "$d" ] && return 0; d=$p
    done
}
fs_ci() {  # $1 = root → 1 nếu hệ thống file không phân biệt hoa/thường (docs/pipeline.conf mở được bằng DOCS/PIPELINE.CONF)
    [ -n "$1" ] && [ -f "$1/DOCS/PIPELINE.CONF" ] && echo 1
    return 0
}
conf_values() {  # $1 = root, $2 = key → các giá trị theo thứ tự
    K=$2 awk '{ t = $0; sub(/\r$/, "", t); if (NR == 1) sub(/^\357\273\277/, "", t); sub(/^[ \t]+/, "", t); if (t == "" || substr(t, 1, 1) == "#") next
        k = index(t, "="); if (k < 2) next
        key = substr(t, 1, k - 1); sub(/[ \t]+$/, "", key); val = substr(t, k + 1); sub(/^[ \t]+/, "", val); sub(/[ \t]+$/, "", val)
        if (key == ENVIRON["K"]) print val }' "$1/docs/pipeline.conf"
}
conf_first() { conf_values "$1" "$2" | head -n 1; }
conf_cmds() {  # $1 = root, $2 = prefix (lint.|fix.) → "name<TAB>cmd"
    PFX=$2 awk '{ t = $0; sub(/\r$/, "", t); if (NR == 1) sub(/^\357\273\277/, "", t); sub(/^[ \t]+/, "", t); p = ENVIRON["PFX"]; if (substr(t, 1, length(p)) != p) next
        k = index(t, "="); if (k < 2) next
        key = substr(t, length(p) + 1, k - length(p) - 1); sub(/[ \t]+$/, "", key); val = substr(t, k + 1); sub(/^[ \t]+/, "", val); sub(/[ \t]+$/, "", val)
        print key "\t" val }' "$1/docs/pipeline.conf"
}
conf_lint() { conf_cmds "$1" lint.; }
run_cmds() {  # $1 = root, $2 = prefix, $3 = tail. Lệnh lỗi → 1 lỗi kèm vài dòng output cuối.
    # Khoá "<prefix><name>.pass = <chuỗi>": PASS khi output chứa chuỗi đó — cho công cụ có exit code không tin được.
    conf_cmds "$1" "$2" | while IFS="$(printf '\t')" read -r name cmd; do
        case $name in *.pass) continue ;; esac
        [ "${lint_scope:-task}" = task ] && [ "$2" = lint. ] && [ "$name" = conformance ] && continue
        pass=$(conf_first "$1" "$2$name.pass")
        ( cd "$1" && sh -c "$cmd" ) > "$TMP/out" 2>&1
        code=$?
        if [ -n "$pass" ]; then grep -qF -- "$pass" "$TMP/out" && continue; elif [ "$code" -eq 0 ]; then continue; fi
        total=$(grep -c '' "$TMP/out")
        more=""; [ "$total" -gt "$3" ] && more=" (ẩn $((total - $3)) dòng đầu)"
        soh=$(printf '\001')
        body=$(tail -n "$3" "$TMP/out" | sed 's/^/    /' | tr '\n' '\001'); body=${body%"$soh"}
        printf '%s: exit %s%s\001%s\n' "$name" "$code" "$more" "$body" >> "$TMP/errs"
    done
}
lint_files() {  # $1 = feature dir → "rel<TAB>path" của file đóng băng cùng acceptance
    root=$(find_project "$1")
    [ -n "$root" ] || return 0
    { printf 'docs/pipeline.conf\ndocs/conventions.md\n'; conf_values "$root" frozen; } | awk '!seen[$0]++' |
    while IFS= read -r rel; do [ -f "$root/$rel" ] && printf '%s\t%s\n' "$rel" "$root/$rel"; done
}

# ---------- freeze.ini ----------
# Các section [current] (tối đa 1) và [history] (lặp), mỗi section là danh sách "key = value".
INI='
BEGIN {
    path = ENVIRON["INIFILE"]; op = ENVIRON["OP"]; NS = 0
    while ((getline line < path) > 0) {
        sub(/\r$/, "", line); t = trim(line)
        if (t == "" || substr(t, 1, 1) == "#") continue
        if (t ~ /^\[.+\]$/) { NS++; SN[NS] = substr(t, 2, length(t) - 2); SP[NS] = 0; ORD[NS] = NS; continue }
        k = index(t, "=")
        if (NS && k > 1) { SP[NS]++; PK[NS, SP[NS]] = trim(substr(t, 1, k - 1)); PV[NS, SP[NS]] = trim(substr(t, k + 1)) }
    }
    close(path); NO = NS
    cur = 0; for (i = 1; i <= NS; i++) if (SN[i] == "current") { cur = i; break }

    if (op == "get") { if (cur) print get(cur, ENVIRON["KEY"]); exit }
    if (op == "lints") { if (cur) for (p = 1; p <= SP[cur]; p++) if (PK[cur, p] == "lint") print PV[cur, p]; exit }
    if (op == "specs") { if (cur) for (p = 1; p <= SP[cur]; p++) if (PK[cur, p] == "spec") print PV[cur, p]; exit }
    if (op == "has_current") { print (cur ? 1 : 0); exit }
    if (op == "history_versions") { for (i = 1; i <= NS; i++) if (SN[i] == "history") print get(i, "version"); exit }
    if (op == "set") { if (cur) set(cur, ENVIRON["KEY"], ENVIRON["VAL"]) }
    if (op == "del") { if (cur) del(cur, ENVIRON["KEY"]) }
    if (op == "freeze") {
        if (cur) SN[cur] = "history"
        s = newsec("current", 1)
        set(s, "version", ENVIRON["VERSION"]); set(s, "at", ENVIRON["AT"]); set(s, "acceptance", ENVIRON["ACC"])
        addlints(s)
        n = split(ENVIRON["SPECS"], ls, "\n"); for (j = 1; j <= n; j++) if (ls[j] != "") add(s, "spec", ls[j])
    }
    if (op == "lint_refreeze") {
        s = newsec("history", pos(cur) + 1)
        for (p = 1; p <= SP[cur]; p++) add(s, PK[cur, p], PV[cur, p])
        del(cur, "lint"); addlints(cur); set(cur, "at", ENVIRON["AT"]); set(cur, "note", ENVIRON["NOTE"])
    }
    if (op == "restart") {
        if (cur) { SN[cur] = "history"; set(cur, "restarted_at", ENVIRON["AT"]); set(cur, "restart_reason", ENVIRON["REASON"]) }
    }
    if (op == "archive") {
        s = 0
        for (o = 1; o <= NO; o++) { i = ORD[o]; if (SN[i] == "history" && get(i, "version") == ENVIRON["VER"] && !has(i, "archive.file")) { s = i; break } }
        if (!s) { s = newsec("history", NO + 1); set(s, "version", ENVIRON["VER"]) }
        n = split("file sha256 scenarios removed added changed compared_with deleted_at", ks, " ")
        for (j = 1; j <= n; j++) set(s, "archive." ks[j], ENVIRON["A_" toupper(ks[j])])
    }
    printf "# freeze.ini — do pipeline-check tạo, không sửa tay\n"
    for (o = 1; o <= NO; o++) {
        i = ORD[o]; printf "\n[%s]\n", SN[i]
        for (p = 1; p <= SP[i]; p++) if (PK[i, p] != "\001") printf "%s = %s\n", PK[i, p], PV[i, p]
    }
}
function get(s, k,   p) { for (p = 1; p <= SP[s]; p++) if (PK[s, p] == k) return PV[s, p]; return "" }
function has(s, k,   p) { for (p = 1; p <= SP[s]; p++) if (PK[s, p] == k) return 1; return 0 }
function add(s, k, v) { SP[s]++; PK[s, SP[s]] = k; PV[s, SP[s]] = v }
function set(s, k, v,   p) { for (p = 1; p <= SP[s]; p++) if (PK[s, p] == k) { PV[s, p] = v; return } add(s, k, v) }
function del(s, k,   p) { for (p = 1; p <= SP[s]; p++) if (PK[s, p] == k) PK[s, p] = "\001" }
function pos(s,   o) { for (o = 1; o <= NO; o++) if (ORD[o] == s) return o; return NO }
function newsec(name, at,   o) {
    NS++; SN[NS] = name; SP[NS] = 0
    for (o = NO; o >= at; o--) ORD[o + 1] = ORD[o]
    ORD[at] = NS; NO++; return NS
}
function addlints(s,   n, ls, j) { n = split(ENVIRON["LINTS"], ls, "\n"); for (j = 1; j <= n; j++) if (ls[j] != "") add(s, "lint", ls[j]) }
'

ini() {  # $1 = file, $2 = op, tham số khác là biến môi trường đặt trước khi gọi
    INIFILE=$1 OP=$2 awk "$AWKLIB
$INI"
}
ini_write() {  # $1 = file, $2 = op; ghi lại file qua file tạm
    INIFILE=$1 OP=$2 awk "$AWKLIB
$INI" > "$TMP/ini.new" && cat "$TMP/ini.new" > "$1"
}
lint_hashes() {  # $1 = feature → "rel sha" mỗi dòng
    lint_files "$1" | while IFS="$(printf '\t')" read -r rel p; do printf '%s %s\n' "$rel" "$(sha "$p")"; done
}

check_freeze() {  # $1 = feature
    fz="$1/freeze.ini"
    if [ ! -f "$fz" ]; then err freeze.ini 0 "không tồn tại — chưa chạy freeze"; return; fi
    if [ "$(ini "$fz" has_current)" != 1 ]; then err freeze.ini 0 "không có [current] — chưa freeze acceptance hiện tại"; return; fi
    acc="$1/acceptance.md"
    if [ -f "$acc" ]; then
        [ "$(sha "$acc")" = "$(KEY=acceptance ini "$fz" get)" ] || err acceptance.md 0 "ĐÃ BỊ SỬA sau khi đóng băng (hash lệch) — không được báo hoàn thành"
        writable "$acc" && err acceptance.md 0 "không còn read-only"
    fi
    check_frozen_lints "$1"
    check_frozen_specs "$1"
}

# Dòng "rel sha" của freeze.ini: rel có thể chứa dấu cách → tách theo khoảng trắng CUỐI (như LastIndexOf ở bản ps).
hash_of() {  # $1 = file "rel sha", $2 = rel → sha (rỗng nếu không có)
    R=$2 awk '{ k = $0; sub(/ [^ ]*$/, "", k); if (k == ENVIRON["R"]) { print $NF; exit } }' "$1"
}
check_frozen_lints() {  # $1 = feature — lint config/conventions đã đóng băng cùng acceptance còn nguyên
    ini "$1/freeze.ini" lints > "$TMP/frozen"
    lint_hashes "$1" > "$TMP/current"
    while IFS= read -r line; do
        rel=${line% *}; h=${line##* }; cur=$(hash_of "$TMP/current" "$rel")
        if [ -z "$cur" ]; then err "$rel" 0 "file lint đã đóng băng bị xoá/bỏ khỏi pipeline.conf"
        elif [ "$cur" != "$h" ]; then err "$rel" 0 "lint config/conventions bị sửa sau khi đóng băng — cần user đồng ý rồi chạy 'freeze --lint-only --reason'"; fi
    done < "$TMP/frozen"
    while IFS= read -r line; do
        rel=${line% *}
        [ -n "$(hash_of "$TMP/frozen" "$rel")" ] ||
            err "$rel" 0 "lint config mới chưa được đóng băng — cần user đồng ý rồi chạy 'freeze --lint-only --reason'"
    done < "$TMP/current"
}
check_frozen_specs() {  # $1 = feature — spec/concept Gauge đã đóng băng cùng acceptance còn nguyên
    root=$(find_project "$1"); [ -n "$root" ] || return 0
    ini "$1/freeze.ini" specs | while IFS= read -r line; do
        rel=${line% *}; h=${line##* }
        if [ ! -f "$root/$rel" ]; then err "$rel" 0 "spec/concept Gauge đã đóng băng cùng acceptance bị xoá"
        elif [ "$(sha "$root/$rel")" != "$h" ]; then err "$rel" 0 "spec/concept Gauge đã đóng băng cùng acceptance bị sửa — expected là hợp đồng; scenario sai thì restart từ bước 1"; fi
    done
}

set_done() {  # $1 = feature, $2 = 1 nếu PASS. done_at là thứ cho phép hook mở khoá acceptance.md.
    fz="$1/freeze.ini"
    [ -f "$fz" ] && [ "$(ini "$fz" has_current)" = 1 ] || return 0
    if [ "$2" = 1 ]; then KEY=done_at VAL=$(today) ini_write "$fz" set; else KEY=done_at ini_write "$fz" del; fi
}

acc_status() { awk 'match($0, /\*\*Trạng thái:\*\*[ \t]*[A-Z]+/) { v = substr($0, RSTART, RLENGTH); sub(/^.*:\*\*[ \t]*/, "", v); print v; exit }' "$1"; }
acc_version() { awk 'match($0, /\*\*Version:\*\*[ \t]*v[0-9]+/) { v = substr($0, RSTART, RLENGTH); sub(/^.*v/, "v", v); print v; exit }' "$1"; }

cmd_freeze() {  # $1 = feature, $2 = 1 nếu --lint-only, $3 = reason
    acc="$1/acceptance.md"; fz="$1/freeze.ini"
    has_cur=$(ini "$fz" has_current)
    if [ "$2" = 1 ]; then
        [ "$has_cur" = 1 ] || { err freeze.ini 0 "chưa freeze lần nào — chạy freeze không kèm --lint-only"; finish; }
        [ -n "$3" ] || { err freeze.ini 0 "--lint-only cần --reason (ghi user đồng ý thay đổi gì)"; finish; }
        LINTS=$(lint_hashes "$1") AT=$(today) NOTE="lint refreeze: $(printf '%s' "$3" | tr '\r\n' '  ')" ini_write "$fz" lint_refreeze
        finish "PASS — lint config đã đóng băng lại"
    fi
    # Đã đóng băng (có [current]): freeze chạy lại không được hợp thức hoá thứ đã bị sửa. Chưa done: acceptance hoặc
    # spec/concept Gauge lệch hash → restart (bất kể dòng trạng thái); lint lệch → chỉ qua bằng --lint-only --reason.
    # Đã done: giữ luật cũ — acceptance FROZEN bị sửa thì từ chối.
    if [ "$has_cur" = 1 ]; then
        done_at=$(KEY=done_at ini "$fz" get)
        if [ -f "$acc" ] && [ "$(sha "$acc")" != "$(KEY=acceptance ini "$fz" get)" ] && { [ -z "$done_at" ] || [ "$(acc_status "$acc")" = FROZEN ]; }; then
            err acceptance.md 0 "đã đóng băng rồi bị sửa (hash lệch) — không đóng băng lại tại chỗ, kể cả khi trạng thái đổi về DRAFT; bắt đầu lại từ bước 1 (pipeline-check restart)"
        fi
        if [ -z "$done_at" ]; then check_frozen_specs "$1"; check_frozen_lints "$1"; fi
        if [ "$(nerr)" -gt 0 ]; then echo "Không đóng băng lại: file đã đóng băng bị sửa."; finish; fi
    fi
    check_docs "$1" plan
    GATES_STRICT=1; check_gates "$1" plan; GATES_STRICT=
    check_handoff "$1"
    if [ "$(nerr)" -gt 0 ]; then echo "Không đóng băng: acceptance/tasks chưa đạt."; finish; fi
    version=$(acc_version "$acc")
    if [ "$has_cur" != 1 ] && [ -n "$version" ] && ini "$fz" history_versions | grep -qx "$version"; then
        err acceptance.md 0 "Version $version đã dùng cho acceptance cũ — tăng Version"; finish
    fi
    if writable "$acc"; then
        # Thay đúng 1 lần mỗi dòng trạng thái; giữ nguyên byte còn lại (kể cả kiểu xuống dòng).
        D=$(today) awk '{ if (!a && sub(/\*\*Trạng thái:\*\*[ \t]*DRAFT/, "&\001")) { sub(/DRAFT\001/, "FROZEN"); a = 1 }
            if (!b && sub(/\*\*Đóng băng:\*\*[ \t]*chưa/, "&\001")) { sub(/chưa\001/, ENVIRON["D"]); b = 1 }
            print }' "$acc" > "$TMP/acc.new" && cat "$TMP/acc.new" > "$acc"
    fi
    chmod a-w "$acc"
    spec_hashes "$1" > "$TMP/spech"
    LINTS=$(lint_hashes "$1") SPECS=$(cat "$TMP/spech") VERSION=${version:-v?} AT=$(today) ACC=$(sha "$acc") ini_write "$fz" freeze
    echo "acceptance.md: FROZEN ${version:-v?}, read-only, sha256 $(sha "$acc" | cut -c1-12)…"
    echo "lint files frozen: $(lint_files "$1" | grep -c '')"
    [ -s "$TMP/spech" ] && echo "gauge files frozen: $(grep -c '' "$TMP/spech")"
    finish
}

# ---------- restart / cleanup ----------

vnum() { printf '%s\n' "$1" | sed -n 's/.*-v0*\([0-9][0-9]*\)\.md$/\1/p'; }   # bỏ số 0 đầu (v08 → 8), như [int] ở bản ps
archives() { for f in "$1"/acceptance-v*.md; do [ -f "$f" ] && printf '%s %s\n' "$(vnum "$f")" "$f"; done | sort -n | cut -d' ' -f2-; }

SCNDIFF='
# So scenario giữa bản cũ (OLD) và bản kế tiếp (NEW): in số scenario cũ, rồi removed/added/changed.
BEGIN {
    blocks(ENVIRON["OLD"], O); if (ENVIRON["NEW"] != "") blocks(ENVIRON["NEW"], W)
    n = 0; for (k in O) n++; print n
    for (k in O) if (!(k in W)) r[k] = 1
    for (k in W) if (!(k in O)) a[k] = 1
    for (k in O) if ((k in W) && O[k] != W[k]) c[k] = 1
    print join(r); print join(a); print join(c)
}
function blocks(path, B,   line, sid, h) {
    sid = ""
    while ((getline line < path) > 0) {
        sub(/\r$/, "", line); if (!(path in SEENP)) { SEENP[path] = 1; line = nobom(line) }; h = hashes(line)
        if (line ~ /^###[ \t]+TS-[0-9]+([^A-Za-z0-9]|$)/ || h == 1 || h == 2) {
            sid = ""
            if (match(line, /^###[ \t]+TS-[0-9]+/)) { match(line, /TS-[0-9]+/); sid = substr(line, RSTART, RLENGTH); B[sid] = line; continue }
        }
        else if (sid != "") B[sid] = B[sid] "\n" line
    }
    close(path)
}
function join(arr,   out, n, j, s) { n = sorted(arr, out); s = ""; for (j = 1; j <= n; j++) s = s (j > 1 ? " " : "") out[j]; return s }
'

prune_archives() {  # $1 = feature, $2 = file liệt kê acceptance cần thu gọn (mỗi dòng 1 đường dẫn). In tổng byte giải phóng.
    feature=$1
    { archives "$feature"; [ -f "$feature/acceptance.md" ] && printf '%s\n' "$feature/acceptance.md"; } > "$TMP/chain"
    freed=0
    while IFS= read -r path; do
        [ -n "$path" ] || continue
        succ=$(awk -v p="$path" 'f { print; exit } $0 == p { f = 1 }' "$TMP/chain")
        OLD=$path NEW=$succ awk "$AWKLIB
$SCNDIFF" > "$TMP/diff"
        A_FILE=$(basename "$path") A_SHA256=$(sha "$path") A_SCENARIOS=$(sed -n 1p "$TMP/diff") \
        A_REMOVED=$(sed -n 2p "$TMP/diff") A_ADDED=$(sed -n 3p "$TMP/diff") A_CHANGED=$(sed -n 4p "$TMP/diff") \
        A_COMPARED_WITH=$([ -n "$succ" ] && basename "$succ" || echo -) A_DELETED_AT=$(today) VER="v$(vnum "$path")" \
            ini_write "$feature/freeze.ini" archive
        freed=$((freed + $(fsize "$path")))
        chmod u+w "$path" && rm -f "$path"
        awk -v p="$path" '$0 != p' "$TMP/chain" > "$TMP/chain.new" && mv "$TMP/chain.new" "$TMP/chain"
    done < "$2"
    echo "$freed"
}

cmd_restart() {  # $1 = feature, $2 = reason
    acc="$1/acceptance.md"; fz="$1/freeze.ini"
    [ -n "$2" ] || { err restart 0 "cần --reason"; finish; }
    [ -f "$acc" ] || { err acceptance.md 0 "không tồn tại — không có gì để restart"; finish; }
    version=$(acc_version "$acc"); version=${version:-v1}
    archived="$1/acceptance-$version.md"
    [ -f "$archived" ] && { err "$(basename "$archived")" 0 "đã tồn tại — version trong acceptance.md không được tăng ở lần trước"; finish; }
    mv "$acc" "$archived" && chmod a-w "$archived"
    AT=$(today) REASON=$(printf '%s' "$2" | tr '\r\n' '  ') ini_write "$fz" restart
    # Chỉ giữ bản vừa thay (tham chiếu khi viết lại); bản cũ hơn thu gọn thành tóm tắt.
    older=$(archives "$1" | grep -vxF "$archived")
    if [ -n "$older" ]; then printf '%s\n' "$older" > "$TMP/older"; prune_archives "$1" "$TMP/older" > /dev/null; fi
    vn=$(printf '%s' "${version#v}" | sed 's/^0*\([0-9]\)/\1/')   # v08: $(( 08 + 1 )) là lỗi bát phân → bỏ số 0 đầu
    echo "acceptance.md → $(basename "$archived") (read-only, lưu trữ). Bắt đầu lại từ bước 1; acceptance mới: DRAFT, Version v$(( vn + 1 ))."
    [ -n "$older" ] && echo "Đã thu gọn $(printf '%s\n' "$older" | grep -c '') acceptance cũ hơn thành tóm tắt trong freeze.ini."
    finish
}

cmd_cleanup() {  # $1 = feature
    fz="$1/freeze.ini"
    if [ ! -f "$fz" ] || [ -z "$(KEY=done_at ini "$fz" get)" ]; then
        err "$(basename "$1")" 0 "chỉ dọn sau khi feature hoàn thành (verify --stage done PASS)"; finish
    fi
    list=$(archives "$1")
    [ -n "$list" ] || finish "PASS — không có acceptance cũ"
    n=$(printf '%s\n' "$list" | grep -c '')
    printf '%s\n' "$list" > "$TMP/list"
    freed=$(prune_archives "$1" "$TMP/list")
    finish "PASS — đã dọn $n acceptance cũ ($((freed / 1024 + 1)) KB), tóm tắt lưu trong freeze.ini"
}

# ---------- project lint ----------

list_paths() {  # $1 = root → "f<TAB>rel" / "d<TAB>rel", bỏ qua .git và node_modules
    ( cd "$1" && find . \( -name .git -o -name node_modules \) -prune -o -type d -print | sed 's|^\./||' | grep -v '^\.$' | awk '{ print "d\t" $0 }'
      cd "$1" && find . \( -name .git -o -name node_modules \) -prune -o -type f -print | sed 's|^\./||' | awk '{ print "f\t" $0 }' )
}
glob_match() {  # $1 = paths file, $2 = glob, $3 = loại (f|d|*) → rel khớp
    G=$2 T=${3:-*} awk -F '\t' "$AWKLIB"'
        BEGIN { re = glob2re(ENVIRON["G"]) }
        (ENVIRON["T"] == "*" || $1 == ENVIRON["T"]) && $2 ~ re { print $2 }' "$1"
}

CONV='
BEGIN {
    n = split(ENVIRON["LINT_GROUPS"], g, "\n"); for (i = 1; i <= n; i++) if (g[i] != "") GROUP[g[i]] = 1
    n = split(ENVIRON["SKEYS"], g, "\n"); for (i = 1; i <= n; i++) if (g[i] != "") SKEY[g[i]] = 1
    load("v", ENVIRON["FILE"]); placeholders("v", "conventions.md")
    hdr = 0; ids = 0
    for (i = 1; i <= N["v"]; i++) {
        split("", c); nc = cells(L["v", i], c)
        if (nc < 0) { hdr = 0; continue }
        if (is_sep(c, nc)) continue
        split("", nx); if (i < N["v"] && is_sep(nx, cells(L["v", i + 1], nx))) { hdr = 1; THn = nc; for (j = 1; j <= nc; j++) TH[j] = c[j]; continue }
        if (!hdr) continue
        rid = c[1]
        if (rid !~ /^[A-Z]+-[0-9]+$/) continue
        if (rid in ID) E("conventions.md", i, "trùng rule ID " rid)
        ID[rid] = 1; ids++
        # Mức độ S1–S4 (standards/severity.md) quyết định vi phạm có sẵn được xử lý thế nào.
        k = col("Mức độ"); sv = (k > 0 && k <= nc) ? c[k] : ""; nsv = 0
        while (match(sv, /S[0-9]+/)) {
            s = substr(sv, RSTART, RLENGTH); nsv++
            if (s != "S1" && s != "S2" && s != "S3" && s != "S4") E("conventions.md", i, rid " mức độ không hợp lệ: " s " (S1–S4)")
            sv = substr(sv, RSTART + RLENGTH)
        }
        if (!nsv) E("conventions.md", i, rid " thiếu \047Mức độ\047 (S1–S4)")
        k = col("Kiểm bằng"); how = (k > 0 && k <= nc) ? c[k] : ""
        if (how == "") { E("conventions.md", i, rid " thiếu \047Kiểm bằng\047"); continue }
        np = split(how, parts, "/")
        for (p = 1; p <= np; p++) {
            part = trim(parts[p])
            if (part == "review" || index(part, "hook") == 1) continue
            if (index(part, "comments") == 1) {
                if (!ENVIRON["HAS_COMMENTS"]) E("conventions.md", i, rid " dựa vào \047comments\047 nhưng pipeline.conf chưa có comments.include")
                continue
            }
            if (index(part, "structure") == 1) {
                key = index(part, ".") ? substr(part, index(part, ".") + 1) : ""
                if (!(key in SKEY)) E("conventions.md", i, rid " dựa vào \047" part "\047 nhưng pipeline.conf không có structure." key)
                continue
            }
            grp = part; if (index(grp, ":")) grp = substr(grp, 1, index(grp, ":") - 1); grp = trim(grp)
            if (!(grp in GROUP)) E("conventions.md", i, rid " dựa vào nhóm lint \047" grp "\047 không có trong pipeline.conf")
        }
    }
    if (!ids) E("conventions.md", 0, "không có rule nào (ARCH-01, NAME-01...)")
}
'

DEBT='
# Sổ nợ kỹ thuật: S1 không được tồn đọng; S2/S3 chưa xong phải có xử lý + hạn; quá hạn → WARN (in ra dòng "W\t...").
BEGIN {
    load("d", ENVIRON["FILE"]); table("d", 1, N["d"] + 1)
    cs = col("Mức"); cx = col("Xử lý"); cd = col("Hạn"); ct = col("Trạng thái"); today = ENVIRON["TODAY"]
    for (k = 1; k <= TRn; k++) {
        id = TRc[k, 1]; l = TRl[k]
        if (id !~ /^D[0-9]+$/) { E("debt.md", l, "ID không hợp lệ: " id " (dạng D<n>)"); continue }
        if (id in IDS) E("debt.md", l, "trùng ID " id)
        IDS[id] = 1
        sev = cell(k, cs); st = cell(k, ct); due = cell(k, cd)
        if (sev != "S1" && sev != "S2" && sev != "S3" && sev != "S4") { E("debt.md", l, id " mức \047" sev "\047 không hợp lệ (S1–S4)"); continue }
        if (st != "open" && st != "doing" && st != "done") { E("debt.md", l, id " trạng thái \047" st "\047 không hợp lệ (open | doing | done)"); continue }
        if (st == "done") continue
        if (sev == "S1") { E("debt.md", l, id " mức S1 chưa xử lý — S1 không được tồn đọng, sửa ngay"); continue }
        if (sev == "S4") continue
        if (cell(k, cx) == "") E("debt.md", l, id " thiếu Xử lý (task/ticket)")
        if (due !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/) E("debt.md", l, id " thiếu Hạn (YYYY-MM-DD)")
        else if (due < today) print "W\tdebt: " id " (" sev ") quá hạn " due
    }
}
'

COMMENTS='
# Comment nhắc lại code (CMT-05) — heuristic, phải giống hệt bản PowerShell.
BEGIN {
    n = split("a an the of to and or is are this that it for in on with by be then here we now của các những một cho và là này đó theo từ vào với để thì biến hàm giá trị mới rồi sẽ đã đang", w, " ")
    for (i = 1; i <= n; i++) STOP[w[i]] = 1
    NV = split("trả về=return|kiểm tra=check validate|khởi tạo=init constructor|danh sách=list|người dùng=user|lấy=get fetch|gán=set assign|đặt=set|gọi=call|tăng=increment|giảm=decrement|tạo=create new|duyệt=for each|lặp=for while loop|nếu=if|xoá=delete remove|xóa=delete remove|lưu=save store|in ra=print log|cập nhật=update set|thêm=add push append", vt, "|")
    for (i = 1; i <= NV; i++) { k = index(vt[i], "="); VI[i] = substr(vt[i], 1, k - 1); VC[i] = substr(vt[i], k + 1) }
    NP = split("À=à Á=á Â=â Ã=ã È=è É=é Ê=ê Ì=ì Í=í Ò=ò Ó=ó Ô=ô Õ=õ Ù=ù Ú=ú Ý=ý Ă=ă Đ=đ Ĩ=ĩ Ũ=ũ Ơ=ơ Ư=ư Ạ=ạ Ả=ả Ấ=ấ Ầ=ầ Ẩ=ẩ Ẫ=ẫ Ậ=ậ Ắ=ắ Ằ=ằ Ẳ=ẳ Ẵ=ẵ Ặ=ặ Ẹ=ẹ Ẻ=ẻ Ẽ=ẽ Ế=ế Ề=ề Ể=ể Ễ=ễ Ệ=ệ Ỉ=ỉ Ị=ị Ọ=ọ Ỏ=ỏ Ố=ố Ồ=ồ Ổ=ổ Ỗ=ỗ Ộ=ộ Ớ=ớ Ờ=ờ Ở=ở Ỡ=ỡ Ợ=ợ Ụ=ụ Ủ=ủ Ứ=ứ Ừ=ừ Ử=ử Ữ=ữ Ự=ự Ỳ=ỳ Ỵ=ỵ Ỷ=ỷ Ỹ=ỹ", vp, " ")
    for (i = 1; i <= NP; i++) { k = index(vp[i], "="); UP[i] = substr(vp[i], 1, k - 1); LO[i] = substr(vp[i], k + 1) }
    split(".ts .tsx .js .jsx .mjs .java .kt .kts .go .swift .dart .c .cc .cpp .h .hpp .cs .m .rs .scala", w, " "); for (i in w) SLASH[w[i]] = 1
    split(".py .sh .bash .rb .r .pl", w, " "); for (i in w) HASH[w[i]] = 1
    ND = split("todo fixme noqa type: eslint tslint prettier pylint ruff nolint swiftlint ktlint @ts- istanbul region endregion mark: nosec pragma !", DIR, " ")
    nf = split(ENVIRON["FILES"], files, "\n")
    for (f = 1; f <= nf; f++) if (files[f] != "") scan(files[f])
}
function lc(s,   i) { s = tolower(s); for (i = 1; i <= NP; i++) gsub(UP[i], LO[i], s); return s }
function replace_all(s, a, b,   out, k) { out = ""; while ((k = index(s, a))) { out = out substr(s, 1, k - 1) b; s = substr(s, k + length(a)) } return out s }
# Từ = chuỗi chữ/số ASCII hoặc byte ngoài ASCII; tách camelCase, viết thường.
function words(s, arr,   out, i, c, prev, n) {
    out = ""; prev = ""
    for (i = 1; i <= length(s); i++) { c = substr(s, i, 1); if (c ~ /[A-Z]/ && prev ~ /[a-z0-9]/) out = out " "; out = out c; prev = c }
    gsub(/[^A-Za-z0-9\200-\377]+/, " ", out)
    n = split(lc(out), arr, " ")
    return n
}
function restates(body, code,   cw, n, i, j, text, gn, galt, gverb, alt, na, hit, unmatched, verbhit, codeset, w) {
    code = replace_all(code, "++", " increment "); code = replace_all(code, "--", " decrement ")
    code = replace_all(code, "+=", " increment add "); code = replace_all(code, "-=", " decrement ")
    n = words(code, cw); for (i = 1; i <= n; i++) codeset[cw[i]] = 1
    text = lc(body); gn = 0
    for (i = 1; i <= NV; i++) if (index(text, VI[i])) { gn++; galt[gn] = VC[i]; gverb[gn] = 1; text = replace_all(text, VI[i], " ") }
    n = words(text, w)
    for (i = 1; i <= n; i++) if (!(w[i] in STOP)) { gn++; galt[gn] = w[i]; gverb[gn] = 0 }
    if (!gn || gn > 8) return 0
    unmatched = 0; verbhit = 0
    for (i = 1; i <= gn; i++) {
        na = split(galt[i], alt, " "); hit = 0
        for (j = 1; j <= na; j++) if (alt[j] in codeset) hit = 1
        if (!hit) unmatched++; else if (gverb[i]) verbhit = 1
    }
    if (!unmatched) return 1
    return verbhit && gn <= 4 && unmatched <= 2
}
function scan(rel,   path, ext, marker, skip, nl, line, i, s, body, prev, low, d, isdir, nxt, j) {
    path = ENVIRON["ROOT"] "/" rel
    ext = rel; if (match(ext, /\.[^.\/]*$/)) ext = tolower(substr(ext, RSTART)); else ext = ""
    marker = (ext in SLASH) ? "//" : (ext in HASH) ? "#" : ""
    if (marker == "") return
    skip = (marker == "#") ? "##" : "///"
    nl = 0; split("", line)
    while ((getline s < path) > 0) { sub(/\r$/, "", s); if (!nl) s = nobom(s); line[++nl] = s }
    close(path)
    for (i = 1; i <= nl; i++) {
        s = trim(line[i])
        if (index(s, marker) != 1 || index(s, skip) == 1) continue
        body = trim(substr(s, length(marker) + 1))
        prev = (i > 1) ? trim(line[i - 1]) : ""
        low = tolower(body); isdir = 0
        for (d = 1; d <= ND; d++) if (index(low, DIR[d]) == 1) isdir = 1
        # Bỏ qua: rỗng, chỉ thị của tool, dòng kẻ chia mục, hoặc dòng thuộc khối comment nhiều dòng.
        if (body == "" || isdir || body ~ /[-=*#~][-=*#~][-=*#~]/ || (index(prev, marker) == 1 && index(prev, "#!") != 1)) continue
        nxt = ""
        for (j = i + 1; j <= nl; j++) if (trim(line[j]) != "") { nxt = trim(line[j]); break }
        if (nxt == "" || index(nxt, marker) == 1) continue
        if (restates(body, nxt)) E(rel, i, "comment nhắc lại code (CMT-05): " s)
    }
}
'

check_scale() {  # $1 = root, $2 = paths file
    profile=$(conf_first "$1" scale.profile)
    [ -n "$profile" ] || return 0
    src=$(conf_first "$1" scale.src); src=${src:-src}
    [ -d "$1/$src" ] || return 0
    hint="profile $profile → xem xét nâng cấp cấu trúc (skill sj96-project-init, mục Nâng cấp cấu trúc)"
    awk -F '\t' -v s="$src/" '$1 == "f" && index($2, s) == 1 { n = split($2, p, "/"); if (p[n] != "README.md") print $2 }' "$2" > "$TMP/srcfiles"
    max=$(conf_first "$1" scale.max_depth)
    if [ -n "$max" ]; then
        awk -v s="$src" -v m="$max" -v h="$hint" '{ r = substr($0, length(s) + 2); n = split(r, p, "/"); if (n > m) { c++; if (first == "" || $0 < first) first = $0 } }
            END { if (c) print "scale: " c " file sâu hơn " m " cấp (vd: " first ") — " h }' "$TMP/srcfiles" >> "$TMP/warns"
    fi
    max=$(conf_first "$1" scale.max_files_per_dir)
    if [ -n "$max" ]; then
        awk -v m="$max" -v h="$hint" '{ d = $0; sub(/\/[^\/]*$/, "", d); c[d]++ } END { for (d in c) if (c[d] > m) print c[d] "\t" d }' "$TMP/srcfiles" |
            sort -t "$(printf '\t')" -k1,1nr | awk -F '\t' -v m="$max" -v h="$hint" '{ print "scale: " $2 " có " $1 " file > " m " — " h }' >> "$TMP/warns"
    fi
    fg=$(conf_first "$1" scale.feature_glob)
    if [ -n "$fg" ]; then
        glob_match "$2" "$fg" d > "$TMP/features"
        max=$(conf_first "$1" scale.max_features); nfeat=$(grep -c '' "$TMP/features")
        [ -n "$max" ] && [ "$nfeat" -gt "$max" ] && printf '%s\n' "scale: $nfeat feature > $max — $hint" >> "$TMP/warns"
        max=$(conf_first "$1" scale.max_files_per_feature)
        if [ -n "$max" ]; then
            while IFS= read -r f; do
                n=$(awk -F '\t' -v s="$f/" '$1 == "f" && index($2, s) == 1' "$2" | grep -c '')
                [ "$n" -gt "$max" ] && printf '%s\n' "scale: feature $(basename "$f") có $n file > $max — $hint" >> "$TMP/warns"
            done < "$TMP/features"
        fi
    fi
    max=$(conf_first "$1" scale.max_shared_files)
    if [ -n "$max" ]; then
        n=0
        for d in $(conf_values "$1" scale.shared_dir); do
            n=$((n + $(awk -F '\t' -v s="$d/" '$1 == "f" && index($2, s) == 1' "$2" | grep -c '')))
        done
        [ "$n" -gt "$max" ] && printf '%s\n' "scale: shared có $n file > $max — $hint" >> "$TMP/warns"
    fi
}

# ---------- Gauge spec ----------
# Động từ mở đầu step/concept (viết thường); project thêm bằng "specs.verb = ..." trong pipeline.conf.
DEFAULT_VERBS='bấm
chạm
chọn
nhập
xoá
xóa
thiết lập
kiểm tra
xem
mở
đóng
gọi
gửi request
gửi yêu cầu
đăng nhập
đăng xuất
vuốt
cuộn
chờ
quay lại
tạo
cập nhật
lưu
tải
chuẩn bị
bật
tắt
đặt
khởi động
huỷ
hủy
xác nhận
đồng ý
từ chối
lấy
dùng
đổi
nạp
chuyển
thanh toán'

spec_files() {  # $1 = root, $2 = đuôi (.spec | .cpt) → rel đã sắp (ordinal) trong các thư mục specs.dir
    conf_values "$1" specs.dir | while IFS= read -r d; do
        awk -F '\t' -v s="$d/" -v e="$2" '$1 == "f" && index($2, s) == 1 && substr($2, length($2) - length(e) + 1) == e { print $2 }' "$TMP/paths"
    done | sort
}
impl_files() {  # $1 = root → rel file trong các thư mục specs.impl
    conf_values "$1" specs.impl | while IFS= read -r d; do
        awk -F '\t' -v s="$d/" '$1 == "f" && index($2, s) == 1 { print $2 }' "$TMP/paths"
    done | sort
}

SPECS='
BEGIN {
    nv = split(ENVIRON["VERBS"], vv, "\n"); for (i = 1; i <= nv; i++) if (vv[i] != "") VERB[++NV] = vv[i]
    W = ENVIRON["WINDOW"] + 0; if (W < 1) W = 3
    MSG = "step phải bắt đầu bằng động từ viết thường (bấm, chọn, nhập, kiểm tra, ...): "
    nd = split(ENVIRON["DIRS"], DIRS, "\n"); MAXD = ENVIRON["DEPTH"] + 0; if (MAXD < 1) MAXD = 3
    split("test tests spec specs misc other others temp tmp new old example sample demo", g, " "); for (i in g) GENERIC[g[i]] = 1
    n = split(ENVIRON["SPEC_LIST"], f, "\n"); for (i = 1; i <= n; i++) if (f[i] != "") path_check(f[i])
    n = split(ENVIRON["CPT_LIST"], f, "\n"); for (i = 1; i <= n; i++) if (f[i] != "") path_check(f[i])
    n = split(ENVIRON["SPEC_LIST"], f, "\n"); for (i = 1; i <= n; i++) if (f[i] != "") spec(f[i])
    for (i = 1; i <= NC; i++) {
        k = CORD[i]; if (CN[k] < 2) continue
        loc = CFIRST[k]; p = loc; sub(/:[0-9]+$/, "", p); ln = substr(loc, length(p) + 2)
        E(p, ln + 0, "chuỗi " W " step lặp lại ở " CN[k] " nơi (" CL[k] ") — gom thành concept")
    }
    n = split(ENVIRON["CPT_LIST"], f, "\n"); for (i = 1; i <= n; i++) if (f[i] != "") concept(f[i])
    n = split(ENVIRON["IMPL_LIST"], f, "\n"); for (i = 1; i <= n; i++) if (f[i] != "") impl(f[i])
}
# Cấu trúc thư mục: tối đa <nhóm>/<tính năng>/<file> dưới thư mục spec, tên [a-z0-9-], không tên chung chung.
function path_check(rel,   j, d, rest, n, parts, seg) {
    d = ""; for (j = 1; j <= nd; j++) if (DIRS[j] != "" && index(rel, DIRS[j] "/") == 1) { d = DIRS[j]; break }
    if (d == "") return
    rest = substr(rel, length(d) + 2); n = split(rest, parts, "/")
    if (n > MAXD) E(rel, 0, "thư mục spec sâu quá " MAXD " cấp (tối đa <nhóm>/<tính năng>/<file>)")
    for (j = 1; j <= n; j++) {
        seg = parts[j]; if (j == n) sub(/\.[^.]*$/, "", seg)
        if (seg !~ /^[a-z0-9]+(-[a-z0-9]+)*$/) E(rel, 0, "tên '\''" seg "'\'' sai quy tắc (chữ thường không dấu, chỉ [a-z0-9] và -)")
        else if (seg in GENERIC) E(rel, 0, "tên chung chung '\''" seg "'\'' — đặt theo tính năng/nội dung")
    }
}
function verb_ok(t,   i) { for (i = 1; i <= NV; i++) if (t == VERB[i] || index(t, VERB[i] " ") == 1) return 1; return 0 }
function norm(t) { gsub(/"[^"]*"/, "\"_\"", t); gsub(/<[^>]*>/, "<_>", t); return t }
function check_tags(rel, line, list,   n, a, j, t) {
    n = split(list, a, ",")
    for (j = 1; j <= n; j++) { t = trim(a[j]); if (t != "" && t !~ /^[a-z0-9]+(-[a-z0-9]+)*$/) E(rel, line, "tag \047" t "\047 sai quy tắc (chữ thường không dấu, chỉ [a-z0-9] và -)") }
}
function close_scenario(rel,   ids, j, n, a, t, id, p, key, q, ns, na) {
    if (!SC) return
    check_tags(rel, (STL ? STL : SL), STAGS)
    if (tolower(SN) ~ /ts-[0-9]+/) E(rel, SL, "tên scenario không được chứa ID — chuyển ID thành tag (vd: ts-01)")
    ids = 0; n = split(STAGS, a, ",")
    for (j = 1; j <= n; j++) { t = trim(a[j]); if (t ~ /^ts-[0-9]+$/) { ids++; id = t } }
    if (!ids) E(rel, SL, "scenario thiếu tag ts-<n> (truy vết về test scenario)")
    else if (ids > 1) E(rel, SL, "scenario có nhiều hơn 1 tag ts-<n>")
    else if (id in SEEN) E(rel, SL, "trùng tag " id " trong spec")
    else SEEN[id] = 1
    # Mỗi scenario đúng 1 tag severity (s1–s3: hậu quả khi FAIL) và 1 tag area (a1–a4: độ rộng ảnh hưởng) — skill sj96-test-design.
    ns = 0; na = 0
    for (j = 1; j <= n; j++) { t = trim(a[j]); if (t ~ /^s[1-3]$/) ns++; if (t ~ /^a[1-4]$/) na++ }
    if (!ns) E(rel, SL, "scenario thiếu tag severity (s1 | s2 | s3)"); else if (ns > 1) E(rel, SL, "scenario có nhiều hơn 1 tag severity")
    if (!na) E(rel, SL, "scenario thiếu tag area (a1 | a2 | a3 | a4)"); else if (na > 1) E(rel, SL, "scenario có nhiều hơn 1 tag area")
    for (p = 1; p + W - 1 <= NS; p++) {
        key = ""; for (q = p; q < p + W; q++) key = key (q > p ? "\n" : "") NORM[q]
        if (!(key in CN)) { CORD[++NC] = key; CN[key] = 0; CL[key] = ""; CFIRST[key] = rel ":" STEPL[p] }
        CN[key]++; CL[key] = CL[key] (CL[key] != "" ? ", " : "") rel ":" STEPL[p]
    }
    SC = 0
}
function spec(rel,   path, l, n, m, t, specTagsDone, specTags, j, d, parts, np, feature, a, has) {
    path = ENVIRON["ROOT"] "/" rel; n = 0; SC = 0; split("", SEEN); specTagsDone = 0; specTags = ""
    while ((getline l < path) > 0) {
        n++; sub(/\r$/, "", l); if (n == 1) l = nobom(l)
        if (l ~ /^##[ \t]/) {
            close_scenario(rel); SC = 1; SL = n; SN = l; sub(/^##[ \t]+/, "", SN); SN = trim(SN); STL = 0; STAGS = ""; NS = 0
            continue
        }
        if (substr(l, 1, 3) == "___") { close_scenario(rel); continue }
        if (l ~ /^Tags:/) {
            t = l; sub(/^Tags:[ \t]*/, "", t)
            if (!SC) { if (!specTagsDone) { specTagsDone = n; specTags = t; check_tags(rel, n, t) } }
            else if (!STL && !NS) { STL = n; STAGS = t }
            continue
        }
        if (l ~ /^\*[ \t]/) {
            t = l; sub(/^\*[ \t]+/, "", t); t = trim(t)
            if (!verb_ok(t)) E(rel, n, MSG t)
            if (SC) { NS++; NORM[NS] = norm(t); STEPL[NS] = n }
        }
    }
    close(path); close_scenario(rel)
    # Thư mục tính năng = slug tính năng = tag ở dòng Tags đầu spec: ts-<n> chỉ duy nhất trong 1 spec nên lọc chạy
    # bằng --tags "ts-01 & <tính năng>".
    d = ""; for (j = 1; j <= nd; j++) if (DIRS[j] != "" && index(rel, DIRS[j] "/") == 1) { d = DIRS[j]; break }
    if (d == "") return
    np = split(substr(rel, length(d) + 2), parts, "/")
    if (np < 2) return
    feature = parts[np - 1]; has = 0; m = split(specTags, a, ",")
    for (j = 1; j <= m; j++) if (trim(a[j]) == feature) has = 1
    if (!has) E(rel, specTagsDone, "spec thiếu tag tính năng \047" feature "\047 ở dòng Tags đầu spec (thư mục tính năng = slug = tag)")
}
function concept(rel,   path, l, n, t, key) {
    path = ENVIRON["ROOT"] "/" rel; n = 0
    while ((getline l < path) > 0) {
        n++; sub(/\r$/, "", l); if (n == 1) l = nobom(l)
        if (l ~ /^#[ \t]/) {
            t = l; sub(/^#[ \t]+/, "", t); t = trim(t)
            if (!verb_ok(t)) E(rel, n, "concept phải bắt đầu bằng động từ viết thường (bấm, chọn, nhập, kiểm tra, ...): " t)
            key = t; gsub(/<[^>]*>/, "<_>", key)
            if (key in CONC) E(rel, n, "trùng concept \047" t "\047 (đã có ở " CONC[key] ")"); else CONC[key] = rel ":" n
            continue
        }
        if (l ~ /^\*[ \t]/) { t = l; sub(/^\*[ \t]+/, "", t); t = trim(t); if (!verb_ok(t)) E(rel, n, MSG t) }
    }
    close(path)
}
function impl(rel,   path, l, n, t, q) {
    path = ENVIRON["ROOT"] "/" rel; n = 0
    while ((getline l < path) > 0) {
        n++; sub(/\r$/, "", l); if (n == 1) l = nobom(l)
        if (!match(l, /@[Ss]tep\([ \t]*["'\'']/)) continue
        t = substr(l, RSTART + RLENGTH); q = substr(l, RSTART + RLENGTH - 1, 1)
        if (!index(t, q)) continue
        t = substr(t, 1, index(t, q) - 1)
        if (!verb_ok(t)) E(rel, n, "step implementation phải bắt đầu bằng động từ viết thường: " t)
    }
    close(path)
}
'

STEPKEY='function stepkey(t) { gsub(/"([\\].|[^"\\])*"/, "{}", t); gsub(/<[^>]*>/, "{}", t); sub(/^[ \t]+/, "", t); sub(/[ \t]+$/, "", t); return t }'

steps_unused() {  # $1 = root — step/concept không spec/concept nào dùng (bằng chứng cho xoá; thư viện core_* là hợp đồng chung, bỏ qua)
    root=$1
    {
        spec_files "$root" .spec; spec_files "$root" .cpt
    } | while IFS= read -r rel; do
        awk "$STEPKEY"'{ sub(/\r$/, ""); if (NR == 1) sub(/^\357\273\277/, "") }/^\*[ \t]/ { t = $0; sub(/^\*[ \t]+/, "", t); print stepkey(t) }' "$root/$rel"
    done > "$TMP/used"
    {
        impl_files "$root" | while IFS= read -r rel; do
            case ${rel##*/} in core_*) continue ;; esac
            awk -v rel="$rel" '{ sub(/\r$/, ""); if (NR == 1) sub(/^\357\273\277/, "") }match($0, /@[Ss]tep\([ \t]*["\047]/) { t = substr($0, RSTART + RLENGTH); q = substr($0, RSTART + RLENGTH - 1, 1)
                if (index(t, q)) print "step\t" substr(t, 1, index(t, q) - 1) "\t" rel ":" NR }' "$root/$rel"
        done
        spec_files "$root" .cpt | while IFS= read -r rel; do
            awk -v rel="$rel" '{ sub(/\r$/, ""); if (NR == 1) sub(/^\357\273\277/, "") }/^#[ \t]/ { t = $0; sub(/^#[ \t]+/, "", t); sub(/[ \t]+$/, "", t); print "concept\t" t "\t" rel ":" NR }' "$root/$rel"
        done
    } | USED="$TMP/used" awk -F '\t' "$STEPKEY"'
        BEGIN { while ((getline l < ENVIRON["USED"]) > 0) U[l] = 1 }
        { k = stepkey($2)
          # Tham số bảng không nằm trên dòng step → step có <table> cuối cũng khớp dạng bỏ tham số cuối.
          if ((k in U) || (substr(k, length(k) - 2) == " {}" && (substr(k, 1, length(k) - 3) in U))) next
          print "unused " $1 ": " $2 "  (" $3 ")" }'
}

cmd_steps() {  # $1 = project, $2 = grep, $3 = 1 nếu --unused — danh mục step implementation + concept để dùng lại trước khi viết mới
    root=$(find_project "$1")
    [ -n "$root" ] || { err docs/pipeline.conf 0 "không tìm thấy — chạy skill sj96-project-init"; finish; }
    list_paths "$root" > "$TMP/paths"
    if [ "${3:-0}" = 1 ]; then
        steps_unused "$root" | { if [ -n "$2" ]; then grep -F -- "$2"; else cat; fi; } | sort > "$TMP/steps"
        cat "$TMP/steps"
        echo "RESULT: $(grep -c '' "$TMP/steps") mục"
        exit 0
    fi
    {
        impl_files "$root" | while IFS= read -r rel; do
            awk -v rel="$rel" '{ sub(/\r$/, ""); if (NR == 1) sub(/^\357\273\277/, "") }match($0, /@[Ss]tep\([ \t]*["\047]/) { t = substr($0, RSTART + RLENGTH); q = substr($0, RSTART + RLENGTH - 1, 1)
                if (index(t, q)) print "step: " substr(t, 1, index(t, q) - 1) "  (" rel ":" NR ")" }' "$root/$rel"
        done
        spec_files "$root" .cpt | while IFS= read -r rel; do
            awk -v rel="$rel" '{ sub(/\r$/, ""); if (NR == 1) sub(/^\357\273\277/, "") }/^#[ \t]/ { t = $0; sub(/^#[ \t]+/, "", t); sub(/[ \t]+$/, "", t); print "concept: " t "  (" rel ":" NR ")" }' "$root/$rel"
        done
    } | { if [ -n "$2" ]; then grep -F -- "$2"; else cat; fi; } | sort > "$TMP/steps"
    cat "$TMP/steps"
    echo "RESULT: $(grep -c '' "$TMP/steps") mục"
    exit 0
}

cmd_lint() {  # $1 = project, $2 = tail — lint_scope (task|full) đặt ở main
    root=$(find_project "$1")
    [ -n "$root" ] || { err docs/pipeline.conf 0 "không tìm thấy — chạy skill sj96-project-init"; finish; }
    list_paths "$root" > "$TMP/paths"

    if [ -f "$root/docs/conventions.md" ]; then
        LINT_GROUPS=$(conf_lint "$root" | cut -f1) \
        SKEYS=$(for k in required forbidden naming each_dir_has; do [ -n "$(conf_first "$root" "structure.$k")" ] && echo "$k"; done) \
        HAS_COMMENTS=$([ -n "$(conf_first "$root" comments.include)" ] && echo 1) \
        FILE="$root/docs/conventions.md" awk "$AWKLIB
$CONV" >> "$TMP/errs"
    else
        err conventions.md 0 "không tồn tại — tạo bằng skill sj96-project-init"
    fi
    if [ -f "$root/docs/debt.md" ]; then
        FILE="$root/docs/debt.md" TODAY=$(today) awk "$AWKLIB
$DEBT" > "$TMP/debt"
        grep -v "$(printf '^W\t')" "$TMP/debt" >> "$TMP/errs"
        sed -n "s/$(printf '^W\t')//p" "$TMP/debt" >> "$TMP/warns"
    fi

    conf_values "$root" structure.required | while IFS= read -r rel; do
        [ -e "$root/$rel" ] || err "$rel" 0 "structure: bắt buộc có nhưng không tồn tại"
    done
    conf_values "$root" structure.forbidden | while IFS= read -r g; do
        glob_match "$TMP/paths" "$g" | while IFS= read -r p; do err "$p" 0 "structure: khớp mẫu cấm '$g'"; done
    done
    conf_values "$root" structure.naming | while IFS= read -r v; do
        g=$(printf '%s' "$v" | sed 's/[ \t]*=>.*//'); rx=$(printf '%s' "$v" | sed 's/^.*=>[ \t]*//')
        glob_match "$TMP/paths" "$g" | RX=$rx awk '{ n = split($0, p, "/"); if (p[n] !~ ENVIRON["RX"]) print $0 }' |
            while IFS= read -r p; do err "$p" 0 "naming: tên không khớp /$rx/"; done
    done
    conf_values "$root" structure.each_dir_has | while IFS= read -r v; do
        g=$(printf '%s' "$v" | sed 's/[ \t]*=>.*//'); names=$(printf '%s' "$v" | sed 's/^.*=>[ \t]*//' | tr ',' '\n')
        glob_match "$TMP/paths" "$g" d | while IFS= read -r d; do
            printf '%s\n' "$names" | while IFS= read -r n; do
                n=$(printf '%s' "$n" | sed 's/^[ \t]*//; s/[ \t]*$//'); [ -n "$n" ] || continue
                [ -e "$root/$d/$n" ] || err "$d" 0 "structure: thiếu $n"
            done
        done
    done
    files=$(conf_values "$root" comments.include | while IFS= read -r g; do glob_match "$TMP/paths" "$g" f; done)
    if [ -n "$files" ]; then
        FILES=$files ROOT=$root awk "$AWKLIB
$COMMENTS" >> "$TMP/errs"
    fi
    if [ -n "$(conf_first "$root" specs.dir)" ]; then
        # Quy tắc viết spec Gauge (skill sj96-gauge-automation): ID là tag ts-<n>, không nằm trong tên scenario; tag [a-z0-9-];
        # step/concept/step implementation mở đầu bằng động từ viết thường; concept không trùng; chuỗi step lặp → concept.
        spec_files "$root" .spec > "$TMP/specs"; spec_files "$root" .cpt > "$TMP/cpts"; impl_files "$root" > "$TMP/impls"
        SPEC_LIST=$(cat "$TMP/specs") CPT_LIST=$(cat "$TMP/cpts") IMPL_LIST=$(cat "$TMP/impls") ROOT=$root \
        DIRS=$(conf_values "$root" specs.dir) DEPTH=$(conf_first "$root" specs.depth) \
        VERBS="$DEFAULT_VERBS
$(conf_values "$root" specs.verb)" WINDOW=$(conf_first "$root" specs.chain) awk "$AWKLIB
$SPECS" >> "$TMP/errs"
    fi
    check_scale "$root" "$TMP/paths"
    run_cmds "$root" lint. "$2"
    finish
}

cmd_fix() {  # $1 = project, $2 = tail. Tự sửa format/import bằng công cụ của stack — thay cho việc agent sửa tay.
    root=$(find_project "$1")
    [ -n "$root" ] || { err docs/pipeline.conf 0 "không tìm thấy — chạy skill sj96-project-init"; finish; }
    [ -n "$(conf_cmds "$root" fix.)" ] || finish "PASS — pipeline.conf chưa có lệnh fix.*"
    run_cmds "$root" fix. "$2"
    finish
}

# ---------- lessons ----------
LESSONS='
BEGIN {
    dir = ENVIRON["DIR"]; load("i", dir "/index.md")
    vi = 0; for (i = 1; i <= N["i"]; i++) if (index(L["i", i], "Tag vocabulary")) { vi = i; break }
    if (!vi) E("index.md", 0, "thiếu \047Tag vocabulary\047")
    else for (i = vi; i <= N["i"]; i++) {
        if (substr(trim(L["i", i]), 1, 1) == "|") break
        s = L["i", i]
        while (match(s, /`#[A-Za-z0-9_-]+`/)) { VOC[substr(s, RSTART + 1, RLENGTH - 2)] = 1; s = substr(s, RSTART + RLENGTH) }
    }
    table("i", 1, N["i"] + 1)
    nf = split(ENVIRON["LFILES"], lf, "\n")
    for (k = 1; k <= TRn; k++) {
        lid = TRc[k, 1]
        if (lid !~ /^[SL][0-9]+$/) { E("index.md", TRl[k], "ID không hợp lệ: " lid); continue }
        if (lid in IDS) E("index.md", TRl[k], "trùng ID " lid)
        IDS[lid] = 1
        s = cell(k, 2)
        while (match(s, /#[A-Za-z0-9_-]+/)) { t = substr(s, RSTART, RLENGTH); if (!(t in VOC)) E("index.md", TRl[k], lid " tag " t " chưa có trong vocabulary"); s = substr(s, RSTART + RLENGTH) }
        if (cell(k, 3) == "" || cell(k, 4) == "") E("index.md", TRl[k], lid " thiếu quy tắc hoặc dấu hiệu nhận biết")
        file = ""
        for (j = 1; j <= nf; j++) if (index(lf[j], lid "-") == 1) { file = lf[j]; break }
        if (file == "") { E("index.md", TRl[k], lid " không có file lessons/" lid "-<slug>.md"); continue }
        n = 0; active = 0
        while ((getline line < (dir "/lessons/" file)) > 0) { n++; if (line ~ /\*\*Trạng thái:\*\*[ \t]*active/) active = 1 }
        close(dir "/lessons/" file)
        if (n > 20) E(file, 0, "dài quá 20 dòng — rút gọn")
        if (!active) E(file, 0, "có trong index nhưng không còn active — xoá khỏi index")
    }
    if (TRn > 60) E("index.md", 0, TRn " lesson > 60 — gộp/graduate (skill sj96-shared-knowledge)")
    for (j = 1; j <= nf; j++) {
        if (lf[j] == "") continue
        split(lf[j], p, "-"); lid = p[1]; active = 0
        while ((getline line < (dir "/lessons/" lf[j])) > 0) if (line ~ /\*\*Trạng thái:\*\*[ \t]*active/) active = 1
        close(dir "/lessons/" lf[j])
        if (!(lid in IDS) && active) E(lf[j], 0, lid " active nhưng không có trong index")
    }
}
'

cmd_lessons() {
    [ -f "$1/index.md" ] || { err index.md 0 "không tồn tại"; finish; }
    LFILES=$( [ -d "$1/lessons" ] && cd "$1/lessons" && for f in *.md; do [ -f "$f" ] && printf '%s\n' "$f"; done | sort) \
    DIR=$1 awk "$AWKLIB
$LESSONS" >> "$TMP/errs"
    finish
}

# ---------- song song: đợt task, gộp changelog theo task ----------
# Đợt = nhóm task chạy cùng lúc được: mọi phụ thuộc đã xong (hoặc ở đợt trước) và không chung file trong bảng Output.
# "Giao ngay" = task của đợt 1 chưa chạy — điều phối viên giao hết cùng lúc, chạy lại lệnh mỗi khi một task xong.
WAVES='
# Trạng thái hợp lệ (templates/task-breakdown.md): todo | doing | done | blocked (<lý do>) — không phân biệt hoa/thường.
# Phụ thuộc: T<n> cách nhau bằng dấu phẩy/khoảng trắng (t1 = T1), không có thì — hoặc -; dạng khác (T1–T3, "T1 (API)") là lỗi.
# File của task: cột "Đường dẫn" của bảng trong mục "### T<n>" (bỏ backtick, bỏ ./ đầu); heading khác kết thúc mục task.
function bad(m) { NBAD++; print "ERR tasks.md\t" m }
BEGIN {
    load("t", ENVIRON["F_T"]); NKC = (ENVIRON["NXW"] != "") ? split(ENVIRON["NXKHI"], KC, "\n") : 0
    if (!section("t", "Tổng quan", 2)) { print "ERR tasks.md\tthiếu mục \047## Tổng quan\047"; exit }
    table("t", SS, SE); dc = col("Phụ thuộc"); sc = col("Trạng thái")
    if (!dc) bad("bảng Tổng quan thiếu cột \047Phụ thuộc\047")
    if (!sc) bad("bảng Tổng quan thiếu cột \047Trạng thái\047")
    if (NBAD) exit
    for (k = 1; k <= TRn; k++) {
        id = TRc[k, 1]; if (id !~ /^T[0-9]+$/) continue
        if (id in ST) { bad("trùng ID " id " trong bảng Tổng quan"); continue }
        ORD[++NT] = id; raw = cell(k, sc); s = tolower(raw)
        for (jk = 1; jk <= NKC; jk++) { ck = col(KC[jk]); CV[id, jk] = ck ? cell(k, ck) : "\001" }   # cột của <khi> (next)
        if (s ~ /^(todo|doing|done)$/ || s ~ /^blocked([ \t]*\(.*\))?$/) ST[id] = s
        else { ST[id] = "?"; bad(id " trạng thái \047" raw "\047 không hợp lệ (todo | doing | done | blocked (<lý do>))") }
        raw = cell(k, dc); DEP[id] = ""; okd = 1; nd = split(raw, d, /[ \t,;]+/)
        for (j = 1; j <= nd; j++) {
            t = d[j]; if (t == "" || t == "—" || t == "-") continue
            if (tolower(t) ~ /^t[0-9]+$/) DEP[id] = DEP[id] " T" substr(t, 2); else okd = 0
        }
        if (!okd) bad(id " phụ thuộc \047" raw "\047 không hợp lệ — ghi T<n> cách nhau bằng dấu phẩy, không có thì —")
    }
    if (NBAD) exit
    cur = ""; tbl = 0
    for (i = 1; i <= N["t"]; i++) {
        l = L["t", i]
        if (hd("t", i)) {
            cur = ""; tbl = 0
            if (l ~ /^###[ \t]+T[0-9]+([^A-Za-z0-9]|$)/) { cur = l; sub(/^###[ \t]+/, "", cur); sub(/[^A-Za-z0-9].*$/, "", cur) }
            continue
        }
        if (cur == "") continue
        split("", c); n = cells(l, c)
        if (n < 0) { tbl = 0; continue }
        if (is_sep(c, n)) continue
        if (!tbl) { tbl = 1; pc = 0; for (j = 1; j <= n; j++) if (index(c[j], "Đường dẫn") == 1) { pc = j; break }; continue }
        if (!pc || pc > n) continue
        v = c[pc]; if (match(v, /`[^`]+`/)) v = substr(v, RSTART + 1, RLENGTH - 2)
        v = trim(v); while (substr(v, 1, 2) == "./") v = substr(v, 3)
        if (v != "") FILES[cur] = FILES[cur] "\n" v
    }
    # done = xong; doing = đang chạy (giữ file của nó ở đợt 1, không giao lại); blocked (...) = bị chặn.
    dl = ""; bl = ""
    for (i = 1; i <= NT; i++) {
        id = ORD[i]
        if (ST[id] == "done") { DONE[id] = 1; ndn++; dl = dl (dl == "" ? "" : ", ") id }
        else if (ST[id] ~ /^blocked/) { BLK[id] = 1; bl = bl (bl == "" ? "" : ", ") id }
        else {
            PEND[id] = 1; np++; if (ST[id] == "doing") RUN[id] = 1
            if (FILES[id] == "") print "WARN tasks.md: " id " không có file Output (cột Đường dẫn) — không kiểm được xung đột file"
        }
    }
    if (dl != "") print "Đã xong: " dl
    if (bl != "") print "Bị chặn: " bl
    w = 0; now = ""
    while (np > 0) {
        w++; split("", WF); split("", INW); out = ""; notes = ""; progress = 0
        for (p = 1; p <= 2; p++) for (i = 1; i <= NT; i++) {
            id = ORD[i]; if (!(id in PEND) || (p == 1) != (id in RUN)) continue
            nf = split(FILES[id], f, "\n")
            if (p == 2) {
                ok = 1; nd = split(DEP[id], d, " ")
                for (j = 1; j <= nd; j++) if (!(d[j] in DONE)) { ok = 0; break }
                if (!ok) continue
                clash = ""
                for (j = 1; j <= nf; j++) if (f[j] != "" && (f[j] in WF)) { clash = f[j]; break }
                if (clash != "") { notes = notes "  " id ": chung file `" clash "` với " WF[clash] " → đợt sau\n"; continue }
                now = now (w == 1 ? (now == "" ? "" : ", ") id : ""); if (w == 1) NOWS[id] = 1
            }
            for (j = 1; j <= nf; j++) if (f[j] != "" && !(f[j] in WF)) WF[f[j]] = id
            out = out (out == "" ? "" : ", ") id (p == 1 ? " (đang chạy)" : ""); INW[id] = 1; progress = 1
        }
        if (!progress) {
            w--
            do { ch = 0; for (i = 1; i <= NT; i++) {   # task chờ (trực tiếp hoặc gián tiếp) task bị chặn
                id = ORD[i]; if (!(id in PEND) || (id in WAITB)) continue
                nd = split(DEP[id], d, " ")
                for (j = 1; j <= nd; j++) if ((d[j] in BLK) || (d[j] in WAITB)) { WAITB[id] = 1; ch = 1; break }
            } } while (ch)
            rest = ""; wl = ""
            for (i = 1; i <= NT; i++) if (ORD[i] in PEND) { if (ORD[i] in WAITB) wl = wl (wl == "" ? "" : ", ") ORD[i]; else rest = rest (rest == "" ? "" : ", ") ORD[i] }
            if (wl != "") print "Chờ task bị chặn: " wl
            if (rest != "") { print "ERR tasks.md\tkhông xếp được " rest " — phụ thuộc vòng hoặc phụ thuộc task không có trong bảng Tổng quan"; exit }
            break
        }
        print "Đợt " w ": " out; printf "%s", notes
        for (id in INW) { DONE[id] = 1; delete PEND[id]; np-- }
    }
    if (w > 0) {
        print "Giao ngay: " (now != "" ? now : "— (chờ task đang chạy xong)")
        batch = 0; for (x in NOWS) batch++
        if (batch > 0) print "BATCH: " batch " implementer — spawn song song; verifier sau từng handoff"
    }
    # next (NXW): mỗi task một dòng NXT \t id \t trạng thái \t giao ngay (1/0) \t phụ thuộc \t file Output (\037) \t ô cột <khi>...
    if (ENVIRON["NXW"] != "") for (i = 1; i <= NT; i++) {
        id = ORD[i]; fl = substr(FILES[id], 2); gsub(/\n/, "\037", fl); s = "NXT\t" id "\t" ST[id] "\t" ((id in NOWS) ? 1 : 0) "\t" trim(DEP[id]) "\t" fl
        for (jk = 1; jk <= NKC; jk++) s = s "\t" CV[id, jk]
        print s
    }
    print "SUM " w "\t" NT - ndn
}
'

cmd_waves() {  # $1 = feature
    [ -f "$1/tasks.md" ] || { err tasks.md 0 "không tồn tại"; finish; }
    F_T="$1/tasks.md" awk "$AWKLIB
$WAVES" > "$TMP/waves"
    grep -v -e '^ERR ' -e '^SUM ' -e '^WARN ' "$TMP/waves"
    sed -n 's/^WARN //p' "$TMP/waves" >> "$TMP/warns"
    grep '^ERR ' "$TMP/waves" | while IFS="$(printf '\t')" read -r f msg; do err "${f#ERR }" 0 "$msg"; done
    sum=$(grep '^SUM ' "$TMP/waves" | cut -c5-)
    if [ -n "$sum" ]; then finish "PASS ($(printf '%s' "$sum" | cut -f1) đợt, $(printf '%s' "$sum" | cut -f2) task chưa xong)"; fi
    finish
}

frag_list() {  # $1 = thư mục changelog → tên file *.md (không phân biệt hoa/thường), T<n>.md theo số task rồi tên khác theo ordinal
    [ -d "$1" ] || return 0
    for f in "$1"/*; do [ -f "$f" ] && printf '%s\n' "${f##*/}"; done |
        awk '{ k = tolower($0); if (substr(k, length(k) - 2) != ".md" || length(k) < 4) next
               if ($0 ~ /^[Tt][0-9]+\.[Mm][Dd]$/) printf "0 %012d\t%s\n", substr($0, 2, length($0) - 4) + 0, $0; else print "1 " $0 "\t" $0 }' |
        sort | cut -f2-
}

# Chèn dòng gộp ngay sau dòng cuối của bảng changelog (header có cột Task, Thao tác, Đường dẫn); không có bảng → tạo header
# ở cuối file rồi chèn. Giữ kiểu xuống dòng của file (CRLF nếu file đang dùng CRLF).
MERGE='
BEGIN {
    load("o", ENVIRON["OUT"]); eol = ENVIRON["CRLF"] ? "\r\n" : "\n"; h = 0; no = N["o"]
    for (i = 1; i < no && !h; i++) {
        if (FN["o", i]) continue
        split("", c); n = cells(L["o", i], c); if (n < 0 || is_sep(c, n)) continue
        ht = 0; ho = 0; hp = 0
        for (j = 1; j <= n; j++) { if (index(c[j], "Task") == 1) ht = 1; if (index(c[j], "Thao tác") == 1) ho = 1; if (index(c[j], "Đường dẫn") == 1) hp = 1 }
        split("", x); if (ht && ho && hp && !FN["o", i + 1] && is_sep(x, cells(L["o", i + 1], x))) h = i
    }
    if (h) { e = h + 1; while (e < no && !FN["o", e + 1] && cells(L["o", e + 1], x) >= 0) e++ }
    else e = no
    for (i = 1; i <= e; i++) printf "%s%s", L["o", i], eol
    if (!h) {
        if (no && trim(L["o", no]) != "") printf "%s", eol
        printf "| Ngày | Task | Thao tác | Đường dẫn | Thay đổi | Vì sao | Commit |%s|---|---|---|---|---|---|---|%s", eol, eol
    }
    while ((getline r < ENVIRON["ROWS"]) > 0) printf "%s%s", r, eol
    for (i = e + 1; i <= no; i++) printf "%s%s", L["o", i], eol
}
'

cmd_merge_changelog() {  # $1 = feature — gộp changelog/<task>.md (mỗi agent ghi file riêng khi chạy song song) vào changelog.md
    [ -d "$1" ] || { err "$(basename "$1")" 0 "không tồn tại"; finish; }
    dir="$1/changelog"; out="$1/changelog.md"; n=0; m=0
    frag_list "$dir" > "$TMP/frags"
    [ -s "$TMP/frags" ] || { [ -d "$dir" ] && rmdir "$dir" 2>/dev/null; finish "PASS — không có changelog/<task>.md để gộp"; }
    [ -f "$out" ] || printf '# %s — Changelog\n' "$(basename "$(cd "$1" && pwd)")" > "$out"
    : > "$TMP/rows"
    while IFS= read -r f; do
        awk '{ sub(/\r$/, ""); if (NR == 1) sub(/^\357\273\277/, "") }
            /^[ \t]*\|/ { if ($0 ~ /^[ \t]*\|[-:| \t]+\|[ \t]*$/ || (index($0, "Thao tác") && index($0, "Đường dẫn"))) next; print }' "$dir/$f" >> "$TMP/rows"
        m=$((m + 1))
    done < "$TMP/frags"
    n=$(grep -c '' "$TMP/rows")
    crlf=""; grep -q "$(printf '\r')\$" "$out" && crlf=1
    OUT=$out ROWS="$TMP/rows" CRLF=$crlf awk "$AWKLIB
$MERGE" > "$TMP/merged" && cat "$TMP/merged" > "$out"
    while IFS= read -r f; do rm -f "$dir/$f"; done < "$TMP/frags"
    rmdir "$dir" 2>/dev/null
    finish "PASS — đã gộp $n dòng từ $m file changelog/<task>.md vào changelog.md"
}

check_fragments() {  # $1 = feature — verify done: không còn changelog/<task>.md (*.md, không phân biệt hoa/thường) chưa gộp
    frag_list "$1/changelog" | while IFS= read -r f; do err "changelog/$f" 0 "chưa gộp vào changelog.md — chạy pipeline-check merge-changelog"; done
    return 0
}

# ---------- verify dùng lại (verify, next) ----------
verify_run() {  # $1 = feature, $2 = plan|done — mọi kiểm của verify cho việc có triển khai; lỗi vào $TMP/errs, không ghi file
    check_docs "$1" "$2"
    check_gates "$1" "$2"
    check_handoff "$1"
    reviews_unknown "$1" >> "$TMP/warns"
    [ "$2" = done ] || return 0
    vp=$(pipe_of "$1")
    case $vp in Migration|"Hạ tầng"|"Sửa dữ liệu") check_prodruns "$1" "$vp" ;; esac
    check_fragments "$1"
    check_gauge_report "$1"
    check_freeze "$1"
}
slug_pipe() {  # $1 = slug → Pipeline suy từ tiền tố slug, rỗng nếu không suy được (next khi chưa có analysis.md — BR-9 dòng 1)
    case $1 in
        bug-*) echo "Sửa lỗi" ;; refactor-*) echo Refactor ;; dep-*) echo "Nâng cấp" ;; mig-*) echo Migration ;; ops-*) echo "Hạ tầng" ;;
        rm-*) echo "Gỡ tính năng" ;; perf-*) echo "Hiệu năng" ;; data-*) echo "Sửa dữ liệu" ;; ui-*) echo "UI từ thiết kế" ;;
        ux-*) echo "Thiết kế UI/UX" ;; doc-*) echo "Tài liệu" ;; inc-*) echo "Sự cố" ;; rel-*) echo Release ;; req-*) echo "Phân tích" ;; rv-*) echo Review ;;
        run-*) echo "Kiểm thử" ;; sec-*) echo "Audit bảo mật" ;; plan-*) echo "Lập kế hoạch" ;;
        housekeeping-*) echo "Dọn dẹp" ;; test-*) echo "Thiết kế test" ;; auto-*) echo Automation ;;
    esac
}

# next:begin — lệnh next (BR-9, BR-10, BR-16, R15, R17): bộ máy duyệt các dòng của Pipeline trong flow.conf theo thứ tự.
# Vùng này không nêu tên Pipeline nào (R29, TS-165): thứ tự, song song, người làm, cổng, kiểu "xong khi" là dữ liệu của
# flow.conf; code chỉ giữ tập cổng của user/điều phối viên và tập kiểu kiểm. Chỉ đọc: không ghi file, không chạy lint/test.
NXFLOW="$(cd "$(dirname "$0")/.." && pwd)/flow.conf"
NXTAB=$(printf '\t')
# Dòng của Pipeline P: "D\t<file pipeline>" (khai báo) và "R\t<nhóm>\t<ID>\t<người làm>\t<khi>\t<chờ>\t<sau>\t<output>\t
# <template>\t<handoff>\t<xong khi>" (ô trống → "-").
NXROWS='
function trim(s) { sub(/^[ \t\r]+/, "", s); sub(/[ \t\r]+$/, "", s); return s }
{ if (NR == 1) sub(/^\357\273\277/, ""); t = trim($0) }
t == "" || substr(t, 1, 1) == "#" { next }
!index(t, "|") { k = index(t, "="); if (index(t, "pipeline.") == 1 && k && trim(substr(t, 10, k - 10)) == ENVIRON["P"]) print "D\t" trim(substr(t, k + 1)); next }
{ if (split(t, c, "|") != 11 || trim(c[1]) != ENVIRON["P"]) next
  s = "R"; for (i = 2; i <= 11; i++) { v = trim(c[i]); s = s "\t" (v == "" ? "-" : v) }; print s }
'
# Lỗi verify của một phần (PART): analysis (trừ câu hỏi mục 12 chưa trả lời), q (câu hỏi đó), impact (mục 6.4, 7 — trừ cột
# Xử lý), acceptance, tasks (gồm cột Xử lý mục 7), other (reviews/, kế hoạch tổng...), pre (mọi lỗi trừ reviewer-done), all.
NXPART='
BEGIN {
    load("a", ENVIRON["F_A"]); part = ENVIRON["PART"]
    if (section("a", "6.4 Độ phù hợp kiến trúc", 3)) { s1 = SS; e1 = SE }
    if (section("a", "7. Ảnh hưởng kỹ thuật", 2)) { s2 = SS; e2 = SE }
    while ((getline l < ENVIRON["ERRS"]) > 0) {
        f = l; sub(/:.*$/, "", f); ln = 0
        if (match(l, /^[^:]*:[0-9]+: /)) { x = substr(l, length(f) + 2); ln = x + 0 }
        if (f == "analysis.md") {
            if (index(l, "câu hỏi mở chưa có trả lời của user")) k = "q"
            else if (index(l, "cột Xử lý") || index(l, "không có trong tasks.md")) k = "tasks"
            else if ((s1 && ln >= s1 && ln < e1) || (s2 && ln >= s2 && ln < e2) || (!ln && (index(l, "6.4") || index(l, "Mức độ ảnh hưởng") || index(l, "7. Ảnh hưởng")))) k = "impact"
            else k = "analysis"
        } else if (f == "acceptance.md") k = "acceptance"
        else if (f == "tasks.md") k = "tasks"
        else k = "other"
        if (part == k || part == "all" || (part == "pre" && f != "reviews/reviewer-done.md")) print l
    }
}
'
# Phát hiện S1/S2 còn mở của một file review → "#\tmức\tđường dẫn ở cột Vị trí" (BR-9b(2)).
NXFIND='
BEGIN {
    load("r", ENVIRON["RF"]); if (!section("r", "Phát hiện", 2)) exit
    table("r", SS, SE); nc = col("#"); lc = col("Mức"); pc = col("Vị trí"); sc = col("Trạng thái")
    for (k = 1; k <= TRn; k++) {
        lv = cell(k, lc); st = cell(k, sc)
        if (!(lv == "S1" && index(st, "Đã xử lý") != 1) && !(lv == "S2" && index(st, "Đã xử lý") != 1 && !(index(st, "Chấp nhận") == 1 && st ~ /user (yêu cầu|quyết định|đồng ý)/))) continue
        v = cell(k, pc); gsub(/`/, "", v)
        if (match(v, /[A-Za-z0-9_.\/-]+\.[A-Za-z0-9]+/)) v = substr(v, RSTART, RLENGTH)
        n = cell(k, nc)
        print (n == "" ? "?" : n) "\t" lv "\t" (v == "" ? "-" : v)
    }
}
'
# Dữ kiện nhỏ của hồ sơ (OP): cp1, q, high, khi (A=B), tasks (task chưa done, lọc A=B), gate (dòng cuối tên A có Kết quả B).
NXFACT='
BEGIN {
    op = ENVIRON["OP"]; A = ENVIRON["A"]; B = ENVIRON["B"]
    if (op == "cp1") {
        load("a", ENVIRON["F_A"])
        for (i = 1; i <= N["a"]; i++) if (index(L["a", i], "Trạng thái:")) { v = L["a", i]; print (index(v, "Đã xác nhận") || index(v, "Checkpoint 1 đã duyệt")) ? 1 : 0; exit }
        print 0; exit
    }
    if (op == "q") {
        load("a", ENVIRON["F_A"]); n = 0
        if (section("a", "12. Câu hỏi mở", 2)) { table("a", SS, SE); qc = col("Câu hỏi"); ac = col("Trả lời")
            for (k = 1; k <= TRn; k++) if (cell(k, qc) != "" && cell(k, ac) == "") n++ }
        print n; exit
    }
    if (op == "high") {
        load("a", ENVIRON["F_A"]); v = ""
        if (section("a", "Mức độ ảnh hưởng hệ thống", 3)) v = optval(field("a", SS, SE, "Mức tổng"))
        print (v == "Cao" || v == "Nghiêm trọng") ? 1 : 0; exit
    }
    if (op == "khi") {
        load("a", ENVIRON["F_A"]); v = field("a", 1, N["a"] + 1, A)
        if (v != "\001") { print (optval(v) == B) ? 1 : 0; exit }
        load("t", ENVIRON["F_T"])
        if (section("t", "Tổng quan", 2)) { table("t", SS, SE); c = col(A); if (c) for (k = 1; k <= TRn; k++) if (cell(k, c) == B) { print 1; exit } }
        print 0; exit
    }
    if (op == "tasks") {
        load("t", ENVIRON["F_T"]); s = ""
        if (section("t", "Tổng quan", 2)) {
            table("t", SS, SE); sc = col("Trạng thái"); c = (A != "") ? col(A) : 0
            for (k = 1; k <= TRn; k++) {
                id = cell(k, 1); if (id !~ /^T[0-9]+$/ || (c && cell(k, c) != B)) continue
                if (tolower(cell(k, sc)) != "done") s = s (s == "" ? "" : ", ") id
            }
        }
        print s; exit
    }
    if (op == "gate") {
        load("c", ENVIRON["F_C"]); r = ""
        for (i = 1; i <= N["c"]; i++) { split("", x); if (cells(L["c", i], x) >= 2 && x[1] == A) r = x[2] }
        print (r == B) ? 1 : 0; exit
    }
}
'
nx_fact() { OP=$1 A=${2:-} B=${3:-} F_A="$NXD/analysis.md" F_T="$NXD/tasks.md" F_C="$NXD/checkpoints.md" awk "$AWKLIB
$NXFACT" < /dev/null; }
nx_flowconf() { [ -f "$NXD/flow.conf" ] && printf '%s' "$NXD/flow.conf" || printf '%s' "$NXFLOW"; }
nx_field_ok() {  # $1 = tên field mục 2 → 0 có giá trị
    F_A="$NXD/analysis.md" FIELD=$1 awk "$AWKLIB
BEGIN {
    load(\"a\", ENVIRON[\"F_A\"])
    if (!section(\"a\", \"2. Phạm vi\", 2)) { print 0; exit }
    v = field(\"a\", SS, SE, ENVIRON[\"FIELD\"]); print (optval(v) != \"\") ? 1 : 0
}" < /dev/null
}
nx_prodruns_ok() {  # prod-runs.md hợp lệ (không lỗi kiểm)
    [ -f "$NXD/prod-runs.md" ] || return 1
    : > "$TMP/nx.pr"
    PF="$NXD/prod-runs.md" awk "$AWKLIB
$PRODRUNS" < /dev/null >> "$TMP/nx.pr"
    [ ! -s "$TMP/nx.pr" ]
}
nx_gop_ok() {  # cổng gop — housekeeping-*: báo cáo gộp; còn lại: file .md theo field Thư mục spike
    slug=$(basename "$(cd "$NXD" && pwd)"); root=$(find_project "$NXD"); [ -n "$root" ] || return 1
    case $slug in
        housekeeping-*)
            d=${slug#housekeeping-}
            [ -f "$root/docs/housekeeping/${d}-report.md" ] ;;
        *)
            dir=$(F_A="$NXD/analysis.md" awk "$AWKLIB
BEGIN {
    load(\"a\", ENVIRON[\"F_A\"])
    if (section(\"a\", \"2. Phạm vi\", 2)) print optval(field(\"a\", SS, SE, \"Thư mục spike\"))
}" < /dev/null)
            [ -n "$dir" ] && [ -f "$root/${dir%/}.md" ] ;;
    esac
}
nx_duyet_xoa_ok() {
    slug=$(basename "$(cd "$NXD" && pwd)"); root=$(find_project "$NXD"); [ -n "$root" ] || return 1
    case $slug in
        housekeeping-*)
            d=${slug#housekeeping-}
            [ -f "$root/docs/housekeeping/${d}-approved.txt" ] ;;
        *) return 1 ;;
    esac
}
nx_giam_nhe_ok() {  # report.md mục Giảm nhẹ có ít nhất một dòng biện pháp kèm câu duyệt user
    [ -f "$NXD/report.md" ] || return 1
    awk 'BEGIN { ok = 0 }
        /^##[ \t]+Giảm nhẹ/ { insec = 1; next }
        insec && /^## / { exit }
        insec && $0 !~ /^[ \t]*$/ && $0 !~ /^## / && /duyệt|đồng ý/ { ok = 1; exit }
        END { exit ok ? 0 : 1 }' "$NXD/report.md"
}
nx_section_ok() {  # $1 = đường dẫn tương đối, $2 = tên mục (##) → 0 có nội dung
    [ -f "$NXD/$1" ] || return 1
    awk -v sec="$2" 'BEGIN { insec = 0; ok = 0 }
        $0 ~ ("^##[ \t]+" sec "([ \t]|$)") { insec = 1; next }
        insec && /^## / { exit }
        insec && $0 !~ /^[ \t]*$/ && $0 !~ /^## / && $0 !~ /^\|[-| ]+\|$/ { ok = 1; exit }
        END { exit ok ? 0 : 1 }' "$NXD/$1"
}
nx_verify_tests_ok() {  # $1 = file test scenario → 0 không lỗi STAGE=tests
    [ -f "$1" ] || return 1
    : > "$TMP/nx.vt"; vroot=$(find_project "$(dirname "$1")"); [ -n "$vroot" ] || vroot=$(pwd)
    ROOT=$vroot F_A="$NXD/analysis.md" F_C=$1 CNAME=$(basename "$1") STAGE=tests awk "$AWKLIB
$DOCS" < /dev/null > "$TMP/nx.vt" 2>&1
    [ ! -s "$TMP/nx.vt" ]
}
nx_add() {  # $1 = người làm, $2 = việc, $3 = đầu vào, $4 = output, $5 = xong khi → một dòng NEXT (BR-10)
    printf 'NEXT %s · %s · đầu vào: %s · output: %s · xong khi: %s\n' "$1" "$2" "$3" "$4" "$5" >> "$TMP/nx.l"
}
nx_outs() {  # $1 = output, $2 = handoff → "output, handoff" (bỏ -)
    nxo=""; [ "$1" != - ] && nxo=$1; [ "$2" != - ] && nxo="$nxo${nxo:+, }$2"; printf '%s' "${nxo:--}"
}
nx_fin() {  # $TMP/nx.l → $TMP/nx.out, số việc vào NXN; nhiều việc cùng lúc → mỗi dòng NEXT tiền tố ∥ (BR-10, R17); WARN giữ nguyên
    # Tạo bù (R19b, 6.4 (v)): handoff thiếu của bước đã xong gắn vào dòng NEXT đầu tiên của một trong 6 agent (dòng của
    # user/điều phối viên không nhận — lần chạy sau, khi tới dòng agent, vẫn còn thiếu nên vẫn gắn). WARN reviews/ lạ in trước.
    if [ -n "$NXTB" ]; then
        TB=$NXTB AG=" $AGENTS5 " awk '!d && /^NEXT / { w = substr($0, 6); sub(/ · .*$/, "", w); if (index(ENVIRON["AG"], " " w " ")) { $0 = $0 " · tạo bù: " ENVIRON["TB"]; d = 1 } } { print }' "$TMP/nx.l" > "$TMP/nx.l2"
        cat "$TMP/nx.l2" > "$TMP/nx.l"
    fi
    NXN=$(grep -c '^NEXT ' "$TMP/nx.l")
    { cat "$TMP/nx.w"; if [ "$NXN" -gt 1 ]; then sed 's/^NEXT /∥ NEXT /' "$TMP/nx.l"; else cat "$TMP/nx.l"; fi; } > "$TMP/nx.out"
}
nx_verr() {  # $1 = plan|done → lỗi verify của hồ sơ (một lần mỗi hồ sơ; dùng lại hàm kiểm trong cùng tiến trình)
    [ -f "$TMP/nx.v.$1" ] && return 0
    : > "$TMP/errs"; : > "$TMP/reviews"; verify_run "$NXD" "$1" < /dev/null > /dev/null 2>&1
    cp "$TMP/errs" "$TMP/nx.v.$1"; cp "$TMP/reviews" "$TMP/nx.r.$1"; : > "$TMP/errs"; : > "$TMP/warns"
}
nx_part() { nx_verr "$1"; F_A="$NXD/analysis.md" ERRS="$TMP/nx.v.$1" PART=$2 awk "$AWKLIB
$NXPART" < /dev/null; }
# Kế hoạch đã đóng băng (freeze.ini có [current]): freeze chỉ chạy khi verify plan PASS → các kiểm của kế hoạch coi như xong.
nx_frozen() { [ -f "$NXD/freeze.ini" ] && [ "$(ini "$NXD/freeze.ini" has_current)" = 1 ]; }
nx_owner() {  # $1 = đường dẫn → người làm của dòng đầu tiên có output hoặc handoff chứa file đó (BR-9b(2)); không có → điều phối viên
    nxw=$(PX=$1 awk -F'\t' 'function tail(p, t) { return p == t || substr(p, length(p) - length(t)) == "/" t }
        $1 == "R" { n = split($8 " " $10, a, /[ ,()+]+/); for (i = 1; i <= n; i++) if (a[i] != "" && a[i] != "-" && tail(ENVIRON["PX"], a[i])) { print $4; exit } }' "$TMP/nx.rows")
    printf '%s' "${nxw:-điều phối viên}"
}
nx_gate() {  # $1 = cổng → 0 đã qua; 1 chưa qua (đã ghi dòng của user/điều phối viên); 2 cổng chưa hỗ trợ (NXWHY)
    case $1 in
        cau-hoi)
            nxq=$(nx_fact q); [ "$nxq" -eq 0 ] && return 0
            nx_add user "trả lời câu hỏi mục 12 ($nxq câu chưa có Trả lời)" "analysis.md mục 12" "analysis.md mục 12 cột Trả lời" "không còn câu hỏi chưa trả lời" ;;
        checkpoint-1)
            { [ "$(nx_fact cp1)" = 1 ] || [ -f "$NXD/acceptance.md" ] || [ -f "$NXD/tasks.md" ]; } && return 0
            nx_add "điều phối viên" "trình checkpoint 1 (user duyệt phân tích)" "$NXIN" "analysis.md dòng Trạng thái: Đã xác nhận" "Trạng thái chứa Đã xác nhận" ;;
        freeze)
            nx_frozen && return 0
            nx_add "điều phối viên" "checkpoint 2 → freeze (user duyệt acceptance + task list)" "$NXIN" "freeze.ini" "freeze.ini có [current]" ;;
        merge-changelog)
            nxq=$(frag_list "$NXD/changelog" | grep -c .); [ "$nxq" -eq 0 ] && return 0
            nx_add "điều phối viên" "merge-changelog ($nxq file changelog/<task>.md)" "changelog/" "changelog.md" "không còn changelog/<task>.md chưa gộp" ;;
        release)
            [ "$(nx_fact gate release "điều phối viên xong")" = 1 ] && return 0
            nx_add "điều phối viên" "release (CHANGELOG, cleanup, lesson)" "$NXIN" "checkpoints.md dòng release" "dòng cuối tên release trong checkpoints.md là điều phối viên xong" ;;
        checkpoint:*)
            nxcp=${1#checkpoint:}
            [ "$(nx_fact gate "$nxcp" "user duyệt")" = 1 ] && return 0
            nx_add "điều phối viên" "trình checkpoint $nxcp → user duyệt → ghi checkpoints.md" "$NXIN" "checkpoints.md dòng $nxcp" "dòng cuối tên $nxcp trong checkpoints.md là user duyệt" ;;
        field:*)
            nxf=${1#field:}
            [ "$(nx_field_ok "$nxf")" = 1 ] && return 0
            nx_add analyst "phân tích chọn và ghi field $nxf ở analysis.md mục 2" "$NXIN" "analysis.md mục 2 field $nxf" "mục 2 có $nxf" ;;
        chay-that)
            if [ "$(nx_fact gate chay-that "điều phối viên xong")" = 1 ] && nx_prodruns_ok; then return 0; fi
            nx_add "điều phối viên" "trình lần chạy thật → user duyệt lần đó → chạy → ghi prod-runs.md" "$NXIN" "prod-runs.md, checkpoints.md dòng chay-that" "prod-runs.md hợp lệ và dòng cuối chay-that là điều phối viên xong" ;;
        build)
            [ "$(nx_fact gate build "điều phối viên xong")" = 1 ] && return 0
            nx_add "điều phối viên" "build (kiểm tra build/release trước khi tiếp)" "$NXIN" "checkpoints.md dòng build" "dòng cuối tên build trong checkpoints.md là điều phối viên xong" ;;
        dang)
            [ "$(nx_fact gate dang "điều phối viên xong")" = 1 ] && return 0
            nx_add "điều phối viên" "dang (đăng lên PR/Confluence theo output)" "$NXIN" "checkpoints.md dòng dang" "dòng cuối tên dang trong checkpoints.md là điều phối viên xong" ;;
        changelog-project)
            [ "$(nx_fact gate changelog-project "điều phối viên xong")" = 1 ] && return 0
            nx_add "điều phối viên" "changelog-project (ghi CHANGELOG.md project)" "$NXIN" "checkpoints.md dòng changelog-project" "dòng cuối changelog-project là điều phối viên xong" ;;
        don)
            [ "$(nx_fact gate don "điều phối viên xong")" = 1 ] && return 0
            nx_add "điều phối viên" "don (xoá thư mục tạm)" "$NXIN" "checkpoints.md dòng don" "dòng cuối don là điều phối viên xong" ;;
        go-no-go)
            [ "$(nx_fact gate go-no-go "user duyệt")" = 1 ] && return 0
            nx_add "điều phối viên" "go/no-go (user quyết định)" "$NXIN" "checkpoints.md dòng go-no-go" "dòng cuối go-no-go là user duyệt" ;;
        giam-nhe)
            nx_giam_nhe_ok && return 0
            nx_add "điều phối viên" "trình biện pháp giảm nhẹ → user duyệt từng biện pháp → thực hiện → ghi report.md mục Giảm nhẹ" "$NXIN" "report.md mục Giảm nhẹ" "mục Giảm nhẹ có dòng biện pháp kèm câu duyệt" ;;
        gop)
            nx_gop_ok && return 0
            slug=$(basename "$(cd "$NXD" && pwd)")
            case $slug in
                housekeeping-*)
                    d=${slug#housekeeping-}
                    nx_add "điều phối viên" "gộp báo cáo housekeeping docs/housekeeping/${d}-report.md" "$NXIN" "docs/housekeeping/${d}-report.md" "có file báo cáo gộp" ;;
                *)
                    nx_add "điều phối viên" "gộp kết quả spike (file tổng hợp trong Thư mục spike)" "$NXIN" "Thư mục spike + file .md" "có file tổng hợp" ;;
            esac ;;
        duyet-xoa)
            nx_duyet_xoa_ok && return 0
            slug=$(basename "$(cd "$NXD" && pwd)"); d=${slug#housekeeping-}
            nx_add "điều phối viên" "duyệt xoá (user duyệt danh sách → ghi docs/housekeeping/${d}-approved.txt)" "$NXIN" "docs/housekeeping/${d}-approved.txt" "có file approved" ;;
        *) NXWHY="flow.conf: cổng '$1' chưa hỗ trợ"; return 2 ;;
    esac
    return 1
}
nx_gates() {  # $1 = các cổng (phân cách bằng dấu phẩy, - = không có) → như nx_gate, dừng ở cổng đầu tiên chưa qua
    [ "$1" = - ] && return 0
    printf '%s\n' "$1" | tr ',' '\n' | sed 's/^ *//; s/ *$//' > "$TMP/nx.c"
    while IFS= read -r nxc; do
        [ -n "$nxc" ] || continue
        nx_gate "$nxc"; nxs=$?; [ "$nxs" = 0 ] || return "$nxs"
    done < "$TMP/nx.c"
    return 0
}
nx_plan() {  # xong khi verify:plan (BR-9 dòng 7–8): lăng kính bắt buộc + cổng kế hoạch; S1/S2 mở → chủ file sửa trước
    nx_verr plan; [ -s "$TMP/nx.v.plan" ] || return 0
    nxmiss=""; nxown=0
    while IFS="$NXTAB" read -r nxr nxwhy; do
        [ -n "$nxr" ] || continue
        if [ ! -f "$NXD/reviews/$nxr.md" ]; then nxmiss="$nxmiss $nxr"; continue; fi
        grep -q "^reviews/$nxr\.md" "$TMP/nx.v.plan" || continue
        RF="$NXD/reviews/$nxr.md" awk "$AWKLIB
$NXFIND" < /dev/null > "$TMP/nx.f"
        if [ -s "$TMP/nx.f" ]; then
            while IFS="$NXTAB" read -r nxn nxlv nxp; do
                nx_add "$(nx_owner "$nxp")" "sửa phát hiện #$nxn ($nxlv) của reviews/$nxr.md" "reviews/$nxr.md" "$nxp" "phát hiện #$nxn Đã xử lý, reviewer đánh giá lại ĐẠT"
                nxown=1
            done < "$TMP/nx.f"
        else nxmiss="$nxmiss $nxr"; fi
    done < "$TMP/nx.r.plan"
    [ "$nxown" = 1 ] && return 1
    if [ -n "$nxmiss" ]; then
        if [ "$(nx_fact high)" = 1 ]; then
            # Mức ≥ Cao: mỗi lăng kính một dòng ∥ chỉ ghi reviews/<lăng kính>.md; handoff của bước chỉ dòng cổng kế hoạch ghi (quyết định điều phối viên 2026-12-02).
            for nxr in $nxmiss; do nx_add "$nx_who" "$nx_id (lăng kính $nxr)" "$NXIN" "reviews/$nxr.md" "reviews/$nxr.md ĐẠT, không S1/S2 mở"; done
        else
            nxl=""; nxo=""
            for nxr in $nxmiss; do nxl="$nxl${nxl:+, }$nxr"; nxo="$nxo${nxo:+, }reviews/$nxr.md"; done
            nx_add "$nx_who" "$nx_id (lăng kính $nxl + cổng kế hoạch)" "$NXIN" "$(nx_outs "$nxo, reviews/reviewer-plan.md" "$nx_hof")" "$nx_done"
        fi
        return 1
    fi
    if grep -q '^reviews/reviewer-plan\.md' "$TMP/nx.v.plan"; then
        nx_add "$nx_who" "$nx_id (cổng kế hoạch)" "$NXIN" "$(nx_outs reviews/reviewer-plan.md "$nx_hof")" "$nx_done"; return 1
    fi
    # Lỗi khác (vd docs/work-plan.md): chủ file theo flow.conf, không có → điều phối viên.
    sed 's/:.*$//' "$TMP/nx.v.plan" | grep -v '^reviews/' | awk '!s[$0]++' > "$TMP/nx.f"
    while IFS= read -r nxp; do nx_add "$(nx_owner "$nxp")" "sửa lỗi verify --stage plan ở $nxp" "pipeline-check verify --stage plan" "$nxp" "$nx_done"; done < "$TMP/nx.f"
    [ -s "$TMP/nx.f" ] || nx_add "$nx_who" "$nx_id" "$NXIN" "$(nx_outs "$nx_out" "$nx_hof")" "$nx_done"
    return 1
}
# Vòng task (BR-9 dòng 10–11, R17, R24, R30): dòng bước ID `T<n>` = làm task, ID `<x>-T<n>` = việc trên task đã bàn giao.
# Đầu vào: ROWS (dòng bước của nhóm), TW (dòng NXT của WAVES), SCOPE/PCONF (vùng → suy agent khi thiếu cột), D (hồ sơ).
# In WARN (trước) rồi NEXT theo thứ tự task, dòng cuối "ST\t0" (mọi task done) hoặc "ST\t1"; lỗi tasks.md → "ERR\t<lý do>".
NXTASK='
function zconf(path, base,   l, k, key, v, n, a, i) {
    while ((getline l < path) > 0) {
        sub(/\r$/, "", l); l = trim(l); if (l == "" || l ~ /^#/) continue
        k = index(l, "="); if (k < 2) continue
        key = trim(substr(l, 1, k - 1)); v = trim(substr(l, k + 1))
        if (key == "frozen" && !base) { FROZ[++NFROZ] = v; continue }
        if (key ~ /^zone\./) { key = substr(key, 6); if (base) { if (!(key in PAT)) ZN[++NZ] = key; PAT[key] = v } else if (key in PAT) PAT[key] = v; continue }
        if (base && key ~ /^agent\..*\.write$/) { n = split(v, a, /[ \t]*,[ \t]*/); for (i = 1; i <= n; i++) if (trim(a[i]) != "" && substr(trim(a[i]), 1, 1) != "@") WR[trim(a[i])] = 1 }
    }
    close(path)
}
function g2r(g,   r, i, c, n) {
    g = tolower(g); r = ""; n = length(g); i = 1
    while (i <= n) {
        c = substr(g, i, 1)
        if (c == "*" && substr(g, i + 1, 1) == "*") { if (substr(g, i + 2, 1) == "/") { r = r "(.*/)?"; i += 3 } else { r = r ".*"; i += 2 }; continue }
        if (c == "*") r = r "[^/]*"; else if (c == "?") r = r "[^/]"
        else if (index(".+()^$|{}[]\\", c)) r = r "[" (c == "\\" ? "\\\\" : c == "^" ? "\\^" : c == "]" ? "\\]" : c) "]"
        else r = r c
        i++
    }
    return "^" r "$"
}
function zoneof(rel,   z, i) { for (z = 1; z <= NZ; z++) for (i = 1; i <= RN[z]; i++) if (rel ~ RX[z, i]) return ZN[z]; return "code" }
# R24: thiếu cột → vùng của file Output: vùng không agent nào ghi → điều phối viên; automation/spec → qc-engineer; còn lại implementer.
function infer(t,   n, f, i, z, co, au) {
    n = split(TF[t], f, "\037"); co = 0; au = 0
    for (i = 1; i <= n; i++) { if (f[i] == "") continue; z = zoneof(tolower(f[i])); if (!(z in WR)) co = 1; else if (z == "automation" || z == "spec") au = 1 }
    return co ? "điều phối viên" : au ? "qc-engineer" : "implementer"
}
function warn(m) { if (!(m in WS)) { WS[m] = 1; W = W "WARN " m "\n" } }
function khi(r, t,   k, c, v, j) {   # điều kiện <khi> của dòng r cho task t
    if (RK[r] == "-") return 1
    k = index(RK[r], "="); c = k ? substr(RK[r], 1, k - 1) : RK[r]; v = k ? substr(RK[r], k + 1) : RK[r]; j = KI[c]
    if (TV[t, j] != "\001") return TV[t, j] == v
    if (AF[j] != "\001") return optval(AF[j]) == v
    if (v == RW[r]) { warn("tasks.md không có cột " c " — suy " tolower(c) " theo vùng Output"); return infer(t) == v }
    warn("tasks.md không có cột " c " — điều phối viên tự quyết " tolower(c)); return 0
}
# <khi> của dòng r cho task đã done: chỉ theo giá trị có thật (cột tasks.md hoặc field analysis.md) — không suy, không WARN.
function khiq(r, t,   k, c, v, j) {
    if (RK[r] == "-") return 1
    k = index(RK[r], "="); c = k ? substr(RK[r], 1, k - 1) : RK[r]; v = k ? substr(RK[r], k + 1) : RK[r]; j = KI[c]
    if (TV[t, j] != "\001") return TV[t, j] == v
    if (AF[j] != "\001") return optval(AF[j]) == v
    return 0
}
# Tên mục trong ô output của flow.conf ("<file> mục <tên>", <n> đã thế) → <tên>; không có "mục" → rỗng.
function secof(o) { if (!sub(/^.* mục /, "", o)) return ""; sub(/,.*$/, "", o); return trim(o) }
# Dòng review code (xong khi tasks:<lăng kính>[+<lăng kính>]): mọi reviews/<lăng kính>.md có tiêu đề đúng tên mục sec
# (tên mục lấy từ flow.conf, không hằng số; "T10" không khớp "T1") → 1. sec rỗng → không có mục để kiểm → 1.
function lensdone(r, sec,   n, L, i, p, l, ok) {
    if (sec == "") return 1
    n = split(substr(RD[r], 7), L, "+")
    for (i = 1; i <= n; i++) {
        p = D "/reviews/" L[i] ".md"; ok = 0
        while ((getline l < p) > 0) {
            sub(/\r$/, "", l); if (!sub(/^#+[ \t]+/, "", l)) continue
            if (l == sec || substr(l, 1, length(sec) + 1) == sec " " || substr(l, 1, length(sec) + 1) == sec "\t") { ok = 1; break }
        }
        close(p); if (!ok) return 0
    }
    return 1
}
function sub_n(s, id) { gsub(/T<n>/, id, s); return s }
function outs(o, h) { o = (o == "-") ? "" : o; if (h != "-") o = o (o == "" ? "" : ", ") h; return o == "" ? "-" : o }
function has(p,   l, ok) { ok = (getline l < p) >= 0; close(p); return ok }
function add(who, job, inp, out, done) { NX = NX "NEXT " who " · " job " · đầu vào: " inp " · output: " out " · xong khi: " done "\n" }
BEGIN {
    D = ENVIRON["D"]; nk = split(ENVIRON["NXKHI"], KC, "\n"); for (j = 1; j <= nk; j++) KI[KC[j]] = j
    if (ENVIRON["F_A"] != "" && has(ENVIRON["F_A"])) { load("a", ENVIRON["F_A"]); for (j = 1; j <= nk; j++) AF[j] = field("a", 1, N["a"] + 1, KC[j]) }
    else for (j = 1; j <= nk; j++) AF[j] = "\001"
    zconf(ENVIRON["SCOPE"], 1); if (ENVIRON["PCONF"] != "") zconf(ENVIRON["PCONF"], 0)
    for (z = 1; z <= NZ; z++) { np = split(PAT[ZN[z]], a, /[ \t]*,[ \t]*/); RN[z] = 0
        for (i = 1; i <= np; i++) { g = trim(a[i]); if (g == "") continue
            if (g == "@frozen") { for (f = 1; f <= NFROZ; f++) RX[z, ++RN[z]] = g2r(FROZ[f]); continue }
            RX[z, ++RN[z]] = g2r(g) } }
    while ((getline l < ENVIRON["ROWS"]) > 0) {
        split(l, c, "\t"); if (c[1] != "R") continue
        if (c[3] == "T<n>") { r = ++NDO; p = "do" } else if (c[3] ~ /-T<n>$/) { r = ++NCK; p = "ck" } else continue
        RW[p r] = c[4]; RK[p r] = c[5]; RO[p r] = c[8]; RH[p r] = c[10]; RD[p r] = c[11]
    }
    while ((getline l < ENVIRON["TW"]) > 0) {
        if (l ~ /^ERR /) { sub(/^ERR [^\t]*\t/, "", l); print "ERR\t" l; exit }
        if (l !~ /^NXT\t/) continue
        n = split(l, c, "\t"); t = ++NT; TI[t] = c[2]; TS[t] = c[3]; TR[t] = c[4]; TD[t] = c[5]; TF[t] = c[6]
        for (j = 1; j <= nk; j++) TV[t, j] = (6 + j <= n) ? c[6 + j] : "\001"
    }
    for (t = 1; t <= NT; t++) {
        id = TI[t]
        if (TS[t] == "done") {   # R30: task done mà review code bắt buộc chưa có mục trong file lăng kính → vẫn giao reviewer
            rv = 0
            for (r = 1; r <= NCK; r++) {
                k = "ck" r; if (RD[k] !~ /^tasks:/ || !khiq(k, t) || lensdone(k, secof(sub_n(RO[k], id)))) continue
                job = "lăng kính " substr(RD[k], 7) " · review code " id; gsub(/\+/, " + ", job); h = sub_n(RH[k], id); o = outs(sub_n(RO[k], id), h)
                add(RW[k], job, has(D "/handoff/" id ".md") ? "handoff/" id ".md" : "tasks.md mục " id, o, "có " o); rv = 1
            }
            pend += rv; continue
        }
        pend++
        if (TS[t] == "todo" && TR[t] == 1) {
            inp = "tasks.md mục " id; nd = split(TD[t], d, " ")
            for (j = 1; j <= nd; j++) if (has(D "/handoff/" d[j] ".md")) inp = inp ", handoff/" d[j] ".md"
            who = ""; for (r = 1; r <= NDO; r++) if (khi("do" r, t)) { who = RW["do" r]; break }
            if (who != "") add(who, "task " id, inp, outs(sub_n(RO["do" r], id), sub_n(RH["do" r], id)), "Done khi của " id " đạt, có " sub_n(RH["do" r], id))
            else add("điều phối viên", "task " id, inp, outs(NDO ? sub_n(RO["do1"], id) : "-", "-"), "Done khi của " id " đạt")
            continue
        }
        if (TS[t] == "doing" && has(D "/handoff/" id ".md")) {
            for (r = 1; r <= NCK; r++) {
                if (!khi("ck" r, t)) continue
                lz = RD["ck" r]; job = (lz ~ /^tasks:/) ? "lăng kính " substr(lz, 7) " · review code " id : "kiểm task " id; gsub(/\+/, " + ", job)
                h = sub_n(RH["ck" r], id)
                add(RW["ck" r], job, "handoff/" id ".md", outs(sub_n(RO["ck" r], id), h), (h == "-" ? "" : "có " h ", ") "điều phối viên đặt " id " done")
            }
            continue
        }
        wl = wl (wl == "" ? "" : ", ") id " (" TS[t] (TS[t] == "doing" ? ", chưa có handoff/" id ".md" : TS[t] == "todo" ? ", chờ phụ thuộc hoặc chung file" : "") ")"
    }
    if (pend && NX == "" && wl != "") warn("vòng task chưa có việc giao: " wl)
    printf "%s%s", W, NX; print "ST\t" (pend ? 1 : 0)
}
'
nx_istask() { [ -f "$NXD/tasks.md" ] || return 1; case $nx_id in 'T<n>'|*'-T<n>') return 0 ;; esac; return 1; }
nx_tasks() {  # vòng task của nhóm hiện tại ($TMP/nx.ga) → 0 mọi task done; 1 chưa (đã ghi NEXT/WARN); 2 lỗi tasks.md (NXWHY)
    nxkc=$(awk -F'\t' '($3 == "T<n>" || $3 ~ /-T<n>$/) && $5 != "-" { k = $5; sub(/=.*$/, "", k); if (!s[k]++) print k }' "$TMP/nx.ga")
    NXW=1 NXKHI=$nxkc F_T="$NXD/tasks.md" awk "$AWKLIB
$WAVES" < /dev/null > "$TMP/nx.tw"
    nxr=$(find_project "$NXD"); nxpc=""; [ -n "$nxr" ] && nxpc="$nxr/docs/pipeline.conf"
    D=$NXD NXKHI=$nxkc ROWS="$TMP/nx.ga" TW="$TMP/nx.tw" F_A="$NXD/analysis.md" SCOPE="$(dirname "$NXFLOW")/scope.conf" PCONF=$nxpc awk "$AWKLIB
$NXTASK" < /dev/null > "$TMP/nx.tt"
    if grep -q '^ERR' "$TMP/nx.tt"; then NXWHY="tasks.md: $(sed -n 's/^ERR\t//p' "$TMP/nx.tt" | head -n 1)"; return 2; fi
    grep -e '^NEXT ' -e '^WARN ' "$TMP/nx.tt" >> "$TMP/nx.l"
    grep -q "^ST${NXTAB}0" "$TMP/nx.tt" && return 0
    return 1
}
nx_check() {  # kiểu kiểm "xong khi" của dòng hiện tại (nx_*) → 0 đã xong; 1 chưa xong (đã ghi dòng NEXT); 2 chưa hỗ trợ (NXWHY)
    nxv=$nx_id
    case $nx_done in
        file:*) [ -e "$NXD/${nx_done#file:}" ] && return 0 ;;
        handoff:*) [ -f "$NXD/handoff/${nx_done#handoff:}.md" ] && return 0 ;;
        verify:analysis|verify:impact|verify:acceptance|verify:tasks)
            nx_frozen && return 0
            [ -z "$(nx_part plan "${nx_done#verify:}")" ] && return 0 ;;
        verify:plan) nx_frozen && return 0; nx_plan; return $? ;;
        verify:done) [ -z "$(nx_part done all)" ] && return 0 ;;
        verify:done-pre-review) [ -z "$(nx_part done pre)" ] && return 0 ;;
        verify:report)
            : > "$TMP/errs"; check_report "$NXD" "$(pipe_of "$NXD")"
            nxe=$(cat "$TMP/errs"); : > "$TMP/errs"; [ -z "$nxe" ] && return 0 ;;
        verify-tests:*)
            nx_verify_tests_ok "$NXD/${nx_done#verify-tests:}" && return 0 ;;
        prodruns) nx_prodruns_ok && return 0 ;;
        section:*)
            nxs=${nx_done#section:}; nxsf=${nxs%%#*}; nxss=${nxs#*#}
            nx_section_ok "$nxsf" "$nxss" && return 0 ;;
        review:*)
            : > "$TMP/errs"; review_file "$NXD" "${nx_done#review:}" "xong khi của $nx_id"
            nxe=$(cat "$TMP/errs"); : > "$TMP/errs"; [ -z "$nxe" ] && return 0
            nxv="$nx_id (lăng kính ${nx_done#review:})" ;;
        tasks|tasks:*)
            # Vòng task: mọi task (lọc theo cột của <khi> khi có) done. tasks:<lăng kính>[+<lăng kính>] = lăng kính review code.
            nxa=""; nxb=""; [ "$nx_khi" != - ] && { nxa=${nx_khi%%=*}; nxb=${nx_khi#*=}; }
            if [ -f "$NXD/tasks.md" ]; then nxl=$(nx_fact tasks "$nxa" "$nxb"); [ -z "$nxl" ] && return 0; nxv="$nxv ($nxl)"; fi
            case $nx_done in tasks:*) nxv="$nxv — lăng kính $(printf '%s' "${nx_done#tasks:}" | sed 's/+/ + /g')" ;; esac ;;
        *) NXWHY="flow.conf: kiểu kiểm '$nx_done' chưa hỗ trợ"; return 2 ;;
    esac
    case $nx_id in
        review)
            [ "$nxv" = "$nx_id" ] && nxlk=$(F_A="$NXD/analysis.md" FIELD=Lăng kính awk "$AWKLIB
BEGIN { load(\"a\", ENVIRON[\"F_A\"]); if (section(\"a\", \"2. Phạm vi\", 2)) print optval(field(\"a\", SS, SE, ENVIRON[\"FIELD\"])) }" < /dev/null)
            [ -n "$nxlk" ] && nxv="$nx_id (lăng kính $(printf '%s' "$nxlk" | sed 's/,/, /g'))" ;;
        option-*)
            nxv="$nx_id (mỗi phương án một phiên ∥ khi ≥ 3 phương án)" ;;
    esac
    nx_add "$nx_who" "$nxv" "$NXIN" "$(nx_outs "$nx_out" "$nx_hof")" "$nx_done"
    return 1
}
nx_khi_ok() { [ "$nx_khi" = - ] && return 0; [ "$(nx_fact khi "${nx_khi%%=*}" "${nx_khi#*=}")" = 1 ]; }
nx_read() { IFS="$NXTAB" read -r nx_k nx_grp nx_id nx_who nx_khi nx_cho nx_sau nx_out nx_tpl nx_hof nx_done; }
nx_one() {  # $1 = hồ sơ → 0: dòng NEXT trong $TMP/nx.out (NXN việc); 1: hồ sơ lỗi, lý do trong NXWHY
    NXD=$1; NXWHY=""; NXN=0; NXTB=""; : > "$TMP/nx.l"; : > "$TMP/nx.out"; : > "$TMP/nx.w"; rm -f "$TMP"/nx.v.* "$TMP"/nx.r.*
    [ -d "$NXD" ] || { NXWHY="hồ sơ không tồn tại"; return 1; }
    nxf=$(nx_flowconf); [ -f "$nxf" ] || { NXWHY="không đọc được flow.conf"; return 1; }
    reviews_unknown "$NXD" | sed 's/^/WARN /' > "$TMP/nx.w"   # R22, BR-13: không chặn, không đổi dòng NEXT
    if [ -f "$NXD/analysis.md" ]; then nxp=$(pipe_of "$NXD"); else nxp=$(slug_pipe "$(basename "$(cd "$NXD" && pwd)")"); fi
    if [ -z "$nxp" ]; then   # BR-9 dòng 1: không đoán Pipeline
        if [ -f "$NXD/analysis.md" ]; then nx_add analyst "sửa analysis.md mục 2: Pipeline trống" "analysis.md" "analysis.md mục 2" "mục 2 có Pipeline hợp lệ"
        else nx_add analyst "1-2-phan-tich (chưa có analysis.md, chưa biết Pipeline)" "yêu cầu của user (brief của điều phối viên)" "analysis.md, handoff/1-2-phan-tich.md" "verify:analysis"; fi
        nx_fin; return 0
    fi
    P=$nxp awk "$NXROWS" "$nxf" > "$TMP/nx.rows"
    nxdecl=$(sed -n "s/^D$NXTAB//p" "$TMP/nx.rows" | head -n 1)
    if [ -z "$nxdecl" ]; then
        if is_work_pipe "$nxp" || is_report_pipe "$nxp"; then NXWHY="flow.conf chưa có Pipeline '$nxp' (thiếu dòng pipeline.$nxp = <file>)"; return 1; fi
        nx_add analyst "sửa analysis.md mục 2: Pipeline '$nxp' không hợp lệ" "analysis.md" "analysis.md mục 2" "mục 2 có Pipeline hợp lệ"; nx_fin; return 0
    fi
    if ! grep -q "^R$NXTAB" "$TMP/nx.rows"; then   # khai báo không có dòng bước → làm trực tiếp (BR-16)
        nx_add "điều phối viên" "làm trực tiếp theo $nxdecl" "yêu cầu của user" "-" "xong việc theo $nxdecl"; nx_fin; return 0
    fi
    NXIN="yêu cầu của user (brief của điều phối viên)"
    for nxg in $(awk -F'\t' '$1 == "R" && !s[$2]++ { print $2 }' "$TMP/nx.rows"); do
        awk -F'\t' -v g="$nxg" '$1 == "R" && $2 == g' "$TMP/nx.rows" > "$TMP/nx.g"
        : > "$TMP/nx.ga"
        # Dòng của vòng task: <khi> xét theo từng task (nx_tasks), không theo cả hồ sơ.
        while nx_read; do { nx_istask || nx_khi_ok; } && printf '%s\n' "R$NXTAB$nx_grp$NXTAB$nx_id$NXTAB$nx_who$NXTAB$nx_khi$NXTAB$nx_cho$NXTAB$nx_sau$NXTAB$nx_out$NXTAB$nx_tpl$NXTAB$nx_hof$NXTAB$nx_done" >> "$TMP/nx.ga"; done < "$TMP/nx.g"
        [ -s "$TMP/nx.ga" ] || continue
        for nxphase in cho check sau; do
            nxs=0; nxtk=0
            while nx_read; do
                if [ "$nxphase" = check ] && nx_istask; then nxtk=1; continue; fi
                case $nxphase in cho) nx_gates "$nx_cho" ;; check) nx_check ;; sau) nx_gates "$nx_sau" ;; esac
                nxs=$?
                [ "$nxs" = 2 ] && return 1
                [ "$nxphase" != check ] && [ "$nxs" = 1 ] && break
            done < "$TMP/nx.ga"
            if [ "$nxtk" = 1 ]; then nx_tasks; [ $? = 2 ] && return 1; fi
            [ -s "$TMP/nx.l" ] && { nx_fin; return 0; }   # dòng đầu tiên chưa xong + các dòng ∥ cùng nhóm, hoặc cổng chưa qua
        done
        # Đầu vào của nhóm sau: handoff của nhóm này (có file), không có → output đầy đủ (BR-10).
        # Handoff thiếu của bước đã xong (trừ vòng task — handoff theo từng task) → tạo bù ở dòng agent kế tiếp (R19b).
        nxin=""
        while nx_read; do
            if [ "$nx_hof" != - ] && [ -f "$NXD/$nx_hof" ]; then nxin="$nxin${nxin:+, }$nx_hof"
            elif [ "$nx_out" != - ]; then nxin="$nxin${nxin:+, }$nx_out"; fi
            case $nx_id in 'T<n>'|*'-T<n>') ;; *) [ "$nx_hof" != - ] && [ ! -f "$NXD/$nx_hof" ] && NXTB="$NXTB${NXTB:+, }$nx_hof" ;; esac
        done < "$TMP/nx.ga"
        [ -n "$nxin" ] && NXIN=$nxin
    done
    nx_fin; return 0
}
cmd_next() {  # "$@" = hồ sơ (R15): một → dòng NEXT + RESULT next: <n> việc; nhiều → mỗi hồ sơ một khối "== <hồ sơ>" + RESULT tổng
    [ $# -gt 0 ] || { echo "Dùng: next <feature-dir> [<feature-dir>...]"; exit 2; }
    if [ $# -eq 1 ]; then
        if nx_one "$1"; then cat "$TMP/nx.out"; echo "RESULT next: $NXN việc"; exit 0; fi
        printf 'RESULT next: FAIL %s\n' "$NXWHY"; exit 1   # CODE-06: dữ liệu (lý do, đường dẫn) qua printf %s — dash diễn giải \ trong echo
    fi
    nxk=$#; nxt=0; nxbad=0
    for nxd in "$@"; do
        printf '== %s\n' "$nxd"
        if nx_one "$nxd"; then cat "$TMP/nx.out"; nxt=$((nxt + NXN)); else printf 'FAIL %s\n' "$NXWHY"; nxbad=$((nxbad + 1)); fi
    done
    if [ "$nxbad" -gt 0 ]; then echo "RESULT next: FAIL $nxbad/$nxk hồ sơ lỗi · $nxt việc"; exit 1; fi
    echo "RESULT next: $nxt việc · $nxk hồ sơ"; exit 0
}
# next:end

# ---------- main ----------

cmd=${1:-}; [ $# -gt 0 ] && shift
[ "$cmd" = next ] && cmd_next "$@"   # next nhận nhiều hồ sơ (R15) — không qua bộ đọc tham số chung
target=""; if [ $# -gt 0 ] && [ "${1#--}" = "$1" ]; then target=$1; shift; fi
stage=""; lint_only=0; reason=""; project="."; tail_n=30; analysis=""; grep_s=""; unused=0; lint_scope=task
while [ $# -gt 0 ]; do
    case $1 in
        --lint-only) lint_only=1 ;;
        --unused) unused=1 ;;
        --stage) stage=${2:-}; shift ;;
        --reason) reason=${2:-}; shift ;;
        --project) project=${2:-}; shift ;;
        --scope) lint_scope=${2:-}; shift ;;
        --tail) tail_n=${2:-30}; shift ;;
        --analysis) analysis=${2:-}; shift ;;
        --grep) grep_s=${2:-}; shift ;;
    esac
    shift
done

case $cmd in
    verify)
        case $stage in plan|done|report) ;; *) echo "Dùng: verify <feature-dir> --stage plan|done|report"; exit 2 ;; esac
        # Loại việc quyết định cổng: loại B (báo cáo) chỉ có --stage report; loại có triển khai chỉ có plan|done.
        pipe0=$(pipe_of "$target")
        if is_report_pipe "$pipe0"; then
            if [ "$stage" != report ]; then err analysis.md 0 "Pipeline '$pipe0' là việc loại báo cáo (không acceptance/freeze) — dùng verify <feature> --stage report"; finish; fi
        elif [ "$stage" = report ] && is_work_pipe "$pipe0"; then
            err analysis.md 0 "Pipeline '$pipe0' có triển khai (acceptance, task) — dùng verify <feature> --stage plan|done"; finish
        fi
        if [ "$stage" = report ]; then check_report "$target" "$pipe0"; finish; fi
        verify_run "$target" "$stage"
        if [ "$stage" = done ]; then
            if [ "$(nerr)" -eq 0 ]; then set_done "$target" 1; else set_done "$target" 0; fi
        fi
        finish ;;
    freeze) cmd_freeze "$target" "$lint_only" "$reason" ;;
    restart) cmd_restart "$target" "$reason" ;;
    cleanup) cmd_cleanup "$target" ;;
    lint)
        case $lint_scope in task|full) ;; *) err pipeline-check.sh 0 "--scope phải là task hoặc full"; finish ;; esac
        cmd_lint "$project" "$tail_n" ;;
    fix) cmd_fix "$project" "$tail_n" ;;
    run)
        # Nhóm lệnh chạy riêng, không nằm trong lint vì chậm/cần môi trường: mutation, e2e...
        [ -n "$target" ] || { echo "Dùng: run <nhóm> [--project <dir>] [--tail 30]"; exit 2; }
        root=$(find_project "$project")
        [ -n "$root" ] || { err docs/pipeline.conf 0 "không tìm thấy — chạy skill sj96-project-init"; finish; }
        [ -n "$(conf_cmds "$root" "$target." | cut -f1 | grep -v '.pass$')" ] || { err pipeline.conf 0 "không có lệnh $target.*"; finish; }
        run_cmds "$root" "$target." "$tail_n"
        finish ;;
    verify-tests)
        # Tài liệu test scenario (skill sj96-test-design): độ phủ, đủ field + Kỹ thuật, bước, không placeholder.
        [ -n "$target" ] || { echo "Dùng: verify-tests <file test scenario> [--analysis <analysis.md>]"; exit 2; }
        [ -z "$analysis" ] || [ -f "$analysis" ] || err "$(basename "$analysis")" 0 "không tồn tại"
        vroot=$(find_project "$(dirname "$target")"); [ -n "$vroot" ] || vroot=$(pwd)
        if [ -f "$target" ]; then ROOT=$vroot F_A=$analysis F_C=$target CNAME=$(basename "$target") STAGE=tests awk "$AWKLIB
$DOCS" >> "$TMP/errs"; else err "$(basename "$target")" 0 "không tồn tại"; fi
        finish ;;
    steps) cmd_steps "$project" "$grep_s" "$unused" ;;
    lessons) cmd_lessons "$target" ;;
    waves) [ -n "$target" ] || { echo "Dùng: waves <feature-dir>"; exit 2; }; cmd_waves "$target" ;;
    merge-changelog) [ -n "$target" ] || { echo "Dùng: merge-changelog <feature-dir>"; exit 2; }; cmd_merge_changelog "$target" ;;
    *) echo "Dùng: pipeline-check.sh verify|verify-tests|freeze|restart|cleanup|fix|run|steps|lint|lessons|waves|merge-changelog|next ... (xem đầu file)"; exit 2 ;;
esac
