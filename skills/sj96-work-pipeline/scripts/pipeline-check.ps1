# pipeline-check.ps1 — kiểm tra tự động cho skill sj96-work-pipeline, bản Windows PowerShell 5.1+.
# Cùng logic và cùng output với pipeline-check.sh (macOS/Linux/Git Bash). Sửa một bản thì sửa cả bản kia
# và chạy tests/conformance.sh để chắc hai bản không lệch nhau.
#
# Dùng:
#   pipeline-check.ps1 verify  <feature-dir> --stage plan|done
#   pipeline-check.ps1 verify  <feature-dir> --stage report     (việc loại B — đầu ra là báo cáo: report.md)
#   pipeline-check.ps1 freeze  <feature-dir> [--lint-only --reason "<user đồng ý gì>"]
#   pipeline-check.ps1 restart <feature-dir> --reason "<scenario nào không thể đạt, vì sao>"
#   pipeline-check.ps1 cleanup <feature-dir>
#   pipeline-check.ps1 fix     [--project <dir>] [--tail 30]     (chạy các lệnh fix.* — format, import)
#   pipeline-check.ps1 run <nhóm> [--project <dir>]           (chạy các lệnh <nhóm>.* — vd: mutation, e2e)
#   pipeline-check.ps1 steps   [--project <dir>] [--grep <từ>] [--unused]   (danh mục step + concept Gauge để dùng lại; --unused: không ai dùng)
#   pipeline-check.ps1 lint    [--project <dir>] [--tail 30]
#   pipeline-check.ps1 verify-tests <file> [--analysis <analysis.md>]   (tài liệu test scenario — skill sj96-test-design)
#   pipeline-check.ps1 lessons <knowledge-dir>
#   pipeline-check.ps1 waves <feature-dir>             (đợt task chạy song song được: phụ thuộc + file Output)
#   pipeline-check.ps1 merge-changelog <feature-dir>   (gộp changelog/<task>.md vào changelog.md)
#   pipeline-check.ps1 next <feature-dir> [<feature-dir>...]   (việc kế tiếp theo flow.conf — chỉ đọc; dòng NEXT, RESULT next:)
# Chỉ in lỗi (và WARN), rồi 1 dòng RESULT. Exit 0 = pass, 1 = fail.

$ErrorActionPreference = 'Stop'
$Utf8 = New-Object System.Text.UTF8Encoding $false
[Console]::OutputEncoding = $Utf8
$Errors = New-Object 'System.Collections.Generic.List[string]'
$Warnings = New-Object 'System.Collections.Generic.List[string]'
$Ordinal = [System.StringComparer]::Ordinal

function Add-Err([string]$Name, [int]$Line, [string]$Msg) {
    if ($Line -gt 0) { $Errors.Add("${Name}:${Line}: $Msg") } else { $Errors.Add("${Name}: $Msg") }
}

function Finish([string]$Ok = 'PASS') {
    foreach ($w in $Warnings) { Write-Output "WARN $w" }
    foreach ($e in $Errors) { Write-Output $e }
    if ($Errors.Count) { Write-Output "RESULT: FAIL ($($Errors.Count) lỗi)"; exit 1 }
    Write-Output "RESULT: $Ok"; exit 0
}

