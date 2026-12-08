#!/bin/sh
# guard-scope.test.sh — kiểm guard-scope.sh (hook phạm vi agent) bằng tool call giả lập trên project mẫu.
# Chỉ có bản sh (guard-scope chỉ có bản sh). conformance.sh gọi file này; chạy riêng: sh tests/guard-scope.test.sh
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
G="$HERE/../scripts/guard-scope.sh"
T=$(mktemp -d 2>/dev/null || mktemp -d -t scope)
VT=$(mktemp -d "$HERE/.guard-vn.XXXXXX")   # ngoài thư mục tạm: Git Bash đổi /tmp ↔ C:/.../Temp làm lỗi cygpath bị che
trap 'rm -rf "$T" "$VT"' EXIT
FAILS=0; N=0
P="$T/proj"
mkdir -p "$P/docs/features/a" "$P/docs/housekeeping" "$P/src" "$P/specs/g/a" "$P/tests" "$P/e2e" "$P/reports" "$P/skills/sj96-work-pipeline/steps" "$P/skills/sj96-work-pipeline/templates"
printf 'frozen = .eslintrc.json\nzone.automation = e2e/**, tests/**\n' > "$P/docs/pipeline.conf"
for f in src/a.ts .env .eslintrc.json docs/conventions.md docs/features/a/analysis.md docs/features/a/tasks.md specs/g/a/x.spec tests/core_json_steps.ts e2e/login_steps.ts README.md \
    skills/sj96-work-pipeline/steps/4-acceptance.md skills/sj96-work-pipeline/templates/feature-analysis.md skills/sj96-work-pipeline/templates/checkpoints.md; do : > "$P/$f"; done
# Agent giả `narrow` (đọc hẹp) — 5 agent thật đều đọc `*` (R27), case "đọc theo vùng" cần một agent đọc hẹp để giữ ý định
# (TS-120, user (A)). Bản sao scope.conf + khối narrow, chỉ dùng qua GUARD_SCOPE khi agent = narrow.
SCN="$T/scope-narrow.conf"
{ cat "$HERE/../scope.conf"; printf '\nagent.narrow.read = docs, spec, analysis, plan\nagent.narrow.write = spec\n'; } > "$SCN"
W=$P; command -v cygpath >/dev/null 2>&1 && W=$(cygpath -m "$P")
TMPW=$(cd "${TMPDIR:-/tmp}" 2>/dev/null && pwd); command -v cygpath >/dev/null 2>&1 && TMPW=$(cygpath -m "$TMPW")
# Project ở đường dẫn tiếng Việt (lỗi đã gặp: LC_ALL=C làm cygpath hỏng UTF-8 → chặn nhầm "ngoài project").
VP="$VT/dự-án"; mkdir -p "$VP/docs" "$VP/src"; : > "$VP/docs/pipeline.conf"; : > "$VP/src/a.ts"
VW=$VP; command -v cygpath >/dev/null 2>&1 && VW=$(cygpath -m "$VP")

# $1 = tool call JSON, $2 = agent, $3 = exit mong đợi (0 cho phép, 2 chặn), $4 = chuỗi phải có trong lý do (rỗng = bỏ qua)
# Mỗi case chạy nền (song song), kết quả ghi $T/r/<n>; FAIL = file không rỗng. Sửa fixture giữa chừng → `wait` trước.
mkdir -p "$T/r"
t() {
    N=$((N + 1)); js=$1; shift
    (
        [ "$1" = narrow ] && { GUARD_SCOPE=$SCN; export GUARD_SCOPE; }
        out=$(printf '%s' "$js" | timeout 10 sh "$G" --agent "$1" 2>&1); code=$?
        if [ "$code" != "$2" ] || { [ -n "$3" ] && ! printf '%s' "$out" | grep -qF -- "$3"; }; then
            echo "✗ [$1] mong exit $2${3:+ + \"$3\"}, nhận exit $code"
            printf '    %s\n' "$(printf '%s' "$js" | cut -c1-160)"; printf '%s\n' "$out" | sed 's/^/    /'
        fi
    ) > "$T/r/$(printf '%03d' "$N")" &
}
tool() { printf '{"tool_name":"%s","cwd":"%s","tool_input":{%s}}' "$1" "$W" "$2"; }
cmd() { tool Bash "\"command\":\"$1\""; }
vtool() { printf '{"tool_name":"%s","cwd":"%s","tool_input":{%s}}' "$1" "$VW" "$2"; }

