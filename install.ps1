# install.ps1 — cài bộ skill từ bản clone của repo (Windows), dành cho người phát triển bộ skill.
# Người dùng thường cài qua `npx skills add sj96/agent-skills -g` rồi chạy setup của skill sj96-workflow-setup (xem README).
# Bản macOS/Linux: install.sh (cùng hành vi). Mỗi skill trong skills/ được link (junction, không cần quyền admin)
# vào thư mục skill của từng tool (repo là nguồn duy nhất); sau đó sinh lại agent cho Cursor/Codex (agents-sync) và chạy
# skills/sj96-workflow-setup/scripts/setup.ps1 để cài agent + hook. Thêm/sửa skill hoặc agent → chạy lại.
#   powershell -ExecutionPolicy Bypass -File install.ps1               # cài
#   powershell -ExecutionPolicy Bypass -File install.ps1 -Uninstall    # gỡ link + agent + hook
#   ... -Targets claude,codex                                          # chỉ một số tool
param(
    [string[]]$Targets = @("claude", "codex", "cursor"),
    [switch]$Uninstall
)

$source = Join-Path $PSScriptRoot "skills"
$oldSource = Join-Path $PSScriptRoot ".claude\skills"   # bố cục cũ (trước khi chuyển sang skills/)
$dirs = @{
    claude = Join-Path $HOME ".claude\skills"
    codex  = Join-Path $HOME ".agents\skills"
    cursor = Join-Path $HOME ".cursor\skills"
}

foreach ($t in $Targets) {
    $dest = $dirs[$t]
    if (-not $dest) { Write-Warning "Target '$t' không hợp lệ (dùng claude, codex, cursor)"; continue }
    New-Item -ItemType Directory -Force $dest | Out-Null

    # Junction hỏng trỏ vào repo này (vd: tên skill cũ trước khi có tiền tố sj96-) → gỡ.
    foreach ($old in @(Get-ChildItem $dest -Force -ErrorAction SilentlyContinue | Where-Object { $_.LinkType -eq "Junction" })) {
        $tgt = "$($old.Target)"
        if (($tgt.StartsWith($source, [StringComparison]::OrdinalIgnoreCase) -or $tgt.StartsWith($oldSource, [StringComparison]::OrdinalIgnoreCase)) -and -not (Test-Path -LiteralPath $tgt)) {
            [System.IO.Directory]::Delete($old.FullName); Write-Host "[$t] removed $($old.Name) (link hỏng, tên cũ)"
        }
    }

    foreach ($skill in Get-ChildItem $source -Directory) {
        $link = Join-Path $dest $skill.Name
        $existing = Get-Item $link -Force -ErrorAction SilentlyContinue
        $ours = $existing -and $existing.LinkType -eq "Junction" -and ($existing.Target -contains $skill.FullName)

        if ($Uninstall) {
            if ($ours) { [System.IO.Directory]::Delete($link); Write-Host "[$t] removed $($skill.Name)" }
            continue
        }
        if ($ours) { Write-Host "[$t] ok      $($skill.Name)"; continue }
        if ($existing) { Write-Warning "[$t] skip    $($skill.Name): $link đã tồn tại và không trỏ vào repo này"; continue }
        New-Item -ItemType Junction -Path $link -Target $skill.FullName | Out-Null
        Write-Host "[$t] linked  $($skill.Name)"
    }
}

# Agent + hook: sinh lại bản Cursor/Codex từ nguồn rồi giao cho setup của sj96-workflow-setup (cùng đường cài như npx).
if (-not $Uninstall) {
    $sync = Join-Path $source "sj96-work-pipeline\scripts\agents-sync.ps1"
    & powershell -NoProfile -ExecutionPolicy Bypass -File $sync --root $PSScriptRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Error "agents-sync lỗi: powershell -File $sync"; exit 1 }
}
$setup = Join-Path $source "sj96-workflow-setup\scripts\setup.ps1"
$mode = if ($Uninstall) { "--uninstall" } else { "--install" }
& powershell -NoProfile -ExecutionPolicy Bypass -File $setup $mode --targets ($Targets -join ",")