function New-Set { , (New-Object 'System.Collections.Generic.HashSet[string]' $Ordinal) }
function Sort-Ordinal($Items) { $a = [string[]]@($Items); [Array]::Sort($a, $Ordinal); , $a }
function Leaf([string]$Path) { Split-Path $Path -Leaf }
function Today { (Get-Date).ToString('yyyy-MM-dd') }
function Get-Sha([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Test-ReadOnly([string]$Path) { (Get-Item -LiteralPath $Path -Force).IsReadOnly }
function Set-ReadOnly([string]$Path, [bool]$On) { (Get-Item -LiteralPath $Path -Force).IsReadOnly = $On }
function Write-Text([string]$Path, [string]$Text) { [IO.File]::WriteAllText($Path, $Text, $Utf8) }

function Read-Lines([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { Add-Err (Leaf $Path) 0 'không tồn tại'; return $null }
    , [IO.File]::ReadAllLines($Path, $Utf8)
}

# ---------- markdown ----------

function Get-FenceMask($Lines) {
    # Dòng thuộc code fence (``` hoặc ~~~, kể cả dòng mở/đóng): heading trong fence không phải heading.
    $mask = New-Object 'bool[]' $Lines.Count; $fc = ''; $fl = 0
    for ($i = 0; $i -lt $Lines.Count; $i++) {
        $t = "$($Lines[$i])".TrimStart(' ', "`t")
        if (-not $fc) {
            $m = [regex]::Match($t, '^(`{3,}|~{3,})')
            if ($m.Success) { $fc = $t.Substring(0, 1); $fl = $m.Length; $mask[$i] = $true }
        }
        else {
            $mask[$i] = $true
            $m = [regex]::Match($t, '^' + [regex]::Escape($fc) + '+')
            if ($m.Success -and $m.Length -ge $fl -and -not (Trim-Ws $t.Substring($m.Length))) { $fc = '' }
        }
    }
    , $mask
}

function Trim-Ws([string]$S) { $S -replace '^[ \t\r]+|[ \t\r]+$', '' }

function Test-PlaceholderText([string]$X) {
    # Chỗ trống dạng template: ngay sau < là chữ cái (ASCII hoặc ký tự ngoài ASCII) hoặc đúng <...>; không phải thẻ HTML
    # đã biết (<br>, <b>, <sup>, <details open>...) hay autolink (<https://...>).
    if ($X -ceq '...') { return $true }
    if ($X -cnotmatch '^[A-Za-z\u0080-￿]') { return $false }
    if ($X -cmatch '^[A-Za-z][A-Za-z0-9+.-]*:[^ \t]*$') { return $false }
    $n = (ConvertTo-AsciiLower $X) -replace '[ \t/][\s\S]*$', ''
    $n -cnotmatch '^(a|abbr|b|blockquote|br|center|cite|code|dd|del|details|div|dl|dt|em|font|hr|i|img|ins|kbd|li|mark|ol|p|pre|q|s|samp|small|span|strong|sub|summary|sup|table|tbody|td|th|thead|tr|u|ul|var)$'
}

function Test-Placeholders([string]$Name, $Lines) {
    # Placeholder = chỗ trống dạng template <...> dài 2–80 byte UTF-8 (đếm byte để giống awk), ngoài code fence và inline
    # code; < 0 hoặc >, thẻ HTML, autolink, <!-- --> không tính.
    $fm = Get-FenceMask $Lines
    for ($i = 0; $i -lt $Lines.Count; $i++) {
        if ($fm[$i]) { continue }
        foreach ($m in [regex]::Matches(($Lines[$i] -replace '`[^`]*`', ''), '<[^<>]+>')) {
            $inner = $Utf8.GetByteCount($m.Value) - 2
            if ($inner -ge 2 -and $inner -le 80 -and (Test-PlaceholderText $m.Value.Substring(1, $m.Value.Length - 2))) {
                Add-Err $Name ($i + 1) "placeholder chưa điền: $($m.Value)"; break
            }
        }
    }
}

function Test-Heading([string]$Line, [int]$Level, [string]$Title) {
    # Heading đúng cấp, phần chữ bắt đầu bằng $Title (so sánh literal để bản sh/awk làm y hệt).
    $m = [regex]::Match($Line, "^#{$Level}[ \t]+(.*)$")
    $m.Success -and $m.Groups[1].Value.StartsWith($Title, [StringComparison]::Ordinal)
}

function Find-Section($Lines, [string]$Title, [int]$Level = 2) {
    $fm = Get-FenceMask $Lines
    for ($i = 0; $i -lt $Lines.Count; $i++) {
        if (-not $fm[$i] -and (Test-Heading $Lines[$i] $Level $Title)) {
            $j = $i + 1
            while ($j -lt $Lines.Count -and ($fm[$j] -or $Lines[$j] -notmatch "^#{1,$Level}[ \t]")) { $j++ }
            return , @($i, $j)
        }
    }
    $null
}

function Get-Cells([string]$Line) {
    # Ô của dòng bảng: tách theo | nhưng không tách | trong code span (cặp backtick cùng độ dài) và \| (GFM, thành |).
    # Code span không đóng → tách lại không xét backtick.
    $t = Trim-Ws $Line
    if (-not $t.StartsWith('|')) { return $null }
    if ($t.IndexOf('`') -lt 0 -and $t.IndexOf('\') -lt 0) {
        $parts = [Collections.Generic.List[string]]$t.Substring(1).Split('|')
        if ($t.EndsWith('|')) { $parts.RemoveAt($parts.Count - 1) }
        return , [string[]]@($parts | ForEach-Object { Trim-Ws $_ })
    }
    $r = Split-Cells $t $true
    if ($null -eq $r) { $r = Split-Cells $t $false }
    , $r
}

function Split-Cells([string]$T, [bool]$UseCode) {
    $out = New-Object 'System.Collections.Generic.List[string]'
    $cur = New-Object System.Text.StringBuilder; $code = 0; $sep = $true; $len = $T.Length
    for ($i = 1; $i -lt $len; $i++) {
        $c = $T[$i]; $sep = $false
        if ($c -eq [char]'\' -and $i + 1 -lt $len -and $T[$i + 1] -eq [char]'|') { [void]$cur.Append('|'); $i++; continue }
        if ($c -eq [char]'`' -and $UseCode) {
            $run = 1; while ($i + $run -lt $len -and $T[$i + $run] -eq [char]'`') { $run++ }
            if (-not $code) { $code = $run } elseif ($code -eq $run) { $code = 0 }
            [void]$cur.Append($T.Substring($i, $run)); $i += $run - 1; continue
        }
        if ($c -eq [char]'|' -and -not $code) { $out.Add((Trim-Ws $cur.ToString())); [void]$cur.Clear(); $sep = $true; continue }
        [void]$cur.Append($c)
    }
    if ($code) { return $null }
    if (-not $sep) { $out.Add((Trim-Ws $cur.ToString())) }
    , $out.ToArray()
}

function Test-Separator($Cells) {
    if ($null -eq $Cells) { return $false }
    foreach ($c in $Cells) { if ($c -and $c -notmatch '^:?-{3,}:?$') { return $false } }
    $true
}

function Get-Table($Lines, [int]$Start, [int]$End) {
    # Bảng markdown đầu tiên trong [Start, End): @{Header; Rows=@(@{Line; Cells})}.
    $rows = New-Object System.Collections.ArrayList
    for ($i = $Start; $i -lt $End; $i++) {
        $cells = Get-Cells $Lines[$i]
        if ($null -eq $cells) { if ($rows.Count) { break }; continue }
        if (Test-Separator $cells) { continue }
        [void]$rows.Add(@{ Line = $i + 1; Cells = $cells })
    }
    if (-not $rows.Count) { return @{ Header = $null; Rows = @() } }
    @{ Header = $rows[0].Cells; Rows = @($rows | Select-Object -Skip 1) }
}

function Get-TableWith($Lines, [int]$Start, [int]$End, [string]$Name) {
    # Bảng đầu tiên trong [Start, End) có cột bắt đầu bằng Name (mục có nhiều bảng); không có → bảng rỗng.
    $prev = $false
    for ($i = $Start; $i -lt $End; $i++) {
        $isRow = $null -ne (Get-Cells $Lines[$i])
        if ($isRow -and -not $prev) {
            $t = Get-Table $Lines $i $End
            if ((Get-Col $t.Header $Name) -ge 0) { return $t }
        }
        $prev = $isRow
    }
    @{ Header = $null; Rows = @() }
}

function Get-Col($Header, [string]$Name) {
    if ($null -eq $Header) { return -1 }
    for ($i = 0; $i -lt $Header.Count; $i++) {
        if ($Header[$i].StartsWith($Name, [StringComparison]::OrdinalIgnoreCase)) { return $i }
    }
    -1
}

function Get-Cell($Cells, [int]$Idx) { if ($Idx -ge 0 -and $Idx -lt $Cells.Count) { $Cells[$Idx] } else { '' } }

function Get-BlockEnd($Lines, [int]$Start, [int]$MaxLevel) {
    $fm = Get-FenceMask $Lines
    for ($j = $Start + 1; $j -lt $Lines.Count; $j++) { if (-not $fm[$j] -and $Lines[$j] -match "^#{1,$MaxLevel}[ \t]") { return $j } }
    $Lines.Count
}

function Get-Field($Block, [string]$Field) {
    # Giá trị của "- **Field:** ..." (hoặc "**Field:** ..."), $null nếu không có.
    foreach ($l in $Block) {
        $k = $l.IndexOf("**${Field}:**", [StringComparison]::Ordinal)
        if ($k -ge 0) { return $l.Substring($k + $Field.Length + 5).Trim() }
    }
    $null
}

# ---------- analysis.md ----------

$AnalysisSections = @('1. Mục tiêu', '2. Phạm vi', '3. Góc nhìn người dùng', '4. Luồng nghiệp vụ', '5. Yêu cầu chi tiết',
    '6. Phân tích theo tầng', '7. Ảnh hưởng kỹ thuật', '8. Output đạt được', '9. Mâu thuẫn', '10. Giả định',
    '11. Lesson áp dụng', '12. Câu hỏi mở')
# Phân tích requirement theo tầng (việc có code): đầu vào = yêu cầu + code base hiện tại; kiến trúc → hệ thống → logic,
# mỗi tầng so hiện tại với yêu cầu; rồi ảnh hưởng (mục 7) → output (mục 8).
$LayerSections = [ordered]@{
    '6.0 Code base hiện tại' = @('Phiên bản', 'Đã đọc')
    '6.1 Kiến trúc' = @('Hiện tại', 'Theo yêu cầu')
    '6.2 Hệ thống' = @('Hiện tại', 'Theo yêu cầu')
    '6.3 Logic' = @('Hiện tại', 'Theo yêu cầu')
}

# Xác nhận một giả định: nguồn (R-id, Jira key, link, file .md, Jira/Figma/Confluence) hoặc "user ... YYYY-MM-DD".
$ConfirmRx = 'user[^|]*[0-9]{4}-[0-9]{2}-[0-9]{2}|https?://|[A-Z][A-Z0-9]*-[0-9]+|(^|[^A-Za-z])R[0-9]+|Jira|Figma|Confluence|\.md'

function Test-Experience([string]$Name, $Lines, $Needs) {
    # Trải nghiệm thực tế của người dùng: hiện tại (quan sát thật, có bằng chứng) và mong muốn — từng thao tác người dùng
    # làm, thấy gì, trải nghiệm ra sao. Việc không có người dùng thao tác ghi 'Không áp dụng — <lý do>'.
    foreach ($s in @('3.3 Trải nghiệm hiện tại', '3.4 Trải nghiệm mong muốn')) {
        $sec = Find-Section $Lines $s 3
        if (-not $sec) { Add-Err $Name 0 "thiếu mục '### $s'"; continue }
        if (Test-NotApplicable $Lines $sec) { continue }
        $asIs = $s.StartsWith('3.3')
        if ($asIs -and -not (Get-Field $Lines[$sec[0]..($sec[1] - 1)] 'Quan sát bằng')) {
            Add-Err $Name ($sec[0] + 1) "mục 3.3 thiếu 'Quan sát bằng' (chạy app/ARTEMIS, trình duyệt, log, ticket, user kể — kèm bằng chứng)"
        }
        $t = Get-Table $Lines $sec[0] $sec[1]
        $uc = Get-Col $t.Header 'U'; $dc = Get-Col $t.Header 'Người dùng làm'; $sc = Get-Col $t.Header 'Thấy'; $ec = Get-Col $t.Header 'Trải nghiệm'
        $covered = New-Set; $n = 0
        foreach ($r in $t.Rows) {
            $u = Get-Cell $r.Cells $uc
            if ($u -cnotmatch '^U[0-9]+$') { continue }
            $n++
            if (-not $Needs.Contains($u)) { Add-Err $Name $r.Line "$u ở mục $($s.Substring(0, 3)) không có trong mục 3.2" } else { [void]$covered.Add($u) }
            if (-not (Get-Cell $r.Cells $dc)) { Add-Err $Name $r.Line "bước của $u thiếu thao tác thực tế (Người dùng làm: bấm/nhập/chọn/chờ...)" }
            if (-not (Get-Cell $r.Cells $sc)) { Add-Err $Name $r.Line "bước của $u thiếu điều người dùng thấy/nhận được" }
            if (-not $asIs -and -not (Get-Cell $r.Cells $ec)) { Add-Err $Name $r.Line "bước của $u thiếu trải nghiệm mong muốn (đo được: số bước, thời gian, điều người dùng hiểu)" }
        }
        if ($asIs) { if (-not $n) { Add-Err $Name ($sec[0] + 1) 'mục 3.3 chưa có bước nào — người dùng đang làm gì hôm nay (chưa có tính năng: họ làm thay bằng cách nào)' } }
        else { foreach ($u in $Needs.Keys) { if (-not $covered.Contains($u)) { Add-Err $Name $Needs[$u] "$u chưa có bước trải nghiệm mong muốn ở mục 3.4" } } }
    }
}

# Mức độ ảnh hưởng của thay đổi lên hệ thống (mục 7) — bắt buộc cho sửa lỗi (bug-*) và refactor (refactor-*).
$SystemAspects = @('Phạm vi hệ thống', 'Người dùng', 'Dữ liệu', 'Tiền / bảo mật', 'Tương thích', 'Hiệu năng', 'Vận hành & rollback')
$ImpactLevels = @('Thấp', 'Trung bình', 'Cao', 'Nghiêm trọng')

function Test-SystemImpact([string]$Name, $Lines, [string]$Slug) {
    $sec = Find-Section $Lines 'Mức độ ảnh hưởng hệ thống' 3
    if (-not $sec) {
        if ($Slug.StartsWith('bug-') -or $Slug.StartsWith('refactor-') -or @('Sửa lỗi', 'Refactor', 'Dọn dẹp') -ccontains $script:Pipe) {
            Add-Err $Name 0 "thiếu mục '### Mức độ ảnh hưởng hệ thống' (bắt buộc cho sửa lỗi/refactor/dọn dẹp)"
        }
        elseif (@('Nâng cấp', 'Migration', 'Hạ tầng', 'Gỡ tính năng', 'Sửa dữ liệu') -ccontains $script:Pipe) {
            Add-Err $Name 0 "thiếu mục '### Mức độ ảnh hưởng hệ thống' (bắt buộc cho Pipeline $($script:Pipe))"
        }
        return
    }
    $t = Get-TableWith $Lines $sec[0] $sec[1] 'Khía cạnh'
    $ac = Get-Col $t.Header 'Khía cạnh'; $lc = Get-Col $t.Header 'Mức'; $ec = Get-Col $t.Header 'Căn cứ'
    $max = -1; $seen = New-Set
    foreach ($r in $t.Rows) {
        $aspect = Get-Cell $r.Cells $ac
        $known = $null
        foreach ($a in $SystemAspects) { if ($aspect.StartsWith($a, [StringComparison]::Ordinal)) { $known = $a; break } }
        if (-not $known) { continue }
        [void]$seen.Add($known)
        $level = Get-Cell $r.Cells $lc
        $k = [array]::IndexOf($ImpactLevels, $level)
        if ($k -lt 0) { Add-Err $Name $r.Line "'$known' mức '$level' không hợp lệ (Thấp | Trung bình | Cao | Nghiêm trọng)" }
        elseif ($k -gt $max) { $max = $k }
        if (-not (Get-Cell $r.Cells $ec)) { Add-Err $Name $r.Line "'$known' thiếu căn cứ" }
    }
    foreach ($a in $SystemAspects) { if (-not $seen.Contains($a)) { Add-Err $Name ($sec[0] + 1) "thiếu khía cạnh '$a' trong bảng mức độ ảnh hưởng hệ thống" } }
    $script:ImpMax = $max + 1
    if ($max -lt 0) { return }
    $block = $Lines[$sec[0]..($sec[1] - 1)]
    $total = Get-Field $block 'Mức tổng'
    if ($total -cne $ImpactLevels[$max]) { Add-Err $Name ($sec[0] + 1) "Mức tổng '$total' phải bằng mức cao nhất của các khía cạnh ($($ImpactLevels[$max]))" }
    if ($max -ge 2 -and -not (Get-Field $block 'Biện pháp')) {
        Add-Err $Name ($sec[0] + 1) "mức $($ImpactLevels[$max]) cần 'Biện pháp' (flag/canary, kế hoạch rollback đã thử, theo dõi sau triển khai...)"
    }
}

function Test-NotApplicable($Lines, $Sec) {
    # Dòng nội dung đầu tiên bắt đầu bằng "Không áp dụng" → việc không có code, miễn các field.
    for ($i = $Sec[0] + 1; $i -lt $Sec[1]; $i++) {
        $t = $Lines[$i].Trim()
        if (-not $t -or $t -eq '-') { continue }
        if ($t.StartsWith('- ')) { $t = $t.Substring(2).Trim() }
        return $t.StartsWith('Không áp dụng', [StringComparison]::Ordinal)
    }
    $false
}

function Test-Filled($Lines, $Sec) {
    # Mục có nội dung thật: ít nhất 1 dòng không trống, không phải gạch đầu dòng rỗng, không phải heading.
    for ($i = $Sec[0] + 1; $i -lt $Sec[1]; $i++) {
        $t = $Lines[$i].Trim()
        if ($t -and $t -ne '-' -and -not $t.StartsWith('#')) { return $true }
    }
    $false
}
# Bắt đầu lại (acceptance v2+): phân tích mới phải mang theo yêu cầu gốc và cái đã làm sai làm ví dụ.
$ReworkFields = @('Yêu cầu ban đầu', 'Ví dụ sai', 'Vì sao sai', 'Điều chỉnh')

# Pipeline hợp lệ ở mục 2 (đúng chữ của hợp đồng pipeline): 8 loại gốc + loại A mới (có triển khai, đi đủ 8 bước) +
# loại B (đầu ra là báo cáo, kiểm bằng verify --stage report).
$ReportPipelines = @('Sự cố', 'Release', 'Phân tích', 'Review', 'Kiểm thử', 'Audit bảo mật', 'Lập kế hoạch')
$WorkPipelines = @('Feature', 'Sửa lỗi', 'Refactor', 'Tài liệu', 'Thiết kế test', 'Automation', 'Spike', 'Dọn dẹp',
    'Nâng cấp', 'Migration', 'Hạ tầng', 'Gỡ tính năng', 'Hiệu năng', 'Sửa dữ liệu', 'UI từ thiết kế', 'Thiết kế UI/UX')
$Pipelines = $WorkPipelines + $ReportPipelines
# Tiền tố slug ↔ Pipeline. Hai mục đầu (bug-, refactor-) chỉ một chiều (slug có tiền tố → đúng Pipeline); các mục sau
# hai chiều (Pipeline loại mới cũng bắt buộc slug đúng tiền tố). Tiền tố chỉ khớp ở đầu slug (rm-, ui-, rv-...).
$SlugPrefixes = @(@('bug-', 'Sửa lỗi'), @('refactor-', 'Refactor'), @('dep-', 'Nâng cấp'), @('mig-', 'Migration'), @('ops-', 'Hạ tầng'),
    @('rm-', 'Gỡ tính năng'), @('perf-', 'Hiệu năng'), @('data-', 'Sửa dữ liệu'), @('ui-', 'UI từ thiết kế'), @('ux-', 'Thiết kế UI/UX'),
    @('doc-', 'Tài liệu'), @('auto-', 'Automation'), @('housekeeping-', 'Dọn dẹp'), @('test-', 'Thiết kế test'),
    @('inc-', 'Sự cố'), @('rel-', 'Release'), @('req-', 'Phân tích'), @('rv-', 'Review'), @('run-', 'Kiểm thử'), @('sec-', 'Audit bảo mật'),
    @('plan-', 'Lập kế hoạch'))
$LensIds = @('solution-architect', 'technical-consultant', 'ui-ux-engineer', 'tech-lead', 'qc-manager', 'security-auditor')
# Mục ## bắt buộc của report.md theo Pipeline loại B (Phân tích không có report.md).
$ReportSections = @{
    'Sự cố' = @('Tóm tắt', 'Ảnh hưởng', 'Timeline', 'Root cause', 'Giảm nhẹ', 'Action items')
    'Release' = @('Phạm vi', 'Regression', 'Go/No-go', 'Triển khai', 'Theo dõi sau triển khai', 'Rollback')
    'Review' = @('Phạm vi review', 'Phát hiện', 'Kết luận')
    'Kiểm thử' = @('Build và môi trường', 'Phạm vi', 'Kết quả', 'Lỗi', 'Đề xuất go/no-go')
    'Audit bảo mật' = @('Phạm vi', 'Phương pháp', 'Phát hiện', 'Kết luận')
    'Lập kế hoạch' = @('Hạng mục', 'Ước lượng', 'Phụ thuộc', 'Rủi ro')
}
$ArchCriteria = @('Ranh giới module', 'Phụ thuộc', 'Dữ liệu', 'Mở rộng', 'Hiệu năng', 'Vận hành')

function Get-OptVal($v) {
    # Giá trị lựa chọn của field: bỏ comment <!-- --> và phần ghi chú sau " —" hoặc " (".
    if ($null -eq $v) { return '' }
    (($v -replace '[ \t]*<!--.*$', '').Trim() -replace '[ \t]+(—|\().*$', '')
}

function Test-ScopeFields([string]$Name, $Lines, [string]$Slug) {
    # Mục 2: loại việc (pipeline) và hai cờ quyết định chuyên gia nào phải review kế hoạch.
    $sec = Find-Section $Lines '2. Phạm vi'
    if (-not $sec) { return }
    $block = $Lines[$sec[0]..($sec[1] - 1)]; $ln = $sec[0] + 1
    $script:Pipe = Get-OptVal (Get-Field $block 'Pipeline')
    $script:UiUx = Get-OptVal (Get-Field $block 'Đổi UI/UX')
    $script:Tech = Get-OptVal (Get-Field $block 'Công nghệ mới')
    $list = $Pipelines -join ' | '
    if (-not $script:Pipe) { Add-Err $Name $ln "mục 2 thiếu 'Pipeline' ($list)" }
    elseif ($Pipelines -cnotcontains $script:Pipe) { Add-Err $Name $ln "Pipeline '$($script:Pipe)' không hợp lệ ($list)"; $script:Pipe = '' }
    else {
        $hit = $false
        foreach ($pp in $SlugPrefixes) {
            if ($Slug.StartsWith($pp[0], [StringComparison]::Ordinal)) {
                $hit = $true
                if ($script:Pipe -cne $pp[1]) { Add-Err $Name $ln "slug $($pp[0])* phải có Pipeline '$($pp[1])'" }
                break
            }
        }
        if (-not $hit) {
            for ($j = 2; $j -lt $SlugPrefixes.Count; $j++) {
                if ($script:Pipe -ceq $SlugPrefixes[$j][1]) { Add-Err $Name $ln "Pipeline '$($script:Pipe)' phải dùng slug $($SlugPrefixes[$j][0])* (hồ sơ '$Slug')" }
            }
        }
    }
    # Việc loại B (verify --stage report, trừ Phân tích): chỉ bắt buộc Pipeline; Tính năng có thì phải là slug.
    $light = ($script:Stage -eq 'report' -and $script:Pipe -cne 'Phân tích')
    if ($light) { $script:UiUx = ''; $script:Tech = '' }
    else {
        if ($script:UiUx -cne 'Có' -and $script:UiUx -cne 'Không') { Add-Err $Name $ln "mục 2 thiếu 'Đổi UI/UX: Có | Không'"; $script:UiUx = '' }
        if ($script:Tech -cne 'Có' -and $script:Tech -cne 'Không') { Add-Err $Name $ln "mục 2 thiếu 'Công nghệ mới: Có | Không'"; $script:Tech = '' }
    }
    # Tính năng = thư mục spec = tag tính năng của spec; slug hồ sơ có thể khác (bug-*, refactor-*, auto-*...).
    $feat = (Get-OptVal (Get-Field $block 'Tính năng')).Replace('`', '')
    if (-not $feat) { if (-not $light) { Add-Err $Name $ln "mục 2 thiếu 'Tính năng' (slug tính năng = thư mục spec = tag; Feature: trùng slug hồ sơ)" } }
    elseif ($feat -cnotmatch '^[a-z0-9]+(-[a-z0-9]+)*$') { Add-Err $Name $ln "Tính năng '$feat' phải là slug [a-z0-9-]" }
    elseif ($script:Pipe -ceq 'Feature' -and $feat -cne $Slug) { Add-Err $Name $ln "Pipeline Feature: Tính năng '$feat' phải trùng slug hồ sơ '$Slug'" }
    $v = Get-OptVal (Get-Field $block 'Kiểm bằng')
    if ($v -and $v -cne 'unit test' -and $v -cne 'Gauge') { Add-Err $Name $ln "field 'Kiểm bằng' giá trị '$v' không hợp lệ (unit test | Gauge)" }
    $v = Get-OptVal (Get-Field $block 'Khám phá')
    if ($v -and $v -cne 'cùng phân tích' -and $v -cne 'cùng bước 3') { Add-Err $Name $ln "field 'Khám phá' giá trị '$v' không hợp lệ (cùng phân tích | cùng bước 3)" }
    $v = Get-OptVal (Get-Field $block 'Nguồn scenario')
    if ($v -and $v -cne 'acceptance' -and $v -cne 'test-scenarios') { Add-Err $Name $ln "field 'Nguồn scenario' giá trị '$v' không hợp lệ (acceptance | test-scenarios)" }
    $v = Get-OptVal (Get-Field $block 'Thư mục spike')
    if ($v -and $v -cnotmatch '^docs/spikes/[0-9]{8}-[a-z0-9-]+/$') { Add-Err $Name $ln "field 'Thư mục spike' giá trị '$v' không hợp lệ (docs/spikes/<yyyymmdd>-<slug>/)" }
    $v = Get-OptVal (Get-Field $block 'Lăng kính')
    if ($v) {
        $parts = $v -split '[ \t]*,[ \t]*'; $ok = $false
        foreach ($id in $parts) {
            $id = $id.Trim(); if (-not $id) { continue }
            if ($LensIds -cnotcontains $id) { Add-Err $Name $ln "field 'Lăng kính' giá trị '$id' không hợp lệ (ID lăng kính)" }
            else { $ok = $true }
        }
        if (-not $ok) { Add-Err $Name $ln "field 'Lăng kính' trống sau khi bỏ khoảng trắng" }
    }
}

function Test-Arch([string]$Name, $Lines, [string]$Root) {
    # 6.4 Độ phù hợp kiến trúc: kiến trúc tổng thể có chứa được thay đổi (và mở rộng sau này) không — không nhồi thay đổi
    # vào kiến trúc thiếu ổn định. Chưa đáp ứng → điều chỉnh trước (ADR + task đứng đầu) hoặc thiết kế lại (feature tiền đề).
    $sec = Find-Section $Lines '6.4 Độ phù hợp kiến trúc' 3
    if (-not $sec) { Add-Err $Name 0 "thiếu mục '### 6.4 Độ phù hợp kiến trúc'"; return }
    $ln = $sec[0] + 1
    if (-not (Test-Filled $Lines $sec)) { Add-Err $Name $ln "mục 6.4 Độ phù hợp kiến trúc trống — đánh giá hoặc ghi 'Không áp dụng — <lý do>'"; return }
    if (Test-NotApplicable $Lines $sec) {
        if ($script:Pipe -ceq 'Feature' -or $script:Pipe -ceq 'Refactor') { Add-Err $Name $ln "mục 6.4 bắt buộc với Pipeline $($script:Pipe) — đánh giá kiến trúc tổng thể trước khi thiết kế" }
        return
    }
    $t = Get-Table $Lines $sec[0] $sec[1]
    $tc = Get-Col $t.Header 'Tiêu chí'; $dc = Get-Col $t.Header 'Đáp ứng'; $cc = Get-Col $t.Header 'Căn cứ'
    $gap = $false; $seen = New-Set
    foreach ($r in $t.Rows) {
        $c = Get-Cell $r.Cells $tc; $known = $null
        foreach ($k in $ArchCriteria) { if ($c.StartsWith($k, [StringComparison]::Ordinal)) { $known = $k; break } }
        if (-not $known) { continue }
        [void]$seen.Add($known); $v = Get-Cell $r.Cells $dc
        if (@('Có', 'Một phần', 'Không') -cnotcontains $v) { Add-Err $Name $r.Line "'$known' Đáp ứng '$v' không hợp lệ (Có | Một phần | Không)" }
        elseif ($v -cne 'Có') { $gap = $true }
        if (-not (Get-Cell $r.Cells $cc)) { Add-Err $Name $r.Line "'$known' thiếu căn cứ" }
    }
    foreach ($k in $ArchCriteria) { if (-not $seen.Contains($k)) { Add-Err $Name $ln "thiếu tiêu chí '$k' trong đánh giá kiến trúc (mục 6.4)" } }
    $block = $Lines[$sec[0]..($sec[1] - 1)]
    $kl = Get-OptVal (Get-Field $block 'Kết luận')
    if (@('Phù hợp', 'Cần điều chỉnh', 'Cần thiết kế lại') -cnotcontains $kl) { Add-Err $Name $ln "mục 6.4 thiếu 'Kết luận: Phù hợp | Cần điều chỉnh | Cần thiết kế lại'"; return }
    if ($gap -and $kl -ceq 'Phù hợp') { Add-Err $Name $ln "có tiêu chí kiến trúc chưa đáp ứng nhưng Kết luận 'Phù hợp' — không nhồi thay đổi vào kiến trúc không đáp ứng: Cần điều chỉnh hoặc Cần thiết kế lại" }
    if ($kl -ceq 'Cần điều chỉnh') {
        $adj = Get-Field $block 'Điều chỉnh'
        if (-not $adj) { Add-Err $Name $ln "Kết luận 'Cần điều chỉnh' cần 'Điều chỉnh:' (ADR + task điều chỉnh T<n>)"; return }
        $m = [regex]::Match($adj, 'docs/adr/[^ `|)]+\.md')
        if (-not $m.Success) { Add-Err $Name $ln "'Điều chỉnh' cần ADR (docs/adr/<số>-<tên>.md)" }
        elseif ($Root -and -not (Test-Path -LiteralPath (Join-Path $Root $m.Value) -PathType Leaf)) { Add-Err $Name $ln "ADR $($m.Value) không tồn tại" }
        foreach ($tok in ($adj -split '[^A-Za-z0-9]+')) { if ($tok -cmatch '^T[0-9]+$') { [void]$script:ArchTasks.Add($tok) } }
        $script:ArchLine = $ln
        if (-not $script:ArchTasks.Count) { Add-Err $Name $ln "'Điều chỉnh' cần task điều chỉnh kiến trúc (T<n>) đứng trước task tính năng" }
    }
    if ($kl -ceq 'Cần thiết kế lại') {
        $pre = Get-Field $block 'Feature tiền đề'
        if ($pre) { $pre = ($pre.Replace('`', '').Trim() -replace '[ \t].*$', '') }
        if (-not $pre) { Add-Err $Name $ln "Kết luận 'Cần thiết kế lại' cần 'Feature tiền đề:' (slug feature refactor chạy trước)"; return }
        if (-not $Root) { return }
        $fz = Join-Path $Root "docs\features\$pre\freeze.ini"
        $done = $false
        if (Test-Path -LiteralPath $fz -PathType Leaf) { $cur = Get-Section (Read-Ini $fz) 'current'; $done = $cur -and (Get-IniValue $cur 'done_at') }
        if (-not $done) { Add-Err $Name $ln "feature tiền đề '$pre' chưa hoàn thành — thiết kế lại kiến trúc (pipeline Refactor) xong trước, feature này chờ" }
    }
}

function Set-NeedReviews {
    # Review bắt buộc trước checkpoint kế hoạch, theo loại việc + tác động.
    $p = $script:Pipe
    if (-not $p) { return }
    $lv = @('', 'Thấp', 'Trung bình', 'Cao', 'Nghiêm trọng')
    $add = { param($role, $why) if (-not $script:Reviews.Contains($role)) { $script:Reviews[$role] = $why } }
    if ($p -ceq 'Feature' -or $p -ceq 'Refactor') { & $add 'solution-architect' "Pipeline $p"; & $add 'tech-lead' "Pipeline $p"; & $add 'qc-manager' "Pipeline $p" }
    elseif ($p -ceq 'Sửa lỗi') { & $add 'tech-lead' "Pipeline $p"; & $add 'qc-manager' "Pipeline $p"; if ($script:ImpMax -ge 3) { & $add 'solution-architect' "mức ảnh hưởng $($lv[$script:ImpMax])" } }
    elseif ($p -ceq 'Automation') { & $add 'tech-lead' "Pipeline $p"; & $add 'qc-manager' "Pipeline $p" }
    elseif ($p -ceq 'Thiết kế test') { & $add 'qc-manager' "Pipeline $p" }
    elseif ($p -ceq 'Dọn dẹp') { & $add 'tech-lead' "Pipeline $p" }
    # Loại A mới (hợp đồng pipeline): review bắt buộc ngoài luật chung bên dưới.
    elseif ($p -ceq 'Nâng cấp') {
        & $add 'tech-lead' "Pipeline $p"; & $add 'qc-manager' "Pipeline $p"; & $add 'technical-consultant' "Pipeline $p"
        if ($script:ImpMax -ge 3) { & $add 'solution-architect' "mức ảnh hưởng $($lv[$script:ImpMax])" }
    }
    elseif (@('Migration', 'Gỡ tính năng', 'Hiệu năng') -ccontains $p) { & $add 'solution-architect' "Pipeline $p"; & $add 'tech-lead' "Pipeline $p"; & $add 'qc-manager' "Pipeline $p" }
    elseif ($p -ceq 'Hạ tầng') { & $add 'tech-lead' "Pipeline $p"; & $add 'solution-architect' "Pipeline $p" }
    elseif ($p -ceq 'Sửa dữ liệu') { & $add 'tech-lead' "Pipeline $p"; & $add 'qc-manager' "Pipeline $p" }
    elseif ($p -ceq 'UI từ thiết kế') { & $add 'ui-ux-engineer' "Pipeline $p"; & $add 'tech-lead' "Pipeline $p"; & $add 'qc-manager' "Pipeline $p" }
    elseif ($p -ceq 'Thiết kế UI/UX') { foreach ($r in @('ui-ux-engineer', 'tech-lead', 'qc-manager')) { & $add $r "Pipeline $p" } }
    if ($script:UiUx -ceq 'Có') { & $add 'ui-ux-engineer' 'Đổi UI/UX: Có' }
    if ($script:Tech -ceq 'Có') { & $add 'technical-consultant' 'Công nghệ mới: Có' }
    elseif ($script:ImpMax -ge 3) { & $add 'technical-consultant' "mức ảnh hưởng $($lv[$script:ImpMax])" }
}

function Test-ArchTasks {
    # Task điều chỉnh kiến trúc phải có thật và đứng trước mọi task khác trong bảng Tổng quan: sửa nền trước.
    if (-not $script:ArchTasks.Count) { return }
    $amax = 0; $aid = ''; $isArch = New-Set
    foreach ($id in $script:ArchTasks) {
        $k = $script:TaskOrder.IndexOf($id) + 1
        if (-not $k) { Add-Err 'analysis.md' $script:ArchLine "$id ở 'Điều chỉnh' (mục 6.4) không có trong tasks.md"; continue }
        if ($k -gt $amax) { $amax = $k; $aid = $id }
        [void]$isArch.Add($id)
    }
    $omin = 0; $oid = ''
    for ($i = 0; $i -lt $script:TaskOrder.Count; $i++) { if (-not $isArch.Contains($script:TaskOrder[$i])) { $omin = $i + 1; $oid = $script:TaskOrder[$i]; break } }
    if ($amax -and $omin -and $amax -gt $omin) { Add-Err 'tasks.md' 0 "task điều chỉnh kiến trúc $aid phải đứng trước task tính năng $oid trong bảng Tổng quan (mục 6.4: sửa nền trước)" }
}

function Test-ReviewFile([string]$Feature, [string]$Role, [string]$Why) {
    # File review (templates/review.md): "**Kết luận:** ĐẠT | CHƯA ĐẠT" + bảng Phát hiện (Mức S1–S4, Trạng thái).
    # S1 phải "Đã xử lý"; S2 "Đã xử lý" hoặc "Chấp nhận — user đồng ý ..." (user chấp nhận rủi ro).
    $name = "reviews/$Role.md"; $path = Join-Path $Feature "reviews\$Role.md"
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { Add-Err $name 0 "thiếu review của $Role ($Why) — theo templates/review.md"; return }
    $lines = [IO.File]::ReadAllLines($path, $Utf8)
    $kl = Get-OptVal (Get-Field $lines 'Kết luận')
    if ($kl -ceq 'CHƯA ĐẠT') { Add-Err $name 0 'Kết luận CHƯA ĐẠT — xử lý phát hiện rồi review lại' }
    elseif ($kl -cne 'ĐẠT') { Add-Err $name 0 "thiếu '**Kết luận:** ĐẠT | CHƯA ĐẠT'" }
    $sec = Find-Section $lines 'Phát hiện'
    if (-not $sec) { Add-Err $name 0 "thiếu mục '## Phát hiện' (bảng # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái)"; return }
    $t = Get-Table $lines $sec[0] $sec[1]
    $lc = Get-Col $t.Header 'Mức'; $sc = Get-Col $t.Header 'Trạng thái'; $pc = Get-Col $t.Header 'Phát hiện'
    if ($t.Header -and ($lc -lt 0 -or $sc -lt 0)) { Add-Err $name ($sec[0] + 1) "bảng Phát hiện thiếu cột 'Mức' hoặc 'Trạng thái'"; return }
    foreach ($r in $t.Rows) {
        $lv = Get-Cell $r.Cells $lc; $st = Get-Cell $r.Cells $sc; $what = Get-Cell $r.Cells $pc
        if (-not $lv -and -not $what) { continue }
        if ($lv -cnotmatch '^S[1-4]$') { Add-Err $name $r.Line "mức '$lv' không hợp lệ (S1–S4)"; continue }
        if ($lv -ceq 'S1' -and -not $st.StartsWith('Đã xử lý', [StringComparison]::Ordinal)) { Add-Err $name $r.Line "S1 chưa xử lý: $what" }
        if ($lv -ceq 'S2' -and -not $st.StartsWith('Đã xử lý', [StringComparison]::Ordinal) -and
            -not ($st.StartsWith('Chấp nhận', [StringComparison]::Ordinal) -and $st -cmatch 'user (yêu cầu|quyết định|đồng ý)')) {
            Add-Err $name $r.Line "S2 chưa xử lý (hoặc chưa có 'Chấp nhận — user đồng ý ...'): $what"
        }
    }
}

function Test-WorkPlan([string]$Feature) {
    # Kế hoạch tổng (agent analyst): mọi việc đang làm có hạng mục, thứ tự, phụ thuộc trong docs/work-plan.md.
    $root = Find-Project $Feature
    if (-not $root) { return }
    $slug = Split-Path (Resolve-Path -LiteralPath $Feature).Path -Leaf
    $wp = Join-Path $root 'docs\work-plan.md'
    if (-not (Test-Path -LiteralPath $wp -PathType Leaf)) { Add-Err 'docs/work-plan.md' 0 'không có kế hoạch tổng — agent analyst lập theo templates/work-plan.md trước checkpoint' }
    # Dòng bảng chứa nguyên slug: hai bên không phải [a-z0-9-] (so-du-v2 không thoả so-du).
    elseif (-not @([IO.File]::ReadAllLines($wp, $Utf8) | Where-Object { $_ -match '^[ \t]*\|' -and $_ -cmatch ('(?<![a-z0-9-])' + [regex]::Escape($slug) + '(?![a-z0-9-])') }).Count) {
        Add-Err 'docs/work-plan.md' 0 "chưa có hạng mục cho $slug — agent analyst cập nhật"
    }
}

function Test-Gates([string]$Feature, [string]$Stage) {
    $root = Find-Project $Feature
    if ($Stage -eq 'plan') {
        Test-WorkPlan $Feature
        foreach ($role in $script:Reviews.Keys) { Test-ReviewFile $Feature $role $script:Reviews[$role] }
        Test-ReviewFile $Feature 'reviewer-plan' 'cổng kế hoạch, bắt buộc'
        $rp = Join-Path $Feature 'reviews\reviewer-plan.md'
        if (Test-Path -LiteralPath $rp -PathType Leaf) {
            $at = (Get-Item -LiteralPath $rp).LastWriteTimeUtc
            $refs = @('analysis.md', 'acceptance.md', 'tasks.md') + @($script:Reviews.Keys | ForEach-Object { "reviews/$_.md" })
            # Đã freeze và acceptance còn đúng hash: freeze chỉ chạy khi kiểm này PASS, freeze tự ghi lại acceptance.md
            # (DRAFT → FROZEN) và tasks.md đổi theo tiến độ triển khai → verify không so thời gian nữa (B: FAIL giả sau
            # freeze). Lệnh freeze ($script:GatesStrict) chỉ bỏ acceptance.md: đóng băng lại không bỏ qua kế hoạch sửa sau review.
            $gfz = Join-Path $Feature 'freeze.ini'; $gacc = Join-Path $Feature 'acceptance.md'
            if ((Test-Path -LiteralPath $gfz -PathType Leaf) -and (Test-Path -LiteralPath $gacc -PathType Leaf)) {
                $gcur = Get-Section (Read-Ini $gfz) 'current'
                if ($gcur -and (Get-Sha $gacc) -ceq (Get-IniValue $gcur 'acceptance')) {
                    $refs = if ($script:GatesStrict) { @($refs | Where-Object { $_ -cne 'acceptance.md' }) } else { @() }
                }
            }
            foreach ($f in $refs) {
                $p = Join-Path $Feature $f
                if ((Test-Path -LiteralPath $p -PathType Leaf) -and (Get-Item -LiteralPath $p).LastWriteTimeUtc -gt $at) {
                    Add-Err 'reviews/reviewer-plan.md' 0 "cũ hơn $f — reviewer soát lại kế hoạch trên phiên bản cuối"
                }
            }
        }
    }
    else {
        Test-ReviewFile $Feature 'reviewer-done' 'cổng hoàn thành, bắt buộc'
        $rd = Join-Path $Feature 'reviews\reviewer-done.md'
        if ((Test-Path -LiteralPath $rd -PathType Leaf) -and $root) {
            $at = (Get-Item -LiteralPath $rd).LastWriteTimeUtc
            foreach ($p in (Sort-Ordinal ($script:ChangedPaths | Select-Object -Unique))) {
                if (-not $p) { continue }
                $f = Join-Path $root $p
                if ((Test-Path -LiteralPath $f -PathType Leaf) -and (Get-Item -LiteralPath $f).LastWriteTimeUtc -gt $at) {
                    Add-Err 'reviews/reviewer-done.md' 0 "cũ hơn $p — reviewer đánh giá lại trên phiên bản cuối"
                }
            }
        }
    }
}

# ---------- loại pipeline, chạy trên môi trường thật, báo cáo (loại B) ----------

function Get-PipeOf([string]$Feature) {
    # Giá trị Pipeline ở mục 2 của analysis.md (rỗng nếu chưa có) — chọn bộ kiểm theo loại việc.
    $p = Join-Path $Feature 'analysis.md'
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { return '' }
    $lines = [IO.File]::ReadAllLines($p, $Utf8)
    $sec = Find-Section $lines '2. Phạm vi'
    if (-not $sec) { return '' }
    Get-OptVal (Get-Field $lines[$sec[0]..($sec[1] - 1)] 'Pipeline')
}

function Test-RowEmpty($Cells) { foreach ($c in $Cells) { if ($c) { return $false } }; $true }

function Test-HasContent($Lines, $Sec) {
    # Mục báo cáo có nội dung thật: dòng chữ (không tính heading, gạch đầu dòng rỗng, comment <!-- -->) hoặc dòng dữ liệu
    # bảng có ô không rỗng — header bảng không tính (bảng template chưa điền là mục rỗng).
    $inc = $false; $hdr = $false
    for ($i = $Sec[0] + 1; $i -lt $Sec[1]; $i++) {
        $t = Trim-Ws $Lines[$i]
        if ($inc) { if ($t.Contains('-->')) { $inc = $false }; continue }
        if ($t.StartsWith('<!--', [StringComparison]::Ordinal)) { if (-not $t.Contains('-->')) { $inc = $true }; continue }
        $c = Get-Cells $Lines[$i]
        if ($null -ne $c) {
            if (Test-Separator $c) { continue }
            if (-not $hdr) { $hdr = $true; continue }
            if (-not (Test-RowEmpty $c)) { return $true }
            continue
        }
        $hdr = $false
        if (-not $t -or $t -eq '-' -or $t.StartsWith('#')) { continue }
        return $true
    }
    $false
}

$ProdRunCols = @('Lần', 'Môi trường', 'Lệnh / script', 'User duyệt', 'Kết quả', 'Đối soát')

function Test-ProdRuns([string]$Feature, [string]$Pipe) {
    # prod-runs.md: mỗi lần chạy trên môi trường thật một dòng, user duyệt từng lần (nguyên văn), có kết quả + đối soát.
    $name = 'prod-runs.md'; $path = Join-Path $Feature 'prod-runs.md'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        Add-Err $name 0 "không tồn tại — Pipeline $Pipe chạy trên môi trường thật: điều phối viên ghi mỗi lần chạy (Lần | Môi trường | Lệnh / script | User duyệt | Kết quả | Đối soát)"; return
    }
    $lines = [IO.File]::ReadAllLines($path, $Utf8)
    $t = Get-Table $lines 0 $lines.Count
    if (-not $t.Header) { Add-Err $name 0 'thiếu bảng (Lần | Môi trường | Lệnh / script | User duyệt | Kết quả | Đối soát)'; return }
    $idx = New-Object 'int[]' $ProdRunCols.Count; $miss = $false
    for ($j = 0; $j -lt $ProdRunCols.Count; $j++) {
        $idx[$j] = Get-Col $t.Header $ProdRunCols[$j]
        if ($idx[$j] -lt 0) { Add-Err $name 0 "bảng thiếu cột '$($ProdRunCols[$j])'"; $miss = $true }
    }
    if ($miss) { return }
    $rows = 0
    foreach ($r in $t.Rows) {
        if (Test-RowEmpty $r.Cells) { continue }
        $rows++
        for ($j = 0; $j -lt $ProdRunCols.Count; $j++) { if (-not (Get-Cell $r.Cells $idx[$j])) { Add-Err $name $r.Line "thiếu '$($ProdRunCols[$j])'" } }
        $u = Get-Cell $r.Cells $idx[3]
        if ($u -and $u -cnotmatch '^user duyệt [0-9]{4}-[0-9]{2}-[0-9]{2}: ".+"$') { Add-Err $name $r.Line "'User duyệt' phải dạng user duyệt <yyyy-mm-dd>: `"<nguyên văn>`" (duyệt từng lần)" }
    }
    if (-not $rows) { Add-Err $name 0 'chưa có lần chạy nào — mỗi lần chạy trên môi trường thật một dòng' }
}

function Get-FlowGateNames([string]$FlowPath, [string]$Pipe) {
    $allow = [ordered]@{ 'chay-that' = $true; build = $true; dang = $true; 'changelog-project' = $true; don = $true; release = $true }
    if (-not (Test-Path -LiteralPath $FlowPath -PathType Leaf)) { return $allow }
    foreach ($l in [IO.File]::ReadAllLines($FlowPath, $Utf8)) {
        $t = Trim-Ws $l
        if (-not $t -or $t.StartsWith('#')) { continue }
        if ($t.IndexOf('|') -lt 0) { continue }
        $c = $t.Split('|'); if ($c.Count -ne 11) { continue }
        if ((Trim-Ws $c[0]) -cne $Pipe) { continue }
        foreach ($i in 5, 6) {
            $g = Trim-Ws $c[$i]; if (-not $g -or $g -ceq '-') { continue }
            foreach ($gt in ($g.Split(','))) {
                $gt = $gt.Trim()
                if ($gt.StartsWith('checkpoint:', [StringComparison]::Ordinal)) { $allow[$gt.Substring(11)] = $true }
                elseif ($allow.Contains($gt)) { $allow[$gt] = $true }
            }
        }
    }
    $allow
}

function Test-Checkpoints([string]$Feature) {
    $path = Join-Path $Feature 'checkpoints.md'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return }
    $name = 'checkpoints.md'
  $pipe = $script:Pipe; if (-not $pipe) { $pipe = Get-PipeOf $Feature }
    if (-not $pipe) { $pipe = Get-SlugPipe (Split-Path (Resolve-Path -LiteralPath $Feature).Path -Leaf) }
    $flowPath = Join-Path $Feature 'flow.conf'
    if (-not (Test-Path -LiteralPath $flowPath -PathType Leaf)) { $flowPath = $NxFlow }
    $allow = Get-FlowGateNames $flowPath $pipe
    $lines = [IO.File]::ReadAllLines($path, $Utf8)
    $t = Get-Table $lines 0 $lines.Count
    if (-not $t.Header) { Add-Err $name 0 'thiếu bảng (Checkpoint | Kết quả | Ngày | Ghi chú)'; return }
    $cc = Get-Col $t.Header 'Checkpoint'; $rc = Get-Col $t.Header 'Kết quả'; $dc = Get-Col $t.Header 'Ngày'; $gc = Get-Col $t.Header 'Ghi chú'
    if ($cc -lt 0 -or $rc -lt 0 -or $dc -lt 0 -or $gc -lt 0) { Add-Err $name 0 'bảng thiếu cột Checkpoint, Kết quả, Ngày hoặc Ghi chú'; return }
    $resOk = @('user duyệt', 'user không duyệt', 'điều phối viên xong')
    foreach ($r in $t.Rows) {
        if (Test-RowEmpty $r.Cells) { continue }
        $ck = Get-Cell $r.Cells $cc; $res = Get-Cell $r.Cells $rc; $dt = Get-Cell $r.Cells $dc
        if ($resOk -cnotcontains $res) { Add-Err $name $r.Line "Kết quả '$res' không hợp lệ (user duyệt | user không duyệt | điều phối viên xong)" }
        if ($dt -cnotmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') { Add-Err $name $r.Line "Ngày '$dt' không hợp lệ (yyyy-mm-dd)" }
        if (-not $ck -or -not $allow.Contains($ck)) { Add-Err $name $r.Line "Checkpoint '$ck' không hợp lệ cho Pipeline $pipe" }
    }
}

function Test-Report([string]$Feature, [string]$Pipe0) {
    # Việc loại B — đầu ra là báo cáo (verify --stage report): analysis.md chỉ cần mục 1–3 (Phân tích: đầy đủ như verify
    # plan); report.md đủ các mục ## bắt buộc của loại, mỗi mục có nội dung, không còn placeholder; vài mục phải là bảng.
    $ap = Join-Path $Feature 'analysis.md'
    if ($Pipe0 -ceq 'Phân tích') { Test-Analysis $ap }
    else {
        $lines = Read-Lines $ap
        if ($null -ne $lines) {
            Test-Placeholders 'analysis.md' $lines
            $keys = @('1. Mục tiêu', '2. Phạm vi', '3. '); $names = @('1. Mục tiêu', '2. Phạm vi', '3. Góc nhìn người dùng')
            for ($i = 0; $i -lt 3; $i++) {
                $sec = Find-Section $lines $keys[$i]
                if (-not $sec) { Add-Err 'analysis.md' 0 ("thiếu mục '## $($names[$i])'" + $(if ($i -eq 2) { ' (người đọc báo cáo: ai đọc, đọc để quyết định gì)' } else { '' })) }
                elseif (-not (Test-HasContent $lines $sec)) { Add-Err 'analysis.md' ($sec[0] + 1) "mục '$($names[$i])' trống" }
            }
            Test-ScopeFields 'analysis.md' $lines (Split-Path (Resolve-Path -LiteralPath $Feature).Path -Leaf)
        }
    }
    $rp = Join-Path $Feature 'report.md'
    if ($Pipe0 -cne 'Phân tích' -and -not (Test-Path -LiteralPath $rp -PathType Leaf)) { Add-Err 'report.md' 0 'không tồn tại — viết theo template báo cáo của Pipeline' }
    $p = $script:Pipe
    if ($p -and $ReportSections.Contains($p) -and $Pipe0 -cne 'Phân tích' -and (Test-Path -LiteralPath $rp -PathType Leaf)) {
        $name = 'report.md'; $lines = [IO.File]::ReadAllLines($rp, $Utf8)
        Test-Placeholders $name $lines
        foreach ($s in $ReportSections[$p]) {
            $sec = Find-Section $lines $s
            if (-not $sec) { Add-Err $name 0 "thiếu mục '## $s' (bắt buộc cho Pipeline $p)"; continue }
            $ln = $sec[0] + 1
            if (-not (Test-HasContent $lines $sec)) { Add-Err $name $ln "mục '$s' trống"; continue }
            $t = Get-Table $lines $sec[0] $sec[1]
            if ($p -ceq 'Sự cố' -and $s -ceq 'Action items') {
                $c = Get-Col $t.Header 'Hạng mục'
                if (-not $t.Header -or $c -lt 0) { Add-Err $name $ln "mục 'Action items' phải là bảng có cột 'Hạng mục'"; continue }
                foreach ($r in $t.Rows) { if (-not (Test-RowEmpty $r.Cells) -and -not (Get-Cell $r.Cells $c)) { Add-Err $name $r.Line "action item thiếu 'Hạng mục'" } }
            }
            elseif (($p -ceq 'Review' -or $p -ceq 'Audit bảo mật') -and $s -ceq 'Phát hiện') {
                $c = Get-Col $t.Header 'Mức'
                if (-not $t.Header -or $c -lt 0) { Add-Err $name $ln "mục 'Phát hiện' phải là bảng có cột 'Mức' (S1–S4)"; continue }
                foreach ($r in $t.Rows) {
                    $v = Get-Cell $r.Cells $c
                    if (-not (Test-RowEmpty $r.Cells) -and $v -cnotmatch '^S[1-4]$') { Add-Err $name $r.Line "mức '$v' không hợp lệ (S1–S4)" }
                }
            }
            elseif ($p -ceq 'Review' -and $s -ceq 'Kết luận') {
                $v = Get-OptVal (Get-Field $lines[$sec[0]..($sec[1] - 1)] 'Kết luận')
                if ($v -cne 'ĐẠT' -and $v -cne 'CHƯA ĐẠT') { Add-Err $name $ln "mục 'Kết luận' thiếu '**Kết luận:** ĐẠT | CHƯA ĐẠT'" }
            }
            elseif ($p -ceq 'Kiểm thử' -and $s -ceq 'Kết quả') {
                if (-not $t.Header) { Add-Err $name $ln "mục 'Kết quả' phải là bảng có cột 'PASS', 'FAIL', 'BLOCKED'"; continue }
                foreach ($c in @('PASS', 'FAIL', 'BLOCKED')) { if ((Get-Col $t.Header $c) -lt 0) { Add-Err $name $ln "bảng 'Kết quả' thiếu cột '$c'" } }
            }
            elseif ($p -ceq 'Lập kế hoạch' -and $s -ceq 'Ước lượng') {
                $c = Get-Col $t.Header 'Căn cứ'
                if (-not $t.Header -or $c -lt 0) { Add-Err $name $ln "mục 'Ước lượng' phải là bảng có cột 'Căn cứ'"; continue }
                foreach ($r in $t.Rows) { if (-not (Test-RowEmpty $r.Cells) -and -not (Get-Cell $r.Cells $c)) { Add-Err $name $r.Line "ước lượng '$($r.Cells[0])' thiếu 'Căn cứ'" } }
            }
        }
    }
    if ($Pipe0 -ceq 'Release') { Test-ProdRuns $Feature $Pipe0 }
    Test-ReviewFile $Feature 'reviewer-done' 'cổng hoàn thành, bắt buộc'
    $rd = Join-Path $Feature 'reviews\reviewer-done.md'
    if (Test-Path -LiteralPath $rd -PathType Leaf) {
        $at = (Get-Item -LiteralPath $rd).LastWriteTimeUtc
        # Release: reviewer-done soát sau lần chạy trên môi trường thật cuối cùng.
        $cmp = @('report.md', 'analysis.md'); if ($Pipe0 -ceq 'Release') { $cmp += 'prod-runs.md' }
        foreach ($f in $cmp) {
            $fp = Join-Path $Feature $f
            if ((Test-Path -LiteralPath $fp -PathType Leaf) -and (Get-Item -LiteralPath $fp).LastWriteTimeUtc -gt $at) {
                Add-Err 'reviews/reviewer-done.md' 0 "cũ hơn $f — reviewer đánh giá lại trên phiên bản cuối"
            }
        }
    }
    Test-WorkPlan $Feature
    Test-Handoff $Feature
    foreach ($w in (Get-ReviewsUnknown $Feature)) { $Warnings.Add($w) }
}

# ---------- handoff + reviews/ lạ (R19, R19b, R22, BR-11…BR-13, BR-15) ----------
$AgentsFive = @('analyst', 'implementer', 'qc-engineer', 'verifier', 'reviewer')
$Lenses = @('solution-architect', 'technical-consultant', 'qc-manager', 'tech-lead', 'ui-ux-engineer', 'security-auditor')

function Get-DirNames([string]$Dir, [string]$Ext) {
    # Tên file trong thư mục theo thứ tự glob của bản sh (LC_ALL=C): file không bắt đầu bằng '.' trước, rồi file '.'; $Ext = đuôi bắt buộc (phân biệt hoa/thường, như glob).
    $all = @(Get-ChildItem -LiteralPath $Dir -File -Force | ForEach-Object { $_.Name } | Where-Object { -not $Ext -or $_.EndsWith($Ext, [StringComparison]::Ordinal) })
    $a = @($all | Where-Object { -not $_.StartsWith('.') }); $b = @($all | Where-Object { $_.StartsWith('.') -and $_ -cne '.' -and -not $_.StartsWith('..') })
    if ($Ext) { $b = @() }   # glob *.md của bản sh không lấy file '.'
    , @((Sort-Ordinal $a) + (Sort-Ordinal $b) | Where-Object { $_ })
}

function Test-Handoff([string]$Feature) {
    # Một file handoff/<ID>.md (có mặt mới kiểm — thiếu handoff không lỗi, U4): ≤ 30 dòng, Agent:/Bước:, 4 mục, Agent: = chủ bước
    # theo flow.conf (task T<n>: cột Agent của tasks.md), Tạo bù: <1 trong 6 agent> <ngày>, Ghi hộ: điều phối viên <ngày> (host chặn).
    # Dòng trong comment HTML (ghi chú của template) bỏ qua.
    $hd = Join-Path $Feature 'handoff'
    if (-not (Test-Path -LiteralPath $hd -PathType Container)) { return }
    $pipe = Get-PipeOf $Feature; $rows = $null
    if ($pipe -and (Test-Path -LiteralPath $NxFlow -PathType Leaf)) { $rows = @((Get-NxRows $pipe $Feature).Rows) }
    $tp = Join-Path $Feature 'tasks.md'; $tl = if (Test-Path -LiteralPath $tp -PathType Leaf) { [IO.File]::ReadAllLines($tp, $Utf8) } else { $null }
    foreach ($fn in (Get-DirNames $hd '.md')) {
        $name = "handoff/$fn"; $id = $fn.Substring(0, $fn.Length - 3)
        $lines = [IO.File]::ReadAllLines((Join-Path $hd $fn), $Utf8)
        if ($lines.Count -gt 30) { Add-Err $name 0 "$($lines.Count) dòng, vượt 30 dòng (handoff chỉ ghi quyết định, file đã ghi, điều agent sau cần biết, câu hỏi mở)" }
        $tag = ''
        if ($null -ne $tl -and $id -cmatch '^T[0-9]+$') {
            $sec = Find-Section $tl 'Tổng quan'
            if ($sec) { $t = Get-Table $tl $sec[0] $sec[1]; $ac = Get-Col $t.Header 'Agent'; if ($ac -ge 0) { foreach ($r in $t.Rows) { if ((Get-Cell $r.Cells 0) -ceq $id) { $tag = Get-Cell $r.Cells $ac } } } }
        }
        $cm = $false; $ag = $null; $st = $null; $h = New-Set
        foreach ($l in $lines) {
            $s = $l
            if ($cm) { $p = $s.IndexOf('-->', [StringComparison]::Ordinal); if ($p -lt 0) { continue }; $s = $s.Substring($p + 3); $cm = $false }
            while (($p = $s.IndexOf('<!--', [StringComparison]::Ordinal)) -ge 0) {
                $q = $s.IndexOf('-->', $p + 4, [StringComparison]::Ordinal)
                if ($q -ge 0) { $s = $s.Substring(0, $p) + $s.Substring($q + 3) } else { $s = $s.Substring(0, $p); $cm = $true }
            }
            $t = Trim-Ws $s
            if ($t.StartsWith('Agent:', [StringComparison]::Ordinal) -and $null -eq $ag) { $ag = Trim-Ws $t.Substring(6); continue }
            if ($t.StartsWith('Bước:', [StringComparison]::Ordinal) -and $null -eq $st) { $st = Trim-Ws $t.Substring(5); continue }
            if ($t.StartsWith('Tạo bù:', [StringComparison]::Ordinal)) {
                $v = Trim-Ws $t.Substring(7)
                if (-not ($v -cmatch '^[a-z-]+ [0-9]{4}-[0-9]{2}-[0-9]{2}$' -and $AgentsFive -ccontains $v.Split(' ')[0])) {
                    Add-Err $name 0 "Tạo bù '$v' không hợp lệ — dạng 'Tạo bù: <agent> <yyyy-mm-dd>', agent là một trong $($AgentsFive -join ' ') (R19b)"
                }
                continue
            }
            if ($t.StartsWith('Ghi hộ:', [StringComparison]::Ordinal)) {
                $v = Trim-Ws $t.Substring(7)
                if ($v -cnotmatch '^điều phối viên [0-9]{4}-[0-9]{2}-[0-9]{2} \(host chặn\)$') {
                    Add-Err $name 0 "dòng Ghi hộ '$v' sai dạng — phải là 'Ghi hộ: điều phối viên <yyyy-mm-dd> (host chặn)' (BR-15)"
                }
                continue
            }
            [void]$h.Add($t)
        }
        if (-not $ag) { Add-Err $name 0 "thiếu dòng 'Agent:' (agent làm bước — templates/handoff.md)" }
        if (-not $st) { Add-Err $name 0 "thiếu dòng 'Bước:' (ID bước theo flow.conf)" }
        foreach ($hh in @('Quyết định', 'File đã ghi', 'Agent sau cần biết', 'Câu hỏi mở')) { if (-not $h.Contains("## $hh")) { Add-Err $name 0 "thiếu mục '## $hh'" } }
        if ($null -eq $rows) { continue }
        $own = New-Object System.Collections.ArrayList
        foreach ($r in $rows) {
            if ($r.Hof -ceq '-') { continue }
            $re = '^' + ($r.Hof.Replace('.', '[.]')).Replace('T<n>', 'T[0-9]+') + '$'
            if ("handoff/$id.md" -cnotmatch $re) { continue }
            $v = if ($r.Id -ceq 'T<n>' -and $tag) { $tag } else { $r.Who }
            if (-not $own.Contains($v)) { [void]$own.Add($v) }
        }
        if (-not $own.Count) { if ($rows.Count) { Add-Err $name 0 "không khớp bước nào của Pipeline $pipe trong flow.conf (tên handoff = handoff/<ID bước>.md)" }; continue }
        if ($ag -and -not $own.Contains($ag)) { Add-Err $name 0 "Agent '$ag' không phải chủ bước ($($own -join ' | '))" }
    }
}

function Get-ReviewsUnknown([string]$Feature) {
    # Mỗi file lạ trong reviews/ một dòng (R22, BR-13): không phải <lăng kính>.md, reviewer-plan.md, reviewer-done.md.
    $rd = Join-Path $Feature 'reviews'
    if (-not (Test-Path -LiteralPath $rd -PathType Container)) { return }
    $ok = $Lenses + @('reviewer-plan', 'reviewer-done')
    $names = Get-DirNames $rd ''
    $names | Where-Object { -not ($_.EndsWith('.md', [StringComparison]::Ordinal) -and $ok -ccontains $_.Substring(0, $_.Length - 3)) } |
        ForEach-Object { "reviews/${_}: file lạ — reviews/ chỉ chứa <lăng kính>.md, reviewer-plan.md, reviewer-done.md (ghi output đúng đường dẫn của dòng NEXT)" }
}

function Test-Impact {
    # Mỗi phụ thuộc bị ảnh hưởng phải có bằng chứng tìm và được xử lý: task cập nhật (T<n>) hoặc
    # scenario regression (TS-<n>) có thật. Tách token theo ký tự ngoài [A-Za-z0-9-] để giống bản awk.
    foreach ($r in $script:Impact) {
        if (-not $r.Change) { Add-Err 'analysis.md' $r.Line "dòng ảnh hưởng thiếu 'Thay đổi'"; continue }
        $c = $r.Change
        if (-not $r.Ev) { Add-Err 'analysis.md' $r.Line "'$c' thiếu bằng chứng tìm phụ thuộc" }
        if ($c.StartsWith('Không', [StringComparison]::Ordinal)) { continue }
        $ids = @($r.Handle -split '[^A-Za-z0-9-]+' | Where-Object { $_ -cmatch '^(TS-[0-9]+|T[0-9]+)$' })
        if (-not $ids.Count) { Add-Err 'analysis.md' $r.Line "'$c' chưa có task cập nhật hoặc scenario regression (T<n>/TS-<n>) ở cột Xử lý"; continue }
        foreach ($id in $ids) {
            $ok = if ($id.StartsWith('TS-')) { $script:ScenarioIds.Contains($id) } else { $script:TaskSet.Contains($id) }
            if (-not $ok) { Add-Err 'analysis.md' $r.Line "$id ở cột Xử lý không tồn tại" }
        }
    }
}

function Test-Analysis([string]$Path) {
    $script:ReqIds = New-Set
    $lines = Read-Lines $Path
    if ($null -eq $lines) { return }
    $name = Leaf $Path
    Test-Placeholders $name $lines
    foreach ($s in $AnalysisSections) { if (-not (Find-Section $lines $s)) { Add-Err $name 0 "thiếu mục '## $s'" } }
    $slug = Split-Path (Split-Path (Resolve-Path -LiteralPath $Path).Path -Parent) -Leaf
    Test-ScopeFields $name $lines $slug

    # Góc nhìn người dùng: mỗi nhu cầu U<n> là câu chuyện người dùng + cách người dùng thấy là thành công.
    $needs = [ordered]@{}
    $sec = Find-Section $lines '3.2 Nhu cầu' 3
    if (Find-Section $lines '3. Góc nhìn người dùng') {
        if (-not $sec) { Add-Err $name 0 "thiếu mục '### 3.2 Nhu cầu' (bảng U1, U2... — câu chuyện người dùng)" }
        else {
            $t = Get-Table $lines $sec[0] $sec[1]
            $st = Get-Col $t.Header 'Câu chuyện'; $ok = Get-Col $t.Header 'Thành công'
            foreach ($r in $t.Rows) {
                $id = $r.Cells[0]
                if ($id -cnotmatch '^U[0-9]+$') { continue }
                if ($needs.Contains($id)) { Add-Err $name $r.Line "trùng ID $id"; continue }
                $needs[$id] = $r.Line
                if (-not (Get-Cell $r.Cells $st)) { Add-Err $name $r.Line "$id thiếu câu chuyện người dùng (Là <vai trò>, tôi muốn <làm gì>, để <đạt gì>)" }
                if (-not (Get-Cell $r.Cells $ok)) { Add-Err $name $r.Line "$id thiếu tiêu chí thành công theo góc nhìn người dùng" }
            }
            if (-not $needs.Count) { Add-Err $name ($sec[0] + 1) 'chưa có nhu cầu người dùng nào (U1, U2...)' }
        }
        Test-Experience $name $lines $needs
    }

    $sec = Find-Section $lines '5. Yêu cầu chi tiết'
    if ($sec) {
        $t = Get-Table $lines $sec[0] $sec[1]
        $ac = Get-Col $t.Header 'Acceptance'; $nc = Get-Col $t.Header 'Nhu cầu'
        if ($t.Header -and $nc -lt 0) { Add-Err $name ($sec[0] + 1) "bảng yêu cầu thiếu cột 'Nhu cầu' (U-id hoặc 'kỹ thuật')" }
        $served = New-Set
        foreach ($r in $t.Rows) {
            $id = $r.Cells[0]
            if ($id -cnotmatch '^R[0-9]+$') { continue }
            if (-not $script:ReqIds.Add($id)) { Add-Err $name $r.Line "trùng ID $id" }
            if (-not (Get-Cell $r.Cells 1)) { Add-Err $name $r.Line "$id thiếu nội dung yêu cầu" }
            if (-not (Get-Cell $r.Cells $ac)) { Add-Err $name $r.Line "$id thiếu acceptance criteria" }
            if ($nc -lt 0) { continue }
            # Yêu cầu truy về nhu cầu người dùng (U-id); yêu cầu thuần kỹ thuật (phi chức năng, hạ tầng) ghi 'kỹ thuật'.
            $cell = Get-Cell $r.Cells $nc
            $us = @([regex]::Matches($cell, '(?<![A-Za-z0-9_])U[0-9]+(?![A-Za-z0-9_])') | ForEach-Object { $_.Value })
            if (-not $us.Count -and -not $cell.Contains('kỹ thuật')) { Add-Err $name $r.Line "$id chưa gắn nhu cầu người dùng (U-id) hoặc 'kỹ thuật'" }
            foreach ($u in $us) {
                if (-not $needs.Contains($u)) { Add-Err $name $r.Line "$id tham chiếu $u không có trong mục 3.2" } else { [void]$served.Add($u) }
            }
        }
        if (-not $script:ReqIds.Count) { Add-Err $name ($sec[0] + 1) 'không có requirement nào (R1, R2...)' }
        foreach ($u in $needs.Keys) { if (-not $served.Contains($u)) { Add-Err $name $needs[$u] "$u chưa có yêu cầu nào (R) đáp ứng" } }
    }

    # Phân tích theo tầng: đầu vào = yêu cầu + code base hiện tại (6.0); mỗi tầng ghi Hiện tại (rút từ code) và
    # Theo yêu cầu. Việc không có code ghi 'Không áp dụng — <lý do>', không để trống.
    if (Find-Section $lines '6. Phân tích theo tầng') {
        foreach ($s in $LayerSections.Keys) {
            $sub = Find-Section $lines $s 3
            if (-not $sub) { Add-Err $name 0 "thiếu mục '### $s'"; continue }
            if (-not (Test-Filled $lines $sub)) { Add-Err $name ($sub[0] + 1) "mục $s trống — phân tích hoặc ghi 'Không áp dụng — <lý do>'"; continue }
            if (Test-NotApplicable $lines $sub) { continue }
            $block = $lines[$sub[0]..($sub[1] - 1)]
            foreach ($f in $LayerSections[$s]) { if (-not (Get-Field $block $f)) { Add-Err $name ($sub[0] + 1) "mục $s thiếu '$f'" } }
        }
        Test-Arch $name $lines (Find-Project (Split-Path $Path -Parent))
    }

    $sec = Find-Section $lines '8. Output đạt được'
    if ($sec) {
        $t = Get-Table $lines $sec[0] $sec[1]
        $oc = Get-Col $t.Header 'Output'; $mc = Get-Col $t.Header 'Đo bằng'; $n = 0
        foreach ($r in $t.Rows) {
            $o = Get-Cell $r.Cells $oc
            if (-not $o) { continue }
            $n++
            if (-not (Get-Cell $r.Cells $mc)) { Add-Err $name $r.Line "output '$o' thiếu cách đo (Đo bằng)" }
        }
        if (-not $n) { Add-Err $name ($sec[0] + 1) 'mục 8 chưa có output nào (Output | Người dùng nhận được | Đo bằng | ...)' }
    }

    Test-SystemImpact $name $lines (Split-Path (Split-Path (Resolve-Path -LiteralPath $Path).Path -Parent) -Leaf)

    $sec = Find-Section $lines '7. Ảnh hưởng kỹ thuật'
    if ($sec) {
        $t = Get-Table $lines $sec[0] $sec[1]
        $ch = Get-Col $t.Header 'Thay đổi'; $ev = Get-Col $t.Header 'Bằng chứng'; $hd = Get-Col $t.Header 'Xử lý'
        if ($ch -lt 0 -or $hd -lt 0) {
            Add-Err $name ($sec[0] + 1) 'thiếu bảng ảnh hưởng (Thay đổi | Phụ thuộc bị ảnh hưởng | Bằng chứng | Xử lý)'
        }
        else {
            foreach ($r in $t.Rows) {
                [void]$script:Impact.Add(@{ Line = $r.Line; Change = (Get-Cell $r.Cells $ch); Ev = (Get-Cell $r.Cells $ev); Handle = (Get-Cell $r.Cells $hd) })
            }
            if (-not $script:Impact.Count) { Add-Err $name ($sec[0] + 1) "bảng ảnh hưởng trống — không đụng phần có sẵn thì ghi 1 dòng 'Không ảnh hưởng phần có sẵn' kèm bằng chứng" }
        }
    }

    # Không tự giả định: giả định phải có xác nhận (nguồn hoặc user + ngày); thiếu thông tin thì hỏi user kèm đề xuất trả lời.
    $sec = Find-Section $lines '10. Giả định'
    if ($sec) {
        for ($i = $sec[0] + 1; $i -lt $sec[1]; $i++) {
            if ($lines[$i] -match '^[ \t]*[-*][ \t]+[^ \t]') {
                Add-Err $name ($i + 1) "giả định phải ghi trong bảng có cột 'Xác nhận' (nguồn hoặc user + ngày) — chưa xác nhận thì chuyển thành câu hỏi ở mục 12"
            }
        }
        $t = Get-Table $lines $sec[0] $sec[1]
        $gc = Get-Col $t.Header 'Giả định'; $xc = Get-Col $t.Header 'Xác nhận'
        foreach ($r in $t.Rows) {
            $g = Get-Cell $r.Cells $gc
            if (-not $g) { continue }
            $x = Get-Cell $r.Cells $xc
            if (-not $x) { Add-Err $name $r.Line "giả định chưa được xác nhận: $g — hỏi user (mục 12), không tự giả định" }
            elseif ($x -cnotmatch $ConfirmRx) { Add-Err $name $r.Line "xác nhận '$x' không chỉ ra nguồn (R-id, Jira key, link, file) hay 'user ... YYYY-MM-DD'" }
        }
    }

    $sec = Find-Section $lines '12. Câu hỏi mở'
    if ($sec) {
        $t = Get-Table $lines $sec[0] $sec[1]
        $qc = Get-Col $t.Header 'Câu hỏi'; $pc = Get-Col $t.Header 'Đề xuất'; $ans = Get-Col $t.Header 'Trả lời'
        if ($t.Header -and $pc -lt 0) { Add-Err $name ($sec[0] + 1) "bảng câu hỏi mở thiếu cột 'Đề xuất trả lời'" }
        foreach ($r in $t.Rows) {
            $q = Get-Cell $r.Cells $qc
            if (-not $q) { continue }
            if ($pc -ge 0 -and -not (Get-Cell $r.Cells $pc)) { Add-Err $name $r.Line "câu hỏi mở thiếu đề xuất trả lời (2–4 phương án, khuyến nghị đứng đầu): $q" }
            if (-not (Get-Cell $r.Cells $ans)) { Add-Err $name $r.Line "câu hỏi mở chưa có trả lời của user: $q" }
        }
    }

    $acc = Join-Path (Split-Path $Path -Parent) 'acceptance.md'
    $version = if (Test-Path -LiteralPath $acc -PathType Leaf) { Get-Version ([IO.File]::ReadAllText($acc, $Utf8)) } else { $null }
    if ($version -and [int]$version.Substring(1) -gt 1) {
        $sec = Find-Section $lines '13. Lần làm trước'
        if (-not $sec) { Add-Err $name 0 "thiếu mục '## 13. Lần làm trước' (acceptance ${version}: bắt đầu lại phải ghi yêu cầu ban đầu + ví dụ sai)" }
        else {
            $block = $lines[$sec[0]..($sec[1] - 1)]
            foreach ($f in $ReworkFields) { if (-not (Get-Field $block $f)) { Add-Err $name ($sec[0] + 1) "mục 13 thiếu '$f'" } }
        }
    }
    Set-NeedReviews
}

# ---------- acceptance.md ----------

$ScenarioFields = @('Nguồn', 'Loại', 'Severity', 'Area', 'Chuẩn bị môi trường', 'Dữ liệu kiểm thử', 'Cách verify', 'Bằng chứng phải nộp', 'Dọn dẹp')
$ScenarioTypes = @('happy', 'alternative', 'edge', 'boundary', 'error', 'regression', 'non-functional', 'review')
# Mã kỹ thuật thiết kế test (skill sj96-test-design): phân vùng, biên, bảng quyết định, chuyển trạng thái, pairwise, error guessing, luồng use case.
$TechCodes = @('EP', 'BVA', 'DT', 'ST', 'PW', 'EG', 'UC')

function Get-ReqIds([string]$Path) {
    # Chỉ lấy R-id từ mục 5 của analysis.md — dùng khi kiểm tài liệu test scenario độc lập (verify-tests --analysis).
    $script:ReqIds = New-Set
    $lines = Read-Lines $Path
    if ($null -eq $lines) { return }
    $sec = Find-Section $lines '5. Yêu cầu chi tiết'
    if (-not $sec) { return }
    foreach ($r in (Get-Table $lines $sec[0] $sec[1]).Rows) { if ($r.Cells[0] -cmatch '^R[0-9]+$') { [void]$script:ReqIds.Add($r.Cells[0]) } }
}

function Get-Status($Lines) {
    foreach ($l in $Lines) {
        $m = [regex]::Match($l, '\*\*Trạng thái:\*\*[ \t]*([A-Z]+)')
        if ($m.Success) { return $m.Groups[1].Value }
    }
    $null
}

# ---------- Gauge spec ----------
# Động từ mở đầu step/concept (viết thường); project thêm bằng "specs.verb = ..." trong pipeline.conf.
$DefaultVerbs = @('bấm', 'chạm', 'chọn', 'nhập', 'xoá', 'xóa', 'thiết lập', 'kiểm tra', 'xem', 'mở', 'đóng', 'gọi', 'gửi request', 'gửi yêu cầu',
    'đăng nhập', 'đăng xuất', 'vuốt', 'cuộn', 'chờ', 'quay lại', 'tạo', 'cập nhật', 'lưu', 'tải', 'chuẩn bị', 'bật', 'tắt',
    'đặt', 'khởi động', 'huỷ', 'hủy', 'xác nhận', 'đồng ý', 'từ chối', 'lấy', 'dùng', 'đổi', 'nạp', 'chuyển', 'thanh toán')
$TagRx = '^[a-z0-9]+(-[a-z0-9]+)*$'
$GenericNames = @('test', 'tests', 'spec', 'specs', 'misc', 'other', 'others', 'temp', 'tmp', 'new', 'old', 'example', 'sample', 'demo')

function Test-Verb([string]$Text, $Verbs) {
    foreach ($v in $Verbs) { if ($Text -ceq $v -or $Text.StartsWith("$v ", [StringComparison]::Ordinal)) { return $true } }
    $false
}

function Read-Spec([string]$Path) {
    # Spec Gauge → @{ SpecTags; Free (step ngoài scenario: context/teardown); Scenarios = @(@{Line; Name; TagLine; Tags; Steps}) }.
    $spec = @{ SpecTags = $null; Free = (New-Object System.Collections.ArrayList); Scenarios = (New-Object System.Collections.ArrayList) }
    $cur = $null
    $lines = [IO.File]::ReadAllLines($Path, $Utf8)
    for ($k = 0; $k -lt $lines.Count; $k++) {
        $l = $lines[$k]
        $m = [regex]::Match($l, '^##[ \t]+(.*)$')
        if ($m.Success) {
            $cur = @{ Line = $k + 1; Name = $m.Groups[1].Value.Trim(); TagLine = 0; Tags = @(); Steps = (New-Object System.Collections.ArrayList) }
            [void]$spec.Scenarios.Add($cur); continue
        }
        if ($l.StartsWith('___')) { $cur = $null; continue }
        $m = [regex]::Match($l, '^Tags:[ \t]*(.*)$')
        if ($m.Success) {
            $tags = @($m.Groups[1].Value.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
            if (-not $cur) { if (-not $spec.SpecTags) { $spec.SpecTags = @{ Line = $k + 1; Tags = $tags } } }
            elseif (-not $cur.TagLine -and -not $cur.Steps.Count) { $cur.TagLine = $k + 1; $cur.Tags = $tags }
            continue
        }
        $m = [regex]::Match($l, '^\*[ \t]+(.*)$')
        if ($m.Success) {
            $step = @{ Line = $k + 1; Text = $m.Groups[1].Value.Trim() }
            if ($cur) { [void]$cur.Steps.Add($step) } else { [void]$spec.Free.Add($step) }
        }
    }
    $spec
}

function Find-TaggedScenario($Spec, [string]$Tag) {
    foreach ($s in $Spec.Scenarios) { if ($s.Tags -ccontains $Tag) { return $s } }
    $null
}

function Test-GaugeLink([string]$Name, [int]$Line, [string]$Sid, [string]$Auto, [string]$DocPath, [string]$Sev, [string]$Area) {
    # "Tự động hoá: gauge `specs/x.spec`" → spec phải có scenario mang tag ts-<n> (ID viết thường) với ít nhất 1 step.
    $pm = [regex]::Match($Auto, '`([^`]+)`')
    if (-not $pm.Success) { Add-Err $Name $Line "$Sid 'gauge' cần đường dẫn spec trong backtick"; return }
    $rel = $pm.Groups[1].Value
    $root = Find-Project (Split-Path (Resolve-Path -LiteralPath $DocPath).Path -Parent)
    if (-not $root) { $root = (Get-Location).Path }
    $path = Join-Path $root $rel
    # Đường dẫn còn placeholder (<nhóm>...) có ký tự không hợp lệ trên Windows → coi như không tồn tại, như bản sh.
    $exists = $false
    try { $exists = Test-Path -LiteralPath $path -PathType Leaf -ErrorAction Stop } catch { }
    if (-not $exists) { Add-Err $Name $Line "$Sid spec Gauge $rel không tồn tại"; return }
    [void]$script:GaugeLinks.Add(@{ Sid = $Sid; Rel = $rel; Path = $path; Root = $root })
    $tag = $Sid.ToLowerInvariant()
    $s = Find-TaggedScenario (Read-Spec $path) $tag
    if (-not $s) { Add-Err $Name $Line "$Sid không có scenario mang tag $tag trong $rel"; return }
    if (-not $s.Steps.Count) { Add-Err $Name $Line "$Sid scenario trong $rel chưa có step" }
    # Tag severity/area của scenario Gauge phải khớp Severity/Area của test scenario (lọc chạy theo rủi ro: --tags "s1 & a1").
    if ($Sev -and $s.Tags -cnotcontains $Sev) { Add-Err $Name $Line "$Sid scenario trong $rel thiếu tag $Sev (khớp Severity)" }
    if ($Area -and $s.Tags -cnotcontains $Area) { Add-Err $Name $Line "$Sid scenario trong $rel thiếu tag $Area (khớp Area)" }
}

function Test-Tags([string]$Rel, [int]$Line, $Tags) {
    foreach ($t in $Tags) { if ($t -cnotmatch $TagRx) { Add-Err $Rel $Line "tag '$t' sai quy tắc (chữ thường không dấu, chỉ [a-z0-9] và -)" } }
}

function Get-SpecFiles($Paths, $Conf, [string]$Ext) {
    $files = @(foreach ($dir in (Get-ConfValues $Conf 'specs.dir')) { $Paths | Where-Object { $_.StartsWith("$dir/") -and $_.EndsWith($Ext) } })
    Sort-Ordinal $files
}

function Test-Specs([string]$Root, $Paths, $Conf) {
    # Quy tắc viết spec Gauge (skill sj96-gauge-automation): ID là tag ts-<n> chứ không nằm trong tên scenario; tag [a-z0-9-];
    # step/concept/step implementation mở đầu bằng động từ viết thường; concept không trùng; chuỗi step lặp → concept.
    if (-not (Get-ConfValues $Conf 'specs.dir').Count) { return }
    # Cấu trúc thư mục: tối đa <nhóm>/<tính năng>/<file> dưới thư mục spec, tên [a-z0-9-], không tên chung chung —
    # đọc đường dẫn là biết tính năng và nội dung.
    $maxDepth = Get-ConfValue $Conf 'specs.depth'; $maxDepth = if ($maxDepth) { [int]$maxDepth } else { 3 }
    foreach ($dir in (Get-ConfValues $Conf 'specs.dir')) {
        foreach ($rel in (Sort-Ordinal @($Paths | Where-Object { $_.StartsWith("$dir/") -and ($_.EndsWith('.spec') -or $_.EndsWith('.cpt')) }))) {
            if (-not $rel) { continue }
            $parts = $rel.Substring($dir.Length + 1).Split('/')
            if ($parts.Count -gt $maxDepth) { Add-Err $rel 0 "thư mục spec sâu quá $maxDepth cấp (tối đa <nhóm>/<tính năng>/<file>)" }
            for ($j = 0; $j -lt $parts.Count; $j++) {
                $seg = if ($j -eq $parts.Count - 1) { [IO.Path]::GetFileNameWithoutExtension($parts[$j]) } else { $parts[$j] }
                if ($seg -cnotmatch $TagRx) { Add-Err $rel 0 "tên '$seg' sai quy tắc (chữ thường không dấu, chỉ [a-z0-9] và -)" }
                elseif ($GenericNames -ccontains $seg) { Add-Err $rel 0 "tên chung chung '$seg' — đặt theo tính năng/nội dung" }
            }
            # Thư mục tính năng = slug tính năng = tag ở dòng Tags đầu spec: ts-<n> chỉ duy nhất trong 1 spec nên lọc chạy
            # bằng --tags "ts-01 & <tính năng>".
            if ($rel.EndsWith('.spec') -and $parts.Count -ge 2) {
                $feature = $parts[$parts.Count - 2]
                $st = (Read-Spec (Join-Path $Root $rel)).SpecTags
                if (-not $st -or $st.Tags -cnotcontains $feature) {
                    Add-Err $rel $(if ($st) { $st.Line } else { 0 }) "spec thiếu tag tính năng '$feature' ở dòng Tags đầu spec (thư mục tính năng = slug = tag)"
                }
            }
        }
    }
    $verbs = $DefaultVerbs + (Get-ConfValues $Conf 'specs.verb')
    $window = Get-ConfValue $Conf 'specs.chain'; $window = if ($window) { [int]$window } else { 3 }
    $chains = [ordered]@{}
    foreach ($rel in (Get-SpecFiles $Paths $Conf '.spec')) {
        if (-not $rel) { continue }
        $spec = Read-Spec (Join-Path $Root $rel)
        if ($spec.SpecTags) { Test-Tags $rel $spec.SpecTags.Line $spec.SpecTags.Tags }
        foreach ($st in $spec.Free) { if (-not (Test-Verb $st.Text $verbs)) { Add-Err $rel $st.Line "step phải bắt đầu bằng động từ viết thường (bấm, chọn, nhập, kiểm tra, ...): $($st.Text)" } }
        $seen = New-Set
        foreach ($s in $spec.Scenarios) {
            if ($s.Name -match 'TS-[0-9]+') { Add-Err $rel $s.Line 'tên scenario không được chứa ID — chuyển ID thành tag (vd: ts-01)' }
            Test-Tags $rel $(if ($s.TagLine) { $s.TagLine } else { $s.Line }) $s.Tags
            $ids = @($s.Tags | Where-Object { $_ -cmatch '^ts-[0-9]+$' })
            if (-not $ids.Count) { Add-Err $rel $s.Line 'scenario thiếu tag ts-<n> (truy vết về test scenario)' }
            elseif ($ids.Count -gt 1) { Add-Err $rel $s.Line 'scenario có nhiều hơn 1 tag ts-<n>' }
            elseif (-not $seen.Add($ids[0])) { Add-Err $rel $s.Line "trùng tag $($ids[0]) trong spec" }
            # Mỗi scenario đúng 1 tag severity (s1–s3: hậu quả khi FAIL) và 1 tag area (a1–a4: độ rộng ảnh hưởng) — skill sj96-test-design.
            $ns = @($s.Tags | Where-Object { $_ -cmatch '^s[1-3]$' }).Count; $na = @($s.Tags | Where-Object { $_ -cmatch '^a[1-4]$' }).Count
            if (-not $ns) { Add-Err $rel $s.Line 'scenario thiếu tag severity (s1 | s2 | s3)' } elseif ($ns -gt 1) { Add-Err $rel $s.Line 'scenario có nhiều hơn 1 tag severity' }
            if (-not $na) { Add-Err $rel $s.Line 'scenario thiếu tag area (a1 | a2 | a3 | a4)' } elseif ($na -gt 1) { Add-Err $rel $s.Line 'scenario có nhiều hơn 1 tag area' }
            foreach ($st in $s.Steps) { if (-not (Test-Verb $st.Text $verbs)) { Add-Err $rel $st.Line "step phải bắt đầu bằng động từ viết thường (bấm, chọn, nhập, kiểm tra, ...): $($st.Text)" } }
            # Chuỗi step lặp lại: so theo dạng đã bỏ giá trị tham số.
            $norm = @($s.Steps | ForEach-Object { ($_.Text -replace '"[^"]*"', '"_"') -replace '<[^>]*>', '<_>' })
            for ($p = 0; $p + $window -le $norm.Count; $p++) {
                $key = ($norm[$p..($p + $window - 1)]) -join "`n"
                if (-not $chains.Contains($key)) { $chains[$key] = New-Object System.Collections.ArrayList }
                [void]$chains[$key].Add("${rel}:$($s.Steps[$p].Line)")
            }
        }
    }
    foreach ($key in $chains.Keys) {
        $locs = $chains[$key]
        if ($locs.Count -lt 2) { continue }
        $first = $locs[0].Split(':')
        Add-Err $first[0] ([int]$first[-1]) "chuỗi $window step lặp lại ở $($locs.Count) nơi ($($locs -join ', ')) — gom thành concept"
    }
    $concepts = @{}
    foreach ($rel in (Get-SpecFiles $Paths $Conf '.cpt')) {
        if (-not $rel) { continue }
        $lines = [IO.File]::ReadAllLines((Join-Path $Root $rel), $Utf8)
        for ($k = 0; $k -lt $lines.Count; $k++) {
            $m = [regex]::Match($lines[$k], '^#[ \t]+(.*)$')
            if ($m.Success) {
                $name = $m.Groups[1].Value.Trim()
                if (-not (Test-Verb $name $verbs)) { Add-Err $rel ($k + 1) "concept phải bắt đầu bằng động từ viết thường (bấm, chọn, nhập, kiểm tra, ...): $name" }
                $key = ($name -replace '<[^>]*>', '<_>')
                if ($concepts.ContainsKey($key)) { Add-Err $rel ($k + 1) "trùng concept '$name' (đã có ở $($concepts[$key]))" } else { $concepts[$key] = "${rel}:$($k + 1)" }
                continue
            }
            $m = [regex]::Match($lines[$k], '^\*[ \t]+(.*)$')
            if ($m.Success -and -not (Test-Verb $m.Groups[1].Value.Trim() $verbs)) { Add-Err $rel ($k + 1) "step phải bắt đầu bằng động từ viết thường (bấm, chọn, nhập, kiểm tra, ...): $($m.Groups[1].Value.Trim())" }
        }
    }
    foreach ($entry in (Get-StepImpls $Root $Paths $Conf)) {
        if (-not (Test-Verb $entry.Text $verbs)) { Add-Err $entry.Rel $entry.Line "step implementation phải bắt đầu bằng động từ viết thường: $($entry.Text)" }
    }
}

function Get-StepImpls([string]$Root, $Paths, $Conf) {
    # Text của @Step("...") (TS/Java) và @step("...") (Python) trong các thư mục specs.impl.
    $out = New-Object System.Collections.ArrayList
    $files = Sort-Ordinal @(foreach ($dir in (Get-ConfValues $Conf 'specs.impl')) { $Paths | Where-Object { $_.StartsWith("$dir/") -and (Test-Path -LiteralPath (Join-Path $Root $_) -PathType Leaf) } })
    foreach ($rel in $files) {
        if (-not $rel) { continue }
        $lines = [IO.File]::ReadAllLines((Join-Path $Root $rel), $Utf8)
        for ($k = 0; $k -lt $lines.Count; $k++) {
            $m = [regex]::Match($lines[$k], '@[Ss]tep\([ \t]*(["''])(.+?)\1')
            if ($m.Success) { [void]$out.Add(@{ Rel = $rel; Line = $k + 1; Text = $m.Groups[2].Value }) }
        }
    }
    , $out
}

function Get-StepKey([string]$Text) {
    # Dạng so khớp step: tham số "..." (kể cả \" bên trong) và <...> thành {}.
    (([regex]::Replace($Text, '"(\\.|[^"\\])*"', '{}')) -replace '<[^>]*>', '{}').Trim()
}

function Invoke-Steps([string]$Project, [string]$Grep, [bool]$Unused) {
    # Danh mục step implementation + concept đã có — tra trước khi viết step/concept mới để dùng lại.
    # --unused: chỉ liệt kê step/concept không spec/concept nào dùng (bằng chứng cho xoá; thư viện core_* là hợp đồng chung, bỏ qua).
    $root = Find-Project $Project
    if (-not $root) { Add-Err 'docs/pipeline.conf' 0 'không tìm thấy — chạy skill sj96-project-init'; Finish }
    $conf = Read-Conf $root
    $paths = Get-AllPaths $root
    $used = New-Set
    if ($Unused) {
        foreach ($rel in (Get-SpecFiles $paths $conf '.spec')) {
            if (-not $rel) { continue }
            $spec = Read-Spec (Join-Path $root $rel)
            foreach ($st in @($spec.Free) + @($spec.Scenarios | ForEach-Object { $_.Steps })) { if ($st) { [void]$used.Add((Get-StepKey $st.Text)) } }
        }
        foreach ($rel in (Get-SpecFiles $paths $conf '.cpt')) {
            if (-not $rel) { continue }
            foreach ($l in [IO.File]::ReadAllLines((Join-Path $root $rel), $Utf8)) {
                $m = [regex]::Match($l, '^\*[ \t]+(.*)$'); if ($m.Success) { [void]$used.Add((Get-StepKey $m.Groups[1].Value)) }
            }
        }
    }
    # Tham số bảng không nằm trên dòng step → step có <table> cuối cũng khớp dạng bỏ tham số cuối.
    $isUsed = { param($t) $k = Get-StepKey $t; $used.Contains($k) -or ($k.EndsWith(' {}') -and $used.Contains($k.Substring(0, $k.Length - 3))) }
    $rows = New-Object System.Collections.ArrayList
    foreach ($e in (Get-StepImpls $root $paths $conf)) {
        if (-not $Unused) { [void]$rows.Add("step: $($e.Text)  ($($e.Rel):$($e.Line))") }
        elseif (-not (Leaf $e.Rel).StartsWith('core_') -and -not (& $isUsed $e.Text)) { [void]$rows.Add("unused step: $($e.Text)  ($($e.Rel):$($e.Line))") }
    }
    foreach ($rel in (Get-SpecFiles $paths $conf '.cpt')) {
        if (-not $rel) { continue }
        $lines = [IO.File]::ReadAllLines((Join-Path $root $rel), $Utf8)
        for ($k = 0; $k -lt $lines.Count; $k++) {
            $m = [regex]::Match($lines[$k], '^#[ \t]+(.*)$')
            if (-not $m.Success) { continue }
            $name = $m.Groups[1].Value.Trim()
            if (-not $Unused) { [void]$rows.Add("concept: $name  (${rel}:$($k + 1))") }
            elseif (-not (& $isUsed $name)) { [void]$rows.Add("unused concept: $name  (${rel}:$($k + 1))") }
        }
    }
    $sel = @($rows | Where-Object { -not $Grep -or $_.Contains($Grep) })
    foreach ($r in (Sort-Ordinal $sel)) { if ($r) { Write-Output $r } }
    Write-Output "RESULT: $($sel.Count) mục"
    exit 0
}


function Test-Acceptance([string]$Path, [string]$Stage) {
    $script:ScenarioIds = New-Set
    $script:CheckIds = New-Set
    $lines = Read-Lines $Path
    if ($null -eq $lines) { return }
    $name = Leaf $Path
    Test-Placeholders $name $lines

    # Stage 'tests' = tài liệu test scenario (skill sj96-test-design): không có trạng thái/checklist, bắt buộc field Kỹ thuật.
    if ($Stage -ne 'tests') {
        $status = Get-Status $lines
        if ($status -cne 'DRAFT' -and $status -cne 'FROZEN') { Add-Err $name 0 "thiếu '**Trạng thái:** DRAFT|FROZEN'" }
        elseif ($Stage -eq 'done' -and $status -cne 'FROZEN') { Add-Err $name 0 'chưa FROZEN — chạy freeze sau khi user xác nhận' }
    }
    $fields = if ($Stage -eq 'tests') { $ScenarioFields + 'Kỹ thuật' } else { $ScenarioFields }

    $scenarioLine = @{}
    $fm = Get-FenceMask $lines
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $m = [regex]::Match($lines[$i], '^###[ \t]+(TS-[0-9]+)([^A-Za-z0-9]|$)')
        if ($fm[$i] -or -not $m.Success) { continue }
        $sid = $m.Groups[1].Value
        if (-not $script:ScenarioIds.Add($sid)) { Add-Err $name ($i + 1) "trùng ID $sid" }
        $scenarioLine[$sid] = $i + 1
        $end = Get-BlockEnd $lines $i 3
        $block = $lines[$i..($end - 1)]
        # Scenario tự động hoá bằng Gauge: bước + data nằm trong spec (nguồn duy nhất) → chỉ giữ field truy vết, kiểm link tới spec.
        # test-scenarios.md ghi "Tự động hoá: gauge `...`"; acceptance.md ghi "Cách verify: gauge `...`" (spec đóng băng cùng acceptance).
        $auto = if ($Stage -eq 'tests') { Get-Field $block 'Tự động hoá' } else { Get-Field $block 'Cách verify' }
        $gauge = $auto -and $auto.StartsWith('gauge')
        $need = if (-not $gauge) { $fields } elseif ($Stage -eq 'tests') { @('Nguồn', 'Loại', 'Severity', 'Area', 'Kỹ thuật', 'Chuẩn bị môi trường', 'Dọn dẹp') } else { @('Nguồn', 'Loại', 'Severity', 'Area', 'Chuẩn bị môi trường', 'Dọn dẹp') }
        $sev = ''; $area = ''
        if ($null -ne (Get-Field $block 'Ưu tiên')) { Add-Err $name ($i + 1) "$sid dùng 'Ưu tiên' — thay bằng 'Severity: s1|s2|s3' + 'Area: a1|a2|a3|a4' (skill sj96-test-design)" }
        foreach ($f in $need) {
            $v = Get-Field $block $f
            if (-not $v) { Add-Err $name ($i + 1) "$sid thiếu '$f'" }
            elseif ($f -eq 'Severity') { $sev = $v.Replace('`', '').Split(' ')[0]; if ($sev -cnotmatch '^s[1-3]$') { Add-Err $name ($i + 1) "$sid Severity '$sev' không hợp lệ (s1 | s2 | s3)"; $sev = '' } }
            elseif ($f -eq 'Area') { $area = $v.Replace('`', '').Split(' ')[0]; if ($area -cnotmatch '^a[1-4]$') { Add-Err $name ($i + 1) "$sid Area '$area' không hợp lệ (a1 | a2 | a3 | a4)"; $area = '' } }
            elseif ($f -eq 'Loại' -and $ScenarioTypes -notcontains ($v.Split(' ')[0].ToLowerInvariant())) {
                Add-Err $name ($i + 1) "$sid Loại không hợp lệ: $v"
            }
            elseif ($f -eq 'Kỹ thuật') {
                $codes = @($v -split '[^A-Za-z]+' | Where-Object { $_ })
                foreach ($c in $codes) { if ($TechCodes -cnotcontains $c) { Add-Err $name ($i + 1) "$sid Kỹ thuật '$c' không hợp lệ (EP, BVA, DT, ST, PW, EG, UC)" } }
            }
        }
        if ($gauge) { Test-GaugeLink $name ($i + 1) $sid $auto $Path $sev $area; continue }
        $b = -1
        for ($j = $i; $j -lt $end; $j++) { if ($lines[$j].Contains('**Bước:**')) { $b = $j; break } }
        if ($b -lt 0) { Add-Err $name ($i + 1) "$sid thiếu '**Bước:**'" }
        else {
            $steps = (Get-Table $lines ($b + 1) $end).Rows
            if (-not $steps.Count) { Add-Err $name ($i + 1) "$sid không có bước nào" }
            foreach ($r in $steps) {
                if (-not (Get-Cell $r.Cells 1) -or -not (Get-Cell $r.Cells 2)) {
                    Add-Err $name $r.Line "$sid bước thiếu hành động hoặc expected result"
                }
            }
        }
    }
    if (-not $script:ScenarioIds.Count) { Add-Err $name 0 'không có test scenario nào (### TS-01 ...)' }

    $covered = New-Set; $referenced = New-Set
    $sec = Find-Section $lines '1. Độ phủ'
    if (-not $sec) { Add-Err $name 0 "thiếu mục '## 1. Độ phủ'" }
    else {
        $t = Get-Table $lines $sec[0] $sec[1]
        $sc = Get-Col $t.Header 'Scenario'
        foreach ($r in $t.Rows) {
            $ids = @([regex]::Matches((Get-Cell $r.Cells $sc), 'TS-[0-9]+') | ForEach-Object { $_.Value } | Select-Object -Unique)
            if (-not $ids.Count) { Add-Err $name $r.Line "nguồn '$($r.Cells[0])' chưa có scenario" }
            foreach ($sid in $ids) {
                if (-not $script:ScenarioIds.Contains($sid)) { Add-Err $name $r.Line "$sid được tham chiếu nhưng không tồn tại" }
                [void]$referenced.Add($sid)
            }
            foreach ($m in [regex]::Matches($r.Cells[0], '(?<![A-Za-z0-9_])R[0-9]+(?![A-Za-z0-9_])')) { [void]$covered.Add($m.Value) }
        }
    }
    foreach ($r in (Sort-Ordinal ($script:ReqIds | Where-Object { -not $covered.Contains($_) }))) {
        if ($r) { Add-Err $name 0 "requirement $r trong analysis.md chưa có trong bảng độ phủ" }
    }
    foreach ($sid in (Sort-Ordinal ($script:ScenarioIds | Where-Object { -not $referenced.Contains($_) }))) {
        if ($sid) { Add-Err $name $scenarioLine[$sid] "$sid không gắn với nguồn nào trong bảng độ phủ" }
    }

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $m = [regex]::Match($lines[$i], '^[ \t]*-[ \t]*\[[ xX]\][ \t]*(C-[0-9]+)([^A-Za-z0-9]|$)')
        if ($m.Success -and -not $script:CheckIds.Add($m.Groups[1].Value)) { Add-Err $name ($i + 1) "trùng ID $($m.Groups[1].Value)" }
    }
    if ($Stage -ne 'tests' -and -not $script:CheckIds.Count) { Add-Err $name 0 'checklist trống (- [ ] C-01 ...)' }
}

# ---------- tasks.md ----------

$TaskFields = @('Mục tiêu', 'Scenario', 'Input', 'Output', 'Cách làm', 'Done khi', 'Ngoài phạm vi', 'Rủi ro / giả định')
$ChangeOps = @('tạo', 'sửa', 'xoá')
$script:Plan = New-Object System.Collections.ArrayList
$script:PlanSet = New-Set
$script:TaskSet = New-Set
$script:Impact = New-Object System.Collections.ArrayList
$script:ScenarioIds = New-Set
$script:GaugeLinks = New-Object System.Collections.ArrayList
$script:ChangedPaths = New-Object System.Collections.ArrayList
$script:TaskOrder = New-Object System.Collections.ArrayList
$script:ArchTasks = New-Object System.Collections.ArrayList
$script:ArchLine = 0
$script:Reviews = [ordered]@{}
$script:Pipe = ''; $script:UiUx = ''; $script:Tech = ''; $script:ImpMax = 0; $script:Stage = ''

# Quyết định của user ở cột Vì sao: có động từ rõ, không chỉ chữ "user".
$UserDecision = 'user (yêu cầu|quyết định|đồng ý)'

# "xóa" và "xoá" là hai cách viết cùng một từ → quy về một.
function Get-Op([string]$Op) { $Op.Trim().Replace('xóa', 'xoá') }

function Test-TaskDetails([string]$Name, $Lines, $TaskIds) {
    $heads = [ordered]@{}
    $fm = Get-FenceMask $Lines
    for ($i = 0; $i -lt $Lines.Count; $i++) {
        $m = [regex]::Match($Lines[$i], '^###[ \t]+(T[0-9]+)([^A-Za-z0-9]|$)')
        if (-not $fm[$i] -and $m.Success -and -not $heads.Contains($m.Groups[1].Value)) { $heads[$m.Groups[1].Value] = $i }
    }
    foreach ($tid in ($TaskIds | Sort-Object { [int]$_.Substring(1) })) {
        if (-not $heads.Contains($tid)) { Add-Err $Name 0 "$tid thiếu mục chi tiết '### $tid — <tên>'" }
    }
    foreach ($tid in @($heads.Keys)) {
        $i = $heads[$tid]
        $end = Get-BlockEnd $Lines $i 3
        $block = $Lines[$i..($end - 1)]
        # Tên task phải đủ cụ thể: "— " rồi ít nhất 3 từ (đếm từ để không phụ thuộc cách đếm ký tự Unicode).
        $title = [regex]::Match($Lines[$i], '^###[ \t]+T[0-9]+[ \t]+—[ \t]+(.*)$')
        if (-not $title.Success -or @($title.Groups[1].Value.Trim() -split '[ \t]+' | Where-Object { $_ }).Count -lt 3) {
            Add-Err $Name ($i + 1) "$tid thiếu tên cụ thể (động từ + đối tượng)"
        }
        foreach ($f in $TaskFields) {
            $k = -1
            for ($j = 0; $j -lt $block.Count; $j++) { if ($block[$j].StartsWith("- **${f}:**", [StringComparison]::Ordinal)) { $k = $j; break } }
            if ($k -lt 0) { Add-Err $Name ($i + 1) "$tid thiếu '$f'"; continue }
            # Giá trị có thể nằm ở các dòng sau (danh sách, bảng) cho tới field kế tiếp.
            $val = $block[$k].Substring($f.Length + 7)
            for ($j = $k + 1; $j -lt $block.Count; $j++) {
                if ($block[$j] -match '^- \*\*[^*]+:\*\*') { break }
                $val += $block[$j]
            }
            if (-not $val.Trim()) { Add-Err $Name ($i + 1) "$tid '$f' trống" }
        }
        $rows = (Get-Table $Lines $i $end).Rows
        $ok = $false
        foreach ($r in $rows) {
            if ((Get-Cell $r.Cells 1) -match '`[^`]*[/.][^`]*`' -and (Get-Cell $r.Cells 2)) { $ok = $true }
            # Kế hoạch tạo/sửa/xoá của task — đối chiếu với changelog.md ở stage done.
            $pm = [regex]::Match((Get-Cell $r.Cells 1), '`([^`]+)`'); $op = Get-Op (Get-Cell $r.Cells 0)
            if ($pm.Success -and $op) { $key = "$tid|$op|$($pm.Groups[1].Value)"; if ($script:PlanSet.Add($key)) { [void]$script:Plan.Add($key) } }
        }
        if (-not $ok) { Add-Err $Name ($i + 1) "$tid Output cần bảng: thao tác | ``đường dẫn`` | nội dung cụ thể" }
        $d = -1
        for ($j = 0; $j -lt $block.Count; $j++) { if ($block[$j].Contains('Done khi:**')) { $d = $j; break } }
        $box = $false
        if ($d -ge 0) { for ($j = $d; $j -lt $block.Count; $j++) { if ($block[$j] -match '- \[[ xX]\]') { $box = $true; break } } }
        if (-not $box) { Add-Err $Name ($i + 1) "$tid 'Done khi' cần checklist '- [ ] ...'" }
    }
}

function Test-Tasks([string]$Path, [string]$Stage) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return }
    $lines = [IO.File]::ReadAllLines($Path, $Utf8)
    $name = Leaf $Path
    $sec = Find-Section $lines 'Tổng quan'
    if (-not $sec) { Add-Err $name 0 "thiếu mục '## Tổng quan'"; return }
    $t = Get-Table $lines $sec[0] $sec[1]
    $sc = Get-Col $t.Header 'Scenario'; $st = Get-Col $t.Header 'Trạng thái'; $sz = Get-Col $t.Header 'Kích thước'
    $ag = Get-Col $t.Header 'Agent'; $rc = Get-Col $t.Header 'Review code'
    if ($sc -lt 0) { Add-Err $name ($sec[0] + 1) "bảng Tổng quan thiếu cột 'Scenario'"; return }
    $assigned = New-Set; $taskIds = New-Object System.Collections.ArrayList
    foreach ($r in $t.Rows) {
        $c0 = $r.Cells[0]
        # Cột tuỳ chọn (R24, R30): kiểm giá trị khi bảng có cột; thiếu cột (hồ sơ cũ) không lỗi.
        $v = Get-Cell $r.Cells $ag
        if ($ag -ge 0 -and @('implementer', 'qc-engineer', 'điều phối viên') -cnotcontains $v) { Add-Err $name $r.Line "$c0 cột Agent '$v' không hợp lệ (implementer | qc-engineer | điều phối viên)" }
        $v = Get-Cell $r.Cells $rc
        if ($rc -ge 0 -and @('Có', 'Không') -cnotcontains $v) { Add-Err $name $r.Line "$c0 cột Review code '$v' không hợp lệ (Có | Không)" }
        if ($c0 -cmatch '^T[0-9]+$') { [void]$taskIds.Add($c0); [void]$script:TaskSet.Add($c0); if (-not $script:TaskOrder.Contains($c0)) { [void]$script:TaskOrder.Add($c0) } }
        foreach ($m in [regex]::Matches((Get-Cell $r.Cells $sc), 'TS-[0-9]+')) {
            if (-not $script:ScenarioIds.Contains($m.Value)) { Add-Err $name $r.Line "$($m.Value) không tồn tại trong acceptance.md" }
            [void]$assigned.Add($m.Value)
        }
        $size = Get-Cell $r.Cells $sz
        if ($size -cne 'S' -and $size -cne 'M') { Add-Err $name $r.Line "$c0 kích thước '$size' — chỉ S hoặc M, lớn hơn phải tách" }
        if ($Stage -eq 'done' -and (Get-Cell $r.Cells $st) -cne 'done') { Add-Err $name $r.Line "$c0 chưa done ($(Get-Cell $r.Cells $st))" }
    }
    if (-not $taskIds.Count) { Add-Err $name ($sec[0] + 1) 'chưa có task nào' }
    Test-TaskDetails $name $lines $taskIds
    foreach ($sid in (Sort-Ordinal ($script:ScenarioIds | Where-Object { -not $assigned.Contains($_) }))) {
        if ($sid) { Add-Err $name ($sec[0] + 1) "$sid chưa được task nào nhận" }
    }

    if ($Stage -ne 'done') { return }
    $sec = Find-Section $lines 'Kết quả acceptance'
    if (-not $sec) { Add-Err $name 0 "thiếu mục '## Kết quả acceptance'"; return }
    $t = Get-Table $lines $sec[0] $sec[1]
    $res = Get-Col $t.Header 'Kết quả'; $ev = Get-Col $t.Header 'Bằng chứng'
    $seen = New-Set
    foreach ($r in $t.Rows) {
        $id = $r.Cells[0]; [void]$seen.Add($id)
        $v = Get-Cell $r.Cells $res
        if ($v -cne 'PASS') { Add-Err $name $r.Line "$id = $(if ($v) { $v } else { 'trống' }) (yêu cầu PASS)" }
        if (-not (Get-Cell $r.Cells $ev)) { Add-Err $name $r.Line "$id thiếu bằng chứng" }
    }
    $all = @($script:ScenarioIds) + @($script:CheckIds)
    foreach ($id in (Sort-Ordinal ($all | Where-Object { -not $seen.Contains($_) }))) {
        if ($id) { Add-Err $name ($sec[0] + 1) "$id chưa có kết quả trong lượt chạy cuối" }
    }
}

function Test-WavesSnapshot([string]$Feature) {
    if ($script:Stage -cne 'plan') { return }
    $path = Join-Path $Feature 'tasks.md'
    $lines = Read-Lines $path
    if ($null -eq $lines) { return }
    $pipe0 = Get-PipeOf $Feature
    if (-not $pipe0) { $pipe0 = Get-SlugPipe (Leaf $Feature) }
    if ($WorkPipelines -cnotcontains $pipe0) { return }
    $osec = Find-Section $lines 'Tổng quan'
    if (-not $osec) { return }
    $ot = Get-Table $lines $osec[0] $osec[1]
    $agc = Get-Col $ot.Header 'Agent'; $stc = Get-Col $ot.Header 'Trạng thái'
    $need = 0; $allTodo = $true
    foreach ($r in $ot.Rows) {
        $id = $r.Cells[0]
        if ($id -cnotmatch '^T[0-9]+$') { continue }
        $st = ConvertTo-AsciiLower (Get-Cell $r.Cells $stc)
        if ($st -cne 'todo') { $allTodo = $false }
        if ($agc -ge 0) {
            $ag = Get-Cell $r.Cells $agc
            if (($ag -ceq 'implementer' -or $ag -ceq 'qc-engineer') -and $st -cne 'done') { $need++ }
        }
    }
    if ($need -lt 4) { return }
    $name = 'tasks.md'
    $wsec = Find-Section $lines 'Đợt triển khai'
    if (-not $wsec) {
        Add-Err $name 0 "thiếu mục '## Đợt triển khai (waves)' — analyst chạy waves và ghi snapshot (≥ $need task implementer/qc-engineer)"
        return
    }
    $sn = $null
    for ($i = $wsec[0]; $i -lt $wsec[1]; $i++) {
        if ($lines[$i].Contains('**Tóm tắt:**')) {
            $m = [regex]::Match($lines[$i], '[0-9]+')
            if ($m.Success) { $sn = $m.Value; break }
        }
    }
    if (-not $sn -or $sn -cnotmatch '^[0-9]+$') {
        Add-Err $name 0 "mục 'Đợt triển khai (waves)' thiếu '**Tóm tắt:** <N> đợt' (N phải khớp pipeline-check waves)"
        return
    }
    $hasTable = $false
    for ($i = $wsec[0]; $i -lt $wsec[1]; $i++) {
        if ($lines[$i] -match '^\|[ \t]*Đợt[ \t]*\|') { $hasTable = $true; break }
    }
    if (-not $hasTable) {
        Add-Err $name 0 "mục 'Đợt triển khai (waves)' thiếu bảng tóm tắt (cột 'Đợt')"
        return
    }
    $hasFence = $false
    foreach ($l in $lines) { if ($l -eq '```text') { $hasFence = $true; break } }
    if (-not $hasFence) {
        Add-Err $name 0 "mục 'Đợt triển khai (waves)' thiếu khối '```text' dán output lệnh waves"
        return
    }
    if (-not $allTodo) { return }
    $wd = Get-WavesData $lines @()
    foreach ($e in $wd.Errs) { Add-Err $name 0 $e }
    if ($wd.Errs.Count) { return }
    $live = [string]$wd.W
    if (-not $live) {
        Add-Err $name 0 'pipeline-check waves không tính được SUM — sửa tasks.md (phụ thuộc, trạng thái, Output)'
        return
    }
    if ($sn -cne $live) {
        Add-Err $name 0 "waves snapshot '**Tóm tắt:** $sn đợt' không khớp waves hiện tại ($live đợt) — chạy lại waves và cập nhật mục 'Đợt triển khai'"
    }
}

# ---------- changelog.md ----------

function Test-Changelog([string]$Feature) {
    # Mỗi thay đổi thực tế phải: thuộc task có thật, đúng thao tác, có nguồn truy ngược; khớp kế hoạch task;
    # và khớp ổ đĩa (tạo/sửa → file còn, xoá → file không còn; tính theo thao tác cuối cùng của mỗi file).
    $lines = Read-Lines (Join-Path $Feature 'changelog.md')
    if ($null -eq $lines) { return }
    $t = Get-Table $lines 0 $lines.Count
    $ct = Get-Col $t.Header 'Task'; $co = Get-Col $t.Header 'Thao tác'; $cp = Get-Col $t.Header 'Đường dẫn'; $cw = Get-Col $t.Header 'Vì sao'
    # Hệ thống file không phân biệt hoa/thường (Windows, macOS mặc định) → so đường dẫn không phân biệt hoa/thường (chữ
    # ASCII), để đổi tên chỉ khác hoa/thường (xoá src/Foo.ts + tạo src/foo.ts) không bị báo "file vẫn còn".
    $root = Find-Project $Feature
    $fsci = Test-FsCaseInsensitive $root
    $last = New-Object System.Collections.Specialized.OrderedDictionary ([StringComparer]::Ordinal)
    $disp = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    $logged = New-Set
    foreach ($r in $t.Rows) {
        $tid = Get-Cell $r.Cells $ct; $op = Get-Op (Get-Cell $r.Cells $co); $why = Get-Cell $r.Cells $cw
        $pm = [regex]::Match((Get-Cell $r.Cells $cp), '`([^`]+)`')
        $p = if ($pm.Success) { $pm.Groups[1].Value } else { Get-Cell $r.Cells $cp }
        if (-not $tid -or -not $op -or -not $p) { Add-Err 'changelog.md' $r.Line 'dòng thiếu Task, Thao tác hoặc Đường dẫn'; continue }
        if (-not $script:TaskSet.Contains($tid)) { Add-Err 'changelog.md' $r.Line "$tid không có trong bảng Tổng quan của tasks.md" }
        if ($ChangeOps -cnotcontains $op) { Add-Err 'changelog.md' $r.Line "thao tác '$op' không hợp lệ (tạo | sửa | xoá)"; continue }
        if ($why -cnotmatch "[A-Z]+-?[0-9]+|Phát sinh|$UserDecision") {
            Add-Err 'changelog.md' $r.Line "$p thiếu nguồn ở cột Vì sao (R-/TS-/B-/rule ID, 'Phát sinh: ...', 'user yêu cầu|quyết định|đồng ý ...')"
        }
        # Scenario là thứ bảo đảm hệ thống đúng thiết kế: chỉ sửa/xoá khi yêu cầu đổi (R-/BR-), theo scenario của
        # acceptance (TS-) hoặc user quyết định — không vì test không pass.
        if (($op -ceq 'sửa' -or $op -ceq 'xoá') -and ($p.EndsWith('.spec') -or $p.EndsWith('.cpt') -or $p.EndsWith('test-scenarios.md')) -and
            $why -cnotmatch "(^|[^A-Za-z])R[0-9]+|BR-[0-9]+|TS-[0-9]+|$UserDecision") {
            Add-Err 'changelog.md' $r.Line "$op ${p}: scenario chỉ được sửa/xoá khi yêu cầu thay đổi — ghi R-/BR-/TS- hoặc 'user yêu cầu|quyết định|đồng ý ...' ở cột Vì sao (không sửa vì test không pass)"
        }
        $key = "$tid|$op|$p"; [void]$logged.Add($key)
        if (-not $script:PlanSet.Contains($key) -and -not $why.Contains('Phát sinh')) {
            Add-Err 'changelog.md' $r.Line "$op $p ngoài kế hoạch $tid — ghi 'Phát sinh: <lý do>' ở cột Vì sao"
        }
        $pk = if ($fsci) { ConvertTo-AsciiLower $p } else { $p }
        $last[$pk] = $op; $disp[$pk] = $p
    }
    foreach ($k in $script:Plan) {
        if (-not $logged.Contains($k)) { $s = $k.Split('|'); Add-Err 'changelog.md' 0 "$($s[0]) kế hoạch $($s[1]) $($s[2]) chưa có trong changelog" }
    }
    if (-not $root) { return }
    foreach ($pk in @($last.Keys)) {
        $p = $disp[$pk]; $op = $last[$pk]
        if ($op -ne 'xoá') { [void]$script:ChangedPaths.Add($p) }
        $exists = Test-Path -LiteralPath (Join-Path $root $p) -PathType Leaf
        if ($op -eq 'xoá' -and $exists) { Add-Err $p 0 'changelog ghi xoá nhưng file vẫn còn' }
        elseif ($op -ne 'xoá' -and -not $exists) { Add-Err $p 0 "changelog ghi $op nhưng file không tồn tại" }
    }
}

# ---------- pipeline.conf ----------

function Test-FsCaseInsensitive([string]$Root) {
    # Hệ thống file không phân biệt hoa/thường: docs/pipeline.conf mở được bằng DOCS/PIPELINE.CONF (giống bản sh).
    [bool]($Root -and (Test-Path -LiteralPath (Join-Path $Root 'DOCS/PIPELINE.CONF') -PathType Leaf))
}

function ConvertTo-AsciiLower([string]$S) {
    # Chỉ đổi chữ ASCII (như tolower của awk chạy C locale) để hai bản cho cùng kết quả.
    $c = $S.ToCharArray()
    for ($i = 0; $i -lt $c.Length; $i++) { if ($c[$i] -ge [char]'A' -and $c[$i] -le [char]'Z') { $c[$i] = [char]([int]$c[$i] + 32) } }
    -join $c
}

function Find-Project([string]$Start) {
    # Đi ngược lên tìm docs/pipeline.conf; trả về thư mục gốc project hoặc $null.
    $d = (Resolve-Path -LiteralPath $Start).Path
    while ($d) {
        if (Test-Path -LiteralPath (Join-Path $d 'docs\pipeline.conf') -PathType Leaf) { return $d }
        $p = Split-Path $d -Parent
        if ($p -eq $d) { break }
        $d = $p
    }
    $null
}

function Read-Conf([string]$Root) {
    # pipeline.conf: mỗi dòng "key = value", key lặp lại được, giữ thứ tự; # là comment.
    $conf = New-Object System.Collections.ArrayList
    foreach ($l in [IO.File]::ReadAllLines((Join-Path $Root 'docs\pipeline.conf'), $Utf8)) {
        $t = $l.Trim()
        if (-not $t -or $t.StartsWith('#')) { continue }
        $k = $t.IndexOf('=')
        if ($k -lt 1) { continue }
        [void]$conf.Add(@{ Key = $t.Substring(0, $k).Trim(); Value = $t.Substring($k + 1).Trim() })
    }
    , $conf
}

function Get-ConfValues($Conf, [string]$Key) { , @($Conf | Where-Object { $_.Key -ceq $Key } | ForEach-Object { $_.Value }) }
function Get-ConfValue($Conf, [string]$Key) { $v = Get-ConfValues $Conf $Key; if ($v.Count) { $v[0] } else { $null } }

function Get-LintFiles([string]$Feature) {
    # File được đóng băng cùng acceptance: pipeline.conf, conventions.md và mọi file "frozen".
    $files = [ordered]@{}
    $root = Find-Project $Feature
    if (-not $root) { return $files }
    $conf = Read-Conf $root
    foreach ($rel in @('docs/pipeline.conf', 'docs/conventions.md') + (Get-ConfValues $conf 'frozen')) {
        $p = Join-Path $root $rel
        if (Test-Path -LiteralPath $p -PathType Leaf) { $files[$rel] = $p }
    }
    $files
}

# ---------- freeze.ini ----------

function Read-Ini([string]$Path) {
    # freeze.ini: các section [current] (tối đa 1) và [history] (lặp), mỗi section là danh sách key = value.
    $sections = New-Object System.Collections.ArrayList
    if (-not (Test-Path -LiteralPath $Path)) { return , $sections }
    $cur = $null
    foreach ($l in [IO.File]::ReadAllLines($Path, $Utf8)) {
        $t = $l.Trim()
        if (-not $t -or $t.StartsWith('#')) { continue }
        if ($t -match '^\[(.+)\]$') { $cur = @{ Name = $Matches[1]; Pairs = (New-Object System.Collections.ArrayList) }; [void]$sections.Add($cur); continue }
        $k = $t.IndexOf('=')
        if ($cur -and $k -gt 0) { [void]$cur.Pairs.Add(@($t.Substring(0, $k).Trim(), $t.Substring($k + 1).Trim())) }
    }
    , $sections
}

function Write-Ini([string]$Path, $Sections) {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append("# freeze.ini — do pipeline-check tạo, không sửa tay`n")
    foreach ($s in $Sections) {
        [void]$sb.Append("`n[$($s.Name)]`n")
        foreach ($p in $s.Pairs) { [void]$sb.Append("$($p[0]) = $($p[1])`n") }
    }
    Write-Text $Path $sb.ToString()
}

function Get-Section($Sections, [string]$Name) { foreach ($s in $Sections) { if ($s.Name -ceq $Name) { return $s } }; $null }
function Get-IniValue($Section, [string]$Key) { foreach ($p in $Section.Pairs) { if ($p[0] -ceq $Key) { return $p[1] } }; $null }
function Set-IniValue($Section, [string]$Key, [string]$Value) {
    foreach ($p in $Section.Pairs) { if ($p[0] -ceq $Key) { $p[1] = $Value; return } }
    [void]$Section.Pairs.Add(@($Key, $Value))
}
function Remove-IniKey($Section, [string]$Key) {
    foreach ($p in @($Section.Pairs)) { if ($p[0] -ceq $Key) { $Section.Pairs.Remove($p) } }
}

function Test-Freeze([string]$Feature) {
    $fz = Join-Path $Feature 'freeze.ini'
    if (-not (Test-Path -LiteralPath $fz)) { Add-Err 'freeze.ini' 0 'không tồn tại — chưa chạy freeze'; return }
    $cur = Get-Section (Read-Ini $fz) 'current'
    if (-not $cur) { Add-Err 'freeze.ini' 0 'không có [current] — chưa freeze acceptance hiện tại'; return }
    $acc = Join-Path $Feature 'acceptance.md'
    if (Test-Path -LiteralPath $acc) {
        if ((Get-Sha $acc) -cne (Get-IniValue $cur 'acceptance')) { Add-Err 'acceptance.md' 0 'ĐÃ BỊ SỬA sau khi đóng băng (hash lệch) — không được báo hoàn thành' }
        if (-not (Test-ReadOnly $acc)) { Add-Err 'acceptance.md' 0 'không còn read-only' }
    }
    Test-FrozenLints $Feature $cur
    Test-FrozenSpecs $Feature $cur
}

function Test-FrozenLints([string]$Feature, $Cur) {
    # Lint config/conventions đã đóng băng cùng acceptance còn nguyên. Dòng "rel sha": rel có thể chứa dấu cách.
    $current = Get-LintFiles $Feature
    $frozen = [ordered]@{}
    foreach ($p in $Cur.Pairs) { if ($p[0] -ceq 'lint') { $k = $p[1].LastIndexOf(' '); $frozen[$p[1].Substring(0, $k)] = $p[1].Substring($k + 1) } }
    foreach ($rel in $frozen.Keys) {
        if (-not $current.Contains($rel)) { Add-Err $rel 0 'file lint đã đóng băng bị xoá/bỏ khỏi pipeline.conf' }
        elseif ((Get-Sha $current[$rel]) -cne $frozen[$rel]) { Add-Err $rel 0 "lint config/conventions bị sửa sau khi đóng băng — cần user đồng ý rồi chạy 'freeze --lint-only --reason'" }
    }
    foreach ($rel in $current.Keys) {
        if (-not $frozen.Contains($rel)) { Add-Err $rel 0 "lint config mới chưa được đóng băng — cần user đồng ý rồi chạy 'freeze --lint-only --reason'" }
    }
}

function Test-FrozenSpecs([string]$Feature, $Cur) {
    # Spec/concept Gauge đã đóng băng cùng acceptance còn nguyên.
    $root = Find-Project $Feature
    if (-not $root) { return }
    foreach ($p in $Cur.Pairs) {
        if ($p[0] -cne 'spec') { continue }
        $k = $p[1].LastIndexOf(' '); $rel = $p[1].Substring(0, $k)
        $path = Join-Path $root $rel
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { Add-Err $rel 0 'spec/concept Gauge đã đóng băng cùng acceptance bị xoá' }
        elseif ((Get-Sha $path) -cne $p[1].Substring($k + 1)) { Add-Err $rel 0 'spec/concept Gauge đã đóng băng cùng acceptance bị sửa — expected là hợp đồng; scenario sai thì restart từ bước 1' }
    }
}

function Get-SpecTail([string]$Rel) {
    # Đường dẫn spec bỏ "./" và "../" ở đầu — so phần đuôi với fileName tuyệt đối trong báo cáo Gauge.
    $r = $Rel.Replace('\', '/')
    while ($r.StartsWith('./') -or $r.StartsWith('../')) { $r = $r.Substring($r.IndexOf('/') + 1) }
    $r
}

function Test-GaugeReport([string]$Feature) {
    # Scenario "Cách verify: gauge" phải PASS trong báo cáo JSON của Gauge (plugin json-report) — không tin bằng chứng
    # tự khai; báo cáo phải mới hơn mọi file đã đổi (lượt chạy cuối trên phiên bản cuối).
    if (-not $script:GaugeLinks.Count) { return }
    $root = Find-Project $Feature
    if (-not $root) { return }
    $rel = Get-ConfValue (Read-Conf $root) 'e2e.report'
    if (-not $rel) { $rel = 'reports/json-report/result.json' }
    $path = Join-Path $root $rel
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        Add-Err $rel 0 'không có báo cáo Gauge — thêm plugin json-report vào manifest.json rồi chạy lượt cuối (pipeline-check run e2e)'; return
    }
    # Scenario data table: mỗi dòng bảng là một mục riêng cùng tag (có tableRowIndex) → giữ hết, theo thứ tự báo cáo.
    $entries = New-Object System.Collections.ArrayList
    foreach ($s in @(([IO.File]::ReadAllText($path, $Utf8) | ConvertFrom-Json).specResults)) {
        $file = "$($s.fileName)".Replace('\', '/')
        foreach ($sc in @($s.scenarios)) { foreach ($t in @($sc.tags)) { [void]$entries.Add(@{ Key = "$file|$t"; St = "$($sc.executionStatus)" }) } }
    }
    foreach ($g in $script:GaugeLinks) {
        # Mọi mục mang tag (mọi dòng data table) phải passed; báo trạng thái của mục không passed đầu tiên.
        $tail = Get-SpecTail $g.Rel; $tag = $g.Sid.ToLowerInvariant(); $n = 0; $b = 0; $first = ''
        foreach ($e in $entries) {
            if ($e.Key -ceq "$tail|$tag" -or $e.Key.EndsWith("/$tail|$tag", [StringComparison]::Ordinal)) {
                $n++; if ($e.St -cne 'passed') { $b++; if ($b -eq 1) { $first = if ($e.St) { $e.St } else { '?' } } }
            }
        }
        if (-not $n) { Add-Err $rel 0 "$($g.Sid) ($($g.Rel)) không có trong báo cáo Gauge — chưa chạy trong lượt cuối" }
        elseif ($b) {
            $more = if ($n -gt 1) { " ($b/$n mục data table không passed)" } else { '' }
            Add-Err $rel 0 "$($g.Sid) ($($g.Rel)) = $first trong báo cáo Gauge$more"
        }
    }
    $at = (Get-Item -LiteralPath $path).LastWriteTimeUtc
    $files = @($script:ChangedPaths) + @($script:GaugeLinks | ForEach-Object { $_.Rel })
    foreach ($p in (Sort-Ordinal ($files | Select-Object -Unique))) {
        if (-not $p) { continue }
        $f = Join-Path $root $p
        if ((Test-Path -LiteralPath $f -PathType Leaf) -and (Get-Item -LiteralPath $f).LastWriteTimeUtc -gt $at) {
            Add-Err $p 0 'sửa sau lượt chạy Gauge cuối — chạy lại toàn bộ scenario rồi verify lại'
        }
    }
}

function Get-UsedConcepts([string]$Root, $SpecRels, $CptRels) {
    # Concept (*.cpt dưới specs.dir) được spec dùng — trực tiếp hoặc qua concept khác. Step khớp heading concept theo dạng
    # Get-StepKey ("..." và <...> → {}); step có bảng ở cuối khớp heading có thêm 1 tham số <table>.
    $used = New-Set; $concepts = New-Object System.Collections.ArrayList
    foreach ($rel in $SpecRels) {
        foreach ($l in [IO.File]::ReadAllLines((Join-Path $Root $rel), $Utf8)) {
            $m = [regex]::Match($l, '^\*[ \t]+(.*)$'); if ($m.Success) { [void]$used.Add((Get-StepKey $m.Groups[1].Value)) }
        }
    }
    foreach ($rel in $CptRels) {
        if (-not $rel) { continue }
        $c = $null
        foreach ($l in [IO.File]::ReadAllLines((Join-Path $Root $rel), $Utf8)) {
            $m = [regex]::Match($l, '^#[ \t]+(.*)$')
            if ($m.Success) { $c = @{ Key = (Get-StepKey $m.Groups[1].Value); File = $rel; Steps = (New-Object System.Collections.ArrayList); Done = $false }; [void]$concepts.Add($c); continue }
            $m = [regex]::Match($l, '^\*[ \t]+(.*)$'); if ($c -and $m.Success) { [void]$c.Steps.Add((Get-StepKey $m.Groups[1].Value)) }
        }
    }
    $out = New-Set
    do {
        $ch = $false
        foreach ($c in $concepts) {
            if ($c.Done) { continue }
            $k = $c.Key
            if ($used.Contains($k) -or ($k.EndsWith(' {}') -and $used.Contains($k.Substring(0, $k.Length - 3)))) {
                $c.Done = $true; $ch = $true; [void]$out.Add($c.File)
                foreach ($st in $c.Steps) { [void]$used.Add($st) }
            }
        }
    } while ($ch)
    , $out
}

function Get-SpecHashes {
    # Spec Gauge mà acceptance trỏ tới + concept đóng băng cùng acceptance (expected nằm trong đó): mọi *.cpt cùng thư mục
    # spec + mọi concept dưới specs.dir mà spec dùng (trực tiếp hoặc gián tiếp).
    $out = New-Object 'System.Collections.Generic.Dictionary[string,string]' ($Ordinal)
    $root = $null; $specRels = New-Object System.Collections.ArrayList
    foreach ($g in $script:GaugeLinks) {
        $root = $g.Root
        if (-not $specRels.Contains($g.Rel)) { [void]$specRels.Add($g.Rel) }
        $out[$g.Rel] = Get-Sha $g.Path
        $k = $g.Rel.LastIndexOf('/'); $relDir = if ($k -ge 0) { $g.Rel.Substring(0, $k + 1) } else { '' }
        foreach ($f in [IO.Directory]::GetFiles((Split-Path $g.Path -Parent))) {
            if ($f.EndsWith('.cpt')) { $out["$relDir$([IO.Path]::GetFileName($f))"] = Get-Sha $f }
        }
    }
    if ($root -and $specRels.Count) {
        $cpts = Get-SpecFiles (Get-AllPaths $root) (Read-Conf $root) '.cpt'
        foreach ($rel in (Get-UsedConcepts $root $specRels $cpts)) { if ($rel) { $out[$rel] = Get-Sha (Join-Path $root $rel) } }
    }
    $sorted = [ordered]@{}
    foreach ($k in (Sort-Ordinal @($out.Keys))) { if ($k) { $sorted[$k] = $out[$k] } }
    $sorted
}

function Set-Done([string]$Feature, [bool]$Passed) {
    # done_at là thứ cho phép hook mở khoá acceptance.md sau khi feature hoàn thành.
    $fz = Join-Path $Feature 'freeze.ini'
    if (-not (Test-Path -LiteralPath $fz)) { return }
    $ini = Read-Ini $fz
    $cur = Get-Section $ini 'current'
    if (-not $cur) { return }
    if ($Passed) { Set-IniValue $cur 'done_at' (Today) } else { Remove-IniKey $cur 'done_at' }
    Write-Ini $fz $ini
}

function Get-Version([string]$Text) {
    $m = [regex]::Match($Text, '\*\*Version:\*\*[ \t]*(v[0-9]+)')
    if ($m.Success) { $m.Groups[1].Value } else { $null }
}

function Invoke-Freeze([string]$Feature, [bool]$LintOnly, [string]$Reason) {
    $acc = Join-Path $Feature 'acceptance.md'
    $fz = Join-Path $Feature 'freeze.ini'
    $ini = Read-Ini $fz
    $cur = Get-Section $ini 'current'
    $lint = Get-LintFiles $Feature

    if ($LintOnly) {
        if (-not $cur) { Add-Err 'freeze.ini' 0 'chưa freeze lần nào — chạy freeze không kèm --lint-only'; Finish }
        if (-not $Reason) { Add-Err 'freeze.ini' 0 '--lint-only cần --reason (ghi user đồng ý thay đổi gì)'; Finish }
        $old = @{ Name = 'history'; Pairs = (New-Object System.Collections.ArrayList) }
        foreach ($p in $cur.Pairs) { [void]$old.Pairs.Add(@($p[0], $p[1])) }
        [void]$ini.Insert($ini.IndexOf($cur) + 1, $old)
        Remove-IniKey $cur 'lint'
        foreach ($rel in $lint.Keys) { [void]$cur.Pairs.Add(@('lint', "$rel $(Get-Sha $lint[$rel])")) }
        Set-IniValue $cur 'at' (Today)
        Set-IniValue $cur 'note' "lint refreeze: $($Reason -replace '[\r\n]+', ' ')"
        Write-Ini $fz $ini
        Finish 'PASS — lint config đã đóng băng lại'
    }

    # Đã đóng băng (có [current]): freeze chạy lại không được hợp thức hoá thứ đã bị sửa. Chưa done: acceptance hoặc
    # spec/concept Gauge lệch hash → restart (bất kể dòng trạng thái); lint lệch → chỉ qua bằng --lint-only --reason.
    # Đã done: giữ luật cũ — acceptance FROZEN bị sửa thì từ chối.
    if ($cur) {
        $doneAt = Get-IniValue $cur 'done_at'
        if ((Test-Path -LiteralPath $acc) -and (Get-Sha $acc) -cne (Get-IniValue $cur 'acceptance') -and
            (-not $doneAt -or (Get-Status ([IO.File]::ReadAllLines($acc, $Utf8))) -ceq 'FROZEN')) {
            Add-Err 'acceptance.md' 0 'đã đóng băng rồi bị sửa (hash lệch) — không đóng băng lại tại chỗ, kể cả khi trạng thái đổi về DRAFT; bắt đầu lại từ bước 1 (pipeline-check restart)'
        }
        if (-not $doneAt) { Test-FrozenSpecs $Feature $cur; Test-FrozenLints $Feature $cur }
        if ($Errors.Count) { Write-Output 'Không đóng băng lại: file đã đóng băng bị sửa.'; Finish }
    }

    Test-Analysis (Join-Path $Feature 'analysis.md')
    Test-Acceptance $acc 'plan'
    Test-Tasks (Join-Path $Feature 'tasks.md') 'plan'
    Test-Impact
    Test-ArchTasks
    $script:GatesStrict = $true; Test-Gates $Feature 'plan'; $script:GatesStrict = $false
    Test-Handoff $Feature
    if ($Errors.Count) { Write-Output 'Không đóng băng: acceptance/tasks chưa đạt.'; Finish }

    $text = [IO.File]::ReadAllText($acc, $Utf8)
    $version = Get-Version $text
    $used = @($ini | Where-Object { $_.Name -ceq 'history' } | ForEach-Object { Get-IniValue $_ 'version' })
    if (-not $cur -and $version -and $used -ccontains $version) { Add-Err 'acceptance.md' 0 "Version $version đã dùng cho acceptance cũ — tăng Version"; Finish }

    # Đọc/ghi nguyên byte qua ReadAllText/WriteAllText để giữ kiểu xuống dòng của tác giả.
    $new = ([regex]'(\*\*Trạng thái:\*\*[ \t]*)DRAFT').Replace($text, '${1}FROZEN', 1)
    $new = ([regex]'(\*\*Đóng băng:\*\*[ \t]*)chưa').Replace($new, '${1}' + (Today), 1)
    if (-not (Test-ReadOnly $acc)) { Write-Text $acc $new }
    Set-ReadOnly $acc $true

    if ($cur) { $cur.Name = 'history' }
    $c = @{ Name = 'current'; Pairs = (New-Object System.Collections.ArrayList) }
    [void]$c.Pairs.Add(@('version', $(if ($version) { $version } else { 'v?' })))
    [void]$c.Pairs.Add(@('at', (Today)))
    [void]$c.Pairs.Add(@('acceptance', (Get-Sha $acc)))
    foreach ($rel in $lint.Keys) { [void]$c.Pairs.Add(@('lint', "$rel $(Get-Sha $lint[$rel])")) }
    $specs = Get-SpecHashes
    foreach ($rel in $specs.Keys) { [void]$c.Pairs.Add(@('spec', "$rel $($specs[$rel])")) }
    [void]$ini.Insert(0, $c)
    Write-Ini $fz $ini
    Write-Output "acceptance.md: FROZEN $(Get-IniValue $c 'version'), read-only, sha256 $((Get-IniValue $c 'acceptance').Substring(0, 12))…"
    Write-Output "lint files frozen: $($lint.Count)"
    if ($specs.Count) { Write-Output "gauge files frozen: $($specs.Count)" }
    Finish
}

# ---------- restart / cleanup ----------

function Get-VersionNum([string]$Name) { $m = [regex]::Match($Name, '-v([0-9]+)\.md$'); if ($m.Success) { [int]$m.Groups[1].Value } else { 0 } }

function Get-ScenarioBlocks([string]$Path) {
    # {TS-id: nội dung block} — đủ để biết scenario nào bị bỏ/thêm/đổi giữa các version.
    $out = @{}; $sid = $null; $buf = New-Object System.Collections.ArrayList
    foreach ($l in @([IO.File]::ReadAllLines($Path, $Utf8)) + @('## end')) {
        $m = [regex]::Match($l, '^###[ \t]+(TS-[0-9]+)([^A-Za-z0-9]|$)')
        if ($m.Success -or $l -match '^#{1,2}[ \t]') {
            if ($sid) { $out[$sid] = ($buf -join "`n") }
            $buf.Clear()
            $sid = if ($m.Success) { $m.Groups[1].Value } else { $null }
        }
        if ($sid) { [void]$buf.Add($l) }
    }
    $out
}

function Remove-Archives([string]$Feature, $Ini, $ToDelete) {
    # Tóm tắt từng acceptance cũ so với bản kế tiếp vào [history], rồi xoá file. Trả về số byte giải phóng.
    $chain = New-Object System.Collections.ArrayList
    foreach ($f in (Get-ChildItem -LiteralPath $Feature -Filter 'acceptance-v*.md' | Sort-Object { Get-VersionNum $_.Name })) { [void]$chain.Add($f.FullName) }
    $accPath = Join-Path $Feature 'acceptance.md'
    if (Test-Path -LiteralPath $accPath) { [void]$chain.Add($accPath) }
    $freed = 0
    foreach ($path in ($ToDelete | Sort-Object { Get-VersionNum (Leaf $_) })) {
        $idx = $chain.IndexOf($path)
        $succ = if ($idx + 1 -lt $chain.Count) { $chain[$idx + 1] } else { $null }
        $old = Get-ScenarioBlocks $path
        $new = if ($succ) { Get-ScenarioBlocks $succ } else { @{} }
        $removed = Sort-Ordinal ($old.Keys | Where-Object { -not $new.ContainsKey($_) })
        $added = Sort-Ordinal ($new.Keys | Where-Object { -not $old.ContainsKey($_) })
        $changed = Sort-Ordinal ($old.Keys | Where-Object { $new.ContainsKey($_) -and $new[$_] -cne $old[$_] })
        $version = "v$(Get-VersionNum (Leaf $path))"
        $entry = $null
        foreach ($s in $Ini) { if ($s.Name -ceq 'history' -and (Get-IniValue $s 'version') -ceq $version -and -not (Get-IniValue $s 'archive.file')) { $entry = $s; break } }
        if (-not $entry) { $entry = @{ Name = 'history'; Pairs = (New-Object System.Collections.ArrayList) }; [void]$entry.Pairs.Add(@('version', $version)); [void]$Ini.Add($entry) }
        Set-IniValue $entry 'archive.file' (Leaf $path)
        Set-IniValue $entry 'archive.sha256' (Get-Sha $path)
        Set-IniValue $entry 'archive.scenarios' "$($old.Count)"
        Set-IniValue $entry 'archive.removed' (($removed | Where-Object { $_ }) -join ' ')
        Set-IniValue $entry 'archive.added' (($added | Where-Object { $_ }) -join ' ')
        Set-IniValue $entry 'archive.changed' (($changed | Where-Object { $_ }) -join ' ')
        Set-IniValue $entry 'archive.compared_with' $(if ($succ) { Leaf $succ } else { '-' })
        Set-IniValue $entry 'archive.deleted_at' (Today)
        $freed += (Get-Item -LiteralPath $path).Length
        Set-ReadOnly $path $false   # Windows không cho xoá file read-only
        Remove-Item -LiteralPath $path -Force
        $chain.Remove($path)
    }
    $freed
}

function Invoke-Restart([string]$Feature, [string]$Reason) {
    # Đường dẫn tuyệt đối: so với FullName của Get-ChildItem (đường dẫn tương đối làm xoá nhầm bản vừa lưu trữ).
    if (Test-Path -LiteralPath $Feature -PathType Container) { $Feature = (Resolve-Path -LiteralPath $Feature).Path }
    $acc = Join-Path $Feature 'acceptance.md'
    $fz = Join-Path $Feature 'freeze.ini'
    if (-not $Reason) { Add-Err 'restart' 0 'cần --reason'; Finish }
    if (-not (Test-Path -LiteralPath $acc)) { Add-Err 'acceptance.md' 0 'không tồn tại — không có gì để restart'; Finish }
    $version = Get-Version ([IO.File]::ReadAllText($acc, $Utf8))
    if (-not $version) { $version = 'v1' }
    $archived = Join-Path $Feature "acceptance-$version.md"
    if (Test-Path -LiteralPath $archived) { Add-Err (Leaf $archived) 0 'đã tồn tại — version trong acceptance.md không được tăng ở lần trước'; Finish }
    Rename-Item -LiteralPath $acc -NewName (Leaf $archived)
    Set-ReadOnly $archived $true
    $ini = Read-Ini $fz
    $cur = Get-Section $ini 'current'
    if ($cur) {
        $cur.Name = 'history'
        Set-IniValue $cur 'restarted_at' (Today)
        Set-IniValue $cur 'restart_reason' ($Reason -replace '[\r\n]+', ' ')
    }
    # Chỉ giữ bản vừa thay (tham chiếu khi viết lại); bản cũ hơn thu gọn thành tóm tắt.
    $older = @(Get-ChildItem -LiteralPath $Feature -Filter 'acceptance-v*.md' | Where-Object { $_.FullName -ne $archived } | ForEach-Object { $_.FullName })
    if ($older.Count) { [void](Remove-Archives $Feature $ini $older) }
    Write-Ini $fz $ini
    Write-Output "acceptance.md → $(Leaf $archived) (read-only, lưu trữ). Bắt đầu lại từ bước 1; acceptance mới: DRAFT, Version v$([int]$version.Substring(1) + 1)."
    if ($older.Count) { Write-Output "Đã thu gọn $($older.Count) acceptance cũ hơn thành tóm tắt trong freeze.ini." }
    Finish
}

function Invoke-Cleanup([string]$Feature) {
    if (Test-Path -LiteralPath $Feature -PathType Container) { $Feature = (Resolve-Path -LiteralPath $Feature).Path }
    $fz = Join-Path $Feature 'freeze.ini'
    $ini = Read-Ini $fz
    $cur = Get-Section $ini 'current'
    if (-not $cur -or -not (Get-IniValue $cur 'done_at')) { Add-Err (Leaf $Feature) 0 'chỉ dọn sau khi feature hoàn thành (verify --stage done PASS)'; Finish }
    $archives = @(Get-ChildItem -LiteralPath $Feature -Filter 'acceptance-v*.md' | ForEach-Object { $_.FullName })
    if (-not $archives.Count) { Finish 'PASS — không có acceptance cũ' }
    $freed = Remove-Archives $Feature $ini $archives
    Write-Ini $fz $ini
    Finish "PASS — đã dọn $($archives.Count) acceptance cũ ($([math]::Floor($freed / 1024) + 1) KB), tóm tắt lưu trong freeze.ini"
}

# ---------- project lint ----------

function Get-AllPaths([string]$Root) {
    # Mọi file/thư mục dưới Root (đường dẫn tương đối, dấu /), bỏ qua .git và node_modules.
    $out = New-Object System.Collections.ArrayList
    $stack = New-Object System.Collections.Stack
    $stack.Push($Root)
    while ($stack.Count) {
        $d = $stack.Pop()
        foreach ($e in [IO.Directory]::EnumerateFileSystemEntries($d)) {
            $n = [IO.Path]::GetFileName($e)
            if ($n -eq '.git' -or $n -eq 'node_modules') { continue }
            [void]$out.Add($e.Substring($Root.Length + 1).Replace('\', '/'))
            if ([IO.Directory]::Exists($e)) { $stack.Push($e) }
        }
    }
    , $out
}

function Convert-Glob([string]$Glob) {
    # Glob → regex, cùng quy tắc với bản sh: **/ = 0..n thư mục, ** = mọi thứ, * = trong 1 cấp, ? = 1 ký tự.
    $g = $Glob.Replace('\', '/'); $sb = New-Object System.Text.StringBuilder '^'
    for ($i = 0; $i -lt $g.Length; $i++) {
        $c = $g[$i]
        if ($c -eq '*' -and $i + 1 -lt $g.Length -and $g[$i + 1] -eq '*') {
            if ($i + 2 -lt $g.Length -and $g[$i + 2] -eq '/') { [void]$sb.Append('(.*/)?'); $i += 2 } else { [void]$sb.Append('.*'); $i++ }
        }
        elseif ($c -eq '*') { [void]$sb.Append('[^/]*') }
        elseif ($c -eq '?') { [void]$sb.Append('[^/]') }
        elseif ('.+()|^$[]{}\'.Contains($c)) { [void]$sb.Append('\' + $c) }
        else { [void]$sb.Append($c) }
    }
    $sb.Append('$').ToString()
}

function Find-Glob($Paths, [string]$Glob) { $rx = Convert-Glob $Glob; , @($Paths | Where-Object { $_ -cmatch $rx }) }

function Test-Conventions([string]$Root, $Conf) {
    $path = Join-Path $Root 'docs\conventions.md'
    if (-not (Test-Path -LiteralPath $path)) { Add-Err 'conventions.md' 0 'không tồn tại — tạo bằng skill sj96-project-init'; return }
    $lines = [IO.File]::ReadAllLines($path, $Utf8)
    Test-Placeholders 'conventions.md' $lines
    $groups = New-Set
    foreach ($e in $Conf) { if ($e.Key.StartsWith('lint.')) { [void]$groups.Add($e.Key.Substring(5)) } }
    $header = $null; $ids = New-Set
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $cells = Get-Cells $lines[$i]
        if ($null -eq $cells) { $header = $null; continue }
        if (Test-Separator $cells) { continue }
        if ($i + 1 -lt $lines.Count -and (Test-Separator (Get-Cells $lines[$i + 1]))) { $header = $cells; continue }
        if ($null -eq $header) { continue }
        $rid = $cells[0]
        if ($rid -cnotmatch '^[A-Z]+-[0-9]+$') { continue }
        if (-not $ids.Add($rid)) { Add-Err 'conventions.md' ($i + 1) "trùng rule ID $rid" }
        # Mức độ S1–S4 (standards/severity.md) quyết định vi phạm có sẵn được xử lý thế nào.
        $sevCol = Get-Col $header 'Mức độ'
        $sevs = @([regex]::Matches((Get-Cell $cells $sevCol), 'S[0-9]+') | ForEach-Object { $_.Value })
        if ($sevCol -lt 0 -or -not $sevs.Count) { Add-Err 'conventions.md' ($i + 1) "$rid thiếu 'Mức độ' (S1–S4)" }
        foreach ($s in $sevs) { if (@('S1', 'S2', 'S3', 'S4') -cnotcontains $s) { Add-Err 'conventions.md' ($i + 1) "$rid mức độ không hợp lệ: $s (S1–S4)" } }
        $how = Get-Cell $cells (Get-Col $header 'Kiểm bằng')
        if (-not $how) { Add-Err 'conventions.md' ($i + 1) "$rid thiếu 'Kiểm bằng'"; continue }
        foreach ($part in ($how.Split('/') | ForEach-Object { $_.Trim() })) {
            if ($part -eq 'review' -or $part.StartsWith('hook')) { continue }
            if ($part.StartsWith('comments')) {
                if (-not (Get-ConfValues $Conf 'comments.include').Count) { Add-Err 'conventions.md' ($i + 1) "$rid dựa vào 'comments' nhưng pipeline.conf chưa có comments.include" }
                continue
            }
            if ($part.StartsWith('structure')) {
                $key = if ($part.Contains('.')) { $part.Substring($part.IndexOf('.') + 1) } else { '' }
                if (-not (Get-ConfValues $Conf "structure.$key").Count) { Add-Err 'conventions.md' ($i + 1) "$rid dựa vào '$part' nhưng pipeline.conf không có structure.$key" }
                continue
            }
            $g = $part.Split(':')[0].Trim()
            if (-not $groups.Contains($g)) { Add-Err 'conventions.md' ($i + 1) "$rid dựa vào nhóm lint '$g' không có trong pipeline.conf" }
        }
    }
    if (-not $ids.Count) { Add-Err 'conventions.md' 0 'không có rule nào (ARCH-01, NAME-01...)' }
}

function Test-Debt([string]$Root) {
    # Sổ nợ kỹ thuật: S1 không được tồn đọng; S2/S3 chưa xong phải có xử lý + hạn; quá hạn → WARN.
    $path = Join-Path $Root 'docs\debt.md'
    if (-not (Test-Path -LiteralPath $path)) { return }
    $lines = [IO.File]::ReadAllLines($path, $Utf8)
    $t = Get-Table $lines 0 $lines.Count
    $cs = Get-Col $t.Header 'Mức'; $cx = Get-Col $t.Header 'Xử lý'; $cd = Get-Col $t.Header 'Hạn'; $ct = Get-Col $t.Header 'Trạng thái'
    $ids = New-Set; $today = Today
    foreach ($r in $t.Rows) {
        $id = $r.Cells[0]
        if ($id -cnotmatch '^D[0-9]+$') { Add-Err 'debt.md' $r.Line "ID không hợp lệ: $id (dạng D<n>)"; continue }
        if (-not $ids.Add($id)) { Add-Err 'debt.md' $r.Line "trùng ID $id" }
        $sev = Get-Cell $r.Cells $cs; $st = Get-Cell $r.Cells $ct; $due = Get-Cell $r.Cells $cd
        if (@('S1', 'S2', 'S3', 'S4') -cnotcontains $sev) { Add-Err 'debt.md' $r.Line "$id mức '$sev' không hợp lệ (S1–S4)"; continue }
        if (@('open', 'doing', 'done') -cnotcontains $st) { Add-Err 'debt.md' $r.Line "$id trạng thái '$st' không hợp lệ (open | doing | done)"; continue }
        if ($st -eq 'done') { continue }
        if ($sev -eq 'S1') { Add-Err 'debt.md' $r.Line "$id mức S1 chưa xử lý — S1 không được tồn đọng, sửa ngay"; continue }
        if ($sev -eq 'S4') { continue }
        if (-not (Get-Cell $r.Cells $cx)) { Add-Err 'debt.md' $r.Line "$id thiếu Xử lý (task/ticket)" }
        if ($due -cnotmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') { Add-Err 'debt.md' $r.Line "$id thiếu Hạn (YYYY-MM-DD)" }
        elseif ([string]::CompareOrdinal($due, $today) -lt 0) { $Warnings.Add("debt: $id ($sev) quá hạn $due") }
    }
}

# Comment nhắc lại code (CMT-05) — heuristic, phải giống hệt bản sh.
$SlashExt = @('.ts', '.tsx', '.js', '.jsx', '.mjs', '.java', '.kt', '.kts', '.go', '.swift', '.dart', '.c', '.cc', '.cpp', '.h', '.hpp', '.cs', '.m', '.rs', '.scala')
$HashExt = @('.py', '.sh', '.bash', '.rb', '.r', '.pl')
$Stopwords = @('a', 'an', 'the', 'of', 'to', 'and', 'or', 'is', 'are', 'this', 'that', 'it', 'for', 'in', 'on', 'with', 'by', 'be',
    'then', 'here', 'we', 'now', 'của', 'các', 'những', 'một', 'cho', 'và', 'là', 'này', 'đó', 'theo', 'từ', 'vào', 'với', 'để',
    'thì', 'biến', 'hàm', 'giá', 'trị', 'mới', 'rồi', 'sẽ', 'đã', 'đang')
$Directives = @('todo', 'fixme', 'noqa', 'type:', 'eslint', 'tslint', 'prettier', 'pylint', 'ruff', 'nolint', 'swiftlint',
    'ktlint', '@ts-', 'istanbul', 'region', 'endregion', 'mark:', 'nosec', 'pragma', '!')
# Cụm tiếng Việt → từ khoá trong code, để "// trả về user" khớp "return user". Thứ tự quan trọng (cụm dài trước).
$ViToCode = @(@('trả về', 'return'), @('kiểm tra', 'check validate'), @('khởi tạo', 'init constructor'), @('danh sách', 'list'),
    @('người dùng', 'user'), @('lấy', 'get fetch'), @('gán', 'set assign'), @('đặt', 'set'), @('gọi', 'call'),
    @('tăng', 'increment'), @('giảm', 'decrement'), @('tạo', 'create new'), @('duyệt', 'for each'), @('lặp', 'for while loop'),
    @('nếu', 'if'), @('xoá', 'delete remove'), @('xóa', 'delete remove'), @('lưu', 'save store'), @('in ra', 'print log'),
    @('cập nhật', 'update set'), @('thêm', 'add push append'))
$CodeOps = @(@('++', ' increment '), @('--', ' decrement '), @('+=', ' increment add '), @('-=', ' decrement '))

function Get-Words([string]$Text) {
    # Từ = chuỗi chữ/số ASCII hoặc ký tự ngoài ASCII; tách camelCase, viết thường.
    $t = [regex]::Replace($Text, '([a-z0-9])([A-Z])', '$1 $2')
    , @([regex]::Matches($t, '[A-Za-z0-9\u0080-\uFFFF]+') | ForEach-Object { $_.Value.ToLowerInvariant() })
}

function Test-Restates([string]$Body, [string]$CodeLine) {
    # Lưu ý: biến PowerShell không phân biệt hoa thường — đặt tên khác hẳn nhau ($CodeLine vs $codeSet).
    foreach ($op in $CodeOps) { $CodeLine = $CodeLine.Replace($op[0], $op[1]) }
    $codeSet = New-Set; foreach ($w in (Get-Words $CodeLine)) { [void]$codeSet.Add($w) }
    $text = $Body.ToLowerInvariant()
    $groups = New-Object System.Collections.ArrayList
    foreach ($p in $ViToCode) {
        if ($text.Contains($p[0])) { [void]$groups.Add(@{ Alt = $p[1].Split(' '); Verb = $true }); $text = $text.Replace($p[0], ' ') }
    }
    foreach ($w in (Get-Words $text)) { if ($Stopwords -cnotcontains $w) { [void]$groups.Add(@{ Alt = @($w); Verb = $false }) } }
    if (-not $groups.Count -or $groups.Count -gt 8) { return $false }
    $unmatched = 0; $verbHit = $false
    foreach ($g in $groups) {
        $hit = $false; foreach ($a in $g.Alt) { if ($codeSet.Contains($a)) { $hit = $true } }
        if (-not $hit) { $unmatched++ } elseif ($g.Verb) { $verbHit = $true }
    }
    if (-not $unmatched) { return $true }
    $verbHit -and $groups.Count -le 4 -and $unmatched -le 2
}

function Test-Comments([string]$Root, $Paths, $Conf) {
    foreach ($glob in (Get-ConfValues $Conf 'comments.include')) {
        foreach ($rel in (Find-Glob $Paths $glob)) {
            $full = Join-Path $Root $rel
            if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { continue }
            $ext = [IO.Path]::GetExtension($rel).ToLowerInvariant()
            $marker = if ($SlashExt -contains $ext) { '//' } elseif ($HashExt -contains $ext) { '#' } else { $null }
            if (-not $marker) { continue }
            $lines = [IO.File]::ReadAllLines($full, $Utf8)
            $skip = if ($marker -eq '#') { '##' } else { '///' }
            for ($i = 0; $i -lt $lines.Count; $i++) {
                $s = $lines[$i].Trim()
                if (-not $s.StartsWith($marker) -or $s.StartsWith($skip)) { continue }
                $body = $s.Substring($marker.Length).Trim()
                $prev = if ($i) { $lines[$i - 1].Trim() } else { '' }
                $low = $body.ToLowerInvariant()
                $directive = $false; foreach ($d in $Directives) { if ($low.StartsWith($d)) { $directive = $true } }
                # Bỏ qua: rỗng, chỉ thị của tool, dòng kẻ chia mục, hoặc dòng thuộc khối comment nhiều dòng.
                if (-not $body -or $directive -or $body -match '[-=*#~]{3,}' -or ($prev.StartsWith($marker) -and -not $prev.StartsWith('#!'))) { continue }
                $next = ''
                for ($j = $i + 1; $j -lt $lines.Count; $j++) { if ($lines[$j].Trim()) { $next = $lines[$j].Trim(); break } }
                if (-not $next -or $next.StartsWith($marker)) { continue }
                if (Test-Restates $body $next) { Add-Err $rel ($i + 1) "comment nhắc lại code (CMT-05): $s" }
            }
        }
    }
}

function Test-Scale([string]$Root, $Paths, $Conf) {
    # Chạm ngưỡng → WARN (không FAIL): tín hiệu xem xét nâng cấp cấu trúc.
    $profile = Get-ConfValue $Conf 'scale.profile'
    if (-not $profile) { return }
    $src = Get-ConfValue $Conf 'scale.src'; if (-not $src) { $src = 'src' }
    if (-not (Test-Path -LiteralPath (Join-Path $Root $src) -PathType Container)) { return }
    $hint = "profile $profile → xem xét nâng cấp cấu trúc (skill sj96-project-init, mục Nâng cấp cấu trúc)"
    $files = @($Paths | Where-Object { $_.StartsWith("$src/") -and (Test-Path -LiteralPath (Join-Path $Root $_) -PathType Leaf) -and (Leaf $_) -ne 'README.md' })
    $max = Get-ConfValue $Conf 'scale.max_depth'
    if ($max) {
        $deep = Sort-Ordinal @($files | Where-Object { $_.Substring($src.Length + 1).Split('/').Count -gt [int]$max })
        if ($deep.Count) { $Warnings.Add("scale: $($deep.Count) file sâu hơn $max cấp (vd: $($deep[0])) — $hint") }
    }
    $max = Get-ConfValue $Conf 'scale.max_files_per_dir'
    if ($max) {
        $groups = $files | Group-Object { $_.Substring(0, $_.LastIndexOf('/')) } | Sort-Object Count -Descending
        foreach ($g in $groups) { if ($g.Count -gt [int]$max) { $Warnings.Add("scale: $($g.Name) có $($g.Count) file > $max — $hint") } }
    }
    $fg = Get-ConfValue $Conf 'scale.feature_glob'
    if ($fg) {
        $features = @(foreach ($p in (Find-Glob $Paths $fg)) { if (Test-Path -LiteralPath (Join-Path $Root $p) -PathType Container) { $p } })
        $max = Get-ConfValue $Conf 'scale.max_features'
        if ($max -and $features.Count -gt [int]$max) { $Warnings.Add("scale: $($features.Count) feature > $max — $hint") }
        $max = Get-ConfValue $Conf 'scale.max_files_per_feature'
        if ($max) {
            foreach ($f in $features) {
                $n = @($Paths | Where-Object { $_.StartsWith("$f/") -and (Test-Path -LiteralPath (Join-Path $Root $_) -PathType Leaf) }).Count
                if ($n -gt [int]$max) { $Warnings.Add("scale: feature $(Leaf $f) có $n file > $max — $hint") }
            }
        }
    }
    $max = Get-ConfValue $Conf 'scale.max_shared_files'
    if ($max) {
        $n = 0
        foreach ($d in (Get-ConfValues $Conf 'scale.shared_dir')) { $n += @($Paths | Where-Object { $_.StartsWith("$d/") -and (Test-Path -LiteralPath (Join-Path $Root $_) -PathType Leaf) }).Count }
        if ($n -gt [int]$max) { $Warnings.Add("scale: shared có $n file > $max — $hint") }
    }
}

function Invoke-Lint([string]$Project, [int]$Tail, [string]$Scope = 'task') {
    $root = Find-Project $Project
    if (-not $root) { Add-Err 'docs/pipeline.conf' 0 'không tìm thấy — chạy skill sj96-project-init'; Finish }
    $conf = Read-Conf $root
    $paths = Get-AllPaths $root
    Test-Conventions $root $conf
    Test-Debt $root
    foreach ($rel in (Get-ConfValues $conf 'structure.required')) {
        if (-not (Test-Path -LiteralPath (Join-Path $root $rel))) { Add-Err $rel 0 'structure: bắt buộc có nhưng không tồn tại' }
    }
    foreach ($glob in (Get-ConfValues $conf 'structure.forbidden')) {
        foreach ($p in (Find-Glob $paths $glob)) { Add-Err $p 0 "structure: khớp mẫu cấm '$glob'" }
    }
    foreach ($v in (Get-ConfValues $conf 'structure.naming')) {
        $k = $v.IndexOf('=>'); $glob = $v.Substring(0, $k).Trim(); $rx = $v.Substring($k + 2).Trim()
        foreach ($p in (Find-Glob $paths $glob)) { if ((Leaf $p) -cnotmatch $rx) { Add-Err $p 0 "naming: tên không khớp /$rx/" } }
    }
    foreach ($v in (Get-ConfValues $conf 'structure.each_dir_has')) {
        $k = $v.IndexOf('=>'); $glob = $v.Substring(0, $k).Trim()
        $names = @($v.Substring($k + 2).Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        foreach ($d in (Find-Glob $paths $glob)) {
            if (-not (Test-Path -LiteralPath (Join-Path $root $d) -PathType Container)) { continue }
            foreach ($n in $names) { if (-not (Test-Path -LiteralPath (Join-Path (Join-Path $root $d) $n))) { Add-Err $d 0 "structure: thiếu $n" } }
        }
    }
    Test-Comments $root $paths $conf
    Test-Specs $root $paths $conf
    Test-Scale $root $paths $conf
    $skip = if ($Scope -ceq 'task') { @('conformance') } else { @() }
    Invoke-Commands $root $conf 'lint.' $Tail $skip
    Finish
}

function Invoke-Commands([string]$Root, $Conf, [string]$Prefix, [int]$Tail, [string[]]$SkipNames = @()) {
    # Chạy mọi lệnh <Prefix><name> trong pipeline.conf từ gốc project; lệnh lỗi → 1 lỗi kèm vài dòng output cuối.
    # Khoá "<Prefix><name>.pass = <chuỗi>": PASS khi output chứa chuỗi đó — cho công cụ có exit code không tin được.
    foreach ($e in $Conf) {
        if (-not $e.Key.StartsWith($Prefix) -or $e.Key.EndsWith('.pass')) { continue }
        $short = $e.Key.Substring($Prefix.Length)
        if ($SkipNames -ccontains $short) { continue }
        $pass = Get-ConfValue $Conf "$($e.Key).pass"
        Push-Location $Root
        # ComSpec luôn trỏ tới cmd.exe, kể cả khi PATH bị thu hẹp (vd: PowerShell được gọi từ Git Bash).
        try { $out = @(& $env:ComSpec /d /c "$($e.Value) 2>&1"); $code = $LASTEXITCODE } finally { Pop-Location }
        if ($pass) { if (($out -join "`n").Contains($pass)) { continue } }
        elseif ($code -eq 0) { continue }
        $shown = @($out | Select-Object -Last $Tail)
        $more = if ($out.Count -gt $shown.Count) { " (ẩn $($out.Count - $shown.Count) dòng đầu)" } else { '' }
        Add-Err $e.Key.Substring($Prefix.Length) 0 "exit $code$more`n    $($shown -join "`n    ")"
    }
}

function Invoke-Fix([string]$Project, [int]$Tail) {
    # Tự sửa format/import bằng công cụ của stack — thay cho việc agent sửa tay.
    $root = Find-Project $Project
    if (-not $root) { Add-Err 'docs/pipeline.conf' 0 'không tìm thấy — chạy skill sj96-project-init'; Finish }
    $conf = Read-Conf $root
    if (-not @($conf | Where-Object { $_.Key.StartsWith('fix.') }).Count) { Finish 'PASS — pipeline.conf chưa có lệnh fix.*' }
    Invoke-Commands $root $conf 'fix.' $Tail
    Finish
}

# ---------- lessons ----------

function Invoke-Lessons([string]$Dir) {
    $idx = Join-Path $Dir 'index.md'
    $lines = Read-Lines $idx
    if ($null -eq $lines) { Finish }
    $vocab = New-Set; $vi = -1
    for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i].Contains('Tag vocabulary')) { $vi = $i; break } }
    if ($vi -lt 0) { Add-Err 'index.md' 0 "thiếu 'Tag vocabulary'" }
    else {
        for ($i = $vi; $i -lt $lines.Count; $i++) {
            if ($lines[$i].Trim().StartsWith('|')) { break }
            foreach ($m in [regex]::Matches($lines[$i], '`(#[A-Za-z0-9_-]+)`')) { [void]$vocab.Add($m.Groups[1].Value) }
        }
    }
    $rows = (Get-Table $lines 0 $lines.Count).Rows
    $ids = New-Set
    $ldir = Join-Path $Dir 'lessons'
    foreach ($r in $rows) {
        $lid = $r.Cells[0]
        if ($lid -cnotmatch '^[SL][0-9]+$') { Add-Err 'index.md' $r.Line "ID không hợp lệ: $lid"; continue }
        if (-not $ids.Add($lid)) { Add-Err 'index.md' $r.Line "trùng ID $lid" }
        foreach ($m in [regex]::Matches((Get-Cell $r.Cells 1), '#[A-Za-z0-9_-]+')) {
            if (-not $vocab.Contains($m.Value)) { Add-Err 'index.md' $r.Line "$lid tag $($m.Value) chưa có trong vocabulary" }
        }
        if (-not (Get-Cell $r.Cells 2) -or -not (Get-Cell $r.Cells 3)) { Add-Err 'index.md' $r.Line "$lid thiếu quy tắc hoặc dấu hiệu nhận biết" }
        $file = if (Test-Path -LiteralPath $ldir) { Get-ChildItem -LiteralPath $ldir -Filter "$lid-*.md" | Select-Object -First 1 } else { $null }
        if (-not $file) { Add-Err 'index.md' $r.Line "$lid không có file lessons/$lid-<slug>.md"; continue }
        $body = [IO.File]::ReadAllLines($file.FullName, $Utf8)
        if ($body.Count -gt 20) { Add-Err $file.Name 0 'dài quá 20 dòng — rút gọn' }
        if (-not (($body -join "`n") -match '\*\*Trạng thái:\*\*[ \t]*active')) { Add-Err $file.Name 0 'có trong index nhưng không còn active — xoá khỏi index' }
    }
    if ($rows.Count -gt 60) { Add-Err 'index.md' 0 "$($rows.Count) lesson > 60 — gộp/graduate (skill sj96-shared-knowledge)" }
    if (Test-Path -LiteralPath $ldir) {
        foreach ($f in (Get-ChildItem -LiteralPath $ldir -Filter '*.md')) {
            $lid = $f.Name.Split('-')[0]
            if (-not $ids.Contains($lid) -and ([IO.File]::ReadAllText($f.FullName, $Utf8) -match '\*\*Trạng thái:\*\*[ \t]*active')) {
                Add-Err $f.Name 0 "$lid active nhưng không có trong index"
            }
        }
    }
    Finish
}

# ---------- song song: đợt task, gộp changelog theo task ----------
# Đợt = nhóm task chạy cùng lúc được: mọi phụ thuộc đã xong (hoặc ở đợt trước) và không chung file trong bảng Output.
# "Giao ngay" = task của đợt 1 chưa chạy — điều phối viên giao hết cùng lúc, chạy lại lệnh mỗi khi một task xong.
function Get-WavesData($lines, [string[]]$KhiCols) {
    # Trạng thái hợp lệ (templates/task-breakdown.md): todo | doing | done | blocked (<lý do>) — không phân biệt hoa/thường.
    # Phụ thuộc: T<n> cách nhau bằng dấu phẩy/khoảng trắng (t1 = T1), không có thì — hoặc -; dạng khác (T1–T3, "T1 (API)") là lỗi.
    # File của task: cột "Đường dẫn" của bảng trong mục "### T<n>" (bỏ backtick, bỏ ./ đầu); heading khác kết thúc mục task.
    # → Out (dòng in của waves), Errs, Warns, Ord, St, Dep, Files, Now (giao ngay), W (số đợt), Ndn, CV (ô cột <khi> của next; $null = không có cột).
    $res = @{ Out = (New-Object System.Collections.ArrayList); Errs = (New-Object System.Collections.ArrayList); Warns = (New-Object System.Collections.ArrayList)
        Ord = (New-Object System.Collections.ArrayList); St = (New-Object 'System.Collections.Generic.Dictionary[string,string]' ($Ordinal))
        Dep = (New-Object 'System.Collections.Generic.Dictionary[string,object]' ($Ordinal)); Files = (New-Object 'System.Collections.Generic.Dictionary[string,object]' ($Ordinal))
        Now = (New-Object System.Collections.ArrayList); CV = (New-Object 'System.Collections.Generic.Dictionary[string,object]' ($Ordinal)); W = 0; Ndn = 0 }
    $errs = $res.Errs; $ord = $res.Ord; $st = $res.St; $dep = $res.Dep; $files = $res.Files; $now = $res.Now
    $sec = Find-Section $lines 'Tổng quan'
    if (-not $sec) { [void]$errs.Add("thiếu mục '## Tổng quan'"); return $res }
    $t = Get-Table $lines $sec[0] $sec[1]; $dc = Get-Col $t.Header 'Phụ thuộc'; $sc = Get-Col $t.Header 'Trạng thái'
    if ($dc -lt 0) { [void]$errs.Add("bảng Tổng quan thiếu cột 'Phụ thuộc'") }
    if ($sc -lt 0) { [void]$errs.Add("bảng Tổng quan thiếu cột 'Trạng thái'") }
    if ($errs.Count) { return $res }
    $kcol = @($KhiCols | Where-Object { $_ } | ForEach-Object { Get-Col $t.Header $_ })
    foreach ($r in $t.Rows) {
        $id = $r.Cells[0]; if ($id -cnotmatch '^T[0-9]+$') { continue }
        if ($st.ContainsKey($id)) { [void]$errs.Add("trùng ID $id trong bảng Tổng quan"); continue }
        [void]$ord.Add($id); $raw = Get-Cell $r.Cells $sc; $s = ConvertTo-AsciiLower $raw
        $cv = New-Object System.Collections.ArrayList   # ô cột của <khi> (next); $null = bảng không có cột
        foreach ($kc in $kcol) { if ($kc -ge 0) { [void]$cv.Add((Get-Cell $r.Cells $kc)) } else { [void]$cv.Add($null) } }
        $res.CV[$id] = $cv
        if ($s -cmatch '^(todo|doing|done)$' -or $s -cmatch '^blocked([ \t]*\(.*\))?$') { $st[$id] = $s }
        else { $st[$id] = '?'; [void]$errs.Add("$id trạng thái '$raw' không hợp lệ (todo | doing | done | blocked (<lý do>))") }
        $raw = Get-Cell $r.Cells $dc; $ids = New-Object System.Collections.ArrayList; $okd = $true
        foreach ($tok in ($raw -split '[ \t,;]+')) {
            if (-not $tok -or $tok -ceq '—' -or $tok -ceq '-') { continue }
            if ((ConvertTo-AsciiLower $tok) -cmatch '^t[0-9]+$') { [void]$ids.Add('T' + $tok.Substring(1)) } else { $okd = $false }
        }
        $dep[$id] = $ids
        if (-not $okd) { [void]$errs.Add("$id phụ thuộc '$raw' không hợp lệ — ghi T<n> cách nhau bằng dấu phẩy, không có thì —") }
    }
    if ($errs.Count) { return $res }
    $fm = Get-FenceMask $lines; $cur = ''; $tbl = $false; $pc = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]
        if (-not $fm[$i] -and $l -match '^#+[ \t]') {
            $cur = ''; $tbl = $false
            $m = [regex]::Match($l, '^###[ \t]+(T[0-9]+)([^A-Za-z0-9]|$)')
            if ($m.Success) { $cur = $m.Groups[1].Value }
            continue
        }
        if (-not $cur) { continue }
        $c = Get-Cells $l
        if ($null -eq $c) { $tbl = $false; continue }
        if (Test-Separator $c) { continue }
        if (-not $tbl) {
            $tbl = $true; $pc = -1
            for ($j = 0; $j -lt $c.Count; $j++) { if ($c[$j].StartsWith('Đường dẫn', [StringComparison]::Ordinal)) { $pc = $j; break } }
            continue
        }
        if ($pc -lt 0 -or $pc -ge $c.Count) { continue }
        $v = $c[$pc]; $pm = [regex]::Match($v, '`([^`]+)`'); if ($pm.Success) { $v = $pm.Groups[1].Value }
        $v = Trim-Ws $v; while ($v.StartsWith('./')) { $v = $v.Substring(2) }
        if ($v) { if (-not $files.ContainsKey($cur)) { $files[$cur] = New-Object System.Collections.ArrayList }; [void]$files[$cur].Add($v) }
    }
    # done = xong; doing = đang chạy (giữ file của nó ở đợt 1, không giao lại); blocked (...) = bị chặn.
    $done = New-Set; $blk = New-Set; $run = New-Set; $pend = New-Object System.Collections.ArrayList
    foreach ($id in $ord) {
        if ($st[$id] -ceq 'done') { [void]$done.Add($id) }
        elseif ($st[$id].StartsWith('blocked')) { [void]$blk.Add($id) }
        else {
            [void]$pend.Add($id); if ($st[$id] -ceq 'doing') { [void]$run.Add($id) }
            if (-not $files.ContainsKey($id)) { [void]$res.Warns.Add("tasks.md: $id không có file Output (cột Đường dẫn) — không kiểm được xung đột file") }
        }
    }
    $res.Ndn = $done.Count
    if ($res.Ndn) { [void]$res.Out.Add('Đã xong: ' + ((@($ord | Where-Object { $done.Contains($_) })) -join ', ')) }
    if ($blk.Count) { [void]$res.Out.Add('Bị chặn: ' + ((@($ord | Where-Object { $blk.Contains($_) })) -join ', ')) }
    $w = 0
    while ($pend.Count) {
        $w++; $wf = New-Object 'System.Collections.Generic.Dictionary[string,string]' ($Ordinal); $inw = New-Object System.Collections.ArrayList; $outs = New-Object System.Collections.ArrayList; $notes = New-Object System.Collections.ArrayList
        foreach ($p in 1, 2) {
            foreach ($id in $pend) {
                if (($p -eq 1) -ne $run.Contains($id)) { continue }
                $fl = if ($files.ContainsKey($id)) { @($files[$id]) } else { @() }
                if ($p -eq 2) {
                    $ok = $true
                    foreach ($d in $dep[$id]) { if (-not $done.Contains($d)) { $ok = $false; break } }
                    if (-not $ok) { continue }
                    $clash = ''
                    foreach ($f in $fl) { if ($wf.ContainsKey($f)) { $clash = $f; break } }
                    if ($clash) { [void]$notes.Add("  ${id}: chung file ``$clash`` với $($wf[$clash]) → đợt sau"); continue }
                    if ($w -eq 1) { [void]$now.Add($id) }
                }
                foreach ($f in $fl) { if (-not $wf.ContainsKey($f)) { $wf[$f] = $id } }
                [void]$inw.Add($id); [void]$outs.Add($(if ($p -eq 1) { "$id (đang chạy)" } else { $id }))
            }
        }
        if (-not $inw.Count) {
            $w--
            $waitb = New-Set
            do {   # task chờ (trực tiếp hoặc gián tiếp) task bị chặn
                $ch = $false
                foreach ($id in $pend) {
                    if ($waitb.Contains($id)) { continue }
                    foreach ($d in $dep[$id]) { if ($blk.Contains($d) -or $waitb.Contains($d)) { [void]$waitb.Add($id); $ch = $true; break } }
                }
            } while ($ch)
            $wl = @($pend | Where-Object { $waitb.Contains($_) }); $rest = @($pend | Where-Object { -not $waitb.Contains($_) })
            if ($wl.Count) { [void]$res.Out.Add("Chờ task bị chặn: $($wl -join ', ')") }
            if ($rest.Count) { [void]$errs.Add("không xếp được $($rest -join ', ') — phụ thuộc vòng hoặc phụ thuộc task không có trong bảng Tổng quan"); $res.W = $w; return $res }
            break
        }
        [void]$res.Out.Add("Đợt ${w}: $($outs -join ', ')")
        foreach ($n in $notes) { [void]$res.Out.Add($n) }
        foreach ($id in $inw) { [void]$done.Add($id); $pend.Remove($id) }
    }
    if ($w -gt 0) {
        [void]$res.Out.Add('Giao ngay: ' + $(if ($now.Count) { $now -join ', ' } else { '— (chờ task đang chạy xong)' }))
        if ($now.Count) { [void]$res.Out.Add("BATCH: $($now.Count) implementer — spawn song song; verifier sau từng handoff") }
    }
    $res.W = $w
    $res
}

function Invoke-Waves([string]$Feature) {
    $lines = Read-Lines (Join-Path $Feature 'tasks.md')
    if ($null -eq $lines) { Finish }
    $wd = Get-WavesData $lines @()
    foreach ($o in $wd.Out) { Write-Output $o }
    foreach ($x in $wd.Warns) { $Warnings.Add($x) }
    foreach ($e in $wd.Errs) { Add-Err 'tasks.md' 0 $e }
    if ($Errors.Count) { Finish }
    Finish "PASS ($($wd.W) đợt, $($wd.Ord.Count - $wd.Ndn) task chưa xong)"
}

function Get-FragmentNames([string]$Dir) {
    # changelog/*.md (không phân biệt hoa/thường): T<n>.md theo số task, rồi tên khác theo ordinal — giống bản sh.
    if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { return , @() }
    $keyed = foreach ($f in (Get-ChildItem -LiteralPath $Dir -File)) {
        $n = $f.Name
        if ($n.Length -lt 4 -or -not (ConvertTo-AsciiLower $n).EndsWith('.md')) { continue }
        $m = [regex]::Match($n, '^[Tt]([0-9]+)\.[Mm][Dd]$')
        if ($m.Success) { ('0 {0:D12}' -f [long]$m.Groups[1].Value) + "`t$n" } else { "1 $n`t$n" }
    }
    $out = New-Object System.Collections.ArrayList
    foreach ($k in (Sort-Ordinal @($keyed))) { if ($k) { [void]$out.Add($k.Substring($k.IndexOf("`t") + 1)) } }
    , $out.ToArray()
}

function Invoke-MergeChangelog([string]$Feature) {
    # Gộp changelog/<task>.md (mỗi agent ghi file riêng khi chạy song song) vào changelog.md: chèn ngay sau dòng cuối của
    # bảng changelog (header có cột Task, Thao tác, Đường dẫn); không có bảng → tạo header ở cuối file rồi chèn.
    # Giữ kiểu xuống dòng của file (CRLF nếu file đang dùng CRLF).
    if (-not (Test-Path -LiteralPath $Feature -PathType Container)) { Add-Err (Leaf $Feature) 0 'không tồn tại'; Finish }
    $dir = Join-Path $Feature 'changelog'; $out = Join-Path $Feature 'changelog.md'
    $names = Get-FragmentNames $dir
    if (-not $names.Count) {
        if (Test-Path -LiteralPath $dir -PathType Container) { try { Remove-Item -LiteralPath $dir -ErrorAction Stop } catch {} }
        Finish 'PASS — không có changelog/<task>.md để gộp'
    }
    if (-not (Test-Path -LiteralPath $out -PathType Leaf)) {
        $title = Leaf ((Resolve-Path -LiteralPath $Feature).Path.TrimEnd('\', '/'))
        Write-Text $out "# $title — Changelog`n"
    }
    $rows = New-Object System.Collections.ArrayList; $m = 0
    foreach ($name in $names) {
        foreach ($l in [IO.File]::ReadAllLines((Join-Path $dir $name), $Utf8)) {
            if ($l -match '^[ \t]*\|' -and $l -notmatch '^[ \t]*\|[-:| \t]+\|[ \t]*$' -and -not ($l.Contains('Thao tác') -and $l.Contains('Đường dẫn'))) { [void]$rows.Add($l) }
        }
        $m++
    }
    $eol = if ([IO.File]::ReadAllText($out, $Utf8).Contains("`r`n")) { "`r`n" } else { "`n" }
    $lines = [IO.File]::ReadAllLines($out, $Utf8); $no = $lines.Count
    $fm = Get-FenceMask $lines; $h = -1
    for ($i = 0; $i -lt $no - 1 -and $h -lt 0; $i++) {
        if ($fm[$i]) { continue }
        $c = Get-Cells $lines[$i]
        if ($null -eq $c -or (Test-Separator $c)) { continue }
        $ht = $false; $ho = $false; $hp = $false
        foreach ($x in $c) {
            if ($x.StartsWith('Task', [StringComparison]::Ordinal)) { $ht = $true }
            if ($x.StartsWith('Thao tác', [StringComparison]::Ordinal)) { $ho = $true }
            if ($x.StartsWith('Đường dẫn', [StringComparison]::Ordinal)) { $hp = $true }
        }
        if ($ht -and $ho -and $hp -and -not $fm[$i + 1] -and (Test-Separator (Get-Cells $lines[$i + 1]))) { $h = $i }
    }
    if ($h -ge 0) { $e = $h + 1; while ($e + 1 -lt $no -and -not $fm[$e + 1] -and $null -ne (Get-Cells $lines[$e + 1])) { $e++ } }
    else { $e = $no - 1 }
    $sb = New-Object System.Text.StringBuilder
    for ($i = 0; $i -le $e; $i++) { [void]$sb.Append($lines[$i]).Append($eol) }
    if ($h -lt 0) {
        if ($no -and (Trim-Ws $lines[$no - 1])) { [void]$sb.Append($eol) }
        [void]$sb.Append("| Ngày | Task | Thao tác | Đường dẫn | Thay đổi | Vì sao | Commit |$eol|---|---|---|---|---|---|---|$eol")
    }
    foreach ($r in $rows) { [void]$sb.Append($r).Append($eol) }
    for ($i = $e + 1; $i -lt $no; $i++) { [void]$sb.Append($lines[$i]).Append($eol) }
    Write-Text $out $sb.ToString()
    foreach ($name in $names) { Remove-Item -LiteralPath (Join-Path $dir $name) -Force }
    try { Remove-Item -LiteralPath $dir -ErrorAction Stop } catch {}
    Finish "PASS — đã gộp $($rows.Count) dòng từ $m file changelog/<task>.md vào changelog.md"
}

function Test-Fragments([string]$Feature) {
    # verify done: không còn changelog/<task>.md (*.md, không phân biệt hoa/thường) chưa gộp.
    foreach ($name in (Get-FragmentNames (Join-Path $Feature 'changelog'))) {
        if ($name) { Add-Err "changelog/$name" 0 'chưa gộp vào changelog.md — chạy pipeline-check merge-changelog' }
    }
}

# ---------- verify dùng lại (verify, next) ----------

function Reset-VerifyState {
    # Trạng thái dùng chung của các hàm kiểm — đặt lại trước mỗi lượt verify trong cùng tiến trình (next: nhiều hồ sơ, nhiều stage).
    $script:Plan = New-Object System.Collections.ArrayList; $script:PlanSet = New-Set; $script:TaskSet = New-Set
    $script:Impact = New-Object System.Collections.ArrayList; $script:ScenarioIds = New-Set; $script:CheckIds = New-Set
    $script:ReqIds = New-Set; $script:GaugeLinks = New-Object System.Collections.ArrayList
    $script:ChangedPaths = New-Object System.Collections.ArrayList; $script:TaskOrder = New-Object System.Collections.ArrayList
    $script:ArchTasks = New-Object System.Collections.ArrayList; $script:ArchLine = 0; $script:Reviews = [ordered]@{}
    $script:Pipe = ''; $script:UiUx = ''; $script:Tech = ''; $script:ImpMax = 0
    $Errors.Clear(); $Warnings.Clear()
}

function Invoke-VerifyChecks([string]$Feature, [string]$Stage) {
    # Mọi kiểm của verify cho việc có triển khai (plan|done); lỗi vào $Errors, không ghi file.
    $script:Stage = $Stage
    $pipe0 = Get-PipeOf $Feature
    Test-Analysis (Join-Path $Feature 'analysis.md')
    Test-Acceptance (Join-Path $Feature 'acceptance.md') $Stage
    Test-Tasks (Join-Path $Feature 'tasks.md') $Stage
    if ($Stage -eq 'plan') { Test-WavesSnapshot $Feature }
    Test-Impact
    Test-ArchTasks
    if ($Stage -eq 'done') { Test-Changelog $Feature }
    Test-Checkpoints $Feature
    Test-Gates $Feature $Stage
    Test-Handoff $Feature
    foreach ($w in (Get-ReviewsUnknown $Feature)) { $Warnings.Add($w) }
    if ($Stage -ne 'done') { return }
    if (@('Migration', 'Hạ tầng', 'Sửa dữ liệu') -ccontains $pipe0) { Test-ProdRuns $Feature $pipe0 }
    Test-Fragments $Feature; Test-GaugeReport $Feature; Test-Freeze $Feature
}

function Get-SlugPipe([string]$Slug) {
    # Pipeline suy từ tiền tố slug, rỗng nếu không suy được (next khi chưa có analysis.md — BR-9 dòng 1).
    foreach ($pp in $SlugPrefixes) { if ($Slug.StartsWith($pp[0], [StringComparison]::Ordinal)) { return $pp[1] } }
    ''
}

# next:begin — lệnh next (BR-9, BR-10, BR-16, R15, R17): bộ máy duyệt các dòng của Pipeline trong flow.conf theo thứ tự.
# Vùng này không nêu tên Pipeline nào (R29, TS-165): thứ tự, song song, người làm, cổng, kiểu "xong khi" là dữ liệu của
# flow.conf; code chỉ giữ tập cổng của user/điều phối viên và tập kiểu kiểm. Chỉ đọc: không ghi file, không chạy lint/test.
$NxFlow = Join-Path (Split-Path $PSScriptRoot -Parent) 'flow.conf'

function Get-NxRows([string]$Pipe, [string]$FeatureDir) {
    # Khai báo pipeline.<P> (Decl) và dòng bước của P theo thứ tự (ô trống → '-').
    $flowPath = $NxFlow
    if ($FeatureDir) {
        $fp = Join-Path $FeatureDir 'flow.conf'
        if (Test-Path -LiteralPath $fp -PathType Leaf) { $flowPath = $fp }
    }
    elseif ($script:NxD) {
        $fp = Join-Path $script:NxD 'flow.conf'
        if (Test-Path -LiteralPath $fp -PathType Leaf) { $flowPath = $fp }
    }
    $decl = ''; $rows = New-Object System.Collections.ArrayList
    foreach ($l in [IO.File]::ReadAllLines($flowPath, $Utf8)) {
        $t = Trim-Ws $l
        if (-not $t -or $t.StartsWith('#')) { continue }
        if ($t.IndexOf('|') -lt 0) {
            $k = $t.IndexOf('=')
            if (-not $decl -and $t.StartsWith('pipeline.', [StringComparison]::Ordinal) -and $k -gt 9 -and (Trim-Ws $t.Substring(9, $k - 9)) -ceq $Pipe) { $decl = Trim-Ws $t.Substring($k + 1) }
            continue
        }
        $c = $t.Split('|')
        if ($c.Count -ne 11 -or (Trim-Ws $c[0]) -cne $Pipe) { continue }
        $v = @($c | ForEach-Object { $x = Trim-Ws $_; if ($x) { $x } else { '-' } })
        [void]$rows.Add(@{ Grp = $v[1]; Id = $v[2]; Who = $v[3]; Khi = $v[4]; Cho = $v[5]; Sau = $v[6]; Out = $v[7]; Hof = $v[9]; Done = $v[10] })
    }
    @{ Decl = $decl; Rows = $rows }
}

function Get-NxFile([string]$Name) {
    $p = Join-Path $script:NxD $Name
    if (Test-Path -LiteralPath $p -PathType Leaf) { , [IO.File]::ReadAllLines($p, $Utf8) } else { , [string[]]@() }
}

function Test-NxCp1 {
    # Checkpoint 1 theo dòng Trạng thái (BR-9 dòng 3): Đã xác nhận, hoặc Checkpoint 1 đã duyệt (hồ sơ kiểu cũ).
    foreach ($l in (Get-NxFile 'analysis.md')) {
        if ($l.Contains('Trạng thái:')) { return ($l.Contains('Đã xác nhận') -or $l.Contains('Checkpoint 1 đã duyệt')) }
    }
    $false
}

function Get-NxOpenQuestions {
    $a = Get-NxFile 'analysis.md'; $n = 0
    $sec = Find-Section $a '12. Câu hỏi mở'
    if ($sec) {
        $t = Get-Table $a $sec[0] $sec[1]; $qc = Get-Col $t.Header 'Câu hỏi'; $ac = Get-Col $t.Header 'Trả lời'
        foreach ($r in $t.Rows) { if ((Get-Cell $r.Cells $qc) -and -not (Get-Cell $r.Cells $ac)) { $n++ } }
    }
    $n
}

function Test-NxHigh {
    # Mức tổng của bảng mức độ ảnh hưởng ≥ Cao → mỗi lăng kính một dòng ∥ (R17).
    $a = Get-NxFile 'analysis.md'; $v = ''
    $sec = Find-Section $a 'Mức độ ảnh hưởng hệ thống' 3
    if ($sec) { $v = Get-OptVal (Get-Field $a[$sec[0]..($sec[1] - 1)] 'Mức tổng') }
    ($v -ceq 'Cao' -or $v -ceq 'Nghiêm trọng')
}

function Test-NxKhi([string]$Khi) {
    # Điều kiện <khi> KEY=VAL: field ở analysis.md, không có thì cột của bảng Tổng quan (tasks.md, có task mang giá trị đó).
    if ($Khi -ceq '-') { return $true }
    $k = $Khi.IndexOf('='); $key = $Khi.Substring(0, [Math]::Max($k, 0)); $val = $Khi.Substring($k + 1)
    if ($k -lt 0) { $key = $Khi; $val = $Khi }
    $v = Get-Field (Get-NxFile 'analysis.md') $key
    if ($null -ne $v) { return ((Get-OptVal $v) -ceq $val) }
    $tl = Get-NxFile 'tasks.md'; $sec = Find-Section $tl 'Tổng quan'
    if ($sec) {
        $t = Get-Table $tl $sec[0] $sec[1]; $c = Get-Col $t.Header $key
        if ($c -ge 0) { foreach ($r in $t.Rows) { if ((Get-Cell $r.Cells $c) -ceq $val) { return $true } } }
    }
    $false
}

function Get-NxPendingTasks([string]$Key, [string]$Val) {
    # Task chưa done (lọc theo cột Key = Val khi bảng có cột đó), cách nhau ", ".
    $tl = Get-NxFile 'tasks.md'; $ids = New-Object System.Collections.ArrayList
    $sec = Find-Section $tl 'Tổng quan'
    if ($sec) {
        $t = Get-Table $tl $sec[0] $sec[1]; $sc = Get-Col $t.Header 'Trạng thái'; $c = if ($Key) { Get-Col $t.Header $Key } else { -1 }
        foreach ($r in $t.Rows) {
            $id = Get-Cell $r.Cells 0
            if ($id -cnotmatch '^T[0-9]+$' -or ($c -ge 0 -and (Get-Cell $r.Cells $c) -cne $Val)) { continue }
            if ((ConvertTo-AsciiLower (Get-Cell $r.Cells $sc)) -cne 'done') { [void]$ids.Add($id) }
        }
    }
    $ids -join ', '
}

function Test-NxCheckpointRow([string]$Name, [string]$Result) {
    # Dòng cuối mang tên $Name trong checkpoints.md có Kết quả $Result (R32, câu 20: file chỉ ghi thêm ở cuối).
    $r = ''
    foreach ($l in (Get-NxFile 'checkpoints.md')) { $c = Get-Cells $l; if ($null -ne $c -and $c.Count -ge 2 -and $c[0] -ceq $Name) { $r = $c[1] } }
    $r -ceq $Result
}

function Test-NxFieldOk([string]$Field) {
    $a = Get-NxFile 'analysis.md'; $sec = Find-Section $a '2. Phạm vi'
    if (-not $sec) { return $false }
    $v = Get-OptVal (Get-Field $a[$sec[0]..($sec[1] - 1)] $Field)
    [bool]$v
}

function Test-NxProdRunsOk {
    $path = Join-Path $script:NxD 'prod-runs.md'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $false }
    $bak = [string[]]$Errors.ToArray(); $Errors.Clear()
    Test-ProdRuns $script:NxD ''
    $bad = $Errors.Count; $Errors.Clear(); foreach ($e in $bak) { $Errors.Add($e) }
    -not $bad
}

function Test-NxGopOk {
    $slug = Split-Path (Resolve-Path -LiteralPath $script:NxD).Path -Leaf
    $root = Find-Project $script:NxD; if (-not $root) { return $false }
    if ($slug.StartsWith('housekeeping-', [StringComparison]::Ordinal)) {
        $d = $slug.Substring(13)
        return (Test-Path -LiteralPath (Join-Path $root "docs/housekeeping/$d-report.md") -PathType Leaf)
    }
    $a = Get-NxFile 'analysis.md'; $sec = Find-Section $a '2. Phạm vi'
    if (-not $sec) { return $false }
    $dir = Get-OptVal (Get-Field $a[$sec[0]..($sec[1] - 1)] 'Thư mục spike')
    if (-not $dir) { return $false }
    $p = $dir.TrimEnd('/')
    return (Test-Path -LiteralPath (Join-Path $root "$p.md") -PathType Leaf)
}

function Test-NxDuyetXoaOk {
    $slug = Split-Path (Resolve-Path -LiteralPath $script:NxD).Path -Leaf
    $root = Find-Project $script:NxD; if (-not $root) { return $false }
    if (-not $slug.StartsWith('housekeeping-', [StringComparison]::Ordinal)) { return $false }
    $d = $slug.Substring(13)
    Test-Path -LiteralPath (Join-Path $root "docs/housekeeping/$d-approved.txt") -PathType Leaf
}

function Test-NxGiamNheOk {
    $rf = Join-Path $script:NxD 'report.md'
    if (-not (Test-Path -LiteralPath $rf -PathType Leaf)) { return $false }
    $insec = $false
    foreach ($l in (Get-Content -LiteralPath $rf -Encoding UTF8)) {
        if ($l -match '^##[ \t]+Giảm nhẹ') { $insec = $true; continue }
        if ($insec -and $l -match '^## ') { break }
        if ($insec -and $l.Trim() -and $l -match 'duyệt|đồng ý') { return $true }
    }
    $false
}

function Test-NxSectionOk([string]$Rel, [string]$Sec) {
    $rf = Join-Path $script:NxD $Rel
    if (-not (Test-Path -LiteralPath $rf -PathType Leaf)) { return $false }
    $insec = $false
    foreach ($l in (Get-Content -LiteralPath $rf -Encoding UTF8)) {
        if ($l -match "^##[ \t]+$([regex]::Escape($Sec))(\s|$)") { $insec = $true; continue }
        if ($insec -and $l -match '^## ') { break }
        if ($insec -and $l.Trim() -and $l -notmatch '^\|[-| ]+\|$') { return $true }
    }
    $false
}

function Test-NxVerifyTestsOk([string]$Rel) {
    $tf = Join-Path $script:NxD $Rel
    if (-not (Test-Path -LiteralPath $tf -PathType Leaf)) { return $false }
    $bak = [string[]]$Errors.ToArray(); $script:ReqIds = New-Set
    $af = Join-Path $script:NxD 'analysis.md'
    if (Test-Path -LiteralPath $af -PathType Leaf) { Get-ReqIds $af }
    $Errors.Clear(); Test-Acceptance $tf 'tests'
    $bad = $Errors.Count; $Errors.Clear(); foreach ($e in $bak) { $Errors.Add($e) }
    -not $bad
}

function Add-NxLine([string]$Who, [string]$Task, [string]$In, [string]$Out, [string]$Done) {
    # Một dòng NEXT (BR-10).
    $script:NxL.Add("NEXT $Who · $Task · đầu vào: $In · output: $Out · xong khi: $Done")
}

function Join-NxOut([string]$Out, [string]$Hof) {
    $x = ''
    if ($Out -cne '-') { $x = $Out }
    if ($Hof -cne '-') { $x = if ($x) { "$x, $Hof" } else { $Hof } }
    if ($x) { $x } else { '-' }
}

function Invoke-NxVerify([string]$Stage) {
    # Lỗi verify của hồ sơ, một lần mỗi stage (dùng lại hàm kiểm trong cùng tiến trình, không gọi lại script).
    if ($script:NxV.Contains($Stage)) { return }
    Reset-VerifyState
    $null = Invoke-VerifyChecks $script:NxD $Stage
    $script:NxV[$Stage] = [string[]]$Errors.ToArray()
    $script:NxR[$Stage] = [string[]]@($script:Reviews.Keys)
    $Errors.Clear(); $Warnings.Clear()
}

function Get-NxPart([string]$Stage, [string]$Part) {
    # Lỗi verify của một phần: analysis (trừ câu hỏi mục 12 chưa trả lời), q, impact (mục 6.4, 7 — trừ cột Xử lý), acceptance,
    # tasks (gồm cột Xử lý), other, pre (mọi lỗi trừ reviewer-done), all.
    Invoke-NxVerify $Stage
    $a = Get-NxFile 'analysis.md'; $s1 = 0; $e1 = 0; $s2 = 0; $e2 = 0
    $sec = Find-Section $a '6.4 Độ phù hợp kiến trúc' 3; if ($sec) { $s1 = $sec[0] + 1; $e1 = $sec[1] + 1 }
    $sec = Find-Section $a '7. Ảnh hưởng kỹ thuật'; if ($sec) { $s2 = $sec[0] + 1; $e2 = $sec[1] + 1 }
    $out = New-Object System.Collections.ArrayList
    foreach ($l in $script:NxV[$Stage]) {
        $i = $l.IndexOf(':'); $f = if ($i -ge 0) { $l.Substring(0, $i) } else { $l }
        $m = [regex]::Match($l, '^[^:]*:([0-9]+): '); $ln = if ($m.Success) { [long]$m.Groups[1].Value } else { 0 }
        if ($f -ceq 'analysis.md') {
            if ($l.Contains('câu hỏi mở chưa có trả lời của user')) { $k = 'q' }
            elseif ($l.Contains('cột Xử lý') -or $l.Contains('không có trong tasks.md')) { $k = 'tasks' }
            elseif (($s1 -and $ln -ge $s1 -and $ln -lt $e1) -or ($s2 -and $ln -ge $s2 -and $ln -lt $e2) -or
                (-not $ln -and ($l.Contains('6.4') -or $l.Contains('Mức độ ảnh hưởng') -or $l.Contains('7. Ảnh hưởng')))) { $k = 'impact' }
            else { $k = 'analysis' }
        }
        elseif ($f -ceq 'acceptance.md') { $k = 'acceptance' }
        elseif ($f -ceq 'tasks.md') { $k = 'tasks' }
        else { $k = 'other' }
        if ($Part -ceq $k -or $Part -ceq 'all' -or ($Part -ceq 'pre' -and $f -cne 'reviews/reviewer-done.md')) { [void]$out.Add($l) }
    }
    , $out.ToArray()
}

function Test-NxFrozen {
    # Kế hoạch đã đóng băng (freeze.ini có [current]): freeze chỉ chạy khi verify plan PASS → các kiểm của kế hoạch coi như xong.
    $fz = Join-Path $script:NxD 'freeze.ini'
    (Test-Path -LiteralPath $fz -PathType Leaf) -and ($null -ne (Get-Section (Read-Ini $fz) 'current'))
}

function Get-NxOwner([string]$Path) {
    # Người làm của dòng đầu tiên có output hoặc handoff chứa file đó (BR-9b(2)); không có → điều phối viên.
    foreach ($r in $script:NxRows) {
        foreach ($tok in ("$($r.Out) $($r.Hof)" -split '[ ,()+]+')) {
            if ($tok -and $tok -cne '-' -and ($Path -ceq $tok -or $Path.EndsWith("/$tok", [StringComparison]::Ordinal))) { return $r.Who }
        }
    }
    'điều phối viên'
}

function Get-NxFindings([string]$Path) {
    # Phát hiện S1/S2 còn mở của một file review → @(#, mức, đường dẫn ở cột Vị trí).
    $out = New-Object System.Collections.ArrayList
    $lines = [IO.File]::ReadAllLines($Path, $Utf8)
    $sec = Find-Section $lines 'Phát hiện'
    if (-not $sec) { return , $out.ToArray() }
    $t = Get-Table $lines $sec[0] $sec[1]
    $nc = Get-Col $t.Header '#'; $lc = Get-Col $t.Header 'Mức'; $pc = Get-Col $t.Header 'Vị trí'; $sc = Get-Col $t.Header 'Trạng thái'
    foreach ($r in $t.Rows) {
        $lv = Get-Cell $r.Cells $lc; $st = Get-Cell $r.Cells $sc
        $o1 = $lv -ceq 'S1' -and -not $st.StartsWith('Đã xử lý', [StringComparison]::Ordinal)
        $o2 = $lv -ceq 'S2' -and -not $st.StartsWith('Đã xử lý', [StringComparison]::Ordinal) -and
            -not ($st.StartsWith('Chấp nhận', [StringComparison]::Ordinal) -and $st -cmatch 'user (yêu cầu|quyết định|đồng ý)')
        if (-not ($o1 -or $o2)) { continue }
        $v = (Get-Cell $r.Cells $pc).Replace('`', '')
        $m = [regex]::Match($v, '[A-Za-z0-9_./-]+\.[A-Za-z0-9]+'); if ($m.Success) { $v = $m.Value }
        $n = Get-Cell $r.Cells $nc
        [void]$out.Add(@($(if ($n) { $n } else { '?' }), $lv, $(if ($v) { $v } else { '-' })))
    }
    , $out.ToArray()
}

function Test-NxGate([string]$Gate) {
    # 0 đã qua; 1 chưa qua (đã ghi dòng của user/điều phối viên); 2 cổng chưa hỗ trợ (NxWhy).
    switch -CaseSensitive ($Gate) {
        'cau-hoi' {
            $q = Get-NxOpenQuestions; if (-not $q) { return 0 }
            Add-NxLine 'user' "trả lời câu hỏi mục 12 ($q câu chưa có Trả lời)" 'analysis.md mục 12' 'analysis.md mục 12 cột Trả lời' 'không còn câu hỏi chưa trả lời'
        }
        'checkpoint-1' {
            if ((Test-NxCp1) -or (Test-Path -LiteralPath (Join-Path $script:NxD 'acceptance.md') -PathType Leaf) -or (Test-Path -LiteralPath (Join-Path $script:NxD 'tasks.md') -PathType Leaf)) { return 0 }
            Add-NxLine 'điều phối viên' 'trình checkpoint 1 (user duyệt phân tích)' $script:NxIn 'analysis.md dòng Trạng thái: Đã xác nhận' 'Trạng thái chứa Đã xác nhận'
        }
        'freeze' {
            if (Test-NxFrozen) { return 0 }
            Add-NxLine 'điều phối viên' 'checkpoint 2 → freeze (user duyệt acceptance + task list)' $script:NxIn 'freeze.ini' 'freeze.ini có [current]'
        }
        'merge-changelog' {
            $q = @(Get-FragmentNames (Join-Path $script:NxD 'changelog') | Where-Object { $_ }).Count; if (-not $q) { return 0 }
            Add-NxLine 'điều phối viên' "merge-changelog ($q file changelog/<task>.md)" 'changelog/' 'changelog.md' 'không còn changelog/<task>.md chưa gộp'
        }
        'release' {
            if (Test-NxCheckpointRow 'release' 'điều phối viên xong') { return 0 }
            Add-NxLine 'điều phối viên' 'release (CHANGELOG, cleanup, lesson)' $script:NxIn 'checkpoints.md dòng release' 'dòng cuối tên release trong checkpoints.md là điều phối viên xong'
        }
        default {
            if ($Gate.StartsWith('checkpoint:', [StringComparison]::Ordinal)) {
                $cp = $Gate.Substring(11)
                if (Test-NxCheckpointRow $cp 'user duyệt') { return 0 }
                Add-NxLine 'điều phối viên' "trình checkpoint $cp → user duyệt → ghi checkpoints.md" $script:NxIn "checkpoints.md dòng $cp" "dòng cuối tên $cp trong checkpoints.md là user duyệt"
                return 1
            }
            if ($Gate.StartsWith('field:', [StringComparison]::Ordinal)) {
                $fn = $Gate.Substring(6)
                if (Test-NxFieldOk $fn) { return 0 }
                Add-NxLine 'analyst' "phân tích chọn và ghi field $fn ở analysis.md mục 2" $script:NxIn "analysis.md mục 2 field $fn" "mục 2 có $fn"
                return 1
            }
            switch ($Gate) {
                'chay-that' {
                    if ((Test-NxCheckpointRow 'chay-that' 'điều phối viên xong') -and (Test-NxProdRunsOk)) { return 0 }
                    Add-NxLine 'điều phối viên' 'trình lần chạy thật → user duyệt lần đó → chạy → ghi prod-runs.md' $script:NxIn 'prod-runs.md, checkpoints.md dòng chay-that' 'prod-runs.md hợp lệ và dòng cuối chay-that là điều phối viên xong'
                }
                'build' {
                    if (Test-NxCheckpointRow 'build' 'điều phối viên xong') { return 0 }
                    Add-NxLine 'điều phối viên' 'build (kiểm tra build/release trước khi tiếp)' $script:NxIn 'checkpoints.md dòng build' 'dòng cuối tên build trong checkpoints.md là điều phối viên xong'
                }
                'dang' {
                    if (Test-NxCheckpointRow 'dang' 'điều phối viên xong') { return 0 }
                    Add-NxLine 'điều phối viên' 'dang (đăng lên PR/Confluence theo output)' $script:NxIn 'checkpoints.md dòng dang' 'dòng cuối tên dang trong checkpoints.md là điều phối viên xong'
                }
                'changelog-project' {
                    if (Test-NxCheckpointRow 'changelog-project' 'điều phối viên xong') { return 0 }
                    Add-NxLine 'điều phối viên' 'changelog-project (ghi CHANGELOG.md project)' $script:NxIn 'checkpoints.md dòng changelog-project' 'dòng cuối changelog-project là điều phối viên xong'
                }
                'don' {
                    if (Test-NxCheckpointRow 'don' 'điều phối viên xong') { return 0 }
                    Add-NxLine 'điều phối viên' 'don (xoá thư mục tạm)' $script:NxIn 'checkpoints.md dòng don' 'dòng cuối don là điều phối viên xong'
                }
                'go-no-go' {
                    if (Test-NxCheckpointRow 'go-no-go' 'user duyệt') { return 0 }
                    Add-NxLine 'điều phối viên' 'go/no-go (user quyết định)' $script:NxIn 'checkpoints.md dòng go-no-go' 'dòng cuối go-no-go là user duyệt'
                }
                'giam-nhe' {
                    if (Test-NxGiamNheOk) { return 0 }
                    Add-NxLine 'điều phối viên' 'trình biện pháp giảm nhẹ → user duyệt từng biện pháp → thực hiện → ghi report.md mục Giảm nhẹ' $script:NxIn 'report.md mục Giảm nhẹ' 'mục Giảm nhẹ có dòng biện pháp kèm câu duyệt'
                }
                'gop' {
                    if (Test-NxGopOk) { return 0 }
                    $slug = Split-Path (Resolve-Path -LiteralPath $script:NxD).Path -Leaf
                    if ($slug.StartsWith('housekeeping-', [StringComparison]::Ordinal)) {
                        $d = $slug.Substring(13)
                        Add-NxLine 'điều phối viên' "gộp báo cáo housekeeping docs/housekeeping/${d}-report.md" $script:NxIn "docs/housekeeping/${d}-report.md" 'có file báo cáo gộp'
                    }
                    else { Add-NxLine 'điều phối viên' 'gộp kết quả spike (file tổng hợp trong Thư mục spike)' $script:NxIn 'Thư mục spike + file .md' 'có file tổng hợp' }
                }
                'duyet-xoa' {
                    if (Test-NxDuyetXoaOk) { return 0 }
                    $slug = Split-Path (Resolve-Path -LiteralPath $script:NxD).Path -Leaf; $d = $slug.Substring(13)
                    Add-NxLine 'điều phối viên' "duyệt xoá (user duyệt danh sách → ghi docs/housekeeping/${d}-approved.txt)" $script:NxIn "docs/housekeeping/${d}-approved.txt" 'có file approved'
                }
                default { $script:NxWhy = "flow.conf: cổng '$Gate' chưa hỗ trợ"; return 2 }
            }
            return 1
        }
    }
    1
}

function Test-NxGates([string]$List) {
    # Các cổng (phân cách bằng dấu phẩy, - = không có) → như Test-NxGate, dừng ở cổng đầu tiên chưa qua.
    if ($List -ceq '-') { return 0 }
    foreach ($g in $List.Split(',')) {
        $g = $g.Trim(' '); if (-not $g) { continue }
        $s = Test-NxGate $g; if ($s -ne 0) { return $s }
    }
    0
}

function Test-NxPlan($Row) {
    # Xong khi verify:plan (BR-9 dòng 7–8): lăng kính bắt buộc + cổng kế hoạch; S1/S2 mở → chủ file sửa trước.
    Invoke-NxVerify 'plan'
    $errs = $script:NxV['plan']
    if (-not $errs.Count) { return 0 }
    $miss = New-Object System.Collections.ArrayList; $own = $false
    foreach ($r in $script:NxR['plan']) {
        $rf = Join-Path $script:NxD "reviews\$r.md"
        if (-not (Test-Path -LiteralPath $rf -PathType Leaf)) { [void]$miss.Add($r); continue }
        if (-not @($errs | Where-Object { $_.StartsWith("reviews/$r.md", [StringComparison]::Ordinal) }).Count) { continue }
        $found = Get-NxFindings $rf
        if ($found.Count) {
            foreach ($x in $found) {
                Add-NxLine (Get-NxOwner $x[2]) "sửa phát hiện #$($x[0]) ($($x[1])) của reviews/$r.md" "reviews/$r.md" $x[2] "phát hiện #$($x[0]) Đã xử lý, reviewer đánh giá lại ĐẠT"
                $own = $true
            }
        }
        else { [void]$miss.Add($r) }
    }
    if ($own) { return 1 }
    if ($miss.Count) {
        if (Test-NxHigh) {
            # Mức ≥ Cao: mỗi lăng kính một dòng ∥ chỉ ghi reviews/<lăng kính>.md; handoff của bước chỉ dòng cổng kế hoạch ghi (quyết định điều phối viên 2026-12-02).
            foreach ($r in $miss) { Add-NxLine $Row.Who "$($Row.Id) (lăng kính $r)" $script:NxIn "reviews/$r.md" "reviews/$r.md ĐẠT, không S1/S2 mở" }
        }
        else {
            $files = @($miss | ForEach-Object { "reviews/$_.md" }) -join ', '
            Add-NxLine $Row.Who "$($Row.Id) (lăng kính $($miss -join ', ') + cổng kế hoạch)" $script:NxIn (Join-NxOut "$files, reviews/reviewer-plan.md" $Row.Hof) $Row.Done
        }
        return 1
    }
    if (@($errs | Where-Object { $_.StartsWith('reviews/reviewer-plan.md', [StringComparison]::Ordinal) }).Count) {
        Add-NxLine $Row.Who "$($Row.Id) (cổng kế hoạch)" $script:NxIn (Join-NxOut 'reviews/reviewer-plan.md' $Row.Hof) $Row.Done; return 1
    }
    # Lỗi khác (vd docs/work-plan.md): chủ file theo flow.conf, không có → điều phối viên.
    $seen = New-Object System.Collections.ArrayList
    foreach ($e in $errs) {
        $i = $e.IndexOf(':'); $f = if ($i -ge 0) { $e.Substring(0, $i) } else { $e }
        if ($f.StartsWith('reviews/', [StringComparison]::Ordinal) -or $seen.Contains($f)) { continue }
        [void]$seen.Add($f)
        Add-NxLine (Get-NxOwner $f) "sửa lỗi verify --stage plan ở $f" 'pipeline-check verify --stage plan' $f $Row.Done
    }
    if (-not $seen.Count) { Add-NxLine $Row.Who $Row.Id $script:NxIn (Join-NxOut $Row.Out $Row.Hof) $Row.Done }
    1
}

function Test-NxCheck($Row) {
    # Kiểu kiểm "xong khi" của dòng → 0 đã xong; 1 chưa xong (đã ghi dòng NEXT); 2 chưa hỗ trợ (NxWhy).
    $task = $Row.Id; $d = $Row.Done
    if ($d.StartsWith('file:', [StringComparison]::Ordinal)) {
        if (Test-Path -LiteralPath (Join-Path $script:NxD $d.Substring(5))) { return 0 }
    }
    elseif ($d.StartsWith('handoff:', [StringComparison]::Ordinal)) {
        if (Test-Path -LiteralPath (Join-Path $script:NxD "handoff\$($d.Substring(8)).md") -PathType Leaf) { return 0 }
    }
    elseif (@('verify:analysis', 'verify:impact', 'verify:acceptance', 'verify:tasks') -ccontains $d) {
        if (Test-NxFrozen) { return 0 }
        if (-not (Get-NxPart 'plan' $d.Substring(7)).Count) { return 0 }
    }
    elseif ($d -ceq 'verify:plan') { if (Test-NxFrozen) { return 0 }; return (Test-NxPlan $Row) }
    elseif ($d -ceq 'verify:done') { if (-not (Get-NxPart 'done' 'all').Count) { return 0 } }
    elseif ($d -ceq 'verify:done-pre-review') { if (-not (Get-NxPart 'done' 'pre').Count) { return 0 } }
    elseif ($d -ceq 'verify:report') {
        Reset-VerifyState; Test-Report $script:NxD (Get-PipeOf $script:NxD)
        if (-not $Errors.Count) { return 0 }
    }
    elseif ($d.StartsWith('verify-tests:', [StringComparison]::Ordinal)) {
        if (Test-NxVerifyTestsOk $d.Substring(13)) { return 0 }
    }
  elseif ($d -ceq 'prodruns') { if (Test-NxProdRunsOk) { return 0 } }
    elseif ($d.StartsWith('section:', [StringComparison]::Ordinal)) {
        $x = $d.Substring(8); $i = $x.IndexOf('#'); if ($i -lt 0) { $script:NxWhy = "flow.conf: section thiếu #"; return 2 }
        if (Test-NxSectionOk $x.Substring(0, $i) $x.Substring($i + 1)) { return 0 }
    }
    elseif ($d.StartsWith('review:', [StringComparison]::Ordinal)) {
        $Errors.Clear(); $null = Test-ReviewFile $script:NxD $d.Substring(7) "xong khi của $($Row.Id)"
        $bad = $Errors.Count; $Errors.Clear(); if (-not $bad) { return 0 }
        $task = "$($Row.Id) (lăng kính $($d.Substring(7)))"
    }
    elseif ($d -ceq 'tasks' -or $d.StartsWith('tasks:', [StringComparison]::Ordinal)) {
        # Vòng task: mọi task (lọc theo cột của <khi> khi có) done. tasks:<lăng kính>[+<lăng kính>] = lăng kính review code.
        $ka = ''; $kb = ''
        if ($Row.Khi -cne '-') { $k = $Row.Khi.IndexOf('='); if ($k -ge 0) { $ka = $Row.Khi.Substring(0, $k); $kb = $Row.Khi.Substring($k + 1) } else { $ka = $Row.Khi; $kb = $Row.Khi } }
        if (Test-Path -LiteralPath (Join-Path $script:NxD 'tasks.md') -PathType Leaf) {
            $ids = Get-NxPendingTasks $ka $kb; if (-not $ids) { return 0 }; $task = "$task ($ids)"
        }
        if ($d.StartsWith('tasks:', [StringComparison]::Ordinal)) { $task = "$task — lăng kính $($d.Substring(6).Replace('+', ' + '))" }
    }
    else { $script:NxWhy = "flow.conf: kiểu kiểm '$d' chưa hỗ trợ"; return 2 }
    if ($Row.Id -ceq 'review' -and $task -ceq $Row.Id) {
        $a = Get-NxFile 'analysis.md'; $sec = Find-Section $a '2. Phạm vi'
        if ($sec) {
            $lk = Get-OptVal (Get-Field $a[$sec[0]..($sec[1] - 1)] 'Lăng kính')
            if ($lk) { $task = "review (lăng kính $($lk.Replace(',', ', ')))" }
        }
    }
    elseif ($Row.Id -like 'option-*') { $task = "$($Row.Id) (mỗi phương án một phiên ∥ khi ≥ 3 phương án)" }
    Add-NxLine $Row.Who $task $script:NxIn (Join-NxOut $Row.Out $Row.Hof) $d
    1
}

function Test-NxTaskRow($Row) {
    # Dòng của vòng task: ID `T<n>` (làm task) hoặc `<x>-T<n>` (việc trên task đã bàn giao), khi hồ sơ có tasks.md.
    (Test-Path -LiteralPath (Join-Path $script:NxD 'tasks.md') -PathType Leaf) -and (Test-NxTaskId $Row.Id)
}
function Test-NxTaskId([string]$Id) { $Id -ceq 'T<n>' -or $Id.EndsWith('-T<n>', [StringComparison]::Ordinal) }

function ConvertTo-NxGlobRx([string]$G) {
    # Glob vùng của scope.conf → regex (như guard-scope: * trong một thư mục, ** nhiều cấp, so không phân biệt hoa thường).
    $g = $G.ToLowerInvariant(); $r = ''; $i = 0
    while ($i -lt $g.Length) {
        $c = $g[$i]
        if ($c -eq '*' -and $i + 1 -lt $g.Length -and $g[$i + 1] -eq '*') {
            if ($i + 2 -lt $g.Length -and $g[$i + 2] -eq '/') { $r += '(.*/)?'; $i += 3 } else { $r += '.*'; $i += 2 }
            continue
        }
        if ($c -eq '*') { $r += '[^/]*' } elseif ($c -eq '?') { $r += '[^/]' } else { $r += [regex]::Escape([string]$c) }
        $i++
    }
    "^$r$"
}

function Get-NxZones {
    # Vùng theo thứ tự scope.conf (pipeline.conf của project ghi đè đường dẫn, @frozen = file frozen) + vùng có agent ghi được.
    $pat = [ordered]@{}; $wr = New-Set; $frozen = New-Object System.Collections.ArrayList
    $root = Find-Project $script:NxD
    $pconf = if ($root) { Join-Path $root 'docs\pipeline.conf' } else { '' }
    foreach ($src in @(@((Join-Path (Split-Path $NxFlow -Parent) 'scope.conf'), $true), @($pconf, $false))) {
        if (-not $src[0] -or -not (Test-Path -LiteralPath $src[0] -PathType Leaf)) { continue }
        foreach ($l in [IO.File]::ReadAllLines($src[0], $Utf8)) {
            $l = Trim-Ws $l; if (-not $l -or $l.StartsWith('#')) { continue }
            $k = $l.IndexOf('='); if ($k -lt 1) { continue }
            $key = Trim-Ws $l.Substring(0, $k); $v = Trim-Ws $l.Substring($k + 1)
            if ($key -ceq 'frozen' -and -not $src[1]) { [void]$frozen.Add($v); continue }
            if ($key.StartsWith('zone.', [StringComparison]::Ordinal)) {
                $z = $key.Substring(5)
                if ($src[1] -or $pat.Contains($z)) { $pat[$z] = $v }
                continue
            }
            if ($src[1] -and $key -cmatch '^agent\..*\.write$') {
                foreach ($a in ($v -split '[ \t]*,[ \t]*')) { $a = Trim-Ws $a; if ($a -and -not $a.StartsWith('@')) { [void]$wr.Add($a) } }
            }
        }
    }
    $zones = New-Object System.Collections.ArrayList
    foreach ($z in $pat.Keys) {
        $rx = New-Object System.Collections.ArrayList
        foreach ($g in ($pat[$z] -split '[ \t]*,[ \t]*')) {
            $g = Trim-Ws $g; if (-not $g) { continue }
            if ($g -ceq '@frozen') { foreach ($f in $frozen) { [void]$rx.Add((ConvertTo-NxGlobRx $f)) }; continue }
            [void]$rx.Add((ConvertTo-NxGlobRx $g))
        }
        [void]$zones.Add(@($z, $rx))
    }
    @{ Zones = $zones; Write = $wr }
}

function Get-NxInferAgent($Files, $Zc) {
    # R24: thiếu cột → vùng của file Output: vùng không agent nào ghi → điều phối viên; automation/spec → qc-engineer; còn lại implementer.
    $co = $false; $au = $false
    foreach ($f in $Files) {
        if (-not $f) { continue }
        $rel = $f.ToLowerInvariant(); $zone = 'code'
        foreach ($z in $Zc.Zones) { if (@($z[1] | Where-Object { $rel -cmatch $_ }).Count) { $zone = $z[0]; break } }
        if (-not $Zc.Write.Contains($zone)) { $co = $true } elseif ($zone -ceq 'automation' -or $zone -ceq 'spec') { $au = $true }
    }
    if ($co) { 'điều phối viên' } elseif ($au) { 'qc-engineer' } else { 'implementer' }
}

function Get-NxSec([string]$O) {
    # Tên mục trong ô output của flow.conf ("<file> mục <tên>", <n> đã thế) → <tên>; không có "mục" → rỗng.
    if ($O -cnotmatch '^.* mục (.*)$') { return '' }
    Trim-Ws ($Matches[1] -creplace ',.*$', '')
}
function Test-NxLensDone([string]$Lz, [string]$Sec) {
    # Dòng review code (xong khi tasks:<lăng kính>[+<lăng kính>]): mọi reviews/<lăng kính>.md có tiêu đề đúng tên mục Sec
    # (tên mục lấy từ flow.conf, không hằng số; "T10" không khớp "T1"). Sec rỗng → không có mục để kiểm → đúng.
    if (-not $Sec) { return $true }
    foreach ($ln in $Lz.Split('+')) {
        $p = Join-Path $script:NxD "reviews\$ln.md"; $ok = $false
        if (Test-Path -LiteralPath $p -PathType Leaf) {
            foreach ($l in [IO.File]::ReadAllLines($p, $Utf8)) {
                if ($l -cnotmatch '^#+[ \t]+(.*)$') { continue }
                $t = $Matches[1]
                if ($t -ceq $Sec -or $t.StartsWith("$Sec ", [StringComparison]::Ordinal) -or $t.StartsWith("$Sec`t", [StringComparison]::Ordinal)) { $ok = $true; break }
            }
        }
        if (-not $ok) { return $false }
    }
    $true
}

function Invoke-NxTasks($Rows) {
    # Vòng task (BR-9 dòng 10–11, R17, R24, R30) của các dòng bước trong nhóm → 0 mọi task done; 1 chưa (đã ghi NEXT/WARN);
    # 2 lỗi tasks.md (NxWhy). WARN in trước, NEXT theo thứ tự task.
    $do = @($Rows | Where-Object { $_.Id -ceq 'T<n>' }); $ck = @($Rows | Where-Object { $_.Id.EndsWith('-T<n>', [StringComparison]::Ordinal) })
    $kc = New-Object System.Collections.ArrayList
    foreach ($r in ($do + $ck)) { if ($r.Khi -cne '-') { $k = $r.Khi.IndexOf('='); $c = if ($k -ge 0) { $r.Khi.Substring(0, $k) } else { $r.Khi }; if (-not $kc.Contains($c)) { [void]$kc.Add($c) } } }
    $wd = Get-WavesData (Get-NxFile 'tasks.md') ([string[]]$kc.ToArray())
    if ($wd.Errs.Count) { $script:NxWhy = "tasks.md: $($wd.Errs[0])"; return 2 }
    $a = Get-NxFile 'analysis.md'
    $af = @{}; foreach ($c in $kc) { $af[$c] = if ($a.Count) { Get-Field $a $c } else { $null } }
    $warn = New-Object 'System.Collections.Generic.List[string]'; $nx = New-Object 'System.Collections.Generic.List[string]'
    $script:NxZc = $null
    $khi = {
        param($r, $id)
        if ($r.Khi -ceq '-') { return $true }
        $k = $r.Khi.IndexOf('='); $c = if ($k -ge 0) { $r.Khi.Substring(0, $k) } else { $r.Khi }; $v = if ($k -ge 0) { $r.Khi.Substring($k + 1) } else { $r.Khi }
        $tv = $wd.CV[$id][$kc.IndexOf($c)]
        if ($null -ne $tv) { return ($tv -ceq $v) }
        if ($null -ne $af[$c]) { return ((Get-OptVal $af[$c]) -ceq $v) }
        if ($v -ceq $r.Who) {
            $m = "tasks.md không có cột $c — suy $($c.ToLowerInvariant()) theo vùng Output"; if (-not $warn.Contains($m)) { $warn.Add($m) }
            if ($null -eq $script:NxZc) { $script:NxZc = Get-NxZones }
            $fl = if ($wd.Files.ContainsKey($id)) { @($wd.Files[$id]) } else { @() }
            return ((Get-NxInferAgent $fl $script:NxZc) -ceq $v)
        }
        $m = "tasks.md không có cột $c — điều phối viên tự quyết $($c.ToLowerInvariant())"; if (-not $warn.Contains($m)) { $warn.Add($m) }
        $false
    }
    $khiq = {   # <khi> cho task đã done: chỉ theo giá trị có thật (cột tasks.md hoặc field analysis.md) — không suy, không WARN
        param($r, $id)
        if ($r.Khi -ceq '-') { return $true }
        $k = $r.Khi.IndexOf('='); $c = if ($k -ge 0) { $r.Khi.Substring(0, $k) } else { $r.Khi }; $v = if ($k -ge 0) { $r.Khi.Substring($k + 1) } else { $r.Khi }
        $tv = $wd.CV[$id][$kc.IndexOf($c)]
        if ($null -ne $tv) { return ($tv -ceq $v) }
        if ($null -ne $af[$c]) { return ((Get-OptVal $af[$c]) -ceq $v) }
        $false
    }
    $add = { param($who, $job, $in, $out, $done) $nx.Add("NEXT $who · $job · đầu vào: $in · output: $out · xong khi: $done") }
    $pend = 0; $wl = New-Object System.Collections.ArrayList
    foreach ($id in $wd.Ord) {
        $s = $wd.St[$id]
        if ($s -ceq 'done') {
            # R30: task done mà review code bắt buộc chưa có mục trong file lăng kính → vẫn giao reviewer (khi chỉ theo giá trị có thật).
            $rv = 0
            foreach ($r in $ck) {
                if (-not $r.Done.StartsWith('tasks:', [StringComparison]::Ordinal) -or -not (& $khiq $r $id) -or (Test-NxLensDone $r.Done.Substring(6) (Get-NxSec $r.Out.Replace('T<n>', $id)))) { continue }
                $job = "lăng kính $($r.Done.Substring(6)) · review code $id".Replace('+', ' + '); $h = $r.Hof.Replace('T<n>', $id)
                $o = Join-NxOut $r.Out.Replace('T<n>', $id) $h
                $in = if (Test-Path -LiteralPath (Join-Path $script:NxD "handoff\$id.md") -PathType Leaf) { "handoff/$id.md" } else { "tasks.md mục $id" }
                & $add $r.Who $job $in $o "có $o"; $rv = 1
            }
            $pend += $rv; continue
        }
        $pend++
        if ($s -ceq 'todo' -and $wd.Now.Contains($id)) {
            $in = "tasks.md mục $id"
            foreach ($d in $wd.Dep[$id]) { if (Test-Path -LiteralPath (Join-Path $script:NxD "handoff\$d.md") -PathType Leaf) { $in += ", handoff/$d.md" } }
            $hit = $null; foreach ($r in $do) { if (& $khi $r $id) { $hit = $r; break } }
            if ($hit) {
                $h = $hit.Hof.Replace('T<n>', $id)
                & $add $hit.Who "task $id" $in (Join-NxOut $hit.Out.Replace('T<n>', $id) $h) "Done khi của $id đạt, có $h"
            }
            else { & $add 'điều phối viên' "task $id" $in (Join-NxOut $(if ($do.Count) { $do[0].Out.Replace('T<n>', $id) } else { '-' }) '-') "Done khi của $id đạt" }
            continue
        }
        if ($s -ceq 'doing' -and (Test-Path -LiteralPath (Join-Path $script:NxD "handoff\$id.md") -PathType Leaf)) {
            foreach ($r in $ck) {
                if (-not (& $khi $r $id)) { continue }
                $job = if ($r.Done.StartsWith('tasks:', [StringComparison]::Ordinal)) { "lăng kính $($r.Done.Substring(6)) · review code $id" } else { "kiểm task $id" }
                $job = $job.Replace('+', ' + '); $h = $r.Hof.Replace('T<n>', $id)
                & $add $r.Who $job "handoff/$id.md" (Join-NxOut $r.Out.Replace('T<n>', $id) $h) "$(if ($h -cne '-') { "có $h, " })điều phối viên đặt $id done"
            }
            continue
        }
        $why = if ($s -ceq 'doing') { ", chưa có handoff/$id.md" } elseif ($s -ceq 'todo') { ', chờ phụ thuộc hoặc chung file' } else { '' }
        [void]$wl.Add("$id ($s$why)")
    }
    if ($pend -and -not $nx.Count -and $wl.Count) { $m = "vòng task chưa có việc giao: $($wl -join ', ')"; if (-not $warn.Contains($m)) { $warn.Add($m) } }
    foreach ($m in $warn) { $script:NxL.Add("WARN $m") }
    foreach ($l in $nx) { $script:NxL.Add($l) }
    if ($pend) { 1 } else { 0 }
}

function Complete-Nx {
    # NxL → NxOut, số việc vào NxN; nhiều việc cùng lúc → mỗi dòng NEXT tiền tố ∥ (BR-10, R17); WARN giữ nguyên.
    # Tạo bù (R19b, 6.4 (v)): handoff thiếu của bước đã xong gắn vào dòng NEXT đầu tiên của một trong 6 agent (dòng của
    # user/điều phối viên không nhận — lần chạy sau, khi tới dòng agent, vẫn còn thiếu nên vẫn gắn). WARN reviews/ lạ in trước.
    if ($script:NxTb.Count) {
        for ($i = 0; $i -lt $script:NxL.Count; $i++) {
            $l = $script:NxL[$i]; if (-not $l.StartsWith('NEXT ', [StringComparison]::Ordinal)) { continue }
            $w = $l.Substring(5); $k = $w.IndexOf(' · ', [StringComparison]::Ordinal); if ($k -ge 0) { $w = $w.Substring(0, $k) }
            if ($AgentsFive -ccontains $w) { $script:NxL[$i] = "$l · tạo bù: $($script:NxTb -join ', ')"; break }
        }
    }
    $script:NxN = @($script:NxL | Where-Object { $_.StartsWith('NEXT ', [StringComparison]::Ordinal) }).Count
    $script:NxOut = @($script:NxW) + $(if ($script:NxN -gt 1) { @($script:NxL | ForEach-Object { if ($_.StartsWith('NEXT ', [StringComparison]::Ordinal)) { "∥ $_" } else { $_ } }) } else { @($script:NxL) })
}

function Get-NxOne([string]$Dir) {
    # Một hồ sơ → $true: dòng NEXT trong NxOut (NxN việc); $false: hồ sơ lỗi, lý do trong NxWhy.
    $script:NxD = $Dir; $script:NxWhy = ''; $script:NxN = 0; $script:NxOut = @()
    $script:NxL = New-Object 'System.Collections.Generic.List[string]'; $script:NxV = @{}; $script:NxR = @{}
    $script:NxTb = New-Object System.Collections.ArrayList; $script:NxW = @()
    if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { $script:NxWhy = 'hồ sơ không tồn tại'; return $false }
    $nxFlowLocal = Join-Path $Dir 'flow.conf'
    $nxFlowUse = if (Test-Path -LiteralPath $nxFlowLocal -PathType Leaf) { $nxFlowLocal } else { $NxFlow }
    if (-not (Test-Path -LiteralPath $nxFlowUse -PathType Leaf)) { $script:NxWhy = 'không đọc được flow.conf'; return $false }
    $script:NxW = @(Get-ReviewsUnknown $Dir | ForEach-Object { "WARN $_" })   # R22, BR-13: không chặn, không đổi dòng NEXT
    $p = if (Test-Path -LiteralPath (Join-Path $Dir 'analysis.md') -PathType Leaf) { Get-PipeOf $Dir } else { Get-SlugPipe (Split-Path (Resolve-Path -LiteralPath $Dir).Path -Leaf) }
    if (-not $p) {   # BR-9 dòng 1: không đoán Pipeline
        if (Test-Path -LiteralPath (Join-Path $Dir 'analysis.md') -PathType Leaf) { Add-NxLine 'analyst' 'sửa analysis.md mục 2: Pipeline trống' 'analysis.md' 'analysis.md mục 2' 'mục 2 có Pipeline hợp lệ' }
        else { Add-NxLine 'analyst' '1-2-phan-tich (chưa có analysis.md, chưa biết Pipeline)' 'yêu cầu của user (brief của điều phối viên)' 'analysis.md, handoff/1-2-phan-tich.md' 'verify:analysis' }
        Complete-Nx; return $true
    }
    $flow = Get-NxRows $p; $script:NxRows = $flow.Rows
    if (-not $flow.Decl) {
        if ($Pipelines -ccontains $p) { $script:NxWhy = "flow.conf chưa có Pipeline '$p' (thiếu dòng pipeline.$p = <file>)"; return $false }
        Add-NxLine 'analyst' "sửa analysis.md mục 2: Pipeline '$p' không hợp lệ" 'analysis.md' 'analysis.md mục 2' 'mục 2 có Pipeline hợp lệ'; Complete-Nx; return $true
    }
    if (-not $flow.Rows.Count) {   # khai báo không có dòng bước → làm trực tiếp (BR-16)
        Add-NxLine 'điều phối viên' "làm trực tiếp theo $($flow.Decl)" 'yêu cầu của user' '-' "xong việc theo $($flow.Decl)"; Complete-Nx; return $true
    }
    $script:NxIn = 'yêu cầu của user (brief của điều phối viên)'
    $groups = New-Object System.Collections.ArrayList
    foreach ($r in $flow.Rows) { if (-not $groups.Contains($r.Grp)) { [void]$groups.Add($r.Grp) } }
    foreach ($g in $groups) {
        # Dòng của vòng task: <khi> xét theo từng task (Invoke-NxTasks), không theo cả hồ sơ.
        $active = @($flow.Rows | Where-Object { $_.Grp -ceq $g -and ((Test-NxTaskRow $_) -or (Test-NxKhi $_.Khi)) })
        if (-not $active.Count) { continue }
        foreach ($phase in @('cho', 'check', 'sau')) {
            $tk = New-Object System.Collections.ArrayList
            foreach ($r in $active) {
                if ($phase -ceq 'check' -and (Test-NxTaskRow $r)) { [void]$tk.Add($r); continue }
                $s = if ($phase -ceq 'cho') { Test-NxGates $r.Cho } elseif ($phase -ceq 'check') { Test-NxCheck $r } else { Test-NxGates $r.Sau }
                if ($s -eq 2) { return $false }
                if ($phase -cne 'check' -and $s -eq 1) { break }
            }
            if ($tk.Count -and (Invoke-NxTasks $tk.ToArray()) -eq 2) { return $false }
            if ($script:NxL.Count) { Complete-Nx; return $true }   # dòng đầu tiên chưa xong + các dòng ∥ cùng nhóm, hoặc cổng chưa qua
        }
        # Đầu vào của nhóm sau: handoff của nhóm này (có file), không có → output đầy đủ (BR-10).
        # Handoff thiếu của bước đã xong (trừ vòng task — handoff theo từng task) → tạo bù ở dòng agent kế tiếp (R19b).
        $in = New-Object System.Collections.ArrayList
        foreach ($r in $active) {
            # handoff mẫu (handoff/T<n>.md): PowerShell 5.1 coi < > là ký tự cấm trong đường dẫn (Test-Path ném lỗi) → coi như chưa có, như [ -f ] của bản sh.
            $hx = $r.Hof -cne '-' -and $r.Hof -notmatch '[<>]' -and (Test-Path -LiteralPath (Join-Path $Dir $r.Hof) -PathType Leaf)
            if ($hx) { [void]$in.Add($r.Hof) }
            elseif ($r.Out -cne '-') { [void]$in.Add($r.Out) }
            if (-not (Test-NxTaskId $r.Id) -and $r.Hof -cne '-' -and -not $hx) { [void]$script:NxTb.Add($r.Hof) }
        }
        if ($in.Count) { $script:NxIn = $in -join ', ' }
    }
    Complete-Nx; $true
}

function Invoke-Next([string[]]$Dirs) {
    # Một hồ sơ → dòng NEXT + RESULT next: <n> việc; nhiều → mỗi hồ sơ một khối "== <hồ sơ>" + RESULT tổng (R15).
    if (-not $Dirs.Count) { Write-Output 'Dùng: next <feature-dir> [<feature-dir>...]'; exit 2 }
    if ($Dirs.Count -eq 1) {
        if (Get-NxOne $Dirs[0]) { foreach ($l in $script:NxOut) { Write-Output $l }; Write-Output "RESULT next: $($script:NxN) việc"; exit 0 }
        Write-Output "RESULT next: FAIL $($script:NxWhy)"; exit 1
    }
    $tot = 0; $bad = 0
    foreach ($d in $Dirs) {
        Write-Output "== $d"
        if (Get-NxOne $d) { foreach ($l in $script:NxOut) { Write-Output $l }; $tot += $script:NxN }
        else { Write-Output "FAIL $($script:NxWhy)"; $bad++ }
    }
    if ($bad) { Write-Output "RESULT next: FAIL $bad/$($Dirs.Count) hồ sơ lỗi · $tot việc"; exit 1 }
    Write-Output "RESULT next: $tot việc · $($Dirs.Count) hồ sơ"; exit 0
}
# next:end

# ---------- main ----------

$cmd = if ($args.Count) { $args[0] } else { '' }
if ($cmd -eq 'next') { Invoke-Next ([string[]]@($args | Select-Object -Skip 1)) }   # nhiều hồ sơ (R15) — không qua bộ đọc tham số chung
$target = if ($args.Count -gt 1 -and -not "$($args[1])".StartsWith('--')) { $args[1] } else { '' }
$opts = @{}
for ($i = 1; $i -lt $args.Count; $i++) {
    $a = "$($args[$i])"
    if ($a -eq '--lint-only' -or $a -eq '--unused') { $opts[$a.Substring(2)] = $true }
    elseif ($a.StartsWith('--') -and $i + 1 -lt $args.Count) { $opts[$a.Substring(2)] = "$($args[$i + 1])"; $i++ }
}

switch ($cmd) {
    'verify' {
        if (-not $target -or @('plan', 'done', 'report') -notcontains $opts['stage']) { Write-Output 'Dùng: verify <feature-dir> --stage plan|done|report'; exit 2 }
        $script:Stage = $opts['stage']
        # Loại việc quyết định cổng: loại B (báo cáo) chỉ có --stage report; loại có triển khai chỉ có plan|done.
        $pipe0 = Get-PipeOf $target
        if ($ReportPipelines -ccontains $pipe0) {
            if ($script:Stage -ne 'report') { Add-Err 'analysis.md' 0 "Pipeline '$pipe0' là việc loại báo cáo (không acceptance/freeze) — dùng verify <feature> --stage report"; Finish }
        }
        elseif ($script:Stage -eq 'report' -and $WorkPipelines -ccontains $pipe0) {
            Add-Err 'analysis.md' 0 "Pipeline '$pipe0' có triển khai (acceptance, task) — dùng verify <feature> --stage plan|done"; Finish
        }
        if ($script:Stage -eq 'report') { Test-Report $target $pipe0; Finish }
        Invoke-VerifyChecks $target $opts['stage']
        if ($opts['stage'] -eq 'done') { Set-Done $target (-not $Errors.Count) }
        Finish
    }
    'freeze' { Invoke-Freeze $target ([bool]$opts['lint-only']) "$($opts['reason'])" }
    'restart' { Invoke-Restart $target "$($opts['reason'])" }
    'cleanup' { Invoke-Cleanup $target }
    'lint' {
        $p = if ($opts['project']) { $opts['project'] } else { '.' }
        $tail = if ($opts['tail']) { [int]$opts['tail'] } else { 30 }
        $scope = if ($opts['scope']) { "$($opts['scope'])" } else { 'task' }
        if (@('task', 'full') -cnotcontains $scope) { Add-Err 'pipeline-check' 0 '--scope phải là task hoặc full'; $scope = 'task' }
        Invoke-Lint $p $tail $scope
    }
    'fix' {
        $p = if ($opts['project']) { $opts['project'] } else { '.' }
        $tail = if ($opts['tail']) { [int]$opts['tail'] } else { 30 }
        Invoke-Fix $p $tail
    }
    'run' {
        # Nhóm lệnh chạy riêng, không nằm trong lint vì chậm/cần môi trường: mutation, e2e...
        if (-not $target) { Write-Output 'Dùng: run <nhóm> [--project <dir>] [--tail 30]'; exit 2 }
        $root = Find-Project $(if ($opts['project']) { $opts['project'] } else { '.' })
        if (-not $root) { Add-Err 'docs/pipeline.conf' 0 'không tìm thấy — chạy skill sj96-project-init'; Finish }
        $conf = Read-Conf $root
        if (-not @($conf | Where-Object { $_.Key.StartsWith("$target.") -and -not $_.Key.EndsWith('.pass') }).Count) { Add-Err 'pipeline.conf' 0 "không có lệnh $target.*"; Finish }
        Invoke-Commands $root $conf "$target." $(if ($opts['tail']) { [int]$opts['tail'] } else { 30 })
        Finish
    }
    'verify-tests' {
        # Tài liệu test scenario (skill sj96-test-design): độ phủ, đủ field + Kỹ thuật, bước, không placeholder.
        if (-not $target) { Write-Output 'Dùng: verify-tests <file test scenario> [--analysis <analysis.md>]'; exit 2 }
        $script:ReqIds = New-Set
        if ($opts['analysis']) { Get-ReqIds $opts['analysis'] }
        Test-Acceptance $target 'tests'
        Finish
    }
    'steps' { Invoke-Steps $(if ($opts['project']) { $opts['project'] } else { '.' }) "$($opts['grep'])" ([bool]$opts['unused']) }
    'lessons' { Invoke-Lessons $target }
    'waves' { if (-not $target) { Write-Output 'Dùng: waves <feature-dir>'; exit 2 }; Invoke-Waves $target }
    'merge-changelog' { if (-not $target) { Write-Output 'Dùng: merge-changelog <feature-dir>'; exit 2 }; Invoke-MergeChangelog $target }
    default {
        Write-Output 'Dùng: pipeline-check.ps1 verify|verify-tests|freeze|restart|cleanup|fix|run|steps|lint|lessons|waves|merge-changelog|next ... (xem đầu file)'
        exit 2
    }
}
