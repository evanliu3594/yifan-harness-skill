<#
yifan-harness-skill 入口安装、核对与卸载（Windows PowerShell 5.1+）。

用法：
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1 -Check
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1 -TargetDir "$env:USERPROFILE\.agents\skills\yifan-harness-skill"
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1 -Uninstall

做的事：把入口目录镜像到宿主扫描根；把入口 SKILL.md 里的 <GROUP_ROOT> 换成仓库实际路径；
检查旧入口目录（yifan-harness、academic-superpowers）残留。只复制入口，不动技能本体。

-Check 只读核对，不写文件：一致返回 0，漂移返回 1，仓库入口缺失返回 2。
它识别四种漂移：入口未安装、未做占位符替换（入口来自链接或直接复制）、仓库已改或搬家、旧入口目录残留。
#>
[CmdletBinding()]
param(
    [string]$TargetDir = (Join-Path $env:USERPROFILE '.agents\skills\yifan-harness-skill'),
    [switch]$Uninstall,
    [switch]$Check
)
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = New-Object Text.UTF8Encoding($false) } catch {}
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Write-Line { param([string]$Text) Write-Output $Text }
function Get-RelPath {
    param([string]$Base, [string]$Full)
    return $Full.Substring($Base.Length).TrimStart('\')
}

$repoRoot = Split-Path -Parent $PSScriptRoot
$srcEntry = Join-Path $repoRoot 'skills\yifan-harness-skill'
$scanRoot = Split-Path -Parent $TargetDir
$legacyDirs = @(
    (Join-Path $scanRoot 'yifan-harness'),
    (Join-Path $scanRoot 'academic-superpowers'),
    (Join-Path $scanRoot 'academic-superpower')
)

if ($Check) {
    # 只读核对。期望内容的规则必须与下面安装步骤一致：只有 SKILL.md 做占位符替换。
    if (-not (Test-Path -LiteralPath (Join-Path $srcEntry 'SKILL.md'))) {
        Write-Line "[FAIL] 仓库入口缺失: $srcEntry"
        exit 2
    }
    $problems = @()
    if (-not (Test-Path -LiteralPath $TargetDir)) {
        $problems += "入口未安装: $TargetDir"
    } else {
        foreach ($f in @(Get-ChildItem -LiteralPath $srcEntry -Recurse -File)) {
            $rel = Get-RelPath $srcEntry $f.FullName
            $dst = Join-Path $TargetDir $rel
            if (-not (Test-Path -LiteralPath $dst)) { $problems += "缺文件: $rel"; continue }
            $srcText = [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8)
            $expect = $srcText
            if ($rel -eq 'SKILL.md') { $expect = $srcText.Replace('<GROUP_ROOT>', $repoRoot) }
            $actual = [IO.File]::ReadAllText($dst, [Text.Encoding]::UTF8)
            if ([string]::Equals($expect, $actual, [StringComparison]::Ordinal)) { continue }
            if (($rel -eq 'SKILL.md') -and $actual.Contains('<GROUP_ROOT>')) {
                $problems += "未做路径替换: $rel（入口来自链接或直接复制，需跑一次安装）"
            } elseif (($rel -eq 'SKILL.md') -and ($actual -notmatch [regex]::Escape((Join-Path $repoRoot 'skills')))) {
                $problems += "入口指向其他仓库路径: $rel（仓库改名或搬家，需重跑安装）"
            } else {
                $problems += "与仓库源不一致: $rel（仓库已改，需重跑安装）"
            }
        }
        foreach ($f in @(Get-ChildItem -LiteralPath $TargetDir -Recurse -File)) {
            $rel = Get-RelPath $TargetDir $f.FullName
            if (-not (Test-Path -LiteralPath (Join-Path $srcEntry $rel))) { $problems += "入口多出文件: $rel" }
        }
    }
    foreach ($d in $legacyDirs) {
        if (Test-Path -LiteralPath $d) { $problems += "旧入口目录仍在: $d" }
    }
    if ($problems.Count -eq 0) {
        Write-Line "[ok] 入口与仓库一致: $TargetDir"
        Write-Line ("[ok] 组根: " + (Join-Path $repoRoot 'skills'))
        exit 0
    }
    foreach ($p in $problems) { Write-Line ("[drift] " + $p) }
    Write-Line ("[drift] 共 " + $problems.Count + " 项；按每行括号内的说明处理。")
    exit 1
}

if ($Uninstall) {
    if (Test-Path -LiteralPath $TargetDir) {
        Remove-Item -LiteralPath $TargetDir -Recurse -Force
        Write-Line "[removed] $TargetDir"
    } else {
        Write-Line "[skip] 未安装: $TargetDir"
    }
    foreach ($d in $legacyDirs) {
        if (Test-Path -LiteralPath $d) {
            Write-Line "[warn] 旧入口目录仍在: $d"
            Write-Line "       确认不再需要后删除它，避免与新入口同时被宿主扫描。"
        }
    }
    exit 0
}

if (-not (Test-Path -LiteralPath (Join-Path $srcEntry 'SKILL.md'))) {
    Write-Line "[FAIL] 未找到入口技能: $srcEntry"
    exit 2
}

$skillsDir = Join-Path $repoRoot 'skills'
$skills = @(Get-ChildItem -LiteralPath $skillsDir -Directory)
if ($skills.Count -lt 2) { Write-Line "[FAIL] skills/ 下技能不足: $skillsDir"; exit 2 }
foreach ($s in $skills) {
    $p = Join-Path $s.FullName 'SKILL.md'
    if (-not (Test-Path -LiteralPath $p)) { Write-Line "[FAIL] 技能缺 SKILL.md: $p"; exit 2 }
}

$resolvedTarget = [IO.Path]::GetFullPath($TargetDir)
$resolvedSource = [IO.Path]::GetFullPath($srcEntry)
if ($resolvedTarget.StartsWith($resolvedSource, [StringComparison]::OrdinalIgnoreCase)) {
    Write-Line "[FAIL] 安装目标不能落在入口源目录内: $resolvedTarget"
    exit 2
}

if (Test-Path -LiteralPath $TargetDir) { Remove-Item -LiteralPath $TargetDir -Recurse -Force }
New-Item -Path $TargetDir -ItemType Directory -Force | Out-Null
Copy-Item -Path (Join-Path $srcEntry '*') -Destination $TargetDir -Recurse -Force

$entryFile = Join-Path $TargetDir 'SKILL.md'
$text = [IO.File]::ReadAllText($entryFile, [Text.Encoding]::UTF8)
if ($text.Contains('<GROUP_ROOT>')) {
    $text = $text.Replace('<GROUP_ROOT>', $repoRoot)
    [IO.File]::WriteAllText($entryFile, $text, $utf8)
} else {
    Write-Line "[warn] 入口里没有 <GROUP_ROOT> 占位符，路径未写入"
}

$installedText = [IO.File]::ReadAllText($entryFile, [Text.Encoding]::UTF8)
if ($installedText.Contains('<GROUP_ROOT>')) { Write-Line "[FAIL] 占位符替换失败: $entryFile"; exit 1 }
if (-not $installedText.Contains((Join-Path $repoRoot 'skills'))) {
    Write-Line "[FAIL] 入口未指向技能目录: $repoRoot\skills"
    exit 1
}

Write-Line "[ok] 入口: $TargetDir"
Write-Line "[ok] 组根: $skillsDir"
Write-Line "[ok] 技能: $($skills.Name -join ', ')"
foreach ($d in $legacyDirs) {
    if (Test-Path -LiteralPath $d) {
        Write-Line "[warn] 旧入口目录仍在: $d"
        Write-Line "       它会与新入口同时被宿主扫描；确认后删除。"
    }
}
Write-Line "下一步：重开宿主会话，确认技能列表出现 yifan-harness-skill。"
exit 0
