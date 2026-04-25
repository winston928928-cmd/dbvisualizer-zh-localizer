param(
    [string]$DbVisHome = 'E:\DbVisualizer\DbVisualizer26',
    [switch]$RewriteExisting
)

$ErrorActionPreference = 'Stop'

function Convert-ToTitleCaseTokens {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) {
        return $Text
    }

    $result = $Text
    $replacements = @(
        @('\bSQL\b', 'SQL'),
        @('\bDBMS\b', 'DBMS'),
        @('\bDDL\b', 'DDL'),
        @('\bDML\b', 'DML'),
        @('\bXML\b', 'XML'),
        @('\bJSON\b', 'JSON'),
        @('\bCSV\b', 'CSV')
    )
    foreach ($pair in $replacements) {
        $result = [regex]::Replace($result, $pair[0], $pair[1], 'IgnoreCase')
    }
    return $result
}

function Convert-Text {
    param(
        [string]$Text,
        [object[]]$Dictionary
    )
    if ([string]::IsNullOrWhiteSpace($Text)) {
        return ''
    }

    $result = Convert-ToTitleCaseTokens $Text

    $ordered = $Dictionary | Sort-Object { $_.source.Length } -Descending
    foreach ($row in $ordered) {
        if ([string]::IsNullOrWhiteSpace($row.source) -or [string]::IsNullOrWhiteSpace($row.target)) {
            continue
        }
        $source = [regex]::Escape($row.source)
        $result = [regex]::Replace($result, "(?<![A-Za-z])$source(?![A-Za-z])", $row.target)
    }

    $result = $result -replace '\s+', ' '
    return $result.Trim()
}

$projectRoot = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
$actionsCsv = Join-Path $projectRoot 'translations\actions.zh-CN.csv'
$dictionaryCsv = Join-Path $projectRoot 'translations\term-dictionary.zh-CN.csv'
$jarPath = Join-Path $DbVisHome 'lib\dbvis.jar'

if (-not (Test-Path -LiteralPath $jarPath)) {
    throw "Cannot find dbvis.jar: $jarPath"
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$dictionary = Import-Csv -LiteralPath $dictionaryCsv -Encoding UTF8
$existing = @{}
if (Test-Path -LiteralPath $actionsCsv) {
    foreach ($row in (Import-Csv -LiteralPath $actionsCsv -Encoding UTF8)) {
        if (-not [string]::IsNullOrWhiteSpace($row.id)) {
            $existing[$row.id] = $row
        }
    }
}

$zip = [System.IO.Compression.ZipFile]::OpenRead($jarPath)
try {
    $entry = $zip.GetEntry('dbvis-actions.xml')
    if (-not $entry) {
        throw 'dbvis-actions.xml not found in dbvis.jar'
    }
    $reader = [System.IO.StreamReader]::new($entry.Open(), [System.Text.Encoding]::UTF8)
    $xml = $reader.ReadToEnd()
    $reader.Close()
}
finally {
    $zip.Dispose()
}

$blocks = [regex]::Matches($xml, '(?s)<action\b[\s\S]*?(?:/>|</action>)')
$rows = New-Object System.Collections.Generic.List[object]
foreach ($match in $blocks) {
    $block = $match.Value
    $id = [regex]::Match($block, '\bid="([^"]+)"').Groups[1].Value
    $name = [regex]::Match($block, '\bname="([^"]*)"').Groups[1].Value
    $desc = [regex]::Match($block, '\bdesc="([^"]*)"').Groups[1].Value
    if ([string]::IsNullOrWhiteSpace($id) -or ([string]::IsNullOrWhiteSpace($name) -and [string]::IsNullOrWhiteSpace($desc))) {
        continue
    }

    if ($existing.ContainsKey($id) -and -not $RewriteExisting) {
        $rows.Add($existing[$id]) | Out-Null
        continue
    }

    $translatedName = Convert-Text -Text $name -Dictionary $dictionary
    $translatedDesc = Convert-Text -Text $desc -Dictionary $dictionary
    if ($existing.ContainsKey($id)) {
        $old = $existing[$id]
        if (-not [string]::IsNullOrWhiteSpace($old.name) -and -not $RewriteExisting) {
            $translatedName = $old.name
        }
        if (-not [string]::IsNullOrWhiteSpace($old.desc) -and -not $RewriteExisting) {
            $translatedDesc = $old.desc
        }
    }

    $rows.Add([pscustomobject]@{
        id = $id
        name = $translatedName
        desc = $translatedDesc
    }) | Out-Null
}

$rows |
    Sort-Object id -Unique |
    Export-Csv -LiteralPath $actionsCsv -NoTypeInformation -Encoding UTF8

Write-Host "Action translation rows written: $($rows.Count)"
