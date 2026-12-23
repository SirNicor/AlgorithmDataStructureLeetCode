#Requires -Version 5.1
param([switch]$Apply)
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot 'LeetCode'

$overrides = @{
    'Two Sum'                 = @{ 'TwoSum' = 'Hash' }
    'ContainsDuplicate'       = @{ 'BroodForce' = 'BruteForce'; 'HashVariant' = 'Hash' }
    'LongestValidParentheses' = @{ 'LongestValidParentheses' = 'Counters' }
}

function Get-PatternClass([string]$method, [string]$folder, [string]$project) {
    if ($overrides.ContainsKey($project) -and $overrides[$project].ContainsKey($method)) {
        return $overrides[$project][$method]
    }
    $m = $method.ToLower()
    if ($m -match 'brute|brood|naive') { return 'BruteForce' }
    if ($m -match 'hash|dict') { return 'Hash' }
    if ($m -match 'twopointer') { return 'TwoPointers' }
    if ($m -match 'binarysearch|lowerbound|upperbound') { return 'BinarySearch' }
    if ($m -match 'window') { return 'SlidingWindow' }
    if ($m -match 'prefix') { return 'PrefixSum' }
    if ($m -match 'stack') { return 'Stack' }
    if ($m -match 'memo|tabul|knap') { return 'DynamicProgramming' }
    if ($m -match 'greedy|counter') { return 'Greedy' }
    if ($m -match 'heap|priority') { return 'Heap' }
    if ($m -match 'bfs|dfs') { return 'Graphs' }
    $fallback = $folder -replace 'Pattern$', ''
    if ($fallback -eq 'ContestMisc') { return 'Misc' }
    return $fallback
}

function Get-MethodSpans([string[]]$lines) {
    $spans = @()
    $i = 0
    while ($i -lt $lines.Count) {
        $line = $lines[$i]
        if ($line -match '^\s*(public|private|protected|internal)?\s*static\s+[\w<>\[\],\s\?]+\s+(\w+)\s*\(' -and $line -notmatch '\bMain\s*\(') {
            $name = $Matches[2]
            if ($line -match '=>') { $i++; continue }
            $depth = 0
            $started = $false
            $j = $i
            while ($j -lt $lines.Count) {
                foreach ($ch in $lines[$j].ToCharArray()) {
                    if ($ch -eq '{') { $depth++; $started = $true }
                    if ($ch -eq '}') { $depth-- }
                }
                if ($started -and $depth -eq 0) { break }
                $j++
            }
            if ($started -and $depth -eq 0) {
                $spans += ,@($name, $i, $j)
                $i = $j + 1
                continue
            }
        }
        $i++
    }
    return ,$spans
}

$projects = Get-ChildItem -LiteralPath $root -Directory | ForEach-Object {
    Get-ChildItem -LiteralPath $_.FullName -Directory
}

foreach ($proj in $projects) {
    $programPath = Join-Path $proj.FullName 'Program.cs'
    if (-not (Test-Path -LiteralPath $programPath)) { continue }
    $folder  = Split-Path -LiteralPath $proj.FullName -Parent | Split-Path -Leaf
    $project = $proj.Name
    $text  = [System.IO.File]::ReadAllText($programPath)
    $lines = $text -split "`r?`n"
    if ($text -notmatch 'class\s+\w+') { Write-Host ('SKIP  ' + $project + ': top-level statements, manual'); continue }
    if (([regex]::Matches($text, '\bclass\s+\w+')).Count -gt 1) { Write-Host ('SKIP  ' + $project + ': nested classes, manual'); continue }
    if ($text -match 'namespace\s+[\w.]+\s*\{') { Write-Host ('SKIP  ' + $project + ': block namespace, manual'); continue }
    if ($text -match '(?m)^\s*(private|public|protected|internal)?\s*static\s+[\w<>\[\],\?]+\s+\w+\s*(=|;)') {
        Write-Host ('SKIP  ' + $project + ': class-level fields, manual'); continue
    }
    $spans = Get-MethodSpans $lines
    if ($spans.Count -eq 0) { continue }

    $plan = @{}
    foreach ($s in $spans) {
        $cls = Get-PatternClass $s[0] $folder $project
        if (-not $plan.ContainsKey($cls)) { $plan[$cls] = @() }
        $plan[$cls] += ,$s
    }
    $summary = ($plan.Keys | ForEach-Object { $_ + ':' + (($plan[$_] | ForEach-Object { $_[0] }) -join ',') }) -join ' | '
    Write-Host ('PLAN  ' + $project + ' -> ' + $summary)
    if (-not $Apply) { continue }

    $conflict = $false
    foreach ($cls in $plan.Keys) {
        if (Test-Path -LiteralPath (Join-Path $proj.FullName ($cls + '.cs'))) { $conflict = $true }
    }
    if ($conflict) { Write-Host ('SKIP  ' + $project + ': target class file already exists'); continue }

    $usings   = @($lines | Where-Object { $_ -match '^\s*using\s+[^;]+;' })
    $nsLine   = @($lines | Where-Object { $_ -match '^\s*namespace\s+[\w.]+\s*;' })
    $header   = ($usings -join [Environment]::NewLine)
    if ($nsLine.Count -gt 0) { $header = $header + [Environment]::NewLine + $nsLine[0] }
    $header   = $header + [Environment]::NewLine + [Environment]::NewLine
    $nl       = [Environment]::NewLine

    $movedNames = @($spans | ForEach-Object { $_[0] })
    $classOf    = @{}
    foreach ($cls in $plan.Keys) { foreach ($s in $plan[$cls]) { $classOf[$s[0]] = $cls } }

    foreach ($cls in $plan.Keys) {
        $body = ''
        foreach ($s in $plan[$cls]) {
            $sig  = $lines[$s[1]] -replace 'private\s+static', 'public static'
            $bodyLines = @($sig)
            for ($k = $s[1] + 1; $k -le $s[2]; $k++) { $bodyLines += $lines[$k] }
            $chunk = $bodyLines -join $nl
            foreach ($n in $movedNames) {
                $chunk = [regex]::Replace($chunk, '(?<![\w.])' + $n + '\s*\(', $classOf[$n] + '.' + $n + '(')
            }
            $body = $body + $chunk + $nl + $nl
        }
        $content = $header + 'public static class ' + $cls + $nl + '{' + $nl + $body + '}' + $nl
        [System.IO.File]::WriteAllText((Join-Path $proj.FullName ($cls + '.cs')), $content, (New-Object System.Text.UTF8Encoding $false))
    }

    $keep = @()
    for ($k = 0; $k -lt $lines.Count; $k++) {
        $inSpan = $false
        foreach ($s in $spans) { if ($k -ge $s[1] -and $k -le $s[2]) { $inSpan = $true; break } }
        if (-not $inSpan) { $keep += $lines[$k] }
    }
    $newProgram = $keep -join $nl
    foreach ($n in $movedNames) {
        $newProgram = [regex]::Replace($newProgram, '(?<![\w.])' + $n + '\s*\(', $classOf[$n] + '.' + $n + '(')
    }
    $bak = $programPath + '.bak'
    if (-not (Test-Path -LiteralPath $bak)) { [System.IO.File]::WriteAllText($bak, $text, (New-Object System.Text.UTF8Encoding $false)) }
    [System.IO.File]::WriteAllText($programPath, $newProgram, (New-Object System.Text.UTF8Encoding $false))
    Write-Host ('DONE  ' + $project)
}
Write-Host 'Finished.'