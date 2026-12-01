# guard-acceptance.ps1 — hook chạy trước tool của Claude Code, Cursor, Codex; bản Windows PowerShell 5.1+.
# Cùng logic với guard-acceptance.sh. Sửa một bản thì sửa cả bản kia và chạy tests/conformance.sh.
#
# Chặn, trước khi tool chạy (cả công cụ sửa file lẫn lệnh shell):
#   - sửa acceptance.md đang FROZEN khi feature chưa hoàn thành (freeze.ini chưa có done_at)
#   - sửa acceptance-v<n>.md (bản cũ, đã bị thay khi bắt đầu lại workflow)
#   - sửa trực tiếp freeze.ini (chỉ pipeline-check được ghi)
#   - sửa spec/concept Gauge (.spec, .cpt) đã đóng băng cùng acceptance của feature chưa hoàn thành
#   - lệnh shell xoá/ghi đè/chép vào cả thư mục chứa các file trên, glob hoặc đường dẫn có biến có thể trỏ tới chúng
#   - JSON tool call hỏng / thiếu tool_name
# Chặn bằng exit 2 + lý do ở stderr — cả 3 client đều hiểu.
# Lệnh shell được tách theo cùng ngữ pháp với SHLEX của bản sh; đường dẫn POSIX của Git Bash (/c/..., /cygdrive/c/...,
# /mnt/c/..., /tmp) được đổi sang ổ đĩa. Hạn chế: như ghi chú đầu guard-acceptance.sh.
#
#   guard-acceptance.ps1 --client claude|cursor|codex            hook: đọc JSON tool call từ stdin
#   guard-acceptance.ps1 --install|--uninstall [--targets claude,cursor,codex]

$ErrorActionPreference = 'Stop'
$Utf8 = New-Object System.Text.UTF8Encoding $false

$ShellTools = @('bash', 'powershell', 'shell')
$PathKeys = @('file_path', 'notebook_path', 'path', 'target_file', 'filePath', 'target')
$ProtectedRx = 'acceptance(-v[0-9]+)?\.md|freeze\.ini|\.(spec|cpt)$'
$PieceRx = '[ \t\r\n"''`<>|;&(),=]+'
$ReadOnly = @('cat', 'head', 'tail', 'less', 'more', 'grep', 'egrep', 'fgrep', 'rg', 'wc', 'sha256sum', 'shasum', 'md5sum', 'file',
    'stat', 'ls', 'diff', 'type', 'echo', 'printf', 'findstr', 'get-content', 'gc', 'select-string', 'sls', 'get-filehash',
    'get-item', 'gi', 'get-childitem', 'gci', 'dir', 'test-path', 'measure-object', 'write-output', 'write-host', 'resolve-path',
    'select-object', 'for', 'foreach', 'case', 'select', 'in', 'test', '[', 'true', 'false', 'pwd', 'which', 'where')
$GitReadOnly = @('diff', 'log', 'show', 'status', 'blame', 'add', 'commit', 'grep', 'ls-files', 'rev-parse', 'cat-file')
$GitDestr = @('checkout', 'restore', 'reset', 'clean', 'rm', 'mv', 'stash', 'apply', 'am', 'cherry-pick', 'revert', 'merge', 'rebase', 'pull', 'switch')
# Đọc dữ liệu, không ghi file (sed/awk/sort/uniq xét riêng).
$Filters = @('jq', 'cut', 'tr', 'cmp', 'od', 'xxd')
$Mdl = @('markdownlint', 'markdownlint-cli', 'markdownlint-cli2')
# Ghi phá huỷ: xoá/ghi đè/chép vào — đích là thư mục thì mọi file trong đó bị ảnh hưởng.
$Destr = @('rm', 'rmdir', 'mv', 'cp', 'copy', 'xcopy', 'robocopy', 'rsync', 'unlink', 'shred', 'truncate', 'install', 'ln', 'chmod', 'chown',
    'remove-item', 'ri', 'del', 'erase', 'rd', 'move-item', 'mi', 'move', 'copy-item', 'cpi', 'rename-item', 'rni', 'ren', 'set-content',
    'sc', 'add-content', 'ac', 'out-file', 'clear-content', 'clc', 'new-item', 'ni', 'tee', 'unzip')
$CpLike = @('cp', 'copy', 'xcopy', 'robocopy', 'rsync', 'install', 'ln', 'copy-item', 'cpi')
$CodeCmd = @('python', 'python3', 'py', 'node', 'perl', 'ruby', 'php', 'awk', 'gawk', 'sed', 'deno', 'bun')
$PrefixW = @('{', '}', '!', 'then', 'do', 'else', 'elif', 'if', 'while', 'until', 'time', 'nohup', 'sudo', 'doas', 'command', 'builtin', 'exec', 'nice', '.', 'call')
$Shells = @('sh', 'bash', 'dash', 'zsh', 'ksh')
$Psh = @('powershell', 'pwsh')
$CdCmd = @('cd', 'pushd', 'chdir', 'set-location', 'sl', 'push-location')
$ShEsc = " `t`n`"'\`$``;&|<>()#*?[]{}~"

function New-OrdinalMap { New-Object System.Collections.Hashtable ([StringComparer]::Ordinal) }
function Get-Ch([string]$s, [int]$i) { if ($i -ge 0 -and $i -lt $s.Length) { [string]$s[$i] } else { '' } }
function Get-Sub([string]$s, [int]$i, [int]$len) {
    if ($i -ge $s.Length -or $len -le 0) { return '' }
    $s.Substring($i, [Math]::Min($len, $s.Length - $i))
}
function ConvertTo-Lower([string]$s) {  # chỉ chữ ASCII — giống tolower của awk dưới LC_ALL=C
    $b = $s.ToCharArray()
    for ($i = 0; $i -lt $b.Length; $i++) { $v = [int]$b[$i]; if ($v -ge 65 -and $v -le 90) { $b[$i] = [char]($v + 32) } }
    New-Object string (, $b)
}

