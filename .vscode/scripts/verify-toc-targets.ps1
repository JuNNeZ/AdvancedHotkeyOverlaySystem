$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$root = Split-Path -Parent $root

$expected = @{
    'AdvancedHotkeyOverlaySystem.toc' = @{
        'Interface' = '110107, 110200, 120000, 120001, 120005, 120007, 120100, 120105, 120107'
        'X-Compatible-With' = '120107'
        'X-Min-Interface' = '110107'
    }
    'AdvancedHotkeyOverlaySystem_Mainline.toc' = @{
        'Interface' = '110107, 110200, 120000, 120001, 120005, 120007, 120100, 120105, 120107'
        'X-Compatible-With' = '120107'
        'X-Min-Interface' = '110107'
    }
    'AdvancedHotkeyOverlaySystem_Camelot.toc' = @{
        'Interface' = '16001'
        'X-Compatible-With' = '16001'
        'X-Min-Interface' = '16001'
        'X-Flavor' = 'Forever'
    }
    'AdvancedHotkeyOverlaySystem_Mists.toc' = @{
        'Interface' = '50500, 50501, 50503, 50504'
        'X-Compatible-With' = '50504'
        'X-Min-Interface' = '50500'
    }
    'AdvancedHotkeyOverlaySystem_Vanilla.toc' = @{
        'Interface' = '11508, 11509'
        'X-Compatible-With' = '11509'
        'X-Min-Interface' = '11508'
    }
}

function Get-TocField([string]$path, [string]$field) {
    $escaped = [regex]::Escape($field)
    $match = Select-String -Path $path -Pattern "^## $escaped`:\s*(.+)$"
    if (-not $match) {
        throw "Missing '$field' in $path"
    }
    return $match.Matches[0].Groups[1].Value.Trim()
}

foreach ($file in $expected.Keys) {
    $path = Join-Path $root $file
    foreach ($field in $expected[$file].Keys) {
        $actual = Get-TocField $path $field
        $wanted = $expected[$file][$field]
        if ($actual -ne $wanted) {
            throw "$file has invalid '$field'. Expected '$wanted' but found '$actual'"
        }
    }
}

# Forever runs the Mainline engine, so both TOCs must load the same files.
function Get-TocFileList([string]$path) {
    return @(Get-Content -LiteralPath $path | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') })
}
$mainlineFiles = Get-TocFileList (Join-Path $root 'AdvancedHotkeyOverlaySystem_Mainline.toc')
$foreverFiles = Get-TocFileList (Join-Path $root 'AdvancedHotkeyOverlaySystem_Camelot.toc')
if (($mainlineFiles -join "`n") -cne ($foreverFiles -join "`n")) {
    throw 'AdvancedHotkeyOverlaySystem_Camelot.toc file list differs from AdvancedHotkeyOverlaySystem_Mainline.toc'
}

Write-Host 'TOC target metadata verified'
