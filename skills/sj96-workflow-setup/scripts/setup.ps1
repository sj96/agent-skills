# setup.ps1 — cài phần `npx skills` không cài: agent theo vai trò, hook guard-acceptance (khoá acceptance/spec đã
# đóng băng) và hook báo cập nhật. Chạy lại sau mỗi lần cập nhật bộ skill. Bản macOS/Linux: setup.sh.
#   powershell -ExecutionPolicy Bypass -File setup.ps1 [--targets claude,cursor,codex,opencode,copilot] [--uninstall]
# Không ghi --targets: tự phát hiện công cụ đã có trên máy (~/.claude, ~/.cursor, ~/.codex, ~/.config/opencode, ~/.copilot).
# Claude Code: junction ~/.claude/agents/workflow → agents/ của skill này (Claude quét đệ quy; junction không cần quyền admin).
# Cursor / Codex / OpenCode / Copilot: copy generated/<công cụ>/* → ~/.cursor/agents, ~/.codex/agents,
#   ~/.config/opencode/agents, ~/.copilot/agents. Hook chỉ có ở Claude Code, Cursor, Codex.
# Công cụ khác (npx skills hỗ trợ ~80 công cụ): không cần cài — dùng chế độ vai trò (sj96-work-pipeline/orchestration.md).
#   (chỉ ghi đè/xoá file có dòng "Sinh bởi agents-sync" — file agent của user được giữ).
# GUARD_HOME: HOME giả, chỉ dùng khi test.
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
if (-not (Test-Path $wp)) { [Console]::Error.WriteLine('Thiếu skill sj96-work-pipeline cạnh sj96-workflow-setup — cài đủ bộ: npx skills add sj96/agent-skills -g --all'); exit 1 }
$home_ = if ($env:GUARD_HOME) { $env:GUARD_HOME } else { $HOME }
$markP = '# Sinh bởi agents-sync'
$version = ([IO.File]::ReadAllText((Join-Path $skill 'VERSION'), $Utf8)).Trim()
$remove = $mode -eq 'uninstall'
if (-not $targets) {   # tự phát hiện công cụ đã có trên máy
    $found = @()
    foreach ($pair in @(@('claude', '.claude'), @('cursor', '.cursor'), @('codex', '.codex'), @('opencode', '.config\opencode'), @('copilot', '.copilot'))) {
        if (Test-Path -LiteralPath (Join-Path $home_ $pair[1]) -PathType Container) { $found += $pair[0] }
    }
    if (-not $found.Count) { Write-Output 'Không thấy công cụ nào (~/.claude, ~/.cursor, ~/.codex, ~/.config/opencode, ~/.copilot) — dùng --targets'; exit 0 }
    $targets = $found -join ','
}

foreach ($t in @($targets.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
    switch ($t) {
        'claude' {
            $dir = Join-Path $home_ '.claude\agents'; New-Item -ItemType Directory -Force $dir | Out-Null
            $link = Join-Path $dir 'workflow'; $target = Join-Path $skill 'agents'
            $existing = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
            $ours = $false
            if ($existing -and $existing.LinkType -eq 'Junction') {
                $cur = "$($existing.Target)".Replace('\', '/')
                # Link của bộ skill này: trỏ vào <tiền tố bất kỳ>workflow-setup/agents hoặc .claude/agents (bản cũ), hoặc đã hỏng.
                $ours = $cur.EndsWith('workflow-setup/agents') -or $cur.EndsWith('/.claude/agents') -or -not (Test-Path -LiteralPath "$($existing.Target)")
            }
            if ($remove) { if ($ours) { [IO.Directory]::Delete($link); Write-Output '[claude] removed  agents' }; continue }
            if ($ours -and ($existing.Target -contains $target)) { Write-Output '[claude] ok       agents'; continue }
            if ($ours) { [IO.Directory]::Delete($link) }
            elseif ($existing) { [Console]::Error.WriteLine("[claude] skip     agents: $link đã tồn tại và không do bộ skill này tạo"); continue }
            New-Item -ItemType Junction -Path $link -Target $target | Out-Null
            Write-Output "[claude] linked   agents → $target"
        }
        { @('cursor', 'codex', 'opencode', 'copilot') -contains $_ } {
            $from = Join-Path $skill "generated\$t"
            $dest = if ($t -eq 'opencode') { Join-Path $home_ '.config\opencode\agents' } else { Join-Path $home_ ".$t\agents" }
            New-Item -ItemType Directory -Force $dest | Out-Null
            foreach ($f in @(Get-ChildItem -LiteralPath $from -File -ErrorAction SilentlyContinue | Sort-Object Name)) {
                $d = Join-Path $dest $f.Name
                $exists = Test-Path -LiteralPath $d
                if ($exists -and -not [IO.File]::ReadAllText($d, $Utf8).Contains($markP)) { [Console]::Error.WriteLine("[$t] skip     agent $($f.Name): $d không do agents-sync sinh"); continue }
                if ($remove) { if ($exists) { Remove-Item -LiteralPath $d -Force; Write-Output "[$t] removed  agent $($f.Name)" }; continue }
                if ($exists -and [IO.File]::ReadAllText($d, $Utf8) -ceq [IO.File]::ReadAllText($f.FullName, $Utf8)) { Write-Output "[$t] ok       agent $($f.Name)"; continue }
                Copy-Item -LiteralPath $f.FullName $d -Force; Write-Output "[$t] copied   agent $($f.Name)"
            }
            # Agent đã bị bỏ khỏi bộ skill (file của mình nhưng nguồn không còn) → xoá.
            foreach ($d in @(Get-ChildItem -LiteralPath $dest -File -ErrorAction SilentlyContinue | Sort-Object Name)) {
                if (Test-Path -LiteralPath (Join-Path $from $d.Name)) { continue }
                if ([IO.File]::ReadAllText($d.FullName, $Utf8).Contains($markP)) { Remove-Item -LiteralPath $d.FullName -Force; Write-Output "[$t] removed  agent $($d.Name) (không còn trong bộ skill)" }
            }
        }
        default { [Console]::Error.WriteLine("Target '$t' không hợp lệ (claude, cursor, codex, opencode, copilot)") }
    }
}

# Hook: chỉ công cụ có cơ chế hook (Claude Code, Cursor, Codex).
$hooks = (@($targets.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { @('claude', 'cursor', 'codex') -contains $_ })) -join ','
if ($hooks) {
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $wp 'guard-acceptance.ps1') "--$mode" --targets $hooks
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'update-check.ps1') "--$mode" --targets $hooks
}
if ($remove) { Write-Output "agent-skills ${version}: đã gỡ agent + hook cho $targets" } else { Write-Output "agent-skills ${version}: đã cài agent + hook cho $targets" }