# ---------- tách lệnh shell (cùng ngữ pháp với SHLEX của guard-acceptance.sh) ----------
function Add-LexQ([string]$Text, [string]$Fl, [int]$Orig) { [void]$script:LQ.Add(@($Text, $Fl, $Orig)) }
function Invoke-LexDrain { while ($script:LQD -lt $script:LQ.Count) { $q = $script:LQ[$script:LQD]; $script:LQD++; Invoke-Lex1 $q[0] $q[1] $q[2] } }
function Reset-Word { $script:WB = ''; $script:WI = $false; $script:WVF = $false; $script:WGF = $false; $script:WQ = $false }
function New-LexCmd {
    $c = @{ W = (New-Object System.Collections.Generic.List[string]); V = (New-Object System.Collections.Generic.List[bool]); G = (New-Object System.Collections.Generic.List[bool])
        RO = (New-Object System.Collections.Generic.List[string]); RV = (New-Object System.Collections.Generic.List[string])
        RVar = (New-Object System.Collections.Generic.List[bool]); RG = (New-Object System.Collections.Generic.List[bool])
        Grp = $script:LG; Fl = $script:LFL; Code = @{}; Idx = $script:Cmds.Count }
    [void]$script:Cmds.Add($c); $script:Cur = $c
}
function Close-Word {
    if (-not $script:WI) { return }
    $c = $script:Cur; $p = $script:PEND
    if ($p -ceq 'w' -or $p -ceq 'r' -or ($p -ceq 'dup' -and $script:WB -cnotmatch '^([0-9]+|-)$')) {
        $c.RO.Add($(if ($p -ceq 'r') { 'r' } else { 'w' })); $c.RV.Add($script:WB); $c.RVar.Add($script:WVF); $c.RG.Add($script:WGF)
    } elseif ($p -ceq 'hd' -or $p -ceq 'hd-') { [void]$script:HD.Add(@($script:WB, ($p -ceq 'hd-'))) }
    elseif ($p -ceq '') { $c.W.Add($script:WB); $c.V.Add($script:WVF); $c.G.Add($script:WGF) }
    $script:PEND = ''; Reset-Word
}
function Close-LexCmd { Close-Word; $script:PEND = ''; if ($script:Cur.W.Count -or $script:Cur.RO.Count) { New-LexCmd } }
function Find-Paren([string]$s, [int]$i, [int]$n) {  # s[i] = "(" → vị trí ")" khớp (n nếu thiếu)
    $dep = 0; $q = ''
    for ($j = $i; $j -lt $n; $j++) {
        $c = [string]$s[$j]
        if ($q) { if ($c -ceq '\' -and $q -ceq '"' -and $script:LFL -ceq 'sh') { $j++ } elseif ($c -ceq $q) { $q = '' }; continue }
        if ($c -ceq "'" -or $c -ceq '"') { $q = $c; continue }
        if ($c -ceq '\' -and $script:LFL -ceq 'sh') { $j++; continue }
        if ($c -ceq '(') { $dep++ } elseif ($c -ceq ')') { $dep--; if ($dep -eq 0) { return $j } }
    }
    $n
}
function Read-Dollar([string]$s, [int]$i, [int]$n) {  # s[i] = "$"
    $script:WI = $true; $d = Get-Ch $s ($i + 1)
    if ($d -ceq '(') { $j = Find-Paren $s ($i + 1) $n; Add-LexQ (Get-Sub $s ($i + 2) ($j - $i - 2)) $script:LFL $script:Cur.Idx; $script:WB += '$'; $script:WVF = $true; return $j + 1 }
    if ($d -ceq '{') { $j = $s.IndexOf('}', $i + 2); if ($j -lt 0) { $j = $n - 1 }; $script:WB += $s.Substring($i, $j - $i + 1); $script:WVF = $true; return $j + 1 }
    $rx = if ($script:LFL -ceq 'ps') { '^[A-Za-z0-9_:]+' } else { '^[A-Za-z0-9_]+' }
    $m = [regex]::Match((Get-Sub $s ($i + 1) 256), $rx)
    if ($m.Success) { $script:WB += '$' + $m.Value; $script:WVF = $true; return $i + 1 + $m.Length }
    if ($script:LFL -ceq 'sh' -and $d -cne '' -and '?#@*!$-'.Contains($d)) { $script:WB += '$' + $d; $script:WVF = $true; return $i + 2 }
    $script:WB += '$'; $i + 1
}
function Read-Backtick([string]$s, [int]$i, [int]$n) {  # sh: `...` = thay lệnh
    $t = New-Object System.Text.StringBuilder
    for ($j = $i + 1; $j -lt $n; $j++) {
        $c = [string]$s[$j]
        if ($c -ceq '\') { [void]$t.Append((Get-Ch $s ($j + 1))); $j++; continue }
        if ($c -ceq '`') { break }
        [void]$t.Append($c)
    }
    Add-LexQ $t.ToString() 'sh' $script:Cur.Idx; $script:WB += '$'; $script:WVF = $true; $script:WI = $true; $j + 1
}
function Invoke-Lex1([string]$s, [string]$Fl, [int]$Orig) {
    $script:NG++; $script:GOrig[$script:NG] = $Orig; $script:LFL = $Fl; $script:LG = $script:NG
    $n = $s.Length; $i = 0; $script:HD.Clear(); $script:PEND = ''
    New-LexCmd; Reset-Word
    while ($i -lt $n) {
        $c = [string]$s[$i]; $d = Get-Ch $s ($i + 1)
        if ($c -ceq ' ' -or $c -ceq "`t" -or $c -ceq "`r") { Close-Word; $i++; continue }
        if ($c -ceq "`n") {
            Close-LexCmd; $i++
            foreach ($h in @($script:HD)) {   # thân heredoc là dữ liệu, không phải lệnh
                while ($i -lt $n) {
                    $j = $s.IndexOf("`n", $i); if ($j -ge 0) { $line = $s.Substring($i, $j - $i); $i = $j + 1 } else { $line = $s.Substring($i); $i = $n }
                    $line = $line -creplace '\r$', ''; if ($h[1]) { $line = $line -creplace '^\t+', '' }
                    if ($line -ceq $h[0]) { break }
                }
            }
            $script:HD.Clear(); continue
        }
        if ($c -ceq ';') { Close-LexCmd; $i++; continue }
        if ($c -ceq '&') {
            if ($d -ceq '&') { Close-LexCmd; $i += 2; continue }
            if ($d -ceq '>') { Close-Word; $i += 2; if ((Get-Ch $s $i) -ceq '>') { $i++ }; $script:PEND = 'w'; continue }
            Close-LexCmd; $i++; continue
        }
        if ($c -ceq '|') { Close-LexCmd; $i++; if ($d -ceq '|' -or $d -ceq '&') { $i++ }; continue }
        if ($c -ceq '(' -or $c -ceq ')') { if ($script:LFL -ceq 'sh') { Close-LexCmd } else { Close-Word }; $i++; continue }
        if ($script:LFL -ceq 'ps' -and ($c -ceq '{' -or $c -ceq '}')) { Close-LexCmd; $i++; continue }
        if ($script:LFL -ceq 'ps' -and $c -ceq ',') { Close-Word; $i++; continue }
        if ($c -ceq '#' -and -not $script:WI) { $j = $s.IndexOf("`n", $i); $i = $(if ($j -ge 0) { $j } else { $n }); continue }
        if ($c -ceq '<' -and $d -ceq '#' -and $script:LFL -ceq 'ps') { $j = $s.IndexOf('#>', $i + 2); $i = $(if ($j -ge 0) { $j + 2 } else { $n }); continue }
        if ($c -ceq '<' -or $c -ceq '>') {
            if ($script:WI -and -not $script:WQ -and -not $script:WVF -and ($script:WB -cmatch '^[0-9]+$' -or ($script:LFL -ceq 'ps' -and $script:WB -ceq '*'))) { Reset-Word } else { Close-Word }
            if ($script:LFL -ceq 'sh' -and $d -ceq '(') { $j = Find-Paren $s ($i + 1) $n; Add-LexQ (Get-Sub $s ($i + 2) ($j - $i - 2)) 'sh' $script:Cur.Idx; $i = $j + 1; continue }
            if ($c -ceq '<') {
                if ((Get-Sub $s ($i + 1) 2) -ceq '<<') { $i += 3; $script:PEND = 'skip'; continue }
                if ($d -ceq '<') { $i += 2; if ((Get-Ch $s $i) -ceq '-') { $i++; $script:PEND = 'hd-' } else { $script:PEND = 'hd' }; continue }
                $i++; if ((Get-Ch $s $i) -ceq '&') { $i++; $script:PEND = 'skip' } else { $script:PEND = 'r' }
                continue
            }
            $i++; if ((Get-Ch $s $i) -ceq '>') { $i++ }; if ((Get-Ch $s $i) -ceq '|') { $i++ }
            if ((Get-Ch $s $i) -ceq '&') { $i++; $script:PEND = 'dup' } else { $script:PEND = 'w' }
            continue
        }
        if ($c -ceq "'") {
            $script:WI = $true; $script:WQ = $true
            if ($script:LFL -ceq 'sh') { $j = $s.IndexOf("'", $i + 1); if ($j -lt 0) { $j = $n }; $script:WB += (Get-Sub $s ($i + 1) ($j - $i - 1)); $i = $j + 1; continue }
            for ($i++; $i -lt $n; $i++) { $c2 = [string]$s[$i]; if ($c2 -ceq "'") { if ((Get-Ch $s ($i + 1)) -ceq "'") { $script:WB += $c2; $i++; continue }; break }; $script:WB += $c2 }
            $i++; continue
        }
        if ($c -ceq '"') {
            $script:WI = $true; $script:WQ = $true; $i++
            while ($i -lt $n) {
                $c2 = [string]$s[$i]; $d2 = Get-Ch $s ($i + 1)
                if ($c2 -ceq '"') { if ($script:LFL -ceq 'ps' -and $d2 -ceq '"') { $script:WB += $c2; $i += 2; continue }; break }
                if ($script:LFL -ceq 'sh' -and $c2 -ceq '\' -and $d2 -cne '' -and "`"\`$```n".Contains($d2)) { if ($d2 -cne "`n") { $script:WB += $d2 }; $i += 2; continue }
                if ($script:LFL -ceq 'ps' -and $c2 -ceq '`') { $script:WB += $d2; $i += 2; continue }
                if ($c2 -ceq '$') { $i = Read-Dollar $s $i $n; continue }
                if ($script:LFL -ceq 'sh' -and $c2 -ceq '`') { $i = Read-Backtick $s $i $n; continue }
                $script:WB += $c2; $i++
            }
            $i++; continue
        }
        if ($c -ceq '$') { $i = Read-Dollar $s $i $n; continue }
        if ($c -ceq '`') {
            if ($script:LFL -ceq 'sh') { $i = Read-Backtick $s $i $n; continue }
            $script:WI = $true; if ($d -cne "`n") { $script:WB += $d }; $i += 2; continue
        }
        if ($c -ceq '\' -and $script:LFL -ceq 'sh' -and $d -cne '' -and $ShEsc.Contains($d)) { if ($d -cne "`n") { $script:WB += $d; $script:WI = $true }; $i += 2; continue }
        if ($c -ceq '~' -and -not $script:WI -and $script:HomeDir -and ($d -ceq '' -or $d -ceq '/' -or $d -ceq '\' -or " `t`n;|&)".Contains($d))) { $script:WB = $script:HomeDir; $script:WI = $true; $i++; continue }
        if ($c -ceq '*' -or $c -ceq '?' -or ($c -ceq '[' -and $script:LFL -ceq 'sh')) { $script:WGF = $true }
        $script:WB += $c; $script:WI = $true; $i++
    }
    Close-LexCmd
}

# ---------- nhận diện lệnh ----------
function Get-W($c, [int]$j) { if ($j -ge 0 -and $j -lt $c.W.Count) { $c.W[$j] } else { '' } }
function Get-BName([string]$w) { ($w.ToLowerInvariant() -creplace '^.*[/\\]', '') -creplace '\.exe$', '' }
function Get-CmdWord($c) {  # vị trí tên lệnh, bỏ gán biến, sudo/env/timeout, từ khoá if/then/do...; -1 = không có
    for ($k = 0; $k -lt $c.W.Count; $k++) {
        $w = $c.W[$k]; $lw = $w.ToLowerInvariant()
        if ($c.Fl -ceq 'sh' -and $w -cmatch '^[A-Za-z_][A-Za-z0-9_]*=') { continue }
        if ($c.Fl -ceq 'ps' -and $w -cmatch '^\$[A-Za-z0-9_:]+$' -and (Get-W $c ($k + 1)) -cmatch '^[-+*/]?=$') { $k++; continue }
        if ($PrefixW -ccontains $lw) { continue }
        if ($lw -ceq 'env') { while ($k + 1 -lt $c.W.Count -and ($c.W[$k + 1] -cmatch '^-' -or $c.W[$k + 1] -cmatch '^[A-Za-z_][A-Za-z0-9_]*=')) { $k++ }; continue }
        if ($lw -ceq 'timeout') { while ($k + 1 -lt $c.W.Count -and $c.W[$k + 1] -cmatch '^-') { $k++ }; $k++; continue }
        return $k
    }
    -1
}
function Get-NpxCmd($c, [int]$k) {
    for ($j = $k + 1; $j -lt $c.W.Count; $j++) { $w = $c.W[$j]; if ($w -ceq '-p' -or $w -ceq '--package') { $j++; continue }; if ($w -cmatch '^-') { continue }; return $j }
    -1
}
# Lệnh gọi script pipeline-check/agents-sync → vị trí từ chứa script; -1 = không phải; -2 = không xác định (biến).
function Get-PcScript($c, [int]$k) {
    if ($c.V[$k]) { return -2 }
    $n = Get-BName $c.W[$k]
    if ($n -cmatch '^(pipeline-check|agents-sync)(\.(sh|ps1))?$') { return $k }
    if (-not ($Shells -ccontains $n) -and -not ($Psh -ccontains $n)) { return -1 }
    for ($j = $k + 1; $j -lt $c.W.Count; $j++) {
        $w = $c.W[$j].ToLowerInvariant()
        if ($w -cmatch '^-(executionpolicy|ep|ex|exec|configurationname|workingdirectory|wd|outputformat|inputformat|version)$') { $j++; continue }
        if ($w -cmatch '^-') {
            if (($Shells -ccontains $n) -and $w -cmatch '^-[a-z]*c[a-z]*$') { return -1 }
            if (($Psh -ccontains $n) -and $w -cmatch '^-(c|com|comm|comma|comman|command)$') { return -1 }
            continue
        }
        if ($c.V[$j]) { return -2 }
        if ((Get-BName $c.W[$j]) -cmatch '^(pipeline-check|agents-sync)\.(sh|ps1)$') { return $j } else { return -1 }
    }
    -1
}
# sh -c / bash -c '...', powershell -Command ..., cmd /c ..., eval ... → @(chuỗi lệnh bên trong, flavor) hoặc $null.
function Get-WrapCode($c, [int]$k, [string]$name) {
    if ($Shells -ccontains $name) {
        for ($j = $k + 1; $j -lt $c.W.Count; $j++) { $w = $c.W[$j]; if ($w -cnotmatch '^-') { return $null }; if ($w -cmatch '^-[A-Za-z]*c[A-Za-z]*$') { return , @((Get-W $c ($j + 1)), 'sh') } }
        return $null
    }
    if (($Psh -ccontains $name) -or $name -ceq 'cmd' -or $name -ceq 'eval') {
        for ($j = $k + 1; $j -lt $c.W.Count; $j++) {
            $w = $c.W[$j].ToLowerInvariant()
            if ($name -ceq 'eval' -or ($name -ceq 'cmd' -and ($w -ceq '/c' -or $w -ceq '/k')) -or (($Psh -ccontains $name) -and $w -cmatch '^-(c|com|comm|comma|comman|command)$')) {
                $from = if ($name -ceq 'eval') { $j } else { $j + 1 }
                $t = ($c.W.GetRange($from, $c.W.Count - $from)) -join ' '
                return , @($t, $(if ($name -ceq 'eval') { $c.Fl } else { 'ps' }))
            }
            if (($Psh -ccontains $name) -and $w -cmatch '^-(f|file)$') { return $null }
        }
    }
    $null
}
function Get-GitSub($c, [int]$k) {  # vị trí lệnh con của git, bỏ option toàn cục
    for ($j = $k + 1; $j -lt $c.W.Count; $j++) {
        $w = $c.W[$j]
        if (@('-C', '-c', '--git-dir', '--work-tree', '--namespace') -ccontains $w) { $j++; continue }
        if ($w -cmatch '^-') { continue }
        return $j
    }
    $c.W.Count
}
function Test-SedScriptW([string]$t) { $t -cmatch '(^|[;}\n \t0-9$!])[wW][ \t]+[^ \t;}\n]' -or $t -cmatch '/[gpiImMe0-9]*[wW][ \t]+[^ \t;}\n]' }
function Test-SedW($c, [int]$k) {  # sed ghi file: -i (cả -Ei, -ri, -i.bak, --in-place), lệnh w trong script
    $got = $false
    for ($j = $k + 1; $j -lt $c.W.Count; $j++) {
        $w = $c.W[$j]
        if ($w -cmatch '^--in-place') { return $true }
        if ($w -ceq '--expression' -or $w -ceq '--file') { $j++; if ($w -ceq '--expression' -and (Test-SedScriptW (Get-W $c $j))) { return $true }; $got = $true; continue }
        if ($w -cmatch '^--expression=') { if (Test-SedScriptW $w.Substring(13)) { return $true }; $got = $true; continue }
        if ($w -cmatch '^--') { continue }
        if ($w -cmatch '^-[A-Za-z]') {
            for ($m = 1; $m -lt $w.Length; $m++) {
                $ch = [string]$w[$m]
                if ($ch -ceq 'i') { return $true }
                if ($ch -ceq 'e' -or $ch -ceq 'f') { $scr = $w.Substring($m + 1); if ($scr -ceq '') { $j++; $scr = Get-W $c $j }; if ($ch -ceq 'e' -and (Test-SedScriptW $scr)) { return $true }; $got = $true; break }
                if ($ch -ceq 'l') { if ($m -eq $w.Length - 1) { $j++ }; break }
            }
            continue
        }
        if (-not $got) { $got = $true; if (Test-SedScriptW $w) { return $true } }
    }
    $false
}
function Test-AwkW($c, [int]$k) {  # awk ghi file: -i inplace, print/printf > hoặc |, system(
    for ($j = $k + 1; $j -lt $c.W.Count; $j++) {
        $w = $c.W[$j]
        if ($w.ToLowerInvariant().Contains('inplace')) { return $true }
        if (@('-F', '-v', '-f', '-i', '--include') -ccontains $w) { $j++; continue }
        if ($w -cmatch '^-') { continue }
        return ($w -cmatch '(print|printf)[^;{}]*[>|]|system[ \t]*\(')
    }
    $false
}
function Test-SortW($c, [int]$k) { for ($j = $k + 1; $j -lt $c.W.Count; $j++) { $w = $c.W[$j]; if ($w -cmatch '^--output' -or ($w -cmatch '^-[A-Za-z]*o' -and $w -cnotmatch '^--')) { return $true } }; $false }
function Test-UniqW($c, [int]$k) {  # uniq vào ra: đối số thứ hai là file ghi
    $n = 0
    for ($j = $k + 1; $j -lt $c.W.Count; $j++) { $w = $c.W[$j]; if ($w -cmatch '^-[fsw]$') { $j++; continue }; if ($w -cmatch '^-.') { continue }; $n++ }
    $n -ge 2
}
function Test-HasWord($c, [int]$k, [string]$w) { for ($j = $k + 1; $j -lt $c.W.Count; $j++) { if ($c.W[$j] -ceq $w) { return $true } }; $false }

# ---------- đường dẫn ----------
function ConvertTo-Canon([string]$Base, [string]$P) {
    $P = $P.Replace('\', '/') -creplace '::?\$[Dd][Aa][Tt][Aa]$', ''
    if ($script:Win) {
        if ($P -cmatch '^/([A-Za-z])(/|$)') { $P = $Matches[1] + ':' + $P.Substring(2) }
        elseif ($P -cmatch '^/(cygdrive|mnt)/([A-Za-z])(/|$)') { $P = $Matches[2] + ':' + $P.Substring($Matches[1].Length + 3) }
        elseif ($P -cmatch '^/tmp(/|$)') { $P = $script:TmpW + $P.Substring(4) }
        elseif ($P -cmatch '^/([^/]|$)') { $P = $script:MsysW + $P.Substring(1) }
    }
    if ($P -cnotmatch '^/' -and $P -cnotmatch '^[A-Za-z]:') { $P = $(if ($Base) { $Base } else { '.' }) + '/' + $P }
    $lead = ''
    if ($P -cmatch '^[A-Za-z]:') { $lead = $P.Substring(0, 2); $P = $P.Substring(2) } elseif ($P -cmatch '^//[^/]') { $lead = '/' }
    $o = New-Object System.Collections.Generic.List[string]
    foreach ($a in $P.Split('/')) {
        if ($script:Win -and $a -cne '.' -and $a -cne '..') { $a = $a -creplace '[. ]+$', '' }
        if ($a -ceq '' -or $a -ceq '.') { continue }
        if ($a -ceq '..') { if ($o.Count) { $o.RemoveAt($o.Count - 1) }; continue }
        $o.Add($a)
    }
    $s = $lead; foreach ($a in $o) { $s += '/' + $a }
    if (-not $o.Count) { $s = $lead + '/' }
    if ($script:Win) { ConvertTo-Lower $s } else { $s }
}
function Get-DirOf([string]$p) { if ($p -cmatch '^[A-Za-z]:/[^/]*$') { return $p.Substring(0, 3) }; if ($p -cmatch '^/[^/]*$') { return '/' }; $p -creplace '/[^/]*$', '' }
function Join-Canon([string]$d, [string]$x) { if ($d.EndsWith('/')) { $d + $x } else { $d + '/' + $x } }
function Test-IsRoot([string]$d) { $d -ceq '/' -or $d -ceq '' -or $d -cmatch '^[A-Za-z]:/$' }
function Test-Under([string]$f, [string]$d) { if ($d.EndsWith('/')) { $f.StartsWith($d, [StringComparison]::Ordinal) -and $f -cne $d } else { $f.StartsWith($d + '/', [StringComparison]::Ordinal) } }
function Get-Root([string]$D) {  # project chứa D: thư mục cha gần nhất có docs/pipeline.conf; '' = không có
    if ($script:RCache.ContainsKey($D)) { return $script:RCache[$D] }
    $p = $D; $q = ''
    while ($true) { if (Test-File (Join-Canon $p 'docs/pipeline.conf')) { $q = $p; break }; if (Test-IsRoot $p) { break }; $p = Get-DirOf $p }
    $script:RCache[$D] = $q; $q
}
function Test-File([string]$f) { try { Test-Path -LiteralPath $f -PathType Leaf } catch { $false } }
function Read-Lines([string]$f) { try { [IO.File]::ReadAllLines($f, $Utf8) } catch { @() } }
function Test-FreezeDone([string]$fz) {  # freeze.ini: [current] có done_at = <giá trị> → feature đã hoàn thành
    if (-not (Test-File $fz)) { return $false }
    $cur = $false
    foreach ($l in (Read-Lines $fz)) {
        $t = $l.Trim(' ', "`t", "`r")
        if ($t -cmatch '^\[.+\]$') { $cur = ($t.ToLowerInvariant() -ceq '[current]'); continue }
        if ($cur -and $t -cmatch '^done_at[ \t]*=[ \t]*[^ \t]') { return $true }
    }
    $false
}
function Test-AccFrozen([string]$p) {  # acceptance.md đang FROZEN và feature chưa hoàn thành
    if (-not (Test-File $p)) { return $false }
    $st = ''
    foreach ($l in (Read-Lines $p)) { $m = [regex]::Match($l, '\*\*Trạng thái:\*\*[ \t]*([A-Z]+)'); if ($m.Success) { $st = $m.Groups[1].Value; break } }
    ($st -ceq 'FROZEN') -and -not (Test-FreezeDone (Join-Canon (Get-DirOf $p) 'freeze.ini'))
}
function Add-Prot([string]$f, [string]$kind, [string]$feat, [string]$r) {
    if ($script:PSeen.ContainsKey("$f|$kind")) { return }; $script:PSeen["$f|$kind"] = 1
    [void]$script:PF.Add(@{ F = $f; K = $kind; Feat = $feat; R = $r }); if ($kind -ceq 'spec') { $script:PSpec[$f] = $feat }
}
function Import-Protected([string]$R) {  # file được bảo vệ của project R
    if (-not $R -or $script:PLoaded.ContainsKey($R)) { return }; $script:PLoaded[$R] = 1
    $base = Join-Canon $R 'docs/features'
    $lst = New-Object System.Collections.Generic.List[string]
    $dirs = @(); try { $dirs = @(Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue) } catch { }
    foreach ($d in $dirs) {
        foreach ($f in @(Get-ChildItem -LiteralPath $d.FullName -File -ErrorAction SilentlyContinue)) {
            if ($f.Name -cmatch '^(freeze\.ini|acceptance\.md|acceptance-v.*\.md)$') { $lst.Add($d.Name + '/' + $f.Name) }
        }
    }
    foreach ($x in $lst) {
        $f = ConvertTo-Canon $base $x; $fd = Get-DirOf $f; $feat = $fd -creplace '.*/', ''; $nm = ($f -creplace '.*/', '').ToLowerInvariant()
        if ($nm -ceq 'freeze.ini') {
            Add-Prot $f 'frz' $feat $R; $cur = $false; $done = $false; $specs = New-Object System.Collections.Generic.List[string]
            foreach ($l in (Read-Lines $f)) {
                $t = $l.Trim(' ', "`t", "`r")
                if ($t -cmatch '^\[.+\]$') { $cur = ($t.ToLowerInvariant() -ceq '[current]'); continue }
                if ($cur -and $t -cmatch '^done_at[ \t]*=[ \t]*[^ \t]') { $done = $true }
                if ($cur -and $t -cmatch '^spec[ \t]*=') { $specs.Add((($t -creplace '^spec[ \t]*=[ \t]*', '') -creplace '[ \t]+[0-9a-f]+$', '')) }
            }
            if (-not $done) { foreach ($s in $specs) { Add-Prot (ConvertTo-Canon $R $s) 'spec' $feat $R } }
        }
    }
    foreach ($x in $lst) {
        $f = ConvertTo-Canon $base $x; $fd = Get-DirOf $f; $feat = $fd -creplace '.*/', ''; $nm = ($f -creplace '.*/', '').ToLowerInvariant()
        if ($nm -cmatch '^acceptance-v[0-9]+\.md$') { Add-Prot $f 'old' $feat $R }
        elseif ($nm -ceq 'acceptance.md' -and (Test-AccFrozen $f)) { Add-Prot $f 'acc' $feat $R }
    }
}
function Import-Roots([string]$p, [string]$cw) { Import-Protected (Get-Root $p); Import-Protected (Get-Root $cw); Import-Protected $script:CwdRoot }
function Get-Rel($e) { $r = $e.R; $e.F.Substring($r.Length + $(if ($r.EndsWith('/')) { 0 } else { 1 })) }
function Get-KMsg([string]$kind, [string]$feat) {
    if ($kind -ceq 'spec') { return 'spec/concept Gauge đã đóng băng cùng acceptance của ' + $feat + ' (chưa hoàn thành) — cấm sửa. Sửa code/step implementation để scenario PASS; scenario sai/không thể đạt: `pipeline-check restart` rồi bắt đầu lại từ bước 1.' }
    if ($kind -ceq 'frz') { return 'freeze.ini chỉ được ghi bởi pipeline-check (freeze / restart / cleanup / verify).' }
    if ($kind -ceq 'old') { return 'acceptance cũ, đã bị thay khi bắt đầu lại workflow — chỉ lưu trữ, không được sửa. Sửa acceptance.md version hiện tại (khi còn DRAFT).' }
    'acceptance đang FROZEN và feature chưa hoàn thành — cấm sửa. Sửa output để scenario PASS. Nếu scenario sai/không thể đạt: chạy `pipeline-check restart <feature> --reason "..."` rồi bắt đầu lại workflow từ bước 1 (skill sj96-work-pipeline).'
}
function Select-Prot([scriptblock]$Test) {  # file đầu tiên theo thứ tự đường dẫn (giống bản sh) thoả điều kiện
    $best = $null
    foreach ($e in $script:PF) { if ((& $Test $e) -and ($null -eq $best -or [string]::CompareOrdinal($e.F, $best.F) -lt 0)) { $best = $e } }
    $best
}
function Add-Reason([string]$r) { if ($r -and -not $script:Reasons.Contains($r)) { [void]$script:Reasons.Add($r) } }
function Get-ProtName([string]$p) { $p = ($p.ToLowerInvariant() -creplace '::?\$data$', ''); if ($script:Win) { $p = $p -creplace '[. ]+$', '' }; $p }
function Get-ProtRef([string]$t) { $m = [regex]::Match((Get-ProtName $t), $ProtectedRx); if ($m.Success) { $t.Substring(0, $m.Index + $m.Length) } else { '' } }
function ConvertTo-GlobRx([string]$g) {
    $r = New-Object System.Text.StringBuilder
    for ($i = 0; $i -lt $g.Length; $i++) {
        $c = [string]$g[$i]
        if ($c -ceq '*') { [void]$r.Append('[^/]*') }
        elseif ($c -ceq '?') { [void]$r.Append('[^/]') }
        elseif ($c -ceq '[' -and ($j = $g.IndexOf(']', $i + 1)) -gt $i + 1) { [void]$r.Append('[' + ($g.Substring($i + 1, $j - $i - 1) -creplace '^!', '^') + ']'); $i = $j }
        elseif ('\^$.|+(){}[]'.Contains($c)) { [void]$r.Append('\' + $c) }
        else { [void]$r.Append($c) }
    }
    '^' + $r.ToString() + '$'
}
function Test-GlobMatch([string]$f, [string]$re, [bool]$anc) {  # f khớp glob; anc: hoặc một thư mục tổ tiên của f khớp
    if ([regex]::IsMatch($f, $re)) { return $true }
    if (-not $anc) { return $false }
    for ($d = Get-DirOf $f; ; $d = Get-DirOf $d) { if ([regex]::IsMatch($d, $re)) { return $true }; if (Test-IsRoot $d) { return $false } }
}
function Test-BaseMatch([string]$f, [string]$pat) { [regex]::IsMatch(($f -creplace '.*/', ''), (ConvertTo-GlobRx $pat)) }

# ---------- sự kiện ----------
function Add-EvR([string]$raw, [string]$cw) {  # tham chiếu file có tên được bảo vệ
    $abs = ConvertTo-Canon $cw $raw; $name = Get-ProtName ($abs -creplace '.*/', '')
    if ($name -cmatch '\.(spec|cpt)$') { Import-Protected (Get-Root (Get-DirOf $abs)); if ($script:PSpec.ContainsKey($abs)) { Add-Reason "${raw}: $(Get-KMsg 'spec' $script:PSpec[$abs])" }; return }
    if ($name -ceq 'freeze.ini') { Add-Reason "${raw}: $(Get-KMsg 'frz' '')"; return }
    if ($name -cmatch '^acceptance-v[0-9]+\.md$') { Add-Reason "${raw}: $(Get-KMsg 'old' '')"; return }
    if (Test-AccFrozen $abs) { Add-Reason "${raw}: $(Get-KMsg 'acc' '')" }   # không có file (acceptance.md mới, DRAFT) hoặc chưa FROZEN → cho phép
}
function Add-EvD([string]$raw, [string]$cw) {  # đích là thư mục chứa file được bảo vệ
    $abs = ConvertTo-Canon $cw $raw; Import-Roots $abs $cw
    $b = Select-Prot { param($e) Test-Under $e.F $abs }
    if ($b) { Add-Reason "${raw}: thư mục chứa $(Get-Rel $b) — $(Get-KMsg $b.K $b.Feat)" }
}
function Add-EvG([string]$raw, [string]$cw, [bool]$destr) {
    $abs = ConvertTo-Canon $cw $raw; $lit = Get-DirOf ($abs -creplace '[*?\[].*$', '')
    Import-Roots $lit $cw; $re = ConvertTo-GlobRx $abs
    $b = Select-Prot { param($e) Test-GlobMatch $e.F $re $destr }
    if ($b) { Add-Reason "${raw}: glob khớp $(Get-Rel $b) — $(Get-KMsg $b.K $b.Feat)" }
}
# Đường dẫn có biến (p = dạng phân tích, biến là $): phần tĩnh trước biến là thư mục D. Chặn khi D nằm trong thư mục chứa
# file được bảo vệ, khi phần tĩnh có thư mục và D là tổ tiên của file đó, hoặc khi tên (biến = *) khớp tên file đó.
function Add-EvV([string]$raw, [string]$cw, [string]$p) {
    $p = $p.Replace('\', '/'); $k = $p.IndexOf('$'); $pre = if ($k -ge 0) { $p.Substring(0, $k) } else { '' }; $ex = $pre.Contains('/')
    $lit = $pre -creplace '[^/]*$', ''; $D = ConvertTo-Canon $cw $(if ($lit) { $lit } else { '.' })
    $pat = ($p -creplace '.*/', '') -creplace '\$\{[^}]*\}|\$[A-Za-z0-9_:]+|\$', '*' -creplace '\*+', '*'
    if ($script:Win) { $pat = ConvertTo-Lower $pat }
    if (-not ($pat -creplace '[*.]', '')) { $pat = '' }
    Import-Roots $D $cw
    $b = Select-Prot { param($e) $fd = Get-DirOf $e.F; ($D -ceq $fd) -or (Test-Under $D $fd) -or ($ex -and (Test-Under $e.F $D)) -or ($pat -and (Test-BaseMatch $e.F $pat)) }
    if ($b) { Add-Reason "${raw}: đường dẫn không xác định (biến/xargs), có thể trỏ tới $(Get-Rel $b) — $(Get-KMsg $b.K $b.Feat)" }
}
function Add-EvN([string]$w, [string]$cw) {  # tên (có thể là glob) trong chuỗi xargs/find
    $pat = if ($script:Win) { $w.ToLowerInvariant() } else { $w }; Import-Roots $cw $cw
    $b = Select-Prot { param($e) Test-BaseMatch $e.F $pat }
    if ($b) { Add-Reason "${w}: tên khớp $(Get-Rel $b) (lệnh ghi qua xargs/find) — $(Get-KMsg $b.K $b.Feat)" }
}

# ---------- một lệnh ----------
function Get-GaClass($c, [int]$k, [string]$name) {  # 0 = chỉ đọc, 1 = ghi, 2 = ghi phá huỷ (đích là thư mục → mọi file trong đó)
    if ($ReadOnly -ccontains $name) { return 0 }
    if ($name -ceq 'git') { $sc = (Get-W $c (Get-GitSub $c $k)).ToLowerInvariant(); if ($GitReadOnly -ccontains $sc) { return 0 }; if ($GitDestr -ccontains $sc) { return 2 }; return 1 }
    if ($name -ceq 'sed') { return [int](Test-SedW $c $k) }
    if ($name -ceq 'awk' -or $name -ceq 'gawk') { return [int](Test-AwkW $c $k) }
    if ($name -ceq 'sort') { return [int](Test-SortW $c $k) }
    if ($name -ceq 'uniq') { return [int](Test-UniqW $c $k) }
    if (($Filters -ccontains $name) -or $name -ceq 'gauge') { return 0 }   # gauge: chạy/validate spec không sửa spec
    if ($Mdl -ccontains $name) { if (Test-HasWord $c $k '--fix') { return 2 }; return 0 }
    if ($name -ceq 'tar') { if ((Test-HasWord $c $k '-x') -or (Test-HasWord $c $k '--extract') -or (Get-W $c ($k + 1)) -cmatch '^-?[A-Za-wyz]*x[A-Za-z]*$') { return 2 }; return 1 }
    if ($Destr -ccontains $name) { return 2 }
    for ($j = $k + 1; $j -lt $c.W.Count; $j++) { if ($c.W[$j] -cmatch '^--(fix|write)(=|$)') { return 2 } }
    1
}
function Get-GitCwd($c, [int]$k, [string]$cw) { for ($j = $k + 1; $j -lt $c.W.Count - 1 -and $c.W[$j] -cmatch '^-'; $j++) { if ($c.W[$j] -ceq '-C') { $cw = ConvertTo-Canon $cw $c.W[$j + 1]; $j++ } }; $cw }
function Invoke-GaCd($c, [int]$k, [int]$g) {
    for ($j = $k + 1; $j -lt $c.W.Count; $j++) { if ($c.W[$j] -cnotmatch '^-.') { break } }
    if ($j -ge $c.W.Count) { if ($script:HomeDir) { $script:GCur[$g] = ConvertTo-Canon '' $script:HomeDir }; return }
    $w = $c.W[$j]; if ($c.V[$j] -or $w -ceq '-') { return }
    $script:GCur[$g] = ConvertTo-Canon $script:GCur[$g] $w
}
function Get-CpDest($c, [int]$k, [string]$name) {  # vị trí đích của lệnh chép
    $cnt = 0; $last = -1; $second = -1
    for ($j = $k + 1; $j -lt $c.W.Count; $j++) {
        $w = $c.W[$j].ToLowerInvariant()
        if ($w -ceq '-t' -or $w -ceq '--target-directory' -or $w -cmatch '^-dest(ination)?$') { return $j + 1 }
        if ($w -cmatch '^--target-directory=') { return $j }
        if ($w -cmatch '^-.') { continue }
        $cnt++; if ($cnt -eq 2) { $second = $j }
        $last = $j
    }
    if ($name -ceq 'robocopy') { $second } else { $last }
}
function Set-CodeWords($c, [int]$k, [string]$name) {  # từ là mã nguồn (script sed/awk, python -c, node -e...)
    $got = $false
    for ($j = $k + 1; $j -lt $c.W.Count; $j++) {
        $w = $c.W[$j]
        if ($name -ceq 'sed' -or $name -ceq 'awk' -or $name -ceq 'gawk') {
            if ($w -ceq '-e' -or $w -ceq '--expression') { $c.Code[$j + 1] = $true; $got = $true; $j++; continue }
            if ($w -ceq '-f' -or $w -ceq '--file') { $got = $true; $j++; continue }
            if ($w -ceq '-F' -or $w -ceq '-v') { $j++; continue }
            if ($w -cmatch '^-') { continue }
            if (-not $got) { $c.Code[$j] = $true; $got = $true }
            continue
        }
        if ($w -cmatch '^-(c|e|r|p|-eval|[A-Za-z]*e)$') { $c.Code[$j + 1] = $true; $j++ }
    }
}
function Invoke-GaArgs($c, [int]$k, [string]$name, [int]$cls, [string]$cw) {
    $dj = if ($cls -eq 2 -and ($CpLike -ccontains $name)) { Get-CpDest $c $k $name } else { -1 }
    if ($CodeCmd -ccontains $name) { Set-CodeWords $c $k $name }
    for ($j = $k + 1; $j -lt $c.W.Count; $j++) {
        $w = $c.W[$j]; $code = [bool]$c.Code[$j]
        if ($w -cmatch '^-.') { $e = $w.IndexOf('='); if ($e -lt 0) { continue }; $w = $w.Substring($e + 1) }
        elseif (-not $code -and $w -cmatch '^[A-Za-z_]+=') { $w = $w.Substring($w.IndexOf('=') + 1) }   # dd of=x
        Invoke-GaTarget $w $c.V[$j] $c.G[$j] $cw ($cls -eq 2 -and ($dj -lt 0 -or $j -eq $dj)) $code
    }
}
function Invoke-GaTarget([string]$raw, [bool]$isVar, [bool]$isGlob, [string]$cw, [bool]$destr, [bool]$code) {
    if ($raw -ceq '' -or $raw.ToLowerInvariant() -cmatch '^(/dev/(null|stdout|stderr|tty)|nul|\$null)$') { return }
    if ($isVar) { Add-EvV $raw $cw $raw; return }
    if ($isGlob) { Add-EvG $raw $cw $destr; return }
    if ($code -or $raw.Contains("`n")) { foreach ($pc in ($raw -csplit $PieceRx)) { if ($pc) { $ref = Get-ProtRef $pc; if ($ref) { Add-EvR $ref $cw } } } }
    else { $ref = Get-ProtRef $raw; if ($ref) { Add-EvR $ref $cw } }
    if ($destr) { Add-EvD $raw $cw }
}
# xargs <lệnh> / find ... -exec <lệnh> / find -delete: đích = mọi đường dẫn trong cả chuỗi lệnh
function Invoke-GaXargs($c, [int]$k, [string]$name, [string]$cw) {
    $cls = 0; $k2 = -1
    if ($name -ceq 'xargs') {
        for ($j = $k + 1; $j -lt $c.W.Count -and $c.W[$j] -cmatch '^-'; $j++) { if ($c.W[$j] -cmatch '^-[ILnPsdEa]$') { $j++ } }
        if ($j -lt $c.W.Count) { $k2 = $j }
    } else {
        for ($j = $k + 1; $j -lt $c.W.Count; $j++) {
            if ($c.W[$j] -ceq '-delete') { $cls = 2 }
            if ($c.W[$j] -cmatch '^-(exec|execdir|ok|okdir)$') { $k2 = $j + 1; break }
        }
    }
    if ($k2 -ge 0 -and $k2 -lt $c.W.Count) { $x = Get-GaClass $c $k2 (Get-BName $c.W[$k2]); if ($x -gt $cls) { $cls = $x } }
    if (-not $cls) { return }
    foreach ($cc in @($script:Cmds)) {
        for ($jj = 0; $jj -lt $cc.W.Count; $jj++) {
            $w = $cc.W[$jj]; if ($w -cmatch '^-') { continue }
            $ccw = if ($script:CwdOf.ContainsKey($cc.Idx)) { $script:CwdOf[$cc.Idx] } else { $cw }
            Invoke-XTarget $w $cc.V[$jj] $cc.G[$jj] $ccw ($cls -eq 2)
        }
    }
    Add-EvV '{}' $cw '$'   # đầu vào của xargs: thư mục làm việc trong thư mục feature/spec → chặn
}
function Invoke-XTarget([string]$w, [bool]$isVar, [bool]$isGlob, [string]$cw, [bool]$destr) {
    if ($isVar -or $w.Contains('{}')) { Add-EvV $w $cw $w.Replace('{}', '$'); return }
    if ($w -cmatch '[/\\]' -or $w -ceq '.' -or $w -ceq '..') { Invoke-GaTarget $w $false $isGlob $cw $destr $false; return }
    Add-EvN $w $cw
}
function Invoke-GaCmd($c) {
    $g = $c.Grp
    if (-not $script:GCur.ContainsKey($g)) { $o = $script:GOrig[$g]; $script:GCur[$g] = $(if ($o -ge 0) { $script:CwdOf[$o] } else { $script:Base }) }
    $cw = $script:GCur[$g]; $script:CwdOf[$c.Idx] = $cw
    for ($j = 0; $j -lt $c.RO.Count; $j++) { if ($c.RO[$j] -ceq 'w') { Invoke-GaTarget $c.RV[$j] $c.RVar[$j] $c.RG[$j] $cw $false $false } }
    $k = Get-CmdWord $c; if ($k -lt 0) { return }
    if ($c.V[$k]) { $name = ''; $cls = 1 }   # tên lệnh là biến → không xác định, coi là lệnh ghi
    else {
        $name = Get-BName $c.W[$k]
        if ($name -ceq 'npx') { $k = Get-NpxCmd $c $k; if ($k -lt 0) { return }; $name = (Get-BName $c.W[$k]) -creplace '@.*', '' }
        if ((Get-PcScript $c $k) -ge 0) { return }   # pipeline-check/agents-sync được ghi freeze.ini, acceptance
        $wr = Get-WrapCode $c $k $name
        if ($null -ne $wr) { Add-LexQ $wr[0] $wr[1] $c.Idx; Invoke-LexDrain; return }
        if ($CdCmd -ccontains $name) { Invoke-GaCd $c $k $g; return }
        if ($name -ceq 'xargs' -or $name -ceq 'find') { Invoke-GaXargs $c $k $name $cw; return }
        $cls = Get-GaClass $c $k $name
    }
    if (-not $cls) { return }
    if ($name -ceq 'git') { $cw = Get-GitCwd $c $k $cw }
    Invoke-GaArgs $c $k $name $cls $cw
}

function Invoke-Hook([string]$Client) {
    [Console]::InputEncoding = $Utf8
    $raw = [Console]::In.ReadToEnd()
    $data = $null; try { $data = $raw | ConvertFrom-Json } catch { $data = $null }
    $script:Reasons = New-Object System.Collections.ArrayList
    $tool = if ($data -and $data.tool_name -is [string]) { $data.tool_name.ToLowerInvariant() } else { '' }
    if (-not $tool) { Add-Reason 'JSON tool call không đọc được (JSON hỏng hoặc thiếu tool_name) — chặn để an toàn.' }
    else {
        $script:Win = [IO.Path]::DirectorySeparatorChar -eq '\'
        $script:TmpW = "$env:TEMP".Replace('\', '/'); $script:MsysW = "$env:SystemDrive/"; $script:HomeDir = "$HOME"
        $script:Cmds = New-Object System.Collections.ArrayList; $script:LQ = New-Object System.Collections.ArrayList; $script:LQD = 0
        $script:HD = New-Object System.Collections.ArrayList; $script:NG = 0; $script:GOrig = @{}; $script:GCur = @{}; $script:CwdOf = @{}
        $script:PF = New-Object System.Collections.ArrayList; $script:PSeen = New-OrdinalMap; $script:PSpec = New-OrdinalMap
        $script:PLoaded = New-OrdinalMap; $script:RCache = New-OrdinalMap
        $ti = if ($data.tool_input) { $data.tool_input } else { New-Object PSObject }
        $cwd = if ($data.cwd -is [string] -and $data.cwd) { $data.cwd } elseif ($ti.working_directory -is [string] -and $ti.working_directory) { $ti.working_directory } else { '.' }
        if (-not [IO.Path]::IsPathRooted($cwd) -and $cwd -cnotmatch '^/') { try { $cwd = [IO.Path]::GetFullPath($cwd) } catch { } }
        $script:Base = ConvertTo-Canon '' $cwd; $script:CwdRoot = Get-Root $script:Base
        if ($ShellTools -contains $tool) {
            $cmd = if ($ti.command -is [string]) { $ti.command } else { '' }
            Add-LexQ $cmd $(if ($tool -ceq 'powershell') { 'ps' } else { 'sh' }) -1; Invoke-LexDrain
            for ($ci = 0; $ci -lt $script:Cmds.Count; $ci++) { Invoke-GaCmd $script:Cmds[$ci] }
        } elseif ($tool -ceq 'apply_patch') {   # Codex: nội dung patch nằm trong tool_input.command
            $patch = if ($ti.command) { $ti.command } else { $ti.patch }
            if ($patch -is [array]) { $patch = $patch -join "`n" }
            foreach ($m in [regex]::Matches("$patch", '(?m)^\*\*\* (?:(?:Add|Update|Delete) File|Move to):[ \t]*(.+?)[ \t\r]*$')) { Invoke-Edit $m.Groups[1].Value $false }
        } else {
            $found = $false
            foreach ($k in $PathKeys) { $v = $ti.$k; if ($v -is [string]) { $found = $true; Invoke-Edit $v $false } }
            if (-not $found) {   # schema lạ: chuỗi ngắn một dòng
                foreach ($pr in $ti.PSObject.Properties) { $v = $pr.Value; if ($v -is [string] -and $v.Length -lt 300 -and -not $v.Contains("`n")) { Invoke-Edit $v $true } }
            }
        }
    }
    if ($script:Reasons.Count) {
        $err = [Console]::OpenStandardError()
        $bytes = $Utf8.GetBytes("BLOCKED by sj96-work-pipeline guard:`n" + ($script:Reasons -join "`n") + "`n")
        $err.Write($bytes, 0, $bytes.Length); $err.Flush()
        exit 2
    }
    if ($Client -eq 'cursor') { [Console]::Out.Write('{"permission": "allow"}') }   # Cursor coi output rỗng/sai là deny
    exit 0
}
function Invoke-Edit([string]$t, [bool]$fb) {
    $t = $t -creplace '^["'']+|["'']+$', ''
    if ($t -ceq '' -or ($fb -and $t -cmatch '[ \t"''`<>|;&()]' -and $t -cnotmatch '[/\\]')) { return }   # schema lạ: câu có dấu cách
    if ((Get-ProtName $t) -cmatch "($ProtectedRx)$") { Add-EvR $t $script:Base }
}

# ---------- cài hook vào cấu hình của từng tool ----------
# JSON cấu hình đọc/ghi bằng bộ phân tích riêng — cùng thuật toán, cùng thông báo lỗi (dòng N), cùng định dạng ghi với
# JSONCHECK/JSONWRITE của bản sh. Không dùng ConvertFrom-Json: PS 5.1 không đọc được khoá chỉ khác hoa/thường hay khoá
# rỗng (→ trước đây ghi đè file của user thành rỗng) và không báo vị trí lỗi. Object = OrderedDictionary phân biệt hoa/
# thường (giữ thứ tự khoá), mảng = ArrayList, chuỗi = string, số/true/false/null = @{ JsonRaw = <văn bản gốc> }.
# Truy cập object bằng phương thức (.Contains, .get_Count, .GetEnumerator) — thuộc tính (.Count, .Keys) bị khoá JSON cùng tên che.
$JsonRx = @{
    ws = [regex]'\G[ \t\r\n]*'; lit = [regex]'\G(?:true|false|null)'; chunk = [regex]'\G[^"\\]+'; ctl = [regex]'[\x00-\x1f]'
    num = [regex]'\G-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?'; hex = [regex]'\G[0-9A-Fa-f]{4}'
}
$OdType = [System.Collections.Specialized.OrderedDictionary]
function New-JsonObject { , (New-Object System.Collections.Specialized.OrderedDictionary ([StringComparer]::Ordinal)) }
function Get-JsonLine($St) { $St.S.Substring(0, [Math]::Min($St.P, $St.S.Length)).Split("`n").Count }
function Stop-Json($St) { throw "dòng $(Get-JsonLine $St): JSON không hợp lệ" }
function Skip-JsonWs($St) { $St.P += $JsonRx.ws.Match($St.S, $St.P).Length }
function Get-JsonChar($St) { if ($St.P -lt $St.S.Length) { [string]$St.S[$St.P] } else { '' } }

function Read-JsonString($St) {
    $St.P += 1; $sb = New-Object System.Text.StringBuilder
    while ($true) {
        $m = $JsonRx.chunk.Match($St.S, $St.P)
        if ($m.Success) {
            $c = $JsonRx.ctl.Match($m.Value)
            if ($c.Success) { $St.P += $c.Index; Stop-Json $St }
            [void]$sb.Append($m.Value); $St.P += $m.Length; continue
        }
        if ($St.P -ge $St.S.Length) { Stop-Json $St }
        if ($St.S[$St.P] -eq [char]'"') { $St.P += 1; return $sb.ToString() }
        $e = if ($St.P + 1 -lt $St.S.Length) { $St.S[$St.P + 1] } else { [char]0 }
        $i = '"\/bfnrt'.IndexOf($e)
        if ($e -ne [char]0 -and $i -ge 0) { [void]$sb.Append("`"\/`b`f`n`r`t"[$i]); $St.P += 2; continue }
        if ($e -eq [char]'u') {
            $h = $JsonRx.hex.Match($St.S, $St.P + 2)
            if ($h.Success) { [void]$sb.Append([char][Convert]::ToInt32($h.Value, 16)); $St.P += 6; continue }
        }
        Stop-Json $St
    }
}

function Read-JsonValue($St) {
    Skip-JsonWs $St
    $c = Get-JsonChar $St
    if ($c -eq '') { Stop-Json $St }
    if ($c -eq '{') {
        $St.P += 1; Skip-JsonWs $St; $o = New-JsonObject
        if ((Get-JsonChar $St) -eq '}') { $St.P += 1; return , $o }
        while ($true) {
            Skip-JsonWs $St
            if ((Get-JsonChar $St) -ne '"') { Stop-Json $St }
            $kp = $St.P; $key = Read-JsonString $St
            if ($o.Contains($key)) { $St.P = $kp; throw "dòng $(Get-JsonLine $St): khoá `"$key`" bị trùng" }
            Skip-JsonWs $St
            if ((Get-JsonChar $St) -ne ':') { Stop-Json $St }
            $St.P += 1; $v = Read-JsonValue $St; $o.Add($key, $v); Skip-JsonWs $St
            $c = Get-JsonChar $St; $St.P += 1
            if ($c -eq '}') { return , $o }
            if ($c -ne ',') { $St.P -= 1; Stop-Json $St }
        }
    }
    if ($c -eq '[') {
        $St.P += 1; Skip-JsonWs $St; $a = New-Object System.Collections.ArrayList
        if ((Get-JsonChar $St) -eq ']') { $St.P += 1; return , $a }
        while ($true) {
            $v = Read-JsonValue $St; [void]$a.Add($v); Skip-JsonWs $St
            $c = Get-JsonChar $St; $St.P += 1
            if ($c -eq ']') { return , $a }
            if ($c -ne ',') { $St.P -= 1; Stop-Json $St }
        }
    }
    if ($c -eq '"') { return (Read-JsonString $St) }
    $m = $JsonRx.lit.Match($St.S, $St.P)
    if (-not $m.Success) { $m = $JsonRx.num.Match($St.S, $St.P) }
    if ($m.Success) { $St.P += $m.Length; return [pscustomobject]@{ JsonRaw = $m.Value } }
    Stop-Json $St
}

function ConvertFrom-JsonText([string]$Text) {  # → OrderedDictionary; lỗi → throw "<lý do>"
    if (-not $Text.EndsWith("`n")) { $Text += "`n" }   # như bản sh (awk đọc theo dòng): vị trí/dòng báo lỗi giống nhau
    $st = @{ S = $Text; P = 0 }
    Skip-JsonWs $st
    if ($st.P -ge $st.S.Length) { Stop-Json $st }
    if ((Get-JsonChar $st) -ne '{') { throw 'gốc không phải object {...}' }
    $v = Read-JsonValue $st
    Skip-JsonWs $st
    if ($st.P -lt $st.S.Length) { Stop-Json $st }
    , $v
}

function Format-JsonString([string]$S) {
    '"' + [regex]::Replace($S, '[\\"\x00-\x1f]', {
            param($m)
            switch -CaseSensitive ($m.Value) {
                '\' { '\\' } '"' { '\"' } "`n" { '\n' } "`r" { '\r' } "`t" { '\t' } "`b" { '\b' } "`f" { '\f' }
                default { '\u{0:x4}' -f [int][char]$m.Value }
            }
        }) + '"'
}

function ConvertTo-JsonText($V, [int]$D = 0) {  # thụt lề 2 space, "khoá": giá trị — như JSONWRITE của bản sh
    if ($V -is [string]) { return (Format-JsonString $V) }
    $ind = '  ' * ($D + 1)
    if ($V -is $OdType) {
        if ($V.get_Count() -eq 0) { return '{}' }
        $parts = @(foreach ($en in $V.GetEnumerator()) { $ind + (Format-JsonString $en.Key) + ': ' + (ConvertTo-JsonText $en.Value ($D + 1)) })
        return "{`n" + ($parts -join ",`n") + "`n" + ('  ' * $D) + '}'
    }
    if ($V -is [System.Collections.ArrayList]) {
        if ($V.Count -eq 0) { return '[]' }
        $parts = @(foreach ($x in $V) { $ind + (ConvertTo-JsonText $x ($D + 1)) })
        return "[`n" + ($parts -join ",`n") + "`n" + ('  ' * $D) + ']'
    }
    $V.JsonRaw
}

# Lệnh hook của mình: đường dẫn tới guard-acceptance.sh|.ps1 trong <tiền tố>work-pipeline/scripts/ (mọi vị trí cài, kể cả
# tên skill cũ), hoặc guard_acceptance.py (bản python cũ). So trên lệnh đã đổi \ → /, không phân biệt hoa/thường.
$GuardRx = '(^|[/"'' ])[^/"'' ]*work-pipeline/scripts/guard-acceptance\.(sh|ps1)(["'' ]|$)|(^|[/"'' ])guard_acceptance\.py(["'' ]|$)'

function Test-OursCmd($Item, [string]$Rx) {  # $Item = object có "command" (chuỗi) khớp regex lệnh của mình?
    ($Item -is $OdType) -and $Item.Contains('command') -and ($Item['command'] -is [string]) -and ($Item['command'].Replace('\', '/') -match $Rx)
}

function Update-HookFile([string]$Label, [string]$Path, [string]$Default, [string]$Evt, $Entry, [bool]$Remove, [string]$Rx, [bool]$DropEmpty) {
    # Đổi hook của mình trong một file cấu hình JSON — như json_hook của bản sh (xem đó). $true = xong, $false = lỗi, không ghi.
    $fail = { param($msg) [Console]::Error.WriteLine("ERROR $Label ${Path}: $msg — không ghi gì; sửa file rồi chạy lại") }
    $exists = Test-Path -LiteralPath $Path -PathType Leaf
    $text = if ($exists) { [IO.File]::ReadAllText($Path, $Utf8).TrimStart([char]0xFEFF) } else { '' }
    if ($text -notmatch '[^ \t\r\n]') { if ($Remove) { return $true }; $text = $Default }
    try { $obj = ConvertFrom-JsonText $text } catch { & $fail $_.Exception.Message; return $false }
    $orig = ConvertTo-JsonText $obj
    $hooks = $null; $list = $null
    if ($obj.Contains('hooks')) {
        $hooks = $obj['hooks']
        if (-not ($hooks -is $OdType)) { & $fail '"hooks" không phải object'; return $false }
        if ($hooks.Contains($Evt)) {
            $list = $hooks[$Evt]
            if (-not ($list -is [System.Collections.ArrayList])) { & $fail "`"hooks`".`"$Evt`" không phải mảng"; return $false }
        }
    }
    # Bỏ hook của mình: phần tử có "command" của mình (Cursor) → bỏ cả phần tử; trong mảng "hooks" của phần tử
    # (Claude/Codex) → chỉ bỏ đúng hook đó, phần tử chỉ bị bỏ khi không còn hook nào khác.
    $kept = New-Object System.Collections.ArrayList; $removed = $false
    if ($null -ne $list) {
        foreach ($el in $list) {
            if (Test-OursCmd $el $Rx) { $removed = $true; continue }
            if (($el -is $OdType) -and $el.Contains('hooks') -and ($el['hooks'] -is [System.Collections.ArrayList])) {
                $inner = New-Object System.Collections.ArrayList; $n = 0
                foreach ($h in $el['hooks']) { if (Test-OursCmd $h $Rx) { $n++ } else { [void]$inner.Add($h) } }
                if ($n) { $removed = $true; if ($inner.Count -eq 0) { continue }; $el['hooks'] = $inner }
            }
            [void]$kept.Add($el)
        }
    }
    if (-not $Remove) {
        [void]$kept.Add($Entry)
        if ($null -eq $hooks) { $hooks = New-JsonObject; $obj['hooks'] = $hooks }
        $hooks[$Evt] = $kept
    }
    elseif ($removed) {
        # Gỡ: mảng event/khoá hooks rỗng vì mình gỡ → bỏ luôn.
        if ($kept.Count) { $hooks[$Evt] = $kept } else { $hooks.Remove($Evt); if ($hooks.get_Count() -eq 0) { $obj.Remove('hooks') } }
    }
    $new = ConvertTo-JsonText $obj
    if ($exists -and $new -ceq $orig) { return $true }   # không đổi gì → không ghi
    if ($Remove -and $DropEmpty) {
        # hooks.json riêng của Cursor/Codex chỉ còn khung rỗng ({} / {"version": 1}) → xoá file (như bản sh).
        $rest = @(foreach ($en in $obj.GetEnumerator()) { if ($en.Key -cne 'version' -or (($en.Value -is $OdType) -and $en.Value.get_Count()) -or (($en.Value -is [System.Collections.ArrayList]) -and $en.Value.Count)) { 1 } })
        if (-not $rest.Count) { Remove-Item -LiteralPath $Path -Force; return $true }
    }
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path))
    if ($exists) {
        try { [IO.File]::Copy($Path, "$Path.bak", $true) } catch { & $fail "không sao lưu được sang $Path.bak"; return $false }
    }
    [IO.File]::WriteAllText($Path, $new + "`n", $Utf8)
    $true
}

function Invoke-Install([string[]]$Targets, [bool]$Remove) {
    [Console]::OutputEncoding = $Utf8
    $cmd = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" --client"
    # GUARD_HOME: chỉ dùng khi test, để không đụng cấu hình thật của user.
    $home_ = if ($env:GUARD_HOME) { $env:GUARD_HOME } else { $HOME }
    $ok = $true
    foreach ($t in $Targets) {
        # if thay vì switch: 'continue' trong switch chỉ thoát switch, không sang target kế tiếp.
        if ($t -eq 'claude') {
            $path = Join-Path $home_ '.claude\settings.json'; $default = '{}'; $evt = 'PreToolUse'; $drop = $false
            $entry = '{"matcher": "Edit|Write|MultiEdit|NotebookEdit|Bash|PowerShell", "hooks": [{"type": "command", "command": ' + (Format-JsonString "$cmd claude") + '}]}'
        }
        elseif ($t -eq 'cursor') {
            $path = Join-Path $home_ '.cursor\hooks.json'; $default = '{"version": 1, "hooks": {}}'; $evt = 'preToolUse'; $drop = $true
            $entry = '{"command": ' + (Format-JsonString "$cmd cursor") + ', "matcher": "Shell|Write|Delete"}'
        }
        elseif ($t -eq 'codex') {
            $path = Join-Path $home_ '.codex\hooks.json'; $default = '{"hooks": {}}'; $evt = 'PreToolUse'; $drop = $true
            $entry = '{"matcher": "Bash|apply_patch", "hooks": [{"type": "command", "command": ' + (Format-JsonString "$cmd codex") + '}]}'
        }
        else { Write-Output "[$t] bỏ qua: target không hợp lệ"; continue }
        if (Update-HookFile "[$t]" $path $default $evt (ConvertFrom-JsonText $entry) $Remove $GuardRx $drop) {
            Write-Output "[$t] $(if ($Remove) { 'removed' } else { 'hooked' })  $path"
        }
        else { $ok = $false }
    }
    if (-not $ok) { exit 1 }
}

# ---------- main ----------
# GUARD_LIB=1: chỉ nạp hàm (update-check.ps1 dùng lại bộ đọc/ghi JSON cấu hình), không chạy main.
if ($env:GUARD_LIB) { return }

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
