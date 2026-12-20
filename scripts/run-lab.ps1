<#
.SYNOPSIS
    Runs the lab scripts in order against a local SQL Server instance.

.EXAMPLE
    .\scripts\run-lab.ps1 -ServerInstance "localhost"
    .\scripts\run-lab.ps1 -ServerInstance "(localdb)\MSSQLLocalDB"
#>
param(
    [string]$ServerInstance = "localhost"
)

$ErrorActionPreference = "Stop"
$sqlDir = Join-Path $PSScriptRoot "..\sql"

$scripts = @(
    "00_create_database.sql",
    "01_schema.sql",
    "02_seed_data.sql",
    "03_slow_stored_procedure.sql",
    "04_baseline_measurement.sql",
    "05_indexes.sql",
    "06_optimized_stored_procedure.sql",
    "07_after_measurement.sql"
)

foreach ($script in $scripts) {
    $path = Join-Path $sqlDir $script
    Write-Host "Running $script ..."
    sqlcmd -S $ServerInstance -E -b -i $path
    if ($LASTEXITCODE -ne 0) {
        throw "Script $script failed with exit code $LASTEXITCODE."
    }
}

Write-Host "Lab complete. Compare the STATISTICS IO/TIME output above,"
Write-Host "then record your numbers in the README results table."
