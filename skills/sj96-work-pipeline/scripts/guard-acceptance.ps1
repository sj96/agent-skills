# guard-acceptance.ps1 — hook chạy trước tool của Claude Code, Cursor, Codex; bản Windows PowerShell 5.1+.
# Cùng logic với guard-acceptance.sh. Sửa một bản thì sửa cả bản kia và chạy tests/conformance.sh.
#
# Chặn, trước khi tool chạy (cả công cụ sửa file lẫn lệnh shell):
#   - sửa acceptance.md đang FROZEN khi feature chưa hoàn thành (freeze.ini chưa có done_at)
#   - sửa acceptance-v<n>.md (bản cũ, đã bị thay khi bắt đầu lại workflow)
#   - sửa trực tiếp freeze.ini (chỉ pipeline-check được ghi)
#   - sửa spec/concept Gauge (.spec, .cpt) đã đóng băng cùng acceptance của feature chưa hoàn thành
# Chặn bằng exit 2 + lý do ở stderr — cả 3 client đều hiểu.
#
#   guard-acceptance.ps1 --client claude|cursor|codex            hook: đọc JSON tool call từ stdin
#   guard-acceptance.ps1 --install|--uninstall [--targets claude,cursor,codex]

$ErrorActionPreference = 'Stop'
$Utf8 = New-Object System.Text.UTF8Encoding $false

