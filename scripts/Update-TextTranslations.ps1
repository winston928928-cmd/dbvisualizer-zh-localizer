param(
    [string]$DbVisHome = 'E:\DbVisualizer\DbVisualizer26',
    [switch]$RewriteExisting
)

$ErrorActionPreference = 'Stop'

function Convert-Text {
    param(
        [string]$Text,
        [object[]]$Dictionary
    )
    if ([string]::IsNullOrWhiteSpace($Text)) {
        return ''
    }
    if ($Text -match '\\$' -or $Text -match '^\s*<' -or $Text.Length -gt 220) {
        return ''
    }

    $result = $Text
    $ordered = $Dictionary | Sort-Object { $_.source.Length } -Descending
    foreach ($row in $ordered) {
        if ([string]::IsNullOrWhiteSpace($row.source) -or [string]::IsNullOrWhiteSpace($row.target)) {
            continue
        }
        $source = [regex]::Escape($row.source)
        $result = [regex]::Replace($result, "(?<![A-Za-z])$source(?![A-Za-z])", $row.target)
    }

    $result = $result -replace '\s+', ' '
    $result = $result.Trim()
    if ($result -ceq $Text) {
        return ''
    }
    return $result
}

function Read-Properties {
    param([string]$Path)
    $map = @{}
    if (-not (Test-Path -LiteralPath $Path)) {
        return $map
    }
    foreach ($line in Get-Content -LiteralPath $Path -Encoding UTF8) {
        if ($line -match '^\s*#' -or $line -notmatch '=') {
            continue
        }
        $idx = $line.IndexOf('=')
        if ($idx -lt 1) {
            continue
        }
        $key = $line.Substring(0, $idx)
        $value = $line.Substring($idx + 1)
        if (-not [string]::IsNullOrWhiteSpace($key)) {
            $map[$key] = $value
        }
    }
    return $map
}

$projectRoot = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
$textsFile = Join-Path $projectRoot 'translations\texts.zh-CN.properties'
$dictionaryCsv = Join-Path $projectRoot 'translations\term-dictionary.zh-CN.csv'
$jarPath = Join-Path $DbVisHome 'lib\dbvis.jar'

if (-not (Test-Path -LiteralPath $jarPath)) {
    throw "Cannot find dbvis.jar: $jarPath"
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$dictionary = Import-Csv -LiteralPath $dictionaryCsv -Encoding UTF8
$existing = Read-Properties -Path $textsFile

$zip = [System.IO.Compression.ZipFile]::OpenRead($jarPath)
try {
    $entry = $zip.GetEntry('dbvis-texts.properties')
    if (-not $entry) {
        throw 'dbvis-texts.properties not found in dbvis.jar'
    }
    $reader = [System.IO.StreamReader]::new($entry.Open(), [System.Text.Encoding]::GetEncoding('ISO-8859-1'))
    $text = $reader.ReadToEnd()
    $reader.Close()
}
finally {
    $zip.Dispose()
}

$output = New-Object System.Collections.Generic.List[string]
$output.Add('# DbVisualizer zh_CN partial translation.')
$output.Add('# Generated from local dbvis-texts.properties plus curated overrides.')
$output.Add('')

$added = 0
foreach ($line in ($text -split "`n")) {
    if ($line -notmatch '^[A-Za-z0-9_.-]+=') {
        continue
    }
    $idx = $line.IndexOf('=')
    $key = $line.Substring(0, $idx)
    $value = $line.Substring($idx + 1).TrimEnd("`r")

    if ($existing.ContainsKey($key) -and -not $RewriteExisting) {
        $translated = $existing[$key]
    }
    else {
        $translated = Convert-Text -Text $value -Dictionary $dictionary
        if ([string]::IsNullOrWhiteSpace($translated) -and $existing.ContainsKey($key)) {
            $translated = $existing[$key]
        }
    }

    if (-not [string]::IsNullOrWhiteSpace($translated)) {
        $output.Add("$key=$translated")
        $added++
    }
}

Set-Content -LiteralPath $textsFile -Value $output -Encoding UTF8
Write-Host "Text translation entries written: $added"
