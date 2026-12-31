#requires -Version 7
<#
.SYNOPSIS
    PersonalFoodPreferences 文檔／XML 一致性檢查（Phase 收尾門）。

.DESCRIPTION
    只檢查、只回報，不改任何檔案。項目：
      1. XML well-formed（Common、About、LoadFolders）
      2. 頂層 Def 的 defName 唯一（不含 FoodOverrideMapDefs 內部的 nested defName 資料）
      3. 三語 Keyed 對齊（英／簡／繁）＋佔位符一致
      4. DefInjected 的 defName 存在，或為 patch 目標的外部 Def
      5. Docs／AGENTS 提到的 Docs/、Source/、Common/、About/ 路徑存在
      6. ARCHITECTURE.md 收錄所有實際 C# 源碼（不含 bin／obj）
      7. Markdown 章節錨點（索引預設警告；-StrictAnchors 為錯誤）
    有問題 exit 1。

.EXAMPLE
    pwsh -File Tools/check-docs.ps1
.EXAMPLE
    & ./Tools/check-docs.ps1 -StrictAnchors -AnchorScope @('Docs/FEATURE_INDEX.md', 'Docs/ARCHITECTURE.md')
#>
[CmdletBinding()]
param(
    [string[]]$AnchorScope = @('Docs/FEATURE_INDEX.md', 'Docs/ARCHITECTURE.md'),
    [switch]$StrictAnchors
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$issues = [System.Collections.Generic.List[string]]::new()
$warnings = [System.Collections.Generic.List[string]]::new()

function Add-Issue([string]$group, [string]$message) { $script:issues.Add("[$group] $message") }
function Join-Root([string]$rel) { Join-Path $root $rel }

# ---------- 1. XML well-formed ----------
$xmlRoots = @('Common', 'About\About.xml', 'LoadFolders.xml')
$xmlDocs = [System.Collections.Generic.List[object]]::new()
foreach ($rel in $xmlRoots) {
    $target = Join-Root $rel
    if (-not (Test-Path -LiteralPath $target)) { Add-Issue 'xml' "缺少路徑：$rel"; continue }
    $files = if ((Get-Item -LiteralPath $target) -is [System.IO.DirectoryInfo]) {
        Get-ChildItem -LiteralPath $target -Recurse -File -Filter *.xml
    } else { Get-Item -LiteralPath $target }
    foreach ($file in $files) {
        try {
            $doc = [xml](Get-Content -LiteralPath $file.FullName -Raw)
            $xmlDocs.Add([pscustomobject]@{ Path = $file.FullName; Doc = $doc; Rel = [System.IO.Path]::GetRelativePath($root, $file.FullName) })
        } catch {
            Add-Issue 'xml' "$([System.IO.Path]::GetRelativePath($root, $file.FullName)) 解析失敗：$($_.Exception.Message)"
        }
    }
}

# ---------- 2. 頂層 defName 唯一 ----------
$defNames = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$defsRoot = Join-Root 'Common\Defs'
foreach ($entry in $xmlDocs) {
    if (-not $entry.Path.StartsWith($defsRoot, [System.StringComparison]::OrdinalIgnoreCase)) { continue }
    # 只取 /Defs/*/defName（override map 內的 <overrides><li><defName> 是資料，不是 Def 定義）
    foreach ($node in $entry.Doc.SelectNodes('/Defs/*/defName')) {
        $name = $node.InnerText.Trim()
        if ([string]::IsNullOrWhiteSpace($name)) { Add-Issue 'def' "$($entry.Rel) 有空 defName"; continue }
        if (-not $defNames.Add($name)) { Add-Issue 'def' "defName 重複：$name（$($entry.Rel)）" }
    }
}

# ---------- 3. 三語 Keyed 對齊 ----------
$langRoot = Join-Root 'Common\Languages'
function Get-Keyed([string]$lang) {
    $result = [System.Collections.Generic.Dictionary[string, string]]::new([System.StringComparer]::Ordinal)
    $dir = Join-Path $langRoot "$lang\Keyed"
    if (-not (Test-Path -LiteralPath $dir)) { Add-Issue 'keyed' "缺少 Keyed 目錄：$lang"; return $result }
    foreach ($file in Get-ChildItem -LiteralPath $dir -Recurse -File -Filter *.xml) {
        try { $doc = [xml](Get-Content -LiteralPath $file.FullName -Raw) } catch { continue }
        foreach ($node in $doc.DocumentElement.ChildNodes) {
            if ($node.NodeType -ne 'Element') { continue }
            if ($result.ContainsKey($node.LocalName)) { Add-Issue 'keyed' "$lang key 重複：$($node.LocalName)（$($file.Name)）" }
            else { $result[$node.LocalName] = $node.InnerText }
        }
    }
    return $result
}

$en = Get-Keyed 'English'
foreach ($lang in 'ChineseSimplified', 'ChineseTraditional') {
    $other = Get-Keyed $lang
    foreach ($key in $en.Keys) { if (-not $other.ContainsKey($key)) { Add-Issue 'keyed' "$lang 缺 key：$key" } }
    foreach ($key in $other.Keys) { if (-not $en.ContainsKey($key)) { Add-Issue 'keyed' "英文缺 key：$key（$lang 有）" } }
    foreach ($key in $en.Keys) {
        if (-not $other.ContainsKey($key)) { continue }
        $a = ([regex]::Matches($en[$key], '\{\d+\}') | ForEach-Object Value | Sort-Object) -join ','
        $b = ([regex]::Matches($other[$key], '\{\d+\}') | ForEach-Object Value | Sort-Object) -join ','
        if ($a -ne $b) { Add-Issue 'keyed' "佔位符不一致：$key（en=$a / $lang=$b）" }
    }
}

# ---------- 4. DefInjected defName 存在 ----------
$patchText = (@(Get-ChildItem -LiteralPath (Join-Root 'Common\Patches') -File -Filter *.xml | ForEach-Object { Get-Content -LiteralPath $_.FullName -Raw }) -join "`n")
foreach ($file in Get-ChildItem -LiteralPath $langRoot -Recurse -File -Filter *.xml | Where-Object FullName -match 'DefInjected') {
    try { $doc = [xml](Get-Content -LiteralPath $file.FullName -Raw) } catch { continue }
    foreach ($node in $doc.DocumentElement.ChildNodes) {
        if ($node.NodeType -ne 'Element') { continue }
        $defName = $node.LocalName.Split('.')[0]
        if (-not $defNames.Contains($defName) -and -not ($patchText -match [regex]::Escape($defName))) {
            Add-Issue 'DefInjected' "$($node.LocalName) 的 defName 不存在，也不是 patch 目標：$defName（$([System.IO.Path]::GetRelativePath($root, $file.FullName))）"
        }
    }
}

# ---------- 5. 文檔路徑存在 ----------
$mdFiles = @(Get-ChildItem -LiteralPath (Join-Root 'Docs') -Recurse -File -Filter *.md)
$mdFiles += Get-Item (Join-Root 'README.md'), (Join-Root 'README_zh.md'), (Join-Root 'AGENTS.md')
$pathCount = 0
foreach ($file in $mdFiles) {
    $text = Get-Content -LiteralPath $file.FullName -Raw
    $text = [regex]::Replace($text, '(?ms)^(```|~~~).*?^\1', '')   # 忽略 code fence 內範例
    $matches = @()
    $matches += [regex]::Matches($text, '\[[^\]]*\]\(([^)]+)\)') | ForEach-Object { $_.Groups[1].Value }
    $matches += [regex]::Matches($text, '`((?:Docs|Source|Common|About)/[A-Za-z0-9_./%*\-\u4e00-\u9fff]+)') | ForEach-Object { $_.Groups[1].Value }
    foreach ($target in $matches) {
        if ($target -match '^(https?:|mailto:|#)') { continue }
        $clean = $target.Split('#')[0]
        $clean = [System.Uri]::UnescapeDataString($clean)
        if ([string]::IsNullOrWhiteSpace($clean) -or $clean -match '\*') { continue }
        $pathCount++
        # 文檔有兩種寫法：相對本檔（連結）與相對專案根（反引號路徑），兩者都試
        $fromFile = [System.IO.Path]::GetFullPath((Join-Path $file.DirectoryName $clean))
        $fromRoot = [System.IO.Path]::GetFullPath((Join-Path $root $clean))
        if (-not (Test-Path -LiteralPath $fromFile) -and -not (Test-Path -LiteralPath $fromRoot)) {
            Add-Issue 'path' "$([System.IO.Path]::GetRelativePath($root, $file.FullName)) → $target"
        }
    }
}

# ---------- Markdown 章節錨點（沿用 GrazingHours／DinnerTogether 規則） ----------
# 解析 ATX 標題、明確 HTML anchor、Markdown 連結及反引號 .md#anchor。
# 略過 fenced code、外部 URL；不猜測完整 Markdown 渲染器。按文件快取。
function Get-AnchorDocument([string]$path, $cache) {
    if ($cache.ContainsKey($path)) { return $cache[$path] }
    $lines = [System.Collections.Generic.List[string]]::new()
    $anchors = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
    $slugs = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
    $fence = ''
    foreach ($line in Get-Content -LiteralPath $path -Encoding UTF8) {
        $marker = [regex]::Match($line, '^ {0,3}(`{3,}|~{3,})')
        if ($fence) {
            if ($marker.Success -and $marker.Value.Trim()[0] -eq $fence[0] -and
                $marker.Groups[1].Value.Length -ge $fence.Length -and $line.Substring($marker.Length).Trim() -eq '') { $fence = '' }
            continue
        }
        if ($marker.Success) { $fence = $marker.Groups[1].Value; continue }
        $lines.Add($line)
        foreach ($tag in [regex]::Matches($line, '<a\b[^>]*\b(?:id|name)\s*=\s*["'']([^"'']+)["'']', 'IgnoreCase')) {
            [void]$anchors.Add($tag.Groups[1].Value)
        }
        $heading = [regex]::Match($line, '^ {0,3}#{1,6}\s+(.+?)\s*$')
        if (-not $heading.Success) { continue }
        $title = $heading.Groups[1].Value -replace '\s+#+\s*$', ''
        $title = $title -replace '\[([^\]]+)\]\([^)]+\)', '$1' -replace '<[^>]+>', ''
        $slug = ($title.ToLowerInvariant() -replace '[^\p{L}\p{M}\p{N}\s_-]', '') -replace '\s', '-'
        if (-not $slug) { continue }
        $candidate = $slug
        for ($i = 1; -not $slugs.Add($candidate); $i++) { $candidate = "$slug-$i" }
        [void]$anchors.Add($candidate)
    }
    $result = [pscustomobject]@{ Lines = $lines; Anchors = $anchors }
    $cache[$path] = $result
    return $result
}

function Test-DocAnchors([string[]]$scope, [switch]$strict) {
    $cache = [System.Collections.Generic.Dictionary[string,object]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $count = 0
    $missingCount = 0
    foreach ($rel in $scope) {
        $path = [System.IO.Path]::GetFullPath((Join-Root $rel))
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { Add-Issue 'anchor' "檢查範圍不存在：$rel"; continue }
        $doc = Get-AnchorDocument $path $cache
        $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
        foreach ($line in $doc.Lines) {
            $targets = @()
            foreach ($m in [regex]::Matches($line, '\]\(([^)\r\n]+)\)')) { $targets += $m.Groups[1].Value.Trim().Trim('<','>') }
            foreach ($m in [regex]::Matches($line, '`([^`\r\n]+\.md#[^`\r\n]+)`', 'IgnoreCase')) { $targets += $m.Groups[1].Value.Trim() }
            foreach ($target in $targets) {
                if ($target -match '^(?:[A-Za-z][A-Za-z0-9+.-]*:|//|/|\\)' -or $target -notmatch '^(?:(?<file>[^#]+\.md))?#(?<anchor>[^#]+)$') { continue }
                if (-not $seen.Add($target)) { continue }
                $filePart = [uri]::UnescapeDataString($Matches.file)
                $anchor = [uri]::UnescapeDataString($Matches.anchor)
                $resolved = $path
                if ($filePart) {
                    $resolved = [System.IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $path) $filePart))
                    if (-not (Test-Path -LiteralPath $resolved -PathType Leaf) -and $filePart -match '^Docs[/\\]') { $resolved = [System.IO.Path]::GetFullPath((Join-Root $filePart)) }
                }
                $relative = [System.IO.Path]::GetRelativePath($root, $resolved)
                if ($relative -eq '..' -or $relative -match '^\.\.[/\\]' -or [System.IO.Path]::IsPathRooted($relative)) { continue }
                $count++
                $problem = if (-not (Test-Path -LiteralPath $resolved -PathType Leaf)) { '目標文件不存在' }
                    elseif (-not (Get-AnchorDocument $resolved $cache).Anchors.Contains($anchor)) { '章節錨點不存在' }
                if ($problem) {
                    $missingCount++
                    $msg = "$rel → $target（$problem）"
                    if ($strict) { Add-Issue 'anchor' $msg } else { $script:warnings.Add("[anchor] $msg") }
                }
            }
        }
    }
    return [pscustomobject]@{ Checked = $count; Missing = $missingCount }
}

