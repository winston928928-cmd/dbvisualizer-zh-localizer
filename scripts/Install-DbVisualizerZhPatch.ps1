param(
    [string]$DbVisHome = 'E:\DbVisualizer\DbVisualizer26',
    [switch]$WhatIfOnly
)

$ErrorActionPreference = 'Stop'

function Escape-XmlAttribute {
    param([string]$Value)
    if ($null -eq $Value) {
        return $null
    }
    return $Value.Replace('&', '&amp;').Replace('"', '&quot;').Replace('<', '&lt;').Replace('>', '&gt;')
}

function Replace-Or-AddAttribute {
    param(
        [string]$Block,
        [string]$AttributeName,
        [string]$Value
    )
    if ([string]::IsNullOrWhiteSpace($Value)) {
        return $Block
    }

    $escapedValue = Escape-XmlAttribute $Value
    $pattern = '(?s)\s' + [regex]::Escape($AttributeName) + '="[^"]*"'
    if ([regex]::IsMatch($Block, $pattern)) {
        return [regex]::Replace($Block, $pattern, " $AttributeName=`"$escapedValue`"", 1)
    }

    return [regex]::Replace($Block, '(?s)(/?>)\s*$', " $AttributeName=`"$escapedValue`"`$1", 1)
}

$projectRoot = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
$actionsCsv = Join-Path $projectRoot 'translations\actions.zh-CN.csv'
$textsFile = Join-Path $projectRoot 'translations\texts.zh-CN.properties'
$backupDir = Join-Path $projectRoot 'backups'
$jarPath = Join-Path $DbVisHome 'lib\dbvis.jar'

if (-not (Test-Path -LiteralPath $jarPath)) {
    throw "Cannot find dbvis.jar: $jarPath"
}
if (-not (Test-Path -LiteralPath $actionsCsv)) {
    throw "Cannot find action translation table: $actionsCsv"
}
if (-not (Test-Path -LiteralPath $textsFile)) {
    throw "Cannot find text translation table: $textsFile"
}

$normalizedHome = (Resolve-Path -LiteralPath $DbVisHome).Path.TrimEnd('\')
$running = Get-CimInstance Win32_Process |
    Where-Object {
        $_.ExecutablePath -and $_.ExecutablePath.StartsWith($normalizedHome, [System.StringComparison]::OrdinalIgnoreCase)
    }
if ($running -and -not $WhatIfOnly) {
    throw "DbVisualizer appears to be running. Close it before patching."
}
elseif ($running) {
    Write-Warning "DbVisualizer or Java appears to be running. Preview continues because -WhatIfOnly was set."
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$translations = Import-Csv -LiteralPath $actionsCsv -Encoding UTF8
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backupPath = Join-Path $backupDir "dbvis.jar.$timestamp.bak"

Write-Host "DbVisualizer home: $DbVisHome"
Write-Host "Jar: $jarPath"
Write-Host "Action translations: $($translations.Count)"

if ($WhatIfOnly) {
    Write-Host "Preview only. No file will be changed."
}
else {
    New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
    Copy-Item -LiteralPath $jarPath -Destination $backupPath -Force
    Write-Host "Backup created: $backupPath"
}

$mode = if ($WhatIfOnly) { [System.IO.Compression.ZipArchiveMode]::Read } else { [System.IO.Compression.ZipArchiveMode]::Update }
$zip = [System.IO.Compression.ZipFile]::Open($jarPath, $mode)
try {
    $actionsEntry = $zip.GetEntry('dbvis-actions.xml')
    if (-not $actionsEntry) {
        throw 'dbvis-actions.xml not found in dbvis.jar'
    }

    $reader = [System.IO.StreamReader]::new($actionsEntry.Open(), [System.Text.Encoding]::UTF8)
    $actionsXml = $reader.ReadToEnd()
    $reader.Close()

    $appliedActions = 0
    foreach ($row in $translations) {
        if ([string]::IsNullOrWhiteSpace($row.id)) {
            continue
        }

        $id = [regex]::Escape($row.id)
        $pattern = '(?s)<action\b(?=[^>]*\bid="' + $id + '")[\s\S]*?(?:/>|</action>)'
        $match = [regex]::Match($actionsXml, $pattern)
        if (-not $match.Success) {
            Write-Warning "Action id not found: $($row.id)"
            continue
        }

        $block = $match.Value
        $block = Replace-Or-AddAttribute -Block $block -AttributeName 'name' -Value $row.name
        $block = Replace-Or-AddAttribute -Block $block -AttributeName 'desc' -Value $row.desc
        $actionsXml = $actionsXml.Substring(0, $match.Index) + $block + $actionsXml.Substring($match.Index + $match.Length)
        $appliedActions++
    }

    Write-Host "Action entries patched: $appliedActions"

    $textsContent = Get-Content -LiteralPath $textsFile -Raw -Encoding UTF8
    $localeEntryName = 'dbvis-texts_zh_CN.properties'

    if (-not $WhatIfOnly) {
        $actionsEntry.Delete()
        $newActionsEntry = $zip.CreateEntry('dbvis-actions.xml')
        $writer = [System.IO.StreamWriter]::new($newActionsEntry.Open(), [System.Text.Encoding]::UTF8)
        $writer.Write($actionsXml)
        $writer.Close()

        $oldLocaleEntry = $zip.GetEntry($localeEntryName)
        if ($oldLocaleEntry) {
            $oldLocaleEntry.Delete()
        }
        $newLocaleEntry = $zip.CreateEntry($localeEntryName)
        $localeWriter = [System.IO.StreamWriter]::new($newLocaleEntry.Open(), [System.Text.Encoding]::UTF8)
        $localeWriter.Write($textsContent)
        $localeWriter.Close()

        Write-Host "Locale resource written: $localeEntryName"
    }
}
finally {
    $zip.Dispose()
}

Write-Host "Done."
