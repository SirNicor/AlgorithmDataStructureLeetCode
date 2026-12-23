#Requires -Version 5.1
$ErrorActionPreference = 'Stop'

$root    = Join-Path $PSScriptRoot 'LeetCode'
$slnPath = Join-Path $root 'LeetCode.sln'
$slnText = [System.IO.File]::ReadAllText($slnPath)

function Get-RelPath([string]$full, [string]$base) {
    return $full.Substring($base.Length).TrimStart('\')
}

$items = Get-ChildItem -LiteralPath $root -Recurse -Force |
    Where-Object { $_.Name -like '* *' } |
    Where-Object { $_.FullName -notmatch '\\(bin|obj|\.git|\.idea)\\' } |
    Sort-Object { $_.FullName.Length } -Descending

foreach ($item in $items) {
    $oldFull = $item.FullName
    if (-not (Test-Path -LiteralPath $oldFull)) {
        Write-Host ('SKIP  gone: ' + (Get-RelPath $oldFull $root))
        continue
    }
    $parentPath = Split-Path -LiteralPath $oldFull -Parent
    $newName    = $item.Name -replace ' ', ''
    $dest       = Join-Path -Path $parentPath -ChildPath $newName
    if (Test-Path -LiteralPath $dest) {
        Write-Host ('SKIP  collision: ' + (Get-RelPath $oldFull $root))
        continue
    }
    $oldRel = Get-RelPath $oldFull $root
    Rename-Item -LiteralPath $oldFull -NewName $newName
    $newRel = Get-RelPath $dest $root
    if ($oldFull.EndsWith('.csproj')) {
        $slnText = $slnText.Replace(('"' + $oldRel + '"'), ('"' + $newRel + '"'))
        Write-Host ('REN   ' + $oldRel + ' -> ' + $newRel + ' (+sln)')
    } elseif ($item -is [System.IO.DirectoryInfo]) {
        $slnText = $slnText.Replace(('"' + $oldRel + '\'), ('"' + $newRel + '\'))
        Write-Host ('REN   ' + $oldRel + ' -> ' + $newRel)
    } else {
        Write-Host ('REN   ' + $oldRel + ' -> ' + $newRel)
    }
}

[System.IO.File]::WriteAllText($slnPath, $slnText, (New-Object System.Text.UTF8Encoding $true))
Write-Host 'Done.'