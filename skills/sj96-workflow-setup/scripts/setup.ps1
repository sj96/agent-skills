# setup.ps1 — cài phần `npx skills` không cài: agent theo vai trò, hook guard-acceptance (khoá acceptance/spec đã
# đóng băng) và hook báo cập nhật. Chạy lại sau mỗi lần cập nhật bộ skill. Bản macOS/Linux: setup.sh.
#   powershell -ExecutionPolicy Bypass -File setup.ps1 [--targets claude,cursor,codex,opencode,copilot] [--uninstall]
# Không ghi --targets: tự phát hiện công cụ đã có trên máy (~/.claude, ~/.cursor, ~/.codex, ~/.config/opencode, ~/.copilot).
# Claude Code: junction ~/.claude/agents/workflow → agents/ của skill này (Claude quét đệ quy; junction không cần quyền admin).
# Cursor / Codex / OpenCode / Copilot: copy generated/<công cụ>/* → ~/.cursor/agents, ~/.codex/agents,
#   ~/.config/opencode/agents, ~/.copilot/agents. Hook chỉ có ở Claude Code, Cursor, Codex.
# Công cụ khác (npx skills hỗ trợ ~80 công cụ): không cần cài — dùng chế độ vai trò (sj96-work-pipeline/orchestration.md).
#   (chỉ ghi đè/xoá file có dòng header "Sinh bởi agents-sync" đúng vị trí — file agent của user được giữ).
# GUARD_HOME: HOME giả, chỉ dùng khi test. Mọi đường dẫn biến dùng -LiteralPath / [IO.*] (đường dẫn có [ ] không bị hiểu là wildcard).
$Utf8 = New-Object System.Text.UTF8Encoding $false
[Console]::OutputEncoding = $Utf8
$mode = 'install'; $targets = ''
for ($i = 0; $i -lt $args.Count; $i++) {
    switch ("$($args[$i])") {
        '--uninstall' { $mode = 'uninstall' }
        '--targets' { $i++; $targets = "$($args[$i])" }
    }
}
$skill = Split-Path $PSScriptRoot -Parent
$wp = Join-Path (Split-Path $skill -Parent) 'sj96-work-pipeline\scripts'
if (-not (Test-Path -LiteralPath $wp)) { [Console]::Error.WriteLine('Thiếu skill sj96-work-pipeline cạnh sj96-workflow-setup — cài đủ bộ: npx skills add sj96/agent-skills -g --all'); exit 1 }
$home_ = if ($env:GUARD_HOME) { $env:GUARD_HOME } else { $HOME }
$markP = '# Sinh bởi agents-sync'
$version = ([IO.File]::ReadAllText((Join-Path $skill 'VERSION'), $Utf8)).Trim([char]0xFEFF, ' ', "`t", "`r", "`n")
$remove = $mode -eq 'uninstall'
if (-not $targets) {   # tự phát hiện công cụ đã có trên máy
    $found = @()
    foreach ($pair in @(@('claude', '.claude'), @('cursor', '.cursor'), @('codex', '.codex'), @('opencode', '.config\opencode'), @('copilot', '.copilot'))) {
        if (Test-Path -LiteralPath (Join-Path $home_ $pair[1]) -PathType Container) { $found += $pair[0] }
    }
    if (-not $found.Count) { Write-Output 'Không thấy công cụ nào (~/.claude, ~/.cursor, ~/.codex, ~/.config/opencode, ~/.copilot) — dùng --targets'; exit 0 }
    $targets = $found -join ','
}
# Chuẩn hoá danh sách một lần (trim, bỏ rỗng, bỏ trùng) — agent lẫn hook dùng chung danh sách này.
$targets = (@($targets.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Select-Object -Unique)) -join ','

function New-Junction([string]$Link, [string]$Target) {
    # New-Item -ItemType Junction hiểu -Target có [ ] là wildcard (→ "Cannot find path"); mklink /J nhận nguyên văn.
    $null = & $env:ComSpec /c mklink /J "$Link" "$Target" 2>&1
    $LASTEXITCODE -eq 0
}

