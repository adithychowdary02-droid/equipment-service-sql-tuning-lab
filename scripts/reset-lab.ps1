<#
.SYNOPSIS
    Drops the lab database and rebuilds it from scratch.

.EXAMPLE
    .\scripts\reset-lab.ps1 -ServerInstance "localhost"
#>
param(
    [string]$ServerInstance = "localhost"
)

$ErrorActionPreference = "Stop"
$sqlDir = Join-Path $PSScriptRoot "..\sql"

Write-Host "Dropping lab database (if present) ..."
sqlcmd -S $ServerInstance -E -b -i (Join-Path $sqlDir "08_cleanup.sql")
if ($LASTEXITCODE -ne 0) {
    throw "Cleanup failed with exit code $LASTEXITCODE."
}

& (Join-Path $PSScriptRoot "run-lab.ps1") -ServerInstance $ServerInstance
