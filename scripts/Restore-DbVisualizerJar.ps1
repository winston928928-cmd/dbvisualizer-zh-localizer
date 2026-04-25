param(
    [string]$DbVisHome = 'E:\DbVisualizer\DbVisualizer26',
    [string]$BackupPath
)

$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
$backupDir = Join-Path $projectRoot 'backups'
$jarPath = Join-Path $DbVisHome 'lib\dbvis.jar'

if ([string]::IsNullOrWhiteSpace($BackupPath)) {
    $latest = Get-ChildItem -LiteralPath $backupDir -Filter 'dbvis.jar.*.bak' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    if (-not $latest) {
        throw "No backup found in $backupDir"
    }
    $BackupPath = $latest.FullName
}

if (-not (Test-Path -LiteralPath $BackupPath)) {
    throw "Backup not found: $BackupPath"
}

$normalizedHome = (Resolve-Path -LiteralPath $DbVisHome).Path.TrimEnd('\')
$running = Get-CimInstance Win32_Process |
    Where-Object {
        $_.ExecutablePath -and $_.ExecutablePath.StartsWith($normalizedHome, [System.StringComparison]::OrdinalIgnoreCase)
    }
if ($running) {
    throw "DbVisualizer appears to be running. Close it before restoring."
}

Copy-Item -LiteralPath $BackupPath -Destination $jarPath -Force
Write-Host "Restored dbvis.jar from: $BackupPath"
