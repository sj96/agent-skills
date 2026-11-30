#!/bin/sh
# guard-scope.test.sh — kiểm guard-scope.sh (hook phạm vi agent) bằng tool call giả lập trên project mẫu.
# Chỉ có bản sh (guard-scope chỉ có bản sh). conformance.sh gọi file này; chạy riêng: sh tests/guard-scope.test.sh
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
G="$HERE/../scripts/guard-scope.sh"
T=$(mktemp -d 2>/dev/null || mktemp -d -t scope)
trap 'rm -rf "$T"' EXIT
FAILS=0; N=0
P="$T/proj"
mkdir -p "$P/docs/features/a" "$P/docs/housekeeping" "$P/src" "$P/specs/g/a" "$P/tests" "$P/e2e" "$P/reports"
printf 'frozen = .eslintrc.json\nzone.automation = e2e/**, tests/**\n' > "$P/docs/pipeline.conf"
for f in src/a.ts .env .eslintrc.json docs/features/a/analysis.md docs/features/a/tasks.md specs/g/a/x.spec tests/core_json_steps.ts e2e/login_steps.ts README.md; do : > "$P/$f"; done
W=$P; command -v cygpath >/dev/null 2>&1 && W=$(cygpath -m "$P")
TMPW=$(cd "${TMPDIR:-/tmp}" 2>/dev/null && pwd); command -v cygpath >/dev/null 2>&1 && TMPW=$(cygpath -m "$TMPW")

# $1 = tool call JSON, $2 = agent, $3 = exit mong đợi (0 cho phép, 2 chặn), $4 = chuỗi phải có trong lý do (rỗng = bỏ qua)
# Mỗi case chạy nền (song song), kết quả ghi $T/r/<n>; FAIL = file không rỗng. Sửa fixture giữa chừng → `wait` trước.
mkdir -p "$T/r"
t() {
    N=$((N + 1)); js=$1; shift
    (
        out=$(printf '%s' "$js" | sh "$G" --agent "$1" 2>&1); code=$?
        if [ "$code" != "$2" ] || { [ -n "$3" ] && ! printf '%s' "$out" | grep -qF -- "$3"; }; then
            echo "✗ [$1] mong exit $2${3:+ + \"$3\"}, nhận exit $code"
            printf '    %s\n' "$(printf '%s' "$js" | cut -c1-160)"; printf '%s\n' "$out" | sed 's/^/    /'
        fi
    ) > "$T/r/$(printf '%03d' "$N")" &
}
tool() { printf '{"tool_name":"%s","cwd":"%s","tool_input":{%s}}' "$1" "$W" "$2"; }
cmd() { tool Bash "\"command\":\"$1\""; }