# ---------- 6. 架構檔案覆蓋 ----------
$architecture = Join-Root 'Docs/ARCHITECTURE.md'
$sourceFiles = @(Get-ChildItem -LiteralPath (Join-Root 'Source') -Recurse -File -Filter '*.cs' | Where-Object {
    [System.IO.Path]::GetRelativePath((Join-Root 'Source'), $_.FullName) -notmatch '(^|[/\\])(bin|obj)([/\\]|$)'
})
$mappedSources = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
if (-not (Test-Path -LiteralPath $architecture -PathType Leaf)) {
    Add-Issue 'architecture' '缺少 Docs/ARCHITECTURE.md'
} else {
    $cache = [System.Collections.Generic.Dictionary[string,object]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($line in (Get-AnchorDocument $architecture $cache).Lines) {
        # 只接受表格中的實際檔案連結作為收錄，散文提及及 fenced code 不算。
        if ($line -notmatch '^\s*\|') { continue }
        foreach ($m in [regex]::Matches($line, '\]\(([^)\r\n]+\.cs)\)', 'IgnoreCase')) {
            $target = [uri]::UnescapeDataString($m.Groups[1].Value)
            if ($target -match '^(?:[A-Za-z][A-Za-z0-9+.-]*:|//|/|\\)') { continue }
            $resolved = [System.IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $architecture) $target))
            [void]$mappedSources.Add($resolved)
        }
    }
}
$mappedSourceCount = 0
foreach ($file in $sourceFiles) {
    if ($mappedSources.Contains($file.FullName)) { $mappedSourceCount++ }
    else { Add-Issue 'architecture' "未收錄源碼：$([System.IO.Path]::GetRelativePath($root, $file.FullName))" }
}

# ---------- 7. 章節錨點 ----------
$anchorCheck = Test-DocAnchors $AnchorScope -strict:$StrictAnchors

# ---------- 輸出 ----------
Write-Host "PersonalFoodPreferences 文檔／XML 檢查（$root）"
Write-Host ("  XML：{0} 檔｜頂層 defName：{1}｜Keyed en={2}｜文檔路徑：{3}" -f $xmlDocs.Count, $defNames.Count, $en.Count, $pathCount)
Write-Host ("  架構源碼覆蓋：{0}/{1}｜章節錨點：{2} 條｜不存在：{3}｜strict={4}" -f $mappedSourceCount, $sourceFiles.Count, $anchorCheck.Checked, $anchorCheck.Missing, $StrictAnchors.IsPresent)
foreach ($warning in $warnings) { Write-Host "  warn  $warning" -ForegroundColor Yellow }
if ($issues.Count -eq 0) {
    Write-Host '  OK  無不一致' -ForegroundColor Green
    exit 0
}
foreach ($issue in $issues) { Write-Host "  FAIL  $issue" -ForegroundColor Red }
Write-Host ("  共 {0} 項，修正後重跑。" -f $issues.Count) -ForegroundColor Red
exit 1
