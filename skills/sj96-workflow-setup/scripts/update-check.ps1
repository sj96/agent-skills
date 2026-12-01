# update-check.ps1 — báo khi bộ skill có bản mới; chạy bởi hook đầu phiên (SessionStart) của Claude Code và Codex.
# Bản macOS/Linux: update-check.sh (cùng logic, cùng output). Không tự cập nhật — chỉ in thông báo để agent báo user.
# Gọi mạng tối đa 1 lần/ngày (cache), timeout 3 giây; lỗi mạng, phiên bản lạ → im lặng. Luôn exit 0.
#   powershell -ExecutionPolicy Bypass -File update-check.ps1 [--force]
#   powershell -ExecutionPolicy Bypass -File update-check.ps1 --install|--uninstall [--targets claude,codex]
# Tắt: AGENT_SKILLS_NO_UPDATE_CHECK=1. Dùng khi test: AGENT_SKILLS_VERSION_URL (URL hoặc đường dẫn file),
# AGENT_SKILLS_CACHE (thư mục cache), GUARD_HOME (HOME giả khi đăng ký hook).
$Utf8 = New-Object System.Text.UTF8Encoding $false
[Console]::OutputEncoding = $Utf8
$skill = Split-Path $PSScriptRoot -Parent
$mode = 'check'; $force = $false; $targets = 'claude,codex'
for ($i = 0; $i -lt $args.Count; $i++) {
    switch ("$($args[$i])") {
        '--force' { $force = $true }
        '--install' { $mode = 'install' }
        '--uninstall' { $mode = 'uninstall' }
        '--targets' { $i++; $targets = "$($args[$i])" }
    }
}

function Get-Conf([string]$Key) {
    $p = Join-Path $skill 'source.conf'
    if (-not (Test-Path -LiteralPath $p)) { return '' }
    foreach ($l in [IO.File]::ReadAllLines($p, $Utf8)) {
        if ($l -match '^[ \t]*#') { continue }
        $k = $l.IndexOf('='); if ($k -lt 0) { continue }
        if ($l.Substring(0, $k).Trim() -ceq $Key) { return $l.Substring($k + 1).Trim() }
    }
    ''
}

function Test-Semver([string]$V) { $V -match '^[0-9]+\.[0-9]+\.[0-9]+$' }

function Test-Newer([string]$A, [string]$B) {
    $x = $A.Split('.'); $y = $B.Split('.')
    for ($i = 0; $i -lt 3; $i++) { if ([int]$x[$i] -gt [int]$y[$i]) { return $true }; if ([int]$x[$i] -lt [int]$y[$i]) { return $false } }
    $false
}

function Invoke-Check {
    if ($env:AGENT_SKILLS_NO_UPDATE_CHECK) { return }
    $vf = Join-Path $skill 'VERSION'
    if (-not (Test-Path -LiteralPath $vf)) { return }
    $local = ([IO.File]::ReadAllText($vf, $Utf8) -replace '[ \r\n]', '')
    if (-not (Test-Semver $local)) { return }
    $repo = Get-Conf 'repo'; $branch = Get-Conf 'branch'; if (-not $branch) { $branch = 'main' }
    $url = if ($env:AGENT_SKILLS_VERSION_URL) { $env:AGENT_SKILLS_VERSION_URL } else { "https://raw.githubusercontent.com/$repo/$branch/skills/sj96-workflow-setup/VERSION" }
    $cacheDir = if ($env:AGENT_SKILLS_CACHE) { $env:AGENT_SKILLS_CACHE } else { Join-Path $HOME '.cache\agent-skills' }
    $cache = Join-Path $cacheDir 'update-check'
    $today = (Get-Date).ToString('yyyy-MM-dd'); $remote = ''
    if (-not $force -and (Test-Path -LiteralPath $cache)) {
        $parts = ([IO.File]::ReadAllText($cache, $Utf8).Trim()) -split '[ \t]+'
        if ($parts[0] -ceq $today) { $remote = if ($parts.Count -gt 1 -and $parts[1]) { $parts[1] } else { '-' } }
    }
    if (-not $remote) {
        try {
            if ($url -match '^https?://') { $text = (Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 3).Content }
            else { $text = [IO.File]::ReadAllText(($url -replace '^file://', ''), $Utf8) }
            if ($text -is [byte[]]) { $text = $Utf8.GetString($text) }
            $remote = (("$text" -split "`n")[0]) -replace '[ \r\n]', ''
        } catch { $remote = '' }
        if (-not (Test-Semver $remote)) { $remote = '-' }
        try { New-Item -ItemType Directory -Force $cacheDir | Out-Null; [IO.File]::WriteAllText($cache, "$today $remote`n", $Utf8) } catch { }
    }
    if ($remote -eq '-' -or -not (Test-Newer $remote $local)) { return }
    Write-Output "[agent-skills] Có bản mới $remote (đang dùng $local). Báo user và đề nghị cập nhật:"
    Write-Output "- cài qua npx: ``npx skills update``, rồi chạy setup của skill sj96-workflow-setup (cập nhật agent + hook);"
    Write-Output "- bản clone: ``git pull`` trong thư mục repo, rồi chạy install.ps1 / install.sh."
    Write-Output "Thay đổi: https://github.com/$repo/blob/$branch/CHANGELOG.md"
}

