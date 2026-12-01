# install.ps1 — cài bộ skill từ bản clone của repo (Windows), dành cho người phát triển bộ skill.
# Người dùng thường cài qua `npx skills add sj96/agent-skills -g` rồi chạy setup của skill sj96-workflow-setup (xem README).
# Bản macOS/Linux: install.sh (cùng hành vi). Mỗi skill trong skills/ được link (junction, không cần quyền admin)
# vào thư mục skill của từng tool (repo là nguồn duy nhất); sau đó sinh lại agent cho Cursor/Codex (agents-sync) và chạy
# skills/sj96-workflow-setup/scripts/setup.ps1 để cài agent + hook. Thêm/sửa skill hoặc agent → chạy lại.
#   powershell -ExecutionPolicy Bypass -File install.ps1               # cài
#   powershell -ExecutionPolicy Bypass -File install.ps1 -Uninstall    # gỡ link + agent + hook
#   ... -Targets claude,codex                                          # chỉ một số tool
# GUARD_HOME: HOME giả, chỉ dùng khi test. Mọi đường dẫn biến dùng -LiteralPath (đường dẫn có [ ] không bị hiểu là wildcard).
param(
    [string[]]$Targets = @("claude", "codex", "cursor"),
    [switch]$Uninstall
)
$Utf8 = New-Object System.Text.UTF8Encoding $false
[Console]::OutputEncoding = $Utf8

# Qua -File, "-Targets claude,codex" đến dưới dạng MỘT chuỗi "claude,codex" → tách theo dấu phẩy, trim, bỏ rỗng/trùng.
# Target không hợp lệ → dừng trước khi làm gì.
$Targets = @($Targets | ForEach-Object { "$_".Split(',') } | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Select-Object -Unique)
$bad = @($Targets | Where-Object { @('claude', 'codex', 'cursor') -cnotcontains $_ })
if ($bad.Count) { [Console]::Error.WriteLine("Target '$($bad -join ',')' không hợp lệ (dùng claude, codex, cursor)"); exit 1 }
if (-not $Targets.Count) { [Console]::Error.WriteLine('Thiếu target (dùng claude, codex, cursor)'); exit 1 }

$source = Join-Path $PSScriptRoot "skills"
$oldSource = Join-Path $PSScriptRoot ".claude\skills"   # bố cục cũ (trước khi chuyển sang skills/)
$home_ = if ($env:GUARD_HOME) { $env:GUARD_HOME } else { $HOME }
$dirs = @{
    claude = Join-Path $home_ ".claude\skills"
    codex  = Join-Path $home_ ".agents\skills"
    cursor = Join-Path $home_ ".cursor\skills"
}

foreach ($t in $Targets) {
    $dest = $dirs[$t]
    [void][IO.Directory]::CreateDirectory($dest)

    # Junction hỏng trỏ vào repo này (vd: tên skill cũ trước khi có tiền tố sj96-) → gỡ.
    foreach ($old in @(Get-ChildItem -LiteralPath $dest -Force -ErrorAction SilentlyContinue | Where-Object { $_.LinkType -eq "Junction" })) {
        $tgt = "$($old.Target)"
        if (($tgt.StartsWith($source, [StringComparison]::OrdinalIgnoreCase) -or $tgt.StartsWith($oldSource, [StringComparison]::OrdinalIgnoreCase)) -and -not (Test-Path -LiteralPath $tgt)) {
            [System.IO.Directory]::Delete($old.FullName); Write-Host "[$t] removed $($old.Name) (link hỏng, tên cũ)"
        }
    }

    foreach ($skill in @(Get-ChildItem -LiteralPath $source -Directory)) {
        $link = Join-Path $dest $skill.Name
        $existing = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
        $ours = $existing -and $existing.LinkType -eq "Junction" -and ($existing.Target -contains $skill.FullName)

        if ($Uninstall) {
            if ($ours) { [System.IO.Directory]::Delete($link); Write-Host "[$t] removed $($skill.Name)" }
            continue
        }
        if ($ours) { Write-Host "[$t] ok      $($skill.Name)"; continue }
        if ($existing) { Write-Warning "[$t] skip    $($skill.Name): $link đã tồn tại và không trỏ vào repo này"; continue }
        # New-Item -ItemType Junction hiểu -Target có [ ] là wildcard → dùng mklink /J (nhận đường dẫn nguyên văn).
        $null = & $env:ComSpec /c mklink /J "$link" "$($skill.FullName)" 2>&1
        if ($LASTEXITCODE -ne 0) { [Console]::Error.WriteLine("ERROR [$t] không tạo được junction $link"); exit 1 }
        Write-Host "[$t] linked  $($skill.Name)"
    }
}

# Agent + hook: sinh lại bản Cursor/Codex từ nguồn rồi giao cho setup của sj96-workflow-setup (cùng đường cài như npx).
# agents-sync lỗi → in nguyên output (các dòng ERROR) rồi dừng; thành công thì không in (danh sách WRITE dài).
if (-not $Uninstall) {
    $sync = Join-Path $source "sj96-work-pipeline\scripts\agents-sync.ps1"
    $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $sync --root $PSScriptRoot 2>&1
    if ($LASTEXITCODE -ne 0) { $out | ForEach-Object { Write-Output "$_" }; [Console]::Error.WriteLine("agents-sync lỗi: powershell -File $sync"); exit 1 }
}
$setup = Join-Path $source "sj96-workflow-setup\scripts\setup.ps1"
$mode = if ($Uninstall) { "--uninstall" } else { "--install" }
& powershell -NoProfile -ExecutionPolicy Bypass -File $setup $mode --targets ($Targets -join ",")
exit $LASTEXITCODE
