# agents-sync.ps1 — sinh agent cho Cursor và Codex từ nguồn duy nhất (định dạng Claude Code) trong skill sj96-workflow-setup.
# Bản macOS/Linux: agents-sync.sh (cùng logic, cùng output từng byte). Đường dẫn dưới đây tính từ skills/sj96-workflow-setup/:
#   agents/<tên>.md  → generated/cursor/<tên>.md   (model theo tầng)
#                    → generated/codex/<tên>.toml  (developer_instructions = thân file)
#   setup.sh/.ps1 của sj96-workflow-setup cài các file này vào ~/.claude/agents, ~/.cursor/agents, ~/.codex/agents.
#   Mục "## Phạm vi" cuối thân mỗi agent (giữa <!-- scope:begin --> và <!-- scope:end -->) sinh từ
#   skills/sj96-work-pipeline/scope.conf và ghi lại vào chính file nguồn; frontmatter phải có hook guard-scope.
#   Mục "## Output theo vai" ngay trước đó (giữa <!-- flow:begin --> và <!-- flow:end -->) sinh từ
#   skills/sj96-work-pipeline/flow.conf: các dòng bước có người làm = agent; agent không có dòng → không có mục.
# Model theo tầng lấy từ agents/models.conf. File sinh ra có dòng "Sinh bởi agents-sync" — không sửa tay.
# description của bản sinh luôn ghi trong nháy kép (escape \ và ") — YAML (cursor/opencode/copilot) lẫn TOML (codex).
# Mọi đường dẫn biến dùng -LiteralPath / [IO.*] (đường dẫn repo có [ ] không bị hiểu là wildcard).
#   powershell -ExecutionPolicy Bypass -File agents-sync.ps1 [--root <repo>]            # sinh/cập nhật, xoá file mồ côi
#   powershell -ExecutionPolicy Bypass -File agents-sync.ps1 [--root <repo>] --check    # chỉ so, exit 1 nếu lệch
$root = ""; $check = $false
for ($i = 0; $i -lt $args.Count; $i++) {
    switch ($args[$i]) {
        "--root" { $i++; $root = $args[$i] }
        "--check" { $check = $true }
        default { [Console]::Error.WriteLine("Tham số không hợp lệ: $($args[$i])"); exit 2 }
    }
}
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false
if (-not $root) { $root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\..\..")) }
$SrcRel = "skills/sj96-workflow-setup/agents"; $CurRel = "skills/sj96-workflow-setup/generated/cursor"; $CdxRel = "skills/sj96-workflow-setup/generated/codex"
$OcRel = "skills/sj96-workflow-setup/generated/opencode"; $CpRel = "skills/sj96-workflow-setup/generated/copilot"
$src = Join-Path $root $SrcRel
$conf = Join-Path $src "models.conf"
$MarkP = "# Sinh bởi agents-sync"   # mọi file do agents-sync sinh (kể cả bản cũ) mở đầu bằng chuỗi này
$Mark = "$MarkP từ sj96-workflow-setup/agents"
$Utf8 = New-Object System.Text.UTF8Encoding $false
$script:errors = 0; $diffs = 0

function Err($msg) { Write-Output "ERROR $msg"; $script:errors++ }

function Read-Lines($path) {
    $text = [System.IO.File]::ReadAllText($path, $Utf8) -replace "`r", ""
    if ($text.EndsWith("`n")) { $text = $text.Substring(0, $text.Length - 1) }
    if ($text -eq "") { return , @() }
    return , $text.Split("`n")
}

$confMap = @{}
if (Test-Path -LiteralPath $conf) {
    foreach ($l in (Read-Lines $conf)) {
        if ($l -match '^[ \t]*#') { continue }
        $i = $l.IndexOf("=")
        if ($i -lt 0) { continue }
        $k = $l.Substring(0, $i).Trim(" `t")
        if (-not $confMap.ContainsKey($k)) { $confMap[$k] = $l.Substring($i + 1).Trim(" `t") }
    }
}
function ConfVal($k) { if ($confMap.ContainsKey($k)) { return $confMap[$k] } return "" }

function Get-Front($lines) {  # → @{ fm = dòng frontmatter; body = dòng thân }
    $fm = @(); $body = @(); $state = 0
    for ($n = 0; $n -lt $lines.Count; $n++) {
        $l = $lines[$n]
        if ($n -eq 0) { if ($l -ne "---") { break }; $state = 1; continue }
        if ($state -eq 1) { if ($l -eq "---") { $state = 2; continue }; $fm += $l } else { $body += $l }
    }
    $a = 0; while ($a -lt $body.Count -and $body[$a] -match '^[ \t]*$') { $a++ }
    $b = $body.Count - 1; while ($b -ge $a -and $body[$b] -match '^[ \t]*$') { $b-- }
    $trim = if ($b -ge $a) { @($body[$a..$b]) } else { @() }
    return @{ fm = $fm; body = $trim }
}

function FmVal($fm, $k) {  # dòng nối thụt lề ngay sau (plain scalar nhiều dòng của YAML) gộp bằng một khoảng trắng, như bản sh
    $v = $null
    foreach ($l in $fm) {
        if ($null -ne $v) {
            if ($l -match '^[ \t]*$') { continue }
            if ($l -notmatch '^[ \t]') { break }
            $s = $l.Trim(" `t"); $v = if ($v -eq "") { $s } else { "$v $s" }; continue
        }
        if ($l.StartsWith("$k`:", [StringComparison]::Ordinal)) { $v = $l.Substring($k.Length + 1).Trim(" `t") }
    }
    if ($null -eq $v) { return "" }
    return $v
}

function FmSkills($fm) {
    $on = $false; $out = @()
    foreach ($l in $fm) {
        if ($l -match '^[A-Za-z]') { $on = $l -match '^skills:[ \t]*$'; continue }
        if ($on -and $l -match '^[ \t]+-[ \t]+') { $out += ($l -replace '^[ \t]+-[ \t]+', '' -replace '[ \t]+$', '') }
    }
    return , $out
}

function Merge-FmHook($fm, $agent) {
    $hookInc = Join-Path $src "_guard-scope-hook.inc"
    if (-not (Test-Path -LiteralPath $hookInc)) { Err "thiếu $SrcRel/_guard-scope-hook.inc"; return , $fm }
    $out = @(); $skip = $false
    foreach ($l in $fm) {
        if ($l -match '^disallowedTools:' -or $l -match '^hooks:') { $skip = $true; continue }
        if ($skip -and $l -match '^  ') { continue }
        if ($skip -and $l -match '^[^ \t]') { $skip = $false }
        if (-not $skip) { $out += $l }
    }
    $hook = ([IO.File]::ReadAllText($hookInc, $Utf8) -replace "`r", "" -replace '__AGENT__', $agent).TrimEnd()
    foreach ($hl in $hook.Split("`n")) { $out += $hl }
    return , $out
}

$scope = Join-Path $root "skills\sj96-work-pipeline\scope.conf"
$scopeMap = @{}; $zones = @{ code = 1 }
if (Test-Path -LiteralPath $scope) {
    foreach ($l in (Read-Lines $scope)) {
        $t = $l.Trim(" `t")
        if ($t -eq "" -or $t.StartsWith("#")) { continue }
        $k = $t.IndexOf("="); if ($k -lt 1) { continue }
        $key = $t.Substring(0, $k).Trim(" `t"); $scopeMap[$key] = $t.Substring($k + 1).Trim(" `t")
        if ($key.StartsWith("zone.")) { $zones[$key.Substring(5)] = 1 }
    }
}

function Get-ScopeBlock($a) {  # → @{ errs = lỗi; lines = dòng mục Phạm vi }
    $errs = @()
    if (-not $scopeMap.ContainsKey("agent.$a.read") -or -not $scopeMap.ContainsKey("agent.$a.write")) {
        return @{ errs = @("thiếu agent.$a.read / agent.$a.write trong scope.conf"); lines = @() }
    }
    $lists = @{}
    foreach ($kind in @("read", "write")) {
        $items = @()
        foreach ($x in $scopeMap["agent.$a.$kind"].Split(",")) {
            $z = $x.Trim(" `t"); if ($z -eq "") { continue }
            if ($z -eq "*" -and $kind -eq "read") { $items += "mọi vùng trừ ``secret``" }
            elseif ($z -eq "@approved" -and $kind -eq "write") { $items += "``@approved`` (đường dẫn trong ``docs/housekeeping/*-approved.txt`` mới nhất)" }
            elseif ($zones.ContainsKey($z)) { $items += "``$z``" + $(if ($scopeMap.ContainsKey("desc.$z")) { " ($($scopeMap["desc.$z"]))" } else { "" }) }
            else { $errs += "vùng '$z' trong agent.$a.$kind không có trong scope.conf" }
        }
        $lists[$kind] = if ($items.Count) { $items -join ", " } else { "(không có)" }
    }
    if ($errs.Count) { return @{ errs = $errs; lines = @() } }
    $ext = if ($scopeMap.ContainsKey("agent.$a.external")) { $scopeMap["agent.$a.external"] } else { "không" }
    $lines = @(
        "<!-- scope:begin — sinh bởi agents-sync từ sj96-work-pipeline/scope.conf, không sửa tay -->",
        "## Phạm vi",
        "",
        "Claude Code: hook ``guard-scope`` chặn mọi thao tác ngoài phạm vi. Cursor/Codex: không có hook — tự tuân thủ đúng bảng này.",
        "",
        "| Quyền | Vùng |",
        "|---|---|",
        "| Được đọc | $($lists['read']) |",
        "| Được sửa | $($lists['write']) |",
        "| Hệ thống ngoài | $ext |",
        "",
        "- Không bao giờ: đọc/sửa ``secret``; sửa ``locked``, ``core``, ``approval``; chạy ``pipeline-check freeze``/``restart``/``cleanup``; ``git commit``/``push``/``reset``/``checkout``/``clean``/``stash``; ghi ra ngoài project (trừ thư mục tạm).",
        "- Cần đọc/sửa ngoài phạm vi → dừng, trả về điều phối viên: file nào, vì sao.",
        "- Đường dẫn của vùng: ``zone.*`` trong ``sj96-work-pipeline/scope.conf``; project ghi đè trong ``docs/pipeline.conf``. Không khớp vùng nào → ``code``.",
        "<!-- scope:end -->"
    )
    return @{ errs = @(); lines = $lines }
}

# Mục "Output theo vai" (R26, BR-16): dòng bước của flow.conf (11 cột) gom theo người làm (cột 4) — như FLOWBLK của bản sh.
$flow = Join-Path $root "skills\sj96-work-pipeline\flow.conf"
$FlowRel = "skills/sj96-work-pipeline/flow.conf"
$flowRows = @()  # mỗi phần tử: @{ ln = số dòng; c = 11 ô đã trim }
$flowErrs = @()
if (Test-Path -LiteralPath $flow) {
    $ln = 0
    foreach ($l in (Read-Lines $flow)) {
        $ln++; $t = $l.Trim(" `t")
        if ($t -eq "" -or $t.StartsWith("#") -or $t.IndexOf("|") -lt 0) { continue }
        $c = $t.Split("|")
        if ($c.Count -ne 11) { $flowErrs += "$FlowRel`:$ln`: cần 11 cột, có $($c.Count)"; continue }
        $c = @($c | ForEach-Object { $_.Trim(" `t") })
        $flowRows += , @{ ln = $ln; c = $c }
        $w = $c[3]   # người làm phải có file nguồn (lỗi theo thứ tự dòng, như bản sh)
        if ($w -eq "" -or -not (Test-Path -LiteralPath (Join-Path $src "$w.md") -PathType Leaf)) { $flowErrs += "$FlowRel`:$ln`: người làm '$w' không có trong $SrcRel/" }
    }
}
function Get-FlowBlock($a) {
    $rows = @()
    foreach ($r in $flowRows) {
        $c = $r.c
        if ($c[3] -cne $a) { continue }
        $s = "- $($c[0]) · ``$($c[2])``"
        if ($c[4] -ne "") { $s += " (khi $($c[4]))" }
        $o = if ($c[7] -eq "-") { "" } else { $c[7] }
        if ($c[8] -ne "" -and $c[8] -ne "-") { $o += $(if ($o -eq "") { "" } else { " " }) + "(template $($c[8]))" }
        if ($c[9] -ne "" -and $c[9] -ne "-") { $o = if ($o -eq "") { $c[9] } else { "$o + $($c[9])" } }
        if ($o -eq "") { $o = "—" }
        $rows += "$s → $o · xong khi $($c[10])"
    }
    if ($rows.Count -eq 0) { return , @() }
    return , (@(
        "<!-- flow:begin — sinh bởi agents-sync từ sj96-work-pipeline/flow.conf, không sửa tay -->",
        "## Output theo vai",
        "",
        "Bước của bạn trong ``sj96-work-pipeline/flow.conf`` (``pipeline-check next`` in dòng ``NEXT`` cho từng hồ sơ). Output và handoff tính từ thư mục hồ sơ ``docs/features/<slug>/``, template từ ``sj96-work-pipeline/``; handoff theo ``templates/handoff.md`` (≤ 30 dòng, chạy lại thì ghi đè).",
        ""
    ) + $rows + @("<!-- flow:end -->"))
}

$out = @{}  # rel → nội dung
if (-not (Test-Path -LiteralPath $src -PathType Container)) { Write-Output "Không có $src"; Write-Output "RESULT: FAIL"; exit 1 }
if (-not (Test-Path -LiteralPath $scope)) { Err "skills/sj96-work-pipeline/scope.conf: không có — cần bảng phạm vi của agent" }
foreach ($e in $flowErrs) { Err $e }

$files = @(Get-ChildItem -LiteralPath $src -Filter *.md -File)
[Array]::Sort([string[]]($files | ForEach-Object { $_.Name }), $files, [StringComparer]::Ordinal)
foreach ($f in $files) {
    $base = $f.BaseName
    if ($base.StartsWith("_")) { continue }
    $rel = "$SrcRel/$base.md"
    $parts = Get-Front (Read-Lines $f.FullName)
    $name = FmVal $parts.fm "name"; $desc = FmVal $parts.fm "description"; $model = FmVal $parts.fm "model"
    if (-not $name -or -not $desc) { Err "$rel`: thiếu name hoặc description trong frontmatter"; continue }
    if ($name -cne $base) { Err "$rel`: name '$name' phải trùng tên file '$base'" }
    # Nguồn (Claude Code đọc YAML): description phải là plain scalar hợp lệ — không ': ', ' #', ':' ở cuối, không mở đầu
    # bằng ký tự chỉ thị của YAML (- ? : , [ ] { } # & * ! | > ' " % @ `).
    if ($desc.Contains(": ") -or $desc.Contains(" #") -or $desc.EndsWith(":") -or '-?:,[]{}#&*!|>''"%@`'.IndexOf($desc[0]) -ge 0) {
        Err "$rel`: description phải là một dòng YAML thường (không có ': ', ' #', ':' ở cuối, không mở đầu bằng ký tự đặc biệt)"
    }
    switch -CaseSensitive ($model) {
        "opus" { $tier = "strong" }
        { $_ -ceq "sonnet" -or $_ -ceq "haiku" } { $tier = "fast" }
        { $_ -eq "" -or $_ -ceq "inherit" } { $tier = "default" }
        default { Err "$rel`: model '$model' không thuộc opus | sonnet | haiku | inherit"; $tier = "default" }
    }
    $list = @()
    foreach ($s in (FmSkills $parts.fm)) {
        if (-not (Test-Path -LiteralPath (Join-Path $root "skills\$s\SKILL.md"))) { Err "$rel`: skill '$s' không có trong skills/" }
        $list += "``$s``"
    }
    [string[]]$mergedFm = Merge-FmHook $parts.fm $name
    $fmText = $mergedFm -join "`n"
    if (-not (($mergedFm -contains "  PreToolUse:") -and $fmText.Contains("guard-scope.sh") -and $fmText.Contains("--agent $name'"))) {
        Err "$rel`: frontmatter thiếu hook PreToolUse gọi guard-scope.sh --agent $name"
    }
    $block = @()
    if (Test-Path -LiteralPath $scope) {
        $sb = Get-ScopeBlock $name
        foreach ($e in $sb.errs) { Err "$rel`: $e" }
        $block = $sb.lines
    }
    $flowBlock = Get-FlowBlock $name
    # Thân = phần viết tay (bỏ mục Output theo vai, mục phạm vi cũ và dòng trống cuối) + mục Output theo vai + mục phạm vi
    # mới; ghi ngược vào nguồn.
    $hand = @(); $inBlock = $false
    foreach ($l in $parts.body) {
        if ($l.StartsWith("<!-- scope:begin", [StringComparison]::Ordinal) -or $l.StartsWith("<!-- flow:begin", [StringComparison]::Ordinal)) { $inBlock = $true }
        if (-not $inBlock) { $hand += $l }
        if ($l.StartsWith("<!-- scope:end -->", [StringComparison]::Ordinal) -or $l.StartsWith("<!-- flow:end -->", [StringComparison]::Ordinal)) { $inBlock = $false }
    }
    $n = $hand.Count; while ($n -gt 0 -and $hand[$n - 1] -match '^[ \t]*$') { $n-- }
    [string[]]$hand = if ($n -gt 0) { $hand[0..($n - 1)] } else { @() }
    if ($hand.Count -eq 0) { Err "$rel`: thân file rỗng (Cursor bỏ qua agent không có thân)" }
    [string[]]$body = $hand
    if ($flowBlock.Count) { [string[]]$body = @($body) + @("") + @($flowBlock) }
    if ($block.Count) { [string[]]$body = @($body) + @("") + @($block) }
    $out["$SrcRel/$base.md"] = ((@("---") + $mergedFm + @("---", "") + $body) -join "`n") + "`n"
    if (($body -join "`n").Contains("'''")) { Err "$rel`: thân file không được chứa ''' (phá chuỗi TOML)" }
    $note = @()
    if ($list.Count) { $note = @("> Trước khi làm, đọc skill: $($list -join ', ') (``<thư mục skill đã cài>/<tên>/SKILL.md``).", "") }
    $head = "$Mark/$base.md — không sửa tay; sửa file nguồn rồi chạy lại agents-sync."
    # Chuỗi nháy kép: YAML double-quoted và TOML basic string cùng escape \ và " (description một dòng, không ký tự điều khiển).
    $qdesc = $desc.Replace('\', '\\').Replace('"', '\"')

    $cm = ConfVal "cursor.$tier"
    $c = @("---", $head, "name: $name", "description: `"$qdesc`"")
    if ($cm) { $c += "model: $cm" }
    $c += @("---", "") + $note + $body
    $out["$CurRel/$base.md"] = ($c -join "`n") + "`n"

    $xm = ConfVal "codex.$tier.model"; $xe = ConfVal "codex.$tier.effort"
    $x = @($head, "name = `"$name`"", "description = `"$qdesc`"")
    if ($xm) { $x += "model = `"$xm`"" }
    if ($xe) { $x += "model_reasoning_effort = `"$xe`"" }
    $x += @("developer_instructions = '''") + $note + $body + @("'''")
    $out["$CdxRel/$base.toml"] = ($x -join "`n") + "`n"

    # OpenCode: ~/.config/opencode/agents/<tên>.md, mode subagent (tên agent = tên file).
    $om = ConfVal "opencode.$tier"
    $o = @("---", $head, "description: `"$qdesc`"", "mode: subagent")
    if ($om) { $o += "model: $om" }
    $o += @("---", "") + $note + $body
    $out["$OcRel/$base.md"] = ($o -join "`n") + "`n"

    # GitHub Copilot (CLI, IDE): ~/.copilot/agents/<tên>.agent.md.
    $pm = ConfVal "copilot.$tier"
    $g = @("---", $head, "name: $name", "description: `"$qdesc`"")
    if ($pm) { $g += "model: $pm" }
    $g += @("---", "") + $note + $body
    $out["$CpRel/$base.agent.md"] = ($g -join "`n") + "`n"
}

if ($script:errors -gt 0) { Write-Output "RESULT: FAIL ($($script:errors) lỗi, chưa ghi gì)"; exit 1 }

foreach ($dir in @($SrcRel, $CurRel, $CdxRel, $OcRel, $CpRel)) {
    [string[]]$mine = @($out.Keys | Where-Object { $_.StartsWith("$dir/") })
    [Array]::Sort($mine, [StringComparer]::Ordinal)
    foreach ($rel in $mine) {
        $dst = Join-Path $root $rel
        if ((Test-Path -LiteralPath $dst) -and ([System.IO.File]::ReadAllText($dst, $Utf8) -ceq $out[$rel])) { continue }
        $diffs++
        if ($check) { Write-Output "STALE $rel" }
        else {
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dst))
            [System.IO.File]::WriteAllText($dst, $out[$rel], $Utf8); Write-Output "WRITE $rel"
        }
    }
    $full = Join-Path $root $dir
    if (Test-Path -LiteralPath $full) {
        foreach ($d in (Get-ChildItem -LiteralPath $full -File)) {
            $rel = "$dir/$($d.Name)"
            if ($out.ContainsKey($rel)) { continue }
            if (-not ([System.IO.File]::ReadAllText($d.FullName, $Utf8).Contains($MarkP))) { continue }
            $diffs++
            if ($check) { Write-Output "ORPHAN $rel" } else { Remove-Item -LiteralPath $d.FullName -Force; Write-Output "REMOVE $rel" }
        }
    }
}

if ($check -and $diffs -gt 0) { Write-Output "RESULT: FAIL ($diffs file lệch — chạy agents-sync)"; exit 1 }
Write-Output "RESULT: PASS ($diffs file thay đổi)"