# Đọc theo vùng
t "$(tool Read "\"file_path\":\"$W/src/a.ts\"")" test-designer 2 'vùng `code`'
t "$(tool Read "\"file_path\":\"$W/docs/features/a/analysis.md\"")" test-designer 0 ''
t "$(tool Read "\"file_path\":\"src/a.ts\"")" implementer 0 ''
t "$(tool Read "\"file_path\":\"e2e/login_steps.ts\"")" implementer 2 'vùng `automation`'
t "$(tool Read "\"file_path\":\"$W/.env\"")" verifier 2 'vùng `secret`'
t "$(tool Read "\"file_path\":\"$W/.eslintrc.json\"")" implementer 0 ''
t "$(tool Grep '"pattern":"x"')" test-designer 2 'vùng `code`'
t "$(tool Grep '"pattern":"x","path":"specs"')" test-designer 0 ''
t "$(tool Glob '"pattern":"**/*"')" test-designer 0 ''
t "$(cmd 'cat src/a.ts | head -5')" test-designer 2 'src/a.ts'
t "$(cmd 'ls src && grep -rn foo specs')" test-designer 0 ''
t "$(cmd 'cat src/*.ts')" test-designer 2 'vùng `code`'
# Sửa theo vùng
t "$(tool Write "\"file_path\":\"$W/specs/g/a/y.spec\"")" test-designer 0 ''
t "$(tool Edit '"file_path":"specs/g/a/x.spec"')" implementer 2 'vùng `spec`'
t "$(tool Edit '"file_path":"src/new.ts"')" implementer 0 ''
t "$(tool Edit '"file_path":"tests/core_json_steps.ts"')" automation-engineer 2 'vùng `core`'
t "$(tool Edit '"file_path":"e2e/login_steps.ts"')" automation-engineer 0 ''
t "$(tool Edit '"file_path":".eslintrc.json"')" implementer 2 'vùng `locked`'
t "$(tool Edit '"file_path":"docs/features/a/tasks.md"')" verifier 0 ''
t "$(tool Edit '"file_path":"src/a.ts"')" verifier 2 'verifier chỉ được sửa: plan, reports'
t "$(tool Write '"file_path":"C:/Windows/x.txt"')" implementer 2 'ngoài project'
t "$(tool Write "\"file_path\":\"$TMPW/scratch.txt\"")" implementer 0 ''
t "$(tool NotebookEdit '"notebook_path":"docs/x.ipynb"')" analyst 2 'vùng `docs`'
# Lệnh shell
t "$(cmd 'echo hi > src/b.ts 2>&1')" test-designer 2 'src/b.ts'
t "$(cmd 'npm test 2>&1 | tail -20; npx eslint src > /dev/null')" verifier 0 ''
t "$(cmd 'npx prettier --write src')" verifier 2 'vùng `code`'
t "$(cmd 'sed -i s/a/b/ src/a.ts docs/features/a/analysis.md')" implementer 2 'docs/features/a/analysis.md'
t "$(cmd 'sed s/a/b/ docs/features/a/analysis.md')" implementer 0 ''
t "$(cmd 'cp specs/g/a/x.spec src/copy.ts && rm specs/g/a/x.spec')" implementer 2 'specs/g/a/x.spec: vùng `spec`'
t "$(cmd 'mkdir -p src/x && npx gauge run --tags \"ts-1 & a\" specs')" implementer 0 ''
t "$(cmd "python -c \\\"open('docs/features/a/analysis.md','w').write('x')\\\"")" implementer 2 'analysis.md'
t "$(cmd 'sh x/pipeline-check.sh freeze docs/features/a')" verifier 2 'pipeline-check freeze'
t "$(cmd 'sh x/pipeline-check.sh verify docs/features/a --stage done')" verifier 0 ''
t "$(cmd 'git commit -m x')" implementer 2 'git commit'
t "$(cmd 'git diff src/a.ts')" implementer 0 ''
t "$(tool PowerShell '"command":"Get-Content src\\a.ts | Set-Content -Path docs\\features\\a\\analysis.md"')" implementer 2 'vùng `analysis`'
t "$(tool PowerShell '"command":"Remove-Item docs\\features\\a\\tasks.md"')" implementer 2 'vùng `plan`'
t "$(tool Write '"file_path":"docs/features/a/changelog/T1.md"')" implementer 0 ''
t "$(tool Write '"file_path":"docs/features/a/tasks.md"')" verifier 0 ''
# Quyền bổ sung sau review: ADR, docs/tests, pipeline-check fix, automation đọc code
t "$(tool Write '"file_path":"docs/adr/0002-otp.md"')" doc-writer 0 ''
t "$(tool Write '"file_path":"docs/tests/vi/test-scenarios.md"')" test-designer 0 ''
t "$(tool Write '"file_path":"docs/tests/vi/test-scenarios.md"')" implementer 2 'vùng `tests`'
t "$(cmd 'sh x/pipeline-check.sh fix --project .')" verifier 2 'pipeline-check fix'
t "$(cmd 'sh x/pipeline-check.sh fix --project .')" reviewer 2 'pipeline-check fix'
t "$(cmd 'sh x/pipeline-check.sh fix --project .')" implementer 0 ''
t "$(cmd 'sh x/pipeline-check.sh fix --project .')" automation-engineer 0 ''
t "$(cmd 'sh x/pipeline-check.sh lint --project .')" verifier 0 ''
t "$(tool Read '"file_path":"src/a.ts"')" automation-engineer 0 ''
# Agent không có trong scope.conf → chặn mọi thứ
t "$(tool Read '"file_path":"README.md"')" ai-do 2 'không có trong scope.conf'
# housekeeper: chỉ xoá đường dẫn trong danh sách đã duyệt mới nhất, trừ vùng được bảo vệ
wait
printf 'src/old.ts\n' > "$P/docs/housekeeping/20261101-approved.txt"
printf '# duyệt 2026-11-29\nsrc/a.ts\n.env\n' > "$P/docs/housekeeping/20261129-approved.txt"
t "$(cmd 'rm src/a.ts')" housekeeper 0 ''
t "$(cmd 'rm src/old.ts')" housekeeper 2 'src/old.ts'
t "$(cmd 'rm .env')" housekeeper 2 'vùng `secret`'
t "$(tool Write '"file_path":"docs/housekeeping/20261129-approved.txt"')" housekeeper 2 'vùng `approval`'
t "$(tool Write '"file_path":"docs/housekeeping/20261129-report.md"')" housekeeper 0 ''

wait
for r in "$T"/r/*; do [ -s "$r" ] && { FAILS=$((FAILS + 1)); cat "$r"; }; done
if [ "$FAILS" -eq 0 ]; then echo "GUARD-SCOPE: PASS ($N case)"; exit 0; fi
echo "GUARD-SCOPE: FAIL ($FAILS/$N)"; exit 1