# Đọc theo vùng (agent đọc hẹp: narrow — R27 cho 5 agent đọc `*`)
t "$(tool Read "\"file_path\":\"$W/src/a.ts\"")" narrow 2 'vùng `code`'
t "$(tool Read "\"file_path\":\"$W/docs/features/a/analysis.md\"")" narrow 0 ''
t "$(tool Read "\"file_path\":\"src/a.ts\"")" implementer 0 ''
t "$(tool Read "\"file_path\":\"e2e/login_steps.ts\"")" narrow 2 'vùng `automation`'
t "$(tool Read "\"file_path\":\"e2e/login_steps.ts\"")" implementer 0 ''
t "$(tool Read "\"file_path\":\"$W/.env\"")" verifier 2 'vùng `secret`'
t "$(tool Read "\"file_path\":\"$W/.eslintrc.json\"")" implementer 0 ''
t "$(tool Grep '"pattern":"x"')" narrow 2 'vùng `code`'
t "$(tool Grep '"pattern":"x","path":"specs"')" narrow 0 ''
t "$(tool Glob '"pattern":"**/*"')" qc-engineer 0 ''
t "$(cmd 'cat src/a.ts | head -5')" narrow 2 'src/a.ts'
t "$(cmd 'ls src && grep -rn foo specs')" qc-engineer 0 ''
t "$(cmd 'cat src/*.ts')" narrow 2 'vùng `code`'
# Sửa theo vùng
t "$(tool Write "\"file_path\":\"$W/specs/g/a/y.spec\"")" qc-engineer 0 ''
t "$(tool Edit '"file_path":"specs/g/a/x.spec"')" implementer 2 'vùng `spec`'
t "$(tool Edit '"file_path":"src/new.ts"')" implementer 0 ''
t "$(tool Edit '"file_path":"tests/core_json_steps.ts"')" qc-engineer 2 'vùng `core`'
t "$(tool Edit '"file_path":"e2e/login_steps.ts"')" qc-engineer 0 ''
t "$(tool Edit '"file_path":".eslintrc.json"')" implementer 2 'vùng `locked`'
t "$(tool Edit '"file_path":"docs/features/a/tasks.md"')" verifier 0 ''
t "$(tool Edit '"file_path":"src/a.ts"')" verifier 2 'verifier chỉ được sửa: plan, reports'
t "$(tool Write '"file_path":"C:/Windows/x.txt"')" implementer 2 'ngoài project'
t "$(tool Write "\"file_path\":\"$TMPW/scratch.txt\"")" implementer 0 ''
t "$(tool NotebookEdit '"notebook_path":"docs/x.ipynb"')" analyst 2 'vùng `docs`'
# Lệnh shell
t "$(cmd 'echo hi > src/b.ts 2>&1')" qc-engineer 2 'src/b.ts'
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
t "$(tool Write '"file_path":"docs/adr/0002-otp.md"')" implementer 0 ''
t "$(tool Write '"file_path":"docs/tests/vi/test-scenarios.md"')" qc-engineer 0 ''
t "$(tool Write '"file_path":"docs/tests/vi/test-scenarios.md"')" implementer 2 'vùng `tests`'
t "$(cmd 'sh x/pipeline-check.sh fix --project .')" verifier 2 'pipeline-check fix'
t "$(cmd 'sh x/pipeline-check.sh fix --project .')" reviewer 2 'pipeline-check fix'
t "$(cmd 'sh x/pipeline-check.sh fix --project .')" implementer 0 ''
t "$(cmd 'sh x/pipeline-check.sh fix --project .')" qc-engineer 0 ''
t "$(cmd 'sh x/pipeline-check.sh lint --project .')" verifier 0 ''
t "$(tool Read '"file_path":"src/a.ts"')" qc-engineer 0 ''
# Lỗi đã gặp (review hook 2026-12) — mỗi lỗi một case chặn + case cho phép tương ứng
# 2: đường dẫn tiếng Việt
t "$(vtool Edit "\"file_path\":\"$VW/src/a.ts\"")" implementer 0 ''
t "$(vtool Read "\"file_path\":\"$VW/src/a.ts\"")" narrow 2 'vùng `code`'
# 4: TAB làm dấu cách
t "$(cmd 'sh x/pipeline-check.sh\tfreeze docs/features/a')" verifier 2 'pipeline-check freeze'
t "$(cmd 'git\tcommit -m x')" implementer 2 'git commit'
# 5: chữ pipeline-check/agents-sync không phải lệnh; lệnh con trong ngoặc; tên script qua biến
t "$(cmd 'rm docs/features/a/analysis.md # pipeline-check')" implementer 2 'vùng `analysis`'
t "$(cmd 'rm docs/features/a/analysis.md --x=agents-sync')" implementer 2 'vùng `analysis`'
t "$(cmd "sh x/pipeline-check.sh 'freeze' docs/features/a")" verifier 2 'pipeline-check freeze'
t "$(cmd 'c=pipeline-check; sh x/$c.sh freeze docs/features/a')" verifier 2 'freeze'
# 6: cd, $(...), xargs, glob, cả thư mục, biến
t "$(cmd 'cd docs/features/a && rm analysis.md')" implementer 2 'vùng `analysis`'
t "$(cmd 'echo $(rm docs/features/a/analysis.md)')" implementer 2 'vùng `analysis`'
t "$(cmd 'echo docs/features/a/analysis.md | xargs rm')" implementer 2 'vùng `analysis`'
t "$(cmd 'rm -rf d*')" implementer 2 'vùng'
t "$(cmd 'rm -rf .')" implementer 2 'vùng'
t "$(cmd 'rm -rf docs/features/a')" implementer 2 'vùng `analysis`'
t "$(cmd 'rm -f docs/features/a/$f')" implementer 2 'vùng `analysis`'
t "$(cmd 'cd src && rm -rf build')" implementer 0 ''
t "$(cmd 'rm -rf src/x \"$T\"')" implementer 0 ''
# 7: lệnh lọc nhưng ghi file
t "$(cmd 'sed -Ei s/a/b/ docs/features/a/analysis.md')" implementer 2 'vùng `analysis`'
t "$(cmd 'sort -o docs/features/a/analysis.md src/a.ts')" implementer 2 'vùng `analysis`'
t "$(cmd 'uniq src/a.ts docs/features/a/analysis.md')" implementer 2 'vùng `analysis`'
t "$(cmd "sed -n 'w docs/features/a/analysis.md' src/a.ts")" implementer 2 'vùng `analysis`'
# 10: sh -c, .NET, Copy-Item -Destination, cp -t, dd, python -c, redirect sau gauge
t "$(cmd "bash -c 'rm docs/features/a/analysis.md'")" implementer 2 'vùng `analysis`'
t "$(tool PowerShell '"command":"[IO.File]::WriteAllText(\"docs/features/a/analysis.md\", \"x\")"')" implementer 2 'vùng `analysis`'
t "$(tool PowerShell '"command":"Copy-Item -Destination docs\\features\\a\\analysis.md -Path src\\a.ts"')" implementer 2 'vùng `analysis`'
t "$(cmd 'cp -t docs/features/a src/a.ts')" qc-engineer 2 'docs/features/a: vùng `docs`'
t "$(cmd 'dd if=src/a.ts of=docs/features/a/analysis.md')" implementer 2 'vùng `analysis`'
t "$(cmd "python -c \\\"import shutil; shutil.copy('src/a.ts', 'docs/features/a/analysis.md')\\\"")" implementer 2 'analysis.md'
t "$(cmd 'npx gauge run specs > src/a.ts')" qc-engineer 2 'vùng `code`'
# 11: option toàn cục của git trước lệnh con
t "$(cmd 'git -C . commit -m x')" implementer 2 'git commit'
t "$(cmd 'git --no-pager -c a=b push')" implementer 2 'git push'
# 12: | > trong ngoặc không phải pipe/redirect; markdownlint chỉ đọc; thân heredoc là dữ liệu
t "$(cmd 'grep -rn \"=> x\" specs')" qc-engineer 0 ''
t "$(cmd "awk '\$2 > 0' specs/g/a/x.spec")" qc-engineer 0 ''
t "$(cmd 'grep -E \"a|b\" specs/g/a/x.spec')" qc-engineer 0 ''
t "$(cmd 'npx markdownlint docs/features/a/analysis.md')" qc-engineer 0 ''
t "$(cmd "cat > src/n.ts <<'EOF'\\nrm docs/features/a/analysis.md\\nEOF")" implementer 0 ''
# 13: grep -r / rg không đường dẫn = đọc cả cwd
t "$(cmd 'grep -rn foo')" narrow 2 'vùng `code`'
t "$(cmd 'rg foo')" narrow 2 'vùng `code`'
t "$(cmd 'rg foo specs')" narrow 0 ''
# 15: JSON hỏng → chặn nhanh, không treo (t chạy guard qua timeout 10: treo → exit 124)
t '{"tool_name":"Edit",}' implementer 2 'JSON tool call không đọc được'
t '{"a": x}' implementer 2 'JSON tool call không đọc được'
t '[1,,2]' implementer 2 'JSON tool call không đọc được'
t '// c
{}' implementer 2 'JSON tool call không đọc được'
# Agent không có trong scope.conf → chặn mọi thứ
t "$(tool Read '"file_path":"README.md"')" ai-do 2 'không có trong scope.conf'
# case removed-agents-blocked (TS-21, BR-7): 9 agent đã xoá — chặn mọi thao tác
for _ra in planner technical-consultant doc-writer housekeeper ui-ux-engineer solution-architect tech-lead qc-manager security-auditor; do
    t "$(tool Read '"file_path":"docs/features/a/analysis.md"')" "$_ra" 2 'không có trong scope.conf'
done
# Xoá theo @approved (implementer — gộp từ housekeeper, BR-1): chỉ đường dẫn trong danh sách đã duyệt MỚI NHẤT, trừ vùng
# được bảo vệ. Dùng vùng `spec` (implementer không ghi được) để @approved là thứ duy nhất mở quyền xoá (TS-18, TS-20).
wait
for f in specs/old.spec specs/older.spec specs/notes-old.spec; do : > "$P/$f"; done
printf 'specs/older.spec\nsrc/old.ts\n' > "$P/docs/housekeeping/20261101-approved.txt"
printf '# duyệt 2026-11-29\nspecs/old.spec\nspecs/g/a/x.spec\n.env\ndocs/conventions.md\n' > "$P/docs/housekeeping/20261129-approved.txt"
# TS-18 (v2): đường dẫn trong danh sách mới nhất, vùng implementer không ghi được → xoá được
t "$(cmd 'rm specs/old.spec')" implementer 0 ''
t "$(cmd 'rm specs/g/a/x.spec')" implementer 0 ''
# TS-19 (v2): đường dẫn không có trong danh sách → chặn (chỉ kiểm exit code)
t "$(cmd 'rm specs/notes-old.spec')" implementer 2 ''
# chỉ danh sách MỚI NHẤT được tính
t "$(cmd 'rm specs/older.spec')" implementer 2 'specs/older.spec: vùng `spec`'
# implementer xoá được trong vùng mình ghi (user 2026-12-02 restart)
t "$(cmd 'rm src/old.ts')" implementer 0 ''
t "$(cmd 'rm specs/g/a/x.spec')" qc-engineer 0 ''
t "$(cmd 'rm specs/g/a/x.spec')" reviewer 2 'vùng `spec`'
t "$(tool Write '"file_path":"docs/housekeeping/20261129-approved.txt"')" implementer 2 'vùng `approval`'
# case implementer-approved-protected (TS-20): danh sách đã duyệt không mở được locked/secret
t "$(cmd 'rm docs/conventions.md')" implementer 2 'vùng `locked`'
t "$(cmd 'rm .env')" implementer 2 'vùng `secret`'
# Quyền sửa sau review quy trình (lỗi đã gặp): spike không ghi được docs/spikes; người xoá ghi tasks.md (trái chủ file
# sau freeze); nhiều agent ghi docs/debt.md song song (không có chủ); người viết tài liệu sửa được AGENTS.md/CLAUDE.md.
t "$(tool Write '"file_path":"docs/spikes/20261201-otp/option-1.md"')" analyst 0 ''
t "$(tool Write '"file_path":"docs/spikes/20261201-otp/solution-architect.md"')" analyst 0 ''
t "$(tool Write '"file_path":"docs/spikes/20261201-otp/option-1.md"')" implementer 2 'vùng `spike`'
t "$(tool Write '"file_path":"docs/housekeeping/20261129-report-code.md"')" analyst 0 ''
t "$(tool Edit '"file_path":"docs/features/a/tasks.md"')" implementer 2 'vùng `plan`'
t "$(tool Edit '"file_path":"docs/debt.md"')" implementer 2 'vùng `debt`'
t "$(tool Edit '"file_path":"docs/debt.md"')" qc-engineer 2 'vùng `debt`'
t "$(tool Read '"file_path":"docs/debt.md"')" implementer 0 ''
t "$(tool Edit '"file_path":"AGENTS.md"')" implementer 2 'vùng `locked`'
t "$(tool Edit '"file_path":"CLAUDE.md"')" implementer 2 'vùng `locked`'
t "$(tool Edit '"file_path":".cursor/rules/base.mdc"')" implementer 2 'vùng `locked`'
t "$(tool Edit '"file_path":".github/copilot-instructions.md"')" implementer 2 'vùng `locked`'
t "$(tool Edit '"file_path":"README.md"')" implementer 0 ''
t "$(tool Read '"file_path":"AGENTS.md"')" implementer 0 ''
# Pipeline mở rộng (hợp đồng 2026-12-01): report.md loại B, prod-runs.md chỉ điều phối viên, docs/design/ của implementer,
# reviewer (gộp security-auditor) chỉ ghi report + reviews.
t "$(tool Write '"file_path":"docs/features/sec-api/report.md"')" reviewer 0 ''
t "$(tool Write '"file_path":"docs/features/sec-api/reviews/security-auditor.md"')" reviewer 0 ''
t "$(tool Edit '"file_path":"src/a.ts"')" reviewer 2 'vùng `code`'
t "$(tool Read '"file_path":"src/a.ts"')" reviewer 0 ''
t "$(tool Read "\"file_path\":\"$W/.env\"")" reviewer 2 'vùng `secret`'
t "$(tool Write '"file_path":"docs/features/inc-login/report.md"')" implementer 0 ''
t "$(tool Write '"file_path":"docs/features/run-b42/report.md"')" verifier 0 ''
t "$(tool Write '"file_path":"docs/features/a/report.md"')" implementer 0 ''
for a in analyst qc-engineer implementer qc-engineer verifier reviewer; do
    t "$(tool Write '"file_path":"docs/features/mig-a/prod-runs.md"')" "$a" 2 'vùng `prodrun`'
done
t "$(tool Read '"file_path":"docs/features/mig-a/prod-runs.md"')" verifier 0 ''
t "$(tool Write '"file_path":"docs/design/x/spec.md"')" implementer 0 ''
t "$(tool Write '"file_path":"docs/design/x/prototype/index.html"')" implementer 0 ''
# Thiết kế UI/UX là việc loại A: implementer làm task thì ghi changelog/T<n>.md của task đó.
t "$(tool Write '"file_path":"docs/features/a/changelog/T1.md"')" implementer 0 ''
# case qc-engineer-no-report-design (TS-15): agent không được cấp vẫn bị chặn
t "$(tool Write '"file_path":"docs/features/a/report.md"')" qc-engineer 2 'vùng `report`'
t "$(tool Write '"file_path":"docs/design/x/spec.md"')" qc-engineer 2 'vùng `design`'

# --- Hợp nhất quyền 5 agent (W3 agent-consolidation, T3) ---
# case analyst-write-merged-zones (TS-10)
for f in docs/adr/0001-x.md docs/work-plan.md docs/spikes/x/option-1.md docs/housekeeping/20261202-report-code.md; do
    t "$(tool Write "\"file_path\":\"$f\"")" analyst 0 ''
done
# case analyst-no-reviews (TS-11)
t "$(tool Write '"file_path":"docs/features/a/reviews/solution-architect.md"')" analyst 2 'vùng `reviews`'
# case reviewer-no-authored-zones (TS-12)
t "$(tool Write '"file_path":"docs/features/a/analysis.md"')" reviewer 2 'vùng `analysis`'
t "$(tool Write '"file_path":"docs/adr/0001-x.md"')" reviewer 2 'vùng `architecture`'
t "$(tool Write '"file_path":"docs/features/a/tasks.md"')" reviewer 2 'vùng `plan`'
t "$(tool Write '"file_path":"src/a.ts"')" reviewer 2 'vùng `code`'
t "$(tool Write '"file_path":"docs/design/x/spec.md"')" reviewer 2 'vùng `design`'
t "$(tool Write '"file_path":"docs/features/a/notes.md"')" reviewer 2 'vùng `docs`'
# case reviewer-write-reviews-report (TS-13)
t "$(tool Write '"file_path":"docs/features/a/reviews/tech-lead.md"')" reviewer 0 ''
t "$(tool Write '"file_path":"docs/features/a/report.md"')" reviewer 0 ''
# case implementer-write-docs (TS-14; report/design ở trên)
t "$(tool Write '"file_path":"docs/features/a/notes.md"')" implementer 0 ''
# case implementer-no-analysis-plan (TS-17)
t "$(tool Write '"file_path":"docs/features/a/analysis.md"')" implementer 2 'vùng `analysis`'
t "$(tool Write '"file_path":"docs/features/a/tasks.md"')" implementer 2 'vùng `plan`'
t "$(tool Write '"file_path":"docs/spikes/x/option-1.md"')" implementer 2 'vùng `spike`'
t "$(tool Write '"file_path":"docs/work-plan.md"')" implementer 2 'vùng `workplan`'
# case handoff-zone (TS-93, TS-94)
for a in analyst qc-engineer implementer qc-engineer verifier reviewer; do
    t "$(tool Write '"file_path":"docs/features/a/handoff/T1.md"')" "$a" 0 ''
done
t "$(tool Write '"file_path":"docs/features/a/x.md"')" qc-engineer 2 'vùng `docs`'
t "$(tool Write '"file_path":"docs/features/a/x.md"')" implementer 0 ''
# case cp-create-output (TS-110, TS-111)
t "$(cmd 'cp skills/sj96-work-pipeline/templates/feature-analysis.md docs/features/a/analysis.md')" analyst 0 ''
t "$(cmd 'cp skills/sj96-work-pipeline/templates/feature-analysis.md docs/features/a/analysis.md')" qc-engineer 2 'vùng `analysis`'
# case initgap-zone (TS-116, TS-117)
t "$(tool Write '"file_path":"docs/init-gap-report.md"')" analyst 0 ''
t "$(tool Write '"file_path":"docs/init-gap-report.md"')" implementer 2 'vùng `initgap`'
t "$(tool Write '"file_path":"docs/conventions.md"')" analyst 2 'vùng `locked`'
# case checkpoints-zone (TS-156): chỉ điều phối viên ghi checkpoints.md
for a in analyst qc-engineer implementer qc-engineer verifier reviewer; do
    t "$(tool Write '"file_path":"docs/features/a/checkpoints.md"')" "$a" 2 'vùng `checkpoints`'
    t "$(cmd 'cp skills/sj96-work-pipeline/templates/checkpoints.md docs/features/a/checkpoints.md')" "$a" 2 'vùng `checkpoints`'
done
t "$(tool Write '"file_path":"docs/features/a/analysis.md"')" analyst 0 ''
t "$(tool Read '"file_path":"docs/features/a/checkpoints.md"')" analyst 0 ''
# case read-all-but-secret (TS-118, TS-119): 5 agent đọc `*` trừ secret
for a in analyst qc-engineer implementer qc-engineer verifier reviewer; do
    t "$(tool Read '"file_path":"skills/sj96-work-pipeline/steps/4-acceptance.md"')" "$a" 0 ''
    t "$(tool Read "\"file_path\":\"$W/.env\"")" "$a" 2 'vùng `secret`'
done

wait
for r in "$T"/r/*; do [ -s "$r" ] && { FAILS=$((FAILS + 1)); cat "$r"; }; done
if [ "$FAILS" -eq 0 ]; then echo "GUARD-SCOPE: PASS ($N case)"; exit 0; fi
echo "GUARD-SCOPE: FAIL ($FAILS/$N)"; exit 1
