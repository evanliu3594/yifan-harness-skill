<#
.SYNOPSIS
    旧表述清扫：按正则清单扫描项目里的过时术语、已撤回结论、旧规划与旧目标表述。

.DESCRIPTION
    downstream-sync 技能「通道 3」的实现。只读，不修改任何文件。
    与 scan-generations.ps1 的分工：后者按代次后缀与锚点数字扫（数值类），本脚本按旧表述正则扫（术语 / 结论 / 规划 / 目标）。

.PARAMETER Root
    项目根目录。

.PARAMETER PatternsFile
    正则清单文件，一行一条正则。空行与以 # 开头的行忽略。

.PARAMETER OutFile
    结果输出路径（Markdown；相对路径按 Root 解析）。省略则只打印摘要。

.PARAMETER Exclude
    跳过的目录名。默认跳过常见归档与依赖目录。

.PARAMETER Extensions
    扫描的扩展名。

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts/scan-stale.ps1 -Root . -PatternsFile diagnosis/stale-patterns.txt -OutFile diagnosis/stale-sweep.md
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Root,
    [Parameter(Mandatory = $true)][string]$PatternsFile,
    [string]$OutFile,
    [string[]]$Exclude = @('archive', 'archived', 'deprecated', 'node_modules', '__pycache__', '.git', 'pathfix-backup', '.venv'),
    [string[]]$Extensions = @('.md', '.txt', '.py', '.ps1', '.r', '.R', '.qmd', '.tex', '.json', '.yaml', '.yml', '.csv')
)

$ErrorActionPreference = 'Stop'
$bt = [char]96

function Write-Line([string]$Text) {
    try { Write-Host $Text } catch { }
}

if (-not (Test-Path -LiteralPath $Root)) { throw "Root not found: $Root" }
if (-not (Test-Path -LiteralPath $PatternsFile)) { throw "PatternsFile not found: $PatternsFile" }

# ---- 读规则 ----
$rules = @()
$ln = 0
foreach ($line in Get-Content -LiteralPath $PatternsFile -Encoding UTF8) {
    $ln++
    $t = $line.Trim()
    if ($t -eq '' -or $t.StartsWith('#')) { continue }
    try { $re = [regex]::new($t) } catch {
        Write-Line ("[WARN] line " + $ln + " invalid regex, skipped")
        continue
    }
    $rules += [pscustomobject]@{ Index = $rules.Count + 1; Pattern = $t; Regex = $re }
}
if ($rules.Count -eq 0) { throw "No valid patterns in $PatternsFile" }
Write-Line ("patterns: " + $rules.Count)

# ---- 收集文件 ----
$rootFull = (Resolve-Path -LiteralPath $Root).Path
$excludeSet = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
foreach ($e in $Exclude) { [void]$excludeSet.Add($e) }

$files = Get-ChildItem -LiteralPath $rootFull -Recurse -File -ErrorAction SilentlyContinue | Where-Object {
    $skip = $false
    $rel = $_.DirectoryName.Substring($rootFull.Length)
    foreach ($part in $rel.Split([IO.Path]::DirectorySeparatorChar, [System.StringSplitOptions]::RemoveEmptyEntries)) {
        if ($excludeSet.Contains($part)) { $skip = $true; break }
    }
    (-not $skip) -and ($Extensions -contains $_.Extension) -and ($_.Length -lt 20MB)
}
Write-Line ("files: " + @($files).Count)

# ---- 扫描 ----
$hits = New-Object System.Collections.Generic.List[object]
foreach ($f in $files) {
    $i = 0
    foreach ($line in [System.IO.File]::ReadAllLines($f.FullName, [System.Text.Encoding]::UTF8)) {
        $i++
        foreach ($r in $rules) {
            if ($r.Regex.IsMatch($line)) {
                $snip = $line.Trim()
                if ($snip.Length -gt 160) { $snip = $snip.Substring(0, 160) + '...' }
                $hits.Add([pscustomobject]@{
                    File    = $f.FullName.Substring($rootFull.Length + 1)
                    Line    = $i
                    Rule    = $r.Index
                    Pattern = $r.Pattern
                    Snippet = $snip
                })
            }
        }
    }
}

# ---- 汇总 ----
Write-Line ""
Write-Line ("hits: " + $hits.Count)
if ($hits.Count -gt 0) {
    $byRule = $hits | Group-Object Rule | Sort-Object { [int]$_.Name }
    foreach ($g in $byRule) {
        $p = ($rules | Where-Object { $_.Index -eq [int]$g.Name }).Pattern
        Write-Line ("  rule " + $g.Name + ": " + $g.Count + " hits  <- " + $p)
    }
    $byFile = $hits | Group-Object File | Sort-Object Count -Descending | Select-Object -First 10
    Write-Line "  top files:"
    foreach ($g in $byFile) { Write-Line ("    " + $g.Count + "  " + $g.Name) }
}

# ---- 输出 ----
if ($OutFile) {
    $outFull = if ([IO.Path]::IsPathRooted($OutFile)) { $OutFile } else { Join-Path $rootFull $OutFile }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('# 旧表述清扫报告')
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('- 扫描根目录：' + $bt + $rootFull + $bt)
    [void]$sb.AppendLine('- 规则文件：' + $bt + (Resolve-Path -LiteralPath $PatternsFile).Path + $bt + '（' + $rules.Count + ' 条）')
    [void]$sb.AppendLine('- 扫描文件：' + @($files).Count + ' 个')
    [void]$sb.AppendLine('- 命中：**' + $hits.Count + '** 处')
    [void]$sb.AppendLine('- 时间：' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('> 本报告只做定位。**冻结材料（历史版本、旧代产物）不追改**；处置列填「不改 + 理由」或「已改」。')
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('## 按规则汇总')
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('| 规则 | 正则 | 命中 |')
    [void]$sb.AppendLine('|---|---|---|')
    foreach ($r in $rules) {
        $n = @($hits | Where-Object { $_.Rule -eq $r.Index }).Count
        $esc = $r.Pattern -replace '\|', '\|'
        [void]$sb.AppendLine('| ' + $r.Index + ' | ' + $bt + $esc + $bt + ' | ' + $n + ' |')
    }
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('## 命中明细')
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('| # | 文件 | 行 | 规则 | 片段 | 处置 |')
    [void]$sb.AppendLine('|---|---|---|---|---|---|')
    $k = 0
    foreach ($h in $hits) {
        $k++
        $f2 = $h.File -replace '\|', '\|'
        $s2 = $h.Snippet -replace '\|', '\|'
        [void]$sb.AppendLine('| ' + $k + ' | ' + $bt + $f2 + $bt + ' | ' + $h.Line + ' | ' + $h.Rule + ' | ' + $s2 + ' |  |')
    }
    $dir = Split-Path -Parent $outFull
    if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [System.IO.File]::WriteAllText($outFull, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))
    Write-Line ("out: " + $outFull)
}

if ($hits.Count -gt 0) { exit 1 } else { exit 0 }
