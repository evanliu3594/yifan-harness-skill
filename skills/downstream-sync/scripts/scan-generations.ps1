# scan-generations.ps1
# 只读扫描：找出项目里仍停留在旧代次的文件、数字与交付包。
# 用法示例：
#   powershell -NoProfile -ExecutionPolicy Bypass -File scan-generations.ps1 -Root 'D:\proj' -OldGen 261118 -NewGen 261209 -Anchor 12500,3.45
# 退出码恒为 0（诊断脚本），结果写报告或打印到屏幕。

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Root,
    [Parameter(Mandatory = $true)][string]$OldGen,
    [Parameter(Mandatory = $true)][string]$NewGen,
    [string[]]$Anchor = @(),
    [string[]]$Include = @('*.md', '*.R', '*.r', '*.py', '*.ps1', '*.json', '*.txt', '*.tex', '*.qmd', '*.yml', '*.yaml', '*.mjs', '*.js', '*.ts', '*.Rmd'),
    [string[]]$ExcludeDir = @('.git', 'node_modules', 'deprecated', '.venv', '__pycache__', 'Temp', 'tmp', '.Rproj.user'),
    [int]$MaxFileKB = 5120,
    [string]$OutFile
)

$ErrorActionPreference = 'Continue'
$oldToken = $OldGen.TrimStart('_')
$newToken = $NewGen.TrimStart('_')
$excludeRe = if ($ExcludeDir.Count -gt 0) { '\\(?:' + (($ExcludeDir | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')\\' } else { $null }

function Test-Excluded([string]$path) {
    if (-not $excludeRe) { return $false }
    return $path -match $excludeRe
}

function Get-Anchors([string[]]$values) {
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($v in $values) {
        if ([string]::IsNullOrWhiteSpace($v)) { continue }
        $raw = $v.Trim()
        $out.Add($raw)
        $num = 0.0
        if ([double]::TryParse($raw, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$num)) {
            $out.Add($num.ToString('N0', [System.Globalization.CultureInfo]::InvariantCulture))
            $out.Add($num.ToString('N3', [System.Globalization.CultureInfo]::InvariantCulture))
            $out.Add(($num.ToString('N3', [System.Globalization.CultureInfo]::InvariantCulture)).TrimEnd('0').TrimEnd('.'))
            $out.Add($raw.Replace(',', '').Replace(' ', ''))
        }
    }
    return ($out | Select-Object -Unique)
}

$rootFull = (Resolve-Path -LiteralPath $Root).Path
$files = @(Get-ChildItem -LiteralPath $rootFull -Recurse -File -ErrorAction SilentlyContinue | Where-Object { -not (Test-Excluded $_.FullName) })

$report = New-Object System.Collections.Generic.List[string]
$report.Add('# 代次清扫报告')
$report.Add('')
$report.Add("- 根目录：$rootFull")
$report.Add("- 旧代：$oldToken")
$report.Add("- 新代：$newToken")
$report.Add("- 生成时间：$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))")
$report.Add("- 扫描文件数：$($files.Count)")
$report.Add('')

# A. 文件名仍含旧代
$nameHits = @($files | Where-Object { $_.Name -like "*$oldToken*" })
$report.Add('## A 文件名仍含旧代')
$report.Add('')
if ($nameHits.Count -eq 0) {
    $report.Add('无。')
} else {
    $report.Add('| 文件 | 大小 KB | 修改时间 |')
    $report.Add('|---|---|---|')
    foreach ($f in $nameHits | Sort-Object FullName) {
        $report.Add("| $($f.FullName.Replace($rootFull, '.')) | $([math]::Round($f.Length / 1KB, 1)) | $($f.LastWriteTime.ToString('yyyy-MM-dd HH:mm')) |")
    }
}
$report.Add('')

# B. 同名不同代并存
$pairs = New-Object System.Collections.Generic.List[string]
foreach ($f in $files | Where-Object { $_.Name -like "*$newToken*" }) {
    $oldPath = $f.FullName.Replace($newToken, $oldToken)
    if (Test-Path -LiteralPath $oldPath) {
        $pairs.Add("| $($f.FullName.Replace($rootFull, '.')) | $((Get-Item -LiteralPath $oldPath).LastWriteTime.ToString('yyyy-MM-dd HH:mm')) |")
    }
}
$report.Add('## B 同名不同代并存')
$report.Add('')
if ($pairs.Count -eq 0) {
    $report.Add('无。')
} else {
    $report.Add('| 新代文件 | 旧代同名文件修改时间 |')
    $report.Add('|---|---|')
    foreach ($p in $pairs | Sort-Object -Unique) { $report.Add($p) }
}
$report.Add('')

# C. 文本内容命中旧代或旧锚点
$anchors = Get-Anchors $Anchor
$contentHits = New-Object System.Collections.Generic.List[object]
$textFiles = @($files | Where-Object {
        ($Include -contains ('*' + $_.Extension)) -and
        ($_.Length -le ($MaxFileKB * 1KB))
    })
foreach ($f in $textFiles) {
    $lines = @(Get-Content -LiteralPath $f.FullName -Encoding UTF8 -ErrorAction SilentlyContinue)
    if ($lines.Count -eq 0) { continue }
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        if ($line.Length -gt 500) { continue }  # 超长行视为数据行，跳过，避免 CSV 误报
        $why = $null
        if ($line.Contains($oldToken)) { $why = "旧代字符串 $oldToken" }
        elseif ($anchors.Count -gt 0) {
            foreach ($a in $anchors) {
                if ($a.Length -ge 4 -and $line.Contains($a)) { $why = "旧锚点 $a"; break }
            }
        }
        if ($why) {
            $contentHits.Add([pscustomobject]@{
                    File  = $f.FullName.Replace($rootFull, '.')
                    Line  = $i + 1
                    Why   = $why
                    Text  = $line.Trim()
                })
        }
    }
}
$report.Add('## C 文本内容命中旧代或旧锚点')
$report.Add('')
if ($contentHits.Count -eq 0) {
    $report.Add('无。')
} else {
    $byFile = $contentHits | Group-Object File
    foreach ($g in $byFile | Sort-Object Name) {
        $report.Add("### $($g.Name)（$($g.Count) 处）")
        $report.Add('')
        $report.Add('| 行 | 命中 | 内容 |')
        $report.Add('|---|---|---|')
        foreach ($h in $g.Group | Select-Object -First 40) {
            $text = $h.Text
            if ($text.Length -gt 160) { $text = $text.Substring(0, 160) + ' …' }
            $text = $text.Replace('|', '\|')
            $report.Add("| $($h.Line) | $($h.Why) | $text |")
        }
        if ($g.Count -gt 40) { $report.Add("| … | 其余 $($g.Count - 40) 处省略 | |") }
        $report.Add('')
    }
}

# D. 根目录交付包
$report.Add('## D 根目录交付包')
$report.Add('')
$pkgExt = @('.zip', '.7z', '.rar')
$pkgs = @($files | Where-Object { $_.DirectoryName -eq $rootFull -and $pkgExt -contains $_.Extension.ToLower() })
if ($pkgs.Count -eq 0) {
    $report.Add('根目录无压缩交付包。')
} else {
    $report.Add('| 包 | 大小 MB | 修改时间 | 是否带旧代 |')
    $report.Add('|---|---|---|---|')
    foreach ($p in $pkgs | Sort-Object LastWriteTime) {
        $flag = if ($p.Name.Contains($oldToken)) { '**是**' } elseif ($p.Name -match '\d{6}') { '否' } else { '无代次标记' }
        $report.Add("| $($p.Name) | $([math]::Round($p.Length / 1MB, 1)) | $($p.LastWriteTime.ToString('yyyy-MM-dd HH:mm')) | $flag |")
    }
}
$report.Add('')

# E. 打包与驱动脚本
$report.Add('## E 打包与驱动脚本')
$report.Add('')
$scriptHits = @($files | Where-Object {
        ($Include -contains ('*' + $_.Extension)) -and
        ($_.Name -match 'pack|delivery|manifest|rerun|rebuild') -and
        ($_.Length -le ($MaxFileKB * 1KB))
    } | ForEach-Object {
        $txt = (Get-Content -LiteralPath $_.FullName -Raw -Encoding UTF8 -ErrorAction SilentlyContinue)
        if ($txt -and $txt.Contains($oldToken)) { $_ }
    })
if ($scriptHits.Count -eq 0) {
    $report.Add('无脚本引用旧代。')
} else {
    $report.Add('| 脚本 | 修改时间 |')
    $report.Add('|---|---|')
    foreach ($s in $scriptHits | Sort-Object FullName) {
        $report.Add("| $($s.FullName.Replace($rootFull, '.')) | $($s.LastWriteTime.ToString('yyyy-MM-dd HH:mm')) |")
    }
}
$report.Add('')

# F. 建议
$report.Add('## F 建议动作')
$report.Add('')
$report.Add('1. A/B 段命中项：旧脚本与旧配置按 asset-retention 移入根 deprecated/<原目录>/；旧代数据先判可再生性，可再生经用户确认删除，不可再生留作准原料。')
$report.Add('2. C 段命中项：逐条区分「冻结历史证据（正文不改，索引标 superseded）」与「现行引用（必须更新）」。')
$report.Add('3. D 段命中项：更新打包脚本代次并重打包自检；旧打包脚本归入根 deprecated/，旧包按可再生性处置。')
$report.Add('4. E 段命中项：把脚本里的代次改成参数或统一常量，避免下次继续手改。')
$report.Add('5. 人工补查：代码断言、图件脚本写死的标题数字与文档写死日期（本脚本仅按字面与锚点命中）。')
$report.Add('')

$text = $report -join [Environment]::NewLine
if ($OutFile) {
    $outFull = if ([IO.Path]::IsPathRooted($OutFile)) { $OutFile } else { Join-Path $rootFull $OutFile }
    $dir = Split-Path -Parent $outFull
    if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [IO.File]::WriteAllText($outFull, $text, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "报告已写入：$outFull"
} else {
    Write-Output $text
}