# Lệnh hook của mình: đường dẫn tới update-check.sh|.ps1 trong <tiền tố>workflow-setup/scripts/ (không theo chuỗi con).
$UcRx = '(^|[/"'' ])[^/"'' ]*workflow-setup/scripts/update-check\.(sh|ps1)(["'' ]|$)'

function Invoke-Install([bool]$Remove) {
    # Dùng lại bộ đọc/ghi JSON cấu hình của guard-acceptance.ps1 (skill sj96-work-pipeline): JSON không hợp lệ → không ghi,
    # ERROR, exit 1; chỉ đụng đúng hook của mình; .bak trước mỗi lần ghi. Nạp trong hàm này để không ảnh hưởng phần check.
    $lib = Join-Path (Split-Path $skill -Parent) 'sj96-work-pipeline\scripts\guard-acceptance.ps1'
    if (-not (Test-Path -LiteralPath $lib -PathType Leaf)) { [Console]::Error.WriteLine('Thiếu skill sj96-work-pipeline cạnh sj96-workflow-setup — cài đủ bộ skill'); exit 1 }
    $env:GUARD_LIB = '1'; . $lib; Remove-Item Env:GUARD_LIB
    [Console]::OutputEncoding = $Utf8
    $cmd = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    $home_ = if ($env:GUARD_HOME) { $env:GUARD_HOME } else { $HOME }
    $ok = $true
    foreach ($t in @($targets.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
        # if thay vì switch: 'continue' trong switch chỉ thoát switch, không sang target kế tiếp.
        if ($t -eq 'claude') { $path = Join-Path $home_ '.claude\settings.json'; $default = '{}'; $drop = $false }
        elseif ($t -eq 'codex') { $path = Join-Path $home_ '.codex\hooks.json'; $default = '{"hooks": {}}'; $drop = $true }
        elseif ($t -eq 'cursor') { Write-Output '[cursor] bỏ qua: Cursor không có hook đầu phiên — kiểm bản mới bằng `npx skills check`'; continue }
        else { Write-Output "[$t] bỏ qua: target không hợp lệ"; continue }
        $entry = ConvertFrom-JsonText ('{"matcher": "startup", "hooks": [{"type": "command", "command": ' + (Format-JsonString $cmd) + '}]}')
        if (Update-HookFile "[$t]" $path $default 'SessionStart' $entry $Remove $UcRx $drop) {
            if ($Remove) { Write-Output "[$t] removed  update-check  $path" } else { Write-Output "[$t] hooked   update-check  $path" }
        }
        else { $ok = $false }
    }
    if (-not $ok) { exit 1 }
}

if ($mode -eq 'check') { Invoke-Check } else { Invoke-Install ($mode -eq 'uninstall') }
exit 0