function Test-OursLink($Item) {
    # Junction ~/.claude/agents/workflow là của bộ skill này khi đích (đổi \ → /, bỏ / cuối) — như link_ours của bản sh:
    #   - kết thúc bằng workflow-setup/agents (mọi vị trí cài, kể cả tên skill cũ), hoặc
    #   - là <repo>/.claude/agents của bản clone bố cục cũ: <repo> có install.sh hoặc install.ps1 VÀ có
    #     .claude/skills/*work-pipeline/SKILL.md hoặc skills/*work-pipeline/SKILL.md, hoặc
    #   - link hỏng mà đích kết thúc bằng workflow-setup/agents hoặc /.claude/agents (bản cũ đã chuyển chỗ).
    $raw = "$($Item.Target)"; $d = $raw.Replace('\', '/').TrimEnd('/')
    if ($d.EndsWith('workflow-setup/agents', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    if (-not $d.EndsWith('/.claude/agents', [StringComparison]::OrdinalIgnoreCase)) { return $false }
    if (-not (Test-Path -LiteralPath $raw)) { return $true }
    $r = $d.Substring(0, $d.Length - '/.claude/agents'.Length)
    if (-not ((Test-Path -LiteralPath "$r/install.sh" -PathType Leaf) -or (Test-Path -LiteralPath "$r/install.ps1" -PathType Leaf))) { return $false }
    foreach ($sd in @("$r/.claude/skills", "$r/skills")) {
        foreach ($x in @(Get-ChildItem -LiteralPath $sd -Directory -ErrorAction SilentlyContinue)) {
            if ($x.Name.EndsWith('work-pipeline') -and (Test-Path -LiteralPath (Join-Path $x.FullName 'SKILL.md') -PathType Leaf)) { return $true }
        }
    }
    $false
}

function Test-OursAgent([string]$Path) {
    # File agent đích là của bộ skill khi DÒNG HEADER ở đúng vị trí agents-sync ghi (.toml: dòng 1; .md: dòng 2, ngay sau
    # "---" mở frontmatter) là "# Sinh bởi agents-sync từ [skills/]<tiền tố>workflow-setup/agents/<tên>.md[ — ...]" với
    # <tên> = tên file đích bỏ đuôi (.toml | .agent.md | .md) — như gen_ours của bản sh.
    $n = [IO.Path]::GetFileName($Path)
    if ($n.EndsWith('.toml')) { $n = $n.Substring(0, $n.Length - 5); $at = 0 }
    elseif ($n.EndsWith('.agent.md')) { $n = $n.Substring(0, $n.Length - 9); $at = 1 }
    elseif ($n.EndsWith('.md')) { $n = $n.Substring(0, $n.Length - 3); $at = 1 }
    else { return $false }
    $lines = ([IO.File]::ReadAllText($Path, $Utf8) -replace "`r", '').Split("`n")
    if ($at -eq 1 -and $lines[0] -cne '---') { return $false }
    if ($lines.Count -le $at) { return $false }
    $h = $lines[$at]
    $k = $h.IndexOf(' — '); if ($k -ge 0) { $h = $h.Substring(0, $k) }
    $h -cmatch ('^' + [regex]::Escape("$markP từ ") + '([A-Za-z0-9_.-]+/)?[A-Za-z0-9_.-]*' + [regex]::Escape("workflow-setup/agents/$n.md") + '$')
}

foreach ($t in @($targets.Split(',') | Where-Object { $_ })) {
    switch ($t) {
        'claude' {
            $dir = Join-Path $home_ '.claude\agents'
            if (-not $remove) { [void][IO.Directory]::CreateDirectory($dir) }
            $link = Join-Path $dir 'workflow'; $target = Join-Path $skill 'agents'
            $existing = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
            $ours = $existing -and $existing.LinkType -eq 'Junction' -and (Test-OursLink $existing)
            if ($remove) { if ($ours) { [IO.Directory]::Delete($link); Write-Output '[claude] removed  agents' }; continue }
            if ($ours -and ($existing.Target -contains $target)) { Write-Output '[claude] ok       agents'; continue }
            if ($ours) { [IO.Directory]::Delete($link) }
            elseif ($existing) { [Console]::Error.WriteLine("[claude] skip     agents: $link đã tồn tại và không do bộ skill này tạo"); continue }
            if (New-Junction $link $target) { Write-Output "[claude] linked   agents → $target" }
            else { [Console]::Error.WriteLine("ERROR [claude] không tạo được junction $link → $target") }
        }
        { @('cursor', 'codex', 'opencode', 'copilot') -contains $_ } {
            $from = Join-Path $skill "generated\$t"
            $dest = if ($t -eq 'opencode') { Join-Path $home_ '.config\opencode\agents' } else { Join-Path $home_ ".$t\agents" }
            if (-not $remove) { [void][IO.Directory]::CreateDirectory($dest) }
            foreach ($f in @(Get-ChildItem -LiteralPath $from -File -ErrorAction SilentlyContinue | Sort-Object Name)) {
                $d = Join-Path $dest $f.Name
                $exists = Test-Path -LiteralPath $d
                if ($exists -and -not (Test-OursAgent $d)) { [Console]::Error.WriteLine("[$t] skip     agent $($f.Name): $d không do agents-sync sinh"); continue }
                if ($remove) { if ($exists) { Remove-Item -LiteralPath $d -Force; Write-Output "[$t] removed  agent $($f.Name)" }; continue }
                if ($exists -and [IO.File]::ReadAllText($d, $Utf8) -ceq [IO.File]::ReadAllText($f.FullName, $Utf8)) { Write-Output "[$t] ok       agent $($f.Name)"; continue }
                [IO.File]::Copy($f.FullName, $d, $true); Write-Output "[$t] copied   agent $($f.Name)"
            }
            # Agent đã bị bỏ khỏi bộ skill (file của mình nhưng nguồn không còn) → xoá.
            foreach ($d in @(Get-ChildItem -LiteralPath $dest -File -ErrorAction SilentlyContinue | Sort-Object Name)) {
                if (Test-Path -LiteralPath (Join-Path $from $d.Name)) { continue }
                if (Test-OursAgent $d.FullName) { Remove-Item -LiteralPath $d.FullName -Force; Write-Output "[$t] removed  agent $($d.Name) (không còn trong bộ skill)" }
            }
        }
        default { [Console]::Error.WriteLine("Target '$t' không hợp lệ (claude, cursor, codex, opencode, copilot)") }
    }
}

# Hook: chỉ công cụ có cơ chế hook (Claude Code, Cursor, Codex). Lỗi (vd file cấu hình không phải JSON hợp lệ) → exit 1.
$rc = 0
$hooks = (@($targets.Split(',') | Where-Object { @('claude', 'cursor', 'codex') -contains $_ })) -join ','
if ($hooks) {
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $wp 'guard-acceptance.ps1') "--$mode" --targets $hooks
    if ($LASTEXITCODE -ne 0) { $rc = 1 }
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'update-check.ps1') "--$mode" --targets $hooks
    if ($LASTEXITCODE -ne 0) { $rc = 1 }
}
if ($rc) { [Console]::Error.WriteLine("agent-skills ${version}: chưa xong — sửa lỗi ERROR ở trên rồi chạy lại"); exit 1 }
if ($remove) { Write-Output "agent-skills ${version}: đã gỡ agent + hook cho $targets" } else { Write-Output "agent-skills ${version}: đã cài agent + hook cho $targets" }