$Delims = [char[]](" `t`r`n`"'``<>|;&()")
$ProtectedRx = 'acceptance(-v[0-9]+)?\.md|freeze\.ini|\.(spec|cpt)$'
$ShellTools = @('bash', 'powershell', 'shell')
$PathKeys = @('file_path', 'notebook_path', 'path', 'target_file', 'filePath', 'target')
$ReadOnly = @('cat', 'head', 'tail', 'less', 'more', 'grep', 'egrep', 'rg', 'wc', 'sha256sum', 'shasum', 'md5sum', 'file',
    'stat', 'ls', 'diff', 'type', 'echo', 'printf', 'findstr', 'get-content', 'gc', 'select-string', 'sls', 'get-filehash',
    'get-item', 'gi', 'get-childitem', 'gci', 'dir', 'test-path', 'measure-object', 'write-output', 'write-host', 'resolve-path')
$GitReadOnly = @('diff', 'log', 'show', 'status', 'blame', 'add', 'commit')
# Đọc dữ liệu, chỉ ghi file khi chạy in-place.
$Filters = @('sed', 'awk', 'gawk', 'jq', 'sort', 'uniq', 'cut', 'tr', 'cmp', 'od', 'xxd')

function Get-Ref([string]$Token) {
    # Phần đầu token tới hết tên file được bảo vệ, hoặc $null.
    $m = [regex]::Match($Token.ToLowerInvariant(), $ProtectedRx)
    if ($m.Success) { $Token.Substring(0, $m.Index + $m.Length) } else { $null }
}

function Get-FrozenSpecs([string]$Cwd) {
    # Spec/concept Gauge đang đóng băng cùng acceptance của feature chưa hoàn thành: @{ <đường dẫn đầy đủ> = <feature> }.
    $out = @{}
    try { $d = [IO.Path]::GetFullPath($Cwd) } catch { return $out }
    while ($d -and -not (Test-Path -LiteralPath (Join-Path $d 'docs\pipeline.conf') -PathType Leaf)) {
        $p = Split-Path $d -Parent; if (-not $p -or $p -eq $d) { return $out }; $d = $p
    }
    if (-not $d) { return $out }
    foreach ($fz in @(Get-ChildItem -Path (Join-Path $d 'docs\features\*\freeze.ini') -ErrorAction SilentlyContinue)) {
        $feature = Split-Path (Split-Path $fz.FullName -Parent) -Leaf
        $cur = $false; $done = $false; $specs = New-Object System.Collections.ArrayList
        foreach ($l in [IO.File]::ReadAllLines($fz.FullName, $Utf8)) {
            $t = $l.Trim()
            if ($t -match '^\[(.+)\]$') { $cur = $Matches[1] -eq 'current'; continue }
            if ($cur -and $t -match '^done_at[ \t]*=') { $done = $true }
            if ($cur -and $t -match '^spec[ \t]*=[ \t]*(.+?)[ \t]+[0-9a-f]+$') { [void]$specs.Add($Matches[1]) }
        }
        if (-not $done) { foreach ($s in $specs) { $out[[IO.Path]::GetFullPath((Join-Path $d $s))] = $feature } }
    }
    $out
}

function Get-Reason([string]$Raw, [string]$Cwd) {
    # Vì sao không được sửa đường dẫn này, hoặc $null nếu được phép.
    $Raw = $Raw.Trim('"', "'")
    $p = if ([IO.Path]::IsPathRooted($Raw)) { $Raw } else { Join-Path $Cwd $Raw }
    $name = [IO.Path]::GetFileName($p).ToLowerInvariant()
    if ($name.EndsWith('.spec') -or $name.EndsWith('.cpt')) {
        if ($null -eq $script:Frozen) { $script:Frozen = Get-FrozenSpecs $Cwd }
        $full = $p
        try { $full = [IO.Path]::GetFullPath($p) } catch { }
        if ($script:Frozen.ContainsKey($full)) {
            return "${Raw}: spec/concept Gauge đã đóng băng cùng acceptance của $($script:Frozen[$full]) (chưa hoàn thành) — cấm sửa. Sửa code/step implementation để scenario PASS; scenario sai/không thể đạt: ``pipeline-check restart`` rồi bắt đầu lại từ bước 1."
        }
        return $null
    }
    if ($name -eq 'freeze.ini') { return "${Raw}: freeze.ini chỉ được ghi bởi pipeline-check (freeze / restart / cleanup / verify)." }
    if ($name -match '^acceptance-v[0-9]+\.md$') {
        return "${Raw}: acceptance cũ, đã bị thay khi bắt đầu lại workflow — chỉ lưu trữ, không được sửa. Sửa acceptance.md version hiện tại (khi còn DRAFT)."
    }
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { return $null }   # tạo acceptance.md mới (DRAFT) là hợp lệ
    try { $text = [IO.File]::ReadAllText($p, $Utf8) } catch { return "${Raw}: không đọc được trạng thái — chặn để an toàn." }
    $m = [regex]::Match($text, '\*\*Trạng thái:\*\*[ \t]*([A-Z]+)')
    if (-not $m.Success -or $m.Groups[1].Value -cne 'FROZEN') { return $null }
    $fz = Join-Path (Split-Path $p -Parent) 'freeze.ini'
    if (Test-Path -LiteralPath $fz) {
        $inCurrent = $false
        foreach ($l in [IO.File]::ReadAllLines($fz, $Utf8)) {
            $t = $l.Trim()
            if ($t -match '^\[(.+)\]$') { $inCurrent = $Matches[1] -eq 'current'; continue }
            if ($inCurrent -and $t -match '^done_at[ \t]*=[ \t]*(.+)$') { return $null }
        }
    }
    "${Raw}: acceptance đang FROZEN và feature chưa hoàn thành — cấm sửa. Sửa output để scenario PASS. Nếu scenario sai/không thể đạt: chạy ``pipeline-check restart <feature> --reason `"...`"`` rồi bắt đầu lại workflow từ bước 1 (skill sj96-work-pipeline)."
}

function Get-ShellReasons([string]$Command, [string]$Cwd) {
    $reasons = New-Object System.Collections.ArrayList
    $segments = ($Command -replace '\|\||&&', "`n") -split '[;|\n]'
    foreach ($seg in $segments) {
        $refs = @($seg.Split($Delims, [StringSplitOptions]::RemoveEmptyEntries) | ForEach-Object { Get-Ref $_ } | Where-Object { $_ })
        if (-not $refs.Count -or $seg.Contains('pipeline-check')) { continue }
        $words = @((($seg -replace '^[ \t]*(\$[A-Za-z0-9_]+[ \t]*=[ \t]*|&[ \t]*|\.[ \t]+)?', '').Trim() -split '[ \t]+') | Where-Object { $_ })
        $first = if ($words.Count) { ($words[0].Trim('"', "'").ToLowerInvariant() -split '[/\\]')[-1] } else { '' }
        if ($first.EndsWith('.exe')) { $first = $first.Substring(0, $first.Length - 4) }
        # Tên biến PowerShell không phân biệt hoa thường: không đặt local trùng tên mảng $ReadOnly.
        $isReadOnly = ($ReadOnly -contains $first) -or
            ($first -eq 'git' -and $words.Count -gt 1 -and $GitReadOnly -ccontains $words[1]) -or
            ($Filters -contains $first -and $seg -notmatch '[ \t]-(i|-in-place)([^A-Za-z0-9_]|$)|inplace') -or
            $first -eq 'gauge' -or ($first -eq 'npx' -and $words.Count -gt 1 -and $words[1] -eq 'gauge')   # chạy/validate spec không sửa spec
        # Ghi qua redirect (> hoặc >>) vào file được bảo vệ thì luôn là ghi, dù lệnh chỉ đọc.
        $redirect = $false
        for ($k = $seg.IndexOf('>'); $k -ge 0; $k = $seg.IndexOf('>', $k + 1)) {
            $rest = $seg.Substring($k + 1).TrimStart('>').TrimStart(' ', "`t").TrimStart('"', "'")
            $tok = $rest.Split($Delims)[0]
            if ($tok -and (Get-Ref $tok)) { $redirect = $true }
        }
        if ($isReadOnly -and -not $redirect) { continue }
        foreach ($r in $refs) { $why = Get-Reason $r $Cwd; if ($why) { [void]$reasons.Add($why) } }
    }
    , $reasons
}

function Get-EditTargets([string]$Tool, $ToolInput) {
    if ($Tool -eq 'apply_patch') {   # Codex: nội dung patch nằm trong tool_input.command
        $patch = if ($ToolInput.command) { $ToolInput.command } else { $ToolInput.patch }
        if ($patch -is [array]) { $patch = $patch -join "`n" }
        return , @([regex]::Matches("$patch", '(?m)^\*\*\* (?:(?:Add|Update|Delete) File|Move to):[ \t]*(.+?)[ \t]*\r?$') | ForEach-Object { $_.Groups[1].Value })
    }
    $found = @(foreach ($k in $PathKeys) { $v = $ToolInput.$k; if ($v -is [string]) { $v } })
    if ($found.Count) { return , $found }
    # Schema lạ: chỉ chuỗi ngắn một dòng mới có thể là đường dẫn.
    , @($ToolInput.PSObject.Properties | ForEach-Object { $_.Value } | Where-Object { $_ -is [string] -and $_.Length -lt 300 -and -not $_.Contains("`n") })
}

function Invoke-Hook([string]$Client) {
    [Console]::InputEncoding = $Utf8
    $raw = [Console]::In.ReadToEnd()
    try { $data = $raw | ConvertFrom-Json } catch { $data = $null }
    $tool = "$($data.tool_name)"
    $ti = if ($data.tool_input) { $data.tool_input } else { New-Object PSObject }
    $cwd = if ($data.cwd) { $data.cwd } elseif ($ti.working_directory) { $ti.working_directory } else { '.' }
    if ($ShellTools -contains $tool.ToLowerInvariant()) { $reasons = Get-ShellReasons "$($ti.command)" $cwd }
    else {
        $reasons = New-Object System.Collections.ArrayList
        foreach ($t in (Get-EditTargets $tool $ti)) {
            $s = $t.Trim('"', "'")
            if ($s.IndexOfAny($Delims) -lt 0 -and $s.ToLowerInvariant() -match "($ProtectedRx)$") {
                $why = Get-Reason $s $cwd; if ($why) { [void]$reasons.Add($why) }
            }
        }
    }
    if ($reasons.Count) {
        $err = [Console]::OpenStandardError()
        $bytes = $Utf8.GetBytes("BLOCKED by sj96-work-pipeline guard:`n" + (($reasons | Select-Object -Unique) -join "`n") + "`n")
        $err.Write($bytes, 0, $bytes.Length); $err.Flush()
        exit 2
    }
    if ($Client -eq 'cursor') { [Console]::Out.Write('{"permission": "allow"}') }   # Cursor coi output rỗng/sai là deny
    exit 0
}

# ---------- cài hook vào cấu hình của từng tool ----------

function Test-Ours($Entry) { $j = $Entry | ConvertTo-Json -Depth 20 -Compress; $j -match 'guard-acceptance|guard_acceptance' }

function Get-Prop($Obj, [string]$Name, $Default) {
    if (-not ($Obj.PSObject.Properties.Name -contains $Name)) { $Obj | Add-Member -NotePropertyName $Name -NotePropertyValue $Default }
    $Obj.$Name
}

function Save-Json([string]$Path, $Obj) {
    New-Item -ItemType Directory -Force (Split-Path $Path -Parent) | Out-Null
    if ((Test-Path -LiteralPath $Path) -and -not (Test-Path -LiteralPath "$Path.bak")) { Copy-Item -LiteralPath $Path "$Path.bak" }
    [IO.File]::WriteAllText($Path, ($Obj | ConvertTo-Json -Depth 20) + "`n", $Utf8)
}

function Invoke-Install([string[]]$Targets, [bool]$Remove) {
    $cmd = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" --client"
    # GUARD_HOME: chỉ dùng khi test, để không đụng cấu hình thật của user.
    $home_ = if ($env:GUARD_HOME) { $env:GUARD_HOME } else { $HOME }
    foreach ($t in $Targets) {
        switch ($t) {
            'claude' {
                $path = Join-Path $home_ '.claude\settings.json'; $default = '{}'; $evt = 'PreToolUse'
                $entry = [pscustomobject][ordered]@{ matcher = 'Edit|Write|MultiEdit|NotebookEdit|Bash|PowerShell'; hooks = @([pscustomobject][ordered]@{ type = 'command'; command = "$cmd claude" }) }
            }
            'cursor' {
                $path = Join-Path $home_ '.cursor\hooks.json'; $default = '{"version": 1, "hooks": {}}'; $evt = 'preToolUse'
                $entry = [pscustomobject][ordered]@{ command = "$cmd cursor"; matcher = 'Shell|Write|Delete' }
            }
            'codex' {
                $path = Join-Path $home_ '.codex\hooks.json'; $default = '{"hooks": {}}'; $evt = 'PreToolUse'
                $entry = [pscustomobject][ordered]@{ matcher = 'Bash|apply_patch'; hooks = @([pscustomobject][ordered]@{ type = 'command'; command = "$cmd codex" }) }
            }
            default { Write-Output "[$t] bỏ qua: target không hợp lệ"; $path = $null }
        }
        if (-not $path) { continue }   # 'continue' trong switch chỉ thoát switch, nên kiểm ở đây
        $obj = if (Test-Path -LiteralPath $path) { [IO.File]::ReadAllText($path, $Utf8) | ConvertFrom-Json } else { $default | ConvertFrom-Json }
        $hooks = Get-Prop $obj 'hooks' (New-Object PSObject)
        $list = @(Get-Prop $hooks $evt @() | Where-Object { -not (Test-Ours $_) })
        if (-not $Remove) { $list += $entry }
        $hooks.$evt = [object[]]$list
        Save-Json $path $obj
        Write-Output "[$t] $(if ($Remove) { 'removed' } else { 'hooked' })  $path"
    }
}

# ---------- main ----------

$opts = @{}
for ($i = 0; $i -lt $args.Count; $i++) {
    $a = "$($args[$i])"
    if ($a -eq '--install' -or $a -eq '--uninstall') { $opts['mode'] = $a.Substring(2) }
    elseif ($a.StartsWith('--') -and $i + 1 -lt $args.Count) { $opts[$a.Substring(2)] = "$($args[$i + 1])"; $i++ }
}
if ($opts['mode']) {
    $targets = if ($opts['targets']) { $opts['targets'] } else { 'claude,cursor,codex' }
    Invoke-Install @($targets.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ }) ($opts['mode'] -eq 'uninstall')
}
elseif ($opts['client']) { Invoke-Hook $opts['client'] }
else { Write-Output 'Dùng: guard-acceptance.ps1 --client claude|cursor|codex | --install | --uninstall [--targets ...]'; exit 2 }
